# Sprint 10 QA report (v0.8.0, Log work asks for what the report needs)

## Round 1: S10-1 to S10-6 (2026-12-22, commit 5715a93)

One lean round of all six stories, on the full merge. The developers' tests
were read against `log-details.md` §9 (as `sprint-10.md` amends it) and run;
QA added three probes. The developers' screenshots (`s10-shots`) were
checked in light, dark and at 320 dp with 2.0x text.

| Story | Evidence | Result |
| --- | --- | --- |
| S10-1 Schema v8 | `migration_v7_to_v8_test` (table, indexes and CHECK; every row kept byte for byte; stopped at each statement, D9), `entry_detail_repository_test` (only changed answers written, null for a cleared one, 6.10's refusals, unknown keys kept, delete and restore for plain and census entries), `ids_test`, `table_registry_test`, `wire_names_test`. QA's probe 2 repeats the upgrade and the restore on a backup v0.7.3's own code made. | PASS, Done |
| S10-2 The questions file | `work_details_bundled_test` (91 questions, 41 first, 17 folded, 33 with an option; at most three first; keys pinned; each `showWhen` and `yearFirst` resolves), `work_details_file_test`, `detail_values_test`, `entry_answers_test`. Read against §5: see below. | PASS, Done (observations 1 to 3) |
| S10-3 The form from details | `form_sources_test` (205 fields filled and without `carry`; every option fills or places something), `detail_fill_rules_test`, `form_details_test` (6.6's two columns; each line fits its blank; placing), `form_values_test`, `fill_rules_test`. QA's probes 1 and 3. | PASS, Done (observation 4) |
| S10-4 Log work asks | `detail_questions_test`: order, kinds, revealed and folded questions, each census form, Edit entry, no rows for empty answers, one transaction, Back asks (D42), 320 dp at 2.0x in both themes. QA's probes 1 and 3 tap it from Home to the report. | PASS, Done |
| S10-5 Details on the Entry screen | `entry_screen_test` S10-5: the file's order, the newer version line, nothing for an entry with none. Shots 7. | PASS, Done |
| S10-6 What is missing | `missing_details_test`, `missing_details_screen_test`, `report_service_test` and `report_screen_test` ("Start from …"), `report_providers_test`. The manual check, the owner's food plots from start to built PDF, is QA's probe 1. | PASS, Done |

### Defects

None.

### The three probes

1. **The owner's case, by tapping: passes.** From Home, both plantings were
   logged with only a date and 2 acres. The report marked four lines. "Add
   details" led to each entry; the crops were typed and saved, and each row
   left the list. Fenced and Irrigated were answered from the same list,
   which then said "Nothing is missing." The PDF, built for real from what
   "Build PDF" asked for, was read back: "Size: 2" once, "Milo, cowpeas (2
   acres, Apr 12)" and "Wheat, oats, clover (2 acres, Oct 3)" once each on
   their own season's line, one sentence per season, and no 4 in the item.
2. **An upgraded phone: passes.** QA made a backup with v0.7.3's own code
   (74bd0fa) and kept it as a fixture. It holds plain, census, harvest and
   deleted entries. Its database opened at version 8, and the backup
   restored, with every row and file unchanged. An old planting and an old
   count then took answers, and were deleted and restored with them. A new
   backup carried the answers to another phone.
3. **Placing and changing: passes.** "Coyotes, Raccoon" went under those two
   items and nowhere else. Bobcat moved it. Clearing the answer brought back
   "may belong here" on all seven items. After Herbicide was unchosen and
   saved, its name and rate were empty in the database, didn't print, and
   didn't come back when Herbicide was chosen again.

### Checks the coordinator asked for

- **Questions against §5 (read).** Warm- and cool-season food plots, brush
  management, predator management, aerial counts (census) and prescribed
  burning match in question, kind, place, options and what reveals what.
  Prescribed burning is asked nothing; `detail_questions_test` shows its
  question areas have no height and Notes sits one 16 dp gap under the
  amount, as in v0.7.3.
- **Light, dark, large text.** Nothing is cut or overlaps. Chips and
  checklist rows wrap, and "Done" and "Save" stay in view.
- **Accepted choices.**
  - *"10 acres; 5 acres": confirmed.* It happens when a plan has two
    practices of the same catalog entry. "Additional Information" names
    each with its own acres, so a reader can tell which is which.
  - *A done mark with no entry marks nothing: confirmed.* There is no entry
    to open. Its cost: feeders marked done without an entry tick the item,
    leave its setup lines blank and say nothing. The setup lines could be
    marked later, since the review can answer them without an entry.
  - *A changed catalog key: confirmed.* Old answers stay on the Entry
    screen, print nowhere they don't belong, and come back if the practice
    is changed back.

### Observations (user-visible)

1. **Putting in a trough has no answer.** "Wildlife troughs and drinkers"
   asks "What did you do?", and its eight choices have none for putting in a
   trough or guzzler, or for cleaning or repairing one. That is the
   practice's most likely job. Its line says "Missing" and the entry stays
   under "Add details", unless a box that isn't true is ticked. The choices
   follow §5, so this is a gap in the design. Recommendation: add a choice
   before v0.8.0 ships, or don't list this question as missing.
2. **The cool-season form suggests warm-season crops.** Its "What did you
   plant?" shows "Milo, cowpeas" in gray, the same as the warm-season form.
   Recommendation: one example that suits both, such as "Milo, cowpeas,
   wheat, oats".
3. **Some choices don't answer their question.** Labels can change; keys
   can't.
   - "Which animals?": Coyotes and Rat snakes, but Raccoon, Skunk, Bobcat
     and Mountain lion. These are TPWD's words. Recommendation: Raccoons,
     Skunks, Bobcats, Mountain lions.
   - "What did you do?": Windmill, Pump. Recommendation: "Put in or fixed a
     windmill", "Put in or fixed a pump".
   - "What did you make?": Left slash. Recommendation: "What did you
     leave?" with Brush piles, Slash.
   - "What did you do to the fence?": Fold up, Replace; "What did you do in
     the wetland?": Provide. Recommendation: Folded up, Replaced, Provided.
   - The feeders' row under "Your setup" ends "Feeder type, All year, or
     when?", which reads as two items. Recommendation: separate them with
     " · ", as the entries' questions are.
4. **"Size: 4" can still come back within one season.** Disking 2 acres and
   then planting the same 2 acres, both logged under Warm-season food plots,
   prints "Size: 4". The design accepts this (§6.4), and typing the size once
   on the review settles it. It isn't marked, so the owner should be told in
   the release notes.

**Closed by the coordinator (2026-12-22), before release:**
1. Fixed: "Put in, cleaned or fixed a trough or guzzler" is a choice
   (`water_work.work`, key `waterer`). It fills no line, so the entry is
   answered truly and leaves "Add details". Pinned in `missing_details_test`.
2. Fixed: the example is "Milo, cowpeas, wheat, oats".
3. Fixed: the labels as recommended, "Managed moist soil" too, and the setup
   rows use " · ".
4. No change; the release notes say so, with what to do.

### QA's tests

Five tests; no test file imports another (T2).
- `test/features/end_to_end_qa_test.dart`: 1 (probe 1).
- `test/drift/app_database/migration_v7_to_v8_qa_test.dart`: 2 (probe 2),
  with the fixture `test/support/backups/v0.7.3.zip` (14 KB, made-up
  ranches).
- `test/features/reports/form_review_qa_test.dart`: 2 (probe 3).

### Runs

- `flutter analyze`: no issues. `dart format`: nothing to change.
- Focused, UTC: 1506 passed, 0 failed. The files run were every test file the
  sprint changed (those under `test/features/reports` as the whole folder),
  QA's three, the Log work and Entry screen tests and their QA files,
  `layers`, `test_imports`, `ci_workflow`, `system_bar_guard` and
  `test/tool`.
- America/Chicago and Australia/Sydney: 630 passed each, across the
  date-related files: `end_to_end_qa`, `form_review_qa`,
  `missing_details_screen`, `report_screen`, both v7 to v8 migration files,
  `test/core/domain/report`, `report_providers`, `entry_detail_repository`,
  `report_service`, `detail_questions`, `entry_screen` and `log_work`.
- No shard runs: CI runs the full suite on this commit.

### Needs a phone

- Updating v0.7.3 to v0.8.0 over the owner's own data.
- The keyboard over "What did you plant?" and the herbicide fields, and the
  checklist with gesture navigation.
- TalkBack reading a question with its field or chips.

### "(as built)" tests that remain (T3)

Sprint 10 added none and removed none. The seven from Sprint 7 listed in
`sprint-08-report.md` remain.
