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
| S09-1 Map: one "Layers" button on the map holds the filter, the legend, county lines, zoom buttons and saved imagery; locate and "Whole property" match; a one-line attribution | M | M1, M4, M5, R2 | Dev 1 | Ready for QA |
| S09-2 Map feature sheet: "Log work here" full width, then Edit, Move and History; Remove inside Edit; no "No practice"; coordinates small at the foot with a copy button | M | M2, M3 | Dev 1 | Ready for QA |
| S09-3 Property details in cards (Land, Appraisal district, Owners, Report, Documents, Map), unset rows hidden behind one "Add …" link per card | M | R1 | Dev 1 | Ready for QA |
| S09-4 Property form in the same cards, as collapsible sections, explanations shortened | M | R3 | Dev 1, after S09-3 | Ready for QA |
| S09-5 Entries list: month headers, the practice as the title, one gray line for date and activity, a photo or receipt mark with its count | M | E1 | Dev 2 | Todo |
| S09-6 Entry screen: "No visible acres" once at the top with its link; herd figures as a small table; sources as links; the record details in one gray block at the foot | M | E2, E4 | Dev 2 | Todo |
| S09-7 Plan: the top card hides unset rows behind one "Add plan details" link | S | P2 | Dev 2 | Todo |
| S09-8 Pick a practice shows each row's progress; "Recent" holds three | S | L5 | Dev 2 | Todo |
| S09-9 Reminders: one choice of three ("All reminders", "Monthly summary only", "None"); time rows show they can be tapped | S | P4, P5 | Dev 2 | Todo |
| S09-10 First run: Home names the app, says what it does in one sentence, and lists three steps (add your property, enter your plan, log work) | S | I2 | Dev 2 | Todo |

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

- **S09-1 (Dev 1, Ready for QA).** One "Layers" button (icon and word, key `map-layers`) replaces the filter and legend icons on both maps; its sheet holds the filter, "On the map" (Legend row, county lines on the overview, zoom buttons) and "Saved imagery" (moved from Property details, R2; covers every property). It sits in the app bar, not the map's button stack: in the stack D47 pushed the last button off short maps for zoom-button users (16 layout tests). Locate and "Whole property" are the same size and style; the credit is one line with an "i" that shows the whole text (M5). Files: `features/map/{map_screen,filters_sheet,map_layers_sheet}.dart`, `core/map/map_credit.dart`; tests `map_layers_button_test.dart`, `core/map/map_credit_test.dart`.
- **S09-2 (Dev 1, Ready for QA).** Feature sheet: "Log work here" full width, then Edit, Move (or Edit shape), History (and Visible acres for census points); "Remove" is at the foot of Edit (returns `FeatureFormRemove`, the sheet asks as before); no "No practice" line; coordinates small at the foot with a copy button ("Coordinates copied"). Files: `features/map/{feature_sheet,feature_form_screen}.dart`; test `feature_sheet_actions_test.dart`; helper `removeFromSheet` in `test/support/feature_helpers.dart`.
- **S09-3 (Dev 1, Ready for QA).** Property details in `SectionCard`s: Land, Appraisal district (with accounts), Owners, Annual report, Documents (photos then documents), Map (map point, map icons, species moved here after "Map icons" per S07-5 AC1). Unset rows are hidden behind one "Add …" link per card that opens Edit (`addMissingLabel`: "Add x", "Add x and y", "Add N more details"). `SectionCard` gains `padding` and `semanticContainer: false`. Test `property_cards_test.dart`; helper `hideButtonsCutAtTop` in `test/support/property_helpers.dart`.
- **S09-4 (Dev 1, Ready for QA).** Property form in the same cards: Land (with the name) always open; Appraisal district, Owners and Annual report fold, open when they hold data, remembered per phone (`moreDetails.property*`); Save with an error opens every fold, then shows the first error. Inner headings are hidden inside folds (`showHeading`). Helpers shortened (county, additional counties, location, legal description). Assumption: the form's cards use 8 dp inner padding so fields keep their width. Tests in `property_cards_test.dart`. After screenshots: `scratchpad/ux-after-1/` (40, 41, 51 to 54).

## Open questions
