# Sprint 03 QA report

Round 1, on 2026-11-30, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`) and no Android SDK, after `git reset --hard 38b34a2`
("S03-22, S03-23: Add a device identity and one file store with checked
paths") on `sprint-03`, which follows `2aee019` ("Merge sprint-02:
v0.2.0"). S03-21 (the write path) was being built at the same time by
another developer and was not verified.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-22 Device identity, and Android backup limited to the database | 4 | 3 | 0 | 1 (AC4) | Done (D03-2 open, minor, non-blocking) |
| S03-23 One file store with checked paths | 4 | 3 | 1 (AC3: D03-1) | 0 | Failed QA (D03-1 major; D03-2 minor) |

## Results of analyze and test

### Round 1 (S03-22, S03-23)

Run from `app/` after `git reset --hard 38b34a2`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `38b34a2`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's 2 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 1930 passed, 2 skipped | 1964 passed, 4 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | CI run 46478853438's "Test in Central time" passed at `38b34a2` | 1966 passed, 2 skipped, 0 failed (the Central-time guards run here) |

The two skipped tests before QA are the Central-time guards. The two new
skipped tests are the failing tests for D03-1 and D03-2. Run them with:

```
flutter test --run-skipped --plain-name D03-1 test/core/data/stored_files_qa_test.dart
flutter test --run-skipped --plain-name D03-2 test/core/data/device_identity_qa_test.dart
```

QA added 36 tests (34 run, 2 skipped) in two new files. No production code,
Android file or fixture was changed. Throwaway probes ran in a copy of
`app/` in the scratchpad (outside the repository): a `lib/` file that reads
`local_path` three ways, to test the developer's scan (observation 2), and a
start-up run with a failing device id store, timed (D03-2).

- `app/test/core/data/stored_files_qa_test.dart`: 20 tests, 19 run and 1
  skipped for D03-1 (S03-23 AC1–AC4)
- `app/test/core/data/device_identity_qa_test.dart`: 16 tests, 15 run and 1
  skipped for D03-2 (S03-22 AC1, AC2)

### CI

Run 46478853438 (`sprint-03`, `38b34a2`) finished with **success** at
18:15:59 UTC: analyze, test, test in Central time, "Build debug APK"
(`✓ Built build/app/outputs/flutter-apk/app-debug.apk`, so `aapt2` compiled
both rule files and the manifest's attributes resolved) and the check of
the APK's id and label (`com.wildlifeplantracker.app.debug`, "WPT debug").
The artifact `app-debug-apk` is the APK for the device checklists below. A
debug build doesn't run Android lint, so lint's `FullBackupContent` check
first runs in the release build of the next tag (observation 6).

## S03-22 Device identity, and Android backup limited to the database

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S03-22 AC1: a first start creates a UUID v4 device id, in the file and in local_settings as deviceId` (fake store), `… the device id is not the actor id`, `… two installs get different device ids`, `… the provider works the id out once and gives the same id to every reader` (one write), `… the id is kept in device_id in the app's folder, beside the database` and `… an empty or padded file reads as missing or trimmed` (`FileDeviceIdStore` on real files). QA, on a real database file and a real `device_id` file: `QA S03-22 AC1: a first start writes a lowercase UUID v4 to device_id and to local_settings, and makes the actor id too` (one write; the actor id is `local:<uuid>` and doesn't contain the device id). Read: `DeviceIdentity.ensure`/`renew` (`newId()` is `Uuid().v4()`), `FileDeviceIdStore` (`app_flutter/device_id`, `read` returns null on any `FileSystemException`), `deviceIdProvider` (a `FutureProvider`) and `AppStartUp`, which reads it after the first frame. | PASS |
| 2 | The developer's six `S03-22 AC2` tests (match kept with no write; missing file; differing file; no `deviceId` setting; a removed setting or a non-UUID file; `renew`). QA, each on a real database file: `QA S03-22 AC2: two starts in a row keep the id and write nothing; the actor id and its row stay as they were` (three starts, no write, the file's modification time unchanged, the `currentUserId` row's value, `created_at`, `updated_at`, `updated_by` and `deleted_at` unchanged); `… the database restored onto a second phone (no device_id there) gets a new id; the actor id is the same; the first phone keeps its own` (the database file copied to a second folder); `… restored onto a phone that already had its own device_id (an older install) gets an id that is neither`; `… a reinstall (device_id gone with the app, database back from backup)`; seven `… a deviceId setting of <value>, even with the same text in the file, gives a new UUID v4 in both` (empty, blanks, `local:<uuid>`, a UUID one digit short, a UUID with a newline, `../device_id`, `null`; the next start keeps the new id); `… a UUID setting with a file that holds the same id in upper case is treated as different and renewed`; `… the actor id is the same through a first start, a restore, a renew and many starts`; `… a crash between the setting and the file (setting written, file not) gives a new id on the next start`. **But** a real I/O failure in the device id step holds up the start-up sweep: D03-2 (minor). It is outside AC2 (the id itself is right on the next start), so it doesn't fail the story. | PASS |
| 3 | The developer's four `S03-22 AC3` tests in `android_backup_rules_test.dart` (both XML files' includes are exactly the database and its journal in every section; none covers `device_id`, `documents/`, `photos/`, the `.v2.bak`, shared prefs, `files/`, `databases/` or `cache/`; the file name is `databaseName`; the manifest points to both files with `allowBackup="true"`). QA read the three files against Android's documentation: `fullBackupContent` → `<full-backup-content>` for Android 11 and earlier, `dataExtractionRules` → `<data-extraction-rules>` with `<cloud-backup>` and `<device-transfer>` for 12 and later; `domain="root"` is the app's data folder; `path` is relative, with no `..` or wildcard; once a section has an `<include>`, only what is included is backed up; `tools:targetApi="31"` covers the API 31 attribute on `minSdk 24`; the debug and profile manifests don't override `application`. QA read where the database really is: `drift_flutter` 0.3.1 (`lib/src/native.dart`, `databaseFile()`) opens `p.join(await getApplicationDocumentsDirectory(), '$name.sqlite')` when no `DriftNativeOptions` is given, and `providers.dart` calls `driftDatabase(name: databaseName)` with none; `path_provider_android` 2.3.1 (`path_provider_android_real.dart:36`) returns `context.getDir('flutter', MODE_PRIVATE)`, which Android names `app_flutter` under the data folder. So `root` + `app_flutter/wildlife_plan_tracker.sqlite` is the file. Journal: no `journal_mode` pragma in `lib/` (grep), and drift 2.35.4 sets none (its only mention is a doc comment in `native.dart:143`), so SQLite's rollback journal `…sqlite-journal` is right and there is no `-wal`/`-shm`. CI run 46478853438 built the debug APK with these files. | PASS |
| 4 | Needs a phone with a backup transport, a second phone or a reinstall. The parts a test can reach are AC2's restore tests above, on real files. Steps are in "Owner's device checklist for S03-22 AC4". | Needs device |

