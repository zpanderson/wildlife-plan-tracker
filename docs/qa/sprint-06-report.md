# Sprint 06 (v0.6.0) QA report

Sprint 6's stories (`docs/backlog/sprint-06.md`, written on 2026-12-08 and
updated the same day for O67 and O68). Defects are numbered from D06-1 and
observations from 1. The test rules T1 to T4 (O58, `CLAUDE.md`) apply.

## Round 1: S06-1, S06-2 and S06-3

On 2026-12-08, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard 0816c4b` ("Apply O68 to the Sprint 6 backlog: every
report prints the form"). S06-1 and S06-3 are one commit, `8712891`
(merged as `0c8b6be`); S06-2 is `518e1db` with the first part of S06-17
(its Word reader, merged as `d72260e`). Both were built on `afa5e7f`. QA
touched no file under `app/lib/`. QA's look at v0.5.0 ran on a `git
archive` of `afa5e7f`'s `app/` in the scratchpad (`app/lib/` there is
v0.5.0's backup and restore code). Developer 2 was finishing S06-17 in
its own worktree at the same time; S06-17 is not in this round.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-1 Schema v6: answers and built reports | 9 | 8 | 0 | 1 (AC9) | Done |
| S06-2 The PWD-888's fields and wording, and the logo | 9 | 9 | 0 | 0 | Done |
| S06-3 One list of columns, and the CSV's text | 5 | 5 | 0 | 0 | Done |

- **All three stories pass; no defect.** Schema 6 is design 6.2 and 6.3
  as written: two shared tables with the CHECKs, indexes, registry roles,
  merge group and history the design gives, `file_states` rebuilt for its
  "not blank" kind, and a v5 file with rows in every one of its 19 tables
  upgrades with every value unchanged, byte for byte, through drift's
  `make-migrations` steps and checks. The form's file holds TPWD's
  wording: QA's second reading (AC7) found all 468 titles, notes, groups,
  labels and option labels of `parts` in TPWD's Word file, in order, read
  by LibreOffice (another reader than the developer's). The CSV text is
  RFC 4180 with the byte order mark, CRLF and the guard on text cells
  only, and reads back cell for cell.
- **The developer's reading of an older app and a v6 backup holds, end to
  end.** QA restored two schema 6 backups with v0.5.0's code: the one with
  no built report is "made by a newer version"; the one with a built
  report's file is "damaged or unsafe", because v0.5.0 checks the zip's
  names before its manifest's version. Design 6.3's sentence ("before it
  looks at a `reports/` path") doesn't hold for v0.5.0. Observation 1
  recommends a sentence in the release notes and a later story.
- **Observations 1 to 8** are new; none blocks a story. QA added 18 tests
  and one fixture; one test is "(as built)" (observation 6).

### Results of analyze and test (round 1)

Run from `app/` after `git reset --hard 0816c4b`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's eight changed test files, its fixture and the two docs |
| `dart run drift_dev make-migrations` (after the shards) | Exit 0, no file changed: the v6 dump, `database.steps.dart` and the generated schema tests are up to date |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test` | 1,133 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **10,003 passed, 12 skipped, 0 failed** (718 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 240 files, 3,296 passed, 1 skipped (16:41). Shard 2: 239 files, 3,152 passed, 8 skipped (18:20, beside shard 1). Shard 3: 239 files, 3,555 passed, 3 skipped (25:44, beside the Sydney run and Developer 2's tests). QA's 18 are in them (shard 1: 8; shard 2: 3; shard 3: 7). No shard hung |
| `TZ=Australia/Sydney`: QA's tests and the three stories' test files (21 files: S06-1's `migration_v5_to_v6_test.dart`, `table_registry_test.dart`, `wire_names_test.dart`, `row_writer_test.dart`, `schema_v3_test.dart`, `database_test.dart`, `file_sweep_test.dart`, `backup_service_test.dart`, both repositories' tests, `ids_test.dart`, `stored_files_test.dart`, `backup_test.dart`; S06-2's `form_file_test.dart`, `pwd_888_bundled_test.dart`, the four About tests and `about_texts_test.dart`; S06-3's `test/core/domain/report/`) | All passed: 308 |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s06-r1-shard1.log` to `qa-s06-r1-shard3.log`, with
  `qa-s06-r1-shardk-files.txt` for each shard's file list and `.start` and
  `.end` for its times (Unix seconds);
- `qa-s06-r1-setup.log` (codegen), `qa-s06-r1-analyze.log`,
  `qa-s06-r1-format.log`, `qa-s06-r1-makemig.log`;
- `qa-s06-r1-sydney.log`: the run in `TZ=Australia/Sydney`;
- `qa-s06-r1-v050-restore.log`: v0.5.0's code restoring the two schema 6
  backups (`qa-s06-r1-zips/`; the probe test is
  `qa-s06-r1-old/app/test/core/data/qa_probe_v050_restore_test.dart`; the
  zips were written by a probe test in the worktree, deleted before the
  shards);
- `qa-s06-r1-probe-checks.log`: what the new CHECKs let through (a probe
  test in the worktree, deleted before the shards);
- `qa-s06-r1-second-read.log`, `qa-s06-r1-reverse-read.log` and
  `qa-s06-r1-wording.tsv`: S06-2 AC7's second reading
  (`qa-s06-r1-scripts/second_read.py` and `reverse_read.py`, over
  LibreOffice's text of TPWD's Word file, `qa-s06-r1-lo/out/pwd888.txt`);
  `qa-s06-r1-scripts/handoff_keys.py`: the handoff's key list against the
  file;
- `qa-s06-r1-tpwd/pwd888.doc` (TPWD's Word file, fetched on 2026-12-08
  for the second reading; never in the repository) and
  `qa-s06-r1-policy/policy.html` (TPWD's copyright policy, fetched the
  same day).

QA added 18 tests, all run, none skipped, all formatted, filed by unit
(T1), with one fixture in `test/support/` (T2):

- `test/drift/app_database/migration_v5_to_v6_test.dart`, the migration's
  file (3):
  - `group('QA S06-1 (round 1): the upgrade on a full version 5 file')`:
    the version 5 data has rows in all 19 tables of version 5 (the
    developer's test counted 7 of them), each keeps its count, only the
    two new tables are added, and `integrity_check` and the foreign key
    check pass; the rebuilt `file_states` still refuses a second row for a
    file (UNIQUE), a display copy without a size, and an upload state or
    gallery copy off its list, and its rows read back through
    `PhotoFileStates`.
  - `group('QA S06-1 AC1, AC3 (round 1): "not blank once trimmed"')`:
    `field_key`, `app_version` and `file_states.kind` each refuse all 84
    texts of one to three spaces, tabs, carriage returns and line feeds,
    and take those characters around a word.
- `test/core/data/backup_service_test.dart`, the backup service's file,
  `group('QA S06-1 (round 1): the reports folder in a restore')` (1):
  restoring a backup with no built report onto a phone that holds one
  leaves neither the phone's report row nor its file.
- `test/core/data/report_answer_repository_test.dart`,
  `group('QA S06-1 (round 1): the registry on the write path')` (2):
  through `RowWriter`, a change to `value` keeps its history (one
  `changes` row each, before and after, "Use the app's value" writing
  null), `copied_from_year` alone and the insert keep none; `property_id`,
  `year` and `field_key` are refused as set once and the row is unchanged.
- `test/core/data/report_repository_test.dart`, `group('QA S06-1 (round
  1)')` (2): `sections` 999 lists deep (the deepest `json_valid` takes)
  and a list of 10,000 keys are listed without a throw; through
  `RowWriter` each build column is refused as set once, and `filed_on` and
  `drive_file_id` change with no history.
- `test/core/domain/ids_test.dart`, `group('QA S06-1 AC6 (round 1): …')`
  (1): three more ids worked out with Python's `uuid5` (a nested key, the
  next year, a package key).
- `test/core/domain/report/csv_text_test.dart`, `group('QA S06-3 (round
  1)')` (4): the Activity cells (as built, observation 6); 21 rows full of
  commas, quotes, CR, LF, CRLF, edge spaces and tabs, formula starts,
  accents, emoji and a 2,000-character note, read back by an RFC 4180
  reader written apart from the writer: 23 cells a row, each text cell
  exactly its guarded raw value; the cost exact for every cent from 0 to
  2,000,000 and the top 10,001 below the app's largest cost; an instant
  given in local time near midnight written in UTC, a zero amount with its
  unit, and numbers below zero unguarded.
- `test/core/domain/report/entry_columns_test.dart`, `group('QA S06-3
  (round 1)')` (2): a zero amount keeps its unit, an amount with no unit
  leaves it blank, two features named alike in two cases both show, the
  entry's list is unchanged; the order across a year end and within one
  millisecond.
- `test/core/catalog/pwd_888_bundled_test.dart`, `group('QA S06-2 (round
  1)')` (3): version 1's 439 keys, written out once in
  `test/support/forms/pwd_888_keys_v1.txt` (new), are all in the file with
  the same kind and options (a key can only be added, D6), and the check
  catches a renamed key, a changed kind and a changed choice while an
  added key passes; no file in the checkout, whatever its name, is one of
  TPWD's three files by SHA-256, an OLE2 compound file or a `.docx` zip.

### S06-1 Schema v6: answers and built reports

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `migration_v5_to_v6_test.dart`, "S06-1 AC1: a fresh database is version 6 …", read and run: `PRAGMA table_info` of both tables (the common columns; every other column with its type and NOT NULL as the criterion lists), `foreign_key_list` (`property_id` to `properties`, `plan_version_id` to `plan_versions`), each CHECK by its text and exactly that many CHECKs (no list CHECK on `field_key`, `value` or `sections`), no UNIQUE in the SQL or the index list, and the two indexes on `(property_id, year)`. "… the CHECKs" (two tests): each refusing (blank, spaces, tabs and line breaks; not JSON; 0 and -1 pages; 0 bytes; uppercase, short, long and non-hex hashes; three date forms; a missing version) and allowing (any key, any value, valid JSON that isn't a list). The date CHECK is `log_entries`' GLOB, character for character. QA's 84 blank texts in each of the three columns | PASS |
| 2 | `table_registry_test.dart`, "S06-1 AC2: …" (4), read and run: `report_answers` shared, its own `property_id`, set once `id`, `created_*`, `property_id`, `year`, `field_key`, shared `value` and `copied_from_year` in one group, history for `value` alone, the two rules by their text and columns; `reports` with every build column set once, `filed_on` and `drive_file_id` shared, no group, no history; the registry check fails without either table. The shared maps of set-once columns, groups and history gain both tables. `wire_names_test.dart`: both tables' columns, and `openTextValues` (`yes`, `no`, the nine section keys) with no CHECK naming them. QA's tests: the write path keeps `value`'s history and refuses each set-once column (both tables) | PASS |
| 3 | `migration_v5_to_v6_test.dart`, "S06-1 AC3: file_states stores a report row …" (fresh) and "S06-1 AC3, AC4: on the upgraded file …": `photo`, `document`, `report`, `mapTiles`, `x` stored, blank kinds refused. `schema_v3_test.dart` S03-7 AC12 now expects a blank kind refused (was `video`, which v6 allows by design). QA: all 84 blank texts refused, other characters around a word taken; vertical tab, form feed and other spaces alone are stored (observation 2) | PASS |
| 4 | `migration_v5_to_v6_test.dart`, "S06-1 AC4: from5To6 keeps every value …", read and run: a v5 file built from the committed v5 dump and filled by raw SQL (two properties, one deleted; plan, practice, entries, feature, placement, link, boundary row, plan file, receipt, two photos, three `file_states` rows, owner, account, icon choice, done mark, reminder, change, setting), upgraded by the app's own `AppDatabase` through `verifier.migrateAndValidate(db, 6)`; every value compared by `typeof` and `hex`; new tables empty; `foreignKeyProblems()` 0; the upgraded shape equals a fresh one. `migration_test.dart`'s generated simple migrations include every pair to 6. QA: the data has rows in all 19 v5 tables, counts kept, `integrity_check` ok, the rebuilt `file_states` keeps its UNIQUE and CHECKs. `_from5To6` read: two `createTable`s, two `createIndex`es, one `TableMigration` of `schema.fileStates`, only `Schema6` objects; `_upgrade` still checks foreign keys before the commit | PASS |
| 5 | `migration_v5_to_v6_test.dart`, "S06-1 AC5: a schema 5 backup is upgraded as it is restored …": a v5 zip with the database and four stored files restores to version 6 with every row byte for byte (but `local_settings`, the phone's own), the files byte for byte and the `file_states` read by the photo code. `backup_test.dart`, "S06-1 AC5: a schema 6 manifest checked by an app whose newest schema is 5 …": "newer version" even with a `reports/` file and sizes that would be damaged. QA's end-to-end look at v0.5.0 (reading 1, observation 1) | PASS |
| 6 | `ids_test.dart`, "S06-1 AC6: …" (2): `reportAnswerId` is `derivedId(['report_answers', p, '<year>', key])`, pinned by `cbafc03a-…c437` and `d5daf509-…a995`; QA worked both out again with Python's `uuid.uuid5` over the netstring name and got the same; three more pinned by QA | PASS |
| 7 | `stored_files_test.dart` (3): `reports/<p>/<id>.pdf`, the round trip, ten refused paths and two refused keys, `storedFileFolders` `['documents', 'photos', 'reports']`, `reportStem`. `file_sweep_test.dart` (3): a stray file under `reports/` swept after the grace period and kept before; a live report's file kept, a deleted one's kept at exactly 30 days and swept 1 ms later, rows kept; `file_states` reconciled. `backup_service_test.dart`: the export holds `reports/<p>/<id>.pdf` and the restore brings row and file back; the restore swap's steps gain `move in reports`. QA: a restore replaces a phone's own `reports/` too. `report_repository_test.dart`: `fileKey` | PASS |
| 8 | `report_answer_repository_test.dart` (3) and `report_repository_test.dart` (5), read and run: an unknown key, an impossible value, blank on purpose, odd text and no value handed out as stored; sections as an object, numbers, a mixed list, a string, an empty list, unknown keys and spaced JSON, the text kept; another property's, year's and deleted rows left out; a later write through `RowWriter` leaves the rows byte for byte. QA: 999-deep and 10,000-key sections listed. A row with text in `page_count` makes the list throw, which AC8 doesn't name (observation 3) | PASS |
| 9 | `[manual]`, the owner's. QA read the handoff's steps: right for the criterion; QA adds two notes ("The owner's phone steps (round 1)") | Needs device |

**What the brief asked to check.**

- **The migration on a real v5 file with data in every table.** AC4's
  file fills all 19 tables (QA's test pins that), and every value is
  compared by storage class and bytes; drift's `migrateAndValidate`
  checks the upgraded schema against the v6 dump, and the shape equals a
  fresh database's. The foreign key check runs inside the upgrade's
  transaction (`_upgrade`) and again in the test.
- **The `file_states` rebuild.** `TableMigration(schema.fileStates)`
  copies every column; the three rows are byte for byte the same, the
  photo code reads them, and QA's test shows the rebuilt table keeps its
  UNIQUE `file_id` and its other CHECKs. `migration_recheck_qa_test.dart`
  counts the rebuild among the upgrade's statements (12, not 10).
- **The CHECKs and "not blank" with tabs and line breaks.** SQLite's
  one-argument `trim` takes spaces only; the three CHECKs use `trim(x,
  char(9, 10, 13, 32))`. QA's 84 blank texts confirm it in all three
  columns. Other spaces (vertical tab, form feed, no-break space) are
  stored: observation 2.
- **The registry's roles and merge group (D5, D41).** As design 6.2 and
  6.11: `report_answers` one row per field (D41 holds by construction),
  `{value, copied_from_year}` one group so a merge can't split an answer
  from its copy mark; `reports` set once but for `filed_on` and
  `drive_file_id`. QA ran both through `RowWriter`: history for `value`
  only, set-once columns refused with the row unchanged.
- **The derived id.** As above (AC6); the name's parts are the table, the
  property, the year in decimal and the key, so 202 and "6k" can't be
  2026 and "k".
- **The sweep's 30 days.** `isPastRetention` is `now - deletedAt >
  30 days`: kept at exactly 30 days, swept 1 ms after (the developer's
  test and probe Q7).
- **Backups.** A v5 backup restores and upgrades (AC5). A v6 export holds
  `reports/` files, and a restore brings them back or, with none in the
  backup, clears the phone's (QA). An older app: reading 1 below.
- **The existing tests S06-1 changed: none weakened.** `git diff afa5e7f
  8712891` of the 20 changed test files and `backup_support.dart`, read
  line by line: the latest
  version 5 becomes 6 (and "newer" 6 becomes 7) in the migration, schema
  and backup tests; the restore swap's step lists gain `move in reports`;
  the table counts become 21 and 18; `migration_recheck_qa_test.dart`'s
  ignored statements 12 (one more `user_version` write and the rebuild);
  `migration_v3_to_v4_qa_test.dart` leaves v6's tables and indexes out of
  the v4 comparison and undoes S06-1's one change to `file_states`
  textually, so any other difference still fails; `schema_v3_test.dart`'s
  refused kind becomes a blank one, since v6 takes any other; and
  `backup_support.dart`'s `files()` now walks `storedFileFolders`, which
  sees more, not less. No assertion was dropped and no test deleted. Each
  change carries a dated "S06-1 (2026-12-08)" note.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. An older app and a v6 backup: v0.5.0 calls a v6 backup holding a built report's file "damaged or unsafe", not "made by a newer version" | **Confirmed, end to end.** QA wrote two schema 6 backups with this build and restored them with v0.5.0's code (`afa5e7f`): with no report file, `BackupException(newerVersion: schema 6)`; with one, `BackupException(damaged: name reports/…/….pdf)`, from `checkBackupListing`, which runs before the manifest is read. v0.5.0 can't change. **The release notes should warn**, in a sentence: a backup made by v0.6.0 or later can only be restored by v0.6.0 or later, and an older app may call it damaged. **A later story should read the manifest's schema version before the names are checked** (the manifest is read with its own size limit, so that is safe), so that every later folder and file name gets "made by a newer version"; it matters more from v1.0 (O15). Design 6.3's last paragraph needs the same correction. Observation 1 |
| 2. "Blank once trimmed": `trim(x, char(9, 10, 13, 32))`, so tabs and line breaks alone are refused; older tables unchanged | **Agreed.** QA's 84 texts confirm it. Other whitespace is stored (observation 2): the domain's checks (S06-4's well-formed key) are what refuse it, as D8 intends |
| 3. Nothing holds the section keys or `yes`/`no` in code yet; they are in `wire_names_test.dart` | **Agreed.** S06-4 and S06-5 should name their constants against `openTextValues`, so the test then pins the code too |
| 4. AC8's later write is through `RowWriter` | **Agreed.** It is the write path S06-4 will use; QA added the history and set-once checks on the same path |
| 5. The phone steps for AC9 | **Right for the criterion.** QA's notes are below |

### S06-2 The PWD-888's fields and wording, and the logo

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `pwd_888_bundled_test.dart`, "S06-2 AC1: …" (11), read and run: `format` 1, `version` 1, `pwd888`, "PWD 888-W7000", "07/08"; the source block (name, address, SHA-256 equal to the measured file's, retrieved 2026-12-07, credit, terms naming the policy and O63); the logo entry (asset, SHA-256, 669 × 669, "byte 343", credit); the 12 parts and 63 items in order; Part I to III's keys; every own box `checked` with `workLogged` and not carried; the 42 "Additional Information:" lines `longText`, `workSummary`, carried; every other rule equal to a written-out table of section 7's "The app proposes"; `carry` by rule; the kinds (8 choices, 43 `longText`); every title, note, group, option label and label found in TPWD's printed text beside its Word field. QA's script compared the handoff's "Every key" list with the file: the same 439 keys, options and order. QA's test pins version 1's keys and kinds (D6) | PASS |
| 2 | `form_file_test.dart` (20), read and run: a small file into the domain types (keys, kinds, options, every rule's parameters); `format` 2 refused; an unknown kind read and kept by name; an unknown rule and a known one with unreadable parameters read with `known` null; no `logo`; no `layout`, and a `layout` ignored; no `catalogNotOnForm`; nine malformed files refused; the parser imports only `dart:` and relative files | PASS |
| 3 | "S06-2 AC3: …" (5): 439 keys, all `pwd888.`, well formed, unique (and items and parts); every `catalogKeys` entry in `practices.json`, of its part's activity; every practice mapped or in `catalogNotOnForm` (`forest_management`, `pond_tank_improvements`); 280 boxes and 167 blanks, a choice one box an option. QA compared the items' `catalogKeys` with section 7's table: the same, the four "may belong here" cases on each candidate | PASS |
| 4 | "S06-2 AC4: …" (2): 447 numbers, none twice; 1 to 476 all listed by the reader; the 29 left exactly its one-point fields; each box and option one of its boxes, each blank one of its blanks, in document order | PASS |
| 5 | "S06-2 AC5: …": the asset's SHA-256 is the entry's (`cc5d2b…4a0b`, written out), PNG header, IHDR 669 × 669, 3,240 bytes, and the measured file's hash. QA: the 3,240 bytes occur once, contiguous, inside TPWD's Word file as fetched on 2026-12-08 (SHA-256 `9c7675…ac96`), its only PNG | PASS |
| 6 | "S06-2 AC6: …" (2): no Dart file under `lib/` contains `pwd_888_logo`; the scan finds one in a nested temporary file and ignores a JSON one. The path is only in `pwd_888.json` | PASS |
| 7 | `[manual]`, QA's second reading, 2026-12-08 ("S06-2 AC7: the second reading", below): every one of the 468 titles, notes, groups, labels and option labels of `parts` is in LibreOffice's text of TPWD's Word file, in order; the only TPWD words not in `parts` are the title lines, TPWD's notice, "Signature" (all `layout`'s, S06-17) and the doubled "1." of the habitat heading (recorded, S06-17's reading 5). The credit lines were checked against TPWD's copyright policy, fetched the same day | PASS |
| 8 | `about_annual_report_form_test.dart` (4): the row's six texts in order from the bundled file (name with "and TPWD's logo as the form prints it", TPWD, "Retrieved Dec 7, 2026", the link, both credit lines), the link opening through `openLink`; with no logo entry, no logo words and one credit; a failed load shows "The annual report form couldn't be loaded."; the row right after the catalog's. `about_texts_test.dart` (3). `about_screen_qa_round10a_test.dart` opens About in the whole app, with the real `formDefinitionProvider` reading the asset through `rootBundle`: 20 links, "Retrieved Dec 7, 2026" once. All pass in `TZ=Australia/Sydney` too | PASS |
| 9 | "S06-2 AC9: …": a scan of the checkout from `app/..` for `.doc`, `.docx` and a PDF named for or hashing as the PWD-885. `git ls-files`: no `.doc`, `.docx`, `.pdf`, `.rtf` or `.odt`, and no tracked file with any of TPWD's three SHA-256s, an OLE2 header or a PDF header. The developer's scan is by name only: a copy of the Word file named `docs/qa_probe.bin` passes it; QA's added test (contents and hashes, whatever the name) fails on it, and passes without it | PASS |

**What the brief asked to check.**

- **The keys are permanent and unique.** Unique: AC3. Permanent: the
  developer's tests pin the item keys and Part I to III's, but a renamed
  Part IV detail key (say `grubber`) would have passed them. QA's fixture
  of version 1's 439 keys with their kinds and options now fails on a
  rename, a dropped key, a new kind or other options, and lets an added
  key through.
- **Every label is TPWD's wording.** AC1's test (against the developer's
  reader) and QA's second reading (against LibreOffice's): both find
  every string.
- **The logo.** TPWD's bytes (found inside the Word file), its hash, its
  source ("byte 343" of the Data stream), the terms and both credit lines
  are in the file; About shows the credits and never the picture; nothing
  in `lib/` names it.
- **No TPWD `.doc`, `.docx` or `.pdf` in the repository.** AC9 above.

**S06-2 AC7: the second reading** (QA, 2026-12-08).

- **Source:** TPWD's Word file fetched from the `source.url` on
  2026-12-08, SHA-256 `9c7675…ac96` (the file's, and design section 2's),
  turned into text by LibreOffice 24.2 (`soffice --convert-to txt`), a reader
  that shares no code with S06-17's.
- **Titles and labels, in order:** each part title and note, item title
  and note, group, label and option label of `parts` (468 strings once
  repeats such as a group over several boxes are counted once), with
  whitespace collapsed, was searched for after the previous one. All 468
  are there; two are found just before the previous one, as expected (the
  year's label is in the title line above Part I's heading; Part II's item
  repeats its part's title). Nothing is out of place by more than a line.
- **The other way:** every piece of LibreOffice's text, cut at tabs and
  runs of spaces, is in some string of `parts` except five, all expected:
  "1-D-1 Open Space Agricultural Valuation" and "Submit this plan to your
  County Tax Appraiser, not to Texas Parks and Wildlife Department" (the
  title lines), "Signature" (the ink line), TPWD's notice at the foot of
  the form (all four are `layout`'s, S06-17 AC2), and the first "1." of
  "1.  1.  HABITAT CONTROL". The file's part title is "1. HABITAT CONTROL";
  LibreOffice reads the doubled "1." from the Word file too, as S06-17's
  reader did (its reading 5), and Q226's PDF will settle which Word
  prints. **Recorded, not fixed**: `parts` is the review screen's title,
  and the printed line is `layout`'s.
- **TPWD's spelling kept:** "1 herd/3pasture", "Season deferred :",
  "partial deferment", "Owner’s Name:" (curly apostrophe), "Making census
  counts to determine population." Nothing in `parts` uses the Word
  file's status-bar texts (none says "Part VIII").
- **The credit lines:** TPWD's copyright policy
  (`https://tpwd.texas.gov/site/policies/copyright-policy`, read
  2026-12-08) asks, for non-commercial use, for "Information courtesy
  Texas Parks and Wildlife Department © 2004, (author's name if
  available)." for information used verbatim and "Artwork courtesy Texas
  Parks and Wildlife Department © 2004, (artist's name if available)."
  for graphics; 2004 (and 2006 for photos) is the example's year. The
  file's lines are those words with 2008, the form's revision year
  (07/08), and no name (none is given on the form). The policy says
  nothing of logos or trademarks; it also says no part may be sold
  without TPWD's written permission, which the file's `terms` say. As
  O63 records, whether the logo needs more than the credit is the
  owner's question to TPWD.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. Wording: TPWD's words with spaces collapsed, TPWD's spelling kept, titles ending with the form's period, an instruction as `note` | **Confirmed** by QA's second reading (all 468 strings in order) |
| 2. Two properties the design doesn't name: `note` and `group` | **Agreed.** Optional text, nothing stored depends on them, and the review screen needs both (an instruction, a heading over boxes). They are now part of the file's format 1, which a downloaded file must keep (D13): observation 5 |
| 3. Items section 7 doesn't key: the predator block's two method sets and its one "Additional Information", and the certification's date | **Agreed for all four.** The form prints one set of method boxes for the two bird items and one for the seven predators, so one key a box is right (section 7 lists them as answers of the items). The date is one of the 167 blanks, so AC3 needs its key; but design 7 and S06-8's text leave signature and date for ink: observation 4 asks the analyst to say whether S06-8 and S06-9 offer it |
| 4. Fill rule names, a wire format of the file | **Agreed.** They follow design 6.6's table (`workLogged`, `loggedAmount`, `workDates`, `workDate`, `featureCount`, `workSummary`, `anyChecked`, and 6.6's "`property…`, `owners…`, `accounts`, `year`" made exact) and section 7 (`attachments`; the food plots' two boxes and "Remote detection" as `workLogged`; nest boxes with none). `scope: activity` for the predator block's one line is needed: that line serves all of the block's items. Recorded in the design: observation 5 |
| 5. Choices: only the eight Yes and No pairs | **Agreed.** The form never says only one of a set may be ticked, and a `choice` would refuse a second (D16). Q228 (a)'s assumption: the option keys `yes` and `no` |
| 6. `carry` | **Agreed:** design 6.6's "What copies forward" and "What doesn't", rule by rule; AC1's test pins it field by field |
| 7. Kinds: "Additional Information" and Part V's box `longText`, every other blank `text` | **Agreed.** Part V's box is 252 pt high on TPWD's page (design 7) |
| 8. The credit lines' words and year | **Confirmed** against the policy, read again by QA on 2026-12-08 (above) |
| 9. `source.retrieved` stays 2026-12-07 | **Confirmed:** QA's fetch on 2026-12-08 has the same SHA-256 |
| For QA: the status-bar texts aren't used for labels | **Confirmed:** "Part VIII" (and every status-bar text QA checked) appears nowhere in the file |
| (The provider decodes the bytes itself; the type is `FormFieldDef`) | **Agreed.** `loadString`'s isolate never finishes in a widget test; the real provider is exercised by `about_screen_qa_round10a_test.dart` |

### S06-3 One list of columns, and the CSV's text

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `entry_columns_test.dart`, "S06-3 AC1: …" (3), read and run: the 23 headers and types, in design 6.9's order, against a written-out version 1 list; cost alone with two fixed decimals; the prefix check passes a column added at the end and fails a rename, a move, a removal, a new type and an insert; the list is unmodifiable. Read against design 6.9's table: the same 23 headers, types and order | PASS |
| 2 | "S06-3 AC2: …" (10): one-day and ranged dates; the four plan statuses; the activity's label, the practice, the unit's stored name (all six); no amount blanks amount and unit; cents 12345, 5, 0, none; features joined with "; " in name order ignoring case; "Logged on site" yes, no, blank, with the position as stored; late; no plan version; the instants and the rest. QA: a zero amount keeps its unit; the cost exact for every cent to 2,000,000 and the top 10,001 under the app's largest cost; the seven activity cells (observation 6) | PASS |
| 3 | `csv_text_test.dart`, "S06-3 AC3: …" (6): `EF BB BF` first, CRLF only, a whole row written out, the header alone for no rows; quoting of commas, quotes (doubled), LF, CRLF, edge spaces and a trailing tab, none for others; numbers shortest, no exponent (`1e21`, `1e-7`), cost `123.45`, `0.05`, `0.00`, `1000000.00`; dates, instants (microseconds dropped, local moments in UTC), "Yes", "No", empty cells; a value of the wrong type is an `ArgumentError`. QA's RFC 4180 round trip of 21 rows | PASS |
| 4 | "S06-3 AC4: …" (2): `=`, `+`, `-`, `@`, tab and carriage return each guarded, quoted where needed, in the notes, the practice, the performer and the features; a negative longitude, the dates and the instants unguarded; the raw value unguarded (D54). QA's round trip: every text cell is exactly `guardCsvText` of its raw value; numbers below zero unguarded | PASS |
| 5 | "S06-3 AC5: …": five entries in three orders sort by start date, then `createdAt`, then id; the list given unchanged. QA: across a year end and within one millisecond | PASS |

**What the brief asked to check.**

- **The columns are permanent (D6, D54):** AC1's prefix test.
- **UTF-8 with BOM, CRLF, RFC 4180 quoting:** AC3, and QA's independent
  reader of the text.
- **The formula guard on text cells only:** `csvCell` guards only
  `ColumnType.text`; numbers, dates, instants and yes or no are never
  guarded (AC4 and QA's round trip).
- **Dates and instants as the story says:** dates from the value's own
  year, month and day; instants converted to UTC, to the millisecond,
  with `Z`. QA's test of a local moment near midnight passes in UTC and in
  `TZ=Australia/Sydney`, where its local date is the next day.

**The developer's readings.**

| Reading | Verdict |
| --- | --- |
| 1. The cost's raw value is dollars as a `double`, written with two decimals; exact for any cost the app can store | **Confirmed.** QA's Dart sweep: every cent from 0 to 2,000,000 and the top 10,001 below 1,000,000,000 (the app's largest, `maxCostDollars`). QA's Python check of the same rounding finds the first wrong cent only above 10^16 cents |
| 2. A cell is quoted for a tab at either end as well as a space | **Agreed.** RFC 4180 lets any field be quoted, and a spreadsheet keeps the tab |
| 3. Numbers never use an exponent | **Confirmed** (`1e21`, `1e-7` and QA's -0.000001) |
| 4. Dates from their own year, month and day; instants converted to UTC | **Agreed**, and tested near midnight in Sydney (above) |
| 5. Feature names sort ignoring case, then exactly | **Agreed**, as `compareFeatureNames` without ids |

### `core/domain/` and the scans

- `core/domain/report/` (`entry_columns.dart`, `csv_text.dart`,
  `form_definition.dart`) imports only `dart:convert` and domain files;
  `ids.dart` and `stored_files.dart` gained no import; `about_texts.dart`
  imports `report/form_definition.dart`. Nothing reads the clock;
  `csvInstant`'s `toUtc()` is the conversion D2 asks for, as in
  `backup.dart` and `photo_metadata.dart`.
- `test/core/layers_test.dart` and the test-imports scan
  (`test_imports_test.dart`, S05-23) pass in the shards;
  `test_imports_allowed.txt` is unchanged. QA's tests import only `lib/`,
  packages, `test/support/` and the files' existing imports.

### T1 to T3 for the new and changed test files (round 1)

- **T1.** The developers' new files are named for their units
  (`migration_v5_to_v6_test.dart`, `report_answer_repository_test.dart`,
  `report_repository_test.dart`, `form_file_test.dart`,
  `pwd_888_bundled_test.dart` for the bundled file,
  `about_annual_report_form_test.dart` for About's row,
  `entry_columns_test.dart`, `csv_text_test.dart`). QA's tests are
  `group('QA …')`s in the units' files; the round is in each name; no file
  is named for a round.
- **T2.** No new test-to-test import: the new files import `lib/`,
  packages and `test/support/` (`report_rows.dart`, new, shared by five
  files), plus the existing `backup_support.dart` and
  `data_test_helpers.dart` that their folders' tests already import (on
  the allow-list). QA's fixture `test/support/forms/pwd_888_keys_v1.txt`
  is data, read by one test.
- **T3.** S06-1 to S06-3 add and remove no "(as built)" test. QA adds one:
  "QA S06-3 AC2 (round 1, as built, observation 6): the Activity cells
  …", which loses "(as built)" if observation 6 is closed "No change" (the
  labels are then the permanent values) and changes if the column gets
  labels of its own. That leaves **46** "(as built)" tests: round 18's 45
  in `sprint-05-report.md`, and this one.

### Defects (round 1)

None.

### Observations (round 1; not defects)

1. **v0.5.0 calls a v6 backup that holds a built report "damaged or
   unsafe"** (low now, more from v1.0; S06-1 reading 1).
   - Shown end to end: v0.5.0's code restoring a schema 6 backup with no
     report file says "made by a newer version"; with one, "This backup
     is damaged or unsafe, so it can't be restored.", from
     `checkBackupListing`, which refuses a name `FileKey.tryParse`
     doesn't know before the manifest is read.
   - v0.5.0 can't change. Until S06-13, no v0.6.0 backup holds a report.
   - Recommended: a sentence in the release notes ("A backup made with
     v0.6.0 can only be restored with v0.6.0 or later; an older version
     may call it damaged. Update the app before restoring."), and a story
     that has `prepareRestore` compare the manifest's schema version
     before `checkBackupListing` (the manifest is read with its own size
     limit), so a later folder or file name gets "made by a newer
     version". Design 6.3's last paragraph should say this.
2. **"Not blank once trimmed" takes other whitespace** (low; no change
   recommended).
   - `trim(x, char(9, 10, 13, 32))` refuses spaces, tabs and line breaks;
     a `field_key` or `app_version` of a vertical tab, a form feed, a
     no-break space or an ideographic space alone is stored
     (`file_states.kind` has the same CHECK). A NUL is refused. QA's probe
     (`qa-s06-r1-probe-checks.log`).
   - The CHECK is a backstop (D8). The domain refuses such a key
     (`isWellFormedFormKey`, which S06-4 will use) and `app_version` comes
     from the build. Nothing to change unless the architect wants the
     CHECK to match Dart's `trim`.
3. **`page_count > 0` and `size_bytes > 0` take text and fractions**
   (low; for the sync design pass).
   - SQLite orders any text above any number, so `'abc' > 0` is true: a
     row with text or 1.5 in `page_count` is stored. Then
     `ReportRepository.getYear` throws a `FormatException` for the whole
     year, not just that row: wider than AC8's tolerance (which names
     keys, values and `sections`, and holds).
   - Only another phone or a crafted backup could write it. Every INTEGER
     column of every table is the same (no table has a `typeof` CHECK),
     so this is a project-wide question for D8 and D16 before sync, not
     S06-1's.
4. **The certification's date has a key** (low; for the analyst, before
   S06-8 and S06-9).
   - `pwd888.certification.date` (Word field 473, no rule, not carried)
     is one of the 167 blanks, so AC3 and AC4 need it. Design 7, O64 and
     S06-8's text ("The signature and date are left blank, for you to
     sign in ink.") leave it for ink.
   - Recommended: S06-8 and S06-9 say whether the review offers it. QA's
     reading: don't offer it, so it prints empty, as the developer's
     reading 3 suggests.
5. **The form file's own names, not in the design** (low; for the
   architect's next revision of design 6.4 and 6.6).
   - The developer added the properties `note`, `group`,
     `catalogNotOnForm`, `publisher`, `title` and `code`, the fill rules'
     parameters `catalogKeys` and `scope`, and the exact Part I and Part V
     rule names (`ownerNames`, `ownerStreet`, `ownerCityStateZip`,
     `ownerPhone`, `propertyName`, `propertyCounty`,
     `propertyAdditionalCounties`, `accounts`, `year`, `attachments`).
   - A downloaded file passes the same parser (D13), so these are the
     file's format 1 and are never renamed. QA agrees with each (readings
     2 and 4); design 6.4's example and 6.6's table should list them.
6. **The CSV's Activity cells are the app's screen labels** (low; for the
   analyst).
   - "Census counts", not design 6.9's "Census": the column takes
     `Activity.label`, which the screens use. A change to a label
     (rewording, or Spanish, NFR-13) would change what a spreadsheet built
     on last year's export filters on, and later the Sheet's (SYN-8),
     while the headers (D54) stay.
   - QA pinned the seven values in an "(as built)" test. Recommended:
     decide whether the Activity values are permanent like the headers;
     if so, the column gets its own constant labels and the test loses
     "(as built)".
7. **Dart's `utf8.decode` drops a leading byte order mark** (trivial; for
   S06-7's tests).
   - QA's first round trip compared `utf8.decode(csvBytes(…))` with
     `csvText(…)` and failed: the decoded text has no BOM. A test of the
     written file must compare bytes (as `csv_text_test.dart` does), or a
     missing BOM would pass.
8. **Two small things** (trivial).
   - The parser checks field keys for repeats but not part keys (item
     keys repeat only with their fields, which are checked). The bundled
     file's test checks all three; a downloaded file (D13) would have only
     the parser.
   - `file_sweep.dart`'s class comment has one line of 99 characters
     ("`file_states` row is brought in line with …"); `dart format`
     doesn't wrap comments.

### The owner's phone steps (round 1)

S06-1 AC9 is the owner's, with the handoff's steps, which QA found right
for the criterion. Two notes:

- Before installing v0.6.0, make a backup with v0.5.0 ("Backup and
  restore", "Export a backup") and keep it off the phone: it is the way back if anything is wrong.
  Don't restore a v0.6.0 backup with v0.5.0 later (observation 1).
- After installing, open one photo and one document (a receipt or the
  plan's file): the upgrade rebuilt the table that says which files the
  phone holds, so a photo or document that shows as missing or won't
  open would be the sign of a problem. Then export a new backup with
  v0.6.0: it should finish as before.

### Review of the code against CLAUDE.md and the decisions (round 1)

| Rule | Finding |
| --- | --- |
| Row fields, UTC | Both new tables have `id`, `created_*`, `updated_*`, `deleted_at` (`CommonColumns`); `filed_on` is a work date (D2); instants are stamped by the write path |
| O15, D9 | One schema change, through `make-migrations` (`drift_schema_v6.json`, `database.steps.dart`, the generated tests); `_from5To6` uses only `Schema6`'s objects, creates no row, and runs in `_upgrade`'s one transaction with the foreign key check |
| D1, D5, D6, D8, D17 | The derived id; one write path with the registry's roles; wire names listed; CHECKs only of what is always true, no UNIQUE, no list CHECK |
| D13, D16, D39 | The form file has `format` and `version`; unknown kinds and rules are read and left; the terms and both credits are in the file and in About, built from it |
| D49, O63, O68 | The logo is TPWD's bytes, named only by the form's file; `parts` is TPWD's words. `reports.form_revision`'s comment still says "null when the form's pages were left out", which S06-13 changes (O68, as the backlog plans) |
| D54 | One list of columns, raw values; the guard is the CSV writer's alone |
| `core/domain/` | Pure: see above |
| O34 | American English in code, comments, tests and notes; TPWD's own words kept as TPWD prints them |
| Offline, secrets, packages | Nothing needs the network (the scripts in `tool/forms/` that fetch TPWD's files are run by hand, never by the app or CI); no secret; no package added (`pubspec.yaml` gains only `assets/forms/`) |
| Dead code | None found. `ReportFileStates.states()` and `allIncludingDeleted()` are used by the sweep; the repositories' reads wait for S06-4, S06-13 and S06-5 by plan |
| Obvious bugs | None. Observation 3 is a project-wide pattern |

### Sprint 6 (v0.6.0) status after round 1

- S06-1: **Done** (round 1), with AC9 a phone check.
- S06-2: **Done** (round 1).
- S06-3: **Done** (round 1).
- S06-17: **In progress** (Developer 2); not in this round.
- S06-4 to S06-16 and S06-18: **Todo**.

**Open defects:** none.

**For the main session:** observation 1's sentence for the release notes;
observations 4 and 6 for the analyst; observations 1, 3 and 5 for the
architect.

**Phone checks left for the owner** (they don't hold the release): S06-1
AC9, with QA's notes above, and those carried from Sprint 5
(`sprint-06.md`, "Phone checks carried from Sprint 5").

## Round 2: S06-4, S06-5 and S06-17

On 2026-12-08, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard d72a886` ("Merge S06-4 and S06-5 …"). S06-4 and
S06-5 are one commit, `ad48144`, built on `d581a4d`; S06-17's second part
is `1f670c4` (merged as `62bc55d`). The architect's design pass
(`c0766de`: Q228's answer and 6.7's rule 7) and the analyst's backlog
update (`448a623`) are in the base. QA touched no file under `app/lib/`
and none of the files Developer 2 is changing (`pwd_888.json`, the
generator, the fonts, `form_file.dart`). `sprint-06` moved on to
`760b0ef` (S06-19, S06-10) during the round; this round covers only the
three stories, on `d72a886`.

| Story | Criteria | PASS | FAIL | Waiting | Status |
| --- | --- | --- | --- | --- | --- |
| S06-4 Answers: writing them, and starting from last year | 7 | 6 | 1 (AC7) | 0 | Failed QA (D06-1) |
| S06-5 The year's report: the model | 9 | 9 | 0 | 0 | Done |
| S06-17 The form's page, measured | 8 | 7 | 0 | 1 (AC8, O66) | Done except AC8 (waits for O66) |

- **One defect, minor: D06-1.** S06-4 AC7 (rewritten on 2026-12-08 from
  round 1's observation 8) asks the parser to refuse a part key used
  twice. It doesn't: it refuses `item_for` keys and repeated field keys
  only. Everything else in S06-4 holds, including Q228's two values as
  the architect answered them.
- **S06-5 holds:** the model reads no clock or zone, the inputs are read
  in one transaction, the PDF's work and the CSV's rows are the same
  `ExportedEntry` objects, the sections follow design 6.7 and O68, and
  the provider watches exactly the tables `readInputs` reads (QA's
  statement probe).
- **S06-17 reproduces and measures true.** QA ran the measuring script
  from a `git archive` copy: the measured file and the logo came out byte
  for byte. The generator, run on both the committed form file and the
  one before S06-17 (no `layout`), gave the committed form file and
  reference table byte for byte. QA's own pdfminer reader found every one
  of the 301 measured blocks' 438 labels, 271 boxes and 285 heights on
  TPWD's PDF of the PWD-885 within 0.5 pt. AC8 waits for the owner's PDF
  (O66).
- **Observations 9 to 13** are new (below); none blocks a story. QA
  added 20 tests (one skipped with D06-1's ID); four are "(as built)"
  (observations 10 to 13).

### Results of analyze and test (round 2)

Run from `app/` after `git reset --hard d72a886`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's five changed and two new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,149 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), at most two at a time, with QA's tests | All passed: **10,147 passed, 13 skipped, 0 failed** (725 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 242 files, 3,355 passed, 7 skipped (20:09), QA's 6 (one skipped, D06-1). Shard 2: 242 files, 3,491 passed, 1 skipped (22:51, beside shard 1), QA's 3. Shard 3: 241 files, 3,301 passed, 5 skipped (20:53, beside shard 2 and then the Sydney run), QA's 11. No shard hung. The 13 skipped are the 12 before this round and D06-1's |
| `TZ=Australia/Sydney`: the three stories' test files and QA's (14 files: `test/core/domain/report/` (4), `report_answer_repository_test.dart`, `report_service_test.dart`, `report_providers_test.dart`, `wire_names_test.dart`, `form_file_test.dart`, `form_file_qa_test.dart`, `catalog_test.dart`, `generate_form_layout_test.dart`, `generate_form_layout_qa_test.dart`, `pwd_888_measured_test.dart`) | All passed: 229 passed, 1 skipped (D06-1) |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s06-r2-shard1.log` to `qa-s06-r2-shard3.log`, with
  `qa-s06-r2-shardk-files.txt` for each shard's file list and `.start`
  and `.end` for its times (Unix seconds); `qa-s06-r2-sydney.log`;
  `qa-s06-r2-setup.log`, `qa-s06-r2-analyze.log`, `qa-s06-r2-format.log`;
- for S06-17: `qa-s06-r2-measure.log` (the measuring run in
  `qa-s06-r2-clone/`), `qa-s06-r2-regen.log` (the generator, through
  `qa-s06-r2-scripts/regen.sh` and `regen.dart`), `qa-s06-r2-spot-all.log`
  and `qa-s06-r2-spot.log` (QA's reader, `qa-s06-r2-scripts/spot.py`),
  `qa-s06-r2-libreoffice.log` (AC5; LibreOffice's PDF in
  `qa-s06-r2-lo/out/`). TPWD's files were read in place from
  `dev-s06-17-tpwd/`, only with `python3 -I`, by scripts kept outside it.

**QA's tests (20: 19 run and passing, 1 skipped with D06-1's ID)**, all
formatted, filed by unit (T1), importing only `lib/`, packages, `tool/`
and the support files their folders already import (T2):

- `test/core/catalog/form_file_qa_test.dart` (new: the parser's QA file;
  2), `group('QA S06-4 AC7 (round 2): repeated part keys')`: the
  fixture with two parts reads; "(round 2, D06-1): a form file with a
  part key used twice is refused …", **skipped** with D06-1's ID (run
  without the skip, it fails: the file is read).
- `test/core/domain/report/answer_rules_test.dart`, `group('QA S06-4
  (round 2)')` (3): every item and catalog key pair of the bundled form
  makes an `item_for` key that reads back to the pair, takes `yes` or
  `no` and carries, and every other catalog practice with each item is
  refused (over 1,000 keys); `pwd888.certification.date` is a
  200-character `text` with no rule that doesn't carry, and nothing of
  Part V carries; a package document key with capitals or spaces in its
  id is malformed.
- `test/core/data/report_answer_repository_test.dart`, `group('QA S06-4
  (round 2)')` (2): the validation is the repository's (D11):
  `RowWriter`, where a change from another phone lands, stores a choice
  value and a text this build refuses, and `writeAnswer` still refuses
  them; 500 ids from `newId()` all make well-formed, accepted
  `package.document.<id>` keys.
- `test/core/data/report_service_test.dart` (3): `group('QA S06-4 AC5
  (round 2)')`: with all 439 fields of the bundled form answered in 2025,
  "Start from last year" copies exactly the fields marked `carry` (never
  `pwd888.certification.date`), each with its value and 2025; "(as built,
  observation 10)": an `item_for` answer for a practice listed in one item
  only is copied. `group('QA S06-5 AC2 (round 2)')`: a drift
  `QueryInterceptor` records `readInputs`' statements; the tables they
  read are exactly `reportTables`, so the provider is worked out again on
  every table the report reads, and on no other.
- `test/core/domain/report/year_report_test.dart`, `group('QA S06-5
  (round 2)')` (5): the versions in effect at the year's first and last
  days and, in the current year, up to today (ended Dec 31 before: out;
  Jan 1 only: in; from tomorrow: out; a draft: never); "(as built,
  observation 12)": the cover leaves off a version whose plan years ended
  while the CSV names it; "Work by activity" and the CSV hold each live
  entry of the year once, as the same `ExportedEntry` object, whatever its
  practice (one no plan has included), Jan 1 and Dec 31 in, the days
  either side out, one CSV row each; "(as built, observation 11)": "Logged
  on site" is "No" with no boundary or an unreadable one, blank with no
  position; each section only with something behind it (a feature's photo
  alone, the property's own document answered `yes`, an entry's documents
  all answered `no`).
- `test/core/app/report_providers_test.dart`, `group('QA S06-5 (round
  2)')` (1): the report is worked out again when work is logged and when
  the entry is deleted (with its `work` section).
- `test/tool/generate_form_layout_qa_test.dart` (new: `flowForm`'s QA
  file; 4): rule 7 moves no ink on the committed layout (without b328,
  every other block keeps its page and top; every block that draws ends
  by 720 pt; the last one that draws is on page 9); the certification date
  and the signature line are on page 9; several empty blocks at the end
  stay on the last page; "(as built, observation 13)": an empty block at
  the end that starts a page still opens one.

### S06-4 Answers: writing them, and starting from last year

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_answer_repository_test.dart`, "S06-4: writing answers", read and run: the first answer inserts with `reportAnswerId`'s id through `RowWriter` (stamped, no history for the insert); the same value again (and with spaces around it) leaves the row and `changes` unchanged (`RowWriter.update` writes nothing when no column differs, read); "Use the app's value" keeps the row with null, and writes nothing with no row | PASS |
| 2 | `answer_rules_test.dart`, "S06-4 AC2" (16), and the repository's "S06-4 AC2: refused as WriteRefused(invalid), writing nothing" (10), read and run against the rewritten criterion: each refusal and acceptance it lists, `item_for` per Q228 (b) and the empty `choice` per Q228 (a); the year judged on the local date at 00:30 on Jan 1, 2027. One domain function, `answerProblem`, is called by the repository's `_check` before every write (`writeAnswer`, `saveAnswers`, `keepAnswer`); no other caller in `lib/` (the editor is S06-9's). QA: every item and catalog key pair of the bundled form and over 1,000 it doesn't have; capitals in a document id; `newId()`'s ids; `RowWriter` below the repository validates nothing (D11: a change from another phone skips validations; `readsAsAnswer` reads such rows as no answer). The wire names: `wire_names_test.dart` holds `answerYes`, `answerNo`, `choiceNeither`, `packageDocumentKey`, `itemForKey` and the two segments to `answerKeyForms`, `emptyChoiceValue` and `openTextValues` | PASS |
| 3 | `report_answer_repository_test.dart`: only fields that differ from what the editor opened with are written; a field another write changed meanwhile keeps that write's value; a field changed back, or only by spaces, isn't written | PASS |
| 4 | "S06-4 AC4" (6) and `report_service_test.dart`'s last S06-4 test: editing, "Use the app's value" and "Keep" clear `copied_from_year` in the same write, one stamp | PASS |
| 5 | `report_service_test.dart`, "S06-4 AC5" (12), read and run: what carries and what doesn't, `item_for` `yes` and `no`, a pair the form lacks left; the latest earlier year with any live non-null answer; into no row or a null value only; unknown keys untouched byte for byte; run twice and two databases give the same rows; one transaction; future year and deleted property refused. `startFromYear` read: one `db.transaction`; `readsAsAnswer` and `answerSpec(…).carry` decide each copy. QA: all 439 fields answered, exactly the `carry` ones copied, `pwd888.certification.date` never | PASS |
| 6 | "S06-4 AC6": four changes of a value, each in `changes` with the earlier value | PASS |
| 7 | `form_file_test.dart`, "S06-4: item_for is reserved" (7): `item_for`, `item_for.habitat` and `item_former` refused as part and item keys. `catalog_test.dart`: no key in `practices.json` has a dot. **A part key used twice is read, not refused** (QA's test, skipped with D06-1's ID) | **FAIL (D06-1)** |

**What the brief asked to check.**

- **Q228 as built.** A `choice`'s spec holds its options' keys then `''`
  (`_fieldSpec`); a check takes only `yes` or `no`. `item_for` keys are
  `<form>.item_for.<catalogKey>.<itemKey>`, valued `yes` or `no`,
  `carry` true, valid only for an item the form has whose `catalogKeys`
  lists the catalog key. `itemForPartsOf` splits at the first dot after
  the segment, which reads one way because no catalog key has a dot and
  no part or item key may start with `item_for` (both pinned). They
  carry (AC5 and QA's all-fields test).
- **The criteria as the analyst rewrote them:** checked one by one
  above against the text of 2026-12-08. Only AC7's part-key clause fails.
- **Wire names pinned:** yes (AC2's row).
- **Validations in one domain function (D11), skipped for other
  phones:** yes (AC2's row). There is no sync path yet; the evidence is
  that the write path itself (`RowWriter`) validates nothing and the
  repository is its only caller in `lib/`.

**Developer 1's open readings, QA's view.**

| Reading | QA's view |
| --- | --- |
| 1 (S06-4 reading 2). "The latest earlier year": with any live answer that reads as one (as built), or with one to copy (the story's note) | **Keep as built.** It is AC5's wording, design 6.6's ("the latest earlier year that has any") and S06-9 AC4's ("2025 being the latest earlier year with answers"), and the text "No answers to copy from 2025." can only show under this reading. The note is the outlier: observation 9 asks the analyst to align it. No code change |
| 2 (S06-4 reading 7). `pwd888.certification.date` as an ordinary 200-character text that doesn't carry | **Fits.** Design 7 keeps the key and leaves the date for ink; what keeps it blank is S06-6 AC10 (the model ignores whatever is stored) and S06-9 (no editor offers it), not a refusal here. The repository accepting a write nobody offers is harmless, and refusing it would add a rule design 6.10 doesn't list. QA pinned its spec (text, 200, no rule, not carried) and that the copy never takes it. No observation |
| 3 (S06-4 reading 1). An `item_for` pair whose practice the form lists in one item only is accepted | **Accept; no change recommended,** but it is the architect's to say: observation 10. Design 6.6 and 6.10 refuse only a missing item or an unlisted catalog key; tying validity to how many items list a practice would make a stored row's meaning depend on the form's revision |
| 4 (S06-5 reading 3). The CSV's "Logged on site" is "No" with no boundary, or one this build can't read | **Disagree:** "No" says the work wasn't on site when nothing could judge it. Recommended: blank for both, like "not recorded"; decided before S06-7 writes the file. Observation 11 |
| 5a (S06-5 reading 5). A photo is on this phone with its original or its display copy | **Agree:** the report's copies come from the display copy (design 6.7), which can be made again from the original |
| 5b (S06-5 reading 6). The CSV's photo and document counts include every live item of the entry | **Agree:** design 6.9 says "How many", and the row describes the entry, not the package. QA's AC8 test pins a document answered `no` still counted |
| 5c (S06-5 reading 4). "Every version in effect during the year" means versions whose plan years include the year | **Disagree,** because the cover and the CSV then disagree: a version in effect in January whose plan years ended the year before is off the cover, while the CSV's "Plan version" (by `versionInEffectOn`, dates only) names it for the work logged under it. Observation 12 |

### S06-5 The year's report: the model

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `year_report_test.dart`, "S06-5 AC1" (2): the same inputs give an equal report (written out whole, the CSV text included); the date built is `today` as passed. `core/domain/no_flutter_imports_test.dart` (S03-24's scan of `core/domain/`, recursive, failing on `toLocal()` and `DateTime.now()`) passes in the shards; `grep` of `core/domain/report/` finds no clock or zone read (only `csv_text.dart`'s `toUtc()`, D2's conversion) | PASS |
| 2 | `report_service_test.dart`, "S06-5 AC2" (10), read and run, with the transaction test (a rename and an answer written while it reads are seen both or neither); `readInputs` read: one `db.transaction`. QA: the tables it reads are exactly `reportTables` | PASS |
| 3 | "S06-5 AC3" (3). QA: the year's first and last days, the current year up to today, drafts. The plan-years filter is observation 12 | PASS |
| 4 | "S06-5 AC4": the summary written out equals `buildYearDashboard`'s | PASS |
| 5 | "S06-5 AC5" (3). QA: each live entry once in both, the same `ExportedEntry` objects, one CSV row each; the year's first and last days; an unknown practice. "No" with no boundary is observation 11 | PASS |
| 6 | "S06-5 AC6" (3): the year's included photos, by the entry's year or the year taken, missing ones marked; Dec 31 and Jan 1 | PASS |
| 7 | "S06-5 AC7" (2): entry documents in unless `no`, the property's own out unless `yes`, plan files never; page, sent separately, missing | PASS |
| 8 | "S06-5 AC8" (4): 6.7's order, `form` and `cover` always (O68), census, map and expenses absent, each empty section absent, no plan: no summary and the report still builds. QA: sections from a feature's photo alone, from the property's own document alone, and none from documents all answered `no` | PASS |
| 9 | "S06-5 AC9" in both files: 2025's versions, map and boundary; today's owners and tract | PASS |

**What the brief asked to check.**

- **No clock or zone in `buildYearReport`:** AC1's row. The local dates
  (when an entry was saved, a photo's taken and added dates) are worked
  out in `readInputs` with `toLocal()`, in the data layer (S06-5
  reading 2).
- **`readInputs` in one transaction:** AC2's row.
- **The PDF model and the CSV from the same entries:** each
  `ReportWorkEntry` builds its `ExportedEntry` in `_workEntry`, and
  `exportedEntries` is those objects sorted; QA's test checks identity.
- **The sections, with O68:** AC8's row; `sections` is a getter over what
  is there, `form` and `cover` first, always.
- **`yearReportProvider` is worked out again when rows change:** a
  `customSelect` watched over `reportTables` (15 tables), mapped to
  `readInputs` and `buildYearReport`; it also watches today, the form,
  the catalog and the county directory. The developer's tests (an
  answer, an owner, the property deleted), QA's (an entry logged and
  deleted), and QA's probe that the 15 tables are exactly those read.
- **Local dates near midnight, UTC and Sydney (observation 85):** the
  date tests use 00:30 local time (an entry saved on Jan 1, 2027; a photo
  taken on May 6; the report built on Jan 1, 2027), where Sydney's UTC
  date differs, so a UTC read fails there (the developer's probe). QA's
  Sydney run: 229 passed, 1 skipped (D06-1), with the date tests at 00:30 local time.

### S06-17 The form's page, measured

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `[manual]`, QA, 2026-12-08: a `git archive` of `d72a886`'s `tool/forms/` and outputs into `qa-s06-r2-clone/`, the two outputs removed; TPWD's three files' SHA-256s equal `sources.py`'s and design 2's; `python3 -I …/measure_pwd888.py` (9.5 s; pdfminer.six 20260107, the README's pin) wrote `pwd-888-measured.json` and the logo, **byte for byte the committed files** (`cmp`); no bytecode written. The README says how to fetch, check, measure and generate. `git ls-files` (1,305 files): no `.doc`, `.docx`, `.pdf`, `.rtf` or `.odt`, no file with one of TPWD's SHA-256s, no OLE2, PDF or `.docx` header (round 1's scan, repeated; round 1's committed test also runs in the shards). QA did not fetch from TPWD again (the developer did, from a fresh clone) | PASS |
| 2 | `pwd_888_measured_test.dart`, "S06-17 AC2" (10), read and run. QA's own reader (`spot.py`: pdfminer only, no code of `tool/forms/`): for all 301 measured blocks, each of 438 labels found on the TPWD PDF page and top the block names, its first character within 0.5 pt across and its baseline within 0.5 pt, spelling the label, in the family and weight recorded (Times New Roman for the account number); each of 271 boxes found as a drawn rectangle within 0.5 pt; 285 block heights equal to the next block's top within 0.5 pt. 0 problems | PASS |
| 3 | `[manual]` and "S06-17 AC3" (4): the measuring run prints the computed blocks 1, 2, 14 to 24, 27, 29 to 35, 37, 317 to 320 and 325 (27; 301 measured), as the handoff lists them and design 6.7 records; each measured block names its PWD-885 block, page and top (QA's reader used them) | PASS |
| 4 | `pwd_888_measured_test.dart`, "S06-17 AC4" (8): six page-break characters in four rows, 13 tables, 288 rows, 476 fields (280, 167, 29), the logo's hash | PASS |
| 5 | `[manual]`, QA's rerun: LibreOffice 24.2.7.2 converted TPWD's Word file (a fresh profile in the scratchpad); `check_libreoffice.py`: 143 labels with no box before them, 126 within 0.5 pt (median 0.11), 17 over (0.53 to 1.84 pt) and 2 not found: exactly the handoff's list and reasons (the six erosion "Additional Information:" at +1.82, cell padding; the eleven zero-padding cells at −0.53 to −1.56; b38's clipped "1." and b317's second line). The script exits 1 by design on any difference; each is explained, and QA's reader confirms Word's places on TPWD's own PDF | PASS |
| 6 | `generate_form_layout_test.dart`, "S06-17 AC6" (5). QA ran the generator's `generateFormLayout` (through `regen.dart`, outputs in the scratchpad, the committed files untouched) on the freshly measured file, once with the committed form file and once with the one before S06-17 (`62bc55d^`, no `layout`): both gave the committed `pwd_888.json` (SHA-256 `dceede…3f52`) and `pwd_888_reference.json` (`f2f36b…83c6`) byte for byte, 328 blocks, 9 pages | PASS |
| 7 | "S06-17 AC7" (7), read and run; the reference table's pages, first and last blocks and content bottoms equal the handoff's table (page 1 runs to 709.43 pt). `flowForm` read against design 6.7's rules 1 to 7. QA: without the trailing b328 every block keeps its page and top (rule 7 moves no ink), every block that draws ends by 720 pt, the page to sign is 9; observation 13 on an edge the PWD-888 doesn't have | PASS |
| 8 | Waits for O66 (the owner's PDF of the blank form saved from Word, Q226). Not run; not a failure | Waiting (O66) |

**What the brief asked to check.**

- **The generator's output, byte for byte:** AC6's row.
- **Measured blocks against TPWD's PDF:** AC2's row: every measured
  block, not only a sample.
- **`flowForm`'s nine pages and rule 7:** AC7's row. Rule 7 as built
  places blocks after the last one that draws without a fit check, so
  only b328 (13.8 pt, printing nothing) runs past 720 pt (page 9's blocks
  end at 726.88, its ink at 713.08). Two edges for S06-10's `layoutForm`,
  neither in the PWD-888: a trailing empty block that starts a page still
  opens one (observation 13); a drawing block that keeps with a trailing
  empty block moves with it, which is rule 3's doing, not rule 7's.
- **No Word or PDF file of TPWD's in `git ls-files`:** AC1's row.
- **`_hold_at` (S06-19's):** confirmed: 53 upright rules, 40 of them full
  height, all 40 held to `bottom`. **Nothing else in S06-17 depends on
  it:** `flowForm` reads no `hold`; the reference table drops `hold` from
  every placed item (`_placed`); `pwd_888_measured_test.dart` only checks
  that a `vrule`'s `hold` is top, center or bottom. It matters only where
  a row grows (S06-10, S06-19).

### Defects (round 2)

| ID | Story | Severity | Steps or failing test | Expected | Actual |
| --- | --- | --- | --- | --- | --- |
| D06-1 | S06-4 AC7 | minor | `QA S06-4 AC7 (round 2, D06-1): a form file with a part key used twice is refused, as a repeated field key is, even when the two parts' items differ` (`app/test/core/catalog/form_file_qa_test.dart`, skipped with the ID): a form file with two parts keyed `part4.habitat`, holding the items `habitat.brush` and `habitat.burning` | `parseFormDefinition` throws a `FormatException`, as for a repeated field key (AC7, from round 1's observation 8) | The file is read. `_Parser` keeps `_seen` for field keys only; `_formKey` checks a part or item key's form and the `item_for` reservation, not repeats. The bundled file's own test checks part keys, so only a downloaded form file (D13) is exposed. Fix: refuse a repeated part key in `part()`, and drop the test's `skip`. `form_file.dart` is shared with S06-10 (Developer 2): whoever lands second rebases |

### Observations (round 2; not defects)

9. **"The latest earlier year": the story's note and its criterion
   differ** (trivial; for the analyst). S06-4's note says "the latest
   year before this one with an answer to copy"; AC5, design 6.6 and
   S06-9 AC4 say the latest with any answer, and "No answers to copy from
   2025." needs that reading. Built to AC5 (Developer 1's reading 2).
   Recommended: reword the note; no code change.
10. **An `item_for` answer for a practice the form lists in one item
    only is accepted and carried** (low; for the architect). For example
    `pwd888.item_for.brush_management.habitat.brush_management`. S06-6
    reads `item_for` only for practices with several candidates, so such
    a row is inert, but it is stored and copied forward. Design 6.6 and
    6.10 refuse only a missing item or an unlisted catalog key.
    Recommended: no change (a pair's meaning shouldn't depend on how many
    items list a practice in one revision of the form). QA's test "(as
    built, observation 10)" loses "(as built)" if this is closed "No
    change"; the developer's line in "S06-4 AC2, Q228 (b): an item_for
    answer is refused …" ("An item that is the practice's only one is a
    pair the form has") changes if the answer is to refuse.
11. **The CSV's "Logged on site" is "No" when no boundary could judge
    it** (low; for the analyst, before S06-7 writes the file). With no
    boundary, or one this build can't read, an entry logged with a
    position is "No"; design 6.9 names only "not recorded" as blank. "No"
    reads as "not on site" to whoever gets the file. Recommended: blank
    for `noBoundary` and `unreadableBoundary` too (both mean "can't
    say"), and "No" for outside and too rough: one `switch` in
    `_workEntry`. QA's test "(as built, observation 11)" changes with the
    answer.
12. **The cover's versions and the CSV's "Plan version" can disagree**
    (low; for the analyst). The cover lists versions in effect during the
    year whose plan years include it (Developer 1's reading 4); the CSV's
    "Plan version" is the version in effect on the start date by its
    dates alone (design 6.9). A version still in effect in January whose
    plan years ended the year before is off the cover, yet the CSV names
    it for January's work. Recommended: the cover lists every version in
    effect on any day of the year by its dates (S06-5 AC3's words), so
    every version the CSV names is on the cover. QA's test "(as built,
    observation 12)" changes with the answer.
13. **`flowForm` lets a trailing empty block that starts a page open
    one** (trivial; for S06-10's `layoutForm`). Rule 7 says blocks after
    the last that draws "never start a page"; `flowForm` applies a forced
    start before it looks for trailing blocks. No PWD-888 block is like
    that (b328 doesn't start a page), so the blank form and the reference
    table are right. Recommended: `layoutForm` applies rule 7 to forced
    starts too, and `flowForm` follows when the generator is next
    changed. QA's test "(as built, observation 13)" changes then.

### T1 to T3 for the new and changed test files (round 2)

- **T1.** The developers' new files are named for their units
  (`answer_rules_test.dart`, `report_service_test.dart`,
  `year_report_test.dart`, `report_providers_test.dart`,
  `generate_form_layout_test.dart`). QA's tests are `group('QA …')`s in
  the units' files, or in the unit's one QA file
  (`form_file_qa_test.dart` and `generate_form_layout_qa_test.dart`,
  new: those two units' test files are being changed by S06-10 and S06-19
  at the same time, so QA kept out of them). The round is in each name.
- **T2.** No new test-to-test import. QA's files import `lib/`,
  packages, `tool/generate_form_layout.dart` (as the developer's test
  does) and the support files their folders already import
  (`data_test_helpers.dart`, `photo_test_helpers.dart`).
- **T3.** S06-4, S06-5 and S06-17 add and remove no "(as built)" test.
  QA adds four, each naming its observation: "QA S06-4 AC5 (round 2, as
  built, observation 10) …" in `report_service_test.dart`; "QA S06-5 AC3,
  AC5 (round 2, as built, observation 12) …" and "QA S06-5 AC5 (round 2,
  as built, observation 11) …" in `year_report_test.dart`; "QA S06-17 AC7
  (round 2, as built, observation 13) …" in
  `generate_form_layout_qa_test.dart`. Each loses "(as built)" if its
  observation is closed "No change", and is changed or deleted by the
  story that changes the behavior. With round 1's one (observation 6,
  which S06-7 renames) and Sprint 5's 45, **50** "(as built)" tests
  remain.

### Review of the code (round 2)

| Rule | Finding |
| --- | --- |
| D1, D5, D11, D41, D45 | Derived ids; every answer write through `RowWriter`; one validation (`answerProblem`) before every write, refused as `WriteRefused(invalid)` or `(gone)`; an editor's save writes only what changed |
| D6 | `yes`, `no`, `''`, `package.document.<id>`, `pwd888.item_for.<catalogKey>.<itemKey>` and the section keys listed in `wire_names_test.dart` and held to the code's constants |
| D16 | Unknown keys and impossible values are kept, read as no answer, never copied or rewritten |
| `core/domain/` | `answer_rules.dart`, `report_inputs.dart` and `year_report.dart` import only domain files; no clock or zone |
| Offline, secrets, packages | Nothing needs the network (the scripts in `tool/forms/` are run by hand); no secret; no package added |
| Dead code | `candidateItems` and `latestEarlierYear` wait for S06-6 and S06-9 by plan; nothing else unused |
| Obvious bugs | D06-1. Also noted, not a defect: `startFromYear` keys the target year by field key, so with two live rows for one key (only a merge could leave them) the later one by id decides whether the key is filled; harmless while ids are derived |

### Sprint 6 (v0.6.0) status after round 2

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Failed QA** (round 2): D06-1.
- S06-5: **Done** (round 2).
- S06-17: **Done except AC8** (round 2); AC8 waits for O66.
- S06-6 to S06-16 and S06-18 to S06-20: not in this round.

**Open defects:** D06-1 (minor), for Developer 1, or whoever next
changes `form_file.dart` (S06-10 touches it too).

**For the main session:** observations 9, 11 and 12 for the analyst (11
and 12 before S06-7 writes the CSV); observation 10 for the architect;
observation 13 for S06-10's developer.

## Round 3: S06-4 (D06-1 retest), S06-5 AC10, S06-6, S06-7, S06-10 and S06-19

On 2026-12-10, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard ee876b8` ("Record O70 (Q236) and O71 (Q235)"). The
stories are these commits: S06-19 and S06-10, `0d0c84f` (merged as
`760b0ef`); D06-1's fix, `a22d10e` (merged as `7299e09`); S06-7, S06-6
and S06-5 AC10, `0d6bf32` (merged as `ab64341`). The architect's round 3
(`95807a6`: Q233 "No change", Q234 "Yes, and `layoutForm` already does")
and the owner's O69 to O71 are in the base. `512c06f` (S06-11: `pdf` and
the renderer) is in the tree too; S06-11 is not in this round, and its
tests ran only as part of the shards. QA touched no file under `app/lib/`;
in `docs/backlog/sprint-06.md` it changed only the six stories' Status
lines and added round 3's observation.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-4 Answers: writing them, and starting from last year | 7 | 7 | 0 | 0 | Done (D06-1 fixed) |
| S06-5 The year's report: the model (AC10 this round; AC1 to AC9 round 2) | 10 | 10 | 0 | 0 | Done |
| S06-6 Working out the form | 10 | 10 | 0 | 0 | Done |
| S06-7 Export CSV, and the report screen's route | 9 | 8 | 0 | 1 (AC7) | Done (AC7 a phone check) |
| S06-10 The form's pages: layout, growth, fonts and characters | 14 | 14 | 0 | 0 | Done |
| S06-19 The layout says how a row grows: `room` and `stretch` | 4 | 4 | 0 | 0 | Done |

- **No defect.** D06-1 is fixed: `_Parser.part()` refuses a repeated part
  key, and QA's round 2 test, which failed on round 2's code, now runs
  (no `skip`) and passes.
- **The architect's two round 3 additions hold, as built.** S06-6 AC6: an
  `item_for` answer, `yes` or `no`, for any of the 42 catalog practices
  the bundled form lists in one item only changes nothing, field for
  field, in Part II and in the advice (QA's test; it fails when the code
  reads such an answer). S06-10 AC7, rule 7: an empty block at the form's
  end that the form's file marks as starting a page opens no page;
  `layoutForm` already skips the forced start for a trailing block (QA's
  tests on the bundled file with b328 so marked, and on small layouts;
  they fail with that skip removed). `flowForm` still has the edge
  (observation 13), as the design says, until S06-17 AC7's change.
- **S06-5 AC10:** the cover lists every version in effect on some day of
  the year by its dates alone; QA's 365 entries, one on each day of 2026,
  name only versions on the cover.
- **S06-7 AC9:** "Logged on site" is blank with no boundary and with an
  unreadable one, also end to end from the database's rows (QA's test).
- **S06-19 reproduces:** QA's run of the measuring scripts from a `git
  archive` of `ee876b8` wrote the committed measured file and logo byte
  for byte; QA's own reader of the form file finds the pinned rooms, 31
  one-line blanks, and 44 `stretch` rules of 53 in 22 blocks by the
  half-height rule, exactly.
- **One observation, 14 (the fonts' source),** for the main session and
  the owner. QA added 9 tests and renamed 1 (T3).

### Results of analyze and test (round 3)

Run from `app/` after `git reset --hard ee876b8`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's two changed and two new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,191 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | All passed: **10,352 passed, 12 skipped, 0 failed** (741 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 247 files, 3,275 passed, 8 skipped (28:26), QA's 3 new (`report_service_test.dart` 1, `form_values_qa_test.dart` 2) and the renamed one. Shard 2: 247 files, 3,449 passed, 1 skipped (19:52), QA's 3 (`form_layout_qa_test.dart`). Shard 3: 247 files, 3,628 passed, 3 skipped (16:49), QA's 3 (`year_report_test.dart`). The 12 skipped are round 2's 13 less D06-1's, which now runs. **A first attempt was cut off:** shards 1 and 2 started together beside two other agents' runs, and the machine's memory limit killed both shards' compilers (`dart:frontend_s`, the kernel's log) at about 22 minutes, so the runs hung with no failure reported. QA stopped them by process ID (logs kept as `qa-s06-r3-shardk-attempt1-oom.log`) and reran the three shards one at a time, whole; no file was cut off in the runs counted here (each ends "All tests passed!" and no test is reported failed) |
| `TZ=Australia/Sydney`: the files with QA's date tests and the stories' date tests (14 files: `year_report_test.dart`, `report_service_test.dart`, `form_values_qa_test.dart`, `form_layout_qa_test.dart`, `test/features/reports/` (2), `export_names_test.dart`, `entry_columns_test.dart`, `csv_text_test.dart`, `form_values_test.dart`, `fill_rules_test.dart`, `report_advice_test.dart`, `report_providers_test.dart`; the developer's list and QA's) | All passed: 186. QA's AC10 dates are calendar dates (D2); S06-7 AC1's 00:30 local on Jan 1, 2027 is Dec 31 in UTC there (observation 85) |
| Before the shards (UTC): the stories' folders and files (`test/core/domain/report`, `test/core/catalog`, `test/tool`, `test/features/reports`, `test/core/report`, `report_service_test.dart`, `report_answer_repository_test.dart`, `app_licenses_test.dart`, `no_flutter_imports_test.dart`, `layers_test.dart`) | All passed: 649 |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s06-r3-shard1.log` to `qa-s06-r3-shard3.log`, with
  `qa-s06-r3-shardk-files.txt` for each shard's file list and `.start`
  and `.end` for its times (Unix seconds); `qa-s06-r3-sydney.log`;
  `qa-s06-r3-stories.log`; `qa-s06-r3-setup.log`,
  `qa-s06-r3-analyze.log`, `qa-s06-r3-format.log`;
- S06-19: `qa-s06-r3-measure.log` (the measuring run in
  `qa-s06-r3-clone/`, from `qa-s06-r3-clone.tar`, TPWD's three files read
  in place from `dev-s06-17-tpwd/` with `python3 -I`, their SHA-256s
  `sources.py`'s) and `qa-s06-r3-s06-19-check.log` (QA's reader,
  `qa-s06-r3-scripts/s06_19_check.py`, against the files at `448a623`,
  `qa-s06-r3-pwd888-448a623.json` and `qa-s06-r3-ref-448a623.json`);
- S06-10 AC1: `qa-s06-r3-fontwidths.log` (QA's reader of `head`, `hhea`,
  `hmtx` and `cmap`, `qa-s06-r3-scripts/fontwidths.py`);
  `qa-s06-r3-fonts-dl/` (the release download, refused: HTTP 403);
- the probes: `qa-s06-r3-probe/app` (a `git archive` of `ee876b8`'s
  `app/` with QA's test files; `app/lib/` there was changed for each probe
  and changed back, the worktree's never).

**QA's tests (9 new, 1 renamed)**, all run and passing, formatted, filed
by unit (T1), importing only `lib/`, packages and `test/support/` (T2):

- `test/core/domain/report/form_layout_qa_test.dart` (new: `layoutForm`'s
  QA file; 3), `group('QA S06-10 AC7 (round 3): rule 7 comes before rule
  2')`: the bundled form file with b328 marked `startsPage`, read by
  `parseFormDefinition`, lays out in nine pages with every block where the
  blank form has it and the same `pageOfField`, and in ten with rule 7
  off; with Part V's box at 19 lines and a two-line date the marked b328
  stays on page 10 beside the notice and opens no eleventh; small
  layouts: one or two trailing empty blocks that start a page open none,
  even when the page is full (the trailing block lies past 720 pt); an
  empty block that starts a page with a drawing block after it still
  opens one (rule 2); a block that stays with the next keeps its page
  when the next is a trailing forced start; and each case opens a page
  with rule 7 off.
- `test/core/domain/report/form_values_qa_test.dart` (new: `fillForm`'s
  QA file; 2), `group('QA S06-6 AC6 (round 3): …')`: the bundled form's
  one-item practices (42) and shared ones (5: riparian and wetland, the
  two predator practices, forage/grazing/burning/reseeding, nongame
  surveys); for each of the 42, with work logged, no answer, `yes` and
  `no` give the same form, every field's value, source, app value and
  copied year, every item's practices and candidates, the lines of their
  own, Part II, `printedValues` and the advice; the practice fills its
  one item and no item has a candidate.
- `test/core/domain/report/year_report_test.dart`, `group('QA S06-5 AC10
  (round 3): …')` (3): a past year with a version in effect on Jan 1 only
  (plan years ended the year before) and one from Dec 31 only, both on
  the cover, one ended Dec 31 before and one from Jan 1 after not, a
  draft never; an entry on each of the year's 365 days names a version on
  the cover, and the cover's versions are exactly those named; the
  version that counts is Dec 31's; in the current year the cover runs to
  today (Dec 30: without Dec 31's version; Dec 31: with it); a later year
  and a year before any version; a leap year's Feb 29-only version is
  listed, a version that ends the day before it begins never is.
- `test/core/data/report_service_test.dart`, `group('QA S06-7 AC9 (round
  3): …')` (1): from the database's rows (`readInputs`, then
  `buildYearReport` and `csvText`), an entry logged with a position on a
  property with no boundary (`noBoundary`) and on one whose stored
  boundary this build can't read (`unreadableBoundary`) has a blank
  "Logged on site" cell in the written CSV.
- Renamed (T3, Q233 closed "No change"): "QA S06-4 AC5 (round 2,
  observation 10): an item_for answer for a practice the form lists in
  one item only is copied, …" in `report_service_test.dart` (was "(round
  2, as built, observation 10)").

**Probes** (in the scratch copy, each change alone, then changed back):

| Change to `app/lib/` | QA's test | Result |
| --- | --- | --- |
| `layoutForm` applies a forced start to a trailing block too (`&& !trailing` removed) | `form_layout_qa_test.dart` | All 3 fail (9 pages expected, 10 given; 10 and 11; 1 and 2) |
| `fillForm` reads `no` for a one-item practice (the practice leaves its item) | `form_values_qa_test.dart` | Fails: `grazing_management.checked` blank instead of `yes` |
| `_versionsInEffect` filters by plan years again | "QA S06-5 AC10 (round 3)" | 2 of 3 fail (the leap-year test has no plan-years case) |
| `_workEntry` writes "No" for `noBoundary` | "QA S06-7 AC9 (round 3)" | Fails: `false` instead of null |

D06-1's test needed no probe: it failed on round 2's code, without the
fix, and passes with it.

### S06-4 Answers: writing them, and starting from last year (round 3)

AC1 to AC6 passed in round 2 and are unchanged (`a22d10e` changed only
`form_file.dart`'s `part()` in S06-4's files); their tests ran in the
shards.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 to 6 | Round 2's evidence; the tests ran again in the shards and passed | PASS |
| 7 | `form_file_test.dart`, "S06-4: item_for is reserved" (7) and `catalog_test.dart`'s "no catalog key in practices.json has a dot", read and run. **D06-1 retest:** `_Parser.part()` read: it keeps `_partKeys` and throws `FormatException('Part key … is repeated')` for a key used twice, before the part's items are read, as `field()` does for a field key. QA's "QA S06-4 AC7 (round 2, D06-1): a form file with a part key used twice is refused, …" (`form_file_qa_test.dart`) runs without its `skip` and passes; on round 2's code it failed (the file was read). The bundled file still parses (every test that reads it) | PASS |

**T3:** observation 10's test lost "(as built)" (Q233 "No change"). The
developer's line in "S06-4 AC2, Q228 (b): …" stands, as the architect
said.

### S06-5 The year's report: the model, AC10 (round 3)

| AC | Evidence | Result |
| --- | --- | --- |
| 10 | `year_report.dart`'s `_versionsInEffect` read: each day from Jan 1 to `lastDay` (Dec 31, or today in the current year), every version `versionInEffectOn` gives, no plan-years filter; drafts are never in effect (`isEverInEffect`). `year_report_test.dart`, "S06-5 AC10" (3), read and run: the criterion's example (versions 1 and 2 on the 2026 cover, Jan 20's entry naming version 1 in the CSV, `versionForYear` still 2, a draft never); every CSV "Plan version" on the cover, only to today in the current year, none before any version; a version hidden on all its days by a higher one not listed. QA: Jan 1-only and Dec 31-only versions, the year's neighbors left off, 365 entries' versions all on the cover and the cover exactly those, the current year's last two days, a leap day, a version never in effect. The developer's probe (filter put back) and QA's both fail the tests. QA's two round 2 "(as built)" tests (observations 11 and 12) are deleted (T3), as AC10 and S06-7 AC9 say | PASS |

### S06-6 Working out the form (round 3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `form_values_test.dart`, "S06-6 AC1" (3), and `fill_rules_test.dart`, "S06-6 AC1" (3), read and run: owners joined, the first owner's street, city line and phone, tract, county, the year; accounts in one county and across two, each with its county; no owner: the lines blank | PASS |
| 2 | "S06-6 AC2" (8) and `fill_rules_test.dart` (5), read and run: counted, retired and done-marked work check their items; unplanned and outside work don't; `loggedAmount` as Home's total; `workDates` in order, each once, ranges kept, "and 3 more" after ten, a range across a year end; `workDate`'s nth; `featureCount` from the year's map; `workSummary`'s three forms | PASS |
| 3 | "S06-6 AC3" (6): an answer wins and carries the app's value and the year copied; a null answer doesn't; an empty answer prints blank and is the user's; an empty `choice` prints neither box; a value its field can't hold and an unknown key read as no answer (D16), the row kept. `_fill` read: `readsAsAnswer` decides | PASS |
| 4 | "S06-6 AC4" (6): each Part II box from anything checked under its activity (a line of its own included), overridable; Met and In progress both check; unplanned and outside work alone check nothing and set the hint; the `ActivityState` carried; with no plan all "Not in plan" | PASS |
| 5 | "S06-6 AC5": `forest_management`, `pond_tank_improvements` and a practice in the plan's own words on lines of their own under their activities, with box, description, amount, dates, "Not on TPWD's list for this activity", counting toward Part II | PASS |
| 6 | "S06-6 AC6" (5): no `yes`: no candidate checked, each marked, a line of its own; `yes` for one fills it, its line goes, the other stays marked; `yes` for both checks Part II once; `no` reads as none; the predator practices over seven items. **The architect's round 3 addition:** `_place` read (a practice in one item fills it before any `item_for` key is looked at); QA's `form_values_qa_test.dart`: for each of the 42 one-item practices, `yes` and `no` change nothing anywhere, no candidate, no line of its own (the probe fails it) | PASS |
| 7 | "S06-6 AC7" (2) and `fill_rules_test.dart` (2): the food plots (either checks; acres summed; each season's box by its own practice); the watering practices (units that match summed, others shown per unit) | PASS |
| 8 | `report_advice_test.dart` (18), read against "Texts and labels", "Before you build", case by case and in the table's order; none is `error` level; the plain inputs (characters, pages, long answers, size) are parameters. `reportAdvice` read: one function, one list | PASS |
| 9 | "S06-6 AC9": a plan with every catalog practice: each in an item, a candidate list or a line of its own; the `notOnForm` lines are the file's `catalogNotOnForm` | PASS |
| 10 | "S06-6 AC10": an answer under `pwd888.certification.date` leaves it blank, source `none`, not in `printedValues`, the row kept (`_fill`'s first branch, read) | PASS |

### S06-7 Export CSV, and the report screen's route (round 3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_screen_test.dart`, "S06-7 AC1" (8), read and run: Home's "Annual report" and Property details' "2026 annual report" open the screen for the property and year; the property made current (`OpensForProperty`, read: `selectCurrentProperty` once the property is read; Home for an unknown one); title "2026 annual report", the name under it; the choice offers `selectableYears` (2026, 2025; not 2027); routes naming 2027, 2024, `x` or no year open 2026; at 00:30 local on Jan 1, 2027 the choice offers 2027 | PASS |
| 2 | "S06-7 AC2" (2): through the real `CacheCsvExporter` in a temporary folder, `<cache>/2026 entries - Home Ranch.csv`, `text/csv`, its **bytes** equal to `csvBytes` of the provider's report, starting EF BB BF; a deleted entry and last year's left out; a year with no entries writes the header alone | PASS |
| 3 | `export_names_test.dart` (11), read and run, and `safeFileNamePart` read: the nine characters and C0, DEL and C1 become "-"; dots and spaces trimmed at both ends; "Property" when empty; cut by user-perceived characters so the whole name fits 255 bytes (a 25-byte emoji never split); `reportShareFileName` uses the same function | PASS |
| 4 | `csv_export_test.dart` (2): every "<year> entries - *.csv" deleted first; a backup zip, a PDF copy, `notes.csv` and a folder named like an export stay; a missing folder is nothing to delete | PASS |
| 5 | "S06-7 AC5": "The CSV file couldn't be written." and nothing shared, then the button works again; a failed write leaves no file | PASS |
| 6 | "S06-7 AC6" (3): after Back, and with another screen over it, nothing is shown or shared; S05-18's scan finds every wait in `lib/features/reports/` checked (`_exportCsv` read: `asked.still` after each wait) | PASS |
| 7 | Accented names and a note starting "=" in a spreadsheet app on the phone | Needs device (the owner's phone check: the file must be opened by a spreadsheet app) |
| 8 | `entry_columns_test.dart`, "S06-7 AC8" (2): the seven values through `exportActivityText` and the column, all distinct. [manual] QA's reading: the Activity column is `(e) => exportActivityText(e.activity)`, an exhaustive switch of seven literals in `entry_columns.dart`; no other column reads `Activity.label` (`planStatus.label` is `ExportPlanStatus`'s own). QA's round 1 pin is renamed "QA S06-3 AC2 (round 1): the Activity …" | PASS |
| 9 | `year_report_test.dart`, "S06-7 AC9": all six statuses through `buildYearReport`, `loggedOnSite` true, false, false, null, null, null, and the cells "Yes", "No", blank; `_workEntry`'s exhaustive switch read. QA: the same from the database's rows for `noBoundary` and `unreadableBoundary` (the probe fails it) | PASS |

### S06-10 The form's pages: layout, growth, fonts and characters (round 3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `font_metrics_test.dart` (9), read and run: sizes and SHA-256 of the five files (2,044,108 bytes), each name table's 2.1.5 and OFL 1.1, the pitch, 14 sample widths, coverage, the mapping (Arial by face; Times New Roman, every face, to Serif regular). QA: `sha256sum` of the assets equals the handoff's table; QA's own reader (`fontwidths.py`) gives every pinned width to the sixth decimal and the pitch (12.649 at 11 pt; 13.799 at 12; 11.499 at 10) from the files' tables. The files are byte for byte this machine's Debian `fonts-liberation` 1:2.1.5-3; the release tarball couldn't be fetched (observation 14) | PASS |
| 2 | `form_layout_test.dart`, "S06-10 AC2" (8), read and run: nine pages; blocks, labels (start 0.5, baseline 0.25), words (0.75), rules (0.5, thickness 0.1, gray), boxes (0.5, 0.25), the logo, the footer, each its own test against the reference table; page 9's blocks end at 726.88; without rule 7 (`noEmptyLastPage: false`, a test-only parameter, named in the handoff) ten pages, pages 1 to 9 unchanged | PASS |
| 3 | "S06-10 AC3": each page's items, kind by kind, are the reference table's, nothing added | PASS |
| 4 | "S06-10 AC4" (2): 167 one-character answers, each moving nothing; 280 boxes, an 8 pt X centered, nothing moving | PASS |
| 5 | "S06-10 AC5" (6): the six cases with the file's rooms, each with "later blocks move by the growth, no earlier block moves" (`movesAfter`, read) | PASS |
| 6 | "S06-10 AC6" (4): breaks at spaces, a long word between letters, typed line breaks, every line within its blank | PASS |
| 7 | "S06-10 AC7" (10): the four section rows; a block moving whole with its heading; splitting with borders; taller than a page; footers and numbers; rule 3's chain and floating rows; rule 6; rule 7 (18 and 19 lines in Part V's box). **The architect's round 3 addition:** `layoutForm`'s loop read ("Rule 2, and rule 7": `!trailing` on the forced start); QA's `form_layout_qa_test.dart` (3): an empty block at the end marked as starting a page opens no page, and the count is the page of the last block that draws. **It holds** (Q234: "`layoutForm` already does") | PASS |
| 8 | "S06-10 AC8": every field at its longest, a line break after every character in one `longText`; every character in order; nothing but the footer outside 72 to 720 pt; laid out well within 5 s (the test prints its time; the developer measured 22 to 63 ms) | PASS |
| 9 | `printable_text_test.dart` (5): unchanged when covered; "?" with index and character; coverage from the file's `cmap`; line breaks kept; `layoutForm` reports `unprintable` by field | PASS |
| 10 | `app_licenses_test.dart` (2): "Liberation Fonts" on the Licenses page, its text the bundled license file with OFL 1.1, the copyright lines and the five files | PASS |
| 11 | `no_flutter_imports_test.dart` and `layers_test.dart` pass; QA's `grep`: the four files import only `dart:math`, `dart:typed_data`, `characters` and domain files; no clock, zone or `dart:io` in `core/domain/report/` | PASS |
| 12 | "S06-10 AC12" (2): Part I's six rows grown at once, and b116's two stretching upright rules: each upright rule still meets the rules above and below | PASS |
| 13 | "S06-10 AC13" (2): `pageOfField` for every field drawn (the date signed on page 9, still with the notice on page 10); `grown` with the block, growth and fields | PASS |
| 14 | `form_page_file_test.dart` (10): every name of design 6.4's table; the bundled layout's counts; unknown properties, drawn things and footer items skipped; unknown hold, font and face as top, Arial, regular; a blank without `room` one pitch; 26 ways a required number is missing, each refused | PASS |

**The 27 computed blocks** are named in the handoff (b1, b2, b14 to b24,
b27, b29 to b35, b37, b317 to b320 and b325), as S06-17's
handoff lists them.

### S06-19 The layout says how a row grows: `room` and `stretch` (round 3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `pwd_888_measured_test.dart`, "S06-19" AC1 (5), read and run. QA's reader of `pwd_888.json` (`s06_19_check.py`): 167 blanks, each with `room` of at least its pitch (1.149902 em); 31 within half a point of one pitch, the next 0.79 pt over; Part V's box 227.35, the year 47.2, the account number 18.0; Part I's seven 17.22 to 22.2 (the handoff's 19.74, 17.4, 17.46, 21.06, 22.2, 22.2, 17.22; the last 0.03 under the model's 17.25, within the height rule's 1.44 pt, as the criterion allows) | PASS |
| 2 | "S06-19" AC2 (2). QA's reader: 53 upright rules; 44 `stretch`, in 22 blocks, exactly those whose top end is in the block's top half and bottom end in its bottom half; the other 9 keep `top` (8) or `bottom` (1); sides carry no `hold`; the one band that runs its block's height is `stretch` | PASS |
| 3 | `generate_form_layout_test.dart`, "S06-19 AC3" (3), and S06-17 AC6's test (the committed files equal the generator's output), run. QA's reader against `448a623`: `parts` and every key but `layout` unchanged; the only changes are 167 `room`s and 44 holds `bottom` to `stretch`; the reference table's 1,865 items, without `room`, `hold` and `words`, equal `448a623`'s item for item, nine pages | PASS |
| 4 | `[manual]`, QA, 2026-12-10: `tool/forms/README.md` says how `stretch` (step 3) and `room` (step 4) are worked out. A `git archive` of `ee876b8`'s `tool/forms`, the measured file's folder and `app/assets/forms` into `qa-s06-r3-clone/`, the measured file and the logo removed; `python3 -I tool/forms/measure_pwd888.py` on TPWD's three files (SHA-256s `sources.py`'s) wrote both **byte for byte the committed files** (`cmp`); no bytecode written | PASS |

### Observations (round 3; not defects)

14. **The five font files are Debian's copies, not shown to be the
    release's** (low; for the main session and the owner). S06-10's
    notes ask for Liberation 2.1.5's release download; the session's
    proxy refused github.com to the developer and again to QA (HTTP 403).
    The assets are byte for byte Debian's `fonts-liberation` 1:2.1.5-3 on
    this machine; each file's name table says 2.1.5 and OFL 1.1, and the
    sizes are the architect's. AC1 holds as written (sizes and hashes
    recorded and checked). Not shown: that Debian's files are the
    tarball's bytes. Recommended: the owner, or a session that can reach
    github.com, compares the five files with
    `liberation-fonts-ttf-2.1.5.tar.gz` before v0.6.0 ships; if any
    differs, replace it with its size and hash (`FormFontFile`, the
    license file, `font_metrics_test.dart`), as the handoff describes.
    No test is "(as built)" for it.

**The developers' readings, QA's view** (none is a defect):

| Reading | QA's view |
| --- | --- |
| S06-6 reading 1: detail boxes don't check Part II | **Agree:** they carry forward, so they would check Part II every year from last year's answers |
| S06-6 reading 3: a one-item `item_for` pair changes nothing | **Agree, and pinned** (QA's AC6 test; the architect's round 3 text) |
| S06-6 reading 8: four texts not in "Texts and labels" | For the analyst; each follows the table's pattern |
| S06-7 reading 2: a failed share shows "The CSV file couldn't be written." | **Recommend** "The CSV file couldn't be shared." for a share that fails after the file was written (S06-13's pattern); the analyst's call, no observation number since share_plus rarely throws |
| S06-7 reading 3: Home's button sits under the 3-of-7 card, so it shows only with the plan dashboard | Fits design 6.1 ("opens from Home ... and from Property details"); Property details' row opens the screen with or without a plan. The owner judges the place on the phone (O67) |
| S06-10 reading 1: TPWD's notice may split | Fits rule 4 and the file's `canSplit`; the architect's if the notice should never divide |
| S06-10 reading 5: rooms to the hundredth | Agree; the 0.02 pt allowance is below every tolerance of design 6.7 |

### T1 to T3 for the new and changed test files (round 3)

- **T1.** The developers' new files are named for their units
  (`form_layout_test.dart`, `font_metrics_test.dart`,
  `printable_text_test.dart`, `form_page_file_test.dart`,
  `form_values_test.dart`, `fill_rules_test.dart`,
  `report_advice_test.dart`, `export_names_test.dart`,
  `report_screen_test.dart`, `csv_export_test.dart`). QA's are its
  units' QA files (`form_layout_qa_test.dart`, `form_values_qa_test.dart`,
  new; their units' test files may be changed by S06-8, S06-9 and S06-11
  meanwhile) or `group('QA …')`s in the unit's file
  (`year_report_test.dart`, `report_service_test.dart`). The round is in
  each name.
- **T2.** No new test-to-test import. QA's new files import `lib/`,
  packages and `test/support/forms/form_fonts.dart` and
  `test/support/report_fixtures.dart`.
- **T3.** Deleted by S06-5 AC10 and S06-7 AC9: QA's "(as built)" tests for
  observations 11 and 12. Renamed by S06-7 AC8: observation 6's. Renamed
  by QA (Q233 "No change"): observation 10's. **46** "(as built)" tests
  remain: Sprint 5's 45, and "QA S06-17 AC7 (round 2, as built,
  observation 13) …" in `generate_form_layout_qa_test.dart`, which stays
  until S06-17 AC7's change to `flowForm` (design round 3: with AC8 at the
  latest, or the next change to the generator) deletes it and puts a
  test that the block opens no page in its place.

### Review of the code (round 3)

| Rule | Finding |
| --- | --- |
| `core/domain/` | `form_layout.dart`, `font_metrics.dart`, `printable_text.dart`, `form_page_spec.dart`, `form_values.dart`, `fill_rules.dart`, `report_advice.dart`, `export_names.dart` and `report_labels.dart` import only `dart:` libraries, `characters` and domain files; no clock, zone or `dart:io` |
| D10, layers | `features/reports/` imports `core/` and itself; Home and Property details reach the screen by route only |
| D25, D28, D48 | The route goes through `OpensForProperty`; every wait in the screen is followed by `asked.still` (S05-18's scan) |
| D6, D54 | The Activity column's seven values are the column's own; "Logged on site" writes "Yes", "No" or blank |
| D16 | The form's layout reads unknown names, holds, fonts and faces tolerantly; answers it can't read are no answer, kept as stored |
| Offline, secrets, packages | Nothing in these stories needs the network (the font files are assets; the measuring scripts run by hand). No secret, key or client ID. No package added by these stories (`pdf` and its four are S06-11's, O69) |
| Dead code | None found in these stories' files. `noEmptyLastPage` is a parameter only tests turn off, as AC2's note asks |
| Obvious bugs | None found |

### Sprint 6 (v0.6.0) status after round 3

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Done** (round 3: D06-1 fixed).
- S06-5: **Done** (round 2; AC10 round 3).
- S06-6, S06-10, S06-19: **Done** (round 3).
- S06-7: **Done** (round 3); AC7 is the owner's phone check.
- S06-17: **Done except AC8** (round 2); AC8 waits for O66.
- S06-8, S06-9, S06-11 to S06-16, S06-18, S06-20: not in this round.

**Open defects:** none.

**For the main session and the owner:** observation 14 (the fonts'
source, before v0.6.0 ships); S06-7 AC7 on the phone; Q230 (the year in
bold) is still the owner's. For the analyst: S06-6 reading 8's texts and
S06-7 readings 1 and 2; the architect's round 3 additions to S06-6 AC6
and S06-10 AC7 are verified as built.

## Round 4: S06-8, S06-9 and S06-11

On 2026-12-10, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter`, poppler 24.02.0, Pillow 13.0.0 and no Android SDK, after
`git fetch -q origin sprint-06` and `git reset --hard cb8f237` ("Merge QA
Sprint 6 round 3 into sprint-06"). The stories are these commits: S06-8
and S06-9, `27c1599` (merged as `1955a2f`); S06-11's rework (round 3 of
the architect, O70, O71), `f423482` (merged as `cede8e3`), on `512c06f`
(`pdf` and the renderer, O69). QA touched no file under `app/lib/`; in
`docs/backlog/sprint-06.md` it changed only the three stories' Status
lines and added round 4's defect and observations.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-8 The report screen: reviewing the year's form | 9 | 9 | 0 | 0 | Done |
| S06-9 Editing answers, and "Start from last year" | 9 | 8 | 1 (AC2) | 0 | Failed QA (D06-2) |
| S06-11 The PDF: the form's pages | 9 | 8 | 0 | 1 (AC9) | Done (AC8's comparison is the owner's; AC9 a phone check once S06-13 builds) |

- **One defect, D06-2 (major), S06-9 AC2:** the item editor validates a
  line the user never touched when its *app value* is longer than the
  line's 200 characters (Part I's owners joined; a practice's dates of
  work), so Save is blocked and nothing is written, though Save would
  write only the changed fields. Two QA tests hold the expected behavior
  (skipped until the fix); a third, "(as built, D06-2)", pins today's.
- **The shared `FormSession` change holds.** A refused write still shows
  its message on every form while it is open (the four forms of
  `save_busy_test.dart`, refused with `ArgumentError` and `StateError`,
  and refused after Back said "Saving…"; the entry form's tests; QA's new
  tests on a generic form), and nothing once the form has gone (the
  developer's editor test and QA's). Probes: without the new line QA's
  "gone" test and the developer's fail; with it inverted 19 tests fail,
  among them all of `save_busy_test.dart`'s refusals.
- **S06-11's PDF, read by QA's own run** from `tool/write_form_pdf.dart`:
  `read_back.py` PASS, 0 problems (it fails, 36 problems, when given the
  filled PDF as the blank, so it does catch words that differ); `pdffonts`
  five tagged subsets, "sub yes"; the logo's pixels, extracted by poppler
  and compared with the asset decoded by Pillow, identical; nine overlay
  pictures for the owner.
- **Three observations, 15 to 17** (low). QA added 14 tests (2 skipped for
  D06-2) in two new and two existing files.

### Results of analyze and test (round 4)

Run from `app/` after `git reset --hard cb8f237`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's two new and two changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,205 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | All passed: **10,450 passed, 14 skipped, 0 failed** (746 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 249 files, 3,188 passed, 2 skipped (17:44), with `form_review_qa_test.dart`. Shard 2: 249 files, 3,745 passed, 6 skipped (18:07), with `report_properties_test.dart` and `form_session_qa_test.dart`. Shard 3: 248 files, 3,517 passed, 6 skipped (20:35), with `item_editor_screen_qa_test.dart`. The 14 skipped are round 3's 12 and D06-2's 2. Each shard ran alone, with no other `flutter` command of QA's in `app/`; each ends "All tests passed!" and no test is reported failed |
| `TZ=Australia/Sydney`: the files with QA's date tests and the stories' (`test/features/reports/` (6 files, QA's two among them), `report_review_test.dart`, `report_properties_test.dart`, `form_session_qa_test.dart`) | All passed: 114, 2 skipped (D06-2's) |
| Before the shards (UTC): the stories' files (`test/features/reports/` (4), `report_review_test.dart`, `report_properties_test.dart`, `test/core/report/`, `layers_test.dart`, `form_session_test.dart`, `form_session_qa_test.dart`, `save_busy_test.dart`) | All passed: 208 (before QA's tests) |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):

- `qa-s06-r4-shard1.log` to `qa-s06-r4-shard3.log`, with
  `qa-s06-r4-shardk-files.txt` for each shard's file list and `.start`
  and `.end` for its times (Unix seconds); `qa-s06-r4-sydney.log`;
  `qa-s06-r4-stories.log`; `qa-s06-r4-setup.log`, `qa-s06-r4-analyze.log`,
  `qa-s06-r4-format.log`; QA's new tests' runs, `qa-s06-r4-qa-new1.log`
  (with `--run-skipped`: D06-2's two tests fail) to `qa-s06-r4-qa-new3.log`;
- S06-11: `qa-s06-r4-pdf/` (the blank and filled PDFs and the answers'
  places, from `dart run tool/write_form_pdf.dart`, `qa-s06-r4-write-pdf.log`),
  `qa-s06-r4-read-back.log`, `qa-s06-r4-read-back-negative.log`,
  `qa-s06-r4-pdffonts.log` (with `pdfinfo -enc UTF-8`), `qa-s06-r4-overlay/`
  and `qa-s06-r4-overlay.log`, `qa-s06-r4-logo/` and
  `qa-s06-r4-logo-check.log` (QA's `qa-s06-r4-scripts/logo_check.py`);
- the probes: `qa-s06-r4-probe/app` (a copy of `app/` with QA's tests;
  `app/lib/` there was changed for each probe and changed back, the
  worktree's never), `qa-s06-r4-probe1.log` to `qa-s06-r4-probe3.log`.

**QA's tests (14 new, 2 of them skipped for D06-2)**, all run, formatted,
filed by unit (T1), importing only `lib/`, packages and `test/support/`
(T2):

- `test/features/reports/item_editor_screen_qa_test.dart` (new: the item
  editor's QA file; 3), `group('QA S06-9 AC1, AC2 (round 4): an app value
  longer than its blank')`: three owners (each under the owner's 100
  characters) joined past Part I's 200, the phone typed, Save writes the
  phone alone and closes (`skip`, D06-2); eleven five-day burns whose
  dates run past 200, the acres typed, Save writes the acres alone
  (`skip`, D06-2); and "(as built, D06-2)": today Save shows "Use 200
  characters or fewer" under the untouched owners' line, writes nothing
  and stays. Both skipped tests fail when run (`--run-skipped`).
- `test/features/reports/form_review_qa_test.dart` (new: "The form"'s QA
  file; 5): no plan in effect (Part II "Not in plan" seven times; every
  Part IV item closed, the counts 10, 6, 14, 3, 7, 7 and 11, the form's
  58; nothing open, no line of its own, no candidate; the ink line and
  "Sign and date: page 9"); a one-word 100-character property name, two
  100-character owners, a 30-character account and a 200-character
  practice of the plan's own words at 320 dp and 200% text, scrolled to
  the end with no exception; "Start from 2023's answers" when 2024 and
  2025 have none; a 2026 row holding null ("Use the app's value") is no
  answer, so the offer shows and the copy fills it; and "(as built,
  observation 15)".
- `test/core/widgets/form_session_qa_test.dart`, `group('QA S06-9 (round
  4): a refused write, with the form open or gone')` (4): a refusal while
  open shows "Not saved", the form editing, changed, registered, with its
  text; Back while the write is held ("Saving…"), then the refusal: the
  message over the form; the stack replaced while the write is held, then
  the refusal: nothing on the screen that replaced it, nothing thrown; and
  a scan: every file in `lib/` that makes a `FormSession` (six, the item
  editor among them) makes one, gives it to its `DiscardGuard`, disposes
  it and doesn't wait between `leave()` and its pop (S05-19 AC1, D05-1,
  observation 6 list five forms by name, not the editor).
- `test/core/domain/report/report_properties_test.dart`, `group('QA
  S06-11 AC6 (round 4): propertyText over mixed names')` (2): 4,000 names
  of one to ten pieces drawn (fixed seed) from 33 code points O71 names
  (spaces of five kinds, letters, digits, "#", "*", "©", "™", "❤", "☺",
  "⌚", the deer, two regional indicators, a black flag, a reserved
  pictograph, a man, U+FE0E, U+FE0F, the joiner, the keycap mark, a skin
  tone, two tag characters, a zero-width space, "’", "Ñ", a Devanagari
  letter and virama): run twice gives the same text; its only white space
  is single spaces inside; no U+FE0F, keycap mark, skin tone or tag
  character; no character shown as an emoji by default (`Emoji_Presentation`,
  or `Extended_Pictographic` past U+FFFF) without U+FE0E after it; and the
  title has " - " and the text only when the text isn't empty.

**Probes** (in the scratch copy, each change alone, then changed back):

| Change to `app/lib/` | Tests | Result |
| --- | --- | --- |
| `FormSession.save`: the new `if (!current()) return;` after a refusal removed | `form_session_qa_test.dart`, `item_editor_screen_test.dart` | 2 fail: QA's "stack replaced" and the developer's "S06-9 AC6: … a save that then is refused …" |
| The same line inverted (`if (current()) return;`) | `form_session_qa_test.dart`, `save_busy_test.dart` | 19 fail: QA's three, and every refusal test of `save_busy_test.dart` on the property form, the feature form, the chore editor and the practice editor (each form's message no longer shows) |
| `propertyText`: the U+FE0E kept after a text-style emoji left out | `report_properties_test.dart` | 3 fail: the developer's two and QA's 4,000 names (run twice differs) |

