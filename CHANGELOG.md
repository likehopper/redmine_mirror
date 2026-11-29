<!--
File: redmine_mirror/CHANGELOG.md

Redmine Mirror - modular project import and asynchronous replication.
SPDX-License-Identifier: GPL-2.0-or-later

This program is free software: you can redistribute it and/or modify it
under the terms of the GNU General Public License as published by the
Free Software Foundation, either version 2 of the License, or (at your
option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See LICENSE for details.
-->

# Changelog

## 1.0.0-beta.69 — 2026-11-29

- Accept missing source MIME types when generating provisional attachment files,
  including wiki images and files without a recognized extension.
- No migration.

## 1.0.0-beta.68 — 2026-11-28

- During explicit attachment recovery, check source availability with HEAD before
  downloading a provisional issue or wiki file. Keep the placeholder when the
  source still lacks the file.
- Show persistent project Mirror warnings and a filtered list for provisional
  issue and wiki attachments until their originals are restored.
- No migration.

## 1.0.0-beta.67 — 2026-11-28

- Missing issue and wiki attachments can use same-name text, PDF or image placeholders.
  Ordinary runs retain provisional mappings without retrying missing downloads;
  an explicit recovery action replaces placeholders when source files return. The
  Wiki module now has the same missing-file choice as issue attachments.
- Reuse each source and destination HTTP connection across requests in a run.
- No migration.

## 1.0.0-beta.66 — 2026-11-27

- Restore mapped issue watchers even when their current issue access has been removed
  or their destination account is locked. A missing source watcher subscription is
  restored when the issue is processed again. Anonymous mappings remain excluded.
- No migration.

## 1.0.0-beta.65 — 2026-11-27

- Issue watcher synchronization now follows the destination's native watcher
  eligibility rule. Extended Watchers in extended mode can add active mapped
  users without prior issue visibility, while default visibility rules remain
  in force on other destinations.
- No migration since beta.54.

## 1.0.0-beta.64 — 2026-11-26

- The execution page shows each module's processing time while it runs and after
  completion, including modules that process no objects.
- No migration since beta.54.

## 1.0.0-beta.63 — 2026-11-26

- Empty source values now clear multiple-value destination issue custom fields without
  a false persistence error when Redmine stores the empty choice as a blank value.
- No migration since beta.54.

## 1.0.0-beta.62 — 2026-11-26

- When Redmine does not retain imported issue custom field values, the execution log
  names the destination fields and their IDs without recording the values.
- No migration since beta.54.

## 1.0.0-beta.61 — 2026-11-23

- Mapping tables of more than 100 references (a source sharing thousands of users) are
  paginated, with a **Search** on the source name, login, email and company. **Save**
  only changes the rows shown and comes back to the same page, filter and search.
- **Show** gains **proposed**: the references with an unsaved proposal (same email, same
  name or AI).
- Users tab: **Accounts to create** is its own view beside **Mappings**, with its counter,
  and is paginated too.
- No migration since beta.54.

## 1.0.0-beta.60 — 2026-11-23

- A destination subproject without its own Mirror application key uses its parent's: the
  subprojects configured before application keys existed no longer get "The source
  project refuses this Mirror application key".
- Mirror source: **Generate a new key** gives the new key to the subprojects that shared
  the previous one; a subproject with its own key keeps it.
- **This project's correspondences in the subprojects** (parent's Subprojects section):
  fill the checked subprojects' references without correspondence, or replace their
  correspondences and module options with the parent's.
- No migration since beta.54.

## 1.0.0-beta.59 — 2026-11-22

- The execution log shows the **Related objects** of every logged object that was not
  unchanged: its issue on the source and here, and its author or user as mapped here.
  Errors of issue attachments, notes and relations logged before show their issue too.
- **File missing on the source** (Issue attachments module): when the source answers
  HTTP 404 for a file, retry at every run (default), stop synchronizing it (logged as
  ignored, not retried) or create a placeholder text file under the same name that keeps
  the entry in the issue. The run page links the cause to this option.
- No migration since beta.54.

## 1.0.0-beta.58 — 2026-11-22

- Accept a single-value source custom field mapped to a multiple-value destination field:
  the value is written as a one-element list, and its history is imported. A multiple
  source field mapped to a single-value field stays incompatible, as it would drop values.
- Conflicts get their own page, a Redmine query list: filters, columns (detection and last
  check dates, handled by), sorting, grouping, and a context menu that resolves every
  selected conflict at once. New resolution **Take the source version**: the next run
  replaces the local changes of that object only, as in mirror mode. **To review** now
  counts conflicts by status and links to the list.
- Rename the **Automatic synchronization** settings tab **Synchronization** and split it:
  **The source wins** and **When an object fails** apply to every run, manual or
  automatic (as they already did); the schedule has its own block.
- Show run errors and warnings in the user's language on the run page (banner, causes,
  warnings, journal): the most frequent reasons are translated, the recorded English text
  stays on hover, and messages written by the remote Redmine are kept as they are.
- No migration since beta.54.

## 1.0.0-beta.57 — 2026-11-22

- Validate the destination container and attachment author before downloading a file;
  unchanged attachments continue to reuse their local file without another source transfer.
- List each subproject in the Mirror source settings: whether its addresses, accounts,
  key and shared data match the parent's, are customized or still to configure, and its
  last destination access (served or refused, with the reason).
- Read the source references again when their worker stopped during the read (server
  restart, killed process): the refresh no longer stays "In progress" forever. The
  worker beats every 30 seconds; after two minutes of silence, the next tick requests
  the refresh again.
- Keep the Getting started steps done while references already read are refreshed:
  "Load source references" shows "Update in progress" instead of sending the project
  back to step 2, and the mappings are checked against the references already read.
- No migration since beta.54.

## 1.0.0-beta.56 — 2026-11-22

- Fix the "Generate a key" button of the Mirror source settings: it answered "Page not
  found" because the settings form sent it as PATCH. It now submits its own POST form.
  No migration since beta.54.

## 1.0.0-beta.55 — 2026-11-22

- Bound JSON responses as file downloads already were, so an unexpectedly large source
  response cannot exhaust the worker's memory.
- Keep source access sessions separate by API account, address and purpose even if two
  clients reuse the same session header; count paginated groups in SQL.