## S03-23 One file store with checked paths

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S03-23 AC1` tests in `file_store_test.dart` (each kind's path; the 13 plan extensions and the photo lists; non-UUID ids and other extensions throw `ArgumentError`; any UUID version and case; `no method of FileStore takes a path`, which parses the interface; the sweep's listing) and `stored_files_test.dart`'s `isUuid`. QA: `QA S03-23 AC1: FileKey refuses extensions with dots, separators, NULs, padding or upper case, and ids with a trailing newline or padding` (12 extensions and 8 ids; Dart's `$` doesn't match before a trailing newline). Read `FileKey`, `FileStore` and `LocalFileStore`: every path goes through `FileKey.relativePath`. | PASS |
| 2 | The developer's `S03-23 AC2` tests (`stored_paths_test.dart`: an 18-row fixture, `local_path` still written as the built path, and the scan of `lib/`) and the widget test `stored_paths_widget_test.dart`. `git diff 2aee019 38b34a2 -- app/test` changes S02-10's and S02-11's tests only in the harness (`FakeDocumentStore` → `FakeFileStore`, `save(FileKey, …)`, `fileStoreProvider`), except the QA "Notes" row (decision 2 below); the full suite passes. QA compared the paths with the versions' own code, copied from the tags: v0.1.0 (`git show v0.1.0:…`, PDF and DOCX, the picker's name stored as given) and v0.2.0 (`git show d00d48e:…`, `planFileName`, 13 extensions); `LocalDocumentStore.save`'s `documents/<propertyId>/<documentId>.<ext>` is unchanged from its first commit `fa5c97b` to v0.2.0, and the v1→v2 migration doesn't touch `documents`. `QA S03-23 AC2: for every name v0.1.0 or v0.2.0 accepted, Document.fileKey builds the stored local_path, by those versions' own rules` (51 hand-picked names — upper and mixed case, no extension, `Plan.`, `.pdf`, two and more dots, HEIC/HEIF, TIFF/TIF, Windows and Unix folders, padding, NUL, bidi and control characters, Cyrillic, emoji, `İ`, names over 255 characters — and 3,000 random ones; no mismatch), `… every one of S02-10 AC1's 13 extensions, in lower, upper and mixed case, maps to its lowercase path`, `… a row's kind doesn't move its file`, `… an upper-case UUID keeps its case in the path`, `… with no extension in the name, the MIME type decides (TIFF is "tif", JPEG "jpg"), and an unknown type names no file` and `… every mention of localPath or local_path in lib/ is one of the known writes or the column itself` (stricter than the developer's scan, which misses two kinds of read: observation 2). | PASS |
| 3 | The developer's `S03-23 AC3` tests (`file_sweep_test.dart` on real files with set modification times; `stored_files_test.dart`'s `FileSweepRule`; `start_up_test.dart`). QA, on real files: `QA S03-23 AC3: a database as v0.1.0 and v0.2.0 left it, with every file at its stored local_path and a year old: the sweep deletes only the released plan file and the old stray, never a file a row names` (rows built by the copied v0.1.0 and v0.2.0 code, linked by an active version or a draft, a live row no version links, a deleted plan file a live version still links, deleted receipt, letter and other rows; a second sweep deletes nothing), `… the grace period's edges` (23:59:59 and 24 h kept, 24 h + 1 s deleted, a future time kept), `… a plan file released by an edit whose after-commit delete failed is deleted at the next start, and the plan's other files stay` (through `PlanImportService.saveEdit`), `… a file the sweep can't delete is skipped and the others are still swept`, `… a folder the sweep can't list is left alone, and the other folder is still swept`, `… a link to a folder outside, inside documents/, is never followed`, `… a row whose ids aren't UUIDs names no file; a file at its stored path outside documents/ is untouched`, `… the sweep reads the rows before it lists the files, so a copy saved during the sweep is young and kept`, and the guard `… every extension the store saves for a document row's kind is named back by Document.fileKey` (observation 4). **But when `documents/` or `photos/` is itself a link, the sweep lists and deletes through it: pointed back at the app folder, it deleted the database and the device id file. D03-1 (major).** The failing test is `QA S03-23 AC3 D03-1: …`, skipped with the ID. Also D03-2 (the sweep waits on a retried device id). | FAIL (D03-1) |
| 4 | The developer's `S03-23 AC4` tests (`stored_paths_test.dart`: opening, deleting and releasing rows whose `local_path` is `../shared_prefs/x.xml`, `wildlife_plan_tracker.sqlite` or an absolute path, with sentinel files that must stay; non-UUID ids) and `stored_paths_widget_test.dart` (the wizard). QA: `QA S03-23 AC4: path tricks in a stored name's extension never reach the path` (9 names such as `Plan.pdf/../../shared_prefs/x`, `Plan.pdf\0.xml`, `Plan./etc/passwd`), `… a row whose property id isn't a UUID names no file, even with a valid row id` and `… opening a v0.2.0 row whose local_path was rewritten to a trick opens its own built path, which exists`. | PASS |

### The two decisions in the handoff (for the analyst)

1. **S02-5 AC11 says `releaseIfUnlinked` "returns its local path".** QA
   agrees with the developer: S03-23 AC2 ("never read") and D12 ("never read
   from a row") are later and are an accepted decision, so they win.
   `release(documentId)` returning the row is the smallest change that
   keeps AC11's meaning (the caller can delete the copy after the commit).
   Suggested wording for the analyst, as a dated note under S02-5 AC11
   rather than a rewrite: "Since S03-23 (D12) this is
   `release(documentId)`, which returns the released row; the caller
   deletes the copy at the path the file store builds from the row's ids."
   The test-only extension `releaseIfUnlinked` in `data_test_helpers.dart`
   keeps S02-5's assertions as they were, but those assertions now check
   `local_path`, which the app no longer uses. Retire the shim when the
   analyst rewords AC11, and assert on the row (or its `fileKey`) instead.
2. **The "Notes" row now reads "This file is no longer on this phone."**
   QA accepts it. No release could write that row: v0.1.0 refused anything
   but PDF and DOCX (`attachDocument` throws `UnsupportedPlanDocument`
   before any row exists), and v0.2.0's `_checkTypes` refuses every file
   whose name has none of the 13 extensions and always stores the type's
   own MIME type. The `Plan` (no extension, `application/pdf`) row is just
   as impossible, but it still opens as before. For a row the app can't
   build a path for, there is no file the app can reach, so "no longer on
   this phone" is true from the phone's side, and it is the same message a
   restore (S03-22 AC4) shows. The cost is wording only: S02-10 AC7's
   "this file" case (`noAppToOpenMessage(null)`) can no longer be reached
   from opening a file (observation 5). The analyst may want a note on
   S02-10 AC7 saying that a file of unknown type reads as missing since
   S03-23. When S03-26 (restore) and sync bring rows from outside, an
   unknown type will show the same message, which is reasonable.

## Defects

### D03-1 When `documents/` or `photos/` is a link, the start-up sweep deletes files through it, including the database

- Story: S03-23 (AC3). Severity: **major** (blocking). The sweep's
  contract (the `FileStore.sweep` doc, the handoff's "links are neither
  followed nor deleted") and AC3's "nothing else is [deleted]" don't hold
  for the top folder.
- Failing test: `QA S03-23 AC3 D03-1: when documents/ or photos/ is itself
  a link (to a folder outside, or back to the app folder), the sweep
  deletes nothing through it` in
  `app/test/core/data/stored_files_qa_test.dart`, skipped with the ID. Run
  `flutter test --run-skipped --plain-name D03-1 test/core/data/stored_files_qa_test.dart`.
  It fails with
  `Actual: ['outside.pdf (outside the app folder)', 'the database', 'the device id file']`,
  `deleted: [documents/outside.pdf, photos/device_id, photos/wildlife_plan_tracker.sqlite]`.
- Steps: in the app folder, make `documents` a link to another folder that
  holds a file older than a day, and `photos` a link to the app folder
  itself; run the sweep.
- Expected: nothing outside the real `documents/` and `photos/` folders is
  listed or deleted.
- Actual: `LocalFileStore.sweep` checks `Directory(…).exists()` (which
  follows links) and calls `list(recursive: true, followLinks: false)` on
  the folder. `followLinks: false` applies only to entries found inside;
  the folder it is given is opened through the link. Every file reached
  that way is unnamed, so each one older than a day is deleted.
- Why it matters now: today nothing in the app makes links, so no phone
  should hit this. But it is the one code path that deletes files in bulk,
  S03-26 will unpack backup zips into this folder (the `archive` package can
  write link entries), and the result is the loss of the database. The fix
  is small and belongs with the sweep: skip a top folder whose
  `FileSystemEntity.type(path, followLinks: false)` isn't a directory, and,
  as a second guard, skip any file whose resolved path isn't inside the
  resolved store folder. Then un-skip the test.
- **Fixed (developer, 2026-11-30):** `LocalFileStore.sweep`
  (`app/lib/core/data/file_store.dart`) resolves the app folder first (on
  Android it sits behind `/data/user/0`), then lists `documents/` or
  `photos/` only when `FileSystemEntity.type(…, followLinks: false)` is a
  directory; a link, a file or anything else is skipped whole, with nothing
  logged. As a second guard, just before each delete the file's resolved
  path must equal the listed path and lie inside that real folder, so a
  folder swapped for a link after the listing deletes nothing through it.
  QA's test is un-skipped and passes. New tests in
  `app/test/core/data/file_store_test.dart`, group `D03-1`: a `photos/`
  link to a folder outside is skipped whole (fails before the fix); a
  folder swapped for a link between listing and delete (fails before the
  fix); an app folder reached through a link is still swept (a guard for
  the resolve, passes before and after).

### D03-2 An I/O error in the device id step holds up the start-up sweep (and any reader of `deviceIdProvider`) for minutes

- Story: S03-22 (start-up, shared with S03-23 AC3). Severity: **minor**
  (non-blocking: no criterion fails, and the sweep runs at a later start).
- Failing test: `QA S03-22 S03-23 D03-2: when the device id file can't be
  written (an I/O error such as a full phone), start-up still sweeps the
  files within seconds` in `app/test/core/data/device_identity_qa_test.dart`,
  skipped with the ID. It fails with `TimeoutException after 0:00:05`.
- Steps: make the device id store throw a `FileSystemException` (what
  `FileDeviceIdStore.write` throws on a full or read-only disk) and run
  `runStartUpTasks`.
- Expected (the handoff and `start_up.dart`: "a failure in either is
  caught: it is tried again on the next start"): the device id step fails,
  and the sweep runs at once.
- Actual: Riverpod 3.5's default retry re-runs a `FutureProvider` whose
  error is an `Exception`, with back-off, and `deviceIdProvider.future`
  stays pending meanwhile. In a probe, `runStartUpTasks` hadn't finished
  after 100 seconds, and the sweep hadn't run. Each retry also runs
  `renew()` again, writing a new `deviceId` to `local_settings`. The
  developer's test `a failure in the device id step doesn't stop the sweep`
  passes because it throws a `StateError`, an `Error`, which Riverpod
  doesn't retry. Once S03-7 awaits `deviceIdProvider` to write
  `changes.device_id`, those writes would wait too.
