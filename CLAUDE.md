# Wildlife Plan Tracker

An offline-first Flutter app (Android first) for tracking a Texas landowner's
annual progress against their wildlife management plan: guided plan import,
activity logging, 3-of-7 compliance tracking, seasonal reminders, census, map,
photos, Google Drive sync and a year-end PDF report.

- Requirements: `docs/requirements.md` (exported from the requirements doc; every
  requirement has an ID and a release: MVP, Next, Later).
- Sprint backlogs: `docs/backlog/sprint-NN.md`. QA reports: `docs/qa/`.

## Team workflow

Four agents in `.claude/agents/`, coordinated by the main session:

1. **analyst** writes `docs/backlog/sprint-NN.md`: small stories (`SNN-M`) traced
   to requirement IDs, with Given/When/Then acceptance criteria tagged
   `[unit]`, `[widget]` or `[manual]`.
2. **developer** implements stories in order with tests, runs analyze and tests,
   then sets `Status: Ready for QA` with a handoff note.
3. **qa** verifies each criterion with evidence, adds missing tests, and writes
   `docs/qa/sprint-NN-report.md`. Stories end `Done` or `Failed QA` with defects
   (`DNN-M`), which go back to the developer.

0. **architect** reviews foundations and designs risky areas before they are
   built (data model, migrations, sync, map, reports), writing
   `docs/design/<topic>.md`. Its proposed changes go to the analyst as stories.
   Accepted architecture decisions (D1, D2, ...) and the owner's design
   decisions are kept in `docs/design/decisions.md`; everyone follows them.

### Models and effort (set by the owner on 2026-11-30)

Pick the model and effort for each task; architecture must be right first time,
because refactoring later is expensive.

| Work | Model | Effort |
| --- | --- | --- |
| Architecture and design (architect): foundations review, map, sync, reports | Fable | high (xhigh only where a gain is shown) |
| Stories and acceptance criteria (analyst) | Opus | high |
| Code and tests (developer) | Opus | high |
| Verification (qa) | Opus | high |
| Mechanical tasks: reading web pages, small edits | Sonnet | low |

The agent definitions set these; the main session overrides them only for a
stated reason. Run at most two or three agents at once to stay within usage
limits.

Agents do not commit. The main session does:

- Each sprint runs on a branch `sprint-NN`, pushed often so nothing is lost.
- After a developer batch, the main session commits it to the branch
  (`S01-3: <imperative summary>`). QA verifies that commit in its own git
  worktree, and its tests and report are merged back.
- When every story is `Done`, the main session bumps the app version in
  `app/pubspec.yaml`, writes the release notes in `docs/releases/v0.N.0.md`
  and merges the branch to `main`. The main session then starts the Release
  button run itself (`gh workflow run ci.yml --ref main -f version=v0.N.0`;
  the owner authorized this on 2026-11-30), watches it and reports the
  result. The owner can also release with the button (Actions, CI, Run
  workflow on `main`) or by pushing the `v0.N.0` tag; this cloud session's git
  proxy can't push tags.
  CI checks the version, builds and signs the APK, and publishes a GitHub
  Release with the APK attached and those notes as its description
  (`docs/releasing.md`).

## Definition of done

- Every acceptance criterion has a passing test or a recorded manual check.
- `flutter analyze` reports no issues; `flutter test` passes.
- Generated code is up to date (`build_runner`).
- No secrets, keys or OAuth client IDs in the repository.
- The story's status and handoff note are updated in the sprint file.

## Test rules (owner, 2026-12-05, O58; `docs/design/review-v0.4.0.md`)

- **T1.** A test is filed by what it tests. QA's tests for a unit go in that
  unit's one QA file (`<unit>_qa_test.dart`) or as a `group('QA …')` in its
  test file. No file is named for a round; the round goes in the test's name.
  Existing files move only when a story rewrites their unit (merge on touch).
- **T2.** No test file imports another test file. Shared helpers live in
  `test/support/`. A scan pins it with an allow-list of today's imports that
  can only shrink (S05-23).
- **T3.** An "(as built)" test names its observation or defect. When the
  observation is closed "No change", the name loses "(as built)". When the
  behavior is fixed, the fixing story deletes it. Each QA report lists those
  that remain, with why.
- **T4.** A full local run is the committed file shards (S05-22), each named in
  the handoff with its count, never folder groups made up for the run. Until
  S05-22 lands, folder groups are used.

## Stack