- Read large execution diagnostics in batches, load only the object correspondences of
  the visible page, and persist live event counters every 25 objects instead of once per
  object.
- Send hidden-email fingerprints only for destination accounts available to the project,
  and filter those fingerprints from Rails request logs.
- Normalize authorized source accounts and refuse newly submitted administrator IDs,
  consistently with the source API.

## 1.0.0-beta.54 — 2026-11-22

Security release for Mirror source. Run the plugin migrations (27) before restarting
Redmine and the worker. After the migration, a source refuses every request for a
project until its **Mirror source** settings list the client addresses, the authorized
API accounts and a generated application key; then save that key in the connection of
each destination project. Upgrade the sources first.

- **Execution page in tabs**: Summary (actions per module, each count opens its objects),
  To check (errors by cause, warnings, special cases) and Execution log, which can now be
  grouped by module, action or reason.
- **What to fix, explained**: To check separates the causes to fix from the objects that
  failed only because an object they depend on failed (an issue, a parent wiki page);
  those are listed by module and pass once the cause is fixed. New explanations: an
  assignee who is not an assignable member (the refused account is named, with links to
  add a member or change the mapping), a watcher who cannot see the issue, a file missing
  on the source (HTTP 404), an unreadable repository. Refused downloads and repositories
  are one cause each instead of one line per file or path.

- **Mirror source clients restricted per project** (migration 27): each source project
  accepts only the client addresses or networks, API accounts and generated Mirror
  application key selected in its settings. Empty project client settings refuse every
  request: configure them, and the application key on each destination, before the
  destinations run again. The administrator's allowed addresses and Redmine permissions
  still apply.
- **Access status on the source**: the Mirror source tab of a project lists each
  control (administrator switch, client addresses, application key, authorized accounts),
  and for each account what it lacks: administrator or locked account, a permission for
  the shared data, or what the incremental feed requires. It also counts subprojects whose
  controls differ. Administrators are no longer offered as authorized accounts, since
  Mirror source refuses their keys.
- **Assignee who is not a member kept**: an issue assigned on the source to an active
  user who is not an assignable member of the destination project is written without the
  assignee through the API, then the assignee is restored locally, as for locked users.
- **Source access logs keep only operational metadata**: no object titles, filenames or
  user names; migration 27 clears those details from existing rows and keeps the audit
  envelope. The logs move to a **Mirror source** project tab, filtered by account,
  address, purpose or refusal and grouped by session or destination (API account and
  client address), with its own viewing permission. Users are listed through watchers
  only when the account may see watchers. The incremental feed is refused to an account
  that cannot see every private change; the destination then reads in full.

## 1.0.0-beta.53 — 2026-11-21

Run the plugin migrations (26) before restarting Redmine and the worker.

- **Synchronizations followed live**: the execution page shows the phase, each module
  with its state and the source objects handled out of the total the source gives, and
  an overall bar. The log fills as objects are written, errors grouped by cause included.
  The other Mirror tabs link to the running execution, and the overview shows its module.
- **One pass with *Skip it***: each object is written as soon as it is checked, instead
  of checking the whole project first and reading the source a second time to write.
  *Stop: write nothing* still checks every object before the first write.
- **Simulation withdrawn from the pages**: it read and checked everything without
  writing, which took as long as a synchronization. The checklist of what remains to
  settle and the connection check stay on the pages; operators keep the preview through
  `rake redmine_mirror:sync` without `APPLY=1`. Getting started has five steps.
- **Run log stored one row per object** (migration 26): appending an object no longer
  rewrites the whole log, the log page filters and paginates in the database, and a
  large log no longer exceeds a MySQL `TEXT` column. Existing logs are moved; migrating
  down rebuilds them.

## 1.0.0-beta.52 — 2026-11-21

- **Upgrade order fixed**: a destination meeting a Mirror source up to 1.0.0-beta.50
  that keeps the change journal used to fail its runs (HTTP 422: that source requires a
  consumer key). It now uses its compatible mode, so sources and destinations can be
  upgraded in either order. With beta.51 destinations, upgrade the sources first.

## 1.0.0-beta.51 — 2026-11-20

Security release for Mirror source. Give the source a dedicated non-administrator
account and its allowed addresses, then upgrade the source and run its migrations
before restarting Redmine, then the destinations: a beta.51 destination fails against a
beta.46 to beta.50 source with the change journal (fixed in beta.52).

- **Change journal limited to Mirror source projects**: model callbacks now read
  nothing else for projects without Mirror source settings, and a journal error is
  logged instead of failing the save that already succeeded. The destinations of the
  project concerned are then asked for a complete pass.
- **Suspending the change journal**: `Administration → Plugins → Redmine Mirror →
  Configure → Record the change journal`. Off, callbacks read and write nothing, and
  the change endpoints answer 404 so that destinations use their compatible mode.
  Switching it either way asks every destination for a complete pass at its next run.
- **Personal data and repositories need an explicit choice**: Users, Saved queries and
  Repositories join Custom fields and Repository credentials among the data an
  administrator must check. A source that never saved its choice of data (installed
  up to 1.0.0-beta.31) now refuses them until the administrator checks them.
- **Users only from visible data**: Mirror source lists a requested user only when the
  API account can see where that user appears (private issues, private notes, time
  entries, news, documents, wiki, files follow their native permissions).
- **Allowed addresses required**: Mirror source stays disabled while no allowed
  address is listed, even when switched on; the Mirror source page and plugin settings
  say why. Before upgrading a source whose list is empty, list the destinations'
  addresses, or their runs are refused. A source switched off now refuses before
  reading any project: these refusals go to Redmine's log, not to the access log.
- **Administrators' keys refused**: Mirror source refuses an administrator's API key
  (`admin_account`), who would see every project, private issue and note. Destinations
  use a dedicated account with a read-only role in the shared projects; replace an
  administrator key before upgrading the source.
- **Hidden emails respected**: Mirror source no longer sends an email its owner hides.
  A destination recognizes the account from SHA-256 digests of its own addresses
  (`POST /projects/:id/mirror/source/users/matches.json`), so no address travels in clear.
- **Private saved queries never shared**: only public queries and those shown to roles
  the API account can see. Private queries a destination already imported stay there:
  delete them on the destination if they must go.