- Suggested fix: give `deviceIdProvider` `retry: (_, _) => null` (or run
  the two start-up steps independently), and test with a
  `FileSystemException`.
- **Fixed (developer, 2026-11-30):** checked in riverpod 3.5.0's source:
  `FutureProvider` takes `retry`, a `Duration? Function(int retryCount,
  Object error)`, and returning null stops the retry
  (`ProviderElement` falls back to `ProviderContainer.defaultRetry` only
  when the provider and container give none). `deviceIdProvider`
  (`app/lib/core/data/providers.dart`) now has `retry: (_, _) => null`, so
  an error ends `.future` at once and `renew()` runs once per start. As a
  second guard, `runStartUpTasks` (`app/lib/start_up.dart`) waits at most
  `deviceIdWait` (10 seconds) for the id, then sweeps anyway; the wait is
  a parameter (`deviceIdTimeout`) for tests. QA's test is un-skipped and
  passes. New tests in `app/test/start_up_test.dart`:
  `S03-22 D03-2: a FileSystemException … is not retried (no second renew)`
  (fails before the `retry` line, with the timeout in place), and
  `S03-23 AC3 D03-2: a device id that never comes doesn't hold up the sweep
  past the wait` (fails before the timeout).

## Observations (not defects)

1. **S03-22, an older backup restored over an installed app.** The id is
   renewed when the device id file is missing or differs. If Android
   restores an older backup of the same phone without clearing the app's
   files first (`bmgr restore` on an installed app), the old database's
   `deviceId` may still equal the file, and the id is kept, so that
   phone's change stream would go back in time. F2 asks for a new id after
   "an older backup". The owner's checklist has a step to see what Android
   does. S03-26's own restore calls `renew()` explicitly, which covers the
   app's backup. S03-7 might also keep the highest change number in the
   file, to catch this case.
