# Sprint 01 QA report

Two QA rounds, both on 2026-11-29, each in its own git worktree, with
Flutter 3.50.1 (`/opt/flutter`) and no Android SDK:

- Round 1, S01-1 to S01-3: commit `2256443` ("S01-1 to S01-3: scaffold, CI,
  domain windows and starter catalog") on `sprint-01`.
- Round 2, S01-4 to S01-6: commit `167457b` on `sprint-01`. It contains the
  developer's `4d33563` ("S01-4 to S01-6: plan and entry rules, 3-of-7,
  coverage warning, database") and the merge of round 1's QA.

| Story | Criteria | PASS | FAIL | Needs GitHub | Status |
| --- | --- | --- | --- | --- | --- |
| S01-1 Project scaffold, theme, router shell and CI | 11 | 11 | 0 | 0 | Done |
| S01-2 Activities, units, timing windows and frequency | 13 | 13 | 0 | 0 | Done |
| S01-3 Starter practice catalog and loader | 9 | 9 | 0 | 0 | Done (D01-1 open, minor, non-blocking) |
| S01-4 Plan years, entry rules and practice status (domain) | 16 | 16 | 0 | 0 | Done |
| S01-5 3-of-7 evaluation and plan coverage warning (domain) | 11 | 11 | 0 | 0 | Done |
| S01-6 Local database and repositories | 14 | 14 | 0 | 0 | Done (D01-2 open, minor, non-blocking) |

S01-7 to S01-11 are `Todo` and were not verified.

## Results of analyze and test

### Round 1 (S01-1 to S01-3)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (developer's tests) | After QA (with QA tests) |
| --- | --- | --- |
| `git diff --exit-code` after codegen | exit 0, tree clean | exit 0, tree clean |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 64 passed | 109 passed, 1 skipped, 0 failed |

The skipped test is the failing test for D01-1. Run it with
`flutter test --run-skipped --plain-name D01-1 test/core/catalog/catalog_provider_qa_test.dart`.
Today it fails with `TimeoutException after 0:00:02`.

QA added 46 tests (45 run, 1 skipped) in five new files. No production code
was changed.

- `app/test/app_qa_test.dart`: 8 widget tests (S01-1)
- `app/test/core/domain/timing_window_qa_test.dart`: 16 unit tests (S01-2)
- `app/test/core/domain/frequency_qa_test.dart`: 5 unit tests (S01-2)
- `app/test/core/catalog/catalog_qa_test.dart`: 15 unit tests (S01-3)
- `app/test/core/catalog/catalog_provider_qa_test.dart`: 1 unit test and 1 skipped test for D01-1 (S01-3)

### Round 2 (S01-4 to S01-6)

Run from `app/` after `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `167457b`) | After QA (with QA tests) |
| --- | --- | --- |
| `git diff --exit-code` after codegen | exit 0: `database.g.dart` is unchanged | exit 0: the only changes are the 8 new QA test files |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 247 passed, 1 skipped | 351 passed, 2 skipped, 0 failed |

The 2 skipped tests are the failing tests for D01-1 and D01-2. Run the new
one with
`flutter test --run-skipped --plain-name D01-2 test/core/data/plan_repository_qa_test.dart`.
Today it fails with `Expected: throws <Instance of 'StateError'>` and
`Actual: <Instance of 'Future<PlannedPractice>'>`.

QA added 105 tests (104 run, 1 skipped) in eight new files: 48 for S01-4, 21
for S01-5 and 36 for S01-6. No production code was changed. I also ran two
throwaway probes and deleted them: one for negative and tiny amounts, and one
for practice writes on an active plan and non-ASCII name order. Their results
are under Defects and Observations.

- `app/test/core/domain/plan_rules_qa_test.dart`: 20 unit tests (S01-4 AC1–AC5, and `checkDraftComplete` for S01-6 AC11)
- `app/test/core/domain/entry_rules_qa_test.dart`: 12 unit tests (S01-4 AC6–AC8)
- `app/test/core/domain/practice_progress_qa_test.dart`: 16 unit tests (S01-4 AC9–AC16)
- `app/test/core/domain/three_of_seven_qa_test.dart`: 16 unit tests (S01-5 AC1–AC7)
- `app/test/core/domain/coverage_qa_test.dart`: 5 unit tests (S01-5 AC8–AC11)
- `app/test/core/data/database_qa_test.dart`: 16 unit tests (S01-6 schema, foreign keys, CHECKs, dates, rollback, index)
- `app/test/core/data/plan_repository_qa_test.dart`: 8 unit tests and 1 skipped test for D01-2 (S01-6 AC9–AC11, PLN-8, PLN-9)
- `app/test/core/data/repositories_qa_test.dart`: 11 unit tests (S01-6 AC3, AC5, AC12–AC14)

## S01-1 Project scaffold, theme, router shell and CI

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Read `app/pubspec.yaml`: `name: wildlife_plan_tracker`. Direct dependencies: `flutter_riverpod`, `go_router`, `drift`, `drift_flutter`, `uuid`, `intl`, `file_picker` and `material_ui`. Dev dependencies: `build_runner`, `drift_dev`, `flutter_lints` (and SDK `flutter_test`). `pubspec.lock` marks each as direct and pins it: flutter_riverpod 3.5.0, go_router 18.1.4, drift 2.35.4, drift_flutter 0.3.1, uuid 4.6.0, intl 0.20.3, file_picker 13.4.1, material_ui 1.11.1, build_runner 2.17.1, drift_dev 2.35.3, flutter_lints 6.0.0. The only package outside the original list, `material_ui`, is named in the handoff note with "Approved by: main session", and it is now in CLAUDE.md's stack table. `cupertino_icons` was removed. No other package was added. | PASS |
| 2 | Read `app/android/app/build.gradle.kts`: `namespace` and `applicationId` are `com.wildlifeplantracker.app`, and `minSdk = 24`. `AndroidManifest.xml` has `android:label="Wildlife Plan Tracker"`. `MainActivity.kt` is in package `com.wildlifeplantracker.app`, in the matching folder. I generated a fresh 3.50.1 `flutter create` template and compared it: the only differences are the ids, minSdk and signing. | PASS |
| 3 | Read `app/analysis_options.yaml`: it includes `package:flutter_lints/flutter.yaml`, turns on `strict-casts`, `strict-inference` and `strict-raw-types`, and excludes `**/*.g.dart` (also `build/**`, `android/**`, `ios/**`). `flutter analyze` prints "No issues found!" both before and after the QA tests. | PASS |
| 4 | `S01-1 AC4: NavigationBar shows Home, Entries and Properties with Home selected`, plus `QA S01-1 AC4: the root location / redirects to Home` | PASS |
| 5 | `S01-1 AC5: tabs show Entries and Properties, and Home keeps its earlier state`, `QA S01-1 AC5: Entries keeps its own stack, separate from Home` and `QA S01-1 AC5: with a router sub-route, re-tapping the open tab returns to its first screen and other tabs keep theirs` | PASS |
| 6 | `S01-1 AC6: light platform brightness gives a light theme`, `S01-1 AC6: dark platform brightness gives a dark theme`, `S01-1 AC6: both themes are Material 3 from the same seed and follow the system` and `QA S01-1 AC6: the theme follows a platform brightness change while running`. The last one switches brightness after start-up and checks the dark `ColorScheme.fromSeed(appSeedColor)`. | PASS |
| 7 | `S01-1 AC7: an unknown location shows Page not found and Go to Home opens Home`, `QA S01-1 AC7: unknown nested and deep locations also show Page not found` (`/home/nope`, `/entries/123`, `/Home`, `/a/b/c`) and `QA S01-1 AC7: Go to Home from a bad location reached on Properties selects Home` | PASS |
| 8 | Read `.github/workflows/ci.yml`. It runs on `push` with `branches: ['**']` and on `pull_request`, on `ubuntu-latest`, with `defaults.run.working-directory: app`. It sets up Temurin Java 17 and `subosito/flutter-action@v2` with `channel: stable`, `flutter-version: 3.50.1` and `cache: true`. The steps run in order: pub get, build_runner with `--delete-conflicting-outputs`, `git diff --exit-code`, analyze, test, `flutter build apk --debug`, then `actions/upload-artifact@v4` with name `app-debug-apk`, path `app/build/app/outputs/flutter-apk/app-debug.apk` and `if-no-files-found: error`. The upload path is relative to the workspace, which is correct because `defaults.run` only applies to `run` steps. Java 17 is checked against flutter_tools 3.50.1 (`gradle_utils.dart`): AGP 8.0 to 9.4 needs Java 17 or later, and Gradle 9.5.0 runs on Java 17. The project uses AGP 9.3.1 and Gradle 9.5.0. I ran the steps up to `flutter test` locally in the same order. All passed, and `git diff --exit-code` returned 0. | PASS |
| 9 | Checked by the main session: CI run [46202626879](https://github.com/zpanderson/wildlife-plan-tracker/actions/runs/46202626879) for commit 2256443 passed every step (including the stale generated-code check and `flutter build apk --debug`) and uploaded `app-debug-apk` (92,445,058 bytes). | PASS |
| 10 | Ran `git ls-files`, filtered for keystore, jks, google-services, .env, key.properties, p12 and pem. The only match is `app/android/keystores/debug.keystore`. Ran `git grep` for Google API keys (`AIza…`), `apps.googleusercontent.com`, `client_id`, `client_secret`, PEM headers and GitHub, AWS and OpenAI-style tokens: no matches. The only password text is the documented debug key password in `app/README.md` and `build.gradle.kts`. | PASS |
| 11 | `keytool -list -v` shows PKCS12 with 1 entry: alias `androiddebugkey`, PrivateKeyEntry, `CN=Android Debug, O=Android, C=US`, valid from 2026-11-28 23:28:01 UTC until 2056-11-28 (30 years). SHA-1 `41:C5:5F:CE:BD:FB:23:8E:EB:93:B5:2C:22:AB:2A:D8:F1:52:2D:93` and the SHA-256 both match the handoff. `keytool -certreq -keypass android` succeeds, so the key password is `android`. `build.gradle.kts` points `signingConfigs.debug` at `rootProject.file("keystores/debug.keystore")` (that is, `app/android/keystores/`). The `debug` build type uses it, and `release` has no signing config. The root `.gitignore` has `!app/android/keystores/debug.keystore`, and `app/android/.gitignore` has `!keystores/debug.keystore`. `git check-ignore` shows the debug keystore is not ignored, while `release.keystore`, `upload.jks`, `google-services.json` and `key.properties` still are. The debug keystore is tracked. Whether two builds really share one signature is shown by the CI build (AC9). | PASS |

Extra probe (NFR-5, not an S01-1 criterion): `QA S01-1 NFR-5: shell meets
tap-target and contrast guidelines (light)` and `(dark)`. Both meet
`androidTapTargetGuideline`, `labeledTapTargetGuideline` and
`textContrastGuideline`, and each navigation destination is at least 48 x 48.
PASS.

## S01-2 Activities, units, timing windows and frequency (domain)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S01-2 AC1: Activity has exactly 7 values in order with shared labels`. I checked the labels against the shared labels table by reading it. | PASS |
| 2 | `S01-2 AC2: fromName supplementalWater returns the value`, `S01-2 AC2: fromName water throws a FormatException` and `QA S01-2 AC2 AC3: fromName is exact (no trimming, case or index)` | PASS |
| 3 | `S01-2 AC3: PracticeUnit has exactly the six units with matching labels` and `S01-2 AC3: fromName returns known units and rejects pounds` | PASS |
| 4 | `S01-2 AC4: window Dec-Feb includes December, January and February`, `S01-2 AC4: window Dec-Feb excludes March and November` and `QA S01-2 AC4: Nov–Jan contains 11, 12 and 1 and nothing else` | PASS |
| 5 | `S01-2 AC5: Mar-May contains 3, 4 and 5 and not 2 or 6`, `S01-2 AC5: May-May contains only May` and `S01-2 AC5: Jan-Dec and Feb-Jan contain all 12 months`. Also `QA S01-2 AC7: months, wraps and containsMonth agree for every window`, which covers all 144 start and end pairs. | PASS |
| 6 | `S01-2 AC6: a start or end month of 0 or 13 throws ArgumentError`, `QA S01-2 AC6: negative and large months throw ArgumentError` (-1, 0, 13, 100), `QA S01-2 AC6: containsMonth and monthShortName reject 0 and 13` and `QA S01-2 AC6: fromJson turns bad months into FormatException, not TypeError` (0, -1, 13, 12.0, null, missing) | PASS |
| 7 | `S01-2 AC7: (12, 2) wraps with months [12, 1, 2]`, `(11, 1) wraps …`, `(1, 12) does not wrap …` and `(5, 5) does not wrap …`, plus the 144-window QA test (wraps if and only if start > end; months run consecutively from start to end) | PASS |
| 8 | `S01-2 AC8: labels use the en dash, single month and Year-round`, `S01-2 AC8: the dash is U+2013 with no spaces`, `QA S01-2 AC8: Nov–Jan label uses the en dash` and `QA S01-2 AC8: label format for every window` (all 144) | PASS |
| 9 | `S01-2 AC9: Dec-Feb is open on 2027-01-15, 2027-12-01 and 2028-02-29`, `S01-2 AC9: Dec-Feb is closed on 2027-03-01 and 2027-11-30`, `QA S01-2 AC9: Dec–Feb is open on Dec 31 and Jan 1 of the next year`, `QA S01-2 AC9: Nov–Jan opens on Nov 1 and closes after Jan 31` and `QA S01-2 AC9: isOpenOn reads the calendar month of a local value too` | PASS |
| 10 | The five `S01-2 AC10` tests (Dec–Feb 2027 and 2028, Mar–May, Jan–Dec, Feb–Jan merged, UTC date-only). Also `QA S01-2 AC10: Nov–Jan in 2026 gives Jan 1–31 and Nov 1–Dec 31`, `QA S01-2 AC10: February ends on the 29th only in Gregorian leap years` (1900, 2000, 2024, 2026, 2027, 2028, 2100), `QA S01-2 AC10: a window ending in a 30-day month ends on the 30th` and `QA S01-2 AC10: periodsInYear covers exactly the window days, merged and in order`. That last test covers all 144 windows in 2026, 2027, 2028 and 2100, comparing against a day-by-day count. | PASS |
| 11 | `S01-2 AC11: frequency labels`, `S01-2 AC11: times(1) and times(100) throw ArgumentError`, `S01-2 AC11: times accepts counts 2 to 99` and `QA S01-2 AC11: zero and negative counts are rejected everywhere` | PASS |
| 12 | `S01-2 AC12: each frequency converts to the JSON shape and back`, `S01-2 AC12: an unknown kind throws a FormatException`, `S01-2 AC12: a bad or missing count throws a FormatException`, `QA S01-2 AC11 AC12: every count from 2 to 99 has its label and round-trips`, `QA S01-2 AC12: fromJson rejects a double, null or string count and a wrong-case kind` and `QA S01-2 AC12: toJson leaves count out of the non-times kinds` | PASS |
| 13 | `grep -rn "package:flutter\|material_ui\|dart:ui" app/lib/core/domain` finds nothing. Guarded by `S01-2 AC13: lib/core/domain has no Flutter imports`. I also read `core/catalog/catalog.dart`: it imports only `dart:convert` and the domain files. | PASS |

## S01-3 Starter practice catalog and loader

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S01-3 AC1: the bundled file parses to 49 practices with metadata`, plus `QA S01-3 AC1: the file has only the four top-level fields and six fields per practice (no guidance)` | PASS |
| 2 | `S01-3 AC2: each activity has the number of practices in the table` (9, 6, 6, 6, 5, 7, 10) | PASS |
| 3 | `S01-3 AC3: every key is unique and matches ^[a-z][a-z0-9_]*$`, plus `QA S01-3 AC3: keys outside ^[a-z][a-z0-9_]*$ are rejected by name` | PASS |
| 4 | `S01-3 AC4: the 11 seasonal calendar practices have their windows`, `QA S01-3 AC4: calendar windows show the labels from the requirements calendar` and `QA S01-3 AC4: the three wrapping calendar windows split at the year end`. I also read `docs/requirements.md`'s "Starter seasonal calendar" and checked it matches the AC. | PASS |
| 5 | `S01-3 AC5: practices not in the calendar default to Jan-Dec` (all 38, including `grazing_management` and `fire_ant_control`; label "Year-round") | PASS |
| 6 | `S01-3 AC6: spot-checked default units and frequencies` and `S01-3 AC6: every practice matches the catalog table, in file order`. The developer's table is embedded in their test, so I checked it independently: a script parsed the 49-row table straight from `docs/backlog/sprint-01.md` and compared every field of `practices.json` with it. 49 rows, 0 mismatches. | PASS |
| 7 | The seven `S01-3 AC7` tests in `catalog_test.dart`. Also the `QA S01-3 AC7` tests: a month of 13 at index 45 (`harvest_records`); an unknown activity or unit in mid-file practices, named by their own key and not the first one; a missing, empty or non-string key at index 10; a duplicate appended at index 49; each required field missing; 19 wrong-type or bad-value cases, all throwing `FormatException` and never `TypeError`. | PASS |
| 8 | `S01-3 AC8: forActivity(census) returns only census practices in file order`, plus `QA S01-3 AC8: forActivity partitions the catalog in file order for every activity` | PASS |
| 9 | `S01-3 AC9: catalogProvider loads the bundled catalog through rootBundle` and `S01-3 AC9: pubspec.yaml declares the assets/catalog/ folder`. I read `catalog_provider.dart`: it is a `FutureProvider<Catalog>` using `rootBundle.loadString('assets/catalog/practices.json')`. Error path: `QA S01-3 AC9: a malformed bundled catalog surfaces as a FormatException naming the practice` (with retry turned off; see D01-1). | PASS |

## S01-4 Plan years, entry rules and practice status (domain)

Pure Dart: `grep -rn "drift\|package:flutter" app/lib/core/domain` finds
nothing, and S01-2's `no_flutter_imports_test` covers the new files.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S01-4 AC1: an ongoing plan from 2026 applies from 2026 on` and `S01-4 AC1: a 2024-2028 plan applies from 2024 through 2028`. Also `QA S01-4 AC1: a plan that starts and ends in one year applies only in that year`, `QA S01-4 AC1: an ongoing plan applies far into the future and never before its start` (2100 and 9999) and `QA S01-4 AC1: an end year before the start year applies in no year` | PASS |
| 2 | The three `S01-4 AC2` tests. Also `QA S01-4 AC2: limited years on an ongoing plan keep only listed years from the start on`, `QA S01-4 AC2: limited years at the plan edges and repeated years`, `QA S01-4 AC2: a practice keeps its own copy of the years list` and `QA S01-4 AC2: practicesForYear with an empty plan and a plan with no start year` | PASS |
| 3 | The four `S01-4 AC3` tests (today 2026-11-28). Also `QA S01-4 AC3: around the year boundary, the current year comes from today` (2025-12-31 23:59:59 and 2026-01-01, local and UTC) and `QA S01-4 AC3: a plan from 1990 lists every year back to 1990, newest first` (37 years; 1990 is Q14's earliest start year) | PASS |
| 4 | `S01-4 AC4: a single active v1 from 2024-01-01 with no end`, `S01-4 AC4: v1 to 2026-06-30 and v2 from 2026-07-01` and `S01-4 AC4: draft versions are never returned`. Also five QA tests: both ends inclusive across a Dec 31 / Jan 1 change; a change on a leap day; a gap gives null and an overlap gives the higher number, in either list order; a draft with effective dates, a version with none and an empty list give null; an instant near midnight is read by its own calendar fields | PASS |
| 5 | The three `S01-4 AC5` tests cover the AC's five cases. Also `QA S01-4 AC5: on Jan 1 the year just ended uses its Dec 31 version`, `QA S01-4 AC5: the current year follows today on each side of the change` (Jan 1, Jun 30, Jul 1 and Dec 31), `QA S01-4 AC5: a change on Jan 1 gives the old version for the year before` and `QA S01-4 AC5: a version whose plan years have ended is still in effect, and appliesInYear leaves no practices (accepted decision)` | PASS |
| 6 | `S01-4 AC6: an entry belongs to the year of its start date`, `QA S01-4 AC6: the first and last day of a year and a leap day` and `QA S01-4 AC6: a range takes the year of its start date` | PASS |
| 7 | The four `S01-4 AC7` tests are the AC's four cases. Also `QA S01-4 AC7: the last millisecond of Dec 31 is not late and the first of Jan 1 is`, `QA S01-4 AC7: work logged later in the same year is never late`, `QA S01-4 AC7: an entry dated after it was saved is not late` and `QA S01-4 AC7 (Q3): a late entry still counts toward its own year` (it is classified under its practice and Done in 2025, and Not started in 2026). I read `isLate`: it compares the year of `createdAtLocal` with the year of the start date. The caller passes `createdAt.toLocal()`, so the tests don't depend on the host's time zone. | PASS |
| 8 | The four `S01-4 AC8` tests and `entries from other years and deleted entries are left out`. Also six QA tests: a practice limited to 2027 (through `practicesForYear`) makes its 2026 entries unplanned and its 2027 entries planned; reversed input still gives the 7 unplanned groups in enum order; the key decides, not the activity on the entry; empty and other-year input gives empty groups; `QA S01-4 AC8 (PLN-8): entries logged under v1 group under the v2 practice with the same key` (the dropped practice's entry is unplanned); `QA S01-4 AC8 (Q1): unplanned work under a planned activity never counts toward its practice` | PASS |
| 9 | `S01-4 AC9: 25 + 15 of 60 acres is In progress, "40 of 60 acres"`. The AC's "label" is `progressLabel` (handoff). Also `QA S01-4 AC9: the fraction is the logged total over the target` and `QA S01-4 AC9: unit labels are never made singular` ("1 of 2 acres", "1 of 1 head", "1 of 1 each", "0.5 of 3 miles", "1 of 10 hours") | PASS |
| 10 | `S01-4 AC10: exactly 60 is Done, "60 of 60 acres"`, `S01-4 AC10: 75 is Done, "75 of 60 acres", fraction capped at 1` and `QA S01-4 AC10: far over the target is Done with the fraction 1.0` (600 of 60) | PASS |
| 11 | `S01-4 AC11: no entries is Not started, "0 of 60 acres", fraction 0`, `S01-4 AC11: one entry with no amount is In progress with 0` and `QA S01-4 AC11: an entry with an amount of 0 is In progress with a total of 0` | PASS |
| 12 | The three `S01-4 AC12` tests (0.7 + 0.1 against 0.8, "12.75 of 60 acres", "1,250 of 2,000 gallons"). Also `QA S01-4 AC12: float sums that fall just short reach the target` (ten 0.1s against 1, 0.1 + 0.2 against 0.3, three 1/3s against 1), `QA S01-4 AC12: the total is rounded once, after summing` (three 0.004s reach 0.01; one does not) and `QA S01-4 AC12: labels show at most 2 decimals and group thousands` (12.344, 12.346, 59.99, "1,250.5", "1,000,000 of 2,000,000 gallons") | PASS |
| 13 | `S01-4 AC13: 2025 entries, deleted entries and other keys are ignored`, `QA S01-4 AC13: Jan 1 and Dec 31 count; the days around the year do not` and `QA S01-4 AC13: a deleted entry neither completes the practice nor counts as an entry` | PASS |
| 14 | `S01-4 AC14: an amount in another unit is not added but counts as work`, `QA S01-4 AC14: an amount with no unit is not added but counts as work` and `QA S01-4 AC14: entries only in another unit never make it Done` | PASS |
| 15 | The eight `S01-4 AC15` tests (target null and target 0) and `S01-4 AC15: the entry count text covers 0, 1 and n entries`. Also `QA S01-4 AC15: a mark with entries is Done and still shows the entry count`, `QA S01-4 AC15: an undone mark next to an active one, or two active marks, still give Done` and `QA S01-4 AC15: a 2027 mark or a mark on another key is not Done in 2026` | PASS |
| 16 | `S01-4 AC16: a manual done mark is ignored with a target` and `QA S01-4 AC16: a mark does not lift a target practice that is just short of its target` (59.99 of 60) | PASS |

## S01-5 3-of-7 evaluation and plan coverage warning (domain)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S01-5 AC1: two Done habitat practices and one Done water practice meet 2, not 3`, `QA S01-5 AC1: seven Done practices under one activity meet 1` and `QA S01-5 AC1: two Done habitat, one Done water and one In progress census meet 2 with 3 on track` | PASS |
| 2 | `S01-5 AC2: Done under habitat, water and census meets 3` and `QA S01-5 AC2: exactly 3 met is the minimum, also with Not started activities alongside` (2, 3, 4 and 7 met) | PASS |
| 3 | `S01-5 AC3: each of the 7 activities gets a state`, `S01-5 AC3: with no practices, every activity is Not in plan`, `QA S01-5 AC3: the state comes from the best practice status, whatever the order`, `QA S01-5 AC3: the states map cannot be changed` and `QA S01-5 AC3: only Met and In progress are on track`. "Not in plan" relies on the caller passing only the practices that apply in the year; the QA AC4 and AC11 tests build that list with `practicesForYear`. | PASS |
| 4 | `S01-5 AC4: unplanned entries under a third activity do not count` and `QA S01-5 AC4: unplanned work under a third activity and under a planned one leaves the met count at 2` (unplanned census work, unplanned food work next to a food practice, and a key that is not in the plan: food stays Not started and census Not in plan) | PASS |
| 5 | The three `S01-5 AC5` tests. Also `QA S01-5 AC5: at the year boundary, Dec 31 is current and Jan 1 makes it past`, `QA S01-5 AC5: an empty plan in the current year needs 3 more` and `QA S01-5 AC5: a future year reads as not met yet (handoff decision)` | PASS |
| 6 | The five `S01-5 AC6` tests are the AC's five cases. Also `QA S01-5 AC6: the warning starts at midnight on Oct 1` (Sep 30 23:59:59 no, Oct 1 00:00 yes), `QA S01-5 AC6: on track counts activities, not practices`, `QA S01-5 AC6: 3 Met and none In progress is on track`, `QA S01-5 AC6: an empty plan from Oct 1 warns with 0 on track` and `QA S01-5 AC6: a year that just ended and a future year never warn` | PASS |
| 7 | `S01-5 AC7: the warning text for 2026 with 2 on track` (exact text) and `QA S01-5 AC7: the warning text for 0, 1 and 2 on track, and for another current year`. The fixed "with 3 months left" in November and December is the accepted handoff decision (a follow-up for a later sprint). The QA test pins it, so changing it will be a deliberate change. | PASS |
| 8 | `S01-5 AC8: 4 or more activities give no coverage warning` and `QA S01-5 AC8: every set of 4 to 7 activities gives no warning` (all 64 sets) | PASS |
| 9 | `S01-5 AC9: exactly 3 activities give the caution warning` and `QA S01-5 AC9: every set of exactly 3 activities gives the caution text` (all 35 sets, exact text) | PASS |
| 10 | `S01-5 AC10: 0, 1 or 2 activities give the error warning` and `QA S01-5 AC10: every set of 0, 1 or 2 activities gives the error text` (all 29 sets, exact text) | PASS |
| 11 | `S01-5 AC11: two habitat practices, erosion and census count 3 activities and give the caution warning` checks the count, the severity and the start of the text. `QA S01-5 AC11: two habitat practices, erosion and census give the exact caution text` checks the whole text, and `QA S01-5 AC11: a fourth activity limited to 2027 leaves 2026 with the caution warning` builds the set from `practicesForYear`, as Home will. | PASS |

## S01-6 Local database and repositories

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S01-6 AC1: the seven tables exist and schemaVersion is 1` (also `PRAGMA user_version` is 1) and `S01-6 AC1: every table has the common columns` (`id` is the primary key, the four stamp columns are NOT NULL, `deleted_at` is nullable). Also `QA S01-6 AC1: each table has the common columns plus exactly the columns in the developer notes` (each table's full column set, the key NOT NULL columns and the unique `local_settings.key`) and `QA S01-6 AC1: foreign keys are on and every parent column is a foreign key` | PASS |
| 2 | `S01-6 AC2: a new property is stamped from the clock and user` (UUID v4, `createdAt` = `updatedAt` = the clock in UTC, both user columns, `deletedAt` null) and, in `providers_test.dart`, `repositories stamp from the overridden clock and user` | PASS |
| 3 | `S01-6 AC3: an update an hour later changes only updatedAt/By` and `QA S01-6 AC3: later updates keep createdAt and createdBy from the first save` | PASS |
| 4 | The seven `S01-6 AC4` tests in `soft_delete_test.dart`, one per table: the list, get and watch queries leave the row out, and raw SQL still finds it. Also `updateDraft ignores a deleted draft`, `QA S01-6 AC12: soft-deleting an entry makes the stream emit without it`, `QA S01-6 AC11: a soft-deleted draft cannot be activated` and `QA S01-6 (PLN-9): a soft-deleted version is never recorded on a new entry`. The user id is read even when its row is deleted, by design (`QA S01-6 AC5: a soft-deleted user id row still gives the same id`). | PASS |
| 5 | The four `S01-6 AC5` tests: `local:` plus a UUID v4 is stored in `local_settings`, and the same id comes back on later reads, from a new repository, under concurrent first reads, and after closing and reopening a file database in a temp folder. Also `QA S01-6 AC5: a soft-deleted user id row still gives the same id` | PASS |
| 6 | `S01-6 AC6: an entry for supplementalWater stores that text` (raw SQL reads `supplementalWater`, and `gallons` for the unit) | PASS |
| 7 | The three `S01-6 AC7` tests: 2026-12-31 is stored as `2026-12-31` and reads back as `DateTime.utc(2026, 12, 31)`; a timestamp is stored as `2026-03-14T10:30:15.123Z` and reads back as UTC with milliseconds; a local clock is stored as the same instant. Also six QA tests: a start or end date with a time of day is refused and nothing is stored; a local midnight date keeps its calendar date; Jan 1 and Dec 31 entries belong to their own year in `getForYear`; microseconds are cut, milliseconds kept, and stored timestamps sort by time as text; a local clock just after midnight on Jan 1 is stored as its UTC instant; the date converter rejects text that is not `YYYY-MM-DD` | PASS |
| 8 | `S01-6 AC8: a window start month of 13 fails the insert` (also 0, and an end month of 13), `S01-6 AC8: a plan version with status final fails the insert` and the developer's other CHECK tests. Also `QA S01-6 AC8: an UPDATE to status final or import step 0 or 6 also fails` and `QA S01-6 AC8: version 0, an entry unit of pounds and a document kind of photo fail the insert` | PASS |
| 9 | `S01-6 AC9: two calls give one draft, version 1, step 1`, `S01-6 AC9: concurrent calls still give one draft` and `QA S01-6 AC9: the second call returns the draft untouched` (3 days later, by another user, `updatedAt` and `updatedBy` are unchanged) | PASS |
| 10 | `S01-6 AC10: a new practice gets a practiceKey UUID v4 unlike its id`, `S01-6 AC10: updating a practice keeps its practiceKey`, `QA S01-6 AC10: 25 practices get 25 different UUID v4 keys, none equal to any row id` and `QA S01-6 AC10: changing the activity and unit keeps the key; a deleted and re-added practice gets a new one` | PASS |
| 11 | `S01-6 AC11: a complete draft becomes active from Jan 1 of its start year, keeping practice keys`, `S01-6 AC11: a draft with no start year throws and stays a draft` and `S01-6 AC11: a chosen activity with no practice throws and stays a draft`. Also `QA S01-6 AC11: activation sets only the version columns and leaves every practice row untouched` (raw rows: `effective_from` is `2024-01-01`, `effective_to` and `import_step` are NULL, and every other version column and every practice column is unchanged); `QA S01-6 AC11: every refused activation changes no row` (no start year, an activity with no practice, no activities, an end year before the start year, an unknown id, an already active version and a second plan; every version and practice row of the property is compared before and after); `QA S01-6 AC11: a soft-deleted draft cannot be activated`; and `QA S01-6 AC11: activateDraft inside an outer transaction that fails leaves the draft as it was`. I read `activateDraft`: it reads the stamp first, then reads the draft, validates it, checks for an active plan and writes, all inside one `db.transaction`. | PASS |
| 12 | `S01-6 AC12: watchForYear emits the year's entries for the property, newest first, and again when one is added` uses exactly the AC's data. Also `QA S01-6 AC12: every emission holds only the property's entries for the year` (entries for another property, 2025-12-31 and 2027-01-01 are added while it listens), `QA S01-6 AC12: soft-deleting an entry makes the stream emit without it`, `QA S01-6 AC12: equal start dates and createdAt fall back to the id, newest id first` and `QA S01-6 AC12 (NFR-3): the year query uses the (property_id, start_date) index` (`EXPLAIN QUERY PLAN`) | PASS |
| 13 | `S01-6 AC13: markDone twice keeps one mark; undoDone soft-deletes it`, the developer's three other completion tests, `QA S01-6 AC13: undoDone without a mark changes nothing`, `QA S01-6 AC13: undo affects only that year and property` and `QA S01-6 AC13: the undo is stamped with the clock and user` | PASS |
| 14 | `S01-6 AC14: watchAll sorts names case-insensitively; lists round-trip`. Also `QA S01-6 AC14: names equal apart from case keep a stable order`, `QA S01-6 AC14: a 10,000-character name and non-ASCII names read back as saved` and `QA S01-6 AC14: list values with commas, quotes, accents and empty strings round-trip` (the raw JSON text is checked too) | PASS |

Extra probes for S01-6 (not criteria), all PASS:

- Foreign keys: `QA S01-6: every repository write to a missing parent fails
  and stores nothing` (a document, a practice, an entry, a done mark, a
  source document and a raw entry with a missing version) and `QA S01-6:
  foreign keys stay on after a file database is closed and reopened`.
- Transactions (NFR-4): `QA S01-6: a CHECK failure later in a transaction
  undoes the earlier insert`, `QA S01-6: a foreign key failure later in a
  transaction undoes the draft and its practice`, the outer-transaction
  activation test above, and the developer's `writes from several
  repositories can share one transaction and roll back together`.
- Versions (PLN-8, PLN-9): `QA S01-6 (PLN-8, PLN-9): with v1 and v2, entries
  record the version of their date and v1 work carries over to v2 by
  practiceKey`. v1 is saved through the repository. Versioned edits come in
  Sprint 2, so the test hands over to v2 in SQL: v1 is superseded to
  2026-06-30 and v2 is active from 2026-07-01, keeping brush's key and
  dropping census. Entries dated 2025-06-01 and 2026-06-30 record v1, and
  2026-07-01 records v2. For 2026 (today 2026-09-01), `versionForYear` gives
  v2, brush shows "70 of 60 acres" and Done from work logged under both
  versions, and the dropped census practice's entry is unplanned. For 2025 it
  gives v1, and brush shows "100 of 100 acres".

## Defects

### D01-1 catalogProvider retries a catalog parse error for about 38 seconds

- **Fixed in the S01-7 to S01-9 batch, awaiting QA re-check.** `catalogProvider`
  now has `retry: (_, _) => null`, and `QA S01-3 D01-1` is un-skipped and
  passes.
- Story: S01-3. Severity: **minor**. It is non-blocking because no S01-3
  criterion fails and the bundled file is valid and pinned by AC1 and AC6.
- Steps: serve a malformed `assets/catalog/practices.json` through the asset
  channel, then read `catalogProvider.future` in a default `ProviderContainer`
  (or `ProviderScope`).
- Failing test: `QA S01-3 D01-1: with default settings a malformed bundled
  catalog errors within 2 seconds` in
  `app/test/core/catalog/catalog_provider_qa_test.dart`. It is skipped with the
  defect ID. With `--run-skipped` it fails: `TimeoutException after 0:00:02`.
- Expected: a parse error in the bundled catalog cannot be fixed by reading the
  same asset again, so the provider goes to `AsyncError(FormatException)` at
  once.
- Actual: Riverpod 3's default retry applies to any `Exception`, and
  `FormatException` is one. The provider retries 10 times, waiting 200 ms and
  doubling up to 6.4 s. I measured it in real time: the provider stayed
  `AsyncLoading` (with `hasError` true) for 38.25 s, then went to `AsyncError`.
  With `retry: (_, _) => null` the error comes at once. Inside `testWidgets` the
  retry timers never fire, so a widget test of a broken catalog hangs until the
  10-minute test timeout. Future widget tests of screens that read
  `catalogProvider` (S01-9 import) would hit the same hang.
- Suggested fix, for the developer: give `catalogProvider` `retry: (_, _) => null`,
  or set an app-wide retry policy on `ProviderScope` that does not retry
  `FormatException`. Then un-skip the test.

### D01-2 Practices of a saved plan can be added, changed or deleted in place

- Story: S01-6. Severity: **minor**. It is non-blocking because no S01-6
  criterion covers it, and no Sprint 1 screen writes practices of a saved
  plan (editing a saved plan is Sprint 2, PLN-7 and PLN-10).
- Steps: save a plan (`activateDraft`), then call
  `PlanRepository.addPractice(activeVersionId, …)`,
  `updatePractice(practiceOfTheActiveVersion, …)` with a new target, or
  `deletePractice(practiceOfTheActiveVersion)`.
- Failing test: `QA S01-6 D01-2: practices of a saved version cannot be
  added, changed or deleted in place` in
  `app/test/core/data/plan_repository_qa_test.dart`. It is skipped with the
  defect ID. With `--run-skipped` it fails on the first call:
  `Expected: throws <Instance of 'StateError'>`,
  `Actual: <Instance of 'Future<PlannedPractice>'>`. A throwaway probe showed
  all three calls succeed on an active version: a practice is added, the
  first practice's activity is changed, and it is soft-deleted.
- Expected: like `updateDraft`, which "only changes a draft" and throws a
  `StateError` otherwise, the three practice writes refuse a version that is
  not a draft (or is deleted). A saved version's practices are history:
  PLN-9 keeps older entries attached to their version, and the mid-year rule
  reads a past year's targets from the version in effect on its Dec 31.
  Sprint 2's versioned edit writes to a new draft version instead.
- Actual: the writes succeed on an active version (and, from reading the
  code, which has no status check, on a superseded one too), so a saved
  plan's targets, including those of past years, change silently and no new
  version is made.
- Suggested fix, for the developer: in `addPractice`, `updatePractice` and
  `deletePractice`, check inside the transaction that the version (the
  practice's version, for update and delete) is a draft that is not deleted,
  and throw a `StateError` otherwise. Then un-skip the test.

## Accepted decisions (not defects)

The main session accepted these handoff decisions. QA tests cover them, so
changing one later is a deliberate change:

- S01-5 AC7 keeps the fixed text "with 3 months left in <year>" in November
  and December (`QA S01-5 AC7: the warning text for 0, 1 and 2 on track, and
  for another current year`). A follow-up for a later sprint.
- `activateDraft` also rejects a draft with no activities or an end year
  before the start year, and throws a `StateError` when the property already
  has an active plan (`QA S01-6 AC11: every refused activation changes no
  row`).
- `versionForYear` looks only at effective dates; S01-10 will also check
  `appliesInYear` (`QA S01-4 AC5: a version whose plan years have ended is
  still in effect, and appliesInYear leaves no practices (accepted
  decision)`).

## Observations (not defects)

1. **S01-1 AC5:** tapping the open tab goes back to its first screen only for
   pages the router knows about. A screen pushed with `Navigator.push` onto a
   tab's navigator stays on top when the tab is tapped again. An earlier
   version of my probe showed this, and `QA S01-1 AC5: with a router sub-route…`
   shows that router pages (`/home/detail`) are reset. Later stories should
   open sub-screens with go_router routes (`context.push` or `go`).
2. **S01-1 AC8:** `push: branches: ['**']` does not run on tag pushes, so the
   release step in CLAUDE.md ("tags a release (`v0.N.0`), which CI attaches an
   APK to") is not wired up yet. Releases are out of scope for Sprint 1.
3. **S01-1 AC8:** `git diff --exit-code` catches committed generated code that
   is stale. It does not catch a generated file that was never committed,
   because untracked files are not diffed. This matters from S01-6, when Drift
   writes `*.g.dart`. Consider also failing on `git status --porcelain` output.
4. **S01-1 AC8:** build_runner 2.17.1 prints "These options have been removed
   and were ignored: --delete-conflicting-outputs". I confirmed this is
   harmless, as the handoff says.
5. **S01-1 handoff:** the `material_ui` bullet still opens with "Needs a
   decision before QA" and "The main session needs to approve it", even though
   the approval is now recorded in the same bullet. The wording is stale but
   the approval is there.
6. **S01-2 AC9:** `isOpenOn` uses the `month` of whatever `DateTime` it is
   given. The handoff says callers must pass date-only values. S01-4 and S01-11
   need to turn entry dates into `DateTime.utc(y, m, d)` before calling it,
   because a UTC instant near midnight can fall in a different month from the
   local date.
7. **S01-3 (from reading `catalog.dart`):** `parseCatalog` accepts an empty
   `practices` list and an impossible `updated` date such as "2026-13-45"
   (it only checks the pattern). It also ignores unknown fields without a
   warning, so a misspelled `guidence` would be dropped. No criterion requires
   otherwise.

Round 2 (S01-4 to S01-6):

8. **S01-4 (LOG-6), negative amounts:** `evaluatePractice` adds every amount
   in the practice's unit, and `log_entries` has no CHECK on `amount`. A
   probe with one -10 acre entry gave a total of -10, a fraction of -0.17
   and the label "-10 of 60 acres". S01-11 AC8's validator rejects 0 and
   negative amounts in the form, so only data that skips the form (sync,
   later edits) is affected. Consider `CHECK (amount IS NULL OR amount > 0)`
   and clamping `fraction` at 0.
9. **S01-4 AC10 and AC12, targets with more than 2 decimals:** the status
   compares rounded hundredths, but `fraction` divides the raw values. A
   target of 60.004 with 60 logged is Done with a fraction of 0.99993 (the
   bar is not quite full) and the label "60 of 60 acres". A target of 0.001
   rounds to 0 hundredths, so one entry with no amount makes it Done with a
   fraction of 0 and the label "0 of 0 acres". Targets come from S01-9's
   wizard. Limiting them to 2 decimals there (as S01-11 AC8 does for
   amounts), or computing `fraction` from the rounded values, would keep the
   three in step.
10. **S01-4 AC14:** an entry with an amount but no unit counts as work and
    adds nothing, the same as an entry in another unit. S01-11 copies the
    practice's unit onto the entry, so this should not happen from the form.
11. **S01-6 AC14, accented names:** SQLite's `NOCASE` folds ASCII letters
    only. A probe listed "eagle Ranch, Echo Ranch, Home Ranch, Zeta Ranch,
    Élan Ranch": the accented name sorts after Z. AC14's names are ASCII, so
    it passes, but Spanish ranch names are common in Texas. Consider sorting
    in Dart with a locale-aware compare, or storing a folded sort key.
12. **S01-6 AC11 and S01-9:** `checkDraftComplete` lets a draft keep
    practices under activities that are not ticked (`QA S01-4: a one-year
    plan and a practice under an unchosen activity pass`). The wizard's
    coverage warning counts ticked activities and Home's counts practice
    activities (S01-5 notes), so the two can differ. S01-9 should offer
    practices only under ticked activities, or deal with the practices of an
    activity that is unticked.
13. **Follow-up on observation 6:** the date-only columns now refuse a value
    with a time of day (`QA S01-6 AC7: a start or end date with a time of day
    is refused and nothing is stored`), so a UTC instant can't be saved as an
    entry date by accident. A local midnight value keeps its calendar date
    (`QA S01-6 AC7: a local midnight date keeps its calendar date`). S01-11
    still has to build the date from the local calendar date.
14. **Follow-up on observation 3:** `database.g.dart` is committed (Q9) and
    build_runner leaves it unchanged, so CI's `git diff --exit-code` guards
    it. The gap for a new generated file that was never committed remains.

## Edge cases probed

| Area | Covered by |
| --- | --- |
| Windows that wrap the year end (Dec–Feb, Nov–Jan, Aug–Feb, Dec–Mar) | `QA S01-2 AC4/AC9/AC10` tests and `QA S01-3 AC4: the three wrapping calendar windows split at the year end` |
| Year boundaries (Dec 31 to Jan 1, Nov 30 to Dec 1, Feb 28/29 to Mar 1) | `QA S01-2 AC9` tests |
| Leap years (1900, 2000, 2024, 2028, 2100) | `QA S01-2 AC10: February ends on the 29th only in Gregorian leap years` |
| Every window (144 pairs) | the four `all 144 windows` QA tests |
| Invalid months (-1, 0, 13, 100, 12.0, "Dec", null) | `QA S01-2 AC6` tests and the S01-3 wrong-type test |
| Zero and negative counts | `QA S01-2 AC11: zero and negative counts are rejected everywhere` |
| Catalog validation errors (missing, wrong type and duplicate fields, errors deep in the file) | `QA S01-3 AC7` tests and `QA S01-3: top-level metadata errors are FormatExceptions` |
| Very long and non-ASCII names | `QA S01-3: a very long or non-ASCII name is kept as written` (1,000+ characters) |
| Plan versions and carry-over by `practiceKey` | `QA S01-4 AC4` and `AC5` tests (Jan 1, Jul 1 and leap-day changes, gaps, overlaps, drafts), `QA S01-4 AC8 (PLN-8): entries logged under v1 group under the v2 practice with the same key` and `QA S01-6 (PLN-8, PLN-9): with v1 and v2, …` |
| Year boundaries and late entries | `QA S01-4 AC3`, `AC6`, `AC7` (including Q3: late entries count toward their own year) and `AC13`, `QA S01-5 AC5` and `AC6`, `QA S01-6 AC7: entries on Jan 1 and Dec 31 belong to their own year in getForYear` |
| Empty plans, 0 activities, exactly 3 vs 4 activities | `QA S01-5 AC2`, the three `QA S01-5 AC8`–`AC10` tests (all 128 sets of activities), `QA S01-5 AC5: an empty plan in the current year needs 3 more`, `QA S01-5 AC6: an empty plan from Oct 1 warns with 0 on track`, and the "no activities" case in `QA S01-6 AC11: every refused activation changes no row` |
| Unplanned entries never counting | `QA S01-4 AC8 (Q1): …`, `QA S01-5 AC4: …` and the dropped census practice in `QA S01-6 (PLN-8, PLN-9): …` |
| Quantity rounding, zero and negative amounts | `QA S01-4 AC11` and the three `QA S01-4 AC12` tests; negative amounts and tiny targets by a throwaway probe (observations 8 and 9) |
| Soft-deleted rows excluded | the seven `S01-6 AC4` tests (one per table) and the QA soft-delete tests listed under S01-6 AC4 |
| Transactions rolling back | the three QA tests under "Extra probes for S01-6" |
| Foreign keys enforced | `QA S01-6 AC1: foreign keys are on and every parent column is a foreign key` and the two foreign key tests under "Extra probes for S01-6" |
| UTC and date-only storage | the six `QA S01-6 AC7` tests |
| Very long and non-ASCII property names and lists | `QA S01-6 AC14` tests (10,000 characters, accents, emoji, CJK); accented sort order in observation 11 |

## Review of the diff

- No network use in `app/lib/`: no `http`, `HttpClient`, `dart:io`, sockets,
  `Uri.parse` or Google APIs. The `INTERNET` permission is only in the debug
  and profile manifests, which is the template default for Flutter tooling.
- No secrets (AC10), no `TODO`, `FIXME` or `print` in `app/lib/`, and no dead
  code. Unused public members (`coversWholeYear`, `yearRound`, `Frequency.of`,
  `monthShortNames`) are APIs documented in the handoff for later stories.
- After running build_runner the tree is clean (DoD: generated code up to
  date; there is no generated code yet).

Round 2 (`4d33563`, S01-4 to S01-6): 43 files under `app/`, namely 27 in
`app/lib/` (including `database.g.dart`), 15 test files and `app/build.yaml`.
`pubspec.yaml` and `pubspec.lock` are unchanged, so no package was added.

- No network use in the offline core: the same search of `app/lib/` finds
  nothing. `drift_flutter` opens a local SQLite file, and only
  `providers.dart` imports it.
- No secrets, no `TODO`, `FIXME` or `print`, and no hard deletes: there is no
  `db.delete` or `DELETE FROM` in `app/lib/`. Every repository soft-deletes
  with `deleted_at`.
- `core/domain` imports neither Flutter nor Drift. `formatting.dart` uses
  `intl`, which is pure Dart.
- Generated code: `database.g.dart` is committed (Q9), and build_runner
  leaves it unchanged. `generate_manager: false` keeps it smaller.
- Dead code: `DocumentKind.fromName` and `PlanVersionStatus.fromName` are not
  used in `app/lib/`, since Drift's `textEnum` maps names itself. They are
  small and harmless. `PlanVersionInfo.yearsLabel`,
  `EntryClassification.unplannedEntries` and `PracticeProgress.canMarkDone`
  are for S01-9 to S01-11, as the handoff says.
- One bug: D01-2. The developer's own fix to the frequency CHECK (`NULL
  BETWEEN 2 AND 99` let a `times` row with no count through) is covered by
  `frequency_count is 2-99 for times and null otherwise`.
