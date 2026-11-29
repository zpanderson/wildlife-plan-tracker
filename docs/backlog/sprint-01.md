# Sprint 01 backlog

Written by the analyst on 2026-11-28 from `docs/requirements.md` (export of
2026-11-28) and `CLAUDE.md`.

Status values: `Todo` → `In progress` → `Ready for QA` → `Done` or `Failed QA`.
Name tests after the story and criterion, e.g. `S01-4 AC2: ...`.

## 1. Sprint goal

The offline core on one phone, with no Google services: a landowner can create a
property, enter their plan with the guided import, log work against it, and see
progress and the 3-of-7 status on the home screen. Everything in this sprint
works in airplane mode.

### Shared labels and formats

Several stories use these. They are exact: widget tests and QA check them as
written.

| Thing | Values and format |
| --- | --- |
| Activities, in enum order | `habitatControl` "Habitat control", `erosionControl` "Erosion control", `predatorControl` "Predator control", `supplementalWater` "Supplemental water", `supplementalFood` "Supplemental food", `supplementalShelter` "Supplemental shelter", `census` "Census counts" |
| Units (LOG-3) | `acres`, `miles`, `each`, `gallons`, `hours`, `head`. The label is the same lowercase word and is never made singular ("1 of 2 acres"). |
| Month short names | Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec |
| Window label | `<start>–<end>` with an en dash (U+2013) and no spaces, e.g. "Dec–Feb". A single month shows just the month, e.g. "May". Jan–Dec shows "Year-round". |
| Frequency label | "Once", "<n> times a year" (n from 2 to 99), "Weekly", "Monthly", "Ongoing" |
| Practice status (LOG-5) | "Not started", "In progress", "Done" |
| Activity state in the 3-of-7 card | "Met", "In progress", "Not started", "Not in plan" |
| Numbers (amounts, acres) | `NumberFormat('#,##0.##', 'en_US')`: 40, 12.75, 1,250 |
| Progress label (LOG-6) | `<logged> of <target> <unit>`, e.g. "40 of 60 acres" |
| Entry count | "No entries", "1 entry", "<n> entries" |
| Dates | `DateFormat.yMMMd('en_US')`: "Mar 14, 2026". A range is "Mar 14, 2026 – Mar 16, 2026" (space, en dash, space). |
| Money | `NumberFormat.simpleCurrency(locale: 'en_US')`: "$1,250.00" |
| Plan years | Ongoing: "2026 onward". Fixed: "2024–2028" (en dash). Same start and end: "2026". |

## 2. Stories

### S01-1 Project scaffold, theme, router shell and CI

Status: Done
Traces: NFR-1, NFR-5 (partial: themes and touch-target defaults), NFR-9 (partial: CI with a debug APK; signed APK later)

Plumbing story.

**Acceptance criteria**

1. Given the repository, when `app/pubspec.yaml` is read, then the package name
   is `wildlife_plan_tracker`; the dependencies include `flutter_riverpod`,
   `go_router`, `drift`, `drift_flutter`, `uuid`, `intl` and `file_picker`; the
   dev dependencies include `build_runner`, `drift_dev` and `flutter_lints`; and
   every version is pinned in `pubspec.lock`. Nothing outside CLAUDE.md's list is
   added unless the handoff note names it and says who approved it. [manual]
2. Given the Android project, when `app/android/app/build.gradle(.kts)` and the
   manifest are read, then `applicationId` is `com.wildlifeplantracker.app`,
   `minSdk` is 24 and the app label is "Wildlife Plan Tracker". [manual]
3. Given `app/analysis_options.yaml`, then it includes
   `package:flutter_lints/flutter.yaml`, turns on `strict-casts`,
   `strict-inference` and `strict-raw-types`, and excludes `**/*.g.dart`; and
   `flutter analyze` prints "No issues found!". [manual]
4. Given the app is pumped, when it starts, then a `NavigationBar` shows three
   destinations labelled "Home", "Entries" and "Properties", and "Home" is
   selected. [widget]
5. Given the shell, when the user taps "Entries" and then "Properties", then the
   body shows a screen whose AppBar title is "Entries" and then "Properties"; and
   when the user taps "Home" again, Home is shown with its earlier state (each tab
   keeps its own navigation stack). [widget]
6. Given the platform brightness is light, then `Theme.of(context).brightness` is
   light; given it is dark, then it is dark. Both themes use Material 3 and a
   `ColorScheme.fromSeed` with the same seed, and `themeMode` is
   `ThemeMode.system`. [widget]
7. Given the router, when it is sent to an unknown location such as `/nope`, then
   a screen shows "Page not found" and a button "Go to Home" that opens Home.
   [widget]
8. Given `.github/workflows/ci.yml`, when it is read, then it runs on `push` (all
   branches) and `pull_request`; uses `ubuntu-latest`; works in `app/`; sets up
   Java (the version the generated Gradle files need, 17 or later) and Flutter
   **3.50.1** pinned (stable channel, cached); and runs, in order: `flutter pub
   get`, `dart run build_runner build --delete-conflicting-outputs`,
   `git diff --exit-code` (fails if committed generated code is stale),
   `flutter analyze`, `flutter test`, `flutter build apk --debug`, then uploads
   `app/build/app/outputs/flutter-apk/app-debug.apk` as an artifact named
   `app-debug-apk`. [manual]
9. Given the workflow is pushed, when it runs on GitHub, then every step passes and
   the `app-debug-apk` artifact can be downloaded. [manual, checked by the main
   session after the commit; QA marks `Needs GitHub` if it cannot see the run]
10. Given the repository, then it contains no API keys, OAuth client IDs,
    release keystores or `google-services.json`. The only keystore is the
    debug-only one from AC11. [manual]
11. Given `app/android/keystores/debug.keystore` (a debug-only key generated with
    `keytool`, alias `androiddebugkey`, store and key password `android`, validity
    30 years), when `app/android/app/build.gradle.kts` is read, then the `debug`
    build type signs with it through a `signingConfigs` entry, the `release` build
    type does not use it, and the root `.gitignore` excepts this one file. Two debug
    APKs built on different machines therefore share one signature, so a new build
    installs over the old one without wiping data. The handoff note gives the key's
    SHA-1 fingerprint (`keytool -list -v`), which Google sign-in will need later.
    [manual]

**Notes for the developer**

- Create with `flutter create --project-name wildlife_plan_tracker --org com.wildlifeplantracker --platforms android,ios app`, then set `applicationId` and `namespace` to `com.wildlifeplantracker.app` and `minSdk = 24`. Keep the `ios/` folder so iOS stays possible (NFR-12); CI builds Android only.
- Delete the counter demo and its test. Put the app smoke tests (AC4–AC7) in `app/test/app_test.dart`.
- `lib/main.dart` wraps the app in `ProviderScope`. `lib/app.dart` holds `MaterialApp.router`, the light and dark `ThemeData` and the `GoRouter`. Use `StatefulShellRoute.indexedStack` with branches `/home`, `/entries`, `/properties`. Placeholder screens go in `lib/features/home/`, `lib/features/log/` and `lib/features/properties/`.
- Pick a green seed (e.g. `0xFF2E7D32`). Keep `materialTapTargetSize` at its padded default so controls are at least 48 dp. S01-10 checks contrast and tap targets with Flutter's accessibility guidelines.
- Generated files (`*.g.dart`) are committed. Make sure `app/.gitignore` does not ignore them.
- Do not add `flutter_local_notifications` or `timezone` yet; they arrive with reminders in Sprint 2.

**Handoff (developer, 2026-11-28)**

- **Needs a decision before QA (AC1):** one package outside CLAUDE.md's list is a direct dependency: `material_ui` 1.11.1. Flutter 3.50 deprecates `package:flutter/material.dart` (deprecated since 3.47), and `flutter create` now adds `material_ui` and imports `package:material_ui/material_ui.dart`. The deprecated import would make `flutter analyze` report deprecation issues on every widget file. **Approved by: the owner on 2026-11-29 (Flutter 3.50 deprecates package:flutter/material.dart in favour of material_ui; its own template uses it).** The main session needs to approve it and record that here. I removed the template's `cupertino_icons` because nothing uses it.
- Scaffold: `app/` created with the command in the notes, with Android and iOS. Pinned in `pubspec.lock`: `flutter_riverpod` 3.5.0, `go_router` 18.1.4, `drift` 2.35.4, `drift_flutter` 0.3.1, `uuid` 4.6.0, `intl` 0.20.3, `file_picker` 13.4.1. Dev: `build_runner` 2.17.1, `drift_dev` 2.35.3, `flutter_lints` 6.0.0. The counter demo and its test are deleted.
- Android: `namespace` and `applicationId` are `com.wildlifeplantracker.app`, `minSdk = 24`, label "Wildlife Plan Tracker". `MainActivity.kt` moved to `kotlin/com/wildlifeplantracker/app/`. The iOS display name was already "Wildlife Plan Tracker". The iOS bundle id is left as generated.
- AC11 signing: `app/android/keystores/debug.keystore` was made with `keytool`: PKCS12, RSA 2048, alias `androiddebugkey`, store and key password `android`, 10,958 days (2026-11-28 to 2056-11-28), `CN=Android Debug,O=Android,C=US`. `build.gradle.kts` points the `debug` signing config at it (`rootProject.file("keystores/debug.keystore")`), and the `debug` build type uses that config. The `release` build type has no signing config. The template had signed release builds with the debug key; that is removed, so release APKs are unsigned until NFR-9's signing exists.
  - **SHA-1: `41:C5:5F:CE:BD:FB:23:8E:EB:93:B5:2C:22:AB:2A:D8:F1:52:2D:93`**
  - SHA-256: `01:97:C5:9B:32:DC:D6:DF:FC:67:38:45:45:BF:BB:0D:6E:D4:B1:3D:2C:5D:77:33:28:2A:74:9B:6D:5E:45:0E`
  - Watch out: the template's `app/android/.gitignore` has `**/*.keystore`. Inside `app/android/` that rule wins over the root `.gitignore`'s exception, so I added `!keystores/debug.keystore` to `app/android/.gitignore` as well. `git status` now shows the debug keystore as untracked, not ignored. Any other `*.keystore` or `*.jks` file is still ignored.
- AC3: `analysis_options.yaml` turns on `strict-casts`, `strict-inference` and `strict-raw-types`, excludes `**/*.g.dart`, and adds four lints: `prefer_single_quotes`, `always_declare_return_types`, `avoid_dynamic_calls`, `unawaited_futures`. `app/.gitignore` does not ignore `*.g.dart`.
- App: `lib/main.dart` wraps the app in `ProviderScope`. `lib/app.dart` holds the light and dark themes (`buildAppTheme`, Material 3, seed `0xFF2E7D32`, padded tap targets), `buildRouter()` and `routerProvider`. The router is a `StatefulShellRoute.indexedStack` with branches `/home`, `/entries` and `/properties`; `/` redirects to `/home`, and `errorBuilder` shows `NotFoundScreen`. `AppShell` holds the `NavigationBar`. Placeholder screens are in `features/home/home_screen.dart`, `features/log/entries_screen.dart` and `features/properties/properties_screen.dart`. The router is created per `ProviderScope`, so each test gets a fresh one. Tapping the tab that is already open goes back to its first screen.
- CI: `.github/workflows/ci.yml` runs on push to all branches and on pull_request, on `ubuntu-latest`, in `app/`. It sets up Temurin Java 17 (the minimum flutter_tools accepts for AGP 8 and later; the template targets JVM 17) and Flutter 3.50.1 (stable, cached). The steps follow AC8's order, then upload `app-debug-apk` with `if-no-files-found: error`.
- Tests: `app/test/app_test.dart` has 6 widget tests for AC4–AC7. The AC5 test pushes a screen onto Home's own navigator, switches to Entries and Properties and back, and checks that the pushed screen and the same navigator are still there. No nested routes exist yet to show this another way.
- Verify: `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze` ("No issues found!") and `flutter test`, all from `app/`.
- Not run locally: `flutter build apk --debug`, because there is no Android SDK here. The Gradle changes (namespace, signing config) are first built in CI, so AC9 needs the GitHub run. build_runner 2.17 warns that `--delete-conflicting-outputs` "has been removed and was ignored". The warning is harmless, and I kept the flag because AC8 names it. There is no generated code yet.

**QA (2026-11-29)**

- Done. AC1–AC8, AC10 and AC11 pass. AC9 passed: the main session confirmed CI run 46202626879 succeeded and uploaded `app-debug-apk`. No defects. QA tests: `app/test/app_qa_test.dart`. Details and observations are in `docs/qa/sprint-01-report.md`.

---

### S01-2 Activities, units, timing windows and frequency (domain)

Status: Done
Traces: PLN-2 (activities, unit, window, frequency fields), LOG-3 (units), SCH-1

Pure Dart in `app/lib/core/domain/`, no Flutter imports.

**Acceptance criteria**

1. Given the `Activity` enum, then it has exactly 7 values in this order:
   `habitatControl`, `erosionControl`, `predatorControl`, `supplementalWater`,
   `supplementalFood`, `supplementalShelter`, `census`, and each value's `label`
   matches the shared labels table. [unit]
2. Given `Activity.fromName('supplementalWater')`, then it returns
   `Activity.supplementalWater`; given `Activity.fromName('water')`, then it throws
   a `FormatException`. [unit]
3. Given the `PracticeUnit` enum, then it has exactly `acres`, `miles`, `each`,
   `gallons`, `hours`, `head`, with labels equal to those words, and
   `fromName('pounds')` throws a `FormatException`. [unit]
4. Given a window Dec–Feb (`TimingWindow(12, 2)`), then `containsMonth` is true
   for 12, 1 and 2 and false for 3 and 11. [unit]
5. Given Mar–May (3, 5), then it contains 3, 4 and 5 and not 2 or 6. Given May–May
   (5, 5), then it contains only 5. Given Jan–Dec (1, 12) or Feb–Jan (2, 1), then
   it contains all 12 months. [unit]
6. Given a start or end month of 0 or 13, when a `TimingWindow` is built, then it
   throws an `ArgumentError`. [unit]
7. Given the windows below, then `wraps` and `months` are:
   (12, 2) wraps, months [12, 1, 2]; (11, 1) wraps, months [11, 12, 1];
   (1, 12) does not wrap, months [1..12]; (5, 5) does not wrap, months [5]. [unit]
8. Given the windows below, then `label` is: (12, 2) "Dec–Feb"; (8, 2)
   "Aug–Feb"; (5, 5) "May"; (1, 12) "Year-round"; (2, 1) "Feb–Jan". The dash is
   U+2013. [unit]
9. Given Dec–Feb, then `isOpenOn` is true on 2027-01-15, 2027-12-01 and
   2028-02-29, and false on 2027-03-01 and 2027-11-30. [unit]
10. Given Dec–Feb, when `periodsInYear(2027)` is called, then it returns two date
    ranges in date order: 2027-01-01 to 2027-02-28 and 2027-12-01 to 2027-12-31;
    for 2028 the first ends 2028-02-29. Given Mar–May in 2026, then one range
    2026-03-01 to 2026-05-31. Given Jan–Dec, then one range 2026-01-01 to
    2026-12-31. Given Feb–Jan (all 12 months, wrapping), then one merged range
    2026-01-01 to 2026-12-31. [unit]
11. Given the `Frequency` type, then labels are: once "Once", times(3) "3 times a
    year", weekly "Weekly", monthly "Monthly", ongoing "Ongoing"; and times(1) and
    times(100) throw an `ArgumentError` (valid counts are 2 to 99). [unit]
12. Given a `Frequency`, when it is converted to JSON and back, then it is equal to
    the original: `{"kind": "once"}`, `{"kind": "times", "count": 3}`,
    `{"kind": "weekly"}`, `{"kind": "monthly"}`, `{"kind": "ongoing"}`. An unknown
    kind throws a `FormatException`. [unit]