The developer's own probes (handoffs) were not repeated: `fontName` left
to `pdf`, the `/W` rewrite removed, the properties given to `PdfInfo` as
built, and no file deletion in `RenderRun`.

### S06-8 The report screen: reviewing the year's form (round 4)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_screen_test.dart`, "S06-8 AC1" (2), read and run: a sourced advice followed by "Source: …", a Recommendation between its label and "Based on: …", a note alone, the revision last; every `ButtonStyleButton` and `ListTile` enabled with a tap, top to end. `advice_list.dart` read: it only shows each `Advice` through `AdviceView`; nothing else reads the advice | PASS |
| 2 | `form_review_test.dart`, "S06-8 AC2" (4), and `report_review_test.dart` (3), read and run: Part I's nine links, one opening Property details; Part II's seven boxes in the form's order with "In progress: 12.5 of 60 acres", "Met", "Not started", "Not in plan" and the hint; Part IV's open items, "Not done this year (7)" and "(5)", closed, each opening its editor; Part V's box and the ink line, no certification. `form_review.dart` read (`showsOpen`, `isReviewed`). QA: a year with no plan, every item closed and the counts the form's 58 | PASS |
| 3 | "S06-8 AC3": the five sources on one screen; `valueSourceText` read (an exhaustive switch: log, map, property details, an answer, a copied answer by its year; none for the report's own values) | PASS |
| 4 | "S06-8 AC4": "Not on TPWD's list for this activity" on a catalog practice with no item and on the plan's own words; "may belong here" with "Put it here" on both riparian candidates, none on brush management | PASS |
| 5 | "S06-8 AC5": 2025 shows the line under Part I, 2026 doesn't | PASS |
| 6 | "S06-8 AC6" (2) and `report_review_test.dart` (2): "Sections: …" with the six, "10 photos, 1 document", "About 3 MB" (150 KB and ten at 250 KB: 2.65 MB); 2025 with "Sections: Form, Cover and index, Summary", "0 photos, 0 documents", "About 1 MB"; 31 photos "About 8 MB". One constant each in `report_review.dart` | PASS |
| 7 | "S06-8 AC7": an entry (12.5 to 20 acres), an answer and the county changed while open, each shown | PASS |
| 8 | "S06-8 AC8" (3) and `report_review_test.dart` (3): "Sign and date: page 9" on the blank form; twenty lines in Part V's box: still page 9, with "One answer is longer than its blank. The form will have 10 pages, not 9."; three long answers: page 11, "Three answers …", and "☐" listed. `signPage` read: `pageOfField` of the certification's date. QA's no-plan test: page 9 | PASS |
| 9 | "S06-8 AC9" (2): 320 dp, 200% text, 2026 and 2025, scrolled top to end with each of the seven closed groups opened, the tap-target guidelines at every step, no exception. QA: the longest names a user can type, no overflow | PASS |

### S06-9 Editing answers, and "Start from last year" (round 4)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `item_editor_screen_test.dart`, "S06-9 AC1" (4), read and run: title; a box, a line, a box of several lines with "n/2000", each with the app's value; 201 "é" and 2,001 characters show their errors as typed, nothing cut, Save blocked; a choice cleared by tapping it again writes `''`, then "Use the app's value" writes null; a kind this build doesn't know is its label. (D06-2 is a field the user never typed in; it is recorded under AC2, where Save fails) | PASS |
| 2 | "S06-9 AC2" (4): only the two changed fields written, the editor closed, "You wrote this"; no change writes nothing; Back asks "Discard changes?" only after a change ("Keep editing" keeps the text, "Discard" writes nothing); a box checked and cleared writes `no`. **But** when an untouched line's app value is longer than 200 characters (Part I's owners joined, a practice's dates of work; also the accounts with their counties), Save is blocked by that line's error and nothing is written: **D06-2** (QA's two skipped tests fail when run) | FAIL |
| 3 | "S06-9 AC3": a line and a box answered; each shows the app's value and Save writes null; the review shows 12.5 again | PASS |
| 4 | `report_screen_test.dart`, "S06-9 AC4" (4), `form_review_test.dart` (1), `item_editor_screen_test.dart` (1), `report_review_test.dart` (2): the offer only with an earlier year's answers and none this year, with its line; "Copied 2 answers from 2025." (Part I's phone and an item's own box not copied), each marked, the advice "2 answers …"; "Copied 1 answer …"; the menu fills only the unanswered field, then "No answers to copy from 2025."; "Keep" clears a mark; editing clears it. QA: the latest earlier year when it isn't last year (2023); a null row is no answer. Observation 15 | PASS |
| 5 | The editor's refused Save ("The answers couldn't be saved.", the editor open with "13", Save then works), a refused copy, a refused "Put it here". **The shared `FormSession` change:** the other five forms still show a refused save's message while open: `save_busy_test.dart` (property, feature, chore and practice editor forms, `ArgumentError` and `StateError`, and Back then failure; Add property, a new chore, a new point, "Edit plan"), the entry form's (`failed_writes_log_test.dart` and others), all run in the shards; QA's tests on a generic form; probe 2 | PASS |
| 6 | "S06-9 AC6" (3) in the editor, (2) on the screen, (1) in the review: Back while saving says "Saving…"; with the app sent Home while it saves, an ending save and a refused one show nothing; a copy after Back and under the Plan screen shows nothing. `_writeAnswers` read: `asked.still` after each wait. QA: the stack replaced on a generic form; probe 1 | PASS |
| 7 | "S06-9 AC7" (2) and the refused one: "Put it here" writes `yes` to `pwd888.item_for.riparian_wetland_management.habitat.riparian_management`, the box checked from the work, its own line gone; the second candidate leaves the first `yes`; "Take it out" writes `no` and "may belong here" is back; no Put or Take on a one-item practice | PASS |
| 8 | "S06-9 AC8" (3): brush management, the watering facilities and Part III at 320 dp and 200% text, the guidelines at every step. The guard list: `system_bar_surfaces.dart`'s row "Annual report: an item's editor" (S04-43's tests ran in the shards). QA: the scan of the six forms with a session | PASS |
| 9 | "S06-9 AC9": no tile for the certification; its route is "Page not found" with no field. `app.dart` read: no year or an item not offered is not found | PASS |

### S06-11 The PDF: the form's pages (round 4)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `layers_test.dart`, "S06-11 AC1" (4), read and run: the rule on `lib/`; only `pdf_internals.dart` imports `package:pdf/src/` and only it ignores `implementation_imports`; the check fails on five paths for `src/` and six for `package:pdf` outside `core/report/pdf/`, imports and exports. QA's search of `lib/`: `package:pdf/pdf.dart` in four files of `core/report/pdf/`, `package:pdf/src/` twice in `pdf_internals.dart` only (`num.dart`, `string.dart`), which gives `pdfNumber` and `pdfTextString`. Observation 17 | PASS |
| 2 | `pdf_report_renderer_test.dart`, "S06-11 AC2" (8), read and run: nine Letter pages; each font's two `/BaseFont` and `/FontName` equal, a tag of six capitals and the PostScript name, five tags; the same job twice the same names, other characters change only their face; the logo one 669 by 669 picture with its mask, its pixels the asset's (QA's `png_pixels.dart` is not `image`), the mask 255, drawn once on page 1; fonts the bundled files; a grown form's pages; every item at the layout's place; no widgets. **QA's run:** `pdffonts` on the blank form gives TNRXDJ, GAUZHX, NWVADG, JJUATO and SXPUQS, the same five as the developer's separate run (the same job, the same names); the filled form changes Sans, Sans Bold and Serif and keeps Italic and Bold Italic (reading 3). `pdfimages`: one RGB image and its soft mask, 669 by 669, page 1 only; against the asset decoded by Pillow, 0 of 447,561 pixels differ; the mask is 255 everywhere | PASS |
| 3 | "S06-11 AC3" (2): `/W` and `/ToUnicode` read from the written file's bytes by `test/support/pdf_bytes.dart` (read: objects by number, Flate streams inflated, the CMap's `bfchar`/`bfrange`, `/W`'s runs), the five faces' samples at the form's sizes within 0.001 pt, and every text of a filled form; "S06-11 reading 2" pins `pdf`'s cut widths and says the override goes the day it fails. QA's read-back: every word within 0.170 pt of TPWD's start (`pdftotext` places words by the file's widths) | PASS |
| 4 | "S06-11 AC4": the worst case, 85 pages, 166,433 bytes, rendered in 243 ms here through `RenderRun` (limit 20 s) | PASS |
| 5 | `render_isolate_test.dart` (6) and "S06-11 AC5": a spawned isolate; "Stop" and a time limit (injected) leave no file, a time limit is `RenderFailed(timedOut: true)`; a throw is not timed out; the constant is 3 minutes | PASS |
| 6 | `report_properties_test.dart` (17 for AC6) and the renderer's "S06-11 AC6" (5), read and run: the four properties start `<FEFF`, read back from the bytes ("O’Brien Ranch" as typed; U+00A0 as a space; "Oak Hollow" and a deer as "… - Oak Hollow"; two deer and a space without the dash; U+20000 kept, a lone half U+FFFD); no owner's name, address, account or phone in the properties or the file's text; `propertyText`'s cases one by one, (a) to (d), the white space list, joiners, the subject unchanged, run twice. QA: 4,000 mixed names; probe 3; `pdfinfo -enc UTF-8` on QA's PDFs shows the four properties of "Texts and labels". Q237 to Q239 are built as the analyst's assumptions | PASS |
| 7 | `[manual]`, QA, 2026-12-10, below | PASS |
| 8 | `[manual]`, QA, 2026-12-10: the nine pictures, below. The owner's comparison of page 1 and a practice page with TPWD's form is pending (the owner's check) | PASS (QA's part) |
| 9 | The owner's phone, once S06-13's "Build PDF" exists (the developer's steps in the handoff of 2026-12-08) | Needs device |

**AC7, QA's run.** From `app/`, `dart run tool/write_form_pdf.dart
<scratchpad>/qa-s06-r4-pdf`: the blank form, 9 pages, 80,573 bytes (220
ms); the filled form, 9 pages, 81,558 bytes; 11 answer lines and marks.
Then from the repository root, `python3 -I tool/forms/read_back.py …
--filled …`:

```
page 1: 30 lines, 138 words read back, 0 problems
page 2: 67 lines, 194 words read back, 0 problems
page 3: 42 lines, 119 words read back, 0 problems
page 4: 57 lines, 144 words read back, 0 problems
page 5: 81 lines, 197 words read back, 0 problems
page 6: 50 lines, 130 words read back, 0 problems
page 7: 63 lines, 149 words read back, 0 problems
page 8: 66 lines, 136 words read back, 0 problems
page 9: 35 lines, 159 words read back, 0 problems
blank form: 9 pages (the table has 9); 491 lines, 1366 words; worst label start 0.038 pt (limit 0.50), baseline 0.000 pt (limit 0.25), word 0.170 pt (limit 0.75)
page 1 pwd888.part1.owner_name (answer): "Mary O’Brien" read back as "Mary O’Brien"
page 1 pwd888.part2.habitat_control (check): "X" read back as "X"
page 1 pwd888.part2.census (check): "X" read back as "X"
page 1 pwd888.part3.member (check): "X" read back as "X"
page 9 pwd888.part5.attachments (answer): "Photos of the brush piles, March 2026" read back as "Photos of the brush piles, March 2026"
page 9 pwd888.part5.attachments (answer): "Receipts for the feeder and the minerals" read back as "Receipts for the feeder and the minerals"
page 9 pwd888.part5.attachments (answer): "Spotlight census sheets, three nights in September" read back as "Spotlight census sheets, three nights in September"
filled form: 11 answer lines and marks, 36 words; worst start 0.000 pt, baseline 0.000 pt, word 0.000 pt
PASS: 0 problems
```

(The year, the mailing address, the city line and the tract name read
back too; the log has all eleven.) As a check of the script, the filled
PDF given as the blank form fails with 36 problems, each a word that
isn't the table's. `pdffonts` on the blank form:

```
name                                 type              encoding         emb sub uni object ID
------------------------------------ ----------------- ---------------- --- --- --- ---------
TNRXDJ+LiberationSans-Bold           CID TrueType      Identity-H       yes yes yes      8  0
GAUZHX+LiberationSans-BoldItalic     CID TrueType      Identity-H       yes yes yes     13  0
NWVADG+LiberationSans                CID TrueType      Identity-H       yes yes yes     18  0
JJUATO+LiberationSerif               CID TrueType      Identity-H       yes yes yes     23  0
SXPUQS+LiberationSans-Italic         CID TrueType      Identity-H       yes yes yes     30  0
```

`pdfinfo`: Title "2026 Wildlife Management Annual Report - Home Ranch",
Subject "TPWD form PWD 888-W7000 (07/08), filled in and printed by
Wildlife Plan Tracker, with supporting records. Not a TPWD publication.",
Creator and Producer "Wildlife Plan Tracker 0.6.0", 9 pages, Letter
(612 by 792 pt), PDF 1.7.

**AC8, QA's run.** `python3 -I tool/forms/overlay.py` on the blank form
wrote `overlay-page-1.png` to `overlay-page-9.png` in
`<scratchpad>/qa-s06-r4-overlay/`: 84,779 to 128,738 inked pixels a
page, 5 to 99 strongly red and 5 to 99 strongly blue (page 1: 8 and 13;
page 8: 98 and 99), as in the developer's run. QA looked at page 1 and
page 8 (census): black throughout, no visible red or blue. **For the
owner:** the reference page is drawn from the reference table in the
app's fonts at TPWD's measured word starts, since there is no PDF of
TPWD's PWD-888 (Q226), so the overlay cannot show a difference in the
table itself; the owner's comparison of page 1 and one practice page
with TPWD's form is the check that can.

### Defects (round 4)

**D06-2 (S06-9 AC2; major): an untouched line whose app value is longer
than 200 characters blocks Save in the item editor.**

- Steps: a property with three owners, each under the owner's 100
  characters, whose names join past 200 ("The Margaret Anne and Robert
  James Fitzgerald Family Revocable Trust", "Fitzgerald-Montgomery Hill
  Country Land and Cattle Company, LLC", "The Eleanor Whitfield
  Montgomery Irrevocable Grandchildren Trust"); the 2026 report, Part I's
  editor; type the phone; Save. The same with eleven five-day burns of
  prescribed burning in 2026 (its dates line, ten ranges and "and 1
  more"), typing the acres. Any `text` field whose app value passes 200
  does it (the accounts with their counties, too).
- Expected (AC2, S06-4 AC3, NFR-15): only the changed field is written
  and the editor closes; the untouched line shows the app's value, which
  is not an answer and isn't written.
- Actual: "Use 200 characters or fewer" appears under the untouched line,
  nothing is written, and the editor stays open; the only way out is to
  shorten a line the app filled, which turns it into an answer.
- Cause (read): `_ItemFormState._input` gives every blank the validator
  `_textError(def, text)` of its controller's text, which holds the app's
  value while the field has no answer, and Save runs
  `validateAndReveal` over the whole form.
- Tests: `item_editor_screen_qa_test.dart`, the two "QA S06-9 AC2 (round
  4, D06-2): …" tests (skipped; each fails when run), and "QA S06-9 AC1
  (round 4, D06-2, as built): …", which the fix deletes (T3).
- For the developer: check a line's length only while it holds an answer
  (`_answers[key] != null`); a line the user types in becomes an answer
  and is checked as before (AC1's tests).

### Observations (round 4; not defects)

15. **"Start from 2025's answers" is offered when 2025's answers carry
    nothing** (low; for the analyst). The offer and the menu name the
    latest earlier year with *any* answer (`latestEarlierYear`), while
    the copy takes only answers marked `carry`. So a 2025 with only Part
    I's phone typed offers "Start from 2025's answers", whose tap says "No
    answers to copy from 2025." and stays offered, and 2024's carried
    answers are never reached. As AC4 and S06-4 AC5 say ("the latest
    earlier year with answers"). If that is not wanted: name the latest
    earlier year with a carried answer. Test: "QA S06-9 AC4 (round 4, as
    built, observation 15): …" in `form_review_qa_test.dart`.
16. **The review lays out the form on the screen's isolate each time the
    report changes** (low; for the developer and the phone check).
    `yearFormPagesProvider` runs `layoutForm` whenever the year's report
    is worked out again (each answer, entry or property change while the
    screen is open). S06-10 AC8's worst case laid out in 22 to 63 ms on
    the development machine; a phone is slower. Worth watching in
    S06-11 AC9's and S06-13's phone runs; if it shows as a stall, lay out
    after a short wait or in an isolate. No test.
17. **AC1's rule reads one URI per directive** (low; for the developer).
    `directiveUris` (`test/support/import_rules.dart`, shared by the layer
    rules) takes the first string of each `import`, `export` or `part`,
    so a conditional import's other URIs (`import 'a.dart' if
    (dart.library.io) 'package:pdf/src/…';`) are not checked. None is in
    `lib/` today. No test.

**The developers' readings, QA's view** (none is a defect):

| Reading | QA's view |
| --- | --- |
| S06-8, 1: texts the table doesn't give ("1 photo, 1 document", "About 1 MB" under 1.5 MB, the practice's name above "Take it out") | For the analyst; each follows the table's pattern |
| S06-8, 2: no source line for the year and Part V's attachments | Agree no line is better than a wrong one; the analyst's if a sixth source is wanted |
| S06-8, 3 to 7 (which items open; links on all nine lines; the reading under the box; a several-candidate practice not labeled "Not on TPWD's list"; the page to sign after the fonts load; "Export CSV" at the end) | Fit AC2, AC4, AC8 and design 6.1 |
| S06-9, 1: any touch makes an answer | Agree; only "Use the app's value" goes back to null, as AC3 says |
| S06-9, 2 and 3: "Save", the counter's "12/2000", one message for every failed answer write | For the analyst; consistent with the other editors |
| S06-9, 4: the menu is offered whenever an earlier year has answers | Fits AC4; see observation 15 |
| S06-9, 5: AC6 shown with a navigation that replaces the app | Agree; QA's tests show the same on a generic form, and that the other forms still show their message |
| S06-11, 1: a character that is text only by its U+FE0E keeps it | Agree: without it "run twice gives the same text" fails (probe 3). The title then carries a text-style deer; the analyst's call |
| S06-11, 2: marks with no character before them are left out | Agree; QA's 4,000 names hold it |
| S06-11, 3: the tag follows the characters drawn | Agree; QA's `pdffonts` of the two PDFs shows it |

### T1 to T3 for the new and changed test files (round 4)

- **T1.** The developers' new files are named for their units
  (`report_review_test.dart`, `form_review_test.dart`,
  `item_editor_screen_test.dart`; `png_pixels.dart` and
  `report_review_helpers.dart` in `test/support/`). QA's are its units'
  QA files (`item_editor_screen_qa_test.dart`, `form_review_qa_test.dart`,
  new; `form_session_qa_test.dart`) or a `group('QA …')` in the unit's
  file (`report_properties_test.dart`). The round is in each name.
- **T2.** No new test-to-test import. QA's files import `lib/`, packages
  and `test/support/report_review_helpers.dart`,
  `test/support/discard_helpers.dart` and
  `test/support/forms/form_fonts.dart`.
- **T3.** This round adds two "(as built)" tests: "QA S06-9 AC1 (round 4,
  D06-2, as built) …" (deleted by D06-2's fix) and "QA S06-9 AC4 (round 4,
  as built, observation 15) …" (stays until observation 15 is closed:
  loses "(as built)" if "No change", deleted if the offer changes). The
  stories added or removed none. **48** remain by round 3's count: its 46
  (Sprint 5's 45 and observation 13's, which stays until S06-17 AC7's
  `flowForm` change) and these two.

### Review of the code (round 4)

| Rule | Finding |
| --- | --- |
| `core/domain/` | `report_review.dart` and `report_properties.dart` import only `dart:math`, `characters` and domain files; no clock, zone or `dart:io` |
| D10, layers | `features/reports/` imports `core/` and itself (`item_editor_screen.dart` takes `reportLoadFailedMessage` from `report_screen.dart`, the same feature). `package:pdf` only in `core/report/pdf/`, its insides only in `pdf_internals.dart` (AC1) |
| D41, D42, D45, D48 | The editor's Save passes `opened` beside `values` through one `FormSession`; a refusal stays (AC5); the screen's four writes check `asked.still` after each wait (S05-18's scan passes with no exemption). The `FormSession` change returns only when `current()` is false, after the refusal is known, so an open form is unchanged (probes 1 and 2) |
| NFR-14, NFR-15 | The advice disables nothing (AC1). D06-2: a length check on a value the user didn't type |
| D52, D53 as amended (O70) | One internal file; tagged exact fonts; UTF-16 properties written by the renderer. `pubspec.yaml` says `pdf: ^3.13.1` and `pubspec.lock` pins 3.13.1, as D52 asks |
| Offline, secrets, packages | Nothing in these stories needs the network (the fonts and logo are assets; the scripts run by hand). No secret, key or client ID. No package added this round. **For the main session:** O69's consequence adds `pdf` and Pillow (and so the four packages) to CLAUDE.md's stack table; today the table names `pdf` only under "Later sprints" and the form scripts' row names pdfminer.six only. (Main session, 2026-12-10: already done in `512c06f`, which has the row "PDF report (Sprint 6, S06-11; O69)" and Pillow in the form scripts' row; this reading came from an older copy of CLAUDE.md.) |
| Dead code | `FormReviewActions.startFrom` passes a year the screen ignores (`(_) => _copyAnswers(report)`); harmless. `_place` returns on a candidate with no catalog key, which `fillForm` never gives |
| Obvious bugs | D06-2 |

### Sprint 6 (v0.6.0) status after round 4

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Done** (round 3: D06-1 fixed).
- S06-5: **Done** (round 2; AC10 round 3).
- S06-6, S06-10, S06-19: **Done** (round 3).
- S06-7: **Done** (round 3); AC7 is the owner's phone check.
- S06-8: **Done** (round 4).
- S06-9: **Failed QA** (round 4): D06-2.
- S06-11: **Done** (round 4); AC8's comparison is the owner's, AC9 the
  owner's phone check once S06-13's "Build PDF" exists.
- S06-17: **Done except AC8** (round 2); AC8 waits for O66.
- S06-12 to S06-16, S06-18, S06-20: not in this round.

**Open defects:** D06-2 (major), back to the developer; QA retests S06-9
AC2 (and AC1's tests) when it is fixed.

**For the main session and the owner:** S06-11 AC8 (compare page 1 and a
practice page of `qa-s06-r4-overlay/` with TPWD's form) and AC9 (the
phone, after S06-13); CLAUDE.md's stack table and O69; observation 14
still stands. For the analyst: observation 15, and S06-8's readings 1 and
2 and S06-9's reading 2 (texts).

## Round 5: S06-9 (D06-2 retest and the next fix), S06-8 AC2, S06-4 AC5 and S06-20

On 2026-12-10, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard 528c4ff` ("Merge the D06-2 fix and S06-9's changes
into sprint-06"; `git log -1` checked before any change). The stories are
these commits: D06-2's fix with the analyst's three changes of
2026-12-10 (observation 15's year, the year's Part I line, the counter),
`501876d`; S06-20, `7a3d113` (merged as `3001cfb`). QA touched no file
under `app/lib/`; in `docs/backlog/sprint-06.md` it changed only the
Status lines of S06-8, S06-9 and S06-20 and added round 5's observation.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S06-9 Editing answers, and "Start from last year" | 9 | 9 | 0 | 0 | Done (D06-2 fixed) |
| S06-8 The report screen, AC2 as updated (the year's line) | 1 of 9 | 1 | 0 | 0 | Done (round 4; AC2 retested) |
| S06-4 AC5 as updated (the year it takes) | 1 of 7 | 1 | 0 | 0 | Done (round 3; AC5 retested) |
| S06-20 A restore asks "newer version?" first | 5 | 4 | 0 | 1 (AC5, the main session's at the release) | Done (AC5 pending: the release notes) |

- **D06-2 is fixed.** QA's two round 4 tests run (no `skip`) and pass;
  "(as built, D06-2)" is deleted. With the fix taken out (probe 1) they
  fail, with QA's new accounts test and the developer's "S06-9 AC3
  (D06-2)". A line the user types in is still an answer, checked as typed
  (QA's new test: one letter added to the owners' joined names, past 200,
  shows the error and blocks Save; typed short, Save writes it).
- **The analyst's three changes hold.** Observation 15's year (S06-9 AC4,
  S06-4 AC5): the offer, the menu and `latestEarlierYear` name the latest
  earlier year with an answer the copy takes, by the copy's own test
  (`readsAsAnswer` and `carry`); probe 2 fails four tests. The year's Part
  I line has no "Edit in Property details", the other eight do; probe 3
  fails S06-8 AC2. The counter reads "12/2,000" and counts user-perceived
  characters; probe 4 fails four tests.
- **S06-20's order holds**, and the four call orders of
  `backup_hostile_zip_qa_test.dart` that went from `['list']` to `['list',
  'read']` are right: each still expects the same refusal (`damaged`, or
  `tooLarge` for the zip bomb and the total), and each still runs through
  `expectRefused`, which checks the rows, the files, every path under the
  test's folder, no staging folder and no before-restore copy, so nothing
  is unpacked; the read is the manifest's, bounded. A second manifest is
  still `['list']`. Probe 5 (the listing judged before the manifest is
  read) fails 11 tests, those four among them.
- **One observation, 18** (low), on the counter. No defect. QA added 10
  tests (one "(as built)") in three existing files.

### Results of analyze and test (round 5)

Run from `app/` after `git reset --hard 528c4ff`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's three changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,215 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests All passed: **10,516 passed, 12 skipped, 0 failed** (751 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 251 files, 3,754 passed, 3 skipped (17:08), with `form_review_test.dart` and `report_screen_test.dart`. Shard 2: 250 files, 3,343 passed, 1 skipped (20:15), with all three of QA's changed files, `report_service_test.dart` and `text_input_test.dart`. Shard 3: 250 files, 3,419 passed, 8 skipped (23:35), with `item_editor_screen_test.dart`, `form_review_qa_test.dart`, `backup_test.dart` and `backup_service_test.dart`. The developer's run plus QA's 10, in shard 2. The 12 skipped are round 3's 12 (D06-2's two now run). Each shard ran alone, with no other `flutter` command of QA's in `app/`; each ends "All tests passed!" and no test is reported failed |
| Another time zone | Not run this round: neither commit changes code that reads a date, a clock or a zone, and QA's new tests use none |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):
`qa-s06-r5-shard1.log` to `qa-s06-r5-shard3.log`, with
`qa-s06-r5-shardk-files.txt` for each shard's file list and `.start` and
`.end` for its times (Unix seconds); `qa-s06-r5-setup.log`,
`qa-s06-r5-analyze.log`, `qa-s06-r5-format.log`; QA's new tests' first
runs, `qa-s06-r5-qa-editor1.log`, `qa-s06-r5-qa-service1.log`,
`qa-s06-r5-qa-backup1.log`; the probes, `qa-s06-r5-probes.sh` (run in
`qa-s06-r5-probe/app`, a copy of `app/` with QA's tests, whose `lib/` was
changed for each probe and changed back, and checked equal to the
worktree's after; the worktree's `lib/` never), `qa-s06-r5-probes.log`,
and `qa-s06-r5-probe1.log` to `qa-s06-r5-probe5.log` with each change as
`qa-s06-r5-probek.diff`.

**QA's tests (10 new, none skipped)**, all run, formatted, filed by unit
(T1), importing only `lib/`, packages and `test/support/` (T2), or, in
`backup_hostile_zip_qa_test.dart`, its own helpers and
`backup_support.dart` as before:

- `test/features/reports/item_editor_screen_qa_test.dart`, `group('QA
  S06-9 (round 5): D06-2 retested, and the counter')` (4): twelve
  accounts joined past Part I's 200 characters, untouched: Back with no
  change asks nothing, and Save with only the phone typed writes the
  phone alone and closes; a long app value typed into (one letter added)
  is an answer, shows "Use 200 characters or fewer", Save writes nothing
  and stays, and typed short, Save writes it; the counter counts an emoji
  family, a flag and a skin-toned thumb as one each ("0/2,000",
  "5/2,000"), at exactly 2,000 is gray (`onSurfaceVariant`) with no error,
  at 2,001 is the error's color with the error, and its semantics label is
  `MaterialLocalizations.remainingTextFieldCharacterCount` (1,995, then 0);
  and "(as built, observation 18)".
- `test/core/data/report_service_test.dart`, `group('QA S06-4 AC5 (round
  5): the year it takes is a year the copy takes from (observation 15)')`
  (3): a 2025 holding one answer of each kind the copy takes (a `carry`
  text, an empty answer, a Part IV blank, Additional Information, a
  package choice, an `item_for` pair `yes` and `no`) is the year, and the
  copy takes exactly that answer; a 2025 holding only answers the copy
  never takes (Part I's owner and phone, Part II, an own box, acres,
  dates, the certification's date, an `item_for` pair the form doesn't
  have, a key this build doesn't know, a value its field can't hold, a
  201-character text from another phone, a null, a deleted row) gives no
  year and writes nothing, and with 2024's answer added it is 2024, which
  copies one; a 2026 already holding 2025's one carried answer still
  names 2025 (copied 0), and a later year's or another property's answers
  never count.
- `test/core/data/backup_hostile_zip_qa_test.dart`, `group('QA S06-20
  (round 5): hostile zips that claim a newer version')` (3): beside a
  database that is a symbolic link, an unsafe name, an absolute name, a
  second copy of a file, or contents over the limit in total, a schema 7
  or a format 2 is `newerVersion`, and the same zip at this build's
  version is `damaged` or `tooLarge` as before; each time the archive is
  asked `['list', 'read']` only, nothing changes on the phone and no file
  is written at the absolute name. A manifest over 16 MB claiming schema
  7, honest or lying about its size, is `damaged` with `['list',
  'read']`; an encrypted manifest claiming schema 7 is `damaged`; nothing
  unpacked.

**Probes** (in the scratch copy, each change alone, then changed back):

| Change to `app/lib/` | Tests | Result |
| --- | --- | --- |
| 1. `_textError`: the `_answers[key] == null` test removed (D06-2 back) | `item_editor_screen_qa_test.dart`, `item_editor_screen_test.dart` | 4 fail: QA's two round 4 tests, QA's accounts test, the developer's "S06-9 AC3 (D06-2)" |
| 2. `latestEarlierYear`: the `carry` test removed (observation 15 back) | `report_service_test.dart`, `form_review_test.dart` | 4 fail: the developer's two S06-4 AC5 tests and "S06-9 AC4: with 2025's only answer one that doesn't copy …", and QA's "passed over" test |
| 3. `form_review.dart`: the year's exception removed (a link on all nine lines) | `form_review_test.dart` | 1 fails: "S06-8 AC2: Part I's lines … (eight links)" |
| 4. `buildCounter: _counter` removed (Flutter's "12/2000") | `item_editor_screen_qa_test.dart`, `item_editor_screen_test.dart` | 4 fail: the developer's two S06-9 AC1 tests and QA's two counter tests |
| 5. `checkBackup`: `checkBackupListing` run before the manifest is read (S06-20 undone) | `backup_test.dart`, `backup_service_test.dart`, `backup_hostile_zip_qa_test.dart` | 11 fail: the domain's two AC1 tests, the service's AC1 (2), AC2 and AC3 tests, the four hostile call orders and QA's newer-version test |

### S06-9 Editing answers, and "Start from last year" (round 5)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `item_editor_screen_test.dart`, "S06-9 AC1" (4), read and run: the box of several lines reads "n/2,000"; "Cafe" with a combining accent and seven letters reads "12/2,000"; 2,001 characters read "2,001/2,000" with "Use 2,000 characters or fewer"; nothing cut; Save blocked. `text_input_test.dart`: `characterCounterText` ("0/2,000", "2,001/2,000", "5/200"). `_counter` read: `currentLength` is Flutter's `text.characters.length` (read in `material_ui` 1.11.1's `text_field.dart`, the one the app uses), shown through `characterCounterText`. QA: emoji family, flag and skin tone count one each; exactly 2,000 gray and no error; 2,001 red with the error; what a screen reader hears; probe 4. Observation 18 | PASS |
| 2 | "S06-9 AC2" (4): only the changed fields written, closed; Back asks only after a change. **D06-2 fixed:** QA's round 4 tests, the owners joined past 200 and eleven burns' dates past 200, now run: Save writes the phone (the acres) alone and closes. QA round 5: twelve accounts past 200, Back with no change asks nothing, Save writes the phone alone; a long app value typed into is checked as typed and blocks Save until short. Probe 1 | PASS |
| 3 | "S06-9 AC3" (2): a line and a box answered go back to the app's value and Save writes null; the new "S06-9 AC3 (D06-2)": 201 letters show the error, "Use the app's value" brings back three owners of 88 characters each, joined, with no error, Save writes null and closes | PASS |
| 4 | `form_review_test.dart`, new "S06-9 AC4: with 2025's only answer one that doesn't copy (Part I's phone), neither the offer nor the menu shows; with 2024's answer that copies, both name 2024, and the copy takes it from 2024" ("Copied 1 answer from 2024.", the row marked 2024); `report_screen_test.dart`'s four S06-9 AC4 tests, `form_review_test.dart`'s "Keep", the editor's mark, unchanged and run. `latestEarlierYear` read: the same two tests `startFromYear` copies by. QA's round 4 "(as built, observation 15)" is deleted (T3); QA's round 4 "Start from 2023's answers" and "a null row is no answer" still pass. QA round 5: three tests of the year rule (S06-4 AC5, below). Probe 2 | PASS |
| 5 | Unchanged; "S06-9 AC5" (editor, screen, review) run in the shards | PASS |
| 6 | Unchanged; "S06-9 AC6" (3, 2 and 1) run in the shards | PASS |
| 7 | Unchanged; "S06-9 AC7" (2) run in the shards | PASS |
| 8 | "S06-9 AC8" (3): 320 dp, 200% text, the guidelines at every step, with the new counter; the guard list's row (S04-43's tests ran in shard 1) | PASS |
| 9 | Unchanged; "S06-9 AC9" run in the shards | PASS |

### S06-8 AC2 and S06-4 AC5, as updated (round 5)

| Story, AC | Evidence | Result |
| --- | --- | --- |
| S06-8 AC2 (the year's line) | `form_review_test.dart`, "S06-8 AC2: Part I's lines each with "Edit in Property details", which opens Property details, but the year's, which has none (eight links)": the year's line shows "2026" and has no link; eight `report-edit-details-…` keys in all; each of the other eight lines' link found and one opens Property details. `form_review.dart` read: the exception is the field whose fill rule is `year` (`FillRuleName.year`), read from the form's file, not a key; the bundled form has one such field (`pwd888.part1.year`). The other three S06-8 AC2 tests, AC9's two at 320 dp, run in shard 1. Probe 3 | PASS |
| S06-4 AC5 ("The year it takes") | `report_service_test.dart`: "a latest year with nothing that carries is passed over for the year before it with an answer that copies" (2025's owner name passed over, `latestEarlierYear` 2024, copied 1 from 2024) and "with earlier answers but none that carries, there is no earlier year: it writes nothing and gives null", read and run; the other S06-4 AC5 tests unchanged. QA's round 5 group: every kind of answer the copy takes makes its year; every kind it never takes (twelve, with a 201-character text from another phone, a null and a deleted row) is passed over; this year's own rows don't change the year. Probe 2 | PASS |

### S06-20 A restore asks "newer version?" first (round 5)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `backup_test.dart`, "S06-20 AC1" (2), read and run: a schema or a format above this build's beside eleven kinds of entry it doesn't know or would refuse (a new folder, a new kind of file, a new top-level file, a subfolder, a link, a folder, a device, a duplicate database, an entry over the limit, a negative size, an unsafe name) is `newerVersion`, and only the manifest is read; the manifest's own list isn't judged. `backup_service_test.dart`, "S06-20 AC1" (2): real zips (`audio/…`, `reports/….docx`, `settings.json`; a link, a duplicate database, contents over the limit) `newerVersion`, archive calls `['list', 'read']`, nothing extracted, rows and files unchanged. `checkBackup` and `prepareRestore` read: design 6.3's steps in order. QA: the database a link, unsafe and absolute names, a second copy, a total over the limit, each with schema 7 and format 2, on hand-built zips. Probe 5 | PASS |
| 2 | `backup_test.dart`, "S06-20 AC2" (2): the same entries at this build's schema and the one before are `damaged`; an entry, or the total, over the limit is `tooLarge`, as the reworded AC2 says. `backup_service_test.dart`, "S06-20 AC2" (2): the three unknown names `damaged` with `['list', 'read']`; a zip over the limit `tooLarge` before it is listed (no archive call), also when it claims schema 7. QA: each of its five zips at this build's version `damaged` or `tooLarge`. The hostile file's four call orders, above | PASS |
| 3 | `backup_test.dart`, "S06-20 AC3" (3) and `backup_service_test.dart`, "S06-20 AC3" (3): no manifest or database `notBackup` with no read; a manifest that is a link, folder or device, or listed twice, `damaged` before it is read, whatever it claims; a read refused for size, not UTF-8, not JSON, not an object, a string format, no `createdAt`, `damaged`. Every refusal in the service's tests goes through its `expectRefused` (no `extract`, rows, files and leftovers unchanged); the hostile file's through its own (also every path under the test's folder and no before-restore copy). QA: a newer-claiming manifest over 16 MB, honest or lying, and an encrypted one, `damaged`, nothing unpacked | PASS |
| 4 | `backup_service_test.dart`, "S06-20 AC4", read and run: the names `isBackupEntryName` takes (every `FileKey` path and a grid of folders, subfolders and extensions near them) equal the pin for schema 6 and format 1; a missing pin or a different set fails naming D56; `storedFileFolders` pinned | PASS |
| 5 | `[manual]`, the main session's when it writes `docs/releases/v0.6.0.md` ("Release conditions") | Pending (not QA's) |

### Observations (round 5; not defects)

18. **The counter counts the spaces typed; the length check doesn't**
    (low; for the analyst). The box's counter is the field's text as
    typed (Flutter's `currentLength`, as AC1 asks: "the user-perceived
    characters typed"), and it turns the error's color past the limit;
    the check counts the trimmed text (S06-4 AC2, `maxLengthError`). So
    2,000 characters and a space read "2,001/2,000" in red, with no error
    under the field, and Save writes the 2,000 characters. Rare (2,000
    characters and a trailing space or line), and Save is right. If
    wanted: color the counter by the check (`maxLengthError`) rather than
    by `currentLength > maxLength`, or keep it ("No change"). Test: "QA
    S06-9 AC1 (round 5, as built, observation 18) …" in
    `item_editor_screen_qa_test.dart`.

**The developers' readings, QA's view.** S06-20's reading 1 is now AC2's
wording (`tooLarge` for a size), which the tests hold. Readings 2 to 5
fit D13 and design 6.3: a format 1 manifest that doesn't parse is
`damaged` even when it claims a newer schema (S03-26's hostile test of
format 0, -1, 1.5, "1" and none still passes), and the database's own
version check after unpacking is unchanged (its hostile test passes).

### T1 to T3 for the new and changed test files (round 5)

- **T1.** QA's tests are in its units' files: the item editor's QA file
  (`item_editor_screen_qa_test.dart`), a `group('QA …')` in
  `report_service_test.dart` (the service's test file, beside round 2's
  QA group), and a group in `backup_hostile_zip_qa_test.dart`, the QA
  file of `prepareRestore`'s hostile zips (S03-26), whose hand-built zip
  helpers the tests need; S06-20 didn't rewrite that file's unit, so it
  doesn't move (merge on touch). The round is in each name.
- **T2.** No new test-to-test import: QA's tests use the imports each file
  already had (`backup_hostile_zip_qa_test.dart`'s `backup_support.dart`,
  as before).
- **T3.** Deleted by D06-2's fix and observation 15's change: QA's "QA
  S06-9 AC1 (round 4, D06-2, as built) …" and "QA S06-9 AC4 (round 4, as
  built, observation 15) …" (checked: neither is in `test/`). Added: "QA
  S06-9 AC1 (round 5, as built, observation 18) …", which loses "(as
  built)" if observation 18 is closed "No change", or is deleted by the
  story that changes the counter's color. **47** "(as built)" tests
  remain: round 4's 48 less those two, and observation 18's. Of Sprint 6's,
  observation 13's (`generate_form_layout_qa_test.dart`) stays until
  S06-17 AC7's `flowForm` change, and observation 18's until it is closed;
  the other 45 are Sprint 5's, as listed in its report.

### Review of the code (round 5)

| Rule | Finding |
| --- | --- |
| `core/domain/` | `text_input.dart`'s `characterCounterText` uses `formatNumber` only; `backup.dart`'s `checkBackup` takes the read as a function, no `dart:io`, no clock |
| D10, layers | No new import across features; `layers_test.dart` ran in the shards |
| D41, NFR-14, NFR-15 | The editor's length check now runs only on an answer (`_answers[key] != null`); Save still passes `opened` beside the values, so an untouched line is never written. A line typed in is still validated and blocks (QA's test). The year rule is one query and the copy's own test, so the offer never names a year that copies nothing |
| D56, design 6.3 | Steps 2 to 4 read one bounded entry (`manifestSizeLimit`, through the archive's `read`); the zip's own size first; nothing is extracted before every check passes. `checkBackupManifest` checks the version again (harmless: `checkBackup` already did); `checkBackupListing` checks "not a backup" again (also harmless) |
| Offline, secrets, packages | Nothing needs the network. No secret, key or client ID. No package added |
| Dead code, wording | The developer's S06-4 test "it takes the latest earlier year with any live, non-null answer …" still passes (its 2025 has nothing that reads), but its name now says less than the rule; a rename on the next touch. `FormReview`'s doc comment (`form_review.dart`, line 41) runs to 88 columns, and `earlierAnswersYearProvider`'s was reflowed unevenly; cosmetic |
| Obvious bugs | None found |

### Sprint 6 (v0.6.0) status after round 5

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Done** (round 3; AC5's year retested in round 5).
- S06-5: **Done** (round 2; AC10 round 3).
- S06-6, S06-10, S06-19: **Done** (round 3).
- S06-7: **Done** (round 3); AC7 is the owner's phone check.
- S06-8: **Done** (round 4; AC2's year line retested in round 5).
- S06-9: **Done** (round 5: D06-2 fixed, the three changes hold).
- S06-11: **Done** (round 4); AC8's comparison is the owner's, AC9 the
  owner's phone check once S06-13's "Build PDF" exists.
- S06-17: **Done except AC8** (round 2); AC8 waits for O66.
- S06-20: **Done** (round 5); AC5 is the main session's, in the release
  notes.
- S06-12 to S06-16, S06-18, S06-21: not in this round.

**Open defects:** none.

**For the main session:** S06-20 AC5's sentence in
`docs/releases/v0.6.0.md` at the release. **For the analyst:**
observation 18. Observations 14 and 16 still stand.

## Round 6: S06-12, S06-13 and S06-11 AC6 (the retest of step 1)

On 2026-12-10 and 2026-12-11, in its own git worktree, with Flutter
3.50.1 at `/opt/flutter` and no Android SDK, after `git fetch -q origin
sprint-06` and `git reset --hard 5cede4f` ("Merge QA Sprint 6 round 5
into sprint-06"; `git log -1` checked before any change). The stories are
these commits: S06-12, `44c8301` (merged as `b40213c`); S06-13, `f55441c`
(merged as `40eb611`); the analyst's corrections to S06-11 AC6 and S06-12
AC5 and AC6 ("the next fix"), `0dc6c63` (merged as `c8445dd`). QA touched
no file under `app/lib/`; in `docs/backlog/sprint-06.md` it changed only
the Status lines of S06-11, S06-12 and S06-13 and added round 6's
observations.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S06-12 The PDF: the evidence sections | 7 | 6 | 0 | 1 (AC7, the owner's phone) | Done (AC7 a phone check) |
| S06-13 Build, keep, open, share and delete | 11 | 10 | 0 | 1 (AC9, the owner and the appraisal district) | Done (AC9 the owner's; the phone steps below) |
| S06-11 AC6, step 1 as corrected | 1 of 9 | 1 | 0 | 0 | Done (round 4; AC6 retested; AC9 a phone check, now possible) |

- **S06-12's next fix holds**, read back from built PDFs with `pdftotext`,
  `pdffonts`, `pdfimages` and `pdfinfo`: a photo this phone holds whose
  copy wasn't made prints "This photo couldn't be added to the report." in
  its frame, above its own details; an image document's frame says "This
  image couldn't be added to the report."; a document this phone doesn't
  hold is listed "Receipt · Mar 5, 2026 · Not on the phone that built the
  report", never "Sent separately", with no page; a thumbnail without a
  copy is an empty frame. Both copies are asked at quality 75. The package
  holds five font programs (never ten), each tagged, embedded, subset, and
  with every `/W` width the bundled file's (QA's own pdfminer check, which
  fails when a face is swapped). The photos go in only as JPEG streams,
  each byte for byte its copy, once.
- **S06-13's build** makes the copies before the render and deletes them
  after it whether the build is kept, stopped (during the copies or the
  render), fails (the render, the copies maker, or the rows' write) or
  reaches the time limit (QA's six tests with the app's own copies maker,
  and the developer's). A build that ends after the screen was left shows
  nothing, however it was left and however it ends (D48); leaving during a
  build asks "Stop building the PDF?" (D43). AC11's "The CSV file couldn't
  be shared." holds. **The developer's change to QA's round 4 test is
  right:** the report screen is the seventh `FormSession`, and it meets
  each of the scan's checks.
- **S06-11 AC6's step 1, as corrected, holds:** a cluster that (a) or (b)
  takes goes whole with U+FE0E after it. QA's round 4 test over 4,000
  names is renamed and made stricter (its "unless U+FE0E follows it" could
  no longer happen), and a new test runs every such code point of the
  emoji ranges with U+FE0E.
- **No defect. Two observations, 19 and 20** (both low). QA added 15 tests
  (none "(as built)") in two new files and two existing ones, and changed
  one.

### Results of analyze and test (round 6)

Run from `app/` after `git reset --hard 5cede4f`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Empty: codegen is up to date. Afterward, only QA's four test files (two new) and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,229 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | **10,582 passed, 12 skipped; 1 timed out under load and passed alone** (758 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 253 files, 3,237 passed, 3 skipped, all passed (13:12), with `report_build_service_test.dart`, `report_layout_test.dart`, `built_reports_test.dart` and QA's `report_screen_qa_test.dart`. Shard 2: 253 files, 3,781 passed, 1 skipped, **1 failed** (34:23, the machine at a load of about 9 with other agents' runs): `entry_location_round14c_qa_test.dart`'s "QA S03-19 AC3 (D03-191): phone A's backup … restores it with backupServiceProvider …" hit the 30-second test timeout; the file, which this round's commits don't touch, was rerun alone at once and passed (9 tests, about 1 s; `qa-s06-r6-shard2-rerun.log`). Shard 2 holds `report_properties_test.dart`, `report_photo_copies_test.dart`, `form_session_qa_test.dart` and `report_screen_test.dart`. Shard 3: 252 files, 3,564 passed, 8 skipped, all passed (23:00), with `report_build_service_qa_test.dart`, `pdf_report_sections_test.dart`, `build_progress_test.dart` and `backup_service_test.dart`. The 12 skipped are round 5's 12. Each shard ran alone, with no other `flutter` command of QA's running (shard 1 ran on 2026-12-10; a usage stop came between it and shards 2 and 3, run on 2026-12-11 on the same unchanged tree) |
| Another time zone | Not run this round: QA's new tests read no clock and no zone; the developer ran the changed date tests with `TZ=Australia/Sydney` |

Logs are in the session's scratchpad
(`/tmp/claude-0/-home-user-wildlife-plan-tracker/acca52a9-fd29-571d-9a29-225777c9e56e/scratchpad/`):
`qa-s06-r6-shard1.log` to `qa-s06-r6-shard3.log`, with
`qa-s06-r6-shardk-files.txt` for each shard's file list and `.start` and
`.end` for its times (Unix seconds); `qa-s06-r6-setup.log`,
`qa-s06-r6-analyze.log`, `qa-s06-r6-format.log`; QA's new tests' runs,
`qa-s06-r6-qa-properties1.log`, `qa-s06-r6-qa-build1.log`,
`qa-s06-r6-qa-sections1.log`, `qa-s06-r6-qa-screen1.log` to
`qa-s06-r6-qa-screen7.log` (the first expected one "Stop" where the screen
gives two, see below; 3 to 6 are the 320 dp test's scrolling, observation
20); the probes, `qa-s06-r6-probes.py` and `qa-s06-r6-probes2.py` (run in
`qa-s06-r6-probe/app`, a copy of `app/` with QA's tests, whose `lib/` was
changed for each probe and changed back, and checked equal to the
worktree's after; the worktree's `lib/` never), `qa-s06-r6-probes-1-7.log`,
`qa-s06-r6-probes-8-9.log`, and `qa-s06-r6-probe1.log` to
`qa-s06-r6-probe9.log` with each change as `qa-s06-r6-probek.diff`; the
PDFs, below.

**The PDFs read back (S06-12 AC2, AC5, AC6).** QA's generator
(`qa-s06-r6-sample_test.dart`, the developer's sample with QA's variants,
copied into `test/` for one run and deleted, `qa-s06-r6-sample.log`) built
three PDFs of one report (18 work entries with notes and one unplanned,
12 photos and one not on the phone, a PDF, a scanned page, a Word file and
a PDF not on the phone; the JPEG copies are the developer's Pillow ones,
copied to `qa-s06-r6-copies/`):

| PDF | Pages | Bytes | Copies | Size check (AC5) |
| --- | --- | --- | --- | --- |
| `qa-s06-r6-sample.pdf`, every copy | 22 | 1,504,335 | 25, 1,393,211 bytes | 106,381 + 1,393,211 = 1,499,592: 0.32% off |
| `qa-s06-r6-sample-gaps.pdf`, no copy of photo 2, photo 5's thumbnail or the scanned page | 22 | 1,311,565 | 22, 1,200,858 bytes | 106,381 + 1,200,858 = 1,307,239: 0.33% off |
| `qa-s06-r6-sample-photo-free.pdf`, no copies | 22 | 106,381 | 0 | |

- `pdfinfo` (`qa-s06-r6-poppler.log`): the title "2026 Wildlife
  Management Annual Report - Home Ranch", the subject, creator and
  producer of "Texts and labels", PDF 1.7, 22 pages.
- `pdffonts`: in each, five fonts, CID TrueType, Identity-H, emb yes, sub
  yes, uni yes, five different tags (PUOKUX+LiberationSans-Bold,
  NMQGGV+LiberationSerif, GAUZHX+LiberationSans-BoldItalic,
  NXBDJR+LiberationSans, EKHRHR+LiberationSans-Italic).
  `qa-s06-r6-fonts.py` (pdfminer, and `tool/forms/form_fonts.py`'s `hmtx`
  reader; `qa-s06-r6-fonts.log`): each font's two `/BaseFont` and its
  `/FontName` equal; five `/FontFile2` programs; every `/W` width, through
  its `/ToUnicode` map, the bundled file's advance within 3.75e-06 of a
  thousandth (75, 67, 63, 28 and 12 widths). With Bold's file swapped for
  Regular's, it fails on 20 widths (`qa-s06-r6-fonts-negative.log`).
- `pdfimages -list`: the logo (an image and its soft mask) and 25 JPEG
  (`DCTDecode`) images in the first, 22 in the gaps PDF, none in the
  photo-free one; no JPEG has a mask. `pdfimages -j` extracts 25 (and 22)
  files, each byte for byte one of the copies (by MD5), no two alike; the
  three missing from the gaps PDF are exactly photo 2's copy, photo 5's
  thumbnail and the scan's copy.
- `pdftotext` (`qa-s06-r6-sample.txt`, `qa-s06-r6-sample-gaps.txt`,
  `qa-s06-r6-footers-bookmarks.log`): page 10 is the cover and index
  ("Photos 15", "Supporting documents 21", "Sign and date: page 9"); pages
  1 to 9 have no app footer and pages 10 to 22 exactly one, "Home Ranch ·
  2026 · Page n of 22"; "Signature" only on page 9; the six bookmarks at
  pages 1, 10, 11, 12, 15 and 21 (read with pdfminer). In the gaps PDF,
  page 16 has photo 2's frame with "This photo couldn't be added to the
  report." above "Feb 5, 2026 · 30.75200, -98.67200 · From the gallery"
  and its caption, then photo 8 drawn, then the box "This photo wasn't on
  the phone that built the report."; page 21 lists "Old receipt.pdf",
  "Receipt · Mar 5, 2026 · Not on the phone that built the report", and
  the PDF and the Word file "Sent separately"; page 22 is "Contractor
  invoice scan.jpg" and "This image couldn't be added to the report.".
  With every copy, no page says "couldn't be added". Pages 12, 16 and 22
  of the gaps PDF are pictured at 50 dpi (`qa-s06-r6-gaps-p12-12.png`,
  `qa-s06-r6-gaps-p16-16.png`, `qa-s06-r6-gaps-p22-22.png`): the frames
  are gray rules with the sentence centered; the thumbnails sit under
  their entries.

**QA's tests (15 new, 1 changed, none skipped, none "(as built)")**, all
run, formatted, filed by unit (T1), importing only `lib/`, packages,
`test/support/` and, in the service's QA file, `data_test_helpers.dart`
as the service's test file does (T2):

- `test/core/domain/report/report_properties_test.dart`: QA's round 4
  test over 4,000 names is renamed "QA S06-11 AC6 (round 4, retested in
  round 6): … it holds no U+FE0E, U+FE0F, keycap mark, skin tone or tag
  character; and no character in it shows as an emoji by default or is a
  pictograph past U+FFFF" (it ended "… unless U+FE0E follows it"), and its
  last check now fails on any such character, U+FE0E or not, and on any
  U+FE0E left. `group('QA S06-11 AC6 (round 6): a cluster (a) or (b) takes
  goes whole, U+FE0E or not')` (2): every code point from U+00A0 to U+33FF
  and from U+1F000 to U+1FFFF that (a) or (b) takes (over 1,000; the deer,
  the watch, U+1FC00, a flag's letter and a skin tone among them), with
  U+FE0E after it, also twice or with a skin tone, before, between and
  after words and alone, goes whole ("Ranch", "Oak Hollow", the empty
  text) and run twice gives the same text; every pictograph of the Basic
  Multilingual Plane they don't take ("™", "☺", "❤", "©", "®" and the
  rest) is kept without its U+FE0E, and the title holds it.
- `test/core/data/report_build_service_qa_test.dart` (new, the build
  service's QA file), `group('QA S06-13 AC1, AC2 (round 6): the report
  copies, made before the render and gone after it')` (6), with the app's
  `ReportPhotoCopies.make` over the test's cache folder and a renderer
  that notes, in the render isolate, the `report_copies/build_…` folders
  it sees: kept (one folder during the render, none after, the row
  written); "Stop" during the render; a render that fails and one that
  reaches the time limit; a render whose `reports` or `file_states` row is
  refused (failed, the moved file deleted); "Stop" while the copies are
  made (stopped, the render never runs); a copies maker that throws
  (failed, no render). Each leaves no row, no file in the store or the
  work folder, and no copies folder.
- `test/features/reports/report_screen_qa_test.dart` (new, the report
  screen's QA file) (6): Back, "Stop and leave", and a build that ends
  only afterwards, kept, failed, timed out or stopped: nothing shows and
  nothing is thrown; the same after a notification's route that replaces
  the stack; a navigation that replaces the screen without asking stops
  the build, and its later end shows nothing and throws nothing; after
  "Keep building" the build's end still shows "PDF built: 38 pages, 4.2
  MB." and Back then leaves without asking; after a failed or stopped
  build, Back and a notification's route ask nothing; and (not a
  criterion) at 320 dp and 200% text, two built reports, "Build PDF", the
  progress with "Stop" and the question meet the 48 dp and labeled-target
  guidelines, with nothing overflowing. "Stop and leave" stops a build
  that hasn't ended twice, from the screen's discard and again from its
  dispose; the service ignores a second "Stop" (the developer's AC2 test
  calls it twice), so the test expects at least one.
- `test/core/report/pdf/pdf_report_sections_test.dart`, `group('QA S06-12
  AC5, AC6 (round 6): some copies made, some not')` (1), read back from
  the file: with photo 1's copy and photo 2's thumbnail made but not photo
  2's copy or photo 1's thumbnail, and "second.jpg"'s copy made but not
  "scan.jpg"'s, only photo 2's frame and scan.jpg's page say they
  couldn't be added, each with its own details or name; the others are
  drawn, each drawn copy one JPEG stream, byte for byte. The developer's
  tests have every copy or none, so a renderer that drew some other copy
  for a picture without its own would pass them (probe 1).

**Probes** (in the scratch copy, each change alone, then changed back):

| Change to `app/lib/` | Tests | Result |
| --- | --- | --- |
| 1. `pdf_report_sections.dart`: a photo without its own copy draws another photo's copy | `pdf_report_sections_test.dart` | 1 fails: QA's round 6 mixed test (the developer's 15 pass) |
| 2. `report_build_service.dart`: the copies never deleted | `report_build_service_test.dart`, `report_build_service_qa_test.dart` | 7 fail: QA's six, the developer's AC1 test and AC2 copies test |
| 3. `report_build_service.dart`: the copies deleted before the render | the same | 5 fail: QA's four that look at the copies during the render, the developer's AC1 test |
| 4. `report_screen.dart`: a build's end shown while the screen is mounted, whether or not its route is current (D48 undone) | `build_progress_test.dart`, `report_screen_qa_test.dart` | 1 fails: the developer's "S06-13 AC7 (D48)" (another screen over the report screen). QA's late ends are caught first by the discard or the dispose |
| 5. `report_properties.dart`: a cluster holding U+FE0E is never an emoji (step 1 before its correction) | `report_properties_test.dart` | 6 fail: QA's renamed round 4 test and its round 6 test, the developer's three new AC6 tests and "run twice" |
| 6. `report_screen.dart`: a failed CSV share says "written" (AC11 undone) | `report_screen_test.dart` | 1 fails: "S06-13 AC11 …" |
| 7. `report_build_service.dart`: no "Stop" check between the copies and the render | `report_build_service_qa_test.dart` | 0 fail: an equivalent change, since `_render` checks "Stop" before it starts the render |
| 8. `report_screen.dart`: "Stop and leave" not checked before the message (`discardStarted` removed) | `build_progress_test.dart`, `report_screen_qa_test.dart` | 3 fail: the developer's three AC7 "Stop and leave" tests |
| 9. `report_screen.dart`: a build's end after the screen is gone calls `setState` (`mounted` removed) | the same | 4 fail: the developer's "a build still running when the screen goes is stopped" and QA's three late-end tests |

### S06-12 The PDF: the evidence sections (round 6)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_layout_test.dart`, "S06-12 AC1" (5), read and run: design 6.7's order; notes one paragraph per paragraph, descriptions, captions and file names paragraphs, never cells; the worst case (50 owners and accounts, 21 practices, 500 entries of 2,000-character notes, 20 features each) has no cell over 200 user-perceived characters, laid out within 5 s; the check finds one over 200; "?" for a character the fonts lack. `pdf_report_sections_test.dart`: twelve 2,000-character notes, one crossing a page, every word on the pages; every `MultiPage(` in `core/report/pdf/` passes `maxPages:` (`blockMaxPages`, 10). `pdf_report_sections.dart` read: paragraphs are `Text(overflow: span)` in padding only | PASS |
| 2 | `pdf_report_sections_test.dart`, "S06-12 AC2" (4), and `report_layout_test.dart` (4), read and run: the cover on page 10, the index's page numbers, "Sign and date: page 9" (`signPage`, the certification date's page, not the last), the bookmarks, TPWD's footer only on the form's pages and one app footer from page 10, no signature page; five fonts, five programs, ten `/BaseFont`, five tags, every width within 1e-5 of a thousandth; `drawReport`'s document holds exactly the form's five `ExactWidthTtfFont`s. QA's read-back of three built PDFs (above): five font programs, embedded and subset, tagged, exact widths by QA's own pdfminer check; the footers, the index and the bookmarks | PASS |
| 3 | `report_layout_test.dart`, "S06-12 AC3" (3), and the PDF's "S06-12 AC3": `disclaimerParagraphs()` (also `about_texts_test.dart`), the statement with the real page range (a grown form too), TPWD's two credit lines, in order; the analyzer scan of `lib/`'s string literals finds no "official", and finds a planted one. QA: page 10 of its PDFs, in order | PASS |
| 4 | `report_layout_test.dart`, "S06-12 AC4" (4): the summary from the model; each entry a line under its group's heading with its notes, then its thumbnails; `entryLineText` for each `LoggedSiteStatus`, "Logged on site" for on site only, never "No". QA: page 12's picture | PASS |
| 5 | `report_copies_test.dart` (2): 1,280 px, 320 px, `reportCopyJpegQuality` 75. `report_photo_copies_test.dart` (3): every request at quality 75 (both sizes), from the display copy (the original without one), in `<cache>/report_copies/build_…`, deleted after, the originals' and display copies' bytes and times unchanged; a failed copy or a missing file leaves nothing. `report_layout_test.dart`, "S06-12 AC5" (3): the details line (a part with no value left out), "This photo couldn't be added to the report." carried by the photo, the missing photo's box. `pdf_report_sections_test.dart`, "S06-12 AC5" (4): each copy one `DCTDecode` image byte for byte, no mask, the size within 5% (0.2%); each photo without a copy prints the sentence above its details, the missing photo keeps its own sentence, a thumbnail none; none with every copy; the scan for `PdfImage.jpegStream` only (the logo's `PdfImage.file` aside) and no `MemoryImage`. `CompressDisplayCopyMaker` read: it passes the quality it is given and writes JPEG only. QA: the mixed test; probe 1; the read-back (0.32%, 0.33%; 25 JPEG streams, each a copy) | PASS |
| 6 | `report_layout_test.dart`, "S06-12 AC6" (3), and `pdf_report_sections_test.dart` (2): the list (name; kind, date, "Sent separately" for PDF, Word, ODT, RTF and text; the entry), the image's page; "Receipt · Mar 5, 2026 · Not on the phone that built the report" for a document not on the phone (a PDF and an image), never "Sent separately", no page; "scan.jpg This image couldn't be added to the report.". `report_photo_copies_test.dart`, "S06-12 AC6": an image document's 1,280 px copy, none for a PDF. QA: the mixed test; the gaps PDF's pages 21 and 22 | PASS |
| 7 | `[manual, Needs device]`: the owner's phone (the steps below). On this host the developer's "500 entries render in the render isolate" ran in shard 3 | Needs device |

### S06-13 Build, keep, open, share and delete (round 6)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_build_service_test.dart`, "S06-13 AC1" (4), read and run: the row (UUID v4, year, plan version, `0.6.0+7`, `07/08`, `["form","cover","summary"]`, pages, the stored file's size and SHA-256), the `file_states` row (kind `report`, has the original, queued), the file at `reports/<propertyId>/<id>.pdf`, rendered in the "report render" isolate into `<work>/<id>.pdf` with the sections and a copy present during the render; the copies and the temporary file gone; a null plan version with no plan; a refused `file_states` row leaves no `reports` row and no file; `pdf`'s own renderer: the form's 9 pages and more, the row's pages the file's. `report_build_service.dart` read: design 6.8's steps in order (inputs in one transaction; copies on the main isolate; render in a spawned isolate to a temporary file; SHA-256 off the main isolate; the file into the store and the two rows under the store lock). QA: the copies made by the app's own maker are there during the render and gone after a kept build; probes 2 and 3 | PASS |
| 2 | Same file, "S06-13 AC2" (6): the copies gone after a stopped, failed and timed-out build; "Stop" during and before the render; a renderer that throws; the time limit; a missing property; a refused `reports` row: no row, no `file_states` row, no file in the store or the work folder. QA's five more: "Stop" during the render, a failed render, the time limit, a refused `reports` or `file_states` row after the render (the moved file deleted), "Stop" while the copies are made, a copies maker that throws: each leaves no row, no file and no copies folder | PASS |
| 3 | Same file, "S06-13 AC3": a second row and file; the first row equal and its file byte for byte; listed newest first | PASS |
| 4 | `built_reports_test.dart`, "S06-13 AC4" (2): "No PDF built for 2026 yet." under "Built reports" after "The package"; two builds newest first with "Built Dec 8, 2026" (the local date of a moment near midnight) and "Plan version 1 · App 0.6.0 · 38 pages · 4.2 MB" or "No plan in effect · App 0.6.1 · 9 pages · 1.2 MB"; another year's and a deleted one not listed. `built_report_texts_test.dart` (3), `report_repository_test.dart` "S06-13 AC4". QA: at 320 dp and 200% text (observation 20) | PASS |
| 5 | `built_reports_test.dart`, "S06-13 AC5" (4): "Open" gives the stored path and `application/pdf`; a failed open, no app and no file say "This file couldn't be opened."; "Share" copies as "2026 Annual Report - Home Ranch.pdf" and shares the copy as `application/pdf`; a failed copy, a file not here and a failed share sheet say "The PDF couldn't be shared.". `report_share_copy_test.dart` (3): the copy in the cache folder, earlier report copies deleted first and a CSV, a zip, another PDF and a folder kept; a failed copy leaves nothing. `export_names_test.dart`, "S06-13 AC5" | PASS |
| 6 | `built_reports_test.dart`, "S06-13 AC6": "Delete this PDF?" with the date; "Cancel" keeps it; "Delete" sets `deleted_at` and the store keeps the file. `report_repository_test.dart`, "S06-13 AC6". `file_sweep.dart` read: a deleted report's file goes 30 days later (S06-1) | PASS |
| 7 | `build_progress_test.dart`, "S06-13 AC7" (6): the app bar's and system back ask "Stop building the PDF?"; "Keep building" stays, "Stop and leave" stops and leaves with no message; with no build, no question; a notification's Home route asks, "Keep building" drops it, "Stop and leave" stops and goes Home; a build that ends while the plan screen is over the report screen shows nothing, and the report is listed back on it (D48); a screen removed without asking stops its build. QA: late ends after "Stop and leave", after a notification's route and after a navigation that asks nothing, kept, failed, timed out or stopped, show nothing and throw nothing; after "Keep building" the message shows; after a build, Back asks nothing. `form_session_qa_test.dart`: the developer's change confirmed (below). Probes 4, 8 and 9 | PASS |
| 8 | `backup_service_test.dart`, "S06-13 AC8": a build by the service, a backup after it, a restore into an empty app: the `reports` row and its file back, every row and file as the source's (shard 3) | PASS |
| 9 | `[manual, Needs device]`: the owner builds the real year, signs page 9, shows it to the appraisal district beside TPWD's blank form, and records what it says (Q220, O62) | Needs device (the owner's) |
| 10 | `build_progress_test.dart`, "S06-13 AC10" (5): the request (the property, 2026, the form, today, the catalog); "Building the PDF…" with "Stop" in place of "Build PDF", the year choice off; "Stop" and "Stopped. No PDF was saved."; "Stop" off once tapped; "The PDF couldn't be built."; "The PDF took too long to build and was stopped."; "PDF built: 38 pages, 4.2 MB." with the new report first. QA: after a failed or stopped build nothing asks; observation 19 | PASS |
| 11 | `report_screen_test.dart`, "S06-13 AC11" (2): a written CSV whose share sheet fails says "The CSV file couldn't be shared." and not "written"; a failed write still says "written"; a share failing after the screen was left shows nothing. `report_screen.dart` read: the write and the share caught apart, each late answer checked by the route. Probe 6 | PASS |

**The developer's change to QA's round 4 test** (`form_session_qa_test.dart`,
"QA S06-9 (round 4): every form in lib/ that makes a FormSession (seven,
the item editor and, from S06-13, the report screen among them) …"), read
in `f55441c`: the pinned list gains `lib/features/reports/report_screen.dart`
with a comment naming S06-13 AC7 and D43, and the name says "seven";
nothing else changed. QA's search of `lib/` finds exactly seven `=
FormSession(`, and `report_screen.dart` has one `FormSession(`, a
`DiscardGuard(` given `session: _session`, `_session.dispose();`, no
`endOfFrame` and no `leave()`, as the scan requires. Confirmed; the test
ran in shard 2.

### S06-11 AC6, step 1 as corrected (round 6)

| AC | Evidence | Result |
| --- | --- | --- |
| 6 | `report_properties.dart` read: (a) and (b) no longer look for U+FE0E; a kept cluster only loses its emoji marks. `report_properties_test.dart`, read and run (the developer's 19): "Ranch", a deer and U+FE0E (with and without the space, with a skin tone) gives "Ranch"; "Ranch", ⌚ and U+FE0E; U+1FC00 then U+FE0E; "™" then U+FE0E still "™"; run twice. QA: the round 4 test renamed and made stricter, and the round 6 group over every code point (a) or (b) takes; probe 5 fails six. The rest of S06-11 stands (round 4) | PASS |

### Observations (round 6; not defects)

19. **"Stop" waits for the photo copies** (low; for the developer, and for
    S06-12 AC7's phone check). The build looks at "Stop" before and after
    step 2 (`ReportPhotoCopies.make`), not during it, and the render's
    time limit covers step 3 only. So "Stop" tapped while the copies are
    made shows "Stopped. No PDF was saved." only once every copy is made,
    and "Stop" is off meanwhile. With S06-12 AC7's 60 photos, each copied
    twice by `flutter_image_compress`, that may take seconds. The outcome
    is right (QA's test "'Stop' while the copies are being made" passes:
    no render, no row, the copies gone). If the phone check finds it slow,
    `make` could stop between pictures. No "(as built)" test: QA's test
    holds either way.
20. **"Built reports" is empty for a moment each time it comes back into
    view** (low; for the developer). `BuiltReportsList` watches an
    `autoDispose` stream and draws nothing (`SizedBox.shrink`) until its
    first value, so when the list scrolls out of the review's lazy list
    and back, "Build PDF" and "Export CSV" below it jump down by the
    list's height a frame later. QA's 320 dp test at 200% text found
    "Build PDF" at the bottom of the screen, and a frame later it was
    pushed out of view (the list of two is about 800 dp tall there), so
    the test scrolls until it stays. A failed read of the list also shows
    nothing, not even "No PDF built for 2026 yet.". If wanted: keep the
    list's provider alive while the screen is open, or keep the last
    value while it loads. The phone steps below look for the jump.

**The developers' readings, QA's view.** S06-12's readings are settled
("Developers' readings…"). S06-13: reading 1 ("The PDF couldn't be
deleted.") follows the entries' pattern; reading 2 (one message for every
failed "Open") is the analyst's choice, and the documents' two texts would
say more; readings 3 and 5 (a build killed with the app leaves its copies
folder and temporary file in the cache until Android clears it) are
reasonable, since neither is in the store or a backup; reading 4 (the move
is a copy) is safe under the store lock; reading 6 matches AC1 (the rows'
write isn't stopped half-way); reading 7 matches D43 and D48 (QA's
late-end tests).

### T1 to T3 for the new and changed test files (round 6)

- **T1.** QA's tests are in their units' files: the build service's new
  QA file (`report_build_service_qa_test.dart`), the report screen's new
  QA file (`report_screen_qa_test.dart`), and `group('QA …')`s in
  `report_properties_test.dart` and `pdf_report_sections_test.dart`, the
  units' test files. The round is in each name; no file is named for a
  round.
- **T2.** No new test-to-test import: the service's QA file imports
  `data_test_helpers.dart`, a helper (not a `_test.dart` file, so not
  what the S05-23 scan counts), as `report_build_service_test.dart` does;
  the rest import `test/support/` only. `test_imports_test.dart` ran in
  the shards.
- **T3.** No "(as built)" test added or deleted this round: **47**
  remain, as after round 5. Of Sprint 6's, observation 13's
  (`generate_form_layout_qa_test.dart`) stays until S06-17 AC7's
  `flowForm` change, and observation 18's
  (`item_editor_screen_qa_test.dart`) until it is closed; the other 45
  are Sprint 5's, as listed in its report.

### Review of the code (round 6)

| Rule | Finding |
| --- | --- |
| `core/domain/` | `report_layout.dart`, `report_copies.dart` and `built_report_texts.dart` are pure: no `dart:io`, no clock, no zone; dates come in |
| D10, layers | No new import across features; `pdf` only in `core/report/pdf/`; `layers_test.dart` ran in the shards |
| D5, D12, D51, design 6.8 | The row's id is a UUID v4 made before the file moves under it; the path from the ids; the two rows in one transaction under the store lock; a file moved and not recorded is deleted; the temporary file goes in every case |
| D43, D48 | The build is the screen's unsaved work through its `FormSession`; every late answer (the build, Open, Share, Delete, the CSV) checks the route; `setState` after a wait checks `mounted`. A second "Stop", from the dispose after "Stop and leave", is ignored by the service |
| D53, design 6.7 | One font object per face shared by the form and the sections; photos as JPEG streams read from the copies when the file is written; `maxPages` on every `MultiPage` |
| Offline, secrets, packages | Nothing needs the network. No secret, key or client ID. No package added (`pubspec.yaml` and `pubspec.lock` unchanged) |
| Dead code, wording | None found. `ReportBuild.stop()`'s doc says "Does nothing once it has ended"; it also does nothing when called again before then, which the screen relies on (worth a word in the doc) |
| Obvious bugs | None found |

### The owner's phone steps (round 6): S06-11 AC9, S06-12 AC7 and S06-13

About 15 minutes, in this order, on the v0.6.0 build. Write down as you
go: the phone and its Android version, the property and its 2026 entries
and photos, each time, the peak memory, the PDF app and the printer.
S06-12 AC7 asks for a year with 500 entries and 60 photos: use such a
year if the phone has one (for example restored from a backup made for
the test); otherwise use the real year and record its counts.

1. **Ready.** With a computer, run `adb shell dumpsys meminfo
   com.wildlifeplantracker.app` once and note "TOTAL PSS" (without adb,
   skip the memory readings).
2. **The answers (S06-11 AC9).** Open the property's Annual report for
   2026. In Part I write an owner's name with a curly apostrophe
   (O’Brien), check a box in Part II, and write three lines in Part V.
3. **The list.** Scroll to the end: "Built reports" says "No PDF built
   for 2026 yet.". Watch whether "Build PDF" and "Export CSV" jump down
   when the list appears (observation 20).
4. **Stop (S06-13 AC10).** Tap "Build PDF", then "Stop" at once:
   "Stopped. No PDF was saved." and no new row. Note the seconds from
   "Stop" to the message (observation 19).
5. **Build and measure (S06-11 AC9, S06-12 AC7).** Tap "Build PDF" and
   time it to "PDF built: N pages, X MB."; during the build run `dumpsys
   meminfo` two or three times and keep the highest "TOTAL PSS". Note the
   pages and the size.
6. **Build again (S06-13 AC3, AC4).** Two rows, the newer first, each
   "Built <date>" and "Plan version n · App 0.6.0 · N pages · X MB".
7. **Leaving (S06-13 AC7).** Start a build and press Back: "Stop building
   the PDF?". Tap "Keep building": it finishes with "PDF built: …". Start
   another, press Back, tap "Stop and leave": the screen closes and no
   message shows on the screen below; open the report again: no new row.
   If a reminder is due, start a build and tap its notification: the
   question comes first.
8. **Open (S06-11 AC9, S06-12).** Tap "Open" on the newest: the PDF app
   shows the form's nine pages with the logo on page 1, O’Brien, the X
   and the three lines; page 10 is the cover with the contents' page
   numbers and "Sign and date: page 9"; the bookmarks; each page from 10
   ends "<property> · 2026 · Page n of N"; the work with its thumbnails;
   the photos with their details and captions; the documents' list
   ("Sent separately", "Not on the phone that built the report").
9. **Share and print (S06-13 AC5, S06-11 AC9).** Tap "Share" and choose
   Gmail: the attachment is "2026 Annual Report - <property>.pdf"; discard
   the draft. Share again; in Files (if it shows the app's cache) only one
   copy is there. Print the PDF at 100% (not "fit to page"): the borders
   and page numbers are on the paper.
10. **Delete (S06-13 AC6).** Tap "Delete" on the older row: "Delete this
    PDF?" with its date; "Delete": the row goes.
11. **Backup (S06-13 AC8).** Make a backup and restore it: the built
    report is back in the list and opens.
12. **CSV (S06-13 AC11, optional).** If the phone allows it, "Export CSV"
    with no app able to receive it: "The CSV file couldn't be shared.".

Then, separately, **S06-13 AC9 (the owner):** build the real 2026 year,
sign page 9, show it to the appraisal district beside TPWD's blank form,
and record what the district says (Q220, O62).

### Sprint 6 (v0.6.0) status after round 6

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Done** (round 3; AC5's year retested in round 5).
- S06-5: **Done** (round 2; AC10 round 3).
- S06-6, S06-10, S06-19: **Done** (round 3).
- S06-7: **Done** (round 3); AC7 is the owner's phone check.
- S06-8: **Done** (round 4; AC2's year line retested in round 5).
- S06-9: **Done** (round 5).
- S06-11: **Done** (round 4; AC6's step 1 retested in round 6); AC8's
  comparison is the owner's, AC9 the owner's phone check (now possible).
- S06-12: **Done** (round 6); AC7 the owner's phone check.
- S06-13: **Done** (round 6); AC9 the owner's, and the phone steps above.
- S06-17: **Done except AC8** (round 2); AC8 waits for O66.
- S06-20: **Done** (round 5); AC5 is the main session's, in the release
  notes.
- S06-14 to S06-16, S06-18, S06-21: not in this round.

**Open defects:** none.

**For the owner:** the phone steps above, and S06-13 AC9. **For the
developer and the analyst:** observations 19 and 20. Observations 14, 16
and 18 still stand.

## Round 7: S06-14, S06-16 and observation 18's test

On 2026-12-11, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard 3264a2e` ("Merge Sprint 6 backlog: readings and
observations 18 to 20"; `git log -1` checked before any change). S06-14
and S06-16 are one commit, `33714f1` (merged as `823a967`), built on
`40eb611`; the criteria are as the analyst updated them on 2026-12-11
(S06-14 AC1's first day and failed-write message, S06-16 AC2's
references). QA touched no file under `app/lib/` or `app/assets/` (the
probes below changed one line at a time and were restored with `git
checkout`; `git status` shows neither folder changed). In
`docs/backlog/sprint-06.md` it changed only the Status lines of S06-14
and S06-16 and added round 7's observation. S06-15 and S06-18 were being
worked on at the same time by others and are not in this round.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-14 Mark as filed (optional) | 1 | 1 | 0 | 0 | Done (the handoff's phone check is the owner's, with round 6's steps) |
| S06-16 The catalog: the form's two missing practices (optional) | 4 | 4 | 0 | 0 | Done |

- **S06-14 holds, as reworded.** "Mark as filed" opens Flutter's date
  picker titled "Filed on", on today's local date, with no later day;
  its first day is the build's local date (also when the build's UTC
  date differs, run in UTC, `Australia/Sydney` and `America/Chicago`),
  or today when the phone's clock is behind the build. OK writes the
  work date to `filed_on` alone (the stamp aside), the row shows "Filed
  Jan 15, 2027" and "Not filed", and "Not filed" clears it. A write the
  repository refuses (a future day once the clock moved back while the
  picker was open; a report deleted meanwhile) or the database refuses
  says "The filing date couldn't be saved." and changes nothing. The
  repository refuses only a future day, a time of day, and a deleted or
  missing report: a day before the build is accepted, and a stored date
  before the build, after today, or not a real date is shown as stored
  (the last as not filed).
- **S06-16 holds.** Version 5 is version 4 with the two practices
  appended: QA's own structural comparison (Python, outside the tests)
  finds every version 4 entry equal and in place, the top level changed
  only in `version` and `updated`, `format` and `source` equal; the
  version 4 fixture is byte for byte `33714f1^`'s file. `pwd_888.json`
  differs from `33714f1^`'s only in the two items' `catalogKeys`. The
  links: QA ran `tool/catalog/check_links.dart` on **2026-12-11**: 19
  URLs, 19 answered 200 without a redirect (`qa-s06-r7-check-links.log`).
  QA read the cited pages of the three TPWD PDFs with `pdftotext`: each
  practice's heading is on the page its `tpwdRef` and its `#page=` name,
  and the review's quoted rates (20% of the fencing, 25 percent of the
  area, annually) are TPWD's words.
- **Observation 18's test** is renamed "QA S06-9 AC1 (round 5,
  observation 18) …" (T3); it passes unchanged otherwise.
- **No defect. One observation, 21** (low). QA added 14 tests (none
  "(as built)") as `group('QA …')`s in five existing files, and renamed
  one.

### Results of analyze and test (round 7)

Run from `app/` after `git reset --hard 3264a2e`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Only QA's renamed test (made before codegen): codegen is up to date. Afterward, only QA's six test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,236 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | **10,635 passed, 12 skipped, all passed** (761 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 254 files, 3,452 passed, 4 skipped (32:17), with `built_reports_test.dart`, `report_screen_qa_test.dart`, `catalog_tpwd_test.dart` and S05-18's late-answer scan (`late_answer_scan_test.dart`). Shard 2: 254 files, 3,792 passed, 5 skipped (33:21), with `report_repository_test.dart`, `built_report_texts_test.dart`, `item_editor_screen_qa_test.dart`, `catalog_test.dart`, `pwd_888_bundled_test.dart` (S06-2 AC3) and `form_values_test.dart` (S06-6 AC9). Shard 3: 253 files, 3,391 passed, 3 skipped (33:52), with `catalog_v5_test.dart`, `catalog_qa_test.dart`, `catalog_tpwd_qa_test.dart` and `test_imports_test.dart` (T2). The 12 skipped are round 6's 12. Each shard ran alone, one after another, with no other `flutter` command of QA's running (the machine at a load of about 7 to 8 with other agents' runs). 761 files, not round 6's 758: S06-16's `catalog_v5_test.dart` and S06-15's `report_attached_pdfs_test.dart` and `pdf_pages_test.dart`, merged before `3264a2e` |
| Another time zone | `built_reports_test.dart`, `report_repository_test.dart` and `built_report_texts_test.dart` with QA's tests, under `TZ=Australia/Sydney` and `TZ=America/Chicago`: 40 tests each, all passed (`qa-s06-r7-dates-*.log`). Before the shards, four of QA's changed files (all but the report screen's QA file) ran in UTC: 52 tests, all passed |

Logs are in the session's scratchpad with the prefix `qa-s06-r7-`.

**Probes.** Each changed one line, ran the named tests, and was
restored with `git checkout` (none is in the tree):

| Change | Tests | Result |
| --- | --- | --- |
| 1. `built_reports.dart`: the picker's first day is today, not the build's date | `built_reports_test.dart` (Sydney) | 4 fail: QA's near-midnight and year-end tests, the developer's two AC1 picker tests |
| 2. `built_reports.dart`: no first day of today when the clock is behind the build (`if (first.isAfter(last)) first = last;` removed) | `built_reports_test.dart` | 1 fails: QA's "when the phone's clock is behind the build's date …" (the developer's tests don't reach it) |
| 3. `report_screen.dart`: the build's UTC date for the first day (`.toLocal()` removed) | `built_reports_test.dart` (Sydney) | 3 fail: QA's near-midnight and year-end tests, the developer's first AC1 test |
| 4. `report_repository.dart`: no refusal of a future day | `report_repository_test.dart`, `built_reports_test.dart` | 3 fail: QA's year-end test and its "clock moved back" widget test, the developer's near-midnight test |
| 5. `report_repository.dart`: `readFiledOn` takes "2027-02-30" as Mar 2 (no round trip) | the same | 2 fail: QA's "stored as stored" widget test, the developer's unreadable-text test |
| 6. `practices.json`: one version 4 name changed; `pwd_888.json`: fence modification's `catalogKeys` emptied | `catalog_v5_test.dart` | 5 fail: the developer's AC1 entry-by-entry and AC3 item and fill tests, QA's key and own-words tests |

### S06-14 Mark as filed (round 7)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `built_reports_test.dart`, "S06-14 AC1" (4), read and run: "Filed on" on today (the local date of a moment near midnight), first day the build's date, last today; OK writes `2027-01-20` to that row's `filed_on` alone (every other column of both rows as stored, the other row's stamp unchanged) and the row reads "Built Jan 10, 2027", its details, "Filed Jan 20, 2027", "Open", "Share", "Delete", "Not filed"; a typed future day "Out of range." and nothing written; an earlier day filed; "Not filed" clears it; "Cancel" writes nothing; a refused write of either says "The filing date couldn't be saved." and changes nothing. `report_repository_test.dart`, "S06-14 AC1" (5): the change sink gets `filed_on` alone; the same value writes nothing; today accepted, tomorrow and a time of day refused near midnight; deleted and missing refused; "2027-13-45" read as not filed and kept. `built_report_texts_test.dart` (1). `report_screen.dart` and `built_reports.dart` read: `pickFiledOn` clamps the first day to today; `_markFiled` refreshes `todayProvider`, checks the route after the picker (D48) and passes `createdAt.toLocal()`; `_writeFiledOn` catches every failure. QA round 7: `built_reports_test.dart`, "QA S06-14 AC1 (round 7)" (5): a build near midnight whose UTC date differs (first day its local date; the day before "Out of range."; the build's day filed); the clock behind the build (first, last and initial day today; OK files today); a 2026 report built Dec 30 and filed across the year's end (Dec 31, 2026 filed and shown); stored dates shown as stored (before the build, after today, and "2027-13-45" as not filed, then replaced by "Mark as filed"); refused writes (the clock moved back while the picker was open; the report deleted meanwhile). `report_repository_test.dart`, "QA S06-14 AC1 (round 7)" (3): a day before the build and years before accepted; half an hour into Jan 1, Dec 31 and Jan 1 accepted and Jan 2 (UTC or local midnight) refused, a millisecond refused, nothing written; another day over a filed date, over an unreadable text, and "Not filed" of an unreadable text, each with its change-sink values. `built_report_texts_test.dart`, "QA S06-14 AC1 (round 7)" (1). `report_screen_qa_test.dart`, "QA S06-14 (round 7)" (1): a filed row, a row not filed and the picker at 320 dp and 200% text, no overflow, targets at least 48 dp and labeled. All in UTC, Sydney and Chicago. Probes 1 to 5 | PASS |

The handoff's phone check (both themes; the row's buttons wrapping on a
narrow phone) is not an acceptance criterion; QA's 320 dp test covers the
wrap on the host. It fits round 6's phone steps after step 6 ("Open",
"Share" and "Delete"): tap "Mark as filed" on a built report, see "Filed
on" with today chosen and later days grayed, pick an earlier day, see
"Filed <day>" and "Not filed", tap "Not filed", and look at both themes.

### S06-16 The catalog: the form's two missing practices (round 7)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `catalog_v5_test.dart`, "S06-16 AC1" (4), read and run: version 5, 2026-12-10, format 1, the same top-level fields and source; against the version 4 fixture every entry equal by its JSON and in order, exactly the two keys added at the end, neither in version 4; each new practice's activity, name, unit, window, frequency, `tpwdRef` and links. QA: the structural comparison above (fixture byte for byte `33714f1^`'s file); "QA S06-16 AC1 (round 7)": the keys in neither version 3 nor 4, no form item named like them, every catalog name distinct (case-folded), every catalog key on one item or in `catalogNotOnForm`. Probe 6 | PASS |
| 2 | [unit] `catalog_v5_test.dart`, "S06-16 AC2" (1): the parser (with `data_file_checks.dart`'s `checkDataFormat`, and `catalog.dart`'s reference checks) reads version 5; each new practice's three links TPWD's, within 100 characters, none repeated. The catalog's existing tests pass on version 5 (`catalog_test.dart`, `catalog_qa_test.dart`, `catalog_tpwd_test.dart`, `catalog_tpwd_qa_test.dart`, shard runs). QA: "QA S06-16 AC2 (round 7)" (2): for each new key, version 5 broken in that entry is refused (an address not TPWD's, a title of 101 characters, an address repeated, no links, its key twice), and a title of exactly 100 is read. [manual] `tool/catalog/check_links.dart`, run by QA on 2026-12-11: 19 URLs, 19 OK (the developer's run: 2026-12-10, the same 19) | PASS |
| 3 | `catalog_v5_test.dart`, "S06-16 AC3" (3): each item names its key and no other item does; `catalogNotOnForm` unchanged; a plan practice with either key and work fills its item (box checked, "1 entry, 3 miles, Apr 4, 2026. See Work by activity." or "… 3 acres …"), no candidate, no own line. `pwd_888_bundled_test.dart` "S06-2 AC3" and `form_values_test.dart` "S06-6 AC9" pass unchanged (shard runs). QA: "QA S06-16 AC3 (round 7)": a plan with fence modification from the catalog and in its own words: the catalog's fills the item (no work: listed, box clear), the own words stay a line of their own (`ownWords`), as reading 6 says. Probe 6 | PASS |
| 4 | [manual] `docs/catalog/practices-review.md`, "Changes in version 5 (checked on 2026-12-10)", read: the two rows in the review's seven columns, the TPWD text behind each default, three notes. QA checked the cited pages with `pdftotext` (Trans-Pecos Appendix A: Habitat Control p. 4 "FENCE MODIFICATION" and "a minimum of 20% of the designated fencing must be modified annually"; EP/XT Appendix A: Supplemental Food p. 3 "TRANSITION MANAGEMENT OF TAME GRASS MONOCULTURES" and "A minimum of 25 percent of the designated area must be treated annually"; PWD-885 p. 3 "Fence Modification … Miles of fencing that will be modified" and p. 7 "Transition management of tame grass monocultures") | PASS |

**The version 4 pins.** Ten test files that pinned the bundled catalog's
version, date or counts were changed (the handoff's list): QA counted
each file's removed and added `expect`, `test(` and `testWidgets(` lines:
every removed one has its replacement (2/2, 3/3, 6/6, 3/3, 2/2, 1/1, 1/1,
1/1, and `about_catalog_source_test.dart` 1/2, one assertion added), and
`catalog_v4_test.dart` keeps its 21 assertions, now on the fixture,
which is byte for byte version 4. No test was skipped or deleted.

**The two keys** (permanent once released, D6), checked against the
review and TPWD's documents: `fence_modification` is TPWD's heading and
the form's item key (`habitat.fence_modification`); `tame_grass_transition`
names the practice by its EP/XT, PWD-885 and PWD-888 title ("Transition
management of tame grass monocultures"), and High Plains and Rolling
Plains' "improved grass" wording is the same practice. Both follow the
catalog's lowercase snake case and collide with nothing. QA finds nothing
doubtful in either name. Two things for whoever names the next keys:
`fence_modification` (habitat control) sits beside the older
`fence_line_management` (supplemental shelter), a different practice
with distinct names; and the Trans-Pecos edition also lets fence
modification qualify under supplemental water or food ("can not qualify
under more than one Activity"), so a later catalog entry for either would
need its own key, since a key's activity is fixed. Neither needs a change
now.

### Observations (round 7; not defects)

21. **More than one build of a year can be marked filed** (low; for the
    analyst, and the sync sprint). "Mark as filed" is on every row, so
    two 2026 builds can both show "Filed …". Design 6.8 names the Drive
    file "2026 Annual Report.pdf" "for the build marked filed, or the
    latest when none is", which assumes one. Nothing in v0.6.0 reads
    `filed_on` but the row, so nothing goes wrong today; the sync story
    that names the Drive file needs a rule (for example the latest filed
    build, or the latest `filed_on`). No "(as built)" test.

**The developers' readings, QA's view.** S06-14 and S06-16's readings
are settled ("Developers' readings from S06-13 to S06-16", 2026-12-11),
and QA agrees with each: the failed-write message and the first day are
now in AC1 and "Texts and labels"; "Not filed" writing at once matches
D41; the repository's future-day refusal is a data validation (NFR-15).
S06-16's reading 7 (design 7 still says these two items have no catalog
practice) is the architect's, "Gaps and readings of the design", 22.

### T1 to T3 for the new and changed test files (round 7)

- **T1.** QA's tests are `group('QA …')`s in their units' test files:
  `built_reports_test.dart` (the list's rows and the picker),
  `report_repository_test.dart` (`setFiledOn`),
  `built_report_texts_test.dart` (the texts), `catalog_v5_test.dart`
  (version 5) and the report screen's QA file,
  `report_screen_qa_test.dart` (its 320 dp test, beside round 6's). The
  round is in each name; no file is named for a round.
- **T2.** No new import in any test file: QA's tests use what each file
  already imported (`report_fixtures.dart`, `test_dates.dart`,
  `feature_helpers.dart`, `report_rows.dart`, all under `test/support/`).
- **T3.** Observation 18 was closed "No change" (2026-12-11), so its
  test, in `item_editor_screen_qa_test.dart`, is now "QA S06-9 AC1 (round
  5, observation 18) …", with a comment saying when and why. No "(as
  built)" test was added or deleted. **46** remain: Sprint 5's 45, as
  listed in its report, and observation 13's, "QA S06-17 AC7 (round 2,
  as built, observation 13) …" (`test/tool/generate_form_layout_qa_test.dart`),
  which stays until S06-17 AC7's `flowForm` change (built with AC8 at the
  latest).

### Review of the code (round 7)

| Rule | Finding |
| --- | --- |
| `core/domain/` | `built_report_texts.dart` stays pure; `filedOnText` takes a work date |
| D2, D5, D41 | `setFiledOn` writes `YYYY-MM-DD` through the writer with a companion naming `filed_on` alone, so the change sink gets `filed_on` alone; the picker's local day becomes a date-only UTC value; the build's date is `createdAt.toLocal()` |
| D16, D17 | `readFiledOn` never throws and never rewrites; a text that isn't a real date reads as not filed and stays until the user marks the report again |
| D48 | `_markFiled` and `_writeFiledOn` check the route after each wait, as "Delete" does; S05-18's late-answer scan passes (shard runs) |
| NFR-15 | Only data validations block (a future day, a time of day); the first day is the picker's range, not a validation |
| D6, D13 | The two keys are new and appended; `format` 1 and `source` unchanged; the form file stays `version` 1 with only `catalogKeys` changed |
| Offline, secrets, packages | Nothing in the app needs the network (`check_links.dart` is a hand-run tool). No secret, key or client ID. No package added (`pubspec.yaml` and `pubspec.lock` unchanged in `33714f1`) |
| Dead code, wording | `filedOnFailedMessage`'s doc comment still says the text is "Not in 'Texts and labels'" and a question for the analyst; since 2026-12-11 it is in both, so the comment is stale (a word for the developer's next touch). `readFiledOn` repeats `parseIsoDate` (`data_file_checks.dart`) by a round trip through `DateOnlyConverter`; both agree, so it's not a defect |
| Obvious bugs | None found |

### Sprint 6 (v0.6.0) status after round 7

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Done** (round 3; AC5's year retested in round 5).
- S06-5: **Done** (round 2; AC10 round 3).
- S06-6, S06-10, S06-19: **Done** (round 3).
- S06-7: **Done** (round 3); AC7 is the owner's phone check.
- S06-8: **Done** (round 4; AC2's year line retested in round 5).
- S06-9: **Done** (round 5).
- S06-11: **Done** (round 4; AC6's step 1 retested in round 6); AC8's
  comparison is the owner's, AC9 the owner's phone check.
- S06-12: **Done** (round 6); AC7 the owner's phone check.
- S06-13: **Done** (round 6); AC9 the owner's, and round 6's phone steps.
- S06-14: **Done** (round 7); the handoff's phone check fits round 6's
  steps (above).
- S06-16: **Done** (round 7).
- S06-17: **Done except AC8** (round 2); AC8 waits for O66.
- S06-20: **Done** (round 5); AC5 is the main session's, in the release
  notes.
- S06-15, S06-18, S06-21 to S06-23: not in this round.

**Open defects:** none.

**For the owner:** nothing new to decide. The two catalog keys,
`fence_modification` and `tame_grass_transition`, become permanent when
v0.6.0 ships (D6); QA found nothing doubtful in them. **For the analyst:**
observation 21. Observations 14 and 16 still stand.

## Round 8: S06-15, S06-18 and S06-17 AC7's `flowForm` sentence

On 2026-12-11, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard ad4c094` ("Merge QA Sprint 6 round 7 into
sprint-06"; `git log -1` checked before any change). S06-15 is `6d19063`
(merged as `2b6d167`) with the main session's CLAUDE.md edit `b94c16d`;
S06-18 and S06-17 AC7's sentence are `320ffed` (merged as `b86e1af`). QA
touched no file under `app/lib/`, `app/assets/` or `app/tool/`: the
probes below changed one line at a time and were restored with `git
checkout` (`git status` shows neither folder changed). In
`docs/backlog/sprint-06.md` QA changed only the Status lines of S06-15,
S06-17 and S06-18 and added round 8's observations. S06-22 and S06-23
were being built by others at the same time and are not in this round.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-15 Attached PDFs as pages | 8 | 7 | 0 | 0 (AC6 the main session's) | Done (AC6 the main session's, at the release) |
| S06-18 `MapFilter.showing` goes (optional) | 3 | 3 | 0 | 0 | Done |
| S06-17 The form's page, measured: AC7's `flowForm` sentence | 1 | 1 | 0 | 0 | Done except AC8 (unchanged; AC8 waits for O66) |

- **PDFium loads under `flutter test` here.** `pdfium_dart` 0.4.4's
  build hook fetched `pdfium-linux-x64.tgz` of `chromium/8125` from
  github.com (`bblanchon/pdfium-binaries`) through the proxy with no
  refusal, checked it against the SHA-256 pinned in the package
  (`pdfium_archive_integrity.dart`), and wrote `libpdfium.so` (8,049,768
  bytes) and the gate library it compiled (`libpdfrx_pdfium_gate.so`,
  15,952 bytes) into `.dart_tool/hooks_runner/shared/pdfium_dart/` at
  14:30:26 UTC, during QA's first test run in this worktree. No host was
  blocked.
- **S06-15 holds.** QA built a report with four attached PDFs (two A5
  pages, three landscape A4 pages, one with only an owner password, one
  with a filled form field) and with PDFium put each file's pages in its
  own place, unchanged in text and size, the report's pages unchanged;
  and a whole build through `ReportBuildService` with PDFium's reader: a
  3-page PDF goes in after the documents list and "Page 13 of 16" counts
  it, a locked and a cut PDF are listed "Sent separately", the row's
  pages, size and hash are the kept file's. The password-protected PDF
  built by `test/support/pdf_password.dart` really is encrypted (poppler,
  below).
- **S06-11 AC7's read-back as a test matches QA's round 4 run** page by
  page (491 lines, 1,366 words on 9 pages) and catches a misplaced word.
  The developer's 0.495 pt is confirmed (observation 23).
- **The producer** (the handoff's reading 4) is observation 22: S06-11
  AC6 as written does not hold for a build with attached PDFs; the
  analyst and the architect decide before the release.
- **S06-18's rewrites keep every old case's meaning**: 19 tests removed,
  19 rewritten, the same arrangements and every assertion kept or, where
  design 6.3 differs from S04-38's rule, replaced as S05-29 AC2 says.
- **No defect. Four observations, 22 to 25.** QA added 6 tests in three
  existing files (`group('QA …')`s) and renamed one.

### Results of analyze and test (round 8)

Run from `app/` after `git reset --hard ad4c094`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Only QA's three changed test files (codegen is up to date). Afterward, only those and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,240 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | **10,652 passed, 12 skipped, all passed** (763 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 255 files, 3,838 passed, 4 skipped (28:34), with `layers_test.dart` and `generate_form_layout_test.dart`. Shard 2: 254 files, 3,503 passed, 6 skipped (26:41), with `report_build_service_qa_test.dart` and `map_views_test.dart`. Shard 3: 254 files, 3,311 passed, 2 skipped (29:10), with `pdf_pages_pdfium_test.dart`. The 12 skipped are round 7's 12, moved between shards by the two new files. Each shard ran alone, one after another, with no other `flutter` command of QA's running (the machine at a load of about 8 with other agents' runs). 763 files, not round 7's 761: S06-15's `pdf_pages_pdfium_test.dart` and `pdf_report_renderer_pdfium_test.dart`. No test skipped for PDFium |

Logs are in the session's scratchpad with the prefix `qa-s06-r8-`.

**Probes.** Each changed one line (P3 and the rxdart check added
imports), ran the named tests, and was restored with `git checkout`
(none is in the tree):

| Change | Tests | Result |
| --- | --- | --- |
| P1. `report_attached_pdfs.dart`: the 50 MB check removed | `report_attached_pdfs_test.dart` | 1 fails: "S06-15 AC3: a file over 50 MB is listed, never opened …" |
| P2. `pdf_pages.dart`: `PdfPasswordException` read as damaged | `pdf_pages_pdfium_test.dart` | 1 fails: "S06-15 AC2: a PDF that needs a password is password …" |
| P3. `report_attached_pdfs.dart` imports `pdfrx_engine` | `layers_test.dart` | 1 fails: "S06-15 AC4: no file under lib/ but core/platform/pdf_pages.dart imports …" |
| P4. `report_advice.dart`: PDFs left out of the count whatever `pdfsGoIn` says | `report_advice_test.dart` | 2 fail: "S06-15 AC8 …" and "S06-6 AC8 …" |
| P4b. `pdfsGoInProvider` always true | `report_providers_test.dart` | 1 fails: "S06-15 AC8: PDFs go in with PDFium's reader …" |
| P5. `pdf_pages.dart`: each place one page late (`from = place.firstPage`) | `pdf_pages_pdfium_test.dart` | 2 fail: "S06-15 AC1 …" and the producer test (the insert gives false) |
| P6. `map_views.dart`: `showingInView` ends in `.withActivity(feature.activity, shown: false)` (S06-18 AC3's probe) | `map_views_test.dart` and the four S05-29 files | 25 fail, all in `map_views_test.dart`: the 19 rewrites and S05-3 AC8's six, as the handoff says |
| P7. `pdf_pages.dart`: only the first insert applied (`inserts.take(1)`) | `pdf_pages_pdfium_test.dart` | 1 fails: QA's four-PDF test (the developer's tests have one PDF each) |
| P8. `report_attached_pdfs.dart`: `insert` gives false after writing | `report_build_service_qa_test.dart`, `report_build_service_test.dart` | 2 fail: QA's PDFium build and the developer's "S06-15 AC1: the PDF's pages are counted before the render …" |
| P9. `tool/generate_form_layout.dart`: `&& !trailing` taken out of rule 2 | `generate_form_layout_qa_test.dart`, `generate_form_layout_test.dart` | 1 fails: "S06-17 AC7 (Q234, observation 13) …"; 18 pass. The generator run with the rule out still writes the committed files byte for byte (b328 doesn't start a page) |
| Read-back A. `pwd_888.json`: block b2's label 0.6 pt right | `pdf_report_renderer_pdfium_test.dart` | The blank-form test fails: "page 1 block b2 … starts 0.600 pt off" (1 problem) |
| Read-back B. b2's baseline 0.3 pt lower | the same | Fails: each of b2's 15 words "baseline 0.300 pt off" |
| Read-back C. b2's "Submit" spelled "Sumbit" | the same | Fails: "Submit" not read back, "Sumbit" "is no label of the table" (1,365 words) |
| Read-back D. `pdfium_words.dart`: one word on page 2 read 0.8 pt right (the line's first, then its second) | the same | Fails both times: "Check" 0.800 pt off and its line's start; "the" 0.775 pt off |
| rxdart, synchronized, pdfium_dart and pdfium_flutter imported in `report_attached_pdfs.dart` | `flutter analyze`, `layers_test.dart` | analyze: four "isn't a dependency" infos (`depend_on_referenced_packages`); the layers test names `pdfium_dart` and `pdfium_flutter` only (hence QA's new rxdart and synchronized check) |

### S06-15 Attached PDFs as pages (round 8)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `pdf_pages_pdfium_test.dart`, "S06-15 AC1" (PDFium): a rendered report's three empty pages take a 3-page A5 PDF's, each page's text and size the file's, every other page's text and size and every bookmark's title and page the rendered file's, title, creator and subject kept. `report_layout_test.dart` (3), `pdf_report_sections_test.dart` (2), `report_attached_pdfs_test.dart` (counting in the list's order; each place its file; F7), `report_build_service_test.dart` (the pages counted before the render, the row counting them, the fake asked for the right place), read and run. QA round 8: "QA S06-15 AC1, AC2 (round 8): four PDFs in one build …" (places back to back, in the list's order, the last on the file's last page; every page's text and size checked); "QA S06-15 AC1, AC2, AC3 (round 8): a 3-page PDF, a locked PDF and a cut PDF …" (`report_build_service_qa_test.dart`, the whole build with PDFium: row 16 pages = 13 + 3, the three pages last and A5, the list's page says "Page 13 of 16", every app page's footer "of 16", hash and size the kept file's, no work file). QA's own file (scratchpad `qa-s06-r8-merge/`): `pdftotext` reads pages 14 to 16 "Attached page 1" to "3" with no footer, page 13 "Page 13 of 16", the contents' "Supporting documents 13"; the catalog (`/PageMode`, `/Outlines`, `/Version`) and `/Info` are the rendered file's but for the producer (observation 22). A filled form field's value reads back with `pdftotext` after the insert (PDFium's page text leaves it out). Probes P5, P7, P8 | PASS |
| 2 | `pdf_pages_pdfium_test.dart`: a cut file and a text file are `damaged`; `pdf_password.dart`'s PDF is `password`, its insert gives false, no target or `.part`, and the reader goes on; `pdf_pages_test.dart`: PDFium not loading reads as no reader; `report_attached_pdfs_test.dart` and `report_build_service_test.dart` (a failed insert renders again "Sent separately" and keeps the build). QA round 8: the build above lists the locked and the cut PDF "Sent separately" and keeps the build; "QA S06-15 AC2 (round 8): an empty file, a PDF header alone, a missing file and a folder are damaged …"; "… a place past the file's end, a missing or damaged attached file, and a missing rendered file each give false and leave no file …"; a PDF with only an owner password opens with none and goes in (it isn't "needs a password"). **The password PDF is really encrypted:** QA wrote `passwordPdf()`'s bytes to a file; `pdfinfo` with no password and with a wrong one: "Command Line Error: Incorrect password"; with `-upw secret`: "Encrypted: yes (print:yes copy:yes change:no addNotes:no algorithm:RC4)"; `pdftotext` with the user or the owner password prints "Locked receipt"; the text is not in the file's bytes, and the trailer names `/Encrypt 6 0 R` (`qpdf` is not installed). Probe P2 | PASS |
| 3 | `report_attached_pdfs_test.dart`, "S06-15 AC3" (3), read and run: the path from the property's and the document's ids (a stored name `../../../etc/passwd.pdf`, an id that isn't a UUID and a property id with `../` never read); over 50,000,000 bytes never counted, exactly 50,000,000 counted; a reader that throws, one that never answers (the read limit), a missing file, a folder and a link each left out and the rest counted. QA's build test stores `local_path` elsewhere and the file is still found by its ids. Code read: `_read` builds `FileKey(document, propertyId, documentId, 'pdf')`, refuses a link or folder (`followLinks: false`), checks the size before `count`. Probe P1 | PASS |
| 4 | `layers_test.dart`, "S06-15 AC4" (4), read and run: the rule on `lib/` (pdfrx, pdfrx_engine, pdfium_dart, pdfium_flutter, only in the adapter); the check fails on imports, exports and a conditional import elsewhere; `directiveUris` returns every `if (…)` address, spread over lines; the planted `import 'a.dart' if (dart.library.io) 'package:pdf/src/…';` fails S06-11 AC1's rule outside `pdf_internals.dart`. QA's search of `lib/`: only `core/platform/pdf_pages.dart` imports `package:pdfrx/` and `package:pdfrx_engine/`; nothing imports `pdfium_dart`, `pdfium_flutter`, `rxdart` or `synchronized`. Probe P3 | PASS |
| 5 | Found out and recorded: PDFium loads under `flutter test` here (above) and in CI (the main session: run 48802863015 on `ad4c094`, the six test shards passed). The read-back is a test: `pdf_report_renderer_pdfium_test.dart` (2) with `test/support/pdfium_words.dart`, read and run. **Against QA's round 4 `read_back.py`:** QA ran `tool/write_form_pdf.dart` and `read_back.py` again on `ad4c094` (the same 80,573-byte blank form): page by page 30/138, 67/194, 42/119, 57/144, 81/197, 50/130, 63/149, 66/136, 35/159 lines/words, 0 problems, worst start 0.038, baseline 0.000, word 0.170 pt. The test's own per-page lines (printed by read-back probe A's failure) are the same nine pairs; its worst start 0.130, baseline 0.000, word 0.495 pt; the filled form 11 lines and marks, 36 words. Read-back probes A to D: a moved label, a moved baseline, a changed word and a single word moved 0.8 pt are each caught | PASS |
| 6 | The main session's, from CI: run 48802863015 on `ad4c094` passed every job; Gradle installed NDK 28.2 by itself during `assembleDebug` (no workflow change). The `app-debug-apk` artifact (`size_in_bytes`): 108,306,385 bytes on `b86e1af` (before PDFium), 119,744,077 bytes on `ad4c094` (with it): +11,437,692 bytes, about 11.4 MB (the developer estimated about 20 MB). The release APK's before and after (v0.5.0: 78,748,556 bytes) is measured at the release and goes in v0.6.0's release notes | The main session's (open until the release notes) |
| 7 | `b94c16d` read: the row names pdfrx 3.7.0 and pdfrx_engine 0.10.7 with pdfium_dart, pdfium_flutter, rxdart and synchronized, "approved by the owner on 2026-12-10" (O72), says only `core/platform/pdf_pages.dart` imports them in `lib/`, and the dev-only pdfium_dart and ffi; pdfrx leaves the "Later sprints" row. Against `pubspec.yaml` (`pdfrx: ^3.7.0`, `pdfrx_engine: ^0.10.7`; dev `pdfium_dart: ^0.4.4`, `ffi: ^2.2.0`) and `pubspec.lock` (pdfrx 3.7.0 and pdfrx_engine 0.10.7 direct main; pdfium_dart 0.4.4 direct dev; pdfium_flutter 0.4.4, rxdart 0.28.0, synchronized 3.6.1+2 transitive; ffi 2.2.0 direct dev): all match. The lock's Flutter floor is now 3.50.0 (CI pins 3.50.1). The imports: as AC4. QA round 8: "QA S06-15 AC7 (round 8)" (2) in `layers_test.dart` holds rxdart and synchronized to the row too | PASS |
| 8 | `report_advice_test.dart`, "S06-15 AC8", and `report_providers_test.dart`, "S06-15 AC8", read and run: two PDFs, a Word file, an RTF file and a photo of a page give "2 documents can't be put into the PDF and will be listed as "Sent separately"." with PDFs going in and 4 with `NoPdfPages`; PDFs only, no such note; a document not on the phone counted by its own note alone; the provider true with PDFium's reader, false with `NoPdfPages`. `report_screen.dart` passes `ref.watch(pdfsGoInProvider)`. Probes P4, P4b | PASS |

**The developer's reading 5, confirmed.** QA dumped PDFium's words of the
blank form (through `pdfium_words.dart`, in a throwaway test, deleted)
and matched each with `pdftotext -bbox`'s word of the same text and
line: all 1,366 matched; PDFium's start less pdftotext's is between
-0.495 and +0.000 pt (1,072 negative, 135 zero, 159 of +0.00001); the
largest are on page 9 ("Use" -0.495, "etc." -0.473) and page 2
("wildlife" -0.431). Observation 23 says what it means for the test.

### S06-18 `MapFilter.showing` goes (round 8)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `map_filter.dart` read: `showing` and its comment gone; `hidesByYear` (used by `visibleFeatures`) and `showingOverTime` stay; `MapFilterTexts.showing` stays in `features/map/filters_sheet.dart`. `grep -rn "showing(" lib test` finds only `MapFilterTexts.showing` and the three `showingInView`/`showingOverTime`/`showingOnDate` | PASS |
| 2 | QA compared the 19 removed tests (`git show 320ffed`) with the 19 in `map_views_test.dart`: map_filter_show_test 4 (S04-31 AC1 ×2, AC2, AC3's "after Show"), map_filter_show_year_test 6, map_legend_test 3, the round 10 QA file 6. Each rewrite has its old arrangement (the round 10 table is the same nine features, eight work-year rows and 300 filters; the new `featureOf` differs from `feature` only in its points' coordinates and has no placement rows, so each feature is there in every year) and keeps every assertion, except where S05-29 AC2 says design 6.3 replaces S04-38's rule: "sets Any year" (`year` null, `MapFilter.none()`) becomes "the year stays and the switch goes off" (`year` kept, `onlyWithWork: false`) in S04-31 AC1 ×2, S04-38 AC2 ×2, S03-13 AC5's third, and the table's year checks, reading 2, reading 3 and the year boundary. Nothing was weakened: the table now also checks `onlyWithWork` both ways and the year when none is set; reading 2 adds `{f.id: {}}`; reading 3 counts its cases (more than 0); the new-feature test adds that the filter no longer hides it. S04-31 AC2 and AC3, S04-38 AC1 ×3 and its no-year test, S03-13 AC5's first two, O9 and the JSON names test assert exactly what they did. The four files keep 3, 1, 12 and 2 tests (none empty, none deleted), each with a dated header note. No test imports changed (T2) | PASS |
| 3 | Probe P6 (the handoff's probe): 25 fail, the 19 rewrites and S05-3 AC8's six | PASS |

The developer's reading 1 (three file names now name a function that's
gone, or a round) is right; merging them on the next touch of
`map_filter.dart` fits T1. Nothing for now.

### S06-17 AC7's `flowForm` sentence (round 8)

| AC | Evidence | Result |
| --- | --- | --- |
| 7 (the 2026-12-10 sentence, Q234) | `tool/generate_form_layout.dart` read: `trailing` (a block after the last that draws) is worked out before rule 2 and a forced page start is skipped for it (`&& !trailing`), the one condition `layoutForm` has (`form_layout.dart`: `if (block.startsPage && _y > _textTop && !trailing) _newPage();`). QA ran `dart run tool/generate_form_layout.dart`: `pwd_888.json` (SHA-256 `016ea145…`) and `pwd_888_reference.json` (`5445c781…`) are byte for byte the committed files, and AC6's tests pass. QA's "(round 2, as built, observation 13)" test is gone; in its place "S06-17 AC7 (Q234, observation 13): a block after the last one that draws opens no page …" (two trailing empty forced starts stay on page 1 at 172 and 186 pt; an empty forced start before a drawing block, and a drawing forced start, still open pages: `[1, 2, 2, 3]`). Probe P9: with the rule undone, that test fails and the other 18 of the two generator files pass | PASS |

S06-17 stays **Done except AC8** (O66); its Status line now says AC7's
sentence passes in round 8.

### Observations (round 8; not defects)

22. **A build with attached PDFs says "PDFium" as its producer**
    (medium; for the analyst and the architect, before the release). The
    handoff's reading 4, confirmed with `pdfinfo` on QA's file: Creator
    "Wildlife Plan Tracker 0.6.0", Producer "PDFium"; title, subject,
    creation date and the catalog kept. **Does it break an AC as
    written?** Yes, S06-11 AC6, for those builds only: AC6 says "Given a
    built PDF, then its properties are design 6.8's", and "Texts and
    labels" (cited by S06-11 and design 6.8) gives the creator and the
    producer as "Wildlife Plan Tracker 0.6.0", as AC6's UTF-16 bullet
    lists the producer among the app's four properties. S06-11's own
    tests build no attached PDF, so they pass; S06-15's criteria say
    nothing of the properties, so S06-15 is not failed for it. Nothing
    private leaks, and the creator still names the app and its version.
    **To decide:** (a) accept it, and say so in S06-11 AC6, "Texts and
    labels" and design 6.8 (the producer is "PDFium" when attached PDFs'
    pages are in), and the test loses "(as built)"; or (b) fix it with an
    appended update that rewrites `/Info` after PDFium's save and before
    the hash (hand-written PDF objects; a story with its tests), and the
    fixing story deletes the test. The test is now "S06-15 (as built,
    observation 22; the handoff's reading 4) …" in
    `pdf_pages_pdfium_test.dart`.
23. **PDFium reads words up to 0.495 pt left of pdftotext** (low). The
    developer's reading 5, confirmed (above). Since PDFium's error is
    one-sided, the read-back test's 0.75 pt word limit is asymmetric at
    the worst places: a word drawn up to about 1.2 pt right of its place
    could pass there, and one 0.26 pt left would fail. QA's probes were
    all caught. No change; when the layout changes, QA runs
    `read_back.py` (pdftotext) beside the test as a cross-check. No
    "(as built)" test.
24. **"About N MB" and the 20 MB advice before a build leave out
    attached PDFs** (low; for the analyst). Design 6.8 estimates from
    the photos alone, which was right while PDFs were only listed; each
    attached PDF can now add up to 50 MB. After the build the real size
    shows. `documents.size_bytes` (nullable) holds most PDFs' sizes, so
    the estimate could add them. No "(as built)" test.
25. **A PDFium insert past the time limit keeps running** (low; for the
    analyst). `ReportAttachedPdfs.insert` gives false at the render's
    time limit and the build renders again, but PDFium's insert can't be
    stopped and may later rename its staging file to `<id>.pages.pdf` in
    the cache's `report-builds` folder, after the build's cleanup;
    nothing sweeps that folder. Only a PDF that takes PDFium over 3
    minutes does it. A sweep at a build's start, or a stop flag checked
    before the rename, would close it. No "(as built)" test.

### T1 to T3 for the new and changed test files (round 8)

- **T1.** QA's tests are `group('QA …')`s in their units' test files:
  `pdf_pages_pdfium_test.dart` (the PDFium adapter: four PDFs in one
  build, the failures that leave no file, files that are never a
  count), `report_build_service_qa_test.dart` (the build service's QA
  file: a whole build with PDFium's reader) and `layers_test.dart` (the
  stack table's rxdart and synchronized). The round is in each name.
- **T2.** QA's new imports are packages, `lib/` and `test/support/`
  (`pdf_password.dart` in the build service's QA file). No test file
  imports another; `test/test_imports_allowed.txt` is unchanged.
- **T3.** The developer's "S06-15 (as built, the handoff's reading 4)"
  is renamed "S06-15 (as built, observation 22; the handoff's reading
  4) …", with a comment on what decides it. Observation 13's "(round 2,
  as built, observation 13)" test was deleted by S06-17 AC7's change, as
  T3 says. **46** "(as built)" tests remain: Sprint 5's 45, as listed in
  its report, and observation 22's, which stays until the analyst and
  the architect decide it (accepted: it loses "(as built)"; fixed: the
  fix deletes it).

### Review of the code (round 8)

| Rule | Finding |
| --- | --- |
| D10, layers | Only `core/platform/pdf_pages.dart` imports pdfrx and pdfrx_engine; `report_attached_pdfs.dart` (core/data) and `attached_pdfs.dart` (core/domain, pure) use the interface. `report_advice.dart` stays pure (told `pdfsGoIn`) |
| D12, F7 | The attached file's path is made from ids; size before opening; count under a read limit; any throw leaves the PDF listed; a failed insert renders again and keeps the build. Every PDFium call is in `try`, and documents are disposed in `finally` |
| Offline, secrets | Nothing in the app needs the network: PDFium is bundled in the APK. Only the build hook downloads, at build time, checked by the package's pinned SHA-256. No secret, key or client ID |
| Packages | O72's four and nothing else new; `pdfium_dart` (O72) and `ffi` (dart.dev) as dev dependencies for the read-back; CLAUDE.md's row matches (AC7) |
| Dead code, wording | In `report_providers.dart`, `pdfsGoInProvider` was put between `builtReportsProvider`'s doc comment and its declaration: the new provider's doc now starts "The list of built reports for a property and a year …", and `builtReportsProvider` has none. A word for the developer's next touch of the file (not a defect). `pdf_page_fakes.dart`'s header still says "the PDFium adapter's own tests come with `pdfrx`", now true (stale tense only) |
| Obvious bugs | None found. Observation 25 (an insert past the time limit) is a leftover file in the cache in a rare case, not a wrong report |

### Sprint 6 (v0.6.0) status after round 8

- S06-1, S06-2, S06-3: **Done** (round 1).
- S06-4: **Done** (round 3; AC5's year retested in round 5).
- S06-5: **Done** (round 2; AC10 round 3).
- S06-6, S06-10, S06-19: **Done** (round 3).
- S06-7: **Done** (round 3); AC7 is the owner's phone check.
- S06-8: **Done** (round 4; AC2's year line retested in round 5).
- S06-9: **Done** (round 5).
- S06-11: **Done** (round 4; AC6's step 1 retested in round 6); AC8's
  comparison is the owner's, AC9 the owner's phone check. Observation
  22 decides whether AC6 is reworded for builds with attached PDFs.
- S06-12: **Done** (round 6); AC7 the owner's phone check.
- S06-13: **Done** (round 6); AC9 the owner's, and round 6's phone steps.
- S06-14: **Done** (round 7).
- S06-15: **Done** (round 8); AC6 the main session's, in v0.6.0's
  release notes; the handoff's phone checks (1) to (3) are below.
- S06-16: **Done** (round 7).
- S06-17: **Done except AC8** (round 2; AC7's sentence round 8); AC8
  waits for O66.
- S06-18: **Done** (round 8).
- S06-20: **Done** (round 5); AC5 is the main session's, in the release
  notes.
- S06-21 to S06-23: not in this round.

**Open defects:** none.

**The owner's phone steps for S06-15** (not acceptance criteria; after
round 6's steps): (1) attach a PDF of several pages to an entry, build
the year's PDF, open it in the phone's PDF app: its pages follow the
documents list, match the original, have no app footer, and "Page n of
N" on the app's pages counts them; (2) attach a password-protected PDF:
it is listed "Sent separately" and the build finishes; (3) with a Word
file and two PDFs, "Before you build" counts 1 document that can't go
into the PDF.

**For the owner:** nothing to decide now. **For the analyst and the
architect, before the release:** observation 22 (the producer of a build
with attached PDFs against S06-11 AC6). **For the analyst:**
observations 24 and 25. Observations 14, 16 and 21 still stand.

## Round 9: S06-22 and S06-23

On 2026-12-11, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard 5177c3f` ("Merge QA Sprint 6 round 8 into
sprint-06"; `git log -1` checked before any change). S06-22 is `0045bdf`
(merged as `60e38d5`), S06-23 is `3fdf708` (merged as `4fcb591`). QA
touched no file under `app/lib/`, `app/assets/` or `app/tool/`: each
probe below changed one line and was restored with `git checkout` (`git
status` shows neither folder changed). In `docs/backlog/sprint-06.md` QA
changed only the Status lines of S06-22 and S06-23 and added round 9's
observations. S06-21 was being built by another developer at the same
time and is not in this round.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-22 "Built reports": "Open"'s messages, and the list while it loads (optional) | 4 | 4 | 0 | 0 | Done |
| S06-23 "Stop" between photo copies (optional) | 2 | 2 | 0 | 0 | Done |

- **Both stories pass; no defect.** "Open" says the documents section's
  three texts by what failed, and nothing once the screen is left (D48).
  "Built reports" is in its place in the first frame it is drawn again,
  with "Build PDF" and "Export CSV" unmoved, at 320 dp and 200% text. A
  failed read shows "The built reports couldn't be loaded." and the next
  rows bring the list back. "Stop" while the copies are made ends the
  build once the copy in progress ends; a build that isn't stopped makes
  the same copies in the same order.
- **The shared texts keep their words.** `fileNotOnPhoneMessage` and
  `fileOpenFailedMessage` are character for character the two literals
  they replace in `documents_section.dart` and `plan_files.dart` (the
  diff, read). Before this round no test pinned the documents section's
  (`openDocumentItem`'s) "not on this phone" and "couldn't be opened"
  texts; QA's new test does, on the Entry screen. The import wizard's
  (`openPlanDocument`) are pinned by "QA S01-8 AC12" and
  `plan_files_qa_test.dart`, which pass.
- **The merge lost nothing.** Against round 7's side (`ad4c094`), the
  only lines gone from `built_reports_test.dart` are S06-13's replaced
  test, and from `built_report_texts_test.dart` one header line
  (rewritten); against the developer's side (`0045bdf`), both files only
  gained round 7's tests. S06-22's groups come first, then round 7's QA
  group. `builtReportsProvider` has its own doc comment again, right
  above it and after `pdfsGoInProvider`'s, which now starts "Whether a
  build puts attached PDFs' pages in" (round 8's review note, closed).
- **S06-23's 60 photos, from the rows.** The developer's build test
  hands the real `make` a `YearReport` of its own. QA added the step from
  the database: 60 photos stored through `lib/`'s `PhotoRepository` on
  three entries (20 each, the most an entry takes), read by the build's
  own `buildYearReport` (no test file imported; T2 didn't stand in the
  way). Stopped during the third copy, the build waits for it, starts no
  fourth and ends stopped with nothing kept.
- **No defect. Three observations, 26 to 28.** QA added 5 tests in three
  existing files (`group('QA …')`s).

### Results of analyze and test (round 9)

Run from `app/` after `git reset --hard 5177c3f`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Nothing (codegen is up to date). Afterward, only QA's three changed test files and the two docs |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --output=none --set-exit-if-changed lib test tool` | 1,240 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | **10,670 passed, 12 skipped, all passed** (763 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 255 files, 3,844 passed, 4 skipped (22:17), with `report_photo_copies_test.dart`, `report_providers_test.dart` and `entry_documents_test.dart`. Shard 2: 254 files, 3,508 passed, 6 skipped (26:22), with `report_build_service_qa_test.dart` and `built_report_texts_test.dart`. Shard 3: 254 files, 3,318 passed, 2 skipped (29:19), with `report_build_service_test.dart`, `built_reports_test.dart` and `report_screen_qa_test.dart`. Round 8's 10,652 plus 18: S06-22's 7 (6 new, S06-13's one replaced, and 2 texts), S06-23's 6 and QA's 5. The 12 skipped are round 8's 12. Each shard ran alone, one after another, with no other `flutter` command of QA's running; each ends "All tests passed!" and no test is reported failed |

Logs are in the session's scratchpad with the prefix `qa-s06-r9-`.

**Probes.** Each changed one line, ran the named tests, and was restored
with `git checkout` (none is in the tree):

| Change | Tests | Result |
| --- | --- | --- |
| P1. `report_screen.dart`: the screen's `ref.listen` made dead (`if (DateTime.now().year < 0) ref.listen(…)`) | `built_reports_test.dart`, `report_screen_qa_test.dart` | 2 fail: "S06-22 AC2 …" and the first "S06-22 AC3 …" (its broadcast reads are missed while the list is out of the tree); round 6's 320 dp test passes |
| P2. `built_reports.dart`: `if (read.hasError)` made `if (false)` | `built_reports_test.dart` | 2 fail: both "S06-22 AC3" tests |
| P3. `report_screen.dart`: `fileNotFound` says `pdfOpenFailedMessage` | `built_reports_test.dart` | 1 fails: "S06-22 AC1: a file not on this phone says …" |
| P4. `report_providers.dart`: `retry: noRetry` removed | `built_reports_test.dart`, `report_providers_test.dart` (before QA's test) | All pass: the developer's tests fail the read with a `StateError`, and Riverpod's default retry passes over an `Error` (observation 27) |
| P4b. The same, with QA's new test | `report_providers_test.dart`, `built_reports_test.dart` | 1 fails: "QA S06-22 AC3 (round 9) …": read 2 times, not 1 |
| P5. `report_screen.dart`: `_open`'s `if (!asked.still) return;` removed | `built_reports_test.dart` | 1 fails: "S06-22 AC1: an answer that comes after the screen was left shows nothing (D48)" |
| P6. `report_photo_copies.dart`: `stop()` always false | `report_photo_copies_test.dart`, `report_build_service_test.dart`, `report_build_service_qa_test.dart` | 7 fail: the four `make` tests of "S06-23" (AC1 ×3, and AC2's one check per picture), the build's "S06-23 AC1", and QA's two AC1 tests; both build-level AC2 tests pass |
| P7. `report_build_service.dart`: step 2 passes `stopped: null` | the same three | 3 fail: the build's "S06-23 AC1" and QA's two AC1 tests; the `make` tests pass |
| P8. `report_photo_copies.dart`: the thumbnails' check removed | the same three | 2 fail: "S06-23 AC1: "Stop" is read before each picture …" and the `make` AC2 test (7 checks, not 8) |
| P9. `report_photo_copies.dart`: the photos' check removed | the same three | 7 fail, as P6 |

### S06-22 "Built reports": "Open"'s messages, and the list while it loads (round 9)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `built_reports_test.dart`, "S06-22 AC1" (2), read and run: a report not on this phone says "This file is no longer on this phone." with the opener not asked (the fake opener's default answer is "opened", so the text is `BuiltReportFiles.open`'s own `fileNotFound`); the opener's `fileNotFound` says the same; `noAppToOpen` says "No app on this phone can open PDF files. Install one from the Play Store and try again."; `failed` says "This file couldn't be opened."; each alone; `opened` says nothing; each of the three answered after Back shows nothing and throws nothing (D48). `built_report_texts_test.dart`, "S06-22 AC1": the three texts as literals and as the documents section's. Code read: `_open` maps all four `DocumentOpenResult`s with an exhaustive `switch`, after `asked.still`. Matches "Texts and labels" ("Open" fails, S06-22 AC1). QA round 9: "QA S06-22 AC1 (round 9) …" (`entry_documents_test.dart`): the Entry screen's documents section says the same two texts for a file not stored (opener not asked), the opener's `fileNotFound` and `failed`. Probes P3, P5 | PASS |
| 2 | "S06-22 AC2" (1), read and run: 320 dp (640 × 1600 at 2.0) and 200% text, two reports, scrolled to "Export CSV"; twice, jumped to the top (the list's key out of the tree, `skipOffstage: false`) and back: in the first frame (`pump()`, not settled) both rows are there and "Build PDF" and "Export CSV" are at their settled places, and still there once settled. Code read: `build` holds `builtReportsProvider` for the shown property and year with `ref.listen` (after the years are known; a new year listens to its own key, and the old one is let go). Probe P1 | PASS |
| 3 | "S06-22 AC3" (2), read and run: the text under the "Built reports" heading in place of the rows, no "No PDF built for 2026 yet."; "Export CSV" writes and "Build PDF" builds (its end's message shows) with the text still there; the next read brings the rows back; and on the stored rows, a repository whose list fails, then a new build's row change brings both rows back. `built_report_texts_test.dart`, "S06-22 AC3". Drift's watch stream stays open after a failed read (drift 2.35.4's `QueryStream.fetchAndEmitData` adds the error to its listeners and reads again on the next table change; `watchListed` is a plain `map`). QA round 9: "QA S06-22 AC3 (round 9) …" (`report_providers_test.dart`): a failed read (an exception, as drift's) is the provider's error, not loading, read once in 1.2 s (no retry), and the next rows replace it. Probes P2, P4, P4b | PASS |
| 4 | "S06-22 AC4" (1), read and run: until the first read, no rows, no "No PDF built for 2026 yet.", no failed text, and "Build PDF" at most the heading's padding and its own gap (16) below the heading; then "No PDF built for 2026 yet.". Code read: `read.value == null` and no error draws `SizedBox.shrink()` | PASS |

**The replaced S06-13 test.** S06-13's "an open that fails, finds no app,
or finds no file on this phone says "This file couldn't be opened."" made
three checks: (a) `failed` says "This file couldn't be opened."; (b)
`noAppToOpen` says it too; (c) a report not on this phone, with the
opener set to answer "opened", says it, and the opener isn't asked. (a) is
kept word for word; (b) is what S06-22 AC1 changes ("Texts and labels":
"S06-22 splits them"), and is now its own text; (c) is kept with its new
text, the opener at its default "opened" and `opener.calls` empty, and
the new test adds the opener's own `fileNotFound`, the "only one text"
check, `opened` saying nothing and D48 for all three. Nothing was lost.

**The developer's readings.**

1. *A failed read after rows were shown replaces them until the next
   change.* Fits AC3 ("in place of the list", "the list comes back when a
   read succeeds"; AC3 doesn't say when a read is made). Leaving the
   screen and coming back also reads afresh: the provider is
   `autoDispose`, and the screen's listen goes with the screen. A read
   that fails on the phone can't be made; the widget tests check it.
2. *A file that goes between the check and the opener reads "no longer on
   this phone".* Fits AC1: at the time of the open the file isn't on this
   phone, and `openDocumentItem` and `openPlanDocument` map the opener's
   `fileNotFound` the same way. Observation 26 is the one case where the
   screens still differ.
3. *The documents section's texts moved to constants, same words.*
   Confirmed (above).

The round 6 test that scrolls until "Build PDF" stays
(`report_screen_qa_test.dart`, "QA S06-13 (round 6): two built reports
…") passes with and without the listen (P1). It isn't "(as built)"; QA
leaves it as it is, since it checks overflow and touch targets, not the
jump.

### S06-23 "Stop" between photo copies (round 9)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_build_service_test.dart`, "S06-23 AC1" (1), read and run: the build's real `ReportPhotoCopies.make` with `HeldCopyMaker(holdAt: 3)` over 60 photos with display copies in the store; "Stop" while copy 3 is held; the outcome waits (not ended after 100 ms), then is `ReportBuildStopped`; exactly photos 1 to 3 started; the renderer's marker absent; no `reports` or `file_states` row, nothing under `reports/` or the work folder; `report_copies` empty. `report_photo_copies_test.dart`, "S06-23" (3 for AC1): `make` alone with 60 photos (3 started and returned, the folder deleted with them); stopped during each of 6 copies in turn (photos, thumbnails, documents: exactly that many started and returned); stopped before the first (none). "Stopped. No PDF was saved." for `ReportBuildStopped`: `build_progress_test.dart` and `report_screen_qa_test.dart` (S06-13's), run in the shards. Code read: `stop()` before each photo, thumbnail and document, before the "missing" and "not a page" skips; `return done()` inside the `try`, so the folder goes back to the service, whose `finally` deletes it after `if (build._stopped) return const ReportBuildStopped();`. QA round 9: "QA S06-23 AC1 (round 9) …" (2) in `report_build_service_qa_test.dart`, with the 60 photos as rows (below). Probes P6, P7, P9 | PASS |
| 2 | `report_photo_copies_test.dart`, "S06-23 AC2": `make` with a `stopped` that is always false against `make` without one: the same requests (source, target name, size, quality) in the same order (3 photos, 3 thumbnails, 2 documents), the same files, sizes and bytes; 8 checks for 8 pictures. `report_build_service_test.dart`, "S06-23 AC2": 60 photos then 60 thumbnails started in order, the render had all 120 on disk, the PDF kept, the folder gone. S06-12 AC5 and AC6's own tests in `report_photo_copies_test.dart` are unchanged (the diff only adds after them) and pass. QA round 9: "QA S06-23 AC2 (round 9) …": the 60 stored photos copied once each in the entries' order, then thumbnails only, the render ran, one row. Probe P8 | PASS |

**The signature change.** `FolderCopies.call` (`report_build_fakes.dart`)
gained the optional `bool Function()? stopped` and nothing else. In QA's
round 6 file, `throwing` gained the parameter only; `held` gained it and
passes it on to the real `make` (`stopped: stopped`), one step more than a
signature. It changes nothing there: `held` waits for `make` to end before
the test taps "Stop", so `stopped` is false for every check. No
expectation changed in either file (the diff, read), and "QA S06-13 AC2
(round 6): "Stop" while the copies are being made …" passes, run alone and
in shard 2. The typedef's `stopped` is optional, so `report_providers.dart`'s
tear-off fits unchanged.

**The 60 photos.** The developer's build test gives the real `make` a
`YearReport` of 60 photos and ignores the build's own (photo-less) year,
so the service's part (passing "Stop") and `make`'s part are real, but
the step from the rows to the copies is not in that test. As AC1 is
written ("a build making the copies of a year with 60 photos"), the
developer's tests prove it: nothing in the stop logic depends on where
the year came from, and S06-12's tests cover the rows-to-copies step. QA
closed the remaining gap anyway, without a test file import: 60 photos
added through `lib/`'s `PhotoRepository.addAll` with `PreparedPhoto`s
built in the test (three entries of 20, `maxPhotosPerTarget`), each
display copy in the store. "QA S06-23 AC1 (round 9): "Stop" while the
third of 60 stored photos is copied …" holds the third copy: the build
hasn't ended after 200 ms, three copies started, each a stored photo's;
then stopped, the render never ran (the round 6 renderer's notes absent),
the copies' folder gone, no `reports` row, nothing in the store but the
photos' own files, the work folder empty. A second test stops during the
first copy (one started). No further test is needed.

**The probe the main session named** (P6: the stop check out of `make`):
AC1's tests fail, the developer's four and QA's two; so does the `make`
AC2 test, which counts the checks.

### Observations (round 9; not defects)

26. **A store that throws reads differently on two screens** (low). On
    the report screen `BuiltReportFiles.open` answers `failed` ("This
    file couldn't be opened.") when the file store itself throws (for
    example the app's folder can't be found); the documents section's
    `openDocumentItem` treats the same throw as "This file is no longer
    on this phone.". Each fits its own AC (S06-22 AC1's "any other
    failure"); the developer's reading 3 ("the same failure reads the
    same on the three screens") holds for the opener's answers, not for
    this case. Rare: `LocalFileStore` throws only when the documents
    folder can't be found. No change suggested; no "(as built)" test.
27. **Tests that fail a provider's read with an `Error` can't see
    Riverpod's retry** (low; for the developers). Riverpod 3's default
    retry passes over `Error`s, so with S06-22's `retry: noRetry` taken
    out, the developer's AC3 tests (a `StateError`) still pass (P4).
    Drift's failures are exceptions (`SqliteException`), which it does
    retry. QA's new provider test fails the read with an exception and
    pins the one read (P4b). For future tests of watched rows: fail them
    with an `Exception`. No "(as built)" test.
28. **"Texts and labels" still reads "As built (S06-13) …" for the two
    S06-22 rows** (low; for the analyst). "The list of built reports
    can't be read" says "As built (S06-13) it shows nothing", and "Open"
    fails says "As built (S06-13) every failure shows the last; S06-22
    splits them". Both are now history; a tidy at the release.

### T1 to T3 for the new and changed test files (round 9)

- **T1.** QA's tests are `group('QA …')`s in their units' test files:
  `report_build_service_qa_test.dart` (the build service's QA file: the
  60 stored photos, 3 tests), `report_providers_test.dart` (the
  providers: the built list's failed read, 1) and
  `entry_documents_test.dart` (the Entry screen's documents section,
  nested in its "S03-18 AC5 to AC7" group to use its setup, 1). The
  round is in each name.
- **T2.** QA's new imports are `dart:async`, and `lib/`'s
  `photo_repository.dart`, `display_copy.dart`, `photo_labels.dart`,
  `photo_type.dart`, `prepared_photo.dart` and `report_repository.dart`.
  No test file imports another; `test/test_imports_allowed.txt` is
  unchanged. The developer's new imports are `lib/` and `test/support/`
  (`report_copy_fakes.dart`, `report_fixtures.dart`, `test_app.dart`).
- **T3.** S06-22 and S06-23 add no "(as built)" test; S06-22 AC4's test
  ("nothing shows … until it arrives") pins what AC4 asks, so it is not
  one. **46** "(as built)" tests remain, as after round 8: Sprint 5's
  45, as listed in its report, and observation 22's, until the analyst
  and the architect decide it.

### Review of the code (round 9)

| Rule | Finding |
| --- | --- |
| D48 | `_open` checks `asked.still` after the await, before any text (P5) |
| D10, layers | `built_report_texts.dart` (core/domain) imports only `plan_document.dart` in core/domain; the screen imports `document_opener.dart` for the enum only, as before. `report_photo_copies.dart` and the service gain no import |
| NFR-15 | Nothing blocks: the failed list leaves "Build PDF" and "Export CSV" usable (AC3) |
| Offline, secrets | No network, package, key or client ID |
| Dead code, wording | `pdfOpenFailedMessage` stays for the third case, used. The `ReportCopiesMaker` and `make` doc comments say what `stopped` does. `builtReportsProvider`'s doc comment restored (round 8's note). American spelling throughout |
| Obvious bugs | None found. A stop during the copies returns the partial folder inside the `try`, so the service's `finally` deletes it; a stop before the first picture makes an empty folder, deleted the same way |

### Sprint 6 (v0.6.0) status after round 9

- S06-1 to S06-20: as after round 8.
- S06-21: not in this round (being built).
- S06-22: **Done** (round 9).
- S06-23: **Done** (round 9).

**Open defects:** none.

**The owner's phone steps for S06-22 and S06-23** (not acceptance
criteria; after round 6's and round 8's steps): (1) with two built PDFs,
on a small phone with large text, scroll "Built reports" out of view and
back, slowly and quickly: "Build PDF" and "Export CSV" don't move; (2)
with every PDF app disabled, "Open" says "No app on this phone can open
PDF files. Install one from the Play Store and try again."; (3) round 6's
step 4 again: on a year with many photos, tap "Stop" while "Building the
PDF…" is making the copies, and time it to "Stopped. No PDF was saved.":
about one photo's copy, not the whole year's. The failed read of the list
and a file gone between the check and the opener can't be made on a
phone; the widget tests check them.

**For the owner:** nothing to decide. **For the analyst:** observation 28
(and still 24 and 25). **For the developers:** observation 27. **For the
analyst and the architect, before the release:** observation 22, still
open. Observations 14, 16, 21 and 26 stand.

## Round 10: S06-21

On 2026-12-11, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard 1e15dcb` ("Merge QA Sprint 6 round 9 into
sprint-06"; `git log -1` checked before any change). S06-21 is `950c49f`
(merged as `e8b4822`). QA touched no file under `app/lib/`, `app/assets/`
or `app/tool/`: each probe below changed one line and was restored with
`git checkout` (`git status` shows neither folder changed). In
`docs/backlog/sprint-06.md` QA changed only S06-21's Status line and
added round 10's observations. S06-15 AC9, S06-24 and S06-25 were being
built by two developers at the same time and are not in this round.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-21 "Characters that won't print": the evidence sections too (optional) | 5 | 5 | 0 | 0 | Done |

- **The story passes; no defect.** A character the fonts lack in a note,
  a caption, a file name, a practice's description or a cover fact is
  named in "Before you build", after the form's, at the places "Texts and
  labels" gives, in S06-6's one format. The places come from the same
  layouter that makes the PDF's blocks: `reportUnprintablePlaces` runs
  `_ReportLayouter` with no form pages, and each block keeps what its own
  `printableText` calls replaced.
- **AC3 holds the advice to the PDF.** Dropping one block's record, or
  leaving one kind of block out of `ReportLayout.unprintable`, fails the
  developer's AC1 to AC3 tests (probes A, B, F, G). The developer's AC3
  test can't see a text checked in the wrong face, because the four
  Liberation Sans faces have exactly the same characters (QA checked all
  five files' `cmap`s: the sans faces are equal; Liberation Serif lacks
  U+263F, U+2641, U+2643 to U+2647 and has U+F004). QA's new test gives
  one face at a time Serif's characters and plants U+263F in every typed
  text of the worst case: each block then prints each text exactly as the
  renderer's face for it (`pdf_report_sections.dart`'s `_block`) prints
  it, with one place for each "?" (probes L and M, which check a text in
  the wrong face, fail only that test).
- **The activity line's face.** "Work by activity"'s activity line under
  a practice (`ReportRow([label])`, drawn in `firstStyle`, body) was
  checked in `detail` (italic); it is now checked in body (`_row`, the
  first cell in `firstStyle`). The PDF is unchanged: the activity labels
  are the app's words, every one prints whole in every report face, and
  the sans faces' characters are the same (QA's test pins both).
- **`printableText` gives the same results.** QA's reference test runs
  the code it replaced beside it in all five faces: every code point of
  the Basic Multilingual Plane (lone surrogates included) in runs and
  alone, every emoji block and a step through the supplementary planes,
  emoji sequences, U+FE0E and U+FE0F, combining marks, line breaks,
  S06-11 AC6's and O71's characters, and 20,000 seeded random texts: the
  same text (the same string when nothing is replaced) and the same
  replaced characters at the same indexes. Probes P1 to P3 fail it.
- **No page is laid out to find the places (AC5, observation 16).**
  `reportUnprintablePlaces` passes `formPageCount: 0` and `signPage:
  null`, so it calls neither `layoutForm` nor `signPage`; `report_layout.dart`
  calls no `wrapText` or `flowForm`; `_partOnePrintsName` reads
  `report.filledForm` (the answers, no layout). The provider reads
  `yearReportProvider` and `formFontsProvider` only, and works with
  `yearFormPagesProvider` set to throw (the developer's provider test).
  The screen's own `yearFormPagesProvider` watch is observation 16's, as
  before. Timing on this host: 146, 155 and 173 ms for 14,703 places
  (three runs of "S06-21 AC5"), under the 1 second AC5 sets for CI.
- **The merge kept both groups.** `report_providers_test.dart` against
  each side of `1e15dcb`: against round 9's (`a7d0b92`) it only gained
  S06-21's imports and group; against S06-21's (`950c49f`) it only gained
  round 9's imports, group and `_CountingReportRepository`. Run alone,
  "S06-21 AC4, AC5: the places follow a note …" and "QA S06-22 AC3 (round
  9): a failed read is the error, read once …" both pass.
- **No defect. Four observations, 29 to 32.** QA added 6 tests: one new
  QA file and one `group('QA …')`.

### Results of analyze and test (round 10)

Run from `app/` after `git reset --hard 1e15dcb`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Only QA's two test files (codegen is up to date). Afterward, also the two docs |
| `flutter analyze` | No issues found! (before and with QA's tests) |
| `dart format --set-exit-if-changed lib test tool` | 1,240 files, 0 changed before QA's tests; 1,241 files, 0 changed with them |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | **10,688 passed, 12 skipped, all passed** (764 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 255 files, 3,461 passed, 3 skipped (18:58), with `report_providers_test.dart`, `printable_text_test.dart` and `report_layout_test.dart`. Shard 2: 255 files, 3,807 passed, 1 skipped (17:52), with `report_advice_test.dart` and `report_screen_test.dart`. Shard 3: 254 files, 3,420 passed, 8 skipped (17:16), with `printable_text_qa_test.dart`. Round 9's 10,670 (run before S06-21 was merged) plus 18: S06-21's 12 and QA's 6. The 12 skipped are round 9's 12. QA's new file moves every file after it in the sorted list to the next shard, so the shards' counts differ from round 9's and the developer's. Each shard ran alone, one after another, with no other `flutter` command of QA's running (QA stopped its own first try of shard 1, by PID, before adding its tests); each ends "All tests passed!" and no test is reported failed |

Logs are in the session's scratchpad with the prefix `qa-s06-r10-`.

**Probes.** Each changed one line, ran the named tests, and was restored
with `git checkout` (none is in the tree). "Layout tests" are
`report_layout_test.dart` and `report_advice_test.dart`, with QA's tests.

| Change | Tests | Result |
| --- | --- | --- |
| P1. `printable_text.dart`: `copied = index + 1` (a surrogate pair's second half copied) | `printable_text_test.dart`, `printable_text_qa_test.dart` | 7 fail: S06-10 AC9's three, S06-21 AC5's, and QA's four |
| P2. `printable_text.dart`: `\r` no longer kept | the same | 4 fail: S06-10 AC9's line break test and three of QA's |
| P3. `printable_text.dart`: an unchanged text returned as `text.substring(0)` | the same | 1 fails: QA's sequences test (`same(text)` for the empty text) |
| A. `report_layout.dart`, `_row`: its places dropped (`_take().take(0).toList()`) | layout tests | 4 fail: S06-21 AC2 ×3 and AC3 |
| B. `ReportLayout.unprintable` leaves out paragraphs | layout tests | 7 fail: S06-21 AC1 ×2, AC2 ×4, AC3 |
| E. `_partOnePrintsName` inverted | layout tests | 3 fail: S06-21 AC2 ×2, AC3 |
| F. `_heading`: its places dropped | layout tests | 1 fails: "S06-21 AC2: the property's name counts once …" (the cover's subtitle when Part I is typed over) |
| G. `_paragraph`: its first place dropped | layout tests | 7 fail, as B |
| I. An entry's place without its date | layout tests | 7 fail, as B |
| J. The footers' `_p` with `repeat: false` | layout tests | All pass, places unchanged: the assert runs before it and nothing takes what it records (observation 29) |
| K. `ReportMissingPhoto`: its places dropped | layout tests | All pass: its texts are the app's (the date, coordinates, the source, "Not on this phone"), which never hold a character the fonts lack. Not a gap: a typed caption is its own paragraph |
| L. `_paragraph` checks its text in `detail` (italic) | layout tests | 1 fails: QA's "QA S06-21 AC3 (round 10): with one face lacking a planted character …"; the developer's tests pass (the sans faces are equal) |
| M. `_row` checks its later cells in `strong` (bold) | layout tests | 1 fails, as L |
| N. `report_screen.dart`: the provider's places left out of the advice | `report_screen_test.dart`, "S06-21" | 1 fails: "S06-21 AC4 …" (the advice never shows) |

### S06-21 "Characters that won't print": the evidence sections too (round 10)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_advice_test.dart`, "S06-21 AC1" (1), read and run: an entry starting Feb 3, 2026 whose note holds "🦌", the form laid out and the sections' places after it: the one advice is `Some characters can't be printed and will show as "?": "🦌" in Work by activity, Feb 3, 2026.` `report_layout_test.dart`, "S06-21 AC1": the place, and `reportUnprintablePlaces` equals `layoutReport`'s blocks'. Code read: `_where` is `_placeOf(ReportSection.work, entry.exported.startDate)` for each entry, `formatDate`, as the entry's line prints it. Probes B, G, I | PASS |
| 2 | `report_layout_test.dart`, "S06-21 AC2" (3) and `report_advice_test.dart`, "S06-21 AC2" (2), read and run: the five places in the package's order, as "Texts and labels" gives them ("Cover and contents", "Summary", "Work by activity, Feb 3, 2026", "Photos, Feb 4, 2026", "Supporting documents, Mar 5, 2026"), after the form's two; the advice's one format (five characters named at their first places, "and 2 more places"); with nothing on the form, all five named. The property's name: no place while Part I's tract name prints it (the form counts it there: `pwd888.part1.tract_name` in the form's `unprintable`); the cover's two places when Part I is typed over. Code read: the photo's place uses the date its details line prints (`photoDate`: taken, else its entry's, else added); the document's, `formatDate(addedOn)` as its line prints it; the footers' name is `repeat: true`. Part I's tract name prints in Arial regular, which is `sansRegular`, the face of the cover's subtitle, its "Property" fact and the footers, so they lack the same characters (reading 1). Probes A, E, F | PASS |
| 3 | `report_layout_test.dart`, "S06-21 AC3" (1), read and run: S06-12 AC1's worst case with "🦌" planted at the start of every typed text (`worstCaseInputs(plant:)`, no text longer): without it no block prints "?"; with it every block keeps as many places as it prints "?", each at its section, but the cover's two repeats of the name, which Part I counts; `reportUnprintablePlaces` equals `layoutReport`'s blocks' places, in order; every place has one of the five shapes and all five sections have places. QA round 10: "QA S06-21 AC3 (round 10)" (2): each text is checked in the face it prints in, by one face at a time lacking a planted character (above), and the sans faces' characters are the same. Probes A, B, E, F, G, I, L, M | PASS |
| 4 | `report_screen_test.dart`, "S06-21 AC4" (1), read and run: with the screen open, an entry whose note holds "🦌" adds the Recommendation at once, under "Recommendation"; every button and tile is enabled from the top of the screen to "Export CSV" (S06-8 AC1's loop, now the helper `expectNothingDisabled`, used by both tests, with the same checks: the diff, read); the note edited to "deer" removes it. `report_providers_test.dart`, "S06-21 AC4, AC5": the provider follows the note both ways. Code read: the screen's `unprintable` is the form's places (when the pages are known), then `ref.watch(yearSectionsUnprintableProvider(key))`; advice is a Recommendation and nothing reads it to disable anything (NFR-15). Probe N | PASS |
| 5 | `report_layout_test.dart`, "S06-21 AC5" (1), read and run: the worst case's 14,703 places in 146, 155 and 173 ms here (three runs), the test's limit 1 second. `report_providers_test.dart`, "S06-21 AC4, AC5": the provider works with `yearFormPagesProvider` overridden to throw. Code read: `reportUnprintablePlaces` lays out no page (above). QA round 10: `printable_text_qa_test.dart` (4): `printableText`'s results are the replaced code's. Probes P1 to P3 | PASS |

**The developer's readings.**

1. *The property's name adds no place while Part I prints it.* Fits AC2
   word for word ("The property's name counts once, where the form prints
   it (Part I); the cover's title and the footers repeat it and add no
   place") and AC3: the cover, the "Property" fact and the footers print
   it in the face Part I's tract name prints in (Liberation Sans regular),
   so each "?" there is a "?" in Part I, which the form's places name. The
   typed-over case (the cover's name is a "Cover and contents" place) is
   not in AC2 but is what AC3 needs; QA agrees with it. Only the name is
   treated so: the cover's other repeats of Part I (owners, counties,
   accounts) each add a cover place (observation 30, for the analyst).
   While the form's pages aren't known, the name's character is named
   nowhere (observation 31).
2. *A practice's description counts each place it prints.* Fits AC3
   ("exactly the places the PDF's sections print "?"") and "Texts and
   labels" ("counting every place of a character that isn't the one
   named"). The advice names the character once, at its first place
   ("Summary"), and the rest is the count, as S06-6 built; places are
   distinct (character, place) pairs, so entries on the same day add one.
   A description used by many entries gives a long count; that is the
   rule as written. Nothing to settle.
3. *A heading takes its group's first entry's date.* "Texts and labels"
   gives "Work by activity, Feb 3, 2026" as "the entry's start date" and
   says nothing of a group's heading, which isn't an entry's text. The
   first entry's date is the page the heading is on, and since each
   entry's line names its practice too, the heading's place merges with
   that entry's in the advice (the same character and place). Fits;
   nothing to settle. The section's own title is the app's words, never
   "?".
4. *The work runs on the screen's isolate, about 0.1 to 0.4 s.* Fits AC5
   ("within 1 second in CI, and the screen doesn't lay out the sections'
   pages"): 146 to 173 ms here, no page laid out. It runs beside
   observation 16's `layoutForm` on each change of the report while the
   screen is open (observation 32); the phone run times them together.

**The developer's tests, read.** `worstCaseInputs(plant:)` is empty by
default, so S06-12's worst-case tests are unchanged; with a plant it
replaces the first code units of each typed text, so no text grows. The
provider test's `until` loops at most 100 settles and its expectations
follow, so a value that never comes fails the test, not hangs it.

### Observations (round 10; not defects)

29. **The footers' `repeat: true` isn't what keeps them out** (low; for
    the developers). In `_ReportLayouter.run`, `assert(_pending.isEmpty,
    …)` comes before the footers' `_p(report.cover.propertyName, …,
    repeat: true)`, and nothing takes what that call records. With
    `repeat: false` every test passes and the places are the same (probe
    J). Harmless today; the flag only states the intent. The next time
    `report_layout.dart` is touched, the assert could move after that
    call, so a record nothing takes is caught there too. No "(as built)"
    test.
30. **The cover's other repeats of Part I count; the property's name
    doesn't** (low; for the analyst). The owners' names, the counties and
    the accounts print in Part I and again on the cover, and each adds a
    "Cover and contents" place beside its Part I place; only the
    property's name counts once, which is what AC2 asks for the name
    alone. The advice names each character once, so this only adds 1 to
    "and n more places", and AC3 holds either way. Keep ("No change", AC2
    as written), or treat the cover's repeats of Part I's other answers as
    the name is. No "(as built)" test.
31. **While the form's pages aren't known, a character in the property's
    name is named nowhere** (low). The cover's repeats add no place while
    Part I prints the name (reading 1), and the screen adds the form's
    places only once `yearFormPagesProvider` has a value: while it is
    worked out, or if it fails, the advice leaves the name's character
    out. The build lays out the same form, so a form that fails fails the
    build too; on the screen it is momentary. No change suggested; no
    "(as built)" test.
32. **The screen's isolate now does two passes when the report changes**
    (low; the phone run). S06-21's places (146 to 173 ms here on the
    worst case; the developer's 106 to 400 ms) run beside observation
    16's `layoutForm`, on each change of the report while the report
    screen is in the navigation stack. AC5 holds. If the owner's phone
    run shows a stall, both move off the screen's isolate together
    (observation 16's remedy). No "(as built)" test.

### T1 to T3 for the new and changed test files (round 10)

- **T1.** QA's tests are filed by unit: `printable_text_qa_test.dart`
  (new: `printableText`'s QA file, the reference test, 4 tests in "QA
  S06-21 AC5 (round 10): printableText as before") and a `group('QA
  S06-21 AC3 (round 10): each text is checked in the face it prints in')`
  at the end of `report_layout_test.dart` (2 tests; it uses that file's
  `worstCaseInputs` and `texts`, so it stays in the file rather than a
  `report_layout_qa_test.dart` that would have to import them). The round
  is in each name.
- **T2.** QA's new imports are `dart:math`, `lib/`'s `font_metrics.dart`
  and `printable_text.dart`, and `test/support/forms/form_fonts.dart`. No
  test file imports another; `test/test_imports_allowed.txt` is
  unchanged. The developer's new imports are `lib/` and `test/support/`
  (`forms/form_fonts.dart`) only.
- **T3.** S06-21 adds no "(as built)" test, and neither does QA ("S06-15
  AC8: … the PDFs too, as built" in `report_advice_test.dart` is S06-15's
  name for its own behavior, not a T3 "(as built)"; it is unchanged).
  **46** "(as built)" tests remain, as after round 9: Sprint 5's 45, as
  listed in its report, and observation 22's in
  `pdf_pages_pdfium_test.dart` ("S06-15 (as built, observation 22; the
  handoff's reading 4) …"), which S06-15 AC9's test change renames (being
  built now).

### Review of the code (round 10)

| Rule | Finding |
| --- | --- |
| One source (AC3, design 6.7) | The screen's places and the PDF's come from one `_ReportLayouter`; the only differences between the two runs are the form's page count, the page to sign, the app's version and the attached PDFs' counts, all in the app's own words |
| D10, layers | `report_layout.dart` (core/domain) gains `form_definition.dart` and `form_values.dart`, both core/domain. `report_providers.dart` (core/app) imports core/domain. `report_advice.dart` re-exports `UnprintablePlace`, so its users are unchanged. The screen imports nothing new |
| NFR-15 | The advice is a Recommendation; nothing disables on it (AC4) |
| Offline, secrets | No network, package, key or client ID |
| Dead code, wording | The footers' `repeat: true` changes nothing (observation 29). The block constructors' `unprintable` defaults to `const []`, so blocks made elsewhere are unchanged. Doc comments say what each place is. American spelling throughout |
| Obvious bugs | None found. Every `_p` that records is followed by a `_take` in the same block (read, and the assert); a photo's details line and its missing-copy text are taken by the photo's block, a document image's name by its own paragraph |

### Sprint 6 (v0.6.0) status after round 10

- S06-1 to S06-20, S06-22, S06-23: as after round 9.
- S06-21: **Done** (round 10).
- S06-15 AC9, S06-24, S06-25: being built; not in this round.

**Open defects:** none.

**The owner's phone steps for S06-21** (not acceptance criteria; after
round 9's steps): (1) in a 2026 entry's note, type a deer emoji from the
phone's keyboard, open "Annual report" for 2026: "Before you build" says
`Some characters can't be printed and will show as "?": "🦌" in Work by
activity, <the entry's start date>.`; build the PDF and find the "?" in
that entry's note under "Work by activity"; edit the note back and the
advice goes. (2) Observation 16's run, with observation 32: on the
largest year at hand, open "Annual report", edit one of the form's
answers from the review and save: back on the screen, nothing stalls
while the report is worked out again. The worst case (500 entries) can't be made by hand;
the unit test times it.

**For the owner:** nothing to decide. **For the analyst:** observation 30
(and still 28). **For the developers:** observation 29.
Observations 14, 16 (with 32), 21, 26 and 31 stand.

## Round 11: S06-15 AC9, S06-24 and S06-25

On 2026-12-11, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git fetch -q origin sprint-06`
and `git reset --hard 5f55816` ("Merge S06-25 into sprint-06"; `git log
-1` checked before any change). S06-15 AC9 and S06-24 are `1982218`
(merged as `45e04dc`), S06-25 is `928c6be` (merged as `5f55816`). QA
touched no file under `app/lib/`, `app/assets/` or `app/tool/`. Each
probe below changed one line (or, for AC9's, only the test) and was
restored with `git checkout`, and `git status` shows neither folder
changed. In `docs/backlog/sprint-06.md` QA changed only the Status lines
of S06-15, S06-24 and S06-25 and added round 11's observations. QA round
10 (S06-21) ran at the same time in another worktree and is not in this
round. Observations are numbered from 33, which leaves 29 to 32 for round
10.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S06-15 Attached PDFs as pages (AC9 only) | 1 | 1 | 0 | 0 | Done (AC6 stays the main session's, at the release) |
| S06-24 An insert of attached PDFs' pages that is told to stop leaves no file (optional) | 3 | 3 | 0 | 0 | Done |
| S06-25 The size before a build counts attached PDFs and image documents (optional) | 5 | 5 | 0 | 0 | Done |

- **All three pass, and there is no defect.** A build with attached
  pages keeps the rendered file's title, creator, subject and creation
  date, and none of the attached PDF's own properties. The producer is
  "PDFium". An insert that is stopped, or runs past its time limit,
  leaves no file, and "Stop" now ends it at its next check. "About N MB"
  and the 20 MB advice count the attached PDFs that go in and the image
  documents on the phone, and the two numbers come from one function.
- **AC9's test catches a leak.** QA changed the built file's
  information dictionary in the test, never in `lib/`, before the test
  read it. The test failed for every change: the attached PDF's title in
  `/Title`, its author added as `/Author`, its producer in `/Producer`,
  its title under a new key (`/Keywords`), the creation date's year, and
  the title written as Latin-1 instead of UTF-16.
- **S06-24's checks are each pinned.** Taking any of the four PDFium
  checks out, the time-limit flag, the build's "Stop", the second
  deletion or the first one makes a test fail. QA read the code: no
  `await` sits between the last check and `staging.rename(target)`.
- **S06-25's tolerant read holds against what SQLite really stores.**
  QA wrote 19 values to every document's `size_bytes` (text with spaces,
  a plus sign or an exponent, fractions, negatives, NaN, the infinities,
  numbers past 2^53 and 2^63, full-width digits, 10,000 characters). Each
  reads as SQLite's INTEGER affinity leaves it. The documents, their
  order and every other field read as they do with no size.
- **Four observations, 33 to 36,** all on the developers' readings and
  all for the analyst. QA added 3 tests, as `group('QA …')`s in two
  existing files.

### Results of analyze and test (round 11)

Run from `app/` after `git reset --hard 5f55816`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Only QA's two changed test files and the two docs: codegen is up to date |
| `flutter analyze` | No issues found! (with QA's tests) |
| `dart format --set-exit-if-changed lib test tool` | 1,240 files, 0 changed (with QA's tests) |
| `flutter test` (UTC), the committed shards (T4), one at a time, with QA's tests | **10,705 passed, 12 skipped, all passed** (763 files). Shard 1 (`TZ=UTC dart run tool/test_shards.dart --shard 1 --of 3 --run`): 255 files, 3,853 passed, 4 skipped (20:36), with `report_attached_pdfs_test.dart` and `report_screen_test.dart`. Shard 2: 254 files, 3,518 passed, 6 skipped (13:50), with `report_review_test.dart` (QA's 2). Shard 3: 254 files, 3,334 passed, 2 skipped (16:00), with `pdf_pages_pdfium_test.dart`, `report_build_service_test.dart` and `report_service_test.dart` (QA's 1). Against round 9's 10,670: S06-21's, S06-24's and S06-25's tests and QA's 3 (S06-21 is merged at `5f55816`; round 10 verifies it). The 12 skipped are round 9's 12. Each shard ran alone, one after another, with no other `flutter` command of QA's running; each ends "All tests passed!" and no test is reported failed |

Logs are in the session's scratchpad with the prefix `qa-s06-r11-`.

**Probes.** Each changed one line and ran the named tests. P1 to P10 were
restored with `git checkout`; none is in the tree.

| Change | Tests | Result |
| --- | --- | --- |
| P1. AC9: the built file's `/Title` replaced with the attached PDF's title (in the test, before `PdfBytes` reads it) | "S06-15 AC9 …" | Fails: the title isn't the rendered file's |
| P2. AC9: `/Author (Attached author Jo Vendor)` added to the built file's information dictionary | "S06-15 AC9 …" | Fails: the keys are six, not the rendered file's five |
| P3. AC9: `/Producer (PDFium)` replaced with the attached PDF's producer | "S06-15 AC9 …" | Fails: the producer isn't "PDFium" |
| P4. AC9: `/Keywords` holding the attached PDF's title added | "S06-15 AC9 …" | Fails: six keys |
| P5. AC9: `/CreationDate`'s year 2026 made 2025 | "S06-15 AC9 …" | Fails: the date isn't the rendered file's |
| P6. AC9: `/Title` written as a Latin-1 literal with the same words | "S06-15 AC9 …" | Fails: the title isn't a UTF-16 string |
| P7. `pdf_pages.dart`: the check after the rendered file opens removed | `pdf_pages_pdfium_test.dart`, `report_attached_pdfs_test.dart`, `report_build_service_test.dart` | 1 fails: "S06-24 AC1: "stopped" turning true at its first read …" (5 reads, not 6) |
| P7b. The same, for the check after each attached PDF opens | the same | 1 fails, as P7 (4 reads: two PDFs) |
| P7c. The same, for the check in each chunk's write | the same | 1 fails, as P7 (4 reads: two chunks) |
| P7d. The same, for the last check before the rename | the same | 1 fails, as P7 (5 reads) |
| P8. `report_attached_pdfs.dart`: `timedOut = true;` removed (the time-limit flag) | `report_attached_pdfs_test.dart`, `report_build_service_test.dart` | 2 fail: both "S06-24 AC2" tests (`stoppedReads` is `[false, false]`) |
| P9. `report_attached_pdfs.dart`: the second deletion made `.whenComplete(() {})` | the same | 2 fail: both "S06-24 AC2" tests (the late `<id>.pages.pdf` is left) |
| P9b. `report_attached_pdfs.dart`: the first deletion (at the limit) removed | the same | 1 fails: "S06-15 AC1 (F7): … a reader that fails, throws or doesn't finish in time gives false and leaves no target" |
| P10. `report_build_service.dart`: `stopped: () => build._stopped,` removed | the same | 1 fails: "S06-24 AC3 …" (times out) |
| P10b. `report_attached_pdfs.dart`: the build's `stopped` not handed on (`stopped: () => timedOut`) | the same | 2 fail: "S06-24 AC2: the build's "stopped" is handed on …" and "S06-24 AC3 …" |

On P7 to P7d: each run fails on the count of reads (`3 + chunks + 1`, here
6). With one check gone, the loop that stops at each read in turn never
reaches the missing place, so the count is what pins each check. That is
enough: the count names the places, and the comment above it says which
they are.

### S06-15 Attached PDFs as pages: AC9 (round 11)

| AC | Evidence | Result |
| --- | --- | --- |
| 9 | `pdf_pages_pdfium_test.dart`, "S06-15 AC9 (observation 22): with attached pages put in, the producer is "PDFium" and the other properties are the rendered file's", read and run with PDFium. The test name has lost "(as built)" (T3), and its comment says what design 6.8 decided in round 4. The attached PDF is made with `attachedPdf('receipt', 1, title:, author:, producer:)`, and the test first checks that the attached file holds all three. Of the built file, read from its bytes: title, creator, subject and `/CreationDate` equal the rendered file's; the first three are `<FE FF …>` strings; the creator starts "Wildlife Plan Tracker"; the producer is the app's in the rendered file and "PDFium" in the built one (one `/Producer` in each). The keys are the rendered file's five, none of the three attached texts is in any property or in any `/Title`, `/Author` or `/Producer` in the file, there is no `/Author` at all, and no `.part` is left. QA's run printed the built file's dictionary: `<</CreationDate(D:2026…Z)/Creator<FEFF…>/Producer(PDFium)/Subject<FEFF…>/Title<FEFF…>>>`. Probes P1 to P6 | PASS |

**The helpers.** In `test/support/pdf_bytes.dart`, `infoText` takes the
object that the last `/Info n 0 R` names (a file saved again names its
own) and returns that object's dictionary only, so an outline item's
`/Title` is never read as the file's. `info` reads that dictionary's
string entries (`(…)` or `<…>`, not `<<`) and decodes them as `strings`
does. Two limits, neither of which matters here. `/Info` is searched in
the file's text, inflated streams included. And an information
dictionary inside an object stream would read as ''. PDFium's save, like
`pdf`'s, writes it as a plain object, and if that ever changed, the
test's `isNotNull` checks would fail loudly instead of passing. AC1's
test is unchanged (the diff shows only the shared `attachedPdf` helper's
new named parameters, which default to none).

**The "(as built)" count.** Observation 22's test has lost "(as built)",
and no other test name in `pdf_pages_pdfium_test.dart` holds it. **45**
"(as built)" tests remain: Sprint 5's 45, as listed in its report.

### S06-24 An insert of attached PDFs' pages that is told to stop leaves no file (round 11)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `pdf_pages_pdfium_test.dart`, group "S06-24 AC1" (2), read and run with PDFium. The setup is a rendered report and two attached PDFs (3 and 2 pages). A whole insert makes 3 + chunks + 1 reads of `stopped`, more than one 64 KiB chunk, so 6 here. For each read in turn, a run whose `stopped` turns true there gives false, reads no more, and leaves neither the target nor `.part`; the folder then holds only the rendered file and the two PDFs. With no `stopped`, or one always false, the pages, their text and the file's size are the same. S06-15's AC1, AC2 and AC9 tests, and round 8's QA tests, pass unchanged. Code read: in `PdfiumPdfPages.insert` the last check is `if (isStopped()) return false;` right before `await staging.rename(target);`, with no `await` between them, after `out.flush()` and `out.close()`. A stop in a chunk throws the private `_InsertStopped`, which fails the save and the insert (`on Object`), and the `finally` deletes the `.part`. Probes P7 to P7d | PASS |
| 2 | `report_attached_pdfs_test.dart`, "S06-24 AC2" (2), read and run. The limit is 50 ms and the fake writes its target at 300 ms. The answer is false in under 300 ms, and the fake's `stopped` read `[false, true]`. Once the insert ends, its late `report-1.pages.pdf` is gone and the work folder is empty. The build's `stopped` is handed on and read alongside the limit. `report_build_service_test.dart`, "S06-24 AC2: …" (a 3 s limit and a write at 4 s, with `_PlacingRenderer`): the build is `ReportBuilt` from the second render ("attached: none"), the late write came after the keep, `stoppedReads` is `[false, true]`, and once the insert ends the work folder is empty. "Sent separately" in that second render: S06-15's "S06-15 AC2, AC3 (F7): when the pages can't be put in, the file is rendered again with the PDF listed as "Sent separately" …" (real renderer, same code path) passes. Probes P8, P9, P9b | PASS |
| 3 | `report_build_service_test.dart`, "S06-24 AC3 …", read and run. The fake insert runs until `stopped` reads true, and reads false at least 3 times. Then "Stop": the outcome is `ReportBuildStopped` within 10 s, the last read is true and it is the only true one, there is one insert, and there are no `reports` or report `file_states` rows and no file under `reports/` or the work folder. "Stopped. No PDF was saved." for `ReportBuildStopped` is S06-13's text (`build_progress_test.dart`, `report_screen_qa_test.dart`), which passes in the shards. Code read: `_render` checks `if (build._stopped) return const ReportBuildStopped();` right after the insert returns. Probes P10, P10b | PASS |

**The developer's four readings** (against the ACs and design 6.8 and 9,
round 4):

1. *`saveTo`'s callback, not pdfrx's cancellation token, so PDFium's
   temporary copy can't be stopped partway.* This fits AC1 and the
   design, which allow either ("in each chunk's write (or through
   `saveTo`'s `PdfDocumentSaveCancellationToken`)"). Its premise is only
   partly right, though: in pdfrx_engine 0.10.7 the token is checked in
   each block PDFium writes to the spool, and a subclass can read
   `stopped`. Observation 33. No file is left either way.
2. *The insert has its own 3-minute limit after the render's, so a
   build can take about two limits.* The limit is unchanged, as the
   story's notes say, so this fits. But it is three limits when the
   insert runs out, since F7's second render has its own. Observation 34.
3. *The tests wait on real time, about 4 s.* This fits. In the build's
   AC2 test the limit has to cover a real spawned render isolate, so 3 s
   with a write at 4 s is reasonable, and the three S06-24 test files
   ran in about 20 s together. The risk of a flake is low: the render has to start
   within 3 s, and it did in every run here, including in shard 3.
4. *AC2's build test proves "Sent separately" through a fake renderer's
   marker.* This fits. The marker shows that the kept file came from the
   job without attached pages. That job listing the PDFs "Sent
   separately" is S06-15's F7 test, with the real renderer, on the same
   branch of `_render` (`put` false, then `withoutAttached`).

**Review of the code.** The second deletion waits for the adapter's
future in an `unawaited(…whenComplete…)`, so the build isn't held, and it
deletes only `<id>.pages.pdf`. F7's second render writes `<id>.pdf`, a
different file, so a late deletion can't remove it. A late insert reads
the rendered file while F7 deletes and rewrites `<id>.pdf`. PDFium
already has it open, and on Linux and Android an open file that is
deleted stays readable, so the insert reads the old file and then ends
at its next check. `NoPdfPages` takes `stopped` and ignores it. The
header of `pdf_page_fakes.dart` now says where the PDFium tests are
(round 8's note, closed). No package, schema or text, no network, and no
secrets.

### S06-25 The size before a build counts attached PDFs and image documents (round 11)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `report_review_test.dart`, "S06-25 AC1 …", read and run: two PDFs on the phone of 8,000,000 and 14,000,000 bytes (one named `Survey.PDF`) and 4 photos give 23,150,000 bytes, "About 23 MB", and the advice "The PDF will be about 23 MB. Many mail services refuse files over 20 MB.". QA round 11: "QA S06-25 AC1 (round 11): PDFs that bring the estimate to exactly 20,000,000 bytes give no size advice; one byte more gives …": 20,000,000 gives no advice, and 20,000,001 gives "about 20 MB" (`bytes <= mailSizeLimitBytes`) | PASS |
| 2 | "S06-25 AC2 …": with `pdfsGoIn: false`, 1,150,000 bytes, "About 1 MB", and no advice starting "The PDF will be about" | PASS |
| 3 | `report_review_test.dart`, "S06-25 AC3" (5): sizes null, -1 and -8,000,000 add nothing and 0 adds zero; 50,000,001 adds nothing and 50,000,000 adds its size; a PDF not on this phone adds nothing; an entry's PDF answered `no` adds nothing, and a property's own adds only when answered `yes` (not answered, it adds nothing); Word, ODT, RTF and text files add nothing. `report_service_test.dart`, "S06-25 AC3" (4): what is stored is passed on, odd values read as null with the read going on, `'8000000'` and `8000000.0` read as 8,000,000, and `readStoredSizeBytes` on its own. QA round 11: "QA S06-25 AC3 (round 11): text SQLite turns into a whole number reads as it; …" writes 19 values to every document's `size_bytes`. `' 8000000 '`, `'+8000000'`, `'8e6'`, `'8000000.0'`, -0.0, 1e16 and 9,007,199,254,740,993 read as whole numbers. `'-8000000'`, `'8000000.5'`, `'1e20'`, 9.3e18, `'0x10'`, `'12abc'`, `' '`, full-width digits, 10,000 x's, NaN and both infinities read as null. In every case the documents, their order and their id, entry, kind, name, MIME type, date and "on this phone" are as with no size. "QA S06-25 AC3, AC4 (round 11): the PDFs counted are exactly attachablePdfs …": a PDF known by its MIME type alone (`scan`) or by its name alone (`Invoice.Pdf`, no MIME) counts, and `notes.pdf.docx` adds nothing. Code read: `estimatedPdfBytes` adds sizes only for `attachablePdfs(report)` (`sentSeparately` and `isPdfDocument`), only when known and within `0..attachedPdfSizeLimit` | PASS |
| 4 | "S06-25 AC4 …": two images on the phone add 2 × 250,000, whether or not PDFs go in, and one not on the phone (`missing`) adds nothing. QA round 11 (the AC3, AC4 test): a 9,000,000-byte JPEG document adds 250,000, never its stored size; 30 PDFs at exactly 50,000,000 add up without loss ("About 1,501 MB") | PASS |
| 5 | `report_screen_test.dart`, "S06-25 AC5" (2), read and run through the app: the AC1 year stored with `addAttached` and four photos. With the default reader `pdfsGoInProvider` is true, "package-size" reads "About 23 MB" and the advice holds the 23 MB text. With `NoPdfPages` it reads "About 1 MB" and there is no size advice. Code read: `_review` watches `pdfsGoInProvider` once and passes the same value to `estimatedPdfBytes` and `reportAdvice`, and `PackageSection` (now a `ConsumerWidget`) passes `ref.watch(pdfsGoInProvider)` to the same `estimatedPdfBytes` | PASS |

**The changed expectation.** In the S06-25 commit, the only test lines
removed or changed are these. In `report_review_test.dart`, S06-8 AC6's
two `estimatedPdfBytes(report)` calls now pass `pdfsGoIn` both ways, with
the same number (31 photos and no documents, so 7,900,000 and "About 8
MB"). In `report_screen_test.dart`, S06-8 AC6's widget test has a
1,200,000-byte `Feed store.pdf` on the phone in its setup, unchanged by
this commit, so with PDFs going in it now reads "About 4 MB"
(150,000 + 10 × 250,000 + 1,200,000 = 3,850,000) instead of "About 3 MB".
That change is the one this story makes (AC1, S06-8 AC6's PDF now
counts), and its sections and "10 photos, 1 document" are unchanged.
Nothing else moved.

**The tolerant read.** `readInputs` now reads `documents` with
`selectOnly`, with the seven columns the report uses and `size_bytes` as
`DriftAny`. The filter (no deleted rows, the property's, ordered by id)
and the rule for which documents belong (an entry's in the year; the
property's own except `planSource`) are as before (the diff, read). A
text `size_bytes` used to fail the whole read (`int.parse`) and now reads
as null.

**The developer's two readings, for the analyst:**

1. *`document_repository.dart` and `plan_document_repository.dart` still
   read `size_bytes` typed.* Confirmed by a temporary test, since
   deleted: `getById` throws `FormatException` on `'abc'` and reads 1.5
   as 1. Observation 35.
2. *Missing photos still count, so the estimate errs high.* Confirmed
   (`report.photos.length`, missing ones included), while AC4 leaves out
   an image document not on this phone. Observation 36.

### Observations (round 11; not defects)

33. **S06-24's reading 1: pdfrx's save token could stop PDFium's own
    encoding, and the callback can't** (low; for the analyst). In
    pdfrx_engine 0.10.7, `saveTo`'s callback is called only once PDFium
    has written the whole file to pdfrx's spool, while the token is
    checked in each block PDFium writes (`pdfium_file_write.dart`,
    `writeAndSignal`). A subclass of the plain class
    `PdfDocumentSaveCancellationToken` whose `throwIfCancelled` reads
    `stopped` would end the encoding partway. Either way no file is left,
    because pdfrx deletes its `pdfrx-save-*` folder when the save ends.
    Only how soon "Stop" takes effect on a large PDF differs. No change
    for v0.6.0. A later story could add the token if the owner's phone
    step finds the stop slow. No "(as built)" test.
34. **S06-24's reading 2: a build can take three time limits, not two**
    (low; for the analyst). The render, the insert and, when the insert
    runs out, F7's second render each have 3 minutes. Before them come
    the page counts (30 s for each PDF) and the photo copies. That is
    about 9.5 minutes at worst with one PDF. It fits the story (the limit
    is unchanged), and "Stop" ends every stage promptly. The analyst can
    correct the reading and decide whether a build-wide deadline is
    wanted. No "(as built)" test.
35. **S06-25's reading 1, confirmed: the app's other reads of `documents`
    fail on a text `size_bytes`** (low; for the analyst).
    `DocumentRepository.getById` throws `FormatException` on `'abc'` and
    reads 1.5 as 1. `watchForProperty`, `withoutContentHash`,
    `allIncludingDeleted` and `PlanDocumentRepository.documentsFor` map
    the same typed row. The column has no CHECK, and `PRAGMA
    integrity_check` doesn't check types, so a restored backup (or, later,
    sync) can bring such a value in. A side note: `readStoredSizeBytes`'s
    whole-`double` branch can't be reached through SQLite, because
    INTEGER affinity stores every whole REAL within 64 bits as an INTEGER.
    It is harmless. No "(as built)" test.
36. **S06-25's reading 2: a photo not on this phone still adds 250,000
    bytes, while an image document not on this phone adds nothing**
    (low; for the analyst). The estimate errs high, which is the safe
    side for advice that warns. The analyst can decide whether a missing
    photo should add nothing too (one line, plus S06-8 AC6's wording). No
    "(as built)" test.

### T1 to T3 for the new and changed test files (round 11)

- **T1.** QA's tests are `group('QA …')`s in their units' test files:
  `report_review_test.dart` ("QA S06-25 (round 11): the size before a
  build, its edges", 2 tests) and `report_service_test.dart` ("QA S06-25
  AC3 (round 11): stored sizes as SQLite keeps them", 1 test, inside
  `readInputsTests` to use its fixture). The round is in each name. No
  file was added, so the shards' file counts are unchanged.
- **T2.** QA added no import. No test file imports another, and
  `test/test_imports_allowed.txt` is unchanged. The developers' new
  imports are all `lib/` or `dart:`: `advice.dart`, `document_kind.dart`,
  `attached_pdfs.dart` and `report_advice.dart` in
  `report_review_test.dart`, `pdf_pages.dart` (`NoPdfPages`,
  `pdfPagesProvider`) in `report_screen_test.dart`, and `dart:typed_data`
  in `report_service_test.dart`.
- **T3.** S06-15 AC9 renamed observation 22's test (it lost "(as
  built)"), and S06-24 and S06-25 add no "(as built)" test. **45**
  "(as built)" tests remain: Sprint 5's 45, as listed in its report,
  each kept for the reason given there.

### Sprint 6 (v0.6.0) status after round 11

- S06-1 to S06-14, S06-16 to S06-20, S06-22 and S06-23: as after round 9.
- S06-15: **Done** (round 11: AC9 passes; AC6 is the main session's, at
  the release).
- S06-21: round 10's.
- S06-24: **Done** (round 11).
- S06-25: **Done** (round 11).

**Open defects:** none.

**The owner's phone steps for S06-15 AC9, S06-24 and S06-25** (not
acceptance criteria; after round 8's and round 9's steps):

1. Build a year with an attached PDF that has a title of its own, and
   open the built PDF's properties in a PDF app. The title, creator and
   subject are the app's ("2026 Wildlife Management Annual Report - …",
   "Wildlife Plan Tracker 0.6.0", the subject line), the producer is
   "PDFium", and there is no author.
2. With a large scanned PDF (tens of MB) attached, tap "Stop" while
   "Building the PDF…" puts its pages in, and time how long it takes to
   reach "Stopped. No PDF was saved.". It should take seconds; if it
   takes much longer, note it for observation 33.
3. On the report screen, with two PDFs attached (for example 8 and 14
   MB), "The package" says "About 23 MB" (with 4 photos) and "Before you
   build" warns about 20 MB. After the build, compare the real size the
   list shows.

**For the owner:** nothing to decide. **For the analyst:** observations
33 to 36. **For the main session:** S06-15 AC6, the release APK's size,
at the release. Observations 14, 16, 21, 26 and 28 stand.