2. **S03-23, the developer's scan of `lib/` for `local_path` reads** looks
   for `.localPath` and `local_path`. In a scratch copy of `app/` with a
   probe file in `lib/`, it caught `d.localPath` and
   `toColumns(false)['local_path']`, but missed an object pattern
   (`final Document(:localPath) = d;`) and a JSON key
   (`d.toJson()['localPath']`). QA's stricter scan allows each mention of
   `localPath`/`local_path` only on the four known lines (the column, the
   repository's parameter and write, `PlanImportService`'s write). Today
   there is no read; the stricter test guards S03-21 and later stories.
3. **S03-23, photos and the sweep.** The sweep names only `documents` rows.
   Today nothing writes under `photos/`, so that is safe, but any file there
   older than a day is deleted. S03-15 must add photo rows (and S03-15
   AC10's 30-day rule) to `FileSweep` before it stores a single photo, and
   should test that a photo an hour, a day and a month old stays.
4. **S03-23, the extension a row is named by.** `Document.fileKey` takes
   its extension from the plan-file type table (`storedDocumentExtension`),
   whatever the row's kind. If S03-18 gives `FileKind.document` its own
   list (as the handoff suggests) without extending that function, a
   receipt saved as, say, `.xlsx` would be unnamed, and the sweep would
   delete it a day later. QA's guard test (`every extension the store saves
   for a document row's kind is named back by Document.fileKey`) fails in
   that case.
5. **S03-23, dead code.** `PlanEditResult.releasedPaths` is used only by
   tests (`plan_edit_test.dart`); nothing in `lib/` reads it. And
   `noAppToOpenMessage(null)` can't be reached from opening a file any
   more (decision 2).
6. **S03-22, lint.** A debug build doesn't run lint, and CI builds a
   release APK only for tags. Lint's `FullBackupContent` and
   `DataExtractionRules` checks will first run when the v0.3.0 tag is
   pushed. Building the release APK (unsigned) or running
   `./gradlew :app:lintVitalRelease` on branch pushes would find a problem
   before the tag.
7. **S03-22, the developer's device checklist uses the release id.** The
   debug APK is `com.wildlifeplantracker.app.debug` (CI's check), so
   `run-as` and `bmgr` need that id; the release id isn't installed by a
   debug APK. The checklist below uses the debug id.
8. **S03-23, the sweep and the clock.** The sweep compares a file's
   modification time with the phone's clock. A clock set far ahead makes
   every unnamed file "old", but only unnamed files are at risk, and a file
   from the future is kept. No change needed.

## Owner's device checklist for S03-22 AC4

Use the debug APK from CI run 46478853438 (artifact `app-debug-apk`, commit
`38b34a2`). Its id is `com.wildlifeplantracker.app.debug`. Record pass or
fail for each step.

| Record | Value |
| --- | --- |
| Phone model and Android version | |
| Second phone model and Android version (step 6) | |
| Backup transport used (`bmgr list transports`) | |
| Commit the APK was built from | `38b34a2` |
| Date | |

1. Install the APK. Add a property, import a plan with a PDF and a photo of
   a page, and log two entries.
2. Run `adb shell run-as com.wildlifeplantracker.app.debug ls -la app_flutter`.
   Expect `wildlife_plan_tracker.sqlite`, `device_id` and `documents/`, and
   no `-wal` or `-shm` file. Record the id from
   `adb shell run-as com.wildlifeplantracker.app.debug cat app_flutter/device_id`.
3. Force-stop and open the app twice. The id in `device_id` is the same
   each time.
4. `adb shell bmgr enable true`, `adb shell bmgr list transports`, then
   `adb shell bmgr transport <transport>` and
   `adb shell bmgr backupnow com.wildlifeplantracker.app.debug`. Expect
   success. `adb shell dumpsys backup` shows the package's last backup size:
   record it (expect well under 1 MB). Attach a file over 25 MB to the plan
   (edit the plan), back up again, and expect success and about the same
   size.
5. Reinstall: `adb uninstall com.wildlifeplantracker.app.debug`, install
   the APK again with the same transport, and let Android restore (or run
   `adb shell bmgr restore <token> com.wildlifeplantracker.app.debug`). Open
   the app. Expect:
   - the property, the plan and both entries, and entries reading "You";
   - `app_flutter/device_id` holds an id different from step 2's;
   - `app_flutter/documents/` missing or empty;
   - opening the plan's PDF shows "This file is no longer on this phone."
6. If a second phone is at hand: set it up from the Google backup of the
   first (cloud), or use phone-to-phone transfer on Android 12+. Expect the
   same as step 5, and a device id different from the first phone's.
7. Restart the app after step 5. The id stays the same as step 5's.
8. Observation 1: with the app installed (no uninstall), restore the backup
   from step 4 with `bmgr restore <token> com.wildlifeplantracker.app.debug`.
   Record whether `app_flutter/device_id` still exists afterwards and
   whether the id changed.

## Owner's device checklist for S03-23 (files from v0.2.0 survive the upgrade)

Not a criterion that needs a phone (AC2 and AC3 are proven on real files in
the tests), but it is the owner's data, so it is worth one run when D03-1
is fixed. Use the v0.2.0 debug APK (CI run 46470217664 on `main`,
`2aee019`, artifact `app-debug-apk`), then this sprint's debug APK, which
upgrades it in place (both are `com.wildlifeplantracker.app.debug`).

1. Install the v0.2.0 debug APK. Import a plan with `Plan.PDF`, a
   `.docx`, a HEIC or JPEG page photo and a `.TIFF` scan if you have one.
   Run `adb shell run-as com.wildlifeplantracker.app.debug ls -laR app_flutter/documents`
   and note the files.
2. Make a stray: `adb shell run-as com.wildlifeplantracker.app.debug sh -c 'echo x > app_flutter/documents/stray.pdf; touch -t 202501010000 app_flutter/documents/stray.pdf'`.
   Age the real copies the same way: `touch -t 202501010000` each file
   listed in step 1.
3. Install this sprint's debug APK over it (`adb install -r`). Open the
   app, wait a few seconds, force-stop, and list the folder again. Expect
   every file from step 1 still there and `stray.pdf` gone.
4. Open each attached file from the Plan screen. Each opens in its app.

## Sprint 3 status after round 1

| Story | Status | Open defects |
| --- | --- | --- |
| S03-22 | Done | D03-2 (minor, non-blocking) |
| S03-23 | Failed QA | D03-1 (major), D03-2 (minor) |
