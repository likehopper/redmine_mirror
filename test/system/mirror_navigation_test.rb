# frozen_string_literal: true
# File: redmine_mirror/test/system/mirror_navigation_test.rb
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
# Verify Mirror behavior, project boundaries and repeatable synchronization.

require_relative "../test_helper"
require File.expand_path("test/application_system_test_case", Dir.pwd)
class MirrorNavigationTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  # Getting started leads from the Mirror menu to the configuration in the project settings.
  def test_getting_started_leads_to_the_configuration
    Project.find(1).enable_module!(:mirror)
    log_user("admin", "admin")
    visit "/projects/ecookbook/mirror"
    assert_selector "#mirror-step-connection.mirror-step-current"
    within("#mirror-setup") { click_link "Connect the source project" }
    assert_current_path "/projects/ecookbook/settings/mirror"
    assert_selector "#tab-mirror.selected"
    assert_selector 'input[name="connection[source_url]"]'
  end

  # Check shows what the typed connection reaches without leaving the form, and marks the
  # modules the source project has not enabled.
  def test_connection_check_keeps_the_form_and_marks_source_modules
    Project.find(1).enable_module!(:mirror)
    source = Object.new
    def source.get(path, _params = {})
      case path
      when "users/current.json" then { "user" => { "login" => "reader", "firstname" => "Mirror", "lastname" => "Reader" } }
      when "projects/legacy-app.json" then { "project" => { "id" => 34, "identifier" => "legacy-app", "name" => "Legacy app", "enabled_modules" => [{ "name" => "issue_tracking" }] } }
      else raise RedmineMirror::Error, "Redmine API returned HTTP 403 for GET #{path}"
      end
    end
    log_user("admin", "admin")
    visit "/projects/ecookbook/settings/mirror"
    # A new connection shows no module: they are chosen once it is saved.
    assert_selector "#mirror-modules-after-save"
    assert_no_selector "#connection_modules_wiki"
    fill_in "connection_source_url", with: "https://source.example"
    fill_in "connection_source_project_id", with: "legacy-app"
    fill_in "connection_api_key", with: "typed-key"
    RedmineMirror::Client.stub(:new, source) do
      click_button "Check"
      assert_selector "#mirror-connection-check-passed", text: "Source project: Legacy app (legacy-app, #34)"
    end
    assert_selector "#mirror-connection-check-passed", text: "Members not readable with this API key."
    assert_selector "#mirror-connection-check-subprojects", text: "Subprojects not listed: the source does not run a Redmine Mirror version that lists them."
    assert_equal "typed-key", find("#connection_api_key").value
    assert_nil Project.find(1).mirror_project_setting
    # Saved without modules, the connection then lists them; a check marks the source ones.
    setting = MirrorProjectSetting.new(project: Project.find(1), source_url: "https://source.example", source_project_id: 34, source_project_identifier: "legacy-app")
    setting.api_key = "stored-key"
    setting.save!
    visit "/projects/ecookbook/settings/mirror"
    assert_selector "#mirror-no-module-selected"
    RedmineMirror::Client.stub(:new, source) do
      click_button "Check"
      assert_selector "#mirror-connection-check-passed"
    end
    assert_selector "label.mirror-module-source-off", text: /Wiki/
    assert_no_selector "label.mirror-module-source-off", text: /\AIssues/
  end
end

class MirrorMappingSystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  def test_admin_saves_anonymous_mapping_in_project_module_tab
    project = Project.find(1)
    project.enable_module!(:mirror)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://source.example", source_project_id: 12)
    setting.selected_modules = ["issue_tracking"]
    setting.api_key = "hidden-system-test-key"
    setting.source_catalog = { "user" => { "7" => "Remote Alice" } }
    setting.save!
    log_user("admin", "admin")
    visit "/projects/ecookbook/settings/mirror"
    assert_no_text "hidden-system-test-key"
    find("#mirror-settings-subtabs a[href*='mirror_tab=modules']").click
    within("#mirror-module-list tr", text: "Users") { click_link "Configure" }
    # Anonymizing is a checkbox beside the field, which it greys.
    check "Anonymize"
    assert_selector "td.mirror-special-on #mirror-user-7"
    click_button "Save"
    assert_selector "#flash_notice"
    assert_equal "anonymous", project.mirror_reference_mappings.find_by!(reference_type: "user", source_id: 7).mode
    visit "/projects/ecookbook/settings/mirror?mirror_tab=users"
    assert find("#mirror-user-7-anonymous").checked?
    uncheck "Anonymize"
    click_button "Save"
    assert_selector "#flash_notice"
    assert_nil project.mirror_reference_mappings.find_by(reference_type: "user", source_id: 7)
  end
