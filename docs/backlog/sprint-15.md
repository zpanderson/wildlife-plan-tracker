# Sprint 15: choose and draw places during plan setup (v0.12.0)

Source: O99, O101; the design is `docs/design/plan-places.md` ("§" is its
section; D102 to D107). One schema change, v9: `feature_practices`. No new
package.

**How a story is done.** Its acceptance is its row in the design's section 6
(S15-1 is P1, and so on), each with a passing test named after the story here
(T1). Read only the sections cited. Focused tests only: CI runs the full suite.
The handoff is at most 8 lines. Every new dialog, sheet and route goes in
`test/support/system_bar_surfaces.dart`.

| Story | Size | Reads | Who | After | Status |
| --- | --- | --- | --- | --- | --- |
| S15-1 Draw outside the Map tab | L | §2 "Drawing", 4.4, F3 | Dev 9 | none | Done |
| S15-2 Log work draws an area or a line | S | §4.5 | Dev 9 | S15-1 | Done |
| S15-3 The boundary in the Property step | M | §2, 4.2, F6 | Dev 9 | S15-1 | Done |
| S15-4 `feature_practices` (schema v9) | L | §4.1, F1, F2 | Dev 10 | none | Done |
| S15-5 "Used for" on the Map tab | M | §2, 4.5 | Dev 10 | S15-4 | Done |
| S15-6 Choose places | M | §2, 4.2 | Dev 9 | S15-1, S15-4 | Done |
| S15-7 Places in the wizard | L | §2, 4.1 to 4.3 | Dev 9 | S15-6, S15-8 | Done |
| S15-8 The map suggests the target | M | §2, D105 | Dev 10 | S15-4 | Done |
| S15-9 Places from the Plan screen | S | §2 | Dev 9 | S15-6 | Done |
| S15-10 Log work offers the practice's places first | M | §2, 4.5 | Dev 10 | S15-2, S15-4 | Done |
| S15-11 The line under a practice, and the report's key | S | §4.3, 4.5 | Dev 10 | S15-4 | Done |

S15-1 is the riskiest part and is reviewed on its own before S15-3 builds on it.
If it can't be made to work, the other stories still ship: places already drawn
on the Map tab can be chosen.

**Whose files.** Dev 9: `features/import/`, the new screens in `features/map/`,
the Plan screen. Dev 10: `core/data/`, the Map tab's form and sheet, Home, the
report. `features/log/`'s place files are Dev 9's until S15-2 is merged, then
Dev 10's.

## Texts

The mock-ups in §2 are the texts. Where one doesn't say:

- With no signal and no saved imagery, the drawing screen still draws, with
  nothing waiting for the map. The line in §2 shows until the first point.
- "Places" is the word on every screen; "features" and "links" on none.
- A place chosen for a practice and then deleted on the Map tab is simply gone
  from the list; nothing asks about it.

## Open questions

**Q311 (owner, later; doesn't block v0.12.0).** A plot that reads "2.0 acres" can be 1.99, so a plan for 2 acres
stays at "1.99 of 2 acres" and isn't done, as it has since v0.8.2. Should a practice count as done when its total
matches the target to a tenth of an acre? It changes when a practice counts, so it is the owner's call.
**Answered (O103):** the plan's amount counts when the map is within 10% of it: S16-1, v0.12.1.

## Handoffs

**S15-1 (Dev 9).** `AppRoutes.drawOnMap(propertyId, target, type:, name:)` opens
`features/map/draw_screen.dart`; its state is `drawing/drawing_controller.dart`. An
area or a line gives back `NewFeatureSaved`, the boundary `BoundarySaved(acres)`.
Shared files touched: `DrawingBar` takes a `note`; `property_crosshair.dart` shares its
start and zoom buttons. `map_screen.dart`, `core/data/` and the form are unchanged.
Verify: `draw_screen_test.dart`, `drawing_controller_test.dart`. Assumed: a property that
has a boundary is sent to the Map tab. A name without a type isn't filled in (the form's
own rule). Not done: P1's check on the owner's phone, with airplane mode on.

**S15-2 (Dev 9).** `AddPlaceButton` draws where the practice picks areas or lines
(`PlaceWords.drawn`, `addLabel`), on the form with none on the map and at the end of the
list; it asks for no position. It replaces "Draw it on the Map tab, or type the acres
now" (`drawIt` is gone), so two tests of that text now expect the button. The list's
order and groups are as they were. Verify: the "S15-2" tests in
`add_place_button_test.dart` and `picked_places_test.dart`.

