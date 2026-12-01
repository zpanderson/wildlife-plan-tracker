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