- **Source without destination state**: each destination keeps its position in the
  change journal and its failed objects; reading the journal writes nothing on the
  source. Consumers, acknowledgements and pending entries are removed (migration 25),
  so a caller can no longer add rows or entries there. A gap in the journal (suspension,
  journal error) records a marker that sends every destination behind it to a complete
  pass. Destinations up to 1.0.0-beta.50 get the answer of a source without the journal
  and use their compatible mode.
- **Journal limited to visible objects**: modifications of objects the API account
  cannot see (private issues, private notes, time entries) are left out of the change
  journal it reads; a deletion still gives the number of the object deleted.
- **Trusted proxies**: a reverse proxy on another host can be listed in the plugin
  settings; the address it adds to `X-Forwarded-For` is then checked against the
  allowed addresses. Without it, only a proxy on the same host is trusted, as before.
- **Accounts for hidden emails**: in **Accounts to create**, a source user whose email
  is hidden asks for the email to use; the account keeps it hidden.
- **Wiki pages read only when changed**: incremental runs compare the page index with
  the last import and read only new, edited or moved pages. The source journal reports
  files attached to or removed from a page, which keep its version. Requires this
  version on both sides; otherwise every page is read, as before.
- Migration 24 indexes the Mirror source access log by session; migration 25 drops the
  consumer tables and the destination consumer key. Run plugin migrations before
  restarting Redmine.
- An invalid saved source URL no longer breaks the native issue page of a destination.

## 1.0.0-beta.50 — 2026-11-18

- Allow several source memberships to map to one destination member without an
  internal uniqueness error. Combine their roles, preserve local-change conflicts,
  and keep the member when only one source alias is deleted. Memberships use a
  complete pass to preserve the roles of unchanged aliases.
- Migration 23 preserves destination uniqueness for other modules. Run plugin
  migrations before restarting workers; do not mix old and new workers. Downgrading
  requires resolving shared member correspondences first, without discarding them.

## 1.0.0-beta.49 — 2026-11-17

- Bound the per-client issue detail cache by both count and serialized bytes
  (16 MiB by default), retain recently consulted issues, and allow disabling it
  for memory-constrained workers. Oversized issues remain importable.

## 1.0.0-beta.48 — 2026-11-14

- **Issue timestamp fallback without Mirror source**: when the source does not expose
  the acknowledged change journal, Mirror filters issues through Redmine's native
  `updated_on` API from the previous applied run and still retries failed issues. Other
  modules keep their compatible complete pass; filtered issue lists never imply source
  deletions. Mirror source remains the complete and most efficient mode.

## 1.0.0-beta.47 — 2026-11-14

- **Large source identifiers remain retryable**: incremental journals,
  acknowledgements and the destination retry queue now store 64-bit source and
  parent identifiers. This includes synthetic identifiers used by Wiki pages and
  prevents a failed Wiki object from aborting the baseline before its acknowledgement.
  Migration 22 upgrades existing beta.46 installations.

## 1.0.0-beta.46 — 2026-11-14

- **Incremental synchronization acknowledged by each destination**: after the first
  complete import, Mirror source proposes explicit additions, modifications and
  tombstones. A destination acknowledges only objects it applied successfully; failed
  objects, including time entries blocked by a missing mapping, remain proposed and in
  its local retry queue. Preview never acknowledges data. Core issues, issue history and
  state, time entries and project members are read by ID; adapters not yet instrumented
  keep their complete pass.
- **Safe recovery and reconciliation**: source deletions are applied only in mirror mode
  and retain the mass-deletion confirmation. Configuration rewrites, an expired source
  journal or the new **Full synchronization** action trigger a complete reconciliation;
  merely adding a missing correspondence retries the failed objects only. Migration 21.

## 1.0.0-beta.45 — 2026-11-13

- **Unused priority mappings stay out of project setup**: when an issue custom field
  supplies Redmine's standard priority, the source priority table is hidden and no
  longer contributes to the module badge or setup checklist.

## 1.0.0-beta.44 — 2026-11-12

- **Only used references need correspondences**: references known to be unused stay
  outside the mapping counters and behind the unused-references link, even when an old
  correspondence exists. Administrator defaults are no longer saved for them.
- **Custom field definitions from Mirror source**: a non-administrator source API key
  can receive the format, multiplicity and allowed choices of the issue fields visible
  in its project. The source administrator must explicitly allow this data, then the
  source project must share it; ordinary issue values remain in Redmine's issue API.
- **Shared issue references migrate with the project**: a version or Scrum sprint owned
  by another source project but used by this project's issues is copied when its owner
  has not been synchronized. Reopening an imported issue also keeps its closed version
  without failing destination validation.
- **Default tracker mappings are actionable**: when a used source tracker maps by
  default to a local tracker that the destination project has not enabled, the setup
  checklist proposes to enable it. The one-click fix then records the default mapping;
  trackers referenced only by unused source trackers stay disabled.
- **Stop a running execution**: **Stop this execution**, on the Mirror overview and on
  the execution page, stops a synchronization in progress after the object being
  written (status *Cancelled*; objects already written stay written). An execution
  whose worker has already stopped is ended by the next tick instead of blocking the
  project. Migration 20.
- **Linked installations load once**: when `plugins/redmine_mirror` points to a shared
  plugin directory, Ruby records both the installation and canonical file names as
  loaded. Zeitwerk can use either name without redefining Mirror constants.

## 1.0.0-beta.43 — 2026-11-12

- **Mappings use every Localizable name**: when Localizable is installed, Mirror source
  shares the original and translated names of the references a project can use. Mirror
  uses them as aliases for defaults, same-name suggestions and CSV destinations without
  copying or changing Localizable settings. A source custom field may now take the
  administrative default `priority` to feed Redmine's standard priority.
- **Checklist names user-facing modules only**: a project-module warning no longer
  exposes internal child adapters in the **Do not import** button.
- **Reference impact is visible before mapping**: every remote reference shows how many
  current source items use it and, separately, how many historical changes mention it.

## 1.0.0-beta.42 — 2026-11-12

- **Missing source modules stay grey, without false API warnings**: the reference
  refresh no longer calls an adapter when the source project's module list already
  establishes that its data is unavailable. An owning plugin may also keep separate
  execution adapters under one user-facing configuration module.

## 1.0.0-beta.41 — 2026-11-11

