# Foundations review (Sprints 1–2)

Written by the architect on 2026-11-30, at `sprint-02` commit `87e9e6c`.

It judges what Sprints 1 and 2 built against everything `docs/requirements.md`
plans for later, and looks for decisions that get expensive to change once more
features and real data depend on them. It does not design the sync engine, the
map or the reports. Those get their own passes.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [What is sound and should stay](#3-what-is-sound-and-should-stay)
4. [Findings, ranked by the cost of fixing them later](#4-findings-ranked-by-the-cost-of-fixing-them-later)
5. [Area by area](#5-area-by-area)
6. [Can the model carry the later requirements?](#6-can-the-model-carry-the-later-requirements)
7. [Architecture decisions to record](#7-architecture-decisions-to-record)
8. [Decisions for the owner](#8-decisions-for-the-owner)
9. [Proposed backlog changes](#9-proposed-backlog-changes)
10. [Not recommended](#10-not-recommended)

## 1. Verdict

**The foundations are sound for a single phone, and nothing built so far has to
be thrown away. They are not yet ready for sync, and the gaps are cheap to
close now and expensive after Sprint 3.**

The parts that are hardest to change later are right: UUID ids, soft deletes on
every table, UTC timestamps and date-only dates stored as sortable text, a
stable `practiceKey` across plan versions, a pure domain layer, an injected
clock and user, and a migration that was proven safe at every step.

Three things are missing, and they share a cause: the code was written for one
writer on one phone.

- Every repository writes to the database in its own way, and only log entry
  edits are recorded as changes. Sync, roles and "who changed what" all need
  one place that every write passes through.
- The app has one identity, a per-install `local:<uuid>`, doing the work of
  three: the person, the phone and (later) the member.
- Some stored values are worked out from other rows (an entry's plan version, a
  version's number and status), and Sprint 3's planned tables put per-phone
  state (upload state, file paths) in rows that will be shared.

None of these needs the sync design to fix. Each is a small story before
Sprint 3's schema (S03-7) is built. After Sprint 3, the same fixes touch the
map, photo and document code as well, with real photos on the owner's phone.

One finding is outside the code and urgent in a different way: the app's
identity on the phone (its application id and signing key) is still a
placeholder, and changing either later strands the owner's data, because there
is no export yet.

## 2. What was checked

- Read in full: `CLAUDE.md`, `docs/requirements.md`, every table, the
  database class, every repository, the import service, the file store and
  the other platform adapters, the providers, the app shell and router, and
  the Android build files and CI workflow.
- Read in part: the domain rules that carry the plan, year and entry logic
  (`plan_rules`, `entry_rules`, `dashboard`, `practice_progress`, `advice`,
  `entry_validation`), the data files' headers and their parsers' version
  and link checks, the feature folders' imports (not each screen), and the
  backlogs' schema stories and open questions (S02-5, S02-12, S02-14, S03-7,
  S03-19, Q1 to Q90).
- Read on other branches: S02-17's `core/domain/schedule.dart` on
  `dev/s02-17` (`33d9c3f`). It is pure Dart over the existing domain models
  and needs nothing from this review. S02-12 is being built elsewhere; this
  review works from its acceptance criteria.
- Work in progress at this commit (S02-3 and S02-19 batch 2) is treated as
  such. `flutter analyze` reports 2 lints, both in in-progress test files
  (`plan_input_test.dart:65`, `validation_table_test.dart:259`).
- Ran `flutter test` twice, in UTC and with `TZ=America/Chicago`. Both runs
  gave the same result: 1,244 tests pass and 12 fail. All 12 are older tests
  of rules that S02-19 batch 2 is turning from blocks into advice (a plan
  with no activities, an activity with no practice, an entry in a year
  outside the plan), so they belong to the work in progress, not to this
  review.
- Read drift 2.35.4's and drift_flutter 0.3.1's sources for how the database
  is opened and upgraded.
- Two throwaway experiments outside the repo, described in F5 and F7.

File references are to `app/lib/` unless they start with another folder.

## 3. What is sound and should stay

These choices are the expensive ones, and they are right. Later work should
build on them, not revisit them.

| Choice | Where | Why it holds up |
| --- | --- | --- |
| UUID v4 text ids, made on the phone | `core/data/repositories/stamped_repository.dart:16` | Two phones can create rows offline without clashing (SYN-3). |
| Common columns on every table | `core/data/tables/common.dart` | Who and when (USR-6), and deletes that can sync. |
| No hard deletes anywhere | no `DELETE` in `lib/` | Tombstones are what a merge needs. |
| No UNIQUE constraints on shared tables | all tables except `local_settings.key` | A merge can never fail on a uniqueness clash. Keep it that way. |
| Instants as ISO-8601 UTC text with milliseconds | `app/build.yaml:11`, `stampTime` | Readable in a change file, sortable as text, the same on every phone. |
| Dates as `YYYY-MM-DD` text, read as `DateTime.utc` | `core/data/converters.dart:50` | A work date never moves with the time zone. |
| `practiceKey` separate from the row id | `tables/planned_practices.dart:19`, `tables/log_entries.dart:23` | PLN-8, and it also carries `practice_completions`, reminders and (Sprint 3) map features across versions. |
| Enums stored by name, money in cents | tables, `log_entries.cost_cents` | Readable and stable on the wire. |
| Domain layer with no Flutter or Drift imports | `core/domain/` imports only itself. `test/core/domain/no_flutter_imports_test.dart` guards the Flutter half | The same rules can run in a report builder, a background task or a merge test. |
| Injected clock and user | `core/data/providers.dart:35`, `stamped_repository.dart:32` | Every time-dependent rule is testable. `DateTime.now()` appears once in `lib/`. |
| Platform services behind interfaces | `DocumentStore`, `PlanFilePicker`, `DocumentOpener`, `LinkOpener`, `NetworkCheck` | Widget tests need no device; Drive, GPS and the camera can follow the same pattern. |
| File paths relative to the app folder | `core/data/document_store.dart:52` | A backup restores on another phone (SYN-10). |
| The picked file's name is never used as a path | `core/data/plan_file_picker.dart:5`, `plan_import_service.dart:51` | Untrusted input stays out of the file system. |
| Drift `make-migrations`, schema dumps and generated tests committed | `app/drift_schemas/`, `app/test/drift/` | Each upgrade is tested against the real old schema. |
| Upgrade in one transaction with a foreign key check | `core/data/database.dart:71` | A failed upgrade leaves the old file untouched (see F8). |
| Data files with a source, a date and a strict parser | `app/assets/catalog/`, `core/catalog/` | A bad file fails loudly, and the parsers are pure Dart, so `tool/` reuses them. |
| Multi-step writes in a service, in one transaction | `core/data/plan_import_service.dart` | The pattern for surveys that create entries (CEN-8) and for photos. |

## 4. Findings, ranked by the cost of fixing them later

Each finding says what it is, why it matters, the change, and the cost now
against the cost later. "Sprint 3 foundation batch" means: built first in
Sprint 3, before S03-7.

### F1. There is no single write path, and change recording is partial

**What.** Seven repositories write to shared tables with about 26 hand-built
`insert` and `update` statements
(`core/data/repositories/*.dart`). Each stamps `updated_at` itself. Only two
methods record what changed: `LogEntryRepository.update`
(`log_entry_repository.dart:213`–`281`) and `softDelete` (`:287`). Everything
else replaces the whole row and leaves no trace of which fields changed:
properties (`property_repository.dart:172`), plan versions, practices, plan
files, done marks, documents and reminders. Creating a row records nothing.

The `changes` table (`tables/changes.dart`) has no device, no property and no
order of its own: `ChangeRecorder.changesFor` orders by `created_at` and then
by a random id (`change_recorder.dart:82`), so two changes in the same
millisecond come back in either order.

**Why it matters.**

- SYN-3 and SYN-4 need every change to every shared row, by field, with the
  earlier value kept. The requirements' data model says so: "a per-field
  timestamp the sync engine uses to merge", and a Change entity with
  "timestamp, device, table, row, field, new value, author".
- The Owner, Editor and Viewer roles are "enforced by the app". Without one
  write path, that check has to be added in every repository method.
- Sprint 3 adds at least three more repositories (map features, photos,
  receipts) and Sprint 2's S02-12 adds the largest write methods so far
  (`startEdit`, `saveEdit`, `discardEdit`). The backlog already plans for
  them to skip change recording (S03-7's notes, Q71).

What is *not* at risk is the data. Rows have ids and stamps, so a starting
snapshot can always be built when sync is first turned on (SYN-11 needs that
anyway). What gets expensive is the code: every write method written before
the single path exists has to be reopened, and its tests with it.

**Recommendation.** One story, first in Sprint 3 (S03-21 in section 9):

1. A **write path** in `core/data/` that every write to a shared table uses:
   insert, update and soft delete. It stamps the common columns, compares the
   old and new row, writes only when something differs, and hands the change
   (table, row id, property id, fields before and after, stamp) to a
   `ChangeSink`. Repositories stop calling `db.update(...)` and
   `db.into(...)` on shared tables. A test scans `lib/` to keep it that way,
   as S02-5 AC10's test already does for `changes`.
2. A **table registry**: for each table, whether it is shared or local to the
   phone, how to find a row's property, and for each column whether it is
   shared, local, derived or set once (F3, F4), plus the groups of columns
   that must change together (F5). This is data the sync pass will read. It
   also drives the write path.
3. Today's sink writes `changes` rows exactly as now, for the tables that
   have history turned on (log entries). The sync pass adds its own sink. No
   wire format is decided here.
4. In S03-7's migration, `changes` gains `device_id`, `seq` (a counter per
   phone that only goes up) and `property_id`. History then has a true
   order, each property's changes can be picked out without a join, and the
   sync engine gets its "uploaded up to here" cursor (SYN-6, NFR-4).

**Cost.** Now: one plumbing story over about 35 write statements (once
S02-12 lands), with behaviour unchanged, so existing tests are the safety
net. After Sprint 3: the same over roughly twice the code, plus the photo and
map repositories' tests, plus re-checking those stories. After the census and
reports sprints: a refactor of the whole data layer, which is what the owner
asked to avoid.

### F2. One id stands for the person, the phone and the member

**What.** `created_by` and `updated_by` hold the per-install id
`local:<uuid>` (`local_settings_repository.dart:29`–`49`, Q8). The app shows
"You" when a row's id equals this install's, and "Another user" otherwise
(Q29). `reminders.owner_id` holds the same id (`tables/reminders.dart:17`).
There is no device id anywhere in `lib/`.

**Why it matters.**

- **Sign-in (USR-3).** If signing in changes the current user id to a Google
  account, every earlier row turns into "Another user", and the user's own
  reminders disappear, because `watchForProperty` filters on `owner_id`
  (`reminder_repository.dart:173`). Fixing that by rewriting old rows would
  touch every table and, with sync on, send every row to every phone.
- **Two phones, one person.** The owner's second phone has a different
  `local:` id. Without a mapping, half of their own entries read "Another
  user".
- **Device streams (SYN-3).** "One stream per device" needs a device id that
  is unique per install. If the user id doubles as the device id, a restored
  phone breaks it: Android's Auto Backup is on by default (the manifest sets
  no `allowBackup`, `app/android/app/src/main/AndroidManifest.xml`), and the
  database sits in the backed-up app folder (drift_flutter's default,
  `getApplicationDocumentsDirectory`). A new phone restored from backup, or a
  SYN-10 restore, starts with the old phone's ids. Two phones would then
  write the same stream.

**Recommendation.** Decide the identity model now. It needs almost no code.

1. `created_by`, `updated_by` and `owner_id` hold an **actor id** that never
   changes and is never rewritten. Today's `local:<uuid>` is the first actor
   id. Signing in does not replace it; it links it to an account.
2. Members come later as a table per property (USR-4), with a list of the
   actor ids that are that person. "You" becomes "an actor id of the current
   member". No row is ever re-stamped.
3. A separate **device id**, created on first start and kept in a small
   file that Android's backup rules leave out, with a copy in
   `local_settings`. If the two differ at start, the database came from
   another phone or an older backup: make a new device id and keep the actor
   id. This goes in the Sprint 3 foundation batch (S03-22), because
   `changes.device_id` (F1) needs it.
4. Limit Auto Backup to the database file. Google caps a backup at 25 MB
   and skips it entirely when the app's data is larger, which one plan PDF
   can cause. With only the database, a restore always brings back every
   row. Attached files show as missing, which the app already handles
   (`DocumentOpenResult.fileNotFound`). See decision O4.

**Cost.** Now: one decision recorded, and a small story for the device id.
After sync ships with the current model: a rewrite of the author columns on
every table and every `changes` row, pushed through sync to every phone, or
permanent "Another user" labels on the owner's own work.

### F3. Per-phone state is planned into rows that will be shared

**What.** S03-7 (Todo) puts these in the `photos` table: `upload_state`,
`gallery_copy`, `original_path`, `display_path` and `display_size_bytes`. It
adds `gallery_copy` to `documents`, which already has `local_path`
(`tables/documents.dart:28`). All of these describe one phone: whether *this*
phone has uploaded the file, has the original, has made a display copy, or
saved a copy to *its* gallery.

**Why it matters.** PHO-3 says the original lives in Drive and the phone
keeps a smaller copy. So after sync, phone B has a photo row whose
`upload_state` must not be `queued` (B has nothing to upload), whose
`display_path` points to a file B may not have, and whose `gallery_copy`
describes phone A's gallery. Either the columns sync and lie, or the sync
engine needs special cases per column, or the table is split after real
photos exist. The split means a table rebuild, a data move and a rewrite of
the photo repository and its tests.

**Recommendation.** Change S03-7 before it is built (text only, section 9):

- `photos` and `documents` keep what is true on every phone: identity, name,
  type, size, content hash, EXIF values, caption, `include_in_report`,
  `origin`, `position`, and `drive_file_id`.
- A new **local** table, `file_states` (never synced, like
  `local_settings`), holds one row per file on this phone: which file,
  whether the original and the display copy are present, the display copy's
  size, `upload_state` and `gallery_copy`. No row means this phone has
  nothing for that file yet.
- Paths are not stored. They are worked out from the kind, the property id,
  the row id and the extension (F7). `documents.local_path` stays for now
  and is marked derived in the registry.

**Cost.** Now: an edit to a story that hasn't started. After Sprint 3: a
migration on a table with real photos, and rework of S03-15 to S03-18.

### F4. Values worked out from other rows are stored and stamped like edits

**What.**

- `log_entries.plan_version_id` is worked out from the property, the start
  date and the versions' effective dates (`log_entry_repository.dart:63`,
  `:81`, `:225`). S02-12 AC8 then rewrites it on every later entry when a
  new version is saved, **stamps `updated_at` and `updated_by`**, and writes
  a `changes` row for each.
- `plan_versions.version_number` is "highest plus one" on this phone
  (`plan_repository.dart:75`–`93`). `status` (one `active` per property) and
  `effective_to` (the day before the next version starts) are set by hand in
  `activateDraft` (`:429`) and, per S02-12 AC7, in `saveEdit`.
- `plan_documents.position` and `planned_practices.sort_order` are kept
  "1 to n" by rewriting several rows (`plan_document_repository.dart:190`).

**Why it matters.**

- Already in Sprint 2: S02-14 AC2 shows "Last changed by You on …" whenever
  `updated_at` differs from `created_at`. After any plan change saved as a
  new version, every entry dated after it will say the user changed it on
  the day the plan was saved, although nobody touched it. Entries are
  evidence (LOG-14), so this is misleading where it matters most.
- With sync: phone B, offline, logs an entry dated after a version phone A
  just saved. B stamps the old version. After the merge the entry points to
  the wrong version, PLN-7's "work logged" test (Q25) gives the wrong answer,
  and nothing corrects it. Two phones can also each create "version 2", or
  leave two `active` versions.
- A plan change that moves 1,000 entries would upload 1,000 changes that
  carry no information, each able to collide with a real edit made offline.

The read side is already tolerant, which is good: `versionInEffectOn` picks
the highest number when versions overlap (`core/domain/plan_rules.dart:167`),
and lists order by position, then creation time, then id.

**Recommendation.**

1. Treat these as **derived**: worked out by one function each, never merged,
   and never shown as a user's edit.
   - A pure function in `core/domain/` gives each saved version its number,
     status and `effective_to` from the set of versions (ordered by
     `effective_from`, then `created_at`, then id). `saveEdit` and
     `activateDraft` call it. The sync engine will call it after a merge.
   - One repository method, `reassignEntryVersions(propertyId)`, sets
     `plan_version_id` on every entry of the property from its date. It
     changes neither `updated_at` nor `updated_by`, and writes no `changes`
     rows. `saveEdit` calls it, and `add` and `update` apply the same rule
     to their one entry.
2. Change S02-12 AC8 and S02-5 AC6 accordingly (section 9). S02-12 is being
   built now, so this is the cheap moment.

**Cost.** Now: a small change to a story in progress and to two tests. After
S02-14 ships: a visible behaviour change and a data fix for entries already
wrongly marked as changed. After sync: wrong versions on entries with no way
to tell which are wrong.

### F5. Field-by-field merge will collide with the CHECK constraints

**What.** SYN-4 merges field by field. The schema has constraints that span
columns, for example `end_date >= start_date` and "same year"
(`tables/log_entries.dart:59`), "both or neither" of the report due month
and day (`tables/properties.dart:60`), the frequency kind and count
(`tables/planned_practices.dart:61`), and the reminder rule columns
(`tables/reminders.dart:41`). S03-7 adds many more for photos.

**Why it matters.** Two edits that are each valid can merge into a row the
database refuses. A throwaway SQLite script
(`merge_check.py`, not in the repo) confirmed it with the real constraints: a
range of Mar 10–20, phone A sets the end to Mar 12, phone B sets the start to
Mar 15, and applying both fails with `CHECK constraint failed: end_date >=
start_date`. One refused row can stop a whole sync.

The same applies to rules that block in the form but have no CHECK, such as
wildlife acres above total acres (PLN-14).

A second, related point: `changes.field` holds SQL column names, and enums
are stored by name. Once change files leave the phone, **table names, column
names and enum names are a wire format**. Renaming one breaks phones on an
older version.

**Recommendation.**

1. Record, in F1's registry, the groups of columns that change together. The
   merge then treats a group as one field. From today's schema:
   - `log_entries`: start and end date;
   - `properties`: report due month and day; county, FIPS and the four
     district columns; ecoregion name and key; total and wildlife acres;
   - `plan_versions`: preparer and `prepared_by_owner`; start and end year;
   - `planned_practices`: frequency kind and count; window start and end
     month; target amount and unit;
   - `reminders`: rule kind, weekdays and day of month.
2. Keep the CHECKs. They are a cheap backstop, and with groups they hold
   under merge. Add CHECKs only for things that are true whoever writes the
   row and whenever (never "not in the future").
3. Adopt the rule: shared tables, columns and enum values are never renamed
   or given a new meaning. Add a new one and stop using the old.

**Cost.** Now: a list in code and a rule in the decisions. Later: found one
failed sync at a time, on the owner's data.

### F6. The app's identity on the phone is a placeholder, and there is no way out

**What.** The application id is `com.wildlifeplantracker.app`, "placeholder
until the owner picks one" (`app/android/app/build.gradle.kts`, CLAUDE.md).
Releases are debug builds signed with a debug key that is committed to the
repository (`app/android/keystores/debug.keystore`; CI runs
`flutter build apk --debug`). v0.1.0 is already on the owner's phone. There
is no export or restore (SYN-10 comes with the sync sprint).

**Why it matters.**

- Android treats a new application id as a different app, and refuses to
  install over an app signed with a different key. Either change means a
  fresh install with an empty database. Every week of real entries makes
  that worse, and the requirements say the app "must never lose an entry".
- The debug key is public. Anyone can build an APK that, once installed,
  replaces the owner's app and reads its data. For a personal sideload that
  is a small risk, but it is the wrong key to carry into shared use
  (phase 2).
- Debug builds are slow and can't show whether NFR-3's timings are met.

**Recommendation.** See decisions O1 to O3.

1. The owner picks the final application id and creates a release key now
   (kept as a GitHub Actions secret, never in the repo). CI builds a signed
   release APK from v0.2.0 on.
2. Bring a small part of SYN-10 forward to Sprint 3: "Export a backup" (a
   zip of the database and the files, through the share sheet) and
   "Restore". It is the only safe way across the key change, and the safety
   net under every later migration.
3. Until both exist, the owner should know that the v0.1.0 data can't be
   carried across.

**Cost.** Now: an hour of the owner's time, a CI change, a small export
story, and one reinstall while there is little data. Later: the same, with a
year of entries and photos at stake, for every person using the app.

### F7. Files: paths are trusted, documents have no hash, and there is one store per feature

**What.**

- `LocalDocumentStore.absolutePath` joins the app folder with whatever
  `local_path` it is given (`core/data/document_store.dart:84`), and
  `delete` removes that file (`:78`). Today the value only ever comes from
  the store's own `save`. A throwaway script with the same join confirmed
  that `wildlife_plan_tracker.sqlite` resolves to the database itself, and
  `../shared_prefs/x.xml` to a file outside the folder. The database and the
  `documents/` folder share one parent.
- `documents` has no content hash (`tables/documents.dart`). S03-7 gives
  `photos` one.
- The MIME type comes from the file's extension, not its content
  (`plan_import_service.dart:485`).
- A crash between copying a file and saving its row leaves a file with no
  row. Nothing sweeps them up. (S03-15 AC10 plans a start-up sweep for
  photos only.)
- `DocumentStore` is shaped for plan files. Sprint 3 will need the same for
  photos, display copies and receipts, and later for reports and backups.

**Why it matters.** With sync and with restore, rows arrive from outside:
from a shared Drive folder that an Editor can write to, or from a zip. A
`local_path` in such a row is untrusted input, and today it would be used to
open or delete a file. Without a hash the sync engine can't tell whether an
upload finished, whether a download is intact, or whether two phones attached
the same file. Reports (RPT-2 section 8) will read attached PDFs and images,
so a file's real type matters there too.

**Recommendation.** In the Sprint 3 foundation batch (S03-23), before
S03-15:

1. One `FileStore` for every kind of file. It takes a kind, a property id, a
   row id and an extension, checks each (UUID shape, extension from the
   allowed list) and builds the path itself. Nothing passes it a path.
2. `documents.content_hash` (SHA-256, nullable) in S03-7, filled for new
   files and for old ones by a background pass, not in the migration.
3. One start-up sweep for all kinds: files with no row, and rows whose files
   are past their 30 days (Q63).
4. Later readers of file content (reports, text extraction, KML and zip
   import) treat every file as untrusted: a size limit, failures caught per
   file, and zip entries checked against path tricks.

**Cost.** Now: one small story and one column. Later: a security fix under
time pressure, and a second file store to merge.

### F8. Migrations: the pattern is safe; a few additions make it repeatable

**What is right.** `core/data/database.dart:71`–`84` turns foreign keys off
outside the transaction, runs every step and the foreign key check in one
transaction, and lets `beforeOpen` turn them back on. Steps use the
versioned schema objects (`Schema2`), not today's table classes, so an old
step never changes when the tables do. QA stopped the upgrade at each of its
38 statements and after simulated crashes, and tried 5,000 entries (S02-5,
round 3). Drift refuses to open a file from a newer version
(`runMigrationSteps` throws on a downgrade), which is the safe failure.

**What is missing for v3 and beyond, on real data.**

1. **No copy of the file before an upgrade.** The transaction protects
   against a crash, not against a step that commits a wrong result.
2. **Steps that create rows use random ids** (`database.dart:107`). That was
   harmless for v1 to v2, because no two phones shared data. Once phones
   sync, the same step run on two phones would create the same logical row
   twice.
3. **A failed open has no screen.** `databaseProvider`
   (`core/data/providers.dart:28`) is created lazily, so a failed upgrade or
   a newer file shows up as a separate error on each screen, with no
   explanation and no way to get the data out.
4. **The interruption tests are written for v1 to v2**
   (`test/drift/app_database/migration_recheck_qa_test.dart`, 1,245 lines).
   v3 needs the same proof, and so does the jump from v1 straight to v3.
5. **One unreadable value breaks whole screens.** A date that isn't
   `YYYY-MM-DD`, a list that isn't JSON or an unknown enum name makes the
   converter throw (`core/data/converters.dart:76`), and the whole query
   fails. The app's own writes can't produce these. Sync, restore and a
   future migration bug can.

**Recommendation.** Add to S03-7 (section 9):

1. Before an upgrade, copy the database with `VACUUM INTO` to
   `<name>.v<old version>.bak` in the same folder, and keep the newest one.
2. A rule: a migration step that creates rows derives their ids from the
   rows it reads (UUID v5), and never does file or network work. Slow
   backfills run after the database opens.
3. A start-up gate: open the database before the first screen. On failure
   show one screen with the reason ("This data was saved by a newer version
   of the app. Update the app." or the error), and a button to share the
   database file.
4. Move QA's stop-at-every-statement and crash-copy checks into a helper
   that takes a version pair, and run it for 2→3 and 1→3.
5. A format CHECK on `log_entries`' two date columns
   (`GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'`), since S03-7
   rebuilds that table anyway, so a malformed date is refused at the door.
   `plan_versions`' dates get the same when that table is next rebuilt.
6. Keep one schema change per sprint, as S02-5 and S03-7 already do.

**Cost.** Now: a few criteria added to a story that is already a migration.
Later: the first bad migration on real data has no undo.

### F9. Blocking validations are only enforced in the forms

**What.** NFR-15's blocking rules live in `core/domain/` as pure functions
(`entry_validation.dart`, `plan_input.dart`, `property_input.dart`,
`number_input.dart`, `text_input.dart`) and are called by the forms.
Repositories don't call them. `LogEntryRepository.add` accepts a date in the
future or a negative amount; only the two date CHECKs stop anything.
`ReminderFields.check()` (`reminder_repository.dart:43`) is the one place a
repository checks its input.

**Why it matters.** Later writers are not forms: a survey that creates its
entry (CEN-8), one-tap logging from a reminder (LOG-4), KML import (MAP-7),
"start from last year's report" (RPT-10), restore (SYN-10). Each would have
to remember the rules, or invalid data gets in.

**Recommendation.** In F1's write path story: each `…Fields` class gets a
`validate()` that runs the same domain rules, and `add` and `update` call it
(as `ReminderFields.check()` does). Applying changes from another phone does
*not* run them, since they were checked where they were made and some depend
on "today"; it relies on the CHECKs and the column groups (F5). Advice is
never checked below the screens, because it never blocks.

**Cost.** Now: small, inside a story that touches the same methods. Later:
one fix per new writer, found by bad data.

### F10. Shared state lives inside feature folders

**What.** `features/plan/` is imported 22 times by other features and
`features/properties/` 12 times. What they share is not plan or property
screens: `features/plan/year_providers.dart` (today's date, the selected
year, the dashboard and plan providers), `features/properties/current_property.dart`
(the current property), and widgets such as `notice_banner.dart` and
`advice_view.dart`. `features/import/` also imports `features/home/`.
`core/data/` mixes the database with platform adapters that import Flutter
plugins (`link_opener.dart`, `plan_file_picker.dart`, `document_opener.dart`,
`network_check.dart`).

Today's routes carry no property: `/log/new?practiceKey=…`
(`app_routes.dart:50`) means "for whichever property is current". Sprint 3's
notifications are per property (Q31), and S03-5 AC8 already puts
`propertyId` in the agenda and Home routes. Its practice chore opens the log
form, whose route has none.

**Why it matters.** The map, photos, schedule, census, reports and settings
all need the current property, the year and the plan providers. Each will
import two unrelated feature folders, and the folders stop meaning anything.
A route that acts on "the current property" is only safe when the user got
there by tapping through the app. A chore notification for property B, tapped
while property A is current, must not open A's log form.

**Recommendation.** One mechanical commit at the start of Sprint 3 (S03-24),
with no behaviour change:

- `lib/core/app/` for app-wide state: current property, today, selected
  year, the plan and dashboard providers;
- `lib/core/widgets/` (or `features/shared/`) for widgets used by several
  features;
- `lib/core/platform/` for the adapters now in `core/data/`, and for
  Sprint 3's location, camera, gallery and notification services;
- a rule, checked by a test like the domain's import test: a feature imports
  `core/` and its own folder, not another feature;
- every route that can be opened from outside the app (a notification now,
  a shared link later) names its property, as S03-5 AC8's `propertyId` does,
  and opening it switches the current property first. That includes the log
  form's route.

**Cost.** Now: moving about ten files and fixing imports. After four more
features: the reshuffle the owner wants to avoid.

### F11. Time: CI only runs in UTC, and "today" is read once

**What.**

- CI runs tests only in UTC, where local time equals UTC
  (`.github/workflows/ci.yml`). For this review the whole suite was also run
  with `TZ=America/Chicago`, and it gave the same result as in UTC, so the
  code is clean today. Nothing keeps it that way: a test written with a
  mid-day clock passes in any zone, and CI would not notice a rule that
  reads the UTC date where it means the local one.
- `yearDashboardProvider` and `yearPlanProvider` read the clock once when
  built (`features/plan/year_providers.dart:106`, `:130`), and
  `selectedYearProvider` once per app run. An app left open over midnight,
  or over New Year, keeps yesterday's "today" until something else changes.
- `core/domain/entry_list.dart:88` calls `createdAt.toLocal()` inside the
  domain, so the result depends on the machine's time zone and a test can't
  set it.

**Why it matters.** The year boundary decides the "Late" chip (LOG-8), which
year an entry counts in, and the 3-of-7 warning. In Texas, 6 pm on Dec 31 is
already Jan 1 in UTC. Sprint 3's reminders are all about local times, and
S03-5 AC7 already plans a `TZ=America/Chicago` run for one test.

The storage design is right and needs no change: instants in UTC, work dates
with no time, clock times as minutes after midnight (`reminders.time_of_day`).
The app uses the phone's zone, not a fixed "Texas" zone, which is also right:
Texas has two (El Paso and Hudspeth counties are on Mountain time).

**Recommendation.**

1. CI runs the whole suite a second time with `TZ=America/Chicago` (a
   change to `.github/workflows/ci.yml`, now).
2. One `todayProvider` in `core/app/` that updates on resume and at local
   midnight; the providers above watch it (with S03-24).
3. Domain functions take local values or a converter as a parameter, and
   never call `toLocal()` or `DateTime.now()`. Add both to the domain's
   import guard test.
4. Record the convention (decision D2): a time of day is a date plus minutes
   after midnight, never an instant. Census start and end times (CEN-3) and
   photo times follow it.

**Cost.** Now: one CI line and a small provider. Later: date bugs that only
show on a phone, in the evening, at the end of the year.

### F12. Data files: "version" means two things, and property rows copy the directory

**What.**

- `references.json`'s `version` is the file format: the parser accepts only
  1 (`core/catalog/references.dart:64`, `:94`). In `practices.json`,
  `counties.json` and `ecoregions.json` it is the data's revision
  (`practices.json` is at 2), and any positive number is accepted.
- A property stores a copy of its district's name, website, phone and
  address (`tables/properties.dart:23`–`28`), taken when the county was
  picked. Q38 says they change only by picking a county.

**Why it matters.** CAD-4 (Next) refreshes the directory from GitHub with no
app release. An old app will then download a newer file. It must be able to
tell "newer data, same shape" (use it) from "a shape I can't read" (keep the
bundled file). And a corrected phone number in a refreshed directory never
reaches a property that copied the old one.

**Recommendation.**

1. Every data file gets two fields: `format` (the parser refuses anything
   but the number it knows) and `version` (the data's revision, which only
   goes up; the app uses the higher of the bundled and the downloaded file).
   Do it with the next change to each file. S02-3 is touching
   `practices.json` now.
2. Keys are permanent: catalog keys, ecoregion keys (already decided, Q79),
   reference ids and FIPS codes. An entry is retired, never renamed or
   removed, because plans store `catalog_key` and properties store
   `ecoregion_key` and `county_fips`.
3. When a property has a `county_fips`, show the district's details from the
   directory, and use the stored copy only when the directory has none.
   Mark the district columns as derived in the registry. (Design it with
   CAD-4; nothing to build now.)
4. CAD-4 itself, when it comes: HTTPS only, a size limit, the same strict
   parser, and the bundled file as the fallback. The parsers already refuse
   non-web links (`county_directory.dart:166`, `references.dart:157`), which
   matters once the data comes from the network.

**Cost.** Now: one field per file. After CAD-4 ships: old apps in the field
that can't tell a new format from new data.

### F13. Rows with a natural key get random ids

**What.** A done mark is "this practice, this property, this year"
(`tables/practice_completions.dart`), and a plan file link is "this version,
this document" (`tables/plan_documents.dart`). Both get random ids. Undoing
and re-marking creates a new row each time
(`completion_repository.dart:27`–`55`).

**Why it matters.** Two phones marking the same practice done create two
rows. The reads cope (any live row means done, and undo removes all), so
nothing breaks, but the merge can't see that the rows are the same thing,
and an undo on one phone racing a mark on the other is settled by chance.

**Recommendation.** For rows that are fully named by other ids, derive the
id from them (UUID v5 of the parts), and make "mark again" clear
`deleted_at` on the same row instead of adding one. Do it for
`practice_completions` in the Sprint 3 foundation batch, and apply the rule
to new link tables. `plan_documents` can stay as it is: only an Owner edits
a plan.

**Cost.** Now: one method and its tests. Later: a data migration that merges
duplicate rows.

## 5. Area by area

### 5.1 Data model and schema

**Tables, ids, timestamps, soft delete.** Sound (section 3). Details:

- `changes` and `local_settings` carry `updated_*` and `deleted_at` they
  don't need. Harmless.
- Timestamps sort as text only because every write goes through `stampTime`.
  F1's write path makes that a guarantee instead of a habit.
- Soft deletes cascade by hand with one shared timestamp (a draft and its
  practices, `plan_repository.dart:392`; Q63 for an entry's photos). Record
  that as the rule (decision D3): LOG-10's restore can then find exactly the
  rows that were deleted together.
- Plan files are deleted from disk as soon as nothing links them
  (`plan_import_service.dart:255`), while Q63 keeps photo files for 30 days.
  Both are fine; F7's sweep should own both.

**Foreign keys and CHECKs.** Foreign keys are on (`database.dart:55`) and,
because rows are never hard-deleted, a merge can't orphan a child.
`documents.log_entry_id` becomes a real key in S03-7. `practice_key` can't
be a foreign key (it isn't unique), and that is right. CHECKs: see F5.

**The plan version model.**

- *Carry-over (PLN-8).* Right. Entries, done marks, reminders and map
  features all point at the key. PLN-10's "what changed" and IMP-7 fall out
  of comparing versions by key.
- *Effective dates.* Inclusive date-only values, with overlaps settled by
  the highest version number. Sound. `effective_to`, `status` and
  `version_number` are derived (F4).
- *Drafts.* A draft is a row in the same tables, told apart by `status` and,
  after S02-12, by `based_on_version_id`. Simple, and it keeps the wizard
  resumable (IMP-2). Whether drafts sync is a question for the sync pass. My
  advice is to sync them like any other row, and to make "one draft per
  property" tolerant of finding two. Nothing to change today.
- *Retired practices and mid-year changes.* Worked out from the versions by
  pure functions (`versionForYear`, `PropertyPlans.latestPractice`). The
  owner's open question on the mid-year rule only changes one function.
- *Unit changes.* If a later version changes a practice's unit, earlier
  amounts are left out of the total
  (`core/domain/practice_progress.dart:58`). Safe, but silent. Worth a line
  of advice on the practice some day.
- *Assignee (SCH-9, Next).* The requirements' data model puts the assignee
  on the planned practice. Don't: a practice belongs to a version, so
  assigning someone would count as a plan edit (PLN-7). Use a side table
  keyed by property and `practice_key`, like the done marks.

**`plan_documents`, `log_entries`, `practice_completions`, `changes`,
`reminders`.** Covered by F1, F4, F5 and F13. Two more notes:

- `reminders.owner_id` depends on F2. Whether chores are shared with a
  person's other phone is decision O5.
- `log_entries.unit` and `activity` are copies taken when the entry was
  saved. That is right for evidence: the entry says what was logged then.

### 5.2 Migrations

See F8. The pattern is safe and repeatable, with the additions listed
there. One more rule to record: migration steps use only the versioned
schema objects and raw SQL, never today's row classes, converters or
repositories. `_from1To2` already does this.

### 5.3 Layering

- **Domain.** Pure, well tested, and reusable as it stands by the agenda,
  the notifications, the report and the Activity Log sheet. The dashboard
  (`core/domain/dashboard.dart`) is the report's summary section already.
- **Repositories.** One per group of tables, returning Drift rows. Screens
  read rows and write through `…Fields` objects. No screen builds a Drift
  companion or touches the database (checked with grep). Record this as the
  rule (decision D10). Mapping rows to full domain objects everywhere would
  be more code for no gain at this size.
- **Services.** `PlanImportService` is the model for writes that span
  repositories. Name the pattern: `core/services/` (or beside the
  repositories) for anything that needs more than one repository in a
  transaction.
- **Providers.** Plain providers, `autoDispose` families for per-property
  and per-year streams, combined by hand into `AsyncValue`s
  (`features/plan/year_providers.dart`). The lifetimes are right. The
  placement is F10; "today" is F11.
- **Router.** A shell with tabs and full-screen routes on top. It will take
  the Map tab (Q56) and more without change. Routes need the property (F10).
- **Background work.** Sync (SYN-5), and report building, will run off the
  main isolate. Drift is opened on a background isolate already, but not
  shared between isolates. `driftDatabase` has a `shareAcrossIsolates`
  option for exactly this; `databaseProvider` is the one place to set it,
  when background sync is built.
- **Where rules live.** Advice and validation in `core/domain/`, database
  CHECKs as a backstop, nothing in widgets beyond wiring. Sound. F9 closes
  the gap below the forms.

### 5.4 Sync readiness

What a sync engine needs, and what today's code gives it:

| Need | Today | Gap |
| --- | --- | --- |
| Stable ids | UUIDs for rows and practice keys; permanent data-file keys | Rows named by other ids (F13); rows created by migrations (F8) |
| Field-level changes | Log entry edits only | F1 |
| Earlier values kept (SYN-4) | `changes.old_value`, for entries | F1 |
| Tombstones | `deleted_at` everywhere, no hard deletes | None. Record the cascade rule (D3) |
| Author | Per-install actor id | F2 |
| Device | None | F2 |
| Order and clock | Wall clock in UTC, to the millisecond | No order within a phone (F1's `seq`). How to compare phones' clocks is for the sync pass; `seq` and `created_at` give it what it needs |
| Split by property | `property_id` on most tables | `changes` has none; practices and plan files need a join (F1) |
| Shared and local data kept apart | `local_settings` is local | Planned photo columns (F3); derived columns (F4) |
| Merge that respects constraints | — | F5 |
| File identity | Row id and a relative path | No hash on documents; paths trusted (F7) |
| Phones on different app versions | Drift refuses a newer file | Names as a wire format (F5); a version in each change file (sync pass) |
| One transaction per merge | Drift transactions and table-level stream updates | None |
| Background access | Background isolate, not shared | One option, later (5.3) |
| Backup and restore (SYN-10) | Relative paths, soft deletes | Restore must make a new device id (F2) and treat the zip as untrusted (F7) |
| Local-only to Drive (SYN-11) | Every row has an id and stamps | None: a snapshot can be built from the rows |

**The repository has no record of the Drive spike.** The requirements put
it first ("Phase 0"), because its result decides whether sync is Drive files
or something else, and Q28 still says "once the spike decides". Nothing in
this review depends on the answer, and the fixes above hold for either. But
the sync design pass can't start without it. See decision O6.

### 5.5 Files and storage

See F3 and F7. In short: identity is the row id plus a content hash; the
path is derived and checked; what one phone has is in a local table; and
the name a file gets in Drive ("2026-03-14 Brush management 01.jpg", SYN-7)
is worked out from the entry and can change, so it is never the identity.
`drive_file_id` is the same for every account that can see the file, so it
belongs in the shared row.

The database and the files sit together in the app's documents folder. That
is fine on Android. Excluding `documents/` and the photo folders from
Android's backup is part of decision O4.

### 5.6 Data files and references

See F12. Beyond that:

- All four files are bundled, parsed once, and never retried on failure
  (`core/catalog/*_provider.dart`). Right for assets.
- `ecoregions.json` is checked against the county codes when loaded
  (`ecoregion_data_provider.dart:16`). Cross-file checks like this should
  also run in a unit test over the bundled files, so a bad pair fails CI,
  not the first start. (`ecoregion_data_bundled_test.dart` does this.)
- CLAUDE.md lists `species.json`, which doesn't exist yet. When the census
  sprint adds it (CEN-7), species need permanent keys like practices, and
  `plan_versions.target_species` (free text today) should be able to hold a
  key or a custom name.
- The PWD-888 lists practices by name under each activity. Filling it in
  (RPT-9) needs a mapping from catalog key to form field, which is one more
  field per catalog entry, added by the reports pass.

### 5.7 Cross-cutting

- **NFR-15.** The split is clean: `Advice` values with a source id
  (`core/domain/advice.dart`) for rules, error text for validations, one
  table test over all of them. Keep it. F9 adds enforcement below the forms.
- **Testability.** Strong: 1,256 tests, an in-memory database, fakes
  for every platform service. Two gaps: the time zone (F11) and a single
  shared helper for migration interruption tests (F8).
- **Time.** F11.
- **Performance (NFR-3).** No concern at 5 years and 5,000 entries.
  - The year's entries come through the (`property_id`, `start_date`) index
    (`tables/log_entries.dart:15`; QA checks the query plan).
  - The dashboard is worked out in Dart over one year's rows, about 1,000.
  - "Recent practices" groups all of a property's entries on each change
    (`log_entry_repository.dart:149`). Fine at 5,000; an index on
    (`property_id`, `practice_key`, `created_at`) is the fix if it ever
    shows.
  - A merge should apply a batch in one transaction so screens refresh once.
  - Lists of photos should decode small (`cacheWidth`), not the 2,048 px
    display copy. That is a Sprint 3 detail.
  - The timings in NFR-3 can only be judged on a release build (F6). Add
    one measured run on the owner's phone to the Sprint 3 device checklist.
- **Play Store readiness.**
  - Application id and signing: F6.
  - Permissions so far are minimal, and Sprint 3's plans keep them so:
    location only while the app is open (NFR-8), the system photo picker
    instead of storage permission, inexact alarms (Q30). None of these
    triggers a Play review.
  - The Drive permission is the known risk (requirements, "Risks"). The fix
    is already designed: sync behind one interface.
  - Backup rules and the data safety form depend on O4.
  - To verify on a phone with a release build: the "can this link open"
    check makes a plain `http` request to district websites
    (`core/data/network_check.dart`), and most of them are `http`. Android
    blocks cleartext traffic for some app configurations. If the check
    fails there, every `http` link reports "offline". I could not test
    this here.

## 6. Can the model carry the later requirements?

"Additive" means new tables or nullable columns, with no change to what
exists.

| Requirements | Verdict | What it takes |
| --- | --- | --- |
| SYN-1 | Built | — |
| SYN-2, SYN-3 | Not yet | Device id (F2), one write path and `changes` columns (F1) |
| SYN-4 | Not yet | F1, F4, F5 |
| SYN-5, SYN-6 | Additive | Share the database across isolates; `seq` as the upload cursor |
| SYN-7, SYN-8 | Additive | File names and sheet rows worked out by pure functions over the domain models |
| SYN-9, USR-4, USR-5, USR-7 | Additive, after F2 | A `members` table per property with each member's actor ids; role checks in the write path (F1) |
| SYN-10 | Supported | Bring export forward (F6); restore resets the device id and checks the zip |
| SYN-11, SYN-12 | Supported | A snapshot is the rows as they are |
| USR-1 to USR-3 | Built | Sign-in links the actor id; it doesn't replace it (F2) |
| USR-6 | Built for one phone | F2 for "You" across phones |
| PLN-5, PLN-10, IMP-5 to IMP-7 | Supported | New keys for a copied plan; compare by key |
| LOG-2 (location, receipt, who did it) | Additive | S03-7; "a member" as who did it is a nullable column next to the free text |
| LOG-4, LOG-10, LOG-11 | Supported | F9 for one-tap entries; the cascade rule for restore |
| LOG-12, LOG-13 | Additive | Columns on the entry; an intensity data file per ecoregion |
| LOG-14 | Additive (S03-7) | The position columns are set once (registry, F1); `created_at` must never be re-stamped by sync or restore |
| SCH-4 to SCH-8 | Built or planned | Reminder identity depends on F2 |
| SCH-9 | Additive | A side table by practice key, not a column on the practice (5.1) |
| CEN-1 to CEN-9 | Additive | `census_surveys`, `census_counts`, `harvest_records`, each with `property_id`; species keys; times as minutes after midnight; a service for CEN-8 |
| MAP-1 to MAP-13 | Additive (S03-7) | GeoJSON text merges as one field, which is right; imports go through the write path and are untrusted input |
| PHO-1 to PHO-10 | Additive, with F3 and F7 | Change S03-7 first |
| RPT-1 to RPT-11 | Additive | A `reports` table (year, versions, app version, file) and stored answers for RPT-10; owner contact columns on the property for the form; the catalog-to-form mapping. **Risk for the reports pass:** the approved `pdf` package creates new PDFs and, as far as I know, can't open TPWD's PDF and fill in its fields. If so, RPT-9 needs either a drawn copy of the form or another package. Confirm this first in the reports pass |
| CAD-4 | Additive | F12 |
| NFR-13 (Spanish, Later) | Costly whenever done | See section 10 |

## 7. Architecture decisions to record

Proposed as the first entries of an "Architecture decisions" list
(`docs/design/decisions.md`). Each has its context in the finding named.

| # | Decision | Consequences |
| --- | --- | --- |
| D1 | Row ids are UUID v4 made on the phone. A row that is fully named by other ids gets a UUID v5 made from them. Ids are never reused. (F13, F8) | Two phones never clash; the same logical row is the same row everywhere. |
| D2 | Instants are UTC, ISO-8601 text, to the millisecond. Work dates are `YYYY-MM-DD` with no time. A time of day is minutes after midnight beside a date. "Today" is the phone's local date, from one provider. Domain code never reads the clock or the time zone. (F11) | Nothing shifts between phones or zones; every rule is testable. |
| D3 | Shared rows are never hard-deleted. A delete that takes other rows with it gives them all the same `deleted_at`. Restoring clears it on the rows that share it. Files go later, by a sweep. | LOG-10 and sync deletes work the same way. |
| D4 | `created_by` and `updated_by` hold an actor id that never changes and is never rewritten. A member has one or more actor ids. The device id is separate, is not backed up, and is renewed when a database arrives from another phone. (F2) | Sign-in and a second phone need no data rewrite. |
| D5 | Every write to a shared table goes through one write path, which stamps, compares, validates and reports the change. A registry says, per table and column, what is shared, local, derived or set once, and which columns change together. (F1, F5, F9) | Sync, roles and history each attach in one place. |
| D6 | The names of shared tables, columns and enum values are a wire format. They are never renamed or given a new meaning. (F5) | Phones on different versions can exchange changes. |
| D7 | Derived values are worked out by one function each, rerun after anything that affects them. They are not merged and not shown as a user's edit. Today: an entry's plan version; a version's number, status and `effective_to`. (F4) | A merge can't leave them wrong for long. |
| D8 | CHECK constraints state only what is true whoever writes the row and whenever. A constraint over several columns makes those columns one merge group. Shared tables have no UNIQUE constraints. (F5) | The database stays a backstop without blocking a merge. |
| D9 | Migrations: `make-migrations`; one schema change per sprint; one transaction with the foreign key check; a copy of the file first; steps use only versioned schema objects and SQL, do no file or network work, and derive the ids of rows they create. Each version pair gets the interruption tests. (F8) | An upgrade on real data is undoable and the same on every phone. |
| D10 | Layers: `core/domain` is pure Dart. Repositories own tables and return rows. Services own writes across repositories. Screens read rows and write through `…Fields` objects. A feature imports `core/` and itself. Platform plugins sit behind interfaces in `core/platform`. (F10) | New features slot in without touching old ones. |
| D11 | NFR-15: advice is a domain function that returns `Advice` and is only shown. A validation is a domain function called by the form *and* by the repository. Changes from other phones skip validations and rely on D8. (F9) | "Validations block" holds for every writer. |
| D12 | A file's identity is its row id and content hash. Its path is built from checked ids, never read from a row. What a phone holds of a file is local state. Its Drive name is worked out and may change. (F3, F7) | Files survive sync, restore and renames. |
| D13 | Data files have `format` (which parser reads it) and `version` (the data's revision, only going up). Keys are permanent. A downloaded file passes the same parser as the bundled one, which stays the fallback. (F12) | CAD-4 needs no app release and can't break an old app. |
| D14 | Every shared row can name its property directly or through one parent. New shared tables carry `property_id`. (F1) | Each property syncs, and is shared, on its own (USR-5). |

## 8. Decisions for the owner

| # | Decision | Recommendation |
| --- | --- | --- |
| O1 | What is the app's final application id? It can't change later without a fresh install (F6). | Pick it now, before v0.2.0. Something under a domain or name you own, for example `com.<yourname>.wildlifeplantracker`. |
| O2 | Move from the public debug key to a private release key now, or at the Play Store phase? Either way it means one fresh install. | Now, with O1, while v0.1.0 holds little data. You create the key and add it as a GitHub secret; nobody else sees it. |
| O3 | Bring "Export a backup" and "Restore" (part of SYN-10) forward to Sprint 3? It needs two packages approved: one to write a zip and one to open the share sheet. | Yes. It is the only way to carry data across O1 and O2, and the safety net under every upgrade. If O1 and O2 happen before it exists, the v0.1.0 data has to be re-entered. |
| O4 | Android's own backup is on by default and copies the app's data to your Google account, up to 25 MB. Keep it? | Keep it for now, limited to the database (so it always fits), with the device-id safeguard in F2. Revisit when the app's own backup and sync exist. |
| O5 | Are repeating chores (SCH-6) shared with your other phone, or set up per phone? | Shared, per person: a chore is part of how you work the plan. Which notifications a phone shows stays a per-phone setting (Q33). |
| O6 | The Drive sharing spike (requirements, phase 0) isn't recorded as done. It needs two Google accounts and a phone. When? | Before Sprint 4 is planned. The sync design pass follows it. Nothing in this review waits for it. |
| O7 | After a plan change, entries move to the new version. Should they then read "Last changed by You" (F4)? | No. Only a person's own edits should show as changes. |

## 9. Proposed backlog changes

For the analyst. Story ids are suggestions; the Sprint 3 ones are new and
come **before S03-7**.

### Sprint 2 (now)

**S02-12, change AC7 and AC8 (F4).**

- AC7, add: "The version numbers, statuses and `effective_to` dates come
  from one pure function, `planTimeline(versions)` in
  `core/domain/plan_edit_rules.dart`, which orders saved versions by
  `effective_from`, then `created_at`, then id: the last is `active`, the
  others `superseded`, each ending the day before the next begins, numbered
  from 1. Given versions in any order, or two marked `active`, then it
  returns the same result. [unit]"
- AC8, replace the last two sentences with: "The 2026-07-01 and 2026-08-15
  entries move to v2 (PLN-9) through
  `LogEntryRepository.reassignEntryVersions(propertyId)`. Their `updatedAt`
  and `updatedBy` are unchanged, and no `changes` rows are written, because
  nobody edited them. Running it again changes nothing. The deleted entry is
  untouched. [unit]"

**S02-5 AC6, change (F4).** "…then `plan_version_id` becomes v2's id
(PLN-9). `changes` rows are written for `start_date` and `end_date` only."
Update `entry_history_test.dart` and its QA test.

**S02-14 AC2, add (F4).** "Given an entry whose plan version changed because
a new plan version was saved, then no 'Last changed' line shows. [widget]"

**CI (F11).** In `.github/workflows/ci.yml`, after "Test", add a step
"Test in Central time" that runs `TZ=America/Chicago flutter test`.

**Data files (F12).** With S02-3's next edit of `practices.json`: add
`"format": 1` to all four files and have each parser require it;
`references.json`'s `version` becomes its data revision.

### Sprint 3 foundation batch (before S03-7)

**S03-21 One write path for shared tables, and the table registry** (F1,
F5, F9; plumbing).

1. Given `core/data/write/`, then a `TableRegistry` lists every table as
   shared or local, with how to find a row's property, each column as
   shared, local, derived or set once, and the column groups in F5. A test
   fails when a table or column in the Drift schema is missing from it.
   [unit]
2. Given a repository write to a shared table, then it goes through
   `RowWriter.insert`, `update` or `softDelete`, which stamps the common
   columns with `stampTime`, writes nothing when no shared column differs,
   and passes the change to a `ChangeSink` in the same transaction. A test
   scans `lib/` and fails on any other `insert`, `update` or `write` to a
   shared table. [unit]
3. Given the default sink, then `changes` rows are written exactly as S02-5
   AC5 to AC8 describe, for tables whose registry entry has history on (log
   entries), and never for derived columns. All existing tests pass with
   their assertions unchanged. [unit]
4. Given each `…Fields` class, then `validate()` runs the blocking rules of
   S02-7's table for those fields and throws an `ArgumentError` naming the
   first failure, and the repository's `add` and `update` call it before
   writing. A future date or a negative amount passed straight to
   `LogEntryRepository.add` is refused. [unit]
5. Given a write with a column set to its current value, then `updated_at`
   does not change. (This extends S02-5 AC7 to every table.) [unit]

**S03-22 Device identity** (F2; plumbing).

1. Given a first start, then a device id (UUID v4) is created, stored in a
   file in the app's folder (through a `DeviceIdStore` interface) and in
   `local_settings` as `deviceId`. [unit, with a fake store]
2. Given a start where the file is missing or differs from `local_settings`
   (a restored database), then a new device id is created and stored in
   both, and `currentUserId` is unchanged. [unit]
3. Given the Android manifest, then its backup rules (`fullBackupContent`
   for Android 11 and earlier, `dataExtractionRules` for 12 and later, cloud
   backup and phone-to-phone transfer alike) include only the database file.
   The device id file, `documents/` and the photo folders are left out.
   [manual, device checklist: restore onto a second phone or after a
   reinstall, and check that the entries are there and the device id is
   new]

**S03-23 One file store with checked paths** (F7; plumbing).

1. Given `FileStore`, then `save`, `open`, `exists` and `delete` take a
   kind (plan file, document, photo original, photo display copy), a
   property id, a row id and an extension. Ids that aren't UUIDs, and
   extensions outside the kind's list, throw an `ArgumentError`. No method
   takes a path. [unit]
2. Given S02-10's and S02-11's stories, then they pass unchanged on
   `FileStore`, and `documents.local_path` is still written but never read.
   [unit, widget]
3. Given a start-up sweep, then a file under the store's folders with no
   live row, older than a day, is deleted, and nothing else is. [unit]

**S03-24 Shared state and adapters move to `core/`** (F10, F11; no
behaviour change).

1. Given the moves listed in F10, then every test passes unchanged, and a
   new test fails if a file under `features/<a>/` imports
   `features/<b>/`. [unit]
2. Given `todayProvider`, then it gives the phone's local date, and updates
   when the app resumes and at local midnight; the dashboard, the plan
   providers and the selected year follow it. [unit, with a fake clock]
3. Given the domain import test, then it also fails on `package:drift`, an
   import from outside `core/domain/`, `toLocal()` and `DateTime.now()`.
   `entry_list.dart` takes the local creation time as a parameter. [unit]

**S03-25 Done marks keep one row** (F13).

1. Given a done mark, then its id is the UUID v5 of the property id,
   practice key and year. Marking, undoing and marking again leaves one row
   with `deleted_at` null. [unit]
2. Given marks made before this story, with random ids, then they still
   count, undoing them works as before, and marking again after an undo
   uses the new id. No migration is needed. [unit]

**S03-26 Export a backup and restore it** (F6, part of SYN-10; needs O3).
Writing a zip and opening the share sheet each need a package that isn't on
CLAUDE.md's list (the requirements name `archive`; a share package is
needed too), so list both in the sprint's open questions for the owner
first.

1. Given Settings, when "Export a backup" is tapped, then a zip with a copy
   of the database (made with `VACUUM INTO`) and every stored file is
   written and handed to the share sheet. [widget, manual]
2. Given "Restore from a backup" and a zip, then entries with path tricks,
   a database from a newer version, or a zip over the size limit are
   refused with a message and nothing changes. Otherwise the current data
   is replaced after a confirmation, the database is upgraded if it is
   older, and a new device id is made. [unit, manual]

### Changes to S03-7 (schema v3)

- **`changes`** (F1): add `device_id` TEXT, `seq` INTEGER and `property_id`
  TEXT, all nullable for old rows; new rows always set them. `seq` comes
  from a counter in `local_settings` read and raised in the same
  transaction. Index on (`device_id`, `seq`). `changesFor` orders by `seq`
  when set.
- **`photos`** (F3): remove `upload_state`, `gallery_copy`, `original_path`,
  `display_path` and `display_size_bytes`. Keep `drive_file_id`.
- **`documents`** (F3, F7): don't add `gallery_copy`. Add `content_hash`
  TEXT, nullable, CHECK length 64.
- **New local table `file_states`** (F3): the common columns, as
  `local_settings` has them, plus `file_id` (the photo's or document's id,
  unique), `kind`, `has_original` and `has_display` BOOLEAN,
  `display_size_bytes`, `upload_state` (CHECK IN `queued`, `uploaded`) and
  `gallery_copy` (CHECK IN `saved`, `failed`). It is marked local in the
  registry. AC9's cases for those columns move to this table.
- **Date format CHECKs** (F8) on `log_entries.start_date` and `end_date`
  (the table is rebuilt for the new columns anyway).
- **Before the upgrade** (F8): the database is copied with `VACUUM INTO` to
  `wildlife_plan_tracker.v2.bak`. AC: after a successful upgrade the copy
  exists and opens as version 2.
- **Start-up gate** (F8): a database that fails to open shows one screen
  with the reason and "Share database file".
- **Tests** (F8): the stop-at-every-statement and crash-copy checks become
  a helper, run for 2→3 and for 1→3 with data.
- **Notes**: steps derive the ids of rows they create; the registry
  (S03-21) gets the new tables and marks `logged_latitude`,
  `logged_longitude`, `logged_accuracy_m` and `origin` as set once.

### Later passes (for planning, not stories yet)

- **Sync design** (architect, after the spike, O6): change-file format and
  versions, how phones' clocks are compared, snapshot, merge rules per
  registry entry, whether drafts sync, file transfer, sharing the database
  across isolates, members and roles.
- **Reports design** (architect, before the reports sprint): how the
  PWD-888 is produced (section 6), the report tables, building off the main
  isolate, reading attached files safely.
- **Census**: species keys; `target_species` as key or custom name.
- **CAD-4**: reading the district from the directory by FIPS (F12).
- **Device checklist**: NFR-3 timings on a release build; the `http` link
  check on a release build (5.7).

## 10. Not recommended

Things that look like improvements and aren't worth their cost now.

- **Full domain models between the database and the screens.** Screens
  reading Drift rows is fine at this size (D10). The rules already work on
  small domain types.
- **A column of timestamps per field.** The change log gives the same
  information and the history as well (F1).
- **UNIQUE indexes to enforce "one active version" or "one key per
  version".** They would make merges fail. Derive and repair instead (F4).
- **Designing clock comparison or the change-file format now.** That is the
  sync pass's job. F1 only makes sure the information exists.
- **Renaming `drive_file_id` to something backend-neutral.** Files stay in
  Drive even if row sync moves to Firebase.
- **Moving user-facing text out of the domain for Spanish (NFR-13, Later).**
  English strings sit in domain enums and functions and in hundreds of test
  expectations. Translating will be a big mechanical job whenever it is
  done, and no cheaper now. Keep the current habit of named constants and
  functions for text, never text inside widgets, so the job stays
  mechanical.
- **More indexes.** None is needed at 5,000 entries (5.7).
