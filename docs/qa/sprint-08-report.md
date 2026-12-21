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