- **Clearer project workflow**: **Settings → Mirror** now has three stable sections and
  a single **Modules and mappings** summary instead of one navigation entry per module.
  The operational Mirror page groups conflicts and pending links under **To review**;
  **Synchronized objects** explicitly identifies the read-only links recorded by runs.
  Former conflict and pending-link URLs redirect to their new sections.

## 1.0.0-beta.40 — 2026-11-11

- **Large user lists**: with thousands of source users, the Mirror settings page and the
  saving of the **Users** table took several minutes and exhausted the database
  connections of the web server. The checklist now reads the local accounts once per page
  and stops at five near misses, a correspondence is checked with one query instead of
  loading every account, and the source references are parsed once per stored version.
- **Guides**: the configuration, exact copy and Redmine 4 to 5 migration screenshots are
  regenerated for the new connection steps (save the connection, then choose the
  modules) and the vertical menu. The migration guide's resynchronization steps now wait
  for the queued run before the worker runs.
- **Subprojects**: the **Connection** tab lists the source subprojects running Mirror
  source that the API key can see. Each one checked is created under its local parent
  with the name and identifier chosen, or linked to an existing subproject, with Mirror
  and the modules it needs, and a Mirror configuration taken from the parent: same
  source and key, options, and the parent's correspondences for the references it has
  none for (its own override them). A parent's successful run queues its subprojects'
  runs (launch origin *Parent project*). Nothing is unlinked or removed. Migration 19.
  Created subprojects are private; their modules follow Redmine's rule for new projects
  (the creator's role must be allowed to choose them). A key typed on the parent reaches
  the subprojects still sharing its previous key only. The **Refresh the subproject list**
  button reads the list alone.
- **Mirror source answers only its destinations**: only requests authenticated by the API
  key in the `X-Redmine-API-Key` header are served (a browser session, a login and
  password or a key in the URL are refused), and **Allowed addresses** in the plugin
  settings restricts them to the destinations' addresses or networks. Behind a reverse
  proxy on the same host, the address it forwards is used, in the access log too.
- **Mirror source in subprojects**: **Apply this sharing to the subprojects** enables Mirror
  source in the subprojects the person may configure and shares the same data there,
  among the data their own modules hold. Data whose Redmine module the project has not
  enabled is greyed in the Mirror source tab.
- **Repository credentials only when asked**: Mirror source sends them only to a
  destination that asks for them, which it does only to write a repository of a project
  that keeps them; reading the references never receives them.
- **One-click fixes come back to Mirror**: enabling a project module, a tracker or a
  field named like a source one is a button, not a link to Redmine's settings tabs; the
  button that unselects modules names them (*Do not import: Files*).
- **Safer messages and checks**: Mirror messages are escaped before Redmine displays them
  (they can carry source names and source API error texts). A saved connection's check
  reads only its configured project with the stored key; another project needs a key
  typed. The subproject table lists only the local subprojects the person can see.
- **Check the connection before saving it**: the **Check** button of the **Connection**
  tab reads the typed source without saving anything and shows the API key's account,
  the source project, its Mirror source module, the members and subprojects the key can
  see; the module list marks the modules not enabled in the source project. Members
  check only the sources an administrator allowed, as when saving.
- **Connection first, modules next**: a new connection is saved without modules; the
  module list appears once it is saved. Until a module is selected, no run is queued,
  by hand or on schedule. A missing API key is named as such instead of "Source project
  not found", and a refused first connection keeps what was typed, except the key.
- **Mirror source lists subprojects**: a source project running Mirror source lists its
  subprojects, at any depth, that run Mirror source and that the API account can see,
  with their modules. It needs the administrator switch and the project module, but no
  shared data, and each access is logged. The connection check uses it.
- **Vertical menu**: the Mirror settings tabs become a menu beside the page, grouped
  (configuration, references, issues, contents, other modules), above the page on
  narrow screens: some thirty module tabs no longer wrap into rows.
- **A refused module no longer fails the reference refresh**: the other modules are read,
  and the configuration names each refused module with its reason (a missing
  permission, a plugin absent on the source).
- **Modules missing on the source are greyed**: the source project's modules are read
  when the connection is first saved, so the module list greys the ones it has not
  enabled straight away (a selected one can still be unselected); a check greys them too.

## 1.0.0-beta.39 — 2026-11-08

- **No duplicate history after an issue update**: with **Issue history** selected, an
  imported issue is updated locally instead of through the REST API, with the same
  account, permissions, workflow and validations, but without the journal and the
  notification Redmine adds for a REST update. A change no longer appears twice, and
  remapping a tracker or status no longer adds an entry to every issue nor emails its
  watchers. Without the module, issues are still updated through the REST API.

## 1.0.0-beta.38 — 2026-11-07

- **Source tracker copied into a field**: choosing the field saves the values named
  like the source trackers (in beta.37 each value had to be chosen and saved). The
  configuration guide walks through the source tracker copy.
- **History**: a change between two source values mapped to the same local value (two
  source trackers imported as one) is no longer imported as a change to the same value.

## 1.0.0-beta.37 — 2026-11-07

- **Source tracker copied into a field**: in **Issue custom fields**, the source tracker
  can also go to a local single-value list field, value by value, like the source
  priority. Issues of a tracker mapped to another local tracker keep its name there;
  tracker changes in the history also change that field. Existing configurations are
  unchanged.

## 1.0.0-beta.36 — 2026-11-05

- **Default correspondences, import with errors**: an import no longer stops at the
  first 20 errors. Every refused line is listed with its number, content and error, and
  **Download the lines in error (CSV)** gives them back with an `error` column to
  correct and import again. **Skip the lines in error** imports the valid lines anyway.
- **Default correspondences per project**: the **Connection** tab of a project has
  **Use the administrator's default correspondences** (checked by default). Unchecked,
  neither a reading of the source references nor the administrator's **Apply to
  configured projects** fills the project. **Apply the defaults now** fills the references
  without correspondence; **Reset to the defaults** also replaces the correspondences of
  references whose name has a default. Migration 018.
- **Default correspondences page in tabs**: one tab per reference table and one for list
  values; **New correspondence** and **Import CSV** open their own page.
- **Shared issue categories**: a source sharing **Issue categories** through Mirror
  source gives every category of the project with its default assignee and its sharing
  with subprojects (*none* or *descendants*, when a patch or plugin adds the column, as
  on Redmine 4 installations with shared categories). The destination writes the sharing
  when it has the column (Share Categories plugin). A category shared by a parent
  project and already imported into that parent's destination project is used by the
  subproject's issues instead of a copy. Mirror source 1.0.0-beta.36 on the source.
- **Project enumerations module** (Project Enumerations plugin on both sides): the
  values of the project's enumeration issue fields, with status, sharing and position,
  through Mirror source (**Project enumerations** shared). Issue values and history,
  which are enumeration IDs, are translated by **Issue custom fields**.
- **Repositories module**: Redmine has no repositories API. A source sharing
  **Repositories** through Mirror source gives each repository's SCM, identifier, URL
  and encodings, and the links between its revisions and issues; the destination
  recreates the repositories (with path rewrites for Git repositories copied to the new
  server), lets Redmine read the revisions, and sets the links from the source's,
  replacing those Redmine derives from commit messages with source issue numbers.
  Credentials are a separate shared data, **Repository credentials**, that an
  administrator must allow explicitly (never by default) and the project share, and
  the destination project keeps only on request; they never reach the access log.
- **Users anonymized by default**: a source user with neither a correspondence, an
  account with the same email nor a single namesake is anonymized, unless the
  administrator sets a fallback (a generic account) or the project does not use the
  defaults. The administrator also chooses a default account for anonymized time
  entries (Users tab of the default correspondences), used when a project chooses none;
  it must be an active member of the project. The pages explain that anonymized time
  entries lose the person's identity, and are not imported without such an account.
- **Settings to complete, in one click**: once the source references are read, the
  **Connection** tab (and the checklist of the Mirror page) offers to enable a project
  module a selected Mirror module needs or unselect those Mirror modules, enable mapped
  trackers or a mapped custom field in the project, and select the Members, Issue
  categories or Versions module when the source project has such data. Modules not
  enabled in the source project are marked in the module list. Each fix needs the
  Redmine permission it uses.

## 1.0.0-beta.35 — 2026-11-04

- **Images kept through text format conversions**: converting a text to Textile or
  Markdown no longer removes its images. Redmine's HTML-to-text parsers drop `<img>`, so
  every inline image vanished when, for example, a Textile source fed a CommonMark
  destination. Images now keep their size, alignment and title: `!>{width: 50%}a.png(Title)!`
  in Textile, a raw `<img style="width: 50%;">` in CommonMark (which renders it), and
  `![alt](a.png "Title")` otherwise. Redmine's legacy Markdown formatter filters HTML, so
  sizes are lost there and the run log notes it.

## 1.0.0-beta.34 — 2026-10-25

- **Module checks**: each module tab warns, before any run, about what the
  synchronization will not import or will stop on: files over the maximum attachment
  size, wiki pages that already exist here without correspondence, watchers lost to
  anonymized users or locked and registered accounts, and subtasks or relations waiting
  for their other issue. Refresh the source references to count them.

## 1.0.0-beta.33 — 2026-10-25

- **Cross-field correspondences**, besides the standard mappings: a single-value source
  list field can feed the issue priority (value by value, with a priority for issues
  without a value), and the source priority can be copied into a local single-value list
  field. Current values, history and saved queries follow. Existing configurations are
  unchanged.

## 1.0.0-beta.32 — 2026-10-25

- **Mirror source**: the administrator chooses the data projects may share, among the
  data this Redmine can provide (Tags and Scrum sprints only with their plugin). Projects
  see only the allowed data; the rest is refused to destinations as a disabled Mirror
  source. Until the choice is saved, all available data stays allowed.
- **Create accounts from the source**: a source project can share **Users** through
  Mirror source (login, name, email and company of its members and of the users in its
  data). In the destination's Users tab, a local account with the same email is
  preselected first, and members managers can create the missing accounts as registered
  accounts awaiting activation, mapped and optionally added as members, when the
  administrator allows it (**Create accounts from Mirror sources**, off by default).
  Administrators receive Redmine's activation request.
- Registered accounts (awaiting activation) are handled like locked ones: kept as
  assignee, author or time entry user, members allowed, never watchers.
- **Default correspondences** (Administration → Mirror): an administrator sets the
  correspondences shared by every project once: source names and their local tracker,
  status, priority, activity, document category, role, group or custom field (or
  ignore), a fallback per table (a generic account for users), and custom field list
  values, optionally per source Redmine, with CSV import and export. A project saves
  them for its references without correspondence when it reads its source references,
  marked *administrator default*; **Apply to configured projects** fills the others
  without reading the sources. Database migration 17. See doc/DEFAULT_MAPPINGS.md.
- A write refused by the destination (HTTP 422) gives Redmine's validation messages in
  the log ("User is invalid", a locked period…) instead of the status code alone. Other
  response bodies stay hidden.
- A refused save of the mapping tabs names its cause after "Invalid correspondence"
  (an unavailable module, an unknown source reference, an unsupported choice).

## 1.0.0-beta.31 — 2026-10-24

- **Saved queries** module: the project's saved queries of issues, time entries and
  agile boards are recreated through **Mirror source** (Redmine Mirror 1.0.0-beta.31 or
  later on the source, *View issues*), filters, columns, sorts, grouping and board
  options translated through the mappings. A query with an untranslatable filter is not
  created and is logged as ignored; private queries go to their mapped owner; queries
  shown to roles get the mapped roles, or else the roles that can edit the project.
- Agile sprints: the documentation now says that overlapping sprints and closed sprints
  holding open issues are kept, as on the source.

## 1.0.0-beta.30 — 2026-10-23

- **Agile sprints** and **Agile issue data** modules: the Scrum plugin of a source becomes
  redmine_agile on the destination. Scrum sprints and product backlogs become agile
  sprints (locked ones open, closed ones closed even with open issues, duplicate names
  numbered); issues get their sprint, backlog position and story points (rounded up),
  without journals nor notifications. The source shares them through **Mirror source**
  (Redmine Mirror 1.0.0-beta.30 or later, *View sprint board*). Sprints shared from
  another project are found once that project is synchronized, as for versions. The
  remaining effort history is not copied.
- Mirror source names a missing plugin (Tags, Scrum) before checking permissions.

## 1.0.0-beta.29 — 2026-10-23

- Every module tab starts with an overview, including the tabs with nothing to map: what
  is left to map in the tab and in the modules it relies on, the source objects against
  those linked in the project (with sizes, parents, watchers or tags where relevant), the
  last synchronization of the module and its open conflicts. Source figures are counted
  when the references are refreshed: refresh them once after upgrading.

## 1.0.0-beta.28 — 2026-10-23

- **Tags** module, for the Redmine Tags plugin (RedmineUP) on both sides: the current
  tags of imported issues are copied without saving the issues (no journal, no
  notification). Redmine's API has no tags, so the source shares them through **Mirror
  source** (Redmine Mirror 1.0.0-beta.28 or later on the source, *View issues*). Tag
  changes already come with the issue history. Additive like watchers; mirror mode sets
  exactly the source tags.

## 1.0.0-beta.27 — 2026-10-23

- News: a news item with comments failed the whole run with an internal error (a comment
  correspondence was saved without its destination fingerprint).
- *View news* is not a public permission: the source API key needs it (configuration
  table and migration guide corrected).

## 1.0.0-beta.26 — 2026-10-23

- **News** module: news are imported with their summary, author, date, comments and
  files, without notifications. Redmine's API has no news comments nor files, so the
  source shares its news through **Mirror source** (Redmine Mirror 1.0.0-beta.26 or later
  on the source, *View news*), like Documents. Comments edited on the source are updated;
  mirror mode propagates deletions.
- Mirror source: the access log names what each list or item request returned (documents
  or news); its labels no longer assume documents.

## 1.0.0-beta.25 — 2026-10-23

- Local IDs grow in the source order: time entries are read by ID instead of by date,
  newest first, which imported them in reverse order (and whose ties could make a page
  skip or repeat entries on large projects). Files, categories and versions are imported
  in source ID order too.

## 1.0.0-beta.24 — 2026-10-23

- Wiki: the source start page becomes the destination's. A new project's wiki starts on
  "Wiki", a page that does not exist, so the imported wiki looked empty. A start page
  that exists locally is kept, unless the source wins (mirror mode).
- A run that meets a source value missing from the references read earlier (a user, a
  status, a document category first used since) reads the references again, so the
  mapping tabs list it instead of reporting a mapping they do not offer.

## 1.0.0-beta.23 — 2026-10-21

- Mirror installs on Redmine 4.0 to 4.2 as a source only: Mirror source shares Documents
  with a Redmine 5 or later destination, without the Mirror project module, the
  destination overview or AI. Migrations run on the Rails 5.2 of Redmine 4.
- Wiki: a deleted version on a Redmine 4.0 source is a gap again. Redmine 4.0 answers it
  with the current version, which was imported in its place.

## 1.0.0-beta.22 — 2026-10-21

- New step-by-step guides, each generated by a browser test that saves one screenshot
  per step: [Migrate from Redmine 4 to Redmine 5](doc/MIGRATION_4_TO_5.md), on a real
  Redmine 4.2 source (`test/documentation/migration_run.sh`), and
  [Keep an exact copy](doc/MIRROR_COPY.md) with mirror mode.
- Mirror pages no longer reload themselves in automated browsers: system and
  documentation tests reload explicitly, and a reload in the middle of a step made them
  fail at random.

## 1.0.0-beta.21 — 2026-10-21

- **Files** module: the files of the source project's Files module are imported on the
  project or on their version, with their description, author, date, content and download
  count, through Redmine's REST API (*View files*; no Mirror source needed). A file whose
  version is not imported yet waits for the next run, logged as ignored. A description or
  version changed on the source updates the local file in place; mirror mode propagates
  deletions.
- Once source URLs are allowed in the plugin settings, every project chooses its source
  from that list, administrators included; another URL is refused. While the list is
  empty, administrators can still enter any URL.
- **Ignore a tracker**: in the tracker mappings, **Do not import its issues** leaves the
  source issues of that tracker out of the import. They are logged as ignored, not as
  errors, and so are their history, time entries, attachments, watchers, custom values,
  relations and parent links; a waiting relation or parent link to them is dropped.
  Statuses can be ignored the same way, activities (**Do not import its time entries**)
  and document categories (**Do not import its documents**) too. Priorities must be
  mapped.
- In the mapping tabs, *Anonymize* and the ignore choices are a checkbox beside the
  field, which it greys, instead of an entry of the list.
- **Show: to map / mapped / all** filters the mapping tables; the references to map
  are shown first.
- Long mapping tables, such as users, load and search much faster: the local choices
  are sent once per table, the search shows the first 50 matches, and same-name
  proposals no longer compare every row with every local reference.
- Files: importing a file downloads it once through the API, which Redmine counts as one
  download on the source (no other way through the API); documented.

## 1.0.0-beta.20 — 2026-10-20

- **Guidance** through the migration. The Mirror page lists what to settle before the
  preview: references without correspondence, disabled project modules, mapped fields
  the project does not use. A local tracker, status, custom field, activity, priority
  or user with the source name that is not offered in the project (not enabled, no
  workflow, inactive, not a member) is pointed out with the page that enables it. In
  the log, errors are grouped by cause, largest first, each explained with the fixes the
  current user may apply, or who to ask. A version inherited from a parent project names
  its source project and links to the local project mirroring it: synchronize it first.
- **AI proposals for the mappings**, optional and off by default (migration 016). An
  administrator sets the provider (Google Gemini, Ollama or another OpenAI-compatible
  API), an encrypted write-only key, the model (light models first) and a daily request
  limit in **Administration → Mirror → AI**. In a mapping tab, a table with enough
  references to map offers **Propose with AI**: the worker sends the names only, as the
  person who asked, and the proposals are preselected, never saved. A quota, credit or
  key refusal pauses AI until the connection is tested again. User names need a
  separate option. Rules in [doc/AI.md](doc/AI.md).
- Same-name proposals now ignore accents, punctuation and word order: *Dupont, Jérôme*
  proposes *Jerome Dupont*.

## 1.0.0-beta.19 — 2026-10-20

- **Documents** module: title, description, category, creation date and files with their
  authors and dates, without notifications. Categories are mapped to local document
  categories. Conflicts, mirror mode and deletions work as for the wiki.
- **Mirror source**, for a Redmine that is the source of a Mirror destination: Redmine has
  no documents REST API, so Mirror installed on the source serves them, read-only. Three
  locks, closed by default: the administrator allows Mirror source (plugin settings),
  the project enables the **Mirror source** module, and its **Settings → Mirror source**
  tab checks what it shares (Documents; Files later). The API key needs an account with
  *View documents*; anonymous requests are refused. Document files go through Mirror
  source too, not the attachments API.
- Every access is logged on the source, grouped by session (one per destination run or
  reference refresh, with its purpose): account, address, documents listed, files sent
  and refusals, in the project's tab and, for all projects, in Administration → Mirror.
  Retention defaults to 180 days (migration 015).
- The destination shows the requirement next to the Documents module and reports which
  lock to open when the source refuses. The other modules still need nothing on the
  source.
- **Administration → Mirror** gains a sidebar, as in Redmine SLA: **Destination:
  mirrored projects** (the former overview) and **Source: shared resources**. The latter
  shows whether Mirror source is allowed, the projects that enabled it with what they
  share, their last access and sessions, and the sessions of every project, filtered by
  project or to those with refusals, each with its details. The plugin settings keep
  the switch and the retention, with a link to this page.

## 1.0.0-beta.18 — 2026-10-20

- With *Skip it and synchronize the rest* (the default), a preview with errors ends
  **Partial** instead of **Failed**: a few objects that cannot be mapped no longer block
  the synchronization of the rest. *Stop: write nothing* keeps the former behavior.
- **Administration → Mirror**: the projects Mirror is configured in, as a Redmine query
  with filters, columns, grouping (root or parent project, source Redmine, mirror mode,
  status…), sorting, totals and CSV export: configuration, activity (running, last run,
  duration, message) and load (runs, recent runs, durations, objects, mappings,
  conflicts, pending links). Run durations are now stored (migration 014).

## 1.0.0-beta.17 — 2026-10-20

- Long choice lists no longer suggest *To configure*: clearing the field leaves the
  reference unmapped. Before, clearing it restored the previous choice.
- *Anonymize*, *Do not give this role*, *Do not add this group* and *Ignore this field*
  come first in the choice lists, before the local records.
- Members: *Roles and groups without a mapping* can be *not given* instead of blocking
  their members; they then leave the tab counter.
- A module tab warns when the Redmine module it needs (Issue tracking, Time tracking,
  Wiki) is disabled on the project, with a link to enable it. Tabs with nothing to
  save (Wiki, hierarchy, watchers) no longer show a Save button.

## 1.0.0-beta.16 — 2026-10-19

- User mappings show the login, email and company of each local account, and the list
  search covers them. The company is a user custom field chosen in the plugin settings
  (by default Company, Société or Entreprise). Redmine's visibility rules apply: login
  for administrators, hidden emails for administrators only.

## 1.0.0-beta.15 — 2026-10-19

- New **Members** module: adds the source members (users, locked accounts, groups) to
  existing local accounts and groups, with mapped roles, before issues. Additive; a role
  Mirror gave and that was removed locally is a conflict. With this module, members
  managers choose among every account of the destination in the user mappings.
- New **mirror mode** (*The source wins*, per project): local changes are overwritten,
  local deletions recreated, and source deletions propagated once the source confirms
  each object; beyond 10% of a module, deletions wait for a confirmation (migration 013).
- In every mode, a note or file changed on the source and not locally is updated, instead
  of blocking the run. A note or file deleted locally is a conflict, no longer an
  internal error.
- Text format detection: Textile block signatures (`h1.`, `bc.`, `p.`…) decide over
  backticks, `## ` lines and pipe tables.

## 1.0.0-beta.14 — 2026-10-18

- Locked users can be mapped: authors, history, attachments, assignees and time
  entries of people who left keep their account. Locked watchers are not subscribed; a
  user custom field value naming a locked user is skipped with a warning.
- Issues on a closed or locked version are imported: the version is set locally, as
  the REST API refuses it. A version not shared with the project now fails the preview.
- New **Wiki** module: pages with every version (source numbers, authors, comments,
  dates), parents and attachments, without notifications. A local edit is a conflict;
  a page renamed on the source is imported as a new page.

## 1.0.0-beta.13 — 2026-10-18

- Fixed: with a plugin that extends the project settings tabs through `alias_method`
  (such as Smile's project enumerations plugin), the project settings page failed with
  an internal error since 1.0.0-beta.12. Mirror adds its tab without patching
  Redmine's `ProjectsHelper`. The CI now installs plugins of that kind to catch it.
- The **Conflicts** tab lists the open conflicts by default; the filter offers the other
  statuses and *All*, and keeping or rechecking a conflict returns to the same filter.

## 1.0.0-beta.12 — 2026-10-18

The configuration moves to the project settings and the Mirror menu becomes the
operations page. No migration; former Mirror links lead to their new place.

- **Settings → Mirror** holds the connection, the automatic synchronization and one
  mapping tab per module. A red counter on a module tab gives the references it still
  has to map. A source reference with a single local namesake is preselected (yellow):
  check it, then save.
- The **Mirror** menu shows **Overview** (getting started until a first synchronization,
  source, schedule, preview and synchronize buttons, current execution, items to check,
  recent executions), **Execution history**, **Conflicts** with the number of open ones,
  **Pending links** (relations and parents) and **Object mappings**. Pages with a catalog
  refresh or an execution in progress refresh themselves.
- Three permissions: *View Mirror* (status, history, logs, conflicts), *Run Mirror
  synchronizations and resolve conflicts*, and *Configure Mirror*. Members who can enable
  the project's modules can also configure Mirror. Roles with the former *Configure
  Mirror mappings* keep all their rights; *View Mirror* now also shows the history and
  logs.
- Project members can now set the connection, but only to a source Redmine an
  administrator allowed in the plugin configuration; administrators can enter any URL.
- The execution log links an error to its fix only for members who can make it.

## 1.0.0-beta.11 — 2026-10-18

- Issue references in descriptions, notes and history (`#123`, `##123`, `###123` and
  links to `<source>/issues/123`) point to the corresponding destination issue. A
  reference to an issue not imported becomes a link to the source server; one to an
  issue imported later in the same run is rewritten by a second pass at the end of it.
  Code blocks are left untouched. The execution log flags both cases.
- More errors and warnings in the execution log link to where they are fixed: custom
  field enabled for the tracker or the project, value mappings, maximum attachment size,
  conflicts.
- Journals written by Mirror no longer send notifications.

## 1.0.0-beta.10 — 2026-10-18

- Watchers added locally, including those Redmine subscribes automatically (issue authors
  and the API account that writes issues), are no longer reported as local modifications:
  only a mirrored watcher removed locally is a conflict. Existing false conflicts clear at
  the next run.
- Error causes that differ only by the source object ID are grouped in the execution log.

## 1.0.0-beta.9 — 2026-10-18

- A custom field value Mirror cannot write (field not enabled for the tracker or project,
  missing field or value mapping, incompatible format, invalid value) no longer blocks
  the issue, its time entries and its history: the value is skipped and the execution
  log lists **Warnings by cause**, with a filter per warning.

## 1.0.0-beta.8 — 2026-10-17

- In the execution log, a cause in **Errors by cause** lists only its objects, and a
  missing mapping shows the source reference name with a link to the tab that fixes it.
- History no longer fails a whole journal on a detail it cannot translate: attachment and
  relation changes, parent and project changes, deleted categories or versions are
  skipped, the journal and its notes are imported, and the log flags it.
- Attachments follow the destination's maximum attachment size instead of a fixed 32 MiB.
- A custom field not enabled for a destination tracker is named, with the tracker.
- The worker explains pending migrations instead of failing on a missing column.

## 1.0.0-beta.7 — 2026-10-17

- Saving the connection or refreshing the source references no longer reads the source
  in the web request, which took minutes on large projects and timed out behind a
  proxy: the worker refreshes the references (migration 012) and the configuration page
  shows the refresh state.
- The configuration page shows the refresh step, module and records read, and a running
  preview shows how many objects it has checked.
- Each source issue is read once, with all its associations, for every module of a run
  or a refresh, instead of once per module.
- Markdown detection ignores constructs Textile and plain text share ("- item" lists,
  "> " quotes, `**bold**`), which classified Textile sources as Markdown.

## 1.0.0-beta.6 — 2026-10-17

- The preview lists every failing object instead of stopping at the first one. When an
  object fails, a new setting (migration 011) either skips it and its dependants and
  synchronizes the rest (default, run **Completed with errors**), or writes nothing.
- The execution log summarizes actions per module, groups errors by cause and flags the
  special cases to check: converted texts, issue numbers, links to the source Redmine,
  images and links to attachments, with a filter to list them.
- Plugins installed through a symbolic link (Capistrano-style `shared/plugins`) are no
  longer loaded twice, which caused "already initialized constant" warnings and could
  lose adapters registered by other plugins. The CI installs Mirror that way.

## 1.0.0-beta.5 — 2026-10-17

- Issue categories used by the project's issues but owned by another source project
  (moved issues, plugins) are created in the destination project, instead of blocking
  the preview with "Missing category correspondence".
- A missing category or version correspondence names the source issue and reference.
- Pending Mirror migrations are explained on the configuration page instead of an error.

## 1.0.0-beta.4 — 2026-10-17

- Texts are converted to the destination's text format (migration 010): descriptions,
  notes, description history and formatted long text custom fields. The source format is
  detected per text (Auto) or forced (Textile, Markdown, HTML), and the formats detected
  in the source are shown in the connection tab.

- Issue custom fields no longer need an administrator source key: without one, fields
  and values come from the source issues and history, each value takes the format of
  the mapped destination field and is validated in the preview.
- Not converted yet: links to the old server's attachments and issues, `#123` issue
  numbers (they keep the source numbers) and CKEditor (Rich) images stored outside
  Redmine attachments.

## 1.0.0-beta.3 — 2026-10-17

- A queued execution can be cancelled from the Synchronization tab or its log, and a
  warning appears when no worker has picked it up after 5 minutes.
- The Synchronization tab shows the start and end dates of the execution it displays.

## 1.0.0-beta.2 — 2026-10-17

- The source project can be entered by identifier as well as by numeric ID (migration 009).
- Mapping forms list only the source trackers, statuses and priorities used by the
  project's issues and history, plus those already mapped; local statuses are limited
  to the project's tracker workflows.
- Long choice lists, such as users, can be filtered by typing.
- A dedicated read-only source account is enough except for custom fields: categories
  fall back to those the issues use, and API errors name the refused request.

## 1.0.0-beta.1 — 2026-10-16

First public pre-release, for testing before 1.0.0. No stable release has been published yet.

### Features

- Project-scoped connection settings, encrypted source credentials and reference mappings.
- One-way issue and time-entry synchronization with preview and manual/automatic execution.
- Categories, versions, private issues, historical authors and dates.
- Notes, supported historical field changes and attachments.
- Cross-project relations and hierarchy, with pending/blocked diagnostics.
- Watchers and compatible existing custom fields, including mapped list values.
- Source/local object links, filtered execution history, progress and conflict exclusions.
- English/French UI and wrapping module navigation.
- Adapter tutorial, copyable example and executable tests.

### Fixes

- Boot in production: the version moves from `lib/redmine_mirror/version.rb`, which
  Redmine's eager loading rejected, to `lib/redmine_mirror.rb`. The CI runner now runs
  `zeitwerk:check`.

### Extension contract

- Adapter API version 1: `RedmineMirror.register_adapter`, validated module keys,
  declared execution phases, availability checks, adapter-provided object links and
  optional module partials, so other plugins can ship their own adapters.
- Modules whose plugin was removed or is unavailable stay visible in the configuration
  and block runs instead of being silently skipped.

### Publication preparation

- Central version metadata, contribution/security policies and GitHub issue/PR templates.
- Reproducible candidate packaging and a standalone Docker-based CI runner.
- Compatibility claims restricted to explicitly validated combinations.

### Documentation

- English-only documentation: illustrated configuration guide, module reference,
  test environment guide and validation record.
- `test/documentation/run.sh` regenerates the guide's screenshots in a disposable
  container with a seeded source Redmine.

### Known limitations

- No project/account/custom-field definition creation, propagated deletion or forced overwrite.
- Wiki, project files and SLA adapters are not implemented. Reporting settings and
  credit policies are provided by redmine_reporting when both are installed.
- Some historical detail types fail explicitly.
- HTTP writes and mapping persistence are not atomic; interrupted imports require inspection.
- Validated with SQLite only: destinations Redmine 6.1.4 and 5.1.13, sources Redmine 4.2,
  5.0 and 6.1; see the compatibility matrix.
