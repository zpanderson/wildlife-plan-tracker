# Sprint 8 QA report (v0.7.2, UX batch)

One lean round by QA on 2026-12-21, at commit 6012164 (`sprint-08`). It
covers S08-1 to S08-9 and S08-12. S08-10 and S08-11 are still being built.
Evidence: each finding in `docs/design/ux-review.md` against its widget test
and a fresh screenshot set (`UX_SHOTS_DIR` run of
`test/screenshots/screens_test.dart`, 96 shots, all passed), compared with
the designer's before set. Shots checked, light and dark: 01, 02, 03, 12,
13, 14, 15, 16, 19, 20, 22, 24, 25, 30, 35, 40, 41, 42, 55, 60, 70, 80.

## Verdicts

| Story | Findings | Evidence | Result |
| --- | --- | --- | --- |
| S08-1 Theme tokens | 3.1 to 3.3, H6 (chips), change 8, Q286, Q288 | `app_theme_test` (spacing, type at 14 sp or more, WCAG pairs above 4.5 to 1 and the outline above 3 to 1 in both themes, white outlined light cards); shots 01, 02, 60: Done is filled dark green with a check, In progress is outlined, advice is amber with a filled "i", no cyan | PASS, Done |
| S08-2 Shared components | 3.4, L1, Q289 | `shared_components_test` (bar, keyboard, snack bar, nav bar, 320 dp at 2x; fold closed by default and remembered); shots 12, 35, 42: full-width Save at the foot, none in the app bar | PASS, Done |
| S08-3 Tally | C1, C3, C4, Q287 | `tally_screen_test` S08-3 group; shot 25 light: the top line is white on black (was gray), labels 22 sp, "+ Species" and "Finish" in the bottom row, still dark | PASS, Done |
| S08-4 Log work form | L2, L4, L7, Q289 | `log_work_folds_test` (order, closed fold, remembered per phone, open when it holds a value or an error, labels float); shots 12, 13, 19 | PASS, Done |
| S08-5 Count form | C2, C5, C7 | `count_form_folds_test`; shots 14 to 16: route, "Start counting", then the rest; Weather and Counting rules folded; one "No visible acres yet. Add them" line | PASS, Done |
| S08-6 Short sources | H3, E2 (part), A2 (part), change 3 | `advice_view_test` S08-6, `advice_sources_test` H3, `report_screen_test` change 3; shots 01, 14, 22, 60 | PASS, Done (observation 2) |
| S08-7 Destructive | E3, I3 | `destructive_test`, `built_reports_test`, `backup_screen_test` S08-7; shots 24, 41, 70 | PASS, Done |
| S08-8 Plain words | L6, R4, A5, I1, P1, H7 | pinned texts in the tests named in the handoff, `report_advice_test` and `form_review_test` (A5); shots 01, 24, 30, 55, 80 | PASS, Done |
| S08-9 Count words | U1, L3, Q280, Q283 | `count_word_test`, `catalog_test` S08-9; shots 03, 19, 20, 30. U1, Q280, Q283 pass; L3 doesn't (D08-1) | FAIL, Failed QA (D08-1) |
| S08-12 Zoom buttons | Q285 | `zoom_buttons_test` (property map) and QA's new test (the "All properties" map); shot 40 | PASS, Done (observation 3) |

## Defects

**D08-1 (S08-9, minor): L3 is not fixed. The amount field is still
labeled "Amount".** Steps: open Log work for a practice whose unit is
`each` and has no catalog word (the demo's "Bluebird nest boxes", shot
`19-log-nest-boxes`). Expected (L3): the label says what is counted, from
the unit and practice ("Boxes checked", "Acres cleared"). Actual: the
label is "Amount" with "done" at the right, so the field reads
"Amount … done", which has the same shape as the "Amount … each" that L3
describes. For other units it reads "Amount … acres". The S08-4 handoff
leaves L3 to S08-9, and the S08-9 handoff covers only the suffix.

## Observations (user-visible)

1. **"done" for practices typed by hand (check 1).** The plan reads
   "12 done a year" for bluebird nest boxes and "4 done a year" for water
   troughs (shot 30). On Home and in the entries the text is "12 of 12 done"
   and "2 done". This is acceptable under O87, which says "a word per practice …
   else done". In progress lines the fallback reads well. In the plan's
   yearly target it reads oddly. Recommendation: in the plan's target line,
   drop the fallback ("12 a year") and keep "done" for progress. Later, as
   U1 suggests ("or typed in the plan"), let the plan editor take a count
   word for a hand-typed `each` practice. That needs a stored field, so it
   needs a decision from the architect or the owner. Not fixed.
