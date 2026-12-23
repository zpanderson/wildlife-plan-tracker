# Sprint 13 QA report (v0.9.0)

## Round 1: S13-1 to S13-5 (2026-12-23, commit e5ec04b)

S13-1, S13-3, S13-4, S13-5: **Done**. S13-2 failed on D13-1 (major) and is **Done**
after round 2. Three claims in the release notes were wrong; they are corrected.

| Criterion | Evidence | Result |
| --- | --- | --- |
| B1 (S13-1) `countedOnce`: the four cases; a place moved, resized, corrected, taken down, deleted; no mark | `counted_once_test` | PASS |
| B1 "12 of 12 boxes · 2 entries"; "counts once this year"; "Update amount" | `dashboard_test`, `places_field_test`, `entry_screen_test` | PASS |
| B1 Every reader goes through it; with no marked entry, the numbers of before | `counted_once_scan_test`, `year_work_test`, QA 1 | PASS |
| B2 (S13-2) `featureAny`, `placesAmount`; the box, bat house, pole, stands and "Size:" lines | `form_file_test`, `form_values_test`, `year_work_test`, QA 1 | PASS |
| B2 Two new types with pictures; older versions read "Other point" | `new_types_test`, `map_icons_test` | PASS |
| B2 (follow-up) Last year's answers never hide this year's work | `report_service_test`, `report_screen_test`, QA 3 | FAIL (D13-1), then PASS |
| B3 (S13-3) The fit, the tiles, all or plain, the credit, absent with nothing; the size with 30 made tiles | `pdf_map_figure_test`, `map_fit_test`, `report_map_test`, `map_page_imagery_test`, `year_report_test`, QA 2 | PASS |
| B3 The owner's property, with and without imagery | Real imagery is only on the phone | Needs device |
| B4 (S13-4) Numbers, rows, work, notes, photos; close-ups, four at most | `map_key_test`, `marker_groups_test`, `report_map_test`, `report_layout_test`, QA 2 | PASS |
| B5 (S13-5) The line and its list; never a block | `entries_off_map_test`, `entries_off_map_screen_test` | PASS |

### QA's probes
1. **Numbers agree** (`year_work_qa_test`). Typed and picked entries, a plot under
   two practices, a corrected shape, a deleted box, 2025 and 2026: Home, Pick a
   practice, the schedule, 3 of 7 and the form agree in both years. The CSV keeps
   each entry's own amount. The typed test also passes on v0.8.2's code.
2. **The map** (PDFs built with made imagery; read in color and gray). No boundary,
   nothing on the map (no Map section), a boundary alone, and 17 places with three
   at one spot. Every number matches its row and position; worked places keep a
   heavy ring in gray. Pictures: `s13-shots/qa-*` in the session's scratchpad.
3. **Last year's answers** (`report_screen_qa_test`). With 2026 worked first, both
   buttons keep the app's numbers, what was typed and a line left blank on purpose,
   and copy "Additional Information". Copied before the work, they don't: D13-1.

### Defects
- **D13-1** (S13-2, major). Last year's numbers print over this year's when they are
  copied before the work is logged, as in January. Steps: 2025 says
  "Size: 7" and 10 nest boxes; in 2026, with nothing logged, tap "Start from 2025's
  answers"; then log a 2-acre plot and add one box to the map. Expected: 2 and 1, or
  a warning with both numbers. Actual: the form prints 7 and 10. The line says
  "Copied from 2025" and the review counts the copied answers, but neither gives
  this year's number, as census lines do (`_copiedDiffers`). 3 of 7 isn't affected.
  "Size:" did this in v0.8.2 too. Test: "(as built)" in `report_screen_qa_test`.

### Release notes: wrong as written
1. "Everything you've already logged keeps its numbers": not entries whose places
   were picked in v0.8.2, which count once after the update (QA's data went from 4
   activities met to 3). Typed entries do keep theirs.
2. "Copying last year's answers no longer covers up a number", and the limit that
   blames "an older version": v0.9.0 does it too (D13-1).
3. "Places close together get a close-up page": only where one was worked that year,
   and not places at the same spot.

Odd, but by design: the CSV's amounts add up to more than Home's;
each row is what was logged. A close-up of two overlapping plots shows their markers, not their outlines.

### Runs
Tests named S13-1 to S13-5: 185 passed (UTC, Chicago). QA's four: passed (UTC,
Chicago, Sydney). `flutter analyze` and `dart format`: clean. Not run here: the full
suite. CI run 51453895699: the emulator's report build and four of six test shards
passed; shard 1 of each zone was unfinished. "(as built)" tests: one added (D13-1).

## Round 2: D13-1 retested (2026-12-23, commit 90ef066)

**Fixed.** The January steps give 2 and 1 on the review ("From your log", "From the
map") and in the built PDF. At the edges (`report_screen_qa_test`): a box copied as
"no" gives way with its number; deleting the work brings 7 back, marked "Copied from
2025"; the same 7 typed stays. Worth knowing: a map with 1 of 10 boxes on it now
prints 1, and nothing says last year's was 10. The three claims and the changed
limit in the notes are true. Ran: the five changed test files; the full suite is CI's.
