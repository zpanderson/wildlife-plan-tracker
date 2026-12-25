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
| S15-1 Draw outside the Map tab | L | §2 "Drawing", 4.4, F3 | Dev 9 | none | In progress |
| S15-2 Log work draws an area or a line | S | §4.5 | Dev 9 | S15-1 | To do |
| S15-3 The boundary in the Property step | M | §2, 4.2, F6 | Dev 9 | S15-1 | To do |
| S15-4 `feature_practices` (schema v9) | L | §4.1, F1, F2 | Dev 10 | none | Ready for QA |
| S15-5 "Used for" on the Map tab | M | §2, 4.5 | Dev 10 | S15-4 | Ready for QA |
| S15-6 Choose places | M | §2, 4.2 | Dev 9 | S15-1, S15-4 | To do |
| S15-7 Places in the wizard | L | §2, 4.1 to 4.3 | Dev 9 | S15-6, S15-8 | To do |
| S15-8 The map suggests the target | M | §2, D105 | Dev 10 | S15-4 | Ready for QA |
| S15-9 Places from the Plan screen | S | §2 | Dev 9 | S15-6 | To do |
| S15-10 Log work offers the practice's places first | M | §2, 4.5 | Dev 10 | S15-2, S15-4 | To do |
| S15-11 The line under a practice, and the report's key | S | §4.3, 4.5 | Dev 10 | S15-4 | To do |

S15-1 is the riskiest part and is reviewed on its own before S15-3 builds on it.
If it can't be made to work, the other stories still ship: places already drawn
on the Map tab can be chosen.

**Whose files.** Dev 9: `features/import/`, the new screens in `features/map/`,
the Plan screen. Dev 10: `core/data/`, the Map tab's form and sheet, Home, the
report. `features/log/`'s place files are Dev 9's until S15-2 is merged, then
Dev 10's.

## Texts

The mock-ups in §2 are the texts. Where one doesn't say:

- With no signal and no saved imagery, the drawing screen still draws, with the
  line in §2 in view and nothing waiting for the map.
- "Places" is the word on every screen; "features" and "links" on none.
- A place chosen for a practice and then deleted on the Map tab is simply gone
  from the list; nothing asks about it.

## Open questions

None.

## Handoffs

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
At the merge: Choose places' `chosenText` still adds with `placesAmount`, so it can read "6.49"; it should use `planPlacesAmount`.
Verify: `target_suggestion_test`, `target_from_places_test`.
