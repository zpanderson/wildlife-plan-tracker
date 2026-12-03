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
- **Verified fixed (QA, round 2b, 2026-11-30, at `83b1925`).** QA's 36
  tests in `app/test/core/data/file_sweep_links_qa_test.dart` pass, and 18
  of them fail on the sweep before the fix. See "Round 2b" below. One
  residual race remains, which isn't a defect (observation 9).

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
- **Verified fixed (QA, round 2b, 2026-11-30, at `83b1925`).** QA read
  the riverpod 3.5.0 source and confirmed the developer's reading. QA's 7
  tests in `app/test/start_up_qa_test.dart` pass. Without the `retry`
  line, 2 of them fail, and without the timeout, 2 others fail. See
  "Round 2b" below.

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

## Round 2b: S03-23 re-check (D03-1, D03-2)

On 2026-11-30, in its own git worktree, with Flutter 3.50.1 and no Android
SDK. QA ran `git reset --hard 83b1925` ("Merge the D03-1 and D03-2 fixes
for Sprint 3"), then `flutter pub get` and `dart run build_runner build
--delete-conflicting-outputs`. That commit holds the fixes (`b470874`) and
the S03-21 merge (`e64a878`, the single write path). Another QA agent
verified S03-21's own criteria, so this round doesn't cover them.

**Result: S03-23 is Done.** D03-1 and D03-2 are fixed, and there is no
new defect. One residual race is recorded as observation 9, for S03-26.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-23 One file store with checked paths | 4 | 4 | 0 | 0 | Done |

### Results of analyze and test (round 2b)

| Check | Before QA (at `83b1925`) | After QA (with QA's 43 new tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | QA's 2 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2026 passed, 2 skipped | 2069 passed, 2 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run | 2071 passed, 0 skipped, 0 failed |

The two skipped tests are the Central-time guards, which run in the
Chicago run. QA's new tests are:

- `app/test/core/data/file_sweep_links_qa_test.dart`: 36 tests (D03-1, and
  release followed by the sweep);
- `app/test/start_up_qa_test.dart`: 7 tests (D03-2).

No production code, Android file or fixture was changed. Probes ran in a
copy of `app/` in the scratchpad, outside the repository. They swapped in
the sweep from before the fix and three cut-down versions of the fix
(below), and ran a 20-second race (observation 9).

### D03-1: trying to break the sweep

QA read the fix in `LocalFileStore.sweep`. It resolves the app folder
first. It lists `documents/` or `photos/` only when
`FileSystemEntity.type(folder, followLinks: false)` is a directory. Just
before each delete, it requires the file's resolved path to equal the
listed path and to lie inside that folder.

Every test runs the real `LocalFileStore` and the real `FileSweep` over a
database with a kept receipt row. All the files are a year old, so the
sweep would delete anything it reached. The sentinels must stay as they
are, each still a regular file with the same contents:

- in the app folder: the database, its `-journal`, `device_id`,
  `shared_prefs/…xml` and the kept receipt's copy;
- outside it: a file in the app folder's parent, and three files elsewhere
  (one named `wildlife_plan_tracker.sqlite`).

Each test checks all of them.

| Attack | Tests (`QA S03-23 AC3 D03-1: …`) | Result |
| --- | --- | --- |
| `documents/` or `photos/` as a link to the app folder (absolute, and `.`), its parent (absolute, and `..`), a folder elsewhere, a dangling target, or a link to a link to the app folder | 14 tests, `<name>/ as a link to <target>: nothing under it is offered or deleted, the other folder is still swept, …`. Nothing under the link is offered. The link stays. The real other folder's stray is deleted, and nothing else is. | PASS |
| `photos/` as a link to the real `documents/`; both folders as links back to the app folder | `… documents/ is swept once, through its own name only` (no path offered twice); `… the sweep deletes nothing at all` | PASS |
| A folder replaced by a file | `documents and photos as plain files, a year old: both are left as they are`; `photos as a named pipe is skipped (never opened)` (`mkfifo`; listing it would hang); `a listed folder replaced by a plain file after the listing: … the error is caught, and the next file is still swept` | PASS |
| A file inside that is a link to the database | `files inside documents/ and photos/ that are links to the database, its journal and device_id (absolute and relative) are never offered or deleted`, with a link to the kept copy too; `folders inside that are links to the app folder, its parent or elsewhere are never entered` | PASS |
| A hard link to the database inside `documents/` | `… is only a second name`. The sweep deletes that name, an unnamed old regular file, and the database keeps its own name and contents. | PASS |
| A link made between the listing and the delete, beyond the developer's case (a property folder moved and linked to a folder outside) | Made in the sweep's predicate, which runs after the listing and before the check: `photos/` swapped for a link to the app folder, with a listed `photos/wildlife_plan_tracker.sqlite` and `photos/device_id`; a property folder swapped for a relative `..` link, with a listed `device_id`; a property folder swapped for a link to the kept receipt's folder, with a listed file of the same name (resolved inside `documents/` but not the listed path, so only the `p.equals` half of the guard stops it); a listed file replaced by a link to the database | PASS |
| The app folder reached through a link, as on Android's `/data/user/0`, which must still sweep | 6 tests: an absolute link, a relative link, two links in a row, a link to the parent followed by `app`, a path with `..` in it, and `.` with a trailing separator. In each, the old strays in `documents/` and `photos/<id>/display/` are deleted and reported by their paths under the app folder, so `FileSweepRule` matches them. Also `an app folder that doesn't exist sweeps nothing and doesn't throw`. | PASS |
| Names with `..` | `files and folders named "..x", "...", "a..b" or with backslashes and newlines are offered by their real path and deleted where they are`: `..pdf`, `...`, `a..b.pdf`, `..x/a.pdf`, `.../wildlife_plan_tracker.sqlite`, `..\..\wildlife_plan_tracker.sqlite`, `..device_id` and a newline. Only those 8 are deleted. | PASS |

The tests do fail when the guards are missing:

- On the sweep from before the fix (`38b34a2`), 18 of the 36 fail:
  - the 12 tests with a top folder linked to a real folder (the 2
    dangling-link tests pass, because the old `exists()` check skipped a
    dangling link too);
  - the other 2 top-folder tests;
  - the 4 link swap tests.

  The old code deleted sentinels through the links.
- Dropping only the `p.equals` half of the second guard fails one test,
  the swap to another property's folder.
- Dropping the whole second guard fails the four link swap tests.

The developer's three `D03-1` tests in `file_store_test.dart`, and QA's
round-1 test (now un-skipped), pass.

### D03-2: retries and the wait

**Riverpod 3.5.0 source** (pub cache, `riverpod-3.5.0/lib/src/core/`):

- `element.dart:813–844`, `triggerRetry`: the retry used is
  `origin.retry ?? container.retry ?? ProviderContainer.defaultRetry`,
  so the provider's own `retry` wins. When it returns null, no timer is
  set and the state is `AsyncError(…, retrying: false)`, which completes
  `.future` with the error.
- Async errors from the provider's future take the same path
  (`element.dart:324`, `modifiers/future.dart:181`).
- `provider_container.dart:1057`, `defaultRetry`, retries anything but an
  `Error` or `ProviderException` up to 10 times, from 200 ms up to 6.4 s.
  So a `FileSystemException` would have been retried.
- `deviceIdProvider` in `providers.dart` has `retry: (_, _) => null`, and
  `main.dart`'s `ProviderScope` sets no retry of its own.

**Tests** (`app/test/start_up_qa_test.dart`):

| Check | Test (`QA … D03-2: …`) | Result |
| --- | --- | --- |
| Without the fix, the default would retry | `Riverpod's default would retry a FileSystemException, so the provider's own retry is what stops it` (`defaultRetry(0, e)` and `defaultRetry(9, e)` are not null) | PASS |
| No retry, even when the container asks for one | `even under a container that retries everything every millisecond, a FileSystemException fails deviceIdProvider once, with no retry pending, and renews the id once`. After 300 ms: `hasError`, not `retrying`, not loading; one write attempt; the `deviceId` setting unchanged. | PASS |
| A read error too | `a read error (the file can't be opened) is not retried either, and the sweep runs at once` (under 2 s, stray deleted) | PASS |
| The sweep runs after at most 10 seconds | `with the default wait, a device id that never comes holds the sweep for exactly 10 seconds: not at 9.999 s, done at 10 s` (`runStartUpTasks` with no override of the wait, in fake time); `deviceIdWait` is 10 s | PASS |
| An id that comes sooner is waited for, no longer | `a device id that comes after 3 seconds is waited for, and the sweep runs then, not at 10 seconds` (not at 2.999 s, done at 3 s) | PASS |
| A late failure is harmless | `a device id that fails after the wait has passed raises no uncaught error, and the sweep ran at 10 seconds` (fails at 12 s; one sweep; no exception) | PASS |
| A normal start isn't slowed | `a normal start isn't slowed: the id is made and the sweep done well within a second, with the default wait` (real provider and the fake store: one write, stray deleted, under 1 s). `AppStartUp` still runs the tasks unawaited after the first frame, so the first frame never waits (the developer's widget test). | PASS |

The tests do fail without each half of the fix:

- Without the `retry` line, the container test and the read-error test
  fail; the read-error run takes 10 s, the timeout's length.
- Without `.timeout`, the 10-second test and the late-failure test fail.

The developer's two D03-2 tests, and QA's round-1 test (now un-skipped),
pass.

### S03-23's criteria on the merged tree (`83b1925`)

After round 1, the S03-21 merge changed these S03-23 files: the
repositories and `providers.dart`. `file_store.dart` and `start_up.dart`
changed only in the fix. `git diff 38b34a2 83b1925` shows no change to
`plan_import_service.dart`, `mappers.dart`, `document_files.dart`,
`file_sweep.dart` or `stored_files.dart`.

The S03-23 test files pass together: 185 tests in 11 files (the
developer's `file_store_test`, `stored_files_test`, `file_sweep_test`,
`stored_paths_test`, `stored_paths_widget_test`, `start_up_test` and
`plan_edit_test`; QA's round-1 `stored_files_qa_test` and
`device_identity_qa_test`; and this round's two files). The full suite
passes too.

| AC | Evidence on the merged tree | Result |
| --- | --- | --- |
| 1 | Round 1's evidence still holds: the developer's `S03-23 AC1` tests, including `no method of FileStore takes a path`, and QA's `FileKey` refusals all pass. `FileStore`'s interface is unchanged by the fix; only `sweep`'s body and doc comment changed. | PASS |
| 2 | Round 1's tests pass: the 18-row fixture, and the v0.1.0/v0.2.0 comparison over 51 chosen and 3,000 random names. QA's stricter `local_path` scan passes. Its allow-list was extended at the S03-21 merge with two lines. QA checked both: `document_repository.dart:36` (`localPath: Value(localPath)`, the write through `RowWriter`) and `table_registry.dart:260` (`'local_path': ColumnRole.derived`, naming the column). Neither is a read. A grep of `lib/` finds no other mention outside comments and generated code. | PASS |
| 3 | Round 1's tests pass, D03-1 is fixed (above), and the sweep no longer waits on a retried device id (D03-2). **Release through the write path:** `PlanDocumentRepository.release` now soft-deletes through `writer.softDelete`, which writes `deleted_at` (and the stamp) only when the row isn't deleted. QA's `release() (now through RowWriter) stamps the row deleted and returns it as it was; the sweep then deletes its copy, even a new one, and keeps the linked plan file and the deleted receipt` checks four things: still linked → null; unlinked → the row as it was (`deletedAt` null), stored with `deletedAt` = `updatedAt` and `updatedBy` set; a second release → null; the sweep deletes only the released copy, which is brand new. `a plan file unlinked from an edit draft but still linked by the active version is not released, and the sweep keeps it`. Round 1's `a plan file released by an edit whose after-commit delete failed is deleted at the next start` goes through `PlanImportService.saveEdit` → `PlanRepository` → `release`, and passes. So release-and-sweep behaves as round 1 found. | PASS |
| 4 | Round 1's tests pass, including the developer's sentinel files for `../shared_prefs/x.xml`, `wildlife_plan_tracker.sqlite` and an absolute path, and QA's extension tricks. The fix touches only `sweep`, not `open`, `delete` or `release`'s paths. | PASS |

### Diff review (`b470874`)

- No secrets, and nothing that needs the network.
- No dead code. `deviceIdTimeout` is used by the developer's test, and
  `deviceIdWait` is its default.
- The doc comments on `FileStore.sweep`, `deviceIdProvider` and
  `runStartUpTasks` match the behaviour.
- **One point for the owner's device run.** If `resolveSymbolicLinks()`
  on the app folder ever failed on a phone, the sweep would silently do
  nothing. That is safe, but strays would pile up. QA expects it to work,
  since the app already opens files through `/data/user/0`. Step 3 of
  "Owner's device checklist for S03-23" (`stray.pdf` gone after the
  upgrade) confirms that the sweep really runs on Android.

### Observations (round 2b)

9. **S03-23 and S03-26: a race remains between the check and the
   delete.**
   - **What remains.** The second guard (resolve, compare, then
     `delete()`) narrows the window but can't close it. Dart has no
     `unlinkat` on a directory handle, so a path is looked up again at
     the delete.
   - **QA's probe.** A second isolate swapped `photos/` between a real
     folder and a link to the app folder as fast as it could, while the
     sweep ran over a stray named `photos/wildlife_plan_tracker.sqlite`.
     In 20 seconds, 18 of 2,964 sweeps deleted the database.
   - **Why it isn't a defect.** It needs another writer, inside the
     app's private folder, changing a folder into a link at the moment
     of the sweep. Nothing in the app makes links. Anything with that
     access could delete the database directly. The realistic case
     (D03-1: a link already in place, for example from an unpacked zip)
     is fixed.
   - **What S03-26 (restore) must do.** It must refuse link entries
     (and absolute or `..` paths) when it unpacks a zip. It must not
     unpack into the store while the start-up sweep runs. S03-26's
     acceptance criteria should say so.

### Sprint 3 status after round 2b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-22 | Done (round 1) | none (D03-2 fixed) |
| S03-23 | Done | none (D03-1 and D03-2 fixed) |

## Round 2a: S03-21

Round 2a, on 2026-11-30, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 83b1925` ("Merge the D03-1 and
D03-2 fixes for Sprint 3"). That commit holds S03-21 (`114141c`, merged in
`e64a878`) on top of S03-22, S03-23 and the D03-1/D03-2 fixes. Another QA
agent re-checked S03-23 at the same time; this round doesn't verify it.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-21 One write path for shared tables, and the table registry | 7 | 6 | 1 (AC2: D03-10) | 0 | Failed QA (D03-10, minor) |

### Results of analyze and test (round 2a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `83b1925`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's 2 new test files, this report and the sprint file |
| `flutter analyze` | not run separately | No issues found! |
| `flutter test` (UTC) | 2026 passed, 2 skipped | 2041 passed, 3 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run separately | 2043 passed, 1 skipped, 0 failed (the Central-time guards run here) |

The two tests skipped before QA are the Central-time guards. The new
skipped test is D03-10's failing test. Run it with:

```
flutter test --run-skipped --plain-name D03-10 test/core/data/write/write_path_scan_qa_test.dart
```

QA added 16 tests (15 run, 1 skipped) in two new files. No production code
was changed. Throwaway probes ran in a copy of `app/` in the scratchpad
(outside the repository), each regenerated with `build_runner`:
- a repository in `lib/` with three writes that bypass `RowWriter` (D03-10);
- a new column in `reminders` (AC1, AC7);
- `reminders.title` renamed to `heading` (AC1, AC7).

- `app/test/core/data/write/row_writer_qa_test.dart`: 14 tests (AC2 to
  AC6).
- `app/test/core/data/write/write_path_scan_qa_test.dart`: 2 tests, 1 run
  and 1 skipped for D03-10 (AC2).

### S03-21 One write path for shared tables, and the table registry

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's ten `S03-21 AC1` tests in `table_registry_test.dart`: the registry against `db.allTables`, both ways; a registry without `reminders` or `log_entries.notes` fails; only `local_settings` is local and only `changes` is append-only; each table's property path (D14); the derived columns are exactly the notes' list; `id`, `created_*` and `property_id` are set once everywhere, and nothing else is except in `changes`; history is on for `log_entries` only; the column groups; observation 64's `RowRule`; unknown names are refused. **Scratch-copy probes:** a new nullable column `qa_note` on `reminders`, regenerated with `build_runner`, failed `… lists every table and column of the Drift schema` with `column reminders.qa_note is missing from the registry`. Renaming `reminders.title` to `heading` failed it too. QA compared the groups with F5's list item by item: `log_entries` start and end date; `properties` report due month and day, county with FIPS and the four district columns, ecoregion name and key, total and wildlife acres; `plan_versions` preparer and `prepared_by_owner`, start and end year; `planned_practices` frequency kind and count, window months, target amount and unit; `reminders` rule kind, weekdays and day of month. They are identical, and no column is in two groups. QA read `table_registry.dart` against the ten tables in `tables/`. | PASS |
| 2 | The developer's `S03-21 AC2` tests in `row_writer_test.dart`: insert stamps with `stampTime` and reports every shared column; update reports only the shared columns that changed, before and after; the property is found by its own column or through `plan_versions`; a write with no shared change writes nothing; a failing sink rolls back an insert, an update and a soft delete; `softDelete`; the writer refuses `created_*`, `updated_*` and `deleted_at` on insert, `updated_*` on update, `local_settings` and `changes`; every repository's writes reach the sink (16 changes, each with the property id). Also `write_path_scan_test.dart`. QA: `QA S03-21 AC2: discardDraft, deletePracticesUnder, unlinkAll and undoDone each give their rows one deleted_at, with a clock that moves between reads` (D3, with a clock that moves 7 ms per read); `… a sink that fails on the third change of discardDraft leaves the draft and all its practices as they were`; `… a sink that fails during an entry update leaves the entry and its history unwritten`; `QA S03-21 AC2: the scan catches direct drift writes, table extensions, raw SQL in upper case and batches` (13 more forms). QA grepped `lib/` for `into(`, `update(`, `delete(`, `customStatement`, `customUpdate`, `customInsert`, `batch(` and `.write(`. Every write in the seven repositories and `PlanImportService` goes through `writer`. The only other writers are `ChangeRecorder` (on `changes`), `LocalSettingsRepository` (on `local_settings`) and the migration's `customStatement`s. **But the scan doesn't catch every bypass. SQL in lower case, drift's receiverless `into(…)`/`update(…)`, and a database reached through an expression all pass it. In the scratch copy, two writes in a repository updated the row with no stamp and no report, and the scan still passed: `db.customSelect('update practice_completions set year = 2030 … returning id')` and `db.executor.runUpdate('update practice_completions …')`. D03-10 (minor).** | FAIL (D03-10) |
| 3 | The developer's `S03-21 AC3` tests: no `changes` rows for writes to other tables or for creating an entry; an entry update records the changed shared field and never `plan_version_id`; a derived-only update records nothing. S02-5's and QA's history tests (`entry_history_test.dart`, `entry_history_qa_test.dart`, `entry_restore*_test.dart`) all pass. QA: `QA S03-21 AC3: LogEntryRepository.update with every editable field changed (valid values) records one changes row per field with its column name and JSON value, and none for plan_version_id`. It goes through the repository, which the S02-5 QA test of the same name no longer does (see "AC3 and AC4" below). Also `… a delete and its Undo record deleted_at as an ISO-8601 UTC string with milliseconds, then SQL NULL`. QA read `ChangeRecorder.rowChanged`: it records history tables only, never an insert, and one row per field of `RowChange.after`, which never holds derived, local or set-once columns. S02-23's Undo (`restore`) writes `deleted_at` and the derived `plan_version_id` in one update, and only `deleted_at` is recorded (`entry_restore_test.dart`, `S02-23 AC3`). | PASS |
| 4 | The developer's `fields_validate_test.dart` covers every blocking row of S02-7's table for the entry form, the property form and the practice editor, at the boundaries, with the field's name and the form's message. It also covers: the repositories refuse before writing; a future date and a negative amount passed straight to `LogEntryRepository.add` are refused; today is the clock's local date; `ReminderFields.validate`; `checkPlanYears` in both plan writers. QA checked each `validate()` against S02-7's table row by row: the entry form's 14 "Blocks" rows, the property form's 12 and the practice editor's 8. `PracticeFields.validate()` checks the description (2 rows), the target amount (2) and the location. "Times a year" is checked by the `Frequency.times` constructor (2 to 99), and the window months by `TimingWindow`'s. Unit can't be null (its type is non-nullable). "Choose at least one year" can't arise, since an empty list means every year. None of the checks is an "Advises" row. QA, through the repositories: `QA S03-21 AC4: a plan with no activities is saved by activateDraft`; `… a plan with a ticked activity that has no practice, and fewer than 4 activities, is saved`; `… a planned entry dated in a year outside the plan's years, and before any plan, is saved`; `… a practice limited to years outside the plan's, and a target over the property's total acres, is saved` (added, updated, then the draft saved); `… boundary values the forms accept are accepted: an entry dated today, a cost of 0, unplanned work with no amount and no unit`. The developer's test covers an entry amount over the total acres and the minimum-acreage note. Plan version fields have no `…Fields` class, so `updateDraft` checks none of the property step's rules (the developer's gap; observation 22). | PASS |
| 5 | The developer's `S03-21 AC5` tests: every column of a row written back, in all 8 shared tables that RowWriter writes, gives no stamp and no report; the property, draft, practice and reminder updates with unchanged fields keep `updated_*`; an in-place plan save that changes nothing keeps the version's and practices' `updated_*` (observation 64). S02-5 AC7's entry test (`entry_history_test.dart`) passes through the repository. QA: `QA S03-21 AC5: marking done twice, moving a file to its own place, and a time that differs only below the millisecond write nothing`. | PASS |
| 6 | The developer's `S03-21 AC6` tests: `setDerived` writes without a stamp or a report, and a second call writes nothing; it refuses a shared column; `reassignEntryVersions` and the timeline in `saveEdit` stamp and report nothing; changing an entry's `id`, `created_at`, `created_by` or `property_id` throws a `StateError` and writes nothing, and the same values pass. QA: `QA S03-21 AC6: changing property_id on documents, plan_versions, practice_completions and reminders, or created_at on a property, throws a StateError and writes nothing`; `… setDerived refuses set-once and shared columns, and returns null for a missing row`; `… a property's district columns (derived) change without stamping it or reaching the sink`. | PASS |
| 7 | The developer's five `S03-21 AC7` tests in `wire_names_test.dart` check the committed list (9 shared tables' columns and 7 enums' stored values) against the schema, the enums, the schema dump's converters and the CHECK lists. **Scratch-copy probe:** `reminders.title` was renamed to `heading`, with its CHECK edited to match, so only the list could catch it. Two tests failed: `… every listed shared table and column is in the schema` with `['reminders.title']`, and `… new shared tables, columns and enum values are added to the list` with `['reminders.heading']`. A new column also failed the second test. QA read the schema dump: every column with an enum converter (`EnumNameConverter`, or a list of an enum) is in the list. | PASS |

### At the merge with S03-23 (checked as asked)

- **`PlanDocumentRepository.release`** (`plan_document_repository.dart`)
  reads the document live and counts the live links from live versions.
  Only then does it call `writer.softDelete(db.documents, documentId, s)`,
  in the same transaction, and it returns the row as read before the
  delete. That keeps S03-23's contract (it returns the row, so the caller
  builds the path from its ids, and `local_path` is never read) and adds
  S03-21's write path (stamped, reported, null when already deleted).
  `_saveInPlace` and `discardEdit` collect `Document`s, and
  `PlanEditResult.releasedFiles` carries them. S03-23's tests of `release`
  (`plan_files_*`, `stored_files_qa_test.dart`, `file_sweep_test.dart`)
  pass, and so do S02-5 AC11's, through the `releaseIfUnlinked` test
  extension. Correct.
- **The two `local_path` scans.** `stored_paths_test.dart` skips exactly
  one line, `'local_path': ColumnRole.derived,` in `table_registry.dart`.
  `stored_files_qa_test.dart` allows exactly that line and
  `localPath: Value(localPath),` in `document_repository.dart` (the write
  through `RowWriter`). Both lines name the column without reading it, and
  neither pattern would let a read through (`.localPath` on a row, or the
  column in SQL). `RowWriter` reads every column through `toColumns` to
  compare, but never by name and never to build a path. Correct. The old
  allowance `^localPath: localPath,$` no longer matches any line
  (observation 25).

### AC3 and AC4: the developer's question, decided

QA read every changed test in the handoff's list
(`git diff 114141c^ 114141c -- app/test`). Only four removed lines held an
`expect`, a matcher or a test name: one `throwsA(isA<SqliteException>())`
(covered below) and the three `checkDraftComplete` names that the story's
notes asked to change. Every other change is setup:
- clocks moved later;
- entries dated earlier where no assertion reads the date;
- a "What was done" added to unplanned entries;
- fixtures seeded with `TestApp.seedProperty`/`seedPractice` or
  `TestData.writer`. These write the same columns as the repositories'
  `_values` (QA compared them).

For the eight tests that now write through `RowWriter`:

- **Six keep their point.** Their subject sits below the repository, and
  `RowWriter` is now where it lives:
  - the two CHECK tests: `database_test`'s range test and
    `database_qa_test`'s rollback test (which still creates its property
    through the repository);
  - the 10,000-character name;
  - the list values with commas and quotes (converters and storage);
  - the zero and negative amounts' JSON;
  - "an update equal to the stored row": the comparison now happens in
    `RowWriter`, and S02-5 AC7 in `entry_history_test.dart` still covers
    the repository's own equal update.
- **One proves less than before.** `QA S02-5 AC5: every editable field is
  recorded with its column name and JSON value` no longer goes through
  `LogEntryRepository.update`, so a field missing from the repository's
  `_fieldValues` would go unnoticed. QA added
  `QA S03-21 AC3: LogEntryRepository.update with every editable field
  changed (valid values) …`, which expects the same rows through the
  repository (hours 0.5 instead of 0), so the coverage is back. No defect.
- **One assertion changed.** `QA S02-5 AC6: a range that would cross the
  year end is refused and nothing is written` expected the repository to
  throw `SqliteException`. It now expects `ArgumentError`, and the old
  assertion is kept on `RowWriter`, which still meets the CHECK. **Here AC3
  and AC4 really conflict:** AC4 requires `LogEntryRepository` to refuse
  the range before the database, so AC3's "assertions unchanged" can't hold
  for this line. QA accepts the change: AC4 is the more specific rule, and
  the test now proves more (the refusal, the CHECK behind it, and nothing
  written). **For the analyst:** amend AC3 to "…pass with their assertions
  unchanged, except where AC4's refusals change the outcome; such a test
  keeps its old assertion one layer down, on `RowWriter`."

QA doesn't read AC3 as requiring the same write path: AC2 itself moves
every write onto `RowWriter`, and the tests' subjects are unchanged.

### Defects (round 2a)

#### D03-10 The write-path scan misses SQL in lower case, drift's receiverless writes, and a database reached through an expression

- Story: S03-21 (AC2). Severity: **minor**. AC2 says the scan "fails on
  any other insert, update or write to a shared table". QA's grep found
  nothing in `lib/` that bypasses `RowWriter` today, so no data is at risk
  now. But the scan is the guard for every repository Sprint 3 adds next:
  S03-7's migration, photos, map features and receipts.
- Failing test: `QA S03-21 AC2 D03-10: the scan catches SQL written in
  lower case, drift's receiverless into/update/delete (a DAO or the
  database class), and a database reached through an expression` in
  `app/test/core/data/write/write_path_scan_qa_test.dart`, skipped with the
  ID. Run
  `flutter test --run-skipped --plain-name D03-10 test/core/data/write/write_path_scan_qa_test.dart`.
  It fails on its first source with `Expected: non-empty`.
- Steps (in a scratch copy of `app/`): add two methods to
  `CompletionRepository`. One runs `db.customSelect('update
  practice_completions set year = 2030 where id = ? returning id', …)`.
  The other runs `db.executor.runUpdate('update practice_completions set
  year = 2030 where id = ?', [id])`. Both write the row (year 2030,
  `updated_at` unchanged, nothing reported), and `S03-21 AC2: nothing in
  lib/ writes a shared table except through RowWriter` still passes. A
  direct `db.update(db.practiceCompletions)` in the same file is caught.
- Expected: the scan fails on each of them.
- Actual: `bypassingWrites` matches the SQL keywords case-sensitively
  (`INSERT … INTO`, `UPDATE`, `DELETE FROM`). Its drift patterns need a
  `name.` receiver, so they miss `into(logEntries)` inside a
  `DatabaseAccessor` or `AppDatabase` (drift's own style) and
  `ref.read(databaseProvider).into(…)`. A bracketed table name
  (`UPDATE [log_entries]`) is missed too.
- Suggested fix (in the test only, `write_path_scan_test.dart`):
  - make the SQL pattern case-insensitive, and allow `[…]` and backquoted
    names;
  - match `into(`, `update(` and `delete(` with no receiver (not after `.`
    or a word character) when the argument names a shared table;
  - treat a receiver that ends in `)` like a database.

  Then un-skip QA's test.
- **Fixed (developer, 2026-11-30):** in the test only,
  `app/test/core/data/write/write_path_scan_test.dart`. The SQL pattern is
  case-insensitive (`insert`, `update`, `delete from`, `replace into`,
  `insert or … into`), takes a name quoted with `""`, `[]` or backquotes,
  and looks the name up in lower case. The drift pattern takes a receiver
  that ends in `)` as the database, and a table argument that is a chain
  with calls in it (`ref.read(databaseProvider).logEntries`). A second
  pattern matches `into(`, `update(` and `delete(` with no receiver (not
  after a word character or a `.`, across white space) when the argument
  names a shared table, so a repository's own `update(id, fields)` and
  `delete(entryId)`, and local tables, stay allowed. QA's test
  (`write_path_scan_qa_test.dart`) is un-skipped and passes; it failed
  before the fix. The developer's `S03-21 AC2: the scan catches the ways a
  repository could bypass it` gained eight more forms (lower case, `[…]`,
  backquotes, mixed case, receiverless `into` and `delete`, a database
  from `ref.read(…)` across lines) and four that stay allowed. The scan of
  `lib/` still finds nothing.
- **Re-checked (QA, round 4, 2026-12-01): fixed.** Every form above is
  caught, and so are `customStatement`, a batch, `db.delete(…)` and a call
  spread over lines. Other forms that still pass the scan are D03-50
  (minor) and observation 50. See "Round 4: S03-26 and D03-10".

### Observations (round 2a; not defects)

20. **D3 across methods.** Each repository method gives the rows it deletes
    one `deleted_at` (QA's test). But `discardEdit` and an in-place
    `saveEdit` call `discardDraft`, `unlinkAll` and `release`, and each of
    those reads the clock again. In a scratch probe, with a clock that moves
    7 ms per read, one `discardEdit` gave three different `deleted_at`
    values: `…00.028Z` for the draft and its practices, `…00.035Z` for its
    file link and `…00.042Z` for the released file. D3 says a delete that
    takes other rows with it gives them all the same `deleted_at`. It was
    the same before S03-21 (each method stamped itself), no criterion names
    it, and nothing restores a discarded draft today. Before S03-26
    (restore) or sync, pass the caller's `Stamp` down, with an optional
    `stamp:` on `discardDraft`, `unlinkAll` and `release`.
21. **AC3's wording** conflicts with AC4 for one assertion (see "AC3 and
    AC4" above). For the analyst.
22. **Plan version fields aren't validated below the wizard** (the
    developer's gap). `updateDraft` takes a companion, so a writer other
    than the wizard can store a start year of 1800, 21 target species or a
    101-character "Prepared by". `checkPlanYears` only checks that there is
    a start year and that the end year isn't before it. F9 and D11 expect a
    `validate()` for these before CEN-8, LOG-4, MAP-7 and RPT-10 add
    writers. For the analyst: a `PlanFields` story, or checks in
    `updateDraft`.
23. **A stored property that breaks a rule stops the wizard's property step
    with no message.** `PlanImportService.savePropertyStep` updates the
    whole `PropertyFields`. So a name over 100 characters or an account
    number with `#` throws an `ArgumentError`. That data can only come from
    outside the app (a restore or another phone). `PropertyStep._next` has
    `try`/`finally` and no `catch`, so Next just stops. No v0.2.0 data can
    be like this (the handoff's edge). S03-26 should show a message here,
    or repair such data on restore.
24. **`TestApp.addProperty` now seeds below the repository for every widget
    test**, not only the few that need invalid data, so widget tests no
    longer go through `PropertyRepository.create`. Today it writes the same
    columns as `_values`. Keeping `addProperty` on the repository, and
    calling `seedProperty` only where a test needs invalid data, would keep
    the real path covered.
25. **Dead allowance.** `stored_files_qa_test.dart`'s `local_path` scan
    still allows `^localPath: localPath,$` in `document_repository.dart`, a
    line that no longer exists after the merge. Harmless; it can go.
26. **History values for list columns.** `RowChange` carries lists as their
    stored JSON text. If history were turned on for a table with list
    columns (`properties.account_numbers`, `plan_versions.activities`,
    `reminders.weekdays`), `changeValue` would encode that text a second
    time (`"[\"a\"]"` instead of `["a"]`). Today only `log_entries` has
    history, and it has no list column, so S02-5's rows are unchanged.
    S03-7 and the sync sink should decode stored JSON first.
27. **Columns that never change but are `shared`.** As the handoff says,
    the app never changes `planned_practices.plan_version_id` and
    `practice_key`, or `plan_documents.plan_version_id` and `document_id`.
    `planned_practices` and `plan_documents` find their property through
    `plan_version_id` (D14), so a change to it from another phone would
    move a row to another property. The sync design pass should consider
    marking these columns set once.
28. **Scratchpad.** QA made its first throwaway copy at `<scratchpad>/probe`,
    after removing a folder of that name that may have belonged to an
    earlier session. The probes then moved to `<scratchpad>/qa2a/probe`.
    Nothing in the repository was affected.

### Sprint 3 status after round 2a (S03-21)

| Story | Status | Open defects |
| --- | --- | --- |
| S03-21 | Failed QA | D03-10 (minor) |

## Round 3: S03-24 and S03-25

Round 3, on 2026-11-30, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard db41107` ("Merge S03-25 for
Sprint 3"). That commit holds S03-24 (`4aad90c`, merged in `9082aa2`) and
S03-25 (`98b9c7e`) on top of rounds 1 and 2. "Before S03-24" below means
`3210c0b`, the parent of `4aad90c`.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-24 Shared state and adapters move to `core/`, and one "today" | 4 | 2 | 2 (AC2: D03-40; AC4: D03-41) | 0 | Failed QA (D03-40 minor, D03-41 minor) |
| S03-25 Done marks keep one row | 2 | 2 | 0 | 0 | Done |

### Results of analyze and test (round 3)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `db41107`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's 2 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2125 passed, 3 skipped | 2147 passed, 8 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run separately | 2151 passed, 4 skipped, 0 failed (the 2 Central-time guards and QA's 2 Central-time tests run here; the 4 skipped are D03-10, D03-40 (2) and D03-41) |

Before QA, the 3 skipped tests are the two Central-time guards and D03-10's
test. QA adds 27 tests. In UTC, 22 run and 5 are skipped: QA's 2
Central-time tests, and the failing tests for D03-40 (2) and D03-41 (1). In
Central time, the 2 Central-time tests run too. Run the defects' tests with:

```
flutter test --run-skipped --plain-name D03-40 test/core/app/today_qa_test.dart
flutter test --run-skipped --plain-name D03-41 test/core/app/today_qa_test.dart
```

- `app/test/core/app/today_qa_test.dart`: 16 tests (S03-24 AC2 and AC4).
  In UTC, 11 run, 2 run only in Central time, and 3 are skipped for
  D03-40 and D03-41.
- `app/test/core/data/completion_qa_test.dart`: 11 tests (S03-25 AC1 and
  AC2).

No production code was changed. Throwaway probes ran outside the
repository, in the scratchpad:
- a copy of `app/` at `db41107`, with cross-layer imports added (AC1),
  with impure domain files added (AC3), and with the log form's two
  `refresh()` calls removed (to check the handoff's claim);
- `git archive 3210c0b` (before S03-24), built with `build_runner`, for the
  screen comparison and for D03-40 on the old code;
- a Python script for the UUID v5 vectors (`uuid.uuid5`, and one worked by
  hand with `hashlib.sha1`).

### S03-24 Shared state and adapters move to `core/`, and one "today"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's 5 tests in `test/core/layers_test.dart`, with helpers in `test/support/import_rules.dart`. **Scratch-copy probes:** QA added 8 files under `lib/`. Both real-tree tests failed and named 7 of them: a feature importing another feature (a relative import; a `package:` import in double quotes with `as … show …`; an import split over two lines); a feature importing `main.dart`; and `core/` importing a feature (relative, and an `export`), `app.dart` (`package:`) and `../../../test/…`. The eighth passed: a conditional import (`import 'plan_dashboard.dart' if (dart.library.io) '../plan/plan_screen.dart'`), because only its first URI is read (observation 40). **"Every test passes unchanged":** QA diffed every test file between `3210c0b` and `4aad90c`: 4 are new and 48 changed. 40 of the 48 changed only `import` and `export` lines. The other 8 are: `no_flutter_imports_test.dart`, where tests were added and S01-2 AC13's test was kept as it was; `file_store_test.dart`, where 1 test reads the path `lib/core/platform/file_store.dart`; and exactly 14 `entryRows(…)` calls that gain `localTime: (t) => t.toLocal()` (6 in `entry_list_test`, 2 in `entry_validation_qa_test`, 1 in `outside_plan_years_test`, 3 in `retired_practices_qa_test`, 1 in `retired_practices_test` and 1 in `rules_advise_qa_test`). Each matches the handoff's list. QA read `lib/features/` and `lib/core/`: 6 feature folders remain (`forms`, `links` and `notices` are gone), and the moved files are where the handoff says. `StepError` is gone from `wizard_layout.dart`, and the three tests that name its old text expect it not to show. | PASS |
| 2 | The developer's 10 tests in `test/core/app/today_test.dart`. QA's tests: `QA S03-24 AC2: Home resumed five days later, across New Year, shows 2027, and a new entry defaults to the new today` (Dec 29 → Jan 3); `… a past year picked on Home stays picked at midnight on Dec 31, and the year menu then offers 2027`; `… the midnight timer keeps going after a resume`. Two run only in Central time, with fixed UTC instants: `… (Central): Home shows 2026 at 11:59 PM on Dec 31 (05:59 UTC on Jan 1) and 2027 after local midnight (06:00 UTC)`, and `… the time to local midnight on Dec 31 and on the days the clocks change` (10 s on Dec 31; 23 h on Mar 14, 2027; 25 h on Nov 7, 2027). QA read `SelectedYear`. It follows only when it shows the year that `today` had before the change. So a resume after many days, or after more than a year, still follows, and a past year the user picked stays picked. **The log form's refresh (the handoff's claim).** With both `refresh()` calls removed in a scratch copy, exactly 3 tests failed: the two `S01-11 AC7` tests in `log_work_test.dart` and `QA S02-7: "Log work" dates: …`. Each moves the clock while the form is open. The form and `LogEntryRepository` run the same `validateEntry`, with the local date of the same clock. After the refresh on Save, the repository reads the clock again a moment later, so its date is never earlier than the form's: whatever the form lets through, the repository accepts. QA's tests: `… with the clock set back a day while the form is open, Save shows "Date can't be in the future" and nothing is saved` (no exception); `… Save tapped just after midnight on Dec 31 (plan ending 2026, before the timer runs) saves the Dec 31, 2026 entry`; `… the date picker opened after midnight (before the timer runs) ends at the new today`. The refresh is right. **But D03-40 (minor).** At midnight on Dec 31, or when the app resumes after it, an open "Log work" form is replaced by "This practice isn't in your plan for 2027." when the practice isn't in the 2027 plan, and what was typed is lost. Before S03-24, the same steps save the entry. | FAIL (D03-40) |
| 3 | The developer's 6 tests in `test/core/domain/no_flutter_imports_test.dart`. **Scratch-copy probes:** QA added files to `lib/core/domain/`. The real-tree test failed on every item the criterion names: `package:drift/drift.dart`, `package:drift/native.dart`, `../data/database.dart`, `package:wildlife_plan_tracker/core/app/today.dart`, `t.toLocal()` (also inside a closure) and `DateTime.now()` (also split over two lines as `DateTime\n .now()`). It doesn't catch these, which the criterion doesn't name (observation 41): `DateTime.now` as a tear-off, `DateTime.timestamp()`, `.timeZoneOffset`, a local `DateTime(y)` constructor, `DateTime.now()` after a `'https://…'` string on the same line (the comment stripper removes the rest of the line), and `dart:io`. QA grepped `lib/core/domain/`: it uses none of them. `entryRows` and `entryDetail` take `localTime` as a required parameter, and the app passes `(t) => t.toLocal()` in `year_providers.dart` and `entry_providers.dart`. | PASS |
| 4 | The developer's 7 tests in `test/core/app/property_route_test.dart`. QA's tests: `QA S03-24 AC4: a route naming the current property opens its form and the property stays current`; `… unplanned work with propertyId=B is B's form, and its entry is saved for B`; `… B's form with date=today is for today's year even when A showed a past year` (Dec 10, 2026, with 2025 picked on A); `… an unknown property id with no practice key still goes Home`. QA read `_guardProperty` (it uses `getById`, which leaves out deleted rows) and `OpensForProperty`. **But D03-41 (minor).** Opened with `go`, as a notification opens it (the developer's tests also open it with `go`), the form saves the entry. Then `router.pop(true)` throws `GoError: There is nothing to pop`. The form stays open with Save enabled, so a second tap saves the entry again. | FAIL (D03-41) |

**Nothing changed for the user (checked as asked).** QA wrote a throwaway
widget test that pumps the app and records, in tree order, every `Text`,
`RichText`, `Icon` code point, `Tooltip` and `EditableText` value. It ran
on `3210c0b` (before S03-24) and on `db41107`. It covered these screens,
with entries, a late entry and a done mark:
- Home (2026 and 2025), Entries, Properties and the Plan screen;
- Edit property and Add property;
- the Agenda;
- "Pick a practice", the unplanned activities, and the log form (also
  with `date=today`);
- an Entry, Edit entry and Edit plan.

It also covered Home, Entries and Properties with no property. The two
runs' outputs (988 and 78 lines) are identical. The only difference QA
found is D03-40, at New Year.

**The handoff's test changes.** Each is confirmed under AC1 above. S03-25's
two changed tests are checked below.

**Diff review (`4aad90c`).** Apart from the moves, the commit changes
`today.dart`, `property_route.dart`, the router's `/log/new` route and
guard, the providers in `year_providers.dart`, and the form's `propertyId`
and refreshes. `entry_tile.dart`, `ecoregion.dart` and `data_format.dart`
hold code moved whole. Nothing new reaches the network, and there are no
secrets. The timer is cancelled in `dispose`. See observations 42 to 45.

#### D03-40 A "Log work" form open at New Year is replaced, and what was typed is lost

- **Story:** S03-24 (AC2). **Severity:** minor. It happens only at New Year
  with the form open, and loses only unsaved typing. But it is a
  regression: the story says nothing a user sees changes except "today".
- **Steps:** set up a plan for 2026 only, with "Brush management" (or any
  practice that isn't in the 2027 plan). On Dec 31 at 11:59 PM, open "Log
  work" for it from Home. The date shows Dec 31, 2026. Type an amount and
  notes. Midnight passes, or the phone sleeps past it and the app
  resumes.
- **Expected:** the form stays as it was, and Save stores the Dec 31, 2026
  entry, as before S03-24. QA ran the same steps on `3210c0b`, and the
  entry was saved.
- **Actual:** the form is replaced by "This practice isn't in your plan
  for 2027.", and the typing is gone. The same happens with a form opened
  from the schedule (`date=today`). With a plan that has no end year, the
  form survives, but its `widget.year` is now 2027.
- **Cause:** `EntryFormScreen.build` watches `shownYearProvider`, or
  `todayProvider.year` with `dateToday`. Both now move at midnight
  (`SelectedYear` follows `today`). So the form is rebuilt for 2027, and
  `yearPlanProvider((…, 2027))` has no such practice.
- **Failing tests (skipped):** `QA S03-24 AC2 D03-40: a form left open over
  midnight on Dec 31 (plan ending 2026) keeps what was typed and saves a
  Dec 31, 2026 entry`, and `QA S03-24 AC2 D03-40: a form from the schedule
  (date=today) left open over midnight on Dec 31 (plan ending 2026) saves
  the Dec 31, 2026 entry`.
- **Fix idea:** the form takes its year once, when it opens: the route's
  builder reads the year (rather than watching it), or the form keeps it
  in its state. Then un-skip the tests.
- **Fixed (developer, 2026-11-30):** `EntryFormScreen` is now stateful and
  keeps its year from the first build that shows the form (while the plan
  loads, the year still follows the shown year, so a property switch on
  opening is unchanged). After that it no longer watches the shown year or
  `today`, so midnight and a resume leave the form and its typing as they
  were, and Save stores the Dec 31 entry. The refresh of `today` on Save
  and when the date picker opens is unchanged. QA's 2 tests are un-skipped
  and pass. New tests in `app/test/features/log/log_form_today_test.dart`
  (both fail before the fix): `S03-24 AC2 D03-40: a form open when the
  phone sleeps past New Year …` (the resume path) and `S03-24 AC2 D03-40
  and AC4 D03-41: B's form opened with go and date=today, left open over
  midnight …`. Observation 42 is fixed too (`entryViewProvider` watches
  `todayProvider`), with the test `S03-24 AC2: the Entry screen's view is
  rebuilt when today moves on at New Year`, which fails before.
- **QA re-check (round 5, 2026-12-01): Fixed** at `99c0e3a`. A planned
  practice, a practice the plan doesn't have in 2027 (a plan ending 2026,
  and a version 2 that drops it from Jan 1, 2027), a `date=today` form,
  unplanned work and "Edit entry" each keep what was typed at midnight
  and on a resume days later, in UTC and in Central time, and Save
  stores the Dec 31, 2026 entry. See "Round 5" below.

#### D03-41 The log form opened from outside the app can't close after Save, and a second tap saves twice

- **Story:** S03-24 (AC4). **Severity:** minor for now, because no
  notification opens the route yet. It must be fixed before S03-5 AC8
  uses the route.
- **Steps:** with A current, open
  `/log/new?propertyId=B&practiceKey=K&date=today` with `go`, as a
  notification does, or as the first screen of a cold start. Tap Save.
- **Expected:** one entry is saved for B, and the form closes (to B's Home,
  for instance).
- **Actual:** the entry is saved. Then `router.pop(true)` throws
  `GoError: There is nothing to pop`, which isn't caught, since `_save`
  catches only `Exception`. The form stays open with Save enabled, and a
  second tap saves a second entry. The AppBar has no back button, since
  nothing can be popped.
- **Failing test (skipped):** `QA S03-24 AC4 D03-41: B's form opened with
  go (as a notification opens it) saves one entry and then leaves the
  form`.
- **Fix idea:** after Save, when the router can't pop, go to Home, as
  `discard_edit.dart` does for Discard. The analyst may move this to S03-5
  instead, but then S03-24 AC4's "a route that can be opened from outside
  the app" needs rewording.
- **Fixed (developer, 2026-11-30):** after a save, the form closes through
  one helper: it pops with the result when the router can pop, and
  otherwise makes the form's property current and goes to Home (so the
  form opened with `go`, by a notification or a cold start, lands on B's
  Home). The same applies to "Edit entry" opened with `go`. Save is
  disabled from the first tap (before validation is awaited) and stays
  disabled once the entry is saved, so a second save can't run; a failed
  save enables it again as before. Closing is outside the `try`, so a
  saved entry never shows "The entry couldn't be saved." QA's test is
  un-skipped and passes. New tests in
  `app/test/features/log/log_form_today_test.dart`: `S03-24 AC4 D03-41: a
  form opened with go … can't save twice …` and `… "Edit entry" opened
  with go for another property's entry closes after Save to Home for that
  property` (both fail before), and `… Save tapped twice at once saves one
  entry` (a guard; it passed before too). S03-5 AC8's practice-chore route
  (`/log/new?propertyId=B&practiceKey=K&date=today`) works whether the
  notification opens it with `push` (back to the screen under it) or `go`
  (to B's Home). "Entry saved" shows only after a `push` (its caller shows
  it); after `go` there is no snackbar.
- **QA re-check (round 5, 2026-12-01): Fixed** at `99c0e3a`. Double and
  triple taps (also during a slow save), a failed save then a retry, "Edit
  entry" opened with `go` (changed and unchanged), and S03-5 AC8's route
  opened with `push` and with `go` each save once and land on the right
  property. See "Round 5" below. A new defect found on the way, D03-60
  (a form under a pushed outside route switches property), is separate.

### S03-25 Done marks keep one row

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's 6 tests in `test/core/domain/ids_test.dart`, and 3 `S03-25 AC1` tests in `completion_repository_test.dart`. **Fixed values, checked independently.** QA's Python script runs `uuid.uuid5` over the UTF-8 netstring name, in namespace `315ef2f6-080b-4f13-b4c1-d0149114919b`. It gives all 5 of the developer's vectors: `f83242ae-…-6256d21b527b`, `f633a804-…-e5e4005b90ce`, `08938a40-…-e56636982213`, `8e3be430-…-b4475b4c635c` and `30aec393-34a1-57eb-bbd5-c7379d462a3d`. A SHA-1 worked by hand (RFC 4122 §4.3: the namespace bytes, then the name, then the version and variant bits) also gives `f83242ae-…`. QA read `v5` in `uuid` 4.6.0: it encodes the name as UTF-8, and it uses the namespace it is given (it picks a random one only when the namespace is null). QA's tests, with new vectors from Python: `QA S03-25 AC1: marks for odd practice keys, a 300-character key and other years match Python uuid.uuid5` (`brush:mgmt,2026`, `é😀 'quoted' \ "x"`, an empty key, 1999 and 2027); `… a NUL inside a part is not a separator`; `… the namespace is a valid UUID, and the id is lower case`. Through the repository: `… odd practice keys mark, undo and mark again on one row each, with the derived id`; `… marks for two years and two practices are four rows; undoing one year leaves the other`; `… the same practice on two properties gives two ids`; `… two marks at once (a double tap) leave one row and neither throws`; `… a second phone's mark (the same id, written below the repository) is the row this phone restores` (`created_by` stays the other phone's). | PASS |
| 2 | The developer's 5 `S03-25 AC2` tests. QA's tests: `QA S03-25 AC2: a live legacy mark beside a deleted derived row is kept, and marking writes nothing` (no change reaches the sink); `… undoing two live legacy marks and marking again leaves them deleted and one derived row live`; `… Q92, a derived mark counts as work logged only for a year its version sets; undo and mark again follow` (2025, before the plan, never counts; 2026 counts, stops counting on undo, and counts again on the derived row). `98b9c7e` changes no table, no `drift_schemas` file and no schema version, so no migration is needed. | PASS |

**The two changed tests.** The removed Sprint 1 test asserted a new row
after an undo, which AC1 reverses. Its new-id case lives on in AC2's legacy
test, and the S01-6 AC13 test is unchanged. In `dashboard_qa_test.dart`,
"QA S01-10 AC8: marks in 2025 and 2026 are separate…" now expects 2 rows
instead of 3, with 2026's id unchanged. That is what AC1 asks for, and the
rest of the test is the same. Both changes are right.

**The table name in the derived id (the developer's question).** QA's view:
**keep `practice_completions` as the first part.** AC1 says what names a
mark: its property, practice key and year. The tag doesn't change that. No
other naming part is added, and the row is still "fully named by other
ids" (D1). The tag only keeps the ids of different tables apart:
- D1 also says "ids are never reused". Every v4 row id is unique across
  the whole database, and code may rely on that: the `changes` log, D12's
  "a file's identity is its row id", a backup, or a sync change file.
  Without the tag, two tables named by the same ids would share an id.
  Examples are a future per-practice-per-year row, or two of D19's link
  tables between the same pair of rows.
- The table name is already a wire name that never changes (D6), so the
  tag adds nothing new to keep stable.
- It is the usual way to use one v5 namespace for several kinds of name.
  A namespace per table would also work, but means more constants to
  keep.

For the analyst: reword AC1 (and D1's or D19's consequences) to state the
format, since it can't change once marks exist. For example: "UUID v5, in
the app namespace, of the UTF-8 netstrings of the table's wire name and
then the naming ids, in a fixed order (for a mark: the property id, the
practice key and the year in decimal)". For D19, record the order of the
two ids: the column order, and for a link between two rows of the same
table, the sorted order, so A–B and B–A are one row. The handoff and
`ids.dart` already say this for marks, and QA's tests pin the format with
vectors from Python.

**Diff review (`98b9c7e`).** `markDone` reads, restores or inserts in one
transaction, so a double tap can't insert twice (QA's test). The restore
goes through `RowWriter.update`, stamped and reported as an update of
`deleted_at`. `undoDone` is unchanged. There is no new package, no network
use and no secret.

### Observations (round 3; not defects)

40. **The layer check reads only the first URI of a conditional import**
    (`import 'a.dart' if (dart.library.io) '../plan/b.dart'`). No file uses
    one today. The regex in `import_rules.dart` could also read the URIs
    after `if (…)`.
41. **The domain check covers what AC3 names, not every way to read the
    clock or the zone.** It misses `DateTime.now` as a tear-off,
    `DateTime.timestamp()`, `.timeZoneOffset` and `.timeZoneName`, the
    local `DateTime(…)` constructor (which reads the zone), and code after
    a `//` inside a string on the same line. None of these is in
    `lib/core/domain/` today. Patterns such as
    `\bDateTime\s*\.\s*(now|timestamp)\b`, `\.timeZone(Offset|Name)\b` and
    `\bDateTime\s*\(` would close the gap. D2 says domain code "never
    reads the clock or the time zone".
42. **The Entry screen reads `todayProvider` without watching it**
    (`entryViewProvider` uses `ref.read`). Before S03-24, it read the clock
    on each rebuild. An Entry screen left open at New Year keeps the old
    year's plan view until something else rebuilds it. That is harmless
    today. `ref.watch` would match the other providers (but see D03-40 for
    forms).
43. **The wizard's property step and new-version dialog read
    `todayProvider` without a refresh.** In the app, they still agree with
    the repositories. `TodayUpdater` refreshes at midnight and on resume,
    and a user can only change the phone's date from Settings, which
    pauses the app. Only an automatic time correction while the app is in
    front could make them differ, and only for a moment.
44. **`core/data/providers.dart` imports `url_launcher` and
    `path_provider`** to wire up the real adapters. D10 puts plugins behind
    interfaces in `core/platform/`. The interfaces are there, but the
    wiring isn't, and it was like this before S03-24. The wiring could
    move to `core/platform/` along with Sprint 3's location, camera and
    notification services.
45. **`test/` no longer mirrors `lib/` for the moved files** (CLAUDE.md's
    layout). The developer chose this to keep merges simple. Moving the
    test files is a follow-up chore.

### Sprint 3 status after round 3

| Story | Status | Open defects |
| --- | --- | --- |
| S03-24 | Failed QA | D03-40 (minor), D03-41 (minor) |
| S03-25 | Done | none |

## Round 4: S03-26 and D03-10

Round 4, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 666600d` ("Merge S03-26 and the
D03-10 fix for Sprint 3"). That commit holds S03-26 and the D03-10 fix
(`0ec930b`) on top of round 3. D03-40 and D03-41 were being fixed by
another developer at the same time, and this round doesn't verify them.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-21 One write path for shared tables, and the table registry (re-check) | 7 | 6 | 1 (AC2: D03-50) | 0 | Failed QA (D03-10 fixed; D03-50 minor) |
| S03-26 Export a backup and restore it | 8 | 5 (AC3's share sheet: Needs device) | 2 (AC5: D03-51; AC6: D03-52) | 1 (AC8) | Failed QA (D03-51 major, D03-52 major) |

### Results of analyze and test (round 4)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `666600d`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's 4 new test files, 1 changed test file, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2208 passed, 7 skipped | 2252 passed, 10 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run separately | 2256 passed, 6 skipped, 0 failed (the 4 Central-time tests run here; the 6 skipped are D03-40 (2), D03-41, D03-50, D03-51 and D03-52) |

Before QA, the 7 skipped tests are the 2 Central-time guards, QA's 2
Central-time tests from round 3, and the failing tests for D03-40 (2) and
D03-41 (1). QA adds 47 tests: 44 run, and 3 are skipped for this round's
defects. Run them with:

```
flutter test --run-skipped --plain-name D03-50 test/core/data/write/write_path_scan_qa_test.dart
flutter test --run-skipped --plain-name D03-51 test/core/data/backup_hostile_zip_qa_test.dart
flutter test --run-skipped --plain-name D03-52 test/core/data/backup_restore_qa_test.dart
```

- `app/test/core/data/backup_hostile_zip_qa_test.dart`: 26 tests, 25 run
  and 1 skipped for D03-51 (S03-26 AC5). Hostile zips are written byte by
  byte (central directory, local headers, data descriptors, Unix modes,
  host system, extra fields), so each one differs from the good backup in
  one thing.
- `app/test/core/data/backup_restore_qa_test.dart`: 16 tests, 15 run and
  1 skipped for D03-52 (S03-26 AC3, AC4, AC6, AC7 and the store lock).
- `app/test/core/app/backup_providers_qa_test.dart`: 1 test (S03-26 AC6
  through the app's own providers: drift_flutter's database,
  `backupServiceProvider`'s reopen and after-restore step, the device id
  file), with only path_provider's channel faked.
- `app/test/features/settings/backup_screen_qa_test.dart`: 2 tests (Back
  while a restore runs; the restore-incomplete message).
- `app/test/core/data/write/write_path_scan_qa_test.dart`: 2 more tests,
  1 run and 1 skipped for D03-50 (S03-21 AC2).

No production code, Android file or fixture was changed. Throwaway probes
ran in a copy of `app/` in the scratchpad, outside the repository: a
repository in `lib/` with 14 ways to write `log_entries` (D03-10 and
D03-50), compiled, scanned, and run against a database.

### CI

Run 46541661179 (`sprint-03`, `666600d`) finished with **success** at
00:18:26 UTC on 2026-12-01: analyze, test, test in Central time, "Build
debug APK" (`✓ Built build/app/outputs/flutter-apk/app-debug.apk`, so the
Kotlin in `MainActivity.kt` compiled), and the checks of the debug APK's id,
label and signature. As before (observation 6), the release build and its
lint run only for a release.

### D03-10 re-check (S03-21 AC2)

**D03-10 is fixed.** QA's round 2a test passes un-skipped, and every form
D03-10 named is caught: SQL in lower case, quoted with `""`, `[]` or
backquotes, drift's receiverless `into`/`update`/`delete`, and a database
reached through `ref.read(databaseProvider)`, across lines.

**Fresh forms, in a scratch copy.** QA added a repository to `lib/` with
14 ways to write `log_entries`. Each compiled (`dart analyze`: no issues),
and each, run against a database, wrote the table with no stamp and no
change row. The real-tree scan (`S03-21 AC2: nothing in lib/ writes a
shared table except through RowWriter`) then failed, naming:
- `db.customStatement('update log_entries set notes = null')`;
- `db.batch((b) => b.deleteWhere(db.logEntries, …))`;
- `db.delete(db.logEntries).go()`, on one line and spread over four;
- `db.customWriteReturning('update log_entries … returning id')` (by its
  SQL).

It passed with these, each of which wrote the table:
- a table held in a variable or passed as a parameter, written with
  drift's table extensions: `final t = db.logEntries; t.deleteAll()`, and
  `clear(TableInfo table) => table.deleteAll()`;
- SQL that names the table through interpolation
  (`'DELETE FROM ${db.logEntries.actualTableName} RETURNING id'`) or with
  the schema in front (`UPDATE main.log_entries …`, `DELETE FROM
  "main"."log_entries" …`);
- `db.update<$LogEntriesTable, LogEntry>(db.logEntries)` (type arguments);
- a tear-off (`final remove = db.delete; remove(db.logEntries)`);
- a comment inside the call (`db.delete(// … \n db.logEntries)`);
- SQL split over two adjacent string literals (`'UPDATE ' 'log_entries …'`).

The first two groups are forms a generic helper would naturally use, as
D03-10's were, so they are **D03-50 (minor)**. The last four are unusual
enough to leave as observation 50.

| AC | Evidence | Result |
| --- | --- | --- |
| 2 | The developer's two scan tests and QA's round 2a tests, all passing; QA's `QA S03-21 AC2 D03-10 re-check: customStatement, a batch, db.delete(...) and a call spread over lines are caught`; the scratch-copy probe above. QA grepped `lib/` again, with S03-26's code, for `custom…`, `executor.` and `batch(`: outside `database.dart` there are only two reads, `SELECT 1` in `backupServiceProvider`'s reopen and a `customSelect` in `row_writer.dart`. `database.dart`'s new `sizeInBytes`, `vacuumInto` and `inspectFile` write no table. **But the scan misses a table reached through a variable or parameter, and SQL that names the table through interpolation or a schema prefix: D03-50 (minor).** | FAIL (D03-50) |

AC1 and AC3 to AC7 passed in round 2a. QA re-ran their tests on `666600d`
(all of `test/core/data/write/`): they pass.

### S03-26 Export a backup and restore it

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | **Versions.** `pubspec.lock`: `archive` 4.7.1, `share_plus` 13.3.1 and `crypto` 3.0.8 as direct dependencies; `posix` 6.5.4 and `share_plus_platform_interface` 7.2.0 as transitive ones. `pubspec.yaml` has `^4.7.1`, `^13.3.1` and `^3.0.8`. **Maintained (pub.dev API, 2026-12-01).** Each is its latest version, released within the last year: `archive` 2026-11-13 (publisher `taosengine.com`, 150/160 points, Android listed, SDK `>=3.0.0 <4.0.0`); `share_plus` 2026-10-01 (`fluttercommunity.dev`, Flutter Favorite, 140/160, SDK `>=3.10.0`, Flutter `>=3.38.1`, Android `minSdk = 21` in its `build.gradle`, below the app's 24); `crypto` 2026-10-26 (`dart.dev`); `posix` 2026-10-28 (`onepub.dev`); `share_plus_platform_interface` 2026-07-23. None is discontinued. **Interfaces.** `BackupArchive` (`ZipBackupArchive`) and `ShareSheet` (`SystemShareSheet`) in `core/platform/`, faked in `test/support/backup_fakes.dart` and `TestApp`. The developer's `backup_packages_test.dart` passes. See observation 51 (`posix`, and `crypto` in CLAUDE.md's table). | PASS |
| 2 | The developer's two `S03-26 AC2` widget tests: the Properties tab's menu and Home's menu (with and without a property) open "Backup and restore" at `/settings/backup`, outside the shell, with both buttons and their texts word for word. QA read the route (a top-level `GoRoute` beside the other full-screen routes) and both menus. | PASS |
| 3 | The developer's `S03-26 AC3` service and widget tests: the zip's name for the local date, in the cache folder; the `VACUUM INTO` copy; files the store wouldn't build are left out; over the limit, nothing is written; a failed export deletes its partial zip; earlier exports go at the next export and at start; the busy label and disabled buttons; both messages; the share sheet gets the zip as `application/zip`. QA: `QA S03-26 AC3: the export holds only the database and the stored files: never before-restore.bak, the device id, a marker or a staging folder`. The share sheet itself is on the owner's checklist. | PASS (share sheet: Needs device) |
| 4 | The developer's `S03-26 AC4` tests. QA: `QA S03-26 AC4: every file in the manifest has the SHA-256 and size of the file on the source phone, the database first, and createdAt is UTC` (SHA-256s worked out independently with `crypto`, and the zip holds nothing else); `QA S03-26 AC4 AC6: export, a fresh install, restore: every table's rows and every file come back identical, with the same SHA-256s; …` (all 10 tables value for value, `local_settings` apart from the renewed device id). | PASS |
| 5 | The developer's `S03-26 AC5` tests in `backup_test.dart`, `backup_service_test.dart`, `restore_swap_test.dart` and `backup_screen_test.dart`. QA's 25 hostile-zip tests, each checking that the rows, the stored files, every other file under the test folder, the staging folders and `before-restore.bak` are unchanged. **Refused as "damaged or unsafe":** 32 unsafe names (`..` in 5 forms, absolute paths, `//server`, backslashes, drive letters `C:\`, `C:/`, `C:x`, empty and `.` parts, NUL, a trailing `/`, `Documents/`, `.PDF`, `MANIFEST.JSON`, the database's `-journal` and `-wal`, `device_id`, the restore marker, `before-restore.bak`, a staging path, a display copy that isn't `.jpg`, extra folders, `%2e%2e`); a Unicode Path extra field that renames an entry to `../escape.pdf`, or to another entry's name; symbolic links to the database, `/etc/passwd` and `..` (refused at the listing, before anything is read); a character device, block device, FIFO, socket, and a folder by mode, by DOS attribute and by a trailing `/`; a second manifest, a second database, a second copy of a file; an entry that inflates past its declared 10 bytes (cut off at 10 bytes, then refused); a manifest over 16 MB, honest or lying about its size; an extra file, a missing file, the manifest listing itself, a wrong SHA-256 (database), an upper-case SHA-256, a wrong size, a path listed twice; a manifest that isn't UTF-8, JSON or an object, a local `createdAt`, none, no `files`; `format` 0, -1, 1.5, `"1"`, `null` or missing; a schema version of 0, or a file and manifest that disagree; a database cut in half, empty or scrambled; an entry marked encrypted. **Refused as a newer version:** `format` 2 and 2⁴⁰; schema 3 in the manifest, the file, or both. **Too large:** a bomb that declares its 8 MB of zeros (in a zip under 64 KB) over a 1 MB limit, and 3 entries under the limit but over it in total, both before anything is unpacked. **Not a backup:** an empty file, an empty zip, a PDF, a gzip of a backup, a backup cut in half or 30 bytes short, folders only, a directory that points past the end, a zip of photos. **Free space:** exactly enough passes; one byte less is refused. The check attaches the staged database and detaches it, and the phone's database file is byte for byte the same. **Not refused, as designed:** a name whose local header says `../../../escape.jpg` (the central directory's name is the one checked and used, and nothing is written outside); names that differ only in case (observation 52); a link from a zip made on macOS, written as a plain file (observation 53). **But D03-51 (major):** an entry whose central directory says 0 bytes, with a data descriptor that claims 8 MB, is unpacked in full: 3 such entries, about 8 KB of zip each, wrote 24 MB into the staging folder against a 1 MB limit before the size check refused it. The size limit and the free-space check don't hold. | FAIL (D03-51) |
| 6 | The developer's `S03-26 AC6` tests. QA: the round trip above; `QA S03-26 AC6: restoring onto a used phone: the phone's person is replaced by the backup's …`; `QA S03-26 AC6: through the app's providers, a restore reopens the database, every screen's providers read the backup's rows, the person is the backup's, the device id is new in the file and the database, and the reminders come along (Q97)` (drift_flutter's own database in a file, the real `backupServiceProvider`, the real device id file); `QA S03-26 AC6: a schema v1 backup restores and is upgraded to v2 through the normal open: its rows, its plan file (now a plan_documents link) and its person are there`; `QA S03-26 AC6: Back (the system button and the AppBar's) does nothing while a restore runs, …`. **The person.** QA reads "currentUserId is kept" as: the person's actor id comes back with the backup and isn't renewed (D4: actor ids never change; the device id does). On a fresh install and on a used phone, after the restore `currentUserId` is the backup's, so the restored rows' `created_by` is still "you", and `LocalSettingsRepository`'s cache doesn't keep the phone's old id (the repository is rebuilt with the database). **Per-phone settings (Q97).** The device id is new, in the file and in `local_settings`, and differs from both phones'. Everything else in `local_settings` (`currentUserId`, `lastPropertyId`) and the reminders come from the backup. `SettingKeys.clearedByRestore` is empty, as the handoff says: `reminders.permissionAsked` doesn't exist until S03-5. **An older backup.** S03-7 isn't built, so the app is at schema 2 and the older backup is schema 1 (v0.1.0's): it restores and upgrades. A schema 2 backup taken before S03-7 is the round trip above; S03-7's migration should add a 2→3 restore test. **But D03-52 (major):** a backup whose database passes `integrity_check` but can't be opened or upgraded is restored anyway. QA's v1 backup with one entry whose property doesn't exist passes every check; after Replace, the upgrade's foreign key check fails, `restore` throws a plain `StateError`, the screen says "The backup couldn't be restored. Nothing on this phone was changed.", and the phone's database is now the backup's, which fails the same upgrade at every start. The phone's own data is only in `before-restore.bak`. A schema 2 database with no tables also passes every check, and after Replace the app has no tables to read. | FAIL (D03-52) |
| 7 | The developer's `S03-26 AC7` tests, including the one that stops before each of the 9 steps; QA confirmed its list of steps. QA: `QA S03-26 AC7: frozen before each of the 9 steps (as a kill leaves it), before-restore.bak holds the old data; the next start finds …`. Here `restore` itself runs (the `.bak` copy, the close, the commit) and the hook never returns, as a killed process leaves it. At each stop, `before-restore.bak` holds the phone's old rows; the marker is there from the second step on; and when stopped after `documents/` moved in but before `photos/` moved aside, the disk holds the backup's documents beside the phone's photos. The next start (`finishPendingRestore`, a fresh database, the start's clean-up) finds the old data, with its device id, when stopped before the marker. Otherwise it finds all of the restored data and no device id file, so the next `ensure()` makes a new id. No staging folder is left, and the `.bak` copy still holds the old rows. Also: `… stale -journal and -wal files beside the old database are removed before the restored one moves in …`; `… a VACUUM INTO copy left half-written, and a staging folder with no marker, are cleaned up at the next start, and the old data and the previous before-restore.bak stay`. When finishing also fails at the next start, or the swap and its retry both fail, the app opens on a mix (observation 54). That needs a second failure, which AC7 doesn't cover. | PASS |
| 8 | A phone, a second phone, the share sheet and Files or Drive. On the owner's checklist below. QA's `../` zip for step 3 is any of the names above; `QA S03-26 AC5: "..", absolute paths, …` shows it refused in a test. | Needs device |

**The store lock (QA's observation 9, the main session's note).**
`StoreLock` runs its actions one at a time, and `FileSweep.run`, the
export, `prepareRestore` (listing, unpacking and checks), `discard`,
`restore` (the copy and the whole swap) and the start's `cleanUp` all hold
it. `finishPendingRestore` runs in `main()` before the app starts, so
nothing else is running. QA: `QA S03-26: a sweep and a restore started at
the same moment, in either order, 10 times: the restored files all stay,
even with a sweep that takes every unnamed file` (the sweep's clock is 30
days ahead, so a sweep that saw the backup's files with the old rows would
delete them); `… the start's clean-up racing a check leaves the checked
backup's staging folder for the dialog` (5 runs); `… an export started
during a restore waits for it, and exports the restored data`. A sweep
queued behind a restore holds the old, closed database, so it fails and
deletes nothing; the start catches that and sweeps next time.

**The two messages the story doesn't give.**
- "The backup couldn't be restored. Nothing on this phone was changed."
  It matches the story's style: short, plain, it says what happened and
  what it means for the user, in the same shape as AC3's "The backup
  couldn't be made." It is true for every failure before the commit
  point. It is also shown for any error that isn't a `BackupException`,
  and D03-52 shows one that comes after the swap, when it is false. The
  fix for D03-52 should make that case say something true.
- "The restore couldn't finish. Close the app and open it again to
  complete it." Clear, with one action. Two small points: "Close the app"
  is vague on Android (from Recents, swipe it away), and "complete it"
  could be "finish restoring". It is true only if the cause is gone at the
  next start, and until then the app shows a mix (observation 54). QA
  accepts it as it is.

**Native code (`MainActivity.kt`).** The channel
`com.wildlifeplantracker.app/disk_space` has one method, `freeBytes`. It
passes the `path` argument to `StatFs`, which only reads the file system's
counts (`statvfs`). It doesn't open, create or delete anything. A missing
path is an error reply, and a `StatFs` failure (`IllegalArgumentException`)
is too. Any other exception, such as a wrong argument type, is turned into
an error reply by Flutter's `MethodChannel` handler, and
`ChannelDiskSpace` treats every error as "unknown". The only caller passes
the app's own folder. The path isn't checked, but nothing unsafe can be
done with it (observation 55). The debug APK built in CI.

**Diff review (`0ec930b`).**
- No secrets, keys or client ids. Nothing in the export or restore needs
  the network. Only the share sheet's targets may, and that is the user's
  choice.
- `database.dart` keeps the raw SQL (`PRAGMA`, `VACUUM INTO`, `ATTACH`,
  `DETACH`), as the scan requires. `inspectFile` runs `integrity_check`
  and `user_version` only. It doesn't validate the schema (D03-52).
- `restore` isn't guarded after `swap.commit`: `reopenDatabase` and its
  migration can throw a plain error (D03-52).
- `_extract` trusts `ZipFile.uncompressedSize`, which `package:archive`
  takes from the data descriptor when the central directory says 0
  (D03-51). `_read` (the manifest) has the same path, but its own
  `maxBytes` check after decompressing holds it to 16 MB.
- `afterRestore`'s failures are quiet. That is safe, because the swap
  removed the device id file, and the developer's test shows the next
  start renews it.
- `BackupService._active` lives in the provider's one instance, and
  `backupServiceProvider` watches only providers that never change, so
  the start's clean-up and the screen share it.
- No dead code found. `FileKey.tryParse` is used by the export and by
  `isBackupEntryName`.

#### D03-50 The write-path scan misses a table reached through a variable, and SQL that names the table through interpolation or a schema prefix

- **Story:** S03-21 (AC2). **Severity:** minor. Nothing in `lib/` bypasses
  `RowWriter` today (QA's grep, and the scan of `lib/`), so no data is at
  risk now. But a generic helper over several tables, the kind S03-7's
  migration work or a sync pass might add, would naturally use these
  forms, and the scan would let them through, as it did D03-10's.
- **Steps:** in a scratch copy of `app/`, add to a repository under
  `lib/`:
  - `final t = db.logEntries; return t.deleteAll();`
  - `Future<int> clear(TableInfo<Table, Object?> table) => table.deleteAll();`
  - `db.customSelect('DELETE FROM ${db.logEntries.actualTableName} RETURNING id').get()`
  - `db.customSelect('UPDATE main.log_entries SET notes = NULL RETURNING id').get()`
  - `db.customSelect('DELETE FROM "main"."log_entries" RETURNING id').get()`

  Each compiles, and each writes `log_entries` with no stamp and no
  change row. Run `S03-21 AC2: nothing in lib/ writes a shared table except
  through RowWriter`.
- **Expected:** the scan fails on each.
- **Actual:** it passes. The table-extension pattern needs `.logEntries.`
  right before the method, so a variable (`t`, `table`) isn't matched. The
  SQL pattern reads one word after the keyword, so `${…}` and `main.` are
  not table names to it.
- **Failing test (skipped):** `QA S03-21 AC2 D03-50: the scan catches a
  table reached through a variable or a parameter, and SQL that names the
  table through interpolation or a schema prefix` in
  `app/test/core/data/write/write_path_scan_qa_test.dart`.
- **Fix idea (test only):** outside `row_writer.dart`, flag drift's
  table-extension write methods on any receiver (`insertOne`,
  `insertReturning`, `insertOnConflictUpdate`, `insertReturningOrNull`,
  `deleteAll`, `deleteWhere`, `deleteOne`, `replaceOne`; `insertAll` is
  also a `List` method, so leave it out). In the SQL pattern, allow an
  optional schema prefix (`(?:["\[`]?\w+["\]`]?\.)?`). Flag a write
  keyword followed by `$`. Observation 50 suggests a sturdier approach.

**Fixed (developer, 2026-12-01), test only.**
- The text scan (`bypassingWrites`) now flags drift's table-extension
  writes on any receiver that isn't a known table (`insertOne`,
  `insertReturning`, `insertReturningOrNull`, `insertOnConflictUpdate`,
  `deleteAll`, `deleteWhere`, `deleteOne`, `replaceOne`), SQL with a
  schema prefix (quoted or not), and a write keyword followed by `$`
  (interpolation). QA's test runs un-skipped and passes.
- Added, as observation 50 suggests: an analyzer-based scan,
  `app/test/core/data/write/write_path_analyzer_test.dart`. It resolves
  `lib/` with `package:analyzer` (dev dependency, publisher
  `tools.dart.dev`) and finds drift's write APIs by the element each name
  resolves to, and the table by its static type. On a probe file given
  as an overlay it catches all 19 forms QA tried (the five here, the
  four in observation 50, a cascade, `insertAll`, a call on `dynamic`,
  SQL in a variable, and the round 2a forms), and passes local writes
  and reads. On the real `lib/` it finds nothing. It takes about 30 s.

#### D03-51 A data descriptor lifts the unpacking limit, so a small zip fills the phone before it is refused

- **Story:** S03-26 (AC5). **Severity:** major. A backup is untrusted
  input (F7), and a zip bomb is the usual attack on it. The refusal still
  comes, and the staging folder is deleted afterwards, so the phone's data
  isn't changed. But two of AC5's checks don't hold: the 4 GB limit on the
  unpacked contents, and the free-space check, both of which use the
  central directory's sizes. A crafted zip of a few megabytes can fill
  the phone's storage. While it is full, other apps' writes fail, and
  the user sees "There isn't enough free space on this phone to restore
  this backup." (errno 28) instead of "damaged or unsafe". The handoff
  says "No entry is written beyond the size its header claims", which
  this zip breaks.
- **Steps:** take a good backup. Add 3 entries named
  `photos/<property id>/<new uuid>.jpg`. Each has 8 MB of zeros (deflated
  to about 8 KB), bit 3 of the flags set, a central directory and local
  header that say 0 bytes, and a data descriptor that says 8 MB. List
  them in the manifest with size 0 and the SHA-256 of nothing. Restore it
  with the limit set to 1 MB.
- **Expected:** no entry is unpacked past the size its central directory
  (and the manifest) gives, here 0 bytes, so at most the declared total is
  written.
- **Actual:** `package:archive` reads the data descriptor because the
  central directory's size is 0 (`zip_file.dart` lines 264–266). It
  unpacks up to the descriptor's 8 MB, and the CRC and size checks agree
  with the descriptor, so `_extract` writes all 24 MB. Only then does
  `prepareRestore`'s size check refuse it as damaged. With the 32-bit
  descriptor each entry can claim up to 4 GB, a zip64 descriptor more,
  and the zip can have thousands of them.
- **Failing test (skipped):** `QA S03-26 AC5 D03-51: an entry whose
  central directory says 0 bytes is never unpacked past 0 bytes, whatever
  its data descriptor claims` in
  `app/test/core/data/backup_hostile_zip_qa_test.dart`. It fails with
  `Expected: a value less than or equal to <119786>, Actual: <25285610>`.
  `QA S03-26 AC5: D03-51's zip is refused, with nothing changed on the
  phone afterwards` passes, and records the 24 MB.
- **Fix idea:** give `extract` the expected size of each target (the
  manifest's, which the listing already matched to the central
  directory). Write through a counting sink that throws once a target
  passes it, or refuse an entry whose `header.file!.uncompressedSize`
  differs from the central `header.uncompressedSize` before
  decompressing. Do the same in `_read`. Then un-skip the test.

**Fixed (developer, 2026-12-01).**
- `BackupArchive.extract` now takes each target's declared size (the
  manifest's, `ExtractTarget`). Before anything of an entry is written,
  its central directory, local header (zip64 sizes included) and data
  descriptor (signed or not) must give the same sizes, and
  `package:archive`'s own view of them must too; otherwise it is
  "damaged or unsafe". Bit 3 entries may leave their local sizes at 0.
- Every entry is then written through `DeclaredSizeOutput`, a counting
  sink that refuses the entry before any byte past the declared size is
  written, whatever the zip or the library says, and checks the entry
  ends at exactly that size. `read` (the manifest) does the same, capped
  at the central size, which must be within 16 MB. So the 4 GB limit
  and the free-space check, both made on the declared sizes, hold
  against any zip.
- QA's test `QA S03-26 AC5 D03-51: …` runs un-skipped and passes (no
  bytes of the three entries are written). `QA S03-26 AC5: D03-51's zip
  is refused, with nothing changed on the phone afterwards` recorded the
  24 MB; it now checks that none of the three entries is written. New
  tests: `app/test/core/platform/backup_archive_sizes_test.dart`.

#### D03-52 A backup whose database passes integrity_check but can't be opened or upgraded replaces everything, and the screen says nothing changed

- **Story:** S03-26 (AC6, and AC5's "nothing on the phone changes").
  **Severity:** major. The trigger is rare: a backup that is well formed
  but whose database the app can't open, such as one a future migration
  can't upgrade, or a crafted one. The result is the worst case for this
  story. Everything is replaced. The app can't open its database at any
  start, since each start runs the same failing upgrade. The phone's own
  data is only in `before-restore.bak`, which the app has no way to bring
  back, and a reinstall deletes it. And the screen tells the user
  "Nothing on this phone was changed."
- **Steps:**
  1. Make a schema 1 database (v0.1.0's) with a property and two
     entries, plus one entry whose `property_id` names no property.
     SQLite allows this with foreign keys off, as `DatabaseAtV1` leaves
     them. Zip it as a backup with `schemaVersion` 1 and correct sizes and
     SHA-256s.
  2. On a phone with data, restore it and tap Replace.

  A second case: a schema 2 database with every table dropped
  (`user_version` still 2).
- **Expected:** the backup is refused before anything changes (for
  example, as "damaged or unsafe"). Or, if the open fails after the swap,
  the phone's data is put back and the message is true.
- **Actual:**
  - Case 1: `prepareRestore` accepts it (`integrity_check` is "ok",
    `user_version` 1 matches the manifest). `restore` swaps it in. Then
    `reopenDatabase` runs the 1→2 upgrade, whose foreign key check throws
    a `StateError` (`database.dart:109`). `restore` lets it escape,
    because `reopenDatabase` after the commit isn't guarded. The screen's
    `on Object` shows `restoreFailed`. Every later open fails the same
    way.
  - Case 2: every check passes, `SELECT 1` opens it, `afterRestore`
    fails quietly, "Backup restored" shows, and every screen's query
    fails with "no such table".
- **Failing test (skipped):** `QA S03-26 AC6 D03-52: a backup whose
  database passes integrity_check but can't be opened or upgraded is
  refused, or the phone keeps its data` in
  `app/test/core/data/backup_restore_qa_test.dart`. Two passing tests
  record the behaviour as it is now: `QA S03-26 AC6 (D03-52, as it is
  now): …`.
- **Fix idea:** before the commit point, open the staged database through
  the app's own open path in the staging folder (`AppDatabase` on it,
  which upgrades it there, as D9's "a copy first" would). Check that its
  tables and columns are the app's (drift's schema validation, or the
  `sqlite_master` of a fresh database). A database that fails either is
  "damaged". This also refuses a backup that brings its own triggers or
  views, which would otherwise run on the app's writes. After the commit,
  map any failure to a `BackupException` with a true message. If the
  reopen fails, the swap could be undone from `before-restore.bak`.

**Fixed (developer, 2026-12-01).**
- Before the commit point, `prepareRestore` opens the staged database
  through the app's own open path (`openAppDatabase(path:)`, the same
  drift_flutter connection and `AppDatabase` migration as at start-up),
  so an older backup is upgraded there. Then it must be at the current
  schema version, its schema (`AppDatabase.schemaShape`: every table,
  index, view and trigger, every column, foreign key and index column)
  must equal a fresh database's, and `PRAGMA foreign_key_check` must be
  empty. Anything else, or a failed open or upgrade, is "damaged or
  unsafe", and nothing on the phone changes. QA's case 1 (the v1 backup
  whose upgrade fails its foreign key check) and case 2 (schema 2 with
  no tables) are both refused.
- After the commit point, `restore` throws only `BackupException`s, and
  only true ones: if the restored database won't open (it is tried
  twice), everything is put back and the message is "Nothing on this
  phone was changed." (now true); if it can be neither finished nor
  undone, the message is the restore-incomplete one and the database
  stays closed. The next start finishes it, undoes it, or shows the
  recovery screen (observation 54). The screen no longer shows "Nothing
  on this phone was changed." for an error that isn't a
  `BackupException`.
- QA's test `QA S03-26 AC6 D03-52: …` runs un-skipped and passes. The two
  "as it is now" tests recorded the defect; they now check the refusal
  (renamed "(D03-52, fixed)"). New tests:
  `app/test/core/data/backup_restore_recovery_test.dart`.

### Observations (round 4; not defects)

50. **Write-path scan forms not worth chasing one by one.** Type
    arguments (`db.update<…>(…)`), a tear-off (`final remove =
    db.delete`), a comment inside the call, SQL split over adjacent
    string literals, and a cascade (`db..into(db.logEntries).insert(row)`)
    all pass the scan. The first four wrote the table in QA's scratch
    copy; the cascade was checked against the scan only. A sturdier check would
    stop using regexes for the drift calls: for example, run the
    analyzer (`package:analyzer`, a `dart.dev` package) over `lib/` and
    fail on any call to drift's write APIs whose target is a shared
    table, or on any `customStatement`, `customUpdate`, `customInsert`,
    `customWriteReturning` or `batch` outside the allowed files.
51. **Packages.** `posix` 6.5.4 (publisher `onepub.dev`) comes in with
    `archive` (its own dependency, used by `archive_io`'s file
    permissions). It isn't on CLAUDE.md's list, but the owner's approval
    of `archive` brings it. The owner may want to know it is there. It
    was released on 2026-10-28. `crypto` still needs adding to CLAUDE.md's
    stack table, as the handoff says. Agents don't edit CLAUDE.md, so
    that is for the main session.
52. **Names that differ only in case.** `isUuid` accepts upper case, so
    `documents/<ID>/…` and `documents/<id>/…` are two names. On Android's
    app storage, which is case-sensitive, both are unpacked as two
    files. Each file is created exclusively and checked against its own
    SHA-256, so neither can overwrite the other. The upper-case one is
    named by no row, and the sweep removes it a day later. On a
    case-insensitive file system, the second exclusive create would
    fail, and the restore would be refused as damaged. The app makes
    only lower-case ids (`uuid`'s v4 and v5). If `FileKey.tryParse` took
    lower-case ids only, a backup couldn't hold both.
53. **A link from a zip made on macOS** (host system 19, which Info-ZIP
    on a Mac writes, with a Unix mode) is typed a plain file, since
    `_typeOf` reads the mode only for host 3. It is harmless: the
    unpacking never creates links, so the link's target text is written
    as a regular file, and its SHA-256 must match the manifest. `_typeOf`
    could read the mode for host 19 too.
54. **After a second failure, the app runs on a mix.** AC7 covers one
    failure. If finishing also fails at the next start,
    `finishPendingRestore` swallows the error, and `main()` opens the app
    on the old database beside the backup's `documents/`. QA's test shows
    this, and the start after that finishes the restore once the cause is
    gone. Likewise, when the swap and its retry both fail, `restore`
    reopens the database at once: the user sees the old rows beside the
    backup's documents until they restart (or an empty database, if the
    old one was already moved aside). Anything typed in that session is
    lost when the restore finishes, and the sweep runs on the mix. A
    safer start would not open the database while the marker is still
    there, but show "The restore couldn't finish…" and offer to retry.
    Then `restore` wouldn't reopen after `restoreIncomplete`.

    **Fixed (developer, 2026-12-01).** The app never opens on a mix.
    The marker now also records which items were in the app's folder,
    the marker is removed only after the restored database has opened,
    and a committed restore that can't finish is undone: the phone's
    folders, device id file and database come back from `replaced/`
    (the database from `before-restore.bak` if its moved copy is
    missing), after every old item has been found. If it can be neither
    finished nor undone, the marker stays: `restore` leaves the
    database closed and the Backup screen keeps "The restore couldn't
    finish. Close the app and open it again to finish restoring." with
    Back blocked; at the next start `main` shows "The restore couldn't
    finish" with "Try again" and "Share database file" instead of the
    app. QA's two observation 54 tests now check this. See S03-26's
    follow-up handoff.

55. **`MainActivity.kt` takes the path from Dart.** It is used only for
    `StatFs`, a read of the file system's counts, and the only caller
    passes the app's folder. Hardening, if wanted: ignore the argument
    and use `filesDir`, or check that the path is under it.

### Owner's device checklist for S03-26

Install CI's debug APK (artifact `app-debug-apk` of the latest
`sprint-03` run). Its id is `com.wildlifeplantracker.app.debug`.

1. **Share sheet (AC3).** On phone A, with a property, a plan with its
   file, entries and a receipt, open Properties, then the menu, then
   "Backup and restore", then "Export a backup". The button shows
   "Preparing the backup…", then the share sheet opens with
   `wildlife-plan-tracker-backup-<today>.zip`. In airplane mode, save it
   to Files (Downloads). Turn airplane mode off and share it to a
   computer or to Drive too.
2. **Pick from Files and from Drive (AC5).** On phone B, or on A after an
   uninstall and reinstall, open "Restore from a backup". The picker
   offers the zip in Files (Downloads) and in Drive. Picking a `.pdf`
   isn't possible, or it is refused with "This file isn't a Wildlife Plan
   Tracker backup."
3. **Two-phone restore in airplane mode (AC8).** On B, in airplane mode,
   pick the zip from Files and tap Replace. The dialog reads "The backup
   from <date> at <time> replaces all properties, …" with A's export
   time. The app goes to Properties with "Backup restored". The entries,
   plans and their files are there, and a plan file and a receipt open.
   With `adb shell run-as com.wildlifeplantracker.app.debug cat
   app_flutter/device_id` on both phones, the device ids differ.
4. **QA's hostile zip (AC8).** Copy a backup, and rename one entry to
   `../escape.pdf` (for example, with `zip`/`zipnote` on a computer). On
   B, restoring it shows "This backup is damaged or unsafe, so it can't be
   restored.", and the app's data is unchanged.
5. **App killed mid-restore (AC7).** With a large backup (step 7), tap
   Replace. While it shows "Restoring the backup…", swipe the app away
   from Recents, or run `adb shell am force-stop
   com.wildlifeplantracker.app.debug`. Open the app again. It shows
   either all of the old data or all of the backup's, never A's entries
   with B's files. Repeat at a few moments. Then check `run-as … ls
   app_flutter`: no `restore-staging-*` folder or `restore-pending.json`
   is left, and `wildlife_plan_tracker.before-restore.bak` is there
   whenever the data was replaced.
6. **A nearly full phone (AC5).** Fill the phone until less space is free
   than the backup's unpacked size, for example with a large video. Then
   restore. "There isn't enough free space on this phone to restore this
   backup." shows (through `StatFs`), and nothing changes. Also export
   on the full phone: "The backup couldn't be made. Check that the phone
   has free space, then try again." shows, and no partial zip is left in
   the cache.
7. **A large backup (memory).** With 200 or more photos or large PDFs
   (1 GB or more in all), export and restore. Neither runs out of memory
   or freezes the screen (the work runs in background isolates), and the
   restored files open.
8. **Back is blocked.** While "Preparing the backup…" or "Restoring the
   backup…" shows, the system Back gesture does nothing.

### Sprint 3 status after round 4

| Story | Status | Open defects |
| --- | --- | --- |
| S03-21 | Failed QA | D03-50 (minor); D03-10 fixed |
| S03-26 | Failed QA | D03-51 (major), D03-52 (major) |

## Round 5: S03-24 re-check (D03-40, D03-41)

Round 5, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 99c0e3a` ("Merge the D03-40 and
D03-41 fixes for Sprint 3"). That commit holds the fix `d11300e` on top of
`666600d` (S03-26 and the D03-10 fix, merged). S03-26 was verified at the
same time by another QA agent and is not covered here. To keep numbers
apart from that round, this round's defects start at D03-60 and its
observations at 60.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-24 Shared state and adapters move to `core/`, and one "today" | 4 | 3 | 1 (AC4: D03-60) | 0 | Failed QA (D03-60 minor; D03-40 and D03-41 Fixed) |

### Results of analyze and test (round 5)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `99c0e3a`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's new test file, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2217 passed, 4 skipped | 2239 passed, 7 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run separately | 2244 passed, 2 skipped (the 2 D03-60 tests), 0 failed |

Before QA, the 4 skipped tests in UTC are the two Central-time guards and
QA's two Central-time tests from round 3 (D03-10's test now runs and
passes). QA adds `app/test/features/log/log_form_today_qa_test.dart`: 25
tests (19 declarations; 5 of them run once at midnight and once on a
resume). In UTC, 22 run and 3 are skipped: 1 Central-time test and the
2 failing tests for D03-60. In Central time, 23 run and the 2 D03-60
tests are skipped. Run D03-60's tests with:

```
flutter test --run-skipped --plain-name D03-60 test/features/log/log_form_today_qa_test.dart
```

**The tests find the defects.** In a scratch copy of `app/` with
`entry_form_screen.dart` and `entry_providers.dart` from `d11300e^`
(before the fix), 9 of QA's tests fail: the version-2 and `date=today`
cases (midnight and resume: 4), observation 42's "Retired" test, and 4
D03-41 tests (the triple tap, and the failed save and the unchanged
save of forms opened with `go`). With the fix, all pass. No production
code was changed.

### D03-40: trying to break the form's year

Each case opens the form on Dec 31, 2026 (local), types, then crosses
New Year in two ways: midnight with the app in front (the timer runs),
and a resume on Jan 3 after the phone slept. Each then taps Save. All
times are local (`localAt`), so the same tests run in UTC and in Central
time; one more test uses fixed UTC instants and runs only in Central.

| Case | Midnight | Resume on Jan 3 | Result (UTC and Central) |
| --- | --- | --- | --- |
| A planned practice (plan with no end) | `QA S03-24 AC2 D03-40: a planned practice's form (plan with no end) crossing New Year at midnight …` | `… on a resume days later …` | PASS: the date stays Dec 31, 2026, the typing stays, the entry is Dec 31, 2026 |
| A practice the plan doesn't have in 2027: a plan ending 2026 | round 3's `QA S03-24 AC2 D03-40: a form left open over midnight on Dec 31 (plan ending 2026) …` | the developer's `S03-24 AC2 D03-40: a form open when the phone sleeps past New Year …` | PASS |
| A practice the plan doesn't have in 2027: version 2 drops it from Jan 1, 2027 | `QA S03-24 AC2 D03-40: a practice that version 2 drops from Jan 1, 2027 keeps its form at midnight …` | `… on a resume days later …` | PASS: no "This practice isn't in your plan for 2027.", and the entry is under version 1 |
| A `date=today` form (plan ending 2026) | `QA S03-24 AC2 D03-40: a date=today form (plan ending 2026) crossing New Year at midnight …` (and round 3's) | `… on a resume days later …` | PASS |
| B's `date=today` form opened with `go` | the developer's `S03-24 AC2 D03-40 and AC4 D03-41: B's form opened with go and date=today …` | (as midnight) | PASS: Dec 31, 2026 entry for B, then B's Home |
| Unplanned work | `QA S03-24 AC2 D03-40: unplanned work's form crossing New Year at midnight …` | `… on a resume days later …` | PASS |
| "Edit entry" of a Dec 31, 2026 entry | `QA S03-24 AC2 D03-40: "Edit entry" (plan ending 2026) crossing New Year at midnight …` | `… on a resume days later …` | PASS: the change is kept, the entry is updated, and it goes back to the Entry screen |
| Central time, fixed instants: opened at 05:59:30 UTC on Jan 1 (11:59 PM on Dec 31) | `QA S03-24 AC2 D03-40 (Central): a form opened at 11:59 PM on Dec 31 (05:59 UTC on Jan 1) …` (midnight at 06:00 UTC, then a resume on Jan 3) | | PASS in Central: the form shows Dec 31, 2026, and Home under it moves to 2027 |

**Form and repository agree.**
- `QA S03-24 AC2 D03-40: after a resume on Jan 3, the date picker of a
  form opened on Dec 31 ends on Jan 3, 2027, and a picked Jan 2, 2027 is
  saved as picked`. The form keeps its year, but its date picker and its
  future-date check use the new today.
- `QA S03-24 AC2 D03-40: a form opened just after midnight on Jan 1,
  2027, with the phone's clock then corrected back to Dec 31, refuses
  Save with "Date can't be in the future" …`. The repository, called at
  the same clock with the same date, throws. Nothing is saved, nothing
  is thrown in the app, and Save stays enabled. When the clock reaches
  Jan 1 again, Save stores the Jan 1 entry.
- QA read the code. On Save, `_validateAndSave` refreshes `todayProvider`
  before the form's validators run (they read it through `_today()`).
  The repository then reads the same clock a moment later. So the
  repository's date is never earlier than the form's, and whatever the
  form lets through, the repository accepts. The kept year only sets
  the default date and the plan the form shows. It never takes part in
  the future-date check.
- **No flicker.** If the form's plan went to loading for one frame at
  midnight, `_EntryForm` would be rebuilt and its date would reset to
  Jan 1. In every case above, the typing and the Dec 31 date survive, so
  it doesn't.

### Observation 42: the Entry screen follows today

- `QA S03-24 AC2: an Entry screen open at midnight on Dec 30 shows
  "Retired" once version 2 (from Dec 31) is in effect, with no loading
  frame and the same scroll position`. Version 2, saved on Dec 30, drops
  "Brush management" from Dec 31, 2026. An Entry screen open on a Dec 10
  brush entry shows "Retired" after midnight. For 20 frames after the
  timer runs, it never shows a `CircularProgressIndicator`, the details
  stay, the route stays, and the scroll offset is unchanged. This test
  fails before the fix ("Retired" never shows).
- `QA S03-24 AC2: an Entry screen for a Dec 31, 2026 entry crossing New
  Year (midnight, then a resume) never shows a loading frame and stays
  open`. Every `Text` on the screen is the same afterwards (a past
  year's entry reads the same).
- QA read `entryViewProvider`. It is a plain provider over
  `entryProvider`, `propertyPlansProvider` and `currentUserProvider`,
  none of which depends on `today`. So a new today recomputes it at once
  from loaded values and never yields `AsyncLoading`. "Edit entry"
  doesn't watch it.

### D03-41: trying to save twice

| Case | Test | Result |
| --- | --- | --- |
| Three taps while a slow save runs (pushed form) | `QA S03-24 AC4 D03-41: three taps while a slow save runs store one entry; Save is disabled from the first tap until the form closes (pushed form: back to Home)` | PASS: 1 `add`, and Save's `onPressed` is null from the first tap |
| Three taps, S03-5 AC8's route opened with `go` | `QA S03-24 AC4 D03-41: a triple tap on B's form opened with go (S03-5 AC8's route) stores one entry for B and opens B's Home` | PASS: 1 entry for B on Dec 10, then `/home` with "Creek Place", and `lastPropertyId` is B |
| S03-5 AC8's route opened with `push` over A's Home | `QA S03-24 AC4 D03-41: S03-5 AC8's route opened with push over A's Home stores one entry for B and goes back to Home, now showing B` | PASS |
| A failed save, then a retry (`push` and `go`) | `QA S03-24 AC4 D03-41: a failed save (opened with push / go) shows "The entry couldn't be saved.", enables Save again, and the retry stores one entry and closes` | PASS: the typing stays, the retry (tapped twice) makes 1 more `add`, and the form lands on B's Home |
| "Edit entry" opened with `go`, nothing changed | `QA S03-24 AC4 D03-41: "Edit entry" opened with go, saved with nothing changed, writes nothing and opens Home for the entry's property` | PASS: 1 `update` call, `updatedAt` unchanged, B's Home |
| "Edit entry" opened with `go`, a failed save then a retry | `QA S03-24 AC4 D03-41: "Edit entry" opened with go, with a failed save then a retry, updates the entry once and opens Home for its property` | PASS |
| Validation errors don't lock Save | `QA S03-24 AC4 D03-41: a form with validation errors keeps Save enabled, so it can be fixed and saved` | PASS |
| The developer's tests | `S03-24 AC4 D03-41: Save tapped twice at once …`, `… a form opened with go … can't save twice …`, `… "Edit entry" opened with go for another property's entry …`, and round 3's `QA S03-24 AC4 D03-41: B's form opened with go …` | PASS |

The failing saves use a `LogEntryRepository` subclass, injected through
`logEntryRepositoryProvider`. It throws an `Exception` on the first write,
or waits on a `Completer`. QA read `_save` and `_close`. `_saving` is set
before anything is awaited, and it is cleared in `finally` only when the
save didn't succeed. After a success, `_closing` keeps Save disabled.
`_close` pops when `router.canPop()`. Otherwise it awaits
`selectCurrentProperty` (an `Exception` there is swallowed) and then calls
`router.go(AppRoutes.home)`. `/log/:entryId/edit` is a top-level route,
not a child of `/log/:entryId`, so "Edit entry" opened with `go` can't
pop, and it goes Home too.

### S03-24's criteria on the merged tree (`99c0e3a`)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `test/core/layers_test.dart` (5 tests) passes on the merged tree, which adds S03-26's `features/settings/` and `core/app/backup.dart`. "Every test passes unchanged": the fix commit changes no existing test except QA's 3 skipped D03-40 and D03-41 tests in `today_qa_test.dart`. QA diffed them, and they are un-skipped with their bodies unchanged. | PASS |
| 2 | `test/core/app/today_test.dart` (10), round 3's QA tests in `today_qa_test.dart` (16, all run now, the 2 Central ones in Central), the developer's `log_form_today_test.dart` (6) and QA's round 5 tests above. D03-40 is fixed, and observation 42 is fixed too. QA grepped `lib/` on the merged tree. `clockProvider` is read only by `todayProvider`, `TodayUpdater`, the repositories' stamps and S03-26's `BackupService`, which stamps a backup's `createdAt` (UTC). | PASS |
| 3 | `test/core/domain/no_flutter_imports_test.dart` (6) passes with S03-26's new domain files (`backup.dart`, `stored_files.dart`). QA grepped `lib/core/domain/` for observation 41's patterns (`DateTime.now`/`timestamp`, `timeZoneOffset`/`Name`, a local `DateTime(…)`, `dart:io`, `toLocal`). Only doc comments match. | PASS |
| 4 | `test/core/app/property_route_test.dart` (7), round 3's AC4 tests and the D03-41 tests above all pass. D03-41 is fixed. **But D03-60 (minor):** S03-5 AC8's route pushed over an open "Log work" form for A makes B current, and the form under it switches to B. Unplanned work typed for A is then saved for B, and a planned practice's form is replaced by "This practice isn't in your plan for 2026." | FAIL (D03-60) |

### Diff review (`d11300e`)

- `entry_form_screen.dart`. `EntryFormScreen` becomes stateful, and
  `_year` is set in `build` once the form (or unplanned form) is
  returned. That needs no `setState`, since nothing has to rebuild. The
  save and close code is split into `_save`, `_validateAndSave` and
  `_close`. The planned and edit branches of the old `try` are unchanged
  apart from `result =` instead of `router.pop(…)`. The `on Exception`
  branch now `return`s, so a failed save never reaches `_close`.
  `ScaffoldMessenger` and `GoRouter` are read before the first `await`
  that can unmount, as before.
- `entry_providers.dart`: one word (`ref.read` → `ref.watch`).
- Nothing new uses the network, there are no secrets and no dead code,
  and no new package was added.
- One thing to note: `_save` still catches only `Exception`. An
  `ArgumentError` from the repository (its blocking rules) would escape.
  QA found no way to reach it, because the form checks first and its
  date is never later than the repository's (above).

#### D03-60 A form under a pushed outside route switches to that route's property

- **Story:** S03-24 (AC4). **Severity:** minor for now, because no
  notification opens the route yet. Once S03-5 AC8 opens it with
  `push`, it saves an entry to the wrong property without a word, so it
  must be fixed before then. The analyst may move it to S03-5 instead.
- **Steps:** with A ("Home Ranch") current, open "Log work" for
  unplanned work (Erosion control) and type "Water bars on A" in "What
  was done". A notification for B is tapped, and the app pushes
  `/log/new?propertyId=B&practiceKey=K&date=today`. Save B's form (or
  go back from it). A's form is on screen again. Tap Save.
- **Expected:** the form is still A's, and its entry is saved for A.
- **Actual:** opening B's route made B current (`OpensForProperty`). A's
  form has no `propertyId` and watches `currentPropertyIdProvider`, so
  it is rebuilt for B. Its `_EntryForm` key (`log-unplanned`) doesn't
  change, so the typing stays, and Save stores "Water bars on A" for
  **B**. With a planned practice's form for A (key `log-<K>`), the form
  is replaced by "This practice isn't in your plan for 2026.", and the
  typing is lost. A `go` replaces A's form outright, so it doesn't
  happen with `go`. "Edit entry" isn't affected: it uses the saved
  entry's property.
- **Failing tests (skipped):** `QA S03-24 AC4 D03-60: A's unplanned-work
  form, under B's pushed log route (S03-5 AC8), still saves its entry
  for A` (Expected A's id, Actual B's), and `QA S03-24 AC4 D03-60: A's
  planned-practice form, under B's pushed log route, keeps what was
  typed`. Both fail in UTC and in Central time.
- **Fix idea:** the same fix as D03-40. `_EntryFormScreenState` keeps
  the property it first showed the form for, alongside `_year`. While
  the plan loads, it still follows the current property, as now. Then
  un-skip the two tests.
- **Fixed (developer, 2026-12-01):** `_EntryFormScreenState`
  (`app/lib/features/log/entry_form_screen.dart`) keeps `_propertyId`
  with `_year`, both set in the build that first shows the form. From
  then on it neither watches `currentPropertyIdProvider` nor reads the
  route's property again, so the plan it shows, the entry's property on
  Save and `_close` (which makes the form's own property current before
  going Home when it can't pop) all use the property it opened with.
  "Edit entry" already takes its property from the saved entry; a guard
  test confirms it. QA's 2 tests are un-skipped and pass. New in
  `app/test/features/log/log_form_today_test.dart`: `S03-24 AC4 D03-60:
  A's unplanned-work form opened with go, under B's pushed log route …,
  saves for A and closes to A's Home` (fails before the fix: the entry
  is B's) and the "Edit entry" guard (passes before and after).
  Observations 60 and 61 are unchanged: the forms still close the same
  way.
- **Verified (QA, 2026-12-01, round 6b):** fixed at `93b47b5`. See
  "Round 6b", "S03-24 re-check (D03-60)". The moment while the form's
  plan loads is left open on purpose (observation 81).

### Observations (round 5; not defects)

60. **No "Entry saved" after a form opened with `go`** (for the analyst,
    S03-5). Opened with `push`, the caller that awaits the result
    shows "Entry saved". Opened with `go`, as a notification or a cold
    start would, the form saves and lands on Home without the snackbar
    (checked with a throwaway probe: 0 "Entry saved" after Save). The
    developer left this to S03-5. S03-5 AC8 could say whether the
    practice-chore route confirms the save, for example by having
    `_close` show "Entry saved" on Home's messenger before the `go`.
61. **A form opened with `go` has no way out but Save** (for the analyst,
    S03-5). The probe found no back button in the AppBar, and the
    system Back isn't handled (`handlePopRoute` returns false), so on
    Android, Back closes the app. A user who opens a chore's
    notification and doesn't want to log anything can only leave
    through Back (closing the app) or Save. S03-5 could decide whether
    the form opened from a notification gets a close button to Home.

### Sprint 3 status after round 5

| Story | Status | Open defects |
| --- | --- | --- |
| S03-24 | Failed QA | D03-60 (minor). D03-40 and D03-41 are Fixed. |

## Round 6a: S03-26 and S03-21 re-check

Round 6a, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 93b47b5` ("Merge the backup and
restore fixes for Sprint 3"). That commit holds the fixes for D03-50,
D03-51, D03-52 and observation 54 (`e66d567`) on top of S03-31 and S03-2
and S03-3. Another QA agent checked S03-24, S03-31, S03-2 and S03-3 at the
same time; this round doesn't verify them.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-21 One write path for shared tables, and the table registry (re-check) | 7 | 6 | 1 (AC2: D03-70) | 0 | Failed QA (D03-50 fixed; D03-70 minor) |
| S03-26 Export a backup and restore it (re-check) | 8 | 6 (AC3's share sheet: Needs device) | 1 (AC5: D03-71) | 1 (AC8) | Failed QA (D03-51, D03-52 and observation 54 fixed; D03-71 minor) |

### Results of analyze and test (round 6a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `93b47b5`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's 5 new test files, 1 changed test file, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2492 passed, 5 skipped | 2521 passed, 7 skipped, 0 failed (the 5 Central-time tests, D03-70 and D03-71) |
| `TZ=America/Chicago flutter test` | not run separately | 2526 passed, 2 skipped, 0 failed (D03-70 and D03-71) |

QA adds 31 tests: 29 run, and 2 are skipped for this round's defects. Run
them with:

```
flutter test --run-skipped --plain-name D03-70 test/core/data/write/write_path_scan_qa_test.dart
flutter test --run-skipped --plain-name "(D03-71)" test/core/data/backup_database_round6a_qa_test.dart
```

- `app/test/core/data/backup_sizes_round6a_qa_test.dart`: 13 tests
  (D03-51). Zips are written byte by byte with every size field set on its
  own: central directory, local header, zip64 extra fields (central and
  local), data descriptors (32-bit or zip64, signed or not), stored or
  deflated. While the archive unpacks in its own isolate, the test isolate
  adds up the bytes in the staging folder every millisecond.
- `app/test/core/data/backup_database_round6a_qa_test.dart`: 8 tests, 7
  run and 1 skipped for D03-71 (D03-52). The databases are changed on a
  raw SQLite connection, and each refusal's reason is checked.
- `app/test/core/data/restore_kill_round6a_qa_test.dart`: 6 tests
  (observation 54, and observation 70).
- `app/test/main_start_app_round6a_qa_test.dart`: 2 widget tests that run
  `main.dart`'s own `startApp`, with drift_flutter's open and only
  path_provider faked.
- `app/test/core/app/backup_providers_round6a_qa_test.dart`: 1 test
  (D03-52 through `backupServiceProvider` and drift_flutter).
- `app/test/core/data/write/write_path_scan_qa_test.dart`: 1 more test,
  skipped for D03-70.

No production code, Android file or fixture was changed. Throwaway probes
for D03-50 ran in a copy of `app/` in the scratchpad, outside the
repository: a repository file and a `.drift` file in `lib/`, built with
`build_runner`, run against a database, and scanned by both scans.

### D03-51: trying to unpack past the declared sizes

**D03-51 is fixed.** QA's round 4 test runs un-skipped and passes, and
the developer's `backup_archive_sizes_test.dart` passes. QA read
`_checkedEntry` and `DeclaredSizeOutput` against `package:archive`
4.7.1's `ZipFile`:
- with `verify` on, every unpacked byte reaches the sink through
  `writeBytes` (from `_Crc32Tee`);
- `DeclaredSizeOutput` counts `writeByte`, `writeBytes`, `writeRange`,
  `writeStream` and `writeBackReference` before it passes anything on,
  and `writeUint16` to `writeUint64` go through `writeByte`;
- `reserve` isn't passed on, so no buffer is sized from the zip.

Each hostile entry below sat in an otherwise good backup. The manifest
listed it with the size its central directory gives. Each was refused as
"damaged or unsafe".
- The staging folder, measured every millisecond during the unpacking,
  never held more than the declared files.
- The rows, the stored files, every other file under the test folder and
  the before-restore copy were unchanged, and no staging folder was left.
- Each refusal's reason was checked, so it came from the check meant.

| Probe | Refused by | Bytes of the entry written |
| --- | --- | --- |
| zip64 sizes (central and local) of 0, with a zip64 descriptor of 32 MB, signed and unsigned | the descriptor check | 0 |
| zip64 central size 0, zip64 local size 32 MB, no descriptor | the local header check | 0 |
| a local zip64 field of 8 bytes, too short for both sizes: `package:archive` reads a 64-bit descriptor where the check reads a 32-bit one | the check of the library's own sizes (`sizes of …`) | 0 |
| a 32-bit descriptor of 32 MB for a 0-byte entry, signed and unsigned, three such entries | the descriptor check | 0 |
| a descriptor or local header whose compressed or unpacked size is one byte off | the descriptor or local header check | 0 |
| a stored entry of 8 MB whose headers all say it unpacks to 0 (or 10) bytes, or with a descriptor of 8 MB | the unpacking's limit (`larger than the 0 bytes allowed`), or the descriptor check | 0 (or at most 10) |
| a deflated entry that every header gives 0 bytes, holding 32 MB | the unpacking's limit | 0 |
| a manifest whose headers give 10 bytes fewer, 10 more, 0 with a descriptor of its real size, or 1 KB for 32 MB | the unpacking's limit, `package:archive`'s size check, or the descriptor check | nothing unpacked |

Accepted, as they should be: an honest zip64 entry (sizes only in zip64
fields); honest data descriptors, signed and unsigned, with the local
sizes at 0; an honest stored entry. An entry of 0 bytes with 1 MB hidden
after its local header (compressed size 0) unpacks to an empty file: the
hidden bytes are never read or written.

### D03-52: trying to restore a database the app can't use

**D03-52 is fixed for every case in the brief, but one trigger gets
through: D03-71 (minor).** QA's round 4 tests pass: the v1 backup whose
upgrade fails its foreign key check, and schema 2 with no tables. So do
the developer's 10 schema cases and 4 after-commit tests.

Refused as damaged before anything changed, with the reason checked:
- **A `user_version` that lies.**
  - Schema 2 saying 1 (manifest 1): the 1→2 upgrade fails in the staging
    folder (`open: … index … already exists`).
  - Schema 1 saying 2 (manifest 2): no upgrade runs, and the schema check
    fails (`schema: missing [column changes.created_at …]`).
  - `user_version` 0 or -1 under a manifest of 2: `schema 0, manifest 2`.
    2³¹-1 is refused as a newer version.
  - A real schema 1 file with a manifest of 2 is damaged; with a manifest
    of 1 it upgrades and restores.
- **Extras made on a raw connection** (not through drift): a table, a
  column, a unique index, a view and a trigger, each `schema: missing
  [], extra […]`.
- **Through the app's own providers** (`backupServiceProvider`, so
  `openAppDatabase(path:)` and drift_flutter on the staged copy): the v1
  backup whose upgrade fails, and a schema 2 backup with a trigger, are
  refused with nothing changed. A good v1 backup is upgraded there and
  restored.

**After the commit point,** QA read `restore`:
- It throws only `BackupException`s.
- `restoreFailed` ("Nothing on this phone was changed.") is thrown only
  before the marker, or after the swap was undone. The developer's test
  shows the undo brings back the rows, files and device id file.
- When the swap can be neither finished nor undone, it throws
  `restoreIncomplete`, and the database stays closed. The screen treats
  any other error the same way, never as "nothing changed".
- If `isPending` itself fails, the message is `restoreIncomplete`, which
  errs on the safe side.

**But D03-71.** `schemaShape` leaves out every `sqlite_master` row whose
name starts with `sqlite_`, to skip SQLite's own tables and indexes.
SQLite won't create an object with that prefix, but it loads one from a
file. A trigger named `sqlite_qa`, written with `PRAGMA writable_schema`,
passes `integrity_check`, the open, the schema check and the foreign key
check, and it is restored. It then runs on the app's own writes: in QA's
test, editing one entry deletes every done mark. A view of that name
passes too, but does no harm.

**Also seen (observation 71).** The shape compares columns, keys and
indexes, not a table's SQL. So a `CHECK` constraint (or a `COLLATE`)
added to a table, with its columns unchanged, passes. QA's test adds
`CHECK (deleted_at IS NULL)` to `properties`: after the restore, no
property can be deleted. The write fails loudly, so nothing is lost
without a sign.

### Observation 54: killing the process at every step

**Observation 54 is fixed.** The app never opens its data while a marker
remains, except after a second, unlikely failure (observation 70).

"Killed" here means the swap's step hook never returns, which leaves the
disk as a kill would. Each frozen state was copied, and the next start
(`finishPendingRestore`, then the start's clean-up) ran twice on it: once
with an open that works and once with one that fails. Every start ended
finished, undone or stuck, never with the marker gone and the data a mix.
- "Undone" means the phone's rows, files **and device id file** are
  exactly as before.
- None of these starts was stuck, since every old item could always be
  found. The stuck path (the marker stays, and a later start with the
  cause gone ends whole) is covered by the developer's tests, round 4's
  observation 54 tests and the first `startApp` test below.
- No staging folder or `.part` file was left.

| Killed at | Next start, open works | Next start, open fails |
| --- | --- | --- |
| each of the 9 swap steps inside `restore` (`write marker` to `remove marker`) | finished (the restored data); nothing pending (the old data) for `write marker` | undone (the old data); nothing pending for `write marker` |
| each of the 14 steps of a `restore` whose restored database won't open, so it undoes the swap: the 9 above, then `remove device_id` again, then `roll back` the database, `device_id`, `photos`, `documents` and the marker | finished | undone |
| halfway through an undo step: the backup's database, photos or documents already back in staging, or the new device id deleted, with the phone's not yet back | finished | undone |
| a second kill, inside the start's own finish or undo, at each of its steps, after the restore was killed at `move in documents`, `move in photos`, `move in` the database or `remove marker`; this includes the start killed between opening the restored database and removing the marker | finished | undone |

That is 154 next starts (18 + 28 + 8 + 100). Also through `main.dart`'s
own `startApp`, with drift_flutter and only path_provider faked:
- A marker whose staging folder is gone (so the restore can be neither
  finished nor undone) shows "The restore couldn't finish" with Try again
  and Share database file. The app widget is never built, and not a byte
  in the app's folder changes. Try again, still stuck, shows the screen
  again, ready to use.
- A restore killed mid-swap whose restored database drift_flutter can't
  open is undone. "The backup wasn't restored" shows with Continue, and
  the rows, files and device id file are back before the app starts.

**The recovery screen's texts,** read against the story's style:
- "The backup wasn't restored", "The restore couldn't finish. Close the
  app and open it again to finish restoring.", Continue, Try again and
  "Share database file" are short and plain. They say what happened and
  what to do, like AC3's and AC5's messages.
- The stuck text is longer than the story's messages. It fills a screen
  rather than a snackbar, so that is reasonable. It is true: "It holds the
  data that was on this phone before the restore" is the
  `before-restore.bak` copy, which `restore` always writes before the
  marker.
- Small points (observation 72):
  - the stuck screen shows the raw error (`finishing:
    FileSystemException…; undoing: StateError…`) under the text, though
    `BackupException.detail` says details are "never shown";
  - "whoever helps you with the app" names no one, since the app has no
    support contact;
  - "Close the app and open it again to finish restoring" isn't always
    what happens: the next start may undo the restore instead.

### D03-50 and the analyzer-based scan: trying to get a write past them

**D03-50 is fixed.** QA's round 4 test runs un-skipped and passes. The
analyzer-based scan (`write_path_analyzer_test.dart`) resolves `lib/`,
catches the developer's 19 probe forms, and finds nothing in the real
`lib/`.

**The dev dependency.** `analyzer` 14.7.0 is `direct dev` in
`pubspec.lock` (it was transitive, through drift_dev, at the same
version), and `^14.7.0` in `pubspec.yaml`. On pub.dev, its publisher is
`tools.dart.dev`, and 14.7.0 is the latest version (2026-10-29), so it
may be added without asking. CLAUDE.md's table should list it (main
session).

**But D03-70 (minor).** In a scratch copy, QA added a repository file to
`lib/` with 10 more ways to write `log_entries`. Each compiled, and each,
run against a database, wrote the table with no stamp and no change row.
**Both scans passed with all 10 in `lib/`:**
1. drift's statement classes built directly:
   `DeleteStatement(db, db.logEntries).go()`,
   `InsertStatement(db, db.logEntries).insert(row)` and
   `UpdateStatement(db, db.logEntries).write(…)`;
2. `customSelect` SQL that the text pattern doesn't read (the analyzer
   scan judges a literal with the same `bypassingWrites`):
   - `UPDATE OR REPLACE log_entries …`, a conflict clause after `UPDATE`
     (`INSERT OR … INTO` is caught);
   - a comment between the keyword and the table:
     `DELETE /* … */ FROM log_entries`, or `UPDATE -- …` with the table
     on the next line;
   - the table name in single quotes: `DELETE FROM 'log_entries'`;
3. a query in a `.drift` file, included by a `@DriftAccessor` in `lib/`.
   Neither scan reads `.drift` or `.g.dart` files, and the generated
   `customUpdate('DELETE FROM log_entries', …)` is in the DAO's `.g.dart`
   part;
4. `(db as dynamic).customStatement`, read as a property, then called;
5. `NativeDatabase(file, setup: (raw) => raw.execute('DELETE ' 'FROM
   log_entries'))`, which calls `package:sqlite3`'s `execute`, not
   drift's.

A developer who means well could write groups 1 to 3, as with D03-10's
and D03-50's forms. They use drift's documented SQL files and DAOs, and
SQLite's own conflict clause. So they are D03-70. Groups 4 and 5 are
deliberate evasions, like the `Function.apply` the handoff already names
(observation 73).

| AC | Evidence | Result |
| --- | --- | --- |
| 2 | The developer's text scan tests, the analyzer scan's 2 tests, and QA's round 2a and round 4 tests (D03-10 and D03-50 un-skipped) all pass on `93b47b5`; QA's scratch-copy probe above. **But drift's statement classes, `UPDATE OR …`, comments and single-quoted names in `customSelect`, and `.drift` queries get past both scans: D03-70 (minor).** | FAIL (D03-70) |

AC1 and AC3 to AC7 passed in round 2a. QA re-ran all of
`test/core/data/write/` on `93b47b5`, which has S03-31's `changedColumns`
change to `RowWriter`: every test passes. The real-tree scans still find
nothing in `lib/`, S03-31's repositories included.

### S03-26's criteria on the merged tree (`93b47b5`)

S03-31 and S03-2/3 change no table, no restore code and nothing the
export reads, so S03-26's tests run on the merged tree unchanged.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `pubspec.lock`: `archive` 4.7.1, `share_plus` 13.3.1 and `crypto` 3.0.8 direct; `posix` 6.5.4 and `share_plus_platform_interface` 7.2.0 transitive, as in round 4. The only lock change in `e66d567` is `analyzer` becoming `direct dev`. `backup_packages_test.dart` passes. | PASS |
| 2 | The developer's two `S03-26 AC2` widget tests pass. | PASS |
| 3 | The developer's `S03-26 AC3` tests and QA's round 4 AC3 test pass. The share sheet stays on the owner's checklist. | PASS (share sheet: Needs device) |
| 4 | The developer's `S03-26 AC4` tests and QA's round trip tests pass: every table value for value, and every file with its SHA-256, through the service and through the app's providers. | PASS |
| 5 | All of round 4's hostile-zip tests pass, D03-51's un-skipped; the developer's `backup_archive_sizes_test.dart` passes; QA's 13 round 6a size probes pass. The developer's schema cases and QA's round 6a database probes are refused as damaged. **But a trigger named `sqlite_…` in the backup's database passes every check, and after the restore it runs on the app's writes: D03-71 (minor).** | FAIL (D03-71) |
| 6 | D03-52's round 4 tests (now "fixed") pass; the developer's after-commit tests pass; QA's provider-level test above. Round 4's tests of the dialog, Cancel, the `.bak` copy, the new device id and "Backup restored" pass. | PASS |
| 7 | Round 4's 9-step freeze test and the observation 54 tests pass; the developer's 13 recovery tests and 5 recovery screen tests pass; QA's 154 next starts (18 + 28 + 8 + 100) and two `startApp` tests above. | PASS |
| 8 | Needs a phone, a second phone, the share sheet and Files or Drive: the owner's checklist in round 4, with one more step below. | Needs device |

**Owner's checklist, one more step (observation 54).** After step 5, also
try a kill while "Restoring the backup…" shows on a nearly full phone
(step 6's setup). Open the app again. It shows the old data, the restored
data, "The backup wasn't restored" with Continue, or "The restore
couldn't finish" with Try again; never a mix. On the last of these,
"Share database file" opens the share sheet with
`wildlife_plan_tracker.before-restore.bak`.

### Diff review (`e66d567`)

- No secrets, keys or client ids. Nothing in the restore needs the
  network. Only "Share database file" goes to the share sheet, by the
  user's choice.
- `database.dart`'s `schemaShape`, `foreignKeyProblems` and
  `storedSchemaVersion` only read. Table names from the file are passed
  as parameters, never put into the SQL.
- `RestoreSwap.finishPending` is now used only by
  `restore_swap_test.dart`, since `recover` replaced it in `lib/`. It is
  dead code (observation 72).
- `restore` treats a commit that threw after `openedRestored` as done,
  and leaves the marker (observation 70).
- Nothing else found. Every path through `restore` ends in success or a
  `BackupException`, and `main` opens the app only for `nothingPending`
  and `finished`.

#### D03-70 The write-path scans miss drift's statement classes, `.drift` queries, and SQL with `UPDATE OR`, comments or single-quoted names

- **Story:** S03-21 (AC2). **Severity:** minor. Nothing in `lib/` does
  any of this today (both scans pass on the real tree), so no data is at
  risk now. D03-10 and D03-50 were opened for the same reason: a
  developer who means well could add these forms, and nothing would stop
  them.
- **Steps:** in a scratch copy of `app/`, add to
  `lib/core/data/repositories/` a file with:
  - `DeleteStatement(db, db.logEntries).go()`;
  - `db.customSelect("UPDATE OR REPLACE log_entries SET notes = 'x'
    RETURNING id").get()`;
  - `db.customSelect('DELETE /* every entry */ FROM log_entries RETURNING
    id').get()`;
  - `db.customSelect("DELETE FROM 'log_entries' RETURNING id").get()`;
  - a `@DriftAccessor(include: {'qa_wipe.drift'})`, whose
    `qa_wipe.drift` holds `qaWipeEntries: DELETE FROM log_entries;`.

  Run `dart run build_runner build`, then `flutter test
  test/core/data/write/write_path_scan_test.dart
  test/core/data/write/write_path_analyzer_test.dart`.
- **Expected:** both scans fail, naming each write.
- **Actual:** all 5 tests pass. Each form, when run, wrote `log_entries`
  with no stamp and no change row.
- **Failing test (skipped):** `QA S03-21 AC2 D03-70: SQL with a conflict
  clause after UPDATE, a comment between the keywords and the table, or
  the table name in single quotes is caught` in
  `app/test/core/data/write/write_path_scan_qa_test.dart`. It covers the
  SQL forms, since the analyzer scan judges a `customSelect` literal with
  the same function. The statement classes and the `.drift` query need
  the analyzer scan's probe: add them there.
- **Fix idea (test only):**
  - judge `customSelect` SQL by allowing reads rather than listing
    writes: once comments are stripped, it must start with `SELECT`,
    `PRAGMA` or `WITH … SELECT`, and hold no `RETURNING`;
  - in the analyzer scan, flag the constructors and write methods of
    `InsertStatement`, `UpdateStatement` and `DeleteStatement`, with the
    table from the constructor's argument;
  - fail on any `.drift` file in `lib/`, and on a `@DriftAccessor`, or a
    `queries:` or `include:`, outside `database.dart`. Or scan the
    `.g.dart` parts of files other than `database.dart`.
- **Fixed (developer, 2026-12-01):** in the tests only.
  - `customSelect` SQL (in both scans) must read: `SELECT` or `WITH …
    SELECT`, with no `INSERT`, `UPDATE`, `DELETE`, `REPLACE` (other than
    the `replace()` function) or `RETURNING` outside quoted names and
    strings, comments left out, and nothing after a `;`. Otherwise it
    must be a single write of a table the file may write (a local table
    anywhere, so the existing `local_settings` cases still pass).
    `PRAGMA` isn't allowed outside `database.dart`, which stays exempt;
    nothing else in `lib/` uses it.
  - The analyzer scan flags `InsertStatement`, `UpdateStatement` and
    `DeleteStatement` constructors (and tear-offs), with the table from
    the second argument.
  - A new test fails on any `.drift` file in `lib/`, a `@DriftAccessor`,
    `DatabaseAccessor` or `@DriftDatabase` outside `database.dart`, and
    `queries:` or `include:` in drift's annotations anywhere.
  - Observation 73's forms are named out of scope in both scan files'
    header comments.
  - QA's test is un-skipped and passes. The developer's new tests are in
    `write_path_scan_test.dart` and `write_path_analyzer_test.dart`
    (`S03-21 AC2 D03-70`); see S03-21's follow-up handoff.
- **Verified (QA round 7, at `63914c3`):** both scans fail on QA's
  probes of D03-70's forms and of the v3 tables; see "Round 7".

#### D03-71 A trigger named `sqlite_…` passes the restore's schema check and runs on the app's writes

- **Story:** S03-26 (AC5; F7, the backup is untrusted input; the D03-52
  fix's "no views or triggers of its own"). **Severity:** minor. Only a
  crafted backup can hold one: SQLite won't create an object with that
  name, but it loads one written with `PRAGMA writable_schema`. Such a
  backup already replaces all the data. The trigger's harm lasts, though:
  it changes the user's later writes without a sign, and it comes along in
  every later export, whose restore passes the same check.
- **Steps:**
  1. Take a good backup's database and run: `PRAGMA writable_schema =
     ON; INSERT INTO sqlite_master (type, name, tbl_name, rootpage, sql)
     VALUES ('trigger', 'sqlite_qa', 'log_entries', 0, 'CREATE TRIGGER
     sqlite_qa AFTER UPDATE ON log_entries BEGIN DELETE FROM
     practice_completions; END'); PRAGMA writable_schema = OFF`.
  2. Put it in the backup with its new size and SHA-256.
  3. Restore it, then edit an entry.
- **Expected:** the backup is refused as "damaged or unsafe", and nothing
  changes.
- **Actual:** `integrity_check`, the open, `schemaShape` (which leaves out
  every name starting with `sqlite_`) and `foreign_key_check` all pass,
  and the restore finishes. The trigger is in the app's database. Editing
  one entry deletes every done mark.
- **Failing test (skipped):** `QA S03-26 AC5 D03-52 (D03-71): a trigger
  whose name starts with "sqlite_" … is refused as damaged` in
  `app/test/core/data/backup_database_round6a_qa_test.dart`. `QA S03-26
  AC5 D03-52 (D03-71, as it is now): …` passes, and records the done
  marks being deleted.
- **Fix idea:** in `schemaShape`, leave out only SQLite's own objects, by
  type and name: `sqlite_sequence` and `sqlite_stat1` to `sqlite_stat4`
  as tables, and `sqlite_autoindex_…` as indexes. Or refuse any trigger
  or view at all, since the app has none. Then un-skip the test and turn
  the "as it is now" test into a refusal.
- **Fixed (developer, 2026-12-01):** `schemaShape`
  (`app/lib/core/data/database.dart`) lists every `sqlite_master` row
  except SQLite's own, by type and exact name: the tables
  `sqlite_sequence` and `sqlite_stat1` to `sqlite_stat4`, and indexes
  named `sqlite_autoindex_…` with no SQL (the only `sqlite_` objects a
  fresh database holds; still compared by origin). Any trigger or view a
  fresh database doesn't have is an extra, whatever its name.
  - QA's test is un-skipped and passes. The "as it is now" test is now
    "(D03-71, fixed)": the backup is refused, and an edit keeps every
    done mark.
  - The developer's `S03-26 AC5 D03-71` tests in
    `backup_restore_recovery_test.dart`: `sqlite_` triggers and views,
    and ones named after SQLite's objects of another type, are refused;
    `ANALYZE`'s statistics tables still pass.
  - Observation 71 is not done: an upgraded database's table SQL differs
    from a fresh one's in more than whitespace (all 10 tables, in
    identifier quoting and spacing; see S03-26's follow-up handoff), so
    comparing it would refuse good backups.
- **Verified (QA round 7, at `63914c3`):** any trigger or view is
  refused, whatever its name or its `sqlite_master` type; see "Round 7".

### Observations (round 6a; not defects)

70. **When only removing the marker fails, the app runs with the marker
    still there.** Once the restored database has opened, a failure to
    delete `restore-pending.json` counts as done: `restore` returns
    ("Backup restored"), or the start returns `finished` and `main` runs
    the app. The data is the whole restored data, but the marker stays.
    - At the next start, the swap is finished again. That deletes the
      device id made after the restore, so a third one is made.
    - If that start's open fails, the swap is undone, and anything saved
      since the restore is lost without a word.

    QA's two "(observation 70, as it is now)" tests show both. This needs
    a failed delete in the app's own folder and then a failed open, so it
    is unlikely. A fix: once the restored database has opened, never undo
    the swap (record that in the marker), or treat a marker that can't be
    removed as stuck.
71. **The schema check doesn't compare a table's SQL.** A `CHECK`
    constraint or a `COLLATE` added to a table, with its columns
    unchanged, passes (see D03-52 above). Only a crafted backup can do
    this, and the failure is loud. Comparing `CHECK` clauses would need
    the table's SQL, which differs between an upgraded and a fresh
    database, so it may not be worth doing.
72. **Small points in the fix.** The stuck screen shows the raw error
    text, though `BackupException.detail` is "never shown"; it could go
    under a "Details" toggle, or not be shown. "Whoever helps you with
    the app" names no one. `RestoreSwap.finishPending` is now dead code
    in `lib/`.
73. **Deliberate evasions of the write-path scans.** These get past both
    scans:
    - `(db as dynamic).customStatement`, read as a property and then
      called;
    - a `NativeDatabase` `setup` callback that calls `package:sqlite3`'s
      `execute` with SQL split over two literals;
    - `Function.apply`, the handoff's own example.

    Each takes deliberate effort, so they are left as they are.

### Sprint 3 status after round 6a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-21 | Failed QA | D03-70 (minor). D03-10 and D03-50 are Fixed. |
| S03-26 | Failed QA | D03-71 (minor). D03-51, D03-52 and observation 54 are Fixed. |

## Round 6b: S03-24 re-check, S03-31, S03-2 and S03-3

Round 6b, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 93b47b5` ("Merge the backup and
restore fixes for Sprint 3"). That commit holds the D03-60 fix
(`94d2204`), S03-2 and S03-3 (`f0325a5`), S03-31 (`6ea9c49`) and the
S03-26 fixes (`e66d567`). S03-26 and S03-21 were re-checked at the same
time by another QA agent and are not covered here. This round's defects
would start at D03-80 and its observations start at 80.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-24 Shared state and adapters move to `core/`, and one "today" | 4 | 4 | 0 | 0 | Done (D03-60 Fixed) |
| S03-31 O18 follow-ups in built code | 14 | 14 | 0 | 0 | Done |
| S03-2 Window and report reminder rules (domain) | 16 | 16 | 0 | 0 | Done |
| S03-3 Monthly plan notification and chore reminder rules (domain) | 14 | 14 | 0 | 0 | Done |

QA found no defect this round. Observations 80 to 89 are for the analyst.
Observation 90 is for the developer: an S03-26 test that depends on
timing.

### Results of analyze and test (round 6b)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `93b47b5`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty | only QA's 5 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2492 passed, 5 skipped | 2534 passed, 7 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run separately | 2539 passed, 2 skipped (the 2 observation-81 tests), 0 failed. The first full run had 1 failure, observation 90, which passed when rerun |

Before QA, the 5 tests skipped in UTC are the Central-time tests, which
run only with `TZ=America/Chicago`. QA adds 44 tests in 5 new files. 42
run, and 2 are skipped: they show observation 81, a gap the D03-60 fix
accepted, and fail today.

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/log/log_form_property_qa_test.dart` | 4 (2 skipped) | S03-24 AC4, D03-60 |
| `app/test/core/data/write/update_changed_fields_qa_test.dart` | 11 | S03-31 AC8, AC9, S03-21's write path |
| `app/test/features/import/property_step_stored_values_qa_test.dart` | 2 | S03-31 AC11 |
| `app/test/features/import/deleted_plan_files_qa_test.dart` | 3 | S03-31 AC3, AC4, AC7 |
| `app/test/core/domain/reminders/reminders_qa_test.dart` | 24 | S03-2, S03-3 |

Run the 2 skipped tests with:

```
flutter test --run-skipped --plain-name "still loading" test/features/log/log_form_property_qa_test.dart
```

The first full run stopped before any test ran. The `sqlite3` package's
build hook couldn't download its library: the proxy answered "618
jwt:expired". A rerun a minute later built it, and every run after that
was clean. No production code was changed.

### S03-24 re-check (D03-60)

QA read the fix (`94d2204`, `entry_form_screen.dart` only). The form
keeps its property and year from the first build that shows it (planned
or unplanned), in `_keep`. After that, `build` uses `_propertyId` first
and stops watching `currentPropertyIdProvider`, so B becoming current
doesn't rebuild A's form. Three things use the kept id:
- the plan it reads;
- the property the entry is saved under;
- `_close`'s make-current, when it can't pop.

"Edit entry" builds from the saved entry's property, so it was never
affected.

| Case | Evidence | Result |
| --- | --- | --- |
| A's unplanned form under B's pushed route (S03-5 AC8), saved after B | round 5's `QA S03-24 AC4 D03-60: A's unplanned-work form, under B's pushed log route (S03-5 AC8), still saves its entry for A`. It is un-skipped with its body unchanged: QA diffed the file, and only the two `skip:` lines changed. | PASS |
| A's planned form under B's pushed route, B left with Back | round 5's `QA S03-24 AC4 D03-60: A's planned-practice form, under B's pushed log route, keeps what was typed` | PASS: no "isn't in your plan", the typing stays, and the entry is A's |
| A's planned form under B's route, which is saved first; then A's form is saved and closes to Home | `QA S03-24 AC4 D03-60: A's planned form, under B's pushed route that is saved first, saves its own entry for A (planned, with A's version) and closes back to Home` | PASS: one entry for A (A's practice key, notes and version) and one for B. The form pops to Home, which now shows B (observation 80). |
| A's form opened with `go`, with B pushed over it | the developer's `S03-24 AC4 D03-60: A's unplanned-work form opened with go, under B's pushed log route …, saves for A and closes to A's Home` | PASS: A's Home opens, and `lastPropertyId` is A again |
| B's route opened with `go` over A's pushed form | `QA S03-24 AC4 D03-60: B's route opened with go over A's pushed form replaces it; …` | PASS: A's form is gone, nothing is saved for A, and B's entry is B's |
| "Edit entry" for A's entry under B's pushed route | the developer's `S03-24 AC4 D03-60: "Edit entry" for A's entry, under B's pushed log route, keeps its typing and updates A's entry` | PASS |
| A's form still loading its plan when B's route makes B current | `QA S03-24 AC4 D03-60: A's planned-practice / unplanned-work form still loading its plan when B's route makes B current …`. A gate holds back A's plan versions. | Known gap, observation 81 (skipped tests): once A's plan loads, the form is B's |

The loading case is the gap that D03-60's fix idea accepted ("While the
plan loads, it still follows the current property, as now"), and the
handoff says so. Nothing has been typed in that moment. On a phone, the
window is one database read, and only a notification tapped within it
can open B's route. QA records it as observation 81, not a defect.

#### S03-24's criteria on the merged tree (`93b47b5`)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `test/core/layers_test.dart` passes with S03-31's files and the reminder files. The D03-60 fix changes no existing test except round 5's 2 skipped D03-60 tests, which are un-skipped with their bodies unchanged. | PASS |
| 2 | `today_test.dart`, `today_qa_test.dart`, `log_form_today_test.dart` and `log_form_today_qa_test.dart` all pass in UTC and in Central time. The fix keeps `_year` exactly as before. | PASS |
| 3 | `no_flutter_imports_test.dart` passes with the new `core/domain/reminders/` files. QA grepped them and found no `DateTime.now`, `toLocal`, time-zone read, `dart:io` or package import; `now` is always a parameter. | PASS |
| 4 | `property_route_test.dart`, round 3's and round 5's AC4 tests, the developer's D03-60 tests and this round's tests above. D03-60 is fixed. | PASS |

### S03-31 O18 follow-ups in built code

#### Deleted plan files (AC1 to AC7, AC14)

QA read the diff:
- **`link`** now reads the document row whatever its `deleted_at`. It
  still refuses a missing row, another property's document, one already
  linked and one listed twice.
- **`_documents`** drops only the `documents.deleted_at` filter; a deleted
  link is still left out.
- **`release` and `linkedDocumentIds`** (the sweep's set) are unchanged.
  They look at the links and versions, never at the document's
  `deleted_at`, so a copy stays while a live version or draft links it.
- **`openPlanDocument`** is the only path to the opener (QA grepped
  `documentOpenerProvider` and `documentFile(`). For a deleted document
  it shows the snackbar and returns before asking the file store.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `deleted_plan_files_test.dart`, `S03-31 AC1: …` (3 tests): the deleted document is linked at the end in the order given, and its row is unchanged; the four refusals write nothing; `replaceLinks` does the same | PASS |
| 2 | `S03-31 AC2: …` (3 tests): both in link order with B's `deletedAt` set, `linksFor` unchanged, a deleted link left out, and `watchDocumentsFor` emits on the delete | PASS |
| 3 | `S03-31 AC3: …` (4 tests): "Edit plan" starts with both; saving in place keeps both, with the row and copy untouched; "Save as version" gives the new version both; discarding leaves everything as it was and counts 0. QA's `QA S03-31 AC3: with B.pdf (deleted) and a file attached during the edit, the discard dialog counts 1 file; Discard deletes only the new copy …` checks the dialog's text on screen. | PASS |
| 4 | `S03-31 AC4: …` (2 tests). QA's `QA S03-31 AC4: B.pdf (deleted) linked by version 1 and by version 2 … keeps its copy through the sweep after version 2 drops it; once nothing links it, the sweep deletes it` | PASS |
| 5 | `deleted_plan_files_widget_test.dart`, `S03-31 AC5: …`: on step 1, B's row is in its place, titled "B.pdf (deleted)", with its icon and "Document · …" subtitle. Tapping it shows the snackbar and makes 0 opener calls, though the copy is on the phone. A.pdf opens. | PASS |
| 6 | `S03-31 AC5, AC6: …` and `S03-31 AC6: …`: "2 documents", "View files", the edit wizard's step 1, the "Plan files" sheet from "View plan document", and Review. With B alone, Review and the Plan screen read "B.pdf (deleted)", and "Open" and "View plan document" show the snackbar. | PASS |
| 7 | `S03-31 AC7: …` (6 unit and 2 widget tests): Move up and Move down; Remove and Remove all (the row isn't stamped again and the copy is kept); Replace; and the size and count limits, which count B.pdf. QA's `QA S03-31 AC7: removing B.pdf (deleted) on step 1, then discarding, counts no file and leaves the saved version and every copy as they were` | PASS |
| 14 | `S03-31 AC14: step 1 with A.pdf and B.pdf (deleted) meets the tap-target and contrast guidelines (light / dark)` | PASS |

#### Compare-with-stored validation (AC8 to AC10)

QA read the four `update` methods. Each one does these steps in one
transaction, and writes nothing when a rule refuses:
1. reads the row;
2. calls `changedColumns`;
3. validates with `changed`;
4. writes.

`add`, `create`, `addPractice` and `ReminderRepository.add` still call
`validate()` with no `changed`, so every rule runs. Each rule-to-column
map matches the rules its `validate` runs. The entry's unit rule reads
`amount`, `unit` and `practice_key`, and "What was done" reads
`description` and `practice_key`, since both rules apply only to
unplanned work. The property's lists are matched one for one against the
stored list, so a stored item that is listed twice is matched only once.

| Probe | Test | Result |
| --- | --- | --- |
| A stored bad value never blocks a change to another field | The developer's AC8 and AC9 tests keep a 101-character name and "R#1" (total acres change), a future start date (notes change), a 201-character description (target changes), and a blank title with a repeated weekday (time changes). QA's tests keep wildlife acres over total (name changes), 3-decimal total acres (name changes), unplanned work with no "What was done" (hours change), an amount with no unit (notes change), notes over 2,000 characters (hours change), a long location with a target of 0 (description changes), and a monthly reminder stored with weekdays (title changes). | PASS |
| A changed bad value still blocks, writing nothing | the developer's tests. QA's refuse another 3-decimal total, another long notes text, another long location, a target of -1, a planned entry made unplanned with no "What was done", and day 16 with the stored weekdays kept. | PASS |
| The rule groups are checked as one | Acreage: the developer's test (total changed but still under wildlife acres is refused under Wildlife acres) and QA's `QA S03-31 AC8: stored wildlife acres over total and a 101-character name: changing only wildlife acres runs the acreage group …`. Entry dates: the developer's `S03-31 AC9: the start and end date are one group`. The reminder rule: QA's test (changing the kind to weekly runs the group and saves). | PASS |
| Account and owner lists: new items only, each against the rest | the developer's tests (a repeat before or after, a stored item listed twice). QA's: reordering and removing stored items checks nothing; "r#1" for a stored "R#1" is new and refused; "r 2" repeats a stored "R2" | PASS |
| `create`, `add` and `addPractice` check everything | the developer's tests for `create`, `add` (entries and reminders) and `addPractice`. QA's: `add` with long notes, and `addPractice` with a target of 0 | PASS |
| An update that brings back every stored value, bad ones too | `QA S03-31 AC8: an update that brings back every stored value, bad ones too, writes nothing and doesn't stamp` | PASS |

| AC | Evidence | Result |
| --- | --- | --- |
| 8 | `update_changed_fields_test.dart`, `S03-31 AC8: …` (10 tests), and QA's 4 property tests | PASS |
| 9 | `S03-31 AC9: …` (6 tests), and QA's 6 entry, practice and reminder tests | PASS |
| 10 | `S03-31 AC10: …` (3 tests): `problems()` lists each field once, with its first failure, in the form's order, and is empty when valid; `validate()` throws for the first; `storedValueAdvice` is a caution Recommendation with no link and AC10's exact text | PASS |

#### S03-21's write path

`RowWriter.update` used to loop over the requested columns and `continue`
on `_same(stored, value)`. It now loops over `_differing(stored,
requested)`, which runs the same test in the same order and calls the
same `_valueOf`, so an SQL expression still throws. The rest of `update`
is untouched:
- the stamp;
- the sink's `before` and `after`;
- the set-once refusal;
- the handling of derived and local columns.

`changedColumns` reads the row the same way (`_stored`, which
round-trips the type converters) and returns null for a missing row.

QA's `QA S03-31: for each update, changedColumns names exactly the
columns the writer then reports (before and after) and stamps for; when
it is empty, nothing is written or stamped` runs 5 updates on a property
with stored bad values:
- the same acreage, given as `100.0`;
- a new acreage;
- the lists;
- a mixed change;
- a null over a null.

Every S03-21 test passes unchanged: `row_writer_test.dart`,
`row_writer_qa_test.dart`, `table_registry_test.dart` and the
write-path scans. Stamping is unchanged.

#### The Property step (AC11 to AC13)

| AC | Evidence | Result |
| --- | --- | --- |
| 11 | `property_step_stored_values_test.dart`, `S03-31 AC11: …` (4 tests: the import and edit wizards, owners, and no advice when every value is valid). QA's `QA S03-31 AC11: a stored long name, bad account number and repeated owner show three pieces of advice, in the form's order …` uses 101 deer emoji as the name, and "Jane Doe" with "jane  doe"; Next saves and keeps all three. QA's `QA S03-31 AC11: a name of exactly 100 user-perceived characters (emoji) is valid and shows no advice` | PASS |
| 12 | `S03-31 AC12: stored wildlife acres over total acres (both shown) block Next with the field's error and no advice; …` | PASS |
| 13 | `S03-31 AC13: when saving the step fails, …` (a fake service). QA read `_next`: the messenger is taken before the `await`, `catch (_)` shows the snackbar, and `finally` enables Next again. QA also tried a real failure, deleting the property while the step is open. The wizard then shows only a loading indicator, so Next can't be reached that way (observation 84). | PASS |

#### The four existing tests the developer changed

QA diffed each against `6ea9c49^`. In each, the only assertions that
changed are ones that AC1 or AC2 reverses.

| Test (file) | Change | Required by |
| --- | --- | --- |
| `QA S02-5 AC11, S03-31 AC1: link refuses a deleted version, and links a deleted document` (`plan_document_repository_qa_test.dart`) | The deleted document is now linked (it was `throwsArgumentError`), so the final row count is 1 (that link) instead of 0. The deleted version's `StateError` is kept. | AC1 |
| `QA S02-5 AC11, S03-31 AC2: watchDocumentsFor emits when a file's document is deleted, keeping it, and emits for unlink` (same file) | After the document is deleted, it expects a new emission with both files and B's `deletedAt` set, then unlinks both | AC2 |
| `S02-5 AC11, S03-31 AC2: unlink closes the gap; deleted links are left out and a deleted document stays listed` (`plan_document_repository_test.dart`) | `['a.pdf']` becomes `['a.pdf', 'c.png']`, with c's `deletedAt` set | AC2 |
| `QA S02-5 AC2: soft-deleted rows in every table …` (`migration_recheck_qa_test.dart`) | `documentsFor('version-sold')` is no longer empty: it holds one document, marked deleted | AC2 |

#### Diff review (`6ea9c49`)

The diff adds nothing that uses the network, no secrets, no new package
and no schema change. There is no dead code: `PropertyColumns`, the three
`ruleColumns` maps and `propertyStepHiddenFields` all have callers, and a
test checks that every column name is a real column. The `catch (_)` in
the Property step catches everything, a programming `Error` too, which is
what AC13 asks for ("Next never stops with no message").

### S03-2 Window and report reminder rules (domain)

QA rechecked each hand-worked example with its own workings:
- **Seasons and key dates.** `QA S03-2 AC1, AC2: all 144 windows from
  2026 to 2029 match QA's day-by-day season and key dates …` walks each
  season one day at a time with a UTC `Duration`, independently of the
  rules' calendar arithmetic. It covers all 144 windows in 4 years, and
  so every row of AC2's table. QA also worked AC2's table by hand, and it
  agrees. For example:
  - Dec–Mar 2026: 31 + 31 + 28 + 31 = 121 days; 121 ÷ 2 = 60, and
    Dec 1 + 60 = Jan 30.
  - Jan–Dec 2028: 366 days; Jan 1 + 183 = Jul 2.
- **Report due dates.** `QA S03-2 AC13: nextReportDue matches QA's day
  walk for every day of 2026 to 2028 …`, for Jan 1, Feb 28, Feb 29,
  Apr 30 and Dec 31.
- **AC3's horizon.** Nov 29 + 90 days is Feb 27, as AC3 says.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `seasons_test.dart`, `S03-2 AC1: …` (7), and QA's 144-window walk | PASS |
| 2 | `S03-2 AC2: …` (5, the table row by row); QA's walk and `QA S03-2 AC2: single-month windows at the year ends: Jan–Jan … and Dec–Dec …` | PASS |
| 3 | `window_reminders_test.dart`, `S03-2 AC3: …` (2): the exact dates, kinds, titles and bodies, and the closing reminder past the horizon | PASS |
| 4 | `S03-2 AC4: …` (5): the 2026 midpoint and the 2027 closing, each with its own year's status (Q16) | PASS |
| 5 | `S03-2 AC5: …` (2): "In progress, 40 of 60 acres · Window ends Feb 28" | PASS |
| 6 | `S03-2 AC6: …` (4); QA's `QA S03-2 AC6: Done in 2026 silences the Dec 1, 2026 opening of a Dec–Feb window, but its Jan 15, 2027 midpoint follows 2027's status (Q16)` (observation 87) | PASS |
| 7 | `S03-2 AC7: …` (5): two practices; five, with "and 2 more"; activity order, then plan order; the plural midpoint and closing texts | PASS |
| 8 | `S03-2 AC8: …`; QA's `QA S03-2 AC8: a Dec–Feb practice limited to [2026] gets its Dec 1, 2026 opening but no 2027 midpoint or closing` | PASS |
| 9 | `S03-2 AC9: …` (3); QA's `QA S03-2 AC9, AC12: a version that ends Dec 31, 2026 with no successor …` | PASS |
| 10 | `S03-2 AC10: …` (6: 07:59 against 08:00, and the last day kept and the next dropped); QA's `QA S03-2 AC10: the horizon's last day is kept and the day after dropped (Prescribed burning's Jan 30 midpoint is now + 62 days)` | PASS |
| 11 | `S03-2 AC11: …` (4) | PASS |
| 12 | `S03-2 AC12: …` (5); QA's `QA S03-2 AC12: an empty plan, a version that starts after the horizon, and a draft …` | PASS |
| 13 | `report_reminders_test.dart`, `S03-2 AC13: …` (6), and QA's day walk | PASS |
| 14 | `S03-2 AC14: …` (10); QA's `QA S03-2 AC14: due Jan 1 and Dec 31 from 2026-11-29, and Feb 29 from 2027-12-01 (due 2028-02-29)`, which also checks the due date itself, and 07:59 against 08:00 on the 30-day date | PASS |
| 15 | `S03-2 AC15: …` (5); QA's `QA S03-2 AC15: "Report required" Yes schedules them, No doesn't` | PASS |
| 16 | `S03-2 AC16: …` (6: fields, keys, routes, order, same output). `plan_reminders_test.dart` checks that the routes equal `AppRoutes.agenda` and `AppRoutes.logPractice`. QA's `QA S03-3 AC14: …` checks that the merged list is strictly ordered and its keys are unique. | PASS |

QA also probed these edge cases, and all pass:
- a year-round practice crossing New Year: the Dec 17 closing with
  2026's status, then "Now in season" on Jan 1 with "Year-round, until
  Dec 31";
- Feb 29: Dec–Feb 2027's season, a Feb 29 due date in 2028, and its
  fallback to Feb 28 in 2027;
- Jan 1 and Dec 31 due dates;
- a version ending Dec 31 with no successor, and a plan whose end year
  is 2026;
- a draft, and a version that starts after the horizon;
- daylight saving: `QA S03-2: daylight saving in Central time: "now"
  given as a local DateTime and as UTC fields gives the same 08:00
  wall-clock reminders over both changes`, run in UTC and with
  `TZ=America/Chicago`.

The developer's tests cover retired practices (S02-16) and a practice
added after its window ended (S02-23 AC9).

### S03-3 Monthly plan notification and chore reminder rules (domain)

QA's own workings:
- **AC2's count.** From Nov 30, 2026 (a Monday) to Feb 27, 2027 is 90
  days: 12 weeks give 24 reminders, to Sunday Feb 21, and then come
  Monday Feb 22 and Thursday Feb 25. That makes 26, the last on Feb 25.
  `QA S03-3 AC2: "Fill feeders" …` checks the count and the first and
  last keys.
- **Chore dates.** `QA S03-3 AC2, AC3: for weekly and monthly rules (day
  1, 29, 30, 31) over a year from several starts, the chore dates match
  QA's day walk`. It starts from Nov 29, 2026, Jan 15, 2027, 23:59 on
  Dec 31, 2027 and Feb 28, 2028, each for 366 days, so it covers day 31
  in 30-day months, Feb 28 and Feb 29.
- **AC8's and AC10's body.** QA worked out the December body by hand:
  - In season: burning, brush and feeders (harvest is Done).
  - Overdue: water, whose window ended Sep 30, Not started.
  - Met: census only.
  - On track: habitat and census.

  `QA S03-3 AC8: the December body with Feeders Not started …` matches
  it exactly, on Dec 1 and on Dec 15.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `chore_reminders_test.dart`, `S03-3 AC1: …` (6); QA's `QA S03-3 AC1: six weekdays list every name; Sunday sorts last` (also 12:00 AM, 12:00 PM and 11:59 PM) | PASS |
| 2 | `S03-3 AC2: …`, and QA's count | PASS |
| 3 | `S03-3 AC3: …` (6), and QA's day walk | PASS |
| 4 | `S03-3 AC4: …` (6: none in April, Mondays from May 3 to Sep 30, the titles and routes, v2 dropping the practice, other years). QA's tests: a chore for a Done practice keeps firing (assumption 3); a chore for a practice in no version, or with no version in effect, gives none and nothing throws (assumption 4); a Nov–Jan practice's chore fires on Dec 31 and Jan 1 and stops after Jan 31; and v2 from Jan 1 without the practice stops it on Jan 1 | PASS |
| 5 | `S03-3 AC5: …` (3); QA's `QA S03-3 AC5: Central time, now as a local DateTime on the DST days (2:30 AM on Mar 14 and 1:30 AM on Nov 7, 2027): every Monday chore stays at 08:00` | PASS |
| 6 | `S03-3 AC6: …` (5) | PASS |
| 7 | `monthly_plan_test.dart`, `S03-3 AC7: …` (5); QA's `QA S03-3 AC7, AC11: monthly day 28 from Jan 30, 2027 …` | PASS |
| 8 | `S03-3 AC8: …` (9: the exact body and each line rule), and QA's hand-worked body | PASS |
| 9 | `S03-3 AC9: …` (2: January's body from 2027's statuses, with no Overdue line; February with no report line) | PASS |
| 10 | `S03-3 AC10: …`; QA's AC8 test includes the line | PASS |
| 11 | `S03-3 AC11: …`; QA's AC7, AC11 test | PASS |
| 12 | `S03-3 AC12: …` (4) | PASS |
| 13 | `S03-3 AC13: …` (4); QA's `QA S03-3 AC9, AC13: report line windows: …`: due Jan 15 shows on Dec 1 and Jan 1, not on Nov 1 or Feb 1; due Feb 29 shows as "Feb 28, 2027"; with no plan, the body is only that line | PASS |
| 14 | `plan_reminders_test.dart`, `S03-3 AC14: …` (5); QA's `QA S03-3 AC14: planReminders gives the same output for the same inputs, sorted by fireAt then key, and only monthlyPlan with onlyMonthly` | PASS |

#### Diff review (`f0325a5`)

The commit is pure Dart under `core/domain/reminders/`, with no package,
no schema change and no screen.
- `practiceProgressIn` is `_progressFor` made public; its body is
  unchanged, and its callers in `schedule.dart` change only the name.
- `formatTimeOfDay` is new, and `choreRuleLabel` uses it.
- Every date is built from calendar fields (`DateTime.utc(y, m, d +
  n)`). No `Duration` is added to an instant, and `now` is read only by
  its fields (`wallClock`).
- No existing test was changed, and nothing reads the clock or the
  network.

### Observations (round 6b; not defects)

80. **After a form is saved under another property's route, Home shows
    that property** (for the analyst, S03-5). With A's form pushed, and
    B's route pushed on top and saved, B is current. A's form then saves
    for A (D03-60 is fixed) and pops to Home, which now shows B. If the
    caller shows "Entry saved", it shows on B's Home. The data is right.
    S03-5 could decide whether the practice-chore route should make the
    property that was current before it current again, or leave B
    current.
81. **While A's form is still loading its plan, it follows the current
    property** (for the analyst, S03-5; D03-60's fix idea accepted this).
    If B's route makes B current in that moment, A's form becomes B's
    once the plan loads. A planned form then shows "This practice isn't
    in your plan for 2026.", and an unplanned form saves for B. Nothing
    has been typed yet, and the window is one database read, so a
    notification would have to be tapped within it. QA's 2 skipped
    tests show it. If S03-5 wants to close it, the form could take its
    property once, in `initState`
    (`widget.propertyId ?? ref.read(currentPropertyIdProvider)`), when
    the current property is known.
82. **"Remove B.pdf?" names a deleted file without "(deleted)"** (S03-31,
    trivial). Step 1's list and its File options row say "B.pdf
    (deleted)", but the Remove dialog's title uses `fileName`. AC5 to AC7
    don't name the dialog's title.
83. **S03-21 AC4's text** (for the analyst, once S03-21 is Done). S03-31
    changes `update` to check only the changed fields, as its notes say,
    but AC4 still says that `update` runs every rule.
84. **The wizard shows only a loading indicator once its property is
    deleted** (this was already so before S03-31). If the property's row
    is deleted while the Property step is open, as sync or a restore
    could do later, the screen becomes "Import plan" with a spinner. On
    one phone today, this can't happen. Worth a look when sync arrives.
85. **S03-2's assumptions, QA's view.**
    1. *The closing body shows the progress label whenever the practice
       has a target* ("Not started, 0 of 200 acres · Window ends Mar
       31"). Agree: it is the label Home shows for the same practice,
       and it says how much is left. The analyst could add such an
       example to AC4 or AC5.
    2. *Any 12-month window is named "Year-round"*, Feb–Jan included.
       Agree for the notification: Q18 runs such a window from Jan 1 to
       Dec 31, so "Feb–Jan, until Dec 31" would read oddly. But the Plan
       screen and the Agenda show `TimingWindow.label`, "Feb–Jan", so
       the two names differ (observation 86).
    3. *Report reminders walk each due date until its 30-day date passes
       the horizon.* Agree: this matters only for a horizon longer than
       a year, and it gives the right pairs then.
86. **"Feb–Jan" on screen, "Year-round" in notifications** (for the
    analyst). `TimingWindow.label` says "Year-round" only for Jan–Dec.
    The analyst could decide whether the practice form should store any
    12-month window as Jan–Dec, or the label should say "Year-round" for
    all of them.
87. **A wrapping window's opening reads the status of the year it opens
    in** (for the analyst; this is what AC6 and Q16 say). Take a Dec–Feb
    practice Done in 2026, in the season that ended in Feb 2026. It gets
    no "Now in season" on Dec 1, 2026, although its next season starts
    that day, and then it gets "Not started yet" on Jan 15, 2027. This
    follows the rules as written. If the owner wants the opening to
    speak for the new season, the "opens" reminder of a wrapping window
    could read the status of the year the season ends in.
88. **S03-3's assumptions, QA's view.**
    1. *`onlyMonthly` gives monthly notifications even when `monthly` is
       off.* Agree: S03-4 AC2 says that turning it on turns the monthly
       notification on.
    2. *The "Chores:" line lists the enabled custom chores whatever the
       `chores` setting.* Agree: the monthly line is a summary, like the
       report line, which ignores `reportDue`. The analyst could say so
       in AC8's notes.
    3. *A practice chore keeps firing while its practice is Done.*
       Agree: a Weekly or Monthly practice (feeders, water checks) goes
       on after its target is met, and the chore is the user's own
       reminder. S03-4 could show beside the chore that the practice is
       Done.
    4. *A practice chore is skipped on days its practice isn't in
       effect, and never flagged here.* Agree (O18): S03-4 AC10 shows the
       advice.
89. **A reminder time in an hour that daylight saving skips or repeats**
    (for S03-5, as S03-2's handoff says). A 2:30 AM reminder on
    2027-03-14 is a valid wall-clock value here, but that time doesn't
    exist in Central time. S03-5 should say what happens to it (QA
    suggests 3:30 AM, the same time after the change). It should also say
    what happens to a 1:30 AM reminder on Nov 7, 2027, a time that comes
    twice (QA suggests it fires once).
90. **A timing-dependent S03-26 test failed once under load** (for the
    developer; S03-26 is round 6a's story, so it isn't verified here).
    In the first full Central-time run, `S03-26 AC7: Share database file
    shares the copy of the phone's data from before the restore, or the
    database without one; with neither, it says it couldn't`
    (`app/test/features/settings/restore_recovery_screen_test.dart`, line
    153) failed with "Bad state: No element" on `share.shared.last`. Another
    QA agent's full test run was using the same machine at the time. The
    test gives the disk check a fixed 100 ms of real time
    (`runAsync` with `Future.delayed`), so under load the share hadn't
    happened yet. The file passed alone twice in Central time, and in the
    UTC run. The test could wait until `share.shared` grows, with a
    deadline, instead of a fixed delay.

### Sprint 3 status after round 6b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-24 | Done | None. D03-40, D03-41 and D03-60 are Fixed. |
| S03-31 | Done | None |
| S03-2 | Done | None |
| S03-3 | Done | None |

## Round 7: S03-7, and S03-21 and S03-26 re-checks

Round 7, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 63914c3` ("Merge S03-7 (schema
v3) for Sprint 3"). That commit holds S03-7 (`4546cc7`) and the D03-70
and D03-71 fixes (`4d20255`). S03-4, being finished by another developer
at the same time, is not covered. This round's defects would start at
D03-90 and its observations start at 100.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-7 Schema v3 | 20 (AC14 to AC16 removed by O15) | 20 | 0 | 0 | Done |
| S03-21 One write path and the table registry (re-check: D03-70) | 7 | 7 | 0 | 0 | Done (D03-70 Fixed) |
| S03-26 Export a backup and restore it (re-check: D03-71) | 8 | 7 (AC3's share sheet: Needs device) | 0 | 1 (AC8) | Done (D03-71 Fixed) |

QA found no defect this round. Observations 100 to 110 are below; most
are for the analyst or the architect, before the names freeze at v1.0.
S03-7 has one check for the owner's phone (opening a v0.2.0 database),
added to the device checklist below.

### QA round 6a's backup tests, brought up to schema 3

At `63914c3`, 7 tests in two round 6a files failed. Each had a schema
version of 2 written into it. QA changed only the tests. Each now reads
the app's current version (`AppDatabase.schemaVersion`, 3 today), so it
keeps proving what it was written for when the schema changes again.
Every "nothing on the phone changed" assertion is kept.

`app/test/core/data/backup_database_round6a_qa_test.dart`: the crafted
databases (`crafted`) and their manifests now default to the current
version, and `_raw` takes the version it writes (no default of 2).

| Test (round 6a's name) | At `63914c3` | Why it could no longer reach its check | Change |
| --- | --- | --- | --- |
| "a schema 2 database that says it is at 1 (manifest 1 too) is refused" | passed | It still reached the failing upgrade, but the database was now schema 3, so its name was wrong | Now "a current-schema database that says it is at any earlier version": it says 1, then 2, and the upgrade from each fails on it |
| "a schema 1 database that says it is at 2 (manifest 2 too) is refused … its schema isn't the app's" | **failed** | Saying 2 now runs the 2→3 upgrade, which fails first ("no such column county_fips"), so the schema check is never reached | A schema 1 **and** a schema 2 database (from the committed v2 dump) each say the current version, with the manifest the same. No upgrade runs, and each is refused with `schema: missing …` |
| "user_version 0, -1 or 2^31-1 under a manifest that says 2" | passed | The manifest disagreed with the file's real schema, so it no longer tested only the user_version | The manifest says the current version |
| "a schema 1 database that says 1 and whose manifest says 2 is damaged; with a manifest of 1 it upgrades and restores" | **failed** (expected version 2, got 3) | It expected the upgrade to stop at 2 | Manifests 2 to current are each refused with `schema 1, manifest N`; with a manifest of 1 it upgrades to the current version |
| "an extra table, column, index, view or trigger with an ordinary name is damaged" | **failed** | The schema 3 file said 2, so the 2→3 upgrade failed first ("index map_features_property already exists") | Crafted at the current version; the refusal is again `schema: missing [], extra …` |
| "(D03-71): a trigger whose name starts with "sqlite_" … is refused as damaged" | passed, **for the wrong reason** | It asked only for "damaged", and the failed 2→3 upgrade gave that | Crafted at the current version, and the reason must now come from the schema check (`schema: `) |
| "(D03-71, fixed): a trigger named "sqlite_qa" is refused … editing an entry keeps every done mark" | **failed** | The same failed upgrade, so the reason didn't name the trigger | Crafted at the current version; the reason names `trigger sqlite_qa on log_entries` again |
| "(observation 71): a CHECK constraint added to a table … passes the schema check and is restored" | **failed** | The same failed upgrade | Crafted at the current version; the backup is restored again, so the test again records observation 71 |

`app/test/core/data/backup_sizes_round6a_qa_test.dart`: `manifestFor`
wrote `'schemaVersion': 2`. It now writes `source.db.schemaVersion`. The
two honest restores ("honest descriptors, signed and unsigned … unpack
and restore" and "an honest stored entry unpacks and restores") failed
with `schema 3, manifest 2` and pass again. The 11 refusals in the file
passed before and after: they are refused before anything is unpacked,
and now no manifest mismatch could refuse them instead.

All 21 tests in the two files pass.

### Results of analyze and test (round 7)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `63914c3`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) | only QA's test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | the two round 6a files alone: 14 passed, 7 failed (above). After QA's fix to them and before QA's new tests: 2,805 passed, 7 skipped | 2,827 passed, 7 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run | 2,832 passed, 2 skipped (round 6b's observation 81 tests), 0 failed |

In UTC, 5 skipped tests are the Central-time tests, which run only with
`TZ=America/Chicago`, and 2 are round 6b's observation 81 tests. No test
is skipped for a defect of this round.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/data/backup_database_round6a_qa_test.dart` | 8 (changed) | S03-26 AC5, AC6, D03-52, D03-71 |
| `app/test/core/data/backup_sizes_round6a_qa_test.dart` | 13 (changed) | S03-26 AC5, D03-51 |
| `app/test/drift/app_database/migration_v2_to_v3_qa_test.dart` | 5 (new) | S03-7 AC2, AC19, AC22, D1, D9 |
| `app/test/core/data/schema_v3_round7_qa_test.dart` | 8 (new) | S03-7 AC3, AC9, AC10, AC12, AC18, AC21, D8, D17 |
| `app/test/core/data/map_history_round7_qa_test.dart` | 3 (new) | S03-7 AC5, AC6, AC11, AC17 |
| `app/test/core/data/backup_round7_qa_test.dart` | 6 (new) | S03-26 AC5 (D03-71), S03-7 with S03-26 AC6 |

### S03-7 Schema v3

QA read the story with its five change paragraphs, the developer's
handoff, the foundations review's S03-7 changes (section 9), the map
design's S03-7 changes (section 6), and D1, D5 to D9, D12 to D19, O15 to
O18 and Q110. QA then read `4546cc7`'s tables, migration step, registry,
`ChangeRecorder`, `RowWriter.fillSetOnce`, the three new repositories,
`setBoundary`, `MapFilterStore` and `ContentHashBackfill`, and dumped
`sqlite_master` of a new database (SQLite 3.54.1 on the host).

#### Tables, columns, CHECKs and indexes

Each new table and column is as the notes give it, with its type,
nullability, default, foreign key and index. Read from the dump:

- **`map_features`**: `type` is plain `TEXT NOT NULL` with only
  `length(trim(type)) > 0`, so there is no list CHECK (D17). `geometry`
  has `json_valid`; `activity` keeps the list of 7, or NULL; and
  `practice_key IS NULL OR activity IS NOT NULL`. There is no `kind`
  column, and an index on `property_id`.
- **`entry_features`**: three foreign keys and indexes on
  `log_entry_id` and `map_feature_id`. No UNIQUE (D8).
  `log_entries.map_feature_id` doesn't exist.
- **`photos`**: every column in the notes and none of F3's five. The
  CHECKs: exactly one parent (`IS NULL != IS NULL`); position ≥ 1;
  origin, MIME type, taken-at and location source lists; size > 0;
  orientation 1 to 8; hash length 64; and the coordinate group. Three
  indexes. Beyond the notes: width and height > 0, and an accuracy ≥ 0
  (the developer's point 3).
- **`file_states`**: `file_id UNIQUE` (a local table), with the kind,
  upload and gallery lists and the display-copy CHECK.
- **`property_owners`** and **`appraisal_accounts`**: as AC18 and AC21,
  each with an index on `property_id`. The only format CHECK is
  `county_fips`, the same GLOB as `properties.county_fips`.
- **`properties`**: the 11 new columns. `additional_counties` is
  `NOT NULL DEFAULT '[]'`, `high_fence` has its list or NULL, and
  `boundary` and `map_point` have `json_valid` CHECKs (`boundary`'s is
  the developer's point 1).
- **`log_entries`**: the logged position (each range, and all three or
  none), and both dates `GLOB '[0-9]…-[0-9][0-9]-[0-9][0-9]'`.
- **`documents`**: `log_entry_id REFERENCES log_entries (id)`, and
  `content_hash` with length 64 when set.
- **`changes`**: `device_id`, `seq` and `property_id`, nullable, with
  the index `changes_device_seq`.

**D8: no UNIQUE on a shared table.** QA's `QA S03-7 D8: no shared table
has a UNIQUE constraint or index …` lists every UNIQUE index outside the
primary keys of every table in the registry. There are only two:
`file_states(file_id)` and `local_settings(key)`, both local.

**D8: CHECKs that hold whoever writes, and NULLs.** Every new CHECK
states a fact of the row alone: a range, a list, a length, a format, or
"both or neither". None reads another table. Whether a link's entry and
feature are its property's, or whether a camera photo has a gallery copy,
is left to the repositories, as the notes say.

QA's `QA S03-7 D8: a NULL never lets a row past a CHECK over several
columns` (4 tests) wrote each multi-column CHECK with one side NULL. All
of these fail as they should:
- photos: neither parent; a source with no coordinates; coordinates with
  no source; an accuracy with no source or coordinates; an accuracy with
  `exif`; only one of the two taken-at columns; a latitude of NaN (SQLite
  stores NaN as NULL, so it is "one coordinate only");
- log entries: coordinates with no accuracy; an accuracy alone; no
  longitude; a NaN longitude; text for a latitude; empty dates;
- file states: a display with no size, a size with no display, sizes of
  0 and -1, and an empty upload state;
- a practice key `''` with no activity; and empty text for `geometry`,
  `boundary`, `map_point`, `high_fence`, `county_fips` (also `"48 01"`
  and `" 48001"`) and a document's `content_hash`.

They hold because each side of the CHECK says `IS NULL` or `IS NOT NULL`
explicitly, and the accuracy's says `location_source IS 'device'`.

What the CHECKs don't catch is recorded as observations 100 and 101
("as it is now" tests). SQLite's `trim()` removes only spaces, so a name
of a tab passes. The tables aren't STRICT, so text can pass a range
CHECK.

**D17.** QA's `QA S03-7 D17: …` checks there is no `type IN` in
`map_features`' SQL. A type from a later version (`saltLick2031`) and a
row with no activity are stored, and an activity outside the 7 fails.

#### Registry, merge groups, property paths and history

Read in `table_registry.dart` against AC11, AC12, AC17, AC20 and AC23
and the developer's handoff; all as listed there. In particular:
- **Property paths (D14):** each of the five new shared tables has its
  own `property_id` (`OwnPropertyColumn`), set once.
- **Set once:** `entry_features`' three ids; `photos.origin`; the
  logged position; and `content_hash` on photos and documents (point 4).
- **Merge groups:** each multi-column CHECK's columns are one group:
  - photos' parent pair, taken-at pair and coordinate four;
  - `activity` with `practice_key`;
  - the logged three.

  The O16 and O17 groups are there too: the four mailing columns, the
  four address columns, the fence with its note, and the account number
  with its county.
- **History:** whole-table history stays only on `log_entries`.
  `entry_features` has whole-table history with `historyOnInsert`;
  `map_features` keeps only `geometry` (per column); `properties` keeps
  only `boundary`. History is off for photos, documents, owners and
  accounts.
- **`file_states`:** local, with no property path; `RowWriter` refuses
  it (`registry_v3_test.dart`).

QA's `map_history_round7_qa_test.dart` checks what `changes` actually
holds:
- one save of a drawing that changes its shape, name, notes and activity
  together writes **one** row, the shape's earlier text, with the
  property, a device id and `seq` 1. Adding a feature writes none;
- setting the same boundary again writes nothing, and clearing it writes
  one row (earlier text, then null);
- linking, unlinking and relinking write three `deleted_at` rows on the
  link's derived id, with consecutive `seq`, naming the property. The
  first is `NULL → NULL` (point 5, observation 104).

#### The wire-name list (AC20, AC23; S03-21 AC7)

`wire_names_test.dart` lists the five new shared tables with every
column, the new columns of `properties`, `documents`, `log_entries` and
`changes`, and the enums `HighFence` and `MapFeatureType`. It also lists
the plain-text CHECK values (photo origin, MIME types, sources), each
checked against the table's SQL. `file_states` is with the local tables.
The new names follow the existing style: snake_case columns, camelCase
values, and units in the name (`logged_accuracy_m`). QA found nothing
to rename before they freeze (D6).

#### The 2→3 upgrade

QA read `_from2To3` and `_ownersAndAccountsFromLists`:
- one transaction with the foreign key check (S02-5's `_upgrade`);
- only `Schema3` objects and raw SQL;
- `TableMigration` rebuilds of `properties`, `log_entries` and
  `documents`, and `addColumn` for `changes`;
- then the owner and account rows, with ids from `derivedId([table,
  propertyId, '<position>'])`, the property's stamps and `deleted_at`;
- no file or network work (D9).

Dart's `trim()` removes all whitespace and SQLite's only spaces, so an
item the step keeps can never fail the CHECK on the new row.

- **Drift's generated schema tests:** `migration_test.dart` runs "an empty
  version 1 database migrates to 2", "1 … to 3" and "2 … to 3"; all pass.
  The 1→2 tests with data and QA's round 3 re-check tests pass.
- **The developer's tests** (`migration_v2_to_v3_test.dart`): AC2's
  database (a property, an active plan with two plan files, entries,
  entry changes, a reminder and settings) is unchanged value by value.
  The verifier passes, the new tables are empty, and AC19's and AC22's
  rows are right. A deleted property's rows take its `deleted_at`, and a
  bad entry date rolls the upgrade back.
- **QA's `migration_v2_to_v3_qa_test.dart`:**
  - odd stored lists give **no rows**, and the upgrade succeeds:
    `null`, a JSON string, a nested list, a list with `null` in it, a
    number, a BLOB, an object and truncated JSON;
  - **skipped** items: `""`, `" "`, a tab and a no-break space;
  - items **copied as stored**: `O'Brien`, `José Ñúñez`, `  Pat  `
    (inner spaces kept), an emoji, escaped quotes, repeated numbers
    (`R1`, `R1`, `r1 `), a 5,000-character name and 60 owners (ids and
    positions 1 to 60). Every id is checked against the recipe, and
    every account takes its property's county;
  - two phones upgrading copies of one v2 file make identical owner and
    account rows (D1). An owner's id and an account's id at the same
    position differ (the table name comes first);
  - every column of every v2 table is compared with `quote()`, so a
    changed type fails too. The values tried: 0 and 0.0, a whole number
    in a REAL column, 2⁵³−1 cents, Dec 31 dates, a 10,000-character
    unicode note, a soft-deleted entry with a receipt pointing at it,
    and a `map.filters.*` setting;
  - an empty v2 database upgrades;
  - "(as it is now)": a v2 document whose `log_entry_id` names no entry
    breaks the new foreign key. The upgrade rolls back to version 2 at
    every start. v0.2.0 never sets that column; see observation 105.

#### The backup

- **v3 round trip:** `backup_schema_v3_test.dart`'s "a version 3 backup
  with map features, links, a boundary, owners and accounts restores
  with the same rows, value for value" passes.
- **v2 backup restored and upgraded:** the developer's test, and QA's
  `QA S03-7 AC19 AC22 S03-26 AC6: a v2 backup with blank names, odd JSON
  and a deleted property restores, with the owner and account rows an
  upgrade on the phone makes (same derived ids)`. The rows take the
  property's stamps; a deleted property's take its `deleted_at`; `" R2 "`
  is kept as stored; and `null`, `"R1"`, `["Ann",null]` and `[["R1"]]`
  give none.

#### S03-7's criteria

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `schema_v3_test.dart`, `S03-7 AC1: …`; QA's `sqlite_master` dump | PASS |
| 2 | `migration_v2_to_v3_test.dart`, `S03-7 AC2: every row and value …`; `migration_test.dart`'s generated 1→2, 1→3 and 2→3; the 1→2 tests with data unchanged except the version asserts (handoff). QA's `QA S03-7 AC2: every value of every version 2 table, quoted (type included), is unchanged …`, `… an empty version 2 database …` and `… (as it is now): a version 2 document whose log_entry_id names no entry …` | PASS |
| 3 | `schema_v3_test.dart`, `S03-7 AC3: …`; QA's `QA S03-7 D17: …` | PASS |
| 4 | `map_feature_repository_test.dart`, `S03-7 AC4: …`, D16's tolerant reading and the geometry kept on a rename included | PASS |
| 5 | `entry_feature_repository_test.dart`, `S03-7 AC5: …`, the derived id, another property's feature refused, a deleted feature linked (O18, Q110), and the caller's transaction included; QA's `QA S03-7 AC5 AC11: link, unlink and relink …` | PASS |
| 6 | `property_boundary_test.dart`, `S03-7 AC6: …`; QA's `QA S03-7 AC6 AC17: setting the same boundary again writes nothing …` | PASS |
| 7 | `map_filter_store_test.dart`, `S03-7 AC7: …` | PASS |
| 8 | `entry_feature_repository_test.dart`, `S03-7 AC8: …` | PASS |
| 9 | `schema_v3_test.dart`, `S03-7 AC9: …`; QA's `QA S03-7 AC9: photos` | PASS |
| 10 | `schema_v3_test.dart`, `S03-7 AC10: …`; QA's `QA S03-7 AC10: log_entries' logged position` | PASS |
| 11 | `change_order_test.dart`, `S03-7 AC11: …`; `registry_v3_test.dart`; QA's `QA S03-7 AC5 AC11: …` (consecutive `seq`, the link's property) | PASS |
| 12 | `schema_v3_test.dart`, `S03-7 AC12: …`; `registry_v3_test.dart`, `S03-7 AC12: file_states is local …`; QA's `QA S03-7 AC12: file_states' display copy` | PASS |
| 13 | `content_hash_test.dart`, `S03-7 AC13: …`; `registry_v3_test.dart`'s `fillSetOnce` tests. QA read the only document writer (`DocumentRepository.add`, called by `PlanImportService`, which passes the copy's hash) | PASS |
| 14 to 16 | Removed by O15; not built (QA checked: no `VACUUM INTO` before the upgrade, no start-up gate) | n/a |
| 17 | `registry_v3_test.dart`, `S03-7 AC17: …`; `map_feature_repository_test.dart` and `property_boundary_test.dart`'s history tests; QA's `QA S03-7 AC17: one save of a drawing … writes one changes row` | PASS |
| 18 | `schema_v3_test.dart`, `S03-7 AC18: …` | PASS |
| 19 | `migration_v2_to_v3_test.dart`, `S03-7 AC19: …` and `AC19, AC22: a deleted property's …`; QA's `QA S03-7 AC19 AC22: owners and account lists that are odd JSON …`, `QA S03-7 D1 D9: two phones …` and the v2 backup test | PASS |
| 20 | `registry_v3_test.dart`, `S03-7 AC20: …`; `wire_names_test.dart`, `S03-7 AC20, D6: …` | PASS |
| 21 | `schema_v3_test.dart`, `S03-7 AC21: …`; QA's county code probes | PASS |
| 22 | `migration_v2_to_v3_test.dart`, `S03-7 AC22: …`; QA's tests as for AC19 | PASS |
| 23 | `registry_v3_test.dart`, `S03-7 AC23: …`; `wire_names_test.dart` | PASS |

#### The developer's points, judged

The handoff's "Decisions and questions" lists 9 points.

1. **`json_valid` on `boundary` too: agreed.** It holds whoever writes
   (D8), and it matches the other two shape columns. The app bundles
   SQLite through `package:sqlite3` 3.9.2's build hooks, the same as
   v0.2.0 (`pubspec.lock` at `d00d48e`), and never uses Android's own
   SQLite. Older Android versions ship an older SQLite (3.9 on Android
   7), built without the JSON functions as far as QA knows, so using it
   would make the 2→3 step fail on such phones. Whether
   the bundled library loads on a phone is for the owner's checklist
   (item 9 below).
2. **All three logged columns or none: agreed, with a question for the
   analyst (observation 102).**
3. **The extra CHECKs (width, height, accuracy) and the null-safe forms:
   agreed.** QA's NULL probes above pass.
4. **`content_hash` set once and filled through `fillSetOnce`: agreed
   for now; for the architect (observation 103).**
5. **A link's creation recorded as a `deleted_at` change from NULL to
   NULL: works, but for the architect before sync (observation 104).**
6. **A change before the device id exists makes its own id: agreed.**
   Any new UUID names only this phone, and a restore renews the id
   (`backup.dart`'s `afterRestore`), so `(device_id, seq)` never
   repeats, even after an older backup brings back an older counter.
7. **An unknown type with an unreadable shape reads as `otherPoint`:
   agreed (D16), with a note for S03-10 (observation 109).**
8. **Deferred items: agreed.** A feature's photos taking its
   `deleted_at` belongs with the photo repository (S03-17 AC5). The
   analyst should make sure S03-17 puts it in
   `MapFeatureRepository.softDelete` and in the restore, so D3 holds.
9. **A v2 entry date that breaks the new CHECK stops the upgrade:
   agreed it is right for D8.** QA found the same for a v2 document that
   names a missing entry (observation 105).

### S03-21 re-check (D03-70)

QA read the fix (`4d20255`, tests only). Both scans now require
`customSelect` SQL to be a read (`sqlOnlyReads`). The analyzer scan
flags drift's statement classes, and a test refuses `.drift` files, DAOs
outside `database.dart`, and `queries:` or `include:` anywhere.

**Honest mistakes only (observation 73 is out of scope).** In a scratch
copy of `app/` (since deleted), QA added a file to `lib/` with 18 ways to
write the **v3 tables** directly. Each compiled (`flutter analyze`: no
issues):
- `into(db.mapFeatures).insert` and `.insertOnConflictUpdate`;
- `update(db.entryFeatures).write`;
- `delete(db.photos).go()`;
- `db.propertyOwners.deleteAll()` and `db.appraisalAccounts.insertOne`;
- `DeleteStatement(db, db.appraisalAccounts)`;
- `customSelect` with `UPDATE map_features`, `INSERT INTO
  property_owners`, `UPDATE properties SET boundary`, `UPDATE "photos"`,
  lower-case `update appraisal_accounts` and `REPLACE INTO
  map_features`, each with `RETURNING`;
- `customSelect` with the SQL in a `const`;
- `customWriteReturning('DELETE FROM entry_features …')`;
- an `update` of `property_owners` inside a `transaction`;
- `db.into(db.changes)` outside the change sink;
- `delete(table)` over `db.allTables`.

QA also added a `DatabaseAccessor` subclass in a repository file and a
`qa_r7.drift` file.

- **The text scan** named all 17 of the 18 it reads. The statement class
  is the analyzer scan's alone, by design.
- **The analyzer scan** named all 18, each with its table. It reported
  the `const` SQL as "SQL that isn't one literal", and `allTables` as
  `TableInfo`.
- **The D03-70 test** named the DAO and the `.drift` file.
- **4 local or read forms** passed both scans, as they should: a
  `file_states` insert and SQL `UPDATE`, a `select` of features, and a
  `customSelect` join.

So every new shared table is written only through `RowWriter`, and the
real `lib/` passes both scans. The developer's probes cover D03-70's own
forms, QA's included, and QA's `QA S03-21 AC2 D03-70` test runs
un-skipped and passes.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `table_registry_test.dart` (every table and column of the v3 schema is in the registry); `registry_v3_test.dart` | PASS |
| 2 | Both scans and `S03-21 AC2 D03-70` tests pass on `63914c3`; QA's scratch probe above | PASS (D03-70 Fixed) |
| 3 | `row_writer_test.dart`, `change_order_test.dart`, `map_history_round7_qa_test.dart`; history only where the registry turns it on | PASS |
| 4 | `fields_validate_test.dart` and the S03-7 repositories' `ArgumentError` tests (`MapFeatureRepository` calls `validateFeatureFields` below the form) | PASS |
| 5 | `row_writer_test.dart`'s AC5 test over all 13 shared tables; `S03-7 AC4: an update that changes nothing writes nothing`; QA's boundary test | PASS |
| 6 | `row_writer_test.dart` (set-once columns refused, `setDerived`); `registry_v3_test.dart`'s `RowWriter.update refuses to change a document's content_hash` | PASS |
| 7 | `wire_names_test.dart` with the v3 names | PASS |

### S03-26 re-check (D03-71)

QA read the fix (`4d20255`). `schemaShape` now leaves out only
`sqlite_sequence` and `sqlite_stat1` to `sqlite_stat4` as tables, and
`sqlite_autoindex_…` as indexes with no SQL. A fresh database has no
trigger or view, so any trigger or view is an extra.

**Probes (`backup_round7_qa_test.dart`, all at the current schema
version):**
- SQLite builds each object from the row's `sql`, not its `type`. So
  QA wrote rows whose `type` and name are ones the fix leaves out, but
  whose SQL makes something else: a `table` row named `sqlite_stat1`
  holding `CREATE TRIGGER sqlite_stat1 …`, one named `sqlite_sequence`
  holding `CREATE TRIGGER qa_t …`, and one named `sqlite_stat4` holding
  `CREATE VIEW …`. SQLite itself refuses each ("malformed database
  schema"), so the check before the open refuses the backup as damaged.
  Nothing changes on the phone. Had SQLite loaded one, the schema check
  would not have seen it, so the test fails with the done-mark count if
  a restore ever succeeds.
- An `index` row named `sqlite_autoindex_qa_1` with a trigger's SQL is
  refused, since only an autoindex with **no** SQL is left out.
- Ordinary triggers on `map_features`, `entry_features` and
  `property_owners`, and a view over `appraisal_accounts`, are refused
  with `schema: …`.
- QA's round 6a tests, brought up to schema 3 (above), pass. Both
  `sqlite_qa` tests now reach the schema check and name the trigger.

**Observation 71, not done: QA's judgement.** The handoff says an
upgraded database's table SQL differs from a fresh one's, "even
normalised for whitespace". QA measured it:
- after the app's upgrade from version 1 and from version 2, **16 of
  28** `sqlite_master` objects' SQL differ from a fresh database's;
- normalised further (quote characters removed, whitespace collapsed,
  spaces around `(`, `)` and `,` dropped, lower case), **0 of 28**
  differ, from either version.

So a comparison would work **today**. But it would make every good
backup depend on how each future upgrade spells its SQL: a column added
with `addColumn` lands last, and drift's formatting may change between
drift versions. After a dependency update, good backups from older
installs could be refused. A crafted `CHECK` fails loudly and only
blocks writes, while a refused good backup loses the user's only copy.
QA agrees with leaving it, and records an alternative for v1.0 in
observation 107.

**Observation 90 is fixed.** The Share test no longer waits a fixed
100 ms. It taps, then pumps in real-time steps of 5 ms until "Share
database file" is enabled again, with a 30-second deadline. The button
is disabled synchronously in `_run` and enabled only after the share has
finished or failed, so the loop can't end before the share does. QA ran
the file 5 times with `TZ=America/Chicago` while a full test run used
the same machine: 5 of 5 passed.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 to 4, 6, 7 | Passed in round 6a; re-run on `63914c3` (with the v3 round trip and the v2 upgrade on restore) | PASS (AC3's share sheet: Needs device) |
| 5 | The developer's `S03-26 AC5 D03-71` tests; round 6a's tests at schema 3; QA's round 7 probes above | PASS (D03-71 Fixed) |
| 8 | On a phone | Needs device (checklist) |

### Diff review (`4546cc7`, `4d20255`)

- No secrets, keys or client ids.
- No network in the core: the backfill reads local files only.
- No dead code beyond what later stories use:
  - `watchBoundary`, `MapFilterStore.watch` and `getFeature` are for
    S03-8 to S03-13;
  - the photo columns are for S03-14 to S03-18.
- `ContentHashBackfill` holds the store lock for the whole pass, so a
  restore waits for it. It hashes in an isolate, after the first frame.
- `ChangeRecorder.record` nests its transaction inside the caller's. The
  counter is read and raised there, so two changes in one millisecond
  get consecutive numbers (`change_order_test.dart`).
- The generated code is up to date: `git status` was clean after
  `build_runner`.

### Owner's device checklist, added for S03-7

9. **A v0.2.0 database opens in this version.** Install v0.2.0 from its
   GitHub Release on a phone, ideally one on Android 7 or 8. Add a
   property with two owners and two account numbers, a plan with its
   file, and a few entries. Then install this sprint's APK over it. The
   app opens with every property, plan, entry and file as it was (the
   owners and accounts show once S03-29's screens exist). This runs the
   bundled SQLite's JSON functions (`json_valid`) on the phone. If it
   fails, note the error: the upgrade is one transaction, so the data
   stays at version 2 for the next try.

### Observations (round 7; not defects)

100. **SQLite's `trim()` removes only spaces** (for the analyst, low). A
     name, type or account number of only a tab, a line break or a
     no-break space passes `length(trim(x)) > 0`. The app trims in Dart
     before writing (S03-6 AC10, S03-29), so only another writer can
     store one. QA's "(observation 100, as it is now)" test records it.
     If wanted, `trim(x, ' ' || char(9, 10, 13))` would cover tabs and
     line breaks. Since it needs a table rebuild, it is best added at
     the next one.
101. **The tables aren't STRICT** (for the architect, low; true since
     Sprint 1). Text in an INTEGER column passes a range CHECK, because
     SQLite sorts text after numbers. So does a fraction in `orientation`
     or `position`. QA's "(observation 101, as it is now)" test stores
     `position = 'first'`, `orientation = 1.5` and `size_bytes = 'big'`.
     Only another writer can, and D11's validations and drift's types
     stop the app. If D8 should cover types, `typeof()` CHECKs or STRICT
     tables could come with v1.0's rebuilds.
102. **A position with no accuracy** (for the analyst, S03-19). An
     entry's logged position needs all three columns (point 2). A
     photo's `device` position may have no accuracy. S03-19 should say
     what an entry stores when the phone gives a position without one:
     nothing, or the position with some accuracy. Storing 0 would claim
     an exact fix. The two tables could also follow one rule.
103. **A backfilled content hash bypasses the change sink** (for the
     architect, sync design). `fillSetOnce` writes a shared column
     without a stamp or a sink call (point 4). Every phone that holds
     the file works out the same hash, so nothing is wrong today. The
     sync design should say whether a hash travels in the change stream
     or is always worked out on the phone.
104. **How a link's creation is recorded** (for the architect, before
     SYN-3). Creating an `entry_features` row writes a `deleted_at`
     change from NULL to NULL. Its shape is that of a no-op, and only
     the convention says "created". `changes` rows are meant to travel
     (F1). The change format should name a creation explicitly, before
     any such rows leave the phone.
105. **v2 data only another writer could store stops the upgrade at
     every start** (for the analyst, "Ready for v1.0"). Point 9 covers an
     entry date in another format. QA adds a document whose
     `log_entry_id` names no entry, which the new foreign key refuses.
     v0.2.0 writes neither, and O15 removed the start-up gate, so this
     is accepted now. The v1.0 item that brings the gate back should
     list both cases.
106. **`file_states` travels with the database** (for the analyst and
     the architect, S03-15 and S03-26). It is local to a phone (F3), but
     it is inside the database file:
     - an app backup restored on another phone brings the first phone's
       `has_display` and `upload_state`;
     - Android's own backup (O4) restores the database without the
       photo files, so `has_original` says a file is there when it
       isn't.

     S03-15 should treat `file_states` as a hint it checks against the
     file store, or rebuild it whenever a database arrives from
     elsewhere (where the device id is renewed).
107. **Observation 71, for v1.0** (for the architect). Comparing table
     SQL works today only after normalising, and is fragile across
     drift versions (see the S03-26 re-check). Another way to get the
     same safety: restore by copying each table's rows from the staged
     database into a fresh one made by the app. The backup's own schema
     objects (CHECKs, collations, triggers) then never reach the phone.
108. **A restored v2 backup's documents get their hash only at the next
     start** (for the analyst, low). `ContentHashBackfill` runs in the
     start-up tasks, not after a restore. The hashes come at the next
     start.
109. **A feature this version can't read at all** (for the analyst,
     S03-10). With an unknown type and an unreadable shape, it reads as
     `otherPoint` (point 7). `update` then refuses any line or area
     type for it. Its details screen should offer only rename and
     delete, with the reason (D16).
110. **The photo original's facts are shared, its hash set once** (for
     the architect, low). `content_hash` is set once (D12), while
     `size_bytes`, `mime_type`, `width` and `height` describe the same
     unchanging original but are shared. Marking them set once is a
     registry change, with no schema change. Leave `orientation` shared
     if a "rotate" may change it.

### Sprint 3 status after round 7

| Story | Status | Open defects |
| --- | --- | --- |
| S03-7 | Done | None |
| S03-21 | Done | None. D03-10, D03-50 and D03-70 are Fixed. |
| S03-26 | Done | None. D03-51, D03-52, D03-71 and observation 54 are Fixed. AC3's share sheet and AC8 need a phone (checklist). |

## Round 8: S03-4 and S03-5

Round 8, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 30055e7` ("Merge S03-5 for
Sprint 3"). That commit holds S03-4 (`ca77a6c`) and S03-5 (`89e4a6c`).
S03-1, S03-8 and S03-29, being built at the same time, are not covered.
This round's defects start at D03-100 and its observations at 120.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-4 Reminder settings and repeating chores screens | 11 | 11 | 0 | 0 | Done |
| S03-5 Scheduling reminders on the phone | 11 | 10 | 0 | 1 (AC10) | Failed QA (D03-100, minor) |

S03-4 passes with no defect. Every S03-5 criterion passes except AC10,
which needs a phone, and CI built the debug APK with compileSdk 37 and
the plugin (below). S03-5 fails on one minor defect, D03-100. The
story's notes say a change of the phone's time zone is caught by the
next start or resume, and the code's comments say so too, but nothing
reschedules. The fix is small (see the defect).
Observations 120 to 129 are below. Observations 120, 125 and 127 answer
the questions about S03-4's assumptions and AC5's wording.

### Results of analyze and test (round 8)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `30055e7`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) | only QA's test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 2,946 passed, 9 skipped, 0 failed | 2,985 passed, 10 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run | 2,994 passed, 1 skipped, 0 failed |

QA added 39 tests, 40 with the one that runs only in Central time. In
UTC, all 10 skipped tests run only with `TZ=America/Chicago`: the 9
skipped before this round, and QA's one. In Central time, the one
skipped test is S03-5's check that runs only in UTC. No test is skipped
for a defect of this round. Observation 81's two tests, skipped before
S03-5, now run and pass in both zones.

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/settings/reminders_chores_qa_round8_test.dart` | 18 (new) | S03-4 AC2, AC4, AC5, AC6 (O5), AC8 with S03-31, AC10, AC11 |
| `app/test/core/data/reminder_sync_qa_round8_test.dart` | 8 (new) | S03-5 AC2 to AC5; S03-4 AC2, AC5 and AC10 through the sync |
| `app/test/core/platform/wall_clock_dst_qa_round8_test.dart` | 4 (new; 1 runs only in Central time) | S03-5 AC7, AC10's 2027-03-15 chore, observation 89 |
| `app/test/core/app/notification_taps_qa_round8_test.dart` | 9 (new) | S03-5 AC8, observations 60 and 61 |
| `app/test/core/app/restore_reminders_qa_round8_test.dart` | 1 (new) | S03-5 AC9 with S03-26 (Q97) |

### CI (first build with compileSdk 37 and the plugin)

The `sprint-03` push run for `30055e7`, "Merge S03-5 for Sprint 3"
(run 46585111989, 05:44 to 06:11 UTC), **succeeded**. Every step
passed: generated code up to date, analyze, test, test in Central time,
"Build debug APK", the application id and label check, the signature
check, and the upload. The APK's badging reads `compileSdkVersion='37'`
and `platformBuildVersionCode='37'`, so the runner had platform 37 and
`maxOf(flutter.compileSdkVersion, 37)` took effect. The build also
installed NDK 28.2 and CMake 3.22.1 on the runner (about 4 minutes), with
their licences accepted. Nothing failed, so there is no CI defect.

### S03-4 Reminder settings and repeating chores screens

QA read the criteria, the notes, the handoff with its 7 assumptions, O5,
O18, Q33 and Q95. QA then read `ca77a6c`: `ReminderSettings` and its
keys, `SettingsStore`, `LocalSettingsRepository.setValues`,
`reminderSettingsProvider`, `choresProvider`, `chore_form.dart`,
`ReminderFields.validate`, the two screens and the editor.

**Settings per phone, chores per person.**

- The ten settings live only in `local_settings`
  (`ReminderSettingKeys.all`), which is never synced.
  `reminderSettingsProvider` reads and writes nothing else.
- A chore is a shared `reminders` row written through
  `ReminderRepository` (S03-21's write path). `add` sets `owner_id` to
  this install's actor id, and `update` keeps the row's owner when
  `ownerId` is null.
- `choresProvider` asks `watchForProperty(propertyId, owner)` for the
  current person's live rows only.
- QA also opened another person's chore by its route
  (`/properties/<id>/chores/<choreId>`). The editor says "This chore no
  longer exists." and offers no Delete, so this phone can't change a
  chore that isn't the user's.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S03-4 AC1: "Reminders" in Home's menu opens /settings/reminders with the defaults and the footer` (every default, the route, the footer word for word, nothing written until a change); `S03-4 AC1: with no property, …`; `S03-4 AC1: "Repeating chores" opens the chores of the current property` | PASS |
| 2 | `S03-4 AC2: "Only the monthly plan notification" turns the monthly one on and disables the others, keeping their values`. QA's `QA S03-4 AC2: on, across a restart: …`: pumped again on the same database, the monthly switch is on and disabled, the five others are disabled with their own stored values, and a tap on a disabled switch writes nothing; turned off, they are enabled with those values. QA's sync test: with it on and `monthly` stored off, only `monthlyPlan` notifications are planned, all on the "Monthly plan" channel | PASS |
| 3 | `S03-4 AC3: "Day of the month" offers 1st to 28th` (28 items; 11th to 13th in the unit test); `S03-4 AC3: a time row opens a time picker and shows the result, e.g. "6:30 PM"` | PASS |
| 4 | `S03-4 AC4: each change is saved at once to local_settings, and pumping the app again shows the saved values`. QA's `QA S03-4 AC4: three quick taps on one switch, and quick taps on four others, store the last value of each`: taps with no settle between them; each switch keeps its last value in the database, and a fourth tap stores "true" again | PASS |
| 5 | The developer's 12 unit tests (`S03-4 AC5: …` in `reminder_settings_test.dart` and `reminder_settings_store_test.dart`). QA's 11 `QA S03-4 AC5: <key>` tests: for each key, with the other nine stored at a valid value that isn't their default, every bad value gives that key's default and leaves the nine as stored. QA tried, for switches, "", " ", "maybe", "TRUE", "True", "1", "yes" and "null"; for the day, "0", "29", "31", "-1", "1.5", "first", "" and a 20-digit number; for times, "25:00", "24:00", "23:60", "8", "8.00", "8:0", "-1:00", "08:00:00", "08:00 AM", "" and Arabic-Indic digits. A removed key gives its default too, and values with spaces around them are read | PASS |
| 6 | `S03-4 AC6: "Repeating chores" opens at /properties/<id>/chores and says there are none, with the FAB "Add chore"`; `S03-4 AC6 and O5: the screen lists only the current person's chores for this property`; QA's `QA S03-4 AC6/O5: another person's chore can't be opened by its route` | PASS |
| 7 | `S03-4 AC7: the editor has For (plan order, then "Something else" with Name), Repeats, the day chips, Day of the month with its helper, and Time 8:00 AM`; `S03-4 AC7: a Weekly practice preselects Weekly and Monday; a Monthly practice preselects Monthly and day 1` | PASS |
| 8 | `S03-4 AC8: Save shows "Choose at least one day" and "Enter a name"; a long name shows "Use 100 characters or fewer" as the user types` (100 passes, 101 fails, blanks fail, nothing saved); `S03-4 AC8: the day error shows as the user deselects the last day, before Save`. The repository refuses a 101-character name before writing (D11), and only when the title changes (`S03-4 AC8 and S03-31: an update checks the name only when it changes`) | PASS |
| 9 | `S03-4 AC9: a saved chore's row shows its title, rule label and switch; …`: the row's texts, the switch both ways in the database, the editor reopened with its values, an edit to monthly on day 31, "Delete this chore?" with Cancel and Delete, and the soft delete. `S03-4 AC9: a practice chore's row is titled with the practice's description` | PASS |
| 10 | The developer's three AC10 widget tests: the row's text; the editor's last, selected item with caution Recommendation advice and no link; Save keeps it; picking another replaces it. QA's `QA S03-4 AC10: a chore for a practice in no saved version, with no title (another phone), …`: shown as "A practice no longer in any plan" with the flag; its switch and Save work and keep the key. QA's `QA S03-4 AC8/S03-31: a custom chore with a 101-character name from another writer: …`: its switch saves. "It gets no reminders": QA's sync test shows none on days its practice isn't in effect. When the version without it takes effect later, the row is flagged while the chore still fires (observation 120, for the analyst) | PASS |
| 11 | `S03-4 AC11: the Reminders screen meets …` and `S03-4 AC11: the chores screen and the editor meet …`, in both themes. QA's `QA S03-4 AC11: Reminders, the chores list with long names and the editor …`, at 2x text on a 320 dp screen, light and dark, on: the Reminders screen with the "Notifications are off" banner, with "Only the monthly plan notification" on, and scrolled to the footer; the list with a 100-character name (every day, 11:59 PM) and a practice that left the plan (monthly, day 31); the editor for each; a new chore after a failed Save. No overflow or other exception, and both guidelines pass on each | PASS |

**Probes.**

- **Bad stored values** (AC5): above. `int.tryParse` also reads "+5"
  and "0x1A" (26) as a day (observation 128, trivial).
- **Quick taps** (AC4): the provider applies each change to the latest
  value and chains the saves, so the last tap wins in memory and in the
  database.
- **A chore whose practice left the plan** (O18): kept, and flagged on
  the row and in the editor. It never blocks: the switch, Save and
  Delete all work. The sync skips a row from another phone with neither
  a title nor a known practice key (`_choreOf`); the list still shows
  it.
- **A 100-character title** (S03-31): the row's switch saves a chore
  whose stored name is 101 characters, since only `enabled` changes and
  the name rule doesn't run. In the editor, the Name field shows the
  error and Save waits until it is shortened, even when only the days
  change (observation 122).
- **Large text at 320 dp**, light and dark: above (AC11).

### S03-5 Scheduling reminders on the phone

QA read the criteria, the notes, the handoff, D2, D10, Q30 and Q97, and
QA's earlier observations 60, 61, 80, 81, 87 and 89. QA then read
`89e4a6c`:

- the domain files: `notification_ids.dart`,
  `notification_requests.dart`, `wall_clock_instant.dart` and
  `schedule_progress.dart`;
- `notification_scheduler.dart`, `reminder_sync.dart` and
  `notifications.dart`;
- the app's wiring: the Home redirect and `NotificationTaps` in
  `app.dart`, `start_up.dart`, the permission on Home and the log form's
  `initState`;
- the Android files: the manifest, `build.gradle.kts`, the icon and
  `keep.xml`;
- the plugin's own README and manifest (23.0.4, in the pub cache).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `pubspec.yaml` has `flutter_local_notifications: ^23.0.4` and `timezone: ^0.11.2`, both in `pubspec.lock`. The manifest declares `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`, and neither `SCHEDULE_EXACT_ALARM` nor `USE_EXACT_ALARM`. Its two receivers are exactly as the plugin's README gives them (`exported="false"`; boot, package replaced and both quickboot actions). The plugin's own manifest adds only `VIBRATE` and `POST_NOTIFICATIONS`. `build.gradle.kts` sets `isCoreLibraryDesugaringEnabled = true` with `desugar_jdk_libs:2.1.4` (the README's version) and `compileSdk = maxOf(flutter.compileSdkVersion, 37)` (the README asks for 37). The `S03-5 AC1: …` tests read the same files. CI built the debug APK at `30055e7` with compileSdk 37 (CI section) | PASS |
| 2 | `S03-5 AC2: …`: FNV-1a vectors, the pinned id 479714355, the range, no collision in the fixture. QA's `QA S03-5 AC2: ids and payloads are stable: …`: two ReminderSyncs over one database give equal requests; a chore's key is `<choreId>|<date>`, with its exact payload JSON | PASS |
| 3 | `S03-5 AC3: …`: cancel, schedule, a changed title, body or payload, an identical one left alone, the payload's JSON. QA's `QA S03-5 AC3: a new reminder time reschedules the window reminders only; …` and `QA S03-5 AC3: renaming one chore touches only that chore's ids, and the monthly plans whose "Chores:" line names it`; each rescheduled id keeps its key | PASS |
| 4 | `S03-5 AC4: …` (450 cut to 400 by `fireAt`, then key). QA's `QA S03-5 AC4: six daily chores over 90 days give 400 scheduled, the earliest; …`: ReminderSync on a database; every planned notification left out fires no earlier than the latest one held, and removing a chore fills up to 400 again from the next ones | PASS |
| 5 | `S03-5 AC5: the Dec 17 midpoint is scheduled; after a harvest entry its id is cancelled; a third run makes no scheduler calls` and `S03-5 AC5: with the monthly notification off, the entry cancels only the midpoint, and nothing else changes`. QA's `QA S03-5 AC5: after a restart (a new ReminderSync over the same phone), an unchanged plan reads pending once and changes nothing`. AC5's wording: observation 125 | PASS |
| 6 | `S03-5 AC6: …` on fake time: start-up, resume, a burst of writes runs once within 2 seconds, one run at a time, a failed run, dispose, each of the seven tables heard, and the app at start-up | PASS |
| 7 | `S03-5 AC7: …` in `wall_clock_instant_test.dart` and `notification_scheduler_test.dart`: AC7's four dates, and `zonedSchedule` gets a `TZDateTime` in `Etc/UTC`. QA's `wall_clock_dst_qa_round8_test.dart` (below), in UTC and with `TZ=America/Chicago` | PASS |
| 8 | `S03-5 AC8: …`: B's Agenda for December over Home with a back button; a cold start; the chore's log form dated today and "Entry saved" on Home; Back without saving; `/home?propertyId=B` each time; an unknown property; a payload with no route. QA's 9 `QA S03-5 AC8: …` tests (below) | PASS |
| 9 | `S03-5 AC9: …`: asked once and the key set; a refusal not asked again; not asked without an active plan; the message and "Try again"; checked again on resume; nothing when on or unknown; the guidelines in both themes. QA's `QA S03-5 AC9 (Q97): a restore clears reminders.permissionAsked, …`, through the app's own `backupServiceProvider` | PASS |
| 10 | Needs a phone in airplane mode. The parts a test can reach pass: with the phone's date at 2027-03-13, a Monday 8:00 chore is planned for 08:00 local on 2027-03-15, 13:00Z in Central time; with "Only the monthly plan notification", only monthly notifications are planned (QA's tests). The rest is on the owner's checklist below | Needs device |
| 11 | `S03-5 AC11: the reminder code uses no network API and no Google service` reads the reminder files' imports. QA also searched `core/domain/reminders/`, `reminder_sync.dart`, `notification_scheduler.dart`, `notifications.dart`, `chore_*.dart` and `reminders_screen.dart` for `http`, `dart:io`, `googleapis` and `url_launcher`, and found none. `timezone` brings in `http` as a transitive dependency; no app file imports it, and the app uses only `tz.UTC` and `TZDateTime` | PASS |

#### What QA checked beyond the tests

- **Only what differs, never everything.**
  - `ReminderSync.run` reads `pending()` once. It cancels only the ids
    `diffNotifications` names and schedules only the requests it names.
  - Nothing in `lib/` calls `cancelAll`, and the adapter test checks
    that the plugin's channel never sees it.
  - A run that plans the same list as the last complete run makes no
    call at all, not even `pending()`.
  - A refused request leaves the run incomplete, so the next run diffs
    again.
- **The 400 cap keeps the earliest** (AC4, above). A key whose id an
  earlier key already has is left out; it doesn't replace that one.
- **Stable ids and payloads** (AC2, above).
- **Daylight saving** (`TZ=America/Chicago`, observation 89):
  - 2:30 AM on 2027-03-14, which the clocks skip, fires at 3:30 AM CDT
    (08:30Z);
  - 1:30 AM on 2027-11-07, which comes twice, fires once, at the first
    1:30 (CDT, 06:30Z);
  - the edges are right: 1:59 and 2:00 AM on 2027-03-14 (3:00 AM is the
    same instant as 2:00), and 0:59 and 2:00 AM on 2027-11-07;
  - every quarter hour of both days, through the scheduler's own
    `wallClockToUtc` on a Central host, matches the pure rule with
    Central's offsets;
  - a Sunday 2:30 AM chore around 2027-03-14 and a Sunday 1:30 AM chore
    around 2027-11-07 are each planned once a day, keyed by date.
- **Taps.** The plugin reports a tap in the foreground, and one that
  brings the app back from the background, through its response
  callback: the fake's `tap`. A tap that starts a closed app is the
  launch payload. QA's tests:
  - over the Entries tab: the Agenda opens with a back button, and Back
    returns to Entries;
  - over a pushed screen (Reminders): the chore's log form opens over
    it, and Back returns to Reminders. Saved there, it saves for the
    chore's property and returns to Reminders, with no "Entry saved" on
    Home, as the handoff says;
  - two notifications in a row stack, and Back unwinds them to Home. The
    same Agenda notification tapped twice opens without an error;
  - **closed**: a chore's launch payload opens the log form dated today,
    with a back button. Save shows "Entry saved" on Home, for the
    chore's property. A launch payload for a deleted property leaves the
    app on Home, with nothing saved;
  - a custom chore's `/home?propertyId=B`, tapped while a form is open,
    closes the form (observation 121).
- **Report reminders** open `/properties/<id>`, S03-1's Property details
  screen, which S03-1 is building now. Today the route is pushed and
  shows "Page not found", and Back returns to Home (QA's test). This is
  for S03-1 to finish, not a defect of S03-5.
- **The permission flow.** Home asks once, the first time it shows an
  active plan, and sets `reminders.permissionAsked` whatever the answer.
  A restore through the app's own wiring removes the key and keeps the
  backup's reminder settings (Q97, point 4). The new database gets a new
  `ReminderSync` and a new trigger, which AppStartUp's listener hears
  (QA's test).
- **Observation 81 is fixed.** `_EntryFormScreenState.initState` sets
  `_propertyId = widget.propertyId ?? ref.read(currentPropertyIdProvider)`.
  In `log_form_property_qa_test.dart`, the diff changes only the two
  `skip:` lines and the comment above them. Both tests pass in UTC and
  in Central time.
- **Observations 60 and 61** are done as the handoff says. A
  notification's route is pushed, so it has a back button and Back
  returns to the screen under it. A save that lands on Home shows
  "Entry saved".
- **Observation 80**: B stays current after B's form is saved. QA
  agrees: the user acted on B's reminder.
- **Observation 87** is unchanged, as S03-2 AC6 and Q16 say. It stays
  with the analyst.

#### D03-100: a change of the phone's time zone never reschedules

- **Story:** S03-5. **Severity:** minor.
- **Where:** `app/lib/core/data/reminder_sync.dart` (`run`, `_applied`
  and `forget`) and `app/lib/core/domain/reminders/notification_requests.dart`
  (`diffNotifications`).
- **Expected:** the story's notes say "If the phone's time zone changes,
  the next start or resume reschedules." `LocalNotificationScheduler`'s
  comment says the same: "a change of zone is caught by the next run,
  which reschedules."
- **Actual:**
  - Each notification is scheduled at a fixed UTC instant, worked out
    from the phone's offsets when it was scheduled.
  - What `ReminderSync` compares holds no instant and no zone. The
    request (the wall-clock `fireAt`, title, body and payload) is the
    same in every zone, and the diff compares only title, body and
    payload.
  - A run that plans the same list as the last one returns before it
    reads the phone at all.
  - So after a zone change nothing is rescheduled, on resume or on a new
    start. Every pending reminder keeps the old zone's instant until its
    text changes.
  - `ReminderSync.forget()`, documented for "after a restore, for
    example", is never called (dead code).
- **Steps (device):**
  1. In Central time, set "Reminder time" to 8:00 AM, with a window
     reminder due tomorrow.
  2. Change the phone's zone to Mountain time (Android's Date and time
     settings: turn off the automatic zone and pick Denver).
  3. Open the app, then close it.
  4. The reminder arrives at 7:00 AM local, not 8:00.

  El Paso and Hudspeth counties are in Mountain time, so a landowner may
  cross the line with the phone. A unit test can't reproduce it: Dart
  reads the host's zone once, at start, and `ReminderSync` takes no zone.
- **Fix idea:** make the instant part of what is compared. For example,
  remember the instant each id was scheduled for (in memory, and in
  `local_settings` for a cold start), and treat a different instant as a
  change. Scheduling an id again replaces it, so `cancelAll` stays
  unneeded. Then remove `forget()` or use it.
- **Fixed (developer, 2026-12-01):** as the fix idea says.
  - `NotificationScheduler.instantOf(wallClock)` gives the UTC instant
    `schedule` uses (`wallClockToUtc`, so `instantOfWallClock`'s
    daylight-saving rule), and `LocalNotificationScheduler.schedule`
    passes exactly that instant to `zonedSchedule`.
  - `ReminderSync` remembers the instant each id was scheduled for, in
    memory and in `local_settings` under `reminders.scheduledAt` (JSON,
    id to UTC instant), so a cold start knows them. The early return now
    needs the same requests *and* the same instants. A run schedules,
    besides the diff's changes, each held and unchanged request whose
    instant moved or isn't known: only those, with no cancel (scheduling
    an id again replaces it), never `cancelAll`. In the same zone with
    nothing changed it makes no scheduler call, as before.
  - The dead `forget()` is removed: a restore builds a new `ReminderSync`
    with the new database (`reminderSyncProvider`).
  - A stored value that is missing or unreadable (the previous release,
    for example) counts as nothing remembered: each pending reminder is
    scheduled again once, never cancelled.
  - Tests (`app/test/core/data/reminder_sync_zone_test.dart`, the phone's
    zone as a `timezone` location read by the fake scheduler): Chicago to
    Denver reschedules every Monday 8:00 AM chore at 8:00 AM MST, on a
    resume and on a new start; Denver to Phoenix reschedules only the
    Mondays after 2027-03-14; Chicago to Indiana/Knox (same offsets)
    makes no call; after Chicago to Denver, 2:30 AM on 2027-03-14 fires
    at 3:30 AM MDT and 1:30 AM on 2027-11-07 once, at 1:30 AM MDT; a
    missing or unreadable stored value reschedules once. Five of the six
    fail before the fix (the same-offsets one passes either way).
  - On the phone: a new start always reads the new zone. Whether a
    resume does depends on Dart reading the zone afresh in a running
    process (QA notes it reads it once); if not, the next start catches
    it. Device checklist item 19 checks both.

### Owner's device checklist, added for S03-5

S03-5 AC10, from the developer's checklist, in airplane mode. A reminder
may come a few minutes late (inexact alarms, Q30).

10. **The permission (Android 13 or later).**
    - The prompt appears once, the first time Home shows a plan.
    - Refuse it. Reminders shows "Notifications are off for Wildlife
      Plan Tracker. …" with "Try again". "Try again" prompts again or,
      after two refusals, does nothing until notifications are allowed in
      Android's settings.
    - Back from Android's settings with them allowed, the message is
      gone.
    - After a restore, the prompt comes once more.
11. **A window reminder.** A window that opens today, with "Reminder
    time" two minutes ahead: the notification has S03-2's text, the bell
    icon and the "Reminders" channel.
12. **The monthly notification.** Set for today, two minutes ahead:
    - it arrives on the "Monthly plan" channel, with all its lines when
      expanded;
    - tapped with the app closed, and again with the app in the
      background, it opens that month's Agenda with a back button;
    - an entry can be logged from it, and Back returns to Home.
13. **Chores.**
    - A practice chore's reminder opens the log form for that practice,
      dated today. Save returns to Home with "Entry saved"; Back without
      saving returns to Home.
    - A custom chore's opens Home for its property.
14. **After a restart**, pending reminders still arrive (the boot
    receiver).
15. **"Only the monthly plan notification"** on: only the monthly one
    arrives.
16. **Daylight saving.** With the phone's date at 2027-03-13, a Monday
    8:00 AM chore arrives at 8:00 local on 2027-03-15.
17. **A release build** (signed) shows the icon (`keep.xml`) and the
    notifications.
18. **Force stop** (observation 124). Schedule a reminder two minutes
    ahead. Force-stop the app in Android's settings, open it again and
    close it. Note whether the reminder still arrives.
19. **A change of time zone** (D03-100, once fixed). With D03-100's
    steps, the reminder arrives at 8:00 in the new zone.

### Observations (round 8; not defects)

120. **"Not in the current plan" while the practice is still in effect**
     (for the analyst, S03-4 assumption 5; QA disagrees in this case).
     - The row's flag reads the active version, whatever the year.
     - Take Brush management, dropped from a new version that takes
       effect on 2027-01-01, saved in November 2026. Its chore's row
       says "Not in the current plan" at once. Yet the chore still fires
       every Saturday in December 2026, where v1 has the practice (QA's
       test `QA S03-4 AC10 / S03-3 AC4 (observation 120): …`).
     - AC10 says "It gets no reminders", which holds only from 2027. AC7
       says "the active version's practices", and AC10 "the current
       version".
     - QA suggests the flag read the version in effect today
       (`PropertyPlans.forYear`), so that the row says what the
       reminders do. The editor's "For" could still list the active
       version's practices, with the chore's practice last, as now.
     - If the owner prefers the flag as built, AC10 could say "It gets
       no reminders once the version without it takes effect."
121. **A custom chore's notification closes an open form** (for the
     analyst, low). `/home?propertyId=B` is opened with `go`, so it
     replaces the stack: a log form with typed notes under it closes
     without a prompt (QA's test). The log form has no "discard?"
     prompt on Back either, so this matches today's behaviour. If a
     later story adds such a prompt, this route could be pushed or ask
     first.
122. **A stored chore name over 100 characters, in the editor** (S03-31;
     QA agrees as built). The row's switch saves such a chore. In the
     editor, the Name field shows "Use 100 characters or fewer" and Save
     waits, even when only the days changed. The field is on screen with
     its message, as in S02-7's forms, so the user knows what to fix.
123. **Any shared write runs the reminder sync** (for the developer,
     low).
     - `ChangeRecorder` raises `changes.seq` in `local_settings` with
       every shared write, and `local_settings` is one of AC6's seven
       tables.
     - So a map feature, a photo or a switch of property
       (`lastPropertyId`) also runs `plan()`, which reads every
       property's plans, entries, done marks and chores.
     - With nothing changed, it makes no scheduler call, so this costs
       only reads. Hearing only the `reminders.` keys of `local_settings`
       would avoid it.
124. **Force stop** (for the device checklist, item 18). Android cancels
     an app's alarms when the app is force-stopped. The plugin keeps its
     own list, so `pendingNotificationRequests()` still reports them,
     and the next start's diff finds nothing to do. They come back at
     the next reboot (the boot receiver), or when their text changes. If
     the phone shows this, D03-100's fix could also schedule every
     request once per process (scheduling an id again replaces it).
125. **AC5's wording** (for the analyst; QA agrees with the behaviour).
     With S03-2's default settings, the harvest entry also changes
     December's monthly body ("On track: 0 of 7" becomes "1 of 7"). By
     AC3, that notification is cancelled and scheduled again. That is
     right: otherwise the monthly notification would show a stale count.
     So AC5's wording should change, not the behaviour. For example:
     "… that notification's id is cancelled, December's monthly plan
     notification is cancelled and scheduled again with the new count,
     and nothing else changes". Or AC5's fixture could turn the monthly
     notification off. The developer tests both.
126. **A preset replaces days already chosen** (for the analyst, S03-4
     assumption 3). Choose Wed and Fri, then pick a Weekly practice: the
     days become Mon. AC7 says "preselects", so this is as written. The
     analyst could say that a preset applies only while no day is
     chosen.
127. **S03-4's assumptions, QA's view.**
     1. *"Only the monthly plan notification" also stores monthly on,
        shows it on and disabled, and leaves it on when turned off.*
        Agree: AC2 says it turns monthly on, and the two switches can't
        contradict each other (QA's restart test).
     2. *The day and time rows stay enabled.* Agree as built: AC2 names
        only switches, and setting a time before turning a reminder on
        is handy. The analyst could grey them out while the monthly
        notification is off, if the owner finds that clearer.
     3. *A new chore starts as "Something else", Weekly with no day, at
        8:00 AM, and presets work as described.* Agree, with observation
        126.
     4. *A practice chore stores no title. Its title is the practice's
        description from the active version, else the latest that has
        it, else its own title or "A practice no longer in any plan".*
        Agree: the description follows plan edits. QA checked the last
        case with a row from another phone.
     5. *"Not in the current plan" reads the active version, whatever the
        year.* Disagree when the version without the practice takes
        effect later: observation 120.
     6. *"Delete chore" at the bottom of the editor; a warning icon in the
        muted colour on the row; `AdviceView` in the editor.* Agree: it
        is advice, not an error colour (O18), and the guidelines pass.
     7. *The files are where the notes put them, linked only through
        routes.* Agree: `layers_test.dart` passes.
128. **Lenient day parsing** (trivial). `int.tryParse` reads "+5" as 5
     and "0x1A" as 26 for `reminders.monthlyDay`. Only another writer
     could store those, and the day must still be 1 to 28.
129. **The developer's "for the analyst" items** (S03-5).
     - Point 1 is observation 125. Point 2 (observation 87) stays with
       the analyst. Point 3 is S03-1's (above).
     - Points 4 and 5: QA agrees. AC8 could say that the route is pushed,
       and that a save landing on Home shows "Entry saved".
     - Point 6 (a phone not opened for 90 days runs out of reminders) is
       Q30 as answered. The owner may want to know before release.

### Sprint 3 status after round 8

| Story | Status | Open defects |
| --- | --- | --- |
| S03-4 | Done | None |
| S03-5 | Failed QA | D03-100 (minor). AC10 needs a phone (checklist items 10 to 17). |

## Round 9a: S03-6 and S03-8

Round 9a, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 4d6580c` ("Merge S03-1 and
S03-29 batch 1 for Sprint 3"). That commit holds S03-6 (`688bda5`) and
S03-8 (`c920f53`, merged in `b1f3a69`). S03-1 and S03-29 (round 9b, by
another QA agent) and D03-100's fix are not covered. This round's
defects start at D03-110 and its observations at 140.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-6 Map features, geometry and filters (domain) | 16 | 16 | 0 | 0 | Done (D03-110 open, minor, non-blocking) |
| S03-8 Map tab: a satellite view of the current property | 16 | 12 | 2 (AC2: D03-111; AC13: D03-112) | 2 (AC11, AC16) | Failed QA (D03-111 minor, D03-112 minor) |

S03-6 passes every criterion. The wire format is exact and text-stable
over 400 random shapes with holes and parts, the reader never threw on
31 hostile inputs (deep nesting included), and QA's own pyproj and
GeographicLib run agrees with every AC5 and AC16 value. One minor
defect sits outside the criteria: `circleToPolygon` throws an
`ArgumentError` when the circle reaches past 180° or a pole (D03-110).
It can't happen in Texas, and the story's notes say such shapes needn't
be handled, so it doesn't block. S03-8 fails on two minor defects. With
larger text, the "Put your property on the map" card covers the imagery
credit, and at 2.0x the map buttons cover parts of the credit and the
offline banner (D03-111). Property details, now built by S03-1, doesn't
show the "Saved imagery" section (D03-112). The tile store, the seam,
the drags and the USGS values are right. Observations 140 to 152 are
below; 140 to 143 and 152 are QA's view of the developers' choices.

### Results of analyze and test (round 9a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `4d6580c`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) | only QA's test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 3,209 passed, 11 skipped, 0 failed | 3,261 passed, 19 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run | 3,270 passed, 10 skipped, 0 failed |

QA added 60 tests, 8 of them skipped for this round's defects (1 for
D03-110, 6 for D03-111, 1 for D03-112). Each fails when run with
`--run-skipped`, and should pass once its defect is fixed. The other
skips are the ones before this round: 11 in UTC (mostly tests that run
only in Central time) and 2 in Central time. No earlier test changed.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/domain/map/map_domain_round9a_qa_test.dart` | 29 (new; 1 skipped, D03-110) | S03-6 AC2 to AC8, AC11 to AC13, AC16; the probes below |
| `app/test/core/map/map_surface_round9a_qa_test.dart` | 11 (new) | S03-8 AC3 (drags, taps), AC12 (tile store), AC13 (clear) |
| `app/test/features/map/map_screen_round9a_qa_test.dart` | 18 (new; 6 skipped, D03-111) | S03-8 AC2, AC6, AC8, AC10, AC14 at 1.0x, 1.3x and 2.0x text, light and dark |
| `app/test/features/map/map_performance_seed_round9a_qa_test.dart` | 1 (new) | S03-8 AC16's seeded zip restores |
| `app/test/features/properties/saved_imagery_on_details_round9a_qa_test.dart` | 1 (new; skipped, D03-112) | S03-8 AC13 on Property details |

### S03-6 Map features, geometry and filters (domain)

QA read the criteria, the notes, the handoff with its reference values
and choices, all of `docs/design/map.md`, D15 to D21, O9 to O12 and O18,
then `geo_point.dart`, `geojson.dart`, `geometry.dart`,
`map_feature.dart`, `map_filter.dart`, `logged_site.dart` and
`boundary.dart`, and the developer's 134 tests.

**Measurements, rechecked.** QA installed pyproj 3.8.0 and
geographiclib 2.1 in a scratch venv and measured each shape on its own
(geodesic edges, `Geod(ellps='WGS84').polygon_area_perimeter` and
`Geodesic.WGS84.Polygon`, which agree to 6 decimals). The app's values
come from a scratch Dart script run against the package:

| Shape | pyproj / GeographicLib | App | Difference |
| --- | --- | --- | --- |
| AC5's rectangle at 30°N | 264.284438 acres | 264.284438 | 0.0000% |
| AC5's triangle | 132.148844 | 132.142219 | −0.005% |
| The rectangle at 26°N | 274.073937 | 274.073937 | 0.0000% |
| The rectangle at 36°N | 247.200504 | 247.200504 | 0.0000% |
| AC14's U shape | 190.284416 | 190.284795 | +0.0002% |
| Two parts (AC5) | 528.568875 | 528.56888 | 0.0000% |
| With the hole (AC5) | 253.713060 | 253.71306 | 0.0000% |
| An irregular 5-sided area near 30.75°N | 1,487.326700 | 1,487.304237 | −0.0015% |
| A 1° square at 31°N | 2,602,907.28 | 2,602,928.20 | +0.0008% |
| A 4 m² square | 0.0010571898 | 0.0010571898 | 0.0000% |
| Most of Texas (26–36°N, 106–94°W) | 313,814,723.6 | 313,977,229.7 | +0.05% |
| 0.01° north at 30°N | 1,108.5253 m | 1,108.5253 | 0.0000% |
| 0.01° east at 30°N | 964.8628 m | 964.8628 | 0.0000% |
| The AC16 route | 5,111.0600 m | 5,111.0600 | 0.0000% |
| A 2.4 km diagonal line | 2,391.3594 m | 2,391.3594 | 0.0000% |
| A 1,595 km line across Texas | 1,591,988.5 m | 1,594,564.8 | +0.16% |
| A circle drawn at 30.5°N (64 points) | 7.725298 acres; points 99.804 to 99.886 m from the centre; radius 99.8389 m | 7.725298; radius 99.8389 | 0.0000% |

Every value AC5, AC7 and AC16 name is within 0.02% of both the
criterion and QA's reference. The plane drifts only far beyond a
property's size (0.05% over most of Texas, 0.16% over a 1,595 km line),
as the map design says.

**Probes** (QA's tests unless a check is named):

- *Wire format.* 300 random areas of 1 to 3 parts, 3 to 43 points, with
  and without holes, written from both windings: every text has no
  spaces, no exponent, at most 6 decimals with no trailing zero, closed
  rings, outer rings counter-clockwise and holes clockwise (signed area
  of the written numbers), and `Polygon` or `MultiPolygon` as the parts
  say. Reading and writing gives the same text, and the same acreage.
  100 non-canonical inputs (9 decimals, spaces, keys reversed, `bbox`,
  open or clockwise rings) are canonical after one write and stable after
  that. Points at ±90 and ±180 write as `[-180,-90]` and `[180,90]`; −0
  and −0.0000004 write `0`; halves round away from zero either side.
- *Tolerant reading (D16).* `readGeometry` gave a reason and never threw
  for 31 inputs: empty text, `null`, `[]`, a string, missing or `null`
  type, lower-case `point`, `null`, empty or one-number coordinates,
  string numbers, `1e400` and `-1e400`, 180.0000001, a 23-digit number,
  a one-position line, empty polygons and multipolygons, a ring of 3
  positions once closed, a non-list hole, `GeometryCollection`, a
  `Feature`, a cut-off object, and arrays nested 5,000 deep. A scratch
  run with 1,000,000 levels gave a reason too (no stack overflow). A
  ring with a repeated point, or closed twice, keeps its text through a
  round trip: nothing is rewritten on read.
- *The 2,000-point limit.* A line and a ring of exactly 2,000 points are
  valid, also with a repeated or closing point; 2,001 gives "A shape can
  have up to 2,000 points. This one has 2,001." `validateArea` at 2,000
  points took well under 200 ms (the architect measured 32 ms).
- *Shapes.* A bow-tie with unequal halves crosses. A ring through the
  same vertex twice (a figure eight) and a spike out and back along an
  edge are refused. A vertex 1 m from a non-neighbouring edge is valid.
  A ring of one repeated point, and A–B–A, have too few points; A–B–A–B
  is "in a line". Just over 1 m² is valid and just under is "in a line".
  Most of Texas is valid and measures within 0.06%.
- *Holes.* `areaProblem` checks each ring on its own (AC4 says so). A
  hole sharing a vertex with its outer ring isn't advice, which is
  valid GeoJSON. A hole outside its outer ring isn't advice either, and
  gives a negative acreage shown as "<0.1 acres" (observation 144).
- *Far from Texas.* Areas round the North Pole and across 180°, their
  centroids, `containsPoint`, `loggedSiteStatus` and a line across 180°
  return without throwing; a polar ring is "in a line" (no size in the
  plane), so it shows "Can't be measured". **But `circleToPolygon`
  throws an `ArgumentError` when its points pass 180° or 90°: D03-110.**
- *Types on the wrong geometry.* `fromName` is exact (`Feeder` and
  ` feeder` aren't `feeder`) and always gives a type of the asked kind,
  for all 17 names and 3 kinds. A boundary stored as a point or a line
  is unreadable with a reason. A feature with no readable shape keeps
  its type's kind, is never visible, and never moves the camera.
- *Filter JSON.* Ten odd texts (empty, `null`, `[]`, a year as text,
  `2026.0`, 999, 10000, a list given as a string, mixed list items,
  `"true"`) never throw and keep only what is valid.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | `GeoPoint` ranges, rounding, equality, `formatCoordinates` | `geo_point_test.dart` (7 tests, all AC1 examples, NaN and infinity, `fromMicrodegrees`); QA's range-ends and rounding test | PASS |
| 2 | The geometry type; D15's written form; tolerant reading; text-stable round trip; `readGeometry` never throws | `geojson_test.dart` (both examples exactly, holes, `MultiPolygon`, either winding, closing position, third coordinate, `bbox`, latitude first, 20 bad inputs); QA's 300 random shapes, 100 non-canonical inputs, 31 hostile inputs | PASS |
| 3 | `validateLine`: repeats dropped, 2 points, crossing allowed, 2,000-point limit with the count | `geometry_test.dart` AC3 (4 tests); QA's 2,000 and 2,001 | PASS |
| 4 | `validateArea` and `areaProblem`: order, messages, bow-tie, point on an edge, square, triangle, L; stored areas as advice | `geometry_test.dart` AC4 (14 tests); QA's unequal bow-tie, figure eight, spike, 1 m from an edge, repeats, 1 m², huge shape, hole touching its ring | PASS |
| 5 | `areaAcres` on WGS84: the seven values within 0.02%, either winding, parts summed, hole taken off, a faulted area null | `geometry_test.dart` AC5 (each against the criterion and pyproj); QA's independent pyproj and GeographicLib run (table above) | PASS |
| 6 | `rectangleFromCorners`: 4 points in order, sides N–S and E–W, the message | `geometry_test.dart` AC6 (3 tests) | PASS |
| 7 | `circleToPolygon`: radius by `lengthMetres`, 64 points from due north within 0.5 m, 100 m gives 7.75 acres, under 1 m the message | `geometry_test.dart` AC7 (4 tests); QA's pyproj check of a drawn circle (every point 99.80 to 99.89 m from a 99.84 m radius). Outside Texas: D03-110 | PASS |
| 8 | 17 types with kind, label, default name, suggested activity; `fromName`; `validateFeature` | `map_feature_test.dart` AC8 (6 tests, the table row by row); QA's `fromName` over every name and kind | PASS |
| 9 | `defaultFeatureName` | `map_feature_test.dart` AC9 (5 tests, every example) | PASS |
| 10 | `validateFeatureFields` boundaries; no activity valid; `featurePracticeAdvice` text and nulls | `map_feature_test.dart` AC10 (14 tests: 100 and 101 characters as S02-7 counts, 2,000 and 2,001, the advice text exactly) | PASS |
| 11 | `visibleFeatures`: activity, "No activity", type, year through links (O9), unreadable shapes | `map_filter_test.dart` AC11 (9 tests); QA's unreadable feature | PASS |
| 12 | `MapFilter` JSON round trip, unknown names, 4-digit year, invalid JSON | `map_filter_test.dart` AC12 (6 tests); QA's ten odd texts | PASS |
| 13 | `cameraTarget`: boundary over all parts, else visible features, else null; one point zero size | `map_filter_test.dart` AC13 (4 tests), `geometry_test.dart` bounds; QA's unreadable feature | PASS |
| 14 | `containsPoint`: AC5's rectangle, edges and corners, the U shape and its centroid, two parts, a hole and its edge | `geometry_test.dart` AC14 (11 tests, every point named) | PASS |
| 15 | `loggedSiteStatus`: the five statuses, 30.48 m and 30.49 m, two parts | `logged_site_test.dart` (8 tests, every example) | PASS |
| 16 | `lengthMetres` values within 0.02%; `lengthLabel` | `geometry_test.dart` AC16 (5 tests); QA's diagonal line against pyproj | PASS |

### D03-110: the circle tool throws past 180° or a pole

- **Story:** S03-6 (AC7's function; outside the criterion). **Severity:**
  minor, non-blocking. It can't happen at a Texas property, and the
  notes say features needn't handle 180° or the poles. But the map lets
  the user pan anywhere, and S03-11 will call this from a tap.
- **Steps:** `circleToPolygon(GeoPoint(30, 179.9995), GeoPoint(30,
  179.9985))` (a 96 m circle whose east side passes 180°), or
  `circleToPolygon(GeoPoint(89.9995, 0), GeoPoint(89.9985, 0))`. QA's
  test `QA S03-6 AC6 AC7 (D03-110): the rectangle and circle tools near
  the antimeridian or a pole give a result or a message, never throw`
  (skipped).
- **Expected:** a `ShapeToolResult`: the points, or a message. The
  function returns its result type for every other case, and the other
  rules return normally for the same places.
- **Actual:** `ArgumentError: Invalid argument (longitude): Must be a
  number from -180 to 180: 180.00005557023303`, from `_Plane.unproject`
  through `GeoPoint`.
- **Fix idea:** in `circleToPolygon`, return an error result (for
  example `circleEdgeMessage`, or a new "The circle can't cross 180°")
  when any point falls outside the ranges, instead of building a
  `GeoPoint` that throws.
- **Fixed (developer, 2026-12-01):** as the fix idea says.
  `circleToPolygon` builds each point through `_Plane.tryUnproject`, which
  gives null for a latitude past ±90, a longitude past ±180 or a value
  that isn't finite; the first such point returns
  `ShapeToolResult.error(circleOutOfRangeMessage)`, "The circle can't
  reach past 180° longitude or a pole. Draw a smaller circle." It never
  throws, and circles inside the ranges are unchanged (AC7's tests pass
  as before). QA's test runs unskipped; the developer's
  `geometry_test.dart` "D03-110: a circle reaching past 180 degrees or a
  pole gives a message, not an error thrown" (both sides of 180°, both
  poles, a circle centred on the pole, and one just inside 180° that
  still gives 64 points) failed before the fix.

### S03-8 Map tab: a satellite view of the current property

QA read the criteria, the notes, the handoff (the USGS findings, the
seven decisions, the device checklist), M7 to M9, D20, D21, O8, O13 and
O19, then every file the handoff lists: `base_layer.dart` and
`base_layer.json`, `activity_colors.dart`, `saved_imagery.dart`,
`map_scene.dart`, `map_surface.dart`, `feature_icons.dart`,
`flutter_map_surface.dart`, `tile_source.dart`, `tile_store.dart`,
`map_providers.dart`, `saved_imagery_section.dart`,
`location_service.dart`, `map_screen.dart`, `map_data.dart`, and the
changes to `app.dart`, `app_routes.dart` and `start_up.dart`.

**USGS (AC15), read again by QA.** From this environment, through the
proxy, on 2026-12-01 (copies in QA's scratch folder, read as untrusted
data, none in the repository):

- `…/services?f=json` (ArcGIS 11.3) lists `USGSHydroCached`,
  `USGSImageryOnly`, `USGSShadedReliefOnly` and `USGSTopo`;
  `USGSImageryTopo/MapServer?f=json` answers `{"error":{"code":404,
  "message":"Service USGSImageryTopo/MapServer not found ",…}}`.
- `USGSImageryOnly/MapServer?f=json`: `copyrightText` "USDA, USGS The
  National Map: Orthoimagery. Data refreshed June, 2024.v1.2" (the
  file's `attribution`, character for character); `tileInfo` 256 × 256,
  96 dpi, `MIXED`, quality 85, wkid 102100 (3857); `lods` 0 to 23;
  `maxScale` 9,027.977411 (level 16); `minScale` 295,828,763.8 (level
  1); `exportTilesAllowed` true, `maxExportTilesCount` 100,000.
- `tile/16/26880/14803`: HTTP/2 200, `image/jpeg`, 30,002 bytes,
  `cache-control: max-age=86400`, an `etag`, no `Expires` and no
  `Last-Modified`, from CloudFront (the same `date` as the handoff's,
  with `age` 39,267: one cached copy). It is a 256 × 256 JFIF JPEG;
  viewed, it is plain orthoimagery of houses, roads and trees with no
  labels. The swapped `tile/16/14803/26880` is a 404 (572 bytes of
  `text/html`), so the order is **z/y/x**, as the file's `tileUrl` has it.
- Near 30.75, −98.68: z15 (31,021 bytes) and z16 (`image/jpeg`) are
  served; z17 and z18 are 404. Near 26.30, −98.16: z15 (28,996) and z16
  (24,653) served; z17 404. Level 0 (`0/0/0`) is served. So
  `maxNativeZoom` 16 and `minZoom` 0 are right, and the map's deepest
  zoom is 19.
- QA didn't fetch `nationalmap.gov` (the handoff says the proxy refuses
  it) or look for USGS's usage guidance elsewhere.

**The drag recognizer.** QA's tests on the real surface, beyond the
developer's: a handle dragged straight down in 2 px steps (the slowest
way to cross the slop), and a diagonal fling that starts 20 dp from a
handle's centre (outside its 20 dp dot, inside its 48 dp target), each
move the handle and leave the camera's centre exactly where it was,
with no fling of the map afterwards. A draggable point dragged 100 dp
leaves the map still; a point that isn't draggable lets the map pan and
reports no drag. With an area on the map, a tap beside it still gives
the tap's coordinates.

**The tile store, probed.** A captive portal (a 200 `text/html` page)
is a failure and stores nothing, and a stale stored tile refreshed
through it keeps its bytes. At 29 days 23 hours a tile isn't fetched
again; at 30 days it is. A stale tile whose refresh gets a 404 keeps its
bytes. A request that never answers times out as a failure. Exactly at
the cap nothing is trimmed; one byte over removes the oldest tile only.
Clearing an empty store, twice, is fine. The developer's tests cover the
rest of AC12 (the four header cases, offline and 400 days on, the file
path, the temporary name and a failed rename, the leftover `.tmp`, LRU
by access time, the user agent and the single request).

**The seam (D21).** `map_imports_test.dart` scans every file in `lib/`
and fails on a `flutter_map` or `latlong2` import or export outside
`core/map/surface/`; it also checks that the surface does import them,
and that the scene, the colours, the tile source and the layer parser
import nothing from Flutter. QA grepped `lib/`: only
`core/map/surface/flutter_map_surface.dart` imports either package. No
widget test reaches the network: the surface tests override
`tileSourceProvider` with `FakeTileSource`, the screen tests use
`FakeMapSurface` (or the real surface with the fake source), the store's
tests use `MockClient`, and start-up's test overrides the store.

**Large text, themes and targets.** QA's tests pump the Map tab with the
real surface on a 360 × 740 dp phone with Roboto (so text has real
widths), at 1.0x, 1.3x and 2.0x text, light and dark. With a feature on
the map: no overflow, the three buttons are 48 × 48 dp, the credit sits
above the navigation bar, and the tap-target guideline passes at every
scale. **But the card covers the credit from 1.3x, and at 2.0x "Go to my
location" overlaps the credit and "Zoom in" the offline banner: D03-111.**
The developer's AC10 tests (the fake surface, 1.0x, both themes) pass
both guidelines.

**AC16's seed.** QA's test seeds the full-size property, exports it
(well under 1 MB), restores the zip on a second "phone" with S03-26's
service, and reads it back: 300 features, all readable, 20,000 points, a
2,000-point boundary with no `areaProblem`, and a scene of 100 points,
100 lines and 100 areas built in well under 500 ms. The handoff's own
command (`SEED_MAP_BACKUP=… flutter test
test/features/map/map_performance_seed_test.dart`) wrote a 139,035-byte
zip. So the zip the owner restores works; the frame times need the
phone.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | Four destinations, each with its own stack | `map_screen_test.dart` AC1 (3 tests, including NFR-3's lazy branch); `app_test.dart` and `app_qa_test.dart` updated for four tabs | PASS |
| 2 | No property: S01-7's prompt. A property: its name in the AppBar, the base layer, the attribution visible on the map | `map_screen_test.dart` AC2 (3 tests); `flutter_map_surface_test.dart` AC2 (the credit inside the map's rect). **But with no target, from 1.3x text, the card covers the credit, and at 2.0x a button covers part of it** | FAIL (D03-111) |
| 3 | Draws only through `MapSurface`; taps, long-presses, feature taps, drags reported while moving; camera centre, zoom, bounds; rotation off; `FakeMapSurface`; the seam in `core/map/` with a unit test | `flutter_map_surface_test.dart` AC3 (8 tests); `map_imports_test.dart` (4 tests); QA's 5 drag and tap tests and grep | PASS |
| 4 | `buildMapScene`: widths, colours, 30% fill, points by type, grey, largest first, boundary white dashed under all, hidden and unreadable left out, selection last and wider; no Flutter types | `map_scene_test.dart` (12 tests); `map_imports_test.dart`'s purity check | PASS |
| 5 | `activityColor` from the table, the grey, distinct and not white, black at 4.5:1; 17 icons | `activity_colors_test.dart` (6 tests); `feature_icons_test.dart`; QA compared the colours with section 1's table | PASS |
| 6 | The camera fits AC13's target with 48 dp; one point at zoom 17; Texas and the card with no target; fits again when the property changes | `map_screen_test.dart` AC6 (6 tests); `flutter_map_surface_test.dart` fit and zoom 17 | PASS |
| 7 | `base_layer.json` and its strict parser; the first layer the default; `https` and missing fields fail; deepest zoom `maxNativeZoom` + 3; tests override the tile provider | `base_layer_test.dart` (9 tests); `flutter_map_surface_test.dart` AC7 (3 tests: tiles from the fake source, z16 tiles enlarged at 18, zoom 19 the end) | PASS |
| 8 | The offline banner: from the network check or failed tiles, its text, gone once tiles load | `map_screen_test.dart` AC8 (2 tests); `flutter_map_surface_test.dart` AC8 (reported once per change). At 2.0x "Zoom in" covers part of it (D03-111, recorded under AC2). Observation 148 | PASS |
| 9 | "Go to my location": one position, zoom 17, a dot that doesn't follow, S03-9 AC3's errors | `map_screen_test.dart` AC9 (one position and the dot, each S03-9 AC3 error, and the default service; with `FakeLocationService`) | PASS |
| 10 | The AppBar, card, banner and buttons pass the tap-target and contrast guidelines in both themes | `map_screen_test.dart` AC10 (4 tests); QA's tap-target check at three scales with the real surface. Observation 147 on the credit's contrast | PASS |
| 11 | On a phone: imagery (labels waived by O19), offline after a restart, one-handed pan and zoom, sharpness at the deepest zoom | The owner's checklist, items 30 to 33 below | Needs device |
| 12 | The tile store: shown first, any headers, 400 days on, blank and failed offline, the file path, temporary name and rename, the LRU cap at start-up, the user agent | `tile_store_test.dart` (23 AC12 tests), `tile_store_start_up_test.dart` (2); QA's 6 store probes above | PASS |
| 13 | Property details' "Saved imagery" section, its dialog, clearing, "<0.1 MB" and the scope line | `saved_imagery_section_test.dart` (6 tests, both themes) pass for the widget on its own. **But Property details, which S03-1 has now built, doesn't show it** (QA's skipped test) | FAIL (D03-112) |
| 14 | "+" and "−": tooltips, 48 dp, one level, disabled at each end; pinch on; double-tap off while drawing | `map_screen_test.dart` AC14; `flutter_map_surface_test.dart` AC7 and AC14 (3 tests) | PASS |
| 15 | The USGS values recorded in the handoff and the file | The handoff's record; QA's own reads above agree on every value | PASS |
| 16 | Smooth pan, zoom and handle drags with 300 features, 20,000 points and a 2,000-point boundary on a profile or release build | QA's restore of the seeded zip (above); the frame times are on the owner's checklist, item 35 | Needs device |

### D03-111: with larger text, the card and buttons cover the credit and the banner

- **Story:** S03-8 (AC2; also AC8). **Severity:** minor. The credit
  (USGS's "USDA, USGS The National Map: Orthoimagery. …") is the
  layer's attribution, which AC2 requires to be visible, and the banner
  is AC8's message.
- **Steps:** QA's tests in `map_screen_round9a_qa_test.dart`: a 360 ×
  740 dp phone, Roboto, the real surface, the network check offline.
  - With no target (a new property), at 1.3x text: the card's edge
    (`Rect(12, 448, 284, 624)`) overlaps the credit (`Rect(6, 614, 354,
    658)`) by 10 dp; the card is drawn over it. At 2.0x the card covers
    68 of the credit's 102 dp.
  - With a feature, at 2.0x: "Go to my location" (`Rect(304, 516, 352,
    564)`) overlaps the credit's top (556) by 8 dp, and the offline
    banner (`Rect(12, 68, 348, 412)`) runs 16 dp under "Zoom in"
    (`Rect(304, 396, 352, 444)`), which hides the end of its lines.
  - At 1.0x nothing overlaps.
- **Expected:** at any text size the credit stays readable and the
  banner's text isn't covered (CLAUDE.md's large-text checks; the
  owner's phone may well use 1.3x).
- **Actual:** the card and buttons sit at fixed offsets from the bottom
  (`bottom: 32` and `bottom: 96`) and the banner spans the full width,
  while the credit and banner grow with the text.
- **Fix idea:** lay the overlays out around the credit rather than at
  fixed offsets: for example a bottom `Column` of the card and the
  credit (or the card's bottom offset taken from the credit's measured
  height), the buttons above that, and the banner kept clear of the
  button column (`right: 64`) or the buttons placed below it. Six of
  QA's tests (skipped) pass once fixed.
- **Fixed (developer, 2026-12-01):** the overlays are laid out around
  the credit, not at fixed offsets.
  - The credit moved from the surface's private `_Attribution` to
    `core/map/map_credit.dart` (`MapCredit`, the same look: white 12 sp
    on `#CC000000`, along the map's bottom), which the real surface still
    draws. `MapCredit.heightFor(context, text, mapWidth)` measures it as
    it is laid out (the context's text style, text scale and bold text).
  - The Map tab pads its overlays by the credit's measured height plus
    8 dp, so nothing is ever drawn over the credit.
  - Above it: the buttons in a column at the bottom right; to their
    left, the banner at the top and the card at the bottom, so neither
    can run under a button. The card keeps its full height first (S03-9
    and S03-12 add its buttons), the banner keeps at least 120 dp, and
    whatever larger text makes taller than its share scrolls in place
    instead of overlapping (on a 360 × 740 dp phone at 2.0x, the banner
    above the card scrolls; with a feature instead of the card, the
    banner has the whole height beside the buttons).
  - QA's six tests run unskipped and pass. The developer's
    `map_overlays_layout_test.dart` (24 tests: 320 × 568 and 360 × 740
    dp, 1.0x, 1.3x and 2.0x, light and dark, with a feature and with the
    card, all offline; it compares what is visible, clipped by any
    scroll view) failed 18 of 24 before the fix, and a 25th test shows the
    banner scrolls to its last words. `map_credit_test.dart` (18 tests)
    checks `heightFor` against the drawn credit at three widths, three
    scales and bold text.
  - Checklist item 34 still applies on the phone.
  - After merging S03-9 (`98a5912`), the same layout holds its additions.
    "Add" moved from the Scaffold's floating action button slot to a row
    of its own above the credit. While a point is placed at the centre,
    the crosshair bar sits under the map, so the map and its credit end
    above it. "Finding your position…" joins the banner top left. The
    empty card steps aside while a point is placed or a position found.
    The map's buttons wrap into a second column when the map is too short.
    The credit's text follows the text size up to 1.3x. S03-9's "Add to
    the map" sheet overflowed at 1.3x on 320 × 568 and at 2.0x on 360 ×
    740; its content now scrolls. `map_overlays_layout_test.dart` now has
    57 tests (48 layout cases in four modes; 50 of the 57 fail on S03-9's
    layout as merged). The details are in S03-8's handoff.

### D03-112: Property details doesn't show "Saved imagery"

- **Story:** S03-8 (AC13). **Severity:** minor. Clearing imagery is the
  only way to empty the store, since Android's "Clear cache" doesn't
  reach it (M7).
- **Steps:** open Property details from Home's menu at `4d6580c`. QA's
  test `QA S03-8 AC13 (D03-112): Property details shows "Saved imagery:
  38.2 MB", …` (skipped), with `FakeSavedImagery`. `SavedImagerySection`
  is used nowhere in `lib/`.
- **Expected:** AC13: "Given Property details (S03-1 AC4), then a section
  'Saved imagery' shows …". Section 1 of the backlog says S03-1 is copied
  verbatim from Sprint 2, so the stories that add to Property details
  (S03-8 AC13 among them) state the additions. The handoff's decision 1
  expected S03-1 to place it, but S03-1's criteria don't mention it.
- **Actual:** S03-1's batch 1 built Property details without it. The
  section works on its own (its 6 tests pass).
- **Fix:** add `SavedImagerySection` to `PropertyDetailsScreen` (where
  section 1 lists it, after "Documents" once S03-18 adds that), with a
  widget test through Property details. Round 9b (S03-1) was told of it
  only through this report.
- **Fixed (developer, 2026-12-01):** `PropertyDetailsScreen` ends with
  `SavedImagerySection`, after "Owners" (section 1 orders the additions
  "Photos on this phone", "Documents", then "Saved imagery", so S03-15
  and S03-18 insert theirs above it). The section gained an `inset`
  (16 on its own, 0 on Property details, which already pads its column),
  so its heading lines up with the screen's others, and its heading is
  now a semantics header like theirs. QA's test runs unskipped and
  passes; the developer's `property_details_saved_imagery_test.dart`
  (the heading after "Owners" and aligned with it, a header, the size,
  and Clear through the dialog to "Saved imagery: <0.1 MB") failed
  before the fix. The section's own 6 tests pass unchanged.

### Owner's device checklist, added for S03-8

From the developer's checklist (AC11, AC16), with QA's notes. Numbers
start at 30, after round 9b's 20 to 22.

30. **Imagery at the property, zoom 16 to 19.** USGS serves real tiles
    to zoom 16 (about 2 m a pixel at 30°N), and the map enlarges them to
    19. Note whether a bird house could be placed by eye and a one-acre
    plot (about 64 m a side) outlined. Labels are expected to be absent
    (O19). The credit is readable over light and dark imagery.
31. **Offline after a restart.** View the property online, turn on
    airplane mode, force-stop and reopen: the imagery viewed shows, the
    banner appears, and features show over blank areas. Back online, the
    banner goes once a new area loads.
32. **One-handed.** Pan, "+" and "−", and (after S03-9) "Go to my
    location", with one thumb.
33. **The store.** Tiles stay after Android's "Clear cache" for the app;
    "Clear saved imagery" (once D03-112 is fixed) empties them, and the
    map loads them again online.
34. **Larger text.** With Android's font size at its largest, open the
    Map tab of a new property and of one with features: the card, the
    buttons and the banner don't cover the credit or each other (D03-111,
    once fixed).
35. **AC16's frames.** Write the seeded zip with
    `SEED_MAP_BACKUP=/path/map-performance.zip flutter test
    test/features/map/map_performance_seed_test.dart`, restore it with
    S03-26 on a profile or release build, turn on the performance
    overlay, then pan, zoom and (after S03-11) drag a handle. Record the
    slowest frames.
36. **NFR-3.** First install of this build over v0.2.0: the Map tab
    opens, and start-up isn't slower than before.

### Observations (round 9a; not defects)

140. **Bow-tie order** (S03-6, the developer's choice; QA agrees). The
     convex hull's area goes first, so points in a line still say "in a
     line" rather than "edges cross"; then the crossing check; then the
     ring's own area. QA's unequal bow-tie and figure eight give the
     crossing message, and A–B–A–B gives "in a line".
141. **Touching tolerance** (S03-6; QA agrees). 1 cm is under the
     6-decimal grid (about 9.6 cm), so only real touches count: a vertex
     exactly on an edge, a repeated vertex, a spike. A vertex dragged to
     within a few centimetres of an edge, but not on it, is valid, which
     is right, since the ring doesn't touch. `containsPoint`'s 10 cm
     suits GPS positions.
142. **The point limit in `areaProblem`** (S03-6, for the analyst; QA
     would leave it out). M4 says the limit can be raised with no
     migration. If a later version allows 5,000 points, an older phone
     reading that shape would show "Can't be measured" for a valid
     area, and S03-14 and S03-19 would treat it as unmeasured too. QA
     suggests `areaProblem` keep only the geometric checks (fewer than
     3, in a line, crossing), and that the limit stay a block in
     `validateArea`, `validateLine` and the drawing tools (and MAP-7's
     import, which simplifies). It is the developer's "one line". AC4
     and AC5 as written allow either reading.
143. **`fromName` on the wrong kind** (S03-6; QA agrees, with a note
     for S03-10). A stored `feeder` on a polygon reads as `otherArea`,
     so the type always matches the shape and reading never throws.
     But D16 says such a row is "never rewritten". When S03-10's form
     saves another field of that feature, it shouldn't write
     `otherArea` over the stored `feeder`; S03-7's repository keeps the
     geometry text in that case, and S03-10 should keep the type text
     the same way unless the user changes the type.
144. **Holes and parts aren't checked against each other** (S03-6, for
     the analyst, before MAP-7). `areaProblem` checks each ring alone,
     as AC4 says. A hole outside its outer ring, a hole crossing it, or
     two overlapping parts pass, and the acreage is then wrong (QA's
     test: a hole outside gives a negative number, which `acresLabel`
     shows as "<0.1 acres"). Sprint 3's tools draw one ring, so only an
     import or another app can make these. Before MAP-7, `areaProblem`
     could add "a hole must be inside its part" and "parts can't
     overlap" (or at least never return a negative acreage).
145. **Reference values** (S03-6). QA's own pyproj and GeographicLib run
     (table above) matches the developer's `Reference` class to 6
     significant digits in every case.
146. **A stored tile that isn't an image** (S03-8, low). The store trusts
     `content-type: image/*`. A server or portal that labels a page as
     an image gets it stored; the surface then shows that tile blank
     (it can't be decoded) for 30 days, until the refresh. Checking the
     first bytes (JPEG `FF D8 FF`, PNG `89 50 4E 47`) before storing, or
     deleting a stored tile that fails to decode, would close it.
147. **The credit's contrast** (S03-8). With the real surface, the
     credit's text is merged into the map's semantics node, so
     `textContrastGuideline` samples the whole map and reports 1.72:1
     (QA saw it with a food plot on screen). That is the guideline, not
     the credit: white on the credit's `#CC000000` band is 12.6:1 over
     white imagery and 21:1 over black. The developer's AC10 tests use
     the fake surface, so they don't hit this.
148. **The banner can stay up while imagery loads** (S03-8, low; code
     reading). The surface reports "recovered" only on a change, so the
     first successful tile clears the banner once. If the network
     check answers "offline" after that (its HEAD times out after 5 s on
     a weak signal while a tile got through), the banner shows and
     stays until a tile fails and then loads. QA suggests the screen
     ignore a late "offline" once tiles have loaded, or that the surface
     report each success while the banner shows. Not demonstrated in a
     test: `TestApp`'s network fake answers at once.
149. **The network check's user agent** (S03-8, trivial). The banner's
     HEAD request to `https://basemap.nationalmap.gov/` uses Dart's
     default user agent, not the application id. AC12 is about tile
     requests, and the HEAD carries nothing about the property (O13).
150. **Sharpness, for the owner's expectation** (S03-8). The z16 tile QA
     viewed shows single houses and roads clearly; small objects such
     as a feeder are a pixel or two. Zoom 17 to 19 only enlarge it.
151. **The seed's comment** (S03-8, trivial). "Cells 120 m apart inside
     the boundary": the 18 × 18 grid reaches 1,527 m at its corners,
     past the 1,500 m boundary, so a few features sit just outside it.
     It doesn't matter for the frame times.
152. **The developer's S03-8 decisions** (QA's view).
     1. Property details: see D03-112.
     2. "Go to my location" before S03-9 times out on a phone: agree,
        S03-9 replaces the provider.
     3. The store (30 days, a 404 blank and not a failure, a portal page
        a failure and never stored, LRU by access time, trim at start-up
        not awaited): agree; QA's probes pass. See observation 146.
     4. The banner: see observation 148.
     5. Drags: agree; QA's slow, diagonal and edge-of-target drags all
        keep the map still.
     6. The camera: agree.
     7. The credit as text, not a link: agree for now; S03-20's About
        screen gives the source.

### Sprint 3 status after round 9a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-6 | Done | D03-110 (minor, non-blocking) |
| S03-8 | Failed QA | D03-111 (minor), D03-112 (minor). AC11 and AC16 need a phone (checklist items 30 to 36). |

## Round 9b: S03-1 and S03-29 batch 1

Round 9b, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 4d6580c` ("Merge S03-1 and
S03-29 batch 1 for Sprint 3"). S03-6 and S03-8 (round 9a, another QA
agent) and D03-100 (being fixed) are not covered. This round's defects
would start at D03-120 and its observations at 160.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-1 Annual report fields and Property details screen | 6 | 6 | 0 | 0 | Done |
| S03-29 Property and owner details for TPWD's forms, batch 1 (AC1 to AC15, AC23 to AC27) | 20 | 20 | 0 | 0 | In progress (batch 1 Done; batch 2 waits for S03-8 and S03-12) |

Both pass with no defect. Every criterion has a passing test the
developer wrote, and QA added 43 tests for the probes the brief named
(below). Observations 160 to 166 are small points for the analyst and
the developer. Observation 160 records, for the analyst, S03-29's change
to S03-31 AC11 (assumption 6).

### Results of analyze and test (round 9b)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `4d6580c`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) | only QA's test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 3,209 passed, 11 skipped, 0 failed | 3,252 passed, 11 skipped, 0 failed |
| `TZ=America/Chicago flutter test` | not run | 3,261 passed, 2 skipped, 0 failed |

QA added 43 tests in 5 files (3,209 + 43 = 3,252). None is skipped, and
none runs only in one time zone. The 11 tests skipped in UTC are the
existing ones that run only in Central time; the 2 skipped in Central
time are existing tests too. The developer's handoff counted 3,003 in
UTC before S03-8's and round 8's tests were merged into `4d6580c`.

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/properties/s03_1_qa_round9b_test.dart` | 13 | S03-1 AC1 to AC6 probes; a report reminder's tap (S03-5 AC8) |
| `app/test/core/data/property_details_qa_round9b_test.dart` | 11 | S03-29 AC4, AC5, AC7, AC24, AC25 below the form: what blocks, unchanged items, ids, what the write path reports, the wizard's step (D16) |
| `app/test/core/data/write/derived_owners_scan_qa_round9b_test.dart` | 2 | S03-29 AC6 and AC24: a scan of the resolved code for any write of `owners` or `account_numbers`, with a probe |
| `app/test/features/properties/property_screens_qa_round9b_test.dart` | 13 | S03-29 AC10, AC12, AC13, AC14, AC15 and AC26 probes: 2x text at 320 dp in both themes, 48 dp targets, a save with no change, edge cases; observation 164 |
| `app/test/drift/app_database/upgraded_owners_ui_qa_round9b_test.dart` | 4 | S03-29 with S03-7: a v0.2.0 property's owners and accounts, upgraded, on Property details and Edit property |

### S03-1 Annual report fields and Property details screen

QA read the criteria, the notes, the handoff with its 3 assumptions,
Q21 and section 1's rows for the due date and "Report required". QA
then read `annual_report.dart`, `annual_report_fields.dart`,
`property_details_screen.dart`, the route in `app.dart`, Home's menu
item, the form's `_save` (pop, or go Home) and the developer's tests.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S03-1 AC1: the form has "Annual report" with "Report required" (Unknown, Yes, No; Unknown by default) and "Due date" …, hidden when No`; `S03-1 AC1, AC2: the report fields are saved and shown again in Edit property`. QA's `QA S03-1 AC1: Yes with Apr 30, then No and Save: both month and day are kept, Property details hides "Due date", and Edit shows No, then Apr 30 again on Yes`; `QA S03-1 AC1 (assumption 2): a half-filled due date hidden by No doesn't stop Save and isn't saved` | PASS |
| 2 | `S03-1 AC2: a month without a day gives "Choose a day", a day without a month "Choose a month"; Mar 31 changed to April clears the day; Feb 29 is accepted` (Save waits while an error shows; February lists no 30); the domain tests in `test/core/domain/annual_report_test.dart`. QA's `QA S03-1 AC2: February lists 1 to 29; Feb 29 is a due date, Feb 30 is not; …` (unit: `daysOfMonth`, `MonthDay.isValid(2, 30)`, `MonthDay(2, 30)` throws, `dayForMonth` at 29, 30 and 31); `QA S03-1 AC2: day 30, then February, clears the day and shows "Choose a day" (Feb 30 is refused); day 31 with January, then February, does the same; Save waits …` (and Feb 29 survives a change to March and back); `QA S03-1 AC2, AC4: a stored Feb 29 shows in Edit property and on Property details as "Feb 29 each year"` | PASS |
| 3 | `S03-1 AC3: with a suggestion in the county list, "Suggested by the county list: Apr 30" and "Use" fill it in; without one the line is absent` (fixture `directoryWithSuggestion`: Llano suggests Apr 30, Burnet nothing); `S03-1 AC3: the bundled county list suggests nothing (Q21)`. QA's `QA S03-1 AC3: "Use" replaces a date already chosen; the line hides with No; …` (Jun 15 becomes Apr 30, which is saved); `QA S03-1 AC3: a Sprint 1 County typed as text has no FIPS code, so no suggestion shows, even with the fixture` | PASS |
| 4 | `S03-1 AC4: "Property details" in Home's menu opens /properties/<id>, titled with the name, with the property fields, the appraisal district and the annual report` (the path, each district value, S02-6 AC2's line, "Yes", "Apr 30 each year"); `S03-1 AC4: an empty district reads "Not set" with no provenance line, unknown report values read as such, and No hides the due date`; `S03-1 AC4: Sprint 1's district text shows, with no provenance line` | PASS |
| 5 | `S03-1 AC5: with "Report required" or "Due date" unknown and a website, the link opens through openLink; known values or no website show none` (fake opener); `S03-1 AC5: offline, the link shows openLink's message`. QA's `QA S03-1 AC5: Unknown with a due date set shows the link; Yes with no due date shows it; No with no due date shows none (assumption 1); …` (each tap opens once); `QA S03-1 AC5: with the real opener and the phone offline, nothing is launched and the offline message shows (S02-4)` (`BrowserLinkOpener` over the fake network check: no launcher call) | PASS |
| 6 | `S03-1 AC6: "Edit" opens the property form; after Save the details show the new values` (name and acres, back on Property details). QA's `QA S03-1 AC6: Edit from Home's menu returns to Home after Save; Back from Property details returns to Home`; `QA S03-1 AC6: Edit, then Back without saving, returns to Property details unchanged; Edit opened on its own (go) goes Home after Save` | PASS |

**Probes.**

- **February's edge.** The day dropdown lists 1 to 29 for February, so
  Feb 30 can't be chosen. A day of 30 or 31 picked first (with no month,
  or with January) is cleared by choosing February, with "Choose a day",
  and Save waits. Feb 29 is kept through a change to March and back,
  saved, and shown as "Feb 29 each year". `MonthDay(2, 30)` throws below
  the form.
- **"No" keeps the stored date.** Both the month and the day stay
  stored. Property details hides "Due date" and shows no "Visit" link.
  Edit shows Apr 30 again when Yes is chosen. A half-filled date hidden
  by No is not saved and doesn't stop Save (assumption 2; observation
  166).
- **The suggestion.** Only with a FIPS code: a Sprint 1 County typed as
  text gets none, even when the fixture has one. "Use" replaces a date
  already chosen. The line hides with "No" and shows again with
  "Unknown".
- **"Visit <website>".** Through `openLink` with the fake opener, and
  with the real `BrowserLinkOpener` offline (nothing launched, S02-4's
  message). The directory's 253 websites all start with `http://` or
  `https://`, and the website can't be typed, so `Uri.tryParse` always
  gives a web link.
- **Edit returns to where it was opened.** From Property details (the
  developer's test), from Home's menu (QA), Back without saving (QA:
  Property details shows the old values), and opened on its own with
  `go` (QA: Save goes Home).
- **A report reminder tapped from a notification.** QA's `QA S03-1 /
  S03-5 AC8: the route of the report reminder the sync schedules opens
  that property's Property details over Home, even when another property
  is current; Back returns`: `ReminderSync` plans "Annual report due in
  30 days" for Hilltop Ranch (due Jan 15, on 2026-11-29); its payload's
  route is `/properties/<id>`; tapped while Creek Place is current, it
  opens Hilltop Ranch's Property details ("Jan 15 each year"), and Back
  returns to Creek Place's Home. QA's `… a report reminder for a property
  that no longer exists shows a message, not an error`: "This property
  no longer exists." under "Property details". Round 8's test
  `QA S03-5 (for S03-1): /properties/<id> is pushed and shows Property
  details with a way back`, updated by the developer at the merge, passes
  too.

**The handoff's assumptions, QA's view.**

1. *"Due date is Unknown" for AC5 means it shows as Unknown; with No, no
   link.* Agree: with No, Property details shows neither the due date nor
   "Unknown", so a link for it would have nothing to explain.
2. *No hides the due date but keeps it; a half-filled hidden date is not
   saved.* Agree (S03-2 AC15 skips a report that isn't required).
   Observation 166 notes one case.
3. *Property details is one scroll view built whole.* Agree: it scrolls
   at 320 dp with 2x text (QA's AC15 tests below), and the page is short
   enough that building it whole costs nothing.

### S03-29 Property and owner details for TPWD's forms (batch 1)

QA read the story with its O16, O17, O18, Q108, Q110 and Q111
paragraphs, section 1's two validation tables for S03-29, the notes, the
handoff with its 6 assumptions and decisions, and O16 to O18 in
`docs/design/decisions.md`. QA then read the diff of `4d6580c`:
`property_details_input.dart`, `property_input.dart`'s additions,
`high_fence.dart`, `PropertyFields` and `PropertyRepository.update`,
`PropertyOwnerRepository`, `AppraisalAccountRepository`,
`PropertyService`, `PlanImportService.savePropertyStep`, the registry
change, the form and its new widgets (`owner_cards.dart`,
`account_rows.dart`, `additional_counties_field.dart`), Property
details, and the developer's tests, including the existing tests the
handoff says changed.

**What blocks (O18, Q110, Q111).** Only a value's own shape blocks:

- in the form: the lengths, the State as a 2-letter code, the ZIP, the
  owner's name when the card has other values, the owner repeat rule
  (Q90), and an account number repeated in its county, with rows with no
  county one county (Q111);
- below the form: the same, plus a county code that isn't `48` and 3
  digits, an additional county list with a repeat or the County's code,
  and ids (another property's, unknown, or listed twice).

Nothing reads whether an account's county is one of the property's.
QA's tests:

- an account whose county left the property, a stored account with no
  county and a new account with no county all save through
  `PropertyService`, as given, and get the advice texts for Property
  details (`QA S03-29 AC24, AC25 (O18): …`);
- in the form, an account stored in Burnet on a property with only
  County Llano (another phone) shows its dropdown with "Burnet County
  (not on this property)" and the advice, and Save keeps it in Burnet
  while a new account goes to Llano (`QA S03-29 AC26 (O18): …`);
- "Partial" with no note saves from the form and through the service,
  and shows AC7's info advice under "High fence note" and, on Property
  details, under "High fence"; tapping Partial again clears the choice
  and the advice (`QA S03-29 AC14: …`, `QA S03-29 AC7, AC14: …`);
- each own-shape rule refuses below the form before anything is written
  (`QA S03-29 AC1, AC24: only a value's own shape blocks: …`: a county
  code "12345", a 31-character number, State "ZZ", ZIP "7864", a
  31-character phone, a blank name).

**The write path.**

- Owners and accounts are written only through `RowWriter`
  (`insert`, `update`, `softDelete`). S03-21's two write-path scans pass
  with the new files.
- `PropertyService.save` runs the property, the owners and the accounts
  in one `db.transaction`. A refusal at any step writes nothing, the
  property included (the developer's AC5 and AC25 tests). QA's
  `… a new "r 9" beside a stored "R9" with no county is refused, and
  nothing is written; …` compares every row of the four tables
  (`properties`, `property_owners`, `appraisal_accounts`, `changes`)
  before and after, with a changed name and a new owner in the same
  save.
- `owners` and `account_numbers` are `derived` in the registry, and
  written only by `deriveOwners` and `deriveAccountNumbers` through
  `setDerived` (D7). The developer's scan reads `lib/` as text. QA's
  `derived_owners_scan_qa_round9b_test.dart` reads the analyzer's
  resolved code and finds every named argument `owners` or
  `accountNumbers` of `PropertiesCompanion` (any constructor or
  `copyWith`) or of `Property.copyWith`, a raw map key, `toCompanion`, a
  `Property` handed to a write, and SQL that writes either column, also
  when split over adjacent strings. On `lib/` it finds exactly the two
  derive functions; on its 14-function probe it finds each of the 9
  writes and none of the 5 that aren't (observation 165).
- **Unchanged items are neither checked nor stamped** (S03-31 AC8). QA's
  `QA S03-29 AC4, AC24: stored owners and accounts that break rules (…)
  are neither checked nor stamped when a save leaves them as they are;
  nothing is reported for them`: a 101-character owner, a repeated
  owner, "R#1" and a repeat in Llano, stored below the checks, pass
  through a save that changes total acres. Their rows are unchanged, and
  the change sink hears only `properties: total_acres`. Changing one of
  them is checked. A move alone (a new position) stamps the row but
  checks nothing (`QA S03-29 AC24: changing only …`). On the screens,
  opening Edit property on a filled property (three owners, four
  accounts) and saving with no change writes nothing to any of the three
  tables, and changing one owner's City stamps that owner alone
  (`QA S03-29 AC12 (S03-31 AC8): …`, `QA S03-29 AC10: …`).
- **Deleted items come back.** QA's `… a deleted owner and a deleted
  account named by id come back through the service, keeping their ids,
  with the derived lists following`.
- **Another property's id is refused.** QA's `… another property's owner
  or account id, given to the service with a changed property, is
  refused and nothing is written, the property included`, also for
  another property's deleted owner.
- **What sync will read.** QA's `QA S03-29 AC4, AC24: new, changed and
  removed owners and accounts are reported as changes of their own rows,
  each naming the property (for sync); the property itself, and the
  derived owners and account_numbers, are never reported`.

**Assumption 6 and S03-31 AC11.** The wizard's Property step now shows
stored-value advice for the S03-29 fields it doesn't show (the physical
address, Location, Legal description, High fence note, Additional
counties) and none for owners and accounts. QA read both changed files
(`property_step_stored_values_test.dart` and its QA file) and they pass.
They still prove what S03-31 AC11 needs: a stored value that breaks a
rule, of a field the step doesn't show, shows as advice under the name
in the form's order, with no error; Next saves the step and goes on,
keeping the value; a property whose stored values pass shows none. They
also show that Next keeps the stored "R#1" and the repeated owners.
Observation 160 is for the analyst.

**The upgrade.** QA's `upgraded_owners_ui_qa_round9b_test.dart` builds a
version 2 database from the committed v2 schema and fills it as v0.2.0
left it: Hilltop Ranch, County Llano with its FIPS code, owners
`["Jane Doe","John Doe"]`, accounts `["R12345","R 678"]`; and Old Place,
a Sprint 1 County "Llano" with no FIPS code, `["Pat Roe"]` and
`["A1"]`. It upgrades it with the app's `AppDatabase` (checked by
drift's verifier) and copies the rows, as they are, into the widget
test's database. Then:

- Property details shows "R12345 · Llano County", "R 678 · Llano
  County", both owners with "No mailing address" and "No phone", and no
  advice;
- Edit property shows the owners and accounts, with no dropdown (one
  county), and a Save with no change writes nothing;
- a mailing address typed for Jane Doe ("tx", "786431234") saves as
  "TX" and "78643-1234"; "r 12345" in Llano is refused as a repeat of
  R12345; "R999" saves in Llano; John Doe's row keeps v0.2.0's stamp,
  and so does the property;
- Old Place's "A1" shows with no advice (no counties); picking County
  Llano in Edit property stores A1 in Llano (section 1's preset), and
  Property details shows "A1 · Llano County".

**Large text, both themes, 48 dp.** The developer's AC15 tests check
both guidelines in both themes on a tall screen, and scrolling at 320 ×
568 at normal text size. QA's `QA S03-29 AC15: at 320 dp with 2x text
(light, dark), Property details …` and `… the property form …` check
both guidelines on every screenful from top to bottom (more than 3 and
more than 5 screenfuls), with the Travis account highlighted and the
high fence advice showing; no overflow or other exception. `QA S03-29
AC15: the 48 dp targets …` measures "Remove owner", "Move up", "Remove
account number", the County dropdown, "Add owner", "Add county" and a
chip's remove button at 2x text: each is at least 48 dp high.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `property_details_input_test.dart`, group `S03-29 AC1: the validators` (5 tests: each length at its limit and one over, with emoji and trimming; State "TX", "tx", "ok", "DC", "PR", "AE" valid, "Tex", "T", "ZZ", "T1" not; the eight ZIPs; the owner name rule; S02-7's `ownerError` unchanged). QA's own-shape test below the form | PASS |
| 2 | Group `S03-29 AC2: cleanAddress and the multi-line fields` (3 tests); `S03-29 AC12: an address with only the prefilled "TX" is stored as no address …`; QA's upgrade test ("tx", "786431234") | PASS |
| 3 | `property_service_test.dart` group `S03-29 AC3: PropertyFields` (round trip; the wizard's step keeps them; `validate` on the new fields and the additional counties; update checks only what differs; D16; `problems()`); `fields_validate_test.dart` and `update_changed_fields_test.dart` as changed; the S03-31 AC11 tests above | PASS |
| 4 | `property_owner_repository_test.dart` (10 tests for AC4). QA's tests of unchanged items, deleted owners, another property's id and what is reported | PASS |
| 5 | `S03-29 AC5: creating returns the new property with its owners readable at once`; `… when an owner fails its check, nothing is written, the property included`; `… updating writes the property, its owners and its accounts together`. QA's four-table comparison | PASS |
| 6 | `S03-29 AC6: the registry marks it derived`; `… an owner row written through RowWriter alone, then deriveOwners, and owners follows; running it again changes nothing`; `… setDerived is the only write to owners in lib/`; `table_registry_test.dart` keeps the name. QA's resolved-code scan | PASS |
| 7 | Group `S03-29 AC7: highFenceAdvice` (2 tests). QA's `QA S03-29 AC7, AC14: …` (info, Recommendation, no link; a blank note stored as none) | PASS |
| 8 | Group `S03-29 AC8: the form's new fields` (3 tests: the chips and "Add county" without the County and the chosen counties, with the helper; "Where the property is" after Ecoregion with "TX" prefilled and the two helpers; High fence with none chosen and tap-to-clear; the owner cards with "Move up" on every card but the first) | PASS |
| 9 | Group `S03-29 AC9: errors and saving` (3 tests). QA's `QA S03-29 AC10: an owner card with only a phone needs a name; …` | PASS |
| 10 | Group `S03-29 AC10: owner cards` (3 tests). QA's City test (only that owner stamped) and the State-only card (observation 161) | PASS |
| 11 | `S03-29 AC11: Burnet County in Additional counties leaves them when County becomes Burnet County; clearing County leaves them as they are` | PASS |
| 12 | `S03-29 AC12: every field shows what was saved; "tx" shows as "TX" and "786431234" as "78643-1234"`; `S03-29 AC12: an address with only the prefilled "TX" …`. QA's save with no change | PASS |
| 13 | Group `S03-29 AC13: …` on Property details (3 tests: every field filled, nothing filled, "County 48999"). QA's `QA S03-29 AC13: a 10,000-character legal description shows in full …` at 320 dp | PASS |
| 14 | `S03-29 AC14: "Partial" with an empty note shows AC7's advice under "High fence note", and Save still works` (form) and `… under "High fence"` (Property details). QA's AC14 test | PASS |
| 15 | `property_screens_a11y_test.dart` (5 tests). QA's 2x text tests at 320 dp in both themes on every screenful, and the 48 dp measurements | PASS |
| 23 | `account_counties_test.dart` (11 tests: `accountCounties`' three examples; the advice's texts for the form and Property details; "County 48999"; no county (Q110); the repeat rule per county and Q111; the labels; the preset; when the dropdown shows) | PASS |
| 24 | `appraisal_account_repository_test.dart` (15 tests). QA's tests below the form | PASS |
| 25 | `property_service_test.dart` group `S03-29 AC25` (3 tests) and the two wizard tests (D16; the County leaving Additional counties, the accounts untouched). QA's wizard tests (observation 162) | PASS |
| 26 | `account_rows_test.dart` (8 tests: every bullet of AC26, including O18's three cases and Q110's R3, R4 and "r3"). QA's stored-Burnet case | PASS |
| 27 | `property_details_test.dart` group `S03-29 AC27` (3 tests, with AC27's three examples). QA's upgrade test (no advice with no counties; "A1 · Llano County" after the preset) | PASS |

**The handoff's assumptions and decisions, QA's view.**

1. *The owner card's "Name" has the property's label.* Agree, as AC8
   says. It sits inside the owner's card.
2. *The prefilled "TX" alone doesn't count as a value.* Agree. The code
   goes further: any State alone counts as blank (observation 161).
3. *Below the form, a blank owner name or account number is refused.*
   Agree: the tables' CHECKs need a value, and the form drops blank
   cards and rows.
4. *"Remove owner" and "Move up" are text buttons.* Agree: they meet the
   48 dp guideline at 2x text.
5. *Additional counties when the directory fails.* Agree.
6. *S03-31 AC11 changes with AC3.* Agree; observation 160.

### Diff review (`4d6580c`)

- No secrets, keys or client ids. No new package. Nothing in the new
  code needs the network: "Visit <website>" goes through `openLink`,
  which checks first and offers to copy the link when offline.
- `core/domain/` stays pure (no Flutter, Drift or clock imports in
  `annual_report.dart`, `property_details_input.dart`, `high_fence.dart`
  or `property_input.dart`), and `layers_test.dart` passes.
- The form's `_save` still has no `catch`, as before S03-29
  (observation 164).
- Dead code: observation 163.

### Owner's device checklist, added for S03-1 and S03-29

These need a phone; none blocks Done. (Round 9a may add items at the
same time; renumber when merging.)

20. **"Visit <website>"** on Property details, for a property whose
    report fields are Unknown: online, the district's site opens in the
    browser; in airplane mode, the offline message and "Copy link" show.
21. **A report reminder.** Set a due date so that a reminder is due in a
    few minutes (Reminders on), wait for "Annual report due in … days",
    and tap it: that property's Property details opens; Back returns.
22. **Large text.** At the phone's largest font size, the property form
    and Property details scroll to the end, and the owner cards' buttons
    are easy to tap.

### Observations (round 9b; not defects)

160. **S03-31 AC11's wording** (for the analyst; QA agrees with the
     change). S03-29 AC3 takes owners and account numbers out of
     `PropertyFields`, so the wizard's Property step, which neither
     shows nor saves them, no longer shows advice for a stored bad
     owner or account number. It shows it for the S03-29 fields it
     doesn't show. S03-31 AC10's list of labels and AC11's example
     ("Appraisal account numbers", "R#1") should change, for example to
     a 501-character Location, as the updated tests do. A stored bad
     owner or account number now shows only in Edit property, as an
     error under its field on Save.
161. **A State alone drops the owner card** (for the analyst, low). An
     owner card with only State changed to "CO" shows no "Enter the
     owner's name" and is dropped on Save (QA's test). AC2 drops a state
     with no street, city or ZIP, so this follows; but the user typed
     something and it vanishes. The analyst could say that any State
     but the prefilled "TX" counts as a value.
162. **The wizard's step and a merged list** (for the developer, low).
     This version can't store an `additional_counties` list with a
     repeat or a code that isn't `48` and 3 digits, but a merge or
     another phone could (D16). With such a list, changing the County in
     the wizard's Property step to one of its counties makes
     `withoutCounty` change the list, so `validate` checks it and the
     step fails with "This step couldn't be saved." (QA's test). With
     the County unchanged, or changed to a county not in the list, it
     saves and keeps the stored text. Applying `withoutCounty` to
     `shownAdditionalCounties(...)`, and leaving out codes that aren't
     Texas codes, would let it save.
163. **Dead code** (trivial). `OwnerFields.mailingAddress` is used
     nowhere; `additionalCountiesError` only by a test (`lib/` calls its
     two halves).
164. **A refusal below the form** (for the developer, low; not new).
     `_PropertyFormState._save` has `try`/`finally` and no `catch`, as
     before S03-29. The form checks what the service checks, so only a
     value from another writer can get past it. For example, a stored
     additional county "12345" (D16 reads it; the form shows a chip
     "County 12345" and no error): adding Burnet County and saving makes
     `validate` refuse the list, the error goes unhandled, and the form
     stays open with no message. A message such as the wizard step's
     "couldn't be saved", or an error under Additional counties, would
     help. Not reachable in this version (QA's test `QA S03-29
     (observation 164): …`).
165. **The derived-column scan** (for the developer). The text scan
     (`derivedColumnWrites`) misses a `Value` held in a variable, a raw
     map key, `toCompanion` and the data class handed to a write. QA's
     resolved-code scan catches them and found nothing in `lib/`. The
     developer may keep either.
166. **A half-filled date hidden by "No"** (S03-1 assumption 2; QA
     agrees). With Mar 31 stored, choosing April clears the day; then
     choosing "No" and saving stores no due date, so Mar 31 is gone. The
     user changed the month first, so this is what they asked for.

### Sprint 3 status after round 9b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-1 | Done | None. Checklist items 20 to 22 need a phone. |
| S03-29 | In progress (batch 1 Done; batch 2 waits for S03-8 and S03-12) | None in batch 1 |

## Round 10a: S03-5 re-check, S03-30 and S03-20

Round 10a, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 5ab1e44` ("Merge S03-30 and
S03-20 for Sprint 3"). That commit holds D03-100's fix (`815a6d9`,
merged in `54373e5`), S03-30 and S03-20 (`7eec5bd`). S03-8, S03-9 and
S03-10 (being fixed, merged or built by other developers) are not
covered. This round's defects would start at D03-130 and its
observations at 170.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-5 Scheduling reminders on the phone (re-check: D03-100) | 11 | 10 | 0 | 1 (AC10) | Done |
| S03-30 Plan editing follow-ups | 8 | 8 | 0 | 0 | Done |
| S03-20 About screen: disclaimer, version and data sources | 6 | 5 | 0 | 1 (AC6) | Done |

No defect. D03-100 is fixed: a change of the phone's time zone
reschedules, once each, exactly the reminders whose instant moved, while
the app runs and after a new start, across both of 2027's
daylight-saving edges, and back again, with nothing cancelled, dropped
or duplicated. S03-30 and S03-20 pass every criterion; QA's probes
(below) found nothing to fix. S03-26 AC7's 30 restore tests passed in
all 18 runs of this round: 10 alone, 6 with three copies running at
once, and both full-suite runs (below), so no flake was reproduced. Observations 170 to 173 are below.

### Results of analyze and test (round 10a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `flutter test` (UTC), with QA's tests | 3,486 passed, 19 skipped, 0 failed |
| `TZ=America/Chicago flutter test`, with QA's tests | 3,495 passed, 10 skipped, 0 failed |
| `flutter test --plain-name "S03-5"` (UTC) | 99 passed, 5 skipped (the Central-only AC7 tests), 0 failed |
| `TZ=America/Chicago flutter test --plain-name "S03-5 AC7"` | 13 passed, 1 skipped (a UTC-only check), 0 failed |

QA added 32 tests in 4 files. None is skipped and none depends on the
host's zone, so the counts at `5ab1e44` before QA are 32 fewer passed,
with the same skips: at `5ab1e44`, 3,454 passed and 19 skipped in UTC,
and 3,463 passed and 10 skipped in Central time. The two full runs ran
at the same time (about 31 minutes each), each under the other's load.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/data/reminder_sync_zone_qa_round10a_test.dart` | 8 | S03-5 D03-100: resume and a new start through the app's wiring, both DST edges, back to the first zone, no duplicates or drops, a refusal |
| `app/test/core/data/plan_edit_unchanged_qa_round10a_test.dart` | 8 | S03-30 AC1 through the repository and service: every field changed and back, order, years as a set, a replaced file, a deleted base |
| `app/test/features/plan/plan_edit_followups_qa_round10a_test.dart` | 10 | S03-30 AC2 to AC7: the prompt on each step, taps outside, "Keep draft", a double tap, walking the steps, a deleted base; the advice for 2028, version 3 and none |
| `app/test/features/settings/about_screen_qa_round10a_test.dart` | 6 | S03-20 AC1 to AC5 on the bundled files: every link through `openLink`, 2.0x text at 320 dp in both themes, Home's no-property menu, "500 MB" |

### S03-26 AC7: the interrupted-restore tests, again

The merge of D03-100's fix noted one failure of "S03-26 AC7's
interrupted-restore test" under load, passing twice alone. The note
doesn't name the test, so QA ran every test whose name has
`S03-26 AC7`: 30 tests in 7 files (`backup_restore_qa_test.dart`,
`restore_kill_round6a_qa_test.dart`, `backup_restore_recovery_test.dart`,
`restore_swap_test.dart`, `restore_recovery_screen_test.dart`,
`backup_screen_qa_test.dart` and `main_start_app_round6a_qa_test.dart`).

- **Alone:** 10 runs of all 30, one after another: 10 passed, 0 failed
  (39 to 61 seconds of test time each).
- **In the full suite:** both full runs above (UTC and Central time,
  at the same time) passed all 30, with no failure anywhere in the
  suite.
- **Under load:** 3 copies of the 30 running at once, twice each: 6
  passed, 0 failed (63 to 66 seconds of test time each, against 39 to
  61 alone).
- **Not reproduced**, so no defect. What could make one of them depend
  on timing, from reading them: the `restore_kill_round6a` tests run
  many restores on disk each and have 5-minute timeouts, but the
  `backup_restore_qa_test.dart` group "a restore stopped inside each
  step" keeps the default 30-second timeout, and its first test restores
  9 times on disk. Under two other agents' runs, a slow disk could push
  it past 30 seconds, which reads as a failure with no assertion
  message (observation 173).

### S03-5 re-check: D03-100

QA read round 8's D03-100 entry, the developer's D03-100 handoff, and
the diff of `815a6d9` (`reminder_sync.dart`,
`notification_scheduler.dart`, `notification_fakes.dart` and the new
`reminder_sync_zone_test.dart`).

- **The fix.** `NotificationScheduler.instantOf(wallClock)` is the same
  instant `LocalNotificationScheduler.schedule` passes to `zonedSchedule`
  (both `wallClockToUtc`). `ReminderSync` remembers each id's instant in
  memory and in `local_settings` (`reminders.scheduledAt`). It returns
  early only when the requests *and* their instants are unchanged.
  Otherwise it schedules, besides the diff's changes, each held request
  whose instant moved or isn't known, leaving out those the diff already
  schedules, so none goes twice. It never cancels for a move and never
  calls `cancelAll`. `forget()` is gone (nothing called it).
- **QA's tests** (`reminder_sync_zone_qa_round10a_test.dart`, 8; the
  phone's zone is a `timezone` location the fake reads). After every run,
  the phone holds each planned request once, at the instant its
  wall-clock time has in the phone's zone, and `reminders.scheduledAt`
  equals what the phone holds.
  - **While the app runs:** the whole app under `AppStartUp`, in
    Chicago. The zone moves to Denver and the app goes through
    inactive, hidden, paused and back to resumed. Every held reminder is
    scheduled once, an hour later, at the same local time, and nothing
    is cancelled. The `reminders.scheduledAt` write that follows makes
    one more debounced run, which makes no scheduler call.
  - **While the app was closed:** a run through `reminderSyncProvider` in
    a `ProviderContainer`, then disposed; the zone moves; a new container
    on the same database and phone reschedules every reminder an hour
    later. A third start in the same zone reads the phone once
    (`pending`) and does nothing else.
  - **March's edge:** Phoenix (no DST) to Chicago on 2027-03-10, daily
    8:00 AM over 14 days. The days before 2027-03-14 move one hour
    (15:00Z to 14:00Z); the 14th and later move two (to 13:00Z); each id
    once. Back to Phoenix, every instant is the first one again; then no
    call.
  - **November's edge:** Phoenix to Denver on 2027-11-03: only Nov 3 to
    6 move (Denver is UTC-6 until Nov 7, then UTC-7 like Phoenix). Back
    to Phoenix moves the same four back.
  - **Time passing over an edge in one zone** (Chicago, Mar 12 to Mar 15
    and Nov 5 to Nov 8, with fired reminders gone from the phone):
    nothing held is scheduled again, only the 3 new days at the horizon.
  - **Back to the original zone:** Chicago to Denver and back before any
    run: no call at all. With a run in Denver in between, every reminder
    is scheduled once more, at exactly the first instants, and the stored
    JSON equals the first one.
  - **No duplicates or drops with other changes in the same run:** a
    zone change with a chore's time moved from 8:00 to 9:00 cancels and
    schedules each id once (AC3: the payload's `fireAt` changed), cancel
    first, never scheduling one a second time as "moved". A zone change
    with the chore deleted cancels its ids, schedules none, and empties
    the stored instants.
  - **A refusal during a zone change:** the refused id keeps the old
    instant on the phone and leaves the stored map, the run is
    incomplete, and the next run schedules that one id alone. The run
    after that makes no call.
- **Restore** (`reminders.scheduledAt` cleared and rebuilt): the map-fix
  developer's change is **not on `5ab1e44`**. `SettingKeys.clearedByRestore`
  is still `[reminders.permissionAsked]`, so a backup still carries and
  restores the key. Skipped as asked (observation 171).
- **On a phone:** whether a resume, and not only a new start, reads the
  new zone depends on the Dart VM. It stays checklist item 19.

| AC | Evidence (round 10a) | Result |
| --- | --- | --- |
| 1 | Unchanged since round 8 (the fix touches no manifest, Gradle or pubspec file); `S03-5 AC1: …` passes | PASS |
| 2 | `S03-5 AC2: …` and round 8's QA tests pass | PASS |
| 3 | `S03-5 AC3: …` pass; QA's zone-plus-time test: each changed id cancelled and scheduled once | PASS |
| 4 | `S03-5 AC4: …` and round 8's QA cap test pass | PASS |
| 5 | `S03-5 AC5: …` pass: the third run still makes no scheduler call | PASS |
| 6 | `S03-5 AC6: …` pass; QA's resume test through `AppStartUp`; the stored key's write makes one more run with no call | PASS |
| 7 | `S03-5 AC7: …` with `TZ=America/Chicago`; `reminder_sync_zone_test.dart`'s DST test after a move; QA's March and November edges | PASS |
| 8 | `S03-5 AC8: …` and round 8's 9 QA tap tests pass | PASS |
| 9 | `S03-5 AC9: …` and round 8's restore test pass | PASS |
| 10 | Needs a phone (items 10 to 19; item 19 is the change of zone) | Needs device |
| 11 | `S03-5 AC11: …` passes; the fix adds only `dart:convert` and repositories `reminder_sync.dart` already used | PASS |

### S03-30 Plan editing follow-ups

QA read the criteria, the notes, the Q106 and Q107 rows of
`sprint-02.md`, Sprint 2's observations 84 and 102, the handoff, and the
diff of `7eec5bd` for S03-30 (`plan_edit_rules.dart`, `plan_labels.dart`,
`plan_import_service.dart`, `discard_edit.dart`,
`import_wizard_screen.dart`, `new_version_dialog.dart`,
`review_step.dart`) and its tests. `_samePractice` compares every column
of `planned_practices` that describes the plan (all but the row's ids,
stamps and `customConstraints`), and `documentIds` follows the links'
`position` order.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S03-30 AC1: …` in `test/core/domain/plan_edit_unchanged_test.dart` (one test per change, undone by hand, sets, keys) and `test/core/data/plan_edit_unchanged_test.dart`. QA's 8 `QA S03-30 AC1: …` tests: every plan and practice field changed and back, one at a time and all at once; activities and years as sets; order swapped and back; a practice added and deleted again; a file replaced by the same file, or removed and attached again; a deleted base, a first-import draft and an unknown id give false | PASS |
| 2 | `S03-30 AC2: …` (the text, the buttons, a tap outside, system back; system back on step 1 after walking the steps). QA's: system back on steps 2 to 5 goes back a step with no dialog; the close button asks on each step and system back leaves the wizard on that step; taps at six points outside do nothing; two quick taps ask once; walking every step with Next on two other plans still asks | PASS |
| 3 | `S03-30 AC3: …` ("Discard": the saved plan, no card, files kept; "Keep draft": the card). QA's: after "Keep draft", the draft row, its practices and its links are identical (stamps included), "Continue editing" reopens step 3, and closing asks again | PASS |
| 4 | `S03-30 AC4: …` (a change: no dialog, the card; property details only: the dialog, and the property keeps 1,300 acres; both "Discard changes" keep S02-13 AC12's dialog; "Save changes" unchanged). QA's: a deleted base closes with no dialog and no error | PASS |
| 5 | `S03-30 AC5: …`: the four texts, the version numbers, the nulls, `validateNewVersion` accepting Jul 1, 2026; `saveEdit` saves v2 from Jul 1, 2026 with years from 2027. QA read `validateNewVersion` and `saveEdit`: neither calls `effectiveDateAdvice` | PASS |
| 6 | `S03-30 AC6: …` (under the field, a caution Recommendation, follows the date, hidden with an error). QA's: from 2028, the two-year text on today's date ("2026 and 2027 … from Nov 28, 2026 … until then, choose Jan 1, 2028."); version 3's text names versions 3 and 2; none when the years start in the date's year | PASS |
| 7 | `S03-30 AC7: …` ("Use" sets Jan 1, 2027 and the advice goes; Save with Jul 1, 2026, the snackbar, and Home's "No plan in effect for 2026."). QA's: "Use Jan 1, 2028" revalidates at once (today the latest date is Dec 31, 2027, so "Choose a date no later than Dec 31, 2027." shows, the advice goes, and "Save version" saves nothing); version 3 saved on an earlier date with the advice showing (NFR-15) | PASS |
| 8 | `S03-30 AC8: …` (both dialogs, both themes, the guidelines; 2.0x text at 320 x 568 with Roboto, scrolled to "Use", 48 dp buttons) | PASS |

- **The existing tests changed for Q106** (`plan_screen_test.dart`
  S02-13 AC6, `plan_edit_qa_test.dart` QA S02-13 AC6 twice, and
  `plan_edit_accessibility_test.dart` S02-13 AC14): each only adds a tap
  on "Keep draft" after closing an unchanged edit. QA read each in full.
  They still prove their stories: the card with its step and "Continue
  editing"; the wizard opened on its own and Back on step 1; the Plan
  screen's guidelines with the card. The added tap fails if no dialog
  shows, so they now pin AC2 too. A changed edit closing with no dialog
  is AC4's own test.
- **Diff review.** No network, no secrets, no dead code. One point for
  the developer: observation 170.

### S03-20 About screen

QA read the criteria, the notes, the handoff, O13, Q78, M8 and D20, and
the diff of `7eec5bd` for S03-20 (`about_screen.dart`, `about_texts.dart`,
`app_version.dart`, the route and the three menus) and its tests.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S03-20 AC1: …` (Properties tab, Home, Home with no property; `/about`, no NavigationBar, Back). QA's: Home's no-property menu lists exactly Reminders, Backup and restore and About; About opens and Back returns to Home | PASS |
| 2 | `S03-20 AC2: …` (the name, the version, exactly the six paragraphs) and `about_texts_test.dart`. "500 MB" comes from `formatStorageLimit(maxTileStoreBytes)` (`500 * 1000 * 1000`, S03-8 AC12). QA's: the paragraph follows the limit it is given (250 MB, 1,500 MB, 2.5 MB), and the screen passes the constant | PASS |
| 3 | `S03-20 AC3: …` on fixtures (the order, `openLink`, offline, each failure message in its row) and on the bundled files. QA's on the bundled files: all 14 addresses, once each, in order, each opened through `openLink` with the exact address; each row's own date (Nov 29, Nov 30 nine times, Dec 1); a link no app can open shows `openLink`'s message. The loaders already refuse a missing or non-https address, so no empty link can show | PASS |
| 4 | `S03-20 AC4: …` (3 tests). QA set `pubspec.yaml`'s version to `0.3.0+3`, ran `test/core/app_version_test.dart`, saw the equality test fail ("Expected: '0.3.0+3', Actual: '0.2.0+2'"), and put the file back | PASS |
| 5 | `S03-20 AC5: …` (the guidelines in both themes; 320 x 568 scrolled to the last link). QA's: 2.0x text at 320 x 568 in light and dark on the bundled data: no overflow, and each of the 14 links, scrolled to, is at least 48 x 48 dp, inside the screen, passes both guidelines there, and opens | PASS |
| 6 | Needs a phone: checklist items 40 and 41 | Needs device |

- **For the analyst (the developer's point).** `practices.json`'s
  `source` is one prose string, so the catalog's row shows all 839
  characters of it as its name, including notes meant for the team
  (observation 172). QA didn't change the catalog.
- **Diff review.** No network beyond `openLink`; no package added; no
  secrets. `AboutScreen` reads only providers the app already loads.

### Owner's device checklist, added for S03-20

These need a phone; none blocks Done. (Round 10b may add items at the
same time; renumber when merging.)

40. **About from every menu.** Open About from the Properties tab, from
    Home with a property, and from Home on a new phone with no property:
    it shows "Version" with the installed APK's version and build.
41. **About's links.** Online, each link opens in the browser; in
    airplane mode, each shows the offline message with "Copy link". At
    the phone's largest font size the screen scrolls to the last link.

### Observations (round 10a; not defects)

170. **An error while closing "Edit plan"** (S03-30, for the developer;
     low). `_closeEdit` runs unawaited, with `try`/`finally` and no
     `catch`. If `isEditUnchanged` or `discardEdit` throws (a database
     error), the error goes unhandled and the wizard stays open with no
     message. A snackbar, or closing as before with the card, would be
     kinder. Not reachable without a broken database.
171. **`reminders.scheduledAt` and a restore** (S03-5, for the main
     session). The map-fix developer's change adding the key to
     `SettingKeys.clearedByRestore` isn't on `5ab1e44`. Until it merges,
     a backup carries the source phone's instants. That is harmless in
     nearly every case: an instant that differs only causes one more
     schedule, and a missing id is scheduled by the diff. The one gap is
     the developer's: a phone whose zone changed with no run noticing,
     restored from a backup made in the new zone. When the change
     merges, `QA S03-5 AC9 (Q97)`'s pinned list in
     `backup_restore_qa_test.dart` must include the key; QA will check it
     then.
172. **The catalog's row on About** (S03-20, for the analyst; the
     developer's point, and QA agrees). The row shows `practices.json`'s
     whole `source` (839 characters) as its name, including "The review
     is docs/catalog/practices-review.md. Check again against TPWD
     yearly." and the owner's decision on food plots' window. The links
     and the date are right. A later catalog revision could add a
     `sources` list like `ecoregions.json`'s (named TPWD documents with
     their URLs and dates); `catalog_qa_test.dart`'s "only the four
     top-level fields" test would change with it.
173. **S03-26 AC7's timing** (for the developer). Not reproduced in 18
     runs (alone, three at once, and in the full suite). If it fails
     again, check
     the log for a `TimeoutException`: "frozen before each of the 9
     steps" keeps the default 30-second timeout and does 9 restores on
     disk. A `timeout: const Timeout(Duration(minutes: 2))` on it, as the
     kill tests have, would remove that cause.

### Sprint 3 status after round 10a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-5 | Done | None. AC10 needs a phone (checklist items 10 to 19). |
| S03-30 | Done | None |
| S03-20 | Done | None. AC6 needs a phone (checklist items 40 and 41). |

## Round 10b: S03-8 re-check, S03-9 and D03-110

Round 10b, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 800cc86` ("Merge Sprint 3 QA
round 10a"). That commit holds the D03-110, D03-111 and D03-112 fixes
(`cd5fb16`), S03-9 (`d9e444d`, merged in `98a5912`) and their merge
(`fbbcbc2`, `1eafa8c`). S03-10, S03-14 and S03-15 (being built by other
developers) are not covered. This round's defects start at D03-140 and
its observations at 180.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-8 Map tab (re-check: D03-111, D03-112) | 16 | 14 | 0 | 2 (AC11, AC16) | Done |
| S03-9 Points: add at my location or by long-press, and the feature form | 8 | 6 | 1 (AC4: D03-140) | 1 (AC8) | Failed QA (D03-140, major) |
| S03-6 (re-check: D03-110) | 16 | 16 | 0 | 0 | Done (D03-110 closed) |
| S03-5 (observation 171) | 11 | 10 | 0 | 1 (AC10) | Done (observation 171 closed) |

D03-111 and D03-112 are fixed. In every mode (the empty card, a
feature, finding a position, the crosshair bar), on both phones, at
every text size and in both themes, nothing covers the credit or
another control, every control is at least 48 dp, whole and reachable,
and the camera is kept while the crosshair bar comes and goes. Property
details shows "Saved imagery". S03-8 passes every criterion a test can
reach, so it is Done. S03-9 fails on one major defect: **offline, the
offline banner covers the crosshair** on a 320 dp phone at any text
size and on a 360 dp phone from 1.3x, and a drag over the crosshair
there scrolls the banner instead of moving the map (D03-140). Offline is
where the crosshair is needed most (AC8 is airplane mode). Everything
else in S03-9 passes, including the geolocator results end to end, a
slow fix, and the form's lengths and stamps. D03-110 is fixed, with no
throw in 20,000 random circles over the globe. Observation 171 is
closed: a restore clears `reminders.scheduledAt`, and the next run
rebuilds it from this phone's instants.

### Results of analyze and test (round 10b)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `flutter test` (UTC), with QA's tests | 3,644 passed, 20 skipped, 0 failed (at `800cc86` before QA: 3,572 passed, 11 skipped) |
| `TZ=America/Chicago flutter test`, with QA's tests | 3,653 passed, 11 skipped, 0 failed (before QA: 3,581 passed, 2 skipped) |
| The map, S03-9 and restore tests the developers named, before QA's (`test/features/map`, `test/core/map`, `test/core/domain/map`, `location_service_test.dart`, `android_location_setup_test.dart`, `restore_scheduled_at_test.dart`, the two "Saved imagery" tests on Property details) | 431 passed, 1 skipped (the full-size seed zip), 0 failed |

QA added 81 tests in 4 files: 72 pass and 9 are skipped for D03-140
(they fail with `--run-skipped`, 6 of them on the phones and sizes
where the banner reaches the crosshair, and should pass once it is
fixed). None depends on the host's zone, so the counts at `800cc86`
before QA are 72 fewer passed and 9 fewer skipped.

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/map/map_overlays_round10b_qa_test.dart` | 53 | S03-8 D03-111 with S03-9's modes: 48 cases (2 phones, 3 scales, 2 themes, 4 modes) of every control's size, wholeness and reachability, and the credit; the camera kept through the bar at 4 sizes; both status cards at 2.0x |
| `app/test/features/map/add_point_round10b_qa_test.dart` | 21 (9 skipped, D03-140) | S03-9 AC1 to AC7 probes: geolocator results end to end, a slow fix, a far fix, lengths in user-perceived characters, stamps and GeoJSON, NFR-8, 2.0x at 320 dp; D03-140 at 9 sizes |
| `app/test/core/domain/map/circle_range_round10b_qa_test.dart` | 6 | D03-110: both sides of 180°, both poles, just inside, under 1 m, 20,000 random circles, the rectangle tool |
| `app/test/core/app/restore_scheduled_at_round10b_qa_test.dart` | 1 | Observation 171: cleared by a restore and rebuilt by the next run |

### S03-8 re-check: D03-111 and D03-112

QA read round 9a's D03-111 and D03-112 entries, the developer's notes
under them, the updated handoff (the `_MapOverlays` layout), and the
diff of `cd5fb16` and the S03-9 merge for `map_screen.dart`,
`map_credit.dart`, `flutter_map_surface.dart` (only `_Attribution`
replaced by `MapCredit`), `add_sheet.dart`, `saved_imagery_section.dart`
and `property_details_screen.dart`, and the developer's
`map_overlays_layout_test.dart` (57), `map_credit_test.dart` (18) and
`property_details_saved_imagery_test.dart` (1).

**D03-111, with QA's own tests** (`map_overlays_round10b_qa_test.dart`,
the real surface with a fake tile source, Roboto, offline so the banner
shows). For 320 × 568 and 360 × 740 dp, 1.0x, 1.3x and 2.0x text, light
and dark, and each mode (the empty card; a feature; "Finding your
position…"; the crosshair bar), 48 cases:

- **Every control** in the mode ("Zoom in", "Zoom out", "Go to my
  location", and "Add", or "Cancel" and "Place point" with the bar, and
  the card's "Add a point") is at least 48 × 48 dp (the bar's buttons
  56 dp), whole (not clipped by a scroll view), inside the screen, above
  the navigation bar, clear of the credit and of each other, and a hit
  test at its centre reaches it. `androidTapTargetGuideline` passes. At
  2.0x on 320 × 568 with the bar up, the buttons wrap into two columns
  and all three stay whole.
- **The credit** is on the map, above the navigation bar, never cut off
  (`didExceedMaxLines` false, its box as tall as its text), on its dark
  `#CC000000` band, at 12 sp × the phone's scale up to 1.3x (15.6 sp at
  2.0x).
- **The camera** (4 tests, 320 and 360 dp, 1.0x and 2.0x): after a pan
  and "Zoom in", the bar coming keeps the same controller, centre and
  zoom while the map gets shorter, with the crosshair at the map's
  centre; "Cancel" gives back the map's full height with the same
  centre and zoom; a pan under the crosshair, then "Place point", opens
  the form at exactly the camera's centre, and Back leaves the camera
  there.
- **Both status cards** ("Finding your position…" and the banner) at
  2.0x on 320 dp: the first shows, and the banner's last words scroll
  into view.
- **But** with the bar up and offline, the banner covers the crosshair.
  The developer's layout test checks the bar, not the crosshair, against
  the other overlays. QA records it as D03-140 under S03-9 AC4, since it
  is the crosshair's criterion; the fix lives in `_MapOverlays`. QA's
  camera tests pan from the map's top right corner, which nothing
  covers, for that reason.

**D03-112.** `PropertyDetailsScreen` ends with `SavedImagerySection`
after "Owners", aligned with the other headings. QA's round 9a test
(unskipped) and the developer's pass. Clearing goes through the dialog
to "Saved imagery: <0.1 MB".

**The two decisions** (QA's view; no criterion fails):

- **The credit stops growing at 1.3x (15.6 sp).** Legible: 15.6 sp is
  larger than the app's 14 sp body text, in white on a band with 12.6:1
  contrast over white imagery and 21:1 over black (observation 147). It
  meets the attribution need: USGS imagery is public domain, the notes
  ask that the credit be shown "as the service gives it", and it is, in
  full and verbatim from `base_layer.json`, whole and uncovered in every
  mode; the About screen gives the same credit and source at the
  phone's own text size (S03-20 AC3). O19 is about labels, not the
  credit. Someone reading at 2.0x sees the credit at 0.78 of their size;
  since it is an attribution, not something to act on, QA agrees with
  the cap (observation 180).
- **"Add to the map" scrolls.** QA agrees. At 2.0x on 320 and 360 dp
  both rows are 56 dp, whole once scrolled to, and pass the tap-target
  guideline; the tip scrolls into view (the developer's 6 tests).
  Letting the sheet grow taller (`isScrollControlled`) would only save a
  scroll at 2.0x.

| # | Criterion | Evidence (round 10b) | Result |
| --- | --- | --- | --- |
| 1 | Four destinations, each with its own stack | `map_screen_test.dart` AC1 (3 tests) pass | PASS |
| 2 | No property: the prompt; a property: its name, the base layer, the credit visible | `map_screen_test.dart` AC2, `flutter_map_surface_test.dart` AC2; the developer's 48 layout cases; QA's 48 cases (the credit whole, unclipped and uncovered in every mode); QA's round 9a tests, unskipped | PASS (D03-111 closed) |
| 3 | Draws only through `MapSurface`; gestures; the camera; rotation off; the seam | `flutter_map_surface_test.dart` AC3, `map_imports_test.dart`, QA's round 9a drag tests pass; only `core/map/surface/` imports flutter_map (unchanged) | PASS |
| 4 | `buildMapScene` | `map_scene_test.dart` (12) pass | PASS |
| 5 | Colours and icons | `activity_colors_test.dart`, `feature_icons_test.dart` pass | PASS |
| 6 | The camera's fit; Texas and the card | `map_screen_test.dart` AC6 (6) pass; the card whole with "Add a point" at every size (QA's 48 cases) | PASS |
| 7 | `base_layer.json` and its parser | `base_layer_test.dart` (9), `flutter_map_surface_test.dart` AC7 pass | PASS |
| 8 | The offline banner | `map_screen_test.dart` AC8 (2) pass; the banner clear of the buttons and readable to its end at every size (both layout tests) | PASS |
| 9 | "Go to my location" | `map_screen_test.dart` AC9 pass; now through `GeolocatorLocationService` (QA's NFR-8 test: one fix per press) | PASS |
| 10 | The guidelines in both themes | `map_screen_test.dart` AC10 (4) pass; QA's tap-target guideline in 48 cases with the real surface | PASS |
| 11 | On a phone | Checklist items 30 to 34 (item 34 is the larger-text check) | Needs device |
| 12 | The tile store | `tile_store_test.dart`, `tile_store_start_up_test.dart`, QA's round 9a probes pass | PASS |
| 13 | "Saved imagery" on Property details | `property_details_saved_imagery_test.dart`, QA's round 9a test (unskipped), `saved_imagery_section_test.dart` (6) | PASS (D03-112 closed) |
| 14 | "+" and "−" | `map_screen_test.dart` AC14, `flutter_map_surface_test.dart` AC14 pass; 48 dp at every size | PASS |
| 15 | The USGS values | Unchanged since round 9a (`base_layer.json` not touched) | PASS |
| 16 | Smooth with 300 features | QA's round 9a seed restore passes; frames on a phone (item 35) | Needs device |

### S03-9 Points: add at my location or by long-press, and the feature form

QA read the criteria, the notes, the handoff (the package, the
manifest, the five choices, the device checklist), D2, D10, D15, NFR-5
and NFR-8, then `location_service.dart`, `feature_form.dart`,
`add_sheet.dart`, `crosshair.dart`, `feature_form_screen.dart`,
`map_screen.dart`, the route in `app.dart` and `app_routes.dart`,
`AndroidManifest.xml`, geolocator_android 5.2.1's `getCurrentPosition`
(it applies `timeLimit` with `Future.timeout` and cancels the native
request), and the developer's 53 tests.

**Probes** (QA's `add_point_round10b_qa_test.dart` unless named):

- *"Add at my location", end to end through `GeolocatorLocationService`*,
  with a fake of geolocator's platform (not the screen's fake service).
  Opening the map asks nothing. Refused: the permission is asked once,
  then AC3's message; the next press asks again. Refused for good: the
  same message and no prompt. Location off: its message, with only
  `isLocationServiceEnabled` asked. Allowed: one `getCurrentPosition`,
  the form at 30.75102, −98.67541, "Accurate to about 26 ft". No
  position stream at any point.
- *A slow fix.* With the platform timing out at its `timeLimit` (as
  geolocator_android does), "Finding your position…" shows for 29 s
  with no message, "Add" is disabled and a long-press is ignored; at
  30 s the timeout message shows, one request was made, nothing is
  saved, and "Add" works again. A fix with no accuracy, or a latitude
  of 91, shows the timeout message (the developer's choice 3).
- *A fix outside the property's view* (Dallas, 32.776665, −96.796989):
  the form opens there, saves "Feeder 2 added", and the point is in the
  scene, but off screen: the camera doesn't move to it (observation
  181).
- *Long-press and the crosshair.* The developer's tests cover the
  long-press, "Place point" at the camera's centre and "Cancel". QA's:
  the crosshair is at the map's centre at every size, and the camera is
  kept through the bar (above). **Offline, the banner covers it:
  D03-140.** A long-press while the crosshair shows opens the form for
  the pressed spot and leaves the crosshair up (observation 184).
- *Validations block; advice doesn't (NFR-15).* A name of 101 family
  emoji (each 8 code units) shows "Use 100 characters or fewer" and Save
  saves nothing; 100 of them with spaces around pass and save trimmed.
  Notes of 2,001 characters block Save with every other field valid;
  notes of only spaces and newlines save as none. A 1,000 m fix shows
  "Accurate to about 3,281 ft" and the warning, and saves. The
  developer's tests cover "Choose a type", "Enter a name", 100 and 101,
  2,000 and 2,001, saving with the stored practice's advice, and the
  100 ft edge.
- *The save (D2, D15).* `MapFeatureRepository.add` writes through
  `writer.insert` (`RowWriter`). The saved row has a UUID v4 id,
  `createdAt` and `updatedAt` from the clock, `createdBy` and
  `updatedBy` the install's `local:` user, no `deletedAt`. A fix at
  (30.12345650000001, −98.0000004) shows "30.12346, -98.00000" and is
  stored as `{"type":"Point","coordinates":[-98,30.123457]}`: 6
  decimals, no trailing zero.
- *Back and discard.* Back from the form adds nothing (the developer's
  test); there is no "Discard?" prompt, as on the entry form
  (observation 186). System Back while the crosshair shows isn't
  handled by the app, so on a phone it leaves the app with the
  crosshair still up (observation 183).
- *GPS only while adding (NFR-8).* Opening the map, switching tabs, a
  long-press, saving, the crosshair, "Place point" and the form make no
  platform call; "Point at my location" and "Go to my location" make one
  `getCurrentPosition` each. `android_location_setup_test.dart` finds no
  `getPositionStream` in `lib/` and no background location permission
  in the manifest; QA read the manifest.
- *Large text, themes and targets.* The form at 2.0x on 320 × 568 with
  Roboto, light and dark, with the rough-fix warning: no overflow, the
  Type and Activity menus open, every field and Save at least 48 dp,
  both guidelines pass at the top and scrolled to the warning. "Add to
  the map" at 2.0x on 320 and 360 dp: both rows 56 dp and reachable. The
  developer's AC7 tests pass both guidelines in both themes at 1.0x.
- *Diff review.* No network beyond geolocator; no secrets; no dead code.
  The route's `accuracy` parameter is read with `double.tryParse`, so a
  hand-made link could pass `NaN` or a negative number (the app builds
  the link itself; trivial, observation 187).

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | "Add" opens "Add to the map" with the two rows and the tip; the card's "Add a point" opens it | `add_point_test.dart` AC1 (2); QA's sheet at 2.0x on 320 and 360 dp | PASS |
| 2 | One request, 30 s, "Finding your position…", the form with "Accurate to about 26 ft"; the warning past 100 ft, saving allowed | `add_point_test.dart` AC2 (3), `location_service_test.dart` (the 30 s `timeLimit`); QA's end-to-end fix, slow fix, far fix and 3,281 ft | PASS |
| 3 | The three messages in a snackbar, nothing saved; the permission asked the first time, never at start-up | `add_point_test.dart` AC3 (5), `location_service_test.dart` (11); QA's run through `GeolocatorLocationService` for each result | PASS |
| 4 | Long-press: the form there, no accuracy; "Point at the centre of the map": the crosshair, the bar, 56 dp buttons, "Place point" at the camera's centre | `add_point_test.dart` AC4 (3); QA's camera tests. **But offline the banner covers the crosshair** (QA's 9 skipped tests; 6 fail when run) | FAIL (D03-140) |
| 5 | The form's fields, the defaults that follow the type, "No activity" grey, the practices, the stored practice with advice, coordinates and accuracy, the rules as the user types | `add_point_test.dart` AC5 (5), `feature_form_test.dart` (7); QA's lengths in user-perceived characters and trimming | PASS |
| 6 | Saved, on the map in its colour (grey with none), "Feeder 4 added" | `add_point_test.dart` AC6 (4); QA's stamps and canonical GeoJSON | PASS |
| 7 | The form and the sheet pass both guidelines in both themes | `add_point_test.dart` AC7 (10); QA's form at 2.0x on 320 dp in both themes | PASS |
| 8 | Airplane mode outdoors: a fix, saved and shown; still there after a restart | Checklist items 42 to 49 below | Needs device |

### D03-140: offline, the banner covers the crosshair

- **Story:** S03-9 (AC4; the layout is S03-8's `_MapOverlays`).
  **Severity:** major. The crosshair is how a point is placed exactly
  without a long-press (NFR-5, gloves), and offline is the field's usual
  state: AC8 is airplane mode, and the banner shows whenever the tile
  server can't be reached.
- **Steps:** a property with a feature, the network check offline (or a
  tile failing), "Add", "Point at the centre of the map". QA's tests
  `QA S03-9 AC4 (D03-140): offline, at <scale>x on a <phone> dp phone,
  no overlay covers the crosshair, and a drag on it pans the map`
  (skipped).
- **Expected:** the crosshair marks the map's centre (AC4) and stays
  visible, and dragging the map at the crosshair moves the map; nothing
  covers it (D03-111's "nothing overlaps").
- **Actual:** the banner sits in the left column from the top down; with
  the bar up the map is shorter, so the banner reaches past the centre,
  and it is drawn above the crosshair (the crosshair is under
  `_MapOverlays` in the stack). Measured, the 48 dp crosshair against
  the banner:

  | Phone | 1.0x | 1.3x | 2.0x |
  | --- | --- | --- | --- |
  | 320 × 568 | covered (banner to y 216; crosshair 178 to 226) | covered (banner to y 256) | the left arm covered (banner to x 144 and y 150) |
  | 360 × 740 | clear | the top arm covered (banner to y 278; crosshair 257 to 305) | covered (banner to y 344) |
  | 412 × 915 | clear | clear | covered (banner to y 416) |

  Where it covers, a vertical drag at the crosshair scrolls the banner's
  scroll view instead of panning the map. "Place point" still uses the
  right centre, but the user can't see the spot it marks.
- **Fix idea:** while placing, keep the crosshair's area clear: for
  example cap the status column at the space above the crosshair (half
  the map's height less 24 dp and a margin), show the offline state as a
  one-line chip while the bar is up, or put the status cards in the
  bar. Add the crosshair to `map_overlays_layout_test.dart`'s overlap
  checks. QA's 9 tests should then pass.
- **Extended in round 11a (S03-10's "Move" bar):** the same banner
  covers the point being moved, in the same 6 of 9 cases. See round
  11a's "D03-140, extended to Move's bar"; QA's 9 more skipped tests in
  `feature_sheet_round11a_qa_test.dart` should pass with the fix.

### D03-110 re-check (S03-6)

QA read the fix (`_Plane.tryUnproject`, `circleOutOfRangeMessage`) and
the developer's test. QA's `circle_range_round10b_qa_test.dart`:

- Circles crossing +180° and −180° (at 0°, 30°, −45° and −60°), centred
  on ±180°, and with the edge tapped across 180° (the plane measures the
  long way round, so the circle is far too big) all give "The circle
  can't reach past 180° longitude or a pole. Draw a smaller circle."
- Circles crossing either pole, centred on a pole, and at 89.9999°N,
  where a few metres east are many degrees of longitude, give it too.
- Just inside (179.998°, −179.998°, 179.99° at the equator, 89.99°N and
  S) and a Texas circle give 64 points in range, which `validateArea`,
  `areaProblem`, `areaAcres` and `centroid` read without throwing. A
  point exactly on 180° is valid.
- Under 1 m keeps `circleEdgeMessage`, also at the pole and on 180°.
- 20,000 random circles over the globe (anywhere, small ones, near the
  poles, near 180°): none throws; each gives 64 points in range or one
  of the two messages.
- `rectangleFromCorners` at the range ends gives its points or its
  message.

D03-110 is closed. S03-6 stays Done.

### Observation 171: `reminders.scheduledAt` and a restore

`SettingKeys.clearedByRestore` is now `[reminders.permissionAsked,
reminders.scheduledAt]`, `ReminderSync.scheduledAtKey` points to the
same key, and QA S03-5 AC9's pin in `backup_restore_qa_test.dart` lists
both. QA's `restore_scheduled_at_round10b_qa_test.dart`, through the
app's providers on real files: phone A schedules a daily chore, stores
its instants plus a stale id, and exports. Phone B has its own chore,
scheduled and stored, then restores A's backup. Right after the
restore the key is empty and `reminderSyncProvider` is a new instance
(no instants kept in memory). Its first run cancels B's own reminders,
schedules A's once each, and writes the key with exactly the ids B now
holds, at B's instants (the stale id gone). The run after makes no call.
Round 8's test shows the new database gets a new trigger. Observation
171 is closed; S03-5 stays Done.

### Owner's device checklist, added for S03-9

From the developer's checklist (AC8 and what only a phone shows). Round
10a used 40 and 41; renumber when merging if another round used these.

42. **The APK builds** in CI with geolocator (the manifest merge).
43. **No prompt early.** Opening the app and the Map tab asks for
    nothing. The first "Point at my location" (or "Go to my location")
    shows Android's prompt, with precise and approximate.
44. **Refusals.** Refuse: AC3's message. Refuse again with "Don't ask
    again": the same message and no prompt next time. Allow it in
    Android Settings: it works.
45. **Location off** in quick settings: AC3's message.
46. **A real fix outdoors:** "Finding your position…", then the form
    with coordinates and an accuracy of about 10 to 50 ft, and the
    point where you stand on the imagery. With "Approximate" only, the
    warning shows and Save works. Indoors with no fix: the timeout
    message after about 30 s, and the status bar's location icon goes
    away.
47. **AC8:** airplane mode outdoors, "Point at my location": a fix, the
    point saved and shown over cached or blank imagery; force-stop and
    reopen: it is still there.
48. **The crosshair** one-handed and in gloves, on light and dark
    imagery: "Cancel" and "Place point". Also offline (the banner
    showing), once D03-140 is fixed: the crosshair stays visible.
49. **Back while placing:** note what Android's Back does with the
    crosshair up (observation 183).

### Observations (round 10b; not defects)

180. **The credit's 1.3x cap** (S03-8, the developer's decision; QA
     agrees). See the decisions above. If the owner prefers the credit
     to follow every text size, the layout now measures it, so only
     `MapCredit.maxTextScale` changes, at the cost of map space on a
     small phone.
181. **A point saved outside the view stays out of sight** (S03-9, for
     the analyst; low). After "Point at my location" with the camera
     elsewhere, "Feeder 2 added" shows but the point is off screen.
     Centring on a new point when it is outside the visible bounds, or a
     "Show" action on the snackbar, would close it. S03-10's feature
     details may want the same.
182. **A snackbar covers "Add" and, at 2.0x, the map's buttons** (S03-8
     and S03-9; low). The developer noted it for "Add". Measured: at
     1.0x the snackbar (88 dp) covers only "Add"; at 2.0x an AC3 message
     is 268 dp tall and covers "Add", "Zoom in", "Zoom out" and "Go to
     my location" for its 4 seconds, on 320 and 360 dp. After a
     location error the user can't press "Add" again until it goes (or
     is swiped away). Lifting the overlays above a showing snackbar, as
     the Scaffold does for a floating action button, would fix it.
183. **System Back while the crosshair shows** (S03-9, for the analyst).
     The app doesn't handle it (`handlePopRoute` returns false), so
     Android leaves the app and the crosshair is still up on return.
     S03-11 AC4 makes Back act as "Cancel" while drawing; QA suggests
     the same for the crosshair, which S03-11's "Add point" reuses.
184. **A long-press while the crosshair shows** (S03-9; low) opens the
     form for the pressed spot, and after Back or Save the crosshair is
     still up. Ending the crosshair mode on a long-press, or ignoring
     the long-press while placing, would be clearer.
185. **A position found after leaving the tab** (S03-9; low). If the
     user switches tab while "Finding your position…" shows, the form
     opens over that tab when the fix comes (it is outside the shell),
     and the "added" snackbar shows on the Map tab's own messenger,
     unseen.
186. **No "Discard?" on the feature form** (S03-9, for the analyst).
     Back drops what was typed, as on the entry form; no criterion asks
     for a prompt.
187. **The route's `accuracy`** (S03-9, trivial). `double.tryParse`
     accepts `NaN`, `Infinity` and negatives from a hand-made link,
     which would show as "Accurate to about NaN ft". Only the app builds
     the link.
188. **The developer's S03-9 choices** (QA's view). 1, the name and the
     activity follow the type until edited: agree. 2, the stored
     practice listed while its activity is chosen: agree. 3, a fix with
     no accuracy counts as none: agree (QA's test). 4, the titles: agree.
     5, trimming: agree (QA's emoji and blank-notes tests). Leaving
     geolocator's own location service declared in its manifest: agree
     until a phone shows otherwise; the plugin starts it only for
     streams, which the app never opens.

### Sprint 3 status after round 10b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-8 | Done | None. AC11 and AC16 need a phone (checklist items 30 to 36). The D03-140 fix touches its `_MapOverlays`. |
| S03-9 | Failed QA | D03-140 (major). AC8 needs a phone (items 42 to 49). |
| S03-6 | Done | None (D03-110 closed) |
| S03-5 | Done | None (observation 171 closed). AC10 needs a phone. |

## Round 11a: S03-10, S03-14 and S03-15

Round 11a, on 2026-12-01, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 6a35f81` ("Merge S03-14 and
S03-15 for Sprint 3"): `sprint-03` with S03-10 and the merge of S03-14
and S03-15. S03-15's AC14 (the real EXIF reader, `native_exif`, O21) is
being added by another developer and is not checked; nor are S03-11,
S03-12, S03-16 to S03-18 and the D03-140 fix, which are being built at
the same time. This round's defects start at D03-150, its observations
at 190 and its device checklist items at 50.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-10 Feature details, and log entries on the map | 11 | 9 | 1 (AC5: D03-151; D03-140 extended) | 1 (AC11) | Failed QA (D03-151, minor; D03-140, major, extended) |
| S03-14 Photo rules (domain) | 12 | 12 | 0 | 0 | Done |
| S03-15 Taking, picking and storing photos (all but AC14) | 17 | 14 | 1 (AC5: D03-150) | 2 (AC12, AC18) | In progress (AC14 not checked; D03-150, major) |

S03-14 passes every criterion, with 54 probes on top of the developer's
102 tests, so it is Done. S03-10 works as specified in every criterion a
test reaches: the sheet, its entries, Edit (observation 143 holds), the
delete dialog ("Its 1 log entry is kept."), Move by drag and by GPS, the
route, the picker, `EntryService`'s one transaction and D19's link rows.
It fails on one minor defect: **a rough fix's warning in "Move Feeder 4
here?" tells the user to long-press the map, which does nothing while
moving** (D03-151). Also, **offline, the banner covers the point being
moved** on the same phones and text sizes where it covers the crosshair,
recorded as part of D03-140, which is being fixed. S03-15 passes
everything QA could check except one major defect: **the engine's size
reader gives the upright size, not the stored one** (D03-150). With
today's `NoExifReader` (orientation always 1) the display copy happens
to come out right, but once AC14's reader gives Orientation 6, a
4032 × 3024 portrait photo's copy would be 2048 × 2730, not 1536 × 2048,
and the row would hold a landscape size. It should be fixed with AC14.
Observations 143 and 173 are closed.

### Results of analyze and test (round 11a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `flutter test` (UTC), with QA's tests and `1ce9a2b` | 4,092 passed, 34 skipped, 0 failed (the skips: round 10b's 9 for D03-140, earlier stories' and S03-15's zone twins and AC14 placeholder, and QA's 12 for D03-150, D03-151 and D03-140) |
| `TZ=America/Chicago flutter test`, with QA's tests | 4,101 passed, 25 skipped, 0 failed |
| The three stories' test files (the developers' 14 files, with QA's S03-14 probes) | 372 passed, 2 skipped (S03-15's AC14 placeholder and its Central-time test), 0 failed |
| `flutter test` (UTC) at `6a35f81`, started before QA's changes (QA's files were being added during it, so its counts aren't comparable) | 3,975 passed, 22 skipped, 12 failed: only round 10b's 12 Move cases (below), not counted |

**Round 10b's Move cases (not counted as failures).** At `6a35f81`, 12
tests in QA's `map_overlays_round10b_qa_test.dart` failed: its loop over
`map_overlays_layout_test.dart`'s `Mode.values` picked up S03-10's
`Mode.moving`, where "Add" steps aside for the bar by design. Not a
product defect. The coordinator fixed the test on `sprint-03`
(`1ce9a2b`: in Move mode it checks the bar's "Cancel" and "Use my
location" instead of "Add"); QA applied it here with `git cherry-pick
--no-commit 1ce9a2b` and ran it: all 12 Move cases pass (48 dp, whole,
above the navigation bar, reachable, off the credit, on both phones, at
1.0x, 1.3x and 2.0x, light and dark).

**Observation 173 is closed.** `backup_restore_qa_test.dart`'s "frozen
before each of the 9 steps" (9 restores on disk) and "a sweep and a
restore started at the same moment … 10 times" now have
`timeout: const Timeout(Duration(minutes: 2))`, as the kill tests have.

QA added 117 tests in 4 files: 105 pass and 12 are skipped for defects
(they fail with `--run-skipped`: 2 for D03-150, 1 for D03-151, and 6 of
9 for D03-140 on the phones and sizes where the banner reaches the
point; all 12 should pass once fixed). None depends on the host's zone.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/domain/photos/photo_rules_round11a_qa_test.dart` | 54 | S03-14: types from content, brands, truncated headers; EXIF rationals, references, ranges, offsets across the year end; the 2,048-px edges; limits and messages; the location fallbacks with several parts, holes and crossing edges; labels |
| `app/test/core/data/photo_intake_round11a_qa_test.dart` | 20 (2 skipped, D03-150) | S03-15: the engine's size of a turned JPEG (D03-150); types from content through the intake; D12's paths and the untouched original; NFR-8; gallery names (Q114); the sweep's 30 days across DST, a late restore, and `file_states` for every mix of files |
| `app/test/features/properties/photos_round11a_qa_test.dart` | 20 | S03-15: nothing at start-up through the real adapters; "Photos on this phone" and the "Add photos" sheet at 320 dp, 1.0x to 2.0x, both themes; every once-only message in one snackbar |
| `app/test/features/map/feature_sheet_round11a_qa_test.dart` | 23 (10 skipped: D03-151, D03-140) | S03-10: the delete count, Move (long-press, 100 ft, D16 through the screen, D03-151), the route's feature, `EntryService.add`'s rollback, D19's rows, observation 143, "Places on the map" at 2.0x, Move's bar offline (D03-140) |
| `app/test/features/map/map_overlays_round10b_qa_test.dart` (the coordinator's `1ce9a2b`, applied) | 12 Move cases pass | Round 10b's overlay checks with Move's bar (above) |
| `app/test/core/data/backup_restore_qa_test.dart` (changed) | 2 timeouts | Observation 173 |

### S03-10 Feature details, and log entries on the map

QA read the criteria, the notes, the handoff and its six choices, D16,
D19, Q110 and observation 143, then `feature_details.dart`,
`entry_service.dart`, `EntryFeatureRepository`,
`MapFeatureRepository.update` and `setGeometry`, `feature_sheet.dart`,
`move_point.dart`, `map_screen.dart` (the route, Move, the bar),
`map_location_picker.dart`, the entry form's Save and `_savedFeatureIds`,
the Entry screen's line and "Places on the map", and the developer's 85
tests.

**Probes** (QA's `feature_sheet_round11a_qa_test.dart` unless named):

- *The delete dialog.* A feeder with one live entry and one deleted
  entry: "It will be removed from the map. Its 1 log entry is kept."
  (the count is of live entries). After Delete the live entry keeps its
  link and its Entry screen reads "Location on map: Feeder 4 (deleted)".
- *Move.* A long-press while moving opens no form and moves nothing. A
  fix of exactly 30.48 m (100 ft) shows "Accurate to about 100 ft" and no
  warning; 30.49 m shows the warning. **But the warning is S03-9 AC2's
  text, "…Long-press the map to place the point exactly, or save it here
  anyway.", and a long-press does nothing while moving** (D03-151).
- *D16 through the screen.* A `windmill` point from another phone with a
  313-character name (over the form's limit) is dragged and moved: the
  geometry changes; the type, name, activity, `created_by` and
  `created_at` stay; `updated_at` moves; the only `changes` row is for
  `geometry`; no "couldn't be moved". So `setGeometry` checks only what
  it changes (S03-31 AC8).
- *The route.* `/map?propertyId=<home>&featureId=<another property's
  feature>`, a deleted feature's id, or a made-up id: no sheet, no
  error, the current property stays, and the location becomes
  `/map?propertyId=<home>`. After the sheet is closed, going to Home and
  back to the Map tab opens nothing; asking for the feature again opens
  it.
- *`EntryService`.* `add` with another property's feature, or a missing
  one, throws an `ArgumentError` and leaves no entry, no link and no
  `log_entries` change (one transaction). Linking Feeder 1, then
  changing to Feeder 2, then back: two link rows, Feeder 1's id is
  `linkId(entry, feeder 1)` (D19's UUID v5) and the same row is restored;
  the entry's `updated_at` never moves and it has no `changes` row for a
  field. An update with the same links (a repeated id included) reports
  `changed: false` and writes nothing.
- *Observation 143, at the repository.* A stored `feeder` on a polygon
  reads as "Other area"; renamed through `update` with that type, it
  stays `feeder`; choosing Food plot writes `foodPlot`. A `windmill` with
  a `GeometryCollection`, renamed, keeps both. The developer's sheet
  tests cover the same through Edit. **Observation 143 is closed.**
- *"Places on the map"* at 2.0x on a 320 dp phone, light and dark, with
  five 51-character names (one deleted): the sheet scrolls to the last,
  passes both guidelines, and tapping the last opens the map with its
  sheet.
- *Move's bar.* Round 10b's overlay checks, with the coordinator's
  `1ce9a2b` (above), pass in all 12 Move cases. **Offline, the banner covers the moved point**
  (D03-140, below).
- *Read, no defect:* the move's save catches `Exception` only, so an
  `ArgumentError` or `StateError` from `setGeometry` would escape
  (unreachable on one phone today), and the entry form's Save has the
  same gap for a foreign `mapFeatureId` saved before the property's
  features load (observation 195).

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | The sheet: name, "<type> · <activity>" (grey "No activity"), practice or "No practice", notes, acreage / "Can't be measured" with advice / length / coordinates, the four buttons; an unreadable shape opened from an entry: no camera move, "Shape can't be shown in this version", no Move | `feature_sheet_test.dart` AC1, `feature_details_test.dart` AC1 | PASS |
| 2 | "Log entries": live linked entries, latest first, as Entries rows that open the Entry screen; "No log entries yet." | `feature_sheet_test.dart` AC2, `entry_service_test.dart` AC2; QA's deleted entry left out of the count | PASS |
| 3 | A practice v2 dropped: its latest description and "Not in the current plan" | `feature_sheet_test.dart` AC3, `feature_details_test.dart` AC3 | PASS |
| 4 | Edit: the form with saved values, same-kind types, Save updates; AC3's feature keeps K with the advice; None clears it | `feature_sheet_test.dart` AC4; QA's observation 143 probes | PASS |
| 5 | Move: drag, "Move Feeder 4 here?", Cancel / Move; "Use my location" with the accuracy line | `feature_sheet_test.dart` AC5, `entry_service_test.dart` AC5; QA's long-press, 100 ft, D16 drag. **But the rough-fix warning asks for a long-press that does nothing while moving** (QA's skipped test), **and offline the banner covers the point** (9 skipped, 6 fail when run) | FAIL (D03-151; D03-140) |
| 6 | "Delete Feeder 4?", "It will be removed from the map.", "Its 3 log entries are kept.", Cancel / Delete, a soft delete | `feature_sheet_test.dart` AC6; QA's one entry ("Its 1 log entry is kept.") | PASS |
| 7 | "Log work here": the practice's form dated today with the feature, or "Pick a practice" leading to a form with it | `feature_sheet_test.dart` AC7, `feature_details_test.dart` AC7 | PASS |
| 8 | "Location on map" and "Choose locations on the map": groups, order, checkboxes, deleted last, Clear all, Done; Save writes the entry and `setFeatures` in one transaction; links in `changes`; a links-only edit keeps `updated_at` and says "Entry updated" | `map_location_test.dart` AC8, `entry_service_test.dart` AC8, `feature_details_test.dart` AC8; QA's `add` rollback, D19 rows, unchanged save | PASS |
| 9 | The Entry screen's "Location on map": one opens the map centred with its sheet; deleted doesn't; several open "Places on the map" | `feature_sheet_test.dart` AC9, `map_location_test.dart` AC9; QA's route probes and "Places on the map" at 2.0x | PASS |
| 10 | The sheet and the picker pass both guidelines in both themes | `feature_sheet_test.dart` AC10, `map_location_test.dart` AC10; QA's "Places on the map" in both themes | PASS |
| 11 | Airplane mode: a feeder, "Filled feeder" through "Log work here", restart: the sheet lists it and the Entry screen names it | Checklist items 50 to 54 below | Needs device |

### D03-151: "Move" tells the user to long-press, which does nothing

- **Story:** S03-10 (AC5; the developer's choice 1, the 100 ft warning).
  **Severity:** minor. The point can still be moved by drag or saved
  rough, but the advice sends the user to a gesture that is ignored.
- **Steps:** a feeder, its sheet, "Move", "Use my location" with a fix
  of 48.77 m. QA's `QA S03-10 AC5 (D03-151): a rough fix's warning in
  "Move Feeder 4 here?" doesn't ask for a long-press, which does nothing
  while moving` (skipped).
- **Expected:** the warning names what works while moving, for example
  "Your position is only accurate to about 160 ft. Drag the point to
  place it exactly, or move it here anyway."
- **Actual:** "Your position is only accurate to about 160 ft. Long-press
  the map to place the point exactly, or save it here anyway." While
  moving, `_onLongPress` returns at once (QA's long-press test), and the
  dialog's button is "Move", not "Save".
- **Fix idea:** a Move-specific warning next to `moveFeatureTitle` in
  `feature_details.dart` (the analyst may want to word it), shown by
  `MovePointDialog`. QA's test then passes.

### D03-140, extended to Move's bar

"Move" puts its bar where the crosshair's bar goes, so the map is as
short. A point opened from an entry is centred at zoom 17, and a lone
feeder is fitted to the centre, so the point sits where the crosshair
does. Offline, measured with the real surface (the marker's rect,
`ValueKey('point-<id>')`, against the banner's visible rect):

| Phone | 1.0x | 1.3x | 2.0x |
| --- | --- | --- | --- |
| 320 × 568 | covered (banner to y 216; point from y 178) | covered (banner to y 256; point from y 171) | covered (banner to x 144, y 150; point from x 136, y 118) |
| 360 × 740 | clear | covered (banner to y 278; point from y 257) | covered (banner to y 344; point from y 204) |
| 412 × 915 | clear | clear | covered (banner to y 416; point from y 291.5) |

A drag that starts on the covered point goes to the banner's scroll
view. Unlike the crosshair, the point moves with the map, so panning
from elsewhere uncovers it, but the user can't see it to know where to
pan. QA's 9 tests `QA S03-10 AC5 (D03-140): offline, at <scale>x on a
<phone> dp phone, the banner leaves the point being moved uncovered`
(skipped; 6 fail when run) should pass with the D03-140 fix, which
should keep the map's centre clear while either bar shows.

### S03-14 Photo rules: types, EXIF values, display size, limits and labels (domain)

QA read the criteria, the notes, the handoff and its five assumptions,
Q115, then the eight files in `core/domain/photos/` and
`partSquareMetres`, and the developer's 102 tests.

**Probes** (QA's `photo_rules_round11a_qa_test.dart`):

- *Types from content.* A JFIF JPEG named `IMG_0001.png` is JPEG (`jpg`)
  and screens as a JPEG; a PNG named `.heic` is PNG; a GIF named `.jpg`
  is refused with "IMG_0001.jpg wasn't added. Choose JPEG, PNG or HEIC
  photos." HEIC as iPhones, Samsung and Pixel write it (`heic` with
  `mif1`, `miaf`, `MiHE`…), `mif1` with a `heic` compatible brand, a
  `msf1`/`hevc` burst and a bare `hevx` are HEIC. `mif1` with `miaf` is
  HEIF (`image/heif`, `heif`). AVIF as Android and libavif write it
  (`avif` with `mif1`, `miaf`, `MA1B`), `mif1` with `avif`, and `avis`
  give null; `avif` beside `heic` is HEIC. Brands are case-sensitive.
  `mp42`, `isom`, `qt  `, `3gp4` and `crx ` give null.
- *Truncated headers.* 11 bytes of a JPEG give null and 12 give JPEG; a
  bare PNG signature (8 bytes) gives null; a `ftyp` box cut after its
  major brand is read from it; cut inside a compatible brand, the part
  brand is never matched (HEIF at 20 and 22 bytes, HEIC at 24); a box
  claiming 4,096 bytes reads what is there; a box size under 16 reads
  the major brand only; all zeros give null. A `heic` brand past byte
  32 isn't seen, so that file is HEIF (AC1's 32 bytes; both are
  accepted). A megabyte of input reads the same as 16 bytes.
- *EXIF values.* GPS with odd denominators (degrees as 30000000/1000000,
  minutes as 2700/60), all in seconds, or decimal degrees in the first
  part all read 30.751024. A missing, blank, NUL, "North" or wrong-axis
  reference gives no location; "n\0" and " w " read. 90° and 180° read,
  1/100″ more doesn't; a negative numerator or denominator, or both,
  never reads. (0, 0) is none, but 0° latitude with a real longitude,
  and the reverse, are kept. A bad location leaves the date and
  orientation read (AC8).
- *Dates.* An offset-less 2026:12:31 23:59:59 stays a wall-clock value;
  Feb 29 reads in 2028 only. "+05:00" on Jan 1 01:00 gives Dec 31 20:00Z
  of the year before, and "−06:00" on Dec 31 22:30 gives Jan 1 04:30Z.
  "+05:30" and "−09:30" read; "+14:00" and "−12:00" are instants; "05:00",
  "−5", "-5:00", "+15:00", "+05:60", "+0500", "Z", a blank, a Unicode
  minus and "-05:00:00" leave the wall-clock time. OffsetTimeOriginal is
  never applied to DateTimeDigitized. Twelve near-EXIF dates (no
  seconds, one-digit month, a `T`, fractions, :60, 24:00, month 13 or 0,
  Apr 31, year 0, full-width digits) give none.
- *The 2,048-px copy.* 2049 × 1 → 2048 × 1; 2049 × 2049 → 2048 × 2048;
  2049 × 2048 at 6 → 2047 × 2048; 4096 × 3 → 2048 × 2 and 4096 × 1 →
  2048 × 1 (halves round up); 100,000 × 100,000 at 8 → 2048 × 2048;
  mirrored orientations 2 and 4 keep the sides, 5 and 7 swap them; 48 MP
  and 200 MP sensors; 0 and negative sizes throw.
- *Limits and messages.* 19 on the entry and one pick: accepted; 20 and
  one: "…so 1 wasn't added."; 23 already (from another phone): none
  accepted, never a negative room. A 0-byte file is "not a photo"; 50 MB
  exactly is accepted. A 125-character name with an emoji is used as
  given. Deleted photos neither count nor block a re-add. Two GIFs and
  a limit: both sentences (Q115 (2)). A repeat, a 50 MB+1 and a third
  over the limit: the first two that pass are taken, in order, with the
  mixed sentence then the limit's.
- *Locations.* The largest part wins in either order; a part that is
  mostly hole loses to a smaller solid one (holes are taken off first);
  a centroid inside a hole falls back to the part's first point; a
  U-shaped largest part gives its own first point (Q115 (3)). Three
  crossing parts (a bow-tie, a lopsided one, a five-point one) have a
  finite size of 0 or more and a location, without throwing. A
  symmetric bow-tie's size is about 0, so a small valid part beside it is
  chosen (observation 194). The full order (own fix "From the phone's
  GPS, accurate to about 26 ft", then "From Feeder 4, since the photo
  has no location", then on site, then "No location" for every other
  status) holds; a device fix with no accuracy reads "From the phone's
  GPS"; a long feature name is used as given.
- *Labels.* 0, 1, 2 and 1,000 photos; midnight and noon; 200 emoji or
  200 "e + combining accent" are accepted and 201 aren't; spaces around a
  caption don't count; a blank caption is none.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | Types from the first 32 bytes: JPEG, PNG, HEIC, HEIF; TIFF, GIF, WebP, BMP, PDF, `mp42`, <12 bytes and none give null; the name never counts | `photo_type_test.dart`; QA's renamed files, brands, AVIF, truncated headers | PASS |
| 2 | The fixture: 2026-03-14 20:42:07Z, (30.751024, −98.675413), orientation 6 | `photo_metadata_test.dart` AC2 | PASS |
| 3 | Dates and offsets, DateTimeDigitized, never IFD0 DateTime, bad dates give none | `photo_metadata_test.dart` AC3; QA's year-end offsets, ranges, malformed offsets, 12 near-EXIF dates | PASS |
| 4 | GPS: any denominators, S and W, references ignoring case, missing or bad values, (0, 0) | `photo_metadata_test.dart` AC4; QA's rationals, references, range edges, signs | PASS |
| 5 | Orientation 1 to 8, else 1 | `photo_metadata_test.dart` AC5 | PASS |
| 6 | EXIF size 1 to 100,000 | `photo_metadata_test.dart` AC6; QA's edges | PASS |
| 7 | Empty values: no date, location or size, orientation 1 | `photo_metadata_test.dart` AC7 | PASS |
| 8 | Never throws; trimmed of spaces and NULs | `photo_metadata_test.dart` AC8; QA's bad location with a good date | PASS |
| 9 | `screenPhotos`: order, the six messages, 50 MB, 18 + 3, the limit last, deleted photos don't count | `photo_screening_test.dart`; QA's limits and messages | PASS |
| 10 | `displayCopySize`: the table, never enlarged, ≥ 1, `ArgumentError`, named constants | `display_copy_test.dart`; QA's 16 edge cases | PASS |
| 11 | `photoLocation`: own position, feature (point, halfway, centroid or first point, largest part), on site, none; the examples within 1 m; several features pass none | `photo_location_test.dart`; QA's parts, holes, crossing edges, order | PASS |
| 12 | Labels and the caption rule | `photo_labels_test.dart`; QA's counts, times, characters | PASS |

### S03-15 Taking, picking and storing photos (all but AC14)

QA read the criteria, the notes, the handoff, Q112 to Q114 and O21, then
the five adapters in `core/platform/`, `photo_intake.dart`,
`photo_repository.dart`, `photo_providers.dart`, `file_sweep.dart`,
`stored_files.dart`'s additions, `gallery_name.dart`,
`photo_messages.dart`, `add_photos_sheet.dart`,
`photo_storage_section.dart`, the manifest, `pubspec.yaml` and
`pubspec.lock`; the installed sources of gal 3.0.1 (Dart and
`GalPlugin.java`), image_picker 1.2.4 and image_picker_android
0.8.13+25, flutter_image_compress_common 1.1.1, and the Flutter engine's
`lib/ui/painting/image_generator.cc`; and the developer's 146 tests.

**Checks against the decisions:**

- *D10.* Each package is imported only by its adapter in
  `core/platform/` (`photo_source.dart`, `display_copy_maker.dart`,
  `gallery_saver.dart`; `exif_reader.dart` and `image_size_reader.dart`
  use no package), each behind an interface with a provider, and the
  fakes are in `test/support/photo_fakes.dart`. The shared sheet is in
  `core/widgets/`, so features don't import one another
  (`layers_test.dart` passes).
- *D2 and D5.* `PhotoRepository.addAll`, `setCaption`,
  `setIncludeInReport`, `softDelete` and the `softDeleteFor…` methods
  write `photos` only through `writer` (`RowWriter`); `file_states` is a
  local table (the registry's `TableScope.local`) written directly in
  the same transaction. The write-path scan passes.
- *D12.* Paths come from `FileKey` (checked UUIDs and an extension from
  the sniffed type), never from a row; the intake saves through
  `FileStore.save`. QA's test: after a camera JPEG and a gallery PNG,
  the store holds exactly `photos/<propertyId>/<id>.<ext>` and
  `photos/<propertyId>/display/<id>.jpg` for each; each original is the
  picked bytes with the picked SHA-256, next to its copy; the copy was
  made from the original; every picker file is deleted.
- *NFR-8.* A gallery pick of 5 without EXIF GPS asks for no position and
  gets no location or date; a camera photo with EXIF GPS asks none; one
  without asks once with 30 s; a camera photo skipped as a repeat asks
  nothing and saves no gallery copy; a fix out of range gives no
  location and no error.
- *The gallery copy and Q114.* Three camera photos in one second are
  `WPT_<local>.jpg`, `_2`, `_3`; the next second starts again; a HEIF in
  the first second is `WPT_<local>.heif` (its own extension). A name
  follows the EXIF time when there is one, in local time. The app keeps
  one `PhotoIntake` (`photoIntakeProvider` is not auto-disposed), so
  names used stay used while it runs. gal's source confirms Q114: on
  Android 7 to 10 it adds `1`, `2` … with no separator when the file
  exists; from 11 MediaStore names it. The JPEG named `.png` is stored
  and copied to the gallery as `.jpg`.
- *The sweep (AC10).* With the March DST change inside the 30 days,
  exactly 30 days is kept and 1 ms more is swept, both files, with the
  row kept and `file_states` then saying no original, no display copy
  and no upload. An entry restored after 31 days brings its photo back
  with no files, and "Photos on this phone" counts it with 0 bytes and
  none queued. A restored database's `file_states` claiming everything is
  put right for each of: both files, no display copy, no original,
  neither, and a display copy of another size (777 bytes); a second
  sweep writes nothing. A HEIF original named by its row is kept.
- *Start-up (AC4).* QA's widget test starts the app with the **real**
  adapters (no photo provider overridden), mock handlers on the `gal`,
  `flutter_image_compress`, image_picker and geolocator channels, and a
  recording image_picker platform; Home and Property details with 34
  photos send nothing to any of them.
- *The manifest (AC1, Q113).* `WRITE_EXTERNAL_STORAGE` with
  `android:maxSdkVersion="29"` and `requestLegacyExternalStorage="true"`,
  as gal 3.0.1's README asks; `GalPlugin.hasPermission` returns true
  only above API 29 (or on 29 without an album), so Android 10 gets the
  prompt too (Q113). `READ_EXTERNAL_STORAGE` and `READ_MEDIA_*` are still
  removed; no `CAMERA`, no `ACCESS_MEDIA_LOCATION`. The plugins merge in
  no permission: gal's and native_exif 0.8.0's manifests are empty,
  flutter_image_compress's has only `tools:overrideLibrary`,
  image_picker_android's adds its `FileProvider` and the photo-picker
  backport service; their AndroidX dependencies (core, activity,
  exifinterface, heifwriter) and commons-io declare none. (Android
  grants `READ_EXTERNAL_STORAGE` with `WRITE` on 7 to 10 as a split
  permission: observation 197.) The APK build is the main session's.
- *AC13.* No photo file uses `http`, sockets, `Uri.http(s)`,
  `url_launcher`, `googleapis` or `google_sign_in` (QA's grep of
  `core/domain/photos/`, the five adapters, the intake, the repository,
  the providers, the sweep, the sheet and the section, and the
  developer's scan). No secrets.
- *Large text, themes and targets.* "Photos on this phone" at 320 dp
  with 1.0x, 1.3x and 2.0x text, light and dark, with a long property
  name: every line within 320 dp, nothing overflows, both guidelines
  pass (the about text is taller than the screen from 1.3x and scrolls).
  The "Add photos" sheet at 320 dp, three sizes, both themes, with room
  and full: every text whole, rows at least 48 dp and full width, both
  guidelines pass; tapping a disabled row asks nothing. Every once-only
  message together at 2.0x on 320 dp fits one snackbar.
- **The size of a turned photo (D03-150).** A 40 × 30 JPEG with
  Orientation 6: `EngineImageSizeReader` gives 30 × 40, the upright
  size, though its contract says "the stored pixel size … (before
  orientation)". See D03-150.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | The packages (exif replaced by O21), pinned; maintenance recorded; no other package or channel; the manifest | `android_photos_setup_test.dart`; QA's read of pubspec, lock, manifest and the plugins' manifests and Gradle files. CI's APK build: the main session | PASS |
| 2 | `PhotoSource`: camera, gallery with a limit, errors as results | `photo_source_test.dart` | PASS |
| 3 | The "Add photos" sheet: two rows, disabled with the caller's text when full | `add_photos_sheet_test.dart` AC3; QA's 12 sizes, themes and fills at 320 dp | PASS |
| 4 | The four messages, nothing for cancelled, nothing asked before a tap or at start-up | `add_photos_sheet_test.dart` AC4, `android_photos_setup_test.dart` AC4; QA's start-up through the real adapters. On the phone: item 58 | PASS |
| 5 | `PhotoIntake.prepare`: the original through `FileStore`, EXIF mapped, wall-clock to UTC, the size, the display copy request, the gallery copy, `PreparedPhoto` with no path, temp files deleted, skipped photos' message | `photo_intake_test.dart` AC5; QA's D12, types, paths. **But the stored size and the copy's requested size are wrong for orientations 5 to 8** (QA's 2 skipped tests fail when run) | FAIL (D03-150) |
| 6 | No display copy when it can't be made; a failed copy drops the photo with "couldn't be added." | `photo_intake_test.dart` AC6; QA's vanished file | PASS |
| 7 | Camera GPS once, 30 s, location-off message once, timeout silent, clock time; gallery never | `photo_intake_test.dart` AC7, `add_photos_sheet_test.dart` AC7; QA's NFR-8 probes | PASS |
| 8 | `PhotoRepository`: rows after the last, stamps, origin, `include_in_report`, `file_states` in the same transaction; refusals; deleted targets; watches; caption; soft deletes | `photo_repository_test.dart` AC8; QA's read of D2 | PASS |
| 9 | `watchPhotoStorage`: count, bytes, queued, not in gallery | `photo_repository_test.dart` AC9; QA's late restore | PASS |
| 10 | The sweep: unnamed files, 30 days, `file_states` in line, after the first frame | `photo_sweep_test.dart`, `start_up_test.dart` (the sweep runs after the first frame, through `fileSweepProvider`, whose `FileSweep` reads photos from the same database); QA's DST, late restore, mixed states, HEIF | PASS |
| 11 | "Photos on this phone": the line, the text, the gallery line, hidden with none | `photo_storage_section_test.dart`; QA's 320 dp at three sizes and both themes | PASS |
| 12 | On a phone: camera GPS, gallery EXIF and GPS, SHA-256, HEIC, display copy sizes, timings | Checklist items 55, 57 and 59 | Needs device |
| 13 | No network API or Google service in the photo code | `android_photos_setup_test.dart` AC13; QA's grep | PASS |
| 14 | The real EXIF reader | Not checked: `native_exif` (O21) is being added | Not checked |
| 15 | A camera photo's copy, byte for byte, in "Wildlife Plan Tracker", named by its time with `_2`, `_3`; `saved`; never for a gallery photo | `photo_intake_test.dart` AC15, `gallery_saver_test.dart` AC15; QA's name series | PASS |
| 16 | Refused or failed: attached, `failed`, the message once | `photo_intake_test.dart` AC16, `gallery_saver_test.dart` AC16, `add_photos_sheet_test.dart` AC16; QA's combined snackbar. The prompt itself: item 56 | PASS |
| 17 | The gallery copy is never touched; the delete texts | `gallery_saver_test.dart` AC17 | PASS |
| 18 | On phones: the album, SHA-256, prompts by Android version, refusal, delete and uninstall leave the copy | Checklist items 56 and 60 | Needs device |

### D03-150: the engine's size reader gives the upright size

- **Story:** S03-15 (AC5; `core/platform/image_size_reader.dart` and its
  use in `photo_intake.dart`). **Severity:** major. Latent today, since
  `NoExifReader` gives every photo orientation 1; it shows as soon as
  AC14's reader gives Orientation 5 to 8, which many phones write for
  portrait photos. Best fixed with AC14.
- **Steps:** QA's `photo_intake_round11a_qa_test.dart`, `QA S03-15 AC5
  (D03-150): …` (2 skipped; both fail with `--run-skipped`). A 40 × 30
  JPEG (as stored) with EXIF Orientation 6, made with Pillow and kept in
  the test as base64.
- **Expected:** `ImageSizeReader.read` gives "the stored pixel size …
  (before orientation)", 40 × 30, as S03-14 AC6's EXIF fallback does; the
  row stores 40 × 30 with orientation 6; `displayCopySize(40, 30, 6)`
  asks for the upright 30 × 40.
- **Actual:** the engine's `ImageDescriptor` applies the EXIF orientation
  (`image_generator.cc`, `getInfoIncludingExif` swaps width and height
  when `SkEncodedOriginSwapsWidthHeight`), so the reader gives 30 × 40;
  the intake then swaps again for orientation 6 and asks for 40 × 30.
  For a 4032 × 3024 photo with Orientation 6: the reader gives
  3024 × 4032, the request is 2048 × 1536, flutter_image_compress swaps
  its minimums for the 90° turn (1536 × 2048) against the stored
  4032 × 3024, scales by the smaller ratio (3024 / 2048) to 2730 × 2048
  and turns it: **a 2048 × 2730 copy, long edge 2,730 px, not 2,048**
  (PHO-3). The row would hold 3024 × 4032 with orientation 6, which reads
  as a landscape photo. Today, with orientation 1, the request happens to
  be upright (QA's third test), but the row's orientation is 1 whatever
  the file says.
- **Fix idea:** treat the engine's size as upright: store the stored
  size by swapping it back when `orientationSwapsSides(orientation)`, so
  `(width, height, orientation)` agree with EXIF's, and keep
  `displayCopySize` as it is; or have the reader say which it gives.
  Check HEIC on Android too (`AndroidImageGenerator` uses `ImageDecoder`,
  which also applies the orientation). QA's two tests then pass, and
  checklist item 55's portrait copy confirms it on a phone.

### Owner's device checklist, added for S03-10 and S03-15

From the developers' checklists (S03-10 AC11; S03-15 AC12 and AC18) and
what only a phone shows. Rounds 10a and 10b used 40 to 49.

50. **S03-10 AC11:** airplane mode; add a feeder; "Log work here",
    "Filled feeder", Save; force-stop and reopen: the entry is in the
    feeder's sheet and the Entry screen says "Location on map: Feeder 1".
51. **Tapping features on real imagery:** a feeder, a line and an area
    each open the right sheet and are drawn selected; a small plot
    inside a pasture takes the tap.
52. **Move:** drag the marker with a finger and with a glove; the dialog
    on release. "Use my location" outdoors: the accuracy line, and the
    warning with a rough fix (its wording once D03-151 is fixed).
53. **From an entry,** "Location on map": the Map tab centred on the
    feature with its sheet; Back from there. With several features,
    "Places on the map".
54. **Offline, once D03-140 is fixed:** "Move" with the banner showing:
    the point stays visible and can be dragged.
55. **S03-15 AC12, photos:** in airplane mode, "Take photo" with the
    camera app's location tagging off: the photo gets the phone's GPS
    position. A gallery photo: once AC14 is in, its EXIF date; record
    whether its GPS survived the picker (Q66). A gallery photo's stored
    original (`adb shell run-as`) has the DCIM file's SHA-256. A HEIC
    from the gallery is kept as HEIC with an upright JPEG copy on
    Android 9+ (and record 7 or 8 if available, Q62). A landscape
    photo's copy has a 2,048-px long edge; a portrait photo's
    (Orientation 6) is upright, 1536 × 2048 (once D03-150 is fixed; the
    short edge within 1 px); a photo under 2,048 px isn't enlarged.
    Record the phone, Android version, each original's and copy's size,
    and the time from picking to the thumbnail, also for 48 MP if the
    phone takes them.
56. **S03-15 AC18, the gallery copy:** a camera photo appears in the
    gallery's "Wildlife Plan Tracker" album with the stored original's
    SHA-256. Android 11 or later: no prompt. Android 7 to 10: the storage
    prompt at the first camera photo (Q113); refusing still attaches the
    photo with AC16's message, once. Deleting the photo in the app leaves
    the gallery copy; so does uninstalling the app.
57. **Q114, names:** two camera photos in the same second
    (`WPT_…_2.jpg`); a name already in the gallery from before (record
    what gal or MediaStore names it).
58. **No prompt early (AC4):** opening the app, Property details and the
    Map tab asks for nothing; the camera's or picker's own prompt comes
    only after "Take photo" or "Choose from gallery".
59. **The camera and Android closing the app:** record whether a photo
    is lost when Android closes the app while the camera is open.
60. **Android 7 to 10's permission screen:** after allowing storage
    access, record what Android Settings lists for the app (Files and
    media or Storage; observation 197).

### Observations (round 11a; not defects)

190. **Q115's three cases** (S03-14, for the analyst; QA agrees with
     each). (1) AVIF gives null: Android's cameras write JPEG or HEIC,
     and an AVIF from elsewhere gets the clear "Choose JPEG, PNG or HEIC
     photos." QA checked AVIF as Android and libavif write it, and that
     a HEIC brand still wins. (2) Both sentences in one message reads
     well and fits one snackbar. (3) The largest part's own first point
     is the right fallback: it is on the part whose centroid was tried;
     QA's U-shaped second part gives its own first point.
191. **S03-14's assumptions 4 and 5** (for the developer; trivial).
     5 (minutes and seconds of 60 or more read as written): agree. 4
     says an offset beyond ±14:00 is ignored, but the code checks the
     hours only, so "+14:01" to "+14:59" (and "−12:01" to "−14:59") are
     read as instants. No real offset is there; either word the
     assumption as "hours over 14" or check the whole offset.
192. **Two sniffing corner cases** (S03-14; trivial). `_ascii` masks
     each byte with `0x7F`, so bytes `E6 F4 F9 F0` at offset 4 read as
     `ftyp` (and high-bit brands could read as `heic`); a byte over
     `0x7F` can't be in a brand, so it could give null instead. A
     `ftyp` box of size 0 ("to the end of the file") or 1 (a 64-bit
     size) is read as a box under 16 bytes; no phone writes those.
193. **A repeat of a photo dropped by the limit** (S03-14 AC9; low). With
     room for one and a pick of A, B and a copy of B, B is skipped by
     the limit and its copy is reported as "already on this entry, so
     it wasn't added again", though B wasn't added. Counting only
     accepted photos as repeats would fix it; the picker rarely returns
     two files with the same content.
194. **A crossing part's size** (S03-14 AC11, `partSquareMetres`; low).
     On a part whose edges cross, the shoelace sum nets its lobes, so a
     symmetric bow-tie counts as about 0 m² and a much smaller valid
     part is chosen over it. It never throws (QA's tests). Such parts
     only arrive from imports or other phones and are shown with a note
     (O12); summing the lobes' absolute areas would rank them by what
     the user sees.
195. **`on Exception` around writes that throw `Error`s** (S03-10;
     trivial). The move's save (`map_screen.dart`) and the entry form's
     Save catch `Exception`, but `setGeometry` and `setFeatures` refuse
     with `ArgumentError` or `StateError`. Neither is reachable on one
     phone today: the form drops foreign ids once the property's
     features have loaded (`_savedFeatureIds` keeps every id while they
     load, a moment after the form opens). Catching `Object` there
     would show "couldn't be saved" instead of nothing.
196. **The sweep and a photo type this version doesn't know** (S03-15
     AC10, for the architect; low, D16 and O15). `PhotoFiles.originalKey`
     is null for an unknown MIME type, so its original isn't named, and
     the sweep deletes it after a day as an unnamed file (and sets
     `has_original` false). A newer version's photo type (AVIF, say)
     arriving by sync or a restore would lose its file on an older
     phone. Today a restore from a newer version is refused and there
     is no sync; naming every file `photos/<propertyId>/<rowId>.*` of a
     row would close it before v1.0.
197. **Storage access on Android 7 to 10 includes reading** (S03-15,
     Q113, for the analyst). Android grants `READ_EXTERNAL_STORAGE`
     with `WRITE_EXTERNAL_STORAGE` (a split permission), though the
     manifest removes it (S01-8), so once the user allows the gallery
     copy on those versions the app may read shared storage. The app
     reads nothing there; it matters for what the permission screen
     says (item 60).
198. **Q112 to Q114** (QA's view). Q112 is answered by O21. Q113: agree
     with the build; gal's `hasPermission` confirms Android 10 needs the
     prompt for an album, so AC16's and AC18's "Android 10 or later"
     should read "Android 11 or later" and "7 to 9" should read "7 to
     10". Q114: agree; gal's source confirms its own suffix on 7 to 10.
199. **The developer's S03-10 choices** (QA's view). 1, Move's bar and
     the dialog: agree, except the warning's text (D03-151). 2, "the
     current plan" as the form's list: agree. 3, the sheet stays open
     under Edit and "Log work here": agree. 4, the route reset: agree
     (QA's tests). 5, the picker keeps a deleted link until Done and
     drops foreign ids: agree. 6, unknown values kept (observation 143):
     agree; **observation 143 closed**.
200. **Observation 173 closed** (QA's own tests). Both slow
     `backup_restore_qa_test.dart` tests have a 2-minute timeout.

### Sprint 3 status after round 11a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-10 | Failed QA | D03-151 (minor); D03-140 (major, S03-9's, extended to Move's bar). AC11 needs a phone (items 50 to 54). |
| S03-14 | Done | None |
| S03-15 | In progress | D03-150 (major). AC14 not checked (O21, being added). AC12 and AC18 need a phone (items 55 to 60). |

## Round 12a: S03-9 and S03-10 re-checks, S03-11 and S03-12

Round 12a, on 2026-12-02, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard d4bdf2c` ("Merge S03-15's
follow-ups, S03-16, S03-17 and S03-18 for Sprint 3"): `sprint-03` with
the batch `b4943ad` (S03-11, S03-12 and the D03-140 and D03-151 fixes).
The photo stories (S03-15 to S03-18) are another QA agent's and S03-13 is
being built; neither is checked here. This round's defects start at
D03-160, its observations at 210 and its device checklist items at 61.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-9 Points (re-check: D03-140) | 8 | 7 | 0 | 1 (AC8) | Done |
| S03-10 Feature details, and log entries on the map (re-check: D03-140, D03-151) | 11 | 10 | 0 | 1 (AC11) | Done |
| S03-11 Lines and areas: draw by tapping, rectangle and circle tools, and edit shapes | 9 | 8 | 0 | 1 (AC9) | Done |
| S03-12 Property boundary and its acreage | 9 | 8 | 0 | 1 (AC9) | Done |

**D03-140 is fixed**, for the crosshair and for "Move": offline, on
320 × 568, 360 × 740 and 412 × 915 dp phones at 1.0x, 1.3x and 2.0x text,
light and dark, nothing covers the map's centre while any tool's bar shows,
a drag at the crosshair pans the map, and a drag on the point being moved
moves it (72 real-surface cases, below). **D03-151 is fixed** ("Drag the
point to place it exactly, or move it here anyway."). S03-11 and S03-12
pass every criterion a test can reach, with 115 QA probes on top of the
developer's tests. The flutter_map 8.3.2 workaround is real and needed:
QA removed it in a scratch copy of `app/` and the developer's regression
test and QA's own fail (taps go deaf), and removing only the camera
restore fails them too (the map jumps to Texas). One new defect, **D03-160
(minor): a double tap on an area, a line, a point or the boundary's
outline opens its sheet instead of zooming.** It comes from the surface's
feature-tap detectors (S03-8 and S03-10; S03-12's outline band adds one
more), not from a criterion of this round's stories, so it doesn't hold
them back.

### Results of analyze and test (round 12a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `flutter test` (UTC), with QA's tests | 4,579 passed, 13 skipped, 0 failed (the skips: earlier stories' Central-time twins and placeholders, and QA's 1 for D03-160) |
| `TZ=America/Chicago flutter test`, with QA's tests | 4,588 passed, 4 skipped, 0 failed |

An earlier UTC run, with a first version of QA's layout file, gave 4,577
passed, 13 skipped and 2 failed: both were QA's own check that the bar's
prompt viewport is at least 48 dp, wrong when a one-line prompt fits (24
dp at 1.0x on the 412 dp phone). QA now asks for 48 dp only when the
prompt doesn't fit; the two runs above are with that change.

QA added 115 tests in 5 files: 114 run and pass, and 1 is skipped for
D03-160 (it fails with `--run-skipped`). None depends on the host's zone.
QA changed no other file under `app/`.

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/map/map_tools_round12a_qa_test.dart` | 73 | D03-140 with the real surface, offline: 4 tools (placing, "Move", drawing while "Add my position" waits, editing) × 3 phones × 3 text sizes × 2 themes; the workaround end to end |
| `app/test/core/domain/map/drawing_round12a_qa_test.dart` | 14 | S03-11: the one-vertex check against the full check (3,000 random moves), observation 141's 1 cm, 2,000 points, D15's form, D18 against the ellipsoid's own formulas, the tools at 180° and the poles |
| `app/test/features/map/draw_shapes_round12a_qa_test.dart` | 7 | S03-11 through the Map tab: 2,000 tapped points saved, the circle past 180° and a pole, D16's unknown types and unreadable shapes, a crossing caught only on Save, Back over the "Discard?" dialog, a rectangle edited |
| `app/test/features/map/boundary_round12a_qa_test.dart` | 18 | S03-12: O11, Q117, under 0.05 acre, O18 and NFR-15, `setTotalAcres` through `update` (S03-31 AC8), the map point, 5 unreadable boundaries, a crossing boundary fixed, large text in both themes |
| `app/test/core/map/flutter_map_surface_round12a_qa_test.dart` | 3 (1 skipped: D03-160) | Double-tap zoom after the workaround's two remounts; a double tap on imagery and on a feature (D03-160) |

**How the workaround was checked.** In a copy of `app/` in the
scratchpad (never in the worktree), QA (1) removed the `_remount()` call
in `FlutterMapSurface.didUpdateWidget`: the developer's "taps still reach
the map after double-tap zoom is switched…" failed ("drawing hears taps":
1 tap of 2), and so did QA's "after double-tap zoom is switched off for
drawing and on again (twice)…" (no taps heard while off); and (2) kept the
remount but dropped the camera it restores: the developer's test failed
with the camera at Texas (31, −99.9) instead of the panned (30.001487,
−97.996567). Both pass with the code as committed. The camera comes back
through `GeoPoint`, so it is rounded to 6 decimals (about 11 cm), which no
one can see. End to end on the Map tab with the real surface, QA's test
taps three real points (they show as handles at once and the acreage
appears), two quick taps 40 ms apart add two points and don't zoom, a tap
on the crosshair adds a point (it takes no touches), and after Cancel the
camera is where it was before drawing and a double tap on imagery zooms one
level. Whether imagery flashes when the map is remounted can only be seen
on a phone (item 64).

### S03-9 re-check: D03-140

QA read the fix (`_MapBody.maxBarHeight`, `_MapOverlays`'
`keepCentreClear`, `_CardsColumn`'s `statusMaxHeight`, `CrosshairBar`'s
scrolling prompt) and ran round 10b's 9 tests (`skip: false` now): all
pass. QA's `map_tools_round12a_qa_test.dart` then checks, with the real
surface and offline, on 320 × 568, 360 × 740 and 412 × 915 dp phones, at
1.0x, 1.3x and 2.0x text, light and dark (18 cases for placing a point):
the banner's visible part and the three map buttons stay off a 48 dp
square at the map's centre; the map keeps at least 240 dp; the crosshair is
at the map's centre; a drag starting on it pans the map; the bar sits under
the map and above the navigation bar with "Cancel" and "Place point" whole
and 56 dp high; and the prompt's first and last lines can each be scrolled
into view. All 18 pass. At 2.0x on the 320 × 568 phone the prompt's
viewport is 76 dp for a 144 dp prompt (two of its four lines at a time;
observation 219).

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 4 | "Point at the centre of the map": the crosshair, the bar, "Cancel" and "Place point" (56 dp), the form at the camera's centre | `add_point_test.dart` AC4; round 10b's 9 D03-140 tests (now run); `map_overlays_layout_test.dart`'s placing mode; QA's 18 placing cases in `map_tools_round12a_qa_test.dart` | PASS |

AC1 to AC3 and AC5 to AC7 passed in round 10b and nothing in them changed;
AC8 needs a phone (items 42 to 49, and 68 below).

### S03-10 re-check: D03-140 (Move's bar) and D03-151

- **D03-151.** `moveRoughPositionWarning` (`feature_details.dart`) says
  "Your position is only accurate to about 160 ft. Drag the point to place
  it exactly, or move it here anyway.", shown by `MovePointDialog`; S03-9
  AC2's `roughPositionWarning` is unchanged. QA's round 11a test "QA S03-10
  AC5 (D03-151): …" now runs and passes, as do the developer's 3 tests in
  `move_warning_test.dart`. **Fixed.**
- **D03-140 for "Move".** Round 11a's 9 tests ("… the banner leaves the
  point being moved uncovered") now run and pass. QA's 18 "Move" cases in
  `map_tools_round12a_qa_test.dart` (3 phones, 3 sizes, both themes) check
  that the point's marker is at the centre and that nothing covers it, and
  then drag it with a real gesture: it moves and "Move Feeder 4 here?"
  opens. The bar's "Cancel" and "Use my location" are whole and 56 dp; its
  prompt scrolls. All pass. **Fixed.**

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 5 | Move: drag, "Move Feeder 4 here?", Cancel / Move; "Use my location" with the accuracy line | `feature_sheet_test.dart` AC5, `entry_service_test.dart` AC5, `move_warning_test.dart`; round 11a's D03-151 test and 9 D03-140 tests (now run); QA's 18 "Move" cases with a real drag | PASS |

The other criteria passed in round 11a; AC11 needs a phone (items 50 to
54).

### S03-11 Lines and areas: draw by tapping, rectangle and circle tools, and edit shapes

QA read the criteria, the notes, the handoff and its eight choices, O12,
D15, D16, D18, M4, observation 141, Q103 and Q119, then `drawing.dart`,
`movedVertexCrosses`, `unvalidatedAcres`, `areaProblem`, the tools,
`map_scene.dart`'s sketch, `flutter_map_surface.dart` (the remount, the
sketch layer, `_tappable`, handles), `drawing_bar.dart`,
`drawing_scene.dart`, `map_screen.dart` (drawing, editing, `PopScope`,
`_written`), `feature_sheet.dart`'s "Edit shape" and the form's "Size",
and the developer's tests.

**Probes** (QA's files above):

- *O12, the one-vertex check against Save's.* 3,000 random moves of one
  point of a valid star-shaped ring (4 to 12 points, 50 to 500 m): in every
  case `movedVertexCrosses` says "cross" exactly when `validateArea` gives
  "The area's edges cross…", and `ShapeEdit`'s bar error and acreage agree
  (over 300 cases each way). A point moved exactly onto a non-neighbouring
  edge (on a parallel, so the 6-decimal point lies on it) blocks in both
  checks; one millionth of a degree off (about 11 cm) is clear in both
  (observation 141's 1 cm). Drawing a point onto an earlier edge blocks
  Finish with the message and keeps the points.
- *A crossing between edges the drag doesn't touch.* A food plot with a
  notch and two side bulges: the notch dragged through the bottom edge
  shows the crossing; then the east bulge moved a little clears the bar's
  message and the bar shows an acreage again (only the moved edges are
  checked, as AC6 says); Save catches the crossing, shows it and writes
  nothing; two Undos put it back and Save then writes nothing. The acreage
  shown meanwhile is the crossing shape's net shoelace sum (observation
  213).
- *M4, 2,000 points.* A line and an area of exactly 2,000 points finish;
  2,001 give "A shape can have up to 2,000 points. This one has 2,001."
  and drawing goes on; 2,001 taps whose last is the first finish as 2,000
  (the ring closes itself). Through the Map tab, 2,001 tapped points are
  refused; then Undo, Finish, the form and Save store `toGeoJson` of the
  2,000 points, with no number over 6 decimals. A stored line of 2,001
  points from an import edits, and Save refuses it with the count.
- *D15.* What the points, rectangle and circle tools and the boundary
  finish is written with at most 6 decimals, no trailing zeros, longitude
  first and the ring closed, and reading it back writes the same text
  (`[-98.1,30.123457]` from 30.123456789).
- *D18.* A 0.01° box at 26°, 30° and 36° N measures within 0.01% of the
  WGS84 ellipsoid's exact area (Snyder's authalic formula, written out in
  the test), and a 0.1° north-south line within 0.01% of the meridian arc
  (Simpson's rule over M(φ)). The mean-radius sphere would be 0.19% high
  at 26° N and 0.11% at 30° N, and more than 1.5 acres off on a 1,500-acre
  south Texas ranch; the code's acreage rounds to the ellipsoid's tenth.
  The drawing bar, the finished shape, `ShapeEdit` and `areaAcres` agree.
- *The tools at 180° and the poles (D03-110).* Circles reaching past 180°
  either way, past 89.999° N, at the North Pole and near the South Pole
  give "The circle can't reach past 180° longitude or a pole. Draw a
  smaller circle." without throwing, keep the centre, leave Finish off,
  and Undo clears both; through the Map tab the message shows in the bar
  and a smaller circle at 179.9° is made. A rectangle with a corner at the
  pole is made; two corners on either side of 180° make the box the long
  way round, about 35,000 km wide (observation 212; `geometry.dart`
  assumes Texas). Undo after the rectangle's refused second corner takes
  the first back and clears the message.
- *Undo, Cancel and Back.* The developer's tests cover Undo to empty, the
  same spot twice, Cancel with and without points, and Back as Cancel
  while drawing and editing. QA's: Back while "Discard this drawing?"
  shows only closes the question and drawing goes on; Back again and
  "Discard" end it on the Map tab with double-tap zoom on again.
- *"Edit shape" and D16.* A `windmill` area with a 360-character name and
  Supplemental water from another phone: "Edit shape", a drag, Save: the
  geometry changes; the type, name, activity and `created_*` stay; one
  `changes` row, for `geometry`, with the old shape. An unknown `pipeline`
  line edits and keeps its type. No "Edit shape" for a Point stored with
  an area type, a Polygon with broken coordinates, or a
  `PolyhedralSurface`; none of their sheets throws. (The developer's test
  covers a point, two parts, a hole and a GeometryCollection.)
- *The rectangle edits like any area.* A rectangle drawn, saved, then "Edit
  shape": 4 handles, a corner moved, the acreage follows, Save stores it.
- *The workaround,* above. *`DrawMode`* in `map_overlays_layout_test.dart`
  covers drawing, Finish's error, the boundary and editing on 320 and 360
  dp phones; QA's file adds 412 × 915, drawing while "Finding your
  position…" shows (both status cards), and editing, in both themes.
- *Read, no defect:* the "Food plot 1 added" snackbar lies over the bars'
  buttons for its 4 seconds (observation 214); the form's "Size" runs the
  full check at every rebuild (observation 217).

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | Drawing starts; the bar's prompt, Undo (tooltip, disabled), Cancel, Finish; handles and the preview; acreage or length as it grows; "Add point" at the crosshair; "Add my position" (one fix, 30 s, accuracy, 100 ft warning, S03-9 AC3's messages); taps add points; double-tap zoom off | `draw_shapes_test.dart` AC1, `drawing_test.dart` AC1, `flutter_map_surface_drawing_test.dart` AC1 (fails without the workaround, QA's mutation); QA's real-surface end-to-end test, double tap after two remounts, D18 against the ellipsoid | PASS |
| 2 | Finish from 2 or 3 points; S03-6 AC3 or AC4 with the 2,000 limit; the error in the bar and drawing goes on; the form with the line or area types and the acreage | `draw_shapes_test.dart` AC2, `drawing_test.dart` AC2; QA's 2,000 and 2,001 points (domain and screen), D15's form, a point onto an earlier edge | PASS |
| 3 | Undo removes the last point, repeated to none; the same spot twice is one point | `draw_shapes_test.dart` AC3, `drawing_test.dart` AC3; QA's Undo after a tool's refusal | PASS |
| 4 | Cancel with points asks "Discard this drawing?"; none ends at once; Back does the same | `draw_shapes_test.dart` AC4; QA's Back over the question | PASS |
| 5 | The `SegmentedButton`; switching asks first; Rectangle and Circle prompts, shapes and errors; saved as areas | `draw_shapes_test.dart` AC5, `drawing_test.dart` AC5; QA's circle past 180° and the poles (domain and screen), the rectangle edited | PASS |
| 6 | Edit shape: handles, the shape and measure follow, only the moved edges checked, Undo, Save once as one change, Cancel; rectangle and circle; a crossing stored area fixed; none for parts or holes | `draw_shapes_test.dart` AC6, `drawing_test.dart` AC6; QA's 3,000 random moves, 1 cm, a crossing caught only on Save, D16 types and shapes with one `changes` row | PASS |
| 7 | Saved lines and areas in their activity's colour; tapping opens the sheet | `draw_shapes_test.dart` AC7 | PASS |
| 8 | The drawing bar, the editing bar, the form and the add sheet pass both guidelines in both themes | `draw_shapes_test.dart` AC8 (4 per theme); `map_overlays_layout_test.dart`'s `DrawMode` cases; QA's drawing and editing bars on 3 phones, 3 sizes, both themes | PASS |
| 9 | On a phone: tapping, rectangle, circle, a moved point, 2% on a known field, one-handed, walking with "Add my position" in airplane mode, gloves, the crosshair | Items 61 to 65 below | Needs device |

### S03-12 Property boundary and its acreage

QA read the criteria, the notes, the handoff and its eight choices, O11,
O12, O18, NFR-15, D16, D18, Q117 to Q119 and S03-29's notes, then
`boundary.dart`, `PropertyRepository.setBoundary`, `setTotalAcres`,
`update` and `clearBoundary`, the registry's `properties` entry,
`boundary_sheet.dart`, the boundary parts of `map_screen.dart`, the
surface's outline band, and the developer's tests.

**Probes** (`boundary_round12a_qa_test.dart` unless named):

- *O11.* A drawn boundary is stored as one `Polygon`; nothing in the add
  sheet or the boundary's sheet offers another tract.
- *Q117.* Total acres 264.36 against a 264.3-acre boundary (0.06 apart):
  "Hilltop Ranch's total acres is 264.36. The boundary measures 264.3
  acres." with "Keep 264.36", which keeps it, and the sheet offers "Use as
  total acres". At 264.35 (0.05 apart): no dialog, no button, "Total acres:
  264.35".
- *Under 0.05 acre.* A 0.0001° box (about 0.03 acre) reads "Measures <0.1
  acres" on Finish's sheet and the boundary's sheet, is saved, and offers
  nothing; a 0.0002° box offers "Set Hilltop Ranch's total acres to 0.1?"
  and "Use 0.1" stores 0.1. Below the screen, `setTotalAcres(…, 0.04)`
  rounds to 0 and is refused (S02-8), writing nothing.
- *O18 and NFR-15.* Wildlife and total acres of 1,300 and a 264.3-acre
  boundary: Save stores the boundary, the dialog only says "Wildlife acres
  (1,300) would be more than the boundary's 264.3 acres. Check both in Edit
  property." with "OK", and nothing changes; the sheet shows "Measures
  264.3 acres" and "Total acres: 1,300", and its "Use as total acres" gives
  the same dialog. Below the screen, with the boundary stored, `update`
  saves total acres of 10 and of 50,000: no rule ties total acres to the
  boundary (and nothing in `features/properties/` reads it).
- *`setTotalAcres` through `update` (S03-31 AC8).* A property seeded below
  the checks with a 168-character name (the form allows 100): "Use as
  total acres" sets 264.3 with no error, and every other column is as it
  was (`toJson`, all but `totalAcres` and `updated_*`). Total acres keeps no
  history in `changes` (only `boundary` does, per the registry), so "Use"
  adds no `changes` row.
- *The map point (S03-29 batch 2).* Through the screen: drawing and saving,
  "Use 264.3", "Edit shape" and Save (with the offer after it), and
  "Delete boundary" each leave `map_point` as it was. (The developer's test
  checks the repository.)
- *D16, a boundary this version can't read.* A GeometryCollection, a
  LineString, a Point, a Polygon whose coordinates are text, and a
  `Curve`: nothing throws; it isn't drawn; "Edit property boundary" opens
  its sheet with "Shape can't be shown in this version", "Total acres:
  250" and only "Delete boundary"; closing the sheet leaves the text as it
  was; Delete clears it and the add sheet offers "Property boundary"
  again.
- *A crossing boundary fixed.* A stored bow-tie: "Measures: Can't be
  measured", no "Use as total acres"; "Edit shape" starts with the error,
  three drags untwist it, Save stores it and the offer comes (it had no
  acreage before), and "Use 264.3" stores it.
- *Q118.* The developer's real-surface test takes taps within 24 dp of the
  outline and passes taps 60 dp inside to the map; QA agrees (observation
  210). A double tap on the outline opens the sheet rather than zooming
  (D03-160).
- *Large text, themes and targets.* At 1.3x and 2.0x on a 320 × 568 dp
  phone, light and dark: Finish's sheet, the offer, the boundary's sheet
  with all three buttons (each scrolled into view and tappable), the
  delete dialog, the wildlife dialog and the sheet with its advice: no
  overflow or exception, every enabled button on screen at least 48 × 48
  dp, and both guidelines pass.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | "Property boundary" or the card's "Draw boundary" starts drawing as an area with the tools; "Tap the map to outline your property" | `boundary_test.dart` AC1, `map_overlays_layout_test.dart` (the card's button, the boundary mode) | PASS |
| 2 | Finish: the sheet "Property boundary", "Measures …", Cancel and Save; Save stores it, white dashed, camera fitted | `boundary_test.dart` AC2; QA's one `Polygon` (O11), under 0.05 acre | PASS |
| 3 | The offer: none set, differs by 0.1 or more, within 0.05: none; total acres change only through "Use" | `boundary_test.dart` AC3, `boundary_offer_test.dart`; QA's 264.36 and 264.35 (Q117), 0.03 and 0.1 acre | PASS |
| 4 | Wildlife acres above the boundary's: "Wildlife acres (1,300) would be more…", "OK", nothing changes | `boundary_test.dart` AC4, `property_total_acres_test.dart` AC4; QA's O18 probe | PASS |
| 5 | "Use": rounded to one decimal, stamped, Edit property shows it, the helper worked out again | `boundary_test.dart` AC5, `property_total_acres_test.dart` AC5; QA's stored long name kept (S03-31 AC8), 0.04 refused below the screen, the map point | PASS |
| 6 | Tapped: the sheet with measure, total, Edit shape, Use as total acres, Delete; "Can't be measured" with advice; several parts summed with no Edit shape | `boundary_test.dart` AC6, `flutter_map_surface_drawing_test.dart` AC6; QA's crossing boundary fixed, unreadable boundaries | PASS |
| 7 | "Delete the property boundary?", "Total acres stays as it is.", Cancel / Delete; the camera fits the features | `boundary_test.dart` AC7; QA's delete of an unreadable boundary | PASS |
| 8 | Filters never hide it; no activity; not in "Choose locations on the map" | `boundary_test.dart` AC8 | PASS |
| 9 | On a phone: the acreage against the appraisal district's; airplane mode over cached imagery | Items 66 and 67 below | Needs device |

### D03-160: a double tap on a feature or the boundary's outline opens its sheet instead of zooming

- **Story:** S03-8's surface (`flutter_map_surface.dart`: each layer of
  areas and lines, and each point, is wrapped in a detector that takes
  taps), with S03-10 AC1's feature taps; S03-12's 48 dp outline band
  (AC6) adds the same along the boundary. Found while checking S03-11 AC1
  (double-tap zoom on again after drawing, the handoff's device item 6).
  **Severity:** minor. "+", "−" and pinch still zoom, but on a mapped
  property (pastures and food plots can cover most of it) double-tap zoom,
  the usual one-handed zoom, rarely works.
- **Steps:** QA's `QA S03-8 S03-10 AC1 S03-12 AC6 (D03-160): a double tap
  on an area (or the boundary's outline) zooms, …` in
  `flutter_map_surface_round12a_qa_test.dart` (skipped; fails with
  `--run-skipped`), with the real surface at zoom 15.
- **Expected:** a double tap zooms one level wherever it lands, as it does
  on blank imagery (QA's passing test beside it), and a single tap still
  opens the feature's sheet.
- **Actual:** on the food plot the zoom stays at 15 and the plot is
  reported tapped twice; on the outline the boundary is reported tapped
  twice. On the Map tab, a double tap on a plot leaves no sheet open and
  the zoom unchanged (the first tap opens the sheet; the second lands on
  its barrier).
- **Fix idea:** hear feature taps through flutter_map's own `onTap` (which
  waits for a double tap and lets it zoom) by reading the layers' hit
  notifiers there, instead of wrapping layers in `GestureDetector`s that
  win the tap; or give the wrappers an `onDoubleTap` that zooms about the
  tapped spot. QA's skipped test should then pass. Worth checking on a
  phone either way (item 69).

### Owner's device checklist, added for S03-9 to S03-12

From the developers' checklists (S03-11 AC9, S03-12 AC9) and what only a
phone shows. Rounds 10a to 11a used 40 to 60.

61. **S03-11 AC9, drawing:** draw a fence as a line and a food plot as an
    area by tapping; a rectangle; a circle; move a point of the food plot.
    Each saves and shows in its activity's colour. A field of known size
    measures within about 2%.
62. **One-handed and gloved:** tap points, "Add point" with the crosshair
    (it places the point where intended), Undo, Finish; drag a handle with
    a gloved hand (the map doesn't pan with it).
63. **Walking a shape:** airplane mode over blank imagery, walk an area's
    corners pressing "Add my position" at each; it saves with a plausible
    acreage; the location icon goes after each press (one fix each).
64. **The flutter_map workaround:** taps add points at once (no 250 ms
    wait); a quick second tap elsewhere adds a point, not a zoom; after
    Cancel, a double tap on imagery zooms again and the camera hasn't
    moved. Record whether the imagery flashes or reloads when drawing
    starts and ends (the map is remounted then).
65. **2,000 points:** with the seeded 2,000-point boundary (S03-8 AC16),
    "Edit shape" and drag a handle; record the slowest frames. Type a name
    in the form of a 2,000-point area; record any lag (observation 217).
66. **S03-12 AC9:** draw the boundary over the imagery: its acreage is
    close to the appraisal district's; "Use" fills total acres. The same in
    airplane mode over cached imagery.
67. **The outline:** tap the dashed outline with a finger and a glove: the
    sheet opens; a tap inside, away from it, doesn't. "Edit shape" and
    "Delete boundary"; the camera fits the features after the delete.
68. **D03-140 on a phone:** offline (airplane mode) with Android's largest
    font size: "Point at the centre of the map", "Move" and drawing with
    "Add my position" waiting each leave the crosshair (or the point)
    visible and draggable; the bar's prompt scrolls.
69. **D03-160:** double tap on a food plot, a fence and the boundary's
    outline: record whether it zooms or the sheet flashes (and again once
    fixed).

### Observations (round 12a; not defects)

210. **Q117 to Q119** (QA's view, for the analyst). Q117: agree with
     offering between 0.05 and 0.1 acre apart, since the two numbers shown
     differ; AC3 could read "differ by more than 0.05 acre" (QA's 264.36
     and 264.35 tests). Q118: agree with the outline only: a tap anywhere
     inside would open it for every tap on blank imagery, and "Edit
     property boundary" always reaches it; see D03-160 for a double tap on
     the band. Q119: the warning works (a long-press does add a point while
     drawing), but "or save it here anyway" doesn't fit, as nothing is
     saved then; the developer's wording, "Tap the map or use "Add point"
     to place this corner exactly, or keep it.", is better (with "point"
     for a line, which has no corners).
211. **A handle dropped exactly on its neighbour** (S03-11 AC6; trivial).
     While held, the bar says the edges cross (a fold); Save then drops the
     repeated point (S03-6 AC3) and saves one point fewer (QA's test). It
     needs a drop on the same 6-decimal position; either result is
     acceptable, but the two disagree.
212. **A rectangle across 180°** (S03-11 AC5; trivial). Two corners either
     side of the line make the box the long way round, about 35,000 km
     wide, with no message; the circle has D03-110's. `geometry.dart`
     assumes Texas, so nothing is needed before a property out there.
213. **The acreage while a crossing elsewhere remains** (S03-11 AC6; low).
     Once a handle whose edges are clear moves, the bar drops the earlier
     crossing message and shows the crossing shape's net shoelace acreage
     (a bow-tie's halves cancel), which Save will refuse. Running the full
     check once when a drag ends (about 32 ms at 2,000 points) would keep
     the message and "Can't be measured" until it is fixed.
214. **A snackbar over the tool bars** (extends observation 182). "Food
     plot 1 added" (and the other snackbars) lies over a tool bar's
     "Cancel" and "Finish" or "Save" for 4 seconds; a tap there in that
     time hits the snackbar (QA's test waits it out).
215. **Edit's Cancel and Back discard moves without asking** (S03-11's
     choice 7, for the analyst). AC6 says only "puts the shape back", but
     a drawing with points asks "Discard this drawing?" first; a gloved
     Back after several careful moves loses them. Asking when the shape has
     changed would match.
216. **"Delete boundary" catches `Exception` only** (S03-12; trivial, as
     observation 195). `clearBoundary`'s `StateError` (no property) would
     escape; unreachable on one phone today.
217. **The form's "Size" runs the full check at every rebuild** (S03-11
     AC2; low). `areaAcres` runs `areaProblem` each time the form rebuilds
     (each keystroke in Name or Notes), about 32 ms on the host at 2,000
     points; working it out once would avoid lag on a phone (item 65).
218. **The banner under "Finding your position…" while drawing** (D03-140;
     low). On the 320 × 568 phone at 1.3x and 2.0x, with "Add my position"
     waiting, the status column's room above the crosshair holds only
     "Finding your position…", so the offline banner is a scroll away
     (QA's test scrolls to it, and the centre stays clear). The fix's aim,
     a clear crosshair, holds.
219. **The bars' prompt at 2.0x on a 320 dp phone** (D03-140; low). The
     bar's text area is 76 dp, so the crosshair's 4-line prompt shows two
     lines at a time and scrolls; both ends scroll into view (QA's tests).
     Acceptable; item 68 checks it on a phone.
220. **The developer's choices** (QA's view). S03-11: 1 (state in
     `core/domain/`), 2 (the bar), 4 ("Add my position" centres the map),
     5 (the tools' refusals, and a further tap replacing the second), 6
     (back to the drawing from the form) and 8 (nothing opens while a tool
     runs): agree; 3 (a long-press adds a point): agree, with Q119's
     wording; 7 (editing): agree except observation 215. S03-12: 1 (the
     outline, Q118), 2 (Q117), 3 ("Use as total acres" applies at once; the
     sheet's total updates and the button goes), 4 (only when the rounded
     acreage changed), 5 (nothing under 0.05 acre), 6 (Cancel back to the
     drawing), 7 (an unreadable boundary offers only "Delete boundary"; QA
     tried five kinds) and 8 (the helper worked out when Edit property
     opens): agree.
221. **The workaround's upkeep** (S03-11; for the developer). The
     regression test fails without the remount and without the camera
     restore (QA's two mutations), so a flutter_map upgrade that changes
     either will show. A note beside `flutter_map` in `pubspec.yaml`
     ("re-check `FlutterMapSurface._remount` on upgrade") would help.

### Sprint 3 status after round 12a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-9 | Done | None (D03-140 fixed). AC8 needs a phone (items 42 to 49, 68). |
| S03-10 | Done | None (D03-140 and D03-151 fixed). AC11 needs a phone (items 50 to 54). |
| S03-11 | Done | None against its criteria. D03-160 (minor), found here, is S03-8's surface. AC9 needs a phone (items 61 to 65). |
| S03-12 | Done | None against its criteria. D03-160 (minor) also covers its outline band. AC9 needs a phone (items 66, 67). |

## Round 12b: S03-15 re-check, S03-16, S03-17 and S03-18

Round 12b, on 2026-12-02, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard d4bdf2c` ("Merge S03-15's
follow-ups, S03-16, S03-17 and S03-18 for Sprint 3"): `sprint-03` with
the developer's `bc90216` and the main session's three QA test updates
for S03-18 AC12. Another QA agent is checking the map (S03-9 to S03-12)
and a developer is building S03-13; neither is checked here. This
round's defects start at D03-170, its observations at 230 and its device
checklist items at 81.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-15 Taking, picking and storing photos (re-check: AC14, D03-150, observation 196) | 18 | 16 | 0 | 2 (AC12, AC18; AC14's reads of real files moved to AC12, item 81) | Done |
| S03-16 Photos on log entries, the Entry screen and the viewer | 15 | 11 | 3 (AC2: D03-170, D03-172; AC4: D03-171; AC5: D03-170, D03-173) | 1 (AC15) | Failed QA (D03-170 major; D03-171, D03-172, D03-173 minor) |
| S03-17 Photos on map features | 8 | 6 | 1 (AC2: D03-172) | 1 (AC8) | Failed QA (D03-172, minor) |
| S03-18 Receipts and other documents on entries and the property | 14 | 11 | 2 (AC8: D03-170; AC13: D03-174) | 1 (AC14) | Failed QA (D03-170 major; D03-174 minor) |

**S03-15 is Done.** AC14's `NativeExifReader` hands S03-14 the 11 tags
by `ExifInterface`'s names, GPS as unsigned degrees over 10⁹ that keep
the same 6 decimals S03-14 reads from rationals, and empty values for
every failure QA could make on the channel; reading real files needs the
phone, which AC14 allows, so that is checklist item 81. D03-150 is
fixed: `read` gives the stored size from the frame header or `IHDR` for
orientations 1 to 8, a progressive JPEG, a JPEG whose EXIF thumbnail has
its own frame header, a PNG and every truncation, and the copy is asked
for upright in each case. Observation 196 is closed: the sweep keeps any
photo row's `photos/<propertyId>/<rowId>.*`, and `has_original` follows
what it kept.

**S03-16, S03-17 and S03-18 work as specified in almost every criterion
a test reaches**, with one major defect in the entry form they share:
**pressing back while Save waits for photos ("Saving photos…") and
choosing "Discard" still saves the entry, with the new photos and
receipts whose files Discard has just deleted** (D03-170). Four minor
ones: an edit of photos that changes nothing still says "Entry updated"
(D03-171); photos being prepared aren't counted toward the 20, so a
second pick can overfill the entry form (Save then fails) or a feature
(the extra photos vanish behind an uncaught `ArgumentError`) (D03-172);
leaving while photos are still being prepared asks "Discard 0 new
photos?" (D03-173); and "Remove <file name>?" runs off the screen with a
long file name at 2.0x text on 320 dp (D03-174). The coordinator's
question about `file_states` gets a yes: a criterion is missing for
receipts' and documents' rows (observation 230).

### Results of analyze and test (round 12b)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | only QA's new test files (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `flutter test` (UTC), with QA's tests | 4,518 passed, 20 skipped, 2 failed: only QA's two D03-174 tests, which were then marked skipped (below) |
| `TZ=America/Chicago flutter test`, with QA's tests | 4,527 passed, 13 skipped, 0 failed |
| QA's last two files after the full runs (the D03-174 skips, and one AC10 test added) | UTC: 12 passed, 8 skipped, 0 failed; `entry_photos_round12b_qa_test.dart` in Central time: 9 passed, 5 skipped, 0 failed |

Both full runs count 4,540 tests; the skips differ by the zone twins
(tests that run only in Central time, or only outside it). The UTC run
started before QA had marked the two D03-174 tests skipped, so they
failed there as expected; the Central run has them skipped. QA's AC10
test (which file a thumbnail and the viewer decode) was added after both
runs had passed its file, and was run on its own in both zones.
**Two `flutter test` processes in the same checkout at once break each
other** (QA's first attempts died with "The Dart compiler exited
unexpectedly"), so these runs were made one at a time; each took about
30 minutes.

QA added 64 tests in 6 files, and one file of image fixtures: 54 pass
and 10 are skipped, each for a defect or an observation. Each skipped
test fails with `--run-skipped` today (QA ran the four files that way:
25 passed, 10 failed: 2 for D03-170, 2 for D03-171, 2 for D03-172, 1 for
D03-173, 2 for D03-174 and 1 for observation 230); all 10 should pass
once fixed. None depends on the host's zone.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/platform/exif_size_round12b_qa_test.dart` | 18 | S03-15 AC14 through the `native_exif` channel: no plugin, nothing from `initPath`, every tag missing, a close that fails, padded text and int tags, GPS signs and 6 decimals against S03-14's rationals, bad GPS, 0, 0, the 11 names. D03-150 on real files: orientations 1 to 8, a progressive JPEG, a thumbnail inside APP1, a PNG, a HEIF, every truncation, 0 lines, fill bytes and RST markers |
| `app/test/core/platform/round12b_image_fixtures.dart` | (fixtures) | A progressive JPEG with Orientation 6, a JPEG with a thumbnail in APP1, a PNG; made with Pillow 13, kept as base64 |
| `app/test/core/data/photo_round12b_qa_test.dart` | 10 | D03-150 through `PhotoIntake` with the real reader: orientations 1 to 8, EXIF's orientation missing, the header against EXIF's size, a HEIF with and without EXIF's size. Observation 196: an unknown type live, at exactly 30 days and at 30 days and 1 s, the same id in another property's folder or under `documents/`, a missing original, ids that aren't UUIDs |
| `app/test/core/data/entry_files_round12b_qa_test.dart` | 11 (1 skipped: observation 230) | One transaction each, with an SQLite trigger refusing the write: deleting an entry, Undo, editing one, deleting a feature; a second feature delete; `watchForProperty` against `watchPropertyDocuments`; `release` and `setKind` on receipts, letters and plan files; AC12's sweep with hostile `local_path`s, and its 30-day edge |
| `app/test/features/log/entry_photos_round12b_qa_test.dart` | 14 (5 skipped: D03-170, D03-171 ×2, D03-172, D03-173) | S03-16: leaving while Save waits, a second tap on "Saving photos…", leaving while photos are prepared, edits that change nothing, a refused write when editing (rolled back), the 20 on the form, a second pick while preparing, the display copy or the original at the right size, the viewer's routes, Undo from the Entries list with photos and receipts, 320 dp at 2.0x in both themes |
| `app/test/features/log/entry_documents_round12b_qa_test.dart` | 6 (3 skipped: D03-170, D03-174 ×2) | S03-18: a kind and a removal on the Entry screen saved at once, Q64 both ways, a removed receipt freeing its place, Discard while Save waits, Property details' "Documents" at 320 dp at 2.0x in both themes |
| `app/test/features/map/feature_photos_round12b_qa_test.dart` | 5 (1 skipped: D03-172) | S03-17: a second pick while preparing near 20, the section after S03-10's buttons, a fence's halfway point, 320 dp at 2.0x in both themes |

### S03-15 re-check: AC14, D03-150 and observation 196

QA read the follow-ups in the handoff, O21, `exif_reader.dart`,
`image_size_reader.dart`, the intake's size and copy lines,
`file_sweep.dart` and `stored_files.dart`'s stems, and the installed
sources of `native_exif` 0.8.0 (`lib/native_exif.dart` and
`NativeExifPlugin.kt`) and the developer's new tests.

- **AC14, the mapping.** The plugin's `getAttribute` gives
  `ExifInterface.getAttribute(tag)` as text for every tag, except
  `GPSLatitude` and `GPSLongitude`, which it answers with
  `exif.latLong?.get(i)?.absoluteValue`: unsigned decimal degrees, or
  null when any of the four GPS tags is missing or a reference isn't
  N, S, E or W (`ExifInterface.getLatLong`). `NativeExifReader` asks for
  exactly S03-14's 11 tags by `ExifInterface`'s names, on the path given,
  and closes the reader. Text tags are handed over as written, padding
  included, and S03-14 cleans them; `Orientation` and the pixel
  dimensions come as text or int. GPS becomes `[(round(d × 10⁹), 10⁹),
  (0, 1), (0, 1)]` with the references as written, so S03-14's rules set
  the sign. QA's check against S03-14 reading the camera's own rationals
  (degrees, minutes, seconds over 10,000) gives the same 6 decimals for
  five positions, including 29° 59' 59.9999" and 0° 0' 0.0001"; four
  sign combinations, 0.000001 and 89.999999 come out exact.
- **AC14, failures.** No plugin (`MissingPluginException`), a
  `PlatformException` from `initPath` (a missing or unreadable file),
  `initPath` answering nothing, a tag that fails or has another type, a
  close that fails, every tag missing (a screenshot), negative,
  out-of-range, infinite or non-numeric degrees, a missing or unknown
  reference, and 0, 0 (Q66): empty values or a missing tag, never a
  throw, and the close is only asked of a reader that was opened.
- **AC14, files.** `native_exif` runs Android's `ExifInterface`, so the
  JPEG, PNG, random bytes, truncated and missing files can only be read
  on a phone, as AC14 allows ("these checks move to AC12"). They are
  checklist item 81, with the owner's three gallery photos and Q66.
- **D03-150.** `EngineImageSizeReader.read` now walks the JPEG's
  segments by their lengths to the first frame header (SOF0 to SOF15,
  not DHT, JPG or DAC), or reads a PNG's `IHDR`, and gives null for
  anything else; `readUpright` is the engine's size. On real files: the
  round 11a fixture with each orientation 1 to 8 reads 40 × 30 stored,
  and 40 × 30 upright for 1 to 4 and 30 × 40 for 5 to 8; a progressive
  JPEG (SOF2) with Orientation 6 reads 40 × 30 and 30 × 40; a JPEG whose
  APP1 holds a whole 8 × 6 JPEG thumbnail with its own SOF0 reads the
  main 40 × 30; a Pillow PNG reads 21 × 9 both ways; a HEIF gives null
  both ways on the host; each of the fixture's 756 truncations gives
  null or 40 × 30 and never throws; a frame of 0 lines (DNL) or 0
  columns gives null; fill bytes and RST markers are walked past. Through
  `PhotoIntake` with the real reader: each orientation keeps 40 × 30 and
  its orientation in the row and asks for `displayCopySize(40, 30, o)`,
  upright; with no EXIF orientation the copy is still upright (from the
  engine) and the row says 1; the header's size wins over EXIF's
  `PixelXDimension`; a HEIF with EXIF's 4032 × 3024 and Orientation 6
  keeps 4032 × 3024 and asks for 1536 × 2048; with no size anywhere it
  is kept with no copy and nothing asked. Round 11a's two D03-150 tests
  are unskipped and pass. **D03-150 is closed.**
- **Observation 196.** The sweep names each photo row's stem
  `photos/<propertyId>/<rowId>` (UUIDs checked) whatever the extension,
  releases it past 30 days, and sets `has_original` from the files it
  listed and kept. QA's probes: an AVIF row keeps its original and
  display copy, with `has_original`, `has_display` and the measured
  display size; exactly 30 days keeps them, 30 days and 1 second deletes
  both, and the row and `file_states` stay (no original, nothing
  queued); the same id under another property's folder, under
  `documents/` or as `display/<id>.avif` is a stray swept after a day; a
  known type whose original is missing but whose copy is there reads no
  original, a copy, nothing queued. **Observation 196 is closed**; the
  same gap for documents is observation 231.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 to 4, 6 to 9, 11, 13, 15 to 17 | As in round 11a | Unchanged code paths; the developer's and round 11a's tests pass in both runs | PASS |
| 5 | `PhotoIntake.prepare`, with the stored size and the upright copy | `photo_intake_test.dart` AC5, `photo_adapters_test.dart` D03-150; round 11a's 2 D03-150 tests, unskipped; QA's 13 size and intake probes this round | PASS |
| 10 | The sweep, with observation 196 | `photo_sweep_test.dart` (5 new); QA's 5 probes | PASS |
| 12 | On a phone, with AC14's file reads | Checklist items 55 to 59 and 81 | Needs device |
| 14 | `ExifReader` over `native_exif` (O21) | `photo_adapters_test.dart` AC14 (8); QA's 10 channel probes. Reading real files: AC12, item 81 | PASS |
| 18 | On phones: the gallery copy | Checklist items 56 and 60 | Needs device |

### S03-16 Photos on log entries: the entry form, the Entry screen and the photo viewer

QA read the criteria, the notes, the handoff and its assumptions, then
`entry_service.dart`, `photo_repository.dart`'s additions,
`photo_providers.dart`, `photo_list.dart`, `photo_section.dart`,
`add_photos_sheet.dart`, `photo_item.dart`, `photo_location.dart`,
`photo_messages.dart`, the entry form's photo code (Save, `PopScope`,
`_confirmLeave`), the Entry screen, `entry_tile.dart`'s Undo,
`photo_viewer_screen.dart`, `caption_dialog.dart` and the routes in
`app.dart`, and the developer's 24 widget tests, the service tests and
the 14 domain tests.

- *D10.* The shared pieces are in `core/` (`photo_section.dart`,
  `photo_list.dart`, `documents_section.dart`, `document_list.dart`,
  `add_photos_sheet.dart`); the viewer is a feature of its own reached
  only by route, so `features/log`, `features/map` and
  `features/properties` import none of each other or of
  `features/photos` (QA's grep; `layers_test.dart` passes).
  `core/domain`'s new files import only `core/domain`.
- *D2 and D3.* `EntryService` writes the entry, its links, its photos
  and its receipts in one transaction; photo and document rows go
  through `RowWriter`, `file_states` directly (local). QA forced each
  step to fail with an SQLite trigger: a refused receipt delete leaves
  the entry and its photos live; a refused photo restore leaves the
  entry and its receipts deleted, and a second Undo then restores all;
  a refused receipt insert on an edit rolls back the entry's new
  description and its new photo, and writes no `file_states` row. A
  refused photo write on the edit form ("20 reached meanwhile") shows
  "The entry couldn't be saved.", leaves the entry's description and
  `updatedAt` as they were, and keeps the new photo on the form.
- *LOG-9, Undo.* From the Entries list: "Delete entry" on an entry with
  3 photos (one deleted a minute earlier) and 2 receipts (one removed
  earlier) reads "Its 2 photos and 1 file are deleted with it."; "Undo"
  brings back the entry, its 2 photos and its 1 receipt, not the ones
  removed before. (With a frozen clock, a photo removed in the same
  millisecond as the entry's delete comes back too: D3 matches on the
  shared `deleted_at`; on a phone the clock moves.)
- *The viewer's routes.* `/log/<entryId>/photos/<unknown>` opens at the
  first photo ("1 of 2"); `/photo-viewer` without the form's list shows
  the not-found screen and throws nothing; a deleted entry's viewer
  shows "No photos yet." with no "Edit caption" or "Delete photo".
- *Preparing.* While "Saving photos…" the button is disabled, and a
  second tap saves nothing more (one entry, two photos). With 19 saved
  photos and one new one, the sheet says "An entry can have up to 20
  photos." with both rows disabled; deleting one on the form gives the
  gallery a limit of 1 again, and Save stores 20.
- *Large text.* The Entry screen with two photos and a receipt with a
  long name, the viewer (scrolled to its details) and the edit form at
  320 dp with 2.0x text, light and dark: nothing overflows, and both
  guidelines pass.
- **Leaving while Save waits** (D03-170), **edits that change nothing**
  (D03-171), **a second pick while preparing** (D03-172) and **leaving
  while preparing** (D03-173): see below.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | "Photos" below "Location on map", "Add photos", "3 photos", 96 dp thumbnails in order with the origin badge; quick add unchanged | `entry_photos_test.dart` AC1 (2); S01-11 AC5's tests pass; QA's 20 on the form | PASS |
| 2 | Each photo shows at once with a progress indicator; Save reads "Saving photos…" and saves when preparing ends; a failed photo is dropped with its message | `entry_photos_test.dart` AC2 (2); QA's second tap. **But leaving and choosing Discard while Save waits saves the entry with the discarded photos (D03-170), and a second pick while preparing can pass 20 (D03-172)** | FAIL (D03-170, D03-172) |
| 3 | The entry and its photos in one transaction; "The entry couldn't be saved." and the photos stay | `entry_photos_test.dart` (widget) AC3, `test/core/data/entry_photos_test.dart` AC3 (3); QA's refused write on an edit, rolled back | PASS |
| 4 | Only photos change: `updatedAt` kept, no `changes` rows, photo rows stamped, "Entry updated"; not late; no change at all as S02-14 AC5 | `entry_photos_test.dart` AC4 (2), `entry_photos_test.dart` (data) AC4 (3). **But a photo edit that changes nothing still says "Entry updated" (D03-171)** | FAIL (D03-171) |
| 5 | Leaving with new photos: "Discard 3 new photos?", the gallery sentence, Keep editing and Discard; none: closes as before | `entry_photos_test.dart` AC5 (2). **But with photos still being prepared it asks "Discard 0 new photos?" (D03-173), and with Save waiting Discard doesn't stop the save (D03-170)** | FAIL (D03-170, D03-173) |
| 6 | The viewer: "2 of 5", swiping, pinch zoom, caption, date, location, "Include in report", "Not uploaded yet", the origin line | `entry_photos_test.dart` AC6 (2); QA's routes | PASS |
| 7 | "Edit caption": the rule as typed, the trimmed caption or none | `entry_photos_test.dart` AC7, AC9 | PASS |
| 8 | "Delete photo": the dialog, the gallery line, the next photo, "Photo deleted" | `entry_photos_test.dart` AC8 | PASS |
| 9 | From the form, changes wait for Save; from the Entry screen, saved at once | `entry_photos_test.dart` AC7, AC9, AC9 (form) | PASS |
| 10 | No display copy: the original; neither: `Icons.image_not_supported` and "Preview not available on this phone", details and Delete still work | `entry_photos_test.dart` AC10; QA's test: the display copy when there is one, else the original, decoded at 96 dp times the pixel ratio in a thumbnail and at the screen's width in the viewer | PASS |
| 11 | Location fallbacks: the one feature, then none with two, the logged position on site, a photo's own GPS kept | `entry_photos_test.dart` AC11 (2) | PASS |
| 12 | The Entry screen's "Photos", hidden with none | `entry_photos_test.dart` AC12 | PASS |
| 13 | "Delete entry": "Its 3 photos are deleted with it.", the gallery line; one transaction, one `deleted_at`, files kept | `entry_photos_test.dart` AC13 (2), `entry_photos_test.dart` (data) AC13 (3); QA's Undo from the list and two refused writes | PASS |
| 14 | Guidelines in both themes; semantics labels; the badge over white and black | `entry_photos_test.dart` AC14 (4); QA's 320 dp at 2.0x in both themes | PASS |
| 15 | On a phone | Checklist item 82 | Needs device |

### D03-170: Discard while Save waits for photos still saves the entry, with the discarded files

- **Story:** S03-16 (AC2, AC5), and S03-18 (AC8) through the same form;
  `features/log/entry_form_screen.dart` (`_validateAndSave` and
  `_confirmLeave`). **Severity:** major: the user's choice to discard is
  ignored, and the saved entry's new photos and receipts have no files
  (their `file_states` rows still claim the originals), so their
  previews read "Preview not available on this phone" and a photo
  picked from the gallery is no longer in the app. A real fix can take
  30 s (S03-15 AC7), long enough for a user to give up and go back.
- **Steps:** QA's `entry_photos_round12b_qa_test.dart`, "QA S03-16 AC2,
  AC5: back while "Saving photos…", then Discard …", and
  `entry_documents_round12b_qa_test.dart`, "QA S03-18 AC8 (D03-170) …"
  (skipped; both fail with `--run-skipped`). Log work; attach a file;
  "Add photos", gallery, 2 photos held in preparation; Save ("Saving
  photos…"); Back; the dialog asks; Discard; the photos finish.
- **Expected:** either leaving isn't offered while Save waits, or
  Discard cancels the save: no entry, and the new photos' and files'
  copies deleted.
- **Actual:** "dialog shown: true; entries saved: 1; photo rows: 2;
  files discarded: 2". `PopScope` lets the dialog open while
  `_waitingForPhotos`, since `_canLeave` is false whenever photos are
  being prepared. Save and Discard both wait on `_photos.idle`; Save
  resumes first, takes `_photos.changes` and `_documents.changes` and
  starts writing; Discard then deletes the same photos' and receipts'
  files and also closes the form.
- **Fix idea:** while Save waits, either don't offer Discard (keep
  `canPop` false and ignore the pop, or say "Saving photos…"), or let
  Discard cancel the waiting save (a flag checked after `idle`, before
  `changes` is read). Also make sure only one of the two closes the
  form.

### D03-171: an edit of photos that changes nothing still says "Entry updated"

- **Story:** S03-16 (AC4: "With no change at all, S02-14 AC5 still
  holds"); `FormPhotoList.setCaption` and `setIncludeInReport` record a
  change whatever the value, and `EntryService.update` counts any
  non-empty `PhotoChanges` (the same holds for `FormDocumentList.setKind`
  and `DocumentChanges`). **Severity:** minor: nothing is written (the
  photo row's `updatedAt` is unchanged), only the message is wrong.
- **Steps:** QA's `entry_photos_round12b_qa_test.dart`, "QA S03-16 AC4:
  turning "Include in report" off and on again …" and "… saving the
  caption it already has …" (skipped; both fail with `--run-skipped`).
  Edit an entry with a photo; open it; turn "Include in report" off and
  on (or "Edit caption", Save with the same caption); back; Save.
- **Expected:** S02-14 AC5: the form closes with no "Entry updated".
- **Actual:** "Entry updated".
- **Fix idea:** compare with the saved value (drop a pending caption or
  setting that equals it, and a kind equal to the saved kind), or let
  `applyChanges` report whether it wrote anything and use that for
  `changed`.

### D03-172: photos being prepared aren't counted toward the 20

- **Story:** S03-16 (AC1, AC2) and S03-17 (AC2), through S03-15 AC3's
  "how many more fit"; `FormPhotoList.existing` and the feature sheet's
  `existing` leave out the photos still being prepared, and the
  sheet's `onPrepared` catches only `Exception`. **Severity:** minor:
  it needs a second pick while the first is still being prepared, near
  the limit.
- **Steps:** QA's `entry_photos_round12b_qa_test.dart`, "QA S03-16 AC2:
  with 18 saved photos, two picks of 2 …", and
  `feature_photos_round12b_qa_test.dart`, "QA S03-17 AC2: a second pick
  while the first is still being prepared …" (skipped; both fail with
  `--run-skipped`). With 18 photos, "Add photos", 2 from the gallery,
  held in preparation; "Add photos" again, 2 more; the photos finish.
- **Expected:** the second sheet offers what is left after the photos
  being prepared (0 here, with "An entry can have up to 20 photos."), or
  the extra photos are skipped with S03-14 AC9's limit message; never
  more than 20.
- **Actual:** the gallery was offered 2 both times. On the entry form,
  22 photos (Save then fails with "The entry couldn't be saved." until
  two are deleted). On the feature, the second batch's
  `PhotoRepository.addAll` throws `ArgumentError: The target has 20
  photos and takes at most 20`, which escapes `on Exception`: no
  message, the placeholders vanish, and the prepared files stay until
  the sweep. Repeats aren't screened across the two picks either.
- **Fix idea:** count the photos being prepared (the picked count is
  known in `onPicked`) toward the limit, and catch `Object` (or
  `ArgumentError`) in the feature sheet's `onPrepared`, discarding the
  files with S03-15 AC6's or AC9's message.

### D03-173: leaving while photos are still being prepared asks "Discard 0 new photos?"

- **Story:** S03-16 (AC5); `_confirmLeave` counts `_photos.newPhotos`,
  which holds only prepared photos, though `_canLeave` asks because
  photos are being prepared. **Severity:** minor (the text).
- **Steps:** QA's `entry_photos_round12b_qa_test.dart`, "QA S03-16 AC5:
  back while 2 photos are still being prepared …" (skipped; fails with
  `--run-skipped`). "Add photos", 2 from the gallery, held; Back.
- **Expected:** "Discard 2 new photos?" (the photos being prepared are
  new photos), and Discard deletes their files once they are ready.
- **Actual:** "Discard 0 new photos?" with "They haven't been saved with
  the entry." (By the code, Discard then waits for them and deletes
  their files.)
- **Fix idea:** count the placeholders too (`_photos.items` that are
  preparing), and the camera sentence once their origin is known.

### S03-17 Photos on map features

QA read the criteria, the notes, the handoff, `feature_service.dart`,
`feature_sheet.dart`'s photo code, `MapFeatureRepository.watchFeature`,
the viewer's feature mode and `featurePhotoPlaceProvider`, and the
developer's 12 widget tests and the feature cases of
`entry_photos_test.dart` (data).

- *The section after S03-10's buttons.* "Photos" is below the notes and
  the measurement, and below "Edit", "Move" and "Delete", as the handoff
  says (so the buttons stay in the sheet's first view); QA's test checks
  "Delete" is above "Add photos". The criterion says "below the notes",
  which holds.
- *Saving when the sheet closes.* `FeatureService` is read before the
  sheet opens the camera or gallery, and `onPrepared` uses neither the
  sheet's `ref` nor its `context`, so closing the sheet mid-preparation
  still saves (the developer's test), with "1 photo added". A second
  pick near the limit: D03-172.
- *One transaction.* `FeatureService.softDelete` deletes the feature
  and then its photos with the feature's own `deleted_at`. QA's trigger
  refusing the photos' update leaves the feature live and its photo
  live; a second delete returns null and leaves the first delete's
  `deleted_at` on the photos. Links and the entries' own photos stay
  (the developer's test).
- *PHO-2.* A photo without GPS takes the feature's location: a point's
  position, which follows a move (the developer's test), an area's
  centroid (the developer's), and QA's fence line's halfway point
  ("30.00000, -97.99500 · From North fence, since the photo has no
  location"); a photo with its own GPS keeps it.
- *NFR-8.* A position is asked only for a camera photo without EXIF GPS,
  while adding (S03-15's intake); nothing on the sheet or the viewer
  asks for one.
- *Large text.* The sheet's photo section with three photos at 320 dp
  with 2.0x text, light and dark: nothing overflows, and both guidelines
  pass.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | "Photos" below the notes, "2 photos", thumbnails with badges, "Add photos", the full text, "No photos yet." | `feature_photos_test.dart` AC1 (3); QA's position check | PASS |
| 2 | Each shows while prepared and is saved as soon as ready; "2 photos added"; "this map feature"; closing the sheet still saves | `feature_photos_test.dart` AC2 (2). **But a second pick while the first is prepared, near 20, loses the extra photos with an uncaught `ArgumentError` (D03-172)** | FAIL (D03-172) |
| 3 | The saved viewer; "Include in report" off; "It will be removed from Feeder 4." with the gallery line | `feature_photos_test.dart` AC3 | PASS |
| 4 | Feeder 4's position, the new one after a move, an area's centroid | `feature_photos_test.dart` AC4 (2); QA's fence line | PASS |
| 5 | "Its 2 photos are deleted with it." and the gallery line; one transaction, one `deleted_at`, files kept; entries keep their photos | `feature_photos_test.dart` AC5, `entry_photos_test.dart` (data) S03-17 AC5; QA's refused write and second delete | PASS |
| 6 | The map looks the same with photos | `feature_photos_test.dart` AC6 | PASS |
| 7 | Guidelines in both themes | `feature_photos_test.dart` AC7 (2); QA's 320 dp at 2.0x in both themes | PASS |
| 8 | On a phone | Checklist item 83 | Needs device |

### S03-18 Receipts and other documents on entries and the property

QA read the criteria, the notes, the handoff (its naming change, its
choices and its three conflicting QA tests), `attachments.dart`,
`attachment_service.dart`, `document_repository.dart`'s additions,
`document_providers.dart`, `document_list.dart`,
`documents_section.dart`, `property_documents_section.dart`, the entry
form's and the Entry screen's document code, `EntryService`, S02-5's
`release`, `file_sweep.dart`, `stored_files.dart`, and the developer's
tests in five files.

- *LOG-2, receipts apart from photos.* Receipts are `documents` rows,
  copied through `FileStore` (kind document) by `AttachmentService`, not
  `PhotoIntake`: no display copy, no metadata, no position (the service
  has no location service at all, NFR-8). An entry with 2 photos and a
  receipt photo says "2 photos" and the viewer swipes 2 (the developer's
  test). Q64 both ways (QA): an entry with 20 photos still takes a
  receipt, and one with 10 receipts still offers the gallery 20 photos.
- *PHO-5, property documents.* "Documents" lists the property's
  documents on no entry that aren't plan files, oldest first; new ones
  are "Letter or correspondence"; changes are saved at once (the
  developer's tests).
- *The limits.* Type, then 50 MB, then 10 on an entry or 100 on the
  property, a pick with a message attaching nothing (the developer's
  domain, service and widget tests); a copy found over 50 MB after
  copying is removed. QA: with 10 receipts, an eleventh gives "An entry
  can have up to 10 receipts and documents." and attaches nothing;
  removing one on the form frees its place, and Save stores 10 without
  the removed one.
- *The naming change.* `watchForProperty` keeps S01-6's meaning (every
  live document of the property, plan files and receipts included; only
  tests use it) and the new list is `watchPropertyDocuments` (no entry,
  no plan file). QA's test shows both on one property. QA agrees with
  the change: AC11's `watchForProperty` should read
  `watchPropertyDocuments` (observation 239).
- *S02-5's `release`.* It now returns null for anything but a plan file
  (the developer's test); QA's: a receipt and a property letter are
  left live, with no `changes` row. `setKind` never makes a plan file
  (an `ArgumentError`) and never changes one (null).
- *Kinds and removal on the Entry screen, saved at once.* QA: "File
  options", "Letter or correspondence" stores the kind at once, stamped,
  and the row reads "Letter or correspondence · 1.2 MB"; "Remove" asks
  "It will be removed from this entry.", then soft-deletes at once, and
  the section goes with none left; the entry itself is untouched (its
  `updatedAt` kept). The criteria don't say how the Entry screen saves;
  QA agrees with saving at once, as Property details does
  (observation 239).
- *AC12's sweep.* A receipt's or property document's file goes 30 days
  after its row's delete (`isPastRetention`): QA's letter at exactly 30
  days is kept, at 30 days and 1 s deleted. Under S03-23's rule that
  only the path built from the ids is ever deleted, QA's receipts
  deleted 31 days ago whose `local_path` names the database, a file
  outside the app folder, or another live receipt's file: the sweep
  deletes only their own `documents/<propertyId>/<id>.pdf`; the database,
  the outside file and the live receipt stay.
- *The three QA tests updated at the merge.* QA agrees with each and
  they still test what S03-23 needs. `stored_files_qa_test.dart`'s old
  database: the plan files v0.1.0 and v0.2.0 left, linked, live or
  deleted, all keep their files; only the released plan file, the old
  stray and now the receipt, letter and other document deleted on
  2025-07-01 (past 30 days) go; the database and a young stray stay; a
  second sweep deletes nothing. Those three kinds never existed before
  S03-18, so nothing real is lost, and QA's hostile `local_path` probe
  above covers what the old version of the test guarded (only the
  built path). `addAttached`'s `local_path` write is a write of the
  built path or `''`, still never read (the allowlist's regex matches
  exactly that line). `file_sweep_links_qa_test.dart`: the receipt is
  deleted through `RowWriter`, then its `deleted_at` moved to 29 days
  before the sweep, so it stays a sentinel that must survive the
  release and the sweep; the test still checks that `release` goes
  through the write path and the sweep deletes only the released plan
  file. One nit: the old-database test's name still says "deletes only
  the released plan file and the old stray" (observation 238).
- *`file_states` of receipts and documents* aren't brought in line with
  the files: after AC12's sweep deletes a receipt's file, its row still
  says `has_original` true and `upload_state` `queued` (QA's skipped
  test fails with `--run-skipped`). Yes, a criterion is missing:
  observation 230.
- *Large text.* The Entry screen with a long receipt name at 320 dp,
  2.0x, both themes, passes. Property details' "Documents" section
  passes too, but **"Remove <file name>?" with a long name runs off the
  screen at 2.0x** (D03-174).

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | "Receipts and documents" below "Photos" with "Add receipt photo" and "Attach files"; rows: name, "Receipt · 1.2 MB", thumbnail or icon, "File options" | `entry_documents_test.dart` (widget) AC1, AC2 (2), `attachments_test.dart` AC1 (3) | PASS |
| 2 | Kept as picked through `FileStore` at `documents/<propertyId>/<id>.<ext>` with its hash; a `receipt` row with type and size, `log_entry_id` in the entry's transaction; a camera photo "Receipt 2026-03-14 1542.jpg", also in the gallery, `gallery_copy` in `file_states`, AC16's messages; no metadata, no position | `attachment_service_test.dart` AC2 (5), `entry_documents_test.dart` (data) AC2 (2), `attachments_test.dart` AC2 | PASS |
| 3 | "File options": the kinds checked, "Remove" with its texts and the gallery line; on the form, with Save | `entry_documents_test.dart` AC3 (2), `entry_documents_test.dart` (data) AC3; QA's Entry screen, saved at once | PASS |
| 4 | 50 MB, 10 on an entry (nothing from that pick), unknown types; Q64 | `attachments_test.dart` AC4 (4), `attachment_service_test.dart` AC4 (3), `entry_documents_test.dart` AC4 (widget, data); QA's Q64 both ways and the freed place | PASS |
| 5 | The Entry screen lists them; opens through `DocumentOpener`, S02-10 AC7's message; hidden with none | `entry_documents_test.dart` AC5 (2) | PASS |
| 6 | "2 photos"; the receipt only under "Receipts and documents" | `entry_documents_test.dart` AC6 | PASS |
| 7 | "Its 3 photos and 2 files are deleted with it.", "Its 1 file …", the gallery line counting receipts; one transaction, one `deleted_at`, files kept | `entry_documents_test.dart` AC7 (2, widget), (1, data), `attachments_test.dart` AC7; QA's Undo from the list and refused writes | PASS |
| 8 | AC5's dialog counts files; the gallery sentence covers camera receipts; Discard deletes the app's copies | `entry_documents_test.dart` AC8, `attachment_service_test.dart` AC8, `attachments_test.dart` AC8. **But with Save waiting for a photo, Discard deletes the receipt's copy and the receipt is saved anyway (D03-170)** | FAIL (D03-170) |
| 9 | Property details' "Documents": the list, "Add document" with three rows, letters, saved at once, "It will be removed from Hilltop Ranch.", the empty text | `property_documents_test.dart` AC9 (5) | PASS |
| 10 | 100 on the property; 50 MB each | `attachments_test.dart` AC10, `entry_documents_test.dart` (data) AC10, `property_documents_test.dart` AC10 | PASS |
| 11 | `DocumentRepository`: the two lists without deleted ones, stamps, another property's entry refused, a deleted entry allowed, `release` never touches them | `entry_documents_test.dart` (data) AC11 (4); QA's naming, `release` and `setKind` probes | PASS |
| 12 | The sweep: receipts' and property documents' files 30 days after the delete; plan files keep S02-5's rules | `entry_documents_test.dart` (data) AC12 (2), `file_sweep_test.dart`, the three updated QA tests; QA's 30-day edge and hostile `local_path`s | PASS |
| 13 | Both sections pass the guidelines in both themes | `entry_documents_test.dart` AC13 (2), `property_documents_test.dart` AC13 (2); QA's 320 dp at 2.0x, both themes. **But the remove dialog with a long name runs off the screen at 2.0x (D03-174)** | FAIL (D03-174) |
| 14 | On a phone | Checklist item 84 | Needs device |

### D03-174: "Remove <file name>?" runs off the screen with large text

- **Story:** S03-18 (AC3 and AC9's dialog, checked under AC13 with the
  coordinator's large-text check); `core/widgets/documents_section.dart`,
  `_confirmRemove`: an `AlertDialog` whose title is "Remove <file
  name>?", not scrollable. **Severity:** minor: with large text and a
  long name the dialog's text and its buttons are cut off, so "Remove"
  can't be reached (tapping outside still cancels).
- **Steps:** QA's `entry_documents_round12b_qa_test.dart`, "QA S03-18
  AC13: Property details' "Documents" at 320 dp with 2.0x text …" (light
  and dark; skipped, both fail with `--run-skipped`). Property details
  at 320 dp with 2.0x text; a letter named "Letter from the Llano County
  appraisal district about the 2026 wildlife valuation.pdf"; "File
  options", "Remove". The section itself, its menu and both guidelines
  pass.
- **Expected:** the dialog fits or scrolls, and "Cancel" and "Remove"
  can be reached, at every text size.
- **Actual:** "A RenderFlex overflowed by 1072 pixels on the bottom."
  QA's one-off probe of the same section at 320 dp (a receipt with a
  gallery copy, so with the gallery line): a 12-character name fits at
  every size; a 25-character one ("Llano CAD letter 2026.pdf")
  overflows at 2.0x (176 px); a 57-character one at 1.3x (39 px), 1.5x
  (216 px) and 2.0x (688 px). The same dialog is used on the entry form
  and the Entry screen.
- **Fix idea:** `AlertDialog(scrollable: true, …)`, or a fixed title
  ("Remove this file?") with the name in the scrolling content.

### Owner's device checklist, added for S03-15 to S03-18

From the developers' checklists (S03-15 AC12 with AC14's follow-up,
S03-16 AC15, S03-17 AC8, S03-18 AC14) and what only a phone shows.
Round 11a used 50 to 60; 61 to 80 are left to the other rounds.

81. **S03-15 AC14 on Android 9 or later (O21), from the gallery:** (1) a
    JPEG with a date and GPS: the stored photo (`adb shell run-as`, or
    the viewer) has its EXIF date, `taken_at_source` `exif`, and its
    position, `location_source` `exif`, upright; (2) a HEIC with a date
    and GPS: the same, and record whether a display copy is made and
    whether it is upright (observation 232); (3) a JPEG with neither (a
    screenshot): "Date taken unknown" and no position of its own. Record
    whether the photo picker removed the GPS (Q66): if it did, 1 and 2
    have no position although the file had one. And a portrait camera
    photo (Orientation 6): the row says 4032 × 3024 (or the phone's
    size) with orientation 6, and the copy is upright at 1536 × 2048
    (D03-150, with item 55).
82. **S03-16 AC15:** airplane mode; log an entry with two camera photos
    and one gallery photo; set a caption on one, turn "Include in
    report" off on another; from the Entry screen delete a third;
    force-stop and reopen: the entry has its two photos with that
    caption and setting, and both camera photos are in the gallery's
    "Wildlife Plan Tracker" album, the deleted one included. Swiping and
    pinch zoom work one-handed; saving with photos feels as quick as
    without (NFR-3). Indoors, a camera photo while the GPS searches:
    "Saving photos…" until the fix or 30 s (once D03-170 is fixed, try
    Back there too).
83. **S03-17 AC8:** airplane mode, location on, the camera app's
    location tagging off: a photo taken from a feeder's sheet gets the
    phone's GPS position and is in the album; a gallery photo without a
    location shows the feeder's position; after a force-stop and
    reopen, both are on the feeder. Close the sheet while a photo is
    being prepared: it is still added.
84. **S03-18 AC14:** airplane mode; photograph a receipt for an entry,
    attach a PDF receipt from Downloads, add a letter to the property
    from Property details; open each from its row; force-stop and
    reopen: all three are there with their kinds, each opens in another
    app, and the receipt photo is in the album as "Receipt <date>
    <time>.jpg". Take two receipt photos in the same minute and record
    the gallery's names (observation 234). Record the name a receipt
    picked from the gallery gets (the picker's file name).

### Observations (round 12b; not defects)

230. **A criterion is missing for receipts' and documents' `file_states`**
     (S03-18, for the analyst; the coordinator's question). S03-15 AC10
     brings each photo's `file_states` row in line with the files there,
     so a restored database or a swept file never claims a file the
     phone doesn't have; nothing does that for kind `document`. After
     AC12's sweep deletes a receipt's file, its row still says
     `has_original` true and `upload_state` `queued`; a database restored
     from another phone or a backup without some files says the same.
     Nothing reads those columns for documents yet (only `gallery_copy`,
     for the dialogs), so no screen is wrong today, but Sprint 4's upload
     queue would try to upload files that aren't there (F3). QA's skipped
     test in `entry_files_round12b_qa_test.dart` states the wanted
     behaviour; it could be an S03-32 criterion: "the sweep also brings
     each document's `file_states` row in line, as S03-15 AC10 does for
     photos" (plan files have no `file_states` rows today).
231. **Documents of a type this version doesn't know** (for the
     architect; low, D16 and O15). Observation 196's gap, for documents:
     `Document.fileKey` (`storedDocumentExtension`) is null when neither
     the name's extension nor the MIME type is one this version lists, so
     a newer version's attachment (an `.xlsx`, say) arriving by sync is an
     unnamed file and is swept after a day. Today a restore refuses such
     a file (`FileKey.tryParse`) and there is no sync. Naming every file
     `documents/<propertyId>/<rowId>.*` of a row, as the photo stems do,
     would close it before v1.0.
232. **A HEIC whose size only the engine knows gets no display copy**
     (S03-15 AC6; low). The copy is asked for only when the stored size
     is known (`size != null`), from the header (JPEG and PNG only) or
     EXIF's `PixelXDimension`. If a phone's HEIC has no
     `PixelXDimension` but Android's decoder reads it (Flutter's engine
     decodes HEIF through `ImageDecoder` on Android 9+), `readUpright`
     knows its size but no copy is made: the thumbnail and viewer decode
     the original each time (AC10's fallback), or show "Preview not
     available on this phone" where that fails. Item 81 records whether
     it happens; if it does, the upright size and the EXIF orientation
     give the stored size too.
233. **"Photos you took are still in the phone's gallery." when saving
     there failed** (S03-16 AC5, S03-18 AC8; for the analyst, low). The
     dialog adds it for any camera photo or receipt, as the criteria say,
     including one whose gallery copy failed (S03-15 AC16), for which it
     isn't true. Saying it only when a copy was saved would match the
     viewer's "Not in the phone's gallery".
234. **Two camera receipts in the same minute get the same name**
     (S03-18 AC2; trivial). "Receipt 2026-03-14 1542.jpg" has no seconds,
     and the receipts don't get S03-15 AC15's `_2`, `_3` for names this
     app run used, so both rows have the same file name and the gallery
     (gal on 7 to 10, MediaStore on 11+) makes the second unique its own
     way (Q114). Nothing is lost; item 84 records the names.
235. **Typing while "Saving photos…"** (S03-16 AC2; low, from reading
     `_validateAndSave`). The form's values are read and checked before
     the wait, so a field changed during the wait (up to 30 s with a GPS
     fix) isn't saved and nothing says so. Reading the values after the
     wait (and checking again) would keep the edit.
236. **No message if a change on the Entry screen or Property details
     fails** (S03-18; trivial). `onKindChanged` and `onRemove` there call
     `setKind` and `softDelete` without awaiting or catching, so a failed
     write shows nothing (and an `Error` would be uncaught). The viewer
     has `photoChangeFailedMessage` for the same case. There is no Undo
     after "Remove" either; the criteria ask for none.
237. **Unused code** (trivial). `FormPhotoList.addPrepared` and
     `PhotoRepository.existingOn` have no caller in `lib/`.
238. **The old-database test's name** (QA's own test; trivial).
     `stored_files_qa_test.dart`'s "… the sweep deletes only the released
     plan file and the old stray, never a file a row names" now also
     deletes the receipts, letters and other documents deleted on
     2025-07-01; its name could add "and documents deleted more than 30
     days ago".
239. **The developers' choices** (QA's view). S03-16: "Discard 1 new
     photo?" and "It hasn't been saved with the entry." for one photo:
     agree; the count leaving out photos being prepared: agree for "3
     photos", not for the discard dialog (D03-173); the viewer closing
     after the last photo with "Photo deleted" under it: agree. S03-17:
     "Photos" after S03-10's buttons, still below the notes: agree;
     photos only from a saved feature's sheet: agree (the notes say so).
     S03-18: `watchPropertyDocuments` for AC11's list, with
     `watchForProperty` keeping S01-6's meaning: agree, AC11's text
     should follow; one receipt photo per pick, "<name> couldn't be
     attached.", the 48 dp thumbnail: agree; the Entry screen saving a
     kind or a removal at once, as Property details does: agree.
240. **D03-150 and observation 196 closed** (S03-15). Round 11a's two
     D03-150 tests pass unskipped; QA's probes this round pass.

### Sprint 3 status after round 12b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-15 | Done | None. AC12 and AC18 need a phone (items 55 to 60 and 81). |
| S03-16 | Failed QA | D03-170 (major); D03-171, D03-172, D03-173 (minor). AC15 needs a phone (item 82). |
| S03-17 | Failed QA | D03-172 (minor). AC8 needs a phone (item 83). |
| S03-18 | Failed QA | D03-170 (major); D03-174 (minor). AC14 needs a phone (item 84). |

## Round 13a: S03-13 and S03-28

Round 13a, on 2026-12-02, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 1d1b522` ("Merge Sprint 3 QA
round 12b"): `sprint-03` with the developer's `9f8ecde` (S03-13 and
S03-28, merged as `e929154`) and QA rounds 12a and 12b. Two developers
are working at the same time (photo defects and S03-19; a map surface
defect, S03-29 batch 2 and S03-32); none of that is checked here. This
round's defects start at D03-180, its observations at 250 and its
device checklist items at 90.

The first QA agent stopped part-way (the account's usage limit), with
its tests and this section saved as the WIP commit `d7b4213`. A second
QA agent finished the round the same day from that commit, in a fresh
worktree on `1d1b522` (after `build_runner`): it reproduced D03-180
(the skipped test fails with `--run-skipped`), re-read the code behind
it, re-measured observation 252's banner shares with a throwaway test
(the same figures), added `hidden_features_surface_round13a_qa_test.dart`
(4 tests: a tap where a hidden feature would be, on the real surface),
replaced a check in the 8-point-types legend test that couldn't fail
(it now checks each point type's row and icon and each activity's row),
recorded the owner's answer to Q120 (O23), and ran analyze and the
suite.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-13 Filters and the map legend | 9 | 8 | 0 | 1 (AC9, item 90) | Done |
| S03-28 Save a property's imagery for use with no signal | 7 | 5 | 1 (AC3: D03-180) | 1 (AC7, items 91 and 92) | Failed QA (D03-180, major) |

**S03-13 is Done.** Each filter dimension, their combinations, "Show
everything", the bar and its "Clear", persistence per property through
`MapFilterStore`, the legend, AC5's snackbar and the colours work as
specified, including for a type this version doesn't know (D16, D17)
and a shape it can't read. The open questions are the analyst's:
QA's view on Q121 is that "Show" should also set "Any year"
(observation 250), and on Q122 that the card should show only for a
property with nothing on the map (observation 251). The legend's
layout trade-off (the offline banner a scroll away on a 320 dp phone at
large text) is acceptable (observation 252).

**S03-28 works as specified except for one major defect: a tile the
store can't write (a full disk) is counted as saved** (D03-180), so a
save on a full phone ends with "Imagery saved for offline use" and
nothing on the phone. Everything else QA probed holds: the plan's
levels and limits, 2 workers, "Stop", a dropped connection, error and
portal pages, held tiles (of any age) not fetched again, the same
request and user agent as a viewed tile, one save at a time that
outlives the screen, "Clear saved imagery" disabled while saving, the
end messages after leaving the screen, the banner's new text, and no
network in any test. Q120 is no longer open: the owner chose to ship
S03-28 as built (O23, 2026-12-02).

### Results of analyze and test (round 13a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, with QA's
tests (the second pass's runs, one at a time):

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | only QA's test files and the two docs (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `TZ=UTC flutter test` | 4,792 passed, 24 skipped, 0 failed (23 min 52 s) |
| `TZ=America/Chicago flutter test` | 4,801 passed, 15 skipped, 0 failed (25 min 3 s) |
| QA's 5 round 13a files in Central time, on their own (to confirm the edited legend test there) | 50 passed, 1 skipped, 0 failed |
| D03-180's test with `--run-skipped` | fails as described below |

Both full runs count 4,816 tests; the skips differ by the zone twins.
The one new skip is D03-180's.

QA added 51 tests in 5 files: 50 pass and 1 is skipped for D03-180. It
fails with `--run-skipped` today ("Expected: (bytes: 400, failed: 9,
fetched: 4); Actual: (bytes: 1300, failed: 0, fetched: 13)") and should
pass once D03-180 is fixed. None depends on the host's zone.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/map/imagery_round13a_qa_test.dart` | 17 (1 skipped: D03-180) | S03-28 AC2: a plan of exactly the limit and one under, the architect's 1,262-acre property, an 825,000-acre ranch and all of Texas, a hole and a repeated tract, every tile in range. AC3: the connection dropping after 5 tiles, then saving again; 503, 429 and 500 with an image type, an HTML page, an empty image and no content type; a request that never answers; a full disk (D03-180); a saved and a viewed tile's requests and files compared; the map and a save asking for the same tile at once; a 400-day-old tile held; a zero-byte leftover fetched again; "Stop" before the first request; progress only going up. O13: the cap's trim after a save. AC5: one save at a time, and a downloader that throws |
| `app/test/features/properties/save_imagery_round13a_qa_test.dart` | 7 | S03-28 AC4, AC5: a save ending while another property's details show (no message there; "Clear saved imagery" disabled while it runs), its message once on its own property; "Stop" then leaving and returning; "4,999 of 5,000" and "1 tile". AC4, AC6: the large-property dialog and the saving section on 320 dp at 1.3x and 2.0x, light and dark |
| `app/test/features/map/map_filters_round13a_qa_test.dart` | 11 | S03-13: an unknown point type and an unreadable shape in the filters, the bar and the legend (D16, D17); a stored filter naming unknown values; year, activity and type combined, and "Show everything"; Dec 31 and Jan 1, and a deleted entry; a stored year the list no longer offers; "Showing 0 of 1 feature"; "Show" with a year set (Q121, as built); everything hidden with no boundary (Q122, as built); the legend while a line is drawn; every point type (its row and icon) and every activity in the legend at 2.0x on 320 dp; a wider AC7 scan (Material colour names and `Color.fromARGB` channels) |
| `app/test/features/map/legend_layout_round13a_qa_test.dart` | 12 | S03-13 AC2, AC6 offline with the real surface and Roboto, on 320 × 568 and 360 × 740 dp at 1.0x, 1.3x and 2.0x in both themes: the filter bar and "Close legend" whole, the legend over 48 dp, and the banner back on closing the legend. QA measured the banner's share here (observation 252) |
| `app/test/core/map/hidden_features_surface_round13a_qa_test.dart` (second pass) | 4 | S03-13 AC5 on the real surface: with Supplemental food, the Feeder type or "No activity" hidden, or year 2026, a tap where a hidden feature would be is a tap on the map, and the features on show still open |

### S03-13 Filters and the map legend

QA read the criteria, the notes, the handoff and its four decisions,
then `map_filter.dart`, `map_legend.dart`, `filters_sheet.dart`,
`legend_card.dart`, `map_data.dart`, the map screen's diff (the AppBar
actions, `_announceAdded`, `_FilterBar`, `_MapOverlays`'
`bottomCardYields` and `_CardsColumn`), `feature_form_screen.dart`'s
`NewFeatureSaved`, `buildMapScene`, `selectableYearsProvider`, and the
developer's 15 unit tests, 22 widget tests and 24 layout cases.

- *Each dimension.* Activities are `FilterChip`s in the enum's order,
  then "No activity"; types are grouped under "Points", "Lines" (with
  "Other line") and "Areas" by each type's kind; years are "Any year"
  then `selectableYearsProvider`'s list (S01-4's, the same as the year
  button), plus a stored year the list no longer offers (QA: 2019 with
  a 2025 plan shows, selected, and "Any year" clears it). A feature
  shows only when its activity, its type and (with a year) a live entry
  linked to it all pass. QA's combination: year 2026 with four linked
  features, then Feeder hidden, then Census, then "No activity": 4, 3,
  2 and 1 shown, "Showing 1 of 12 features"; "Show everything" clears
  all four, the year included. Dec 31, 2025 counts for 2025 and Jan 1,
  2026 for 2026; soft-deleting the 2026 entry hides its feeder at once
  ("Showing 0 of 12 features").
- *Persistence.* Each tap saves the whole filter through
  `MapFilterStore` (S03-7 AC7), and the map reads it back through
  `mapFilterProvider`, so the sheet, the bar's "Clear", "Show" and a
  restart all go one way. A stored filter naming an activity or a type
  this version doesn't know, or with a year as text, loads without them
  and never throws; text that isn't a filter loads the default.
- *Unknown types and shapes (D16, D17).* A stored type "windmill" (a
  point) reads as "Other point", is drawn, is listed in the legend as
  "Other point", and its chip hides it; its stored type stays
  "windmill". A food plot stored as a GeoJSON "Circle" is neither drawn,
  counted ("Showing 1 of 2 features", not "of 3") nor listed.
- *Hidden features can't be tapped.* `buildMapScene` and the counts use
  the same `visibleFeatures`, so a hidden feature isn't in the scene and
  the surface (S03-8 AC3) has nothing of it to report. QA's second pass
  checked this on the real surface (flutter_map with a fake tile source):
  a food plot, a feeder and a gate are each tapped where they are drawn
  with nothing hidden (each names its feature), then with Supplemental
  food hidden, the Feeder type hidden, "No activity" hidden and year
  2026 (only the gate has 2026 work): a tap on each hidden one's spot is
  a plain tap on the map, and the ones on show still open. The camera
  target counts only the visible ones (the developer's test). Opening a
  hidden feature from an entry's "Location on map" still opens its
  sheet (S03-10 AC9) over a map that doesn't draw it (observation 254).
- *AC5's snackbar.* The form now returns the stored feature, and the
  screen asks `visibleFeatures` about it with the current filter and
  years. "Show" re-reads the stored filter and shows the activity (or
  "No activity") and the type. With a year set, a new feature has no
  entries, so after "Show" it stays hidden and the bar still counts it
  (QA's test pins this, as built; observation 250).
- *The legend.* Activities with a visible feature in order, "No
  activity", the point types on show, "Property boundary" with the
  dashed line on a dark band; "Nothing to show…" only when no feature
  is on show and there is no boundary (with a boundary and every
  feature hidden it lists the boundary alone, which QA thinks right).
  "Legend" is disabled while a tool's bar shows; the open legend steps
  aside and comes back when the tool ends (QA, drawing a line). With all
  8 point types and 7 activities on a 320 dp phone at 2.0x, the card
  lists each point type's row (with its icon, in the enum's order) and
  each activity's, and "Close legend" stays whole at 48 dp.
- *AC7.* `activityColor` is the only source: the developer's scan finds
  no other file with an activity's colour or the grey as a hex number,
  and QA's wider scan finds no Material name equal to one
  (`Colors.lightGreenAccent[400]`, `Colors.grey`, …) and no
  `Color.fromARGB` with their channels. The other users of the colours
  (`feature_badge.dart`, the form's `_Swatch`, the scenes) call
  `activityColor`.
- *Layout, `bottomCardYields`.* With the legend open the status cards
  (the filter bar first, then the offline banner) keep their full
  height first, and the legend keeps at least 96 dp. QA measured the
  banner's share offline with the real surface: on 320 × 568 dp it is
  106 of 152 dp at 1.0x, 46 of 240 at 1.3x and **18 of 552 at 2.0x**;
  on 360 × 740 dp it is whole at 1.0x and 1.3x and 212 of 432 at 2.0x.
  The filter bar and "Close legend" are whole in every case, nothing
  overflows or covers the credit (the developer's 24 cases), and
  closing the legend gives the banner its D03-111 share back (122 dp at
  2.0x on 320 dp; 150 at 1.3x). The second pass re-measured every
  case with a throwaway test and got the same figures (on 360 × 740 dp,
  the banner is 132 and 214 dp, whole, at 1.0x and 1.3x). QA's
  judgement is in observation 252: acceptable.
- *Large text, themes, targets.* The developer's tests run both
  guidelines on the sheet (scrolled to both ends), the legend and the
  bar in both themes, and check every chip at 48 dp within 320 dp at
  2.0x in both themes; QA's 12 layout cases add 1.0x and 1.3x.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | The "Filters" sheet: activities with colours and "No activity", types by kind with icons, the years with the helper, "Show everything"; changes apply at once | `map_filters_test.dart` AC1 (3), `map_legend_test.dart` AC1 (5); QA's combination, stored year, unknown type | PASS |
| 2 | "Showing 8 of 12 features" with "Clear"; no bar with nothing hidden | `map_filters_test.dart` AC2 (2), `map_legend_test.dart` AC2 (3); QA's "0 of 1 feature", an unreadable shape not counted | PASS |
| 3 | The year from the links: a 2025-only feeder hidden, shown after "Log work here"; one entry, two feeders; unlinking; a gate with "No activity" | `map_filters_test.dart` AC3 (2); QA's Dec 31 and Jan 1, a deleted entry | PASS |
| 4 | Filters per property, restored on switching back and on restart | `map_filters_test.dart` AC4; QA's stored filter with unknown names | PASS |
| 5 | Hidden features not tappable; the camera counts the visible ones; "Feeder 4 added. Your filters hide it." with "Show" | `map_filters_test.dart` AC5 (3), `map_legend_test.dart` AC5 (3); reading `buildMapScene`; QA's 4 real-surface tap tests (`hidden_features_surface_round13a_qa_test.dart`); QA's Q121 test (as built) | PASS |
| 6 | The legend: activities, "No activity", point types, the boundary; "Close legend"; "Nothing to show…" | `map_filters_test.dart` AC6 (2), `map_legend_test.dart` AC6 (3); QA's unknown type, boundary only, a tool running, 8 point types at 2.0x | PASS |
| 7 | Every activity colour, and the grey, from `activityColor` | `map_legend_test.dart` AC7, `map_filters_test.dart` AC7; QA's wider scan | PASS |
| 8 | The sheet and the legend pass both guidelines in both themes | `map_filters_test.dart` AC8 (6), `map_overlays_layout_test.dart` (24); QA's 12 layout cases | PASS |
| 9 | In sunlight: colours told apart, the legend readable | Checklist item 90 | Needs device |

### S03-28 Save a property's imagery for use with no signal

QA read the criteria, the notes, the handoff with its AC1 record and
five decisions, Q102 and Q120, then `tile_math.dart`,
`imagery_downloader.dart`, `imagery_saver.dart`,
`saved_imagery_section.dart`, `tile_store.dart`'s diff (`holds`,
`fetchAndStore`) with its `_fetch`, `_download` and `_write`,
`map_providers.dart`'s moved `mapBoundaryProvider`, the texts, and the
developer's 11 plan, 8 downloader and 17 widget tests.

- *AC1.* The handoff records three sources with their links, the date
  (2026-12-02) and the words found (none on bulk, offline or rates;
  `exportTilesAllowed: true`, `maxExportTilesCount: 100000`), and the
  six usgs.gov and nationalmap.gov pages the proxy refused. The main
  session confirmed the two service settings and the credit
  ("USDA, USGS The National Map: Orthoimagery", which begins
  `base_layer.json`'s `attribution`). The owner answered Q120 on
  2026-12-02 (O23): ship S03-28 as built (up to 5,000 tiles at zoom 10
  to 16, 2 requests at a time, only when the user asks); the policy
  pages may be read later, and if USGS discourages saving, the button
  goes with no data change. So AC1's record is complete as far as it
  could go, and the owner has decided on the rest: PASS.
- *The plan (AC2).* Web Mercator columns and rows, each part's bounds
  (a hole changes nothing; a repeated tract adds nothing), zoom 10 to
  the layer's `maxNativeZoom` (16), and the deepest levels dropped until
  the plan fits 5,000. QA: a plan of exactly the limit keeps every
  level, and one tile under drops zoom 16 (21 tiles to 12); the
  architect's 1,262-acre square plans 10 to 16 in under 100 tiles; an
  825,000-acre ranch drops zoom 16 only; all of Texas plans zoom 10
  only; every tile is in range, shallowest first. The three limits are
  named constants.
- *Workers and "Stop" (AC3).* The missing tiles are listed first by
  `holds` (a stat, no request), then 2 workers take them in turn; each
  checks "Stop" before its next request. QA: "Stop" before the first
  request asks nothing; a plan already stored asks nothing and isn't
  "stopped"; progress only goes up and ends at the total, with stored,
  fetched and failed adding up to it.
- *Failures midway.* The connection dropping after 5 tiles: 8 failed and
  counted, the save ends (not stopped), the 5 stay, and saving again
  asks for the 8 only. 503, 429, 500 (even with an image type), an HTML
  portal page, an empty image and a response with no content type each
  fail, are counted and store nothing, with no temporary files left. A
  request that never answers fails at the store's timeout while the
  other worker goes on. **A full disk is counted as saved (D03-180).**
- *Tiles already held.* A stored tile is held whatever its age: 400
  days on, a save asks nothing and leaves the bytes as they were (only
  viewing refreshes a stale tile). A zero-byte leftover isn't held and
  is fetched again.
- *The same fetch path (D20, O13).* `fetchAndStore` goes through the
  viewed tile's `_fetch`. QA compared a viewed and a saved tile's
  requests: both `GET`, the same host, no query, no body, and exactly
  one header, `User-Agent: com.wildlifeplantracker.app`; both land in
  `map_tiles/<layer>/<z>/<x>/<y>` and read back through `read`. The map
  and a save asking for the same tile at once make one request.
- *The 500 MB cap (O13).* A save writes into the shared store and
  doesn't check the cap while it runs; the next start-up's `trimToCap`
  removes the least recently used, and saved tiles are stamped used
  when saved. QA: with a 1,500-byte cap, 5 tiles viewed a day earlier
  and 13 saved (1,800 bytes), the trim removes 3 viewed tiles and keeps
  every saved one. A save is at most 5,000 tiles, so on its own it
  stays under 500 MB unless tiles average over 100 kB (Q102: saved
  tiles aren't pinned).
- *One save, outliving the screen (AC5).* `imagerySaverProvider` is
  never auto-disposed; `start` refuses a second save (QA); disposing
  the scope stops the save before its next request (the developer's
  test); a downloader that throws ends the save with the rest counted
  as failed rather than leaving it running (QA). "Clear saved imagery"
  is disabled while any property's save runs (QA, from the other
  property's details), and "Save imagery for offline use" is disabled
  there too.
- *The end messages.* On the property's details as the save ends; if
  the user left, the next time that property's details open, once;
  never on another property's details (QA); none after "Stop", also
  after leaving and coming back (QA); "1 tile" in the singular (QA).
- *AC4's banner.* `offlineBannerText` reads exactly as AC4 says. The one
  S03-8 test changed is `map_screen_test.dart`'s pin of the wording,
  with a comment; its other assertions (the banner shows; the network
  check asked the tile server only) are unchanged. No other existing
  test changed.
- *No network in tests.* The downloader tests and QA's use `MockClient`
  and a temporary folder; the widget tests override
  `imageryDownloaderProvider` with a fake and use the fake network
  check, tile source and saved imagery.
- *Large text, themes, targets.* The developer's tests run both
  guidelines on the section idle and saving in both themes, and check it
  on 320 dp at 2.0x. QA's add the large-property dialog (with the
  dropped-levels sentence) and the saving section at 1.3x and 2.0x in
  both themes: nothing overflows, "Cancel", "Save", "Stop" and "Clear
  saved imagery" are whole and 48 dp, and the contrast guideline passes.
  (QA's tap-target check at that size caught S03-18's "Add document"
  half scrolled out at the list's edge, which the guideline measures
  clipped; it isn't a defect.)
- *Code review.* No secrets; no network outside the tile store's
  injected client; `tile_math.dart` is pure Dart; `flutter_map` stays in
  `core/map/surface/`; `layers_test.dart` passes.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | USGS's guidance checked first, with links, date and words | The handoff's AC1 record; the main session's check of the service; the owner's answer to Q120 (O23: ship as built) | PASS |
| 2 | `imageryTiles` (9 tiles at zoom 16 for AC5's rectangle) and `imageryPlan` (10 to `maxNativeZoom`, at most 5,000, dropping the deepest) | `tile_math_test.dart` (11); QA's 5 plan probes | PASS |
| 3 | Only missing tiles, through the store; at most 2 open; progress; failures skipped and counted; "Stop"; again fetches only what is missing | `imagery_downloader_test.dart` (8); QA's 10 probes. **But a tile the store can't write (a full disk) is counted as fetched and its bytes as saved (D03-180)** | FAIL (D03-180) |
| 4 | The button, its helper, the offline message, the dialog, "Saving imagery: 420 of 1,700" with "Stop", the end messages, the banner's text | `save_imagery_test.dart` AC4 (8); QA's message tests (3). The end message relies on AC3's counts, so it is wrong after a full disk (D03-180, under AC3) | PASS |
| 5 | It outlives the screen; progress again when reopened; stops when the app closes; never in the background | `save_imagery_test.dart` AC5 (3); QA's one-save and throwing-downloader tests; the app in the background is item 92 | PASS |
| 6 | Both guidelines in both themes | `save_imagery_test.dart` AC6 (6); QA's 4 large-text cases | PASS |
| 7 | On a phone: saved, airplane mode, restart, the imagery at every zoom over the boundary | Checklist items 91 and 92 | Needs device |

### D03-180: a tile the store can't write (a full disk) is counted as saved

- **Story:** S03-28 (AC3, and through it AC4's end message and size
  line); `core/map/tile_store.dart`: `_write` catches the
  `FileSystemException` and returns normally, `_download` then returns
  `TileResult(bytes, TileFetch.succeeded)`, and `fetchAndStore` reports
  the tile's length. **Severity:** major. The story's purpose is
  imagery in the pasture; on a phone short of storage (map design 3.3:
  "a phone full of photos") the save downloads every tile, says
  "Imagery saved for offline use", and the map is blank once there is
  no signal. Until the save ends, "Saved imagery" also grows by bytes
  that were never written.
- **Steps:** QA's `imagery_round13a_qa_test.dart`, "QA S03-28 AC3: a
  tile the store can't write (a full disk) …" (skipped; fails with
  `--run-skipped`). The test puts a file where zoom 16's folder goes, so
  `file.parent.create` throws as a write does on a full disk, and saves
  S03-6 AC5's rectangle at zooms 15 and 16.
- **Expected:** the 9 tiles not stored are counted as failed and add no
  bytes (`failed: 9, fetched: 4, bytesSaved: 400`), and the end message
  is "Imagery saved, except 9 tiles that couldn't be loaded. Try again
  later." (or a message about storage).
- **Actual:** `failed: 0, fetched: 13, bytesSaved: 1300`; `holds` is
  false for all 9 zoom-16 tiles; the message would be "Imagery saved
  for offline use".
- **Fix idea:** let `_write` report whether the tile was stored, and
  have `fetchAndStore` return null when it wasn't (a viewed tile still
  shows this time, as S03-8 wants). Whether a save should then stop at
  the first write failure with a message about storage, rather than
  download the rest for nothing, is the analyst's call (observation
  255).

### Owner's device checklist, added for S03-13 and S03-28

From the developers' checklists (S03-13 AC9, S03-28 AC7) and what only
a phone shows. Rounds 12a and 12b used up to 84; 85 to 89 are left to
the other rounds.

90. **S03-13 AC9:** outdoors in sunlight, on the Map tab over imagery
    with features of all 7 activities and one with no activity: each
    activity's colour can be told from the imagery and from the others;
    "Legend" is readable; "Filters" in the light and dark themes: the
    chips' colour discs are readable. On a small phone at the largest
    text, offline with a filter set, open the legend and record whether
    the offline banner's edge above it is noticed (observation 252).
91. **S03-28 AC7:** on Wi-Fi with the boundary drawn: Property details,
    "Save imagery for offline use", to the end; record the tile count,
    the size saved ("Saved imagery" before and after) and the time
    taken. Then airplane mode, force-stop, reopen, and zoom across the
    property from 10 to 16 and on to 19 (overzoom): the imagery shows
    over the whole boundary at every level. Also: "Stop" part-way, then
    save again (the count starts at what was stored, and only the rest
    is fetched); leave Property details while saving and come back
    (the progress shows); let it end on another screen, then open
    Property details (the message shows once).
92. **S03-28 AC5:** start a save and switch to another app for a
    minute, then come back: record whether the count moved meanwhile
    (the save runs while Android keeps the app's process, which AC5
    allows as "while the app is open"); swipe the app away from recents
    during a save, reopen and save again: only the missing tiles are
    fetched. Once D03-180 is fixed, with the phone's storage nearly
    full: the end message counts the tiles that couldn't be saved.

### Observations (round 13a; not defects)

250. **Q121, QA's view: "Show" should also set "Any year"** (S03-13 AC5,
     for the analyst). A new feature never has entries, so with a year
     set it can't show after "Show" as built: the user taps "Show",
     nothing appears, and the bar still counts it. The action's whole
     purpose is to show the feature just added. QA recommends AC5 read
     "…which shows its activity and type again, and sets 'Any year'".
     QA's Q121 test pins today's behaviour and would change with it.
251. **Q122, QA's view: the card only for a property with nothing on the
     map** (S03-13 with S03-8 AC6, for the analyst). With every feature
     hidden and no boundary, "Put your property on the map" invites the
     user to add what they already have, and its "Add a point" competes
     with the bar's "Clear", which is the real answer. QA agrees with
     Q122's alternative: the card only when the property has no feature
     with a readable shape and no boundary; with everything filtered
     out, leave the camera where it is and let "Showing 0 of 12
     features" with "Clear" (and the legend's "Nothing to show. Change
     your filters to see features.") explain. QA's Q122 test pins
     today's behaviour.
252. **The offline banner a scroll away with the legend open** (S03-13,
     `bottomCardYields`; low, acceptable). On a 320 × 568 dp phone,
     offline with a filter set and the legend open, 46 of the banner's
     240 dp show at 1.3x (its icon and first line) and 18 of 552 dp at
     2.0x (its top edge, no text); on 360 × 740 dp it is whole up to
     1.3x and shows 212 dp at 2.0x. QA finds this acceptable: the user
     opened the legend and closes it with one tap (the banner then gets
     D03-111's share back); the blank imagery and the bar still say what
     matters; and on that screen something must give, since the bar
     (160 dp at 2.0x), D03-111's 120 dp of banner and the legend's 96 dp
     don't all fit. Round 12a accepted the same under "Finding your
     position…" (observation 218). Item 90 checks it on a phone. If the
     analyst wants more, the cheapest change is to keep the banner's
     first line in view, as D03-111 does, and let the legend scroll in
     what is left.
253. **The developers' choices** (QA's view). S03-13: the scene as the
     one rule for taps: agree (a second check would only repeat it);
     the bar only when the filter hides one of this property's
     features: agree; the legend stepping aside while a tool runs, with
     "Legend" disabled: agree; "Clear" on its own line when it doesn't
     fit: agree. S03-28: the message on the property's own details,
     later if the user left: agree; another property's details with no
     progress and the button disabled: agree; the dialog's count
     including tiles already stored: agree (it is the plan's, as AC4
     says); "This property is too large to save its imagery.": agree;
     the About text "Map imagery you view is kept on this phone, up to
     500 MB" should read "view or save" at S03-20's next change (for
     the analyst).
254. **A hidden feature opened from an entry** (S03-13 with S03-10 AC9;
     low, for the analyst). "Location on map: Feeder 1" on an entry
     opens the map, centres on the feeder and opens its sheet even when
     the filters hide it, so the sheet sits over an empty spot. The
     developer's AC3 test relies on it (to log work on a hidden feeder).
     A line in the sheet, "Your filters hide this feature.", with
     "Show", would explain it; not needed for v0.3.0.
255. **A save with no connection or no room goes on to the end** (S03-28
     AC3; low, for the analyst). AC3 asks that a failed tile be skipped
     and the rest go on, and that is what happens; but when the
     connection drops (or, after D03-180's fix, the disk is full), every
     remaining tile fails one by one. A fast failure ends in seconds; a
     connection that hangs (a captive portal, a weak signal) takes the
     store's 20 s timeout per tile, 2 at a time: up to about 14 hours
     for 5,000 tiles, with "Stop" the only way out. Stopping after, say,
     20 failures in a row with "Saving stopped: the connection was lost.
     Try again later." (or a storage message) would fit Q102's caution.
     After "Stop", the section also keeps "Saving imagery: n of N" and
     "Stop" until the requests already open finish (up to 20 s), with
     nothing to say "Stop" was taken.
256. **A test's label** (trivial). `map_legend_test.dart`'s "S03-13 AC5:
     the year is kept (Q120)" means Q121.

### Sprint 3 status after round 13a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-13 | Done | None. AC9 needs a phone (item 90). |
| S03-28 | Failed QA | D03-180 (major). AC7 needs a phone (items 91 and 92). |

## Round 13b: round 12b re-checks and S03-19

Round 13b, on 2026-12-02, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard a44229f` (branch
`wip/s03-photo-fixes-s03-19`: `sprint-03`'s `1d1b522` plus the
developer's one commit, "fix D03-170 to D03-174 and observations 230,
231; build S03-19"). The developer stopped at the usage limit before
their report arrived, so their handoff notes and statuses in
`docs/backlog/sprint-03.md` were read as their report. A developer is
finishing D03-160, S03-29 batch 2 and S03-32, and another QA agent round
13a (S03-13, S03-28); neither is checked here. This round's defects start
at D03-190, its observations at 270 and its device checklist items at 100.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-16 Photos on log entries, the Entry screen and the viewer (re-check: D03-170 to D03-173) | 15 | 14 | 0 | 1 (AC15) | Done |
| S03-17 Photos on map features (re-check: D03-172) | 8 | 7 | 0 | 1 (AC8) | Done |
| S03-18 Receipts and other documents on entries and the property (re-check: D03-170, D03-171, D03-174, observations 230 and 231) | 14 | 13 | 0 | 1 (AC14) | Done |
| S03-19 Where each entry was logged, and "Logged on site" | 11 | 8 | 2 (AC2: D03-190, D03-193; AC3: D03-191, D03-192) | 1 (AC10) | Failed QA (D03-190 to D03-193, all minor) |

**S03-16, S03-17 and S03-18 are Done.** Each of round 12b's defects is
fixed, and each of its 10 skipped QA tests now passes, with only `skip:`
changed (QA's `git diff 1d1b522 a44229f` of the four files). D03-170 is
closed by refusing to leave while Save runs and refusing Save once
Discard is chosen. QA tried every order of Save, Back, Discard, "Keep
editing", a refused write and the photos finishing, with a receipt, with
the position still being found and on the edit form: no entry is saved
without its files, and no file of a saved entry is deleted. Observation
230 (S03-18 AC12's dated note) and observation 231 (D16, O15) are closed.

**S03-19 works as specified in nearly every case a test reaches**: one
request per new form and none anywhere else, LOG-1's 4 taps, the fix
stored as the phone gave it with the time of Save, fixes with no accuracy
or out of range stored as none, the status worked out live from the
boundary (its edge, a corner, 22 cm outside, a hole, two parts, an
unreadable boundary, no boundary), late and back-filled entries, and the
Entry screen at 320 dp with 2.0x text in both themes. Four minor defects:
**a fix that comes while Save is still waiting for photos, more than 5
seconds after the tap, is thrown away** although the entry is written
after it came (D03-190); **a restore brings back the other phone's
"already asked" records**, so a restored phone's entry forms never ask
for location (D03-191, the developer's Q130); **the first new entry form
opened with the phone's location off spends the one prompt without
showing it**, so entry forms never ask again (D03-192); and **"Finding
your position…" is wider than the app bar** at normal text sizes on
small and common phones (D03-193).

### Results of analyze and test (round 13b)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean (generated code up to date) |
| `flutter analyze` (with QA's tests) | No issues found! |
| `TZ=UTC flutter test`, the developer's commit before QA's files existed | 4,807 passed, 13 skipped, 0 failed (as the developer's run) |
| QA's four new files and three edited files, `TZ=UTC` | 54 passed, 8 skipped, 0 failed (QA's 29 new tests and the 25 of round 12b's three files) |
| QA's three files with skipped tests, `--run-skipped` | 26 passed, 8 failed: exactly the 8 skipped tests (D03-190, D03-191, D03-192, D03-193 ×4, observation 271) |
| `TZ=America/Chicago flutter test`, with QA's tests | 4,845 passed, 12 skipped, 0 failed |

The UTC full run was made first, before QA's files existed, so QA's
files were then run on their own in UTC; the Central-time run has
everything: 4,857 tests, the UTC run's 4,820 and QA's 37. Apart from
QA's 8, the skips differ between the zones by the zone twins (tests that
run only in Central time, or only outside it), as in earlier rounds, and
include the seed-map writer (`SEED_MAP_BACKUP`). Runs were made one at a time (two `flutter test` processes in
one checkout break each other); a full run took about 27 minutes.

QA added 37 tests in 4 files: 29 pass and 8 are skipped, each for a
defect or an observation, and each fails with `--run-skipped` today. QA
also updated the stale defect comments beside round 12b's unskipped
tests in three files (comments only).

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/log/entry_form_round13b_qa_test.dart` | 14 (1 skipped: observation 271) | D03-170: Back and Discard with photos and a receipt, then Save and a second Back; "Keep editing" then Save; the photos finishing while the dialog is open; a refused write, then Back; Back while "Saving photos…" on the edit form. D03-171: a caption with spaces around the saved one, "Include in report" off and on, then off alone; the kind already checked chosen on the Entry screen. D03-172: a camera photo that fails to prepare frees its place; a feature's sheet closed and opened again. D03-173: prepared, camera and gallery photos and a file. D03-174: "Remove <long name>?" on the Entry screen, and the discard dialog, at 320 dp with 2.0x text in both themes |
| `app/test/features/log/logged_position_round13b_qa_test.dart` | 18 (6 skipped: D03-190, D03-191, D03-193 ×4) | S03-19: the fix against Save's wait for photos (within and after 5 s); Back while "Finding your position…" with a receipt; a refused write, then a second Save; NFR-8 (a form left before the fix; Home, Entries and the Entry screen never ask; one request per form whatever happens on it); the time saved (Q74); the boundary's edge, a corner, 22 cm outside, 100 ft exactly, 30.49 m, 0 m; a hole; an unreadable boundary, then a readable one; a late, back-filled, unplanned entry on site and one too rough at 320 dp with 2.0x text in both themes; the Save labels in the app bar; fixes out of range through `PhoneEntryLocation`; a restore (Q130) |
| `app/test/core/data/entry_location_round13b_qa_test.dart` | 2 (1 skipped: D03-192) | S03-19 AC3 through the real geolocator adapter over a fake platform: location on; location off at the first form |
| `app/test/core/data/file_sweep_documents_round13b_qa_test.dart` | 3 | S03-18 AC12 with observations 230 and 231: a receipt at exactly 30 days and at 30 days and 1 s; a property letter (on no entry) past 30 days, and a second sweep; an unknown-type property letter |

### Re-checks of round 12b's defects and observations

QA read the handoffs under S03-16, S03-17 and S03-18, the diff of
`a44229f` for `entry_form_screen.dart`, `photo_list.dart`,
`document_list.dart`, `add_photos_sheet.dart`, `photo_screening.dart`,
`photo_intake.dart`, `feature_sheet.dart`, `documents_section.dart`,
`file_sweep.dart`, `stored_files.dart` and `photo_repository.dart`, and
the developer's `entry_form_photo_fixes_test.dart`,
`photo_limit_reserved_test.dart` and `file_sweep_documents_test.dart`.

- **D03-170 (major): closed.** The developer refused rather than
  cancelled, and the handoff's reason holds: a cancel flag checked after
  `idle` still leaves a window in which the dialog is open while the
  write starts, so Discard's file deletes could race the transaction.
  Now `_save` sets `_saving` before anything else; while it is set,
  `PopScope.canPop` is false and `_confirmLeave` returns at once, so Back
  does nothing until the save ends (and closes the form) or fails (and
  clears `_saving`). Discard sets `_discarding`, which disables Save and
  makes `_save` return, before it waits for the photos; and the dialog is
  modal, so Save can't be tapped while it is open. QA's probes, with the
  intake held: Back, Discard (2 photos and a receipt), then a tap on the
  disabled Save and a second Back: no second dialog, and when the photos
  finish nothing is saved, all 3 copies are discarded and the form closes
  once (Home is under it); Back, "Keep editing", Save: saved with both
  photos, nothing discarded; the photos finishing while the dialog is
  open, then Discard: both discarded, nothing saved; a refused write (an
  SQLite trigger) after Save waited: "The entry couldn't be saved.", the
  2 photos still on the form, and Back then asks "Discard 2 new photos?"
  again and Discard deletes them; Back while "Saving photos…" on the
  edit form: no dialog, the edit saved with its photo, nothing discarded,
  "Entry updated"; Back twice while "Finding your position…" (S03-19)
  with a new receipt: no dialog, the entry saved with the receipt and the
  fix, nothing discarded. Round 12b's two tests pass unskipped (the
  dialog isn't shown; the entry is saved with its files). Observation 272
  is about Back giving no feedback meanwhile.
- **D03-171: closed.** `FormPhotoList` keeps the saved photos and drops a
  pending caption or setting equal to the saved one;
  `FormDocumentList.setKind` does the same for a kind. QA: the saved
  caption typed again with spaces around it (cleaned to the same) and
  "Include in report" off and on: no "Entry updated", and the photo
  row's `updatedAt` unchanged (with the clock moved on); then "Include in
  report" off alone: "Entry updated", stamped. The receipt's kind (the
  S03-18 status): the developer's test sets "Letter or correspondence"
  and back on the edit form, and nothing is written; QA's: on the Entry
  screen (saved at once), choosing the kind already checked writes
  nothing.
- **D03-172: closed.** `PhotoIntakeTarget.reserved` (the placeholders)
  counts toward the limit in the sheet and in `screenPhotos`; the feature
  sheet passes its `_preparing` and catches `ArgumentError` and
  `StateError`, deleting the files with S03-14 AC9's message. QA: with 19
  saved photos and a camera photo being prepared, "Add photos" says "An
  entry can have up to 20 photos."; when that photo fails to prepare, the
  gallery is offered 1 again, and Save stores 20. A feature's sheet
  closed while 2 are prepared and opened again is offered 2 more; never
  more than 20 are stored and nothing is thrown, but the closed sheet's
  photos are refused with no message (observation 271).
- **D03-173: closed.** With a prepared gallery photo, a camera photo and
  a gallery photo still being prepared, and a file: "Discard 3 new photos
  and 1 file?" with "Photos you took are still in the phone's gallery.";
  Discard deletes all three photos' copies once ready, and the file's.
- **D03-174: closed.** The remove dialog is `scrollable`. QA: on the
  Entry screen at 320 dp with 2.0x text, both themes, a 103-character
  name: nothing overflows, "Remove" is on screen and removes the receipt
  at once. The entry form's discard dialog, now scrollable too, passes the
  same check, and Discard deletes the camera photo's and the file's
  copies. Round 12b's Property details tests and the developer's entry
  form tests pass.
- **Observation 230: closed.** S03-18 AC12's dated note (2026-12-02)
  matches the build: `FileSweep._reconcileDocumentStates` brings each
  document's `file_states` row in line with the files kept, by its stem.
  QA: a receipt deleted exactly 30 days ago keeps its file and its row
  (`has_original`, `queued`); at 30 days and 1 s both follow (no
  original, nothing queued); a property letter (on no entry) past 30
  days the same, and a second sweep deletes and writes nothing (its
  `updatedAt` unchanged). Round 12b's test passes unskipped.
- **Observation 231: closed for the sweep.** `documentStem` names
  `documents/<propertyId>/<rowId>` for every document row whatever its
  type, kept while the row's own rule keeps it. QA: an unknown-type
  property letter (`.dwg`, `application/acad`) keeps its file however
  old, with `has_original`. Backups still leave out a file whose name
  `FileKey.tryParse` doesn't know, photos and documents alike
  (observation 275).

| Story | # | Criterion | Evidence | Result |
| --- | --- | --- | --- | --- |
| S03-16 | 2 | Placeholders while preparing; "Saving photos…" and save when ready; a failed photo dropped | `entry_photos_test.dart` AC2 (2); round 12b's D03-170 and D03-172 tests, unskipped; `entry_form_photo_fixes_test.dart` D03-170 (2), D03-172; QA's 5 D03-170 orders and the failed camera photo | PASS |
| S03-16 | 4 | Only photos change: stamps, "Entry updated"; no change at all as S02-14 AC5 | `entry_photos_test.dart` AC4 (2); round 12b's 2 D03-171 tests, unskipped; the developer's caption test; QA's spaces, off and on, then off alone | PASS |
| S03-16 | 5 | "Discard 3 new photos?", the gallery sentence, Discard deletes, none closes | `entry_photos_test.dart` AC5 (2); round 12b's D03-170 and D03-173 tests, unskipped; the developer's camera test; QA's mixed count and "Keep editing" | PASS |
| S03-16 | 1, 3, 6 to 14 | As in round 12b | Unchanged paths; their tests pass in both runs | PASS |
| S03-16 | 15 | On a phone | Checklist items 82 and 102 | Needs device |
| S03-17 | 2 | Each shows while prepared and is saved when ready; "2 photos added"; closing the sheet still saves | `feature_photos_test.dart` AC2 (2); round 12b's D03-172 test, unskipped; the developer's "feature fills meanwhile". Observation 271 (a reopened sheet) | PASS |
| S03-17 | 1, 3 to 7 | As in round 12b | Unchanged paths; their tests pass | PASS |
| S03-17 | 8 | On a phone | Checklist item 83 | Needs device |
| S03-18 | 3 | "File options", the kinds, "Remove" | Round 12b's tests; the developer's D03-171 kind test; QA's kind on the Entry screen | PASS |
| S03-18 | 8 | AC5's dialog counts files; Discard deletes the copies | `entry_documents_test.dart` AC8; round 12b's D03-170 test, unskipped; QA's D03-170 with a receipt and D03-173's mixed count | PASS |
| S03-18 | 12 | The sweep, and documents' `file_states` (dated 2026-12-02) | `file_sweep_documents_test.dart` (7); round 12b's observation 230 test, unskipped; QA's 3 probes | PASS |
| S03-18 | 13 | Guidelines in both themes | `entry_documents_test.dart` AC13 (2), `property_documents_test.dart` AC13 (2); round 12b's 2 D03-174 tests, unskipped; the developer's 2; QA's Entry screen and discard dialog at 320 dp with 2.0x text, both themes | PASS |
| S03-18 | 1, 2, 4 to 7, 9 to 11 | As in round 12b | Unchanged paths; their tests pass | PASS |
| S03-18 | 14 | On a phone | Checklist item 84 | Needs device |

### S03-19 Where each entry was logged, and "Logged on site"

QA read the criteria, the notes, the handoff (its deviation, its
assumptions and Q130 to Q132), `entry_location.dart`, `logged_site.dart`,
`logged_site_line.dart`, the entry form's and the Entry screen's
changes, `EntryService.add`, `LogEntryRepository.addLogged`, the changes
to `location_service.dart`, the `log_entries` table's checks,
`geolocator_android` 5.2.1's `getCurrentPosition`, and the developer's
35 tests in three files.

- *AC1 and NFR-8.* `entryLocationProvider` is read in one place,
  `_EntryForm.initState`, only when there is no saved entry, and every
  new-entry route (Home, Entries, the Agenda, a notification, "Log work
  here") builds the form at `/log/new` with none; editing is
  `/log/:entryId/edit`. `currentPosition` is called only by the map's own
  "my location" actions, the camera intake and `PhoneEntryLocation`, and
  nothing uses a position stream (QA's grep of `lib/`). QA's probes: Home,
  the Entries list and the Entry screen ask nothing; a new form asks
  once, whatever happens on it (typing, the theme changing, photos and a
  receipt added); a form left before the fix closes at once, and the
  late fix writes and throws nothing; the next new form asks again. The
  platform's request goes on until its fix or its 30 s (observation 270).
- *AC2, saving.* The fix is stored as the phone gave it, never rounded
  (30.0051234, -97.9951234, 8 m), in the entry's transaction. "Finding
  your position…" while it is pending, disabled, at most 5 s from the
  tap. A refused write leaves the form open with Save enabled, and a
  second Save stores the fix that has come meanwhile (one request per
  form). A fix that comes during Save's wait for photos within 5 s of the
  tap is stored; **one that comes later, while Save is still waiting for
  photos, is thrown away** (D03-190). **"Finding your position…"
  overflows the app bar** (D03-193).
- *AC2, observation 102.* `LoggedFix.tryCreate` refuses a missing, NaN,
  infinite or negative accuracy and a latitude or longitude out of range,
  NaN or infinite; ±90 and ±180 with 0 m are kept. Through
  `PhoneEntryLocation`, QA's fixes of 90.0001°, -180.5°, NaN, -1 m and
  infinite metres, and "refused for good", each give no position. The
  table's checks make a part-stored or out-of-range position impossible
  whoever writes it.
- *AC2 (Q74), the time saved.* The form opened at 15:00:00 and Save at
  15:07:30.250 UTC: `created_at` is the moment of Save, to the
  millisecond.
- *AC3 and AC4.* The developer's tests cover the first prompt, a refusal,
  a permission given later through the map, and the map or camera having
  asked; S01-11 AC5's taps save with or without a position. Through the
  real adapter over a fake platform with location on, the first form
  shows the prompt once and records both settings, and the next form asks
  nothing and uses the permission. **But with the phone's location off at
  the first form, the prompt is never shown, then or later** (D03-192),
  **and a restore brings back the other phone's records** (D03-191).
- *AC5.* Only `addLogged` writes the three columns; `update` and
  `EntryFields` can't (the developer's tests); `add` keeps its signature,
  so earlier callers and QA's earlier fakes compile.
- *AC6 and AC7, "Logged on site".* On the rectangle's south edge and at a
  corner: on site; 22 cm outside (29.999998°): "Logged outside the
  property boundary"; 30.48 m (100 ft) exactly: on site, "accurate to
  about 100 ft"; 30.49 m: too rough; 0 m: on site, "about 0 ft". In a hole
  (an inholding): outside; beside it: on site. Two parts (the
  developer's): the second part on site, between them outside. An
  unreadable stored boundary (D16): the no-boundary line and no chip,
  nothing thrown; drawing a readable one puts the entry on site at once
  (Q131: observation 273).
- *O9 and O11.* Several features: a photo without GPS shows the logged
  position; exactly one: the feature's (the developer's test). One tract
  is the owner's case; storage and the rule handle several parts and
  holes.
- *LOG-8, late and back-filled entries.* An unplanned entry for Dec 20,
  2025 logged on site on Mar 14, 2026 shows "Unplanned", "Late" and
  "Logged on site" together; one too rough shows its line. At 320 dp
  with 2.0x text in both themes nothing overflows and both guidelines
  pass. Editing never asks and keeps the position (AC5).
- *AC11 (manual), NFR-8.* QA's search of `lib/` above agrees with the
  developer's: entry forms ask only for a new entry; when the form closes
  the answer is ignored and Save's 5 s timer cancelled. Geolocator's
  platform interface has no way to cancel a `getCurrentPosition`
  (`geolocator_android` cancels only on its own time limit), so the
  phone's request runs on for up to 30 s (observation 270); the notes
  accept this ("If the form closes first, the result is ignored").
- *Large text and targets.* The Entry screen with each status, and a
  late entry with three chips, at 320 dp with 2.0x text in both themes:
  nothing overflows; 48 dp targets and contrast pass (the developer's AC9
  tests and QA's). The form's app bar: D03-193.
- *D10.* `core/platform/location_service.dart` now imports `core/data`
  for its provider (observation 276); `core/domain/map/logged_site.dart`
  imports only `core/domain`; `layers_test.dart` passes.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | A new form, by any route, asks once with a 30 s timeout while the user fills it in; editing never asks | `logged_position_test.dart` (widget) AC1 (2), (data) AC1, AC3; QA's NFR-8 probe and one request per form; QA's read of the routes | PASS |
| 2 | Stored with the entry; "Finding your position…" and at most 5 more seconds; none after a refusal, location off, a timeout or an error; observation 102; `created_at` | `logged_position_test.dart` (widget) AC2 (4), (data) AC2 (2), `logged_fix_test.dart` AC2 (4); QA's fix within 5 s during the photo wait, Back while finding, the refused write, Q74, fixes out of range. **But a fix that comes after 5 s while Save still waits for photos is thrown away (D03-190), and the label overflows the app bar (D03-193)** | FAIL (D03-190, D03-193) |
| 3 | The first new form asks once and records `location.askedForEntries`; never again after a refusal; a later permission used; not after the map or camera | `logged_position_test.dart` (widget) AC3 (2), (data) AC3 (6); QA's adapter test with location on. **But with location off at the first form the prompt is spent unseen (D03-192), and a restored phone never asks (D03-191)** | FAIL (D03-191, D03-192) |
| 4 | S01-11 AC5's taps save, granted or refused; the prompt isn't one of LOG-1's taps | `logged_position_test.dart` "AC1, AC2, AC4" and "AC4" | PASS |
| 5 | Only `add` writes the position; `update` and `EntryFields` can't | `logged_position_test.dart` (data) AC5 (3) | PASS |
| 6 | Each status's line and the chip; two parts | `logged_position_test.dart` AC6 (3), `logged_fix_test.dart` AC6 (3); QA's edge, corner, 22 cm outside, 100 ft, hole, unreadable boundary, late entry | PASS |
| 7 | The line follows the boundary live; never stored | `logged_position_test.dart` AC7; QA's unreadable, then readable, boundary | PASS |
| 8 | Photos without GPS: the logged position with none or several features, the feature with one | `logged_position_test.dart` AC8 | PASS |
| 9 | Guidelines in both themes | `logged_position_test.dart` AC9 (2); QA's 320 dp at 2.0x, both themes | PASS |
| 10 | On a phone: on site, outside, refused, the first prompt, timings | Checklist items 100 and 101 | Needs device |
| 11 | `lib/` searched: only new entries ask, and the request is dropped when the form closes | QA's grep and read (above); observation 270 | PASS |

### D03-190: a fix that comes while Save waits for photos, after 5 seconds, is thrown away

- **Story:** S03-19 (AC2); `features/log/entry_form_screen.dart`,
  `_validateAndSave` and `_PositionWait`. **Severity:** minor: LOG-14's
  evidence is lost for an entry whose photos take more than 5 s to
  prepare (a camera photo indoors can take up to S03-15 AC7's 30 s),
  although the phone found its position before the entry was written.
- **Steps:** QA's `logged_position_round13b_qa_test.dart`, "QA S03-19
  AC2: a fix that has come by the time the entry is written …" (skipped;
  fails with `--run-skipped`). A new entry's form, the position still
  being found; "Add photos", a photo held in preparation; Save ("Saving
  photos…"); the fix comes 10 s after the tap; the photo is ready at
  20 s.
- **Expected:** AC2: "Save waits at most 5 more seconds, then saves the
  entry with the position if it has come": the entry is written at 20 s
  and the fix came at 10 s, so it is stored.
- **Actual:** `logged_latitude` is null. `_startPositionWait` starts the
  5-second `_PositionWait` at the tap, before the wait for photos; it
  completes with null at 5 s, and `loggedPosition = await
  position.future` then replaces `_position`, which the request set at
  10 s.
- **Fix idea:** after the wait, fall back to what has come
  (`await position.future ?? _position`), or start the 5 seconds only
  once the photos are ready.

### D03-191: a restore brings back the other phone's "already asked" records, so entry forms never ask

- **Story:** S03-19 (AC3, AC4), with S03-26 AC6; `SettingKeys` in
  `core/data/repositories/local_settings_repository.dart`. **Severity:**
  minor: on a phone set up from a backup (the usual way to move to a new
  phone), entries record no position, and nothing says so, until the
  user happens to use the map's "my location" or take a camera photo
  without a position. The developer raised it as Q130.
- **Steps:** QA's `logged_position_round13b_qa_test.dart`, "QA S03-19 AC3
  (D03-191): the restore clears the records of the old phone's location
  prompts …" (skipped; fails with `--run-skipped`). On phone A, log an
  entry (the prompt) and use the map's "my location"; export; on a new
  phone B, restore; log an entry.
- **Expected:** AC3: "Given location permission has never been asked for
  [on B], then the first new entry form asks for it once"; AC4: "at most
  once per install".
- **Actual:** no prompt and no position: `location.askedForEntries` and
  `location.permissionAsked` came with A's database, and the restore
  clears only `SettingKeys.clearedByRestore` (`reminders.permissionAsked`
  and `reminders.scheduledAt`), as Q97 does for the reminders' prompt.
- **Fix idea:** add both keys to `clearedByRestore`. QA agrees that the
  two QA tests pinning that list
  (`restore_scheduled_at_round10b_qa_test.dart`,
  `backup_restore_qa_test.dart`) change with it: they pin it so that a
  key describing the phone isn't forgotten, which is this case. Android's
  own backup (O4) is observation 274.

### D03-192: the first new entry form opened with location off spends the one prompt without showing it

- **Story:** S03-19 (AC3); `core/data/entry_location.dart`
  (`PhoneEntryLocation.request`) with S03-9's
  `GeolocatorLocationService.currentPosition`. **Severity:** minor: a
  landowner who keeps location off, or has it off the first time they
  log, never gets the entry form's prompt, and entries record no
  position from then on, with nothing said (AC2), until the map or the
  camera asks.
- **Steps:** QA's `entry_location_round13b_qa_test.dart`, "QA S03-19 AC3
  (D03-192): …" (skipped; fails with `--run-skipped`). A phone that has
  never shown the prompt; location off; open a new entry form (or quick
  add); turn location on; open another.
- **Expected:** the prompt shows once, on the first form at which it can
  show, and the position is recorded.
- **Actual:** no prompt on either form, and no position:
  `location.askedForEntries` is recorded before `currentPosition`, which
  answers `LocationOff` before it reaches `requestPermission`; the next
  form sees `askedForEntries` and only checks `hasPermission`.
  `location.permissionAsked`, which the adapter records just before the
  real prompt, stays unset.
- **Fix idea:** count the entry form's one ask only when the prompt was
  really asked for: rely on the adapter's `location.permissionAsked`
  (recorded just before `requestPermission`, so still at most once even
  if the app is closed with the prompt up), or record `askedForEntries`
  only when the answer isn't `LocationOff`.

### D03-193: "Finding your position…" is wider than the entry form's app bar

- **Story:** S03-19 (AC2's label), and S03-16 AC2's "Saving photos…" at
  200% text; `features/log/entry_form_screen.dart`, the app bar's
  `TextButton`. **Severity:** minor: while Save waits (at most 5 s for
  the position), the label is cut off and the title squeezed; a debug
  build shows the overflow stripes. The button is disabled meanwhile.
- **Steps:** QA's `logged_position_round13b_qa_test.dart`, "QA S03-19 AC2
  (D03-193): on a … dp phone with …x text …" (3, skipped) and "QA S03-16
  AC2 (D03-193, NFR-10): on a 320 dp phone with 2.0x text, "Saving
  photos…" fits the app bar" (skipped); each fails with `--run-skipped`.
  A new entry's form with the position still being found; Save.
- **Expected:** the label fits, at least at the widths and text sizes in
  common use (NFR-10's 200% is Next).
- **Actual:** QA's one-off probe of the form's app bar (the practices
  "Fill feeders" and "Brush management" give the same): "Finding your
  position…" overflows by 14 px at 1.0x on 320 dp; on 360 dp by 19 px at
  1.15x, 64 px at 1.3x and 124 px at 1.5x; on 411 dp by 13 px at 1.3x,
  73 px at 1.5x and 223 px at 2.0x. "Saving photos…" overflows only at
  2.0x, by 89 px on 320 dp and 49 px on 360 dp, and fits on 411 dp.
  "Save" fits everywhere.
- **Fix idea:** keep "Save" as the button's text and show the wait
  another way (a small progress indicator in the button, with the label
  as its tooltip and semantics, or the label in a line under the app
  bar), or let the label shrink (`FittedBox`). S03-16 stays Done: its
  label fits until 200% text, which is NFR-10 (Next), and the same fix
  covers it.

### Owner's device checklist, added for S03-19 and D03-170

100. **S03-19 AC10, on Android 9 or later, location on:** (1) stand
     inside the boundary and log an entry by Home's quick add, once also
     in airplane mode: the Entry screen shows "Logged on site" and the
     line with its accuracy; (2) away from the property: "Logged outside
     the property boundary"; (3) with location permission refused in
     Android's settings: the same taps save and the line reads "Where it
     was logged wasn't recorded"; (4) on a fresh install, the first new
     entry form shows Android's prompt once, and later forms don't.
     Record the time from Save to "Entry saved" with the form opened just
     before Save and with it open for 30 s. Once D03-192 is fixed: on a
     fresh install with location off, open a form, then turn location on
     and open another: the prompt shows then.
101. **NFR-8 (observation 270):** open a new entry form indoors and close
     it at once; note how long Android's location indicator (the status
     bar icon, or the privacy dot on Android 12 and later) stays on. Then
     open Home, the Entries list and an entry: the indicator doesn't come
     on.
102. **D03-170 on a phone (with item 82):** indoors, take a camera photo
     on a new entry (the GPS searching), tap Save ("Saving photos…") and
     press Back several times: nothing happens, then the entry is saved
     with its photo, which opens in the viewer. On another new entry,
     take a photo, press Back at once and choose Discard: no entry, and
     the photo is still in the gallery's "Wildlife Plan Tracker" album.

### Observations (round 13b; not defects)

270. **The phone's GPS runs on after a new form closes** (S03-19 AC11,
     NFR-8; for the analyst, low). The form ignores a late answer and
     cancels its 5-second timer, but geolocator's platform interface has
     no way to cancel `getCurrentPosition`; `geolocator_android` cancels
     only when its own time limit passes. So after a quick add saved in
     a few seconds, or a form left at once, the phone keeps looking for
     up to 30 s unless a fix comes first. NFR-8 says "GPS runs only while
     adding an entry"; the notes accept ignoring the answer. A shorter
     time limit for entry forms (say 15 s) would halve it. Item 101
     records it.
271. **A feature's sheet closed and opened again doesn't count the first
     sheet's photos still being prepared** (S03-17 AC2, a variant of
     D03-172; low). `_preparing` belongs to the sheet, so the reopened
     sheet offers 2 more near the limit. The catch keeps the feature at
     20 and deletes the refused files, but the refused photos were the
     closed sheet's, whose message has nowhere to show: only "2 photos
     added" appears. QA's skipped test states the wanted message; keeping
     the count in `FeatureService` by feature id would close it.
272. **Back does nothing while Save runs, and says nothing** (S03-16,
     S03-19, D03-170's fix; for the analyst, low). It can last up to
     S03-15 AC7's 30 s plus 5 s. QA agrees with refusing (the handoff's
     reason), but a snackbar on Back such as "Saving… The form closes
     when the entry is saved." would show the app hasn't frozen.
273. **Q131: the line for an unreadable boundary** (S03-19 AC6; for the
     analyst). "Draw the property boundary on the map …" asks the user to
     draw what is already there (the map lists it as unreadable, D16).
     QA prefers the handoff's alternative, "Logged at 30.75102,
     -98.67541" alone.
274. **Android's own backup brings the "already asked" records too**
     (D03-191's other path; for the architect, low). O4 keeps Android's
     backup of the database file. Restored on a new phone, it brings all
     of `local_settings`, and `clearedByRestore` runs only after the
     app's own restore, so `reminders.permissionAsked` (since S03-5) and
     the two location keys come back. The device id file is left out of
     that backup, so a new device id is made, but the settings that
     describe the phone aren't cleared then.
275. **Backups leave out files of a type this version doesn't know**
     (observation 231's other half; for the architect, before v1.0).
     `BackupService._storedFiles` lists only names `FileKey.tryParse`
     knows, and a restore refuses others, so a file the sweep now keeps
     by its stem (a newer version's `.xlsx` or AVIF arriving by sync)
     would be left out of a backup made on this version. Nothing can
     bring such a file today (no sync; a newer version's backup is
     refused).
276. **`core/platform/location_service.dart` imports `core/data`**
     (S03-19, D10; trivial). Its provider wires the record of the prompt
     through `localSettingsRepositoryProvider`. The adapter itself only
     takes a callback, so moving the provider into `core/data` would keep
     the platform folder free of data imports (`document_files.dart` is
     the one earlier exception).
277. **Q132** (one photo picked twice while the first pick is prepared):
     QA agrees with leaving it; the limit holds.
278. **The developer's choices** (QA's view). D03-170: refusing Back
     while Save runs rather than cancelling: agree. S03-19:
     `hasPermission()` instead of `currentPosition(askForPermission:
     false)`, so the map's fakes are untouched: agree; `addLogged` beside
     `add`: agree; no line until the boundary has loaded: agree; the
     adapter recording every prompt in `location.permissionAsked`: agree,
     and D03-192's fix can rest on it.

### Sprint 3 status after round 13b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-16 | Done | None (D03-193's "Saving photos…" at 200% text is fixed with S03-19's label). AC15 needs a phone (items 82 and 102). |
| S03-17 | Done | None. AC8 needs a phone (item 83). |
| S03-18 | Done | None. AC14 needs a phone (item 84). |
| S03-19 | Failed QA | D03-190, D03-191, D03-192, D03-193 (minor). AC10 needs a phone (items 100 and 101). |

## Round 14a: D03-160 re-check, S03-29 batch 2 and S03-32

Round 14a, on 2026-12-02, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 2a568b7` (`sprint-03` with
D03-160, S03-29 batch 2 and S03-32 merged in, "Merge D03-160, S03-29 batch
2 and S03-32 for Sprint 3"). The three items were started by one developer
(stopped by the usage limit) and finished by a second, whose handoffs in
`docs/backlog/sprint-03.md` were read as their report; the code was judged
on its merits. A developer is fixing D03-180 (S03-28's tile store) and
another D03-190 to D03-193 (S03-19); neither is checked here. This round's
defects start at D03-200, its observations at 290 and its device checklist
items at 110.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-8 Map tab (re-check: D03-160) | 16 | 14 | 0 | 2 (AC11's imagery, AC16) | Done |
| S03-29 Property and owner details, batch 2 (AC16 to AC22, the map point) | 7 (27 with batch 1) | 6 (26) | 0 | 1 (AC22) | Done |
| S03-32 Sprint 3 follow-ups | 11 | 10 | 0 | 1 (AC11) | Done |

**No defects.** D03-160 is fixed on the real surface: a double tap zooms
on a point, a line, an area and the boundary's outline, and on stacks of
them, and names nothing; a single tap names the top-most thing after the
double-tap wait; S03-10's Move still drags, S03-11's drawing still adds a
point at once on a feature, a screen reader can still open a point, and
S03-11's remount workaround holds with features on the map. S03-29's map
point stays inside concave, holed and multi-part boundaries, follows the
boundary's later changes without touching the stored point, never reads
the address, warns about a rough fix without blocking, and blocks nothing
far from the property. S03-32's chore flag agrees with S03-3 AC4's
reminders on every day across three versions and four year ends, and the
Map tab's real messages (all four of S03-9 AC3's, and "… Your filters hide
it." with "Show") lift "Add", the map's buttons and the empty map's card at
2.0x on a 320 × 568 phone.

**One merge problem, fixed in a test (observation 290):** at `2a568b7`,
`flutter analyze` reported an error and
`test/features/properties/map_point_test.dart` (17 tests) failed to load:
its `RecordingLocationService` didn't implement `hasPermission`, which
S03-19 (merged in `938a514`) added to `LocationService` while S03-29 batch
2 was being built. The developer's results came from before that merge.
QA added the method to the test's fake (test code only); the file's 17
tests then pass.

### Results of analyze and test (round 14a)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean (generated code up to date) |
| `flutter analyze` at `2a568b7` | 1 issue (error): `map_point_test.dart:57`, missing `LocationService.hasPermission` (observation 290) |
| `flutter analyze`, with QA's fix and QA's tests | No issues found! |
| `TZ=UTC flutter test`, `2a568b7` with QA's one-method fix, before QA's new files | 5,007 passed, 21 skipped, 0 failed |
| `TZ=UTC flutter test`, with QA's tests | 5,061 passed, 21 skipped, 0 failed |
| QA's five new files and `map_point_test.dart`, `TZ=UTC` | 71 passed, 0 skipped, 0 failed (QA's 54 and the file's 17) |
| `TZ=America/Chicago flutter test`, with QA's tests | 5,070 passed, 12 skipped, 0 failed |

Both full runs have all 5,082 tests: the first run's 5,028 and QA's 54.
None of QA's new tests is skipped. The skips are earlier rounds' skipped
QA tests for open defects and observations (round 13b's for D03-190 to
D03-193 among them), the zone twins that run only in Central time (8 in
UTC) or only in UTC (1 in Central time), and the seed-map writer
(`SEED_MAP_BACKUP`), as in earlier rounds. The UTC runs
were made in a copy of the checkout and the Central-time run in the
worktree, never two in one checkout; each took 30 to 41 minutes.

QA added 54 tests in 5 files, none skipped, and one method to a test fake:

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/map/flutter_map_surface_round14a_qa_test.dart` | 12 | D03-160 on the real surface: a feeder on a fence across a pasture that crosses the boundary's west edge; a single tap picks the point, then the line, then the area over the outline, the outline alone and the area alone; a selected area (drawn last) still loses to the line and point; a double tap on each of those five spots zooms one level and nothing fires after the wait; a single tap fires once, after the wait; S03-10's Move: the point drags (positions, end, map still) and a single and a double tap on the draggable point work; while drawing, a tap on each spot adds a point within one frame and two quick taps are two points; a screen reader's tap opens the point, which is a button, and while drawing it can't open a sheet; the remount workaround twice, with features; a tap beside the "Go to my location" dot still opens the point under it |
| `app/test/core/domain/map/inner_point_round14a_qa_test.dart` | 23 | S03-29 AC16: an L shape and a chevron whose centroid is outside or on the notch (the centroid line through two vertices); two parts, the larger a U shape (the point in its west arm); a larger part whose edges cross passed over; two equal parts (the first, every time); the U shape's ring started at each vertex; an 11 m strip. AC17: seven unreadable placed texts (empty, not JSON, `null`, out of range, one coordinate, text coordinates, a line), each with and without a boundary; boundaries that are a point, a line, empty or `{}`; a point with an altitude |
| `app/test/features/properties/map_point_round14a_qa_test.dart` | 10 | S03-29 AC19 to AC21: Q140 (the Map tab hiding food, census, feeders and asking for 2020; "Place on map" draws all three and fits them, with no filter controls); a rough fix, then a U-shaped boundary drawn, changed and deleted; an unreadable boundary with a placed point (Remove works, the boundary kept); 30.48 m (no warning) and 30.49 m ("Accurate to about 100 ft"); a fix with 9 decimals stored rounded, with its warning; a physical address and no point ("Not placed", no position asked); a point in Oregon and one in Sydney saved with no block or advice (O18); the boundary row and an unreadable point's row at 2.0x on 320 × 568 in both themes |
| `app/test/core/domain/reminders/chore_followups_round14a_qa_test.dart` | 2 | S03-32 AC1: every day from 2025-12-25 to 2029-01-10 (1,113 days, 4,452 checks), three versions changing on 2027-06-01 and 2028-02-15, practices limited to 2026 or 2028, plan years ending in 2028 and a practice no version has: the flag is exactly "no reminder from S03-3 AC4 on that day"; the edges of each version and year |
| `app/test/features/map/map_followups_round14a_qa_test.dart` | 7 | S03-32 AC6 with real messages at 2.0x on 320 × 568 (Roboto): "Go to my location" refused, refused for good, off and timed out; the empty map's card with a message; "Feeder 2 added. Your filters hide it." with "Show"; Q142 as built ("Entry saved" from the feature sheet shows in the app's Scaffold and overlaps "Add" once the sheet closes) |
| `app/test/features/properties/map_point_test.dart` (the developer's) | 0 new | `RecordingLocationService.hasPermission`, so the file compiles (observation 290) |

### D03-160 re-check (S03-8)

| Check | Evidence | Result |
| --- | --- | --- |
| A double tap zooms on a point, a line, an area and the outline | The developer's `D03-160: a double tap on a point / a line / an area or the boundary's outline …` (`flutter_map_surface_double_tap_test.dart`); QA's round 12a test, now unskipped (only `skip:` changed, `git diff 938a514 2a568b7`); QA's `QA S03-8 (D03-160): a double tap on each spot of the stack zooms one level and names nothing` (five spots, and nothing fires after the wait) | PASS |
| A single tap opens the top-most after about 250 ms | The developer's `… names each after the double-tap wait (250 ms)` (nothing at 100 ms); QA's `… a single tap fires once, after the wait, never twice` (nothing at 150 ms, the feeder at 300 ms, still once after 1 s) | PASS |
| Overlapping features pick the right one | QA's `QA S03-8 AC3 S03-12 AC6 (D03-160): overlapping features pick the top-most …`: point over line over area over outline → the point; line over area → the line; area over outline → the area (S03-12 AC6: "where no feature takes the tap"); outline alone → the boundary; area alone → the area. A selected area, drawn last, still loses to the line and the point (`_hitAt` asks the point tag, then the line, area and outline notifiers, in that order). S03-8 AC3's small area inside a large one still passes | PASS |
| Dragging a point (S03-10's Move) still works | S03-8 AC3's `a draggable point reports its position while dragged` (passes); QA's `QA S03-10 (D03-160): dragging the point reports its positions and its end, names nothing and leaves the map where it was`, and `a single tap on the draggable point names it after the wait, and a double tap zooms`; S03-10's Move tests in the full run | PASS |
| Drawing (S03-11) still adds points on taps | S03-11 AC1's surface tests (pass); QA's `QA S03-11 AC1 (D03-160): … a tap on each spot of the stack adds a point at once, with no wait` (each within one 16 ms frame) and `two quick taps on a feature while drawing are two points and no zoom` | PASS |
| Screen readers can still open a point | The developer's `a screen reader's tap on a point still names it`; QA's `QA S03-8 (D03-160): a screen reader's tap opens a point … and the point is a button`; while drawing, the point has no tap of its own (its label merges into the map's node, as before: observation 292) | PASS |
| S03-11's remount workaround still holds | QA's round 12a workaround test (passes); QA's `QA S03-11 AC1 (workaround, D03-160): after drawing turns double-tap zoom off and on again, with features on the map …`, twice, with the surface's state kept | PASS |
| Code review | `flutter_map_surface.dart` only: the layers' `GestureDetector`s and the point's tap recognizer are gone; `onTap` is set when any of the three callbacks is; `_hitAt` hit-tests the map's render box again and reads the `MetaData` tag and the three notifiers (each cleared first, so a stale hit can't leak); points keep their drag recognizer and gain a semantics `onTap`. No flutter_map type outside `core/map/surface/` (D21); no network; nothing dead | PASS |

S03-8 is **Done**: AC1 to AC10 and AC12 to AC15 pass as in round 10b, with
D03-160 fixed; AC11's imagery and AC16 need a phone (items 30 to 36 and
110).

### S03-29 batch 2: the property's map point (AC16 to AC22)

| AC | Evidence | Result |
| --- | --- | --- |
| AC16 `areaInnerPoint` | The developer's 8 `S03-29 AC16` tests (the rectangle's centroid; the U shape at (30.00442, −97.9985); the tie either way round; several parts; the hole at (30.005, −97.998); the same point every time; null for S03-6 AC4's line and bow-tie; a C shape). QA's 7: an L shape, a chevron whose centroid is its notch vertex (the centroid line runs through two vertices; the half-open rule counts each once), two parts with the larger a U shape, a larger part that can't be measured passed over, equal parts (the first), the ring started at every vertex, an 11 m strip. Each point is inside by `containsPoint` and rounded to 6 places | PASS |
| AC17 `propertyMapPoint` | The developer's 6 `S03-29 AC17` tests; QA's 16: seven unreadable placed texts give no point and a reason and never throw, and are ignored when the boundary gives the point; a boundary that is a point, a line, empty or `{}` falls through; an altitude is read or listed. The boundary's point is worked out when shown (`MapPointRow.build`, `PlaceOnMapScreen`) and never stored | PASS |
| AC18 `setMapPoint`, `clearMapPoint` | The developer's 6 `S03-29 AC18` tests (D15's written form, stamped, the range limits before writing, null, the boundary and the point leave each other alone, the same point again changes nothing, an unknown property). Read: both go through `_writeColumn`, `RowWriter.update` in a transaction, as `setBoundary` does; `map_point` is `ColumnRole.shared` in the registry (D5) | PASS |
| AC19 the row | The developer's 5 `S03-29 AC19` tests; QA's: a U-shaped boundary drawn after a rough fix (the row reads 30.00442, −97.99850, "From the property boundary", no buttons and no warning; the stored point untouched), the boundary edited (the new inner point) and deleted (the placed point and its buttons back); an unreadable boundary with a placed point (placed, with buttons) | PASS |
| AC20 "Place on map" | The developer's 5 `S03-29 AC20` tests (the route, the cross at the centre, the hint, the start at the placed point at zoom 17 or the Map tab's start, Save, and Cancel, the back arrow and system Back changing nothing). QA's Q140 test: with the Map tab hiding every feature, all three are drawn and the camera fits them; no filter controls | PASS |
| AC21 "Use my current location" | The developer's 7 `S03-29 AC21` tests (one fix, 30 s, stored; 650 ft warning; refused, refused for good, off, timed out). QA's: 30.48 m gives no warning and 30.49 m gives "Accurate to about 100 ft" (S03-9's 100 ft line); 9 decimals stored rounded with the warning still shown (`GeoPoint` compares rounded values); the warning goes when the boundary takes over (Q141) | PASS |
| AC22 on a phone | Item 111 | Needs device |
| NFR-5: large text at 320 dp, both themes | The developer's 8 tests in `map_point_a11y_test.dart` (the row with a placed point and its warning, and "Place on map", at 320 × 568 with 2.0x, both themes, 48 dp targets, the cross clear of "+", "−" and the bar); QA's for the boundary row and the unreadable row with a long property name, both themes | PASS |
| O16: the address is never geocoded | QA's `QA S03-29 (O16)`: a full physical address and no point reads "Not placed" and asks for no position. No geocoding package in `pubspec.yaml`, and nothing reads the address in `inner_point.dart`, `map_point_row.dart` or `place_on_map_screen.dart` | PASS |
| O18: mismatches never block | QA's `QA S03-29 AC20 AC21 (O18)`: a fix in Oregon and a centre in Sydney are stored, with no advice. Only a coordinate's own range blocks (`GeoPoint`); there is no mismatch to show (the boundary's point always wins over a placed one) | PASS |

S03-29 is **Done**: batch 1 passed in round 9b, and batch 2 passes, with
AC22 on a phone (item 111).

### S03-32 Sprint 3 follow-ups

| AC | Evidence | Result |
| --- | --- | --- |
| AC1 chores and the plan in effect today | The developer's 8 `S03-32 AC1` tests (2026-11-29 and 2027-01-01; a practice limited to other years; no version in effect; a custom chore; six days against S03-3 AC4's reminders; "For" lists the active version; `planOn` shared). Read: `PropertyPlans.planOn` is the one function; `PropertyScheduleInput.planOn` and `choreSubject` both call it, so they can't disagree. QA's day-by-day test: 4,452 checks over 1,113 days, three versions, two mid-year changes, limited practices, plan years ending, in UTC and Central time: the flag equals "no reminder on that day" every day (observation 295 on the wording) | PASS |
| AC2 "Repeating chores" and the editor | The developer's 5 `S03-32 AC2` tests (both dates, the rows, "For" with the chore's practice listed last or in its place, selected, the advice when out of today's plan, Save keeping each practice, a new chore picking a later practice; both guidelines at 320 × 568, 2.0x, both themes) | PASS |
| AC3 `practices.json` version 4 | QA's own check: `git diff 938a514 2a568b7 -- app/assets/catalog/practices.json` changes three lines (`version` 3 → 4, `updated` 2026-11-30 → 2026-12-02, `source`); `test/core/catalog/fixtures/practices_v3.json` is byte-identical to `938a514`'s bundled file. The developer's 5 `S03-32 AC3` tests (the exact text on one line, nothing for the team, field by field against v3, `sourceRetrievedOn` and the 3 links, the dropped sentences in `practices-review.md`); `catalog_qa_test.dart`'s "only the four top-level fields" passes | PASS |
| AC4 About's row | The developer's 6 `S03-32 AC4` tests (the row's name, "Retrieved Nov 30, 2026" and 3 links through `openLink`; only that row differs from version 3; S03-20 AC5's guidelines and 320 × 568 scrolling in both themes) | PASS |
| AC5 a point saved out of view | The developer's 3 `S03-32 AC5` tests (centred at the same zoom with "Feeder 2 added"; a long-press, "Place point" and a fix in view move nothing; an unsaved form moves nothing); `add_point_round10b_qa_test.dart`'s probe updated as the notes ask. `GeoBounds.contains` includes the edges | PASS |
| AC6 messages lift the overlays | The developer's 24 layout cases and 4 flow tests. QA's 7 with the screen's real messages at 2.0x on 320 × 568: each of S03-9 AC3's four results from "Go to my location" shows in the Map tab's own Scaffold with "Add", "Zoom in", "Zoom out" and "Go to my location" above it, and "Add" opens its sheet while it shows; the empty map's "Add a point" stays whole above it and works; "… Your filters hide it." with "Show" lifts the same and "Show" works. Read: `_showMessage` uses the Map tab's messenger (`_messengerKey`), and every message of the screen goes through it. The sheets' messages don't (Q142, observation 293) | PASS |
| AC7 Back with the crosshair | The developer's 2 `S03-32 AC7` tests (Back as Cancel, the camera kept, nothing saved, the app on the Map tab; without the crosshair the `PopScope` can pop) | PASS |
| AC8 a long-press with the crosshair | The developer's 2 `S03-32 AC8` tests (Save and Back from the form; no crosshair after) | PASS |
| AC9 presets don't overwrite chosen days | The developer's 2 unit and 5 widget `S03-32 AC9` tests (Wed and Fri kept; a saved Saturday chore keeps Weekly, Saturday, 7:00 AM; a saved monthly day 15; no day chosen gives the preset; a day chosen and cleared). Read: `_pickFor` never sets the time (observation 294 on a switch of "Repeats") | PASS |
| AC10 the banner after tiles load | The developer's 3 `S03-32 AC10` tests (a late "offline" after a tile shows no banner; really offline the banner stays and goes with the next tile; failures after tiles still show it). Read: only tiles from the network report `succeeded` (stored tiles are `notTried`), so a phone offline over saved imagery still gets the banner | PASS |
| AC11 on a phone | Item 112 (replaces item 49) | Needs device |

S03-32 is **Done**.

### Owner's device checklist, added for D03-160, S03-29 and S03-32

110. **D03-160 (replaces item 69):** on the Map tab, double tap a feeder,
     a fence, a food plot and the boundary's dashed outline: each zooms
     one level and no sheet flashes. A single tap on each opens its sheet
     about a quarter second later. With a feeder on a fence inside a food
     plot, a tap on the feeder opens the feeder. Start "Move" on a point,
     drag it, then double tap it: it zooms. With TalkBack on, a double tap
     on a point opens its sheet.
111. **S03-29 AC22**, in airplane mode: "Use my current location" stores
     a point (indoors, note the accuracy warning, then leave and come
     back: no warning, as Q141 says); "Place on map" works over saved
     imagery and Save stores the centre; draw the boundary: the row reads
     "From the property boundary" with a point inside it (on a concave
     property, check it is on the land); delete it: the placed point is
     back. At Android's largest font size, the row's buttons and "Place
     on map"'s Cancel and Save can be tapped.
112. **S03-32 AC11** (replaces item 49), as the criterion lists: Back and
     a long-press with the crosshair; "Add" during the timeout message at
     the largest font size; "Point at my location" from another corner;
     the banner on a weak signal (record what was seen and the signal
     bars). Also (Q142): log work from a feature's sheet on a small
     phone, close the sheet at once, and note whether "Entry saved" covers
     "Add".

### Observations (round 14a; not defects)

290. **The merge of S03-19 broke `map_point_test.dart`** (for the main
     session and the developer; process). S03-19 added
     `LocationService.hasPermission` in `938a514`; S03-29 batch 2's test
     fake, written before that merge, didn't implement it, so at
     `2a568b7` `flutter analyze` reported an error and the file's 17
     tests didn't load. The handoff's counts were taken before the merge.
     QA added `hasPermission` to the fake. Running `flutter analyze` after
     each merge would catch this.
291. **The "Go to my location" dot takes a tap on a point's centre**
     (S03-8, S03-9; low, as before D03-160). The 22 dp dot is drawn on
     top, so standing at a feeder after "Go to my location", a tap on the
     feeder's middle is a tap on the map (nothing happens on the idle Map
     tab); a tap on the rest of its 48 dp target opens it (QA's test).
     Letting the dot ignore pointers (`IgnorePointer`) would pass the tap
     through.
292. **While drawing, a point's label merges into the map's node**
     (S03-11, NFR-5; trivial, as before D03-160). With no tap of its own,
     TalkBack reads the point's type with the credit as one node, whose
     tap is the map's (it adds a point at the map's centre). Harmless;
     noted for the accessibility pass.
293. **Q142: QA's view.** QA's test confirms that "Entry saved" from the
     feature sheet (like the sheets' other messages) shows in the app's
     Scaffold and overlaps "Add" for the rest of its 4 seconds once the
     sheet closes. AC6 names only the screen's own messages, so S03-32
     passes. QA would route them through the Map tab's messenger too (the
     sheets could be given it, or return the message for `_showMessage`),
     as a small Sprint 4 follow-up, with item 112's check.
294. **A preset can replace days hidden under the other "Repeats"**
     (S03-32 AC9; for the analyst, low). `presetApplies` reads only the
     kind shown, as AC9 says. So a saved "Every Saturday" chore switched
     to Monthly (no day picked there), then given a Weekly practice,
     becomes Weekly on Monday: the hidden Saturday is replaced. The user
     sees it before Save. If that's unwanted, AC9 could say "no day
     chosen under either kind".
295. **AC1's "exactly when S03-3 AC4 gives it no reminder on today's
     date"** holds for practices in season (for the analyst, wording). A
     chore reminder also needs today's month in the practice's window and
     the chore's own day; the flag rightly ignores both, as AC1's
     definition says. QA's day-by-day test uses year-round practices.
296. **Q140 and Q141: QA agrees with the developer.** Q140: all
     features, with the boundary and no filter controls, is right for
     finding the property; QA's test shows a Map tab filter hiding
     everything changes nothing there. Q141: showing the warning only
     while Property details stays open is enough; a stored accuracy isn't
     worth a schema change for a point only the overview map uses.
297. **The developer's choices** (QA's view). D03-160 through
     flutter_map's `onTap` and a second hit test, with the 250 ms wait on
     a single tap: agree (it matches a tap on imagery). AC6's
     `_SnackBarProbe` reading `ScaffoldPrelayoutGeometry.snackBarSize`
     through an empty floating action button: agree, it uses public API;
     the `GlobalKey` messenger fix: agree. AC10 by ignoring a late
     "offline" after a network tile: agree. A fix that arrives after the
     user has left Property details is dropped without a message
     (`if (!mounted) return`), as S03-9's map does (observation 185):
     agree.

### Sprint 3 status after round 14a

| Story | Status | Open defects |
| --- | --- | --- |
| S03-8 | Done | None. AC11's imagery and AC16 need a phone (items 30 to 36, 110). |
| S03-29 | Done | None. AC22 needs a phone (item 111). |
| S03-32 | Done | None. AC11 needs a phone (item 112). |

## Round 14b: D03-180 re-check

Round 14b, on 2026-12-03, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 4588c16` ("Merge the D03-180
fix for Sprint 3"): `sprint-03` with the developer's `669acc5` (D03-180)
merged. Round 14a (D03-160, S03-29 batch 2, S03-32) and a developer
(D03-190 to D03-193, S03-19) work at the same time; none of that is
checked here. This round's defects start at D03-210, its observations at
300 and its device checklist items at 120.

At `4588c16`, `test/features/properties/map_point_test.dart` didn't
compile (S03-19's new `LocationService.hasPermission` merged with S03-29
batch 2's fake), so `flutter analyze` reported 1 error and that file's
tests couldn't run. Round 14a found it (its observation 290). At the main
session's request, this worktree applies round 14a's exact one-method
fix to that file, so the two merges stay identical. The counts below
come from the fixed tree.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-28 Save a property's imagery for use with no signal | 7 | 6 | 0 | 1 (AC7, items 91, 92 and 120) | Done |

**D03-180 is fixed, and S03-28 is Done.** A tile the store can't write
now counts as failed for a save at every step that can fail (the
folder, the temporary file, the rename). It is never held or counted in
`bytesSaved`, and it leaves no temporary file. A tile that was written
but whose file times couldn't be set counts as stored. The save ends
with AC4's message for the tiles not stored, and the size shown while
saving counts only bytes on disk. The map still shows such a tile once
and asks for it again next time. Saving again with room fetches only the
tiles that failed. QA also checked it on a real full disk (a 40 kB
tmpfs, `ENOSPC`): the unfixed store says "Imagery saved for offline use",
and the fixed one counts the 8 tiles it couldn't write. No defects.
Observation 300 gives QA's view on Q150.

### Results of analyze and test (round 14b)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, with QA's
tests and round 14a's fix to `map_point_test.dart`, one run at a time:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | only QA's test files, round 14a's one-method fix and the two docs (generated code up to date) |
| `flutter analyze` at `4588c16` as merged | 1 error: `map_point_test.dart:57`, `RecordingLocationService` doesn't implement `hasPermission` (round 14a's observation 290) |
| `flutter analyze` with round 14a's fix and QA's tests | No issues found! |
| `TZ=UTC flutter test` | 5,039 passed, 20 skipped, 0 failed (28 min 37 s) |
| `TZ=America/Chicago flutter test` | 5,048 passed, 11 skipped, 0 failed (28 min 29 s) |
| The developer's verify step: `flutter test --plain-name "D03-180"` and `imagery_round13a_qa_test.dart` | all pass, within the full runs and the targeted run of the 9 imagery files (91 passed) |
| QA's two new files against the unfixed store (`669acc5^`'s `tile_store.dart`, in a scratch copy of `app/`, not in the worktree) | 13 of the 23 fail, as D03-180 predicts. The 10 that pass both ways cover what was already right: file times, viewing, a stale tile's refresh, and the map and a save sharing a request for a tile that is stored |
| A real full disk (a scratch copy of `app/` with a throwaway test, the support folder on a 40 kB tmpfs, 8,000-byte tiles, S03-6 AC5's rectangle at zoom 15 and 16) | Fixed: `fetched=5 failed=8 bytesSaved=40000 sizeBytes=40000`, no temporary file, the message "Imagery saved, except 8 tiles that couldn't be loaded. Try again later.", and viewing a missing tile shows it (`succeeded`, 8,000 bytes) without holding it. Unfixed: `fetched=13 failed=0 bytesSaved=104000 sizeBytes=40000`, "Imagery saved for offline use" |

Both full runs count 5,059 tests; the skips differ by the time zone
twins. QA's new tests add no skip, and QA's round 13a D03-180 test
now runs. A first pair of runs was cut off when the
container restarted, so these are the reruns on the same tree.

QA added 23 tests in 2 files. All pass, and none depends on the host's
time zone. QA also updated the stale comment above its round 13a D03-180
test; the test itself is unchanged.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/map/tile_store_round14b_qa_test.dart` | 22 | **Each failure point**, injected with `IOOverrides` at the exact call (tests run as root, which ignores file permissions, so a read-only folder can't make a write fail): the tile's own column folder blocked; the temporary file failing half-written with `ENOSPC` (it is removed); the rename failing (the temporary file is removed); the rename failing and the temporary file not removable (it stays and counts in `sizeBytes` until the start-up trim removes it, observation 301; with room, the tile is then stored); `setLastModified` or `setLastAccessed` failing after the rename (stored, held, counted, and shown offline). **Viewing:** the tile shows once as fetched, isn't held, is asked for again, is stored once there is room, and then shows with no request; a stale tile whose background refresh can't be written keeps its old bytes and stays held. **The map and a save at once**, in both orders, with the server held until both had asked: one request; the map shows the tile; the save counts it failed (rename failing) or counts its bytes (file times failing). **A save on a disk that fills after 5 tiles**, with tiles of different sizes: 5 fetched and 8 failed. At every progress report `bytesSaved` is at most the bytes on disk and at most a `sizeBytes()` read started then; at the end it equals `sizeBytes()` and the held tiles' bytes. Saving again with room asks for exactly the 8 not held. **A save where each step fails for zoom 16:** write or rename, 9 failed; file times, none failed. **The saver:** AC4's message for 8 tiles, and "Imagery saved for offline use" when only the file times fail. **O13:** `holds` is true for exactly the tiles on disk; a trim to a cap equal to the bytes on disk removes nothing, and one byte under removes one viewed tile and no saved tile |
| `app/test/features/properties/save_imagery_round14b_qa_test.dart` | 1 | S03-28 AC4 on Property details, with the real store and downloader, zoom 16 unwritable, 0.1 MB tiles, and the server held after 14 requests: "Saving imagery: 14 of 21" with "Saved imagery: 1.2 MB" (12 tiles written; 1.4 MB before the fix). Then "Imagery saved, except 9 tiles that couldn't be loaded. Try again later.", "Saved imagery: 1.2 MB" and 1,200,000 bytes on disk. The message is taken once |

### S03-28 Save a property's imagery for use with no signal (D03-180 re-check)

QA read round 13a's D03-180, the developer's D03-180 handoff and Q150,
`669acc5`'s diff, `tile_store.dart` in full, `imagery_downloader.dart`,
`imagery_saver.dart`, `saved_imagery_section.dart` and
`saved_imagery.dart`, and the developer's 8 new tests.

- *The fix.* `_write` returns false when making the folder, writing the
  temporary file or renaming it throws a `FileSystemException`; it
  first removes the temporary file if it can. Setting the file times is
  a separate step after the rename, and if only that fails, `_write`
  still returns true.
  `_download` returns `({TileResult result, bool stored})`, and a 404 is
  `stored: false` with no bytes. `fetchAndStore` returns null for a
  failed request, 0 for a 404, and the length only when `stored`. The
  in-flight map now holds the record, so the map and a save share one
  request and each reads its own part. `TileSource`, `TileResult`, the
  downloader, the saver and the section are unchanged; the downloader
  already counted null as failed and added no bytes.
- *Each failure point.* When the folder, the temporary file (half
  written, `ENOSPC`) or the rename fails, `fetchAndStore` returns null:
  the tile isn't held, `read` returns null, there is no tile file and no
  temporary file, and `sizeBytes` is 0. When only the file times fail,
  it returns the tile's bytes, and the tile is held, reads back and
  shows offline from the store. A temporary file that can't be removed
  is the one case that leaves a file behind. It isn't held, and the
  start-up trim removes it (observation 301).
- *`bytesSaved` and `sizeBytes()`.* The test uses tiles of different
  sizes and a disk that fills after 5. At every progress report,
  `bytesSaved` is at most the tile bytes on disk at that moment, and at
  most a `sizeBytes()` read started then. At the end it equals
  `sizeBytes()` and the sum of the held tiles. On Property details,
  mid-save, the size line reads 1.2 MB for 12 tiles written (1.4 MB
  before the fix).
- *`holds`, `trimToCap` and the 500 MB cap.* `holds` reads the file's
  stats, so it was never wrong. QA checked that it is true for exactly
  the 5 (or 4) tiles written and false for the rest. The trim reads the
  disk: with the cap equal to what is on disk it removes nothing, and
  one byte under it removes one viewed tile and keeps every saved one.
  `maxTileStoreBytes` is still 500,000,000 (O13).
- *Viewing (S03-8 AC12).* A tile the store can't write shows once as
  `succeeded`, isn't held, is asked for again on the next view, and is
  blank offline. Once there is room, the next view stores it and the
  one after comes from the store with no request. A stale tile whose
  background refresh can't be written keeps its old bytes and stays
  held. On a full phone, every view of a tile that isn't held asks the
  server again. That isn't new: it was so before the fix, and
  flutter_map keeps the images it shows in memory.
- *The map and a save at once.* QA ran both orders, holding the server
  until both had asked. There is one request and the map shows the
  tile. The save counts it as failed when it couldn't be written, and
  counts its bytes when only the file times failed.
- *Saving again after space is freed.* Exactly the 8 tiles not held
  are requested (checked by URL): `alreadyStored` 5, `fetched` 8,
  `failed` 0. Every planned tile is then held, and the store's size is
  both saves' bytes. The developer's test checks the same with a
  blocked zoom.
- *The end message (AC4).* Through the saver: "Imagery saved, except 8
  tiles that couldn't be loaded. Try again later." On Property details
  with the real store: the same message for 9 tiles. When only the file
  times fail: "Imagery saved for offline use".
- *Nothing else regressed.* Every S03-8 and S03-28 test passes in both
  time zones: the tile store's header cases, the 400-day tile, the
  start-up trim, Property details' "Saved imagery", and QA's round 9a,
  10b and 13a files.
- *Code review.* The change is limited to `tile_store.dart`. There is no
  dead code (the old path that swallowed the error is gone), no secrets
  and no new network use (only the injected client). The record type
  is private, and the doc comments match the behaviour. `flutter_map`
  stays in `core/map/surface/`.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | USGS's guidance checked first | Unchanged since round 13a (O23) | PASS |
| 2 | `imageryTiles` and `imageryPlan` | Unchanged; `tile_math_test.dart` and QA's round 13a plan tests pass | PASS |
| 3 | Only missing tiles, through the store; at most 2 open; progress; failures skipped and counted; "Stop"; again fetches only what is missing | `imagery_downloader_test.dart` (11, including the 3 for D03-180); the D03-180 group in `tile_store_test.dart` (5); QA's round 13a D03-180 test, now running; QA's 22 round 14b tests; the real full disk | PASS (D03-180 fixed) |
| 4 | The button, the dialog, progress, the end messages, the size while saving | `save_imagery_test.dart`; QA's round 13a tests; QA's round 14b widget test with the real store (the size mid-save and the end message after a write failure) | PASS |
| 5 | It outlives the screen | Unchanged; tests pass | PASS |
| 6 | Both guidelines in both themes | Unchanged; tests pass | PASS |
| 7 | On a phone | Items 91, 92 and 120 | Needs device |

### Owner's device checklist, added in round 14b

120. **S03-28 (D03-180), a phone that is nearly full:** fill the phone
     until about 20 MB is free (with a large video, or by copying files).
     Then, on Wi-Fi, save the imagery of a property with a boundary.
     Record the end message: it should be "Imagery saved, except N tiles
     that couldn't be loaded. Try again later.", not "Imagery saved for
     offline use". Record "Saved imagery" before, during and after: it
     should never go above what the phone could hold. Turn on airplane
     mode: the imagery shows where tiles were saved and is blank
     elsewhere. Free some space and save again: the count starts at what
     was stored, only the rest is fetched, and it ends "Imagery saved for
     offline use". Record how long the first save took to end once the
     phone was full (Q150, observation 300).

### Observations (round 14b; not defects)

300. **Q150, QA's view: stop a save at the first tile it can't write,
     with a storage message** (S03-28 AC3 and AC4, for the analyst;
     with observation 255). A write failure isn't like a failed request.
     A full disk doesn't clear by itself during a save, so going on
     downloads every remaining tile (up to 5,000, on the user's mobile
     data if they aren't on Wi-Fi) only to drop each one. And "couldn't
     be loaded. Try again later." points the user at the connection when
     what they need to do is free space. On the real full disk QA used,
     the fixed store requested all 13 tiles though only the first 5
     could be kept. QA agrees with Q150's proposal: when a tile can't be
     written, end the save before its next request (a request already
     open finishes), keep what is stored, and say "Saving stopped: this
     phone is out of storage. Free some space and try again." Saving
     again then fetches only what is missing (AC3 as it is). For that,
     the store has to tell the downloader which kind of failure it was
     (today both are null from `fetchAndStore`), for example with a
     small result type in place of `int?`. A one-off write failure that
     isn't a full disk (a stray file in the store) would also stop the
     save. That is fine: the store is broken, and "Clear saved imagery"
     mends it; the message could say "couldn't store the imagery" to
     cover both cases. For a lost or hanging connection (observation
     255), QA's earlier proposal stands as a separate rule: end the save
     after, say, 20 failed requests in a row, with "Saving stopped: the
     connection was lost. Try again later." v0.3.0 needs neither: AC3 as
     written is met, the counts are now correct, and "Stop" always
     works. If the analyst takes it on, it becomes a new criterion under
     AC3 and a new message under AC4.
301. **A temporary file that can't be removed counts in "Saved imagery"
     until the next start-up** (S03-8 AC13; trivial). This happens only
     when both the rename and the clean-up fail (unlikely, since deleting
     frees space). `sizeBytes` then counts the leftover `.tmp` file, so
     the size line may read a little high until `trimToCap` removes the
     file at the next start-up. `holds` and the save's counts are
     correct. `sizeBytes` could skip `.tmp` files as `trimToCap` does,
     but it isn't needed.
302. **A tile whose file times couldn't be set keeps the times the
     system gave it** (S03-8 AC12; trivial, as the developer said). Its
     age then counts from when the file was written, by the system clock
     instead of the store's `clock`; on a phone these are the same. It
     is refreshed 30 days later as usual.

### Sprint 3 status after round 14b

| Story | Status | Open defects |
| --- | --- | --- |
| S03-28 | Done | None. AC7 needs a phone (items 91, 92 and 120). Q150 is the analyst's (observation 300). |

## Round 14c: D03-190 to D03-193 re-check

Round 14c, on 2026-12-03, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 6ee0561` ("Merge the D03-190 to
D03-193 fixes for Sprint 3": `sprint-03` with the developer's `0af4c8b`).
Rounds 14a (D03-160, S03-29 batch 2, S03-32) and 14b (D03-180) ran at the
same time and aren't checked here. As the coordinator asked, QA applied
round 14a's fix for its observation 290 (`RecordingLocationService` in
`app/test/features/properties/map_point_test.dart` gains `hasPermission`,
which S03-19 added to the interface; without it the file doesn't compile,
so `flutter analyze` reports an error and its 17 tests fail). That fix is
round 14a's finding, not this round's. The container restarted during the
round, so the full runs were made again from the start, one at a time.
This round's defects would start at D03-220; its observations start at
310 and its device checklist items at 130.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-19 Where each entry was logged, and "Logged on site" (re-check: D03-190 to D03-193) | 11 | 10 | 0 | 1 (AC10) | Done |

**S03-19 is Done.** Each of round 13b's four defects is fixed and no new
defect was found. Round 13b's 7 skipped tests pass, and the developer
changed only their `skip:` (QA read the diff of `0af4c8b` for the two
files). The fixes touch three `lib/` files: `entry_form_screen.dart`
(D03-190, D03-193), `entry_location.dart` (D03-192) and
`local_settings_repository.dart` (D03-191). Nothing in S03-14 to S03-18
regressed: their tests, and the tests from rounds 12b and 13b, pass in both runs.

### Results of analyze and test (round 14c)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | only round 14a's `map_point_test.dart` fix (generated code up to date) |
| `flutter analyze` at `6ee0561` with round 14a's fix | No issues found! (without it: 1 error, round 14a's observation 290) |
| `flutter analyze`, with QA's tests | No issues found! |
| `TZ=UTC flutter test`, with QA's tests | 5,057 passed, 13 skipped, 0 failed (about 29 minutes) |
| `TZ=America/Chicago flutter test`, with QA's tests | 5,066 passed, 4 skipped, 0 failed (about 29 minutes) |

Both runs have the same 5,070 tests. The skips differ between the zones
only by the zone twins (tests that run only in Central time, or only
outside it). In both runs, the skips include the seed-map writer
(`SEED_MAP_BACKUP`) and round 13b's observation 271 test, which stays
skipped. Every test from rounds 12b, 13b and 14c and from the developer's
fixes passes in both runs. So do the tests in `map_point_test.dart`, with
round 14a's fix.

QA added 23 tests in 2 files. All of them pass and none is skipped. Beside
round 13b's 7 unskipped tests (5 places in the code: D03-190, D03-191,
D03-192, and D03-193 in two places, one a loop of 3), QA replaced the stale defect comments with "fixed; re-checked
in QA round 14c" and dropped `skip: false`. Only those comments and that
argument changed.

| File | Tests | For |
| --- | --- | --- |
| `app/test/features/log/logged_position_round14c_qa_test.dart` | 14 | D03-190: photos ready at 3 s ("Saving photos…", then "Finding your position…" only until 5 s, saved without a position, a fix at 6 s writes nothing); no photos and no fix (saved at 5 s, the fix just after writes nothing); a refused write after 8 s of photos, the fix at 10 s, a second Save stores it at once with one request; Back and Discard while a photo is prepared, the fix coming during and after (nothing written); editing an entry logged with and without a position while Save waits 10 s for a photo (no request, never "Finding…", the position unchanged). D03-193: "Finding your position…", "Saving photos…" (the new and the "Edit entry" form) and "Save" at 320, 360 and 411 dp with 1.0x, 1.3x and 2.0x text in both themes: no overflow; the button is on screen and at least 48 by 48 dp; Back is at least 48 dp, at the left; the title sits between them and is at least two glyphs wide; the button's semantics label is the whole label, with its enabled state. Also the form's tap target and contrast guidelines with "Save" at 320 dp 2.0x and 411 dp 1.0x |
| `app/test/core/data/entry_location_round14c_qa_test.dart` | 9 | Through the app's own providers over a fake geolocator platform (`GeolocatorPlatform.instance`). D03-192: the app closed with the prompt up; refused for good; the map or the camera asking first and refused; the map asking first with location off; the prompt allowed then location turned off before the fix; location turned off while the prompt is up, then refused; permission already given, location off at the first form. D03-191: a restore with `backupServiceProvider` onto a phone with records of its own; a phone restoring its own backup (observation 310) |

QA mutation-checked its new tests in a copy of `app/` in the scratchpad,
never in the repository's `lib/`:

- with `Text` in place of `_SaveLabel`, all 8 D03-193 tests fail;
- without D03-192's `remove`, the "map asks first with location off" test
  fails;
- without the two keys in `clearedByRestore`, both restore tests fail.

The D03-190 tests added here guard the behaviour around the fix. The fix
itself is pinned by round 13b's test and the developer's two.

### Re-checks of D03-190 to D03-193

QA read:

- the handoff dated 2026-12-02 ("round 13b's defects");
- the diff of `0af4c8b`: the three `lib/` files, the developer's two test
  files, and the edits to five QA test files;
- `_EntryForm`'s save path as it is now;
- `afterRestore` in `lib/core/app/backup.dart`, with the screen that calls
  it (`backup_screen.dart`'s `service.restore`).

- **D03-190 (a late fix while Save waits for photos): closed.** After
  `await _photos.idle` and `await position.future`, the entry takes
  `_position`. The request's own `then`, registered in `initState` before
  the wait's, sets it. There is no `await` between that read and
  `entries.add`, so a fix can't change the entry once it is being written.
  - *NFR-8, one request per new form.* `entryLocationProvider` is still read
    only in `initState` for a new entry (QA's grep of `lib/`). A refused
    write, a second Save and a 10 s wait for photos keep it at 1, and the
    edit form asks 0 times.
  - *"Finding your position…" only during the 5 s.* It shows only while
    `_PositionWait` hasn't finished. With photos ready at 3 s it shows from
    3 s to 5 s (seen at 3.0 and 4.7 s, gone at 5.2 s). With photos ready at
    8 s it never shows (the developer's test), and on the edit form it
    never shows.
  - *Nothing written after the entry is saved or the form has closed.* QA
    tried a fix at 6 s after a save without one, a fix just after the 5 s
    with no photos, and a fix during and after Discard's wait for photos.
    Each time there was no entry, or the saved entry's `updatedAt` was
    unchanged, and nothing was thrown.
  - *Edits.* QA edited an entry logged with a position and one without,
    while Save waited 10 s for a photo: "Entry updated", and the three
    logged columns as they were (AC5; `update` can't write them).
- **D03-191 (a restore brings back the old phone's records): closed.**
  - *The list.* `SettingKeys.clearedByRestore` now holds the reminders' two
    keys, `location.askedForEntries` and `location.permissionAsked`.
  - *The app's real restore step.* `backupServiceProvider` removes each key
    in `afterRestore`. `BackupService.restore` runs it after the swap and
    the reopen, and `BackupScreen` calls that `restore`.
  - *QA's test.* It restores phone A's backup, with all four phone records
    set, onto a phone B that had records of its own, through
    `backupServiceProvider`. None of the four is left, and A's other
    settings (`lastPropertyId`) are kept. B's first new entry form, through
    `entryLocationProvider`, shows the prompt once and records both again,
    and the next form asks nothing. The developer's test does the same for
    a fresh B.
  - *The two QA tests that pin the list.* In
    `restore_scheduled_at_round10b_qa_test.dart` and
    `backup_restore_qa_test.dart`, the developer listed both keys after
    the reminders' two, in that order, with a comment naming D03-191. QA
    agrees with these edits. In `backup_restore_qa_test.dart`, the
    comment's "the source has neither" holds: the test compares every
    setting except the device id between the source and the restored
    phone, so a location record in the source would fail it.
  - *Left as they are.* A restore onto the same phone can show the prompt
    a second time (observation 310). Android's own backup (observation
    274) is untouched.
- **D03-192 ("location off" spends the prompt): closed.** `request` still
  records `location.askedForEntries` before asking. It removes the record
  only when it asked, the answer is `LocationOff`, and
  `location.permissionAsked` isn't set. QA's cases, through the app's own
  providers:
  - *The app closed with the prompt up* can't ask twice. Both records are
    written before `requestPermission`. After the next start, with
    location off and then on, no form asks (0 prompts) and the record
    stays.
  - *A refusal* keeps the prompt spent through later forms with location
    off and on: denied (the developer's test) and denied for good (QA's).
  - *The map or the camera asking first.* All of them ask through
    `locationServiceProvider`, whose adapter records
    `location.permissionAsked`. If the user refuses, entry forms never ask,
    with location on, off or on again. If the user allows, entry forms use
    the permission (the developer's test). With location off, nothing is
    recorded, and the first entry form with location on shows the prompt
    once.
  - *Location turned off after the prompt has shown*, before the fix or
    while the prompt is up: the prompt stays spent. With location still
    off, the next form asks nothing. With it on, the form gets the fix with
    no prompt.
  - *Permission already given in Android's settings, location off at the
    first form:* the record is removed, and no prompt is ever shown, since
    Android has nothing to ask.
  - *The app closed between the write and the removal.* When location is
    off, the record is written and removed a few milliseconds apart. If
    the app closed in between, the prompt would stay spent unseen, as
    before the fix. QA accepts that window.
- **D03-193 (the labels overflow the app bar): closed.** `_SaveLabel`
  limits the label to 40% of the screen's width and scales it down on one
  line (`FittedBox`, `BoxFit.scaleDown`). The `Text` keeps the whole
  string.
  - *What QA checked.* Each of the three labels, and "Saving photos…" on
    the "Edit entry" form too, at 320, 360 and 411 dp with 1.0x, 1.3x and
    2.0x text, in both themes.
  - *Results.* Nothing overflows. The button lies on screen and is at
    least 48 by 48 dp. Back (48 dp) is at the left, with the title between
    them. Screen readers get the button with the whole label and its
    enabled state: "Save" is enabled, the two wait labels are disabled.
    "Save" is never scaled.
  - *Guidelines.* The form passes the tap target and text contrast
    guidelines with "Save". The two wait labels are on a disabled button,
    which the guidelines skip.
  - *QA's probe, in the test font.* Each glyph is 1 em wide, about twice
    Roboto's average. Whatever the user's text size, "Finding your
    position…" is drawn at 0.41 of the text size on 320 dp, 0.47 on
    360 dp and 0.53 on 411 dp; "Saving photos…" at 0.65, 0.73 and 0.83.
    The title keeps 80 dp on 320 dp, 104 dp on 360 dp and 135 dp on
    411 dp. These agree with the developer's Roboto figures (about 0.9x
    to 1.15x text).
  - *The title.* While a wait label shows, the button grows from 80 dp
    ("Save" at 1.0x) to about 150 dp, so the title is cut shorter for that
    time (observation 311).

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | A new form, by any route, asks once with a 30 s timeout; editing never asks | As in round 13b; QA's round 14c refused-write, second-Save and edit-form tests (1 and 0 requests) | PASS |
| 2 | Stored with the entry; "Finding your position…" and at most 5 more seconds; none after a refusal, location off, a timeout or an error; observation 102; `created_at` | Round 13b's D03-190 test and 4 D03-193 tests, unskipped; `logged_position_fixes_test.dart` (5); QA's 6 D03-190 tests and 8 D03-193 tests (both themes, three widths, three text sizes, three labels, the edit form) | PASS |
| 3 | The first new form asks once and records `location.askedForEntries`; never again after a refusal; a later permission used; not after the map or camera | Round 13b's D03-191 and D03-192 tests, unskipped; `entry_location_fixes_test.dart` (6); QA's 9 tests through the app's providers and `backupServiceProvider`; observation 310 | PASS |
| 4 | S01-11 AC5's taps save; the prompt isn't one of LOG-1's taps and shows at most once per install | As in round 13b; QA's "app closed with the prompt up" and refusal tests; observation 310 (a restore onto the same phone) | PASS |
| 5 to 9 | As in round 13b | Unchanged paths; their tests pass in both runs; QA's edit-form tests (AC5) | PASS |
| 10 | On a phone | Checklist items 100, 101, 130 and 131 | Needs device |
| 11 | `lib/` searched: only new entries ask; the request is dropped when the form closes | QA's grep of `lib/` again: `entryLocationProvider` is read only in `_EntryForm.initState` with no saved entry; `currentPosition` is called only by the map, "Place on map", the camera intake and `PhoneEntryLocation`; there is no position stream. Observation 270 stands | PASS |

### Owner's device checklist, added in round 14c

130. **D03-193 on a phone:** on the smallest phone at hand, with Android's
     font size at its default and at its largest, open a new entry form
     and tap Save at once. "Finding your position…" shows on one line in
     the app bar beside Back and part of "Log work", readable. Then add a
     camera photo and tap Save while it is prepared: "Saving photos…" shows
     the same way. With TalkBack on, each is read in full as a disabled
     button.
131. **D03-191 on a phone:** on phone A, log an entry (allow location) and
     export a backup. On phone B, freshly installed, restore it and open a
     new entry form: Android's location prompt shows once, and a second
     form doesn't show it.

### Observations (round 14c; not defects)

310. **A restore onto the same phone can show the entry form's prompt a
     second time** (S03-19 AC4, D03-191's fix; for the analyst, low).
     `clearedByRestore` can't tell another phone's backup from this
     phone's own. So a phone that refused once and then restores its own
     backup shows Android's prompt again on its next new form (QA's test
     pins today's behaviour). AC4 says "at most once per install". The
     reminders' prompt has worked the same way since Q97. QA suggests
     accepting it: it takes a restore, Android 11 and later treat a second
     refusal as "don't ask again", and asking again after a restore is
     more useful than never asking. Otherwise AC4 could say "once per
     install, and once more after a restore".
311. **Q160: shrinking is enough for v0.3.0, but not for NFR-10** (QA's
     view, for the analyst). For the MVP it is fine: nothing overflows,
     the label is read in full, and it shows only briefly on a disabled
     button. But NFR-10 asks for layouts that hold up at 200% text, and
     this label is drawn at about 0.9x to 1.15x text (Roboto) whatever the
     user's text size. A user at 2.0x sees the wait in text half the size
     they chose. While it shows, the button also grows from about 80 to
     150 dp and the title is cut shorter. When NFR-10 is taken up, QA
     prefers keeping "Save" and showing the wait as a small progress
     indicator in the button, with the label as its semantics and tooltip,
     plus full-size text under the app bar (or a
     `LinearProgressIndicator` with it). QA's tests that find the label as
     text in the button would change with it.
312. **`_PositionWait.future`'s fix is no longer used** (D03-190's fix;
     trivial). Save now only awaits it and then reads `_position`. Its
     comment ("The fix, or null when none came in time") could say instead
     that it only marks the end of the wait.

### Sprint 3 status after round 14c (S03-19 only)

| Story | Status | Open defects |
| --- | --- | --- |
| S03-19 | Done | None. AC10 needs a phone (items 100, 101, 130 and 131). Observations 310 to 312 and Q160 are for the analyst. |

## Round 14d: S03-33

Round 14d, on 2026-12-03, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`), after `git reset --hard 97c0268` ("Merge S03-33 for
Sprint 3": `sprint-03` with every Sprint 3 QA round so far and the
developer's `7ff4e0a`). This round's defects start at D03-230, its
observations at 320 and its device checklist items at 140.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S03-33 The discard dialog only says photos are in the gallery when they are | 5 | 5 | 0 | 0 (item 140 for a phone) | Done |

**S03-33 is Done.** No defect was found. The fix touches four `lib/`
files: `photo_messages.dart`, `photo_list.dart`, `document_list.dart` and
`entry_form_screen.dart`. QA read the diff `4347884..97c0268`, which
changes no other `lib/` file. The sentence is exact. It now depends only
on the real gallery-copy states of the form's new camera items. The
developer's claim that the tests catch the bug holds (below). Nothing in
S03-14 to S03-18 regressed: their tests, and QA's from rounds 11a, 12b and
13b, pass in both runs.

### Results of analyze and test (round 14d)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (generated code up to date) |
| `flutter analyze`, with QA's tests | No issues found! |
| `TZ=UTC flutter test`, with QA's tests | 5,177 passed, 13 skipped, 0 failed (about 15 minutes) |
| `TZ=America/Chicago flutter test`, with QA's tests | 5,186 passed, 4 skipped, 0 failed (about 15 minutes) |

Both runs have the same 5,190 tests. That is the developer's 5,123 at
`7ff4e0a` (based on `6d504d5`, without rounds 14b and 14c), plus those two
rounds' tests, which the merge brought in, and QA's 21. As in round 14c,
the skips differ between the zones only by the zone twins. QA's and the
developer's S03-33 tests skip nothing and pass in both runs. So do every
test of S03-14 to S03-18 and QA's from rounds 11a, 12b and 13b. Logs are in
the shared scratchpad under `qa14d/`.

QA added 21 tests in 2 files. All of them pass and none is skipped. No
production code was changed.

| File | Tests | For |
| --- | --- | --- |
| `app/test/core/widgets/discard_gallery_chain_round14d_qa_test.dart` | 11 | AC1 from the real states. The real `PhotoIntake` and `AttachmentService`, on real files, with `FakeGallerySaver` answering `saved`, `refused` or `failed`, feed a `FormPhotoList` and a `FormDocumentList`; the sentence is built as `_confirmLeave` builds it. Covered: a camera photo saved, refused and failed; camera receipts refused, failed and saved; gallery-picked photos, a gallery-picked receipt photo and a PDF never count (and nothing is saved to the gallery), alone or beside camera items; 2 camera photos and 3 camera receipts mixed (3 not saved, one count); the singular for 1 and the plural for 2, 3 and 4; a camera photo or receipt removed from the form stops counting; a camera placeholder counts as not saved until its copy is known, a gallery placeholder never; a camera photo that fails to prepare leaves no count; an edited entry's saved photos never count |
| `app/test/features/log/entry_form_discard_gallery_round14d_qa_test.dart` | 10 | AC2 on the form: a gallery photo, camera photos saved and failed, a gallery receipt photo, two failed camera receipts and a PDF ("Discard 3 new photos and 4 files?" with the sentence for 3, the whole text exact; Discard deletes 3 photos and 4 files); the same with every camera copy saved (the old sentence); a gallery receipt photo alone (no sentence); a failed camera photo deleted in the viewer before Back (the viewer's dialog has no "copy stays", then the old sentence). "Edit entry" with a saved camera photo and receipt whose copies failed: a new saved camera photo gives the old sentence, a new gallery photo none. AC3 on Property details: a camera document photo's "Remove", failed (no gallery sentence) and saved ("The copy in the phone's gallery stays."). AC4: that longest dialog at 320 dp with 2.0x text in both themes: no exception; the content not cut (`didExceedMaxLines` false); the dialog within the screen; "Keep editing" and "Discard" each scrolled into view, on screen and at least 48 dp high; both guidelines; "Keep editing" keeps the form and Discard closes it |

**The developer's claim, checked.** In a copy of `app/` in the scratchpad
(never the worktree's `lib/`), QA put the four `lib/` files back to
`4347884`. That is the merge's first parent, with the same four files as
`6d504d5`. QA then ran the new and changed tests:

- `entry_form_discard_gallery_test.dart`: 6 of 13 fail. These are exactly
  AC2's four not-saved cases (one failed; three with two refused; a saved
  photo and a failed receipt; one being prepared) and both AC4 tests.
  AC2's "every copy saved" and "only gallery-picked photos and a file" and
  all five AC3 tests pass, as the handoff says.
- `feature_gallery_copy_test.dart`: both pass (AC3 needed no fix).
- `discard_gallery_text_test.dart` doesn't compile (no
  `discardGalleryText`), so its 7 tests fail.
- The two changed tests (the D03-173 tests in
  `entry_form_photo_fixes_test.dart` and round 13b's file) each fail on the
  old sentence. The other tests in their files pass.
- QA's widget file: the 4 tests with a copy not saved fail. The 6 others
  (all saved, gallery-picked only, the edit form, Property details) pass.
  QA's chain file doesn't compile.

QA also mutated the fixed files in the scratch copy, one at a time. Each
time it ran five files: QA's two, the developer's widget and unit tests,
and round 13b's.

- Gallery placeholders counted as camera ones: QA's placeholder test and
  round 13b's D03-173 test fail.
- Every new document counted (picked files and gallery receipt photos as
  "not known"): 8 tests fail, among them the developer's "only
  gallery-picked photos and a file" and 6 of QA's.
- A copy not known yet counted as saved: 5 tests fail (the developer's
  unit and widget "not known yet" tests, two of QA's, round 13b's).

### Checks of S03-33's criteria

- **AC1, the real states.** `GalleryCopyState` has only `saved` and
  `failed`; "not known yet" is null.
  - *Photos.* `PhotoIntake.prepare` sets a camera photo's copy from the
    saver's answer: `saved` to `saved`, `refused` and `failed` to `failed`.
    S03-15 AC16's unit tests and QA's chain tests pin this. A gallery
    photo's copy is null, and `newCameraGalleryCopies` skips it by
    `origin`, so its null never counts. A camera placeholder adds a null
    (D03-173); a gallery placeholder adds nothing.
  - *Receipts.* `AttachmentService.attachPhoto` sets `saved` or `failed`
    for a camera receipt, and nothing for a gallery photo or a file. The
    list's `?document.galleryCopy` keeps only the ones that are set. A
    receipt that is still being attached isn't on the form yet
    (observation 320).
  - *The sentence.* `discardGalleryText` counts the items not `saved`.
    With none, it returns `photosYouTookStayText`, unchanged. With any, it
    gives only AC1's sentence for 1 or for n, through `photoCountLabel`
    (so "1,200 photos" too). QA compared the strings character by
    character with AC1: straight apostrophes, "isn't … deletes it." for 1,
    and "aren't … deletes them." from 2.
  - *Only new items.* `newPhotos` and `_prepared` hold only items added on
    the form. A photo or receipt deleted from the form leaves them, and an
    entry's saved items never count (QA's edit-form tests).
- **AC2.** The developer's six cases pass, and so do QA's four mixed cases
  and two edit-form cases. "Keep editing" and Discard are unchanged:
  `_confirmLeave`'s diff touches only the text. Discard while a photo is
  prepared (D03-173), and Back while Save runs (D03-170), are pinned by
  `entry_form_photo_fixes_test.dart` and round 13b's tests, which pass.
- **AC3.** QA grepped `lib/` for every text that claims a gallery copy:
  - `galleryCopiesStayText` ("The copy in the phone's gallery stays.",
    "Copies in the phone's gallery stay.") is used in three places. The
    viewer's "Delete this photo?" uses `item.hasGalleryCopy`.
    `DocumentsSection`'s "Remove" uses `item.hasGalleryCopy`; that section
    serves the entry form, the Entry screen and Property details.
    `deletedWithText` takes `anyInGallery`: the Entry screen sets it from
    `photos.any(hasGalleryCopy) || files.any(hasGalleryCopy)`, a feature's
    sheet from `photos.any(hasGalleryCopy)`.
  - `PhotoItem.hasGalleryCopy` is `origin == camera && galleryCopy ==
    saved`. `DocumentItem.hasGalleryCopy` is `galleryCopy == 'saved'` from
    the repository, and `== GalleryCopyState.saved` on the form
    (`documentItemOf`). So each dialog says a copy stays only for `saved`.
  - `photoOriginLine` says "Also in the phone's gallery" only for camera
    and `saved`, and "Not in the phone's gallery" for `failed`.
  - `photosOnPhoneText` ("Photos you take in the app are also saved to the
    phone's gallery") is a general statement. `notInGalleryText` follows
    it and counts the camera photos whose copy isn't saved (S03-15 AC11,
    out of scope as the story says).
  - No other `lib/` text says the gallery holds a copy. The developer's
    AC3 tests (5 on the entry, 2 on a feature) and QA's two on Property
    details pass.
- **AC4.** The developer's two tests (the sentence for 2) pass. So do QA's
  two, with the longest title, the sentence for 3 and both buttons. The
  dialog is `scrollable: true`, and its content is a plain `Text` with no
  `maxLines`.
- **AC5.** QA read the diff of the two changed files. In each, only the
  expected sentence changed (to the sentence for 1), with a comment naming
  S03-33. No other assertion, setup or name changed. Both tests have a
  camera photo still being prepared when Back is pressed, so its copy
  isn't known yet and AC1's sentence for 1 is right. Round 13b's test also
  has a prepared gallery photo and a gallery photo being prepared, which
  rightly don't count. The three unchanged files rightly keep the old
  sentence:
  - `photo_item_test.dart` pins the constant `photosYouTookStayText`,
    which stays as the sentence for "every copy saved".
  - `entry_photos_test.dart`'s S03-16 AC5 test takes one camera photo,
    which the scripted intake's default (`preparedPhoto`) makes `saved`,
    and picks one gallery photo: one camera copy, saved.
  - `entry_documents_test.dart`'s S03-18 AC8 test takes one camera
    receipt, `saved` by `FakeAttachmentService.cameraGalleryCopy`'s
    default, and picks a gallery photo and a PDF, which don't count.

  QA's grep finds no other test that pins the old sentence.

| # | Criterion | Evidence | Result |
| --- | --- | --- | --- |
| 1 | The gallery sentence from the camera items' copies: every one saved, the old sentence; any not saved, the sentence for 1 or n counting only those, a copy not known yet not saved; none from the camera, none; receipts in one count | `discard_gallery_text_test.dart` (7); QA's chain tests (11), with the real intake and attachment service answering `refused`, `failed` and `saved`; reading `newCameraGalleryCopies` and `discardGalleryText`; the old-`lib/` run and three mutations | PASS |
| 2 | On the form with a fake camera and gallery saver: the six cases; "Keep editing" and Discard as before | `entry_form_discard_gallery_test.dart` AC2 (6); QA's widget tests (4 mixed, 2 on "Edit entry"); the D03-170 and D03-173 tests in `entry_form_photo_fixes_test.dart` and round 13b's file pass | PASS |
| 3 | The other dialogs say a copy stays only when an item has a `saved` copy; a test pins each with only failed copies | QA's grep of `lib/` (above); `entry_form_discard_gallery_test.dart` AC3 (5), `feature_gallery_copy_test.dart` (2), QA's Property details tests (2) | PASS |
| 4 | The longer sentence at 320 dp with 2.0x text in both themes: no overflow, "Discard" reachable, the guidelines | `entry_form_discard_gallery_test.dart` AC4 (2); QA's AC4 tests (2), with the longest title and both buttons | PASS |
| 5 | The tests that pinned the old sentence: those with a copy not saved updated with a comment naming S03-33, the others unchanged | QA's reading of the diff of the two changed files and of the three unchanged ones (above) | PASS |

### Q170 (QA's view, for the analyst)

QA agrees with the analyst's answer: the cautious wording is acceptable,
and neither Discard nor the dialog should wait. The overstatement is
harmless. Discard already waits for photos being prepared (`await
_photos.idle`) before it deletes the app's files, and a gallery copy saved
in the meantime stays. So a photo that the dialog said Discard deletes can
survive in the gallery, but never the other way round.

One correction to the answer's reason: preparing a camera photo can take
up to 30 s, not "seconds". A camera photo with no EXIF position waits for
the phone's position (`locationTimeout`, S03-15 AC7) before its gallery
copy is saved. The "not known yet" window is as long as that wait
(observation 321). That doesn't change the answer, since the text stays on
the safe side. If it is ever worth refining, the dialog could rebuild its
text as the form's photos change (a `ListenableBuilder` on the form's
photo list). The sentence would then change to the old one if the copy is
saved while the dialog shows, as it already does on the next Back after
"Keep editing" (the developer's test).

### Owner's device checklist, added in round 14d

140. **S03-33 on a phone with Android 7 to 10:** turn storage access off
     for Wildlife Plan Tracker. On a new entry, take a photo with "Add
     photos" and a receipt with "Add receipt photo". The "wasn't saved to
     the phone's gallery" message shows once. Press Back: "Discard 1 new
     photo and 1 file?" with "They haven't been saved with the entry. 2
     photos you took aren't saved in the phone's gallery, so Discard
     deletes them.", and at the largest font size every button can be
     reached. Tap "Keep editing", turn storage access on, take one more
     photo, and remove the first photo and the receipt from the form. Back
     then shows "Photos you took are still in the phone's gallery.", and
     after Discard that photo is in the gallery's "Wildlife Plan Tracker"
     album.

### Observations (round 14d; not defects)

320. **A receipt still being attached isn't in the discard dialog**
     (S03-18 AC8, the receipt side of D03-173; for the analyst, low; from
     reading the code). After "Add receipt photo", the photo is copied and
     its gallery copy saved before it joins the form: `_addReceiptPhoto`
     awaits `addReceiptPhoto`, with no placeholder and nothing in
     `_canLeave`. If Back is pressed in that time (normally under a
     second), the receipt isn't counted, in the title or the gallery
     sentence. With nothing else new, the form closes without asking.
     When the attach finishes, the `!mounted` branch discards the app's
     copy, so if its gallery copy failed, the only copy is gone without a
     word. S03-33 didn't change this. A placeholder, or `_canLeave`
     waiting for the attach as it does for photos being prepared, would
     close it.
321. **A camera photo's gallery copy waits for the position** (S03-15
     AC7, AC15; for the analyst, low). `PhotoIntake.prepare` asks for the
     phone's position (up to 30 s) before it saves the gallery copy, so
     "as soon as the camera returns" can be 30 s later. In that time the
     discard dialog says the photo isn't saved in the gallery (Q170, as
     AC1 says), and if the app is closed in that time, no gallery copy is
     ever made. Saving the gallery copy before asking for the position
     would shorten both.
322. **"1 file" in the title and "1 photo you took" in the sentence**
     (S03-33 AC1; trivial). With a saved camera photo and a camera receipt
     whose copy failed, the dialog says "Discard 1 new photo and 1 file?"
     and then "1 photo you took isn't saved…", which means the receipt.
     AC1 counts receipt photos with photos on purpose, and it reads
     clearly enough. QA notes it only in case the wording is revisited.

### Sprint 3 status after round 14d (S03-33 only)

| Story | Status | Open defects |
| --- | --- | --- |
| S03-33 | Done | None. Device checklist item 140 is for a phone. Observations 320 to 322 and QA's view on Q170 are for the analyst. |