13. Given `app/lib/core/domain/`, when it is searched for `package:flutter`, then
    there are no matches. [manual]

**Notes for the developer**

- Files: `core/domain/activity.dart`, `practice_unit.dart`, `timing_window.dart`, `frequency.dart`, tests mirrored under `test/core/domain/`.
- Date-only values (window periods, entry dates) are `DateTime.utc(y, m, d)`, so the calendar date never shifts with the phone's time zone. Leap years come from Dart's `DateTime`, not a hand-written table.
- Persist enums by `.name` (stable text), never by index.
- `TimingWindow` and `Frequency` should have value equality; S01-3 and S01-6 compare them.

**Handoff (developer, 2026-11-28)**

- Files: `app/lib/core/domain/activity.dart`, `practice_unit.dart`, `timing_window.dart`, `frequency.dart`, plus a new `date_range.dart`. `DateRange` is an inclusive pair of date-only UTC values with value equality; `periodsInYear` returns these, and S01-4 and S01-11 can reuse it.
- API:
  - `Activity.label` and `Activity.fromName`; `PracticeUnit.label` and `PracticeUnit.fromName`. Both `fromName` methods throw `FormatException`.
  - `TimingWindow(start, end)` throws `RangeError`, which is a subtype of `ArgumentError`. It has `wraps`, `months`, `containsMonth`, `isOpenOn`, `periodsInYear`, `label`, `coversWholeYear`, `TimingWindow.yearRound`, `fromJson`/`toJson` (`{"startMonth", "endMonth"}`) and value equality. `monthShortName(m)` and `monthShortNames` live in the same file.
  - `Frequency` has the constants `once`, `weekly`, `monthly` and `ongoing`. `Frequency.times(n)` accepts 2 to 99 and throws `RangeError` otherwise. `Frequency.of(kind, [count])` is for mapping the DB columns in S01-6. It also has `label`, `toJson`/`fromJson` and value equality. `FrequencyKind.fromName` throws `FormatException`.
- Decisions:
  - `Frequency.fromJson` is strict. A missing count, a count outside 2–99 on `times`, or any count on another kind throws `FormatException`.
  - `containsMonth(0)` and `containsMonth(13)` throw `RangeError`.
  - `isOpenOn` reads `date.month` from the value it is given, so callers pass date-only values.
  - `periodsInYear` merges adjacent months, so Feb–Jan gives one Jan 1 – Dec 31 range. Month ends come from `DateTime.utc(y, m + 1, 0)`.
- Tests: 39 unit tests in `app/test/core/domain/` (`activity_test`, `practice_unit_test`, `timing_window_test`, `frequency_test`, `no_flutter_imports_test`). For AC13, `grep -rn "package:flutter" app/lib/core/domain` finds nothing. `no_flutter_imports_test.dart` also guards it: the test fails if any file there imports `package:flutter*`, `material_ui`, `cupertino_ui` or `dart:ui`.

**QA (2026-11-29)**

- Done. All 13 criteria pass. No defects. QA tests: `app/test/core/domain/timing_window_qa_test.dart` (covers Nov–Jan, year boundaries, leap years, invalid months and all 144 windows) and `frequency_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.

---

### S01-3 Starter practice catalog and loader

Status: Done
Traces: SCH-2 (catalog defaults), IMP-3 (data for defaults), CatalogPractice in the data model; the catalog is data, not code (Domain background)

**Acceptance criteria**

1. Given `app/assets/catalog/practices.json`, when the file is read from disk and
   parsed with `parseCatalog(String json)`, then it returns 49 practices and the
   metadata `version` 1, `updated` "2026-11-28" and a non-empty `source`. [unit]
2. Given the parsed catalog, then each activity has the number of practices in the
   catalog table below: Habitat control 9, Erosion control 6, Predator control 6,
   Supplemental water 6, Supplemental food 5, Supplemental shelter 7, Census
   counts 10. [unit]
3. Given the parsed catalog, then every `key` is unique and matches
   `^[a-z][a-z0-9_]*$`. [unit]
4. Given the 11 practices from the requirements' "Starter seasonal calendar", then
   their default windows are exactly: `prescribed_burning` Dec–Mar,
   `brush_management` Aug–Feb, `predator_control_pre_fawning` Feb–May,
   `feral_hog_control` Jan–Dec, `water_source_checks` May–Sep,
   `food_plots_warm_season` Mar–May, `food_plots_cool_season` Sep–Oct,
   `nest_boxes` Jan–Feb, `spotlight_counts` Aug–Oct, `camera_survey` Aug–Sep,
   `harvest_records` Nov–Jan. [unit]
5. Given any practice not in that list (e.g. `grazing_management`,
   `fire_ant_control`), then its default window is Jan–Dec ("Year-round"). [unit]
6. Given the parsed catalog, then each practice's default unit and frequency match
   the catalog table, spot-checked at least for: `prescribed_burning` acres, Once;
   `feeders_and_minerals` each, Weekly; `spotlight_counts` each, 3 times a year;
   `fence_line_management` miles, Once; `harvest_records` head, Ongoing. [unit]
7. Given JSON with an unknown activity, an unknown unit, a month of 13, a
   duplicate key or a missing `name`, when it is parsed, then a `FormatException`
   is thrown whose message contains the offending practice's key (or its index
   when the key is missing). [unit]
8. Given `catalog.forActivity(Activity.census)`, then it returns only census
   practices, in file order. [unit]
9. Given the app's asset bundle, when `catalogProvider` (a `FutureProvider`) is
   read in a widget test, then it loads the bundled file through `rootBundle` and
   returns 49 practices. `pubspec.yaml` declares `assets/catalog/`. [widget]

**Notes for the developer**

- `core/catalog/catalog.dart` (models and `parseCatalog`, pure Dart) and `core/catalog/catalog_provider.dart` (the `rootBundle` wrapper). AC1 tests read `File('assets/catalog/practices.json')` relative to `app/`, the working directory of `flutter test`.
- File shape (`guidance` is optional; leave it out this sprint, since the requirements give no guidance text):

  ```json
  {
    "version": 1,
    "updated": "2026-11-28",
    "source": "Draft starter catalog following TPWD's seven activities. Check wording and defaults against the current TPWD Comprehensive Wildlife Management Planning Guidelines before release.",
    "practices": [
      {
        "key": "prescribed_burning",
        "activity": "habitatControl",
        "name": "Prescribed burning",
        "defaultUnit": "acres",
        "defaultWindow": { "startMonth": 12, "endMonth": 3 },
        "defaultFrequency": { "kind": "once" }
      }
    ]
  }
  ```

- The catalog key (`key`) identifies a catalog entry. It is **not** the planned practice's `practiceKey`, which is a UUID made when the practice is added to a plan (S01-6, S01-9).
- Catalog contents, in file order. Windows marked * come from the requirements' seasonal calendar; the rest default to year-round (see Open questions, Q7).

  | key | activity | name | unit | window | frequency |
  | --- | --- | --- | --- | --- | --- |
  | grazing_management | habitatControl | Grazing management | acres | Jan–Dec | Ongoing |
  | prescribed_burning | habitatControl | Prescribed burning | acres | Dec–Mar * | Once |
  | range_reseeding | habitatControl | Range reseeding | acres | Jan–Dec | Once |
  | brush_management | habitatControl | Brush management | acres | Aug–Feb * | Once |
  | forest_management | habitatControl | Forest management | acres | Jan–Dec | Once |
  | riparian_wetland_management | habitatControl | Riparian and wetland management | acres | Jan–Dec | Ongoing |
  | species_of_concern_habitat | habitatControl | Protecting habitat for species of concern | acres | Jan–Dec | Ongoing |
  | exotic_invasive_control | habitatControl | Controlling exotic or invasive species | acres | Jan–Dec | Once |
  | wildlife_restoration | habitatControl | Wildlife restoration | acres | Jan–Dec | Once |
  | pond_construction | erosionControl | Pond construction | each | Jan–Dec | Once |
  | gully_shaping | erosionControl | Gully shaping | acres | Jan–Dec | Once |
  | bank_revegetation | erosionControl | Revegetating stream, pond or wetland banks | acres | Jan–Dec | Once |
  | critical_area_planting | erosionControl | Planting critical areas | acres | Jan–Dec | Once |
  | dike_levee_management | erosionControl | Dike or levee management | each | Jan–Dec | Once |
  | water_diversion | erosionControl | Water diversion | each | Jan–Dec | Once |
  | predator_management | predatorControl | Coyote and other predator management | head | Jan–Dec | Ongoing |
  | predator_control_pre_fawning | predatorControl | Predator control, pre-fawning | head | Feb–May * | Ongoing |
  | feral_hog_control | predatorControl | Feral hog control | head | Jan–Dec * | Ongoing |
  | fire_ant_control | predatorControl | Fire ant control | acres | Jan–Dec | Once |
  | cowbird_control | predatorControl | Cowbird control | head | Jan–Dec | Ongoing |
  | grackle_starling_sparrow_control | predatorControl | Grackle, starling and house sparrow control | head | Jan–Dec | Ongoing |
  | troughs_and_drinkers | supplementalWater | Wildlife troughs and drinkers | each | Jan–Dec | Once |
  | well_windmill_overflow | supplementalWater | Well or windmill overflow | each | Jan–Dec | Ongoing |
  | marsh_wetland_development | supplementalWater | Marsh or wetland development | acres | Jan–Dec | Once |
  | spring_development | supplementalWater | Spring development | each | Jan–Dec | Once |
  | pond_tank_improvements | supplementalWater | Pond and tank improvements | each | Jan–Dec | Once |
  | water_source_checks | supplementalWater | Water source checks | each | May–Sep * | Monthly |
  | food_plots_warm_season | supplementalFood | Warm-season food plots | acres | Mar–May * | Once |
  | food_plots_cool_season | supplementalFood | Cool-season food plots | acres | Sep–Oct * | Once |
  | feeders_and_minerals | supplementalFood | Feeders and mineral supplements | each | Jan–Dec | Weekly |
  | tame_pasture_old_fields_cropland | supplementalFood | Managing tame pasture, old fields and cropland | acres | Jan–Dec | Ongoing |
  | forage_grazing_burning_reseeding | supplementalFood | Grazing, burning or reseeding for forage | acres | Jan–Dec | Once |
  | nest_boxes | supplementalShelter | Nest box setup and cleaning | each | Jan–Feb * | Once |
  | brush_piles_slash | supplementalShelter | Brush piles and slash | each | Jan–Dec | Once |
  | fence_line_management | supplementalShelter | Fence-line management | miles | Jan–Dec | Once |
  | hay_meadow_pasture_cover | supplementalShelter | Managing hay meadows and pasture for cover | acres | Jan–Dec | Ongoing |
  | half_cutting | supplementalShelter | Half-cutting trees or shrubs | acres | Jan–Dec | Once |
  | woody_cover_planting | supplementalShelter | Planting woody cover | acres | Jan–Dec | Once |
  | snags | supplementalShelter | Keeping snags | each | Jan–Dec | Ongoing |
  | spotlight_counts | census | Spotlight counts | each | Aug–Oct * | 3 times a year |
  | incidental_observations | census | Incidental observations | each | Jan–Dec | Ongoing |
  | stand_counts | census | Stand counts | each | Jan–Dec | Once |
  | aerial_counts | census | Aerial counts | each | Jan–Dec | Once |
  | track_scent_stations | census | Track counts and scent stations | each | Jan–Dec | Once |
  | daylight_herd_composition | census | Daylight herd composition counts | each | Jan–Dec | Once |
  | harvest_records | census | Harvest records | head | Nov–Jan * | Ongoing |
  | browse_surveys | census | Browse surveys | each | Jan–Dec | Once |
  | nongame_species_surveys | census | Nongame and protected species surveys | each | Jan–Dec | Once |
  | camera_survey | census | Game-camera survey | each | Aug–Sep * | Once |

- How the two requirement tables were merged: "Food plots" is split into the calendar's warm-season and cool-season rows; "Nest boxes" uses the calendar's name "Nest box setup and cleaning"; "game-camera surveys" takes the calendar's "Camera survey" window; "Predator control, pre-fawning" and "Water source checks" appear only in the calendar and are added as their own entries.

**Handoff (developer, 2026-11-28)**

- Catalog data: `app/assets/catalog/practices.json` holds version 1, updated "2026-11-28", the `source` text from the notes and 49 practices in table order, with no `guidance`. A script generated it from the catalog table above, so keys, names, units, windows and frequencies are copied exactly. `pubspec.yaml` declares `assets/catalog/`.
- Code:
  - `app/lib/core/catalog/catalog.dart` is pure Dart with no Flutter imports. It has `CatalogPractice`, `Catalog` (`practices`, `forActivity`, `byKey`, `version`, `updated`, `source`) and `parseCatalog(String)`. `updated` is kept as the file's text (YYYY-MM-DD).
  - `app/lib/core/catalog/catalog_provider.dart` has `catalogProvider`, a `FutureProvider<Catalog>` that calls `rootBundle.loadString(catalogAssetPath)`.
- `parseCatalog` checks:
  - the top-level `version` (a positive integer), `updated` (a YYYY-MM-DD string), `source` (not empty) and the `practices` list;
  - for each practice: the key pattern, unique keys, a non-empty name without leading or trailing spaces, activity, unit, window months 1–12, frequency, and the optional `guidance` string.
  - Errors read `Catalog practice "<key>" (index <i>): invalid "<field>": <reason>`, or `Catalog practice at index <i> has no "key" string` when the key is missing.
- Tests:
  - `app/test/core/catalog/catalog_test.dart` has 17 unit tests for AC1–AC8. Besides the AC6 spot checks, one test compares all 49 practices field by field with the table, which is embedded in the test.
  - `catalog_provider_test.dart` has 2 tests for AC9: a widget test that reads `catalogProvider` through a `ProviderScope`, and a check that `pubspec.yaml` declares the folder. The widget test also checks that the bundled asset is byte-identical to the file on disk.
- Assumed: the windows, units and frequencies are the analyst's defaults (Q7). The `source` text says to check them against TPWD before release.

**QA (2026-11-29)**

- Done. All 9 criteria pass. A script compared `practices.json` field by field with the catalog table above: 49 rows, 0 mismatches.
- Open, non-blocking: **D01-1 (minor)**. `catalogProvider` keeps Riverpod 3's default retry, so a parse error in the bundled catalog stays `AsyncLoading` for about 38 s (10 retries) before it becomes `AsyncError`. In `testWidgets` it hangs until the test timeout. Fix: `retry: (_, _) => null` on the provider. Then un-skip `QA S01-3 D01-1` in `app/test/core/catalog/catalog_provider_qa_test.dart`.
- Re-check (QA, round 3, 2026-11-29): **D01-1 closed.** The fix in `b01dcd1` is verified: `QA S01-3 D01-1` runs and passes, and a new widget test, `QA S01-3 D01-1 (S01-9): a broken bundled catalog shows an error in Add from catalog instead of loading forever`, uses the real provider with a malformed asset. Details are in `docs/qa/sprint-01-report.md`.
- QA tests: `app/test/core/catalog/catalog_qa_test.dart` and `catalog_provider_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.

---

### S01-4 Plan years, entry rules and practice status (domain)

Status: Done
Traces: PLN-6 (rule only), PLN-8, PLN-9, PLN-11 (flagging rule), LOG-5, LOG-6, LOG-8 (late rule), "Mid-year changes" rule

Pure Dart in `app/lib/core/domain/`. The UI comes in S01-10 and S01-11.

**Acceptance criteria**

Plan years and versions

