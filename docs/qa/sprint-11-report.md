# Sprint 11 QA report (v0.8.1)

## Round 1: S11-1 to S11-4 (2026-12-23, commit 28d36fd)

One lean round. The developers' tests were read against each criterion, not
rerun; QA ran its own four tests. All four stories: **Done**. No defects.

| Criterion | Evidence | Result |
| --- | --- | --- |
| S11-1 AC1 The row, its year and count | `setup_row_test` AC1 (5 tests); QA probe 1 for a stand count | PASS |
| S11-1 AC2 The editor's order and words | `item_editor_screen_test` AC2 (3), `setup_lines_test` | PASS |
| S11-1 AC3 Its own Save; the form keeps what was typed | `setup_row_test` AC3 (2), QA probe 1 | PASS |
| S11-1 AC4 "Use 2025's answers" | `item_editor_screen_test` AC4 (3), `report_service_test`, `report_answer_repository_test`, QA probe 2 | PASS |
| S11-1 AC5 The five practices asked nothing | `setup_row_test` AC5 (5) | PASS |
| S11-2 AC1 Which entry is "last time" | `last_time_test`, `entry_detail_repository_test` (deleted ones) | PASS |
| S11-2 AC2 The line, only while there is no answer | `last_time_offer_test` AC2 (4), QA probe 1 | PASS |
| S11-2 AC3 "Use these" | `last_time_offer_test` AC3 (4), QA probe 1 | PASS |
| S11-3 AC1 The PDF's block | `report_layout_test`, `pdf_report_sections_test` (crosses a page), QA probe 3. A label ending in "?" takes no colon, as the coordinator allowed | PASS |
| S11-3 AC2 `Details`, last in the CSV | `entry_columns_test`, `csv_text_test`, QA probe 3 | PASS |
| S11-3 AC3 One source for all three | `entry_answers_test`, QA probe 3 | PASS |
| S11-4 AC1 Help in view and read aloud | `detail_questions_test` S11-4 (field, chips, checklist, none) | PASS |
| S11-4 AC2 The amount's help | `detail_questions_test` (Log work, Edit entry, "Counts as") | PASS |
| S11-4 AC3 "How did you survey?" | `work_details_bundled_test` | PASS |
| S11-4 AC4 Every field has help or is named | `work_details_bundled_test`, `catalog_test`; both lists of exceptions are empty | PASS |
| S11-4 AC5 320 dp at 2.0x; an error takes its place | `detail_questions_test` (both themes, and every help text) | PASS |

### QA's probes (UTC, Chicago and Sydney: 4 passed in each)

1. **One entry with all of it** (`entry_form_screen_qa_test`, 2 tests). Last
   time used and edited, the setup filled from 2025 and saved, then the entry
   saved: nothing typed was lost and each Save wrote only its own part. On
   Edit entry, discarding the entry kept its old answers and the saved setup.
   Stand and nongame counts kept their animals.
2. **"Use 2025's answers"** (`item_editor_screen_qa_test`). Left without
   Save, the report's lines were unchanged. After Save, "Use the app's value"
   brought back the 2 acres logged and left the other copied line.
3. **One answer in three places** (`end_to_end_qa_test`). Commas, quotes, a
   line break and "=2+3" read the same on the Entry screen, in the CSV file
   and in a PDF built for real. A cell always starts with its question, so a
   leading "=" can't run as a formula.

### Observations (none blocks the release)

Main session, 2026-12-23: 1 and 2 were fixed before the release (a sentence in
the notes; "Leave it blank for other work." on both amounts). 3 is for later.

1. **Release notes, worth a clause.** "Use 2025's answers" shows only while
   the year has no answer of its own for that practice's page. Someone who
   already answered Fenced for 2026 in v0.8.0 won't see the button, and the
   notes don't say why.
2. **Two amounts don't cover all their work.** "Well or windmill overflow"
   offers "Drilled a well" and "Put in or fixed a windmill", but its amount
   says "How many overflows you added or fixed." "Wildlife troughs and
   drinkers" does the same for "Ran pipeline". The person can't tell what to
   type; leaving it blank works.
3. **The setup page has no help.** It is outside S11-4, but Log work now
   opens it, with TPWD's words such as "1 herd/3pasture" and "High
   intensity/low frequency (HILF)".

The other help texts were read once: none is wrong, and "Pick every" and
"Pick both" appear only where several answers can be chosen. The other claims
in the release notes match the code, button names included.

### Runs

`flutter analyze`: no issues. `dart format`: clean on the files QA changed.
Those three files and the two import scans: 47 passed, 0 failed (UTC). The
full suite is CI's. "(as built)" tests: none added or removed.

### Needs a phone

Updating v0.8.0 over real data, and TalkBack reading a question with its help.
