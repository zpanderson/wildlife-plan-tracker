# Sprint 12 QA report (v0.8.2)

## Round 1: S12-1 to S12-4 (2026-12-23, commit 311b14a)

One lean round. All four stories: **Done**. One minor defect, D12-1. Three
sentences in the release notes are wrong. CI's emulator job failed before its
test started and needs a rerun ("Runs").

| Criterion | Evidence | Result |
| --- | --- | --- |
| A1 (S12-1) Version 8 has `places` for §3's rows, all 51 keys; unknown ones are ignored | `practice_places_test` | PASS |
| A2 (S12-2) The row, its line, "Type a number instead", on Log work and Edit entry | `places_field_test` (new work, Edit entry), QA 3 | PASS |
| A2 The amount follows the ticks, measured on the entry's date | `places_field_test`, `picked_places_test`, QA 3 and 4 | PASS |
| A2 No change for practices without `places` | `places_field_test` (unplanned), `map_location_test`'s feeders in the plan's own words; seen by QA on stand counts and own words | PASS |
| A2 `entry.amount_from` written and cleared; `entry` refused as a set; not in Details | `places_field_test`, `work_details_file_test`, `entry_answers_test`, QA 1 to 4 | PASS |
| A2 "Same as last time?" ticks, never unasked | `places_field_test`, `last_time_test` | PASS |
| A3 (S12-3) "Add a box here" with and without a position; back ticked; kept after a discard, and the form says so | `add_place_button_test`, QA 2 | PASS |
| A3 The empty state for points, and for areas | `add_place_button_test`, `places_field_test`, `picked_places_test` | PASS |
| A4 (S12-4) Photos and documents left out, and the plan files' sentence | `year_report_test`, `report_review_test`, `report_service_test`, `report_screen_test` | PASS |
| A4 Who and hours on the line, never the cost; D53 | `report_layout_test` S12-4 (2) | PASS |

### QA's probes (`entry_form_screen_qa_test`; UTC, Chicago, Sydney: 4 passed in each)

1. **Entries from v0.8.1.** Four kinds (typed; typed with places; places only;
   acres unlike the map's) kept their amount, places and lack of a mark: saved
   untouched, with only notes changed, and with only the date changed.
2. **Nothing typed is lost.** Notes, hours, an answer and an unsaved photo stayed
   through the list, the cross and the feature form, each left with Android's
   Back, then "Keep editing", and were saved.
3. **The amount.** Right after an untick, after a date before a box was put up,
   and after a typed number and "Use the map"; an untick on Edit entry too.
4. **A plot that grew.** April's work has April's acres. Moving the saved entry to
   October gives October's; changing its notes changes nothing.

### Defects
- **D12-1** (S12-3, minor). With no boundary drawn, "Add a box here" puts the box
  wherever the phone is. Steps: a property with boxes but no boundary; log work
  60 miles away; Boxes on the map, "Add a box here". Expected: the cross over the
  property. Actual: the form opens at the phone's position, showing only
  coordinates; Save puts the box there. The entry's amount is still right.

### Release notes: wrong as written
1. "such as feeders, stands and troughs": no form offers a stand (counts keep
   "Location on map"). Also, the first trap can't be added from the entry.
2. "The list shows when you last worked each place": only work in the entry's own
   year, under the same practice. A box last done on Dec 20, 2025 showed nothing.
3. "a crosshair ... if you're off the property": only with a boundary (D12-1).

### Odd, but by design or the developer's tests
- Brush piles and snags offer every point, so "All" counts boxes and stands (§3).
- Leaving the list with Back drops its new ticks; a box added there stays on the map.
- A ticked box that wasn't there on the date still counts, with advice (S05-7 AC3).

### Runs
QA's file and the two import scans: 39 passed (UTC). The developers' S12 tests: 99
passed (UTC). `flutter analyze`: no issues; `dart format`: clean. The full suite is
CI's (run 51443368776), unfinished when this was written. Its emulator job failed
with "Failed to start Dart Development Service": no test ran, so the report build
on Android is unchecked at this commit. "(as built)" tests: none added or removed.
Needs a phone: a real position for "Add a box here", and updating over real data.

## After this round (main session, 2026-12-23)

- **D12-1 fixed.** With no boundary, a position more than 2 miles from the
  property's places and its own point opens the crosshair
  (`near_property.dart`). Tests: `near_property_test`, and one in
  `add_place_button_test`.
- Brush piles and snags now pick from "Other point" only, so "All" no longer
  counts nest boxes and stands. The three sentences in the notes are corrected.
