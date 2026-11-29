<!--
File: redmine_mirror/doc/MODULES.md

Redmine Mirror - modular project import and asynchronous replication.
SPDX-License-Identifier: GPL-2.0-or-later

This program is free software: you can redistribute it and/or modify it
under the terms of the GNU General Public License as published by the
Free Software Foundation, either version 2 of the License, or (at your
option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See LICENSE for details.

Document Mirror setup, operation, extension points or validation evidence.
-->

# Module and operation reference

How each module behaves, and how runs, logs and conflicts work. For a first setup,
follow the [configuration guide](CONFIGURATION.md).

## Connection and references

An administrator sets the source URL, the source project (identifier or ID), the source API
key and the modules (**Mirror → Synchronization configuration → Connection**).
Selecting a module also selects the modules it depends on: *Time tracking* selects
*Issues*, and both select *Users*. Saving checks the connection and loads the source
references.

- Trackers, statuses, priorities and activities come from their source APIs. The forms
  list those the project's issues and history use, plus those already mapped.
- Users are discovered in the issues, time entries and watchers the API key can read.
- **Refresh source references** asks the worker to reload them, without changing any
  mapping; the worker handles it before any queued run. Each source issue is read once,
  with all its associations, for all modules.
- The source URL and project ID are locked once saved: changing the source will
  need an explicit reset, not available yet.

Mappings belong to the project. The user table is shared by all its modules.
Local choices are the project's members, locked ones included, and existing local
references. With the *Members* module, members managers (*Manage members*, or
administrators) choose among every active or locked account, as Redmine offers them
when adding a member; other users see the members and the accounts already mapped.
A local reference that disappears stays flagged in the form until replaced.

## Users and anonymization

*Users* only resolves identities: it never creates or modifies an account, so its
imported object count is always zero.

**Anonymize** a user to remove their identity from imported data:

| Data | Result |
| --- | --- |
| Issue assignee | Unassigned |
| Issue author, history, attachments | Redmine's built-in anonymous user |
| Time entries | The **local user for anonymized time** chosen in *Time tracking*; without it, those time entries are reported as errors |
| Watchers | Not subscribed |
| User custom field values | Empty |

Anonymization covers user references only, not text content or names written in it.

**Locked users** keep the history of people who left: map a source user to their
locked local account. Without the *Members* module, it must still be a project member
(Redmine keeps memberships when an account is locked); *Members* can add it.

| Data | Locked user |
| --- | --- |
| Issue author, history, attachments | Kept |
| Issue assignee, time entries | Kept, restored through local models (the REST API refuses them) |
| Watchers | Not subscribed (a locked user receives no notification) |
| User custom field values | Not imported, with a warning (Redmine refuses them) |

## Members

Adds the source project's members to the destination project, with their own roles.
Runs before issues, so that assignees are members when issues are written. Requires
the source permission *View members* (public by default).

- Users go through *Users*; groups and roles have their own tables. Map each source
  group to an existing local group, or **Do not add this group**; map each role to a
  local role, or **Do not give this role**. Mirror creates no account, group or role.
- **Roles and groups without a mapping: Do not give them** lets you map only the roles
  that matter: the others are not given and are not counted as to map.
- The module is optional: unselect it in *Connection* to add members by hand.
- Additive: missing members and roles are added, local members and roles are kept,
  nothing is removed. A role Mirror gave and that was removed locally while the source
  still lists it is a conflict.
- Several source users or groups may map to one local member. Their own mapped roles
  are combined; each source membership keeps its correspondence. In source-wins mode,
  removing one source membership removes only its contribution: the local member stays
  while another source membership still maps to it.
- Memberships are read as a complete list, including during incremental runs, so an
  unchanged alias can retain its roles when another changes. Other modules keep their
  incremental reads.
- Locked accounts can be added. Anonymized users are not added.
- Roles inherited from a group or a parent project are not copied: they come with that
  group or project.

## Issues

Copies subject, description, tracker, status, priority, assignee, privacy, category,
version, author and dates (`created_on`, `updated_on`, `closed_on`, at the API's
precision). Issues are created and updated through the destination REST API, so
native workflows and validations apply. Author and dates are then restored through
local models: the destination must be the Redmine the worker runs on
(`MIRROR_DESTINATION_URL`). Invalid dates or unmapped authors are reported as errors in the log; with *Skip it*,
the other issues are still synchronized.

A source tracker or status mapped to **Do not import its issues** leaves those issues
out. They are logged as ignored, not as errors, and so is everything that belongs to
them in the other modules: history, time entries, attachments, watchers, custom values,
relations and parent links. A tracker or status change to or from it is left out of the
history. An issue imported earlier is kept. To keep the issues under another name, map
the tracker or status to a local one instead. Priorities must be mapped.

A locked assignee or a version that is not open (closed or locked), which the REST API
refuses, is left out of the API write and restored through local models, without a
journal. A version must belong to the project or be shared with it.

## Time entries

Copies hours, activity, date, comments, user and issue, through the REST API. The
destination API account must be allowed to log time for the mapped users. Time
logged on the project without an issue is imported too. Issues run first. Time of a
locked user is logged by the API account, then given back to that user locally.
An activity mapped to **Do not import its time entries** leaves them out, logged as
ignored.

## Categories and versions

Run before issues and create or update the local references; their correspondences
appear in the read-only **Synchronized objects** list. Categories keep their name and assignee; versions keep
name, description, status, due date and sharing.

- A missing reference blocks the import; a local change is reported as a conflict.
- A version shared from another source project and used as an issue's target version
  takes the version already imported from its owner when that version is usable here.
  Otherwise Mirror creates a project-local copy, so the project can migrate alone.
- Category sharing with subprojects (*none* or *descendants*) needs a sharing column on
  both sides, added by a patch or plugin. The source gives it through Mirror source
  (**Issue categories** shared); the destination writes it when it has the column.
- A category of another source project that the issues use (shared by a parent
  project) takes the category already imported into that parent's destination project,
  when it is shared with descendants there: import the parent first. Otherwise a copy
  with the same name is created in the project.
- Existing local objects without a correspondence are never adopted; Redmine reports
  name collisions.

## Project enumerations

For issue custom fields of the *Project enumeration* format (Project Enumerations
plugin by Smile, `redmine_smile_project_enumerations_custom_field_format`, needed on both
sides). The plugin's API serves them to their managers only: the
source runs Mirror 1.0.0-beta.36 or later and shares **Project enumerations** (Mirror
source, *View issues*).

- The module tab maps each source enumeration field to a local field of the same
  format, or ignores it with its values. The fields are those of **Issue custom
  fields**: one mapping for both modules.
- Each value of the source project is created in the destination project with its
  status (open, locked, closed), sharing and position, before the issues.
- Issue values and their history are enumeration IDs: **Issue custom fields** translates
  them through these correspondences. A value shared by a parent project takes the
  parent's imported value: import the parent first.
- Enumerations of time entry and project fields, and the *Project list value* format,
  are not imported.

## Repositories

Redmine has no repositories API: the source runs Mirror 1.0.0-beta.36 or later and
shares **Repositories** (Mirror source, *Manage repository*).

- Each source repository is recreated with its SCM, identifier, main flag, URL and
  encodings. The SCM must be enabled here (Administration → Settings → Repositories).
- **The content is not copied.** A Git repository is a path on the Redmine server: copy
  it to this server first (`git clone --mirror`, rsync), then add a **path rewrite**
  (`/var/lib/redmine/git => /srv/git`). A Subversion repository read by URL is read
  where it is; a local one is copied first (`svnadmin dump`/`load`, `svnsync`).
- **Credentials** (login and password of a remote repository) come only when the source
  administrator allows **Repository credentials** (never allowed by default, even
  before the data are chosen) and the source project shares them, and when this
  project checks **Keep the credentials**. They are never written in the source's
  access log, and are stored encrypted with this Redmine's `database_cipher_key`.
- During the run Redmine reads the revisions (**Read the revisions during the run**),
  then the links between revisions and issues are set from the source's links,
  translated into this Redmine's issues. Links Redmine derives from commit messages
  (`refs #123`) name source issue numbers: they are replaced. Revisions not read yet
  are linked at a later run.
- Repositories deleted on the source are not deleted here.

## Issue history and attachments

*Issue history* imports notes, private notes and field changes with their authors
and dates. Supported changes: simple fields, status, tracker, priority, user,
category, version and mapped custom fields. Other details (attachment and relation
changes, parent and project changes, categories or versions deleted since) are skipped:
the journal and its notes are still imported, and the execution log flags it. A journal
left empty is not imported. Unmapped statuses, trackers, priorities or users still fail
the journal. Imported journals send no notification.

*Issue attachments* copies the current files (up to the destination's maximum attachment
size, Administration → Files) with their
description, author and date. Downloads use a path built from the source URL: Mirror
never follows redirects or sends the key to a URL supplied by the source.

**File missing on the source** (module tab) decides what happens when the source answers
HTTP 404 for a file: *Retry at every synchronization* (default, the attachment is an
error), *Stop synchronizing it* (logged as ignored; a complete pass asks the source
again) or *Create a placeholder file with the same name*. A placeholder keeps links
working and says the source file was unavailable. PDFs and common image formats get
valid PDF/image content; other files get text content. If the source omits the content
type, the filename extension determines the format, with text as the fallback.
Its mapping stays provisional:
ordinary runs keep the placeholder without another download. After the source files
have been restored, use **Recover missing attachments** on the Mirror overview to
retry provisional issue and wiki files. Available originals replace their placeholders;
the recovery run first asks the source download endpoint with HEAD whether each file is
available, without transferring its content. Still missing files stay provisional for a
later recovery request. Mirror shows the remaining provisional files in the project's
**To review** tab and links to their source and local IDs; this warning remains until
the original replaces each provisional file. The warning does not claim that the file
is still absent on the source before the next explicit availability check. A recovery run also
queues recovery for configured subprojects, as ordinary synchronization does. The same choice is
available on the *Wiki* tab for wiki page attachments. Existing placeholders created
before this behavior cannot be identified reliably and require manual reimport.

Both write through local models, so the worker must share the destination's database
and attachment storage. New source journals and files are added on later runs. A journal
or file changed on the source (an edited note, a text converted differently) is updated
locally when it was not changed locally. A local change is a conflict, or overwritten in
[mirror mode](#mirror-mode). With this module selected, an imported issue is updated
locally, with the destination API account's permissions, workflow and Redmine's
validations, but without a journal nor a notification: the history comes from the source.
Other local issues it changes (closed duplicates, rescheduled followers) are journaled and
notified as usual. Without it, issues are updated through the REST API, which journals and notifies the
update as the API account.

## Issue relations

Run after issues. Keep each relation's type and delay. Endpoints are looked up in the
correspondences of every project mirrored from the same source URL, so a relation to
another project works once that project is imported.

For an endpoint not imported yet, the **Unsynchronized endpoint** option decides:

- **Ignore and log** (default): an `ignored` event in the log;
- **Add a private note**: a single private note with the relation and the remote link,
  without the target's subject. It stays in the history after the link is created.

Pending targets (`pending`) and rejected links (`blocked`) are listed in **Pending links**,
with source/local links, type, delay, reason and last check; **Overview** shows
their count. Import the target project, then rerun this one: projects never trigger
each other. A preview records nothing; an import updates the list, and removes relations
resolved or no longer returned by the source (never the imported native relations).

Cross-project relations require Redmine's *Allow cross-project issue relations*
setting on the destination. A native refusal, an ambiguous correspondence, a moved
local target or a local change blocks the run.

## Issue hierarchy

Links parents through correspondences, including parents imported by another project
from the same source. Redmine validates cycles and cross-project subtask rules.

An unimported parent is logged as `ignored` with its remote link and listed in the
**pending parents** table of **Pending links** (`pending`; `blocked` for links refused
during preflight). Import the parent's project, then rerun the child's. A local parent
change blocks the run.

## Issue watchers

Requires the source permission *View watchers list*; a response without `watchers`
blocks the run rather than meaning "no watchers". Refresh the references after enabling
it, to discover watchers who are not source project members, then map them in *Users*.

Mapped users are restored as watchers even when their current permissions no longer
allow them to see the issue or their account is locked. Anonymous mappings are skipped.
In additive mode, local subscriptions are kept and new mapped watchers added;
source removals are not propagated.
A source watcher removed locally is restored when this issue is processed again.
With Extended Watchers in extended mode, restoring a subscription can grant the
user issue visibility.

## Text formats

Issue descriptions, notes, description changes in the history and long text custom
fields with full formatting are converted to the destination's text format (global, or
per project with redmine_per_project_formatting), using the destination Redmine's own
formatters: Textile and Markdown become HTML for CKEditor, HTML becomes Textile or
Markdown otherwise, and a text already in the right format is unchanged.

- **Auto** reads each text separately, so a source that changed format over time is
  handled. A text without recognizable markup is read in the project's dominant format
  (Textile or Markdown), else as Textile.
- Issue references (`#123`, `##123`, `###123`, `<source>/issues/123`) are rewritten to
  the destination issue. A reference to an issue not imported becomes a link to the
  source server; when that issue is imported later, a rerun points it to the destination.
  Issues imported later in the same run are handled by a second pass at its end.
  References in code (`@...@`, `<pre>`, backticks) are left as written.
- Other Redmine links and macros (`[[Wiki]]`, `{{toc}}`, `attachment:`) are kept as
  written; the destination interprets them when it displays the text. Inline images
  that name an attachment (`!image.png!`) still resolve to the imported attachment.
- Converted texts are what Mirror wrote: a rerun is unchanged, and a later local edit is
  a conflict as for any other field.

## Issue custom fields

Discovery lists the fields used by the project's issues and their history.

- With a **source administrator** key, Mirror reads `/custom_fields.json`: formats,
  multiplicity and the complete lists of possible values are known and checked. A
  non-administrator key gets the same project-visible definitions when the source
  administrator and project explicitly share **Custom fields** through Mirror source.
- Otherwise, Redmine hides the definitions. The fields and their values come from the
  issues and their history; each value takes the format of the mapped local field and is
  validated before it is written; list choices are the values actually found. The module tab
  says which mode applies.

1. Create the local fields in Redmine administration and enable them on the project and
   trackers. Mirror never creates field definitions.
2. In the module tab, map each source field to a local field, or **Ignore this field**,
   and save. Formats (when known) must match. A single-value source field can go to a
   multiple destination field; a multiple source field needs a multiple destination field.
3. For list and key/value fields, map the values shown below the table and save again.
   Historical values still visible in the API are listed too.

Supported formats: string, text, integer, float, date, boolean, link, list, key/value,
user and version. User values go through *Users* (anonymized → empty). Version values
need *Project versions* and their owner project imported. Formats from other plugins
are refused.

Required fields are sent when the issue is created; later changes go through local
models with conflict checks. On the first run, an existing non-default local value is
not overwritten. A value Mirror cannot write (field not enabled for the project or the
issue's tracker, missing field or value mapping, incompatible format, invalid value) is
skipped with a warning, grouped by cause in the execution log: the issue, its time
entries and its history are still synchronized. A required destination field left
without a value makes Redmine reject the issue. An empty selection is a missing mapping; **Ignore this field**
excludes its values and history details but keeps the rest of each journal.

## Wiki

Imports the source wiki's pages into the destination project's wiki: every version
with its author, comments and date, the page creation date, parents and the current
attachments. Enable the Wiki module on the destination project first. Writes go through
local models and send no notification.

- Requires the source permissions *View wiki* and *View wiki history*. **Refresh source
  references** lists the authors of every version in *Users*.
- Local versions keep the source numbers; a version deleted on the source leaves the
  same gap. New source versions are added on later runs.
- Incremental runs read the page index, then only the pages whose version, date or
  parent changed, that the source journal reports (files attached or removed), or that
  need work on the destination. A complete pass, or a source before 1.0.0-beta.51, reads
  every page.
- Texts follow the destination format and issue references are rewritten, as for issues.
  Wiki links (`[[Page]]`) keep their titles, which are the same on both sides.
- The source start page becomes the destination's when the destination start page does
  not exist (a new project's wiki starts on "Wiki"), or in mirror mode.
- A local edit of an imported page, or a local page with the same title but no
  correspondence, is a conflict.
- The API identifies a page by its title: a page renamed on the source is imported as a
  new page, and the old one stays. The start page and page protection are not copied.

## Documents

Imports the source project's documents: title, description, category, creation date
and files with their authors, descriptions and dates. Enable the Documents module on
the destination project first. Writes go through local models and send no notification.

- Redmine has no documents REST API: the source must run Redmine Mirror 1.0.0-beta.19
  or later and share the project's documents through **Mirror source**
  ([configuration](CONFIGURATION.md#mirror-source-on-the-source-redmine)). The source
  API key needs *View documents*. Otherwise the refresh and the runs say which lock to
  open: Mirror missing, Mirror source not allowed, module disabled, Documents not
  shared, or permission missing.
- Categories are mapped to existing local document categories (Administration →
  Enumerations). **Refresh source references** lists them, and the file authors in
  *Users*. A category mapped to **Do not import its documents** leaves them out,
  logged as ignored.
- Descriptions follow the destination format and issue references are rewritten, as
  for issues.
- A local edit or deletion of an imported document is a conflict. New source files are
  added on later runs; in mirror mode, files removed on the source are removed locally.
- Custom field values are not copied.

## News

Imports the source project's news: title, summary, description, author, creation date,
comments with their authors and dates, and files. Enable the News module on the
destination project first. Writes go through local models and send no notification.

- Redmine's REST API provides news, but neither their comments nor their files: the
  source must run Redmine Mirror 1.0.0-beta.26 or later and share the project's news
  through **Mirror source**
  ([configuration](CONFIGURATION.md#mirror-source-on-the-source-redmine)). The source
  API key needs *View news*. Otherwise the refresh and the runs say which lock to open.
- **Refresh source references** lists the authors of news, comments and files in
  *Users*. An anonymized author becomes Redmine's anonymous user.
- Descriptions and comments follow the destination format and issue references are
  rewritten, as for issues.
- A local edit or deletion of an imported news item is a conflict. New comments and files
  are added on later runs, and a comment edited on the source is updated; in mirror mode,
  comments and files removed on the source are removed locally.

## Tags

Copies the current tags of imported issues, for the **Redmine Tags** plugin (RedmineUP;
tested with the Light version 2.0.8), which both Redmines need. Tags are written without saving the issue: no
journal, no notification.

- Redmine's REST API does not provide tags: the source must run Redmine Mirror
  1.0.0-beta.28 or later and share Tags through **Mirror source**
  ([configuration](CONFIGURATION.md#mirror-source-on-the-source-redmine)). The source
  API key needs *View issues*; only the issues it can see are listed.
- Tag changes need nothing more: they are journal details, imported with the history of
  the issues.
- Additive, like watchers: local tags are kept, and a tag added from the source then
  removed locally while the source still has it is a conflict. Mirror mode sets exactly
  the source tags, so tags removed on the source are removed locally.
- Names compare without case, as Redmine Tags finds them. Tags on wiki pages or contacts
  are not copied.

## Agile sprints and Agile issue data

Converts the **Scrum** plugin of the source into **redmine_agile** (PRO, for sprints) on
the destination. Enable the Agile module on the destination project.

- The Scrum plugin has no REST API: the source must run Redmine Mirror 1.0.0-beta.30 or
  later and share **Scrum sprints** through **Mirror source**
  ([configuration](CONFIGURATION.md#mirror-source-on-the-source-redmine)). The source API
  key needs *View sprint board*. A source without the Scrum plugin says so.
- **Agile sprints**: one agile sprint per Scrum sprint, with its name, description,
  dates and sharing (shared becomes *subprojects*). *Open* and *locked* sprints are open,
  *closed* ones closed, even when they hold open issues (redmine_agile would refuse it
  in its own forms). Product backlogs become sprints under their name; a backlog without
  dates takes its creation date. Of several source sprints with the same name, the first
  keeps it and the others get their source number, as does a sprint whose name a local
  sprint already holds.
- A sprint shared from another source project is included when an issue of this project
  uses it, so migrating this project alone does not leave its agile data unresolved.
- **Agile issue data**: each imported issue gets its sprint, its backlog position and
  its story points, written as agile data without journal nor notification. Story points
  come from the Scrum story points field and are rounded up to whole numbers (0.5
  becomes 1); the field itself is copied by the custom fields module. A sprint owned by
  another project but used by one of these issues is included and copied with this
  project.
- redmine_agile refuses overlapping sprints and closing a sprint that holds open
  issues; Scrum allowed both and production data has them, so these two rules are not
  applied to imported sprints. Every other redmine_agile validation applies.
- Not copied: the remaining effort history (redmine_agile has no equivalent), and the
  card colors of the source (per-issue colors are usually empty; tracker, priority and
  user colors are administration settings). Saved agile boards come with **Saved
  queries**.
- A local change of an imported sprint or of an issue's agile data is a conflict, except
  in mirror mode.

## Saved queries

Recreates the project's saved queries of issues, time entries and agile boards (the
latter with redmine_agile on both sides), through **Mirror source**: Redmine's API lists
only their names. The source API key needs *View issues*. Only public queries and those
shown to roles the account can see are shared; private queries never, the account's own
included.

- Filters, columns, sorts, grouping and board options (status columns, work-in-progress
  limits, sprint) are translated through the mappings of the other tabs (statuses,
  trackers, priorities, activities, users, roles, groups, custom fields) and the imported
  versions, categories, issues and sprints. The Scrum filter on sprints becomes the
  redmine_agile one.
- A query with a filter that cannot be translated (unmapped or ignored value, anonymized
  user, project filter with values, filter of a plugin missing here) is **not created**
  and is logged as ignored, with the reason: it would show other issues than its name
  says. Columns, sorts and groups that do not exist here are left out.
- A private query (from an older source) goes to its mapped owner, locked or
  not, and is ignored when the owner is anonymized. A query shown to roles gets the roles mapped in Members, or else the
  roles of the project that can edit it.
- A local edit or deletion of an imported query is a conflict, except in mirror mode.

## Files

Imports the files of the source project's Files module: name, description, author,
creation date, content and download count, on the project or on their version. Enable
the Files module on the destination project first. Writes go through local models and
send no notification.

- Uses Redmine's REST API: the source API key needs *View files*, and the Files module
  must be enabled on the source project. **Refresh source references** lists the file
  authors in *Users*.
- Versions are synchronized first (*Categories and versions*). A file whose version has
  no local correspondence yet, because the destination refused that version, is logged
  as ignored and imported by the next run once the version exists.
- The download count is copied when the file is imported; local downloads then add to
  it and are not a modification. Importing a file downloads it once through the API,
  which Redmine counts as one download on the source: the API offers no other way.
- A new description or version on the source updates the local file in place, without
  downloading it again. A local edit or deletion of an imported file is a conflict;
  deletions are propagated in mirror mode only.

## Synchronization and worker

**Synchronize now** queues a run; the worker processes it and the run's page shows its
progress live: the phase, each module with its state, the source objects handled out of
the total the source gives, and the log as it fills. The first run, a configuration
rewrite and **Full synchronization** read all records. Ordinary later runs read only
source changes recorded after this destination's position and retained failures; adapters
without incremental source events keep their complete pass. With *Skip it*, each object is
written as soon as it is checked, in a single pass. With *Stop*, every object is checked
first and the preflight lists every failing object, not only the first one; nothing is
written while one fails. The run log is stored one row per object.

Mirror source records a monotonic change journal with explicit deletion tombstones. Each
destination keeps its own position in it: a synchronization moves past the changes it
read, an operator preview does not, and a failed object waits in the destination retry queue. The journal
leaves out modifications of objects the source API account cannot see (private issues,
private notes, time entries); a deletion only gives the number of an object that no
longer exists. When *The source wins* is off, a source deletion is deliberately kept
locally. When it is on, deletion safety limits and
their explicit confirmation still apply.

The source keeps this journal only for projects with Mirror source settings. Its
administrator can suspend it (**Record the change journal** in the plugin settings):
destinations then receive a 404 and use their compatible mode, as without Mirror source.
Switching it, or a journal error on the source, asks the destinations concerned for a
complete pass at their next run, since the changes of that period were not recorded.

**When an object fails** (Settings → Mirror → Synchronization, for every run):

- *Skip it and synchronize the rest* (default): the failing object, and the objects that
  depend on it (its time entries, history…), are not written; everything else is. The run
  ends **Completed with errors**, and the next synchronization retries the skipped objects.
- *Stop: write nothing*: one failing object in the preflight leaves the destination
  unchanged; the run fails with the full list of errors.

Connection or configuration errors (unreachable source, invalid settings) always stop the
run.

Adding a missing mapping retries the objects that failed on it. Replacing or removing an
established mapping can affect objects imported earlier and therefore starts a complete
reconciliation.

Automatic synchronization is off by default. Intervals: 5, 15, 30, 60, 360 or 1440
minutes. The first deadline is set on save, and each finished run schedules the next:
missed deadlines do not trigger a burst. Disabling it cancels a queued automatic run,
not a running one.

The worker runs `rake redmine_mirror:tick` periodically. It needs the same database,
plugins, attachment storage and `database_cipher_key` as the web process, plus
`MIRROR_DESTINATION_URL` and `MIRROR_DESTINATION_API_KEY` in its environment. A database
lease prevents two runs of the same project, even across hosts.

On an unexpected error, the run stops, successful writes remain and the lease is released. A worker
crash can leave a run marked as running: it is not restarted, to avoid duplicate writes.
Check that the process has stopped and inspect the destination before recovering.

## History and logs

**Execution history** lists runs, filtered by status, mode, origin, module and creation
dates (user time zone, bounds included), with pagination. Each run log lists, per object,
the module, remote and local IDs with links, the action (`create`, `update`, `unchanged`,
`ignored`, `note`) and the reason, with filters and a count per module.

Logs never contain API keys or request bodies. They are kept without automatic purge.

**Synchronized objects** lists the project's persisted source/local object links,
filtered by module, source ID and local ID. Only imports create them, not operator previews;
there is nothing to configure on this page. On an imported issue,
users who can configure Mirror see a **Mirror source issue** link.

## Conflicts

Mirror stores a fingerprint of the managed fields of every imported object. When a local
value differs, the run stops at the first conflict and records it in
**Conflicts**, a Redmine query list of the project (module, remote and local IDs, reason,
status, detection and last check dates, handled by) with filters, sorting and grouping.
Its context menu resolves every selected conflict at once:

- **Take the source version**: the next run imports this object as in mirror mode: the
  local changes are replaced (a deleted object is created again), for this object only.
  The conflict is then marked resolved. The replaced local values are not kept.
- **Keep local object**: excludes this object, for this module and project only. The
  correspondence stays for dependencies; other modules (notes, attachments, watchers,
  custom fields) remain active. Each exclusion is logged.
- **Recheck after correction**: after fixing the data or the mappings, reopens the
  conflict for the next run. Fingerprints are not reset: a remaining difference blocks
  again. A successful import marks the conflict resolved.

They require *Run Mirror synchronizations and resolve conflicts* and are refused while a run
is queued or running. Viewers see the list without selection.
There is no field merge. [Mirror mode](#mirror-mode) overwrites local changes instead of
reporting them. This tracking applies to project runs (UI,
worker or `MIRROR_PROJECT_ID`), not to the standalone JSON mode.

## Mirror mode

**Settings → Mirror → Schedule → The source wins (mirror mode)** makes the destination a
copy of the source, for every selected module:

- A local change is overwritten by the source instead of being a conflict. A wiki page
  edited locally gets its source versions again; watchers and member roles become exactly
  the source ones (inherited roles excepted).
- An object deleted locally is created again.
- An object Mirror imported and the source no longer lists is deleted locally, once the
  source answers *not found* (404) for that very object. An object that moved to another
  source project, or that the source key can no longer see, is kept and logged.
- Up to 10% of a module's objects (at least 2) are deleted in a run. Beyond that, nothing
  is deleted: the run ends with errors, and **Overview** offers to synchronize again and
  confirm the deletions.
- A version still used by local issues is not deleted; the log says so.

Deleting an issue also deletes its history, files, time entries, relations and subtasks,
as in Redmine. Local objects Mirror did not import are never deleted. Without mirror
mode, Mirror adds and updates only.

## Command-line runs

### Project mode

Runs the configuration saved in the UI, with the same lease, exclusions and logs. The
source key comes from the encrypted project settings:

```sh
MIRROR_PROJECT_ID=34 MIRROR_DESTINATION_URL=https://redmine.example \
MIRROR_DESTINATION_API_KEY=... RAILS_ENV=production bundle exec rake redmine_mirror:sync
```

This previews; add `APPLY=1` to write after checking the preview.

### Standalone JSON mode

For operator imports without UI configuration. Copy `config/mirror.example.json` to a
private file and fill in URLs, projects, modules and mappings: keys are source IDs,
values are destination IDs or `"anonymous"` for a user.
`module_options.users.anonymous_user_id` sets the account for anonymized time.
Pass keys through the environment, never in the file:

```sh
MIRROR_CONFIG=/private/mirror.json MIRROR_SOURCE_API_KEY=... MIRROR_DESTINATION_API_KEY=... \
  RAILS_ENV=production bundle exec rake redmine_mirror:sync
```

Add `APPLY=1` to write; the task previews everything again first. Correspondences are
tied to both URLs and projects: keep the URLs stable to resume without duplicates. The
lock is a local file, so run it on one host only. `allow_http: true` is for disposable
development environments.

## Limits

- One way only, from source to destination. Deletions are propagated in mirror mode only.
- Not a backup: data hidden from the source API key, instance configuration, accounts,
  roles and custom field definitions are not copied.
- SLA and Reporting adapters are not implemented yet.
- Document custom field values are not copied.
- HTTPS with certificate checks is required; HTTP redirects are never followed.
- No transaction across API calls: an error keeps earlier writes, and an interruption
  between a creation and its correspondence can create a duplicate on resume. Inspect
  the destination before rerunning an uncertain write. No automatic HTTP retry.
- A concurrent edit after preflight can still be overwritten: the APIs offer no atomic
  version check.
- The checks before writing cover mappings and conflicts but cannot guarantee that every
  write is accepted.