2. **"Source" doesn't look like a link in advice.** On Home's top card
   "Source" is green. In advice lines and amber cards it is in the text
   color, near black (shots 22, 60), and it has no underline, so it can read
   as a plain word. Section 3.2 says links are green. Recommendation: use
   the primary color on plain lines. On amber, keep the contrast and add a
   "›".
3. **The map's title is cut.** The new "Map layers" button is a third app
   bar icon, so the property's name shows as "Cedar Hollow Ra…" (shot 40,
   both themes). Batch 3's M4 (one "Layers" button) would fix it.
4. **The count form's labels are still mixed.** L4 is fixed on the plain
   form only. On the count form, Date, Route, Observers and Notes float,
   while the labels of Start time and End time sit inside their boxes
   (shots 14, 15).

## The four checks

- **Real defaults behind the test settings.** For the zoom buttons,
  `TestApp`'s `mapZoomButtons` defaults to false. `zoom_buttons_test` pins
  the property map with the switch off on a fresh install and stores only
  "true" as on. QA added "QA S08-12 Q285" to that file for the "All
  properties" map: no "+" or "−" on a fresh install, and the overview's
  sheet has both switches and turns them on for both maps. For "More
  details", `log_work_folds_test` and `count_form_folds_test` run with
  `moreDetailsOpen: false`, the real store. They pin the fold closed by
  default and remembered per form on the phone (`moreDetails.logWork`,
  `countWeather`, `countRules`). O44 still holds: `county_lines_test` AC1
  checks that the property map's sheet has no county lines switch, and
  AC11 checks that no lines or names are drawn there even with
  `map.countyLines` stored "true".
- **Contrast and red.** The pins are WCAG floors (above 4.5 to 1, and above
  3 to 1 for the outline) in both themes. The handoff's exact ratios are
  not pinned. Advice never uses the error tone: `adviceTone` maps error
  advice to amber. In `lib/`, `colorScheme.error` appears only in field
  validation (weekdays, plan years, an over-length counter, a drawing
  error) and on destructive verbs. Review 3.3 and E3 assign red to both.
- **D6.** `practices.json` v6 differs from v5 only by `version`,
  `updated` and 21 added `countWord` lines. `fixtures/practices_v5.json`
  is byte for byte the v0.7.1 file (`cmp`). `map.zoomButtons` and
  `moreDetails.<form>` are new `local_settings` rows. Nothing in the
  tables, `database.g.dart` or the migration steps changed. Labels changed,
  and no stored word did.
- **Diff.** No secrets or addresses were added, and nothing new needs the
  network.

## Runs

- `flutter analyze`: no issues.
- Focused, UTC: 602 passed, 0 failed. The files run were
  `log_work_folds`, `count_form_folds`, `shared_components`, `app_theme`,
  `tally_screen`, `zoom_buttons`, `county_lines`, `count_word`, `catalog`,
  `catalog_v5`, `advice_view`, `advice_sources`, `destructive`,
  `built_reports`, `backup_screen`, `report_screen`, `map_buttons`,
  `layers`, `system_bar_guard` and `core/system_bar_scan`.
- America/Chicago and Australia/Sydney: 69 passed each, across
  `log_work_folds`, `count_form_folds`, `tally_screen`, `count_word` and
  `zoom_buttons`.
- Screenshots: 3 passed, and 96 shots were written to the scratchpad's
  `ux-qa/`. There were no shard runs.

QA's change: one test in `test/features/map/zoom_buttons_test.dart`,
group "QA S08-12 (2026-12-21)" (T1). It adds no test file import (T2).

## "(as built)" tests that remain (T3)

There are seven, all from Sprint 7. Sprint 8 added none and removed none:
`route_rules_qa_test` (observation 2), `entry_form_screen_qa_test`
(observation 24), `census_section_qa_test` (26), `herd_texts_qa_test` (27)
and `tally_screen_qa_test` (28, and two for 29). Each waits on the decision
or story that Sprint 7's report names for it.

## Round 2: S08-10 and S08-11 (2026-12-21, commit cffbd48)

This round checks each finding against its tests and a fresh screenshot
set (96 shots; checked 01 to 05 and 60 to 63, light and dark).

| Story | Findings | Evidence | Result |
| --- | --- | --- | --- |
| S08-10 Home | H1, H2, H4, H5, H6, H8, Q284 | `home_practices_test`; `schedule_sections_test` S08-10 ("Due now" and "Overdue" flags first in their group, groups with flags first, a chevron on every row, every row opens Log work, no flags in a past year); `dashboard_test` S08-10 (H4 met first and bold, the H5 report row, H6 the last row clears Log work by 16 dp, H8 plain year); shots 01 to 04: one list, met first, "Started", "2026 annual report ›", plain "2026" | PASS, Done |
| S08-11 Report | A1 to A4 | `report_screen_test` S08-11 (A1 bar, A2 one card), `form_review_test` S08-11 (A3 one "Edit in Property details", "Missing" in the advice color; A4 closed rows with status), `report_review_test`; shots 60 to 63 | PASS, Done |