| Concern | Package |
| --- | --- |
| Widgets | material_ui (Flutter 3.47+ replaces `package:flutter/material.dart` with it) |
| State | flutter_riverpod (plain providers, no codegen) |
| Navigation | go_router |
| Local database | drift + drift_flutter, build_runner + drift_dev (dev) |
| IDs | uuid |
| Dates and formatting | intl |
| Text length (user-perceived characters) | characters (dart.dev) |
| Checksums (backup manifest, S03-26) | crypto (dart.dev) |
| Source scans in tests (dev only; D03-50, S04-37) | analyzer (tools.dart.dev) |
| Map tile requests (S03-8's tile store) | http (dart.dev) |
| Map icon paths (S04-6's picture library: SVG path text to a `Path`) | path_parsing (flutter.dev) |
| Fake photo picker in tests (dev only, S03-15) | image_picker_platform_interface (flutter.dev) |
| Attach and open plan documents | file_picker, open_filex, path_provider, path |
| Open links and phone numbers | url_launcher |
| Reminders | flutter_local_notifications + timezone |
| Map (Sprint 3) | flutter_map + latlong2, showing USGS National Map imagery (public domain; no API key). Tile source set in one place. |
| Photos (Sprint 3) | image_picker; flutter_image_compress (display copies), native_exif (date and GPS, O21; it replaced exif) and gal (copies of camera photos in the gallery), approved by the owner on 2026-11-29 provided each is still actively maintained when added (if not, ask the owner). image_picker, flutter_image_compress and gal were added in S03-15. exif was not, because it has had no release since 2023-10; the owner chose native_exif instead (O21, 2026-12-01) |
| Address lookup (Sprint 4, O24, O29) | geocoding and its Android half geocoding_android, named directly (Baseflow, Android's Geocoder), approved by the owner on 2026-12-03. Added in S04-1: geocoding 5.0.1, geocoding_android 5.1.0 (with geocoding_platform_interface 5.0.0). Only `core/platform/address_lookup.dart` imports them |
| Backup and restore (Sprint 3) | archive (writing and reading the zip) and share_plus (the share sheet), approved by the owner on 2026-11-30 provided each is still actively maintained when added (if not, ask the owner) |
| Report fonts and form (Sprint 6) | Assets, not packages. Liberation Sans (regular, bold, italic, bold italic) and Liberation Serif (regular) 2.1.5, SIL Open Font License 1.1, in `assets/fonts/` with the license in `assets/licenses/` (S06-10, O65). TPWD's PWD-888 wording and logo in `assets/forms/`, credited to TPWD (S06-2, O63) |
| PDF report (Sprint 6, S06-11; O69) | pdf 3.13.1, with the four packages it requires, approved by the owner on 2026-12-08: barcode, qr, bidi and image. The app imports none of the four; only `core/report/pdf/` imports `pdf` |
| Attached PDFs as report pages (Sprint 6, S06-15; O72) | pdfrx 3.7.0 and pdfrx_engine 0.10.7 (PDFium), with the four packages they require, approved by the owner on 2026-12-10: pdfium_dart, pdfium_flutter, rxdart and synchronized. In `lib/`, only `core/platform/pdf_pages.dart` imports them. Tests (dev only) also name pdfium_dart and ffi (dart.dev) to read words back through PDFium |
| Form measuring scripts (dev only, run by hand, never in CI; O65) | Python 3 in `tool/forms/` with pdfminer.six, and Pillow for `overlay.py`'s pictures (O69), pinned in `tool/forms/requirements.txt`. TPWD's Word and PDF files are fetched by address and checked by SHA-256, never committed (S06-17) |
| On-device test (dev only; D07-7) | integration_test (Flutter SDK), for CI's Android emulator report build |
| Reading a scanned plan (Sprint 14; O95, O96) | google_mlkit_text_recognition 1.0.3 with the package it requires, google_mlkit_commons 1.0.3, approved by the owner on 2026-12-23. The bundled Latin model, on the phone. ML Kit sends Google usage statistics, never the plan, and the app says so. In `lib/`, only one file in `core/platform/` imports them |
| Later sprints | geolocator, image_picker, printing, google_sign_in, googleapis, workmanager |

Add packages with `flutter pub add <name>` so the latest compatible version is
pinned in `pubspec.lock`. Package policy (set by the owner on 2026-11-29):

- Packages listed above, including the "Later sprints" row, are approved.
- Packages published by the Flutter or Dart teams (verified publisher
  `flutter.dev`, `dart.dev` or `tools.dart.dev`) may be added without asking;
  record each one in this table and in the story's handoff note.
- Anything else needs the owner's approval first. List it, with what it is for,
  in the sprint file's open questions and leave it out until approved.

## Layout

```
app/                         Flutter project (package: wildlife_plan_tracker)
  assets/catalog/            practices.json, species.json (starter catalog, data not code)
  assets/forms/              the PWD-888 as data (wording, fields, measured layout) and TPWD's logo
  assets/fonts/              the report's fonts (Liberation, OFL 1.1)
  lib/
    main.dart, app.dart      entry point, router, theme
    core/app/                app-wide state: route names, current property,
                             todayProvider, selected year, plan and dashboard
                             providers, screen notices
    core/widgets/            widgets used by more than one feature
    core/domain/             pure Dart: models and rules (no Flutter or Drift
                             imports, nothing from outside core/domain/, no
                             clock or time zone reads)
    core/domain/census/      census rules: species, visible acres by date,
                             TPWD's herd figures, count lines (census.md)
    core/data/               Drift database, tables, repositories
    core/catalog/            catalog loading
    core/map/                map rules and the MapSurface seam (map.md, D21);
                             flutter_map types stay in core/map/surface/
    core/platform/           platform adapters behind interfaces (D10): files,
                             links, documents, network, device id, keeping
                             the screen on (screen_awake.dart, the tally)
    core/report/             the report's renderer and its isolate; only
                             core/report/pdf/ imports `pdf` (S06-11)
    features/<feature>/      screens and widgets: home, properties, plan,
                             import, log, schedule, settings, reports. A feature
                             imports core/ and itself, never another feature
                             (D10; test/core/layers_test.dart)
    features/log/census/     the Log work form's census parts, one file per
                             kind, mapped in census_parts.dart (census.md 6.4),
                             and the tally; there is no features/census (O75)
  test/                      mirrors lib/
docs/                        requirements, backlog, QA reports
tool/forms/                  Python scripts that measure TPWD's form (run by hand)
.github/workflows/           CI: analyze, test, build APK
```

## Conventions

- Offline first: screens read and write the local database; nothing in the core
  needs a network. Google services sit behind interfaces until credentials exist.
- Domain rules live in `core/domain/` as pure functions or small classes with
  unit tests. Key rules: timing windows may wrap the year (Dec–Feb); the 3-of-7
  rule counts activities, not practices; plans covering fewer than 4 activities
  get a warning (PLN-12); practices keep a stable `practiceKey` across plan
  versions.
- Every table row has: `id` (UUID), `createdAt`, `createdBy`, `updatedAt`,
  `updatedBy`, `deletedAt` (soft delete, for sync).
- Months are 1–12. Dates are stored in UTC; shown in local time.
- Compatibility (owner, 2026-11-30, O15): before v1.0, keep upgrades simple: a
  release upgrades the previous release's database through drift's
  make-migrations steps, and heavier migration safety work isn't needed. From
  v1.0, every release is backwards compatible: it opens and upgrades any
  earlier v1.x database, backup and data file without losing data. Design
  everything now so that this stays possible (`docs/design/decisions.md`).
- The seven activities are a fixed enum: habitatControl, erosionControl,
  predatorControl, supplementalWater, supplementalFood, supplementalShelter,
  census.
- Android: minSdk 24, applicationId `com.wildlifeplantracker.app` (final,
  owner's decision on 2026-11-30: it never changes). From v0.2.0, releases are
  signed with the owner's private release key, held only in GitHub Actions
  secrets; the committed debug key signs debug builds only.
- Large touch targets (at least 48 dp), light and dark themes.
- American English spelling everywhere: app text, identifiers, comments,
  tests and docs (color, center, meters, canceled, gray, license, -ize;
  owner, 2026-12-03, O34). Stored names never change (D6).
- Rules advise; validations block (NFR-15, a guiding principle set by the
  owner). Compliance rules and guidance show as advice with their source
  (or "Recommendation" with a reason) and never stop a save. Data
  validations block: numbers and their ranges, lengths, required fields,
  an end before its start, wildlife acres over total acres, future entry
  dates, and date ranges crossing Dec 31. A mismatch between related records
  (for example an account whose county is no longer on the property) is
  advice that highlights it, never a block, because the app itself may have
  caused it (O18). When a case is unclear, flag it to the owner rather than
  guessing.

## Commands

In this cloud environment Flutter is at `/opt/flutter`:

```
export PATH=/opt/flutter/bin:$PATH
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```

The Android SDK is not available in the cloud environment, so APKs are built by
GitHub Actions (`.github/workflows/ci.yml`). `flutter test` runs on the host and
needs no device.