**S15-3 (Dev 9).** `features/import/boundary_section.dart`, the last row of the Property
step's property part. It reads the stored property, so it is right after "Use these" and
after a restart. "Use" fills the step's field; Next saves it. Texts of mine: "Not drawn
yet. The map opens where you marked it." once it is marked; "Total acres is empty."; and
no "Use" while Wildlife acres is over the boundary (S03-12 AC4's rule), with why.
Verify: `boundary_section_test.dart`. Not done: a check on a phone. The discard dialogs'
new words are S15-7's.

**S15-6 (Dev 9).** `AppRoutes.choosePlaces(...)` opens `features/map/choose_places_screen.dart`;
"Done" gives back a `Set<String>`, leaving gives null. Its rules are `core/domain/map/places_offer.dart`.
Moved from `features/log/` to `core/map/`: `AddPlaceButton`, `PickerTile` and `propertyMapFeaturesProvider`
(Log work is unchanged). Texts of mine: "Other places · 2 chosen", "6.5 acres chosen, and 1 other place.",
"Not there today", and the discard question once a place was added. "All" and "None" sit under the title,
as in Log work's list. Not done: the app reopens at Home after Android closes it, so the route's ticks are
only used if the caller opens it again. `target` is carried and not shown until S15-7.
Verify: `choose_places_screen_test.dart`, `places_offer_test.dart`.

**S15-4** (Dev 10, 2026-12-25). Schema v9: `feature_practices`, one row per place and practice, copied from every feature, deleted ones too.
Also in v9: `map_features` is rebuilt without its CHECK "a practice needs an activity"; the retired column keeps its value, so "No activity" would have failed on an upgraded place.
To call: `FeaturePracticeRepository` `watchForProperty`, `getForProperty` (`PlaceUses.placesOf`, `practicesOf`), `setPlaces`, `setPractices`; `PlanRepository.addPractice` and `updatePractice` take `placeIds`; providers `placeUsesProvider`, `livePlacesProvider`.
Clean-up (D103) runs where §4.1 says and in `deletePracticesUnder` (an activity unticked in the wizard), which §4.1 doesn't name. A deleted place's links stay live, so a restored place has them.
Forced changes in `features/log/`: `place_picker.dart` and `entry_form_screen.dart` give `placeGroups` the places used, not a key.
Verify: `migration_v8_to_v9_test`, `feature_practice_repository_test` (with the scan), `place_uses_test`. Older tests that pinned version 8, the CHECK or the column are changed with a dated note.

**S15-5** (Dev 10, 2026-12-25). The form's "Practice" list is now "Used for": a row that opens `UsedForScreen` (checkboxes; the type's practices, "Other practices", "Not in this year's plan"). Written on Save with the place, in one transaction (`FeatureService`).
The sheet reads "Used for A, B". "Log work here" opens the form for exactly one practice in this year's plan, else "Pick a practice".
Changing the activity no longer clears the practices. A practice in the plan's own words counted in acres or miles is listed among the type's own, as on Log work.
Verify: `used_for_screen_test`, `feature_sheet_test`, `feature_form_discard_test`. Not tested on a phone. "Edit feature" and other old "feature" wording on this form is unchanged.

**S15-8** (Dev 10, 2026-12-25). `suggestTarget` in `core/domain/map/target_suggestion.dart`, shown by `TargetFromPlaces` under the editor's target. S15-7 passes it the ticked `placeIds`; today it reads the saved ones, so a new practice shows nothing yet.
Sizes are rounded as each place shows them, then added (`planPlacesAmount`): 2.0 and 4.5 are 6.5. Equal once rounded is no difference. Log work's amounts are unchanged.
A place that can't be measured gives no number and is named. Places of other types, or not on the map today, aren't counted.
For a count the words are "Your plan says 12 boxes. You chose 10 on the map."; §2 has none.
Choose places' "6.5 acres chosen" uses `planPlacesAmount` too (set at the merge).
Verify: `target_suggestion_test`, `target_from_places_test`.

**S15-7** (Dev 9, 2026-12-25). `PracticePlacesRow` (`core/widgets/practice_places_row.dart`) is the step's row; its words are `core/domain/map/practice_on_map.dart`. The editor's "Where" keeps its ticks until Save (`placeIds:`).
`AppRoutes.choosePlaces` also takes `planWords`, a new place's first name while no place has it. `feature_form_screen.dart`: a name with no type is kept, and only a numbered name follows the type.
"Use all" isn't offered for "Other point", "Other line" or "Other area", which say nothing of what a place is (brush piles, snags).
The discard texts say more than §2: places chosen are kept "for the saved plan's practices", since those of a practice only the draft had go. Tests that pinned the old texts and "Area or location" are changed.
Verify: `practice_places_row_test`, `practice_where_test`, `practice_on_map_test`, `plan_edit_unchanged_test`, `boundary_section_test`. Not tested on a phone.

**S15-9** (Dev 9, 2026-12-25). The same row under each practice of the Plan screen: its places, else the plan's words, else what is on the map with "Use all 6". Done saves at once, with no draft and no version.
Verify: the "S15-9" tests in `practice_places_row_test`. `plan_screen_test` expects the new row.

**S15-10** (Dev 10, 2026-12-25). `placeGroups(used:)` gives the practice's chosen places as `forPractice`, whatever their type; `place_picker.dart` lists them first and folds the rest of its types under "Other food plots". With none chosen the list, the row and the amounts are v0.11.0's.
"2 of 2 chosen" is of that group. A place ticked beside it is counted too ("1 of 3 chosen"), so the count, the names and the amount agree.
An entry saved with a place not chosen opens the fold that place is in; under a long group it can still need a scroll. A place just drawn opens the fold too, and isn't chosen for the practice.
With none of the chosen places there on the entry's date, the list is of the practice's types again.
A practice that names no types gets "Places on the map" (where only, no amount) once it has places, with no button to add one: nothing says what to draw. In acres or miles it keeps its measured row. Census work keeps "Location on map".
Verify: `picked_places_test`, `places_field_test`, `add_place_button_test`. S15-4's test of the used-first order is rewritten (dated). Not tested on a phone.

**S15-11** (Dev 10, 2026-12-25). `practicePlaceNamesProvider(propertyId)` gives each practice's place names; pass them with the plan's words to `practiceWhere`. Home and Pick a practice do; Review and the Plan screen are Dev 9's.
The key: "For warm-season food plots · no work logged in 2026" (`keyUsesText`). It names the practices of the report year's plan only, since a use has no dates; others are left out.
A place whose uses all have dated work in the row isn't given "For" as well. The practice's first word is put in lower case only where the catalog's name starts with it.
At most three practices, fewer when they pass 80 characters, then "and 4 more"; a single very long name goes under the row, as long work does.
The report now reads `feature_practices`, so a changed use works it out again. PWD-888's lines are the same with and without uses (tested).
Verify: `place_uses_test`, `map_key_test`, `report_layout_test`, `report_service_test`, `dashboard_test`, `log_work_test`.