The demo's practices are all year-round, so no shot shows a "Due now"
chip. The tests pin it.

**Check 1: the rewritten tests keep their meaning.** In
`schedule_sections_test`, `agenda_qa_test`, `added_after_window_test` and
`added_after_window_qa_test`, every row S02-18 and S02-23 listed is found
on the list by key with the same flag and text ("Window ended …", "…
before it was added to your plan"). Tapping a row still opens Log work
with today's date, and a past year still shows no flags. The census and
log path tests tap the same practice on the new row. The assertions that
were dropped belong to the removed sections and nothing else: the cap of 5
rows, "Nothing left to do this month.", "Opens this month" and "Closes
this month" (the Agenda keeps these), and the oldest-first order across
activities (decision 4). In `dashboard_qa_test` the year-switch test now
returns to A's 2024, because B, with one year, chooses nothing (H8). That
matches what the app does.

**Check 2: the Sydney failures were test clocks.** In Sydney, five tests
failed, and the same tests fail at 4692a30, before S08-10. They were
`added_after_window_test` (2), `end_to_end_qa_test` (1) and
`agenda_screen_test` (2). Each expected the clock's UTC date in the Log
work form ("Jul 2", "Nov 28", "Dec 10"), but at 3 PM UTC it is already
the next day in Sydney. `home_practices.dart` is pure and gets today from
`todayProvider`, the local calendar date, so it has no local-date bug.
Fixed in the tests, each with a dated comment:
- `localMoment` clocks in `added_after_window_test` and
  `end_to_end_qa_test`;
- `localDateText(dec10)` in `agenda_screen_test`, as
  `schedule_sections_test` already does.

**Check 3: the developer's four decisions.**
1. *Year-round practices are never "Due now"*: agree, keep. Every month
   is their month, so the chip would sit on every row all year, which is
   the noise H7 removed. A year-round practice that is behind late in
   the year gets no nudge. If that is wanted, a later "Behind" flag would
   be the place for it, not "Due now".
2. *"Built reports" always comes first*: change it. A1 says it moves to
   the top "once one exists". Today a first-time user sees "No PDF built
   for 2026 yet." above the advice (60). Recommendation: show the section
   only once a PDF exists. The one jump happens after the first build,
   which is when the user wants to see it.
3. *Export CSV is a text button beside Build PDF*: agree, keep. Review
   3.4's action bar allows "an optional text button to its left". It is
   one tap instead of two, and Build PDF stays the filled main action.
4. *Overdue is not ordered oldest-first across activities*: agree, keep.
   Q284's grouping by activity rules out an order across groups. Groups
   with flags come first, and within each group overdue rows come first,
   oldest window first. The Agenda keeps the order across activities.

**Observations (round 2).**
5. Two words for one state. The 3-of-7 card says "Started", but the
   practice chips under it still say "In progress" (01, 02).
   Recommendation: use "Started" on the chips as well, or say why they
   differ.
6. Part IV has no row of its own. Its seven activities are seven closed
   rows (61, 62), so the review is eleven rows long, not five.
   Recommendation: one "Part IV · N activities with work" row that opens
   to the seven.

**QA's test changes (round 2).** The three test clock fixes above. No new
tests (0 of 3 probes).

**Runs (round 2).**
- `flutter analyze`: no issues.
- Home, schedule and the rewritten path tests: 262 passed in each of UTC,
  America/Chicago and Australia/Sydney. The files run were
  `test/features/home`, `test/features/schedule`, `home_practices`,
  `end_to_end_qa`, `census_paths`, `harvest_part`, `observation_part`,
  `entry_form_busy_reminder`, `entry_form_save_waits` and its round 22
  QA test.
- Report, dashboard and system bar tests, UTC: 498 passed. The files run
  were `report_screen`, `form_review`, `report_review`, `report_advice`,
  `built_reports`, `dashboard`, `system_bar_guard`,
  `core/system_bar_scan` and `layers`.
- The report screen tests in America/Chicago and Australia/Sydney: 79
  passed each.
- Screenshots: 3 passed.

**T3 (round 2).** No "(as built)" test was added or removed. The seven
from Sprint 7 remain.

## Round 3: D08-1 and the follow-ups (2026-12-21, commit 6c8dac1)

This round used a fresh set of 96 screenshots, all of which rendered. The
light shots checked were 01, 02, 12, 14, 15, 19, 22, 30, 33, 40, 60 and 61.

| Item | Evidence | Result |
| --- | --- | --- |
| D08-1 / S08-9 (L3): the amount is labeled with what is counted | `count_word_test` D08-1: "Acres", "Miles", "Gallons", "Hours", "Head", the count word "Boxes" for `each` practices, else "How many times"; `log_work_folds_test` D08-1: no "Amount", no unit at the end of the field. Shots 12 ("Acres") and 19 ("How many times") | PASS, fixed |
| Observation 1: plan target | `count_word_test`; shot 30 shows "4 a year" and "3 a year", and progress lines keep "done" | PASS |
| Observation 2: `SourceLink` green | `app_theme_test` pins the primary color above 4.5 to 1 on the amber and info backgrounds; `advice_view_test`. Shots 14, 22, 60: "Source" is green on every background | PASS |
| Observation 3: whole map title | `zoom_buttons_test` ("QA Sprint 8 observation 3": Roboto at 393 dp, the name not cut, "Map layers" in the filter sheet); shot 40 shows "Cedar Hollow Ranch" whole | PASS (judged below) |
| Observation 4: count times float | `count_form_folds_test`; shots 14 and 15 | PASS |
| Round 2: "Built reports" only once a PDF exists | `built_reports_test` S08-11 A1 and S06-22 AC4; shot 60 opens with "Before you build" | PASS |
| Round 2: Home says "Started" | `dashboard_test` and the Home pins; shots 01 and 02 | PASS (judged below) |
| Round 2: Part IV is one row | `form_review_test` and `report_review_test` (round 2); shot 61 shows "Part IV … 6 activities with work", five rows in all | PASS |

**Judgments.**
- *"Map layers" in the filter sheet*: acceptable for v0.7.2. It is a
  setting used once, for gloves, and the cut name was seen on every
  visit. However, "Filter" is not where a user looks for layers, and the
  "All properties" map keeps its own layers button, so the two maps now
  differ. Recommendation: batch 3's M4, one "Layers" button for filter,
  legend and layers on both maps.
- *"Started" on Home and "In progress" in the agenda*: not consistent
  enough. "See all in agenda" goes from Home's "Started" chips to the
  same practices, in the same rows, marked "In progress" (shot 33). The
  entries list shows no status chip, so it is not affected.
  Recommendation: use `homeStatusWord` in the agenda too. This is one
  line, either before v0.7.2 or as the first item of the next pass. It
  is not a defect: no finding asked for it.

**QA's change (round 3).** `today_qa_test` "QA S03-24 AC4: B's form with
date=today …" failed in Sydney only, as it already did before this sprint.
The cause is the same test clock as in round 2: `dec10` at 3 PM UTC is
Dec 11 in Sydney. It now expects `localDateText(dec10)`, with a dated
comment. QA added no new tests (0 of 2 probes).

**Runs (round 3).**
- `flutter analyze`: no issues.
- Focused, UTC: 1126 passed, 3 skipped (the Central-time-only tests), 0
  failed. The files run were `log_work_folds`, `count_word`, `app_theme`,
  `advice_view`, `advice_contrast_qa`, `advice_sources_qa`,
  `zoom_buttons`, `county_lines`, `map_buttons`, `count_form_folds`,
  `test/features/reports`, `report_review`, `test/features/home`,
  `test/features/schedule`, `log_work`, `log_work_qa`, `entry_screen`,
  `log_form_today` and its QA test, `test/features/forms`, `end_to_end_qa`,
  `today_qa`, `test/features/plan`, `system_bar_guard`,
  `core/system_bar_scan` and `layers`.
- The date-related set (Log work folds and today, the count form, Home,
  schedule, end-to-end, `today_qa`, built reports, form review):
  America/Chicago 266 passed; Australia/Sydney 263 passed and 3 skipped,
  after the fix.
- Screenshots: 3 passed.

**Verdict.** S08-9 is Done. Every Sprint 8 story in this report is Done.
S08-10 and S08-11 stay Done after their follow-ups.

**Shots for the owner (light).** The four that best show v0.7.2:
- `01-home-light.png`: one practice list, met activities first,
  "Started", and the report row.
- `12-log-form-light.png`: the short Log work form, "Acres", and Save
  under the thumb.
- `25-tally-light.png`: the tally readable with the phone in light mode,
  with Finish and Species in the bottom row.
- `60-report-light.png`: one recommendation card, green "Source" links,
  and Build PDF pinned.

**T3 (round 3).** No "(as built)" test was added or removed. The seven
from Sprint 7 remain.
