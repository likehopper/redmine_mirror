# frozen_string_literal: true
# File: redmine_mirror/lib/redmine_mirror/client.rb
#
# Redmine Mirror - modular project import and asynchronous replication.
# SPDX-License-Identifier: GPL-2.0-or-later
#
# This program is free software: you can redistribute it and/or modify it
# under the terms of the GNU General Public License as published by the
# Free Software Foundation, either version 2 of the License, or (at your
# option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See LICENSE for details.
#
# Read and write trusted Redmine REST endpoints without leaking credentials or private responses.

require "net/http"
require "securerandom"
require "uri"
module RedmineMirror
  # details: what the run log needs to explain the error and its fix (Diagnosis).
  class Error < StandardError
    attr_reader :details

    def initialize(message = nil, details: nil)
      super(message)
      @details = details
    end
  end
  class Client
    # Credentials belong to one trusted base URL. Reject userinfo, queries and
    # fragments so they cannot alter the authenticated request destination.
    # Sources running Mirror log their accesses by session: one per client (a run or a
    # reference refresh), with what it is for (Source::PURPOSES).
    attr_reader :session
    # Called with the total_count of each paginated list's first page (run progress).
    attr_accessor :list_total_listener

    def initialize(url:, api_key:, allow_http: false, purpose: nil, application_key: nil)
      @base_uri = URI(url.to_s.end_with?("/") ? url : "#{url}/")
      unless @base_uri.host && (@base_uri.scheme == "https" || (allow_http && @base_uri.scheme == "http")) &&
             !@base_uri.userinfo && !@base_uri.query && !@base_uri.fragment
        raise Error, "A trusted HTTPS Redmine URL is required"
      end
      raise Error, "Missing API key" if api_key.to_s.empty?
      @api_key = api_key
      application_key = application_key.to_s
      @application_key = application_key unless application_key.empty?
      @session = SecureRandom.hex(16)
      @purpose = purpose
    rescue URI::InvalidURIError
      raise Error, "A trusted HTTPS Redmine URL is required"
    end

    def get(path, params = {})
      request(:get, path, params: params)
    end

    # Cache serialized details so the byte budget bounds retained payloads, even
    # when one issue contains a large history. Limits apply to each client/run.
    ISSUE_DETAIL_INCLUDES = "journals,attachments,relations,watchers,children"

    def issue_detail(id)
      @issue_cache_limit ||= [Integer(ENV.fetch("MIRROR_ISSUE_CACHE", "5000")), 0].max
      @issue_cache_bytes_limit ||= [Integer(ENV.fetch("MIRROR_ISSUE_CACHE_BYTES", "16777216")), 0].max
      @issue_details ||= {}
      @issue_details_bytes ||= 0
      id = Integer(id)
      if (cached = @issue_details.delete(id))
        @issue_details[id] = cached
        return JSON.parse(cached)
      end

      detail = get("issues/#{id}.json", "include" => ISSUE_DETAIL_INCLUDES).fetch("issue")
      return detail if @issue_cache_limit.zero? || @issue_cache_bytes_limit.zero?

      serialized = JSON.generate(detail)
      return detail if serialized.bytesize > @issue_cache_bytes_limit

      while @issue_details.size >= @issue_cache_limit || @issue_details_bytes + serialized.bytesize > @issue_cache_bytes_limit
        @issue_details_bytes -= @issue_details.shift.last.bytesize
      end
      @issue_details[id] = serialized
      @issue_details_bytes += serialized.bytesize
      detail
    end

    def create(path, payload)
      request(:post, path, payload: payload)
    end

    def update(path, payload)
      request(:put, path, payload: payload)
    end

    # Construct a source-relative download path instead of trusting API-supplied
    # content URLs that could send the key to another host.
    # A Mirror source serves shared files through its own path (Adapters::Documents).
    def download_attachment(id, max_bytes: 32 * 1024 * 1024, path: nil)
      request(:get, path || "attachments/download/#{Integer(id)}", binary: true, max_bytes: max_bytes)
    end

    # Redmine's download action checks the disk file for HEAD without sending its bytes.
    def attachment_available?(id)
      request(:head, "attachments/download/#{Integer(id)}", availability: true)
    end

    def close
      @http_client&.finish if @http_client&.started?
    rescue IOError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError
      nil
    ensure
      @http_client = nil
    end

    # Redmine paginates collections. Reject empty intermediate pages rather than
    # looping forever or silently reporting a complete import.
    def each_record(collection, params)
      return enum_for(__method__, collection, params) unless block_given?
      offset = 0
      loop do
        page = get("#{collection}.json", params.merge("offset" => offset, "limit" => 100))
        records = page.fetch(collection)
        raise Error, "Invalid API collection" unless records.is_a?(Array)
        list_total_listener&.call(Integer(page.fetch("total_count"))) if offset.zero?
        records.each { |record| yield record }
        offset += records.length
        break if offset >= Integer(page.fetch("total_count"))
        raise Error, "Pagination made no progress" if records.empty?
      end
    end

    private

    def request(method, path, params: {}, payload: nil, binary: false, availability: false, max_bytes: 32 * 1024 * 1024)
      raise Error, "Invalid API path" unless path.match?(/\A[A-Za-z0-9_\/.%~-]+\z/) && !path.include?("..") && !path.start_with?("/")
      uri = URI.join(@base_uri.to_s, path)
      uri.query = URI.encode_www_form(params) unless params.empty?
      request = { get: Net::HTTP::Get, head: Net::HTTP::Head, post: Net::HTTP::Post, put: Net::HTTP::Put }.fetch(method).new(uri)
      request["X-Redmine-API-Key"] = @api_key
      request["X-Mirror-Application-Key"] = @application_key if @application_key
      request["X-Mirror-Session"] = @session
      request["X-Mirror-Purpose"] = @purpose if @purpose
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(payload) if payload
      @http_client ||= Net::HTTP.new(uri.host, uri.port, nil).tap do |connection|
        connection.use_ssl = uri.scheme == "https"
        connection.open_timeout = 10
        connection.read_timeout = 60
        # A retry after a transport failure could duplicate a successful POST.
        connection.max_retries = 0
      end
      # Bound every response before retaining it. A compromised source must not be able
      # to exhaust the worker with a large JSON document or compressed response.
      response = nil
      body = +"".b
      @http_client.start unless @http_client.started?
      @http_client.request(request) do |received|
        response = received
        received.read_body do |chunk|
          label = binary ? "Attachment" : "Redmine API response"
          raise Error, "#{label} exceeds the import limit of #{max_bytes / 1024} KB" if body.bytesize + chunk.bytesize > max_bytes
          body << chunk
        end
      end
      return response.is_a?(Net::HTTPSuccess) if availability && (response.is_a?(Net::HTTPSuccess) || response.code == "404")
      if binary
        raise Error, caller_refusal(response) || "Redmine API returned HTTP #{response.code} for GET #{path}#{refusal(response)}" unless response.is_a?(Net::HTTPSuccess)
        return body
      end
      # Never follow redirects or expose response bodies (which can contain private data),
      # except the validation messages of a refused write. The path names the refused
      # resource, typically a missing source permission.
      unless response.is_a?(Net::HTTPSuccess)
        raise Error, caller_refusal(response) || "Redmine API returned HTTP #{response.code} for #{method.to_s.upcase} #{path}#{refusal(response)}#{validation_errors(response, body)}"
      end
      body.empty? ? {} : JSON.parse(body)
    rescue JSON::ParserError, KeyError, ArgumentError
      raise Error, "Invalid Redmine API response"
    rescue Error => error
      close if error.message.include?("exceeds the import limit")
      raise
    rescue IOError, SystemCallError, Timeout::Error, OpenSSL::SSL::SSLError
      close
      raise Error, "Redmine API connection failed; a write may have succeeded, inspect before retrying"
    end

    # Redmine explains a refused write (422) with its validation messages, those its own
    # forms show ("User is invalid"): the log gives them, so the cause is known without
    # replaying the request. Other bodies stay hidden.
    def validation_errors(response, body)
      return "" unless response.code == "422"
      messages = Array(JSON.parse(body)["errors"]).map { |message| message.to_s.gsub(/\s+/, " ").strip[0, 300] }
      messages = messages.reject(&:empty?).first(10)
      messages.empty? ? "" : ": #{messages.join('; ')}"
    rescue JSON::ParserError, TypeError
      ""
    end

    # A Mirror source that refuses the caller itself, whatever the data: said as such, so that
    # modules do not read it as a missing permission on their data.
    CALLER_REFUSALS = {
      "address" => "The source Redmine refuses this Redmine's address: its administrator must add it to Mirror source's allowed addresses",
      "api_key" => "The source Redmine accepts only the API key header for Mirror source",
      "admin_account" => "The source Redmine refuses an administrator's API key for Mirror source: use a dedicated account that can view the shared projects",
      "client_address" => "The source project refuses this Redmine's address",
      "client_user" => "The source project does not authorize this API account",
      "client_key" => "The source project refuses this Mirror application key"
    }.freeze

    def caller_refusal(response)
      CALLER_REFUSALS[response["X-Mirror-Source-Refusal"].to_s]
    end

    # The lock a Mirror source names when it refuses (Source.refusal): a known word only.
    def refusal(response)
      reason = response["X-Mirror-Source-Refusal"].to_s
      reason.match?(/\A[a-z_]{1,32}\z/) ? " (Mirror source: #{reason})" : ""
    end
  end
end
