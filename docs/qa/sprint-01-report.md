# Sprint 01 QA report

Verified by QA on 2026-11-29, against commit `2256443` ("S01-1 to S01-3:
scaffold, CI, domain windows and starter catalog") on `sprint-01`, in a
separate git worktree. Flutter 3.50.1 (`/opt/flutter`), no Android SDK.

| Story | Criteria | PASS | FAIL | Needs GitHub | Status |
| --- | --- | --- | --- | --- | --- |
| S01-1 Project scaffold, theme, router shell and CI | 11 | 11 | 0 | 0 | Done |
| S01-2 Activities, units, timing windows and frequency | 13 | 13 | 0 | 0 | Done |
| S01-3 Starter practice catalog and loader | 9 | 9 | 0 | 0 | Done (D01-1 open, minor, non-blocking) |

S01-4 to S01-11 are `Todo` and were not verified.

## Results of analyze and test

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
| Empty plans, 3 vs 4 activities, plan version carry-over, late and unplanned entries, amounts | Not applicable to S01-1 to S01-3; these belong to S01-4 and S01-5 |

## Review of the diff

- No network use in `app/lib/`: no `http`, `HttpClient`, `dart:io`, sockets,
  `Uri.parse` or Google APIs. The `INTERNET` permission is only in the debug
  and profile manifests, which is the template default for Flutter tooling.
- No secrets (AC10), no `TODO`, `FIXME` or `print` in `app/lib/`, and no dead
  code. Unused public members (`coversWholeYear`, `yearRound`, `Frequency.of`,
  `monthShortNames`) are APIs documented in the handoff for later stories.
- After running build_runner the tree is clean (DoD: generated code up to
  date; there is no generated code yet).