1. Given a plan with start year 2026 and no end year (ongoing), then
   `appliesInYear` is false for 2025 and true for 2026 and 2045. Given a plan from
   2024 to 2028, then it is true for 2024 and 2028 and false for 2023 and 2029.
   [unit]
2. Given a practice whose `years` is empty, then it applies in every year its plan
   applies in. Given `years` = [2027] on a 2024–2028 plan, then it applies in 2027
   only. Given `years` = [2030] on a 2024–2028 plan, then it applies in no year.
   [unit]
3. Given `selectableYears(planStartYear, today)`, then (2024, 2026-11-28) returns
   [2026, 2025, 2024]; (2026, 2026-11-28) returns [2026]; (2027, 2026-11-28)
   returns [2026]; and (null, 2026-11-28), meaning no active plan, returns [2026].
   [unit]
4. Given one active version v1 effective from 2024-01-01 with no end, then
   `versionInEffectOn(2024-01-01)` is v1 and `versionInEffectOn(2023-12-31)` is
   null. Given v1 (superseded, 2024-01-01 to 2026-06-30) and v2 (active, from
   2026-07-01), then 2026-06-30 gives v1 and 2026-07-01 gives v2. Draft versions
   are never returned. [unit]
5. Given v1 and v2 as in AC4, then `versionForYear(year, today)` uses the version
   in effect on Dec 31 for a past year and the version in effect today for the
   current year: (2025, today 2027-02-01) gives v1; (2026, today 2027-02-01) gives
   v2; (2026, today 2026-03-01) gives v1; (2026, today 2026-08-01) gives v2;
   (2023, any today) gives null. [unit]

Entries

6. Given an entry, then its year is the year of its start date. [unit]
7. Given `isLate(entryStartDate, createdAtLocal)`, then: entry 2025-12-31 created
   2025-12-31 23:59 local is not late; entry 2025-12-31 created 2026-01-01 00:01
   local is late; entry 2024-06-01 created 2026-02-01 is late; entry 2026-03-01
   created 2026-03-02 is not late. [unit]
8. Given entries and the practices that apply in a year, when they are
   classified, then an entry whose `practiceKey` matches one of those practices is
   grouped under that practice; an entry with no `practiceKey` is unplanned; an
   entry whose `practiceKey` matches none of that year's practices is also
   unplanned for that year. Unplanned entries are grouped by activity in enum
   order. [unit]

Practice status and progress

9. Given a practice with a target of 60 acres and 2026 entries of 25 and 15 acres,
   then for 2026 its status is In progress, the logged total is 40, the progress
   fraction is 40/60 and the label is "40 of 60 acres". [unit]
10. Given the same practice with entries totalling exactly 60, then it is Done with
    label "60 of 60 acres"; with entries totalling 75, it is Done, the label is
    "75 of 60 acres" and the fraction is capped at 1.0. [unit]
11. Given the same practice with no entries in the year, then it is Not started
    with label "0 of 60 acres" and fraction 0. Given only one entry with no amount,
    then it is In progress with a total of 0. [unit]
12. Given amounts of 0.7 and 0.1 against a target of 0.8, then it is Done (totals
    are compared after rounding to 2 decimal places). Given 12.5 and 0.25 against
    60, then the label is "12.75 of 60 acres". Given 1250 against 2000 gallons,
    then the label is "1,250 of 2,000 gallons". [unit]
13. Given a 2026 status, then entries dated in 2025, soft-deleted entries
    (`deletedAt` set) and entries for other practice keys are ignored. [unit]
14. Given an entry for the practice whose unit differs from the practice's unit,
    then its amount is not added to the total, but it still counts as work logged
    (the practice is at least In progress). [unit]
15. Given a practice with no target amount (null or 0): with no entries and not
    marked done, it is Not started; with one entry and not marked done, it is In
    progress; when marked done for 2026, it is Done in 2026 even with no entries;
    a mark for 2025 does not make it Done in 2026. The result exposes the entry
    count for the "1 entry" / "<n> entries" text. [unit]
16. Given a practice with a target amount that has a manual done mark, then the
    mark is ignored and the status comes from the amounts only. [unit]

**Notes for the developer**

- Suggested files: `core/domain/plan_rules.dart` (years, versions), `core/domain/entry_rules.dart` (year, late, classification), `core/domain/practice_progress.dart` (status and labels).
- Work on small domain models (`PlanVersionInfo`, `PlannedPracticeInfo`, `EntryInfo`) that the data layer maps to, so these rules never import Drift.
- `isLate` takes the creation time already converted to local time, so tests do not depend on the host's time zone (CI runs in UTC). The caller passes `createdAt.toLocal()`.
- Late entries still count toward progress; they are only flagged (Q3). Unplanned entries never count toward a practice (Q1).
- Version effective dates are date-only UTC values (`DateTime.utc(y, m, d)`), inclusive at both ends.
- Sprint 1 only creates version 1, but AC4 and AC5 fix the mid-year rule now so that Sprint 2's versioned edits drop in.

**Handoff (developer, 2026-11-29)**

