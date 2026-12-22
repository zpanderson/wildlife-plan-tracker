# Sprint 9: usability and looks, the rest (v0.7.3)

Source: `docs/design/ux-review.md`, section 4, batch 3, and O88 in
`docs/design/decisions.md`. New features stay paused (O86). Nothing stored
changes: no schema change and no stored word changes (D6). Where a stored
setting gets a new control, the control maps onto the values stored today.

**How a story is done.** The same lean rule as Sprint 8. Each story lists the
review's finding ids. A story is done when:
- each finding is fixed as the review describes it;
- a widget test pins the behavior wherever it can be pinned;
- the handoff, at most 8 lines, names the before and after screenshots from
  `app/test/screenshots/screens_test.dart`, run with `UX_SHOTS_DIR`.

QA does one lean round. The Sprint 8 components are used, not reinvented:
- in `core/app/app_theme.dart`: `AppSpace`, the type roles and `AppStatusColors`;
- in `core/widgets/`: `SectionCard`, `ListRow`, `BottomActionBar`,
  `AdviceBanner`, `MoreDetails`, `SourceLink` and `destructive.dart`.

## Stories

Developer 1 takes the map and the property; Developer 2 takes everything
else. The two sets share no screen.

| Story | Size | Covers (ux-review.md) | Who | Status |
| --- | --- | --- | --- | --- |
| S09-1 Map: one "Layers" button on the map holds the filter, the legend, county lines, zoom buttons and saved imagery; locate and "Whole property" match; a one-line attribution | M | M1, M4, M5, R2 | Dev 1 | Done |
| S09-2 Map feature sheet: "Log work here" full width, then Edit, Move and History; Remove inside Edit; no "No practice"; coordinates small at the foot with a copy button | M | M2, M3 | Dev 1 | Done |
| S09-3 Property details in cards (Land, Appraisal district, Owners, Report, Documents, Map), unset rows hidden behind one "Add …" link per card | M | R1 | Dev 1 | Failed QA (D09-1) |
| S09-4 Property form in the same cards, as collapsible sections, explanations shortened | M | R3 | Dev 1, after S09-3 | Failed QA (D09-2) |
| S09-5 Entries list: month headers, the practice as the title, one gray line for date and activity, a photo or receipt mark with its count | M | E1 | Dev 2 | Done |
| S09-6 Entry screen: "No visible acres" once at the top with its link; herd figures as a small table; sources as links; the record details in one gray block at the foot | M | E2, E4 | Dev 2 | Done |
| S09-7 Plan: the top card hides unset rows behind one "Add plan details" link | S | P2 | Dev 2 | Done |
| S09-8 Pick a practice shows each row's progress; "Recent" holds three | S | L5 | Dev 2 | Done |
| S09-9 Reminders: one choice of three ("All reminders", "Monthly summary only", "None"); time rows show they can be tapped | S | P4, P5 | Dev 2 | Done |
| S09-10 First run: Home names the app, says what it does in one sentence, and lists three steps (add your property, enter your plan, log work) | S | I2 | Dev 2 | Done |

Notes:
- **S09-1.** The single "Layers" button replaces the app bar's filter and
  legend icons on both maps (M4). The "Map layers" sheet from v0.7.2 now
  sits inside it, so the property name keeps its room. Saving and clearing
  offline imagery moves there from Property details (R2). It covers every
  property, as it does today.
- **S09-9.** The three choices map onto the reminder settings stored today.
  If one of the three can't be stored without a new value, stop and say so
  in the handoff.
- **S09-10.** This is Home's empty state only. The other tabs keep their
  short "Add a property" message.

## Out of scope