end

class MirrorSynchronizationSystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  def test_admin_configures_schedule_and_queues_a_synchronization
    project = Project.find(1)
    project.enable_module!(:mirror)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://remote.example", source_project_id: 12)
    setting.selected_modules = ["issue_tracking"]
    setting.api_key = "system-test-api-key"
    setting.save!
    log_user("admin", "admin")
    visit "/projects/ecookbook/settings/mirror?mirror_tab=schedule"
    check "schedule-enabled"
    select "Every 15 minutes", from: "schedule-interval"
    click_button "Save"
    assert_selector "#flash_notice"
    assert setting.reload.auto_sync_enabled?
    click_link "Mirror page"
    assert_text "every 15 minutes"
    click_button "Synchronize now"
    assert_text "Queued"
    assert_equal "queued", project.mirror_sync_runs.first!.status
    assert project.mirror_sync_runs.first!.apply?
  end
end

class MirrorHistorySystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  def test_history_and_log_filters_are_accessible_from_tabs
    project = Project.find(1)
    project.enable_module!(:mirror)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://source.example", source_project_id: 12)
    setting.selected_modules = ["time_tracking"]
    setting.api_key = "system-key"
    setting.save!
    run = log_mirror_events(project.mirror_sync_runs.create!(trigger: "manual", status: "succeeded"), [
      { module: "issue_tracking", source_id: 1, action: "create" },
      { module: "time_tracking", source_id: 2, action: "unchanged" }])
    log_user("admin", "admin")
    visit "/projects/ecookbook/mirror?tab=history"
    select "Succeeded", from: "status"
    click_button "Apply"
    # Wait for the filtered navigation before clicking a link from the replacement document.
    assert_current_path(/status=succeeded/)
    within("#mirror-history") { click_link run.id.to_s }
    assert_current_path "/projects/ecookbook/mirror/synchronizations/#{run.id}", ignore_query: true
    find("#tab-log").click
    select "Time tracking", from: "module_key"
    click_button "Apply"
    assert_current_path(/module_key=time_tracking/)
    assert_selector "#mirror-log tbody tr", count: 1
    assert_text "unchanged"
    assert_no_selector "#mirror-log td", text: "issue_tracking"
  end
end

class MirrorIssueStateSystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  def test_hierarchy_and_watchers_have_module_tabs_and_user_mapping_link
    project = Project.find(1)
    project.enable_module!(:mirror)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://source.example", source_project_id: 12)
    setting.selected_modules = %w[issue_hierarchy issue_watchers]
    setting.api_key = "hidden-system-key"
    setting.save!
    log_user("admin", "admin")
    visit "/projects/ecookbook/settings/mirror"
    assert_selector 'input[value="issue_hierarchy"]:checked'
    assert_selector 'input[value="issue_watchers"]:checked'
    within("#mirror-settings-subtabs") { click_link "Modules and mappings" }
    within("#mirror-module-list tr", text: "Issue hierarchy") { click_link "Configure" }
    assert_text "Native Redmine cross-project subtask rules apply"
    assert_selector 'a[href*="tab=attention"]', text: "Pending links"
    click_link "Back to modules"
    within("#mirror-module-list tr", text: "Issue watchers") { click_link "Configure" }
    assert_text "Local subscriptions are preserved"
    assert_selector 'a[href*="mirror_tab=users"]'
    assert_no_text "hidden-system-key"
  end
end

class MirrorCustomFieldSystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  def test_admin_maps_field_then_list_values
    project = Project.find(1)
    project.enable_module!(:mirror)
    field = IssueCustomField.create!(name: "Local options", field_format: "list", possible_values: ["Local A"], is_for_all: true)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://source.example", source_project_id: 12)
    setting.selected_modules = ["issue_custom_fields"]
    setting.api_key = "hidden-cf-system-key"
    setting.source_catalog = { "custom_field" => { "900" => "Remote options" }, "custom_field_definitions" => {
      "900" => { "field_format" => "list", "multiple" => false, "possible_values" => [{ "value" => "Remote A", "label" => "Remote A" }] } } }
    setting.save!
    log_user("admin", "admin")
    visit "/projects/ecookbook/settings/mirror?mirror_tab=issue_custom_fields"
    select "Local options (##{field.id})", from: "mirror-custom_field-900"
    click_button "Save"
    assert_selector "#flash_notice"
    hash = RedmineMirror::Adapters::CustomFields.new.value_key("Remote A")
    select "Local A", from: "mirror-cf-value-900-#{hash}"
    remove_previous_flash
    click_button "Save"
    assert_selector "#flash_notice"
    assert_selector "#mirror-cf-value-900-#{hash} option[selected]", text: "Local A"
    assert_equal "Local A", setting.reload.module_options.dig("issue_custom_fields", "value_mappings", "900", hash)
    check "Ignore this field"
    remove_previous_flash
    click_button "Save"
    assert_selector "#flash_notice"
    assert_no_selector "table.mirror-custom-field-values"
    assert_equal "ignore", project.mirror_reference_mappings.find_by!(reference_type: "custom_field", source_id: 900).mode
    assert_no_text "hidden-cf-system-key"
  end

  private

  # The previous notice would satisfy assert_selector before the new page loads,
  # letting the next assertion race the reload.
  def remove_previous_flash
    page.execute_script("document.getElementById('flash_notice')?.remove()")
  end
end

class MirrorConflictSystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows
  def test_admin_resolves_conflicts_from_the_context_menu
    project = Project.find(1)
    project.enable_module!(:mirror)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://source.example", source_project_id: 12)
    setting.api_key = "hidden-conflict-key"
    setting.selected_modules = ["issue_tracking"]
    setting.save!
    MirrorMapping.create!(project_id: project.id, connection_key: "test", module_key: "issue_tracking", source_id: 99, destination_id: 1, source_fingerprint: "a", destination_fingerprint: "b")
    conflict = project.mirror_conflicts.create!(connection_key: "test", module_key: "issue_tracking", source_id: 99, destination_id: 1, message: "Local modification detected")
    log_user("admin", "admin")
    visit "/projects/ecookbook/mirror/conflicts"
    assert_text "Local modification detected"
    find("#mirror-conflict-#{conflict.id} td.module_key").right_click
    accept_confirm { within("#context-menu") { click_link "Keep local object" } }
    assert_selector "#flash_notice"
    # The list shows open conflicts by default: the kept one is under its own status.
    assert_no_selector "#mirror-conflict-#{conflict.id}"
    assert_equal "ignored", conflict.reload.status
    visit "/projects/ecookbook/mirror?tab=attention"
    click_link "Kept locally (1)"
    find("#mirror-conflict-#{conflict.id} td.module_key").right_click
    within("#context-menu") { click_link "Recheck after correction" }
    assert_selector "#flash_notice"
    # Back on the list the user was looking at, with its status filter.
    assert_current_path(/v%5Bstatus%5D%5B%5D=ignored/)
    assert_no_selector "#mirror-conflict-#{conflict.id}"
    assert_equal "open", conflict.reload.status
    visit "/projects/ecookbook/mirror/conflicts"
    find("#mirror-conflict-#{conflict.id} td.checkbox input").click
    find("#mirror-conflict-#{conflict.id} td.module_key").right_click
    accept_confirm { within("#context-menu") { click_link "Take the source version" } }
    assert_selector "#flash_notice"
    assert_equal "source", conflict.reload.status
    assert_no_text "hidden-conflict-key"
  end
end

class MirrorModuleSummarySystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows
  def test_all_modules_are_listed_behind_three_navigation_tabs
    User.find(1).update_column(:language, "fr")
    project = Project.find(1)
    project.enable_module!(:mirror)
    setting = MirrorProjectSetting.new(project: project, source_url: "https://source.example", source_project_id: 12)
    # Every module this Redmine can run (Tags needs the Redmine Tags plugin).
    keys = RedmineMirror::REGISTRY.keys.select { |key| RedmineMirror::REGISTRY[key].available? }
    setting.selected_modules = keys
    setting.api_key = "hidden-tabs-key"
    setting.save!
    log_user("admin", "admin")
    visit "/projects/ecookbook/settings/mirror?mirror_tab=modules"
    [800, 1280, 1920].each do |width|
      page.driver.browser.manage.window.resize_to(width, 900)
      assert_selector "#mirror-settings-subtabs a", count: 3
      assert_selector "#mirror-module-list tbody tr", count: keys.size
      assert page.evaluate_script(<<~JS), "Tabs overflow at width #{width}"
        (() => {
          const group = document.querySelector('#mirror-settings-subtabs').getBoundingClientRect();
          return [...document.querySelectorAll('#mirror-settings-subtabs a')].every(link => {
            const bounds = link.getBoundingClientRect();
            return bounds.top >= group.top && bounds.bottom <= group.bottom + 1 && bounds.left >= group.left && bounds.right <= group.right + 1;
          });
        })()
      JS
    end
  ensure
    page.driver.browser.manage.window.resize_to(1280, 900)
  end
end

class MirrorReferenceChoicesSystemTest < ApplicationSystemTestCase
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles, :enabled_modules, :trackers, :projects_trackers,
    :issue_statuses, :enumerations, :versions, :issue_categories, :boards, :repositories, :custom_fields, :workflows

  def setup
    @project = Project.find(1)
    @project.enable_module!(:mirror)
    @setting = MirrorProjectSetting.new(project: @project, source_url: "https://source.example", source_project_id: 12,
      source_project_identifier: "legacy-app")
    @setting.selected_modules = ["issue_tracking"]
    @setting.api_key = "system-test-api-key"
    @setting.source_catalog = { "status" => { "1" => "Remote New", "2" => "Remote Assigned", "3" => "Remote Resolved" },
      "status_used" => ["1"], "user" => { "7" => "Remote Alice" }, "user_used" => ["7"] }
    @setting.save!
    log_user("admin", "admin")
  end

  def test_connection_shows_the_source_project_identifier
    visit "/projects/ecookbook/settings/mirror"
    assert_equal "legacy-app", find_field("connection[source_project_id]").value
    assert_text "Source project #12"
  end

  def test_only_references_used_by_the_source_project_are_listed
    visit "/projects/ecookbook/settings/mirror?mirror_tab=issue_tracking"
    assert_selector "#mirror-status-1"
    assert_no_selector "#mirror-status-2"
    click_link "Show the 2 references not used by the source project"
    assert_selector "#mirror-status-2"
    assert_selector "#mirror-status-3"
  end

  def test_long_choice_lists_are_filtered_as_the_user_types
    role = Role.givable.first
    members = (1..12).map do |number|
      user = User.create!(login: "mirror-member-#{number}", firstname: "Mirror", lastname: "Member #{number}",
        mail: "mirror-member-#{number}@example.test")
      Member.create!(project: @project, principal: user, roles: [role])
      user
    end
    visit "/projects/ecookbook/settings/mirror?mirror_tab=users"
    assert_no_selector "#mirror-user-7", visible: true
    find("#mirror-user-7-search").fill_in(with: "Member 11")
    find(".ui-menu-item", text: "Mirror Member 11").click
    click_button "Save"
    assert_selector "#flash_notice"
    assert_equal members[10].id, @project.mirror_reference_mappings.find_by!(reference_type: "user", source_id: 7).destination_id
    # The empty choice is not suggested; clearing the field unmaps the reference.
    visit "/projects/ecookbook/settings/mirror?mirror_tab=users"
    find("#mirror-user-7-search").click
    assert_selector ".ui-menu-item", text: "Mirror Member 1"
    assert_no_selector ".ui-menu-item", text: "To configure"
    find("#mirror-user-7-search").fill_in(with: "")
    find("h3", text: "Users").click
    click_button "Save"
    assert_selector "#flash_notice"
    assert_nil @project.mirror_reference_mappings.find_by(reference_type: "user", source_id: 7)
  end
end
