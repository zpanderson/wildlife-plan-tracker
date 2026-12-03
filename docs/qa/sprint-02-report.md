# Sprint 02 QA report

Round 1, on 2026-11-29, in its own git worktree, with Flutter 3.50.1
(`/opt/flutter`) and no Android SDK:

- Round 1, S02-1 and S02-4, and the CI release-notes change: commit
  `5d32b0f` ("S02-1 and S02-4: county directory and Learn more links;
  S02-2, S02-3 code") on `sprint-02`. It contains the developer's WIP
  checkpoints `4c3094c`, `e4fa549`, `14162db` and `8a1e428`, and the main
  session's `fed8c53` ("Publish release notes from docs/releases with each
  GitHub Release").
- S02-2 and S02-3 stay `In progress`: tpwd.texas.gov serves its
  maintenance page (HTTP 503). QA checked it again at 20:20 UTC and it still
  returned 503. They were not verified; QA's notes on their parser code are
  under "S02-2 and S02-3: code review only".

| Story | Criteria | PASS | FAIL | Needs device / GitHub | Status |
| --- | --- | --- | --- | --- | --- |
| S02-1 County directory from the Comptroller's appraisal district directory | 8 | 8 | 0 | 0 | Done (D02-1 open, minor, non-blocking) |
| S02-4 "Learn more" links in the catalog picker and practice editor | 8 | 7 | 0 | 1 Needs device (AC8) | Done |
| CI change `fed8c53` (not a story) | 4 checks | 3 | 0 | 1 Needs GitHub (first tag run with notes) | Reviewed |

S02-1 AC4 is tagged `[manual, Needs network]`. This session could reach
comptroller.texas.gov, so QA ran it, and it is PASS rather than pending.

Round 2 ran on 2026-11-29 in a new worktree, after `git reset --hard 2e28678`
("Merge QA for S02-1 and S02-4"), with the same Flutter. `2e28678` merges
round 1's QA (`7450ceb`) into the developer's `271aaa0` ("S02-5 and S02-6:
schema v2 and location pickers; D02-1 fix"), which follows the WIP
checkpoint `27fec32`. In the merge, QA's D02-1 test was un-skipped.

| Story (round 2) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-1 re-check (AC4 and AC9 changed, D02-1 fixed) | 9 | 9 | 0 | 0 | Done; D02-1 closed |
| S02-4 follow-ups (no criteria changed) | 3 checks | 3 | 0 | 0 | Done (unchanged) |
| S02-5 Schema v2: migration, entry change history, plan documents and new columns | 12 | 11 | 1 (AC2: D02-2) | 0 | Failed QA (D02-2 major, D02-3 minor) |
| S02-6 County, appraisal district and ecoregion pickers | 12 | 11 | 0 | 1 (AC12) | Done (D02-4 and D02-5 open, minor, non-blocking) |

S02-2 and S02-3 are still `In progress` (tpwd.texas.gov) and were not
verified in round 2.

Round 3 ran on 2026-11-29 and 2026-11-30 in a new worktree, after `git reset
--hard 0f0df2a` ("Fix D02-2 to D02-5: atomic schema upgrade, ecoregion field
fixes"), with the same Flutter. `0f0df2a` follows `237df03` and `df2e419`
(backlog and requirements only) and the merge `f07d569` of round 2's QA into
`b41022c` ("S02-7 and S02-9: validation as you type; 'I prepared this plan
myself'").

| Story (round 3) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-5 re-check (D02-2 and D02-3 fixed) | 12 | 12 | 0 | 0 | Done; D02-2 and D02-3 closed |
| S02-6 defect re-check (D02-4, D02-5) | 2 defects | 2 closed | 0 | 0 | Done (unchanged); D02-8 opened (minor, non-blocking); AC6–AC8 and AC12 are re-checked in a later round |
| S02-7 Validation for every input field, checked as the user types | 11 | 9 | 2 (AC5: D02-6; AC11: D02-7) | 0 | Failed QA (D02-6, D02-7, both minor) |
| S02-9 "I prepared this plan myself" | 6 | 6 | 0 | 0 | Done (the Plan screen and edit-wizard parts are checked with S02-13) |

Not verified in round 3, as agreed: S02-6 AC6–AC8 and AC12 (rewritten for
the owner's decision; the developer is changing that code), S02-7's minimum
acreage row (S02-8, not built), and the parts of S02-7 and S02-9 that need
the edit wizard (S02-13), "Edit entry" (S02-14) or "Plan years" (S02-15).

Round 4 ran on 2026-11-30 in a new worktree, after `git reset --hard
ad888db` ("Merge QA round 3 for Sprint 2; record Q85 and the S02-19 split"),
with the same Flutter. `ad888db` merges round 3's QA (`3f4f226`) into
`3a94190` ("S02-10 and S02-11: documents and page photos in one list; D02-6,
D02-8"), which follows `28f9b9f` and `1647394` (backlog and requirements
only), `33374c1` ("S02-2, S02-6 changes and S02-8") and the WIP checkpoint
`f3f07ab`. In the merge, QA's D02-6 test was un-skipped.

| Story (round 4) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-2 Ecoregions and their minimum acreage ranges | 9 | 9 | 0 | 0 | Done |
| S02-6 re-check (AC6–AC8 and AC12 rewritten, D02-8 fixed) | 4 | 3 | 0 | 1 (AC12) | Done; D02-8 closed |
| S02-7 re-check (D02-6 fixed, D02-7 answered) | 2 (AC5, AC11) | 2 | 0 | 0 | Done; D02-6 and D02-7 closed |
| S02-8 Wildlife acres, the minimum range note (AC5–AC8 only) | 4 of 8 | 4 | 0 | 0 | In progress: AC1–AC4 wait for the NFR-15 rework |
| S02-10 Plan documents: more types, several files in one list | 10 | 9 | 0 | 1 (AC10) | Done |
| S02-11 Photos or scans of a plan's pages, in one list | 13 | 12 | 0 | 1 (AC13) | Done |

Not verified in round 4, as agreed: S02-8 AC1–AC4 (rewritten under NFR-15
and reworked with S02-19), and the S02-7 table's rows that S02-19 and S02-8
turn into advice, which aren't built yet. tpwd.texas.gov answers again
(HTTP 200 at 01:26 UTC on 2026-11-30), so the ecoregion names can now be
re-checked against TPWD (observation 34).

Round 5 ran on 2026-11-30 in a new worktree, after `git reset --hard
df3983a` ("Merge QA round 4 for Sprint 2"), with the same Flutter.
`df3983a` merges round 4's QA (`427d1e7`) into `5723ace` ("S02-19 batch 1:
references and advice with sources (AC1-AC9)"), which follows `f573c13`
("NFR-15 refined: rules advise, validations block"), `7b1fd26` (the sprint
file under the refined NFR-15) and the WIP checkpoints `e8d626d` and
`a656fb7`.

| Story (round 5) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-19 Rules advise with a source, never block (batch 1) | 9 (AC1–AC9) | 9 | 0 | 0 | In progress (batch 1 Done); AC10–AC12 and AC17–AC20 are batch 2, AC13–AC16 removed |
| S02-8 Wildlife acres: AC1–AC4 as built (blocking) | 4 (AC1–AC4) | 4 | 0 | 0 | Done (AC5–AC8 passed in round 4) |

Not verified in round 5, as agreed: S02-19 AC10–AC12 and AC17–AC20 (batch
2). The parts of S02-19 AC7 and S02-8 AC3 that need S02-13 (the Plan screen
and the edit wizard, which reuse `CoverageBanner` and `PropertyStep`) are
checked with S02-13. No new defect.

## Results of analyze and test

### Round 1 (S02-1, S02-4, CI)

Run from `app/` after `git reset --hard 5d32b0f`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Before QA (at `5d32b0f`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen (CI's check) | empty: `database.g.dart` is unchanged and no file is untracked | only QA's 4 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 747 passed, 0 skipped | 788 passed, 1 skipped, 0 failed |

The skipped test is the failing test for D02-1. Run it with
`flutter test --run-skipped --plain-name D02-1 test/core/catalog/county_directory_qa_test.dart`.
Today it fails with `Expected: empty`,
`Actual: ['Terrell (48443): P.O. Box 747 Sanderson, TX 79848-0747']`.

QA added 42 tests (41 run, 1 skipped) in four new files. No production code
or data file was changed. I also ran throwaway probes, all outside the
repository except one test file that was deleted: `Uri.parse` on unusual
reference URLs, `HttpClient` with non-HTTP schemes and with this
environment's proxy variables, the build script with a one-line regex
fix (D02-1), and one temporary widget test showing where the practice
editor overflows in the test font (observation 14). Results are under
Defects and Observations.

- `app/test/core/catalog/county_directory_qa_test.dart`: 22 unit tests and 1 skipped test for D02-1 (S02-1 AC1–AC7)
- `app/test/core/catalog/county_directory_provider_qa_test.dart`: 3 widget tests (S02-1 AC8)
- `app/test/core/data/network_check_qa_test.dart`: 7 unit tests (S02-4 AC5, AC6)
- `app/test/features/links/learn_more_qa_test.dart`: 9 widget tests (S02-4 AC1–AC5, AC7, in both themes where it matters)

The widget tests follow the developer's warning: `counties.json` is 107 KB,
and `rootBundle` decodes assets over 50 KB on another isolate, so every
`countyDirectoryProvider` load in a `testWidgets` starts inside
`tester.runAsync`. Under a `ProviderScope`, QA pumps the scope with an empty
child first, starts the load in real async, then pumps the probe widget into
the same scope (the container is checked to be the same), so nothing
watches the provider from inside the fake-async zone. The S02-4 widget tests
use fixture links through `TestApp`'s `catalog` override; every link opens
through the real `BrowserLinkOpener` on `TestApp`'s fake network check and
fake launcher, so no test reaches the network.

### Round 2 (S02-1 re-check, S02-4 follow-ups, S02-5, S02-6)

Run from `app/` after `git reset --hard 2e28678`, `flutter pub get`,
`dart run build_runner build --delete-conflicting-outputs` and
`dart run drift_dev make-migrations`:

| Check | Before QA (at `2e28678`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen and `make-migrations` | empty: the generated code, schema dumps, steps and migration tests are unchanged | only QA's 7 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 856 passed, 0 skipped | 931 passed, 5 skipped, 0 failed |

The five skipped tests are the failing tests for D02-2 to D02-5, each named
with its ID. Run them with:

```
flutter test --run-skipped --plain-name D02-2 test/drift/app_database/migration_qa_test.dart
flutter test --run-skipped --plain-name D02-3 test/drift/app_database/migration_qa_test.dart
flutter test --run-skipped --plain-name D02-4 test/features/properties/location_pickers_qa_test.dart
flutter test --run-skipped --plain-name D02-5 test/features/properties/location_pickers_qa_test.dart
```

QA added 80 tests (75 run, 5 skipped) in seven new files. No production code,
data file or existing test was changed.

- `app/test/core/catalog/county_directory_recheck_qa_test.dart`: 3 unit tests (S02-1 AC4, AC9)
- `app/test/drift/app_database/migration_qa_test.dart`: 6 tests, 4 run and 2 skipped for D02-2 and D02-3 (S02-5 AC2)
- `app/test/core/data/schema_v2_qa_test.dart`: 6 unit tests (S02-5 AC1, AC3, AC4)
- `app/test/core/data/entry_history_qa_test.dart`: 13 unit tests (S02-5 AC5–AC8, AC10)
- `app/test/core/data/reminder_repository_qa_test.dart`: 7 unit tests (S02-5 AC9)
- `app/test/core/data/plan_document_repository_qa_test.dart`: 13 unit tests (S02-5 AC11, AC12)
- `app/test/features/properties/location_pickers_qa_test.dart`: 32 widget tests, 29 run and 3 skipped for D02-4 (light and dark) and D02-5 (S02-6 AC1–AC11)

Throwaway probes, all deleted (none is in the commit):

- 14 of the Comptroller's county pages and the directory page (with `curl`),
  then all 254 pages (with `fetch_counties.dart`), each set in its own scratch
  folder outside the repository. They were read by QA's own Python script,
  which runs with `-I` from a separate folder.
- A copy of `migration_qa_test.dart` that used a subclass of `AppDatabase`
  whose `onUpgrade` wraps the same step and the foreign key check in one
  `transaction`. All six tests passed with it, which supports the fix
  suggested for D02-2 and D02-3.

### Round 3 (S02-5 re-check, D02-4 and D02-5, S02-7, S02-9)

Run from `app/` after `git reset --hard 0f0df2a`, `flutter pub get`,
`dart run build_runner build --delete-conflicting-outputs` and
`dart run drift_dev make-migrations`:

| Check | Before QA (at `0f0df2a`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen and `make-migrations` | empty: the generated code, schema dumps, steps and migration tests are unchanged | only QA's 5 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 984 passed, 0 skipped | 1045 passed, 1 skipped, 0 failed |

The skipped test is the failing test for D02-6. Run it with
`flutter test --run-skipped --plain-name D02-6 test/features/forms/validation_qa_test.dart`.
Today it fails with `Expected: null`, `Actual: 'Enter the plan\'s end year'`.

The four tests that round 2 skipped for D02-2 to D02-5 now run and pass, and
the developer changed nothing else in QA's files (`git diff f07d569 0f0df2a
-- app/test/drift/app_database/migration_qa_test.dart
app/test/features/properties/location_pickers_qa_test.dart` removes only
the four `skip`s).

QA added 62 tests (61 run, 1 skipped) in five new files. No production code,
data file or existing test was changed.

- `app/test/drift/app_database/migration_recheck_qa_test.dart`: 16 tests (S02-5 AC2, D02-2, D02-3, NFR-4)
- `app/test/features/properties/ecoregion_defects_recheck_qa_test.dart`: 9 widget tests (D02-4, D02-5)
- `app/test/features/forms/validation_qa_test.dart`: 23 widget tests, 22 run and 1 skipped for D02-6 (S02-7 AC1, AC2, AC5–AC10)
- `app/test/core/domain/validation_table_qa_test.dart`: 5 unit tests (S02-7 AC1–AC3)
- `app/test/features/import/prepared_by_qa_test.dart`: 9 tests, 8 widget and 1 unit (S02-9 AC1–AC6)

Throwaway probes, all in QA's scratch folder outside the repository (none is
in the commit):

- A copy of `app/` with `database.dart` as it was before the fix
  (`f07d569`): 14 of the 16 new migration tests fail on it, including every
  interruption, crash, repeated-start and broken-reference test. The two that
  pass test a clean upgrade (soft-deleted rows, and foreign keys on after the
  background-isolate and eager-connection starts).
- The same copy with today's `database.dart` minus its `PRAGMA foreign_keys
  = OFF` line: the test with a connection that turns foreign keys on as it
  opens fails with "FOREIGN KEY constraint failed", which confirms the
  handoff's reason for that line.
- A widget probe of a saved ecoregion whose key is in the data but whose name
  isn't (the data renamed it): D02-8.
- A widget probe of the practice editor's labels at 320 dp with text at 2x:
  observation 28.
- `curl https://pub.dev/api/packages/characters/publisher` gave
  `{"publisherId":"dart.dev"}`; the package's latest version is 1.4.1, the
  one pinned.

### Round 4 (S02-2, S02-6 and S02-7 re-checks, S02-8 AC5–AC8, S02-10, S02-11)

Run from `app/` after `git reset --hard ad888db`, `flutter pub get`,
`dart run build_runner build --delete-conflicting-outputs` and
`dart run drift_dev make-migrations`:

| Check | Before QA (at `ad888db`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen and `make-migrations` | empty: the generated code, schema dumps, steps and migration tests are unchanged | only QA's 7 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 1146 passed, 0 skipped | 1199 passed, 0 skipped, 0 failed |

Nothing is skipped: round 3's D02-6 test now runs and passes.

QA added 53 tests in seven new files, all passing. No production code, data
file or existing test was changed.

- `app/test/core/catalog/ecoregion_data_qa_test.dart`: 10 unit tests (S02-2 AC1–AC8, against QA's reading of Exhibit 3 and A&M Table 1)
- `app/test/features/properties/ecoregion_list_recheck_qa_test.dart`: 8 tests, 7 widget and 1 unit (S02-6 AC6–AC9, D02-8, with the real file)
- `app/test/features/forms/validation_recheck_qa_test.dart`: 2 widget tests (S02-7 AC5 and AC6, D02-6)
- `app/test/core/domain/minimum_acreage_note_qa_test.dart`: 5 unit tests (S02-8 AC5, with the real file)
- `app/test/features/properties/minimum_acreage_note_qa_test.dart`: 7 widget tests (S02-8 AC6–AC8, with the real file)
- `app/test/core/data/plan_files_qa_test.dart`: 12 unit tests (S02-10 AC4–AC6 and AC8, S02-11 AC3, AC6 and AC10, untrusted names)
- `app/test/features/import/plan_files_qa_test.dart`: 9 tests, 8 widget and 1 unit (S02-10 AC5–AC9, S02-11 AC3, AC4, AC6, AC8 and AC9, names on screen, the busy state)

Widget tests read the database with plain queries (`TestApp`'s note). The
real `ecoregions.json` is read from disk and given to `TestApp` as a
fixture, so no large asset is loaded through `rootBundle` in the fake-async
zone; the developer's AC9 test covers the `rootBundle` path inside
`tester.runAsync`.

Throwaway probes, all in QA's scratch folder outside the repository or
deleted (none is in the commit):

- The 96-354 PDF, the A&M PDF and three TPWD pages, each downloaded into
  its own new folder; page 9 of 96-354 rendered with `pdftoppm` and read as
  an image; text read with `pdftotext` and QA's own Python script (`-I`).
- `build_ecoregions.dart` run 26 times on mirror copies of the tool and its
  inputs (the table under S02-2).
- A temporary test printing `planFileName` for 26 unusual names
  (observation 37), deleted.
- A temporary widget test of step 1's empty state at 320 to 411 dp and text
  at 1.0x to 2.0x, first in the test font and then with Roboto loaded from
  the Flutter SDK's material fonts (observation 38), deleted.

### Round 5 (S02-19 batch 1, S02-8 AC1–AC4)

Run from `app/` after `git reset --hard df3983a`, `flutter pub get`,
`dart run build_runner build --delete-conflicting-outputs` and
`dart run drift_dev make-migrations`:

| Check | Before QA (at `df3983a`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after codegen and `make-migrations` | empty: the generated code, schema dumps, steps and migration tests are unchanged | only QA's 5 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 1240 passed, 0 skipped | 1288 passed, 0 skipped, 0 failed |

QA added 48 tests in five new files, all passing. No production code, data
file or existing test was changed.

- `app/test/core/catalog/references_qa_test.dart`: 9 unit tests (S02-19 AC1, AC6, against QA's reading of the sources)
- `app/test/core/domain/acreage_limit_qa_test.dart`: 5 unit tests (S02-8 AC1)
- `app/test/features/properties/acreage_limit_qa_test.dart`: 6 widget tests (S02-8 AC2–AC4, and AC8's note beside the error)
- `app/test/features/plan/advice_sources_qa_test.dart`: 26 widget tests (S02-19 AC2–AC5, AC7–AC9 on Home, step 3, Review, the property form and step, the practice editor and "Log work", with the real link opener; the guidelines in both themes)
- `app/test/features/plan/advice_view_qa_test.dart`: 2 widget tests (S02-19 AC3 and AC4: the order of label, text and link; three links on a 320 dp Home)

Widget tests read the real `references.json` and, where named, the real
`ecoregions.json` and `practices.json` from disk as fixtures; links open
through `TestApp`'s real `BrowserLinkOpener` on its fake network check and
launcher, so no test reaches the network.

Throwaway probes, all in QA's scratch folder outside the repository (none
is in the commit):

- 96-354 and the county directory page, each downloaded into its own new
  folder with `curl`; the PDF read with `pdfinfo`, `pdftotext` and
  `pdftoppm` (page 4 rendered and read as an image), the page with `grep`.
- A `HEAD` request for `…/96-354.pdf#page=4` (HTTP 200).
- `python3 -I` reading `practices.json` and `references.json` from the
  worktree for the windows, names and title lengths.

## S02-1 County directory from the Comptroller's appraisal district directory

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-1 AC1: the bundled file parses to 254 counties, version 1, with its source` (254 counties, version 1, `updated` 2026-11-29, the source name and URL, `retrievedOn` no later than `updated`). QA: `QA S02-1 AC1: updated and retrievedOn are the real build date, and source.url is the directory page` (both dates are 2026-11-29 as written in the file, date-only UTC; `source.url` is exactly `https://comptroller.texas.gov/taxes/property-tax/county-directory/`, the page the scripts download; the file and `source` have no other keys) and `QA S02-1 AC1: retrievedOn equal to updated is accepted, one day later is not; leap days are checked` (2028-02-29 accepted; 2026-02-29, 2026-11-31, 2026-00-10 and "26-11-29" refused). The build date matches the handoff and the day the pages were fetched (`retrieved-on.txt` of QA's own fetch also says 2026-11-29). | PASS |
| 2 | `S02-1 AC2: FIPS codes are the odd numbers 48001 to 48507 in file order, with the notes' names`. QA checked that the test's embedded list really is the notes' list: a script parsed the code block in S02-1's notes, `tool/counties/texas_fips.dart`, the test's `notesCounties` and `counties.json`. All four have 254 entries and are identical, code and name, in order. QA could not cross-check the notes' codes against the Census list (the proxy refused www2.census.gov); the notes are the specification. | PASS |
| 3 | `S02-1 AC3: every county has a district name; missing contact fields are null` (the only null is Motley's website, as the handoff says) and `S02-1 AC3: the parsed values are trimmed, single-spaced text`. QA: `QA S02-1 AC3: every county object has exactly the five fields of the notes`, `… no value holds HTML, entities, odd spaces or control characters`, `… every address is a Texas mailing address ending in a ZIP code`, `… every address keeps the mailing address, not the street address, where they differ`, `… every website has a real host, and every phone a valid area code` (232 http and 21 https, as in the handoff), `… only Potter and Randall, and Floyd and Motley, share an office` and `… each sourceUrl is the directory page's <slug>.php, Dimmit's being dimmitt.php`. Handoff: Motley's page has an empty "Website:" line (QA read it, below), and the Dimmit spelling and the district names are recorded for the analyst. Every county has a district on the Comptroller's site. One county's address has a formatting fault: D02-1 (minor). It doesn't break this criterion: the value is the Comptroller's mailing address, not empty, "N/A" or made up, only joined with a space instead of ", ". | PASS |
| 4 | Manual check with network access, 2026-11-29 about 20:15 UTC. QA downloaded the 5 named counties' pages and 7 more with `curl` into a scratch folder outside the repository, printed each page's district column as plain text with QA's own script (not the developer's), and compared it by eye with the file. All 12 match (table below). QA also wrote a second, independent extractor and ran it over all 254 pages that `fetch_counties.dart` saved: 0 differences in phone, website, mailing address and district name. It uses the same `<br>` split pattern as the build script, so it misses D02-1's case, which QA's AC3 tests found. The 12 checked counties' values are pinned in `QA S02-1 AC4: the counties checked against the Comptroller's pages on 2026-11-29 keep those values`. | PASS |
| 5 | The developer's 12 tests in the `S02-1 AC5` group, covering every listed problem with the code or index in the message. QA: `QA S02-1 AC5: an error in the last county of the bundled file names 48507 and index 253` (phone, website, address, district name, a duplicate name, a bad due date and a duplicate of the first code), `… websites with whitespace anywhere, no host, or another type are refused` (tab, newline, a leading or trailing space, a no-break space, "https://", "http:///path", `javascript:`, a number, a bool, a list), `… phones with padding, a newline, a loose extension or another type are refused`, `… addresses, names and district names that are padded, placeholders or another type are refused`, `… FIPS codes with spaces or outside 48001-48507 are refused, naming the value or index` (48001 and 48507 accepted), `… a suggestedReportDue that is not {month, day} integers naming a real day is refused` ((1, 31), (12, 31), (4, 30), (2, 29) accepted; a missing field is null) and `… a source.url that only looks like the Comptroller's, or a source name that is padded, is refused` (no trailing slash, `@evil.example`, upper-case scheme, `www.`). | PASS |
| 6 | The developer's 5 `S02-1 AC6` tests. QA: `QA S02-1 AC6: every prefix of every word of every county matches the independent oracle` (every distinct prefix, 1,284 queries, compared with a separate word-splitting implementation; each also upper case with padding, with " County" and with a trailing space), `… names that share a start, Mc, El, La and two-word counties` ("mc", "el", "la", "de", "san a", "jim   hogg", a tab, "Jim Hogg County", "smith county", "oak", "green", "river", "zz", "llano co") and `… "" and blank text give all 254 sorted ignoring case, each once` (also a tab and a newline; Delta, DeWitt, Dickens and Van Zandt, Victoria in order). | PASS |
| 7 | `S02-1 AC7: matchCounty, byFips and displayName`. QA: `QA S02-1 AC7: every county is found by its name and its display name, in any case and with padding` (all 254, six forms each; `byFips` of each code; every `displayName` is "<name> County") and `… near misses give null` ("De Witt", "Llano Countys", "Llano County County", "county", "Dimmitt", padded and short codes). | PASS |
| 8 | `S02-1 AC8: countyDirectoryProvider loads the bundled file through rootBundle` and `S02-1 AC8: a malformed asset gives AsyncError at once, without retries`. QA: `QA S02-1 AC8: under a ProviderScope the bundled directory loads and a screen sees 254 counties` (a widget shows "254 counties; Llano County; 4 San"; the data equals the file on disk), `… a full-size asset with one bad county far down the file errors at once, naming it, with one request` (a 107 KB asset with Zavala's phone broken: `FormatException` naming "48507", index 253 and "phone" in under 2 seconds, `isLoading` false, the asset requested once after 800 ms real time and a minute of fake time) and `… a truncated asset (not JSON) gives AsyncError with a FormatException`. `county_directory_provider.dart` has `retry: (_, _) => null` (read). | PASS |

### Spot check against the Comptroller's county pages

Each page is `https://comptroller.texas.gov/taxes/property-tax/county-directory/<slug>.php`.
QA fetched them with `curl` on 2026-11-29 (HTTP 200 for each) and read the
"Appraisal District" column. The page's phone is `ddd-ddd-dddd`; the file's
is the notes' `(ddd) ddd-dddd`. The district name is the page's
description, "<County> Appraisal District information." (observation 1).

| County (slug) | Page: phone, website link, mailing address | File | Match |
| --- | --- | --- | --- |
| Llano (`llano`) | 325-247-3065; `http://www.llanocad.net`; 103 E. Sandstone St. / Llano, TX 78643-2039 | Llano Appraisal District; same website; (325) 247-3065; "103 E. Sandstone St., Llano, TX 78643-2039" | Yes |
| Harris (`harris`) | 713-957-7800; `http://www.hcad.org/`; P.O. Box 924208 / Houston, TX 77292-4208 (street: 13013 Northwest Frwy.) | Harris Appraisal District; same; (713) 957-7800; the P.O. Box | Yes |
| Loving (`loving`) | 432-377-2201; `http://www.lovingcad.org`; P.O. Box 352 / Mentone, TX 79754-0352 | Loving Appraisal District; same; (432) 377-2201; the P.O. Box | Yes |
| El Paso (`elpaso`) | 915-780-2131; `http://www.epcad.org/`; 5801 Trowbridge Dr. / El Paso, TX 79925-3345. Description: "Appraisal District information." | El Paso Appraisal District (built from the heading); same; (915) 780-2131; same address | Yes |
| DeWitt (`dewitt`) | 361-275-5753; `http://www.dewittcad.org/`; 103 E. Bailey St. / Cuero, TX 77954-2400 | DeWitt Appraisal District; same; (361) 275-5753; same | Yes |
| Dimmit (`dimmitt`) | Heading, title and description "Dimmit"; 830-876-3420; `http://www.dimmit-cad.org/`; 203 W Houston St. / Carrizo Springs, TX 78834 | Dimmit Appraisal District; same; (830) 876-3420; same; `sourceUrl` …/dimmitt.php | Yes |
| Motley (`motley`) | 806-983-5256; "Website:" empty; P.O. Box 249 / Floydada, TX 79235-0249 (Floyd's office) | Motley Appraisal District; `null`; (806) 983-5256; same | Yes |
| Somervell (`somervell`) | No "Appraisal District" heading; first column: 254-897-4094; `http://www.somervellcad.net`; 112 Allen Dr. / Glen Rose, TX 76043-4526 | Somervell Appraisal District; same; (254) 897-4094; same | Yes |
| Sabine (`sabine`) | 409-787-2777; link text "Sabine County Appraisal District", `href` `https://www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD`; P.O. Box 137 / Hemphill, TX 75948-0137 | Sabine Appraisal District; the `href`; (409) 787-2777; the P.O. Box | Yes |
| Travis (`travis`) | 512-834-9317; `http://www.traviscad.org/`; P.O. Box 149012 / Austin, TX 78714-9012 | Travis Appraisal District; same; (512) 834-9317; the P.O. Box | Yes |
| Montague (`montague`) | 940-894-6011; `href` `https://iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006`; P.O. Box 121 / Montague, TX 76251-0121 | Montague Appraisal District; the `href` (entity decoded); (940) 894-6011; the P.O. Box | Yes |
| Potter (`potter`) | 806-358-1601; `http://www.prad.org/`; P.O. Box 7190 / Amarillo, TX 79114-7190 (Randall's file entry is the same office) | Potter Appraisal District; same; (806) 358-1601; the P.O. Box | Yes |

Also checked on the directory page: it links exactly 254 county pages,
numbered 001 to 254. Each slug is a county's `sourceUrl`, and each link's
name equals the file's name apart from "064 Dimmitt".

### Rebuild scripts (`tool/counties`)

- Read `fetch_counties.dart`, `build_counties.dart` and `texas_fips.dart`.
  Both scripts import only `dart:` libraries (plus the app's parser by
  relative path, and `texas_fips.dart`). They don't run anything from the
  pages:
  - `fetch_counties.dart` saves only pages whose slug matches `[a-z]+`, so a
    page can't choose a file name outside the folder. It downloads only
    under the directory's own address, doesn't follow redirects and treats
    non-200 as an error.
  - `build_counties.dart` reads the pages as text and extracts with regular
    expressions. It stops without writing when the page count isn't 254, a
    page has no heading or district column, a name doesn't match the FIPS
    list, a phone isn't 10 digits or a website has a space. Its output must
    pass `parseCountyDirectory`.
  - `pure_dart_parsers_test.dart` keeps the parser `dart:`-only, so
    `dart run` works outside Flutter.
- Ran from the worktree root, with the folder in QA's scratch area outside
  the repository:
  - `dart run tool/counties/fetch_counties.dart <folder>`: "Directory page
    lists 254 counties." and "Saved 254 county pages … (2026-11-29)".
  - `dart run tool/counties/build_counties.dart <folder> --updated=2026-11-29 --out=<scratch>/counties.json`:
    exit 0. Its summary matches the handoff: 253 websites (232 http, 21
    https, 0 needed `https://` added), Motley's missing website, the
    Potter–Randall and Floyd–Motley shared values, the "Last Updated" years
    and the 5 notes (Dimmitt, El Paso, Palo Pinto, Sabine, Somervell).
  - `cmp` of the output with `app/assets/catalog/counties.json`: identical
    (SHA-256 `a5c91e8a…f816` for both), from pages QA fetched itself.
- With the one-line fix proposed for D02-1 (`<br\s*/?\s*>`), the same pages
  give a file that differs in exactly one line, Terrell's address.

### Open points for the owner and analyst (observations, not defects)

The developer's points, which QA confirmed on the pages. None fails a
criterion.

1. **District names.** The county pages show no district name of their
   own. The only one is the page's `<meta name="description">`, "<County>
   Appraisal District information.", so every `name` is "<County>
   Appraisal District". Many districts call themselves something else
   (Harris's website is hcad.org, "Harris Central Appraisal District").
   For El Paso the description is just "Appraisal District
   information.", and the name was built from the heading the same way.
   Does the owner accept this naming, or is there a Comptroller source with
   the districts' own names?
2. **Dimmit.** The directory's list links "064 Dimmitt" (`dimmitt.php`),
   but that page's heading, title and description say "Dimmit", as the
   notes do. The file says "Dimmit" with `sourceUrl` …/dimmitt.php.
3. **Shared offices.** Potter and Randall list the same website, phone and
   Amarillo address (one district, prad.org). Floyd and Motley list the same
   phone and Floydada address. Motley's page has no website, though Floyd's
   has `http://www.floydcad.org`. Each county keeps its own "<County>
   Appraisal District" name for the same office. S02-6 and S03-1 may want to
   say that one district serves both counties.
4. **Search-portal websites.** Montague, Palo Pinto and Sabine link to
   third-party property-search pages, kept as the directory gives them:
   - Montague: `iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006`,
     with a 2021 timestamp in the query;
   - Palo Pinto: an Azure Front Door host, `azurefrontdoor-gwbqhvc2fyhaghgf.z01.azurefd.net`;
   - Sabine: `www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD`.

   These look more likely to change than a district's own domain. CAD-4's
   refresh would pick up a change.
5. **Somervell** has no "Appraisal District" heading. QA read its page: the
   first column has the district's chief appraiser, phone, website and
   addresses, as on the other pages.

## S02-4 "Learn more" links in the catalog picker and practice editor

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-4 AC1: practices with links have an info button "Learn more about <name>", beside "Added"` and `S02-4 AC1, AC2: one link opens at once, and the editor doesn't open`. QA: `QA S02-4 AC1: the info button of an "Added" practice opens neither the editor nor a second copy` (the link opens, the picker stays, and the draft still has its one practice) and the two `QA S02-4 AC1 AC7: a long practice name and 100-character link titles fit …` tests (at 320 dp the button is at least 48 x 48, inside its row and on screen, right of "Added", and the long name ends before "Added"). Also `QA S02-4 (today's data): the bundled catalog has no links, so there is no info button and no "Learn more" section`, which matches the handoff for today's `practices.json`. | PASS |
| 2 | `S02-4 AC2: two links show a sheet "Learn more about <name>"; tapping one opens it` (title, each link's title with "tpwd.texas.gov", file order, the tapped link opened, the sheet closed). QA: `QA S02-4 AC2: three links are listed in file order; Back and a tap outside close the sheet and open nothing` (no check, no launch, no snackbar) and `QA S02-4 AC5: online, a link from the sheet launches once in an external app, after the sheet closes`. Read `learn_more.dart`: the subtitle is the URL's host, which `parseCatalog` limits to `tpwd.texas.gov` (every URL must start with `https://tpwd.texas.gov/`). | PASS |
| 3 | `S02-4 AC3: a new practice from the catalog lists its links under "Learn more"`, `… a saved catalog practice shows "Learn more" above "Delete practice"`, `… a custom practice, or a key the catalog doesn't have, shows no section` and `… while the catalog is loading or has failed, the section is hidden`. QA: `QA S02-4 AC3: tapping a link in the editor keeps the unsaved form, stays on the editor and saves nothing` (typed description and location kept, nothing stored until Save, then saved with `catalogKey` "prescribed_burning"). Read `practice_editor_screen.dart`: the section takes the saved practice's `catalogKey`, or the catalog entry's key for a new one, and sits just before the `Delete practice` button. | PASS |
| 4 | `S02-4 AC4: offline, nothing is launched; "Copy link" copies the URL`, `S02-4 AC4: offline from the editor and the sheet shows the same message` and the unit test `S02-4 AC4: offline, nothing is launched`. QA: `QA S02-4 AC4: offline in the editor, "Copy link" copies the full URL with its #page part` (the clipboard gets `…/guide.pdf#page=14`; "Link copied" replaces the offline message) and `QA S02-4 AC4 AC5: the check runs on every tap: offline twice shows one message, and back online the link opens`. The texts in `LinkMessages` are the criterion's, word for word (read). | PASS |
| 5 | `S02-4 AC5: online, the link opens in the browser (externalApplication)`, `S02-4 AC5: a link no app can launch says "No app on this phone can open web links."` (a `false` result and a `PlatformException`) and the three unit tests in `link_opener_test.dart`. QA: `QA S02-4 AC5 AC6: the app opens links with HttpNetworkCheck (5 s) and launchUrl in an external app` (the real providers: `HttpNetworkCheck` with 5 s, `BrowserLinkOpener` with that check and `urlLauncherProvider`; an overridden launcher gets `LaunchMode.externalApplication`) and `QA S02-4 AC5: online, a link from the sheet launches …` (also "No app" from the sheet, shown on the picker with the sheet gone). | PASS |
| 6 | The developer's 7 tests in `network_check_test.dart`: a local `HttpServer` answering 404, 503 or a redirect (one `HEAD /`, not followed), a slow answer within the limit, a closed port, a silent socket with a 300 ms limit and a URL with no host. QA: `QA S02-4 AC6: with the default limit, a host that never answers is offline after about 5 seconds` (between 5.0 and 6.5 s, default constructor), `… with the default limit, an answer after 4 seconds still means online`, `… a host that drops the connection without answering is offline` (well before the limit), `… a TLS failure (https to a plain HTTP server) is offline, not an exception`, `QA S02-4 AC6 (NFR-7): only the origin is sent: no path, query, fragment or user info` (`HEAD /`, the host and port, no `Authorization`, no cookie, no body) and `… each check sends exactly one request, and checks do not share state`. | PASS |
| 7 | `S02-4 AC7: the picker, the links sheet and the editor with links meet the tap-target and contrast guidelines (light)` and `(dark)`. QA: `QA S02-4 AC1 AC7: a long practice name and 100-character link titles fit the picker and the sheet at 320 dp and the editor at 400 dp (light)` and `(dark)`. Both guidelines pass on all three screens, and nothing overflows. Each link row is at least 48 dp high, and the 100-character title wraps. The editor is checked at 400 dp because of a test-font artifact in S01-9's Frequency dropdown (observation 14). | PASS |
| 8 | Needs a phone: airplane mode and a real browser can't be shown in a widget test. AC4 and AC5 cover the same paths with fakes, and AC6 covers the real check against local sockets. It can only be done once S02-3 puts real links in `practices.json`: today the app shows no "Learn more" button (checked by `QA S02-4 (today's data) …`). Steps are in "Owner's device checklist" below. | Needs device |

## Round 2: S02-1 re-check (AC4, AC9 and D02-1)

At `2e28678`. AC1–AC3 and AC5–AC8 are unchanged, and their round 1 tests
(the developer's and QA's) pass again. The changes since round 1 are
`counties.json` (one line, Terrell), `build_counties.dart` (the `<br>`
pattern), the developer's new D02-1 test, and QA's D02-1 test, which is no
longer skipped (`git diff 7450ceb 2e28678`).

| AC | Evidence | Result |
| --- | --- | --- |
| 4 | Manual check with network access, 2026-11-29 at 21:09 UTC. QA fetched 14 county pages with `curl` (HTTP 200 for each) into a scratch folder outside the repository: the five named counties (Llano, Harris, Loving, El Paso, DeWitt), Terrell, and Q80's counties (Dimmit at `dimmitt.php`, Potter, Randall, Floyd, Motley, Montague, Palo Pinto, Sabine). QA's own Python script, written for this round, read each page's district column: the shown phone (normalized), the website link's `href` and the mailing address with every `<br …>` variant split. Its output was compared with the file, and all 14 match on phone, website, address and AC9's name (table below). Q80's facts hold: the directory's list links "064 Dimmitt" and the page's heading and title say "Dimmit"; Potter and Randall have the same prad.org website, phone and Amarillo P.O. Box; Floyd and Motley have the same phone and Floydada P.O. Box; Motley's "Website:" line is empty (`null` in the file); Montague, Palo Pinto and Sabine link to search portals. The same script over a new `fetch_counties.dart` download of all 254 pages found 0 differences in 1,016 checks (254 × phone, website, address, name). `build_counties.dart --updated=2026-11-29` on that download wrote a file that is byte-identical to `counties.json` (SHA-256 `764ca0bf…7e18`). The 14 values are pinned in `QA S02-1 AC4: the 14 counties re-checked against the Comptroller's pages on 2026-11-29 at 21:09 UTC keep those values`. | PASS |
| 9 | `QA S02-1 AC9: every district name is "<County> Appraisal District", built from the name in the notes' FIPS list`: all 254 names, against the notes' list (`notesCounties`, which round 1 checked is the notes' list), including DeWitt, El Paso, Dimmit, La Salle and McCulloch. `QA S02-1 AC9: counties that share an office each keep their own built name for the same office`: Potter and Randall, and Floyd and Motley, have the same phone and address but their own names; no name contains "Central", "CAD", "County" or "official". The developer's round 1 tests, which build the expected name the same way, also pass. | PASS |

| County (slug) | Page, 21:09 UTC: phone, website `href`, mailing address | File | Match |
| --- | --- | --- | --- |
| Llano (`llano`) | 325-247-3065; `http://www.llanocad.net`; 103 E. Sandstone St. / Llano, TX 78643-2039 | Llano Appraisal District; same, (325) 247-3065 | Yes |
| Harris (`harris`) | 713-957-7800; `http://www.hcad.org/`; P.O. Box 924208 / Houston, TX 77292-4208 | Harris Appraisal District; same | Yes |
| Loving (`loving`) | 432-377-2201; `http://www.lovingcad.org`; P.O. Box 352 / Mentone, TX 79754-0352 | Loving Appraisal District; same | Yes |
| El Paso (`elpaso`) | 915-780-2131; `http://www.epcad.org/`; 5801 Trowbridge Dr. / El Paso, TX 79925-3345 (description "Appraisal District information.") | El Paso Appraisal District; same | Yes |
| DeWitt (`dewitt`) | 361-275-5753; `http://www.dewittcad.org/`; 103 E. Bailey St. / Cuero, TX 77954-2400 | DeWitt Appraisal District; same | Yes |
| Terrell (`terrell`) | 432-345-2251; `http://www.terrellcad.org/`; P.O. Box 747 `<br /` newline `>` Sanderson, TX 79848-0747 | Terrell Appraisal District; same; "P.O. Box 747, Sanderson, TX 79848-0747" | Yes (D02-1 fixed) |
| Dimmit (`dimmitt`) | 830-876-3420; `http://www.dimmit-cad.org/`; 203 W Houston St. / Carrizo Springs, TX 78834 | Dimmit Appraisal District; same | Yes |
| Potter (`potter`) | 806-358-1601; `http://www.prad.org/`; P.O. Box 7190 / Amarillo, TX 79114-7190 | Potter Appraisal District; same | Yes |
| Randall (`randall`) | the same as Potter | Randall Appraisal District; same | Yes |
| Floyd (`floyd`) | 806-983-5256; `http://www.floydcad.org`; P.O. Box 249 / Floydada, TX 79235-0249 | Floyd Appraisal District; same | Yes |
| Motley (`motley`) | 806-983-5256; "Website:" empty; the same P.O. Box as Floyd | Motley Appraisal District; website `null`; same | Yes |
| Montague (`montague`) | 940-894-6011; `https://iswdataclient.azurewebsites.net/webindex.aspx?dbkey=montaguecad&time=202105131421006`; P.O. Box 121 / Montague, TX 76251-0121 | Montague Appraisal District; same | Yes |
| Palo Pinto (`palopinto`) | 940-659-1281; `https://azurefrontdoor-gwbqhvc2fyhaghgf.z01.azurefd.net/webindex.aspx?dbkey=PALOPINTOCAD`; P.O. Box 250 / Palo Pinto, TX 76484-0250 | Palo Pinto Appraisal District; same | Yes |
| Sabine (`sabine`) | 409-787-2777; `https://www.southwestdatasolution.com/webindex.aspx?dbkey=SABINECAD`; P.O. Box 137 / Hemphill, TX 75948-0137 | Sabine Appraisal District; same | Yes |

**D02-1 re-check: closed.** Terrell's address is "P.O. Box 747, Sanderson,
TX 79848-0747". `git diff 7450ceb 2e28678 -- app/assets/catalog/counties.json`
changes only that line. `tool/counties/build_counties.dart` splits on
`<br\s*/?\s*>`, the fix that was suggested. `QA S02-1 D02-1: every address has its lines
joined by ", " …` runs (not skipped) and passes, and so does the
developer's `D02-1: Terrell's mailing address keeps the ", " after the
P.O. box`. The rebuild from QA's own download is byte-identical.

## Round 2: S02-4 follow-ups

No S02-4 criterion changed. These are the developer's follow-ups to round 1's
observations 10 and 11. The story stays Done.

| Check | Evidence | Result |
| --- | --- | --- |
| `HttpNetworkCheck` returns false for non-HTTP schemes | Read `network_check.dart`: `isOnline` returns false unless the lower-cased scheme is `http` or `https` and the host isn't empty. It returns before any `HttpClient` exists, so `ftp:` no longer reaches `openUrl` and its `ArgumentError`. `S02-4 AC6: a URL that isn't http or https is offline, without throwing` (`ftp://127.0.0.1/…`, `mailto:`, `tel:`, `file:///…`) passes. Round 1's QA AC6 tests (timeouts, TLS, origin only) still pass. | PASS |
| A test guards against `canLaunchUrl` | `S02-4: no code calls canLaunchUrl, so http links need no extra package query` scans every `.dart` file in `lib/` for "canLaunch", which also covers `canLaunchUrlString` and the old `canLaunch`. It also checks that the manifest names both schemes. It passes, and `grep` finds no `canLaunch` in `lib/`. | PASS |
| The manifest lists `http` | QA parsed `app/android/app/src/main/AndroidManifest.xml` as XML. `<queries>` has three intents: `PROCESS_TEXT` (`text/plain`), `VIEW` `https` and `VIEW` `http`. The file is well formed, and `INTERNET` is still declared. | PASS |

Note for S03-1: since `isOnline` treats every other scheme as offline, a
`tel:` link (the district's phone) or `mailto:` sent through `openLink` would
show "You're offline. Connect to the internet to open this link." S03-1 should
open phone numbers without the network check.

## Round 2: S02-5 Schema v2: migration, entry change history, plan documents and new columns

Codegen and migrations, from `app/`: `dart run build_runner build
--delete-conflicting-outputs` and then `dart run drift_dev make-migrations`
(drift 2.35.4, drift_dev 2.35.3). After each, `git status --porcelain` was
empty, so the generated code, the v1 and v2 dumps in
`app/drift_schemas/app_database/`, `database.steps.dart` and
`test/drift/app_database/generated/` are all up to date and committed.
`build.yaml` lists `databases: {app_database: lib/core/data/database.dart}`.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-5 AC1: schemaVersion is 2, the three new tables have the common columns`, `S02-5 AC1: properties and plan_versions have the new columns; source_document_id is gone`, `S01-6 AC1, S02-5 AC1: the ten tables exist and schemaVersion is 2` (user_version 2) and `QA S01-6 AC1: each table has the common columns plus exactly the columns in the developer notes` (now version 2's lists). QA: `QA S02-5 AC1: the new columns have the types, nullability and defaults of the notes` (for example `report_required` TEXT NOT NULL DEFAULT 'unknown', `prepared_by_owner` NOT NULL DEFAULT 0, `weekdays` DEFAULT '[]', `enabled` DEFAULT 1) and `QA S02-5 AC1: the two indexes cover the notes' columns, and position is not unique` (the indexes are on (`plan_version_id`, `position`) and (`table_name`, `row_id`); there is no unique index, and two links can share a position). | PASS |
| 2 | The developer's three tests in `migration_test.dart` (an empty v1 migrates and validates; AC2's data comes through drift's data classes field by field, under `testWithDataIntegrity`, which runs the schema verifier; the migrated file passes `foreign_key_check` with foreign keys on). QA, on a more varied v1 file built with the committed v1 schema and raw SQL (three properties, one with Sprint 1 text and one deleted with a 300-character name; superseded, active, deleted-draft and fileless versions; a practice key carried over with a Dec–Feb window; entries on 2025-12-31 and 2026-01-01, unplanned, a range, deleted, zero amounts and a 3,000-character note with quotes, tabs and an emoji; a deleted done mark; two settings; a document no version links): `QA S02-5 AC2: every raw value of a varied version 1 file is unchanged after the upgrade, apart from source_document_id` (each value is equal and has the same SQLite type; new columns are null apart from `report_required` 'unknown' and `prepared_by_owner` 0; one link per source document at position 1 with its version's five stamp and deletion values; none for the fileless version), `QA S02-5 AC2: after the upgrade foreign keys are on, checked and enforced, and the schema equals a new version 2 database` (`foreign_keys` 1, `foreign_key_check` empty, `integrity_check` ok, no `tmp_for_copy` left; columns, foreign keys and index columns all equal a new v2 database; six writes to missing parents fail with FOREIGN KEY; the new CHECKs apply to migrated rows), `QA S02-5 AC2: the upgraded file reopens as version 2 without upgrading again, and the version 2 repositories work on its rows` (no second copy of the links; `documentsFor`, `link`, `move`, `unlink` and `releaseIfUnlinked` on migrated links; editing a migrated entry writes its `changes` row) and `QA S02-5 AC2: a version 1 file with a broken reference fails to open with a StateError naming the foreign key check`. **But an upgrade that stops partway can't be finished: D02-2 (major).** The story traces NFR-4 (nothing is lost if the app is killed; local writes are transactional), and the owner's phones will run this upgrade on real v0.1.0 data. The failing tests are `QA S02-5 D02-2: …` and `QA S02-5 D02-3: …`, both skipped with their IDs. | FAIL (D02-2) |
| 3 | The developer's six `S02-5 AC3` tests (maybe; one of month and day; (2, 29), (12, 31), (4, 30), (1, 1) pass; (2, 30), (4, 31), (13, 1), (1, 0), (0, 10), (6, 31), (11, 31), (9, 31) fail; `48299` passes; `48A01`, `4829`, `47001`, `482990`, '' fail; `prepared_by_owner` with a preparer; position 0 and −1; the reminders CHECKs). QA: `QA S02-5 AC3: each month's last day passes and the next day fails` (all 12 months, also day 0, months 0, 13 and −1), `… report_required can't be NULL or another case, and county_fips needs exactly 48 and three digits` (48001 and 48507 pass; padded, 6-digit, dotted and letter codes fail) and `… prepared_by_owner true needs a NULL preparer (an empty string fails too)` (and a value of 2 fails). | PASS |
| 4 | `S02-5 AC4: a property updated with the directory, ecoregion and report fields reads them back` (the raw `report_required` is `required`). QA: `QA S02-5 AC4: notRequired and unknown are stored by name, and every new field round-trips through create, update and PropertyFields.of` (Feb 29 as the due date; saving the same fields back; clearing the due date). | PASS |
| 5 | `S02-5 AC5: an update stamps the row and writes one change per changed field` (exactly two rows: `amount` `12.5` → `15.0`, `notes` SQL NULL → `"Second pass"`; `created_*` equal the clock and user; the row's `created_*` unchanged). The developer's "one transaction" test throws in an outer transaction, which shows that the outer transaction rolls back, not that `update` is atomic on its own. QA: `QA S02-5 AC5: when its changes row can't be written, the entry update is undone too` (a trigger makes the `changes` insert fail, and the entry row is byte-for-byte as before), `… every editable field is recorded with its column name and JSON value` (ten editable columns in one edit, with `start_date` and `plan_version_id` in the AC6 tests; enums by name; SQL NULL rather than the text "null"; the second user), `… zero, negative and whole amounts, and long text with quotes and newlines, are stored as JSON that decodes back` and `QA S02-5 AC5: changeValue gives the documented JSON for each kind of value` (microseconds cut to milliseconds). Read: `stamp()` is taken before the transaction; `ChangeRecorder.record` runs inside it. | PASS |
| 6 | `S02-5 AC6: moving the dates into the next version changes plan_version_id and records it` (the three `changes` rows). QA's `QA S02-5 AC6` group: the last day of v1 (2026-06-30) and the first of v2 (2026-07-01), both ways, with a move inside v1 that records no version change; across the year end into the earlier version, then before any version (`new_value` SQL NULL); a range that would cross the year end is refused by the CHECK and writes nothing. | PASS |
| 7 | `S02-5 AC7: an update equal to the stored fields writes nothing`. QA: `QA S02-5 AC7: an update equal to the stored row, field for field, writes nothing, even after the clock and user change` (every field set, unplanned, Dec 31, amount 0, 30 days and another user later: `updatedAt` and `updatedBy` unchanged, no `changes`). | PASS |
| 8 | `S02-5 AC8: softDelete sets deletedAt and records it once; a deleted entry reads as null` (`"2026-03-14T12:30:15.123Z"`; `watchEntry` emits null; a second delete writes nothing). QA: `QA S02-5 AC8: when its changes row can't be written, the soft delete is undone too`, `… the deleted_at value is the UTC timestamp with milliseconds, also for a local clock and whole seconds` (a local `DateTime` with no milliseconds is stored and recorded as `…Z` with `.000`; a missing id writes nothing; `getEntry` and `watchEntry` of a missing id give null) and `… a deleted entry is gone from the year list and recent practices, and can't be edited`. | PASS |
| 9 | The developer's four `S02-5 AC9` tests (add, update and soft-delete "Fill feeders" Monday and Thursday at 07:00; owner default; only the owner's live reminders, oldest first; the invalid inputs throw `ArgumentError` before anything is written, for `add` and `update`). QA: `QA S02-5 AC9: "Fill feeders" Monday and Thursday at 07:00 is stored as AC9 and the notes say` (raw row: `weekdays` `[1,4]`, `time_of_day` 420, `enabled` 1), `… the edges of each range are accepted` (weekdays 1 and 7, minutes 0 and 1439, days 1 and 31; weekdays stored sorted), `… invalid values just past each range throw an ArgumentError before anything is written` (12 cases), `… update keeps the owner unless one is given, and moves the reminder between owners' lists`, `… a weekly reminder can become monthly and back, and enabled can be turned off`, `… softDelete hides it, a second softDelete changes nothing, and a deleted one can't be updated` (the stream emits again) and `… update refuses another property and writes nothing`. | PASS |
| 10 | Read: in `lib/`, the only uses of `db.changes` are `.into(db.changes).insert(…)` (default mode) and `select(db.changes)`, both in `change_recorder.dart`; no SQL updates or deletes it. The developer's `S02-5 AC10: two updates give two rows per changed field; changes rows are never updated or deleted` (with a scan of `lib/`). QA: `QA S02-5 AC10: earlier changes rows stay byte for byte as later edits and the delete are added` (three edits and a delete: 2, 4, 6, then 7 rows, each snapshot a prefix of the final table) and `QA S02-5 AC10: lib/ only inserts into and selects from changes (read)` (pins the two uses, no `mode:` or `InsertMode`, and no SQL or table-extension write). | PASS |
| 11 | The developer's eight `S02-5 AC11` tests. QA: `QA S02-5 AC11: link appends after the last live file, also after unlinks, and several at once keep their order`, `… unlink of the first, middle and last file, and move to the first, last and same place, keep 1 to n` (a move to its own place writes nothing), `… 100 files (IMP-1's limit per version) keep 1 to 100, and the last moves to the first place`, `… a move that fails partway leaves every position as it was`, `… an unlink that fails while closing the gap leaves the file linked`, `… a link of several files that fails on the second adds none` (each fails on purpose with a trigger, which shows that each call is one transaction; the developer's test throws in an outer transaction), `… link refuses a deleted version and a deleted document`, `… releaseIfUnlinked keeps a document a live draft or a superseded version links, and ignores missing ids` and `… watchDocumentsFor leaves out a file once its document is deleted, and emits for unlink`. | PASS |
| 12 | The S01-8 attach, replace, discard and "View plan document" tests and the S01-9 Review "Plan document" tests pass. QA read the diff: in `plan_import_service_test.dart`, `plan_import_service_qa_test.dart`, `import_wizard_test.dart` and `import_wizard_qa_test.dart` the only change in these tests is `draft.sourceDocumentId` → `planDocumentIdOf(…)`, which reads the same id through `plan_documents`. The "View plan document" and Review tests are unchanged. `planDocumentIdOf` returns the first live file, so it can't see a stale second link. QA added `QA S02-5 AC12: attach, then replace twice: one live link at position 1, the old links deleted, the old copies deleted`, `… replacing a file that a saved version also links keeps that file and its copy`, `… discarding the draft deletes its links, its file and the copy, and a new draft starts with no file` and `… a file that can't be linked rolls back the whole attach and deletes the new copy`. | PASS |

Sprint 1 tests changed for schema v2 (S01-6 AC1 is replaced by AC1 above).
QA read each diff:

- `database_test.dart`'s AC1 test expects 10 tables and version 2.
- `database_qa_test.dart` has version 2's column lists and foreign keys,
  including `plan_documents`, `reminders` and `changes`, which has none.
- Its missing-parent probes now write `based_on_version_id = 'missing'`. That
  is still a foreign key on `plan_versions`, so they still check that a
  broken reference fails and the transaction rolls back.
- These tests still check what S01-6's criteria need.

## Round 2: S02-6 County, appraisal district and ecoregion pickers

Widget tests read the bundled county directory from disk (`TestApp`'s
default). The ecoregion criteria use `fixture_ecoregions.dart`, as the story
says. In the fixture, Llano is in Edwards Plateau, Travis in Edwards Plateau
and Blackland Prairies, and Loving in none. The real `ecoregions.json` doesn't
exist (S02-2 is blocked). QA's "today's app" tests remove `TestApp`'s
ecoregion override, so the real `ecoregionDataProvider` reads
`assets/catalog/ecoregions.json` through `rootBundle` and fails as the app
does. Each of those tests evicts that key from `rootBundle` first. The
bundle caches the failed load's future, and that future belongs to the
earlier test's fake-async zone, so a later test would wait on it forever. No
QA widget test loads `counties.json` through `rootBundle`, so none needs
`tester.runAsync`.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-6 AC1: County reads "Choose county" and opens "Choose county" with all 254 in search order; "lla" leaves Llano County` (the form; the count and the first row). QA: `QA S02-6 AC1: on the property step, "Choose county" lists all 254 in search("") order, and "lla" leaves Llano County` (builds every one of the 254 rows from the list's delegate and compares key and text with `search('')`; El Paso before Ellis, La Salle before Lamar, Maverick before McCulloch) and `QA S02-6 AC1: the search ignores case, padding and " county"; no match says so; Back picks nothing`. | PASS |
| 2 | The developer's three `S02-6 AC2` tests (the form: Llano's four values and the source line with "Nov 29, 2026", no district text field, no "official"; Motley's website; picking the same county again). QA: `QA S02-6 AC2: on the property step, the picked county's district shows read-only with the source line` (also no `EditableText` in the section), `QA S02-6 AC2: Randall shows its own built name for the office it shares with Potter, and re-picking changes nothing` and `QA S02-6 AC2 AC4: on the property step, Motley's missing website says so, and Next stores null for it`. Read: `DistrictSection` labels the name "Name"; the source line's date is `formatDate(source.retrievedOn)`. | PASS |
| 3 | `S02-6 AC3: "Clear county" clears the county and district and keeps the ecoregion` (form, saved). QA: `QA S02-6 AC3: on the property step, "Clear county" clears the county and district and keeps the ecoregion; Next stores that` (Travis's chips go too; the clear button turns into the dropdown arrow). | PASS |
| 4 | `S02-6 AC4: Save stores the county, its FIPS code, the district (null where missing) and the ecoregion` (form, Motley) and `S02-6 AC4: the wizard's Next stores the same values` (step, Travis with a chip). QA: the Motley test above (step, null website) and `QA S02-6 (S02-5): saving the form and the step keeps the report fields they don't show` (the report requirement and due date survive Save and Next, because both now start from the saved property). | PASS |
| 5 | The developer's two `S02-6 AC5` tests (form). QA: `QA S02-6 AC5: on the property step, Sprint 1 text shows with the helper and opens the picker; Next without picking keeps both texts` and `QA S02-6 AC5: a Sprint 1 district with no county shows with the helper, and picking a county replaces it`. | PASS |
| 6 | With fixture data: `S02-6 AC6: a dropdown of "Not set" and the ecoregions in file order; choosing one stores its name and key`. QA: `QA S02-6 AC6: choosing "Not set" clears the name and the key`. Today's app has no dropdown (AC10 below). A saved key that the data doesn't have breaks the dropdown: D02-5 (minor; not part of AC6). | PASS |
| 7 | With fixture data: the developer's three `S02-6 AC7` tests (form). QA: `QA S02-6 AC7: on the property step, Llano suggests Edwards Plateau; Travis keeps it with both chips; Loving keeps it with no helper` (chips in the county's order, no "Suggested" for Travis, Next stores Loving with Edwards Plateau) and `QA S02-6 AC7: from Travis with Blackland Prairies chosen by its chip, picking Llano sets Edwards Plateau`. | PASS |
| 8 | With fixture data: `S02-6 AC8: an ecoregion that isn't the county's can be chosen and saved, with a helper` (Travis). QA: `QA S02-6 AC8: Llano County with Blackland Prairies chosen shows "Not one of Llano County's ecoregions in TPWD's list." and saves it` (one ecoregion; "Suggested for" goes away). | PASS |
| 9 | With fixture data: the developer's two `S02-6 AC9` tests (form). QA: `QA S02-6 AC9: Sprint 1 text "EDWARDS PLATEAU" / "  Edwards Plateau" / "edwards plateau\t" selects Edwards Plateau on the property step` (three tests; Next stores TPWD's spelling and the key), `QA S02-6 AC9: on the property step, "Hill Country" selects nothing, shows the helper, and Next keeps the text with no key` and `QA S02-6 AC9: picking a county with one ecoregion replaces unmatched Sprint 1 text`. Read: `matchName` compares the trimmed, lower-cased text with each lower-cased name exactly (Q48), so "Edwards  Plateau" with a double space would not match. | PASS |
| 10 | The developer's two `S02-6 AC10` tests (form, with failing fixtures). QA: `QA S02-6 AC10: on the property step, a failed county list says so and Next still saves the other fields and the saved county` (the field can't open the picker; the saved county, FIPS code and district stay), `… a failed ecoregion list says so and Next keeps the saved ecoregion`, and two tests of today's app with the real provider: `QA S02-6 AC10 (today's app): with the real provider and no ecoregions.json, the form says the list couldn't be loaded and Save keeps the text` and `… a new property on the property step shows "Not set" with the message, and Next stores no ecoregion`. | PASS |
| 11 | With sample data: `S02-6 AC11: the form, the property step and "Choose county" meet the tap-target and contrast guidelines (light)` and `(dark)`. QA, in both themes: `QA S02-6 AC11: the property step with Travis's chips and the picker with no match meet the guidelines` (also with "Not one of Travis County's …"), `QA S02-6 AC10 AC11: the form with a failed county list meets the guidelines` and `QA S02-6 AC10 AC11: with the ecoregion list missing, the tap targets still pass`. Outside the sample data, today's "The ecoregion list couldn't be loaded." fails the contrast guideline: D02-4 (minor). | PASS |
| 12 | Needs a phone in airplane mode. The county directory and the ecoregion data are bundled assets: `countyDirectoryProvider` and `ecoregionDataProvider` read only `rootBundle` (read), and no widget test reaches the network (`TestApp` fakes the network check). Until S02-2's data is in, the suggested ecoregion can't fill in on a phone. Steps are in "Owner's device checklist for S02-6 AC12" below. | Needs device |

What the real app shows today (S02-2 blocked), recorded by the two "today's
app" tests above and by reading `ecoregion_field.dart`:

- The Ecoregion field is a disabled outlined field. It shows the property's
  saved ecoregion text, or "Not set", with the helper "The ecoregion list
  couldn't be loaded." There is no dropdown, no "Suggested for …", no
  several-ecoregions note and no chips.
- Sprint 1 text such as "Hill Country" shows as it is, without the `Saved as
  "…"` helper, and Save or Next keeps the text and key as they were.
- Everything else works with the real directory: the county picker, the
  district section with "retrieved Nov 29, 2026", "Clear county", and Sprint
  1 county and district text with its helper.

Sprint 1 tests changed for the pickers (S01-7 AC2 and S01-8 AC14 are
replaced by this story). QA read each diff:

- `properties_test.dart`:
  - AC2 checks the two pickers and that "County" and "Appraisal district"
    are no longer text fields.
  - AC4/AC5 picks Llano and expects "Llano County", 48299 and the built
    district name. The trimming of typed county text no longer applies.
  - AC9 shows Sprint 1's "Llano" and the matched Edwards Plateau, and still
    checks the update and its stamps.
- `properties_qa_test.dart`'s AC9 finds "Llano CAD" in the district section.
- `import_wizard_test.dart`:
  - AC5 restores "Llano" in the county field.
  - AC14 picks Mason and Blackland Prairies and expects the FIPS code,
    district and key.
  - AC16 shows "Llano", no district section and the matched key.
- `import_wizard_qa_test.dart`'s long-county test saves the long county as
  Sprint 1 text, and still checks that it is kept in full and that nothing
  overflows.
- `end_to_end_qa_test.dart` picks the county.
- Each still tests what its criterion needs, as rewritten by S02-6.
- `TestApp` now gives the fixture ecoregion data to every widget test. So
  only QA's "today's app" tests show the real app's ecoregion field.

## Round 3: S02-5 re-check (D02-2 and D02-3)

At `0f0df2a`. The fix is in `app/lib/core/data/database.dart` only:
`onUpgrade` is `_upgrade`, which runs `PRAGMA foreign_keys = OFF`, then
`stepByStep(...)` and `PRAGMA foreign_key_check` inside one
`transaction(...)`, throwing there on a broken reference; `beforeOpen` only
turns foreign keys on. QA read drift 2.35.4's source to confirm the
mechanism: `DelegatedDatabase._runMigrations` writes `user_version` only
after `beforeOpen` returns; `VersionedSchema.runMigrationSteps` writes
`pragma user_version = 2` through `customStatement`, so inside the
transaction; `Migrator.alterTable` opens its own `transaction`, which nests
as a savepoint, and turns foreign keys off itself only if they are on; a
failed migration is remembered (`_migrationError`), so the same database
object never tries again, and the next start is a new connection. Codegen
and `make-migrations` leave the tree unchanged.

A probe (a drift `QueryInterceptor` wrapped around the executor that drift
gives `beforeOpen`) records every statement of the upgrade and can stop it at
any of them. The test files are seeded with raw SQL through the committed v1
schema: three properties (one deleted, still owning a live version, file and
entry), a version a year with its own file, a deleted draft with a deleted
file, four practices carried over in every version plus a deleted one, a
Dec–Feb window, entries from Jan 1 to Dec 31 with ranges, zero amounts,
unplanned work, notes with quotes and an emoji and every seventh deleted,
done marks (every third deleted) and three settings (one deleted).

| AC | Evidence | Result |
| --- | --- | --- |
| 2 | **D02-2 and D02-3 hold.** `QA S02-5 D02-2 re-check: foreign keys go off before one transaction that holds every step, the user_version write and the foreign key check; they go on after it`: the recorded upgrade is `PRAGMA foreign_keys = OFF`, `BEGIN`, 34 steps at depth 1 or 2 (both table rebuilds are savepoints; `pragma user_version = 2` and `PRAGMA foreign_key_check` are inside), `COMMIT`, then `PRAGMA foreign_keys = ON`; there is no rollback and alterTable never tries to turn foreign keys off inside the transaction. `QA S02-5 D02-2 re-check: stopped by an error at each statement of the upgrade (on the same isolate)` and `(on a background isolate, as the app opens it)` (`NativeDatabase.createInBackground`, the path `driftDatabase` takes): for each of the 38 recorded steps, a fresh copy of the v1 file is started with the upgrade stopped there; every start stopped before the commit leaves `user_version` 1, the v1 schema (every object's SQL, columns and foreign keys) and every raw row exactly as before, with no journal left; the next start upgrades it to the same content as a clean upgrade, with foreign keys on, `foreign_key_check` empty, `integrity_check` ok and `legacy_alter_table` back to 0. Three steps don't stop the start because drift ignores their failure by design (`pragma user_version = 2`, and `pragma legacy_alter_table = 1` in each rebuild, which falls back to another way); the upgrade then completes and the file is a full, healthy version 2. A failure after the commit (turning foreign keys on) fails that start, and the next start opens the saved version 2 without upgrading again. `QA S02-5 NFR-4: a crash at each statement of the upgrade (the file and its journal as they are on disk then) opens as version 1 with nothing changed, and that start upgrades it`: a copy of the file and its `-journal` is taken before each of the 35 statements, as a power cut would leave them (most have a hot journal); every copy taken before the commit opens as the unchanged version 1 and upgrades on that start; the one taken after the commit is already version 2 and opens without upgrading. `QA S02-5 D02-2 re-check: while the cause stays, the second and third starts fail the same way (never "already exists") and leave version 1; once it goes, the next start upgrades`. The seven `QA S02-5 D02-3 re-check: … stops every start with the foreign key error and leaves version 1; once repaired, the next start upgrades` tests: an entry whose version or property is missing, a practice whose version is missing, a version whose property is missing, a version whose source document is missing (it would become a broken `plan_documents` link), a document and a done mark whose property is missing; three starts each fail with the `StateError` naming the table, the file stays exactly version 1, and after repairing the row the next start upgrades with foreign keys on and the check empty. `QA S02-5 AC2: soft-deleted rows in every table, and live rows under a deleted property, come through unchanged and stay hidden from the version 2 repositories` (each link copies its version's deletion, not its document's; the deleted property, the deleted draft's file and a deleted entry stay hidden; a live version whose file is deleted lists no file). `QA S02-5 AC2 NFR-3: a large version 1 file (5 years, 5,000 entries) …`: 5,001 entries, 8 versions and 7 links; stopped at the last rebuild's rename it rolls back fully, and the next start upgrades in 16 to 55 ms on this host (`log_entries` isn't rebuilt), every value equal. The developer's two new tests and round 2's six QA tests, two of them un-skipped, pass. | PASS |
| 1, 3–12 | Unchanged since round 2 apart from the removal of the unused `documentProvider` (`watch_providers.dart`); their round 2 tests, the developer's and QA's, pass again in the full run. | PASS |

**Foreign keys are back on afterwards**, checked by `QA S02-5: foreign keys
are on after every kind of start` (two tests): a new database, an upgraded
file, the same file reopened, a file upgraded on its second start after a
failed one, a file upgraded on a background isolate, and a file opened by a
connection that turns foreign keys on as it opens (a phone's SQLite could be
built that way). In each, `PRAGMA foreign_keys` is 1 and an insert with
missing parents fails with "FOREIGN KEY constraint failed".

**D02-2 re-check: closed. D02-3 re-check: closed.** S02-5 is Done.

## Round 3: S02-6 defect re-check (D02-4, D02-5)

At `0f0df2a`. Only the defects were re-checked. AC6–AC8 and AC12 were
rewritten on 2026-11-29 and the developer is changing that code, so they are
left for a later round; the new tests avoid the county suggestions. The
other criteria stay Done, and their tests pass in the full run.

| Defect | Evidence | Result |
| --- | --- | --- |
| D02-4 | Read `ecoregion_field.dart`: the loading and failed states are an `InputDecorator` that is no longer `enabled: false`; nothing in it can be tapped. Round 2's `QA S02-6 D02-4: today's "The ecoregion list couldn't be loaded." meets the contrast guideline (light)` and `(dark)`, which use the real provider and the missing `ecoregions.json`, run (not skipped) and pass, as do the developer's two `D02-4` tests. New: `QA S02-6 D02-4: on the form and the property step the message is in onSurfaceVariant, not the disabled color, and passes both guidelines (light)` and `(dark)` (the decorator is enabled, the helper's color is the theme's `onSurfaceVariant`, the saved text still shows, and tapping the field opens nothing and throws nothing) and `QA S02-6 D02-4: while the list is loading, "Loading…" shows with no message and nothing to tap, then the dropdown` (and the failure message once the load fails). | Closed |
| D02-5 | Read `property_location.dart` and `ecoregion_field.dart`: the dropdown's value is the key only when the data has it, otherwise "Not set"; `isUnmatchedIn` and `matchEcoregionText` treat an unknown key like unmatched Sprint 1 text. Round 2's `QA S02-6 D02-5: a saved key the data doesn't have …` runs and passes, as do the developer's two `D02-5` tests. New: `QA S02-6 D02-5: on the property step, an unknown saved key shows "Not set" with "Saved as", and Next keeps the saved name and key`; `… from an unknown key, choosing an ecoregion stores its name and key, and "Not set" then clears both`; `… a renamed key whose name matches in another case and with spaces is selected on the property step, and Next stores the new key and the list's name`; `… an unknown key with no saved name shows "Not set" without an error box, and Save keeps the row as it was`; `… the form with an unknown key and its "Saved as" helper passes both guidelines (light)` and `(dark)` (with a long saved name). No assertion or error box in any of them. | Closed |

New, from the probes: **D02-8 (minor, non-blocking)**, the reverse case of
D02-5. A saved key that the data has, with a saved name it no longer has
(the data renamed the ecoregion, which Q79 allows: keys stay fixed when
names are re-checked), selects the right ecoregion, but Save and Next keep
the old name, so Review shows a name that isn't in `ecoregions.json`.
Details under Defects.

## Round 3: S02-7 Validation for every input field, checked as the user types

At `0f0df2a` (the code is `b41022c`'s). The table was checked on the four
screens that exist: the property form, the import wizard's property step,
the practice editor and "Log work". Not checked, because the screens or rules
don't exist yet:

- the edit wizard's property step (S02-13), "Edit entry" (S02-14) and the
  editor's "Plan years" row (S02-15);
- S02-8's two rows: "Total acres: required when Wildlife acres has a value"
  and the minimum acreage note ("below the top of the ecoregion's minimum
  range"). The second was to be skipped. The first is also marked S02-8 in
  the table and isn't built either: wildlife acres with no total still save
  (Sprint 1's `QA S01-7 AC3: wildlife acres alone, with no total, save`
  passes). Both are S02-8's criteria (its AC1 to AC4).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S02-7 AC1: every validator gives the table's message at its boundaries, and null when valid` embeds the table (about 70 rows) at every boundary the criterion lists; also `… entry form checks — dates, the plan year, the date range and the unit`, `… Notes over 2,000 characters fail the whole entry` and `S02-7 Q45: every limit is a named constant`. QA compared the embedded rows with the story's table: every message matches word for word. QA: `QA S02-7 AC1: anything but digits, commas and one decimal point gets each number field's "Enter …" message` (16 inputs such as `1e3`, `Infinity`, `NaN`, `0x10`, `1.2.3`, `1 000`, `+5`, `-5`, Arabic-Indic and full-width digits, `5%`, `$5`, `1_000`, for acres, target, amount, hours and cost), `… digits with a leading or trailing point, thousands commas and surrounding spaces are read`, `… a number too long to be finite gets the maximum message, not a crash (D01-3)` and the on-screen tests below. Read: each limit is a named constant in `text_input.dart`, `number_input.dart`, `property_input.dart`, `plan_input.dart`, `practice_input.dart` and `entry_validation.dart`. | PASS |
| 2 | `S02-7 AC2: characters are counted as the user sees them` (100 and 101 deer emoji, a ZWJ family, "Élan Ranch" written both ways). QA: `QA S02-7 AC1 AC2: limits count characters after trimming, as the user sees them` (a four-person family, flags, a keycap, combining accents, at 100, 200 and 2,000), and on the screens `QA S02-7 AC2: emoji (single, ZWJ families, flags, skin tones) and accents written two ways count once each, and are saved whole` (Name and Owner), `… in the practice editor and "Log work", 200 and 2,000 emoji are allowed and one more is not` (Description, Area or location, Notes, Performed by; saved whole) and `… on the property step, species names and "Prepared by" count emoji once`. `characters` 1.4.1 is published by `dart.dev` (checked on pub.dev), so CLAUDE.md's policy allows it; it is in CLAUDE.md's table. | PASS |
| 3 | `S02-7 AC3: years must be exactly 4 digits; " 2026 " reads as 2026` ("+2026", "02026", "0x7EA", "2026.0", "２０２６", "-2026", "2 026"). QA: `QA S02-7 AC3: years: exactly four ASCII digits after trimming; the start year range moves with today` (a tab or newline around the year; on Jan 1, 2027 the range ends at 2028; "20 26", "2026a", Arabic-Indic digits, "0", "-1990") and, on the step, "26", "+2026", "02026", "２０２６" and "2026.0" (below). | PASS |
| 4 | `S02-7 AC4: account numbers` and `… target species drop repeats ignoring case, keeping the first`, and the widget test `S02-7 AC4: account numbers are checked as typed and saved trimmed with spaces collapsed`. QA, on the screens: "R12345#", "R-12_3" and "Ñ-1" give the characters message; "r 12345" and "  R1 2345 " after "R12345" are repeats; 30 characters pass and 31 don't; blank rows are dropped on save; "Deer, deer, Quail, DEER" is saved as ["Deer", "Quail"] on Next. | PASS |
| 5 | The developer's four `S02-7 AC5` tests (one per screen). QA typed every table row into its field on each screen and checked the exact message under that field, before Save or Next, and that a valid value clears it: `QA S02-7: the property form` (Name, Total and Wildlife acres including wildlife over total, account number and owner rows; then saved), `QA S02-7: the property step` (acres, start year, end year with "Ongoing plan" off, species, "Prepared by"; then Next), `QA S02-7: the practice editor` (Description, Target amount, Area or location, Times a year, and Unit on Save), `QA S02-7: "Log work" for a planned practice` (Amount, Hours worked, Cost, Performed by, Notes), `… for unplanned work` (What was done, Unit with an amount) and `QA S02-7: "Log work" dates: the future, a year the practice isn't in, and an end before the start`. Untouched fields: `QA S02-7 AC5: a Sprint 1 property that breaks the new rules opens with no errors; Save shows them all, reveals Name's row first and saves nothing`. **But on the property step, an empty end year that the user hasn't reached shows "Enter the plan's end year" as soon as the start year is typed: D02-6 (minor).** The test is `QA S02-7 AC5 D02-6: …`, skipped with the defect ID. The edit wizard and "Edit entry" don't exist yet. | FAIL (D02-6) |
| 6 | The developer's four `S02-7 AC6` tests. QA: `QA S02-7 AC6: on the property step, Wildlife acres is checked again when Total acres changes, both ways` (and not compared with an invalid total), `QA S02-7 AC6: with "Ongoing plan" back on, a hidden invalid end year is not checked, and Next stores an ongoing plan` and `QA S02-7 AC6: a range across the year end shows its message on End date as soon as Start date moves into the year before`. The unplanned Unit is checked again when Amount changes, and cleared by choosing a unit (`QA S02-7: "Log work" for unplanned work`). | PASS |
| 7 | The developer's four `S02-7 AC7` tests, including AC7's example (400 × 700, scrolled to Owners, Name in view and focused). QA: `QA S02-7 AC7: Next on the property step, scrolled to "Prepared by", brings Total acres (the first error) into view, focused; Next stays enabled` (360 × 520), `… Save in the practice editor, scrolled to the bottom, brings Description into view, focused; with Description valid, the Unit dropdown comes into view`, `… Save on unplanned "Log work", scrolled to Notes, brings "What was done" into view, focused, and saves nothing` (the focus leaves Notes) and `… Save on planned "Log work" with only Hours wrong brings Hours into view, focused`; and `QA S02-7 AC5: a Sprint 1 property …` (Edit property, 400 × 700). Each checks every error, the button enabled and nothing saved. Read `form_validation.dart`: `validateGranularly`, the top-most invalid field by position, `ensureVisible`, and focus only for a writable `EditableText` under it (a read-only date field or a dropdown isn't focused). | PASS |
| 8 | `S02-7 AC8: a repeated owner shows an error on the later row, cleared by removing either`. QA: "jane doe" and "  JANE   DOE " after "Jane Doe" are repeats; the earlier row never shows the error (`QA S02-7: the property form`). | PASS |
| 9 | The developer's three `S02-7 AC9` tests. QA: `QA S02-7 AC9: the acreage warning follows the unit and the amount, sits under its field in the caution style, and never blocks` (no unit, then acres; `Icons.warning_amber` inside `FieldWarning`; the text in `onTertiaryContainer`, not the error color; 1,250 gives none; an error replaces it; 2,000 is saved) and `QA S02-7 AC9: on unplanned "Log work" the warning follows the chosen unit: acres warn, hours don't`. | PASS |
| 10 | `S02-7 AC10: each screen with an error and a warning passes the contrast guideline (light)` and `(dark)`. QA: `QA S02-7 AC10: many errors at once, wrapped at 320 dp, with the warning, on the form, the step and unplanned "Log work" pass the contrast guideline (light)` and `(dark)` (the repeat and characters messages, three errors on the step, the unit error, the warning and a cost error). | PASS |
| 11 | Manual, by reading every input in `app/lib/features/` (`grep` for `TextFormField`, `TextField`, `DropdownButton`, `DropdownButtonFormField`, `SwitchListTile`, `CheckboxListTile` and `showDatePicker`) and comparing with the table. In the table: every text and number field, County, Ecoregion, the Unit dropdowns, the activity checkboxes, the practices step, the dates and "Ongoing plan" (in the end year's row). **Not in the table: the practice editor's "Window starts", "Window ends" and "Frequency" dropdowns, and "Log work"'s "Activity" dropdown (unplanned work), all Sprint 1 fields: D02-7 (minor, for the analyst).** None of them can hold an invalid value (each always has a choice, and any pair of months is a valid window, including one that wraps the year), so no rule is missing from the code; only the table is incomplete, and the criterion asks for every field. Also outside the table: the "Date range" switch, and step 1's file picker, whose type and size rules belong to S01-8 and S02-10. | FAIL (D02-7) |

**The Frequency dropdown at 320 dp with text at 2x.** `QA S02-7: the
Frequency dropdown on a 320 dp screen with text at 2x: every choice shows in
full in the menu and in the field, with no overflow, and stays tappable`:
all five choices fit the menu and none is cut off; "Set number of times"
wraps inside the field (not past its edge), the field is at least 48 dp
high, "Times a year" appears, and the tap-target guideline passes. The
developer's own test only checks that nothing throws. Read: all four
dropdowns in the editor have `isExpanded: true`, and the form field's
`itemHeight` is null, so the menu's items take their natural height. Other
labels in the editor are cut off with an ellipsis at that size
(observation 28).

**Sprint 1 tests changed for S02-7's rules.** QA read each diff in `b41022c`:

- `number_input_test.dart`, `readDecimal accepts leading or trailing points
  but no sign`: it still checks ".5", "5.", the decimal places of "0.70",
  "", "five" and the other Sprint 1 cases; "+5" and "-5" are now null, as
  the table's number rule says. Negative acres still give "Enter a number
  greater than 0", so S01-7 AC3 is still tested.
- `entry_validation_qa_test.dart`, `QA S01-11 AC8: cost in cents at the
  edges`: only "-0" changed, from 0 cents to "Enter a cost of 0 or more";
  0, 0.01, 1.15, 1,250.5 and the maximum keep their exact cents.
- `import_wizard_qa_test.dart`, `QA S01-8 AC16: very long county, species
  and preparer are saved in full and the step does not overflow`: it now uses
  the longest values still allowed (20 species of exactly 100 characters and
  a 100-character preparer, about 2,000 characters in all) and still checks
  that they are saved in full, restored on Back and don't overflow.
- Each still tests what its criterion needs. No other Sprint 1 test changed
  (`git show --stat b41022c`).

## Round 3: S02-9 "I prepared this plan myself"

At `0f0df2a` (the code is `b41022c`'s). Not checked, because the screens
don't exist yet: the edit wizard's property step (AC1, S02-13), the Plan
screen's "Prepared by" (AC6, S02-13) and edit drafts copying the flag (S02-12
AC1). Those halves are checked with S02-12 and S02-13.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-9 AC1: the checkbox shows under "Prepared by", unticked for a new draft`. QA: `QA S02-9 AC1: a draft saved with the box ticked opens ticked, showing the owners; a new draft opens unticked; the box sits right under "Prepared by"` and `QA S02-9 AC1 AC2: ticked with no owners (helper shown) and unticked, the step meets the tap-target and contrast guidelines (light)` and `(dark)` (the box's row is at least 48 dp high). Import wizard only. | PASS |
| 2 | The developer's three `S02-9 AC2` tests (one, two and no owners). QA: `QA S02-9 AC2: three and four owners, blank names skipped, and long names wrapping at 320 dp; the box can't be typed into` ("Ann, Bob and Cy (landowners)", "Ann, Bob, Cy and 1 more (landowners)", blank names left out, padded names trimmed, four 100-character names at 320 dp with no overflow, no `EditableText` in the box) and `QA S02-9 AC2: the property step reads the owners each time too`. | PASS |
| 3 | `S02-9 AC3: unticked again, the field returns with what was typed and keeps S02-7's rules`. QA: `QA S02-9 AC3: ticking and unticking twice brings back the typed text; while ticked a 101-character preparer is not checked, and once unticked it is` (the text comes back with its spaces; ticked, Next is allowed and stores no text; after Back the box is still ticked, and unticked the 100-character rule blocks Next). | PASS |
| 4 | The developer's two `S02-9 AC4` tests. QA: `QA S02-9 AC4: what is stored: unticked with only spaces stores false and NULL; ticked stores 1 and NULL, kept by "Save plan" on the active version` (raw SQL: `prepared_by_owner` 0 or 1 and `preparer` NULL; after "Save plan" the same row is `active` with the flag). The S02-5 CHECK (`NOT prepared_by_owner OR preparer IS NULL`) backs this up. | PASS |
| 5 | The developer's three unit tests in `preparer_label_test.dart`. QA: `QA S02-9 AC5: preparerLabel at the edges` (7 owners give "and 4 more"; blank names don't count toward "more"; an emoji name; "" and a tab and newline around the preparer; owners ignored when not ticked). Read: `preparerLabel` and `cappedList` are in `core/domain/formatting.dart`. | PASS |
| 6 | `S02-9 AC6: Review shows the owners under "Prepared by", and the new names after the owners change` (through `PropertyRepository.update`). QA: `QA S02-9 AC6: Review reads the owners each time, also after Edit property is used for real while the import is open, and when the owners are removed` (Close the import, add three owners in the real Edit property screen, Save, Continue: "Jane Doe, John Doe, Pat Roe and 1 more (landowners)"; owners removed: "The landowner"; unticked: the preparer text; neither: "Not set"). Read: only the flag is stored; `ReviewStep` builds the label from the watched property each time. Review only; the Plan screen is S02-13. | PASS |

## Round 4: S02-2 Ecoregions and their minimum acreage ranges

At `ad888db` (the data, script and code are `33374c1`'s). QA downloaded the
sources itself, each into its own new folder outside the repository, and
read them as untrusted data (text extraction and QA's own Python script run
with `-I` from a separate folder; nothing from them was run):

- 96-354 from `https://comptroller.texas.gov/taxes/property-tax/docs/96-354.pdf`
  at 01:26 UTC on 2026-11-30: HTTP 200, 3,366,195 bytes, 26 pages, SHA-256
  `eea2f54f…0c645`. Its metadata says July 2023 (keywords) and was modified
  2025-10-30. Exhibit 3 is PDF page 9, printed page 7.
- The Texas A&M publication from the handoff's `nri.tamu.edu` address: HTTP
  200, 13 pages. Table 1 is on page 5.
- tpwd.texas.gov, at 01:26 UTC on 2026-11-30: the home page, the
  agricultural land page and the PWD 885-W7000 PDF each answered **HTTP 200**
  (no maintenance page). See observation 34.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-2 AC1: version 1, the build date, and the Comptroller's 96-354 as the source of every range`. QA: `QA S02-2 AC1 AC2 AC3: the file has exactly the notes' shape, one source, and the build script's formatting`: the raw JSON has only `version`, `updated`, `sources` and `ecoregions` in that order; one source, `comptroller_96_354`, with the notes' name, the 96-354 URL and `retrievedOn` 2026-11-29 (the same as `updated`, the build date in the handoff); every ecoregion and range has exactly the notes' keys; round 1's `counties`, `minimumAcres`, `minimumAcresRange`, `verified` and `note` are gone; the text is byte for byte what `JsonEncoder.withIndent('  ')` writes, with a final newline, as the script writes it. | PASS |
| 2 | Unit: `S02-2 AC2: the 10 ecoregions of Q79's table, sorted by name, each marked to re-check against TPWD` and `QA S02-2 AC2 AC8: Q79's permanent keys, unique names, file order by name, and the lookups on the real file`. Manual (wording): QA read PDF page 9 rendered as an image and as text. Every name is in Exhibit 3 as written: Blackland Prairie, Cross Timbers and Prairies, High Plains, Pineywoods, Post Oak Savannah, Rolling Plains, South Texas Plains and Trans Pecos are row names; Edwards Plateau and Gulf Prairies and Marshes appear only with "(Eastern)"/"(Western)" and "(Upper Coast)"/"(Lower Coast)" (the map's legend says "(Upper)" and "(Lower)"), as the handoff says. Each name's source is the 96-354 URL with `recheck` true, which Q84 allows while TPWD was unreachable. QA also confirmed the handoff's Exhibit 4 list (PDF page 14): "East Texas Pineywoods", "Gulf Coast Prairies and Marshes", "Blackland Prairies", "Trans-Pecos". TPWD now answers, so the re-check the notes ask for can be done (observation 34). | PASS |
| 3 | `S02-2 AC3: each ecoregion's ranges are Exhibit 3's standard ranges, as in Q79's table`. QA, against QA's own reading of Exhibit 3 (both columns of the table, typed from the rendered page): `QA S02-2 AC3 AC7: the ranges are Exhibit 3's standard columns as QA read them (never the WMPA/ES columns), each region used once` (12 ranges, each of the 12 regions exactly once, none equal to its WMPA/ES pair, every `source` the Comptroller's, highest `max` 100) and `QA S02-2 AC3: a split ecoregion's parts are AC3's four, matching their halves; a single range has no part and its region is the ecoregion's name` (Eastern, Western, Upper Coast and Lower Coast each give their AC3 `part`, in Q79's order). Every `min` and `max` is over 0, at most 1,000, with at most 2 decimals, `min` below `max`. | PASS |
| 4 | The developer's three `S02-2 AC4` tests (fixture) and `S02-2 AC4 AC6: the bundled file has no counties, and every ecoregion has a range`. QA: `QA S02-2 AC2 AC8: …` (`ecoregionsForCounty` is [] for all 254 codes of the bundled directory). | PASS |
| 5 | The developer's nine `S02-2 AC5` tests (every listed problem, with the key, code or index in the message). QA, starting from the bundled file: `QA S02-2 AC5: padded or empty names, regions and parts, and values of the wrong type, name the ecoregion` (17 edits to `trans_pecos`, each refused naming "trans_pecos" and "index 9": a padded or empty name, `recheck` as a string or null, an http or empty or numeric `guidelinesUrl`, `minimumAcresRanges` null or an object, an empty or padded `region`, an empty `part`, `min` as a string, `max` as a bool, a missing `min` or `source`), `… recheck false is refused unless the name's source is on https://tpwd.texas.gov/ (look-alike hosts too)` (`tpwd.texas.gov.evil.example`, a path containing the host, `www.` and upper case are refused; a real `https://tpwd.texas.gov/` source is accepted), `… range edges: 0.01 and 1,000 are accepted, 1,000 to 1,000 and 0.001 are not; Infinity from JSON is refused` (also 16.7–16.7, 100–33.3, −0.0 and `1e400`) and `… a duplicate source id, a source with padding, version 1.0 or "1", and dates that aren't real are refused` (also Nov 31, Feb 29 2026, a padded date, `retrievedOn` after `updated`, an ecoregion that isn't an object, `null` and a truncated file). | PASS |
| 6 | Handoff, round 3: the names with `recheck` true, each with 96-354, Exhibit 3, PDF page 9 (printed page 7); Q79's table as built, region by region; no ecoregion without a range and no unmapped region. All of it matches the file and QA's reading of the PDF. Unit: `S02-2 AC4 AC6: …` and `QA S02-2 AC6: the build inputs in tool/ecoregions agree with the bundled file, and every value records PDF page 9 (printed page 7)` (the two CSVs give exactly the file's keys, names, regions, parts and values). Nothing is guessed and no county is read from a map: the file has no `counties`, and the script reads no map. | PASS |
| 7 | Manual, with network access, 2026-11-30 01:26 UTC. QA rendered PDF page 9 of 96-354 as an image and read Exhibit 3, "Wildlife Use Requirement Ranges for Appraisal Districts (when applicable*)", column by column (table below). Every range and region name in the file matches its Standard Acreage Min and Max. The Texas A&M publication's Table 1 (p. 5), read as text, gives the same twelve standard ranges in its own wording ("Lower Gulf Prairies and Marshes", "Western Edwards Plateau", …). Each ecoregion name matches its recorded source (AC2). | PASS |
| 8 | The developer's four `S02-2 AC8` tests (fixture). QA, on the bundled file: `QA S02-2 AC2 AC8: …` (`minimumAcresRangesFor` returns each key's ranges in file order and null for "EDWARDS_PLATEAU" and "llano_uplift"; `matchName` finds every name in upper case with padding, and not "Trans-Pecos", "Blackland Prairies" or "Edwards Plateau (Eastern)") and `QA S02-2 AC3 AC7: …` (`highestMinimumAcresMax` 100). | PASS |
| 9 | `S02-2 AC9: ecoregionDataProvider loads the bundled file through rootBundle` (inside `tester.runAsync`, because the provider waits for the 107 KB county directory; the asset equals the file on disk; 10 ecoregions) and `S02-2 AC9: a malformed asset gives AsyncError at once, without retries`. Read: `ecoregion_data_provider.dart` has `retry: (_, _) => null`. QA's widget tests read the real file from disk through `TestApp`'s `ecoregionData` override (round 4 S02-6 and S02-8 tests). | PASS |

**Exhibit 3 as QA read it** (96-354, PDF page 9, printed page 7; acres):

| Appraisal region | Standard min | Standard max | WMPA/ES min | WMPA/ES max | File |
| --- | --- | --- | --- | --- | --- |
| Blackland Prairie | 12.5 | 16.7 | 10 | 11.1 | `blackland_prairies` 12.5–16.7 |
| Cross Timbers and Prairies | 14.3 | 20 | 11.1 | 12.5 | `cross_timbers_and_prairies` 14.3–20 |
| Edwards Plateau (Eastern) | 14.3 | 20 | 11.1 | 12.5 | `edwards_plateau` "in the eastern part" 14.3–20 |
| Edwards Plateau (Western) | 25 | 50 | 16.7 | 20 | `edwards_plateau` "in the western part" 25–50 |
| Gulf Prairies and Marshes (Lower Coast) | 25 | 50 | 16.7 | 20 | `gulf_prairies_and_marshes` "on the lower coast" 25–50 |
| Gulf Prairies and Marshes (Upper Coast) | 12.5 | 16.7 | 10 | 11.1 | `gulf_prairies_and_marshes` "on the upper coast" 12.5–16.7 |
| High Plains | 25 | 50 | 16.7 | 25 | `high_plains` 25–50 |
| Pineywoods | 12.5 | 16.7 | 10 | 11.1 | `pineywoods` 12.5–16.7 |
| Post Oak Savannah | 12.5 | 16.7 | 10 | 11.1 | `post_oak_savannah` 12.5–16.7 |
| Rolling Plains | 25 | 50 | 16.7 | 20 | `rolling_plains` 25–50 |
| South Texas Plains | 25 | 50 | 16.7 | 20 | `south_texas_plains` 25–50 |
| Trans Pecos | 33.3 | 100 | 20 | 25 | `trans_pecos` 33.3–100 |

The A&M publication's Table 1 matches every standard range. The quotes in
S02-2's handoff on when a minimum applies (pp. 5–6 and the FAQ) are in the
PDF as quoted, and S02-8's explanation follows them.

### The build script (`tool/ecoregions`)

- Read `build_ecoregions.dart`, `ecoregions.csv` and `exhibit3_ranges.csv`.
  The script imports only `dart:` libraries and the app's two pure-Dart
  parsers by relative path. It reads the PDF's text and the CSVs, runs
  nothing from them, and validates its output with `parseEcoregionData`
  before writing.
- **Rerun:** from the worktree root, `dart run tool/ecoregions/build_ecoregions.dart
  <QA's folder> --retrieved-on=2026-11-29 --updated=2026-11-29 --out=<scratch>/ecoregions.json`
  on QA's own `pdftotext -layout` output of the 2026-11-30 download: exit 0,
  the handoff's lists printed, and the output is **byte-identical** to
  `app/assets/catalog/ecoregions.json` (SHA-256 `2921cc4a…343f` for both).
  A second run gives the same bytes.
- **Wrong inputs**, each on a fresh copy of the tool and its inputs in QA's
  scratch folder (never the repository), with an existing output file that
  must stay unchanged when the build refuses:

| Input | Result |
| --- | --- |
| A range 16.7 changed to 16.8 | exit 1, "Exhibit 3 has no row …", not written |
| The WMPA/ES values instead of the standard ones (High Plains 16.7, 25) | exit 1, not written |
| `min` and `max` swapped (Trans Pecos 100, 33.3) | exit 1, not written |
| A `min` cut to a suffix of the real one (14.3 → 4.3) | exit 1, not written |
| A `max` that isn't a number | exit 255 (an uncaught `FormatException` with a stack trace), not written |
| An Exhibit 3 row the PDF doesn't have | exit 1, not in the text and unmapped, not written |
| An Exhibit 3 region left unmapped | exit 1, not written |
| An ecoregion mapped to a region Exhibit 3 lacks | exit 1, not written |
| A name that isn't in the PDF's text ("Hill Country") | exit 1, not written |
| An unknown name source | exit 1, not written |
| A duplicate key, or a key with a capital and a hyphen | exit 1, the parser's message, not written |
| Two ranges without a part each, or one range with a part | exit 1, the parser's message, not written |
| An empty text file, or no `96-354.txt` in the folder | exit 1 (every row and name listed), or exit 66 |
| No `--retrieved-on`; `--retrieved-on=2026-13-45`; retrieved after updated; `--updated=2026-02-30` | exit 64 with the usage line; exit 1 for the dates (the parser's message) |
| A `part` that isn't one of AC3's four ("in the west") | **exit 0, written** |
| A region mapped to two ecoregions (Rolling Plains also under High Plains, with free-text parts) | **exit 0, written** |
| A region name cut short at its start ("Texas Plains" for "South Texas Plains", in both CSVs) | **exit 0, written**: the text check matches "South Texas Plains 25 50" because the pattern isn't anchored before the region |

  So the build refuses 20 of these 23 wrong inputs. The other three would
  write a file the bundled tests refuse (`S02-2 AC3: …` compares every
  region and part with Q79's table, and QA's AC3 tests compare them with
  Exhibit 3 and AC3's four parts), so CI would catch them. Observation 33
  suggests closing them in the script.

## Round 4: S02-6 re-check (AC6–AC8 and AC12 rewritten, D02-8 fixed)

At `ad888db` (the code is `33374c1`'s and `3a94190`'s). Read
`property_location.dart`, `ecoregion_field.dart` and `county_field.dart`:
`pickCounty(county)` no longer takes the county's ecoregions and keeps the
ecoregion; `ecoregionHelper` returns only AC9's `Saved as "…"`; the chips,
the several-ecoregions note, "Suggested for" and "Not one of" are gone; the
county field no longer reads the ecoregion data; `matchEcoregionText` takes
the data's name for a key the data has (D02-8). QA's new tests use the real
`ecoregions.json`, read from disk and parsed as a fixture.

| AC | Evidence | Result |
| --- | --- | --- |
| 6 | The developer's `S02-6 AC6` test (fixture, now in the file's order, the same list after a county is picked). QA, with the bundled file: `QA S02-6 AC6: on the form, with the bundled ecoregions.json, Ecoregion lists "Not set" then the 10 names in file order, recheck names included; choosing one stores its name and key` (the dropdown's items and the open menu; "Trans Pecos" saved with `trans_pecos`) and `QA S02-6 AC6: on the property step, the same 11 entries; "Gulf Prairies and Marshes" is stored by Next, and "Not set" clears it again` (after Back). Round 2's `QA S02-6 AC6: choosing "Not set" clears the name and the key` passes. | PASS |
| 7 | The developer's rewritten `S02-6 AC7` tests and new unit tests. QA, with the bundled file plus a county list the app must ignore (Llano in Edwards Plateau, Travis in Edwards Plateau and Blackland Prairie, Loving in none): `QA S02-6 AC6 AC7 AC8: on the form, …` and `… on the property step, with a county list added to the bundled data, picking Llano, then Travis, then Loving, then clearing the county keeps the list, the chosen ecoregion, and shows no suggestion, chip or comparison` (with nothing chosen, Llano's single ecoregion isn't suggested; Trans Pecos and then Blackland Prairie stay through every pick and the clear; no "Suggested for", "spans more than one ecoregion", "Not one of", "Saved as", chip; the list stays the 11 entries; Save and Next store Llano County, 48299 and Blackland Prairie). QA's round 2 AC7 tests, changed by the developer, pass (review below). | PASS |
| 8 | The developer's rewritten `S02-6 AC8` test. QA: the two AC6 AC7 AC8 tests above (no comparing helper for any county and ecoregion) and round 2's changed `QA S02-6 AC8: Llano County with Blackland Prairies chosen shows no helper comparing them, and saves it`. | PASS |
| 12 | Needs a phone in airplane mode. `countyDirectoryProvider` and `ecoregionDataProvider` read only bundled assets (read), the county field no longer reads the ecoregion data, and no widget test reaches the network. Steps are in "Owner's device checklist for S02-6 AC12" (updated for the full list). | Needs device |

**D02-8 re-check: closed.** `QA S02-6 D02-8: with the bundled file, a saved
key whose name was TPWD's spelling shows and saves the file's name; a key
with no name gets it too` ("Trans-Pecos" with `trans_pecos` shows and saves
"Trans Pecos", with no helper; a key with no name saves "Pineywoods") and
`QA S02-6 D02-8: once the names are re-checked (a file that renames
trans_pecos "Trans-Pecos"), the step shows and Next saves the new name, and
Review shows it` (the case Q79 expects: the key stays, the name changes).
The developer's three D02-8 tests and round 3's
`ecoregion_defects_recheck_qa_test.dart` pass. A key the data lacks still
behaves as D02-5 (round 3's tests pass).

Also: `QA S02-6 AC9: with the bundled file, Sprint 1 text "  BLACKLAND
PRAIRIE " is selected; other wordings ("Trans-Pecos", "Blackland
Prairies") show "Saved as" and Save keeps them` (observation 35).

**QA's earlier tests changed by the developer.** QA read `git diff 3f4f226
ad888db -- app/test/features/properties/location_pickers_qa_test.dart`.
Each change is commented in the file and follows the rewritten criteria:

- The two AC7 tests now check that picking Llano, Travis and Loving keeps
  the ecoregion (chosen in the dropdown instead of by a chip) with no
  helper, note or chip. They still pick the same counties in sequence.
- The AC8 test checks that "Not one of" and "Suggested for" never show,
  and still saves Blackland Prairies for Llano County.
- The AC9 "picking a county" test now expects the unmatched Sprint 1 text
  and its helper to stay, and Save to keep "Hill Country" with no key,
  which is AC9 under the new AC7.
- The AC3 step test and the AC11 step test check that there are no chips;
  AC11 still runs both guidelines in both themes.
- The four tests that used the real provider with no `ecoregions.json` now
  override the provider with a load error, since the file exists. Their
  checks are unchanged, so AC10's failed state and D02-4's contrast are
  still tested.
- No assertion was weakened beyond what the new criteria remove.

Two other QA files were changed for S02-10 and S02-8 (reviewed under those
stories).

## Round 4: S02-7 re-check (D02-6, D02-7)

At `ad888db`. Only the two failed criteria were re-checked; the others
stay as round 3 found them, and their tests pass in the full run.

| AC | Evidence | Result |
| --- | --- | --- |
| 5 | **D02-6 closed.** Read: `revalidateDependent` in `form_validation.dart` checks the end year again only when it has text, the user has changed it, or it already shows an error; the start year's `onChanged` and `_setOngoing` use it. Round 3's `QA S02-7 AC5 D02-6: with "Ongoing plan" off and the end year still empty, typing the start year leaves the untouched end year quiet` is un-skipped (`git diff 3f4f226 ad888db` removes only its `skip`) and passes, as do the developer's two D02-6 tests. New: `QA S02-7 D02-6 re-check: "Ongoing plan" off, on and off again, the end year tapped but not typed, and the start year typed: the empty end year stays quiet until Next` (five start years typed one after another, the switch toggled twice more; Next shows "Enter the plan's end year" and stays on step 2; with "Ongoing plan" on again Next stores an ongoing plan) and `QA S02-7 AC6 (D02-6 re-check): a saved end year is reached already, so it follows the start year as the user types it, both ways` (2026 end year: start 2027 shows "End year can't be before the start year", 2026 clears it; an empty or out-of-range start year compares nothing). | PASS |
| 11 | **D02-7 closed.** The table now has rows for the practice editor's "Window starts", "Window ends" and "Frequency" and unplanned "Log work"'s "Activity", each "Neither: can't hold an invalid value (D02-7)". QA compared them with the code: the window starts from the catalog's default or Jan–Dec (`TimingWindow.yearRound`) for a custom practice, the frequency from the catalog's or "Once", and the activity from the one chosen (`widget.activity`), each changeable, as the rows say (`practice_editor_screen.dart`, `entry_form_screen.dart`; S01-9 AC3/AC4 and S01-11 AC11 tests). A new inventory of `app/lib/features/` (`grep` for `TextFormField`, `TextField`, `DropdownButton`, `DropdownButtonFormField`, `SwitchListTile`, `CheckboxListTile`, `Checkbox`, `Switch`, `showDatePicker`) finds the same inputs as round 3, plus nothing new from S02-8, S02-10 or S02-11 (the file pickers and the file menu hold no typed value). Every input field is now in the table. The "Date range" switch is still only implied by the End date rows, as round 3 noted; not counted. | PASS |

The table's "Blocks / Advises" column marks rows that S02-19 and S02-8
change into advice. Those changes aren't built: the app still blocks with
round 3's messages (e.g. "Enter a year between 1990 and 2027", "Wildlife
acres can't be more than total acres", "Enter the total acres"), which is
right for what is built. S02-19 and S02-8's rework are verified against the
column. **S02-7 is Done.**

## Round 4: S02-8 Wildlife acres: the minimum range note (AC5–AC8)

At `ad888db` (the code is `33374c1`'s). Only AC5–AC8 were checked. AC1–AC4
were rewritten on 2026-11-30 as cautions under NFR-15 and are reworked with
S02-19, so they were not checked (observation 36 notes what the code does
today). Read: `minimumAcreageNotice` and its constants in
`property_input.dart`, `acreage_notice.dart`, and the wiring in
`property_form_screen.dart` and `property_step.dart` (the notice is Wildlife
acres' `InputDecoration.helper`, rebuilt on each keystroke and when the
ecoregion changes; nothing in it can be tapped).

| AC | Evidence | Result |
| --- | --- | --- |
| 5 | The developer's unit tests in `test/core/domain/acreage_test.dart` (AC5's fixture, the shared labels' texts embedded, never a county or one number). QA, with the bundled data, in `test/core/domain/minimum_acreage_note_qa_test.dart`: `QA S02-8 AC5: with the bundled ecoregions.json, every ecoregion's note (below the top) and helper (at or above it) are the shared labels' texts` (all ten, the range sentences written out by QA, at 0.01, 1, the bottom of the range and 0.01 under the top for the note, and the top, 0.01 over, 1,000 and 10,000,000 for the helper; the two split sentences word for word), `… with no ecoregion, or a key the data doesn't have, below 100 acres the explanation and "Set the ecoregion…"; at 100 or more nothing`, `… an ecoregion with no range gives the explanation and "Check with your appraisal district…" below the file's highest max, and nothing at it; a file with no ranges gives nothing` (with Trans Pecos's range removed the top becomes 50), `… empty or invalid wildlife acres give nothing; …` ("", spaces, ",", "0", "0.00", "-0", "-5", "abc", "12.345", "10,000,000.01", "1e3", "+5", full-width "５", "Infinity", "NaN", "1.2.3"; " 10 ", ".5", "16." and "1,000" are read) and `… no text names a county, says what the minimum "is", or gives a number outside a "between … and … acres" range` (and nothing asks a question; only the kinds helper and note exist; the constants equal the shared labels). | PASS |
| 6 | The developer's two `S02-8 AC6` tests (form and step, fixture: the note with `Icons.info_outline` in `onSurfaceVariant`, no `Icons.warning_amber`, no error, no button, checkbox, switch or icon button; "20" gives the helper; 10 stored). QA: `QA S02-8 AC6: on the property step, with the bundled data and Blackland Prairie chosen, the note follows each keystroke without leaving the field; Next stores 10` (16 keystrokes up and down across 16.7, with the field focused throughout: the note and its icon below 16.7, the helper alone at and above it, nothing when empty; never the caution icon). | PASS |
| 7 | The developer's `S02-8 AC7` test (form, fixture). QA: `QA S02-8 AC7: on the property step, changing the ecoregion reworks the note without retyping, "Not set" gives the explanation alone, and the county (even with a county list in the data) changes nothing` (30 acres through Blackland Prairie's helper, Edwards Plateau's, Trans Pecos's and Gulf Prairies and Marshes's notes, "Not set" and back, the typed text unchanged; picking Llano, Travis and Loving and clearing the county leave the note as it was; 150 acres with "Not set" gives nothing, and Trans Pecos then its helper) and `QA S02-8 AC7: unmatched Sprint 1 text and a key the data doesn't have count as no ecoregion; choosing one from the list then gives its range` ("Hill Country" and `llano_uplift` give "Set the ecoregion to see its range."; Pineywoods then gives its note). | PASS |
| 8 | The developer's AC8 tests (Edwards Plateau, fixture: contrast in both themes; full text at 360 × 640). With the real data the longest note is Gulf Prairies and Marshes's, so QA ran it: `QA S02-8 AC8: the longest real note (Gulf Prairies and Marshes) on a 360 × 640 screen …` and `… on a 320 × 640 screen shows in full, wrapped, with no ellipsis or overflow, and passes the contrast guideline` in light and dark (four tests: no `maxLines`, no ellipsis, `didExceedMaxLines` false, inside the screen's width, no exception, `onSurfaceVariant`, `textContrastGuideline`). | PASS |

**QA's earlier test changed by the developer.** `properties_qa_test.dart`:

- `QA S01-7 AC3: wildlife acres alone, with no total, save` became `QA
  S01-7 AC3 (S02-8): wildlife acres alone, with no total, don't save`,
  expecting "Enter the total acres" and nothing saved. That was S02-8's
  rule when it was built, but AC2–AC4 now say Save works with a caution
  (PLN-14, NFR-15), so the NFR-15 rework must turn this test back into
  "save, with the caution" (observation 36).
- The AC9 edit test gained a `pumpAndSettle` before scrolling to "Remove
  owner". That is test timing only; its assertions are unchanged.

**S02-8 stays In progress:** AC5–AC8 pass; AC1–AC4 are checked after the
NFR-15 rework.

## Round 4: S02-10 Plan documents: more types, and several files in one list

At `ad888db` (the code is `3a94190`'s). Read `plan_document.dart`,
`plan_file_picker.dart`, `plan_import_service.dart`, `document_store.dart`,
`attach_step.dart`, `plan_files.dart`, `import_wizard_screen.dart`,
`wizard_layout.dart`, `review_step.dart` and `mappers.dart`. The picker
calls are file_picker 13.4.1's `FilePicker.pickFiles` (several files, an
empty list when cancelled) and `FilePicker.pickFile` (one), both with
`FileType.custom` and the extensions (QA read the package's source). Where
S02-11 replaces part of a criterion here (AC2's text, AC4's image rule and
the message's ending), S02-11's wording is checked.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-10 AC1: each extension, in any case, gives its kind, MIME type and type name` (all 13 extensions, upper case too), `S02-10 AC1: other types, no extension and a bare extension give null` ("Plan.pages", "Plan.xlsx", "Plan.zip", "Plan.gif", "Plan", "Plan.", ".pdf", and WebP, BMP, WPS and "plan.pdf.zip") and `S02-10 AC1: a stored file's type comes from its name, or else its MIME type`. QA read `planFileTypes`: the table word for word (HEIF is "HEIC", as AC1 says). | PASS |
| 2 | `S02-10 AC2: with nothing attached, step 1 offers "Choose documents" and "Continue without a document", and the picker asks for the six document extensions and several files` (the text is S02-11 AC1's, which replaces AC2's). | PASS |
| 3 | `S02-10 AC3: four documents in one pick each get a row "Document · <size>" with "File options", in the picker's order; a row opens its own file; "Add documents" adds after the last` (copies at `documents/<propertyId>/<documentId>.<lowercase extension>`, `planSource` rows with AC1's MIME types, no "Open" button) and the service test `S02-10 AC3: four documents in one pick are copied …`. | PASS |
| 4 | `S02-10 AC4: a pick with a file AC1 doesn't know names the first one and stores nothing from that pick` and the service test. QA: `QA S02-10 AC4: a name that is empty or has no known type once cleaned is refused by its cleaned name, and the whole pick is refused` ("Unnamed file", "..", "Plan.pdf.", a division slash and a full-width dot before "pdf"; the valid file in the same pick isn't stored or copied). | PASS |
| 5 | Unit: the developer's seven `checkAttachmentLimits` tests (50,000,000 accepted, 50,000,001 named; exactly 100 and 300,000,000 accepted; the order of the checks; an unknown size) and seven service tests (before copying; with no size, a wrong size and a real store that stops a copy past 50 MB and leaves no partial file; Replace leaves the old file out). Widget: `S02-10 AC5: a file over 50 MB, more than 100 files and more than 300 MB each show their message and attach nothing`. QA: `QA S02-10 AC5: a picker that under-reports passes the first check, but copies measuring past 300 MB are refused and every copy of the pick deleted; exactly 300,000,000 measured is accepted` (the stored size is the measured one), `… a negative or missing size from the picker passes the first check; the measured copy decides` (a copy measuring 50,000,001 bytes gets the 50 MB message naming it), `… with exactly 300,000,000 bytes attached, a Replace one byte larger is refused and keeps the old file in its place; the same size is accepted` and `… a Replace over 50 MB is refused with the file's name, even at 100 files`. | PASS |
| 6 | `S02-10 AC6: "File options" has "Replace" and "Remove"; Replace picks one document into that row's place` and `… Remove asks first, then removes the file and its copy; the others keep their order; removing the last file shows the empty state`, plus the service tests. QA: `QA S02-10 AC6 S02-11 AC4 S02-10 AC8: Cancel in "Remove …?", "Remove all 2 files?" and "Discard this plan import?" changes nothing; one file has no "Remove all"` (the dialog's exact title and text; after one Remove, no "Remove all" and no handle) and `QA S02-10 AC6: Replace keeps the first and the last row's place, and a photo can replace a document and a document a photo, each stored as its own kind`. | PASS |
| 7 | `S02-10 AC7: with no app for a file, the message names its type, and only the tapped file is opened` (RTF). QA: `QA S02-10 AC7 S02-11 AC8: with no app, the message names each type, each file opens alone with its MIME type, a Sprint 1 file without an extension uses its MIME type, and an unknown one says "this file"` (all 13 extensions: PDF, Word twice, OpenDocument text, RTF, text, JPEG twice, PNG, HEIC twice, TIFF twice; one call per tap, with that file's path and MIME type; a Sprint 1 row "Plan" with `application/pdf` says "PDF files" and shows as a document; "Notes" with `application/octet-stream` says "No app on this phone can open this file. Install one from the Play Store and try again."). | PASS |
| 8 | `S02-10 AC8: the discard dialog counts $count attached files, and Discard deletes every file's link, row and copy` (0, 1 and 4), the unit test of `discardImportMessage`, and the service test. QA: the Cancel test above (2 files), `QA S02-11 AC6: … Discard then counts 100 files` and `QA S02-10 AC8 and S02-11 AC10: discarding a draft with 100 documents and photos deletes every link, row and copy`. | PASS |
| 9 | `S02-10 AC9: with several files, "View plan document" lists them in a "Plan files" sheet and opens the one tapped; Review shows "4 documents"` and `… with one file, "View plan document" opens it directly, and Review shows its name`. QA: `QA S02-10 AC9 S02-11 AC8: on steps 2 to 5, "View plan document" lists the files in order; a tap outside closes the sheet and opens nothing; step 1 has no such action; one file opens directly` and `QA S01-9 AC13 S02-10 AC9: Review shows a cleaned 255-character document name in full at 320 dp`. | PASS |
| 10 | Needs a phone with real DOC, DOCX, ODT, RTF and TXT files and the apps that open them. The fake opener tests cover the app's side. Steps are in "Owner's device checklist for S02-10 AC10 and S02-11 AC13". | Needs device |

**Untrusted names** (the handoff's design; no criterion of its own). QA
probed `planFileName` and ran the service and the screens:

- Folders are dropped (`/` and `\`, including `../../../data/data/…` and
  `C:\Users\…`), and the copy's path is always
  `documents/<propertyId>/<documentId>.<extension>`, never the name:
  `QA S02-10: folders, control and bidi characters are dropped from the
  stored name, and the copy's path is only the document id and the
  extension`.
- C0 and C1 controls (NUL, BEL, newline, tab, NEL, CSI) and the bidi
  embeddings, overrides, isolates and marks U+200E, U+200F, U+202A–U+202E
  and U+2066–U+2069 are removed, so "Plan\u202Efdp.txt" is shown and stored
  as "Planfdp.txt", a text file. Padding (including no-break and
  ideographic spaces and a byte order mark) is trimmed.
- Kept: U+061C (Arabic letter mark, also a bidi mark), U+2028 and U+2029
  (line and paragraph separators), U+200B and U+FFFE. None can reorder
  letters, so none can make one extension look like another, and the type
  always comes from the cleaned name (observation 37).
- Over 255 characters (counted as the user sees them, so 300 deer emoji
  count 300), a name is shortened in the middle to 255, keeping an
  extension of up to 5 letters: `QA S02-10: names over 255 characters are
  kept as 255, with their extension; 255 exactly and emoji names are
  counted as the user sees them`. On screen, `QA S02-10: untrusted names show
  cleaned and wrap without overflow at 320 dp, on step 1 and in the "Plan
  files" sheet` (a picked path with an RLO, a 283-character name with
  spaces and a 304-character name with none) and the Review test above.

**QA's earlier tests changed by the developer** (`git diff 3f4f226 ad888db`):
`import_wizard_qa_test.dart`, `plan_import_service_qa_test.dart`,
`plan_document_repository_qa_test.dart` and `end_to_end_qa_test.dart`. The
labels follow AC2 and AC3 ("Choose documents", "Document · 2.4 MB", tapping
the row instead of "Open"), and the "attach again to replace" steps now call
`replaceFile` or the menu's "Replace", since attaching appends (AC3). Each
test's assertions are unchanged and still check what its Sprint 1 or S02-5
criterion needs.

## Round 4: S02-11 Photos or scans of a plan's pages, in one list

At `ad888db` (the code is `3a94190`'s, shared with S02-10).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-11 AC1: with nothing attached, step 1 has "Choose page photos" and the new text; the photo picker offers the image extensions and several files` and the unit test of `planFileExtensions`. | PASS |
| 2 | `S02-11 AC2: photos added after a PDF are copied and linked at positions 2 to 4 and show as four rows in that order` ("Document · 2.4 MB", "Page photo · 2.1 MB", the three buttons, a photo's row opens that photo) and the service test. | PASS |
| 3 | The developer's three AC3 widget tests (the menu's moves, moves across kinds saved 1 to n; a drag upwards by the handle; one file has no moves or handle, and a photo's Replace opens the photo picker for one file) and the service test. QA: `QA S02-11 AC3: "Move down" on the first row, "Move up" on the last, and dragging the first row below the last each save positions 1 to n at once` and `QA S02-11 AC3: first to last and back, a move to its own place, and positions 0 and n+1 (refused with a RangeError, nothing changed)`. | PASS |
| 4 | `S02-11 AC4: "Remove all" asks "Remove all 4 files?", then removes documents and photos alike and shows the empty state` and `… removing one of the four keeps the other three in order at positions 1 to 3`. QA: the Cancel test under S02-10 (also "Remove all 2 files?"). | PASS |
| 5 | `S02-11 AC5: "Add documents" after the four puts Amendment.docx fifth` and the service test. | PASS |
| 6 | The developer's unit tests (`… a pick that makes a PDF and 99 photos (100 files) is accepted, and one more photo gives the count message`, which tests the corrected example, the byte example as written, a photo over 50 MB) and widget test (the 50 MB message for a photo). QA, on the corrected example (a PDF and 98 photos attached): `QA S02-11 AC6: with a PDF and 98 photos attached, a pick of 1 photo is accepted (100 files, positions 1 to 100)`, `… a pick of 2 gives the 100-files message and attaches and copies neither` (two documents are refused the same way) and, on screen, `QA S02-11 AC6: with a PDF and 98 photos attached, "Add page photos" picking 2 shows the 100-files message and attaches neither; picking 1 is accepted, and Discard then counts 100 files`. | PASS |
| 7 | `S02-11 AC7: a photo picked through "Add documents" and a document through "Add page photos" are each attached as their kind; an unknown file rejects the pick` and the service test; the message's ending is in `S02-10 AC4 and S02-11 AC7: …` (unit) and QA's AC4 test. | PASS |
| 8 | `S02-11 AC8: the "Plan files" sheet lists the document and photos in order; a photo opens with its MIME type, or names HEIC when no app can` and `… with exactly one file, a photo, "View plan document" opens it directly`. QA: the steps 2 to 5 test and the every-type test under S02-10. | PASS |
| 9 | `S02-11 AC9: Review's "Plan document" counts documents and page photos` (the four labels) and the unit test. QA: `QA S02-11 AC9: the "Plan document" label at 100 files and with one kind only` ("1 document and 99 page photos", "100 page photos", "100 documents", documents counted first when photos come first). | PASS |
| 10 | `S02-11 AC10: discarding with the four files says "The 4 attached files …" and deletes every link, row and copy`. QA: the 100-file discard test. | PASS |
| 11 | The developer's seven `S02-11 AC11` service tests: a trigger fails the link, the store fails a copy, and Replace, move, Remove and Remove all each fail partway; every time nothing changes and the pick's copies are deleted; in an edit draft, a removed or replaced file another version links is only unlinked. Read: each service call is one `db.transaction`, copies are deleted after the commit, and the limits are checked again inside the transaction with the measured sizes. QA's measured-size and Replace tests above also show a refused pick or Replace changes nothing. | PASS |
| 12 | `S02-11 AC12: step 1 with a PDF and 3 page photos meets the tap-target and text-contrast guidelines` (light and dark; the handles and the menu buttons are 48 dp). | PASS |
| 13 | Needs a phone: the camera app, the system picker and a force-stop. Steps are in "Owner's device checklist for S02-10 AC10 and S02-11 AC13". | Needs device |

Also checked: while a pick is still being copied, nothing else can start.
`QA S02-10 S02-11: while a pick is being copied, the add buttons, Remove
all, Next and each row's menu and handle are disabled, so no second action
starts` (a pick whose bytes arrive only when the test sends them; a tap on
"Add documents" meanwhile opens no picker; afterwards everything is
enabled and the photo shows "Page photo · 2.1 MB").

## Round 5: S02-19 Rules advise with a source, never block (batch 1: AC1–AC9)

At `df3983a` (the code is `5723ace`'s). Only batch 1 was checked, as
agreed: AC10–AC12 and AC17–AC20 are batch 2, and AC13–AC16 were removed by
the owner's refinement. Read: `references.json`, `references.dart`,
`references_provider.dart`, `advice.dart`, `advice_view.dart`,
`notice_banner.dart`, `coverage_banner.dart`, `coverage.dart`,
`three_of_seven.dart`, `three_of_seven_card.dart`, `plan_dashboard.dart`,
`acreage_notice.dart`, `property_input.dart`, `practice_input.dart` and the
practice editor's `_CatalogWindowAdvice`, plus `TestApp`'s new
`references:` parameter.

QA read the sources this round (comptroller.texas.gov answered, HTTP 200).
96-354 was saved in its own new folder in QA's scratch space, outside the
repository, and read with `pdfinfo`, `pdftotext` and `pdftoppm` only
(SHA-256 `eea2f54f…c645`, 3,366,195 bytes, 26 pages, "July 2023" on the
cover, PDF Author "Texas Comptroller of Public Accounts"):

- The cover reads "Guidelines for Qualification of Agricultural Land in
  Wildlife Management Use", and the back cover "PUBLICATION #96-354".
- PDF page 4, rendered as an image and read, has the printed page number 2
  in its footer ("2 TEXAS COMPTROLLER OF PUBLIC ACCOUNTS"; PDF page 3 is
  printed 1, page 2 is "i"). Its left column reads: "Tax Code Section
  23.51(7) defines wildlife management as: Actively using land that at the
  time the wildlife management use began was appraised as qualified
  open-space land under this subchapter or as qualified timberland under
  Subchapter E in at least three of the following ways to propagate a
  sustaining breeding, migrating or wintering population of indigenous wild
  animals for human use, including food, medicine or recreation:", then
  the seven practices (habitat control; erosion control; predator control;
  providing supplemental supplies of water; providing supplemental supplies
  of food; providing shelters; and making of census counts to determine
  population). This is the handoff's quote, word for word.
- PDF page 6 (printed 4) also says: "Under the law, a property owner must
  perform at least three of seven listed wildlife management practices on
  the land. A property owner may qualify by doing more than three but may
  not engage in fewer than three of the practices." (the handoff's second
  quote).
- `https://comptroller.texas.gov/taxes/property-tax/county-directory/`:
  its `<title>` and `<h1>` are both "Local Property Appraisal and Tax
  Information", and the page names the Texas Comptroller of Public
  Accounts.
- `…/96-354.pdf#page=4` answers HTTP 200 (the fragment isn't sent). In a
  PDF viewer that follows Adobe's open parameters, `#page=4` is the fourth
  physical page, which is printed page 2. Whether a phone's browser or PDF
  app honours it is a device question (observation 41).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unit: the developer's nine tests in `test/core/catalog/references_test.dart` (bundled file, every field, 150/151 characters, a bad field names the id, a missing or malformed id names the index, unique ids, version, `updated` and list). QA, in `test/core/catalog/references_qa_test.dart`: `QA S02-19 AC1 AC6: the bundled file holds exactly the three references QA checked on their sources, in this order, each retrieved on 2026-11-30` (each id, title, url, publisher and date written out from QA's reading above), `QA S02-19 AC1: every id the app cites resolves, and the list and lookups can't be changed by a caller`, and six edge tests: `retrievedOn` on the `updated` day, on Feb 29 2028 and on Dec 31 with the file updated Jan 1, against Feb 29 2027, Nov 31, month 00, a time, a short date, a padded date and a later date; urls with `%20`, a port and a `#page` accepted, against `HTTPS://`, leading or trailing spaces, a tab, a newline, a no-break space, `https:` without `//`, `https://` alone, `ftp:`, `javascript:` and empty; ids `a`, `x__y` and `tax_code_23_51_7` accepted, against a trailing newline, `é`, a leading `_`, a space, a capital and empty (each naming the index); titles and publishers of spaces only or with a newline or tab around them refused, and a 150-character title with `§` and `é` accepted; null and non-object entries naming their index, version `"1"`, 0, 2, 1.5 and null refused, an empty list parsing to no references; a repeated id refused even when the copies differ. `comptroller_county_directory` is S02-1's source; S02-2's (96-354) is `comptroller_96_354`. Lengths are counted in code points (observation 40). | PASS |
| 2 | Widget: the developer's `S02-19 AC2: referencesProvider loads the bundled file through rootBundle` and `… a malformed asset gives AsyncError at once, without retries` (one asset request after 30 s), and the harness tests with the file loading, failed, and an unknown id (text, no link, no exception). Read: `retry: (_, _) => null`, and riverpod 3's `AsyncValue.value` is null on an error, so `AdviceView` and `ReferenceLink` never rethrow. QA on Home: `QA S02-19 AC2 AC5 AC7: with the references still loading, Home shows the card's counts and status, and both Recommendations with their label and text, with no link and no error` and `… with the references failed, …` (no `TextButton`, no "Source:" or "Based on:" anywhere, no exception). | PASS |
| 3 | Widget: the developer's harness tests (sourced with "Source: <title>", a Recommendation's label before its text with "Based on: <title>" only with a reference, a note with the info icon and text only, the error level's icon and tone, a link opening through `openLink` with the offline message and "Copy link", a link given with the advice). QA: `QA S02-19 AC3: in both placements a Recommendation reads label, text, then "Based on"; sourced advice reads text, then "Source"; a note in a banner is the info tone with no label or link` (top-to-bottom order, the link aligned with the text, the bold label in the text's color), and, through the real `BrowserLinkOpener` on `TestApp`'s fake network check and launcher, `QA S02-19 AC5 AC3: the card's link opens 96-354 at #page=4 in an external app through the real opener; offline it launches nothing, shows S02-4's message, and "Copy link" copies the URL with its #page part`. | PASS |
| 4 | Widget: the developer's `S02-19 AC4` harness tests (no close button, `IconButton` or `CloseButton`, four links each at least 48 dp; banner colors per level, the helper style for info and the caution box for caution under a field; long advice wrapping in full at 320 dp; every kind and level against both guidelines in both themes) and the "Next" and "Save plan" checks in `advice_sources_test.dart`. QA on the app's screens, light and dark: `QA S02-19 AC4: Home with the caution coverage banner, the on-track warning and the card's link, then with the error banner, passes the tap-target and contrast guidelines` (every link at least 48 dp; no `Dismissible` above any advice), `QA S02-19 AC4: step 3 with the error banner and Review with the caution one pass both guidelines`, `QA S02-19 AC4 AC8: on a 320 dp form` and `… 360 dp form, the longest real note's source link wraps in full under it, is at least 48 dp tall, and passes both guidelines; Save stays enabled`, `QA S02-19 AC4 AC9: the practice editor with the catalog window Recommendation passes both guidelines; Save stays enabled`, and `QA S02-19 AC4: on a 320 dp Home, the card's, the coverage banner's and the on-track warning's links wrap in full inside the screen, each at least 48 dp tall` (each 117-character title on several lines). Next stays enabled with 0 to 4 activities on step 3 (AC7 row). | PASS |
| 5 | Widget: the developer's `S02-19 AC5 (S01-10 AC2)` test (the link under the status line and above the activity rows, "2 of 7", "Not met yet, 1 more needed", opening the rule). QA: the real-opener test in AC3's row (the link launches `…/96-354.pdf#page=4` with `LaunchMode.externalApplication`; offline it launches nothing; "Copy link" copies the URL with `#page=4`; the counts are unchanged afterwards) and `QA S02-19 AC5: the link shows under each status line: "Minimum met" this year and "Minimum not met" in a past year`. S01-10 AC2's own tests pass unchanged. | PASS |
| 6 | Unit: the developer's `S02-19 AC6` test and QA's `QA S02-19 AC6: the rule's link is 96-354 itself opened at PDF page 4 (printed page 2), and every link is https on comptroller.texas.gov` (fragment `page=4`, the same URL as `comptroller_96_354` without it, no user info or port, the title ending "96-354, p. 2)"). Manual, Needs network (done): QA's reading of 96-354 above. Printed page 2 is PDF page 4, it quotes Tax Code §23.51(7) "in at least three of the following ways", and the link opens that page in a viewer that honours `#page`. The title "Tax Code §23.51(7): at least three of the seven wildlife management practices (Comptroller's guidelines 96-354, p. 2)" names the rule as 96-354 states it. Q88's assumption holds. | PASS |
| 7 | Unit: the developer's `S02-19 AC7` tests (0 to 4 activities; the on-track advice on Oct 1 and not on Sep 30). Widget: the developer's step 3 (3, then 2), Review (2) and Home (3, and the on-track warning) tests. QA: `QA S02-19 AC7: on step 3, ticking 0 to 4 activities: 0, 1 and 2 give the error-level Recommendation, exactly 3 the caution one, 4 none; Next is never disabled` (each count's text from S01-5 AC9 and AC10, icon, box color, label and link; back to 3 after 4), `… on Home, 3 practices under 2 activities (activities are counted) give the error-level Recommendation, and its link opens the rule`, `… on Review, exactly 3 activities give the caution Recommendation, and "Save plan" saves version 1`, `… on 2026-09-30 the on-track warning is absent`, `… on 2026-10-01` and `… on 2026-12-31 the on-track warning is a caution Recommendation "Based on" the rule, in the caution colors and never the error ones` (`Icons.warning_amber`, no `Icons.schedule` or `Icons.error_outline`, `tertiaryContainer` and `onTertiaryContainer`), and `… in November, three activities on track, or a past year, give no on-track warning`. The on-track text is still Sprint 1's "3 months left" (S02-17 isn't built). The Plan screen doesn't exist yet: S02-13 reuses `CoverageBanner`, and this part is checked with S02-13. | PASS |
| 8 | Unit: the developer's `S02-19 AC8` test (the note is sourced advice citing `comptroller_96_354`; the helper isn't advice). Widget: the developer's form and step tests (fixture data). QA: `QA S02-19 AC8: with the bundled ecoregions, the range note and the no-ecoregion note each have the 96-354 link, which opens the whole PDF; the helper and no note have none` (texts unchanged and under the `acreage-notice` key; info icon, no label; 10, 20, "Not set" with 10, 100 and 99.99 acres; the link launches `…/96-354.pdf` with no fragment; Next stores 99.99), `QA S02-19 AC8: an ecoregion with no range gives the note ending "Check with your appraisal district…", also with the 96-354 link`, `QA S02-19 AC8 (S02-7 AC9): the target and amount warnings over total acres stay S02-7's FieldWarning, with no label or link, and save`, and `QA S02-8 AC2 (S02-19 AC8): with the minimum note showing, the limit's error replaces it while it shows, and the note and its source link come back once the total is raised`. The wildlife-acres checks are blocking errors (S02-8's rows below). | PASS |
| 9 | Unit: the developer's three `S02-19 AC9` tests (`catalogWindowAdvice`: the default window, a changed one, a custom practice, and the sourced form needing both a `tpwdRef` and a reference). Widget: the developer's three tests (Prescribed burning, Dec–Mar: the info Recommendation with no link under the preview, gone at Dec–Feb and back at Dec–Mar; Save stores 12–3; an existing catalog practice shows it and a custom one doesn't; with a `tpwdRef` and references it is "Source: <first reference's title>" and opens it). QA: `QA S02-19 AC9: for real catalog practices with year-round, wrapping (Aug–Feb, Dec–Mar) and in-year windows, the info Recommendation shows with no link until the start month changes` (Grazing management Jan–Dec, Brush management Aug–Feb, Prescribed burning Dec–Mar, Harvest records Nov–Jan, Game-camera survey Aug–Sep) and `QA S02-19 AC9: a saved practice whose catalog key the catalog no longer has, and any practice while the catalog has failed, show no advice and no error; saving works`. No practice in today's `practices.json` has a `tpwdRef` or references (S02-3 is in progress), so the app shows the Recommendation everywhere. A window changed back to the default shows it again (observation 42). | PASS |

**Earlier tests the developer changed for batch 1.** Each was read against
its criterion:

- `dashboard_test.dart`, both `S01-10 AC4` tests: the icon checks now look
  inside `CoverageBanner` instead of the whole screen. Needed: in November
  the on-track warning, now a caution, also shows `Icons.warning_amber`, so
  a whole-screen count would be 2. The 3- and 2-activity tests still find
  exactly one icon in the banner; the 4-activity test still finds no
  "This plan covers" text, no icon in the banner, and no
  `Icons.error_outline` anywhere. Not weakened.
- QA's `dashboard_qa_test.dart`, `QA S01-10 AC4: the coverage banner counts
  the practices of the shown year`: the same scoping, for the same reason.
  Its other checks (the banner text, "Not in plan" in 2026, no banner and
  "Not started" in 2025) are unchanged. Agreed.
- `acreage_test.dart` (`S02-8 AC6`): the old check passed
  `ButtonStyleButton` to `find.byType`, which matches the exact type only,
  so it could never see a `TextButton` or `FilledButton`. The new check
  finds any `ButtonStyleButton` by predicate and expects exactly one, the
  "Source: Guidelines for Qualification…" link. Stronger than before.
- QA's round 4 tests: none needed the "one link in the note" change. Neither
  `test/core/domain/minimum_acreage_note_qa_test.dart` nor
  `test/features/properties/minimum_acreage_note_qa_test.dart` checks for
  buttons in the note (round 4 relied on the developer's AC6 check for
  that). Both files are unchanged since round 4 and pass, including the AC8
  contrast tests at 320 and 360 dp, now with the link under the note. The
  developer changed no other QA file (`git diff 427d1e7 df3983a --
  app/test` lists only `dashboard_qa_test.dart` among QA's files).

**S02-19 stays In progress (batch 1 Done).** AC1–AC9 pass; batch 2 (AC10–AC12,
AC17–AC20) is next.

## Round 5: S02-8 Wildlife acres: AC1–AC4 as built (blocking)

At `df3983a`. Under NFR-15 as the owner refined it on 2026-11-30, the two
limit checks are data validations that block (PLN-14), and that is how
they were built (`33374c1`), so no code changed. Observation 36 is
resolved: the blocking behaviour is right, and `QA S01-7 AC3 (S02-8):
wildlife acres alone, with no total, don't save` is right as the developer
changed it. Read: `acreageErrors`, `wildlifeAcresError` and
`totalAcresRequiredMessage` in `property_input.dart`, and the wiring in
`property_form_screen.dart` and `property_step.dart` (each acreage field
validates through `acreageErrors` and re-validates the other on every
keystroke; the form's fields check themselves as the user types, S02-7
AC5).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unit: the developer's `S02-8 AC1: acreageErrors gives each field's error` (the table). QA, in `test/core/domain/acreage_limit_qa_test.dart`: `QA S02-8 AC1: the table as written in the backlog`, `… the limit is strict to the hundredth: equal in any format is fine, one hundredth more is not` ("1,250" against "1250", "1,250.00" and "1,250.01"; 800 against 799.99 and 800.01; 0.01 against 0.02; spaces around both; 10,000,000 against itself), `… "entered" means any text: a wildlife value that is itself wrong still needs a total, and both errors show` ("0", "-5", "abc", "1.005" and "10,000,000.01" with no total give "Enter the total acres" and their own error; blanks and lone commas are no value), `… a wrong total gets its own error and wildlife acres aren't compared with it` and `… wildlife acres' own errors come before the limit`. | PASS |
| 2 | Widget: the developer's `S02-8 AC2` test (edit form). QA, in `test/features/properties/acreage_limit_qa_test.dart`: `QA S02-8 AC2: on "Add property", 900 over 800 shows the error in the error color as the user types; the total moving above and below it clears and brings it back; an empty total is required; Save stores nothing until both are right` (1,000 clears it, 899.99 brings it back, 900 clears it, an empty total shows "Enter the total acres"; each error in `colorScheme.error` with no icon, label, link or advice in that field; Save twice stores nothing; 800 and 800 save), `QA S02-8 AC2: typing wildlife acres before the total shows "Enter the total acres" at once; clearing wildlife acres clears it`, and the AC8 interplay test (the error replaces the minimum note while it shows; Save stores nothing; raising the total brings the note and its link back). | PASS |
| 3 | Widget: the developer's `S02-8 AC3` test. QA: `QA S02-8 AC3: on the property step, both errors show as the user types, Next stays on the step and stores nothing while either shows, and equal acres advance` (wildlife alone, 40 under 50, and 1,250.01 over 1,250 each keep step 2 with the row's `updatedAt` unchanged; 1,250 and 1,250 go to step 3 and are stored) and `QA S02-8 AC3 AC4: on the property step, the same Sprint 1 property opens with no error; Next shows "Enter the total acres" and stays`. The edit wizard (S02-13) reuses `PropertyStep`; its part is checked with S02-13. | PASS |
| 4 | Widget: the developer's two `S02-8 AC4` tests (no error on opening; Save shows "Enter the total acres" and saves nothing; changing wildlife acres shows it at once). QA: `QA S02-8 AC4: a Sprint 1 property with 50 wildlife acres and no total: focusing the fields shows nothing; changing the total checks both at once; Save then stores the fixed values` (tapping Total acres, Wildlife acres and Name shows nothing; total 40 gives the wildlife error, an empty total its own; Save keeps `updatedAt`; total 50 saves 50 and 50). | PASS |

Also checked: the error and the minimum note never show together under
Wildlife acres. Flutter's `InputDecorator` shows the error instead of the
helper, so the note and its link come back only when the error clears
(QA's AC2 interplay test). Typing wildlife acres before the total shows
"Enter the total acres" under Total acres at once, before the user has
typed there; AC4's "until either field is changed" allows this, and PLN-14
asks for it as the user types (observation 44).

**S02-8 is Done:** AC1–AC4 pass in this round and AC5–AC8 passed in round 4.

## CI change `fed8c53` (`.github/workflows/ci.yml`)

Reviewed by reading the file and `git show fed8c53 -- .github/workflows/ci.yml`.
The `build` job is unchanged. The `release` job gets two steps before the
release action, and the action gets `name` and `body_path`.

| Check | Evidence | Result |
| --- | --- | --- |
| The checkout runs nothing and keeps no token | The new `actions/checkout@v4` step has `path: src`, `sparse-checkout: docs/releases` and `persist-credentials: false`, so the job's write token isn't written to `src/.git/config`, and no later step can push with it. The job still runs no repository code, pub package or build script. Its steps are, in order: `download-artifact`, `mv`, `checkout`, a shell step that tests whether a file exists and writes one output line, then the release action. The notes file is only read as text, as the release body. In the default cone mode, git also checks out the repository root's own files (`CLAUDE.md`, `.gitignore`) beside `docs/releases/`. Nothing runs them, so this is harmless; "only docs/releases" is true of the folders. | PASS |
| The tag can't inject code | The tag reaches the shell only as `"src/docs/releases/${GITHUB_REF_NAME}.md"`, an environment variable in double quotes, and `echo "path=$file" >> "$GITHUB_OUTPUT"`. Git ref names can't contain a space, a newline or another control character, so a tag can't add a second output line. `${{ github.ref_name }}` and `${{ steps.notes.outputs.path }}` appear only in `with:` inputs (`tag_name`, `name`, `body_path`, `files`), which are not shell. | PASS |
| The notes are used when present, and the release still works without them | When `docs/releases/<tag>.md` exists at the tagged commit, `path` is `src/docs/releases/<tag>.md`, relative to the workspace, where the action runs. When it doesn't, the step logs "No …; the release is published without notes." and sets no output, so `body_path` is empty. QA read the pinned action's source at `3bb12739…` (`src/util.ts`, `releaseBody`): an empty `body_path` falls back to `body`, which isn't set, and on an update an empty body keeps the existing one (`workflowBody \|\| existingReleaseBody` in `src/github.ts`). `docs/releases/v0.1.0.md` exists in `5d32b0f`. `download-artifact` writes `apk/` and checkout writes `src/`, so they don't overlap. | PASS |
| The first release with notes | Whether a tag run publishes the notes can only be seen on GitHub. The main session checks it at the next release (`v0.2.0`): both jobs green, a Release named for the tag, the APK attached and the description equal to `docs/releases/v0.2.0.md`. | Needs GitHub |

Notes (not defects):

- `v0.1.0` won't get its notes from this job. `git ls-remote --tags origin`
  shows `refs/tags/v0.1.0` at `5aad643`, which is older than `bfa01f8`
  (the notes) and `fed8c53` (this change). A tag run uses the workflow and
  files of the tagged commit, so re-running the `v0.1.0` run won't add
  them either. To show them on the existing `v0.1.0` Release, paste
  `docs/releases/v0.1.0.md` into it by hand. (The local `v0.1.0` is an
  annotated tag object, `cee1f86`; the remote one points straight at the
  commit. Both name `5aad643`.)
- The notes are read from the tagged commit, so they must be committed
  before the tag is pushed. CLAUDE.md's new release steps (notes, then
  merge, then the owner pushes the tag) do this.
- As noted in Sprint 1, `checkout@v4` and `download-artifact@v4` in the
  write job are on major tags, while the release action is pinned by SHA.
  `checkout` now runs in the write job too, with the write token available
  to it for the fetch. Pinning both by SHA would be consistent.

## S02-2 and S02-3: code review only

Round 4 note: S02-2 is verified in "Round 4: S02-2" above. The first two
points below were about round 1's county minimums (`minimumAcresFor`,
`verified`), which the owner's decisions removed (Q82, Q83); they no longer
apply. The `ecoregion_data_provider.dart` point was followed: AC9's test on
the bundled file uses `tester.runAsync`.

Not verified (both `In progress`). From reading the code, for the
developer:

- `ecoregion_data.dart`: the check that a verified value is inside its
  ecoregion's `minimumAcresRange` only runs for per-ecoregion values. A
  whole-county value (`ecoregion: null`) in a county with a single
  ecoregion that has a range isn't checked. The notes say "set `verified`
  false on any county value outside it".
- `minimumAcresFor(fips)` with no ecoregion returns the per-ecoregion
  value when all of them are equal. It also does this when the county has
  more ecoregions than values. For example, with A at 14 acres and B unknown,
  it returns 14 for the whole county. AC8's wording allows it, but the
  analyst may want `needsEcoregion` in that case.
- `tool/catalog/check_links.dart`: QA ran it. It prints "No reference URLs
  in app/assets/catalog/practices.json." and exits 1, as the handoff says.
  It checks `Uri.parse(url).removeFragment()`, and `Uri.parse`
  percent-encodes some characters (e.g. `[` as `%5B`, a lone `%` as `%25`).
  So the checked address can differ from the file's text, though it is the
  same `Uri` the app opens. A 200 that also has a `Location` header is
  counted as a failure, which is the safe side.
- `parseCatalog`'s `references`: QA found no URL that passes the parser
  (`https://tpwd.texas.gov/` prefix, no whitespace) and makes
  `CatalogReference.uri` throw. `Uri.parse` accepted `%zz`, `[x]`, `|`,
  `"`, `<>`, `{}`, a backtick, `é` and a second `#`. So the sheet's
  `reference.uri.host` can't crash a build.
- `ecoregion_data_provider.dart` waits for `countyDirectoryProvider`, so it
  inherits the 50 KB `rootBundle` isolate behaviour. AC9's widget test on
  the bundled file will need `tester.runAsync` too.

## Defects

### D02-1 Terrell's mailing address lines are joined by a space instead of ", "

- **Closed in round 2** (fixed in `271aaa0`, verified at `2e28678`; see
  "Round 2: S02-1 re-check"). Story: S02-1. Severity: **minor**. It was
  non-blocking because no S02-1 criterion failed: the value was the
  Comptroller's mailing address, only formatted differently from the other
  253, and Terrell is not one of AC4's five counties.
- Steps: read Terrell (48443) in `app/assets/catalog/counties.json`, or run
  the failing test
  `flutter test --run-skipped --plain-name D02-1 test/core/catalog/county_directory_qa_test.dart`.
- Failing test: `QA S02-1 D02-1: every address has its lines joined by ", "
  (a street or box line, the city, then TX and the ZIP)` in
  `app/test/core/catalog/county_directory_qa_test.dart`, skipped with the
  defect ID. With `--run-skipped` it fails with `Expected: empty`,
  `Actual: ['Terrell (48443): P.O. Box 747 Sanderson, TX 79848-0747']`.
- Expected: "P.O. Box 747, Sanderson, TX 79848-0747", like every other
  county (the handoff: "the address's lines joined by ', '"). It is the
  address S03-1 will show for mailing the annual report.
- Actual: "P.O. Box 747 Sanderson, TX 79848-0747".
- Cause: Terrell's page breaks the line with a tag split over two lines,
  `<br /` newline `>`. `build_counties.dart` splits the mailing address on
  `RegExp(r'<br\s*/?>')`, which needs the `>` right after the optional `/`,
  so it doesn't split there. `cleanText` then removes the tag as a space. A
  scan of all 254 saved pages found no other `<br>` variant in any
  district's mailing address.
- Suggested fix, for the developer: split on `RegExp(r'<br\s*/?\s*>')` (or
  `<br\b[^>]*>`), rebuild, and un-skip the test. QA ran the build script
  with that one change on the same pages, and the output differed from
  today's file only in Terrell's address. The script could also stop, or
  add a note, when a mailing address has only one line.

### D02-2 An upgrade to version 2 that stops partway can never finish, so the app can't open its database

- **Closed in round 3** (fixed in `0f0df2a`). The upgrade is stopped at
  each of its 38 steps, by an error and by a simulated crash, on the same
  isolate and on a background isolate: every start stopped before the commit
  leaves the version 1 file exactly as it was, and the next start upgrades
  it. See "Round 3: S02-5 re-check".
- Fixed by the developer on 2026-11-29. `onUpgrade` runs
  `stepByStep` and the foreign key check in one transaction, after turning
  foreign keys off outside it. The test is un-skipped and passes, with the
  developer's `D02-2: an upgrade that fails partway changes nothing, and
  the next start upgrades` in `migration_test.dart`.
- Opened in round 2. Story: S02-5 (AC2, and NFR-4, which the story traces).
  Severity: **major**. It blocks S02-5: the phones with v0.1.0 data run
  this upgrade once, on the first start after the update.
- Steps: run the skipped test, `flutter test --run-skipped --plain-name D02-2
  test/drift/app_database/migration_qa_test.dart`.
  - It seeds a version 1 file and adds a leftover
    `tmp_for_copy_plan_versions` table, which makes the upgrade's last step
    (the `plan_versions` rebuild) fail, as a crash or kill at that point
    would.
  - It starts the app's database once (that start fails), drops the leftover
    table, and starts it again.
- Expected: the failed start leaves the version 1 file as it was, and the
  next start upgrades it (NFR-4: local writes are transactional, and
  nothing is lost if the app is killed).
- Actual:
  - The first start fails with "table tmp_for_copy_plan_versions has no
    column named id". `user_version` stays 1, but its earlier steps were
    committed one by one: `plan_documents`, `changes` and `reminders` exist,
    with their indexes and the copied links, and `properties` is already
    rebuilt with the new columns.
  - Every later start runs the step again and fails at once with
    "SqliteException(1): … index plan_documents_version_position already
    exists". The data is still in the file, but the app can't open it, so
    every screen fails until someone repairs the file by hand.
- Cause: `onUpgrade: stepByStep(from1To2: _from1To2)` doesn't run in a
  transaction. drift doesn't wrap migrations in one (only each `alterTable`
  is its own transaction), and `createIndex` has no `IF NOT EXISTS`.
- Suggested fix: run the step inside `transaction(() async { … })` in
  `onUpgrade`, and put D02-3's foreign key check inside it too.
  - drift's `alterTable` then nests as a savepoint.
  - stepByStep writes `pragma user_version = 2` inside the same
    transaction, so it rolls back with the rest.
  - QA tried this in a throwaway subclass of `AppDatabase`. All six QA
    migration tests passed, including the two skipped for D02-2 and D02-3.
- Then un-skip `QA S02-5 D02-2: an upgrade that stops partway leaves the
  version 1 file as it was, and the next start upgrades it`.

### D02-3 The foreign key check after the upgrade stops only the first start

- **Closed in round 3** (fixed in `0f0df2a`). Seven kinds of broken
  reference each stop the first, second and third starts with the foreign
  key error and leave the file exactly version 1; once repaired, the next
  start upgrades. See "Round 3: S02-5 re-check".
- Fixed by the developer on 2026-11-29. The check now
  runs inside the upgrade's transaction, so a broken reference rolls back
  the step and `user_version` on every start. The test is un-skipped and
  passes, with the developer's `D02-3: ...` in `migration_test.dart`.
- Opened in round 2. Story: S02-5 (the handoff's safety net for AC2). Severity:
  **minor**. A v1 file with a broken reference is unlikely, because v1
  turned foreign keys on.
- Steps: `flutter test --run-skipped --plain-name D02-3
  test/drift/app_database/migration_qa_test.dart`. It seeds a v1 file with an
  entry whose `plan_version_id` names no version, then starts the app's
  database twice.
- Expected: neither start opens the database while the broken reference is
  there. Both fail with the `StateError` that names the foreign key check.
- Actual:
  - The first start fails with "Bad state: Migration to version 2 broke 1
    foreign keys: {table: log_entries, rowid: 6, parent: plan_versions,
    fkid: 0}".
  - The second start opens the database: `user_version` 2, `foreign_keys`
    1, and `foreign_key_check` still lists that row.
- Cause: drift's `stepByStep` saves `user_version = 2` as soon as the step
  ends, before `beforeOpen` runs the check. On the next start `hadUpgrade` is
  false, so the check is skipped.
- Suggested fix: the same as D02-2. Run the check inside the upgrade's
  transaction and throw there, so the step and `user_version` roll back.
  Then un-skip `QA S02-5 D02-3: …`.

### D02-4 "The ecoregion list couldn't be loaded." fails the contrast guideline

- **Closed in round 3** (fixed in `0f0df2a`). The message is in
  `onSurfaceVariant` and passes both guidelines on the form and the step, in
  both themes. See "Round 3: S02-6 defect re-check".
- Fixed by the developer on 2026-11-29. The decorator
  is no longer marked disabled, so the helper takes `onSurfaceVariant`.
  Both themes' tests are un-skipped and pass.
- Opened in round 2. Story: S02-6 (AC10's message, checked with AC11's guidelines).
  Severity: **minor**. It is non-blocking: AC11 asks for the guidelines with
  sample data, and they pass there. But every user sees this message today,
  on the property form and the wizard's property step, until S02-2's data
  ships. NFR-5 asks for high contrast outdoors.
- Steps: `flutter test --run-skipped --plain-name D02-4
  test/features/properties/location_pickers_qa_test.dart`. It opens Edit
  property with the real `ecoregionDataProvider`, which has no
  `ecoregions.json`.
- Expected: the helper text meets `textContrastGuideline` (4.5:1 at 12 px).
- Actual: 2.33:1 in the light theme and 3.04:1 in the dark theme, for the
  label "The ecoregion list couldn't be loaded." Nothing else on the screen
  fails, and the tap targets pass
  (`QA S02-6 AC10 AC11: with the ecoregion list missing, the tap targets still pass`).
- Cause: `EcoregionField` shows the failed and loading states as an
  `InputDecorator` with `enabled: false`, so the helper takes the disabled
  color. Giving the helper `onSurfaceVariant` (`helperStyle`), or not
  marking the decorator disabled, would fix it.

### D02-5 A saved ecoregion key that the data doesn't have breaks the Ecoregion dropdown

- **Closed in round 3** (fixed in `0f0df2a`). An unknown key, with or
  without a saved name, shows "Not set" with no error box, on the form and
  the step; Save and Next keep the saved values unless one is chosen. See
  "Round 3: S02-6 defect re-check". The reverse case (a known key with a
  renamed name) is D02-8.
- Fixed by the developer on 2026-11-29. An unknown key
  shows "Not set" with the "Saved as" helper, and Save keeps it unless one
  is chosen. A renamed key whose name is still in the list selects it. The
  test is un-skipped and passes.
- Opened in round 2. Story: S02-6. Severity: **minor**. It is non-blocking, and it
  can't happen today, because a key can only come from the data. It can once
  a later `ecoregions.json` renames or drops a key, since the data can change
  without an app release, or when sync brings a property from a phone with
  other data.
- Steps: `flutter test --run-skipped --plain-name D02-5
  test/features/properties/location_pickers_qa_test.dart`. It opens Edit
  property for a property with `ecoregion` "Llano Uplift" and
  `ecoregion_key` `llano_uplift`, with the fixture data.
- Expected: the form shows as it does for unmatched Sprint 1 text: "Not set"
  with `Saved as "Llano Uplift". Choose an ecoregion from the list.` Save
  keeps the saved values unless one is chosen.
- Actual: `DropdownButton` asserts: "There should be exactly one item with
  [DropdownButton]'s value: llano_uplift." A debug build shows an error box
  instead of the field. Release builds skip asserts, and QA couldn't check
  what they show without a device.
- Cause: `EcoregionField` passes `location.ecoregionKey` as the dropdown's
  `value` without checking that it is in the list. `hasUnmatchedEcoregion`
  only covers a null key.

### D02-6 On the property step, an empty end year shows its error before the user reaches it

- **Closed in round 4** (fixed in `3a94190`, verified at `ad888db`). The
  end year is checked again only once the user has reached it
  (`revalidateDependent`). QA's round 3 test runs (not skipped) and passes,
  with two new re-check tests. See "Round 4: S02-7 re-check".
- Opened in round 3. Story: S02-7 (AC5: "A field the user
  hasn't changed shows no error until Save or Next"). Severity: **minor**.
  The message is right and nothing is saved wrongly; it shows too early.
- Steps: run `flutter test --run-skipped --plain-name D02-6
  test/features/forms/validation_qa_test.dart`. By hand: open the import's
  "Step 2 of 5: Property" for a new draft (start year empty, "Ongoing plan"
  on), turn "Ongoing plan" off, and type a start year, e.g. "2026".
- Expected: the end year, which appeared empty and hasn't been typed into,
  shows no error until Next (or until it is typed into), as when "Ongoing
  plan" is turned off.
- Actual: "Enter the plan's end year" shows under "Plan end year" as soon as
  the start year is typed.
- Cause: the start year's `onChanged` calls `_endYearKey.currentState
  ?.validate()` whatever the end year holds, in `property_step.dart`.
  `_setOngoing` already checks the end year only when it has text.
- Suggested fix: check the end year again on a start year change only when
  the end year has text or has been checked before (e.g. after Next), as
  `_setOngoing` does. Then un-skip `QA S02-7 AC5 D02-6: …`.

### D02-7 The validation table leaves out four Sprint 1 fields

- **Closed in round 4.** The table has rows for "Window starts", "Window
  ends", "Frequency" and unplanned "Activity", each "Neither: can't hold an
  invalid value (D02-7)", with defaults that match the code. See "Round 4:
  S02-7 re-check".
- Opened in round 3, for the analyst. Story: S02-7 (AC11: "every
  Sprint 1 input field is in it. QA … records any missing field as a
  defect"). Severity: **minor**. No code change is needed.
- Steps: compare the table in S02-7 with the practice editor and "Log work"
  for unplanned work (`practice_editor_screen.dart`,
  `entry_form_screen.dart`).
- Expected: a row for every input field, as for County and Ecoregion ("Picked
  from a list; optional | —").
- Actual: no row for the practice editor's "Window starts", "Window ends"
  and "Frequency" dropdowns, or for "Log work"'s "Activity" dropdown
  (unplanned work).
- Note: none of the four can hold an invalid value. Each always has a choice
  (the window and frequency start from the plan, the catalog or Jan–Dec and
  Once; the activity from the one picked), and any pair of months is a valid
  window, including one that wraps the year (SCH-1). Rows such as "Practice
  editor | Window starts, Window ends | Picked from a list; always set; any
  months, including a window that wraps the year | —" would complete the
  table. The analyst may also want the "Date range" switch next to the date
  rows.

### D02-8 A saved ecoregion whose name the data has changed keeps the old name

- **Closed in round 4** (fixed in `3a94190`, verified at `ad888db`).
  `matchEcoregionText` takes the data's name for a key the data has; Save,
  Next and Review show it, with the real file and with a file that renames
  `trans_pecos`. See "Round 4: S02-6 re-check".
- Opened in round 3, from a D02-5 probe, non-blocking. Story:
  S02-6 (the shared labels: an ecoregion shows "the name as written in
  `ecoregions.json`"). Severity: **minor**. It can't happen until the real
  data file exists and a later version renames an ecoregion, which Q79
  expects: keys stay fixed when TPWD's names are re-checked.
- Steps (QA's throwaway probe, outside the repository): open Edit property
  for a property with `ecoregion` "Edwards Plateau (old name)" and
  `ecoregion_key` `edwards_plateau`, with the fixture data, and tap Save.
- Expected: the field shows the data's name, and saving stores it, so Review
  (and later the Plan screen) show the same name as the dropdown.
- Actual: the dropdown shows "Edwards Plateau" with no helper, but Save
  stores "Edwards Plateau (old name)" with the key, so Review shows the old
  name.
- Cause: `matchEcoregionText` returns the location unchanged when the key is
  in the data, without updating the name.
- Suggested fix: when the key is in the data, take the data's name (in
  `matchEcoregionText`, which the form and the step already call once the
  data loads). It belongs with the S02-6 changes being made now.

## Observations (not defects)

Observations 1 to 5 are S02-1's open points for the owner, above.

6. **S02-1, toll-free numbers.** Five districts also list a toll-free
   number: Brazoria 888-723-2223, Chambers 888-267-3795, Ellis
   866-348-3552, Lamb 800-748-8782 and Milam 800-772-4457. The file keeps
   only the "Phone" line, as the notes ask.
7. **S02-1, stale pages.** The pages' own "Last Updated" dates for the
   district column run from 2013 to 2026, and 21 are before 2021 (the
   handoff lists them by year). The data is only as fresh as the
   Comptroller's pages. CAD-4 (Next) is the refresh.
8. **S02-1, `search("")`** returns the directory's cached, unmodifiable
   sorted list. Any other query returns a new, modifiable list. A caller
   that sorts or edits the result in place would throw only for "".
   Harmless today; S02-6 should treat the result as read-only.
9. **S02-1, `matchCounty("county")`** and `search("county")` give nothing,
   because only a trailing " county" (with its space) is removed. That
   seems right, since no county name contains the word.
10. **S02-1 and S03-1, http websites.** 232 of the 253 websites are
    `http://`. `launchUrl` with `externalApplication` opens them. The
    manifest's new `<queries>` entry covers only `https`. If S03-1 ever
    calls `canLaunchUrl` for a district website, it needs an `http` entry
    too.
11. **S02-4 and S03-1, other schemes.** `HttpNetworkCheck.isOnline` throws
    an `ArgumentError` ("Unsupported scheme 'ftp'") instead of returning
    false for a URL with a host and a non-HTTP scheme. `on Exception`
    doesn't catch an `Error`; QA probed it with the same `HttpClient` call.
    No such URL can reach it today: references must start with
    `https://tpwd.texas.gov/`, and the directory's websites are http or
    https. S03-1 should keep it that way.
12. **S02-4, proxies.** `HttpClient` takes its proxy only from environment
    variables (QA confirmed it uses this session's `HTTPS_PROXY`). On
    Android there are none, so a phone on a network that only allows a
    configured Wi-Fi proxy would be told it is offline. Rare for this app's
    users.
13. **S02-4, double taps.** Two quick taps on a one-link button, or a link
    row, run two checks and could launch the browser twice. Nothing
    guards against it. Taps that are each allowed to finish show one
    message, as `QA S02-4 AC4 AC5: the check runs on every tap …` shows.
14. **S01-9, editor width in widget tests.** In the test font, where every
    glyph is 1 em wide, the practice editor's Frequency dropdown overflows
    below about 400 dp. QA's throwaway probe showed 35 px at 360 dp and
    75 px at 320 dp, the same with or without links and for a custom
    practice. With the longest item, "Set number of times", the dropdown's
    row needs about 307 px there, against 272 px inside the field at
    360 dp. With Roboto at normal size the text is roughly half as wide,
    so this is most likely a test-font artifact, not a phone bug. Flutter's `DropdownButtonFormField`
    sizes to its widest item unless `isExpanded` is set, though, so it
    could overflow on a narrow phone at the largest font size. The device
    checklist below has a step for it. S02-7 rewrites the editor's fields
    and could set `isExpanded: true`.
15. **S02-4, the `INTERNET` permission** is now in the main manifest
    (release builds). Its only use in `app/lib/` is `HttpNetworkCheck`,
    which only runs when a link is tapped (read: `linkOpenerProvider` is
    used only by `openLink`, which only "Learn more" calls).

Round 2: observations 10 and 11 are **resolved** by the S02-4 follow-up.
The manifest has an `http` query, a test guards against `canLaunchUrl`,
and `isOnline` returns false for other schemes. New observations:

16. **S02-1, Brooks County's phone (for the owner).** Brooks's page shows
    the district phone as 361-325-8120, but the link behind it is
    `tel:361-325-8122`. The file keeps the number the page shows,
    "(361) 325-8120", as for every county. Which one is right is unknown.
    S03-1 will make the phone tappable, so someone may want to call the
    district to confirm. Two other pages have the same mismatch in the tax
    assessor's column (Jefferson, Tarrant), which the file doesn't use.
17. **S03-1, `tel:` and `mailto:` links.** Since the follow-up, `isOnline`
    treats non-web schemes as offline. A phone link sent through `openLink`
    would show "You're offline. Connect to the internet to open this link."
    S03-1 should open phone numbers without the network check.
18. **S02-5, how the developer's "one transaction" tests work.** The AC5
    test (`… the row update and its changes are one transaction`) and the
    AC11 test (`… link, unlink and move each run in one transaction`) throw
    inside an outer `db.transaction`. That shows the outer transaction rolls
    back, which any write would. QA's trigger-based tests (`QA S02-5 AC5:
    when its changes row can't be written …`, `QA S02-5 AC11: a move that
    fails partway …` and others) show that each call is atomic on its own.
19. **S02-5, `ReminderFields.check()` and blank titles.** It refuses a blank
    title only when there is no practice key. With a practice key, a title of
    spaces is stored as it is (read). The handoff says it "also refuses … a
    blank title", which is true only without a practice key. AC9 doesn't
    cover this. Sprint 3's reminder screens should trim the title or store
    null.
20. **S02-5, entry edits re-point `plan_version_id`.** `update` works out the
    version again from the start date on every change, as the notes ask.
    So an entry that still points at a version which a later, back-dated
    version replaced moves to the newer version on any edit, even a notes
    edit. That edit then records a `plan_version_id` change. This follows
    PLN-9. S02-12 should decide whether creating a back-dated version
    re-points the existing entries, so that the move doesn't wait for an
    unrelated edit.
21. **S02-5, dead and unused code.** `documentProvider` in
    `watch_providers.dart` is no longer used: the wizard now uses
    `planDocumentsProvider`. `ChangeRecorder.changesFor` and
    `reminderRepositoryProvider` aren't used by anything in `lib/` yet. They
    are for S02-14 and Sprint 3.
22. **S02-6, `rootBundle` caching in widget tests.** `CachingAssetBundle`
    keeps the future of a failed `loadString`. In a widget test that future
    belongs to the test that started the load. A later test that reads the
    same asset waits on it forever, because the earlier test's fake-async
    zone never runs again. QA's "today's app" tests evict
    `assets/catalog/ecoregions.json` before and after each test. S02-2's
    AC9 test, on the real file, should do the same, or use
    `tester.runAsync`.
23. **S02-6, the county field while the list is loading or has failed.** The
    field can't be tapped, and nothing explains it while it is loading. The
    failed state has its message (AC10). On a phone, the bundled directory
    loads in well under a second, so this should rarely be seen.

Round 3: observation 21's `documentProvider` is **resolved** (removed in
`0f0df2a`), and observation 17 is addressed by the developer's change to
`BrowserLinkOpener` (see observation 30). New observations:

24. **S02-5, steps whose failure drift ignores.** Inside the upgrade, drift
    swallows a failure of `pragma user_version = 2` (stepByStep) and of
    `pragma legacy_alter_table = 1` (alterTable, which then drops and
    re-creates views instead). QA's interruption tests confirm the upgrade
    still completes correctly in both cases. If the `user_version` write
    ever failed, drift would set it only after `beforeOpen`, outside the
    transaction, so a crash in that instant would leave a version 2 schema
    marked version 1. SQLite doesn't fail that pragma, so this is
    theoretical.
25. **S02-5, a version 1 file with a broken reference can never open.** As
    D02-3 asked, every start fails with the foreign key error and the file
    stays version 1, so the app shows nothing but errors until someone
    repairs the file. v0.1.0 turned foreign keys on, so such a file is very
    unlikely; if it ever happens, there is no message that explains it.
26. **S02-5, upgrade time.** A version 1 file with 5 years of data (5,001
    entries) upgrades in 16 to 55 ms on this host, because only
    `properties` and `plan_versions` are rebuilt. NFR-3's 2-second cold
    start isn't at risk from the upgrade.
27. **S02-7, commas.** Number fields ignore commas anywhere, as Sprint 1
    did: "12,5" reads as 125 and "1,2,3" as 123, and text of only commas
    (",") counts as empty, so it shows no error and saves nothing. The
    requirements assume US formats, so this is as designed, but a user who
    types a decimal comma gets a number 10 or 100 times too big with no
    message (the acreage warning catches some cases).
28. **S02-7, other labels at 2x text on 320 dp.** In the test font, the
    practice editor's field labels "Window starts" and "Window ends" (two
    half-width fields side by side), and also "Description", "Target
    amount" and "Area or location", are cut off with an ellipsis at 320 dp
    with text at 2x. Roboto is narrower, so on a phone "Window starts" and
    "Window ends" are the likely ones. Nothing overflows. NFR-10 (200% text)
    is a Next release item; the device checklist has a step for it.
29. **S02-7, `PropertyFields.copyWith`** takes `Object?` parameters and
    casts them, so `copyWith(totalAcres: 1250)` (an `int`) compiles and
    throws a `TypeError` at run time. The app always passes doubles; QA hit
    it in a test.
30. **S02-4 and S03-1, links that aren't web links.** Since `0f0df2a`,
    `BrowserLinkOpener` launches every link whose scheme isn't http or https
    without a network check (for `tel:` and `mailto:`, observation 17). Today
    only https catalog links reach it. When S03-1 opens the district's phone,
    an allow-list of `tel:` and `mailto:` would keep other schemes (`file:`,
    `intent:`) from being launched if bad data ever reached it.
31. **S02-9, the typed preparer after Next.** With the box ticked, Next
    stores `preparer` NULL (the S02-5 CHECK requires it), so after Back,
    unticking shows an empty "Prepared by". Within the open step, unticking
    brings the typed text back, which is what AC3 asks.
32. **S02-6, `ecoregionHelper`'s `data == null` branch** is only reached
    from unit tests; the field always passes the data.

Round 4: observation 22's advice was followed (S02-2's AC9 test on the real
file runs inside `tester.runAsync`), and observation 31 still holds. New
observations:

33. **S02-2, three wrong inputs the build script accepts** (see the table
    under "Round 4: S02-2"). A `part` other than AC3's four, a region
    mapped to two ecoregions, and a region name cut short at its start each
    write a file. The bundled tests would fail on any of them, so CI
    catches it, but the script could refuse them itself: match
    `(^| )<region> <min> <max>( |$)`, refuse a region used twice, check
    `part` against AC3's four, and report an unreadable CSV value as a
    problem rather than with a stack trace (a `max` of "abc" exits 255).
34. **S02-2, TPWD is back (for the developer and analyst).** At 01:26 UTC
    on 2026-11-30, `https://tpwd.texas.gov/`, the agricultural land page
    and the PWD 885-W7000 PDF each answered HTTP 200. The agricultural land
    page lists TPWD's planning guidelines in seven sets for the ten
    ecoregions: "Edwards Plateau and Cross Timbers & Prairies", "Gulf
    Prairies and Marshes", "High Plains and Rolling Plains", "Pineywoods",
    "Post Oak Savannah and Blackland Prairie", "South Texas Plains" and
    "Trans-Pecos" (links `epxt2010/`, `gpm2010/`, `hprp2010/`,
    `pwood2010/`, `pobl2010/`, `stx2010/`, `tp2010/` under that page). On
    that page only "Trans-Pecos" is spelled differently from the file's
    "Trans Pecos"; QA didn't open the guideline pages. The notes' re-check
    (TPWD names, `recheck` false, `guidelinesUrl`, Q79's keys kept) can now
    be scheduled. D02-8's fix means a renamed `trans_pecos` shows and saves
    the new name (QA's test).
35. **S02-6 AC9, other wordings of a name.** Sprint 1 text in TPWD's or
    Exhibit 4's wording ("Trans-Pecos", "Blackland Prairies", "East Texas
    Pineywoods") matches no name in today's file, so the field shows
    `Saved as "…"` and the user picks from the list. That follows Q48's
    exact match. Once the names are re-checked, TPWD's wording will match.
36. **S02-8 AC1–AC4 today (for the NFR-15 rework).** The built code blocks
    where the rewritten criteria advise: with wildlife acres and no total,
    Total acres shows the error "Enter the total acres" and Save and Next
    don't go ahead; wildlife acres over total acres gives the error
    "Wildlife acres can't be more than total acres". QA's
    `properties_qa_test.dart` test `QA S01-7 AC3 (S02-8): wildlife acres
    alone, with no total, don't save`, as the developer changed it, expects
    that. The rework should turn it into "save, with the caution" (AC2,
    AC4, PLN-14).
37. **S02-10, characters `planFileName` keeps.** It removes C0 and C1
    controls and the bidi embeddings, overrides, isolates and marks
    U+200E, U+200F, U+202A–U+202E and U+2066–U+2069, as the handoff says.
    It keeps U+061C (Arabic letter mark, the one other character Unicode
    lists as a bidi control), U+2028 and U+2029 (they start a new line in
    the row's title), U+200B (zero-width space) and the noncharacter
    U+FFFE. None can reorder letters, so none can make "Plan.txt" look like
    a PDF, and the type always comes from the cleaned name. Adding U+061C,
    U+2028, U+2029 and U+FFFE/U+FFFF to the removed set would match the
    handoff's description fully. (U+200D must stay: emoji use it.)
38. **S01-8 and S02-10, step 1's empty state at large text.** The action
    bar is a `Row` with "Continue without a document" (S01-8). With Roboto
    loaded in a throwaway widget test, the text is 187 px wide at 1.0x and
    fits on 320, 360 and 411 dp screens at 1.0x and 1.3x. At 1.5x it
    overflows by 11 px on 320 dp; at 2.0x by 99 px (320 dp), 59 px
    (360 dp) and 8 px (411 dp). In the test font, where every glyph is
    1 em wide, it overflows below about 420 dp even at 1.0x, so QA's 320 dp
    test attaches its files at 540 dp first. NFR-10 (200% text) is a Next
    release item; the device checklist has a step. Wrapping the button or
    letting the bar wrap would fix it.
39. **S02-10, `attachDocument`** has no caller in `lib/` any more (the
    wizard calls `attachFiles`); tests use it. Harmless.

Round 5: observation 36 is **resolved**. The owner's refinement of NFR-15
keeps S02-8's limit blocking, which is what was built, and the test that
encodes it is right. Observation 29 still holds: QA's first draft of a
round 5 test passed `copyWith(totalAcres: 1250)`, and the `int` failed at
run time with "type 'int' is not a subtype of type 'double?'"; the test
now passes `1250.0`. New observations:

40. **S02-19 AC1, how title length is counted.** `parseReferences` counts
    a title's code points (`runes`), while CLAUDE.md counts text in
    user-perceived characters (`characters`). A title with combining
    accents or emoji sequences could be refused before it reaches 150
    characters as a reader sees them. Today's titles are plain text and
    "§" (the longest is 117), and the parsers stay `dart:`-only for the
    build scripts, so nothing is affected. For the analyst: AC1 could say
    "code points", or the parser could count graphemes if it may import
    `characters`.
41. **S02-19 AC6 on a phone.** `#page=4` is a PDF open parameter. Desktop
    viewers follow it, but the link opens in an external app on Android,
    and whether the PDF opens at page 4 depends on that app (a browser may
    download the file or open it at page 1). The title's "p. 2" still
    points the reader to the page. Added to the device checklist below;
    the offline part is AC20's (batch 2).
42. **S02-19 AC9, a window changed back to the default.** The
    Recommendation shows again once the window equals the catalog's
    default, and the developer's test expects that. QA reads AC9's "whose
    window is still the catalog's default" the same way. If the analyst
    meant "never changed", the advice would need to remember the change.
43. **S02-19, live regions.** `AdviceView` under a field is a
    `Semantics(liveRegion: true)`, like S02-7's `FieldWarning`. The
    minimum acreage note wasn't a live region before, so TalkBack may now
    read the note (about 400 characters, with its link) each time it
    appears while the user types. Screen-reader work is NFR-10 (Next);
    worth a check then.
44. **S02-8, wildlife acres typed first.** On a new property, typing
    wildlife acres shows "Enter the total acres" under Total acres at
    once, before the user has typed there. That is what AC2–AC4 and PLN-14
    ask ("checked as the user types"; AC4's "until either field is
    changed"). It differs from D02-6's rule for the end year only because
    Total acres comes before Wildlife acres on the form. Not a defect.

## Edge cases probed

| Area | Covered by |
| --- | --- |
| Every county, every field | the AC3 QA tests over all 254, the independent 254-page diff (AC4) and the `<br>` scan (D02-1) |
| First and last county (48001, 48507), errors deep in the file | `QA S02-1 AC5: FIPS codes …` (48001, 48507 accepted) and `QA S02-1 AC5: an error in the last county of the bundled file …` |
| Missing fields, nulls, placeholders, padding, whitespace and wrong types | the five `QA S02-1 AC5` field tests |
| Year boundaries and leap days in dates | `QA S02-1 AC1: retrievedOn equal to updated …` (2028-02-29, 2026-02-29, Nov 31, month 00) and the `suggestedReportDue` test (Feb 29, Dec 31, Jun 31, month 0 and 13) |
| Shared offices and the spelling difference | `QA S02-1 AC3: only Potter and Randall, and Floyd and Motley, share an office`, `… each sourceUrl is …, Dimmit's being dimmitt.php`, `QA S02-1 AC7: near misses give null` ("Dimmitt") |
| Search: prefixes, multi-word names, Mc and El/La ordering, blank text | the three `QA S02-1 AC6` tests (1,284 queries against an oracle) |
| Large asset in a widget test, and no retries | the three `QA S02-1 AC8` tests |
| Very long names | `QA S02-4 AC1 AC7: …` (an 84-character practice name, a 100-character title made of one word and a 95-character title; the picker and the sheet at 320 dp and the editor at 400 dp, in both themes) |
| One, two and three links | `S02-4 AC1, AC2`, `S02-4 AC2` and `QA S02-4 AC2: three links …` |
| No links (today's data) | `QA S02-4 (today's data) …` |
| Offline, back online, and repeated taps | `QA S02-4 AC4 AC5: the check runs on every tap …` |
| A link with a `#page=` fragment | `QA S02-4 AC4: offline in the editor, "Copy link" copies the full URL with its #page part` and `QA S02-4 AC3: tapping a link in the editor …` |
| Back and barrier taps on the sheet | `QA S02-4 AC2: … Back and a tap outside close the sheet and open nothing` |
| Unsaved editor changes around a link | `QA S02-4 AC3: tapping a link in the editor keeps the unsaved form …` |
| Network check: slow, silent, dropped, TLS failure, user info, the 5-second limit | the six `QA S02-4 AC6` unit tests |

Round 2:

| Area | Covered by |
| --- | --- |
| Year boundaries | entries on 2025-12-31 and 2026-01-01 through the upgrade (`QA S02-5 AC2: every raw value …`); edits across the year end and before any version, and a range across the year end refused (`QA S02-5 AC6` group); a due date of Feb 29 (`QA S02-5 AC4`) and every month's last day (`QA S02-5 AC3`) |
| Windows that wrap the year | a Dec–Feb practice carried through the upgrade (`QA S02-5 AC2: every raw value …`) |
| Plan version carry-over | one practice key in versions 1 and 2, kept through the upgrade; entries moved between versions at 2026-06-30 and 2026-07-01 (`QA S02-5 AC6`); a file shared by a saved version and the draft (`QA S02-5 AC12: replacing a file that a saved version also links …`) |
| Empty plans and missing files | a draft with no file (no link after the upgrade); a document no version links; discarding a draft leaves no live link (`QA S02-5 AC12`) |
| Unplanned and deleted entries | an unplanned entry with a description, and a deleted one, through the upgrade; an edit that makes an entry unplanned (`QA S02-5 AC5: every editable field …`); deleted entries left out of the year list and recent practices (`QA S02-5 AC8`) |
| Zero, negative and very long values | zero acres and amounts through the upgrade; amounts 0, −2.5, 15 and 0.1 + 0.2, and a 5,000-character note with quotes, tabs and an emoji (`QA S02-5 AC5`); a 300-character property name through the upgrade; long Sprint 1 county, district and ecoregion text at 320 dp (`QA S02-6: very long …`) |
| Interrupted and broken upgrades | `QA S02-5 D02-2` and `D02-3` (skipped, failing) and `QA S02-5 AC2: a version 1 file with a broken reference …` |
| Partial failures inside one call | triggers that fail the `changes` insert or one position update (`QA S02-5 AC5`, `AC8`, `AC11`, `AC12` tests) |
| 1 to 100 files | `QA S02-5 AC11: 100 files …` |
| Range edges of reminders | weekdays 0, 1, 7 and 8, minutes −1, 0, 1439 and 1440, days 0, 1, 31 and 32 (`QA S02-5 AC9`) |
| Counties with one, two or no ecoregions, in sequence | Llano, Travis and Loving one after another on the step; Travis then Llano (`QA S02-6 AC7`) |
| Shared offices and missing values | Potter and Randall, Motley's website (`QA S02-6 AC2`) |
| Sprint 1 text | county without district, district without county, ecoregion text in other cases and padding, unmatched text then a county pick (`QA S02-6 AC5`, `AC9`) |
| Today's app with no ecoregion data | the two `QA S02-6 AC10 (today's app)` tests and D02-4 |
| A key the data doesn't have | D02-5 |

Round 3:

| Area | Covered by |
| --- | --- |
| An upgrade interrupted at every step, by an error and by a crash, on both isolates | `QA S02-5 D02-2 re-check: stopped by an error at each statement …` (two) and `QA S02-5 NFR-4: a crash at each statement …` |
| Broken references of seven kinds; repeated starts; repair | the seven `QA S02-5 D02-3 re-check` tests and `… while the cause stays, the second and third starts …` |
| Soft-deleted rows in every table, and live rows under a deleted property | `QA S02-5 AC2: soft-deleted rows in every table …` |
| A large file (5 years, 5,000 entries) | `QA S02-5 AC2 NFR-3: a large version 1 file …` |
| Foreign keys on after every kind of start, including a connection that turns them on itself | the two `QA S02-5: foreign keys are on after every kind of start` tests |
| Year boundaries and wrapping windows | entries on Jan 1 and Dec 31 of each of five years and a Dec–Feb practice in every version through the upgrade; a "Log work" range whose start moves into the year before (`QA S02-7 AC6: a range across the year end …`); a year the practice isn't in (`QA S02-7: "Log work" dates …`); the start year range on Dec 31 and Jan 1 (`QA S02-7 AC3: years …`) |
| Plan version carry-over | four practice keys carried through five versions in the upgrade; "Save plan" keeps the preparer flag on the activated version (`QA S02-9 AC4`) |
| Zero and negative amounts | 0, −2, −5, −0 and −0.01 in every number field (`QA S02-7` screen tests and `QA S02-7 AC1: anything but digits …`); zero amounts through the upgrade |
| Very long names | 100 and 101 characters in every limited field; four 100-character owners at 320 dp (`QA S02-9 AC2`); a long unknown ecoregion name with its helper (`QA S02-6 D02-5: … passes both guidelines`) |
| Emoji and accents | single emoji, ZWJ families, flags, skin tones, keycaps and combining accents (`QA S02-7 AC2` tests) |
| Sprint 1 data that breaks Sprint 2 rules | a 101-character name, wildlife over total, "R12345#" and repeated owners opened in Edit property (`QA S02-7 AC5: a Sprint 1 property …`) |
| Unknown, renamed and nameless ecoregion keys | the `QA S02-6 D02-5` tests and D02-8 |
| Narrow screens and 2x text | the Frequency test at 320 dp and 2x; AC10's 320 dp contrast test; observation 28 |

Round 4:

| Area | Covered by |
| --- | --- |
| Range boundaries (strictly below the top) | 0.01 under, at and 0.01 over each of the ten tops, the bottom of each range, 0.01, 1,000 and 10,000,000 acres (`QA S02-8 AC5: …`); 16.69 / 16.7 / 16.71 typed one key at a time (`QA S02-8 AC6: …`); 99.99 and 100 with no ecoregion |
| Zero, negative and invalid amounts | "0", "0.00", "-0", "-5", "12.345", "10,000,000.01", "1e3", "+5", full-width digits, "Infinity", "NaN" give no note; 0, −5, 1,000.01, 12.345, −0.0, 0.001 and `1e400` refused as range values (`QA S02-2 AC5: …`) |
| Split ecoregions and their parts | Edwards Plateau and Gulf Prairies and Marshes: parts, order and sentences (`QA S02-2 AC3: …`, `QA S02-8 AC5: …`); the longest note at 320 and 360 dp in both themes |
| Data changes after release | a key renamed by a later file (`QA S02-6 D02-8: once the names are re-checked …`); a key with no name; a key the data lacks with the note; ranges removed from one ecoregion or from all; a file with a county list the app must ignore |
| Sources treated as untrusted | the build on wrong CSVs, an empty text file and a missing one, bad dates; look-alike TPWD hosts for `recheck` false |
| Exactly 100 files, documents and photos together | a PDF and 98 photos plus 1 (accepted) or 2 (refused), on screen and in the service; a Replace over 50 MB at 100 files; discarding 100 |
| Exactly 300 MB and sizes the picker gets wrong | 300,000,000 bytes measured exactly; one byte more by a Replace; a picker that under-reports, gives −1 or gives nothing |
| Untrusted names | folders (POSIX, Windows, `..`), C0 and C1 controls, bidi overrides, isolates and marks, padding, a trailing dot, look-alike dots and slashes, 255 and 300+ characters, 300 emoji (`QA S02-10: …` and observation 37) |
| Very long names on screen | 255-character names with and without spaces at 320 dp on step 1, in the "Plan files" sheet and on Review |
| Places in the list | first to last and back, a move to its own place, positions 0, −1 and n+1, Move down on the first and Move up on the last, a drag downwards; Replace of the first and last rows and across kinds |
| Cancelled actions and busy state | Cancel in Remove, Remove all and Discard; a tap outside the sheet; a second tap while a pick is copied |
| Every file type, and files from before S02-10 | the "no app" message and MIME type for all 13 extensions; a stored row with no extension (by MIME type) and an unknown one ("this file") |
| Year boundaries | the start year range ending at 2027 on 2026-11-28; an end year before, equal to and after the start year as it is typed (`QA S02-7 AC6 (D02-6 re-check): …`) |

Round 5:

| Area | Covered by |
| --- | --- |
| Exactly 3 against 4 activities, and 0 to 2 | 0, 1, 2, 3 and 4 ticked one at a time on step 3, then back to 3 (`QA S02-19 AC7: on step 3, …`); 3 on Review; 2 and 3 on Home |
| Activities counted, not practices | two habitat practices and one census practice on Home give 2 activities and the error level (`QA S02-19 AC7: on Home, 3 practices under 2 activities …`) |
| Year boundaries for the on-track warning | Sep 30, Oct 1 and Dec 31 of 2026; a past year (2025) with the plan from 2025 |
| Windows that wrap the year | Aug–Feb, Dec–Mar and Nov–Jan catalog defaults, beside Jan–Dec and Aug–Sep, each losing the advice when its start month changes (`QA S02-19 AC9: …`) |
| Dates in the data file | `retrievedOn` equal to `updated`, Feb 29 2028, Dec 31 with the file updated Jan 1, Feb 29 2027, Nov 31, month 00, a time, a padded or short date |
| Untrusted data (the references file) | urls with whitespace of five kinds, a missing `//`, no host, other schemes and uppercase `HTTPS`; ids with a trailing newline, non-ASCII letters, a leading `_`; titles and publishers of spaces only or with a newline; repeated ids |
| Missing or broken data | the references still loading or failed on Home; a reference id the file doesn't have; a practice whose catalog key the catalog lacks; the catalog failed |
| Zero, negative and invalid acres | "0", "-0", "-5", "-800", "-900", "abc", "1.005", "900.005", "10,000,000.01", blanks and lone commas on either side (`QA S02-8 AC1: …`) |
| Limits to the hundredth | 800 against 799.99, 800 and 800.01; 1,250 against 1,250.00 and 1,250.01; 0.01 against 0.02; 10,000,000 against itself and 9,999,999.99 |
| Sprint 1 data that breaks the limit | 50 wildlife acres with no total, on the form and the step; the total then typed below the wildlife acres |
| Very long text | the 117-character rule title wrapping on several lines in three links on a 320 dp Home; the longest real note (Gulf Prairies and Marshes) with its link on 320 and 360 dp forms |
| Offline links | the card's link offline: nothing launched, S02-4's message, "Copy link" with `#page=4`; back online it launches in an external app |

## Review of the diff

`git diff fed8c53 5d32b0f -- app tool .github`: 33 files under `app/` and
`tool/`. `.github/` is unchanged after `fed8c53`, which was reviewed above.

- Packages: `pubspec.yaml` adds only `url_launcher: ^6.3.3`, which
  CLAUDE.md approves. `pubspec.lock` adds `url_launcher` and its platform
  packages and nothing else.
- Android: `INTERNET` and a `<queries>` entry for `VIEW` `https` (read; see
  observations 10 and 15).
- Network use in `app/lib/`: only `HttpNetworkCheck` (`dart:io`
  `HttpClient`, one `HEAD` to the origin) and `launchUrl`, both behind
  providers, and both reached only from a "Learn more" tap. The offline
  core (database, catalog and directory loading, the import wizard) needs
  no network. The county directory and ecoregion providers read bundled
  assets.
- Secrets: `git grep` for Google API keys, OAuth client ids,
  `client_secret`, PEM headers and GitHub, AWS and OpenAI-style tokens finds
  nothing outside the Sprint 1 report's own description of that search. No
  new keystore, `.env` or key file. The scripts' user agents are generic.
- No `TODO`, `FIXME` or `print` in `app/lib/`. The scripts in `tool/` print
  by design.
- Dead code: `countyDirectoryProvider`, `ecoregionDataProvider` and
  `MonthDay` aren't used by a screen yet. S02-6, S02-8 and S02-5 will use
  them (handoffs). `normalizeCountyText` is public for the build script.
- Generated code: after build_runner the tree is clean.

Round 2: `git diff 7450ceb 2e28678 -- app tool .github`, 66 files, most of
them generated (`database.g.dart`, `database.steps.dart`, the schema
dumps and `test/drift/app_database/generated/`).

- Packages: `pubspec.yaml` and `pubspec.lock` are unchanged.
- Android: the `<queries>` entry for `VIEW` `http` (see S02-4 follow-ups).
  No new permission.
- Network use in `app/lib/`: still only `HttpNetworkCheck` and `launchUrl`.
  The new repositories, the migration and the pickers work on the local
  database and the bundled assets only. The district's website and phone
  are plain text.
- Secrets: the same `git grep` as round 1 (Google API keys, OAuth client
  ids, `client_secret`, PEM headers, GitHub, AWS and OpenAI-style tokens)
  finds nothing. No new keystore, `.env` or key file.
- No `TODO`, `FIXME` or `print` in the added lines of `app/lib/`.
- Dead code: `documentProvider` is now unused (observation 21).
- The migration writes no data outside `plan_documents`, and drift's
  rebuild keeps every other value (QA's raw comparison). The
  `make-migrations` test scaffold's generated files are committed and
  current.
- Generated code: after build_runner and `make-migrations` the tree is
  clean.

Round 3: `git diff 2e28678 0f0df2a -- app/lib app/pubspec.yaml
app/pubspec.lock app/android .github`, 19 files under `app/lib/` (S02-7,
S02-9 and the defect fixes) plus `pubspec.yaml` and `pubspec.lock`.

- Packages: `characters: ^1.4.1` becomes a direct dependency (it was
  already pinned as a transitive one; `pubspec.lock` changes only its
  `dependency` line). Its verified publisher is `dart.dev` (pub.dev's API,
  checked by QA), so CLAUDE.md's policy allows it, and it is in CLAUDE.md's
  package table. `core/domain/` still imports no Flutter library.
- Android and `.github/`: unchanged.
- Network use in `app/lib/`: still only `HttpNetworkCheck` and `launchUrl`.
  The validation, the forms and the migration are local. The one network
  related change is `BrowserLinkOpener` skipping the check for non-web
  links (observation 30).
- Secrets: the same `git grep` as rounds 1 and 2 finds nothing. No new
  keystore, `.env` or key file.
- No `TODO`, `FIXME` or `print` in `app/lib/`.
- Dead code: none new; `documentProvider` is gone. `ecoregionsForCounty`
  stays for later county suggestions, as S02-6's notes ask.
- The migration: one `transaction` around stepByStep and the foreign key
  check, foreign keys off before it (QA's probe recorded the order; see
  "Round 3: S02-5 re-check").
- Generated code: after build_runner and `make-migrations` the tree is
  clean.

Round 4: `git diff 3f4f226 ad888db -- app tool .github`, 44 files: the
ecoregion data and its tool, S02-6's ecoregion changes, S02-8's note,
S02-10 and S02-11, the D02-6 and D02-8 fixes, and their tests.

- Packages: `pubspec.yaml` and `pubspec.lock` are unchanged. No new
  package; file_picker 13.4.1 was already there (Sprint 1).
- Android and `.github/`: unchanged.
- Network use in `app/lib/`: still only `HttpNetworkCheck` (`dart:io`
  `HttpClient`) and `launchUrl`, reached only from "Learn more". The
  ecoregion data is a bundled asset; the note, the file list, the picker,
  the copies and opening a file are all local (`dart:io` in
  `document_store.dart` only reads and writes app storage). The offline
  core needs no network.
- Secrets: the same `git grep` as rounds 1–3 (Google API keys, OAuth client
  ids, `client_secret`, PEM private keys, GitHub, AWS, OpenAI and Anthropic
  style tokens) finds nothing; no new keystore, `.env` or key file.
- No `TODO`, `FIXME` or `print` in the added lines of `app/lib/` or
  `tool/`; the build script writes to `stdout` and `stderr` by design.
- Picked files are untrusted: names are cleaned and never part of a path,
  every copy is read through a 50 MB cap, and the limits are checked before
  copying and again inside the transaction with the measured sizes (read,
  and QA's tests). Types come from the extension, as AC1 says.
- Dead code: `attachDocument` has no caller in `lib/` (observation 39);
  `ecoregionsForCounty` is kept on purpose for county suggestions (S02-6's
  notes).
- The domain file `property_input.dart` now imports
  `core/catalog/ecoregion_data.dart`, which is pure Dart, so `core/domain/`
  still has no Flutter import (`grep` finds only `characters` and `intl`
  among its package imports). `pure_dart_parsers_test.dart` still keeps the
  parsers the build scripts import `dart:`-only, and passes.
- Generated code: after build_runner and `make-migrations` the tree is
  clean.

Round 5: `git diff ad888db 5723ace -- app tool .github`, 24 files: the
references file, its parser and provider, `Advice` and `AdviceView`, the
changes to `NoticeBanner`, `CoverageBanner`, the 3-of-7 card, Home's
on-track warning, the acreage note and the practice editor, and their
tests. `f573c13` changes only `CLAUDE.md` and `docs/requirements.md`.
`7b1fd26` also puts back `validation_test.dart` and QA's
`validation_qa_test.dart`, which the WIP checkpoint `e8d626d` had pointed
at `AdviceView`, so both are unchanged since `ad888db` and still look for
S02-7's `FieldWarning` (S02-19 AC8 as refined); `FieldWarning`, which
`e8d626d` had removed, is back in `form_validation.dart` as before.

- Packages: `pubspec.yaml` and `pubspec.lock` are unchanged; no new
  package. `assets/catalog/` was already declared, so `references.json` is
  bundled.
- Android, `tool/` and `.github/`: unchanged.
- Network use in `app/lib/`: none new. `references.json` is a bundled
  asset read through `rootBundle`; every "Source" and "Based on" link
  opens only on a tap, through S02-4's `openLink` (`HttpNetworkCheck` and
  `launchUrl`). The offline core needs no network: with the references
  loading or failed, advice shows without its link (the developer's
  harness tests and QA's Home tests).
- `core/domain/advice.dart` has no imports; `references.dart` imports
  only `dart:convert` and `data_file_checks.dart`. `core/domain/` still
  has no Flutter import.
- Secrets: the same `git grep` as rounds 1–4 (Google API keys, OAuth
  client ids, `client_secret`, PEM private keys, GitHub, AWS, OpenAI and
  Anthropic style tokens) finds nothing. The only key file tracked is
  Sprint 1's documented `app/android/keystores/debug.keystore`.
- No `TODO`, `FIXME`, `print` or `http://` in the added lines of
  `app/lib/` or `app/assets/`.
- Dead code: `AcreageNoticeView` is removed with no reference left.
  `ReferenceLink`'s `color` parameter and `References.updated`,
  `Reference.publisher` and `Reference.retrievedOn` aren't used by a
  screen yet; S03-20's About screen is meant to list them. `noticeColors`
  for the info tone is used only by `AdviceView`'s banner placement,
  which no screen uses with info advice yet.
- `CoverageWarning.message` and `ThreeOfSeven.onTrackWarning` keep their
  texts; the advice wraps them, so S01-5's and S01-10's texts are
  unchanged.
- Generated code: after build_runner and `make-migrations` the tree is
  clean.

## Owner's device checklist for S02-19 batch 1 (links to sources)

Not a criterion of batch 1 (AC20, in batch 2, covers the offline part on a
phone), but worth doing with the same APK. Record the same values as for
S02-4 AC8.

1. Open Home for a property with a saved plan. Under the 3-of-7 card's
   status line, expect "Source: Tax Code §23.51(7): at least three of the
   seven wildlife management practices (Comptroller's guidelines 96-354,
   p. 2)", wrapped in full.
2. With a connection, tap it. Expect 96-354 to open in the browser or a
   PDF app. Record which app opened it and whether it opened at the page
   printed "2" (PDF page 4, the Tax Code §23.51(7) quote) or at the cover
   (observation 41).
3. In "Edit property", choose an ecoregion and type a wildlife acreage
   below its range. Tap "Source: Guidelines for Qualification of
   Agricultural Land in Wildlife Management Use (96-354)" under the note.
   Expect the whole PDF to open, and the form to keep what was typed when
   you come back.
4. With TalkBack on, type in Wildlife acres and note whether the note is
   read aloud each time it appears (observation 43).

## Owner's device checklist for S02-4 AC8

This can only be done once S02-3 adds TPWD links to `practices.json`.
Until then the app shows no "Learn more" button. Record pass or fail for
each step, the phone model, the Android version and the commit the APK was
built from.

| Record | Value |
| --- | --- |
| Phone model | |
| Android version | |
| Commit the APK was built from | |
| Date | |

1. Install the debug APK. Open a property with an import draft at step 4
   ("Practices") and tap "Add from catalog". Pick an activity with a
   practice that has links. Expect an info (i) button on that practice's
   row, after "Added" if it is already in the plan.
2. Turn on airplane mode. Tap the (i) button (or a link in the sheet when
   there are several). Expect no browser, and the message "You're offline.
   Connect to the internet to open this link." with "Copy link".
3. Tap "Copy link". Expect "Link copied". Paste somewhere to see the TPWD
   address.
4. Turn airplane mode off and wait for a connection. Tap the same link.
   Expect the TPWD page to open in the browser. Press Back to return to the
   app, which should still be on the picker.
5. Open the practice (tap its row). Expect a "Learn more" section with the
   same links, above "Delete practice" for a saved one. With airplane mode
   on and then off, repeat steps 2 and 4 from there. Any text typed in the
   form should still be there afterwards.
6. Observation 14: in Android's display settings, set the largest font
   size. Open the practice editor and check that the "Frequency" field
   shows "Set number of times" without being cut off.

## Owner's device checklist for S02-6 AC12

Use a debug APK built from the commit under test. Record the same values as
above.

1. Turn on airplane mode, then start the app.
2. Open "Edit property" for a property, and also the guided import's
   property step. Tap "County" and expect "Choose county" with a search
   field and every county. Type "lla" and tap "Llano County".
3. Expect the "Appraisal district" section, with "Llano Appraisal District",
   `http://www.llanocad.net`, "(325) 247-3065", "103 E. Sandstone St.,
   Llano, TX 78643-2039" and the line "From the Texas Comptroller's
   directory, retrieved Nov 29, 2026. …". Then tap Save or Next, and
   reopen to see the values kept.
4. Ecoregion (rewritten in round 4 for AC12 as it now reads):
   - Before picking the county, choose "Trans Pecos" under Ecoregion.
   - Pick "Llano County", then "Travis County", then tap "Clear county".
     Expect Ecoregion to keep "Trans Pecos" each time, with no "Suggested
     for …" text, no note and no chips under it.
   - Tap Ecoregion. Expect "Not set" and then ten names in this order:
     Blackland Prairie, Cross Timbers and Prairies, Edwards Plateau, Gulf
     Prairies and Marshes, High Plains, Pineywoods, Post Oak Savannah,
     Rolling Plains, South Texas Plains, Trans Pecos. "The ecoregion list
     couldn't be loaded." should not appear.
   - Choose "Gulf Prairies and Marshes" and type 10 in Wildlife acres.
     Expect, under Wildlife acres, an (i) icon and the note starting "The
     Comptroller splits the Gulf Prairies and Marshes in two: …", in full
     (S02-8 AC6–AC8).
   - Save (or Next) and reopen: the county and ecoregion are kept.
5. Turn airplane mode off. Nothing on the form should change.

## Owner's device checklist for round 3 (S02-5 upgrade, S02-7 at large text)

Not criteria (S02-5 AC2 and the S02-7 checks are passed by tests), but worth
doing once on a phone with real v0.1.0 data. Record the same values as
above.

1. On a phone with v0.1.0 and some real data (a property, a saved plan with
   its PDF, a few entries), install the v0.2.0 debug APK over it without
   uninstalling. Open the app. Expect Home as before: the same property, the
   plan, the entries, and "View plan document" opening the same PDF.
2. Force-stop the app and open it again. Expect the same, with no error.
3. In Android's display settings, set the largest font size. Open the
   practice editor. Expect "Frequency" to show "Set number of times" in
   full (it may wrap), and note whether the "Window starts" and "Window
   ends" labels are cut off (observation 28).
4. In the import's property step, turn "Ongoing plan" off, then type a start
   year. Today "Enter the plan's end year" shows at once under the empty end
   year (D02-6). Round 4: D02-6 is fixed; expect no message under the empty
   end year until Next.

## Owner's device checklist for S02-10 AC10 and S02-11 AC13

Use a debug APK built from the commit under test. Record the same values as
above, and for step 2 the app that opened each file.

1. Put on the phone (or in Google Drive) a real DOC, DOCX, ODT, RTF and TXT
   file, a PDF, and a file over 50 MB of one of those types.
2. **S02-10 AC10.** Open the guided import on a property with no plan, and
   on step 1 tap "Choose documents". Expect the system picker to show the
   six document types (on older Android versions, ODT may be hidden;
   handoff). Pick the DOC, DOCX, ODT, RTF and TXT in one go. Expect five
   rows, each "Document · <size>". Tap each row and record, for each type,
   whether it opened and in which app, or whether "No app on this phone
   can open … files. Install one from the Play Store and try again." showed
   (RTF may show it if the reading app only registers `text/rtf`; handoff).
3. Tap "Add documents" and pick the file over 50 MB. Expect "<name> is
   larger than 50 MB, so it can't be attached." and no new row. Note how
   long the picker took to return.
4. **S02-11 AC13.** Tap "Remove all", then "Remove". Tap "Choose
   documents" and pick the PDF. Photograph three pages of any paper with
   the camera app, then tap "Add page photos" and pick the three photos
   (note whether the picker shows them, and whether they arrive as HEIC or
   JPEG). Expect four rows: the PDF ("Document · …") and three "Page
   photo · …" rows.
5. Open the third row's "File options" and tap "Move up" twice, so a photo
   is above the PDF. Also drag a row by its handle (the ≡ icon) to another
   place. Expect the rows to stay where they were put.
6. Tap each of the four rows. Expect each to open on its own in another
   app (a photo viewer for the photos).
7. Force-stop the app (Android settings, Apps, the app, Force stop), open
   it again and continue the import. Expect the four files still in the
   new order. Tap "Next", then the "View plan document" button: expect the
   "Plan files" sheet with the same order.
8. Observation 38: in Android's display settings, set the largest font
   size, start a new import and look at step 1 with nothing attached.
   Note whether "Continue without a document" is cut off or shows a
   striped warning band.

## Sprint 2 status after round 1

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 8 PASS | D02-1 (minor, open) |
| S02-2 Ecoregions, county ecoregions and minimum acreage | In progress | not verified | waiting on tpwd.texas.gov |
| S02-3 Starter catalog check and reference links | In progress | not verified | waiting on tpwd.texas.gov |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist, after S02-3 |

| Defect | Story | Severity | Status |
| --- | --- | --- | --- |
| D02-1 Terrell's mailing address lines are joined by a space | S02-1 | minor | Open |

## Sprint 2 status after round 2

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 9 PASS | none (D02-1 closed) |
| S02-2 Ecoregions, county ecoregions and minimum acreage | In progress | not verified | waiting on tpwd.texas.gov |
| S02-3 Starter catalog check and reference links | In progress | not verified | waiting on tpwd.texas.gov |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist; follow-ups confirmed |
| S02-5 Schema v2 | Failed QA | 11 PASS, 1 FAIL (AC2) | D02-2 (major), D02-3 (minor) |
| S02-6 County, district and ecoregion pickers | Done | 11 PASS, 1 Needs device | AC12 on the owner's checklist; D02-4, D02-5 (minor, open) |

| Defect | Story | Severity | Status |
| --- | --- | --- | --- |
| D02-1 Terrell's mailing address lines are joined by a space | S02-1 | minor | Closed (round 2) |
| D02-2 An upgrade to version 2 that stops partway can never finish | S02-5 | major | Open |
| D02-3 The foreign key check after the upgrade stops only the first start | S02-5 | minor | Open |
| D02-4 "The ecoregion list couldn't be loaded." fails the contrast guideline | S02-6 | minor | Open (non-blocking) |
| D02-5 A saved ecoregion key the data doesn't have breaks the dropdown | S02-6 | minor | Open (non-blocking) |

## Sprint 2 status after round 3

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 9 PASS | none |
| S02-2 Ecoregions and their minimum acreage ranges | In progress | not verified | |
| S02-3 Starter catalog check and reference links | In progress | not verified | |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist |
| S02-5 Schema v2 | Done | 12 PASS | none (D02-2 and D02-3 closed) |
| S02-6 County, district and ecoregion pickers | Done | 11 PASS, 1 Needs device (round 2) | AC6–AC8 and AC12 to be re-checked after the developer's change; D02-8 (minor, open) |
| S02-7 Validation as you type | Failed QA | 9 PASS, 2 FAIL (AC5, AC11) | D02-6 (minor, developer), D02-7 (minor, analyst) |
| S02-9 "I prepared this plan myself" | Done | 6 PASS | the Plan screen and edit wizard parts are checked with S02-12 and S02-13 |

| Defect | Story | Severity | Status |
| --- | --- | --- | --- |
| D02-1 Terrell's mailing address lines are joined by a space | S02-1 | minor | Closed (round 2) |
| D02-2 An upgrade to version 2 that stops partway can never finish | S02-5 | major | Closed (round 3) |
| D02-3 The foreign key check after the upgrade stops only the first start | S02-5 | minor | Closed (round 3) |
| D02-4 "The ecoregion list couldn't be loaded." fails the contrast guideline | S02-6 | minor | Closed (round 3) |
| D02-5 A saved ecoregion key the data doesn't have breaks the dropdown | S02-6 | minor | Closed (round 3) |
| D02-6 On the property step, an empty end year shows its error before the user reaches it | S02-7 | minor | Open |
| D02-7 The validation table leaves out four Sprint 1 fields | S02-7 | minor | Open (analyst) |
| D02-8 A saved ecoregion whose name the data has changed keeps the old name | S02-6 | minor | Open (non-blocking) |

## Sprint 2 status after round 4

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 9 PASS | none |
| S02-2 Ecoregions and their minimum acreage ranges | Done | 9 PASS | names to re-check now that TPWD answers (observation 34); build hardening (observation 33) |
| S02-3 Starter catalog check and reference links | In progress | not verified | TPWD answers again (observation 34) |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist |
| S02-5 Schema v2 | Done | 12 PASS | none |
| S02-6 County, district and ecoregion pickers | Done | 11 PASS, 1 Needs device (AC12) | AC12 on the owner's checklist (updated); D02-8 closed |
| S02-7 Validation as you type | Done | 11 PASS | none (D02-6 and D02-7 closed); the S02-19 and S02-8 rows are checked with those stories |
| S02-8 Wildlife acres and the minimum range note | In progress | AC5–AC8: 4 PASS; AC1–AC4 not checked | AC1–AC4 reworked under NFR-15 with S02-19 (observation 36) |
| S02-9 "I prepared this plan myself" | Done | 6 PASS | the Plan screen and edit wizard parts with S02-12 and S02-13 |
| S02-10 Plan documents: more types, several files in one list | Done | 9 PASS, 1 Needs device (AC10) | AC10 on the owner's checklist |
| S02-11 Page photos in the same list | Done | 12 PASS, 1 Needs device (AC13) | AC13 on the owner's checklist |

| Defect | Story | Severity | Status |
| --- | --- | --- | --- |
| D02-1 Terrell's mailing address lines are joined by a space | S02-1 | minor | Closed (round 2) |
| D02-2 An upgrade to version 2 that stops partway can never finish | S02-5 | major | Closed (round 3) |
| D02-3 The foreign key check after the upgrade stops only the first start | S02-5 | minor | Closed (round 3) |
| D02-4 "The ecoregion list couldn't be loaded." fails the contrast guideline | S02-6 | minor | Closed (round 3) |
| D02-5 A saved ecoregion key the data doesn't have breaks the dropdown | S02-6 | minor | Closed (round 3) |
| D02-6 On the property step, an empty end year shows its error before the user reaches it | S02-7 | minor | Closed (round 4) |
| D02-7 The validation table leaves out four Sprint 1 fields | S02-7 | minor | Closed (round 4) |
| D02-8 A saved ecoregion whose name the data has changed keeps the old name | S02-6 | minor | Closed (round 4) |

No new defect in round 4. Observations 33 to 39 are for the developer,
analyst and owner.

## Round 6a: S02-19 batch 2 and S02-17

Run on 2026-11-30 in QA's own worktree after `git reset --hard 89c3a9d`
(the latest `sprint-02` commit: QA round 5, S02-17 and S02-12 merged, and
the architect's review), `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`. Only S02-19
batch 2 (AC10–AC12, AC17–AC20) and S02-17 were checked. S02-2, S02-3 and
S02-10 are round 6b's (another QA agent), and S02-12 waits for a design
change. Read: the batch 2 diff `64f2898..89c3a9d` in `plan_rules.dart`,
`plan_edit_rules.dart` (`checkPlanYears`), `plan_input.dart`,
`entry_validation.dart`, `entry_rules.dart`, `entry_list.dart`,
`dashboard.dart`, `plan_import_service.dart`, `plan_repository.dart`
(`activateDraft`, `saveEdit`), `activities_step.dart`, `practices_step.dart`,
`review_step.dart`, `entry_form_screen.dart`, `entries_screen.dart`,
`plan_dashboard.dart` and `year_providers.dart`; and S02-17's
`schedule.dart` and `three_of_seven.dart`, with every test the two
handoffs name.

### Results of analyze and test

| Check | Before QA (at `89c3a9d`) | After QA (with QA tests) |
| --- | --- | --- |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 1394 passed, 0 skipped | 1419 passed, 0 skipped, 0 failed |
| S02-17's tests and QA's new files with `TZ=America/Chicago` | — | 140 passed (`schedule_test`, `three_of_seven_test`, `three_of_seven_qa_test`, `dashboard_test`, `advice_sources_test`, `advice_sources_qa_test`, and QA's `schedule_qa_test` and `rules_advise_qa_test` files) |
| QA's three new files with `TZ=Pacific/Auckland` and `TZ=UTC` | — | 25 passed in each |

QA added 25 tests in three new files, all passing. No production code or
data file was changed. One comment in an existing QA test was corrected
(below).

- `app/test/core/domain/schedule_qa_test.dart`: 8 unit tests (S02-17 AC1–AC7, AC9, AC11, every window against an independent oracle, and the time zone)
- `app/test/core/domain/rules_advise_qa_test.dart`: 9 unit tests (S02-19 AC11, AC12, AC17–AC19)
- `app/test/features/plan/rules_advise_qa_test.dart`: 8 widget tests (S02-19 AC10–AC12 from step 3 to Home, AC17 and AC19 on the entry form; S02-17 AC1 on Home at four instants near midnight UTC)
- `app/test/features/import/practices_review_qa_test.dart`: comment only. The batch 2 edit pointed to a `plan_saving_test.dart` that doesn't exist; it now names `rules_advise_test.dart` and QA's `rules_advise_qa_test.dart`.

### S02-19 batch 2: AC10–AC12 and AC17–AC20

| AC | Evidence | Result |
| --- | --- | --- |
| 10 | Widget: the developer's `S02-19 AC10: with no activity ticked, the error-level banner shows and Next saves the step and opens step 4` (the error icon, "Recommendation" and S01-5 AC10's 0-of-7 text; no "Tick at least one activity to continue."; `importStep` 4, no activities). QA's changed `QA S01-8 AC18 AC19 (S02-19 AC10)` (4 to 3 to 0, then Next goes on) and `QA S01-9 D01-4` (resumes at step 3 with nothing ticked, then Next goes on). QA: `QA S02-19 AC10 AC11 AC12: with nothing ticked, Next on step 3 and step 4 goes on, step 4 shows no missing-practices advice, Review shows the error-level banner, and Save plan saves version 1 with Home's "No practices" line`. Read: `activities_step.dart` lost `_error` and the check; `StepError` is no longer used anywhere (observation 6a-1). | PASS |
| 11 | Unit: the developer's `S02-19 AC11: the missing practices advice for one, two and three, based on the 3-of-7 rule` and `S02-19 AC11: ticked activities without practices still save step 5` (and with none). QA: `QA S02-19 AC11: none missing gives no advice; one is singular; all seven are joined with commas and "and", in enum order` (caution, Recommendation, `three_of_seven_rule`). Widget: the developer's `S02-19 AC11: ticked activities with no practice get a caution Recommendation above the sections and on Review, "Based on" the 3-of-7 rule, and Next works` (the two-activity text, label, `Icons.warning_amber`, "Based on: Tax Code §23.51(7)…", above the first section; the one-activity text after a practice is added; Review shows it; `importStep` 5). QA's changed round 4 tests: the three-name text on step 4 and on Review, and Habitat control's text after D01-4's path. Read: `completePracticesStep` no longer throws. | PASS |
| 12 | Unit and repository: the developer's `S02-19 AC12` tests in `plan_rules_test.dart` and `plan_repository_test.dart` (no activities, an activity with no practice, and no start year throwing with nothing changed) and S02-12's `S02-12 AC10: a draft with no activities, or an activity with no practice, is saved; one with no start year or an end year before it is refused and nothing changes` (`saveEdit`, which is now built: as a new version with an empty activity, and in place with no activities). QA: `QA S02-19 AC12: checkDraftComplete and checkPlanYears agree: …` (each names only its own problem) and the changed `QA S01-9 AC16 (S02-19 AC12)` tests (service and Review: an end year before the start year still refuses with its message; 0 activities saves). Widget: the developer's `S02-19 AC12: a draft with no activities saves as version 1, and Home shows the error-level banner, every activity "Not in plan" and "No practices in your plan for 2026."` and `… with an activity that has no practice saves as version 1`; QA's wizard walk in AC10's row. | PASS |
| 17 | Unit: the developer's `S02-19 AC17: the date is no longer refused for the plan` and `… entryPlanYearAdvice gives the caution Recommendation based on 96-354, or null in a plan year`. QA: `QA S02-19 AC17: a year the practice is in gives no advice; otherwise a caution Recommendation based on 96-354 that quotes a 200-character description whole` and `QA S02-19 AC17 AC19: validateEntry never refuses for the plan, but tomorrow and a range across Dec 31 still block with their messages`. Widget: the developer's `S02-19 AC17: in a 2024–2028 plan, Brush management dated 2029-03-01 gets the Recommendation for 2029 and saves with its practice and version` (AC17's own example) and `S02-19 AC17: a date in a year the practice isn't in the plan for shows a caution Recommendation based on 96-354, and Save keeps the entry with its practice` ("Based on: Guidelines for …"). QA: `QA S02-19 AC17: a practice limited to [2026] dated in 2025 shows the advice, a 2026 date clears it, a 2025 date brings it back, and Save keeps the practice and the version in effect (Q87)` and `QA S02-19 AC17: unplanned work, in a year with no plan in effect and in a plan year, gets no plan-year advice`. The null `plan_version_id` case (a date before any plan) can't be picked in the form, whose picker starts Jan 1 of the oldest start year (S01-11 AC4); the repository sets it to null (`log_entry_repository_test.dart`, `log_work_data_test.dart`). | PASS |
| 18 | Unit: the developer's six tests in `outside_plan_years_test.dart`. QA: `QA S02-19 AC18: a deleted entry, or one from another year, is in no group; a key of the year's practices stays with it even when savedPractice knows it; savedPractice is never asked about unplanned work` (a key no saved version has is unplanned), `… with no plan in effect for the year, a saved practice's entry row is "Outside plan years", not "Unplanned"…` and `… outside-plan-years work never moves progress or 3-of-7: the year's dashboard is the same with or without it` (five entries for a practice limited to 2027: same statuses, labels and 3-of-7 states; census stays "Not in plan"). Widget: the developer's `S02-19 AC18: Home lists work … under "Outside the plan's years", after "Unplanned work", and Entries shows the chip` (text, row texts, order on screen, chips) and `… with no work outside the plan's years, the section is absent`; QA's changed `dashboard_qa_test.dart` row ("Outside plan years"). Read: `propertyPlansProvider` holds saved versions only (no drafts), so `latestPractice` matches AC18's "saved versions". | PASS |
| 19 | Unit: the developer's `S02-19 AC19` tests in `validation_table_test.dart` embed the six "Advises" rows that exist (the acreage note, none ticked, a missing practice, a target over total acres, the catalog window, the plan year) and S02-7's table of blocking rules. The "every row blocks" test only checks that each blocking message is non-empty, and two Advises rows check a trivial `null` error (observation 6a-3); the real evidence is S02-7 AC1's boundary test of the same table and the screens' tests. QA checked each "Advises" row on its screen: AC10, AC11, AC12 and AC17 above, S02-7 AC9's warning, S02-8 AC6's note and batch 1's AC9 (all pass). QA checked the owner's blocking list against the code and tests: numbers and ranges, lengths and required fields (S02-7's table and its widget tests, all passing); an end before its start (`entryRangeError`, and the plan's end year on Review); wildlife acres over total acres or without a total (`QA S02-19 AC19: wildlife acres over total acres, or without a total, and zero or negative amounts still block with their messages`, plus S02-8's round 5 tests); future entry dates and ranges crossing Dec 31 (QA's unit test in AC17's row, and `QA S02-19 AC17 AC19 AC20: with the advice showing, a range across Dec 31 is still refused with its message and nothing is saved, and the date picker ends today`); the Q85 data-shape checks (start year required, unit required, times a year; S02-7's tests); and S02-12's effective date and change note (`QA S02-19 AC19: a new version's effective date and change note (S02-12) still block`). Nothing else blocks: `grep` finds no remaining refusal for no activities, a missing practice or the plan's years in `lib/` (`noActivities`, `activitiesWithoutPractices` on the exception, `missingPracticesMessage` and `practiceNotInPlanMessage` are gone), and `log_entries`' same-year CHECK is unchanged (no schema change). | PASS |
| 20 | Manual, Needs device: airplane mode, a plan with 3 activities and one without practices, an entry outside the plan's years, the offline "Source"/"Based on" links, and tomorrow and a range across Dec 31 refused. The parts that can run on the host pass (AC10–AC12, AC17, AC19 above; the offline message through the real opener in round 5). On the owner's checklist below. | Needs device |

Batch 1 (AC1–AC9) passed in round 5 and its tests still pass. AC7's Plan
screen part is still checked with S02-13. AC13–AC16 were removed by the
owner's refinement.

**Earlier tests changed at the merge and for batch 2.** Each was read
against its criterion:

- `advice_sources_qa_test.dart` (QA round 5), three edits:
  - AC9's Recommendation tests now use `_catalogWithoutTpwdSources` (the
    bundled `practices.json` with `tpwdRef` and `references` removed), as
    S02-3 now gives every practice a source. The new `QA S02-19 AC9 with
    S02-3` test checks the bundled, sourced case on five real practices
    (no label, "Source: <first reference's title>", gone once the start
    month changes). The editor's guideline test runs both forms. Right,
    and stronger than before: both forms of AC9 are now covered on real
    data.
  - AC7's on-track text expects "3 months" on Oct 1 and "1 month" on
    Dec 31, which is S02-17 AC1's count. The clock is noon UTC, so the
    date is the same in the Americas. Right; the colors, label and link
    checks are unchanged.
- `plan_edit_rules_test.dart` (`checkPlanYears`): the
  `.having(noActivities, isFalse)` check went with the field. The test
  still checks both refusals and three valid cases. Nothing weakened that
  still exists; QA's new `checkDraftComplete and checkPlanYears agree`
  test adds the missing "names only its own problem" checks.
- The batch 2 changes to QA's tests (`import_wizard_qa_test`,
  `practices_review_qa_test`, `plan_import_service_qa_test`,
  `plan_repository_qa_test`, `plan_rules_qa_test`,
  `entry_validation_qa_test`, `validation_qa_test`, `dashboard_qa_test`):
  each turns a refusal the criteria removed into "goes on" or "saves",
  and keeps every check that still applies (the end year before the
  start year on the service, the repository and Review; the future date;
  D01-4's resume at step 3). `validation_qa_test` now also checks the
  advice appears and goes. Agreed. One stale file name in a comment was
  fixed (above).

**S02-19: Done.** Batch 1 (AC1–AC9, round 5) and batch 2 (AC10–AC12,
AC17–AC19) pass; AC20 is Needs device (a phone in airplane mode).

### S02-17: Schedule rules (domain)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unit: the developer's `S02-17 AC1` tests (Oct 1 and Oct 31 "3 months", Nov 1 and Nov 30 "2 months", Dec 1 and Dec 31 "1 month"; the time of day; S01-5 AC6 unchanged on Sep 30, with 3 on track and for a past year; an empty plan in December; the advice keeps its kind, level and reference) and the changed `S01-5 AC7 (changed by S02-17 AC1)` and `QA S01-5 AC7` tests. Widget: the developer's Home tests on 2026-11-30 and 2026-12-01, and QA round 5's Oct 1 and Dec 31 tests. QA: `QA S02-17 AC1: at <instant> Home's on-track warning follows the local date` for 2026-10-01, 2026-11-01, 2026-12-01 and 2027-01-01 at 03:00 UTC (in Chicago: Sep 30 no warning, Oct 31 "3 months", Nov 30 "2 months", Dec 31 "1 month left in 2026"; in UTC: Oct 1, Nov 1, Dec 1, and Jan 1 with no warning), and the unit `QA S02-17 AC1 AC6: with today taken as the local date of an instant near midnight UTC, …`. | PASS |
| 2 | Unit: the developer's `S02-17 AC2` test (every month, Feb 29, Dec 31 23:59:59). QA: `QA S02-17 AC2: every day of 2026, including the days daylight saving starts and ends, gives 13 - the month`. | PASS |
| 3 | Unit: the developer's `S02-17 AC3` test (AC3's six practices in December: burning "Opens this month", brush, feeders and harvest records with no tag, in enum then plan order, with status and progress label; nest boxes and cool-season plots left out), the missing-progress and wrong-year tests. QA: `QA S02-17 AC3 AC4: for all 144 windows in each month, the agenda holds exactly the windows that contain the month, in activity enum order then plan order, with the oracle's tag` (an oracle written without `containsMonth`, activities mixed in plan order). | PASS |
| 4 | Unit: the developer's `S02-17 AC4` tests (January 2027 with 2027 progress: harvest records "Closes", nest boxes "Opens", the others none, 2027's statuses; May–May "This month only" and in no other month; Jan–Dec and Feb–Jan never tagged; `agendaTag` over all 144 windows; Dec–Feb and Nov–Jan across the year end; Feb of a leap year). QA: the 144-window oracle above and `QA S02-17 AC3 AC4 AC11: across the year end, an Aug–Feb practice Done in December 2026 is Done in December's agenda but Not started in January 2027's, and scheduledThisMonth follows each year` (2026's progress for January 2027 is refused). | PASS |
| 5 | Unit: the developer's `S02-17 AC5` tests ([2027] in no 2026 month; no version; ended plan years and practices limited to another year; no practices). QA: `QA S02-17 AC5: a 2024–2026 plan has an agenda in December 2026 and none in January 2027; a practice limited to [2026, 2028] skips 2027` (also for overdue). | PASS |
| 6 | Unit: the developer's `S02-17 AC6` tests (May–Sep on Sep 30, also at 23:59:59, and Oct 1 with `windowEndedOn` 2026-09-30; In progress overdue, Done not; a target partly met; wrong-year progress refused; S02-16's dropped practice). QA: `QA S02-17 AC6 AC7 AC9: for all 144 windows on every day of 2026, 2027 and 2028, a practice is overdue exactly when its window ended before today, with the oracle's windowEndedOn, oldest first then plan order` (at 00:00 and 23:59:59 each day; `windowEndedOn` is UTC). | PASS |
| 7 | Unit: the developer's `S02-17 AC7` tests (Dec–Feb, Nov–Jan and Aug–Feb on every day of 2026 and 2028; Jan–Dec and Feb–Jan). QA: `QA S02-17 AC7: on Jan 1 nothing is overdue; on Dec 31 every window without December is (66 of 144), and none that wraps the year end or covers it` and `… a Dec–Feb practice Not started in 2026 isn't overdue on 2027-03-01 under 2027's progress either`. | PASS |
| 8 | Unit: the developer's `S02-17 AC8` tests (AC8's example, oldest first even against plan order; ties keep plan order, not activity order). QA: the oracle test's order check on every day. | PASS |
| 9 | Unit: the developer's `S02-17 AC9` test (Feb 29 and Mar 1, 2028; Feb 28, 2027). QA: the oracle test over 2027 and 2028. | PASS |
| 10 | Unit: the developer's `S02-17 AC10` tests ([2027] on every day of 2026, in 2027 and not in 2028; no version, ended years, no practices). QA: the [2026, 2028] case in AC5's row. | PASS |
| 11 | Unit: the developer's `S02-17 AC11` tests (the agenda less Done items, same order and items; Feb 29; all Done, no version, no practices; never both scheduled and overdue on any day of 2026). QA: the year-end case in AC4's row. | PASS |

Time zone. `overduePractices`, `scheduledThisMonth` and `monthsLeftInYear`
read the given date's own year, month and day fields (`dateOnly`), and Home
passes `localToday(clock)` (the UTC clock turned local), so the rules
follow the device's calendar day. The S02-17 test files above all pass with
`TZ=America/Chicago`. As an extra probe, with `TZ=Pacific/Auckland`
(UTC+13 in summer) two of the developer's `dashboard_test.dart` tests fail
(`S01-10 AC5: on 2026-09-30 it does not show` and `… on 2026-11-30 Home
says "with 2 months left"`): their clock is noon UTC, which is already the
next day there. That is the fixture, not the app (observation 6a-4).

Review: `schedule.dart` is pure Dart (only `core/domain` imports, covered
by `no_flutter_imports_test`), reads no database and needs no network. No
secrets. No dead code. The sort breaks ties by plan index explicitly.

**S02-17: Done.** All 11 criteria pass.

### Observations (round 6a, not defects)

- **6a-1, dead code (S02-19).** `StepError` in `wizard_layout.dart` has no
  caller left, and its doc comment still quotes "Tick at least one activity
  to continue.". Remove it, or keep it for a later refusal and fix the
  comment.
- **6a-2, two copies of one rule (S02-19, S02-12).** `checkDraftComplete`
  (`plan_rules.dart`, used by `activateDraft`) and `checkPlanYears`
  (`plan_edit_rules.dart`, used by `saveEdit`) now do the same thing. QA's
  test checks they agree; one could call the other.
- **6a-3, thin AC19 unit tests.** In `validation_table_test.dart`, `S02-19
  AC19: every row of the rules table blocks` only checks that the expected
  messages are non-empty, and the "None ticked" and "A ticked activity with
  no practice" rows check a constant `null` error. The criterion is met by
  S02-7 AC1's boundary test and the screen tests, so this is not a defect.
- **6a-4, time zones east of UTC+12 (tests only).** Widget tests that set
  the clock to noon UTC assume the device is within 12 hours of UTC. All
  pass in UTC and America/Chicago (the owner's zone and CI's). QA's new
  tests compute their expectations from `toLocal()` and pass in
  Pacific/Auckland too.
- **6a-5, for the analyst (S02-18).** `overduePractices` doesn't look at a
  version's effective dates, as S02-17's notes say. So a practice that a
  mid-year version adds (say, from Jul 1) with a Mar–May window is overdue
  from the day the version takes effect, although its window ended before
  the version existed. S02-18 might want "Window ended before this plan
  version" or to leave such practices out.
- **6a-6, for the analyst (S02-16).** The entry form's plan-year advice
  and Home's grouping use the version that counts for the year (today's
  version in the current year). A practice that v1 had and v2 dropped, with
  an entry dated while v1 was in effect, shows the "isn't in your plan"
  advice and sits under "Outside the plan's years", while the repository
  links the entry to v1. The handoff says so; S02-16's retired practices
  are where this is settled.

### Defects (round 6a)

None. QA round 6a found no new defect in S02-19 batch 2 or S02-17.

### Owner's device checklist for S02-19 AC20

On an Android phone with the APK from this sprint's build:

1. Turn on airplane mode.
2. Start the guided import for a property with no plan. On the property
   step enter last year as both the start and the end year (so this year
   is outside the plan's years). On step 3 tick Habitat control,
   Supplemental water and Census counts. Next works.
3. On step 4 add a practice under Habitat control (e.g. Brush management)
   and one under Census counts only. Check the caution Recommendation
   above the sections says "Supplemental water has no practice yet, so it
   can't count toward 3-of-7. Add one, or go back and untick it." with
   "Based on: Tax Code §23.51(7)…". Tap Next: Review opens and shows it
   again.
4. Tap "Save plan": "Plan saved as version 1".
5. Tap the "Based on" link: S02-4's offline message shows, with "Copy
   link".
6. On Home choose last year with the year button, tap "Log work" and pick
   Brush management. Change the date to a day this year. Check the
   caution Recommendation under the date: "Brush management isn't in
   your plan for <this year>, …" with "Based on: Guidelines for
   Qualification of Agricultural Land in Wildlife Management Use
   (96-354)". Tap that link: the offline message shows.
7. Tap Save: it works, and in Entries (this year) the entry has the chip
   "Outside plan years", not "Unplanned".
8. In the date picker, tomorrow can't be chosen. With "Date range" on,
   choose Dec 30 last year to Jan 2 this year and tap Save: "A date range
   must stay within one year. Log each year's part separately." shows and
   nothing is saved.
9. Turn airplane mode off. Nothing above needed the network.

### Sprint 2 status after round 6a (S02-19 and S02-17 only)

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-17 Schedule rules (domain) | Done | 11 PASS | observation 6a-5 for S02-18 |
| S02-19 Rules advise with a source, never block | Done | 15 PASS (AC1–AC12, AC17–AC19), 1 Needs device (AC20); AC13–AC16 removed | AC20 and batch 1's links on the owner's checklist; AC7's Plan screen with S02-13; observations 6a-1 to 6a-3 and 6a-6 |

## Round 6b: S02-2, S02-3 and S02-10

Round 6b ran on 2026-11-30 (03:35 to 05:00 UTC) in its own worktree, after
`git reset --hard 89c3a9d` ("Architecture: foundations review of Sprints
1-2"), with Flutter 3.50.1, `flutter pub get` and `dart run build_runner
build --delete-conflicting-outputs` (the tree stayed clean). The data,
tools and code under test are the developer's batch in `a92f306` to
`0defa07` (WIP checkpoints, merged at `c7a4ee7`). S02-12, S02-17 and S02-19
were not verified here (round 6a has S02-17 and S02-19).

| Story (round 6b) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-2 re-check (Q84 names, observation 33) | 9 (AC1, AC2, AC6, AC7 re-checked; the rest unchanged) | 9 | 0 | 0 | Done |
| S02-3 Starter catalog checked against TPWD, with reference links | 11 | 11 | 0 | 0 | Done (D02-30 open, minor, non-blocking) |
| S02-10 re-check (observations 38 and 39) | 2 observations | 2 resolved | 0 | 0 | Done (AC10 still Needs device) |

### Results of analyze and test (round 6b)

| Check | Before QA (at `89c3a9d`) | After QA (with QA tests) |
| --- | --- | --- |
| `git status --porcelain` after `pub get` and `build_runner` | empty | only QA's 4 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` | 1394 passed (the coordinator's run) | 1417 passed, 1 skipped (D02-30), 0 failed |

QA added 24 tests in four new files. No production code, data file or
existing test was changed.

- `app/test/core/catalog/catalog_tpwd_qa_test.dart`: 6 unit tests (S02-3
  AC1–AC4, AC8, AC9 against version 1, the review and QA's reading of TPWD;
  one skipped for D02-30)
- `app/test/features/import/catalog_version_qa_test.dart`: 4 widget tests
  (S02-3 AC7 with the real catalogs, one per changed practice)
- `app/test/core/catalog/ecoregion_names_tpwd_qa_test.dart`: 2 unit tests
  (S02-2 AC1 and AC2 after the Q84 re-check)
- `app/test/features/import/attach_bar_qa_test.dart`: 12 widget tests
  (S02-10 observation 38 with Roboto at 320, 360 and 411 dp and 1.0x, 1.3x,
  1.5x and 2.0x text)

`flutter test --run-skipped test/core/catalog/catalog_tpwd_qa_test.dart`
fails the D02-30 test, as it should until the review is corrected.

### What QA downloaded (untrusted, outside the repository)

Each set went into its own new folder in QA's scratch space. Nothing from
them was run; text came from `pdftotext` and `sed`, and QA's Python scripts
ran with `-I` from a separate folder.

- With `curl`, at 03:40 UTC: the 32 addresses in `tool/catalog/tpwd_sources.txt`,
  every one HTTP 200 with no redirect (the agricultural land page, the seven
  guideline pages and complete PDFs, PWD-885, the appraisal regions map,
  EP/XT's seven Appendix A PDFs and Appendices L, N, O, P, Q and S,
  Pineywoods' Appendix A Habitat Control and "Wild Pigs").
- The same list again with the developer's `tool/catalog/fetch_tpwd.dart`
  and `extract_tpwd.dart` into another new folder: 32 fetched, "0 not 200".
- 96-354 from comptroller.texas.gov (HTTP 200, SHA-256 `eea2f54fe45aebc5…`,
  the same file as round 4).
- TPWD's Private Lands "Publications and Forms" page, to look for
  practice-specific pages (AC8).

### S02-2 re-check: TPWD names (Q84) and the build script (observation 33)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-2 AC1: …` (developer, updated) and `QA S02-2 AC1 AC2 AC3: …` (round 4, updated by the developer: eight sources, dates 2026-11-30). New: `QA S02-2 AC1 (Q84): the sources are 96-354 for the ranges and the seven TPWD guidelines, each named with its cover title` (ids in order; each URL is the PDF its guideline page links as the complete document; each name is "Texas Parks and Wildlife Department, Comprehensive Wildlife Management Planning Guidelines for the <cover's ecoregions> Ecological Region(s)"; each guideline is used by a name, and no name uses 96-354). Every range's source is still 96-354, `retrievedOn` 2026-11-30 is not after `updated` 2026-11-30. | PASS |
| 2 | `S02-2 AC2: … each with its name from TPWD's guidelines` and new `QA S02-2 AC2 (Q84): each ecoregion keeps its Q79 key and has the name, guideline and guideline page QA read on TPWD's site; only Trans-Pecos changed its name`. Manual (wording), in QA's own downloads: the agricultural land page lists "Edwards Plateau and Cross Timbers & Prairies", "Gulf Prairies and Marshes", "High Plains and Rolling Plains", "Pineywoods", "Post Oak Savannah and Blackland Prairie", "South Texas Plains" and "Trans-Pecos"; each complete PDF's cover (page 1) gives the same ecoregion names, followed by "Ecological Region(s)". All ten names are on those covers as written, except "Cross Timbers and Prairies", which the EP/XT cover writes with "&" and page 4 writes "Cross Timbers and Prairies Ecological Region" (QA read page 4). In the EP/XT text QA counted "Cross Timbers and Prairies" 21 times and "Cross Timbers & Prairies" 7 times; in POBL "Blackland Prairie" (not followed by "s") 24 times and "Blackland Prairies" 12 times; in TP "Trans-Pecos" 104 times and "Trans Pecos" 16 times (QA's `pdftotext -layout` counts; the developer's differ a little, in the same direction). So the developer's choices follow TPWD. Keys: the same ten as round 4 in the same order (`git diff df3983a 89c3a9d -- app/assets/catalog/ecoregions.json` changes only names, sources, `recheck`, `guidelinesUrl` and dates), so saved properties keep their ecoregion (Q79). `recheck` is false for all ten, each with its own guideline's page as `guidelinesUrl`. | PASS |
| 3, 4, 5, 8, 9 | Unchanged since round 4; the developer's and QA's tests for them pass at `89c3a9d` (Exhibit 3's region "Trans Pecos" is kept beside the name "Trans-Pecos", and `QA S02-2 AC3: …` expects that). | PASS |
| 6 | The build's printed lists (below) give every name with its TPWD source and PDF page, Q79's table region by region, no ecoregion without a range and no unmapped region. No county is read from a map: TPWD's `WLAppraisalRegions_MinAcreage.pdf` is the Exhibit 3 map (QA's text extraction gives map labels only), so the file still has no `counties` (Q81). | PASS |
| 7 | Ranges unchanged since round 4's manual check; each name matches its recorded TPWD source (AC2). | PASS |

**Rebuild.** From the worktree root:
`dart run tool/ecoregions/build_ecoregions.dart <96-354 folder> --retrieved-on=2026-11-30 --tpwd=<fetch_tpwd folder> --updated=2026-11-30 --out=<scratch>/ecoregions.json`
exits 0, prints each name with "tpwd_guidelines_…, PDF p. N" (page 4 for
Cross Timbers, page 1 for the others) and writes a file **byte-identical**
to `app/assets/catalog/ecoregions.json` (SHA-256 `b187893f…6e2d` for both).

**Observation 33: wrong inputs.** Each on a fresh copy of `tool/`,
`app/lib/core/{catalog,domain}` and `counties.json` in QA's scratch space,
with an output file that must stay unchanged when the build refuses:

| Input | Result |
| --- | --- |
| A `part` that isn't one of AC3's four ("in the west") | exit 1, "part … isn't one of …", not written (was written in round 4) |
| A region given to two ecoregions (Rolling Plains also under High Plains) | exit 1, "… is given to both high_plains and rolling_plains", not written (was written) |
| A region cut short at its start ("Texas Plains", in both CSVs) | exit 1, "Exhibit 3 has no row "Texas Plains 25 50"", not written (was written) |
| A `max` of "abc" | exit 1, "unreadable row …" in the list, not written (was a stack trace, exit 255) |
| 16.7 changed to 16.8 | exit 1, not written |
| "Trans Pecos" as the name with TPWD's TP guideline | exit 1, "isn't on page 1 of tpwd_guidelines_tp" |
| Cross Timbers' name page changed from 4 to 1 | exit 1, "isn't on page 1 of tpwd_guidelines_epxt" |
| Pineywoods' name source changed to the TP guideline | exit 1, not on that page |
| `name_pdf_page` 999 | exit 1, not on page 999 |
| An unknown name source | exit 1 |
| One range with a part; two ranges with the same part; two ranges, one without a part | exit 1 each, "one range has no part, and two or more each have their own" |
| `name_pdf_page` 0 | **exit 255** (`RangeError` at `pages[page - 1]`), not written; observation 60 |
| A name cut short ("Pecos" for "Trans-Pecos") | **exit 0, written**: the page check is a substring match; the bundled tests (Q79's names) refuse the file; observation 60 |
| A key changed ("transpecos") | **exit 0, written**: the script doesn't know Q79's keys; the bundled tests refuse the file (Q79) |

So the four cases of observation 33 are fixed. The three cases left (bold)
write nothing wrong that CI wouldn't catch, or write nothing at all.

### S02-3 Check the starter catalog against TPWD's guidelines, with reference links

Read: the review, `practices.json` version 2 (and version 1 from
`df3983a`), `catalog.dart`'s `tpwdRef` and `references` parsing,
`check_links.dart`, `fetch_tpwd.dart`, `extract_tpwd.dart`,
`tpwd_sources.txt`, and the developer's tests. QA compared version 1 and 2
field by field with its own script: the only differences besides `tpwdRef`
and `references` are the four changes below; keys, order, names,
activities and units are the same.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Manual: the review lists the documents consulted (title and URL, "All retrieved on 2026-11-30"), the method, and 49 rows with key, name, unit, window, frequency, TPWD source and finding (13 Matches, 4 Changed, 32 No TPWD default, each with a one-line reason). Unit: `S02-3 AC1 AC4: the review has one row per practice, and its unit, window and frequency match the file` and new `QA S02-3 AC1 AC4: the review's rows give the file's names, and its "Changes in version 2" table lists exactly the four changes, with version 1 and 2 values that match`. QA checked the cited text in its own downloads: every practice's section heading is on the page its first Appendix A (or PWD-885, or complete-PDF) link opens (QA's script, all 49), and the quotes in the change table and in the differences table are in TPWD's text on the pages given (EP/XT pp. 11 and 119, GPM p. 113, HPRP pp. 117 and 125, TP p. 30, EP/XT p. 34, Appendix L p. 2, Appendix N p. 4, Appendix Q p. 3, PWD-885 pp. 9 and 10; each guideline's Appendix F census period). Two citations are wrong: D02-30. | PASS (D02-30, minor) |
| 2 | Manual and unit: new `QA S02-3 AC2: against version 1, no key is removed, renamed or moved, no name, activity or unit changes, and only the four reviewed values differ` (version 1 embedded as QA read it). Each change is stated the same way across TPWD (below). Ecoregion-specific values (burn cycles, stand count length, Appendix F dates, half-cutting, woody cover, hay meadows, fire ants) are noted and not applied. | PASS |
| 3 | `S02-3 AC3: the 11 calendar practices keep the requirements' windows` and new `QA S02-3 AC3: the review lists the calendar practices TPWD differs on, and accounts for every one of the 11` (the differences table lists prescribed burning, warm-season food plots, spotlight counts and the game-camera survey; the other seven are named as having no TPWD window or as matching; every calendar window equals version 1's). "Candidates to add" is present, and nothing was added (49 practices). | PASS |
| 4 | `S02-3 AC4: version 2, …`, `… every practice has a tpwdRef`, `… the changed values are the review's four changes`, and new `QA S02-3 AC4: every tpwdRef names a section that one of the practice's links opens at, and the review cites the same heading` (the QA script the AC asks for, as a test; with the AC1 and AC2 tests above it compares the file with the review field by field). `source` names the guidelines, Appendix A and PWD-885 with URLs, "retrieved 2026-11-30", and "Check again against TPWD yearly". | PASS |
| 5 | `S02-3 AC5: absent gives null; a trimmed string is kept` and `… an empty, padded or non-string value throws in S01-3's format` (empty, spaces, padding either side, a number, a bool, a list, an object, null). | PASS |
| 6 | The diff of `catalog_test.dart` and `catalog_qa_test.dart`: version 2, 2026-11-30, the four changed rows (each commented), browse surveys a fourth wrapping window; AC2's counts and AC4's calendar windows unchanged (AC5's Jan–Dec check leaves out only TPWD's two windows). | PASS |
| 7 | `S02-3 AC7: …` (developer, a fixture version 2) and new `QA S02-3 AC7: <key> saved with version 1's defaults keeps them in the editor and after Save under the bundled version 2; added again, it gets version 2's`, for cowbird control, browse surveys, stand counts and daylight herd composition: the editor shows Jan–Dec and Ongoing/Once, the stored row is unchanged after Save, and "Add from catalog" gives Mar–May, Dec–Feb, 5 and 3 times a year. | PASS |
| 8 | Unit: `S02-3 AC8: every practice has one to three TPWD links …` and `… a practice's first link is TPWD material about that practice …`, and new `QA S02-3 AC8 AC9: every link is one of the 18 addresses QA found answering 200 without a redirect, titled with TPWD's own link text (plus the edition for an Appendix A section)` (each title is the link text on TPWD's epxt2010, pwood2010 or agricultural land page, or the page's title; every fragment is `page=<n>` on a PDF). Manual (choice of links): every practice has two or three links, the first one about that practice (its Appendix A section at the right page, or TPWD's own appendix or page: Q, N, L, PWD-885, the complete EP/XT guideline, Pineywoods' Timber Management); "Wild Pigs" for feral hogs, Appendices O, P and S where they apply. TPWD's agricultural land page and Private Lands "Publications and Forms" page link no practice-specific pages beyond these, so the guideline sections are the right choice. | PASS |
| 9 | QA ran `dart run tool/catalog/check_links.dart` from the worktree root at 03:46 UTC on 2026-11-30: 18 distinct URLs, "18 OK, 0 failed", exit 0 (the handoff's run: the same). On a scratch catalog it reported "FAIL 301 -> …/agricultural_land/" for the address without its final slash and "FAIL 404" for a missing PDF, and exited 1. QA's own `curl -sIL` of the same 18 addresses: each 200 with no redirect. | PASS |
| 10 | `S02-3 AC10: …` (seven tests: absent; in order; exactly 100 characters; not a non-empty list of objects, including null and `[]`; a missing, empty, padded, 101-character or numeric title; http, `www.`, a look-alike host, another host with TPWD in the path, a space or trailing space; a repeated URL in one practice, two `#page=` anchors allowed; a URL shared by two practices allowed). The parser refuses any whitespace, not only spaces. | PASS |
| 11 | Manual, with network access. QA opened (requested and read) the links of 13 practices, at least one per activity: prescribed burning and forest management (habitat control), pond construction (erosion control), cowbird control, feral hog control and fire ant control (predator control), troughs and drinkers (water), warm-season food plots (food), snags (shelter), spotlight counts, stand counts, browse surveys and incidental observations (census). Each answered 200 with no redirect, and each is TPWD material on that practice: the practice's heading on the linked page (for example "Prescribed Burning" on Habitat Control p. 2, "Timber Management" on Pineywoods' Habitat Control p. 3, "TRAP OPERATION: Traps are permitted to operate from March 1 to May 31" on Appendix Q p. 3, "Stand counts of deer (5 one hour counts per stand required)" on PWD-885 p. 9, "Standardized Incidental Observations" on EP/XT p. 34), or a whole TPWD appendix or page on it (Wild Pigs, Appendices O, P, S, L, N). QA's script then checked all 49 practices the same way. | PASS |

**The four changed defaults against the TPWD pages they cite** (QA's own
downloads, text by `pdftotext`):

| Practice | Change | What TPWD says | Agrees |
| --- | --- | --- | --- |
| `cowbird_control` | window Jan–Dec to Mar–May | All seven complete guidelines: "TRAP OPERATION: It is suggested that traps be operated from March 1 to May 31 ONLY." Appendix Q, p. 3: "Traps are permitted to operate from March 1 to May 31 ONLY." | Yes |
| `browse_surveys` | window Jan–Dec to Dec–Feb | All seven: "BROWSE UTILIZATION SURVEYS Annually (normally during the winter) examine deer browse species …". PWD-885 p. 9 lists browse surveys with no dates. | Yes, with "winter" read as Dec–Feb (observation 61) |
| `stand_counts` | frequency Once to 5 times a year | PWD-885, p. 9: "Stand counts of deer (5 one hour counts per stand required)." Five guidelines (not HPRP, TP): "On smaller tracts, as least five separate, two hour counts … from deer stands". | Yes (count); the length differs, as the review notes |
| `daylight_herd_composition` | frequency Once to 3 times a year | All seven: transects "along 5 mile minimum lines and run at least 3 times". Six add "or through other standardized methodology to obtain at least 100 observations"; HPRP doesn't (D02-30). | Yes |

**The requirements' windows are otherwise kept.** Only the two windows
above changed, and neither practice is in the seasonal calendar. The 11
calendar practices keep the requirements' windows; where TPWD differs it is
listed for the owner, not changed (Q34 is still open):

- **Prescribed burning (Dec–Mar):** TPWD sets no window; summer burns are
  described (EP/XT p. 119 "avoid burning during June and early July"; GPM
  p. 113 finish "by late February" where prairie chickens are present).
- **Warm-season food plots (Mar–May):** Appendix N p. 4 "Most plantings
  should be made after April 15th. Some varieties of peas can be planted
  into mid-summer".
- **Spotlight counts (Aug–Oct):** Appendix F census periods QA found:
  EP/XT "August 1-October 15"; GPM "beginning on August 15th and continuing
  until bow season"; HPRP, PW, POBL, STX "August 1-September 15"; TP "late
  August, September and October".
- **Game-camera survey (Aug–Sep):** no camera window; the census periods
  above run into October in EP/XT, GPM and TP.

QA found no other difference the review leaves out.

### S02-10 re-check: observations 38 and 39

| Observation | Evidence | Result |
| --- | --- | --- |
| 38, step 1's bar at large text | Read the diff: the empty state's only action is now an `Expanded` with the `TextButton` aligned right and its label `textAlign: TextAlign.end`, inside `WizardStepBody`'s `Row`, so the label can wrap. The list state's bar is unchanged (`stepActions`, "Next" only). Developer's test: `S02-10 AC2 (QA observation 38): on a 320 dp screen at 1.0x, 1.5x and 2.0x text, …` (test font). New QA tests with Roboto loaded from the SDK, the font round 4 measured with: `QA S02-10 AC2 (observation 38): with Roboto on a <320/360/411> dp screen at <1.0/1.3/1.5/2.0>x text, step 1's empty state doesn't overflow, "Continue without a document" stays on screen, at least 48 dp tall, and goes on to step 2` (12 cases; at 1.0x the label is one line, proving Roboto is in use; at 2.0x on 320 dp it wraps to two or more lines; no line is cut off; "Choose documents" and "Choose page photos" still show). Round 4 measured an overflow of 11 px at 1.5x and 99 px at 2.0x on 320 dp with the old bar. | Resolved |
| 39, `attachDocument` | `grep` finds no `attachDocument` in `app/lib/`; `PlanImportService` keeps `attachFiles`, which the wizard calls. The tests' one-file shorthand is the `AttachDocument` extension in `test/support/test_app.dart`, calling `attachFiles`; eight test files use it and pass. | Resolved |

S02-10's criteria are unchanged and its tests pass at `89c3a9d`; AC10 is
still `Needs device`.

### Defect found in round 6b

#### D02-30 The catalog review cites one page wrongly and overstates one quote

- **Story:** S02-3 (AC1). **Severity:** minor (documentation only; the
  data, links and every practice row's source are right). Non-blocking.
- **Where:** `docs/catalog/practices-review.md`.
- **Steps:** open `https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0788.pdf`
  and run `pdftotext -f 121 -l 121` and `-f 157 -l 157` on it; search the
  High Plains and Rolling Plains guidelines (`pwd_bk_w7000_0793.pdf`) for
  "100 observations".
- **Expected:**
  - "Ecoregion variations noted", fire ant control: "during spring-fall"
    with the page it is on, EP/XT PDF p. 121 (Appendix J, "Nongame
    Wildlife Management Recommendations": "Fire ant control - Control fire
    ants using bait (such as Logic) or other approved product during
    spring-fall.").
  - The `daylight_herd_composition` row and the "Changes in version 2"
    table: "run at least 3 times" in all seven guidelines, and the
    "at least 100 observations" option in six (HPRP's text stops at "run
    at least 3 times.").
- **Actual:** the review says "EP/XT p. 157"; page 157 is Appendix P's fire
  ant text and has no "spring-fall". It says the 100 observations option is
  in "All seven guidelines".
- **Failing test (skipped):** `QA S02-3 AC1 (D02-30): the review's
  citations match TPWD's text: …` in `app/test/core/catalog/catalog_tpwd_qa_test.dart`.
  Un-skip it with the fix.
- **Fixed (developer, 2026-11-30):** in `docs/catalog/practices-review.md`,
  "Ecoregion variations noted" now cites fire ant control's "during
  spring-fall" as EP/XT p. 121 (Appendix J, "Nongame Wildlife Management
  Recommendations"). The `daylight_herd_composition` row and the "Changes in
  version 2" row say "run at least 3 times" in all seven guidelines and the
  "at least 100 observations" option in six (all but HPRP). The test's
  `skip:` is removed and it passes; it failed before the fix, which is why
  it was skipped.
- **Verified (QA, round 7, 2026-11-30):** Fixed. The review reads as
  expected above, and the un-skipped test passes in UTC and in Central
  time. See "Round 7".

### Observations (round 6b)

Numbered from 60, so they don't clash with round 6a's.

60. **S02-2, the build script's remaining gaps** (observation 33 follow-up).
    A `name_pdf_page` of 0 adds "unreadable name_pdf_page" and then throws
    a `RangeError` at `pages[page - 1]` (exit 255, nothing written); the
    check should skip the page lookup when `page < 1`. The TPWD name check
    is a substring match on the page, so a name cut short ("Pecos") or a
    changed key is written; the bundled tests refuse both (Q79's table), so
    CI catches them. A whole-word match would close the first.
61. **S02-3, "winter" as Dec–Feb (for the owner, with Q34).** TPWD says
    browse surveys are made "Annually (normally during the winter)". The
    catalog reads that as Dec–Feb, which the review states. That is an
    interpretation, not TPWD's wording: Jan–Feb or Dec–Mar would also fit,
    and the window now wraps the year end. The owner may want to confirm it
    with Q34.
62. **S02-3, `fetch_tpwd.dart` dates a failed run.** It writes
    `retrieved-on.txt` with today's date even when some downloads failed
    ("N not 200"), and `build_ecoregions.dart` reads that date for the TPWD
    sources. A name whose PDF is missing is still refused ("no text for
    …"), so the effect is only a date on a partial run. Harmless today.
63. **S02-3, link checks download whole PDFs.** `check_links.dart` drains
    each body (the EP/XT PDF is 5.3 MB) to read its status. A `HEAD`, or
    closing the response after the headers, would be lighter for the
    yearly check. Not a criterion.

### Owner's device checklist for round 6b

Use a debug APK built from the commit under test.

1. **S02-10, observation 38 (replaces step 8 of the S02-10 AC10 and S02-11
   AC13 checklist).** In Android's display settings, set the largest font
   size, start a new import and look at step 1 with nothing attached.
   Expect "Continue without a document" to wrap onto two or more lines at
   the right of the bottom bar, with no striped warning band, and tapping
   it to go to step 2.
2. **S02-3 links.** Open "Add from catalog" for Predator control and tap
   "Learn more" on "Cowbird control". Expect three links; open "Appendix Q
   Trapping Brown-headed Cowbirds …" and note whether it opens at page 3
   ("TRAP OPERATION"), as observation 41 describes for `#page=`.

## Round 7: S02-12, S02-20, S02-21, S02-22 and D02-30

Round 7 ran on 2026-11-30 (12:55 to 13:20 UTC) in its own worktree, after
`git reset --hard 3833d1a` (the latest `sprint-02`), with Flutter 3.50.1,
`flutter pub get` and `dart run build_runner build
--delete-conflicting-outputs` (the tree stayed clean). The code under test
is the developer's S02-12 rework in `3e30296` (merged at `e17084c`) and the
S02-20, S02-21, S02-22 and D02-30 batch in `a57cdf8` (merged at `b7f3c13`).
This is S02-12's first QA. S02-13 was being built at the same time and was
not looked at.

| Story (round 7) | Criteria | PASS | FAIL | Needs device or tag | Status |
| --- | --- | --- | --- | --- | --- |
| S02-12 Saving plan edits in place or as a new version | 17 | 17 | 0 | 0 | Done |
| S02-20 Signed release APK for release tags | 9 | 5 (AC1, AC3, AC4, AC5, AC9's ids and labels) | 0 | AC2 and AC6 Needs tag; AC7 and AC9's two icons Needs device; AC8 for the main session | Done (D02-40 open, minor, non-blocking) |
| S02-21 Tests in Central time | 4 | 4 | 0 | 0 | Done |
| S02-22 Data file format and revision; warm-season food plots | 8 | 8 | 0 | 0 | Done |
| D02-30 (S02-3) The review's citations | 1 defect | Fixed | | | S02-3 stays Done |

### Results of analyze and test (round 7)

| Check | Before QA (at `3833d1a`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after `pub get` and `build_runner` | empty | QA's 3 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 1472 passed, 2 skipped (S02-21's two) | 1497 passed, 2 skipped (S02-21's two), 0 failed |
| `TZ=America/Chicago flutter test` | 1474 passed (CI run below; QA's local run at this point already had 15 of its tests: 1489 passed) | 1499 passed, 0 skipped, 0 failed |
| CI run 46423368426 on `sprint-02` (head `3833d1a`) | build job success in 11m9s; "Test": 1472 passed, 2 skipped; "Test in Central time": 1474 passed; `release-build` and `release` skipped | not re-run (QA does not push) |

QA added 25 tests in three new files. No production code, data file,
workflow, Gradle file or existing test was changed.

- `app/test/core/domain/plan_edit_rules_qa_test.dart`: 4 unit tests
  (S02-12 AC7, `planTimeline`: all 120 orderings of five versions with a
  tie, ties by calendar day then `created_at` then id, a tied version never
  being in effect, `effective_to` across the year end and Feb 29).
- `app/test/core/data/plan_edit_qa_test.dart`: 11 unit tests (S02-12 AC4,
  AC6, AC7 and AC8 on an in-memory database: two versions marked active, a
  third version, `reassignEntryVersions` on the effective date and the day
  before, twice, with deleted and other-property entries; entries moved by
  an in-place save; Done marks on Dec 30, Dec 31 and Jan 1, and at
  2027-01-01 00:30 UTC in both zones).
- `app/test/release_signing_qa_test.dart`: 10 unit tests that read
  `.github/workflows/ci.yml`, `app/android/app/build.gradle.kts`, the
  manifest, `app/android/keystores/` and `docs/release-signing.md` (S02-20
  AC1–AC5 and AC9; S02-21 AC1). They guard the structure QA reviewed; the
  CI run shows it works.

### S02-12 Saving plan edits in place or as a new version (data and rules)

QA read F4 (`docs/design/foundations-review.md`), D7 and O7
(`docs/design/decisions.md`), the rework box, AC1–AC17, both handoff notes
and the diff of `3e30296` (`plan_edit_rules.dart`, `plan_repository.dart`,
`log_entry_repository.dart` and the four test files).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-12 AC1: startEdit makes draft version 2 from v1: its fields, the same files in order, and practice copies with the same keys` (number 2, `based_on_version_id`, step 1, every plan field, the two links in order with no new document or copy, practice copies with new ids and the same keys and sort orders; v1's row, practices and links unchanged; a second call returns the same draft); `S02-12 AC1: a plan "I prepared myself", with no files and an end year, is copied as it is` | PASS |
| 2 | `S02-12 AC2: a property with no active version can't be edited` (also with only an import draft) | PASS |
| 3 | `S02-12 AC3: getOrCreateDraft and watchDraft ignore an edit draft; watchEditDraft returns it` | PASS |
| 4 | `S02-12 AC4: entries under v1, deleted or not, planned or unplanned, and Done marks for its keys`; `S02-12 AC4: entries that point to another version don't count`; `S02-12 AC4 (Q92): a Done mark for year Y counts only under the version that sets Y's targets`. QA: `QA S02-12 AC4: v2 from Jan 1, 2027; marks for 2026 and 2027 on Dec 31, 2026 and on Jan 1, 2027`, `… v2 from Dec 31, 2026: a 2026 mark is v1's on Dec 30 and v2's from Dec 31 on`, `… a mark for a year before any version counts for none`, `… a 2025 mark for a key v2 carries over doesn't stop an edit of v2 being saved in place`, `… "today" is the local date: at 2027-01-01 00:30 UTC …` (v1 in UTC, v2 in Central time; it passes in both runs) | PASS |
| 5 | `S02-12 AC5: with no work logged, the edit is saved in place on v1, in one transaction` (every bullet, including the DOCX then the photo, the PDF released after the commit, number 1 and `active`, the date and note ignored); `… if any write fails, nothing changes and no copy is deleted`; `… files moved and kept are relinked in the draft's order, keeping their link rows` | PASS |
| 6 | `S02-12 AC6: in place, version 1 whose start year moves to 2025 is in effect from 2025-01-01, and a 2025 entry moves onto it`; `… a version 2 keeps its effective date when its start year changes`. QA: `QA S02-12 AC6: moving v1's start year back takes in an earlier entry without stamping it; moving it forward again is a new version, so the entry never leaves`; `… moves v1's start year forward leaves an entry with no version where it is` | PASS |
| 7 | `S02-12 AC7: with work logged, the draft becomes v2 from 2026-07-01 and v1 is superseded the day before`; `… superseding v1 leaves its updatedAt and updatedBy as they were` (and no `changes` row for v1; v2 is stamped with the saving user); `… saveEdit takes the version numbers and statuses from planTimeline` (a draft numbered 7 becomes 2); `… activateDraft takes version 1, active and no end from planTimeline`; `… the change note is saved trimmed`; the five `planTimeline` tests in `plan_edit_rules_test.dart`. QA: the four `QA S02-12 AC7` tests in `plan_edit_rules_qa_test.dart`; `QA S02-12 AC7: two versions marked active and a stale number are put right by the next save, without stamping v1; a stale entry moves unstamped`; `… a third version renumbers and ends each earlier one; earlier versions keep their stamps` | PASS |
| 8 | `S02-12 AC8: entries from the effective date move to v2 without being stamped or recorded; earlier and deleted entries stay` (the 2026-06-30 row byte-for-byte unchanged, the two moved rows keep `updatedAt`/`updatedBy`, no `changes` rows, the deleted row unchanged, a second run returns 0 and changes no row); `S02-12 AC8: reassignEntryVersions moves only entries whose version changed, and a second run moves none`; `S02-12 AC7 AC8: if moving the entries fails, nothing is saved`. QA: `QA S02-12 AC8: the effective date and the day before, deleted entries, another property and entries before any plan; twice` (every moved row equal to before except `plan_version_id`); `… with no saved version, entries lose a version that no longer exists, unstamped` | PASS |
| 9 | the eight `validateNewVersion (S02-12 AC9)` tests in `plan_edit_rules_test.dart` (each message and edge, user-perceived characters, both fields at once, calendar days); `S02-12 AC9: saveEdit runs validateNewVersion's checks, throws PlanEditException with the messages, and changes nothing` (a snapshot of seven tables after each refusal); `… 2026-01-02 is valid …` | PASS |
| 10 | `S02-12 AC10: a draft with no activities, or an activity with no practice, is saved; one with no start year or an end year before it is refused and nothing changes`; `checkPlanYears (S02-12 AC10)` | PASS |
| 11 | `S02-12 AC11: an edit of v2 with no work under it is saved in place, though v1 has entries` | PASS |
| 12 | `S02-12 AC12: new entries get the version in effect on their date, and versionForYear follows today` | PASS |
| 13 | `S02-12 AC13: work under v1 and v2 counts toward the carried-over practice: "50 of 60 acres" (PLN-8)` | PASS |
| 14 | `S02-12 AC14: discardEdit soft-deletes the draft, its copies and links, and the files attached during the edit; the base keeps its files`; `… discardEdit refuses an import draft and a saved version` | PASS |
| 15 | `S02-12 AC15: a v2 from 2027-01-01 saved on 2026-11-29 leaves v1 in effect through 2026; startEdit copies from v2` | PASS |
| 16 | `S02-12 AC16: with work logged, a replaced document needs a date and a note; v2 links the new file and v1 keeps the old one`; `… attaching, replacing, reordering and removing files in a draft never changes the base version's links or their order` | PASS |
| 17 | `S02-5 AC6 (changed by S02-12 AC17): moving the dates into the next version changes plan_version_id and records only the dates` (exactly the `start_date` and `end_date` rows, `"2026-06-15"` → `"2026-07-15"`; stamped); `S02-12 AC17: an update equal to the stored fields corrects plan_version_id without stamping or recording it`; QA's two `QA S02-5 AC6 (changed by S02-12 AC17)` tests (the last day of v1 and the first of v2 both ways, the year end, before any plan) | PASS |

**Probes (all pass).**

- `planTimeline`: every one of the 120 orderings of five versions gives the
  same result. Two versions on the same day are ordered by `created_at`,
  then id, and the time of day in `effective_from` doesn't count. The first
  of a tie ends the day before it began; `versionInEffectOn` never returns
  it on any day of the year. A row's own status or number can't affect the
  result, since `TimelineVersion` holds only the id and the two dates.
- Two versions marked `active` in the database, with v2 numbered 5 (as
  after a merge): the next in-place save of v2 writes v1 back to
  superseded, ending 2026-06-30, and v2 back to number 2, without changing
  v1's `updated_at` or `updated_by`. An entry left pointing at v1 moves to
  v2 with only `plan_version_id` changed.
- `reassignEntryVersions`: the entry on the effective date and one on Dec 31
  move; the day before, an entry before any plan, a deleted entry (still
  on v1) and another property's entry are byte-for-byte unchanged; the
  moved rows differ only in `plan_version_id`; no `changes` row; a second
  run returns 0 and changes nothing.
- In-place saves: moving version 1's start year back takes in a 2025 entry,
  unstamped. Moving it forward again is refused without a date and note,
  because the entry now counts as work (AC4), so an in-place save never
  takes an entry away from its version (the analyst's note). An entry
  before the plan stays as it is when the start year moves forward.
- Q92 at the year end: with v2 from 2027-01-01, a 2026 mark is v1's and a
  2027 mark is v2's, on Dec 31 and on Jan 1. With v2 from 2026-12-31, a
  2026 mark is v1's on Dec 30 and v2's from Dec 31. A mark for a year
  before any version counts for none, and a 2025 mark for a key v2 carries
  over leaves an edit of v2 in place. "Today" is the clock's local date: at
  2027-01-01 00:30 UTC a 2027 mark counts for v1 in UTC and for v2 in
  Central time (where 2027 is next year), and the test checks whichever
  zone it runs in.
- No moved entry is stamped and none gets a `changes` row, in the AC8
  test, the `reassignEntryVersions` tests, the in-place probes and the
  merge probe.

**The weakened assertions.** Each change follows a changed criterion, and
nothing else was lost:

- `plan_edit_test.dart`, AC8: the expected stamp (`user-2`, the save's
  time) and the one `plan_version_id` change row per moved entry are
  replaced by "stamps unchanged, no rows" (AC8 as changed by F4, D7, O7).
  The other checks stay: the 2026-06-30 row byte-for-byte, the deleted
  row and its change count, `createdAt`. A second-run check was added.
- `plan_edit_test.dart`, `reassignVersions` → `reassignEntryVersions`:
  renamed; the counts 0, 1, 0 stay and a no-stamp, no-rows check was added.
  "The change note is saved trimmed" moved down, unchanged.
- `entry_history_test.dart`, S02-5 AC6: the `plan_version_id` row is gone
  from the expected map (AC17). The map is still compared exactly, so an
  extra row would fail, and `plan_version_id` = v2 is still checked; stamps
  were added.
- `entry_history_qa_test.dart`, both QA S02-5 AC6 tests: the expected
  `plan_version_id` rows (v1 → v2 → v1; v1 → SQL NULL) become none (AC17).
  The forward and back `plan_version_id` values and the exact `start_date`
  rows stay, and the stored row is now checked as well. The second test's
  check that a null new value is stored as SQL NULL has no row left to
  check; SQL NULL in `changes` is still covered by `entry_history_test.dart`
  (`oldValue` null for a field set from nothing) and QA's notes test.

**Code review.** `planTimeline` is pure Dart. `_applyTimeline` writes only
values that differ and never the stamp. `_saveAsNewVersion` no longer
writes the base version. `activateDraft` keeps its refusal of a second
active plan. `reassignEntryVersions` writes only `plan_version_id`.
`update` drops `plan_version_id` from the recorded fields, and corrects it
without a stamp when nothing else changed. `hasWorkLogged` reads the clock
through `stamp()` inside the transaction; the user id is cached or read in
the caller's zone, so it can't wait on the transaction. Nothing touches the
network. Observation 64 has two small notes.

### S02-20 Signed release APK for release tags

QA read `app/android/app/build.gradle.kts`, the manifest,
`.github/workflows/ci.yml` and `docs/release-signing.md`, checked the pinned
actions against GitHub with `git ls-remote`, and read the log of CI run
46423368426 (`sprint-02`, head `3833d1a`, success).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Read the Gradle file: the four `WPT_RELEASE_*` variables are read with `System.getenv`, an empty value counts as missing; none set gives a release build type with no signing config (never the debug key); some set throws a `GradleException` naming the missing ones; all four create the `release` config. Debug keeps `keystores/debug.keystore`. The only password, alias and path are the debug key's. The application id's comment says it is final (O1). `git ls-files app/android/keystores/` shows only `debug.keystore`. The branch run configured the file with none set and built the debug APK. `QA S02-20 AC1: the only password, alias and keystore path are the debug key's …`, `QA S02-20 AC1: the only keystore under app/android/keystores is the debug one`. The "some set" failure itself can only run where Gradle runs (first tag run, or a local build). | PASS |
| 2 | Read the workflow: `release-build` runs only for `push` of `refs/tags/v*`, `needs: build`; the same Java 17 and Flutter 3.50.1 (with `cache: false`); the keystore decoded to `$RUNNER_TEMP/wpt-release.jks` with `umask 077`; the four variables from the secrets through step `env:`; `flutter build apk --release`; `apksigner verify --print-certs`, its SHA-256 compared with the debug keystore's read by `keytool`; `aapt2` checks `com.wildlifeplantracker.app` and "Wildlife Plan Tracker"; "Delete the release keystore" with `if: always()`; the `release` job attaches `wildlife-plan-tracker-<tag>.apk` with `docs/releases/<tag>.md`. Only `release-build` reads secrets. QA tests: `QA S02-20 AC2: …` (4). The tag run itself is on the checklist. | Needs tag |
| 3 | Read: the first step checks all four secrets and exits 1 naming the missing or empty ones, before checkout or build; `release` needs `release-build`, so nothing is published. The message prints names only. `QA S02-20 AC2 AC3: the secrets check comes first; …` | PASS (by reading, as the AC allows; the first tag run is on the checklist) |
| 4 | CI run 46423368426: the build job ran analyze, both test steps, the debug build, the badging check and the `app-debug-apk` artifact; `release-build` and `release` skipped. The only "secret" in the log is the runner's "Secret source: Actions" line. No step of `build` names a secret. `QA S02-20 AC4: the build job reads no secret; …` | PASS |
| 5 | Read `docs/release-signing.md` as the owner will follow it (below). Every bullet of AC5 is there, with the exact `keytool` commands, the three base64 commands, the Settings path and the four secret names; no secret or fingerprint, and the alias is only the example's. `QA S02-20 AC5: …`. D02-40: step 1 doesn't say how to run `keytool` when it isn't on the PATH. | PASS (D02-40, minor) |
| 6 | The owner's one-time setup and the v0.2.0 tag run. | Needs tag |
| 7 | Installing v0.2.0 over v0.1.0, release-mode checks, NFR-3 timings. | Needs device |
| 8 | `docs/releases/v0.2.0.md` is written by the main session when the sprint ends; it doesn't exist yet. | For the main session (at release) |
| 9 | Gradle: debug has `applicationIdSuffix = ".debug"` and `appLabel` "WPT debug"; `defaultConfig`'s "Wildlife Plan Tracker" is what release keeps; the manifest reads `${appLabel}`. CI's badging step printed `package: name='com.wildlifeplantracker.app.debug' versionCode='1' versionName='0.1.0' …` and `application-label:'WPT debug'`. The release APK's id and label are checked by `release-build` at the tag. The only plugin provider, `open_filex`'s, uses `${applicationId}`, so the two apps don't clash. `QA S02-20 AC9: …`. Two icons on one phone: checklist. | PASS (ids and labels); Needs device (two icons) |

**Security review.**

- No secret, keystore, password, alias or fingerprint in the repository:
  the Gradle file holds only the public debug key's values; the only
  keystore is `debug.keystore`; the doc has no fingerprint (QA's test
  looks for colon-separated hex and 40–64 digit hex) and only the example
  alias. `git ls-files` lists no `.jks`, `.p12`, `.pem` or `.key` file.
- Least privilege: `contents: read` at the top and in `build` and
  `release-build`; `contents: write` only in `release`, which reads no
  secret.
- Pinned SHAs: every action in `release-build` and `release` is pinned to a
  40-digit commit, and each matches its tag on GitHub (`git ls-remote`):
  checkout `11d5960a…` = `v4` (= `v4.4.0`), setup-java `cf277c60…` =
  `v4.9.1`, flutter-action `1a449444…` = `v2.23.0`, upload-artifact
  `ea165f8d…` = `v4.6.2`, download-artifact `d3f86a10…` = `v4.3.0`,
  action-gh-release `3bb12739…` = `v2.6.2`. `build` keeps tags, as the
  story allows.
- `persist-credentials: false` on both checkouts in the tag jobs.
- The keystore is written under `$RUNNER_TEMP`, never the workspace, and
  deleted in a step with `if: always()`.
- No secret is echoed: the check prints names; secrets reach steps only
  through `env:`; no `${{ github.* }}` or secret is expanded inside a
  `run:` script (the tag name is read from `GITHUB_REF_NAME`). The
  release certificate's SHA-256 is printed; it is public (anyone with the
  APK can read it).
- `release-build` doesn't run `build_runner`; it relies on the committed
  generated code, which the `build` job it needs checks is up to date.

**`docs/release-signing.md`, read as the owner.** Steps 1 to 6 are in
order and each is correct: the `keytool -genkeypair` command is AC5's; the
note that recent JDKs make PKCS12 keystores with no separate key password
is right, and the table says what to enter then; the macOS `base64 -i … |
tr -d '\n'` and Linux `base64 -w 0` produce one line; the PowerShell line
(`[Convert]::ToBase64String(...)`, `Set-Content -NoNewline`) writes one
line of ASCII; the Settings path and secret names match the workflow;
"Re-run all jobs" after adding a missing secret works, since secrets are
read when the job runs. The fingerprints section and "What changes for
you" cover AC5's last two bullets. One gap: D02-40.

### S02-21 Run the tests in Central time as well as UTC

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Read the workflow: "Test in Central time" is the step right after "Test", runs `flutter test` with `TZ: America/Chicago` in its `env:`, and neither test step has `continue-on-error`, so a failure stops the job before "Build debug APK" (and `release-build` needs `build`). CI run 46423368426 ran both steps. `QA S02-21 AC1: "Test in Central time" runs flutter test with TZ=America/Chicago right after "Test", before the APK is built` | PASS |
| 2 | `S02-21 AC2: the host really is on Central time` (the two instants, skip reason "Runs only with TZ=America/Chicago"). CI: "Test" lists it as skipped, "Test in Central time" as passed. Locally: skipped in UTC, passed with `TZ=America/Chicago`. | PASS |
| 3 | `S02-21 AC3: at 2027-01-01 00:30 UTC (Dec 31, 6:30 PM Central) …` (the year button shows 2026, a new entry defaults to "Dec 31, 2026", it is stored as 2026-12-31 with `createdAt` 00:30 UTC, and its row has no "Late" chip). Skipped unless `TZ` is `America/Chicago` (`testWidgets` takes no skip reason, so the skip is a bare `true`), passed in Central time in CI and locally. | PASS |
| 4 | Whole suite in both zones: CI 1472 passed + 2 skipped (UTC) and 1474 passed (Central); QA's runs below. The handoff lists no test that failed only in Central time. QA's new tests pass in both zones; one of them (`QA S02-12 AC4: "today" is the local date …`) asserts a different, zone-correct answer in each. | PASS |

### S02-22 Data file format and revision, and the warm-season food plot window

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | QA's own read of the four files: `format` is the first key and 1 in each. `S02-22 AC1: each bundled data file has "format": 1 as its first field` | PASS |
| 2 | `checkDataFormat` (`core/catalog/data_file_checks.dart`) runs in each parser straight after the "JSON object" check. `S02-22 AC2: <file> names the file, the field and the value` (missing, "1", 1.0, 0, 2, -1, null, true) and `… reads nothing else once the format is wrong` for all four files; `S02-22 AC2: checkDataFormat, the shared check` | PASS |
| 3 | `S02-22 AC3: <file> accepts any positive integer version and exposes format and version` (1, 2, 7, 1000 read; 0, -1, "1", 1.5, null and a missing version refused) for all four; `references_test.dart` S02-19 AC1 reads version 2; `referencesVersion` is gone (no reference left in `app/` or `tool/`) | PASS |
| 4 | QA compared `practices.json` with `git show ea3d5fa:app/assets/catalog/practices.json` field by field (its own script): top-level `format` added, `version` 2 → 3, `source` one sentence longer; 49 practices, same keys in the same order; the only practice difference is `food_plots_warm_season.defaultWindow` 3–5 → 4–5; prescribed burning Dec–Mar, camera survey Aug–Sep, spotlight counts Aug–Oct. `updated` stays 2026-11-30, the day of the change. The test fixture `practices_v2.json` is byte-identical to `ea3d5fa`'s file (`cmp`). `S02-22 AC4: …` (3 tests) | PASS |
| 5 | `git diff ea3d5fa 3833d1a` on the three other files adds only the `"format": 1` line. `S02-22 AC5: … keep version 1 and their data` | PASS |
| 6 | Read `docs/catalog/practices-review.md`: the warm-season row reads "Changed: window Mar–May to Apr–May (owner's decision, Q34)" with the Appendix N quote; "Findings: 12 Matches, 5 Changed, 32 No TPWD default" (QA counted the 49 rows: 12, 5, 32); "How the check was made" records the decision; a new "Changes in version 3" table; the differences table has an "Owner's decision" column: adopt TPWD's timing for warm-season food plots, keep Dec–Mar, Aug–Oct and Aug–Sep because TPWD gives none or it varies by ecoregion | PASS |
| 7 | `catalog_test.dart` (S01-3 AC4 table and AC6 windows: `(4, 5)`), `catalog_qa_test.dart` (`'Apr–May'`), `catalog_tpwd_test.dart` (S02-3 AC3: `(4, 5)`), `catalog_tpwd_qa_test.dart` (`version3Changes`), each with an S02-22 comment; S02-17's own Mar–May fixtures unchanged | PASS |
| 8 | `S02-22 AC8: a version 2 Warm-season food plots keeps Mar–May with no catalog window advice; one added from version 3 gets Apr–May and the advice` (widget test on the import's practices step with the bundled catalog) | PASS |

The `tool/` builders write `'format': supportedDataFormat` first.
`parseReferences`'s doc comment has one line over 80 characters
(observation 65).

### D02-30 (S02-3): fixed

`docs/catalog/practices-review.md` now cites fire ant control's "during
spring-fall" as "EP/XT p. 121, Appendix J, 'Nongame Wildlife Management
Recommendations'", the page QA found it on in round 6b, and no longer
cites p. 157. The `daylight_herd_composition` row and the "Changes in
version 2" row say transects "run at least 3 times" in all seven
guidelines and the "at least 100 observations" option in six, all but
HPRP. The test `QA S02-3 AC1 (D02-30): the review's citations match
TPWD's text: …` has no `skip:` any more and passes in both zones.
**D02-30 is Fixed.**

### Defect found in round 7

#### D02-40 The release signing guide doesn't say how to run keytool when it isn't on the PATH

- **Story:** S02-20 (AC5). **Severity:** minor (documentation; the
  commands are right). Non-blocking.
- **Where:** `docs/release-signing.md`, "What you need" and step 1.
- **Steps:** on a Windows PC with only Android Studio installed, open
  PowerShell and run step 1's command as written.
- **Expected:** the guide gives `keytool`'s full path for each system and
  how to run it from there, for example on Windows
  `& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair …`,
  on macOS `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"`,
  and on Linux `<Android Studio folder>/jbr/bin/keytool`, or says to add
  that folder to the PATH first. The fingerprint command (`keytool -list
  …`, "Reading the key's fingerprints later") needs the same.
- **Actual:** it says only "its `keytool` is in Android Studio's `jbr/bin`
  folder". Android Studio doesn't put that folder on the PATH, so
  PowerShell answers "keytool is not recognized", and on macOS the folder
  is `jbr/Contents/Home/bin`, not `jbr/bin`.
- **Fixed (main session, 2026-11-30):** "What you need" gives the full path
  of Android Studio's `keytool` on Windows, macOS and Linux, says to use it in
  place of `keytool` in every command (step 1 and the fingerprint command),
  and shows step 1's Windows form. For QA to re-check.
- **Re-checked (QA round 8b):** Fixed. See "Round 8b: S02-14, S02-18 and
  D02-40" and observation 95.

### Observations (round 7)

Numbered from 64, after round 6b's.

64. **S02-12, two small notes.** `_saveInPlace` restamps the version row
    on every in-place save, even one that changes nothing. That is the
    user's own save, so it fits O7. `_applyTimeline` reads `effectiveFrom!` on every saved
    version; a saved row with no `effective_from` (not possible through
    the app) would throw inside the save. The sync design (S03-21's
    registry) may want a repair rule for it.
65. **S02-22, a long doc line.** `parseReferences`'s doc comment has one
    line of about 120 characters ("a positive integer `version` (its data
    revision) whose references each have a unique id, a trimmed title of
    at most"). `dart format` doesn't wrap comments and the lints allow it.
66. **S02-20, deprecations in CI.** The run's annotations say Node.js 20
    actions are forced onto Node.js 24 (checkout, setup-java,
    upload-artifact at v4) and that setup-java v4 gets no more updates.
    Nothing fails today. Moving to `actions/setup-java@v5` and the other
    actions' current majors (pinned by SHA in the tag jobs) is a small
    follow-up. The checkout pin's comment says `# v4`; the commit is also
    `v4.4.0`, which would be a clearer comment.
67. **S02-20, the profile build type.** Flutter's `profile` build type is
    not changed. CI never builds it; if the owner ever does, check its id
    and label with `aapt2 dump badging`.

### Owner's checklist for round 7 (tag and device)

S02-20 (from the v0.2.0 release on):

1. **Secrets (AC6).** Follow `docs/release-signing.md` steps 1 to 5 (see
   D02-40 for running `keytool`). In the repository's Settings → Secrets
   and variables → Actions, expect the four names
   `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`,
   `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`.
2. **Tag without secrets (AC3, only if the tag is pushed before step 1).**
   In the tag's run, expect "Build release-signed APK" to fail at "Check
   the release signing secrets" with "Missing or empty repository secrets:
   …" naming the missing ones, "Publish GitHub Release" skipped, and no
   Release on the Releases page. Add the secrets, then "Re-run all jobs".
3. **The v0.2.0 tag run (AC2, AC6).** In the run for `v0.2.0`:
   - "Analyze, test and build debug APK" passes first, with "Test" and
     "Test in Central time";
   - "Build release-signed APK" passes; in "Verify the APK's signature",
     "Release certificate SHA-256" differs from "Debug certificate
     SHA-256", and the badging lines are `package:
     name='com.wildlifeplantracker.app' …` and `application-label:'Wildlife
     Plan Tracker'`; "Delete the release keystore" ran;
   - "Publish GitHub Release" attaches `wildlife-plan-tracker-v0.2.0.apk`
     (no "-debug") with the text of `docs/releases/v0.2.0.md`.
   - Compare "Release certificate SHA-256" with the SHA256 line of `keytool
     -list -v` on your own keystore (lower case, no colons): they match.
4. **Install over v0.1.0 (AC7).** On the phone with v0.1.0, open the
   v0.2.0 APK. Expect Android to refuse it ("App not installed" or a
   conflict message). Uninstall v0.1.0 (its data goes) and install
   v0.2.0.
5. **Release mode (AC7).** In v0.2.0: create a property, import a plan
   with a PDF and a page photo, log an entry; force-stop the app (Settings
   → Apps → Wildlife Plan Tracker → Force stop) and reopen it: all of it
   is there.
6. **Links in release mode (AC7, foundations review 5.7).** Online, tap a
   "Learn more" link in "Add from catalog", and a property's appraisal
   district website that starts with `http://`: each opens in the
   browser. In airplane mode, tap both again: each shows S02-4's offline
   message instead. Record whether the `http` link's check behaved the
   same as the `https` one.
7. **Timings (AC7, NFR-3).** Once, on the release build: force-stop the
   app, then time from tapping its icon to Home showing (cold start), and
   from tapping "Save" on a new entry to the list showing it. Record both.
8. **Two apps (AC9).** Install a debug APK from a branch build (the
   `app-debug-apk` artifact) on the same phone. Expect two icons,
   "Wildlife Plan Tracker" and "WPT debug", and that a property added in
   one doesn't appear in the other.

## Round 8a: S02-13

Round 8a ran on 2026-11-30 in its own worktree, after `git reset --hard
2db9c35` (the latest `sprint-02`, with S02-13, S02-14 and S02-18 merged),
with Flutter 3.50.1, `flutter pub get` and `dart run build_runner build
--delete-conflicting-outputs` (the tree stayed clean). The code under test
is S02-13's commit `6317f41` (merged at `a0b9bf2`). S02-14 and S02-18's
merges after it change none of S02-13's files under `app/lib/` except
`app.dart` and `app_routes.dart`, where they only add their own routes. S02-14 and
S02-18 were verified by another QA agent at the same time and were not
looked at here. S02-15 and S02-16 are still being built.

| Story (round 8a) | Criteria | PASS | FAIL | Waits or Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-13 Plan screen and editing a saved plan | 14 | 14 (AC4 with one row waiting) | 0 | AC4's row "limit one to certain years" Waits for S02-15 | Done (D02-50 open, minor, non-blocking) |

### Results of analyze and test (round 8a)

| Check | Before QA (at `2db9c35`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after `pub get` and `build_runner` | empty | QA's new test file, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 1641 passed, 2 skipped (S02-21's two) | 1663 passed, 3 skipped (S02-21's two and D02-50's), 0 failed |
| `TZ=America/Chicago flutter test` | not run before QA's tests | 1665 passed, 1 skipped (D02-50's), 0 failed |

QA added 23 tests in one new file,
`app/test/features/plan/plan_edit_qa_test.dart` (22 run, 1 skipped for
D02-50). No production code, data file or existing test was changed.

### S02-13 Plan screen and editing a saved plan

QA read AC1–AC14, the developer's notes, the foundations-review box, the
handoff, S02-12 (Done in round 7) and the diff of `6317f41`
(`plan_screen.dart`, `new_version_dialog.dart`, `discard_edit.dart`,
`plan_summary.dart`, `plan_labels.dart`, `wizard_draft.dart`, the wizard,
Review, the practice editor, the catalog picker, Home's menu and the
routes), and ran the developer's 55 tests and QA's 23.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-13 AC1: "View plan" in Home's menu opens "Plan" at /properties/<id>/plan with the version, fields, document, banner and practices` (the route, "Version 1", "In effect from Jan 1, 2026", the four rows, "Open", the error-level banner, each activity's practices in order with description, target, window, frequency and location); `… with one file, "Open" opens it with DocumentOpener`; `… with a document and 3 page photos, "View files" opens "Plan files", where each file opens on its own`; `… with no file, … "No document attached" with no button`; `… a plan covering 4 activities shows no coverage banner`; `S02-13 AC1, S02-9 AC6: "Prepared by" shows the owners …`; `… without a saved plan, Home has no "View plan"`. QA's 2.0x test (below) shows the screen with 200-character names and a 500-character note. Code read: the screen waits for the property, versions and draft; observation 88 notes it doesn't wait for files and practices | PASS |
| 2 | `S02-13 AC2: v2 in effect from Jul 1, 2026 shows "Version 2", its date and "What changed: Dropped burning"`; `… v2 taking effect on Jan 1, 2027, seen on Nov 29, 2026, reads "Takes effect Jan 1, 2027"`; the four `versionEffectLabel` unit tests (today, the time of day). QA: `QA S02-13 AC2 AC7 AC8 AC9: v2 from Jul 1, 2026 edited in place keeps "In effect from Jul 1, 2026" …`, `QA S02-13 AC2 AC7 AC8 AC9 (Q92): v2 from Jan 1, 2027 …` (v3 "Takes effect Jan 2, 2027"), `QA S02-13 AC9: a new version from Jan 1, 2027 reads "Takes effect Jan 1, 2027" …`. Both pass in UTC and in Central time | PASS |
| 3 | `S02-13 AC3: "Edit plan" opens a wizard "Edit plan" on "Step 1 of 5: Plan document", with the saved values on each step` (AppBar, each step's heading, the file, acres, years, species, preparer, the ticked boxes, the practices, "Save changes" and no "Save plan"); `S02-13 AC3: the edit wizard's steps are the import's with step 1 renamed` (unit) | PASS |
| 4 | One test per row in `edit_plan_test.dart` (`S02-13 AC4: …`): DOCX for the PDF; one attached to none; the only one removed (its copy deleted after the save, not before); 3 photos after a PDF with one moved above it (the saved list unchanged until the save); one photo of several removed; county with district, acres and ecoregion (in Edit property and the database); a new start year (v1 then in effect from Jan 1, 2025); "Ongoing plan" off with 2030; species and "Prepared by" as text, then ticked; tick and add; untick through S01-9 AC12's dialog; from the catalog; custom; target, window and frequency changed (same row id and key); deleted. QA: an in-place save after leaving the wizard and coming back, and a v2 start year changed in place. **The row "limit one to certain years (S02-15)" Waits for S02-15**: the editor has no years control yet, and the editor saves a practice's `years` unchanged (`existing?.years`, read in `practice_editor_screen.dart`); S02-15 AC4 checks the Plan screen's "Only in …" line | PASS (one row Waits for S02-15) |
| 5 | `S02-13 AC5: the Activities step's banner follows the boxes as a Recommendation with its link, and Next works with none ticked` (4 → 3 caution with "Based on:", 0 error, Next to step 4); `S02-13 AC5: Review shows the banner with "Save changes" enabled; once 3 activities are saved, the Plan screen and Home show the caution banner`. Observation 85 on the Plan screen and Home counting differently | PASS |
| 6 | `S02-13 AC6: after the wizard is closed, the Plan screen shows "Unsaved plan changes"; "Continue editing" reopens the saved step; Home has no import card`; `… "Discard changes" on the card asks, then removes the card and keeps the saved plan`. QA: `QA S02-13 AC6: edits made before leaving are kept; the Plan screen shows the saved plan meanwhile; "Edit plan" and "Continue editing" reopen the same draft at its step; Save then removes the card` (one draft row throughout, system Back steps back, step 4 kept, the step 2 edit still there); `… the wizard opened on its own at /properties/<id>/plan/edit closes to the Plan screen with the card; Back on step 1 does the same`; `QA S02-13 AC6 AC12: "Discard changes" on the Plan screen's card names 2 attached files …`. Observations 82 and 84 | PASS |
| 7 | `S02-13 AC7: with no work logged, "Save changes" saves in place: still "Version 1" with the edits, and "Plan updated"` (one version, same id, the draft gone). QA: `QA S02-13 AC7: with only a soft-deleted entry under v1, "Save changes" saves in place with "Plan updated"`; the in-place edits of v2 in the two mid-year and Jan 1 tests (work only under v1, or a 2026 Done mark that v1 sets, Q92). D02-50: the snackbar then covers the wizard's bar if "Edit plan" is tapped again within 4 seconds | PASS |
| 8 | `S02-13 AC8: with work logged under version 1, "Save changes" asks "Save as version 2" with its text, fields and buttons; Cancel saves nothing`; `… the default date is the day after v1 began when today isn't after it`. QA: `QA S02-13 AC8 (Q92): a Done mark for the year v1 sets, with no entries, asks "Save as version 2"`; `QA S02-13 AC8: the picker opens on the default date and offers Jan 1, 2026 (v1's first day) to Dec 31, 2028; Dec 31, 2025 is out of its range`; "Save as version 3" and "under version 2" in the two v3 tests (the number is the highest saved plus one) | PASS |
| 9 | `S02-13 AC9: the S02-12 AC9 messages show under their fields and nothing is saved; valid values save v2 with "Plan saved as version 2"`. QA: `QA S02-13 AC9: dates on and around the edges …` (Jan 1, 2026 refused; Jan 2 and Dec 31, 2026, Jan 1 and Dec 31, 2027 accepted; Jan 1 and Dec 31, 2028 refused; each message under "Takes effect"); `… an empty, spaces-only or 501-character note is refused under its field and nothing is saved; 500 characters, and 500 emoji, are accepted` (the note saved trimmed, shown in full on the Plan screen); `… "Save version" with both fields wrong shows both messages and saves nothing; "Cancel" then keeps the draft on Review`; the two v3 tests ("must take effect after Jan 1, 2027." and "… after Jul 1, 2026."). "Choose the date the new version takes effect" can't show in the app (observation 81) | PASS |
| 10 | `S02-13 AC10: with work logged, replacing only the document and saving v2 shows the new file, and v1's document still exists` (v1 links the PDF, v2 the DOCX, no copy deleted) | PASS |
| 11 | `S02-13 AC11: v2 effective today adding "Food plots" under Supplemental food shows on Home at once` (Home's "Planned practices" group, no restart) | PASS |
| 12 | `S02-13 AC12: "Discard changes" names the 3 files attached while editing; Discard returns to the saved plan, whose files keep their order and open`; `… with one file attached …; Cancel keeps editing`; `… with no file attached …`; the three `discardEditMessage` and `attachedDuringEdit` unit tests. QA: `QA S02-13 AC12: a replaced file counts as one attached; Discard deletes only the replacement, and the saved PDF stays linked and opens`; `… a file attached then removed during the edit is deleted at once and not counted; a saved file removed from the draft is kept`; `QA S02-13 AC6 AC12: … the card names 2 attached files and deletes them; changed acres are kept` | PASS |
| 13 | `S02-13 AC13: deleting a practice with logged entries also says "Work already logged for it is kept."; one without entries doesn't`. QA: `QA S02-13 AC13: a practice whose only entry was deleted gets no "Work already logged" line`; `… deleting a practice with entries and saving v2 keeps its entries under v1, where the practice stays` (the entry keeps its key and v1; v1 still has the practice). Observation 86 | PASS |
| 14 | `S02-13 AC14: the Plan screen, each edit step, the new-version dialog and the unsaved-changes card meet the tap-target and contrast guidelines` (light and dark: the Plan screen, steps 1–5, the dialog with and without an error, the card). QA: `QA S02-13 AC2 AC14: the Plan screen with v2's header, "What changed" and the unsaved-changes card meets both guidelines` (light, dark); `QA S02-13 AC14: at 2.0x text, the new-version dialog with both messages meets both guidelines` (light, dark) | PASS |

**The handoff's five points, judged against the criteria and NFR-15.**

1. *AC4's years row is untested.* Not a defect: the control is S02-15's.
   Marked `Waits for S02-15`; it doesn't hold S02-13.
2. *The date picker's range* (the previous version's first day through
   Dec 31 of today's year + 2). Not a defect. NFR-15 makes the date limits
   a data validation that blocks; it doesn't say the picker must hide
   refused dates. With this range, both messages can be picked and show
   under the field, and "Save version" does nothing while one shows (AC9).
   A question for the analyst (observation 80): keep it, or limit the
   picker to valid dates, which would make AC9's two date messages
   unreachable in the app.
3. *"Choose the date the new version takes effect" can't appear.* Not a
   defect: the field always holds a date (the default), the picker can't
   clear it, and the check still runs in `validateNewVersion` and
   `saveEdit`. AC9 asks for the messages "under their fields", which holds
   for every message that can arise. For the analyst (observation 81).
4. *The card shows the draft's step.* Not a defect: AC6 names the card and
   its buttons and doesn't forbid more text; "Step 3 of 5: Activities"
   matches Home's "Plan import in progress" card and tells the user where
   "Continue editing" goes. For the analyst to confirm (observation 82).
5. *`watchEditDraft` returns the oldest draft*, though the story's note
   says the newest. Not an S02-13 defect: no criterion depends on it and
   nothing in Sprint 2 makes two edit drafts. The note's sentence is wrong
   about S02-12's code (`_editDraftOf` orders by `created_at` ascending,
   then id). A question for the analyst before sync (observation 83).

**Probes.** All in QA's file; all pass except D02-50's.

- *Work logged.* No entries: in place. An entry soft-deleted: in place.
  A Done mark for 2026 (v1 sets 2026): "Save as version 2". With v2 from
  Jan 1, 2027: a 2026 mark leaves v2 edited in place ("Plan updated",
  "Takes effect Jan 1, 2027" kept); a 2027 mark makes it "Save as version
  3", "Work is already logged under version 2", defaulting to Jan 2, 2027
  (today, Nov 28, 2026, isn't after v2's start).
- *The dialog's validations.* On v1's first day (Jan 1, 2026): "must take
  effect after Jan 1, 2026." Before it: the picker refuses it ("Out of
  range."), so it can't reach the field. Jan 2 and Dec 31, 2026, Jan 1 and
  Dec 31, 2027: accepted. Jan 1, 2028 and Dec 31, 2028: "no later than
  Dec 31, 2027." Note empty, or only spaces and new lines: "Describe what
  changed". 501 characters: "Use 500 characters or fewer"; 500, padded
  with spaces, and 500 emoji with skin tones: accepted; the saved note is
  trimmed. Both wrong at once: both messages, nothing saved, the draft
  kept. Cancelling the picker keeps the default.
- *Discarding with files.* A replaced file counts as one attached; Discard
  deletes only the replacement's copy, and the saved PDF stays linked and
  opens. A file attached and removed during the edit is deleted at once and
  not counted; a saved file removed from the draft isn't deleted, and the
  saved plan keeps both files. From the card: "The 2 files …", both copies
  deleted, and acres changed on step 2 kept.
- *Deleting a practice with entries.* With a live entry the line shows;
  with only a deleted entry it doesn't. Deleted and saved as v2 from Jul 1,
  the entry keeps v1 and its key, and v1 keeps the practice.
- *Leaving mid-edit.* Step 2 edited, closed on step 4: the card says "Step
  4 of 5: Practices"; the Plan screen still shows the saved species, not
  the draft's; "Edit plan" and "Continue editing" reopen the same draft row
  on step 4; Back twice reaches step 2 with the edit; "Save changes" saves
  in place and the card goes. Opened at `/properties/<id>/plan/edit` on its
  own, Close and Back on step 1 both land on the Plan screen. A double tap
  on "Edit plan" opens one wizard and makes one draft. Without a plan,
  `/properties/<id>/plan` has no "Edit plan" and `…/plan/edit` says "There
  is no saved plan to edit for this property." without making a draft.
- *A mid-year version.* v2 from Jul 1, 2026 with work only under v1:
  edited in place, it stays "Version 2", "In effect from Jul 1, 2026",
  though its start year moves to 2025 ("2025 onward"; S02-12 AC6). With an
  Aug 1 entry under v2: "Save as version 3", Jul 1 refused, Oct 1 saved:
  "Version 3", "In effect from Oct 1, 2026"; v1 ends Jun 30 and v2 Sep 30.
- *320 dp at 2.0x, light and dark,* with Roboto loaded (as in
  `attach_bar_qa_test.dart`, so text has real widths): the Plan screen with
  the card, v2's header, a 500-character note, a 200-character practice
  with a 200-character location and 3 files, scrolled to the end; the
  discard dialog; steps 1 to 5; the dialog with both messages. No overflow,
  and the dialog's buttons are at least 48 dp tall. Two test-font
  artefacts are in observation 89.

**Code review.** No secrets, no network in the offline core, no new
package. The texts are named constants in the pure-Dart `plan_labels.dart`.
`ReviewStep` guards against a second save while one runs. A
`PlanEditException` from `saveEdit` shows in a snackbar; a `StateError`
(the base no longer active, not reachable on one phone) isn't caught.
`review_step.dart` keeps a private `_notSet` beside `notSetLabel`, the
same text. One defect (D02-50) and observations 80 to 89.

### Defect found in round 8a

#### D02-50 "Plan updated" covers the edit wizard's Next button for 4 seconds

- **Story:** S02-13 (AC7's snackbar; the developer's handoff notes it).
  **Severity:** minor. Non-blocking: no criterion fails as written, and it
  lasts only the snackbar's 4 seconds. Same cause and shape as D01-5.
- **Steps:** on the Plan screen, "Edit plan", make a change, "Save
  changes" (no work logged, so in place). The Plan screen shows "Plan
  updated". Within 4 seconds, tap "Edit plan" again, then "Next".
- **Failing test:** `QA S02-13 D02-50: right after "Plan updated", "Edit
  plan" then "Next" can be tapped at 360 x 640 dp`, skipped with the
  defect ID. With `--run-skipped` it fails with `Expected: false`,
  `Actual: <true>`: the snackbar's rectangle overlaps Next's.
- **Expected:** Next can be tapped at once; the snackbar either stays on
  the Plan screen (its own `ScaffoldMessenger`, as Home does since D01-5)
  or is hidden when the wizard opens.
- **Actual:** the snackbar goes through the root `ScaffoldMessenger`, so it
  moves to the wizard's Scaffold and lies over the step's bar (a throwaway
  probe on a 540 dp tall screen: Next at y 2344–2392, the snackbar at
  2352–2400; a tap at Next's centre hits the snackbar). "Plan saved as
  version 2" is shown the same way (read in `review_step.dart`, not
  probed).

### Observations (round 8a)

Numbered from 80.

80. **S02-13, the picker's range (for the analyst).** "Takes effect" offers
    the previous version's first day through Dec 31 of today's year + 2,
    so a refused date can be picked and its message shows. That fits AC9
    and NFR-15. If the analyst prefers a picker limited to valid dates
    (the day after the previous start through Dec 31 of next year), AC9's
    two date messages would become guards the app never shows.
81. **S02-13, "Choose the date the new version takes effect" (for the
    analyst).** The field always holds a date, so this message can't
    appear in the app; `validateNewVersion` and `saveEdit` still check it.
    AC9 could say so, or the message could stay as a guard.
82. **S02-13, the card's step line (for the analyst).** "Unsaved plan
    changes" shows the draft's step ("Step 3 of 5: Activities"), text AC6
    doesn't give. It matches Home's import card; QA suggests keeping it
    and adding it to AC6.
83. **S02-12/S02-13, the oldest or the newest edit draft (for the analyst,
    before sync).** S02-13's foundations note says `watchEditDraft`
    "returns the newest if there are ever two"; the code returns the
    oldest (`created_at` ascending, then id). Either is safe in Sprint 2.
    The analyst should settle which one, and what happens to the other,
    with the sync design (S03-21's registry), then correct the note.
84. **S02-13, "Unsaved plan changes" with no change (for the analyst).**
    Opening "Edit plan" makes the draft at once (`openEditDraft`), so
    tapping "Edit plan" and closing straight away leaves the card "Unsaved
    plan changes" though nothing changed. That is what AC6 says ("when it
    is closed"). If the owner finds it odd, the card could show only once
    the draft differs from its base, or closing an untouched draft could
    discard it.
85. **S02-13, coverage on the Plan screen and on Home (for the analyst).**
    The Plan screen counts the version's ticked activities, as Review does
    (S01-9 AC14); Home counts the activities whose practices apply in the
    year (S01-10). They differ when a ticked activity has no practice: a
    throwaway probe with 4 ticked activities, one with no practice, showed
    Home's caution "This plan covers 3 of the 7 activities…" and no banner
    on the Plan screen, which also shows an empty "Supplemental water" card
    without Review's "missing practices" advice (S02-19 AC11). AC1 says
    "covers"; which count it means is for the analyst.
86. **S02-13 AC13's line and Done marks (for the analyst).** The added line
    depends on live entries only (`getRecentPracticeKeys`). A practice with
    only a Done mark, which counts as work logged for versioning (Q92),
    gets no line, and unticking an activity whose practices have entries
    (S01-9 AC12's "Remove N practices under …?") doesn't say the work is
    kept. Both keep the work. Worth one sentence each if the owner wants
    them.
87. **S02-13, the new-version dialog closes on a tap outside it.**
    `showNewVersionDialog` uses `showDialog`'s default
    `barrierDismissible: true`, so a tap outside closes it and loses a
    typed note (the draft stays). A throwaway probe also showed a double
    tap on "Save changes" closing the dialog as it opens: the second tap
    lands on its barrier. A form dialog would usually set
    `barrierDismissible: false`.
88. **S02-13, a moment of "No document attached".** The Plan screen waits
    for the property, the versions and the draft, but reads the version's
    files and practices with `.value ?? []`. Until those streams answer
    (milliseconds), "Plan document" reads "No document attached" and the
    activity cards are empty. Cosmetic.
89. **Test-font artefacts at 2.0x (not defects).** Under Flutter's test
    font (square glyphs), Review's bar ("Back" and "Save changes" in one
    `Row`) overflows by 202 px at 320 dp and 2.0x; with Roboto it fits,
    as on a phone. With Roboto, `textContrastGuideline` reported 3.90 on
    the error-state "Takes effect" field (anti-aliased glyphs read as
    grey); with the test font, as the guideline is meant to run, it
    passes in both themes. A check on a phone at the largest font is on
    the checklist below.

### Owner's device checklist for round 8a (optional)

1. **Large text.** Settings → Display → Font size at the largest, on the
   smallest phone to hand. Open a plan's "Edit plan", go to Review: "Back"
   and "Save changes" sit on one line, both whole. With work logged, open
   "Save as version 2", pick Jan 1 of the plan's first year: the message
   under "Takes effect" is readable in light and dark.
2. **D02-50.** Save an edit in place, and within 4 seconds tap "Edit plan"
   and "Next": record whether the snackbar is in the way (until fixed, it
   is).

## Round 8b: S02-14, S02-18 and D02-40

Round 8b ran on 2026-11-30 (14:15 to 15:05 UTC) in its own worktree, after
`git reset --hard 2db9c35` (the latest `sprint-02`, with S02-13, S02-14 and
S02-18 merged), with `flutter pub get` and `dart run build_runner build
--delete-conflicting-outputs` (the tree stayed clean). The code under test
is S02-14 in `2dc05e4` (merged at `7a2a615`) and S02-18 in `c218b8e`
(merged at `2db9c35`, where the main session made the public `EntryTile`
always open the Entry screen through `openEntry`). D02-40's fix is
`3165d71`. S02-13 was verified by another QA agent at the same time and was
not looked at here.

| Story (round 8b) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-14 Edit and delete log entries, showing who and when | 14 | 13 | 0 | 1 (AC14) | Done (D02-60 open, minor, in Undo, beyond the criteria) |
| S02-18 Agenda screen and Home's schedule and recent-entries sections | 13 | 13 | 0 | 0 | Done |
| D02-40 (S02-20) keytool's path in the release signing guide | 1 defect | Fixed | | | S02-20 stays Done |

### Results of analyze and test (round 8b)

| Check | Before QA (at `2db9c35`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after `pub get` and `build_runner` | empty | QA's 2 new test files, `release_signing_qa_test.dart`, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 1641 passed, 2 skipped (S02-21's two) | 1674 passed, 3 skipped (S02-21's two and D02-60), 0 failed |
| `TZ=America/Chicago flutter test` | 1643 passed (the UTC run plus S02-21's two) | 1676 passed, 1 skipped (D02-60), 0 failed |

The one new skipped test is QA's failing test for D02-60. Run it with
`flutter test --run-skipped --plain-name D02-60 test/features/log/entry_screen_qa_test.dart`.

QA added 34 tests (33 run, 1 skipped): two new files and one test in an
existing QA file. No production code, data file or developer test was
changed.

- `app/test/features/log/entry_screen_qa_test.dart`: 15 widget tests, 14
  run and 1 skipped for D02-60 (S02-14 AC2, AC3, AC5–AC8, AC10, AC12, AC13
  and Undo).
- `app/test/features/schedule/agenda_qa_test.dart`: 18 widget tests (S02-18
  AC1, AC3–AC6, AC8–AC11, AC13, and observation 6a-5).
- `app/test/release_signing_qa_test.dart`: 1 unit test, `QA D02-40: the
  guide gives Android Studio's keytool path on Windows, macOS and Linux,
  before every keytool command`.

### S02-14 Edit and delete log entries, showing who and when

QA read AC1–AC14, the notes and the handoff; S02-5 (the `changes`
history), S02-12's rework (moved entries aren't stamped), S02-7's table and
D3, D5, D7 and O7; and the diff of `2dc05e4` (`entry_detail.dart`,
`entry_validation.dart`, `formatting.dart`, `log_entry_repository.dart`,
`entry_screen.dart`, `entry_form_screen.dart`, `entry_providers.dart`,
`entry_texts.dart`, `entries_screen.dart`, the routes and the three test
files).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-14 AC1: tapping an Entries row opens "Entry" at /log/<id> with every field, the version and who logged it when` (every field and label, "Version 1", "Logged by You on Mar 14, 2026 at 3:42 PM", no chips, Back to Entries); `… unplanned work shows "What was done", the "Unplanned" and "Late" chips and "None", and leaves out empty fields`; `… a practice dated in a year the plan doesn't include it shows "Outside plan years"`; the five `S02-14 AC1` unit tests in `entry_detail_test.dart`. Home's rows: `QA S02-18 AC11: a recent entry on Home opens the real Entry screen; …` | PASS |
| 2 | `S02-14 AC2: an edited entry shows "Last changed by You …"; another user's entry reads "Logged by Another user …"`; `S02-14 AC2: an entry moved to a new plan version by saving the plan shows the new version and no "Last changed" line`; the six `S02-14 AC2` unit tests (local time passed in, never read). QA: `QA S02-14 AC2 AC5: an entry moved by a new plan version shows no "Last changed", even after a Save with no change; after a delete and Undo it does` ("Version 2" and no line; Save with no change leaves `updatedAt`; after Undo "Last changed by You on Aug 22, 2026 at 10:01 AM") | PASS |
| 3 | `S02-14 AC3: "Edit entry" opens the form filled with a planned entry's values; the practice and activity are text` (Amount "12.5", Hours "3.5", Cost "1,250.50" from 125050 cents, no Activity, Unit or "What was done" field); `S02-14 AC3: a range opens with "Date range" on; unplanned work can change its activity, "What was done" and unit (Q27)`. QA: `QA S02-14 AC3: a planned entry with no amount gets the practice's unit when one is added; its practice, activity and unit stay fixed` | PASS |
| 4 | `S02-14 AC4: changing Amount from 12.5 to 15 updates the entry, the Entry screen and Home, with "Entry updated"`. "Without any navigation": Home is under the Entry screen and not visible, so the test goes back, taps Home and checks after one `pump()`, with no reload. QA accepts that reading (the handoff explains it). | PASS |
| 5 | `S02-14 AC5: Save without a change closes the form with no snackbar and writes nothing` (a range, every field, 1250.5 and 0.25; the row equal and no `changes` rows). QA: the AC2 AC5 test above, on an entry whose version was moved | PASS |
| 6 | `S02-14 AC6: S02-7's blocking rules stop Save as the user types; the acreage warning advises and Save still works` (ten "Blocks" rows, each shown before Save, each leaving the row unchanged); `S02-14 AC6: an unplanned entry needs "What was done", and a unit with an amount; a range must not end before it starts`. QA adds the rows those leave out: `QA S02-14 AC6: "What was done" over 200 characters, Hours with 3 decimals and Cost over 10,000,000 block Save as the user types` (also Hours −1 and Cost "abc"; exactly 200 characters and a cost of 0 save, and "$0.00" shows) and `QA S02-14 AC6: a range edited to cross Dec 31 is blocked with S02-7's message; the dates can't be typed and the picker ends today` (Dec 29–30, 2025 moved to end Jan 2, 2026; "Date can't be in the future" can't be reached: the field is read-only and the picker's last day is today) | PASS |
| 7 | The seven `S02-14 AC7` unit tests (the version in effect on the date, not the year's; a practice that doesn't apply that year; no version; unchanged dates; never invalid); `S02-14 AC7: moving a planned entry to a date whose version doesn't have the practice shows S02-19 AC17's advice, and Save still works`; `… with the start date unchanged, an entry for a dropped practice has its notes fixed without the advice`. QA: `QA S02-14 AC7: another day under the same version without the practice shows the advice; moving back to the saved day hides it; Save is never blocked` and `QA S02-14 AC7 AC8: moving an entry back from a version without the practice to one with it shows no advice and saves under Version 1`. See observation 90. | PASS |
| 8 | `S02-14 AC8: an entry dated 2026-06-15 under v1, moved to 2026-07-15, shows "Version 2"`. QA: the move back from v2 to v1 above ("Version 1") | PASS |
| 9 | `S02-14 AC9: an entry moved from 2026-02-20 to 2025-12-30 leaves 2026, and shows in 2025 with "Late" and counts toward its progress` (clock 2026-03-02; "0 of 60 acres" in 2026, "20 of 60 acres" in 2025, "Late" in 2025's list) | PASS |
| 10 | `S02-14 AC10: "Delete entry" asks first; Cancel changes nothing, and Delete removes the entry from Entries and Home with "Entry deleted"` (the dialog's title and "It will no longer count toward 2026 progress."); `S02-14 AC10 (D3): "Undo" on "Entry deleted" brings the entry back, stamped like an edit`; the four `entry_restore_test.dart` tests. QA: see "Undo" below; `QA S02-14 AC10: confirming Delete after the entry was deleted elsewhere closes the screen with no error and no Undo` | PASS |
| 11 | `S02-14 AC11: deleting the 12-acre entry of a Done 60-acre practice leaves "48 of 60 acres", "In progress", and one fewer activity met` ("1 of 7" to "0 of 7", no "Met") | PASS |
| 12 | `S02-14 AC12: a deleted or unknown entry shows "This entry was deleted." and "Back"` (both, no actions; the edit form of a deleted entry too). QA: `QA S02-14 AC12: the Entry screen turns into "This entry was deleted." when the entry is deleted elsewhere, and Back returns to Entries` (no snackbar) and `QA S02-14 AC12: the edit form turns into "This entry was deleted." with no Save when the entry is deleted elsewhere` (the typed amount isn't saved) | PASS |
| 13 | `S02-14 AC13: the Entry screen and the edit form meet the tap target and text contrast guidelines (light theme)` and `(dark theme)` (an edited late range with every field, and unplanned work; the form with an error and the acreage warning). QA: `QA S02-14 AC13: the Entry screen and edit form at 2x text on a 320 dp screen, with 200-character names and 2,000-character notes, lay out without overflow and meet the guidelines` (light and dark; tap target, labeled tap target and contrast, at the top and scrolled to the end; $9,999,999.99, 9,999.99 hours, a 100-character "Performed by") | PASS |
| 14 | Airplane mode, force-stop and reopen | Needs device (round 8b checklist, item 1) |

**Undo (beyond the criteria).** QA checked what the main session asked:

- It brings back exactly what the delete took. `QA S02-14 AC10 Undo:
  restore brings back exactly the deleted row, stamped like an edit; …`
  edits an entry with every field (a range, cost, hours, notes), deletes
  it and undoes it: the row equals the row before the delete except
  `updatedAt` (the Undo's time, after the delete's) and `updatedBy`;
  `createdAt` and `createdBy` are unchanged; `deleted_at` is NULL.
- `changes` stays append-only: the edit's row and the delete's row are
  unchanged (compared whole) and one row is added, `deleted_at` from the
  delete's time to NULL, at the Undo's time.
- A second Undo of the same delete returns false and writes nothing (the
  row and the whole history compared). After the entry is deleted again,
  the first delete's Undo returns false and writes nothing; the second
  delete's own Undo works.
- In the UI, `QA S02-14 AC10: the Undo on "Entry deleted" in Entries brings
  the row back; deleting again shows a new "Undo" that restores it again`
  (the `deleted_at` history reads set, cleared, set, cleared). From Home:
  `QA S02-18 AC11: a recent entry on Home opens the real Entry screen; …`.
- `updatedAt` never moves back (also the developer's `S02-14 AC10 (D3, D5)`
  unit test).
- One gap: D02-60. `restore` doesn't work out `plan_version_id` again, and
  `reassignEntryVersions` skips deleted entries, so an entry restored after
  a new version moved the effective dates keeps the old version (D7).

**Probes (all pass, except D02-60).**

- "Last changed": never for an entry moved by a new version, also after
  "Save" with no change (the derived version isn't a change, S02-12 AC17);
  shown after a real edit (developer's test) and after Undo (QA's test).
- Dates across a version's effective date: forward (developer's AC7, AC8)
  and back (QA: v2 without brush to v1 with it: no advice, "Version 1");
  another day under the same version without the practice gives the
  advice, the saved day doesn't; Save always works.
- S02-7's table, every entry-form "Blocks" row: the developer's two tests
  and QA's two cover all of them (Date and End date "not after today" by
  construction: read-only field, picker ending today).
- Planned against unplanned: a planned entry's Activity, Unit and "What was
  done" are never fields; adding an amount to a planned entry with none
  copies the practice's unit (acres); unplanned work changes all three
  (developer's AC3 test).
- An entry deleted while its screen is open: the Entry screen and the edit
  form both turn into "This entry was deleted."; Back works; confirming the
  dialog after the entry was deleted elsewhere writes nothing more and
  shows no "Undo".
- Large text and both themes: 2x on 320 dp with long values, no overflow,
  both guidelines (in the test font, which is wider than Roboto).
- Code review: no network use, no secrets, no dead code beyond observation
  93. `LogEntryRepository.update` and `restore` run in one transaction and
  stamp before it; `restore` matches `deleted_at` exactly (instants are
  stored as one text shape, D2), so it can't restore a later delete.

### S02-18 Agenda screen and Home's schedule and recent-entries sections

QA read AC1–AC13, the notes and the handoff, S02-17 (Done) and its round
6a QA note, the merge commit's message, and the diff of `c218b8e` and
`2db9c35` (`agenda.dart`, `formatting.dart`, `agenda_screen.dart`,
`schedule_providers.dart`, `schedule_widgets.dart`,
`schedule_sections.dart`, `plan_dashboard.dart`, `entries_screen.dart`,
`entry_form_screen.dart`, the routes, the three test files and the helper).

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-18 AC1: "See all in agenda" opens "Agenda" with December 2026 (2026 statuses, version 1) and January 2027 (2027 statuses, version 2)` (brush Done "60 of 60 acres" in December, "0 of 80 acres" under v2 in January, v2's new practice only in January); `S02-18 AC1: /schedule opened directly …`; three `S02-18 AC1` unit tests. QA: `QA S02-18 AC1 AC8: at 2027-01-01 03:00 UTC, Home and the Agenda use the local month, and a row logs with the local date` | PASS |
| 2 | `S02-18 AC2: a row shows the description, "<activity> · <window>" and its tag, the status chip, and the progress text with a target`; `S02-18 AC2: an agenda row's subtitle …` (unit) | PASS |
| 3 | `S02-18 AC3: a current-month row opens the log form for its practice with Date set to today, even when Home shows a past year; next-month rows can't be tapped` (no `InkWell` in January's rows). QA: the midnight test (the date is the local date in both zones) and the past-month test (no row tappable) | PASS |
| 4 | `S02-18 AC4: "Overdue" comes first in the current month, with "Window ended <MMM d>" and the chip "Overdue", oldest first; tapping opens the log form with today's date`; `S02-18 AC4: with the current month given, "Overdue" shows; from another month, or with nothing overdue, it doesn't`. QA: `QA S02-18 AC6: a past month shows …` (no "Overdue"), `QA S02-18 AC4 AC9: at 2026-10-01 03:00 UTC, a May–Sep practice is overdue only where the local date is Oct 1`, and the 6a-5 test | PASS |
| 5 | `S02-18 AC5: a month with no items says "Nothing scheduled in <Month Year>."`; `S02-18 AC5: a month with no plan in effect says "No plan in effect for <Month Year>."`; two unit tests. QA: "No plan in effect for December 2024." before a 2025 plan, and the extreme months below | PASS |
| 6 | `S02-18 AC6: /schedule?propertyId=<B>&month=2027-01 makes B current and shows January 2027 and February 2027` (B becomes `lastPropertyId`, Home then shows B); the route builder; five invalid months; unknown, deleted, and deleted-while-open properties; two unit tests. QA: past months, December 2027 to January 2028, "9999-12" and "0001-01" (observation 94), five more malformed values (`2027-01-01`, ` 2027-01`, `2027/01`, `27-01`, `-001-01`, each the current month), and `QA S02-18 AC6: the current property deleted while "/schedule" (no propertyId) is open leaves the Agenda with no error` (it goes Home) | PASS |
| 7 | `S02-18 AC7: after logging from the agenda, the row shows the new status and progress` ("Entry saved", "In progress", "50 of 200 acres"; January still "0 of 200 acres") | PASS |
| 8 | `S02-18 AC8: "Scheduled in December" lists scheduledThisMonth as agenda rows, then "See all in agenda"` (Done brush left out, order, the button after the rows, and it opens the Agenda); `… at most 5 items are listed`; `… tapping a row opens the log form with today's date`; `… "Nothing left to do this month."`. QA: `QA S02-18 AC8 AC10 AC11: Home on 2027-01-15 shows January's work with 2027 statuses; …` | PASS |
| 9 | `S02-18 AC9: "Overdue practices" lists each with "Window ended …" and "Overdue"; tapping one opens the log form` (Feb 28, Sep 30, Oct 31); `S02-18 AC9: with none overdue, the section is absent`. QA: the Central-time overdue test and the 6a-5 test | PASS |
| 10 | `S02-18 AC10: with a past year selected, neither "Scheduled in …" nor "Overdue practices" shows`. QA: on 2027-01-15, choosing 2026 hides both, and choosing 2027 again shows them | PASS |
| 11 | `S02-18 AC11: "Recent entries" shows the year's first 5 entries in the Entries order, as Entries rows, then "See all entries"`; `S02-18 AC11: tapping a recent entry opens its Entry screen route` (written before S02-14 was in the tree, so it checks the route only); `… a past year shows its own entries; with none the section is absent`. QA, against S02-14's screen: `QA S02-18 AC11: a recent entry on Home opens the real Entry screen; deleting it returns to Home with "Entry deleted" and "Undo", and Undo brings the row and the progress back` (the Entry screen's date, practice, "6 acres", "Version 1" and "Logged by"; after Delete, Home with the snackbar, the row gone and "4 of 60 acres"; after Undo, the row and "10 of 60 acres" back, `createdAt` kept) and `QA S02-18 AC11: a recent entry of a past year opens its Entry screen and Back returns to Home on that year` | PASS |
| 12 | `S02-18 AC12: Home shows the sections in order: …` (each found once and top to bottom). "Retired practices" belongs to S02-16 (Todo); `plan_dashboard.dart` marks where it goes | PASS |
| 13 | `S02-18 AC13: the Agenda with sample data passes the tap-target and contrast guidelines` and `S02-18 AC13: Home with every section passes …` (light and dark; tap target, labeled tap target and contrast). QA: `QA S02-18 AC13: in Roboto at 2x text on a 320 dp screen, with long names, Home's schedule sections and the Agenda lay out without overflow and meet the guidelines` (light and dark; see observation 92) | PASS |

**The changed `advice_sources_qa_test.dart` cases.** The two `QA S02-19 AC2
AC5 AC7: with the references still loading` / `failed` cases expected no
`TextButton` on Home. They now expect exactly one, and that it is "See all
in agenda", and still no "Source:" or "Based on:" text. The fixture has no
entries, so "See all entries" can't appear, and an advice link (a
`TextButton`) would make the count two. The check is as strict as before.
Accepted.

**The merge.** `EntryTile` (`entries_screen.dart`) always calls
`openEntry`, which captures the opener's `ScaffoldMessenger` and the
repository before pushing, so the "Entry deleted" snackbar and "Undo" work
from Entries (its own messenger) and from Home, even though the tapped row
has gone by then. QA's AC11 test shows both on Home.

**Observation 6a-5.** `QA S02-18 AC4 AC9 (observation 6a-5): a practice
added by a version from Jul 1 with a Mar–May window is overdue on Jul 2, as
S02-17 specifies`: Home's "Overdue practices" and the Agenda's "Overdue"
list it with "Window ended May 31" on the day after the version takes
effect. That matches S02-17's rule (`overduePractices` reads the year's
version and the window, not the effective date) and its AC6 to AC10. It is
still the analyst's call (observation 91).

**Probes (all pass).**

- The month parameter: invalid (developer's five, QA's five) falls back to
  the current month; past months show no "Overdue" and no tappable rows,
  with Dec–Mar "Closes this month" in March 2025 and "No plan in effect"
  before the plan; December 2027 to January 2028 with Nov–Jan "Closes this
  month" in January; "9999-12" and "0001-01" render with no error.
- A property deleted while its Agenda is open (developer's test, with
  `propertyId`), and the current property deleted under `/schedule` with
  none (QA): both go Home.
- The current year against another year on Home: the schedule sections
  show only for the current year, and come back when it is chosen again;
  "Recent entries" follows the selected year.
- Windows that wrap the year end, on 2027-01-15: a Dec–Feb practice Done
  in December 2026 is "Not started" in "Scheduled in January" (2027's
  status) and has no tag, Nov–Jan "Closes this month", Dec–Feb "Closes this
  month" in February; nothing wrapping is overdue.
- `TZ=America/Chicago` around midnight: at 2027-01-01 03:00 UTC, Home says
  "Scheduled in December" in Central time (January in UTC), the Agenda
  shows December 2026 and January 2027 (January and February), and the log
  form's date is Dec 31, 2026 (Jan 1, 2027). At 2026-10-01 03:00 UTC, the
  May–Sep practice is "Closes this month" in September in Central time and
  overdue ("Window ended Sep 30") in UTC. The tests read the expected
  texts from the local date, so each run checks its own zone.
- Large text at 320 dp: in Roboto at 2x, Home (3-of-7 card, scheduled,
  overdue, practice rows, recent entries) and the Agenda have no overflow
  and pass the three guidelines in both themes. In the test font they
  don't (observation 92).
- Code review: no network use, no secrets. "Today" is
  `localToday(clockProvider)` throughout (D2); the domain refuses another
  year's dashboard. `/schedule` is outside the shell with a redirect for an
  unknown property, and `/log/:entryId` comes after the fixed `/log/…`
  routes.

### D02-40 re-check

QA read `docs/release-signing.md` as the owner would, on each system:

- **Windows (PowerShell):** `& "C:\Program Files\Android\Android
  Studio\jbr\bin\keytool.exe"` is Android Studio's default install path,
  quoted for the spaces, with PowerShell's call operator `&`, which a
  quoted path needs. The guide shows step 1's full form.
- **macOS:** `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"`,
  the bundled JetBrains Runtime's path, quoted for the space.
- **Linux:** `<Android Studio folder>/jbr/bin/keytool` (for example
  `/opt/android-studio/jbr/bin/keytool`); "If Android Studio is installed
  somewhere else, use that folder" covers user installs.
- The paths sit in "What you need", above both `keytool` commands (step 1
  and "Reading the key's fingerprints later"), and the text says to use
  the full path "in the commands below".

D02-40 is **Fixed**. `QA D02-40: …` guards the three paths, the Windows
example and their place before both commands. Observation 95 is a small
wording note for macOS.

### Defects (round 8b)

Numbered from D02-60.

#### D02-60 Undo doesn't put a restored entry on the plan version in effect on its date

- **Story:** S02-14 (Undo, beyond the criteria; D7, PLN-9). **Severity:**
  minor. Not reachable in practice today: "Undo" shows for about 4 seconds
  after the delete, too short to save a plan edit. It will be reachable
  with LOG-10 (restoring deleted entries, Next) and with sync.
- **Failing test (skipped):** `QA S02-14 D02-60 Undo (D7): an entry restored
  after a new plan version moved the dates is pointed at the version in
  effect on its date` in `app/test/features/log/entry_screen_qa_test.dart`.
- **Steps:** a 2026 plan (v1) with two entries for brush, Mar 1 and Aug 15.
  Delete the Aug 15 entry. Edit the plan and save it as version 2 from
  Jul 1 (the Mar 1 entry is work under v1, so it is a new version).
  `restore` the deletion.
- **Expected:** the restored entry's `plan_version_id` is v2, the version in
  effect on Aug 15 (PLN-9; D7: derived values are worked out again after
  anything that affects them), as `add`, `update` and
  `reassignEntryVersions` would set it.
- **Actual:** it keeps v1. `reassignEntryVersions` leaves deleted entries
  alone (S02-12 AC8), and `restore` writes only `deleted_at` and the
  stamps. The entry's own year still counts it (progress is by date and
  key), but the Entry screen says "Version 1", and anything that groups by
  version (S02-12 AC4's "work logged under v1", S02-16's retired practices,
  reports) reads the wrong one.
- **Fix suggested:** in `restore`, work out the version with `_versionIdOn`
  (as `update` does) and write it unstamped beside `deleted_at`, or run
  `reassignEntryVersions` for the property after the restore, in the same
  transaction.

### Observations (round 8b)

Numbered from 90.

90. **S02-14 AC7 and S02-19 AC18, a practice dropped mid-year.** With v1
    (brush) and v2 from Jul 1 without brush, an entry dated Jun 15 under
    v1 reads "Outside plan years" on the Entry screen and in Entries,
    because the chip uses the version that sets 2026's targets (v2,
    `versionForYear`). Its edit form gives no advice, since AC7 checks the
    version in effect on the date (v1 has brush). Both are as specified,
    and the handoff says the two differ only in a year with a mid-year
    version. S02-16 ("Retired practices") is where the two should meet.
    `QA S02-14 AC7 (observation): …` records the current behaviour.
91. **S02-18, observation 6a-5 confirmed.** A practice added by a mid-year
    version, whose window ended before the version took effect, is
    overdue from the version's first day, on Home and in the Agenda. This
    is S02-17's rule. For the analyst: its own wording ("Window ended
    before this plan version") or leaving it out.
92. **Large text in the test font.** In `flutter test`'s font, where every
    glyph is 1 em wide, Home at 2x on 320 dp overflows in the 3-of-7 card's
    activity rows (`three_of_seven_card.dart`, S01-10), the practice rows
    (`practice_row.dart`) and an agenda row with "In progress"
    (`schedule_widgets.dart`, the status chip beside the text); Home's
    AppBar title ("Home Ranch", S01-7) also fails the contrast guideline
    there. With the SDK's Roboto loaded, nothing overflows and every
    guideline passes on Home and the Agenda at 2x on 320 dp, so these are
    test-font artifacts, like observations 14 and 38. QA's S02-18 test
    loads Roboto from `$FLUTTER_ROOT/bin/cache/artifacts/material_fonts`
    and is skipped if it isn't there. NFR-10 (200% text) is Next; the
    device checklist has a step.
93. **S02-14, two small code notes.** `EditEntryScreen` decides "Date
    range" with `startDateChanged(saved.startDate, saved.endDate)`, a
    helper named for AC7; a `isSameDay` or a comment would read better.
    `openEntry`'s "Undo" ignores `restore`'s `false` (nothing to restore),
    which is right, but shows nothing either; fine while Undo only lives
    for 4 seconds.
94. **S02-18, the month parameter's years.** `parseAgendaMonth` accepts any
    four digits, so `month=0001-01` shows "January 1" and `9999-12` shows
    "January 10000", each "No plan in effect". Nothing breaks. S03-3's
    notification builds the route itself, so limiting it isn't needed.
95. **D02-40, macOS wording.** A Mac without a JDK most likely has Apple's
    `/usr/bin/keytool` stub, which answers "Unable to locate a Java
    Runtime" rather than "command not found". Adding that message to "if
    typing `keytool` gives …" would make the macOS case as plain as the
    others. The paths themselves are right.

### Owner's device checklist for round 8b

1. **S02-14 AC14.** In airplane mode, edit an entry (change its amount) and
   delete another. Force-stop the app (Settings → Apps → Wildlife Plan
   Tracker → Force stop) and reopen it: the edit is there, with "Last
   changed by You …", and the deleted entry is gone from Entries and Home.
2. **Undo.** Delete an entry from Home's "Recent entries"; tap "Undo" on
   "Entry deleted" within a few seconds: the entry is back. Delete it again
   and wait: the snackbar goes after a few seconds and the entry stays
   deleted.
3. **Large text (observation 92).** Set Settings → Display → Font size to
   the largest and Display size to the largest on the phone. Check Home
   (3-of-7 card, "Scheduled in …", "Overdue practices", "Recent entries"),
   the Agenda, an Entry screen and "Edit entry": nothing is cut off or
   overlaps, and every row can be tapped.
4. **Midnight.** Leave Home open across local midnight on the last day of a
   month, then reopen the app: "Scheduled in …" shows the new month.
   (While a screen stays open it keeps the old day until reopened; S03-24's
   `todayProvider` covers that.)

## Round 9: S02-15 and S02-16

Round 9 ran on 2026-11-30 (14:55 to 15:25 UTC) in its own worktree, after
`git reset --hard c442d9a` (the latest `sprint-02`, where S02-13 to S02-16
and S02-18 are merged), with Flutter 3.50.1, `flutter pub get` and `dart
run build_runner build --delete-conflicting-outputs` (the tree stayed
clean). The code under test is S02-15 and S02-16 from `32b3229` (merged
at `f755350`) and the S02-16 follow-up in `c442d9a`. This is the first QA
of both stories. S02-13, S02-14 and S02-18 were not verified here (rounds
8a and 8b have them); only S02-13 AC4's deferred row and S02-14 AC7's
changed tests were read, as asked.

| Story (round 9) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-15 Limit a practice to certain plan years | 7 | 7 | 0 | 0 | Done |
| S02-16 Retired practices after a mid-year change | 8 | 8 | 0 | 0 | Done |

No defect was found. Observations 100 to 103 are for the analyst (100 is
the known gap the main session asked about).

### Results of analyze and test (round 9)

| Check | Before QA (at `c442d9a`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after `pub get` and `build_runner` | empty | QA's 3 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 1693 passed, 2 skipped (S02-21's two) | 1712 passed, 2 skipped (S02-21's two), 0 failed |
| `TZ=America/Chicago flutter test` | 1695 passed (developer's run; not re-run by QA before its tests) | 1714 passed, 0 skipped, 0 failed |

QA added 19 tests in three new files. No production code and no existing
test was changed.

- `app/test/core/domain/retired_practices_qa_test.dart`: 10 unit tests
  (S02-16 AC1, AC2, AC4, AC5, AC6, AC8: versions from Jan 1, Jul 1 and
  Dec 31 on each side of the day; two mid-year versions; a practice
  dropped and brought back; dropped, brought back and dropped again;
  entries before, on and after the drop, deleted and in other years; the
  3-of-7 count with 200 acres of retired work).
- `app/test/features/home/retired_practices_qa_test.dart`: 4 widget tests
  (the day v2 takes effect at 03:00 UTC, which is Jun 30 in Central time;
  a retired practice's entry moved in "Edit entry"; Home's section with a
  200-character name at 320 dp, Roboto and 2x text, light and dark).
- `app/test/features/import/practice_years_qa_test.dart`: 5 widget tests
  (S02-15: plan years changed after a practice was limited; a new version
  carrying the limit; a limit saved as a new version mid-year, which
  retires the practice (S02-16 AC3 through the screens); the editor and
  Review at 320 dp, Roboto and 2x text, light and dark).

### S02-15 Limit a practice to certain plan years

QA read PLN-6, the criteria, the handoff and the diff of
`formatting.dart`, `practice_input.dart`, `practice_editor_screen.dart`,
`practices_step.dart`, `review_step.dart` and `plan_summary.dart`, and
the 25 developer tests.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-15 AC1: in the import wizard on a 2024–2028 plan, "Plan years" has "Every plan year" on; off shows one FilterChip per year, 2024 to 2028` and `… in the edit wizard, an existing practice of a 2024–2028 plan shows the same section and chips`; unit `S02-15 AC1: a 2024–2028 plan offers 2024 to 2028`. QA: `QA S02-15 AC1 AC3 AC7: at 320 dp with Roboto and text at 2x (light)` and `(dark)`: the switch and all six chips (2024–2028 and a saved 2030) are inside 320 dp, each chip at least 48 dp high, no S02-15 text is cut off, nothing overflows, and the tap-target, labelled tap-target and contrast guidelines pass | PASS |
| 2 | `S02-15 AC2: an ongoing plan starting in 2026, today in 2026, offers 2026 to 2031` and `… a later year already saved on the practice is offered too, selected, with the switch off` (2035); unit tests for the range, a saved later year, an earlier-started plan and one starting after the current year + 5. QA: `QA S02-15 AC7: a practice limited to [2024, 2030] …` shows a saved year before the plan's new start (2024) offered and still chosen | PASS |
| 3 | `S02-15 AC3: "Every plan year" off with no chip selected, Save shows "Choose at least one year" and doesn't save` (the error stays quiet until Save, follows the chips once tapped, and the switch back on saves `[]`); unit `S02-15 AC3: …`; `validation_table_test.dart`'s "Plan years" rows (blocks). QA's 320 dp test shows the error again after the last chip is unchosen | PASS |
| 4 | `S02-15 AC4: chips 2025 and 2027 save years [2025, 2027]; the list row, Review and the Plan screen show "Only in 2025 and 2027"` (tapped 2027 then 2025; saved ascending); `… with "Every plan year" on, years is empty and no line shows; turning it on clears saved years`; `S02-13 AC4: a practice limited to certain years (S02-15) shows "Only in 2025 and 2027" on the Plan screen, and keeps its row and key` (S02-13's deferred row: same id and key, Census has no line). QA: `QA S02-15: a new version saved for another change carries the practice's years, under the same key …`; `QA S02-15 AC4, S02-16 AC3: limiting a practice to 2027 through a new version …` ("Only in 2027" on step 4 and Review) | PASS |
| 5 | Unit `S02-15 AC5: …` ("Only in 2025, 2026 and 2028" from [2028, 2025, 2026]), `[2027] gives "Only in 2027", and [] gives null`, and two years / more than three not capped | PASS |
| 6 | `S02-15 AC6: a practice limited to [2027], the only one under Erosion control: in 2026 Home, the 3-of-7 card and the picker leave it out; in 2027 all three include it` (today Mar 1, 2027, since the year button offers only past and current years; read: Home, the card and the picker all use `appliesInYear`) | PASS |
| 7 | `S02-15 AC7: import: … Review shows the caution Recommendation and "Save plan" saves it` (exact text, caution icon, "Recommendation", no link; saved with years [2030] and applying in no year 2024–2030) and `S02-15 AC7: edit: … "Save changes" saves, and the editor shows it under the chips`; unit tests (joined years, an ongoing plan, one year inside gives none); `validation_table_test.dart`'s "Advises" row. QA: `QA S02-15 AC7: a practice limited to [2024, 2030]: moving the plan from 2024–2030 to 2026–2030 keeps 2030 (no advice …); moving it to 2026–2028 gives the advice naming both years, and Save plan still saves` | PASS |

Edge cases probed for S02-15:

- **Years outside the plan.** Saved years before the start and after the
  end both show as chips, chosen, so they can be unchosen (AC2's
  assumption). With one year inside, there is no advice; with all
  outside, the advice joins them ("limited to 2024 and 2030").
- **The switch off with no year** blocks with "Choose at least one year"
  and saves nothing; it is a data validation (Q85).
- **Plan years changed after a practice was limited.** Step 2's change
  reaches the editor's chips and Review's advice at once (QA test above).
  A start year may only be up to next year (Q14), so QA moved the end
  year to leave both years outside.
- **A new version that carries the practice.** `startEdit` copies
  `years`; v2's copy has a new id, the same key and [2025, 2027]. Home in
  2026 shows it neither as planned nor as retired, since it applied in
  2026 under neither version.
- **The 3-of-7 card, the picker and Home in an excluded year**: covered
  by the developer's AC6 test. Through the screens, a practice limited to
  2027 by a version from Nov 28, 2026 leaves 2026's Planned practices,
  shows under "Retired practices" ("Habitat control · Dropped Nov 28,
  2026", "40 of 200 acres"), Habitat control is "Not in plan" (it was the
  only one), and the entry's chip is "Retired".
- **Large text, 320 dp, light and dark.** With Roboto loaded from the SDK
  and text at 2x, the section, the switch, six chips, the error, the
  advice (with a 113-character name) and Review's advice and "Only in"
  line fit and aren't cut off, and both themes pass the guidelines. The
  editor's older texts "Window starts", "Window ends" and the AppBar's
  "Edit practice" are ellipsized at that size (observation 28, NFR-10 is
  a Next item). In the test font (1 em glyphs) Review's bottom bar
  ("Back", "Save plan") overflows at 2x on 320 dp; with Roboto it fits,
  so it is a test-font artifact like observation 38's.

### S02-16 Retired practices after a mid-year change

QA read the story's notes, the criteria, both handoff notes (including
"Follow-up after the merge"), S02-19 AC17 and AC18, S02-14 AC7, Q87, and
the diff of `retired_practices.dart`, `entry_rules.dart`,
`entry_list.dart`, `entry_detail.dart`, `dashboard.dart`,
`retired_section.dart`, `plan_dashboard.dart`, `entries_screen.dart`,
`entry_screen.dart` and `year_providers.dart`, and the 27 developer
tests.

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-16 AC1: K1, dropped by v2 from Jul 1, is retired in 2026 with v1's description and activity, dropped on 2026-07-01`; `… 2027 (today 2027-02-01) and 2025 have no retired practices`; `… the versions' order doesn't matter, and a past year runs to Dec 31`. QA: `QA S02-16 AC1 AC4: v2 from Jul 1 retires K1 from Jul 1 on, not on Jun 30` (Jun 30, Jul 1, Dec 31 and from 2027) | PASS |
| 2 | `S02-16 AC2: a change at the year boundary retires nothing`. QA: `QA S02-16 AC2: v2 from Jan 1, 2026 retires nothing in 2025 or 2026, whatever today is` (six year and day pairs) | PASS |
| 3 | `S02-16 AC3: K1 kept in v2 but limited to [2027], having applied every year in v1, is retired in 2026, dropped on 2026-07-01`. QA, through the screens: `QA S02-15 AC4, S02-16 AC3: limiting a practice to 2027 through a new version from Nov 28, 2026 retires it in 2026 on Home, the 3-of-7 card and the Entries list` | PASS |
| 4 | `S02-16 AC4: v2 taking effect 2027-03-01, today 2026-11-29: 2026 has no retired practices`; `… a version in effect only after today doesn't count, even when it is the latest`; `… a version that starts and ends after today, before the year ends, counts only once today reaches it`. QA: `QA S02-16 AC1 AC4: v2 from Dec 31 retires K1 only from Dec 31, dropped Dec 31; 2027 has none`; `QA S02-16 AC4: in June, while v2 is in effect and v3 is still to come, only K1 is retired`; `QA S02-16 AC4 AC7 AC8: at 2026-07-01 03:00 UTC …` (retired in UTC, still planned in Central time, where the local date is Jun 30) | PASS |
| 5 | `S02-16 AC5: K1's entries go to a retired group for K1, K3's to K3, and a key in no version and no key are unplanned`; `… without the retired input, …outside the plan's years, as before`; `… a retired practice with no entries still has its group; a retired key that is also a year's practice stays planned`; `… retired practices are never part of the 3-of-7 input or the year's progress (Q24)`. QA: `QA S02-16 AC5: K1 entries dated before, on and after the drop all go to its retired group; deleted and other years' don't`; `QA S02-16 AC5 (Q24): 200 acres of retired K1 work don't make Habitat control met; K2 alone sets its state` | PASS |
| 6 | `S02-16 AC6: K1 (target 200 acres) with 40 acres logged in 2026 reads "40 of 200 acres"`; `… a no-target retired practice reads "No entries", "1 entry" or "<n> entries"`. QA: "60 of 200 acres" for entries before, on and after the drop | PASS |
| 7 | `S02-16 AC7: Home for 2026 shows "Retired practices" after "Planned practices", with its text and a row for Prescribed burning` (title, text, the row's four texts in order, after the last planned group, not planned, no "Outside the plan's years"); `… with no retired practices the section is absent, also in a year before the change`; the subtitle unit test; `S02-16 AC7: Home's "Retired practices" meets the tap-target and contrast guidelines (light)` and `(dark)`; `S02-18 AC12: Home shows every section in order, with Retired practices (S02-16) between Planned practices and Unplanned work` (all ten sections). QA: `QA S02-16 AC7: at 320 dp with Roboto and text at 2x (light)` and `(dark)` (a 200-character name wraps; subtitle, progress, chip and title inside 320 dp and not cut off; guidelines pass) | PASS |
| 8 | `S02-16 AC8: a K1 entry shows "Retired" in the Entries list, not "Unplanned"; "Unplanned work" and the 3-of-7 card don't change` (Habitat control "Not in plan" with 200 acres of retired work; the unplanned entry stays "Unplanned"); `S02-16 AC8: the Entry screen of a K1 entry shows the chip "Retired", not "Unplanned" or "Outside plan years"; an unplanned entry's doesn't` (Version 1 kept); unit `S02-16 AC8: the Entries list marks K1's entries "Retired" …`. QA: `QA S02-16 AC5 AC8: the Entries rows for K1 in 2026 are all "Retired"; in 2025 and 2027 they are not`; `QA S02-16 AC8, S02-14 AC7: a retired practice's entry moved within v1's months … stays "Retired" …`. Read: Home's "Recent entries" (S02-18) uses the same `EntryTile` and `entryRowsProvider`, so it shows "Retired" too | PASS |

**S02-14 AC7 after the follow-up.** QA read the diff of
`entry_screen_test.dart` in `c442d9a`. The first two AC7 tests drop
brush with v2 from Jul 1, 2026, so brush is retired in 2026 (S02-16 AC1),
and "Retired" is checked first (S02-16's notes, S02-19 AC18's note, Q87).
Their entries showing "Retired" is right; each changed line cites S02-16
AC8. AC7 is still fully tested:

- the validator: the eight `S02-14 AC7` unit tests in
  `entry_detail_test.dart` (the version on the new date decides, a
  practice not applying in the new year, no version, calendar-day
  comparison, no advice with the date unchanged, never invalid);
- the advice on the form, its exact S02-19 AC17 text and "Recommendation",
  and Save working: the first AC7 widget test (Jun 15 to Jul 15, 2026);
- "The entry becomes "Outside plan years"": the new third test, with v2
  from 2027-01-01, which retires nothing (S02-16 AC2), the entry moved
  from Dec 15, 2026 to Jan 15, 2027, the advice shown, saved, "Outside
  plan years" and not "Retired", Version 2;
- no advice with the start date unchanged: the notes test (now showing
  "Retired" before the edit).

**The known gap (observation 100).** QA confirmed it with `QA S02-16 AC8,
S02-14 AC7: …`: a retired burning entry moved from Apr 10 to Aug 10,
2026 (after v2 from Jul 1 dropped it) shows S02-19 AC17's advice, which
ends "It's kept with the practice and marked "Outside plan years"", and
after Save the Entry screen shows "Retired", not "Outside plan years".
Moved within v1's months (Mar 10 to Apr 10), no advice shows and it stays
"Retired" on Version 1. Every criterion is met as written: S02-14 AC7 and
S02-19 AC17 fix the advice's text, and S02-14 AC7's "becomes Outside plan
years" is overridden for retired practices by S02-19 AC18's note and
S02-16 AC8. So QA records it as an observation, not a defect.

Edge cases probed for S02-16:

- **Versions taking effect Jan 1** (nothing retires, in either year),
  **Jul 1** (retired from Jul 1, not Jun 30) and **Dec 31** (retired only
  on Dec 31, "Dropped Dec 31, 2026"; and from 2027 looking back at 2026;
  2027 has none).
- **Two mid-year versions in one year**: each practice takes the day of
  the version that dropped it (May 1, Sep 1). In June, with v3 saved
  ahead for Sep 1, only v2's drop counts.
- **Dropped and brought back**: retired while v2 is in effect; once v3
  brings it back, it is planned again and its March and June work counts
  ("100 of 200 acres"). Dropped again by v4: retired from v4's day, with
  v3's description and target.
- **Entries before and after the drop**: all of the year's entries for
  the key are retired, including on the drop day and after it (AC5 doesn't
  split them; the handoff says so). Deleted entries and other years'
  entries are left out; 2025's and 2027's are "Outside plan years".
- **The 3-of-7 count**: 200 acres of retired work never make an activity
  met; Habitat control stays "Not started" with brush, or "Not in plan"
  when the retired practice was its only one.
- **Home's section order**: the developer's ten-section test, read.
- **The Entries list, Recent entries and the Entry screen chips**:
  "Retired" (neutral tone) in all three; never with "Unplanned" or
  "Outside plan years".
- **`TZ=America/Chicago`**: at 2026-07-01 03:00 UTC the app's local date
  is Jun 30 in Central time, so v2 isn't in effect and burning is still
  planned; in UTC it is retired. `droppedOn` is a date-only UTC value and
  `formatDate` doesn't convert it, so "Dropped Jul 1, 2026" reads the same
  in both zones (the full suite passes in both).
- **Long names at 320 dp and 2x text**: the row wraps, nothing overflows.

### Review of the diff (round 9)

- No network use, no secrets, no new packages, no schema change;
  `build_runner` leaves the generated code unchanged.
- `retiredPractices` follows the notes' definition. `classifyEntries`,
  `entryRows`, `entryDetail` and the dashboard take `retired` as an
  optional input, and every caller in `lib/` passes it
  (`yearDashboardProvider`, `entryRowsProvider`, `entryDetail`), each
  with `localToday(clock)`.
- The editor's `_yearChoices` is worked out once in `initState`; the
  editor is a new screen each time it opens, so a plan-years change on
  step 2 reaches it (QA test above).
- No dead code found: `joinYears`, `thisPracticeLabel` and the new
  labels all have callers.

### Observations (round 9)

Numbered from 100.

100. **S02-16 and S02-14 AC7, for the analyst: the edit form's advice
     for a retired practice.** Moving a retired practice's entry to a
     date whose version doesn't have it (for example Apr 10 to Aug 10,
     2026, after v2 from Jul 1 dropped it) shows S02-19 AC17's advice,
     which says the entry will be "marked "Outside plan years"". After
     Save the entry is "Retired" (S02-16 AC8), so the advice names the
     wrong chip. The rest of the advice is true: the entry doesn't count.
     No criterion covers the form for a retired practice, so this is not
     a defect. A criterion could give a retired practice its own text,
     for example "Prescribed burning was dropped from your plan on Jul 1,
     2026, so this entry won't count toward 2026's progress or 3-of-7.
     It's kept with the practice and marked "Retired"." Tested as built
     in `QA S02-16 AC8, S02-14 AC7: …`.
101. **S02-16, for the architect and analyst (sync): a version that was
     never in effect.** `planTimeline` leaves the first of two versions
     with the same effective date ending the day before it began (S02-12
     AC7, D7). The app can't make such a tie (S02-12 AC9 needs a later
     date), but a sync merge can. `retiredPractices` reads such a version
     as in effect, since only its start is checked against the end of the
     window and its end against Jan 1. QA's throwaway probe: v1 Jan 1 to
     Jun 30 (K1), v2 from Jul 1 ending Jun 30 (K1 and K5), v3 from Jul 1
     (K1) gives K5 as retired, "Dropped Jul 1, 2026", although K5 was
     never in the plan. Skipping a version whose `effective_to` is before
     its `effective_from` would fix it. Sync is a Sprint 3 matter.
102. **S02-16, for the analyst: a mid-year version whose plan years start
     next year.** If v2 takes effect on Jul 1, 2026 with plan years from
     2027 (S02-12 AC6 lets a new version's start year change), the year's
     version for 2026 is v2, which doesn't apply in 2026. Home then says
     "No plan in effect for 2026." and shows no sections, while every
     practice of v1 is retired: the Entries list and the Entry screen show
     "Retired" for v1's work, where before S02-16 they showed "Outside
     plan years". This follows the notes' definition ("not among V's
     practices that apply in Y"). Whether 2026 should have a plan for its
     first half at all is S02-12's question, not S02-16's.
103. **S02-16, a note: all of a retired key's entries are retired.** An
     entry dated after `droppedOn` (possible when a version is saved with
     an effective date before work already logged) is also "Retired",
     not "Outside plan years", as the handoff says and AC5 allows. QA
     tested it (`QA S02-16 AC5: … before, on and after the drop …`).

## Round 10: S02-23

Round 10 ran on 2026-11-30 in its own worktree, after `git reset --hard
d040398` (the latest `sprint-02`, with both batches of S02-23: batch 1 in
`8379a77`, merged at `2916c21`, and batch 2 in `d040398`), with Flutter
3.50.1, `flutter pub get` and `dart run build_runner build
--delete-conflicting-outputs` (the tree stayed clean). This is the first QA
of S02-23 and the last round before v0.2.0.

QA read the story, both handoff notes, the "Triage before v0.2.0" table,
D02-50, D02-60, observations 85, 87, 95, 6a-5, 91, 6a-6, 90, 100 and 101,
the whole `app/lib/` diff from `041b2b6` to `d040398` (16 files), the 15
test files it adds or changes, and `docs/release-signing.md`.

| Story (round 10) | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S02-23 Fixes before v0.2.0 | 12 | 12 | 0 | 0 | Done |
| D02-50 (S02-13) "Plan updated" covers the edit wizard's Next | 1 defect | Fixed | | | S02-13 stays Done |
| D02-60 (S02-14) Undo keeps the old plan version | 1 defect | Fixed | | | S02-14 stays Done |

No new defect. Observations 110 to 113 are for the analyst and the owner;
none blocks v0.2.0.

### Results of analyze and test (round 10)

| Check | Before QA (at `d040398`) | After QA (with QA's tests) |
| --- | --- | --- |
| `git status --porcelain` after `pub get` and `build_runner` | empty | QA's 6 new test files, this report and the sprint file |
| `flutter analyze` | No issues found! | No issues found! |
| `flutter test` (UTC) | 1800 passed, 2 skipped (S02-21's two) | 1847 passed, 2 skipped (S02-21's two), 0 failed |
| `TZ=America/Chicago flutter test` | 1802 passed (developer's run) | 1849 passed, 0 skipped, 0 failed |

QA added 47 tests in six new files. No production code, data file or
existing test was changed.

- `app/test/core/domain/fixes_before_release_qa_test.dart`: 17 unit tests
  (AC8, AC10, AC12 at their edges).
- `app/test/core/data/entry_restore_qa_test.dart`: 4 unit tests (AC3,
  AC4: Undo's plan version).
- `app/test/features/plan/plan_fixes_qa_test.dart`: 8 widget tests (AC1,
  AC2, AC5, AC6; Roboto at 320 and 360 dp).
- `app/test/features/plan/advice_contrast_qa_test.dart`: 9 tests (the
  advice colours' contrast by the WCAG formula; see "The contrast
  reading" below).
- `app/test/features/log/retired_entry_advice_qa_test.dart`: 4 widget
  tests (AC7, AC8 through "Edit entry", and its guidelines in both
  themes).
- `app/test/features/schedule/added_after_window_qa_test.dart`: 5 widget
  tests (AC9, AC10 on Home and the Agenda, wrapping windows, 320 dp with
  Roboto and 2x text).

### S02-23 Fixes before v0.2.0

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `S02-23 AC1: right after "Plan updated", "Edit plan" then "Next" can be tapped at 360 x 640 dp` and `… at 320 x 568 dp` (Roboto; the snackbar is inside `PlanScreen`, not hit-testable on the wizard, and "Next" takes the tap). QA's `QA S02-13 D02-50: right after "Plan updated", "Edit plan" then "Next" can be tapped at 360 x 640 dp` runs: the diff removes only its `skip:` line. QA: `QA S02-23 AC2 AC1: at 320 x 568 dp, "Plan saved as version 2", then at once "Edit plan", a change and "Save changes" (now in place) shows "Plan updated" once, and "Edit plan" then "Next" can be tapped again` (two saves inside 4 seconds: the second notice waits in the Plan screen's queue, one snackbar at a time, never over the wizard); `QA S02-23 AC1: at 360 x 640 dp, "Plan updated" then Back from the wizard and Back to Home: Home doesn't show it, "Log work" can be tapped, and the Plan screen opened again doesn't show it again` | PASS |
| 2 | `S02-23 AC2: right after "Plan saved as version 2", "Edit plan" then "Next" can be tapped at 360 x 640 dp` and `… 320 x 568 dp`; `S02-23 AC2: the wizard opened on its own at /properties/<id>/plan/edit lands on the Plan screen, which shows "Plan updated"` (and only once, after it times out). S02-13 AC7's and AC9's tests are unchanged (`git diff 041b2b6 d040398` touches no S02-13 test but the skip line above) and pass | PASS |
| 3 | Unit `S02-23 AC3: an entry restored after version 2 took effect before its date is under version 2, with no change recorded for it` (the whole row equals the deleted row with `plan_version_id` v2 and the Undo's stamp; `changes` is `deleted_at`, `deleted_at`); widget `entry_restore_version_test.dart` (the Entry screen shows "Version 2"). QA's `QA S02-14 D02-60 Undo (D7): an entry restored after a new plan version moved the dates is pointed at the version in effect on its date` runs: the diff removes only its two `skip` lines. QA: `QA S02-23 AC3: v2 from Jul 1 that drops the practice still takes the restored Aug 15 entry …`; `QA S02-23 AC3: a second restore of the same delete changes nothing and returns false` | PASS |
| 4 | Unit `S02-23 AC4: with the same version still in effect, the row is written as before` and `S02-23 AC4: dated before any plan, the restored entry still has no version`. S02-14's Undo tests in `entry_restore_test.dart` and QA's in `entry_screen_qa_test.dart` are unchanged (the diff only adds) and pass. QA: `QA S02-23 AC4: v2 taking effect after the entry's date (Sep 1 vs Aug 15) leaves the restored entry on v1, written as before`; `QA S02-23 AC3 AC4: v1 edited in place to start in 2027 while the 2026 entry is deleted: the restored entry has no version (null), with no change row for it` (the version in effect on the date is gone, not just "never there") | PASS |
| 5 | `S02-23 AC5: a tap outside the dialog keeps it open with the date and note; Back and Cancel close it and save nothing`; `S02-23 AC5: with work logged, "Save changes" tapped twice opens one dialog that stays open`. Read: `barrierDismissible: false` in `showNewVersionDialog`; `_saving` already ignores a second tap. QA: `QA S02-23 AC5: at 320 x 568 dp, taps at each corner and each side of the barrier keep the dialog open with its date and note; Cancel saves nothing` (a 487-character note kept) | PASS |
| 6 | Unit `S02-23 AC6: the Plan screen's missing practices advice for none, one, two and three, based on the 3-of-7 rule` (exact texts; the wizard's text unchanged). Widget: `S02-23 AC6: 4 ticked activities with no practice under Supplemental water show no coverage banner and the caution Recommendation above the activity cards`; `… two activities without practices are joined in one advice`; `… with a practice under every ticked activity, there is no missing-practices advice`; `S02-23 AC6: the Plan screen with the advice meets the tap target and contrast guidelines (light)` and `(dark)`. QA: `QA S02-23 AC6: with a practice under every ticked activity, no frame shows the missing-practices advice while the Plan screen loads` (60 frames of 16 ms after "View plan"); `QA S02-23 AC6: with Supplemental water missing, the advice shows only once the practices have loaded, never with an empty list`; `QA S02-23 AC6: 3 ticked activities with one missing show the coverage banner (counting 3) and the advice, banner first`; `QA S02-23 AC6: a plan whose every ticked activity lacks a practice …` (four joined). The contrast guideline's failure with Roboto is a measuring artefact: the colours are 7.26:1 (below) | PASS |
| 7 | `S02-23 AC7: a retired practice's entry moved to Aug 1 shows "dropped from your plan on Jul 1, 2026 … marked "Retired"", saves, and shows "Retired" and "Version 2"` (exact text, "Recommendation", the caution icon, "Based on: <96-354 title>", no "Outside plan years"); `S02-23 AC7: the same entry moved to Apr 1 instead shows no advice, since v1 has the practice`. QA: `QA S02-23 AC7: moved onto the drop date (Jul 1) the retired advice shows; moved back to Mar 15 it goes; moved to Jul 1 again and saved, "Retired" on Version 2`; `QA S02-23 AC7: "Edit entry" with the retired advice meets the tap target and contrast guidelines (light)` and `(dark)` | PASS |
| 8 | Unit, `entry_detail_test.dart`: `S02-14 AC7, S02-23 AC8: … retired in that year, gives AC7's caution Recommendation with the day it was dropped`; `S02-23 AC8: before the version that drops it takes effect, brush isn't retired yet, so the advice is S02-19 AC17's`; `S02-23 AC8: v2 from 2027-01-01 dropping brush retires nothing, so an entry moved from 2026-12-15 to 2027-01-15 gets S02-19 AC17's advice` (and null when unchanged); `S02-23 AC8: retiredEntryAdvice gives the date in the shared format`. QA unit: Jul 1, Nov 30 and Dec 31 give the retired text, Jun 30 and Jan 1 none; an entry already after the drop moved again; the same day at another time is no change; into 2025 (before any plan) and into 2027 (today Feb 1, 2027) give AC17's text for that year; before v2 takes effect AC17's, on its first day the retired text; dropped and brought back in the year gives AC17's (observation 110); a drop on Dec 31 names "Dec 31, 2026". Each is a caution Recommendation based on 96-354 (advice has no blocking level). QA widget: `QA S02-23 AC8: today Feb 1, 2027, moved into 2027 the advice is S02-19 AC17's for 2027 …, and Save works; moved within 2026 it is the retired advice` (saved; "Outside plan years", Version 2). Save is never blocked in any case | PASS |
| 9 | `S02-23 AC9: Home's "Overdue practices" lists a practice v2 added after its Apr–May window with "Window ended May 31, before it was added to your plan" and "Overdue"; v1's Apr–May practice reads "Window ended May 31"; tapping opens the log form with today`; `S02-23 AC9: the Agenda's "Overdue" shows the same labels, and tapping opens the log form with today`; QA's `QA S02-18 AC4 AC9 (observation 6a-5): …` now expects the worded label (as the story says). QA: `QA S02-23 AC9 AC10: Dec–Feb and Nov–Jan practices v2 added on Jul 1 wrap the year end, so they are not overdue on Home or the Agenda (7/2)` and `(12/10)` (in December both are listed in the month, not overdue; the Apr–May one is worded); `QA S02-23 AC9: the worded row at 320 dp with Roboto and 2x text wraps in full, with nothing cut off (light)` and `(dark)` | PASS |
| 10 | Unit, `agenda_test.dart`: `S02-23 AC9: on 2026-07-02, …`; `S02-23 AC10: carried over Mar–May is not added after its window; added Apr–Jun (ended Jun 30, v1's last day) is; added Jun–Aug (overdue from Sep 1) is not` (order, statuses and dates equal `overduePractices`'s), and the cases for Jul 1, a version whose practice doesn't apply that year, and AC12's tie. QA unit: a v2 from the window's last day (May 31) isn't worded, from the day after (Jun 1) is; worded on Jul 1 and Dec 31; a key v1 had with another window isn't worded (observation 111); a key v1 had only for 2027 is worded in 2026; wrapping windows are never overdue; a first plan is never worded; a key only a never-in-effect version had is still worded, in all 24 orders. QA widget: `QA S02-23 AC10: on Sep 2, a Jun–Aug practice v2 added on Jul 1 reads "Window ended Aug 31" (not worded) and an Apr–Jun one is worded, on Home and the Agenda` (oldest first). S03-3's "Overdue:" line isn't built; `OverdueRow` is the only reader of `windowEndedLabel` | PASS |
| 11 | Manual: QA read "What you need" in `docs/release-signing.md`. The sentence that names "not recognized" and "command not found" now also gives macOS's "Unable to locate a Java Runtime" from Apple's `/usr/bin/keytool` stub and sends the reader to the same full paths (the macOS one is Android Studio's bundled JBR). `QA D02-40: the guide gives Android Studio's keytool path on …` passes. A small wording note in observation 113 | PASS |
| 12 | Unit, `retired_practices_test.dart`: `S02-23 AC12: v2 was never in effect, so 2026 has no retired practice, in any order of the versions` (QA's case, all six orders); `S02-23 AC12: isEverInEffect is false only for a draft, a version with no effective date, or one ending before it begins`. QA: `QA S02-23 AC12: the never-in-effect version is the higher number (v3 ends before it begins); nothing is retired and K5 is not` (six orders; `versionInEffectOn` and `versionForYear` give v2); `QA S02-23 AC12: a key dropped only by the never-in-effect version is not retired; one dropped by the version in effect is, dropped Jul 1`; `QA S02-23 AC12: isEverInEffect and isInEffectOn for a draft, a version with no date, a one-day version and a reversed one` (times of day ignored). Read: the other readers S02-23 touches (`isAddedAfterWindow`, `editedEntryPlanYearAdvice` through `practiceInEffectOn`) use `isInEffectOn`, which now checks `isEverInEffect`; its results are unchanged for every other version | PASS |

**D02-50: Fixed.** "Plan updated" and "Plan saved as version n" go to
`planNoticeProvider` and show in the Plan screen's own
`ScaffoldMessenger`, so the wizard pushed over it is never covered: the
developer's tests and QA's at 360 x 640 and 320 x 568 dp with Roboto,
including both notices, two saves inside 4 seconds, and Back to Home.
Home's notices (D01-5) still work: `home_screen.dart` uses the same
`ScreenNoticeHost` mixin with `homeNoticeProvider`, D01-5's tests
(`practices_review_test.dart`, `end_to_end_qa_test.dart`) are unchanged and
pass, and `QA S02-23 AC1 (D01-5 still): …` shows the Plan screen's notice
doesn't reach Home's Scaffold.

**D02-60: Fixed.** `restore` works out `_versionIdOn(propertyId,
startDate)` in its transaction and writes it with `deleted_at` and the
stamp, with no `changes` row. Checked for a new version that moved the
date (v2), one that took effect after it (v1 kept), a version that
dropped the practice (v2: the version in effect, whatever its
practices), a date with no version any more after an in-place edit (null)
and a date before any plan (null).

**The contrast reading (AC6).** The 12 sp "Based on" link of a caution
advice banner is painted in `colorScheme.onTertiaryContainer` on
`colorScheme.tertiaryContainer` (`noticeColors`; QA read both from the
Plan screen's widget tree; the `TextButton` adds no background). From
`ColorScheme.fromSeed(0xFF2E7D32)`:

| Theme | Text (onTertiaryContainer) | Background (tertiaryContainer) | WCAG 2.x ratio |
| --- | --- | --- | --- |
| Light | `#1F4D52` | `#BCEBF0` | 7.26:1 |
| Dark | `#BCEBF0` | `#1F4D52` | 7.26:1 |

The other tones are as good: error 7.24:1 and info 7.24:1 in both themes.
All are above 4.5:1 (and 7:1, AAA). With Roboto loaded, QA reproduced the
guideline's failure and read the colours it measured: in light it took
the background as `#BCEBF0` (right) and the text as `#8EBDC2`, and in
dark the background as `#1F4D52` (right) and the text as `#4D7B80`. Neither
"text" colour is in the theme: both are anti-aliased edge pixels, a blend
of the two, which the guideline picks as the most common "dark" (or
"light") colour in the 440 x 48 dp button, where thin 12 sp strokes have
few fully covered pixels. With the test font, whose glyphs are solid
boxes, it reads the exact colours and passes. **Verdict: a measuring
artefact, not a colour problem.** No defect. The ratio is guarded by
`QA S02-23 AC6: the caution advice banner's text and "Based on" link are
at least 4.5:1 on its background (light)` and `(dark)` (and the other
tones), which compute it from the theme, and by `QA S02-23 AC6: on the
Plan screen, the "Based on" link's Text is painted in
onTertiaryContainer inside a tertiaryContainer box, at least 4.5:1`.
Round 8a's observation 89 is the same effect.

**Tests changed by the story.** QA read the diff of each existing test the
batch 2 handoff lists. None is weakened beyond what the changed criteria
ask:

- `QA S02-16 AC8, S02-14 AC7: …` (`retired_practices_qa_test.dart`): the
  `textContaining('marked "Outside plan years"')` check becomes the exact
  AC7 text plus a check that "Outside plan years" is absent: stricter.
  The rest (Version 1 for the Apr move, "Retired" and Version 2 after
  Save) is unchanged.
- `QA S02-18 AC4 AC9 (observation 6a-5): …` (`agenda_qa_test.dart`): one
  expected label, now AC9's text; the row's three texts are still checked
  in order.
- S02-14's `moving a planned entry to a date whose version doesn't have
  the practice …` (`entry_screen_test.dart`): the exact AC17 text becomes
  the exact AC7 text, as S02-23 says; the year-boundary test gains a check
  that AC17's 2027 text stays (AC8's example).
- The S02-14 AC7 unit test in `entry_detail_test.dart`: the exact text,
  kind, level and source are still checked, with AC7's text; AC17's text
  moves to a new test with today Jun 20, so it is still covered.
- The two `skip` removals (D02-50, D02-60) change nothing else, and the two
  S02-18 calls of `overduePracticesOf` only gain `plans:` with the same
  expected values.

### Review of the diff (round 10)

- No network use, no secrets, no new package, no schema change;
  `build_runner` leaves the generated code unchanged. `home_notice.dart`
  is removed and nothing imports it (`flutter analyze` is clean).
- `ScreenNoticeHost` is Home's old code moved into a mixin, unchanged in
  behaviour: listen with `fireImmediately`, show after the frame, `take`
  once. `planNoticeProvider` is app-wide, like `homeNoticeProvider`; only
  one Plan screen is ever open, so that is enough.
- `PlanDashboard` and `overduePracticesProvider` now also wait for
  `propertyPlansProvider`, which the dashboard is built from, so neither
  adds a visible loading step.
- `isInEffectOn`'s results are unchanged: a version that ends before it
  begins could never contain a date. Only `retiredPractices`'s own
  `_inEffectBetween` needed the guard, and it gets it through the
  `isEverInEffect` filter.
- `editedEntryPlanYearAdvice` now returns early when the practice is in
  effect on the new date, and passes `practiceAppliesInYear: false` to
  `entryPlanYearAdvice`: the same results as before for every non-retired
  case.
- No dead code found: `addedAfterWindowText`, `addedAfterItsWindow`,
  `isAddedAfterWindow`, `retiredEntryAdvice`,
  `planScreenMissingPracticesAdvice` and `isEverInEffect` all have callers.

### Observations (round 10)

Numbered from 110.

110. **S02-14 AC7 and S02-19 AC17, for the analyst (as before S02-23):
     a practice dropped and brought back in the same year.** With v1 (Jan
     1) having Brush management, v2 from Jul 1 dropping it and v3 from Oct
     1 bringing it back, today Nov 30, 2026: moving a Brush management
     entry to Aug 1 shows AC17's "Brush management isn't in your plan for
     2026, so this entry won't count toward 2026's progress or 3-of-7.
     It's kept with the practice and marked "Outside plan years"." But v3
     sets 2026's targets and has the key, so `classifyEntries` counts the
     entry under the practice: it does count and isn't marked. The advice
     follows the version in effect on the date (S02-14 AC7), while the
     screens follow the year's version. S02-23 AC8 keeps AC17's text here
     on purpose ("as before"), so this is not a defect, and it needs two
     mid-year versions. A later criterion could give no advice when the
     key is among the year's practices (`PropertyPlans.forYear`). Recorded
     in `QA S02-23 AC8: dropped by v2 (Jul 1), brought back by v3 (Oct 1)
     …`, which also shows `classifyEntries` grouping the Aug 1 entry under
     the practice, with nothing "Outside plan years".
111. **S02-23 AC10, for the analyst: a window moved into the past.** AC10
     reads by key, so a practice that v1 had with an Aug–Sep window and
     that v2 (from Jul 1) moves to Apr–May reads "Window ended May 31"
     alone on Jul 2, although on May 31 the plan said Aug–Sep. It is the
     same "reads as if the user missed it" case as 6a-5, from a window
     change rather than an addition. As specified; rare. Recorded in `QA
     S02-23 AC10: a key v1 had with another window (Aug–Sep) …`.
112. **S02-23 AC6, for the developer: the contrast guideline with Roboto.**
     As worked out above, `textContrastGuideline` misreads 12 sp text
     drawn in Roboto (anti-aliased edges taken as the text colour). The
     developer's split, contrast checks in files that don't load Roboto,
     is the right way to keep them; QA's two new Roboto files
     (`plan_fixes_qa_test.dart`, `added_after_window_qa_test.dart`) run no
     contrast check for that reason. Nothing to change in the app.
113. **S02-23 AC11, a wording note for the owner.** Apple's `keytool`
     stub says "Unable to locate a Java Runtime" when macOS finds no JDK
     installed where it looks (`/Library/Java/JavaVirtualMachines`, or
     `JAVA_HOME`); Android Studio's bundled one isn't there. The guide
     says "when no JDK is on the PATH", which is close enough: the
     remedy, the full path, is right either way. No change needed for
     v0.2.0.

## Sprint 2 status after round 5

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 9 PASS | none |
| S02-2 Ecoregions and their minimum acreage ranges | Done | 9 PASS | names to re-check now that TPWD answers (observation 34); build hardening (observation 33) |
| S02-3 Starter catalog check and reference links | In progress | not verified | TPWD answers again (observation 34) |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist |
| S02-5 Schema v2 | Done | 12 PASS | none |
| S02-6 County, district and ecoregion pickers | Done | 11 PASS, 1 Needs device (AC12) | AC12 on the owner's checklist |
| S02-7 Validation as you type | Done | 11 PASS | none; S02-19's "Advises" rows are checked with batch 2 (AC19) |
| S02-8 Wildlife acres and the minimum range note | Done | 8 PASS (AC1–AC4 in round 5, AC5–AC8 in round 4) | the edit wizard's property step with S02-13 |
| S02-9 "I prepared this plan myself" | Done | 6 PASS | the Plan screen and edit wizard parts with S02-12 and S02-13 |
| S02-10 Plan documents: more types, several files in one list | Done | 9 PASS, 1 Needs device (AC10) | AC10 on the owner's checklist |
| S02-11 Page photos in the same list | Done | 12 PASS, 1 Needs device (AC13) | AC13 on the owner's checklist |
| S02-19 Rules advise with a source, never block | In progress (batch 1 Done) | batch 1: 9 PASS (AC1–AC9) | batch 2 (AC10–AC12, AC17–AC20); AC7's Plan screen with S02-13; observations 40–43 |

No defect is open: D02-1 to D02-8 are closed, and round 5 found no new
defect. Observations 40 to 44 are for the developer, analyst and owner.

## Sprint 2 status after round 7

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 9 PASS | none |
| S02-2 Ecoregions and their minimum acreage ranges | Done | 9 PASS (round 6b re-check) | observation 60 (build script) |
| S02-3 Starter catalog check and reference links | Done | 11 PASS | D02-30 Fixed in round 7; observations 61–63 |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device | AC8 on the owner's checklist |
| S02-5 Schema v2 | Done | 12 PASS | AC6's last sentence is now S02-12 AC17; its changed tests pass |
| S02-6 County, district and ecoregion pickers | Done | 11 PASS, 1 Needs device (AC12) | AC12 on the owner's checklist |
| S02-7 Validation as you type | Done | 11 PASS | none |
| S02-8 Wildlife acres and the minimum range note | Done | 8 PASS | the edit wizard's property step with S02-13 |
| S02-9 "I prepared this plan myself" | Done | 6 PASS | the Plan screen and edit wizard parts with S02-13 |
| S02-10 Plan documents: more types, several files in one list | Done | 9 PASS, 1 Needs device (AC10) | AC10 on the owner's checklist |
| S02-11 Page photos in the same list | Done | 12 PASS, 1 Needs device (AC13) | AC13 on the owner's checklist |
| S02-12 Saving plan edits in place or as a new version | Done | 17 PASS | observation 64 |
| S02-13 Plan screen and editing a saved plan | Todo (being built) | not verified | — |
| S02-14 Edit and delete log entries | Todo | not verified | — |
| S02-15 Limit a practice to certain plan years | Todo | not verified | — |
| S02-16 Retired practices after a mid-year change | Todo | not verified | — |
| S02-17 Schedule rules (domain) | Done | 11 PASS | observation 6a-5 for S02-18 |
| S02-18 Agenda screen and Home's sections | Todo | not verified | — |
| S02-19 Rules advise with a source, never block | Done | 15 PASS, 1 Needs device (AC20) | AC20 on the owner's checklist; AC7's Plan screen with S02-13 |
| S02-20 Signed release APK for release tags | Done | 5 PASS (AC1, AC3, AC4, AC5, AC9's ids and labels); AC2 and AC6 Needs tag; AC7 and AC9's icons Needs device; AC8 for the main session | D02-40 (minor, open); round 7 checklist items 1–8; observations 66 and 67 |
| S02-21 Tests in Central time | Done | 4 PASS | none |
| S02-22 Data file format and revision; warm-season food plots | Done | 8 PASS | observation 65; `docs/requirements.md`'s calendar at the next re-export (Q34) |

Open defects: D02-40 (S02-20, minor, documentation, non-blocking).
D02-1 to D02-8 and D02-30 are closed.

## Sprint 2 status after round 10

All 23 stories are Done. Where a criterion needs a device or the v0.2.0
tag, it is on an owner's checklist in this report, with the reason.

| Story | Status | Criteria | Open items |
| --- | --- | --- | --- |
| S02-1 County directory | Done | 9 PASS | none |
| S02-2 Ecoregions and their minimum acreage ranges | Done | 9 PASS | observation 60 (build script; triage: later) |
| S02-3 Starter catalog check and reference links | Done | 11 PASS | D02-30 Fixed (round 7); observations 61–63 (triage: Q105, later, none) |
| S02-4 "Learn more" links | Done | 7 PASS, 1 Needs device (AC8) | AC8 on the owner's checklist |
| S02-5 Schema v2 | Done | 12 PASS | none |
| S02-6 County, district and ecoregion pickers | Done | 11 PASS, 1 Needs device (AC12) | AC12 on the owner's checklist |
| S02-7 Validation as you type | Done | 11 PASS | none |
| S02-8 Wildlife acres and the minimum range note | Done | 8 PASS | none |
| S02-9 "I prepared this plan myself" | Done | 6 PASS | none |
| S02-10 Plan documents: more types, several files in one list | Done | 9 PASS, 1 Needs device (AC10) | AC10 on the owner's checklist |
| S02-11 Page photos in the same list | Done | 12 PASS, 1 Needs device (AC13) | AC13 on the owner's checklist |
| S02-12 Saving plan edits in place or as a new version | Done | 17 PASS | observation 64 (triage: S03-21) |
| S02-13 Plan screen and editing a saved plan | Done | 14 PASS (AC4's last row in round 9) | D02-50 Fixed (round 10, S02-23); round 8a's optional device checklist |
| S02-14 Edit and delete log entries | Done | 13 PASS, 1 Needs device (AC14) | D02-60 Fixed (round 10, S02-23); AC14 on round 8b's checklist |
| S02-15 Limit a practice to certain plan years | Done | 7 PASS | none |
| S02-16 Retired practices after a mid-year change | Done | 8 PASS | observation 102 (triage: Q107) |
| S02-17 Schedule rules (domain) | Done | 11 PASS | none (6a-5 worded by S02-23) |
| S02-18 Agenda screen and Home's sections | Done | 13 PASS | round 8b's checklist |
| S02-19 Rules advise with a source, never block | Done | 15 PASS, 1 Needs device (AC20) | AC20 on the owner's checklist |
| S02-20 Signed release APK for release tags | Done | 5 PASS; AC2 and AC6 Needs tag; AC7 and AC9's icons Needs device; AC8 for the main session | D02-40 Fixed (round 8b); D02-90 Fixed, to re-check on the next tag; round 7 checklist items 1–8; observations 66 and 67 (triage: early Sprint 3, none) |
| S02-21 Tests in Central time | Done | 4 PASS | none |
| S02-22 Data file format and revision; warm-season food plots | Done | 8 PASS | observation 65; `docs/requirements.md`'s calendar at the next re-export (Q34) |
| S02-23 Fixes before v0.2.0 | Done | 12 PASS | observations 110–113 (for the analyst and owner; none blocks v0.2.0) |

**Open defects: none.** D02-1 to D02-8, D02-30, D02-40, D02-50 and D02-60
are all closed. Round 10 found no new defect.

**D02-90 (S02-20, found after round 10 by the owner's signing test tag;
main session, 2026-11-30).** The owner's test tag `v0.2.0-signing-test`
(CI run 46460360077) showed the secrets, the release build and the owner's
key all working, but the "Verify the APK's signature" step read no release
digest: its pattern only matched `Signer #1 certificate SHA-256 digest:`.
Nothing was published. Severity: major for releases (it blocked every tag);
no effect on the app. Fixed at `5b0fff3` and `a1a40e2`: the step matches any
`Signer…certificate SHA-256 digest:` line and prints the scheme and signer
lines. QA's `release_signing_qa_test.dart` passes. **To re-check:** the next
tag's run passes the step and prints a release digest that differs from the
debug key's. Details under S02-20 in the sprint file.

Test results at the end of round 10 (`d040398` with QA's tests):
`flutter analyze` no issues; `flutter test` 1847 passed and 2 skipped (S02-21's two) in UTC, and
1849 passed with `TZ=America/Chicago`.

## v0.2.0 release (main session, 2026-12-01)

The owner's Release button run, re-run by the main session with the owner's
authorization (run 46544253981 on `main` at `7179ff5`), published
https://github.com/zpanderson/wildlife-plan-tracker/releases/tag/v0.2.0 with
`wildlife-plan-tracker-v0.2.0.apk` (63.8 MB).

- **D02-90: verified fixed.** The "Verify the APK's signature" step read the
  release certificate's SHA-256 (`4d0fc4e3…6ca672`), which differs from the
  debug key's (`0197c59b…5e450e`), and the badging check passed.
- **S02-20 AC2 and AC6: PASS.** The tag job built and signed the release APK
  with the owner's key from the four secrets and published it with
  `docs/releases/v0.2.0.md`. The button moved the unreleased `v0.2.0` tag from
  `2aee019` to `7179ff5`, as asked.
- Two earlier attempts of the owner's run failed before signing, in the sqlite3
  package's download of its prebuilt library from GitHub ("618 jwt:expired").
  Both APK builds now retry once after 30 seconds (`7179ff5`).
- Still on the owner's device checklist: AC7 (uninstall v0.1.0, install
  v0.2.0, release-mode checks) and AC9's two icons on one phone.