- A count word typed in for practices entered by hand (U1's "typed in the
  plan"). It needs a stored field, so it waits for the architect and the
  owner, together with schema v8 (sync.md, nest-boxes.md).
- Nest box checks (Q275 to Q281) and sync (Q265 to Q273), which wait for the
  owner's answers.
- The Sprint 7 leftovers S07-16, S07-22 and S07-27.

## Handoffs

Developer 2, 2026-12-22. Before shots: scratchpad `ux-before-s9`; after: `ux-after-2`.

- **S09-5:** Entries are grouped under month headers ("August 2026", from the date-only start, the same in every zone). Each row shows the practice, then one gray line "Aug 12 · Census counts", then the census line, plus a camera and/or paperclip mark with its count. The counts come from two grouped queries (`watchCountsByEntry` on photos and documents) through `entryPhotoCountsProvider` and `entryDocumentCountsProvider`; Home's "Recent entries" shows the same marks. Tests: `entries_screen_test`, `entry_list_test` S09-5, the repository tests; the old row pins were updated with dated comments. Shots: `20-entries`.
- **S09-6:** The count's "Acres per deer needs the route's visible acres." and "Add visible acres" now sit once at the top of its part; the herd route line drops "· No visible acres". The figures are one small table per species ("This count" and "2026 season"; no visible acres is "—"), with TPWD's note once. The season block keeps its heading, daylight and last-year lines and advice. Sources were already short links (S08-6). The plan version, who logged it and where are in one gray "Record details" block at the foot (E4). Tests: `herd_figures_view_test` S09-6, `entry_screen_test` S09-6; herd and season pins updated. Shots: `21-entry-count`, `22-entry-count-scrolled`, `23-entry-harvest`.
- **S09-7:** The plan's details card shows only the details that are set, plus one "Add plan details" link (it opens Edit plan) while any is unset. Tests: `plan_screen_test` S09-7. Shots: `30-plan`.
- **S09-8:** Each row on "Pick a practice" now shows its progress in the shown year ("30 of 60 acres", "Done", "No entries"), then its location. "Recent" holds three (`maxRecentPractices`). Tests: `log_work_test` S09-8, Recent pins updated. Shots: `10-log-pick-practice`.
- **S09-9:** "All reminders", "Monthly summary only" and "None" (`ReminderChoice`) map onto the keys stored today, with no new stored value. Monthly only means `onlyMonthly` is on. None means every kind is off. All means `onlyMonthly` is off and the kinds keep their stored values (or all are switched on when coming from None). The kinds show only under "All reminders", and the day and time show while the monthly one is on. Time rows show a clock icon (`TimeOfDayTile`, which the chore editor also uses). Tests: `reminder_settings_test` and `reminders_screen_test` S09-9; the AC2 tests were rewritten for the choice. Shots: `71-reminders`, `35-chore-new`.
- **S09-10:** Home with no property shows a welcome (`features/home/welcome.dart`): the app's name, "Track your wildlife plan and build the yearly report.", the three steps and "Add property". The other tabs keep "Add a property to get started". Tests: `dashboard_test` S09-10; first-run pins updated. Shots: `90-empty-home`.
- **S09-9 and S09-6, QA round 1 follow-ups (Developer 2, 2026-12-22):** "All reminders" now turns every kind on whenever no kind besides the monthly summary is on, so "None", then "Monthly summary only", then "All reminders" ends with all on (observation 1; still no new stored value). In the herd table each ratio cell holds the ratio alone ("1 : 2.75") with "4 bucks, 11 does" on a smaller line under it. "2026 season · 2 counts · 3.69 miles" now sits above the table, and the block below it is "Season notes" (observation 3). Tests: `reminder_settings_test` and `herd_figures_view_test` (QA round 1); ratio pins updated; QA's 320 dp test passes. Shots: `21-entry-count`, `22-entry-count-scrolled`.
- **S09-1 (Dev 1, Ready for QA).** One "Layers" button (icon and word, key `map-layers`) replaces the filter and legend icons on both maps; its sheet holds the filter, "On the map" (Legend row, county lines on the overview, zoom buttons) and "Saved imagery" (moved from Property details, R2; covers every property). It sits in the app bar, not the map's button stack: in the stack D47 pushed the last button off short maps for zoom-button users (16 layout tests). Locate and "Whole property" are the same size and style; the credit is one line with an "i" that shows the whole text (M5). Files: `features/map/{map_screen,filters_sheet,map_layers_sheet}.dart`, `core/map/map_credit.dart`; tests `map_layers_button_test.dart`, `core/map/map_credit_test.dart`.
- **S09-2 (Dev 1, Ready for QA).** Feature sheet: "Log work here" full width, then Edit, Move (or Edit shape), History (and Visible acres for census points); "Remove" is at the foot of Edit (returns `FeatureFormRemove`, the sheet asks as before); no "No practice" line; coordinates small at the foot with a copy button ("Coordinates copied"). Files: `features/map/{feature_sheet,feature_form_screen}.dart`; test `feature_sheet_actions_test.dart`; helper `removeFromSheet` in `test/support/feature_helpers.dart`.
- **S09-3 (Dev 1, Ready for QA).** Property details in `SectionCard`s: Land, Appraisal district (with accounts), Owners, Annual report, Documents (photos then documents), Map (map point, map icons, species moved here after "Map icons" per S07-5 AC1). Unset rows are hidden behind one "Add …" link per card that opens Edit (`addMissingLabel`: "Add x", "Add x and y", "Add N more details"). `SectionCard` gains `padding` and `semanticContainer: false`. Test `property_cards_test.dart`; helper `hideButtonsCutAtTop` in `test/support/property_helpers.dart`.
- **S09-4 (Dev 1, Ready for QA).** Property form in the same cards: Land (with the name) always open; Appraisal district, Owners and Annual report fold, open when they hold data, remembered per phone (`moreDetails.property*`); Save with an error opens every fold, then shows the first error. Inner headings are hidden inside folds (`showHeading`). Helpers shortened (county, additional counties, location, legal description). Assumption: the form's cards use 8 dp inner padding so fields keep their width. Tests in `property_cards_test.dart`. After screenshots: `scratchpad/ux-after-1/` (40, 41, 51 to 54).
- **S09-4 CI fix (Dev 1, 2026-12-22, D09-2).** Save on the property form now stays busy ("Saving…", S04-34 AC10) while it opens the folds and scrolls to the first error: `_check` waits for the next frame and the scroll (`property_form_screen.dart`). `test/system_bar_shell_keyboard_test.dart` now expects Add property's padding of (8, 16, 8, 16) (the cards add 8 dp at the sides).
- **D09-1 and QA round 1 part B notes (Dev 1, 2026-12-22).** D09-1: on Property details, an owner's unset mailing address and phone are hidden. The Owners card's "Add …" link names them, for example "Add mailing address and phone" (`property_details_screen.dart`; new test in `property_cards_test.dart`; S03-29 AC13's tests updated with dated comments). Documents card: "Photos on this phone" and "Documents" have no top padding of their own, so the heading sits where the other cards' headings do. Form outlines: the form's sections no longer draw a card (`SectionCard(outlined: false)`), keeping their headings and the 8 dp sides, so the outlines are no longer doubled. Edwards Plateau explanation: not shortened. The S02-8 acceptance criteria quote that range sentence word for word (Q79, Q82), so shortening it changes an acceptance criterion. Left for the analyst and the owner.

## Open questions