- Files: `app/lib/core/domain/plan_rules.dart`, `entry_rules.dart` and `practice_progress.dart`, plus `formatting.dart` for three shared labels: `formatNumber` (`#,##0.##`), `entryCountLabel` and `formatPlanYears` ("2026 onward", "2024–2028", "2026"). None of them imports Flutter or Drift, and S01-2's `no_flutter_imports_test` covers the new files.
- API:
  - `plan_rules.dart`: `PlanVersionStatus`, `PlanVersionInfo` (`appliesInYear`, `isInEffectOn`, `yearsLabel`), `PlannedPracticeInfo.appliesInYear(year, plan:)`, `practicesForYear`, `selectableYears`, `versionInEffectOn` and `versionForYear`. It also has `checkDraftComplete`, `PlanValidationException` and `activitiesWithoutPractices`, which S01-6's `activateDraft` uses and which S01-9 step 4 can use for its message.
  - `entry_rules.dart`: `EntryInfo` (`year` is the start date's year), `isLate(entryStartDate, createdAtLocal)` and `classifyEntries(year:, practices:, entries:)`. The result has `forPractice(key)` and `unplanned`, a list of `UnplannedGroup(activity, entries)` in enum order.
  - `practice_progress.dart`: `PracticeStatus` (with labels), `CompletionInfo` and `evaluatePractice` / `evaluatePractices`. They return `PracticeProgress` with `status`, `loggedTotal`, `fraction`, `progressLabel` ("40 of 60 acres"), `entryCount`, `entryCountLabel`, `markedDone`, `canMarkDone` and `activityStatus`, which is the input to S01-5.
- Decisions:
  - `versionForYear` uses Dec 31 for any year that is not the current one. It only looks at effective dates, so callers also check `appliesInYear`: a 2020–2024 plan with no end date is still in effect in 2026 but applies to no year there (S01-10 AC10).
  - If versions overlap, `versionInEffectOn` returns the one with the higher version number. It reads the calendar date from the year, month and day of the value it is given.
  - Amounts are summed first and rounded to hundredths once. The target is compared in hundredths too.
  - The AC9 "label" is named `progressLabel`, since `PracticeStatus` already has a `label`. Without a target, `fraction` and `progressLabel` are null.
  - `classifyEntries` and `evaluatePractice` also skip deleted entries and entries from other years.
  - `markedDone` is for the "Mark done" / "Undo" button (S01-10 AC8). It is always false for a practice with a target (AC16).
- Tests: 58 unit tests in `app/test/core/domain/`: `plan_rules_test`, `entry_rules_test`, `practice_progress_test` and `formatting_test`. To verify, run `flutter test test/core/domain` from `app/`.
- Deferred: showing practices dropped earlier in the year as "retired" (mid-year rule). Their entries are unplanned for the year, as AC8 says. Showing them as "retired" needs the practices of earlier versions, which come with Sprint 2's versioned edits.

**QA (2026-11-29)**

- Done. All 16 criteria pass. No defects. The probes cover version changes on Jan 1, Jul 1 and a leap day, gaps and overlaps between versions, Dec 31 / Jan 1 for the year, the late flag and the entry year, late entries counting toward their own year (Q3), work logged under v1 counting toward the v2 practice with the same `practiceKey` (PLN-8), unplanned work never counting (Q1), rounding of float sums, zero amounts, entries with no unit or another unit, and done marks.
- Observations for later stories (not defects): negative amounts are added to the total (S01-11's validator keeps them out of the form), and a target with more than 2 decimals can make `status` and `fraction` disagree (Done with a fraction just under 1). See the report.
- QA tests: `app/test/core/domain/plan_rules_qa_test.dart`, `entry_rules_qa_test.dart` and `practice_progress_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.

---

### S01-5 3-of-7 evaluation and plan coverage warning (domain)

Status: Done
Traces: LOG-7, PLN-12

Pure Dart in `app/lib/core/domain/three_of_seven.dart` and `coverage.dart`.
User-facing strings are built here so they can be unit tested.

**Acceptance criteria**

3-of-7

1. Given 2026 statuses where two Habitat control practices are Done and one
   Supplemental water practice is Done, then the met count is 2, not 3
   (activities are counted, not practices), and the minimum is not met. [unit]
2. Given Done practices under Habitat control, Supplemental water and Census
   counts, then the met count is 3 and the minimum is met. [unit]
3. Given a plan for the year, then each of the 7 activities gets a state: "Met"
   (at least one practice Done), "In progress" (none Done, at least one In
   progress), "Not started" (has practices, all Not started), "Not in plan" (no
   practice under it applies in that year). [unit]
4. Given Done practices in 2 activities and unplanned entries under a third, then
   the met count is 2 (unplanned work does not count). [unit]
5. Given the met count n, then the status line is "Minimum met" when n ≥ 3; for
   the current year with n < 3 it is "Not met yet, <3−n> more needed" (e.g. "Not
   met yet, 1 more needed"); for a past year with n < 3 it is "Minimum not met".
   [unit]
6. Given the current year 2026, an activity is "on track" when it is Met or In
   progress. Then the on-track warning shows when today is on or after Oct 1 and
   fewer than 3 activities are on track: today 2026-09-30 with 0 on track gives no
   warning; 2026-10-01 with 2 on track (1 Met, 1 In progress) gives a warning;
   2026-10-01 with 3 on track (2 Met, 1 In progress) gives none; 2026-12-31 with 2
   on track gives a warning; a past year never gives the warning. [unit]
7. Given the warning shows for 2026 with 2 on track, then its text is exactly:
   "On track: 2 of 7 activities, with 3 months left in 2026. At least 3 are
   needed." [unit]

Plan coverage (PLN-12)

8. Given a plan covering 4 or more distinct activities, then there is no coverage
   warning. [unit]
9. Given exactly 3 activities, then severity is `caution` and the message is
   exactly: "This plan covers 3 of the 7 activities. If any one of them is missed
   in a year, the property drops below the minimum of 3." [unit]
10. Given 0, 1 or 2 activities, then severity is `error` and the message is
    exactly "This plan covers <n> of the 7 activities. It doesn't meet the minimum
    of 3." (e.g. n = 2, n = 0). [unit]
11. Given practices under Habitat control (two practices), Erosion control and
    Census counts, then coverage counts 3 activities and gives the caution
    warning. [unit]

**Notes for the developer**

- Input to the 3-of-7 function: the year, today's local date, and the list of (activity, status) for the practices that apply in that year (from S01-4). Output: a state for all 7 activities, met count, on-track count, whether the minimum is met, whether to warn, and the strings above.
- Coverage takes a `Set<Activity>`: the wizard passes the ticked activities; Home passes the activities of the practices that apply in the selected year.
- "3 months left" means from Oct 1 to Dec 31 of the current year (Q2). The reporting year is the calendar year (requirements, Assumptions).

**Handoff (developer, 2026-11-29)**

- Files: `app/lib/core/domain/three_of_seven.dart` and `coverage.dart`, pure Dart.
- API:
  - `evaluateThreeOfSeven(year:, today:, statuses:)` takes one `ActivityStatus` record per practice that applies in the year (`PracticeProgress.activityStatus` from S01-4).
  - It returns `ThreeOfSeven`: `states` (all 7 activities in enum order; `ActivityState` labels "Met", "In progress", "Not started", "Not in plan"), `metCount`, `onTrackCount`, `minimumMet`, `statusLine`, `showOnTrackWarning`, `onTrackWarning` (the text, or null), `isCurrentYear` and `isPastYear`.
  - Constants: `minimumActivities` (3) and `onTrackWarningFromMonth` (10).
  - `coverageWarning(Set<Activity>)` returns null for 4 or more activities. Otherwise it returns a `CoverageWarning` with `activityCount`, `message` and `severity`: `caution` for 3, `error` for 0–2.
- Decisions:
  - Unplanned work is not an input, so it can never count (Q1). The AC4 test runs S01-4's classification and evaluation on entries that include unplanned census work, then passes the result in.
  - A future year (the selector doesn't offer one) gets the "Not met yet" status line and never shows the warning.
- Needs a decision: the warning always says "with 3 months left", as AC7 gives it, even in November and December. Counting the months that are actually left would change the criterion, so I left the text as written.
- Tests: 18 unit tests in `app/test/core/domain/three_of_seven_test.dart` and `coverage_test.dart`.

**QA (2026-11-29)**

- Done. All 11 criteria pass. No defects. The "3 months left" text in November and December is accepted as written (main session; follow-up for a later sprint). The probes cover the warning on Sep 30 23:59 and Oct 1 00:00, Dec 31 and Jan 1 of the next year, empty plans, exactly 3 and 4 activities, on-track counted by activity, unplanned work under planned and unplanned activities, and all 128 sets of activities for the coverage warning.
- QA tests: `app/test/core/domain/three_of_seven_qa_test.dart` and `coverage_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.

---

### S01-6 Local database and repositories

Status: Done
Traces: SYN-1, NFR-4 (transactional writes), USR-6 (created/updated by, stored only), PLN-8, PLN-9, data model (Property, PlanVersion, PlannedPractice, LogEntry, Document)

Plumbing story.

**Acceptance criteria**

1. Given a new in-memory database (`NativeDatabase.memory()`), when it opens, then
   the tables `properties`, `documents`, `plan_versions`, `planned_practices`,
   `log_entries`, `practice_completions` and `local_settings` exist, each with the
   common columns `id`, `created_at`, `created_by`, `updated_at`, `updated_by`,
   `deleted_at`, and `schemaVersion` is 1. [unit]
2. Given a fixed clock and current user, when a property is created through its
   repository, then `id` is a UUID v4 string, `createdAt` = `updatedAt` = the
   clock's time in UTC, `createdBy` = `updatedBy` = the current user id, and
   `deletedAt` is null. [unit]
3. Given that property, when it is updated an hour later, then `updatedAt` and
   `updatedBy` change and `createdAt` and `createdBy` do not. [unit]
4. Given a soft-deleted row in any table, then the repositories' list and watch
   queries do not return it, and the row is still in the table. [unit]
5. Given a fresh database, when the current user id is first read, then it is
   `local:` followed by a UUID v4, stored in `local_settings`; later reads return
   the same value, also after closing and reopening a file database in a temp
   folder. [unit]
6. Given an entry saved for `Activity.supplementalWater`, when its row is read
   with raw SQL, then the `activity` column holds the text `supplementalWater`.
   [unit]
7. Given an entry with start date 2026-12-31, when it is saved and read back, then
   the start date equals `DateTime.utc(2026, 12, 31)`; and timestamps read back as
   UTC with milliseconds kept. [unit]
8. Given a planned practice with window start month 13, or a plan version with
   status `final`, when it is inserted, then the insert fails (CHECK constraint).
   [unit]
9. Given a property, when `getOrCreateDraft(propertyId)` is called twice, then
   one plan version exists, with status `draft`, version number 1 and import step
   1, and both calls return it. [unit]
10. Given a draft, when a practice is added, then it gets a `practiceKey` that is
    a UUID v4 different from the row `id`; when the practice is updated, its
    `practiceKey` stays the same. [unit]
11. Given a complete draft (start year set, at least one practice under every
    chosen activity), when `activateDraft` runs, then in one transaction the
    version becomes `active` with `effectiveFrom` = `DateTime.utc(startYear, 1,
    1)`, no `effectiveTo` and no import step, and every practice keeps its
    `practiceKey`. Given a draft with no start year, or a chosen activity with no
    practice, then it throws `PlanValidationException` and nothing changes (the
    version is still `draft`). [unit]
12. Given entries dated 2025-12-31, 2026-01-01, 2026-06-15 and 2026-12-31 for
    property A, one 2026 entry for property B and one soft-deleted 2026 entry for
    A, when `watchForYear(A, 2026)` is listened to, then it emits exactly the three
    2026 entries for A, ordered by start date newest first, then by `createdAt`
    newest first; and when another 2026 entry is added, it emits again with four.
    [unit]
13. Given `markDone(propertyId, practiceKey, 2026)` called twice, then one active
    completion exists; after `undoDone`, it is soft-deleted and
    `watchCompletions(propertyId, 2026)` no longer returns it. [unit]
14. Given properties named "b Ranch", "A Ranch" and "c Ranch", then
    `watchAll()` returns them in case-insensitive name order, and account numbers
    and owners (lists of strings) read back as saved. [unit]

**Notes for the developer**

- Files: `core/data/database.dart` (+ `.g.dart`), `core/data/tables/*.dart`, `core/data/repositories/*.dart`, providers in `core/data/providers.dart`. Tests in `test/core/data/`.
- Add `app/build.yaml` with drift's `store_date_time_values_as_text: true`, so UTC instants round-trip with milliseconds.
- Common columns: `id` TEXT primary key (UUID v4 from `uuid`), `created_at`, `created_by`, `updated_at`, `updated_by` NOT NULL, `deleted_at` nullable. Repositories stamp them from an injectable `clockProvider` (returns `DateTime.now().toUtc()`) and `currentUserIdProvider`. Never hard-delete.
- Tables (snake_case columns; lists stored as JSON text, default `'[]'`):
  - `properties`: `name` NOT NULL, `county`, `appraisal_district`, `total_acres` REAL, `wildlife_acres` REAL, `ecoregion`, `account_numbers` (list), `owners` (list). No boundary yet.
  - `documents`: `property_id` NOT NULL, `log_entry_id` (null this sprint), `kind` CHECK IN (`planSource`, `receipt`, `letter`, `other`), `file_name` (original name), `local_path` (relative to the app documents folder), `mime_type`, `size_bytes`, `drive_file_id` (null until sync).
  - `plan_versions`: `property_id`, `version_number`, `status` CHECK IN (`draft`, `active`, `superseded`), `effective_from` and `effective_to` (date-only, nullable), `start_year`, `end_year` (null = ongoing), `target_species` (list), `preparer`, `change_note`, `activities` (list of activity names chosen in the wizard), `source_document_id`, `import_step` (1–5 while a draft, else null).
  - `planned_practices`: `plan_version_id`, `practice_key` NOT NULL, `activity`, `catalog_key` (null for custom), `description` NOT NULL, `target_amount` REAL nullable, `unit`, `location` (text: the plan's "area or location"), `years` (list of ints, empty = every plan year), `window_start_month` and `window_end_month` CHECK BETWEEN 1 AND 12, `frequency_kind` CHECK IN (`once`, `times`, `weekly`, `monthly`, `ongoing`), `frequency_count` (2–99 when `times`, else null), `sort_order`.
  - `log_entries`: `property_id`, `practice_key` (null = unplanned), `activity`, `plan_version_id` (version in effect on the start date), `start_date` and `end_date` (date-only, NOT NULL; equal for a single day), `amount` REAL, `unit` (copied from the practice when saved, chosen for unplanned work), `description` ("What was done", unplanned only), `hours` REAL, `cost_cents` INTEGER, `performed_by`, `notes`. Index on (`property_id`, `start_date`) for NFR-3.
  - `practice_completions` (manual "Done" marks, LOG-5): `property_id`, `practice_key`, `year`.
  - `local_settings`: `key` UNIQUE, `value`. Device-local and never synced; holds `currentUserId` and `lastPropertyId`.
- `unit`, `description` on entries and the `practice_completions` table are not in the requirements' data model; see Q11 and Q5.
- `databaseProvider` opens `driftDatabase(name: 'wildlife_plan_tracker')` from `drift_flutter`; tests override it with `NativeDatabase.memory()`. If host tests cannot load SQLite, install the system `libsqlite3` (ubuntu-latest has it).
- Keep `activateDraft` and every multi-row write inside `db.transaction`.

**Handoff (developer, 2026-11-29)**

- Files:
  - `app/build.yaml` sets `store_date_time_values_as_text: true`. It also sets `generate_manager: false`, since the repositories use the core query API and the table managers would add about 4,000 generated lines.
  - `app/lib/core/data/`: `database.dart`, `database.g.dart` (committed, Q9), `converters.dart`, `mappers.dart`, `providers.dart`, `tables/` (one file per table, plus `common.dart`, the mixin for the common columns) and `repositories/`.
  - `app/lib/core/domain/document_kind.dart` holds the `DocumentKind` enum.
- Schema:
  - Seven tables, `schemaVersion` 1, and `PRAGMA foreign_keys = ON` in `beforeOpen`. Every `property_id`, `plan_version_id` and `source_document_id` is a foreign key.
  - `documents.log_entry_id` is not a foreign key yet, because it would close a cycle (documents → log_entries → plan_versions → documents) that drift can't order. Add it when receipts arrive.
  - CHECK constraints:
    - text columns for activity, unit, frequency kind, status and document kind only accept the enum names;
    - months are 1–12, the import step 1–5 and the version number at least 1;
    - the frequency count is 2–99 for `times` and null otherwise;
    - an entry ends on or after its start date, in the same year (Q4).
  - Date-only columns are `YYYY-MM-DD` text through `DateOnlyConverter` and read back as `DateTime.utc(y, m, d)`. Saving a value with a time of day throws an `ArgumentError`. The index `log_entries_property_start` backs `watchForYear`.
- Repositories:
  - Each one takes the database, a `clock` and a `currentUserId` function. `mappers.dart` turns rows into the S01-4 models with `toInfo()`.
  - `PropertyRepository`: create and update with `PropertyFields`; `PropertyFields.of(row)` copies an existing row.
  - `DocumentRepository`: `add` takes an optional `id`, so S01-8 can name the copied file after the row.
  - `PlanRepository`:
    - `getOrCreateDraft`, `watchDraft` and `getVersions` / `watchVersions` (no drafts);
    - `updateDraft(id, PlanVersionsCompanion)`, which only changes a draft and refuses the common columns, status and effective dates;
    - add, update and delete practices with `PracticeFields`, and `getPractices` / `watchPractices` in plan order;
    - `activateDraft`.
  - `LogEntryRepository`: `add(EntryFields)` sets `plan_version_id` to the version in effect on the start date (PLN-9), and `watchForYear` / `getForYear` read a year's entries.
  - `CompletionRepository`: `markDone`, `undoDone` and `watchCompletions`.
  - `LocalSettingsRepository`: `currentUserId()` and get, watch, set and remove for values, with keys in `SettingKeys`.
- Providers: `databaseProvider`, `clockProvider`, `currentUserIdProvider` (a `Future<String> Function()` that defaults to the settings repository) and one provider per repository.
- Decisions:
  - Timestamps are cut to whole milliseconds when stamped. Every stored timestamp then has the same text shape, so `created_at` sorts in time order as text.
  - A repository reads its stamp before it opens a transaction, and the user id is cached only after it has been read. As a result, several repository calls can share one `db.transaction` and roll back together, which S01-8 needs for "save the step and the data in one transaction". A test covers this.
  - `activateDraft` also rejects a draft with no activities or with an end year before the start year. It throws a `StateError` if the property already has an active plan, since replacing a plan comes with Sprint 2's versioned edits.
  - A new draft gets the number after the property's highest version that isn't deleted. Concurrent `getOrCreateDraft` calls still make only one draft.
  - `markDone` after `undoDone` adds a new row instead of reviving the deleted one.
- Bug found while testing: the first version of the frequency CHECK let a `times` row with no count through, because `NULL BETWEEN 2 AND 99` is NULL and a CHECK that is NULL passes. The constraint now also requires `frequency_count IS NOT NULL`, and `database_test` covers it.
- Tests: 62 unit tests in `app/test/core/data/`, run on `NativeDatabase.memory()`; the AC5 reopen test uses a file in a temp folder. Shared setup is in `data_test_helpers.dart`.
- How to verify: from `app/`, run `dart run build_runner build`, `flutter analyze` and `flutter test test/core/data`. Running build_runner again leaves `database.g.dart` unchanged.
- Note: this build_runner version prints "These options have been removed and were ignored: --delete-conflicting-outputs" but the build still works, in CI too.
- Deferred to S01-8: a `discardDraft` that soft-deletes the draft, its practices and its document together and deletes the file copy.

**QA (2026-11-29)**

- Done. All 14 criteria pass. Codegen leaves `database.g.dart` unchanged. The accepted extra rules in `activateDraft` (no activities, end year before start year, a second active plan) are covered, and every refused activation leaves every version and practice row unchanged. The probes cover foreign keys (on after reopen; every parent column), CHECKs on UPDATE as well as INSERT, transactions that roll back after a CHECK or foreign key failure, date-only and UTC storage, Jan 1 / Dec 31 queries, the year query's use of the index, and an entry recording v1 or v2 by its date with v1 work counting toward v2 by `practiceKey`.
- Open, non-blocking: **D01-2 (minor)**. `addPractice`, `updatePractice` and `deletePractice` don't check that the version is a draft, so a saved plan's practices (and with them past years' targets) can be changed in place, while `updateDraft` refuses non-drafts. No Sprint 1 screen does this. Fix: throw a `StateError` unless the version is a draft that isn't deleted. Then un-skip `QA S01-6 D01-2` in `app/test/core/data/plan_repository_qa_test.dart`.
- QA tests: `app/test/core/data/database_qa_test.dart`, `plan_repository_qa_test.dart` and `repositories_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.
- Re-check (QA, round 3, 2026-11-29): **D01-2 closed.** The fix in `b01dcd1` is verified: `QA S01-6 D01-2` and the developer's three `D01-2` tests pass, and new QA tests in `app/test/core/data/plan_import_service_qa_test.dart` cover a superseded version, `deletePracticesUnder` on a discarded draft, and every wizard step write on a saved plan (all refused, no row changed).

---

### S01-7 Properties: create, list, edit and switch

Status: Done
Traces: USR-1, USR-2, PLN-1 (all fields except boundary; county and appraisal district as plain text)

As a landowner, I want to add each tract I manage as its own property, so that
each one has its own plan and log.

**Acceptance criteria**

1. Given no properties, when the app starts, then Home shows "Add a property to
   get started" and a button "Add property"; the Properties tab shows "No
   properties yet" and the same button. [widget]
2. Given "Add property" is tapped, then a form titled "Add property" shows the
   fields "Name", "County", "Appraisal district", "Total acres", "Wildlife acres",
   "Ecoregion", a list "Appraisal account numbers" with a button "Add account
   number", a list "Owners" with a button "Add owner", and a "Save" button. Only
   Name is required. [widget]
3. Given the form, when Save is tapped with: Name empty or only spaces, then
   "Enter a name"; Name over 100 characters, then "Use 100 characters or fewer";
   Total acres "abc", "0" or "-5", then "Enter a number greater than 0"; Total
   acres "12.345", then "Use at most 2 decimal places"; Wildlife acres 900 with
   Total acres 800, then "Wildlife acres can't be more than total acres". Nothing
   is saved while any error shows. [widget]
4. Given Total acres "1,250.5", then it is saved as 1250.5 (commas are ignored).
   Given an account number row or owner row that is blank, then it is dropped on
   save; values are trimmed. [unit for the parser, widget for the form]
5. Given a valid form, when Save is tapped, then the property is stored, becomes
   the current property, `lastPropertyId` is saved, and Home opens with the
   property's name as the AppBar title. [widget]
6. Given properties "b Ranch", "A Ranch" and "c Ranch", then the Properties tab
   lists them as "A Ranch", "b Ranch", "c Ranch"; each row shows the name on one
   line (ellipsized if long) and below it the county and total acres, e.g. "Llano
   County · 1,250 acres", leaving out whichever is not set. A FAB "Add property"
   is shown. [widget]
7. Given the Properties tab, when a property row is tapped, then it becomes the
   current property and Home opens for it. [widget]
8. Given Home for a property, when the AppBar title (property name with a
   dropdown arrow) is tapped, then a bottom sheet titled "Switch property" lists
   all properties with a check on the current one and an "Add property" row;
   tapping another property switches Home to it. [widget]
9. Given Home's overflow menu, when "Edit property" is tapped, then the form opens
   titled "Edit property" with all saved values; Save updates the property
   (`updatedAt` changes) and returns to Home with the new name. [widget]
10. Given `lastPropertyId` points to property B, when the app starts, then Home
    opens for B. Given it points to a property that no longer exists or is
    soft-deleted, then Home opens the first property by name; given there are no
    properties, then AC1 applies. [widget]

**Notes for the developer**

- Files: `features/properties/` (list, form, switcher sheet), `features/home/` (empty state, AppBar title), a `currentPropertyIdProvider` that reads and writes `lastPropertyId`.
- Put the number parser (commas stripped, at most 2 decimals, > 0) in `core/domain/number_input.dart`; S01-8, S01-9 and S01-11 reuse it.
- The form is a full-screen route outside the shell: `/properties/new`, `/properties/:id/edit`.
- Deleting a property is out of scope.

**Handoff (developer, 2026-11-29)**

- Files:
  - Domain (pure Dart): `app/lib/core/domain/number_input.dart` (the shared number parser: commas ignored, spaces trimmed, at most 2 decimal places, greater than 0), `text_input.dart` (`trimToNull`, `cleanEntries`, `splitCommaList`, `joinWithAnd`) and `property_input.dart` (name and acres validators with the AC3 messages, `propertySubtitle`, `countyLabel`, `acresLabel`).
  - `app/lib/features/properties/`: `current_property.dart` (`currentPropertyProvider`, `currentPropertyIdProvider`, `pickCurrentProperty`, `selectCurrentProperty`, which writes `lastPropertyId`), `properties_screen.dart`, `property_form_screen.dart`, `property_switcher_sheet.dart` and `add_property_prompt.dart`. `app/lib/features/home/home_screen.dart` has the empty state, the title with the dropdown arrow and the overflow menu.
  - `app/lib/core/data/watch_providers.dart`: stream providers over the repositories (`propertiesProvider`, `propertyProvider`, `lastPropertyIdProvider`, `draftProvider`, `planVersionsProvider`, `practicesProvider`, `documentProvider`). None of them retries (`noRetry`), for the same reason as D01-1.
  - Routes: `app/lib/app_routes.dart` holds the locations (re-exported by `app.dart`, so `AppRoutes.home` still works). `/properties/new` and `/properties/:propertyId/edit` are top-level routes outside the shell, opened with `context.push`. Save goes to Home with `go`.
- Decisions:
  - AC6: the county shows as "Llano County" whether "Llano" or "Llano County" was typed. `countyLabel` adds " County" unless the text already ends with it. The AC's example can be read either way.
  - "Save" is a `TextButton` in the AppBar, so it is always visible on a long form. The name field has no `maxLength`, so the AC3 error can show. Length is counted after trimming.
  - Parser details: trailing zeros don't count as decimal places ("12.50" is fine), and exponents ("1e3") are not numbers. The wildlife-acres check runs only when both acreages are valid.
  - Editing doesn't change which property is current. Home shows a loading indicator until the property list and `lastPropertyId` have both loaded.
- Tests: 22 tests in all. 12 are unit tests in `app/test/core/domain/number_input_test.dart` and `property_input_test.dart` (AC3, AC4 parser and AC6 subtitle). 10 are widget tests in `app/test/features/properties/properties_test.dart`, covering AC1–AC10.
- Shared widget-test setup (QA, please note): `app/test/support/test_app.dart` gives each test an in-memory database (`newTestDatabase`), a fixed clock, the catalog read from disk, and fakes for the picker, store and opener. Two things it works around:
  - Drift closes query streams on a zero-length timer, which a widget test reports as a pending timer. The test database uses `closeStreamsSynchronously: true`.
  - In a widget test, taking `.first` of a drift `watch…()` stream that the app is also watching can stall every later query. Test reads use plain queries; `PlanRepository.getDraft` was added for this.
- Changed QA's and my S01-1 tests' setup only: Home now reads the database, so `pumpApp` in `app/test/app_test.dart` and `app/test/app_qa_test.dart` (and the router sub-route test there) overrides `databaseProvider` with an in-memory database. No assertion changed.
- Verify: from `app/`, run `flutter analyze` and `flutter test test/features/properties test/core/domain`.

**Also in this batch (not S01-7 criteria)**

- **D01-1 fixed, awaiting QA re-check.** `catalogProvider` has `retry: (_, _) => null`, and `QA S01-3 D01-1` in `app/test/core/catalog/catalog_provider_qa_test.dart` is un-skipped and passes. Only its "Today this takes about 38 s" comment changed to the past tense. `dart format` re-wrapped the test once `skip:` was gone. The QA report's defect entry says it is fixed.
- **D01-2 fixed, awaiting QA re-check (S01-6).** `PlanRepository.addPractice`, `updatePractice` and `deletePractice` (and the new `deletePracticesUnder`) throw `StateError` unless the practice's version is a draft that isn't soft-deleted. The check and the write run in one transaction. `deletePractice` on an unknown id now also throws.
  - New tests in `app/test/core/data/plan_repository_test.dart`: `D01-2: practices of a saved plan cannot be added, changed or deleted in place`, `D01-2: practices of a discarded draft cannot be added, changed or deleted` and `D01-2: deleting an unknown practice throws`. All three failed before the fix.
  - QA's own skipped D01-2 test isn't in this tree.
- CI (`.github/workflows/ci.yml`):
  - The workflow now also runs on tags matching `v*`. After the debug APK is built, a tag build copies it to `wildlife-plan-tracker-<tag>-debug.apk` and creates a GitHub Release for the tag with `softprops/action-gh-release@v2` (`fail_on_unmatched_files: true`). The job has `permissions: contents: write`. Branch pushes and PRs run the same steps as before; the two release steps are skipped there.
  - The generated-code check is now `git status --porcelain`, so untracked generated files fail too. It prints the porcelain output when it fails. Every platform file `flutter pub get` writes is git-ignored, so the check passes on a clean checkout.
  - Not run here: tags and releases need GitHub. Checked locally only that the YAML parses with the intended triggers and steps.

**QA (2026-11-29, round 3)**

- Done. All 10 criteria pass. The probes cover the name at exactly 100 and 101 characters, acres from 0.01 to 1,000,000, wildlife acres equal to the total or with no total, double-tapping Save, 100-character names on Home, the list and the switcher, a switcher with 30 properties, switching then restarting, and the current property being deleted while Home is open (Home moves to the first by name), also when none is left (AC1 again).
- Open, non-blocking: **D01-3 (minor)**. The shared number parser accepts a 400-digit number as Infinity: it is saved, shown as "∞ acres", and the Edit form then refuses its own value. Fix: treat a non-finite number as invalid (and consider an upper limit). Then un-skip `QA S01-7 D01-3` in `app/test/core/domain/number_input_qa_test.dart`.
- QA tests: `app/test/features/properties/properties_qa_test.dart` and `app/test/core/domain/number_input_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.
- Also in this batch: D01-1 and D01-2 are closed (see S01-3 and S01-6). CI: the `git status --porcelain` check passes on a clean tree and fails on an untracked or stale generated file (checked locally); the release on `v*` tags is **Needs GitHub**, for the main session to check when Sprint 1 is tagged. Review notes (a write token on every run, the third-party release action) are in observation 21 of the report.
- Re-check (QA, round 4, 2026-11-29): **D01-3 closed.** The fix in `ca62892` is verified: `QA S01-7 D01-3`, un-skipped by the merge, passes, as do the developer's five `D01-3` unit tests and the `D01-3` widget test in `properties_test.dart` (refused with "Use 10,000,000 or less"; the maximum saves and the Edit form accepts it). A new QA probe, `QA S01-7 D01-3: text that Dart could read as a special number is not a number in any field`, covers "Infinity", "NaN", "1e400", "0x7EA" and non-ASCII digits.

---

### S01-8 Guided import, part 1: attach, property and activities, saved as a draft

Status: Done
Traces: IMP-1 (phone only), IMP-2, PLN-2 (plan fields), PLN-3 (partial: stored with the version, opened in another app), PLN-4 (guided import and, by skipping the attachment, a blank plan), PLN-12 (wizard warning)

As a landowner, I want to enter my plan step by step with the document at hand,
and finish later if I'm interrupted, so that I can enter it without retyping.

**Acceptance criteria**

Start and resume

1. Given the current property has no plan and no draft, then Home shows a card
   "No plan yet" with the text "Enter your wildlife management plan to start
   tracking." and a button "Import your plan"; tapping it opens the wizard (AppBar
   "Import plan") at "Step 1 of 5: Attach plan". [widget]
2. Given the wizard opens, then one draft plan version exists for the property;
   leaving and reopening the wizard reuses the same draft. [widget]
3. Given a draft whose saved step is 3, then Home shows a card "Plan import in
   progress" with "Step 3 of 5" and a button "Continue"; tapping it opens step 3
   with the saved values. [widget]
4. Given the user taps Next on step 3, when the app is force-stopped and
   relaunched, then "Continue" opens step 4 and the ticked activities are kept.
   [manual, Needs device]
5. Given any step, when the close (X) button or system back on step 1 is used,
   then the wizard closes to Home and every step already saved with Next is kept.
   Back on steps 2–5 goes to the previous step, showing its saved values.
   [widget]
6. Given the wizard's overflow menu, when "Discard import" is tapped, then a
   dialog "Discard this plan import?" says "The attached document and everything
   entered in the wizard will be deleted." with "Cancel" and "Discard". Discard
   soft-deletes the draft, its practices and its document, deletes the local file
   copy, and Home shows "No plan yet" again. Cancel changes nothing. [widget]

Step 1: Attach plan

7. Given step 1, when "Choose PDF or DOCX" is tapped and the picker returns
   `Plan 2024.PDF` (2,400,000 bytes), then the file is copied to
   `<app documents>/documents/<propertyId>/<documentId>.pdf`, a `planSource`
   document row stores the file name "Plan 2024.PDF", the MIME type and the size,
   the draft points to it, and the step shows "Plan 2024.PDF", "2.4 MB" and the
   buttons "Open" and "Replace". [widget]
8. Given the picker is cancelled, then nothing changes and no document row is
   created. [widget]
9. Given the picker returns a file ending `.doc`, `.jpg` or with no extension,
   then a snackbar says "Only PDF or DOCX files can be attached." and nothing is
   stored. Extensions are case-insensitive: `.PDF` and `.Docx` are accepted.
   [widget]
10. Given a document is attached, when "Replace" picks another file, then the new
    one is attached, the old row is soft-deleted, its local copy is deleted, and
    the draft points to the new one. [widget]
11. Given step 1 with no document, when "Continue without a document" is tapped,
    then step 2 opens; the draft has no source document. [widget]
12. Given a document is attached, when "Open" (step 1) or the AppBar action with
    tooltip "View plan document" (steps 2–5; hidden when nothing is attached) is
    tapped, then `DocumentOpener.open` is called with the file's path and MIME
    type; if it reports that no app can open it, a snackbar says "No app on this
    phone can open this file." [widget, with a fake opener]
13. Given a real PDF and a real DOCX attached on a phone, when "Open" is tapped,
    then each opens in another installed app, with no network needed. [manual,
    Needs device]

Step 2: Property

14. Given "Step 2 of 5: Property", then it shows "County", "Appraisal district",
    "Total acres", "Wildlife acres" and "Ecoregion" filled from the property, and
    the plan fields "Plan start year", a switch "Ongoing plan" (on by default),
    "Plan end year" (shown only when the switch is off), "Target species" (helper
    text "Separate with commas") and "Prepared by". [widget]
15. Given step 2 on 2026-11-28, when Next is tapped with: no start year, then
    "Enter the plan's start year"; start year "26", "1989" or "2028", then "Enter a
    year between 1990 and 2027"; end year 2025 with start year 2026, then "End year
    can't be before the start year"; acres errors as in S01-7 AC3. The step does
    not advance while any error shows. [widget]
16. Given valid values and target species " White-tailed deer, ,Bobwhite quail ",
    when Next is tapped, then the property row gets the county, district, acres
    and ecoregion; the draft gets start year, end year (null when ongoing), target
    species ["White-tailed deer", "Bobwhite quail"] and preparer; the saved step
    becomes 3; and step 3 opens. [widget]

Step 3: Activities

17. Given "Step 3 of 5: Activities", then 7 checkboxes are shown with the activity
    labels in enum order, none ticked for a new draft. [widget]
18. Given step 3, then the coverage banner (S01-5) updates as boxes are ticked: 0
    ticked shows the error banner (icon `Icons.error_outline`) "This plan covers 0
    of the 7 activities. It doesn't meet the minimum of 3."; 3 ticked shows the
    caution banner (icon `Icons.warning_amber`) with the 3-activity message; 4
    ticked shows no banner. [widget]
19. Given 0 ticked, when Next is tapped, then "Tick at least one activity to
    continue." shows and the step does not advance. Given 1 to 3 ticked, Next is
    allowed (the banner is a warning only). [widget]
20. Given ticked activities, when Next is tapped, then the draft stores them (enum
    names, in enum order), the saved step becomes 4, and step 4 opens (built in
    S01-9; a placeholder is fine until then). [widget]

**Notes for the developer**

- Files: `features/import/` (wizard shell with step indicator, one widget per step), `core/data/document_store.dart` (copies a picked file into app storage, deletes copies), `core/data/document_opener.dart` (interface plus the platform implementation). Route: `/properties/:id/import`, outside the shell.
- Put `file_picker` behind a small `PlanFilePicker` interface (`FileType.custom`, `allowedExtensions: ['pdf', 'docx']`) and check the extension again after picking, since some pickers ignore the filter. Widget tests use fakes for the picker, store and opener.
- On Android the system picker can also show Google Drive if the Drive app is installed. That is the operating system's picker; the app calls no Google API.
- "Opens beside the wizard" (IMP-1) and "opens in the app" (PLN-3) are met this sprint by opening the file in another app. An in-app viewer comes later. Q6 covers the packages this needs.
- Size text: bytes / 1,000,000 with one decimal and " MB" ("2.4 MB"); under 0.1 MB show "<0.1 MB".
- Edits on a step are kept in memory while the wizard is open and saved to the draft when Next is tapped (IMP-2). Save the step and the data in one transaction.
- Build the coverage banner as one shared widget (`features/plan/coverage_banner.dart`); S01-9 and S01-10 reuse it.

**Handoff (developer, 2026-11-29)**

- Packages (Q6, approved): `open_filex` 5.0.0 is new. `path_provider` 2.1.6 and `path` 1.9.1 were transitive and are now direct. All are pinned in `pubspec.lock`.
- Files:
  - `app/lib/core/data/`:
    - `plan_file_picker.dart`: `PickedFile`, `PlanFilePicker`, and `SystemPlanFilePicker`, which calls `FilePicker.pickFile` with `FileType.custom` and `['pdf', 'docx']`.
    - `document_store.dart`: `DocumentStore`, and `LocalDocumentStore` in the app documents folder from `path_provider`. It writes `documents/<propertyId>/<documentId>.<ext>`.
    - `document_opener.dart`: `DocumentOpener`, and `OpenFilexDocumentOpener`, which maps `open_filex` results to `opened`, `noAppToOpen`, `fileNotFound` and `failed`.
    - `plan_import_service.dart`: `PlanImportService`, the wizard's writes. Each step's data and its next import step go in one transaction.
    - `providers.dart`: `documentStoreProvider`, `planFilePickerProvider`, `documentOpenerProvider` and `planImportServiceProvider`, which widget tests override.
    - Repositories: `PlanRepository.discardDraft`, `deletePracticesUnder` and `getDraft`, and `DocumentRepository.watchById`.
  - Domain: `app/lib/core/domain/plan_document.dart` (extension check, MIME types, "2.4 MB" / "<0.1 MB") and `plan_input.dart` (year validators, the S01-9 AC11 and AC12 texts).
  - UI:
    - `app/lib/features/import/`: `import_wizard_screen.dart` (AppBar "Import plan", Close, "View plan document", "Discard import", step header with a progress bar, `PopScope` for system back), `attach_step.dart`, `property_step.dart`, `activities_step.dart`, `wizard_layout.dart` and `import_steps.dart`.
    - `app/lib/features/plan/coverage_banner.dart`: the shared banner.
    - `app/lib/features/home/plan_status_card.dart`: "No plan yet" or "Plan import in progress".
  - Route: `/properties/:propertyId/import`, outside the shell. Home opens it with `context.push`.
- Android: `open_filex` merges `READ_EXTERNAL_STORAGE` (up to API 32) and `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO` and `READ_MEDIA_AUDIO` into the app. The app only opens its own copies under the app's data folder, which `open_filex`'s FileProvider serves with no permission, so `app/android/app/src/main/AndroidManifest.xml` removes all four with `tools:node="remove"`. The first build of the merged manifest is in CI, since there is no Android SDK here.
- Decisions and assumptions:
  - A picked file is copied and attached at once (document row and draft pointer in one transaction), not on Next. The copy is already on disk, and AC7 expects the step to show it. If saving fails, the new copy is deleted. A replaced copy is deleted after the commit. Next (or "Continue without a document") then saves step 2.
  - Next always saves the step after the current one, even when coming back from Review with Edit, as AC16 says ("the saved step becomes 3").
  - Back on steps 2–5 drops that step's unsaved edits and shows the previous step's saved values. Close, system back on step 1, Discard and Save plan all `go` to Home.
  - Opening the wizard creates the draft (AC2), so leaving at once shows "Plan import in progress" with "Step 1 of 5" on Home.
  - With "Ongoing plan" off, the end year is required ("Enter the plan's end year") and must be 1990–2100 ("Enter a year between 1990 and 2100"). The ACs don't say; this is my assumption. "Today" for the start-year limit comes from `clockProvider`, in local time.
  - "Tick at least one activity to continue." shows as red text under the checkboxes, not as a snackbar.
  - The size shown is the copied file's length.
  - Messages not given by the ACs: "This file is no longer on this phone." (file missing), "This file couldn't be opened." (other failures) and "The file couldn't be attached." (copy failed).
- Bug found while testing: when the picked file couldn't be read, `LocalDocumentStore` left a partial copy, because `IOSink.close()` throws again after a failed `addStream`. Fixed and covered by `a failed read leaves no partial copy`.
- Tests: 36 tests in all.
  - 20 are widget tests in `app/test/features/import/import_wizard_test.dart`, covering AC1–AC3, AC5–AC12 and AC14–AC20. System back is sent with `handlePopRoute`.
  - 16 are unit tests: 8 in `app/test/core/data/plan_import_service_test.dart` (draft reuse, attach, refuse, replace, continue without, property step, activities step, discard), 2 in `document_store_test.dart` (copy path and bytes, delete), 3 in `app/test/core/domain/plan_document_test.dart` and 3 in `plan_input_test.dart` (start year, end year and the species split). `document_store_test.dart` also has the partial-copy test.
- Manual, Needs device: AC4 (force-stop and relaunch at step 4) and AC13 (open a real PDF and DOCX in another app, offline).
- Verify: from `app/`, run `flutter test test/features/import/import_wizard_test.dart test/core/data/plan_import_service_test.dart test/core/data/document_store_test.dart`.

**QA (2026-11-29, round 3)**

- Done. 18 criteria pass; AC4 (force-stop and relaunch) and AC13 (opening a real PDF and DOCX in another app, offline) are Needs device, since they need a phone. For AC4, `QA S01-8 AC4 (simulated restart)` rebuilds the app on the same database and continues at step 4 with the ticks kept.
- The probes cover system back and Close on every step, resuming at steps 2, 4 and 5, one draft per property while switching, Discard after a Replace (both rows deleted and both copies gone), Discard and Replace with real files in a temp folder, a failed copy, the opener's other results, start years 1990 and 2027, an end year equal to the start year or up to 2100, turning "Ongoing" back on, very long county, species and preparer, and exactly 3 and 0 activities.
- See observation 15 in the report: the discard dialog says "everything entered in the wizard will be deleted", but step 2's property fields stay on the property.
- QA tests: `app/test/features/import/import_wizard_qa_test.dart` and `app/test/core/data/plan_import_service_qa_test.dart`.

---

### S01-9 Guided import, part 2: practices and review, saved as version 1

Status: Done
Traces: IMP-2, IMP-3, IMP-4, PLN-2 (practice fields), PLN-4, PLN-8 (practiceKey), PLN-12 (review warning), SCH-1, SCH-2

As a landowner, I want to add my plan's practices from the catalog or in my
plan's own words, check the summary and save it, so that the app can track my
progress against it.

**Acceptance criteria**

Step 4: Practices

1. Given "Step 4 of 5: Practices" with Habitat control and Census counts ticked,
   then there is one section per ticked activity, in enum order, headed by the
   activity label, each with the buttons "Add from catalog" and "Add custom
   practice". [widget]
2. Given "Add from catalog" under Habitat control, then a list shows only the 9
   Habitat control catalog practices, in catalog order, each with the name and a
   subtitle of unit, window and frequency, e.g. "acres · Dec–Mar · Once". [widget]
3. Given "Prescribed burning" is picked, then the practice editor opens with
   Description "Prescribed burning", Unit "acres", Window start "Dec" and end
   "Mar", Frequency "Once", and Target amount and Area or location empty (IMP-3).
   [widget]
4. Given "Add custom practice", then the editor opens with Description empty, no
   unit chosen, Window Jan to Dec and Frequency "Once"; saving it stores the
   practice with no catalog key under that section's activity (IMP-4). [widget]
5. Given the editor, then it has "Description", "Target amount" (with the chosen
   unit as suffix), "Unit" (the 6 units), "Area or location", "Window starts",
   "Window ends", a window preview, and "Frequency" ("Once", "Set number of
   times", "Weekly", "Monthly", "Ongoing"), with a "Times a year" field shown only
   for "Set number of times". [widget]
6. Given the editor, when Save is tapped with: empty Description, then "Enter a
   description"; Description over 200 characters, then "Use 200 characters or
   fewer"; Target amount "0", "-3" or "abc", then "Enter an amount greater than
   0"; no unit, then "Choose a unit"; "Set number of times" with 1, 100 or empty,
   then "Enter a number from 2 to 99". An empty Target amount is valid (no
   target). [widget]
7. Given Window starts "Dec" and ends "Feb", then the preview reads "Dec–Feb
   (crosses the year end)"; given Mar and May, it reads "Mar–May"; given Jan and
   Dec, it reads "Year-round". [widget]
8. Given a valid editor, when Save is tapped, then the practice is saved to the
   draft at once with a new `practiceKey`, and the section lists it with the
   description and a subtitle such as "200 acres · Dec–Mar · Once" or, with no
   target, "No target amount · Dec–Mar · Once"; the location, when set, is shown
   on a second line. [widget]
9. Given a listed practice is tapped, then the editor reopens with its values;
   saving keeps its `practiceKey`; "Delete practice" asks "Delete this practice?"
   with "Cancel" and "Delete", and Delete removes it from the section. [widget]
10. Given "Brush management" is already in the plan, then the catalog list shows
    "Added" beside it and it can still be added again (e.g. a second pasture).
    [widget]
11. Given ticked activity Supplemental water has no practices, when Next is
    tapped, then "Add at least one practice under Supplemental water, or go back
    and untick it." shows and the step does not advance. Given both Supplemental
    water and Census counts have none, the text is "Add at least one practice
    under Supplemental water and Census counts, or go back and untick them."
    (activities in enum order; three or more are joined with ", " and a final
    " and "). [widget]
12. Given Habitat control has 2 practices, when the user goes back to step 3 and
    unticks it, then a dialog asks "Remove 2 practices under Habitat control?"
    with "Cancel" and "Remove"; Remove unticks it and deletes those practices;
    Cancel leaves it ticked. With 1 practice the text is "Remove 1 practice under
    Habitat control?". [widget]

Step 5: Review and save

13. Given "Step 5 of 5: Review", then it shows: the property name, County, Total
    acres ("1,250 acres"), Wildlife acres, Ecoregion, Plan years (e.g. "2026
    onward" or "2024–2028"), Target species joined with ", ", Prepared by, Plan
    document (the file name or "No document attached"); then each chosen activity
    with its practices (description, target such as "200 acres" or "No target
    amount", window label, frequency label, and location when set). Optional
    fields that are empty show "Not set". [widget]
14. Given the plan covers fewer than 4 activities, then the review shows the
    coverage banner from S01-5, and "Save plan" is still enabled. [widget]
15. Given each review section ("Property", "Activities", "Practices"), then its
    "Edit" button opens that step; after editing, Next leads back through the
    steps to Review. [widget]
16. Given a complete draft, when "Save plan" is tapped, then the version is
    activated (S01-6 AC11): status active, version 1, effective from Jan 1 of the
    start year; Home opens with the snackbar "Plan saved as version 1". [widget]
17. Given the plan is saved, then Home no longer shows "Import your plan" or
    "Continue", and opening `/properties/<id>/import` for that property goes to
    Home instead. [widget]

**Notes for the developer**

- Files: `features/import/practices_step.dart`, `practice_editor.dart`, `review_step.dart`; reuse `coverage_banner.dart`.
- New practices go at the end of their activity (`sort_order`). The editor writes straight to the draft (IMP-2: nothing is lost if the app is killed).
- The editor has no "only in these years" field this sprint (PLN-6 UI is deferred); `years` stays empty, meaning every plan year.
- Number input uses the S01-7 parser (commas ignored, at most 2 decimals).
- A plan can be saved with 1 to 3 activities; it is the landowner's existing plan, and the banner tells them the consequence.

**Handoff (developer, 2026-11-29)**

- Files:
  - `app/lib/features/import/`: `practices_step.dart` (one keyed section per ticked activity, `practices-<activity>`), `practice_editor_screen.dart`, `catalog_picker_screen.dart` and `review_step.dart` (sections keyed `review-property`, `review-activities` and `review-practices`).
  - `app/lib/core/domain/practice_input.dart`: editor validators, `windowPreview`, `targetLabel`, `practiceSummary` and `catalogPracticeSummary`.
  - The step 3 removal dialog is in `activities_step.dart`.
- Routes: sub-routes of the import route, opened with `context.push`: `catalog?activity=<name>`, `practices/new?activity=<name>[&catalogKey=<key>]` and `practices/:practiceId`. Picking from the catalog uses `pushReplacement`, so Save in the editor returns straight to step 4.
- AC17 is enforced in the router: the import route has an async `redirect` that calls `PlanImportService.canImport` and sends a property with an active plan to Home before the wizard opens. If the wizard is reached without the guard, it creates no draft. It shows "There is no plan to import for this property. It may already have a saved plan." with "Go to Home".
  - Bug found while testing: an earlier version navigated from inside the wizard. On a direct `go` to the import location, that put a second copy of the shell (and its GlobalKey) in the tree while the first was still animating out.
- Decisions:
  - AC12: "Remove" deletes that activity's practices at once and drops it from the saved activities, in one transaction; the saved step stays the same. The AC says Remove deletes the practices. Other tick changes on step 3 are still saved only on Next, which also deletes any practices left under unticked activities.
  - The editor writes to the draft on Save, adding new practices at the end (`sort_order`). `years` stays empty, and is kept when editing. Description and location are trimmed. The target amount uses the S01-7 parser, so 3 decimal places gives "Use at most 2 decimal places".
  - "Delete practice" closes the editor, then deletes the practice, so the editor never shows it as missing.
  - The review shows each practice's target, window and frequency as separate texts joined by " · ", and the location on its own line. The property's name is the "Name" row, and the county shows as entered. A plan that fails `activateDraft`'s checks gets a snackbar naming the problem.
  - Until S01-10's dashboard arrives, Home shows a "Wildlife management plan" card for a saved plan, e.g. "Version 1 · 2026 onward".
- Tests: 35 tests in all.
  - 20 are widget tests in `app/test/features/import/practices_review_test.dart`, covering AC1–AC17. They use a 540 × 1200 screen so dropdown menus and the catalog are built in full. AC13, AC14 and AC17 have two tests each. The second AC17 test covers the wizard without the router guard.
  - 15 are unit tests: 6 in `app/test/core/domain/practice_input_test.dart`, 2 in `plan_input_test.dart` (AC11 and AC12 texts), 5 in `app/test/core/data/plan_import_service_test.dart` (canImport, remove activity, missing practices, step 5, save) and 2 more in `plan_repository_test.dart` (`deletePracticesUnder` and `discardDraft refuses a saved plan`).
- Verify: from `app/`, run `flutter test test/features/import/practices_review_test.dart test/core/domain/practice_input_test.dart`.

**QA (2026-11-29, round 3)**

- Done. All 17 criteria pass. The probes cover all 7 sections and catalog lists, duplicate custom practices, a 200-character description, targets of 0.01 and "1,250.5", 2 and 99 times a year, long text wrapping in step 4 and Review, editing a catalog practice, system back from the editor and after a catalog pick, three missing activities in the message, removing an activity with practices from Review's Edit (it is left out of the saved plan) and closing right after Remove, exactly 3 activities at Review, a one-year plan ("2026"), drafts with no activities or an end year before the start year, double-tapping Save plan, and AC17 for the catalog and editor deep links and for a second property.
- Open, non-blocking: **D01-4 (minor)**. After Remove on the last ticked activity, the saved step stays 4 (or 5), so Continue opens an empty step 4 whose Next goes to Review (or Review directly), where Save plan refuses with "Tick at least one activity." Fix: send the saved step back to 3 when no activity is left, and make step 4's Next refuse a draft with no activities. Then un-skip `QA S01-9 D01-4` in `app/test/features/import/practices_review_qa_test.dart`.
- QA tests: `app/test/features/import/practices_review_qa_test.dart`, `app/test/core/data/plan_import_service_qa_test.dart` and the NFR-5 probe `app/test/features/accessibility_qa_test.dart`.
- Re-check (QA, round 4, 2026-11-29): **D01-4 closed.** The fix in `ca62892` is verified: removing the last activity sends a saved step 4 or 5 back to 3. `QA S01-9 D01-4`, un-skipped by the merge, passes; QA extended it to check that Continue opens "Step 3 of 5: Activities" with nothing ticked and that Next then refuses. New QA tests cover the path from Review's Edit (it also resumes at step 3, and ticking an activity again leads through step 4) and a saved step of 2 or 3 (left as it was). The developer's three `D01-4` unit tests and their widget test pass. `completePracticesStep` still accepts a draft with no activities, but no screen can reach it now (observation 25 in the report).
- Merge note (QA, round 4): the three round 3 tests changed at `e4999d6` to check S01-10's dashboard instead of the interim "Wildlife management plan" card still test AC13, AC16 and AC17. QA tightened them to "Activities met in 2026" and added the version number, status and plan years that the old card's "Version 1 · 2026 onward" text had stood for.

---

### S01-10 Home dashboard: 3-of-7, warnings and practice progress

Status: Done
Traces: LOG-5, LOG-6, LOG-7, LOG-8 (year selector), PLN-11 (shown separately), PLN-12 (home warning), USR-2, NFR-5

As a landowner, I want to see at a glance which activities are met this year and
how far along each practice is, so that I know what still needs doing.

**Acceptance criteria**

1. Given a property with an active plan, then Home's AppBar shows a year button
   with tooltip "Year" and the selected year as its text (default: the current
   year); its menu lists `selectableYears` newest first; choosing 2025 redraws
   Home for 2025. The selected year is shared with the Entries tab and resets to
   the current year when the app restarts. [widget]
2. Given the selected year 2026 with Done practices in Habitat control and
   Supplemental water, one In progress practice in Census counts, a Not started
   practice in Predator control, and no practice in the other three activities,
   then a card titled "Activities met in 2026" shows "2 of 7", the status line
   "Not met yet, 1 more needed", and 7 rows in enum order with the states: Habitat
   control "Met", Erosion control "Not in plan", Predator control "Not started",
   Supplemental water "Met", Supplemental food "Not in plan", Supplemental shelter
   "Not in plan", Census counts "In progress". [widget]
3. Given the same data for a past year 2025, then the status line is "Minimum not
   met"; given 3 or more activities met, it is "Minimum met". [widget]
4. Given the plan covers 3 activities, then the caution coverage banner (S01-5
   AC9) shows above the 3-of-7 card; given 2, the error banner; given 4 or more,
   no banner. [widget]
5. Given an injected clock at 2026-10-01 and 2 activities on track in 2026, then
   the on-track warning from S01-5 AC7 shows under the 3-of-7 card; at 2026-09-30
   it does not show; for 2025 it never shows. [widget]
6. Given the plan, then a section "Planned practices" lists practices that apply
   in the selected year, grouped under activity headings in enum order (only
   activities in the plan), in plan order within each; each row shows the
   description, the window label and a status chip ("Not started", "In progress"
   or "Done"). [widget]
7. Given a practice with a target of 60 acres and 40 acres logged in the year,
   then its row shows a `LinearProgressIndicator` with value 40/60 and the text
   "40 of 60 acres". Given 75 logged, the bar is full and the text is "75 of 60
   acres". [widget]
8. Given a practice with no target, then its row has no progress bar, shows "No
   entries", "1 entry" or "<n> entries", and a "Mark done" button. Tapping "Mark
   done" makes the chip "Done" (and the activity "Met" if it was not) for the
   selected year only, and the button becomes "Undo"; "Undo" restores the earlier
   status. [widget]
9. Given the selected year has unplanned entries, then a section "Unplanned work"
   shows one row per activity that has them, with the activity label, "1 entry" or
   "<n> entries" and a chip "Unplanned", and the text "Unplanned work may not count
   until your plan is amended."; with none, the section is absent. Unplanned
   entries never change the 3-of-7 card. [widget]
10. Given a plan for 2020–2024 viewed in 2026, then Home shows "No plan in effect
    for 2026." and neither the 3-of-7 card nor the practices section. [widget]
11. Given Home shows "0 of 60 acres" for a practice, when a 40-acre entry for it
    is added through the repository, then without any navigation the row shows "40
    of 60 acres" and "In progress". [widget]
12. Given Home with an active plan and sample data, then it passes Flutter's
    `androidTapTargetGuideline` and `textContrastGuideline` in both the light and
    the dark theme. [widget]

**Notes for the developer**

- Files: `features/home/` (dashboard, 3-of-7 card, practice row, unplanned section, year button), a `selectedYearProvider`, and a provider that combines the year's version (`versionForYear`), practices, entries (`watchForYear`) and completions into the S01-4 and S01-5 results.
- Inject `clockProvider` for "today" so AC5 is testable.
- The Home states without a plan or with a draft come from S01-7 and S01-8. This story adds the active-plan view.
- Query only the selected year's entries (the S01-6 index) so Home stays fast with 5 years of data (NFR-3).
- Practice rows are not tappable this sprint (no practice detail yet).

**Handoff (developer, 2026-11-29)**

- Files:
  - Domain (pure Dart): `app/lib/core/domain/dashboard.dart`. `PropertyPlans` holds the saved versions and their practices. `forYear(year, today)` returns the `YearPlan` (version plus the practices that apply), or null. `buildYearDashboard` returns a `YearDashboard`: practice progress, `ThreeOfSeven`, unplanned groups, covered activities and practice groups. It also has `groupByActivity`, `progressBarValue` and `noPlanInEffectMessage`. `EntryInfo` gained optional `description` and `createdAt`, with the mapper updated, for S01-11's list.
  - Data:
    - `PlanRepository.watchSavedPractices` / `getSavedPractices`: the practices of every saved (non-draft) version, joined to `plan_versions`.
    - `app/lib/core/data/watch_providers.dart`: `PropertyYear`, `savedPracticesProvider`, `entriesForYearProvider` (only `watchForYear`, so only the selected year is queried, NFR-3) and `completionsForYearProvider`.
  - `app/lib/features/plan/year_providers.dart`:
    - `selectedYearProvider` is a `Notifier`, in memory only, so it is the current year again after a restart.
    - `selectableYearsProvider`, `shownYearProvider`, `propertyPlansProvider`, `hasActivePlanProvider` and `yearDashboardProvider`.
    - `localToday(clock)` gives today's local date from `clockProvider`.
  - `app/lib/features/plan/`:
    - `year_button.dart`: a `PopupMenuButton` with tooltip "Year".
    - `notice_banner.dart`: `CoverageBanner` now uses it, with the same icons, colors and text.
    - `status_pill.dart`: the chips.
  - `app/lib/features/home/`:
    - New: `plan_dashboard.dart`, `three_of_seven_card.dart` and `practice_row.dart`.
    - `home_screen.dart` shows the year button, the dashboard and S01-11's "Log work" button once the property has an active plan.
    - `plan_status_card.dart` no longer has the "Wildlife management plan" placeholder.
- Decisions:
  - AC10: a year has a plan only when `versionForYear` finds a version and that version's `appliesInYear` is true. Otherwise Home shows "No plan in effect for 2026." in a card, with no 3-of-7 card, no practices and no unplanned section. The year button still offers the plan's years, so 2024 shows that year's dashboard.
  - Year button:
    - The menu runs from the current year back to the earliest start year of any saved version.
    - If the selected year isn't offered for the current property (after switching to a property with a later plan), Home and Entries show the current year. The selection is kept for switching back.
  - "Today" is the clock in local time, read each time the dashboard rebuilds. Known limitation: an app left open across New Year keeps the old default year until it restarts.
  - Coverage banner (AC4): it counts the activities of the practices that apply in the shown year (S01-5 notes) and sits above the card. The on-track warning (AC5) is an error-colored banner with a clock icon, directly under the card.
  - Progress bar (QA observations 8 and 9):
    - `progressBarValue` is full when the practice is Done, and otherwise the fraction kept between 0 and 1. A 60.004 target with 60 logged shows a full bar with "60 of 60 acres", and a negative total never draws a negative bar.
    - Labels are S01-4's `progressLabel`, unchanged. The wizard limits targets to 2 decimals, so odd targets can only come from outside the app's forms. A 0.001 target still shows "0 of 0 acres" as Done in that case.
  - Practice rows also show the location under the description when it is set, as S01-9's lists do, so two "Brush management" rows can be told apart.
  - "Mark done" and "Undo" write through `CompletionRepository` for the selected year only.
  - Home and Entries each wrap their Scaffold in its own `ScaffoldMessenger`, so "Entry saved" lifts the "Log work" button instead of covering it. Side effect: a snackbar sent through the app's root messenger, such as S01-9's "Plan saved as version 1", still shows in the shell above the navigation bar. It briefly overlaps the "Log work" button. This is cosmetic, and I left S01-9 unchanged.
  - The progress bar has a semantics label ("<practice> progress") but no `semanticsValue`. Flutter 3.50 asserts that the value is numeric, and the "40 of 60 acres" text sits beside the bar.
- Tests: 33 in all.
  - 15 unit tests in `app/test/core/domain/dashboard_test.dart` (14 named S01-10, plus one for `groupByActivity`).
  - 1 data test in `app/test/core/data/log_work_data_test.dart` (saved practices).
  - 17 widget tests in `app/test/features/home/dashboard_test.dart`: AC1 ×2, AC2, AC3, AC4 ×3, AC5 ×2, AC6–AC11, and AC12 in the light and the dark theme.
  - Mutation checks: dropping the `appliesInYear` check fails both AC10 tests, and shrinking the year button below 48 dp fails both AC12 tests.
- Shared test setup (QA, please note):
  - `app/test/support/home_helpers.dart` has `appWithPlan`, `useTallScreen` (540 × 2400, so the whole dashboard is built), `chooseYear` and finders for dashboard rows.
  - `TestApp` gained `entries`, `completions`, `addPlan` and `logWork`, plus a top-level `practiceFields`.
- Verify: from `app/`, run `flutter test test/features/home test/core/domain/dashboard_test.dart`.

**QA (2026-11-29, round 4)**

- Done. All 12 criteria pass. The probes cover the year selector across years with no plan (a 2024–2025 plan seen from 2026, a one-year plan, a plan that starts next year), the year chosen on Entries showing on Home, switching to a property whose selector lacks the year and back, exactly 3 met from Oct 1 (no warning; Undo brings it back), unplanned-only work under three activities (0 of 7, states unchanged, the warning counts 0), Mark done and Undo across 2025 and 2026 and after a restart, a stored mark on a target practice, 600 of 60 and targets of 0.5 and 12.75, the coverage banner per year, 200-character text at 320 dp, and the tap-target, labeled tap-target and contrast guidelines at 320 dp in both themes, also with the year menu open.
- Open, non-blocking: **D01-5 (minor, S01-11)**, the "Plan saved as version 1" snackbar covering "Log work" on Home. See S01-11.
- QA tests: `app/test/core/domain/dashboard_qa_test.dart` and `app/test/features/home/dashboard_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.

---

### S01-11 Log work: quick add and the year's entry list

Status: Done
Traces: LOG-1 (without GPS), LOG-2 (subset: date or date range, activity, practice, amount, hours, cost, performed by as free text, notes), LOG-3, LOG-8 (back-fill and late flag), PLN-9, PLN-11, NFR-2

As a landowner, I want to log a piece of work in a few taps, also for last year,
so that my progress is up to date and back-filled work is clearly marked.

**Acceptance criteria**

Quick add

1. Given the current property has an active plan, then Home and Entries show an
   extended FAB "Log work"; without an active plan it is not shown. [widget]
2. Given "Log work" is tapped, then a screen "Pick a practice" shows a section
   "Recent" with up to 5 practices that have entries, most recently logged first
   (by the newest entry's `createdAt`); then one section per activity in enum
   order with all practices that apply in the selected year, in plan order; and a
   last row "Unplanned work" with subtitle "Work that isn't in your plan". A
   practice in Recent also appears in its activity section. With no entries
   there is no Recent section. [widget]
3. Given a planned practice is picked, then a form "Log work" shows the practice
   description and activity label at the top, and the fields "Date" (with a
   switch "Date range"), "Amount" with the practice's unit as a fixed suffix (the
   unit cannot be changed, LOG-3), "Hours worked", "Cost" (prefix "$"),
   "Performed by", "Notes", and a "Save" button. [widget]
4. Given the selected year is the current year, then Date defaults to today;
   given a past year such as 2025, it defaults to Dec 31, 2025. The date picker
   allows Jan 1 of the oldest selectable year through today. [widget]
5. Given Home on 2026-03-14 with "Brush management" (target 60 acres), when the
   test does exactly: tap "Log work", tap "Brush management", enter "12.5" in
   Amount, tap "Save", then an entry is stored with that `practiceKey`, activity
   `habitatControl`, start and end date 2026-03-14, amount 12.5, unit `acres` and
   the active version's id; Home shows the snackbar "Entry saved" and the row "12.5
   of 60 acres". (3 taps plus typing, within LOG-1's 4 taps.) [widget]
6. Given a practice with no target, when the test does: tap "Log work", tap the
   practice, tap "Save", then an entry with no amount is stored and the row shows
   "1 entry" and "In progress". [widget]

Validation

7. Given the "Date range" switch is on, then "Start date" and "End date" are
   shown; an end before the start gives "End date can't be before the start date";
   a start and end in different years give "A date range must stay within one
   year. Log each year's part separately."; a date after today gives "Date can't be
   in the future". [unit for the validator, widget for the messages]
8. Given Amount "0", "-1" or "abc", then "Enter an amount greater than 0"; "1.234"
   gives "Use at most 2 decimal places"; "1,250" is saved as 1250. Hours "0" gives
   "Enter hours greater than 0". Cost "-5" or "abc" gives "Enter a cost of 0 or
   more"; "1,250.5" is saved as 125050 cents. Every field except Date is optional.
   [unit for the validator, widget for the messages]
9. Given a planned practice and a date in a year where that practice does not
   apply, then validation fails with "This practice isn't in your plan for <year>.
   Log it as unplanned work." [unit]
10. Given an entry is saved, then its `plan_version_id` is the version in effect
    on its start date (S01-4 AC4), or null if none is. [unit]

Unplanned work (PLN-11)

11. Given "Unplanned work" is picked, then a list of the 7 activities is shown;
    picking one opens the form with "Activity" (prefilled, can be changed), "What
    was done" (required: "Describe the work"), "Amount" with a "Unit" dropdown
    (required when an amount is entered: "Choose a unit") and the other fields from
    AC3. Saving stores an entry with no `practiceKey`, the chosen activity, the
    description and the unit. [widget]

Entry list and late flag (LOG-8)

12. Given the Entries tab, then it shows the year button from S01-10 (same
    selected year) and the year's entries ordered by start date newest first, then
    by `createdAt` newest first. Each row shows the date or range (shared date
    format), the practice description (or the "What was done" text for unplanned
    work), the activity label, the amount with its unit (e.g. "12.5 acres") when
    set, and chips "Unplanned" and/or "Late" when they apply. Rows are not tappable
    this sprint. [widget]
13. Given no entries in the selected year, then the list shows "No work logged in
    2026 yet." (with the selected year). [widget]
14. Given an injected clock of 2026-01-05 and year 2025 selected, when an entry
    dated Dec 31, 2025 is saved, then it appears in the 2025 list with the chip
    "Late" and counts toward 2025 progress on Home; an entry dated 2026-01-02 saved
    the same day appears in 2026 without "Late". [widget]

End to end

15. Given a fresh install on a phone in airplane mode, when the user creates a
    property, imports a plan with a PDF attached, logs two entries (one planned
    with an amount, one unplanned), and marks a no-target practice done, then
    every step works, Home shows the right statuses and 3-of-7 count, nothing asks
    for a network connection, and all of it is still there after the app is
    force-stopped and reopened. [manual, Needs device]

**Notes for the developer**

- Files: `features/log/` (picker, entry form, entries list), `core/domain/entry_validation.dart` (pure validator for AC7–AC9).
- Routes outside the shell: `/log/pick`, `/log/new?practiceKey=…` and `/log/new?activity=…` for unplanned work.
- Dates are saved as `DateTime.utc(y, m, d)` of the date picked in local time; a single-day entry has end date = start date. Cost is stored in whole cents.
- Copy the practice's unit onto the entry when saving (LOG-3); for unplanned work, the chosen unit.
- "Performed by" is free text this sprint (members are a Next release item). Max 100 characters ("Use 100 characters or fewer").
- Recent practices: query the newest entry per `practiceKey` for the property, then keep those that apply in the selected year.

**Handoff (developer, 2026-11-29)**

- Files:
  - Domain (pure Dart):
    - `app/lib/core/domain/entry_validation.dart`: `validateEntry` with per-field errors and the values to save, plus the field validators and messages.
    - `entry_list.dart`: `entryRows` for the Entries tab and `recentPractices`.
    - `formatting.dart` gained `formatDate`, `formatDateRange` and `formatAmount`.
  - Data: `LogEntryRepository.watchRecentPracticeKeys` / `getRecentPracticeKeys` group by `practice_key` and order by the newest `created_at`, with unplanned and deleted entries left out. `recentPracticeKeysProvider` wraps them. `app/lib/features/plan/year_providers.dart` has `yearPlanProvider` and `entryRowsProvider`.
  - `app/lib/features/log/`:
    - New: `log_work_fab.dart`, `pick_practice_screen.dart`, `unplanned_activity_screen.dart` and `entry_form_screen.dart`.
    - `entries_screen.dart` now has the year's list.
- Routes: top-level, outside the shell, opened with `context.push`:
  - `/log/pick`, `/log/new?practiceKey=…` and `/log/new?activity=…`, as in the notes;
  - `/log/unplanned`, the 7-activity list from AC11, which the notes don't name.
  - `AppRoutes.logPick`, `logUnplanned`, `logPractice(key)` and `logUnplannedWork(activity)` build them.
- Flow:
  - "Log work" pushes the picker and waits for a result. Each step pushes the next. When the form saves, every step closes with `true`, and the screen the button was tapped on shows "Entry saved".
  - Back from the form returns to the picker.
  - The picker and the form use the current property and the year shown on Home and Entries.
- Decisions:
  - Validation:
    - Dates are compared as local calendar dates. "Date can't be in the future" applies to the date, or to the start and end of a range. Range errors show under "End date". The AC9 message shows under "Date" (or "Start date").
    - AC9 checks the plan for the date's year: the version for that year, `appliesInYear`, and the practice key among that year's practices.
  - The date fields are read-only and open the date picker (Jan 1 of the oldest selectable year through today). Turning on "Date range" copies the date into "End date".
  - The "acres" suffix on Amount and the "$" prefix on Cost are always visible: their labels always float.
  - Unplanned work:
    - **Assumption:** "What was done" is limited to 200 characters ("Use 200 characters or fewer"), like a practice description. The ACs don't give a limit.
    - A chosen unit is stored even without an amount. Notes have no length limit (none is given).
  - Number limits come from D01-3 (below): amounts up to 10,000,000, hours up to 10,000 and cost up to $10,000,000. The message is "Use … or less".
  - Entries list:
    - It uses the same classification as Home. An entry whose key isn't among the year's practices gets the "Unplanned" chip and the newest description of that practice from any saved version.
    - "Late" uses `createdAt` in local time.
    - The year button and "Log work" show only with a saved plan. With no property, the tab shows "Add a property to get started".
    - The amount sits right of the text, at most 120 dp wide, and wraps. A layout probe at 320 dp found "123,456.78 gallons" overflowing.
  - Picker: a practice's subtitle is its location when set. "Recent" takes entries from any year, keeps the practices that apply in the shown year, and leaves out unplanned work.
  - If the database write fails, the form stays open with "The entry couldn't be saved."
- Tests: 43 in all.
  - Unit: 15 in `app/test/core/domain/entry_validation_test.dart` (AC7–AC9, AC11) and 8 in `entry_list_test.dart` (AC2, AC12, AC14 and the formats).
  - Data: 4 in `app/test/core/data/log_work_data_test.dart` (AC10 with v1 and v2 and with no plan, AC2's recent keys, and the AC12 mapping).
  - Widget: 16 in `app/test/features/log/log_work_test.dart`, covering AC1–AC9 and AC11–AC14. AC5 and AC6 use exactly the taps the ACs list. The future-date message is reached by moving the injected clock back after the form opens, since the picker can't choose a future date.
- Verify: from `app/`, run `flutter test test/features/log test/core/domain/entry_validation_test.dart test/core/domain/entry_list_test.dart test/core/data/log_work_data_test.dart`.
- **D01-5: Fixed, awaiting QA re-check (2026-11-29).** "Plan saved as version 1" now shows through Home's own `ScaffoldMessenger`, as "Entry saved" does, so it lifts "Log work" instead of covering it.
  - How: Review posts the message to the new `homeNoticeProvider` (`app/lib/features/home/home_notice.dart`) and goes Home. Home (`_PropertyHome` in `home_screen.dart`, now stateful) shows it once, after the frame, in its own Scaffold. That includes a Home built only after the save, when the wizard was opened by a link. Review's validation snackbars still use the wizard's messenger. Files: `home_notice.dart` (new), `home/home_screen.dart`, `import/review_step.dart`. No package added.
  - Tests: two `D01-5: …` widget tests at the end of `app/test/features/import/practices_review_test.dart`. Both failed before the fix because the snackbar was not in Home's Scaffold. QA's two `QA S01-11 D01-5` tests pass with `--run-skipped` and are still skipped for the re-check.

**AC15: manual check on a phone (Needs device).** Record pass or fail for each step, the phone model, the Android version and the commit the APK was built from.

Before you start:

1. Put any PDF on the phone, for example in Downloads. It stands in for the plan.
2. Uninstall any earlier Wildlife Plan Tracker (Settings → Apps → Wildlife Plan Tracker → Uninstall), so this is a fresh install.
3. From the GitHub Actions run for this batch's commit, download the `app-debug-apk` artifact and install the APK. Allow installs from this source if Android asks.
4. Turn on airplane mode, and check that Wi-Fi and mobile data are off.

Steps:

1. Open the app. Home shows "Add a property to get started".
2. Tap "Add property". Enter Name "Test Ranch", County "Llano" and Total acres "1,250", then tap Save. Home opens with the title "Test Ranch" and the card "No plan yet".
3. Tap "Import your plan". On "Step 1 of 5: Attach plan", tap "Choose PDF or DOCX" and pick the PDF from the phone's storage (not Drive). The file name and size show.
4. Tap "Open". The PDF opens in another app. Come back to the wizard and tap Next.
5. Step 2: enter this year as "Plan start year", leave "Ongoing plan" on, and tap Next.
6. Step 3: tick Habitat control, Predator control, Supplemental water and Census counts. No warning banner shows. Tap Next.
7. Step 4: add these from "Add from catalog", tapping Save in the editor each time:
   - under Habitat control, "Brush management" with Target amount 60;
   - under Predator control, "Feral hog control" with Target amount 10;
   - under Supplemental water, "Water source checks" with no target;
   - under Census counts, "Spotlight counts" with no target.

   Tap Next.
8. Step 5: check the summary, then tap "Save plan". Home shows "Plan saved as version 1", the card "Activities met in <this year>" with "0 of 7", the year button with this year, and a "Log work" button.
9. Tap "Log work", then "Brush management". Enter Amount "40" and tap Save. Home shows "Entry saved". The Brush management row shows "40 of 60 acres" and "In progress", and Habitat control shows "In progress".
10. Tap "Log work", then "Unplanned work", then "Supplemental food". Enter What was done "Filled the deer feeder" and tap Save. Home shows "Entry saved" and an "Unplanned work" section with "Supplemental food", "1 entry" and "Unplanned". Supplemental food still shows "Not in plan" in the card.
11. On the "Water source checks" row, tap "Mark done". The chip becomes "Done" and the button "Undo". The card shows "1 of 7" and "Not met yet, 2 more needed", and Supplemental water shows "Met". From Oct 1 to Dec 31, the warning "On track: 2 of 7 activities, with 3 months left in <year>. At least 3 are needed." also shows under the card.
12. Open the Entries tab. It lists two entries dated today, newest first:
    - "Filled the deer feeder", Supplemental food, with the "Unplanned" chip;
    - "Brush management", Habitat control, "40 acres".
13. Check that no screen asked for a network connection or showed a network error.
14. Force-stop the app (Settings → Apps → Wildlife Plan Tracker → Force stop), then open it again.
15. Home opens for "Test Ranch" with this year selected and the same state as step 11: "1 of 7", "40 of 60 acres", "Water source checks" Done with "Undo", and the "Unplanned work" section. Entries lists the same two entries.
16. Turn airplane mode off.

**QA (2026-11-29, round 4)**

- Done. AC1–AC14 pass. AC15 is **Needs device**: it needs a phone in airplane mode, a real PDF and a force-stop. Supporting evidence: `QA S01-11 AC15 (simulated): the owner's device script, steps 1 to 15, works in a widget test and its state survives a restart` follows the script above word for word (with the fake picker and opener) and checks every expected text, then rebuilds the app on the same database. The script, with S01-8 AC4 and AC13, is in the report under "Owner's device checklist for v0.1.0".
- The probes cover amounts, hours and cost at and over their maximums, every cost from $0.00 to $99.99 stored as exact cents, dates in the future, a range across Dec 31 refused and then saved as a late 2025 range, entries saved one second either side of local midnight on Jan 1, Recent after saves made through the form and for a practice limited to one year, 200-character text and 10,000,000-unit amounts at 320 dp, double-tapping Save, Back from every step, deep links with a bad practice key or activity, and the guidelines on Entries, the picker and both forms in both themes. All S01-10 and S01-11 tests, and the whole suite, also pass with `TZ=America/Chicago`.
- Open, non-blocking: **D01-5 (minor)**. For the 4 seconds after "Plan saved as version 1", that snackbar (shown in the shell) covers the "Log work" button on Home, and a tap there does nothing. It meets step 8 to 9 of the device script. No criterion fails as written. Fix: show the message through Home's own `ScaffoldMessenger`, as "Entry saved" is, so the button moves up. Then un-skip the two `QA S01-11 D01-5` tests in `app/test/features/end_to_end_qa_test.dart`.
- QA tests: `app/test/core/domain/entry_validation_qa_test.dart`, `app/test/features/log/log_work_qa_test.dart` and `app/test/features/end_to_end_qa_test.dart`. Details are in `docs/qa/sprint-01-report.md`.

**Also in this batch (not S01-10 or S01-11 criteria)**

- **D01-3 fixed, awaiting QA re-check (S01-7 parser, used by S01-8, S01-9 and S01-11).**
  - `readPositiveNumber` and `positiveNumberError` in `app/lib/core/domain/number_input.dart` now have a per-field `max`. A number over it, or too long to be finite, gets the new `PositiveNumberError.tooLarge` and the message "Use 10,000,000 or less" (`tooLargeMessage`).
  - Maximums: `maxQuantity` 10,000,000 for acres (S01-7 form, S01-8 step 2), targets (S01-9 editor) and logged amounts. `maxHours` 10,000. `maxCostDollars` 10,000,000, the same check in `entryCostError` and `readCostCents`.
  - The maximum itself is accepted. The earlier messages for zero, negative, text and too many decimals are unchanged. Values that can't be saved can't be shown as "∞" or with wrong digits, and the Edit form accepts any value it saved.
  - Tests:
    - `app/test/core/domain/number_limits_test.dart` has 5 tests named `D01-3: …`. Four failed before the fix. The fifth, "messages … are unchanged", is a guard and passed before and after.
    - `D01-3: a 400-digit acreage is refused …` in `app/test/features/properties/properties_test.dart` failed before the fix.
- **D01-4 fixed, awaiting QA re-check (S01-8 AC19, S01-9 AC12).**
  - `PlanImportService.removeActivity` now sends a saved step above 3 back to 3 when the removed activity was the last one ticked, in the same transaction. "Continue" then opens step 3. With other activities left, the saved step stays the same, as before.
  - Tests: in `app/test/core/data/plan_import_service_test.dart`, `D01-4: from saved step 4 …` and `… step 5 …` failed before the fix, and the guard `… while others remain keeps the saved step` passed before and after. The widget test `D01-4: after the last ticked activity is removed, Continue resumes at step 3` in `app/test/features/import/practices_review_test.dart` failed before the fix.
- **CI (`.github/workflows/ci.yml`):**
  - The workflow's default permission is `contents: read`, and the `build` job sets `contents: read`.
  - A new `release` job runs only on `push` of a `v*` tag and `needs: build`. It is the only job with `contents: write`. It downloads the `app-debug-apk` artifact, renames it `wildlife-plan-tracker-<tag>-debug.apk` and creates the Release.
  - `softprops/action-gh-release` is pinned to `3bb12739c298aeb8a4eeaf626c5b8d85266b0e65 # v2.6.2`. `gh api` and curl to api.github.com were refused here for that repository ("GitHub access to this repository is not enabled for this session"), so I read the tags with `git ls-remote`. `v2` and `v2.6.2` are lightweight tags on that same commit.
  - A `v3` line exists (latest `v3.0.4`). Moving to it is a separate decision.
  - Checked only that the YAML parses with the intended jobs, triggers and permissions. The release path needs a tag run on GitHub.
  - QA (round 4): reviewed by reading. The workflow default and `build` are `contents: read`; only `release` has `contents: write`, and it checks out no code. It runs only on a `v*` tag push and only after `build` passes. The tag name reaches the shell only as the quoted `GITHUB_REF_NAME`. `git ls-remote` confirms `3bb12739c298aeb8a4eeaf626c5b8d85266b0e65` is upstream `v2.6.2` (and `v2`). The first tag run is **Needs GitHub**, for the main session at release. Notes are in the report's round 4 CI section.
- **Discard dialog wording (S01-8): not changed.** S01-8 AC6 gives the exact text ("The attached document and everything entered in the wizard will be deleted."). It is inaccurate, because property fields saved on step 2 stay on the property. The analyst should change the criterion first, for example to "The attached document and the plan entered in the wizard will be deleted. Property details stay on the property."

## 3. Out of scope for Sprint 1

| Item | Requirement IDs | When |
| --- | --- | --- |
| Google sign-in, Drive sync, sync status, backup export and restore | USR-3 (sign-in part), SYN-2 to SYN-6, SYN-10, SYN-11 | Later sprint; the app runs local-only |
| Picking a plan from Google Drive through Google's APIs (the Android system picker may still show Drive) | IMP-1 (Drive part) | With sync |
| Viewing the plan document inside the app; it opens in another app this sprint | PLN-3 (in-app part), IMP-1 ("beside the wizard") | Later |
| Maps, GPS location on entries, property boundary | PLN-1 (boundary), LOG-1 (GPS), LOG-2 (location), MAP-* | Later |
| Photos, receipt photos, other documents on the property or an entry | LOG-2 (photos), PHO-* | Later |
| Reminders, the monthly plan notification, the agenda, report due date | SCH-3 to SCH-8 | Sprint 2 (windows and frequency are stored and shown now: SCH-1, SCH-2) |
| Home's "this month's scheduled work", "overdue practices" and "recent entries" sections | Activity logging intro | Sprint 2, with the schedule |
| Editing a saved plan, in place or as a new version; version history; limiting a practice to certain years in the UI; replacing a plan | PLN-7, PLN-10, PLN-6 (UI), IMP-7 | Sprint 2 (the domain rules for versions and years are built now) |
| Editing or deleting entries; showing who created or changed an entry | LOG-9, USR-6 (display) | Sprint 2 (see Q10) |
| Restoring deleted entries, search and filters, one-tap repeat from a reminder | LOG-10, LOG-11, LOG-4 | Next |
| Census survey forms, species list, harvest records | CEN-* | Later |
| Reports, PDF and CSV export | RPT-* | Later |
| County directory, appraisal district autofill, report requirement fields | CAD-* | Later; county and district are plain text now |
| Keyword suggestions, fillable-PDF reading, AI import | IMP-5, IMP-6, IMP-8, IMP-9 | Next / Later |
| Members, roles, invitations, sharing | USR-4, USR-5, USR-7 | Next |
| Deleting a property | Owner role | Later |
| Signed release APK and GitHub Releases | NFR-9 (signed part) | When a keystore secret exists |
| Screen-reader labels and 200% text checks | NFR-10 | Next |

## 4. Open questions

Each has the assumption the developer uses until it is answered.

| # | Question | Assumption for Sprint 1 |
| --- | --- | --- |
| Q1 | Should unplanned work count toward 3-of-7, or only be flagged? (Open in the requirements.) | Only flagged. Unplanned entries never count toward a practice or the 3-of-7 count. |
| Q2 | LOG-7 warns when "fewer than 3 are on track with 3 months left". What is "on track", and when do "3 months left" start? | An activity is on track when it is Met or has a practice In progress. The warning applies from Oct 1 to Dec 31 of the current year. |
| Q3 | Do late entries (logged after the year ended) count toward that year's progress? | Yes. They count and carry a "Late" chip. |
| Q4 | Can one entry's date range cross Dec 31 (e.g. a burn from Dec 30 to Jan 2)? | No. A range must stay within one calendar year; the user logs each year's part separately. |
| Q5 | Can a practice with a target amount also be marked Done by hand? Must a no-target practice have an entry before it can be marked Done? | No manual Done for practices with a target. A no-target practice can be marked Done with or without entries. Marks are stored in a new `practice_completions` table (not in the requirements' data model). |
| Q6 | Opening the attached document in another app needs a package not listed in CLAUDE.md (e.g. `open_filex`) or a small Android platform channel with a FileProvider. Copying the file into app storage needs `path_provider` and `path` as direct dependencies (both already come in through `drift_flutter`). Are these approved? | **Answered: approved by the owner on 2026-11-29.** Add `path_provider`, `path` and `open_filex` (now listed in CLAUDE.md). Keep opening behind the `DocumentOpener` interface, implemented with `open_filex`. |
| Q7 | The units, frequencies and the windows of practices not in the seasonal calendar are the analyst's defaults, not from TPWD. Are they right? | Use the S01-3 table; non-calendar practices are year-round. The catalog's `source` says it must be checked against TPWD guidelines before release. |
| Q8 | Who is `createdBy` / `updatedBy` without a Google sign-in? | A per-install id `local:<uuid>` kept in `local_settings`. It will be mapped to the Google account when sign-in arrives. |
| Q9 | Are generated files (`*.g.dart`) committed, or generated in CI only? | Committed. CI regenerates them and fails if `git diff` shows a change. |
| Q10 | LOG-9 (edit and delete entries) and in-place plan edits (PLN-7) are MVP but not in this sprint. Without them, a mistake in Sprint 1 can't be fixed in the app. Is that acceptable for a Sprint 1 build? | Yes. Both move to Sprint 2 with versioned plan edits. |
| Q11 | Unplanned work needs a name and a unit, and the data model's LogEntry has neither. | Add `description` ("What was done", unplanned only) and `unit` (copied from the practice, or chosen for unplanned work) to `log_entries`. |
| Q12 | Should ecoregion be a fixed list of TPWD ecoregions rather than free text? | Free text this sprint. A list comes with the county data (CAD-3). |
| Q13 | When a past year is selected, what should a new entry's date default to? | Dec 31 of the selected year; today when the current year is selected. |
| Q14 | Which plan start years are valid? | 1990 to next year. The year selector starts at the plan's start year (or the current year, if later). |
| Q15 | What is the app called? (Open in the requirements.) | "Wildlife Plan Tracker" as a placeholder for the app label and title. |
