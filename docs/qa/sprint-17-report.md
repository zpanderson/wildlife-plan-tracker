# Sprint 17 QA report (v0.13.0): round 1, 2026-12-29, commit 5a2e0380

**S17-6 Failed QA** with two major defects of one cause. The other seven stories are `Done`. The probes are in
`test/features/log/census/box_check_screen_qa_test.dart` ("the QA file").

| Story | Evidence (run in this round) | Result |
| --- | --- | --- |
| S17-1 Tables, saving, deleting, restoring | `nest_box_check_repository_test`; `migration_v9_to_v10_test` (v9 database and backup upgraded with every row kept; a v10 backup carries checks and what a box is for); probe 2 | PASS |
| S17-2 What a box is for | `feature_fact_repository_test`, `for_species_test` | PASS |
| S17-3 Rules | `nest_box_rules_test`, `nest_box_texts_test`, `census_validation_test` | PASS |
| S17-4 The practice | `catalog_test`, `pwd_888_bundled_test`, `form_details_test`; probe 1 | PASS |
| S17-5 A round in Log work and on the Entry screen | `nest_box_part_test`; probes 1 and 2 | PASS |
| S17-6 Box by box | `box_check_screen_test`; probes 1, 3 and 5 | **FAIL**: D17-1, D17-2 |
| S17-7 The season | `nest_box_season_view_test`, `for_species_test`; probe 2 | PASS |
| S17-8 Report, form, CSV | `nest_box_section_test`, `nest_box_columns_test`, `census_fill_rules_test`; probes 1 and 2 | PASS |

### Probes
1. Log work, "Check boxes", one empty, one with 4 bluebird eggs, one skipped: the Entry screen, Entries, the report's
   section, the form's species and dates, and the CSV's rows agree. Pass.
2. A round moved to last year on the form, a box taken out and put back, the entry deleted and restored: the season,
   the report and the box's "Last check" follow. Pass. (Taking out, delete and restore were done below the screens.)
3. "Check this box" with the map on 2025: Back leaves no entry, Save makes today's; none on a box taken down. Pass.
4. Backup and restore: covered by S17-1's tests, so none added.
5. Turning the phone and adding a species keep what was typed. Saving with a field scrolled away **fails**: D17-1, D17-2.

### Defects
Cause of both: the card's `ListView` (`box_card.dart`, `_fields`) drops a field scrolled well out of view, so Save
doesn't check it. The Log work form uses a `SingleChildScrollView`.
- **D17-1** (major). A wrong number is dropped without a word. Steps, on a 360 x 640 phone: tap "Eggs", type 2.5, tap
  "Removed nest", type a two-line note, and Save with the keyboard up (or at 200% text with it down). Expected: Save
  stops at the number. Actual: the box is saved as eggs, not counted. Tests: "QA S17-6 (D17-1)", 2 of 3 fail.
- **D17-2** (major). Save does nothing and says nothing. Steps, same phone: type a note without choosing what's in the
  box, and Save with the keyboard up (or at 200% text). Expected: "Choose what's in the box, or skip it." Actual: no
  message, nothing saved (a null error at `_status!`). Tests: "QA S17-6 (D17-2)", 2 of 3 fail.

### Checks
- `flutter analyze` on the QA file: no issues. QA file: 7 passed, 4 failed (the defects). The stories' 16 files above:
  245 passed. Full suite: left to CI. No "(as built)" test was added.
- Not checked: a real phone, a screen reader, the PDF's pages, and Android closing the app with a box half filled in.

### After round 1
**D17-1 and D17-2 are fixed** (main session): the card is a `SingleChildScrollView`. The QA file's 11 tests pass, and
`box_check_screen_test` and `nest_box_part_test` with them. S17-6 is `Done`. There was no second QA round.
