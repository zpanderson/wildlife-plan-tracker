# Sprint 9 QA report (v0.7.3, UX batch 3)

## Round 1, part A: S09-5 to S09-10 (2026-12-22, commit b5e3a6f)

This is one lean round, by QA, of Developer 2's six stories. S09-1 to S09-4
come in part B. Each finding in `docs/design/ux-review.md` was checked
against the code, the existing tests and a fresh screenshot set (96 shots,
`UX_SHOTS_DIR` run, all passed). The designer's `ux-before-s9` set was used
for comparison. Light shots checked: 10, 20, 21, 22, 23, 30, 35, 71 and
90.

| Story | Findings | Evidence | Result |
| --- | --- | --- | --- |
| S09-5 Entries list | E1 | Covered by `entries_screen_test` S09-5 (month headers newest first, row order, "Mar 14 · Habitat control", camera and paperclip with counts and spoken labels), `entry_list_test` S09-5, and the `photo_repository_test` and `entry_documents_test` S09-5 groups (live rows only, by entry). Read: rows are ordered by start date, so each month is one group; receipts are documents, so the paperclip counts them. Shot 20. | PASS, Done |
| S09-6 Entry screen | E2, E4 | Covered by `entry_screen_test` S09-6 and `herd_figures_view_test` S09-6: one "Acres per deer needs …" and "Add visible acres" at the top of the count's part, no "No visible acres" text, one table per species ("This count", "2026 season"), and "Record details" at the foot. QA's new test checks the table at 320 dp with 2.0x text. Shots 21, 22, 23. | PASS, Done (observation 3) |
| S09-7 Plan card | P2 | Covered by `plan_screen_test` S09-7 and `edit_plan_test` (S02-13 AC4: removing the document removes the row and offers "Add plan details"). Shot 30: "Plan years" and "Add plan details". | PASS, Done |
| S09-8 Pick a practice | L5 | Covered by `log_work_test` S09-8 (each row's progress in the shown year) and `log_work_qa_test` (Recent stops at 3). Shot 10. | PASS, Done |
| S09-9 Reminders | P4, P5 | Covered by `reminder_settings_test` S09-9 (each choice reads back as itself and writes only `ReminderSettingKeys.all`; "None" turns everything off; "All" from "None" equals the defaults; "All" from "Monthly summary only" restores the stored kinds) and `reminders_screen_test` S09-9 (three choices, the stored keys, a clock icon on each time row, the time picker opens). Shots 71, 35. | PASS, Done (observations 1, 2) |
| S09-10 First run | I2 | Covered by `dashboard_test` S09-10 and the first-run pins (`home-welcome` on Home; the other tabs keep "Add a property to get started"). Shot 90: the name, one sentence, three steps and "Add property". | PASS, Done |

### Defects

None.

### Checks the coordinator asked for

- **Rewritten tests (probe 1, read).** Each rewrite keeps its meaning;
  none deletes coverage without a replacement.
  - *Reminders.* S03-4 AC2 and its QA rounds now drive the choice
    instead of the switch. They still check that `onlyMonthly` is stored
    "true", that the monthly day and time show, that each other kind keeps
    its stored value (now hidden instead of disabled), and that "All
    reminders" brings the kinds back as they were.
  - *Herd and season figures.* Every expected value is unchanged; only
    the row label left the text ("Acres per deer: 15.00" became the cell
    "15.00"). "No visible acres for this route" is now the cell "—"
    together with the one sentence at the top, which `herd_figures_view_test`
    S09-6 pins. TPWD's note is still pinned, now once.
  - *Count view.* The visible acres finder takes the new top block too.
  - *Entry rows.* The date moved into the gray line, which drops the year
    ("Dec 31 · Habitat control"). On the Entries list the year is in the
    month header; Home's "Recent entries" shows only the selected year's
    entries, and that year is in Home's app bar.
  - *Recent.* The limit is now 3, with the order kept.
  - *First-run pins.* These now find the welcome.
  - *Edit plan.* The pin follows S09-7, as noted for S09-7 above.
- **S09-9 and D6.** `ReminderChoice` is derived: `onlyMonthly` on gives
  "Monthly summary only"; otherwise "All reminders" if any kind is on,
  else "None". `withChoice` writes only the existing keys
  (`toStored().keys` equals `ReminderSettingKeys.all`), so there is no new
  value. "All reminders" from "None" switches every kind on (it equals the
  defaults); from "Monthly summary only" it turns `onlyMonthly` off and
  keeps the kinds. Both match the handoff.

### Observations (user-visible)

1. **"All reminders" can mean the monthly summary only.** Steps: choose
   "None", then "Monthly summary only", then "All reminders". Only the
   monthly notification is on, and every other kind shows off under "All
   reminders". The "All from None" rule applies only when coming straight
   from "None". Recommendation: when "All reminders" is chosen and no kind
   other than the monthly one is on, turn every kind on.
2. **Turning off the last switch changes the choice.** Under "All
   reminders", turning off the last kind that is on makes the choice
   "None", and the list being edited disappears. This follows from
   storing no choice of its own (D6), so the behavior is acceptable.
   Recommendation: none needed now; note it for the reminders help text.
3. **The herd table's ratio cells wrap.** At 393 dp, "1 : 2.75 (4 bucks,
   11 does)" takes three lines in each column (shots 21, 22). QA's test
   shows it doesn't overflow at 320 dp with 2.0x text. Also, the
   "2026 season · 2 counts · 3.69 miles" heading comes after a table that
   already has a "2026 season" column. Recommendation: put the ratio
   alone in the cell and the counts on a line under it, and name the
   season block "Season notes" or put its heading above the table.

### QA's test (probe 2)

`herd_figures_view_qa_test.dart`, group "QA Sprint 9 round 1
(2026-12-22)": "QA S09-6 E2: the herd table … fits a 320 dp phone at 2.0x
text with no overflow", in light and dark. No new test file and no test
file import (T1, T2). Two of the three probes were used: probe 1 (the
rewrites, read) and probe 2 (this test).

### Runs

- `flutter analyze`: no issues.
- Focused, UTC: 696 passed, 0 failed. The files run were every test file
  Developer 2 changed, plus `herd_figures_view_qa`, `system_bar_guard`,
  `core/system_bar_scan` and `layers`.
- America/Chicago and Australia/Sydney: 213 passed each, across the
  date-related files: `entries_screen`, `entry_list`, `entry_validation_qa`,
  `log_work` and its QA test, `end_to_end_qa`, `dashboard` and its QA
  test, `retired_practices` and its QA test, `schedule_sections`,
  `entry_screen`, `herd_figures_view`, `season_view`,
  `reminder_settings`, `reminders_screen` and
  `reminders_chores_qa_round8`.
- Screenshots: 3 passed. There were no shard runs.

### "(as built)" tests that remain (T3)

Sprint 9 added none and removed none. The seven from Sprint 7 listed in
`sprint-08-report.md` remain.

## Round 1, part B: S09-1 to S09-4 (2026-12-22, commit 0800a0f)

This round covers Developer 1's four stories. It also checks the part A
follow-ups (c0d3604). A fresh set of 96 shots was rendered and all passed.
Light shots checked: 40, 41, 42, 51 to 54, 85 and 92; dark: 40.

| Story | Findings | Evidence | Result |
| --- | --- | --- | --- |
| S09-1 Map controls | M1, M4, M5, R2 | `map_layers_button_test`: one "Layers" button with its word, 48 dp, opening one sheet with the filters, "Legend", "Zoom buttons" and "Saved imagery"; locate and "Whole property" one size and one style. `core/map/map_credit_test`: the credit is one line with an "i". The saved imagery tests were moved to "Layers" (below). Shot 40. | PASS, Done |
| S09-2 Feature sheet | M2, M3 | `feature_sheet_actions_test`: "Log work here" full width, then Edit, Move and History at 48 dp or more; "Remove" inside Edit, which still asks; no "No practice"; the coordinates small at the foot, with a copy button. Shots 41, 42. | PASS, Done |
| S09-3 Property details | R1, R2 | `property_cards_test` S09-3: six cards, "Add …" links, no "Saved imagery". Shots 51 to 53. The Owners card still lists unset rows (D09-1). | FAIL, Failed QA (D09-1) |
| S09-4 Property form | R3 | `property_cards_test` S09-4: Land open; the other folds closed, opened when they hold data, remembered as `moreDetails.propertyDistrict`, `propertyOwners` and `propertyReport` in `local_settings`; an error opens every card and nothing is saved; the four helpers are 60 characters or fewer. QA's new test adds that the error is brought into view on a phone. No table, schema or migration changed (D6). Shots 54, 85. CI failed three property form tests (D09-2). | FAIL, Failed QA (D09-2) |

### Defects

**D09-1 (S09-3, minor): the Owners card on Property details shows unset
rows.** Steps: open Property details for a property whose owner has no
mailing address or phone (the demo's "Dale and Ruth Whitaker", shots 51
and 52).
- Expected (S09-3, R1): unset rows are hidden behind one "Add …" link for
  the card, for example "Add mailing address and phone", which opens Edit.
- Actual: the card shows "No mailing address" and "No phone" under the
  name, and it has no "Add …" link.
- Cause: `_OwnerItem` in `property_details_screen.dart` (S03-29 AC13's
  wording). S09-3 replaces that wording on this screen.
- Test gap: the S09-3 test checks the Owners link only for a property with
  no owners.

**D09-2 (S09-4, blocks Done): CI on 0800a0f failed three property form
tests.** CI found these, not QA:
- `save_busy_test` S04-34 AC10;
- `s04_34_forms_round25_qa_test` AC10;
- `system_bar_shell_keyboard_test` S04-43 AC2 (padding).

Developer 1 is fixing them. QA did not reproduce them, as asked. S09-4 is
retested once they pass.

### Checks the coordinator asked for

- **S09-1: "Layers" in the app bar, not on the map.** M4's intent still
  holds, so it is not failed. M4 asked for one control in place of the two
  unlabeled icons, easy to find. "Layers" is one button with its word, in
  the same place on both maps, and the property's name still shows whole
  at 393 dp (QA's Sprint 8 test was updated to pin this). The story said
  "on the map". Developer 1's reason holds: D47 measures the map's button
  stack, and another button there pushes the last one off short maps for
  zoom-button users.
- **S09-1: saved imagery moved without loss.** `SavedImagerySection` is
  unchanged. It moved from Property details to the property map's "Layers"
  with the property's id, so it saves, shows progress, stops and clears.
  On the "All properties" map it has no property, so it only shows and
  clears, as before. Property details no longer has it: it was a section,
  not a route, so there is no route to redirect. Its seven test files now
  open "Layers" and keep their assertions. One assertion became
  conditional: in `save_imagery_round5_qa_test`, "Draw the property
  boundary …" can't show here, because the map already has the boundary.
  Starting, stopping, the connection and the resume are still pinned.
- **S09-4: Save with an error, and fold state.**
  - *Error reveal (probe 1).* QA's test "QA S09-4 R3 (NFR-15)" uses a
    phone-sized screen. With an error in a closed "Owners" and the form
    scrolled to the top, Save opens the card, brings the field with its
    error between the app bar and the Save bar, and saves nothing.
  - *Fold state.* It is kept in `local_settings` under
    `moreDetails.<form>`, as in Sprint 8. No database field was added.
- **Changed tests (probe 2, read).** Six test files have fewer `expect`
  lines than before; each removed assertion was replaced.
  - `county_lines_test` now opens "Layers" and checks the zoom switch and
    the missing county lines switch there (O44).
  - `zoom_buttons_test` (QA's): "Layers" is in the app bar and the name is
    whole.
  - `empty_card_layout_qa_test` and `map_overlays_test`: the one-line
    credit gives the cards more room. The new numbers are pinned (27 and
    19 dp spare; a 9 dp scroll). "Clear" is no longer under the chip and
    still works.
  - The saved imagery files are covered above.
- **Part A observations 1 and 3 (c0d3604): fixed.**
  - *Observation 1.* "All reminders" now turns every kind on when only
    the monthly one is on (`reminder_settings_test`).
  - *Observation 3.* Each ratio cell holds the ratio with "4 bucks, 11
    does" under it. The season line sits above the table, and the block
    under it is "Season notes" (shots 21, 22). QA's 320 dp test still
    passes.

### Observations (user-visible)

4. **The Documents card has extra space at its top.** On Property details
   its heading sits about 16 dp lower than in the other cards (shots 52,
   53). The card's first child, the photo storage line, takes room even
   when it shows nothing. Suggestion: make `PhotoStorageSection` build
   nothing when there is nothing to say, or let the card's own heading be
   "Documents".
5. **The property form's cards are tight.** With 8 dp inside the cards,
   the card outline nearly touches each field's outline, so the edges look
   doubled (shots 54, 85). The wildlife acres explanation for the Edwards
   Plateau is still four lines; R3 asked for shorter explanations.
   Suggestion: in the form, either drop the card outline and keep the
   headings, or use 16 dp inside and accept slightly narrower fields.
   Shorten that explanation to one line with the rest behind "More".

### QA's test (round 1, part B)

`property_cards_test.dart`, group "QA Sprint 9 round 1, part B
(2026-12-22)": one test (T1). It adds no test file import (T2). Two
probes were used (the error reveal and the read of the changed tests); D09-1
was found by reading the code and screenshots.

### Runs (part B)

- `flutter analyze`: no issues.
- Focused, UTC: 4283 passed, 1 skipped, 0 failed. The files run were
  `test/features/map`, `test/features/properties`, `test/core/map`,
  `test/core/widgets`, `reminder_settings`, `reminders_screen`,
  `herd_figures_view` and its QA test, `season_view`, `system_bar_guard`,
  `core/system_bar_scan` and `layers`.
- The three tests in D09-2 are outside that set. There were no shard runs.
- No date-related logic changed in part B, so no other time zones were run.

### T3 (part B)

No "(as built)" test was added or removed.

## Round 2: D09-1 and D09-2 (2026-12-22, commit f062f68)

| Item | Evidence | Result |
| --- | --- | --- |
| D09-1 / S09-3: unset owner rows | Read: `_OwnerItem` shows only the address and phone that are set, and the Owners card's "Add …" link names what any owner lacks (`addMissingLabel`). Tests: `property_cards_test` "S09-3 R1 (D09-1)"; `property_details_test` and `upgraded_owners_ui_qa_round9b_test` were updated, and each still checks the owner rows, with the link where "No mailing address" and "No phone" were. Developer 1's shots 51 and 52 (`ux-after-1`) show "Add mailing address and phone". | PASS, fixed |
| D09-2 / S09-4: CI failures | Read: `_check` now waits for the folds to open and for the scroll to the first error before it returns, so Save shows "Saving…" the whole time (S04-34 AC10). The padding pin is now (8, 16, 8, 16). The three tests CI failed (`save_busy_test`, `s04_34_forms_round25_qa_test`, `system_bar_shell_keyboard_test`) pass, and so does QA's error-reveal test from part B. | PASS, fixed |
| Observation 4: space at the top of the Documents card | Shot 52: "Documents" sits where the other cards' headings sit. | Fixed |
| Observation 5: doubled outlines | Shots 54 and 85: the form's sections keep their headings and draw no card outline (`SectionCard(outlined: false)`). | Fixed |

**Left for the owner.** The four-line explanation of the Edwards Plateau
wildlife acres is unchanged: S02-8's acceptance criteria quote it word for
word (Q79, Q82). Shortening it is a change to the criteria, so the analyst
and the owner decide.

**Verdict.** S09-3 and S09-4 are Done. All ten Sprint 9 stories are Done.

**Runs (round 2).**
- `flutter analyze`: no issues.
- UTC: 1350 passed, 0 failed. The files run were the three that failed in
  CI, `test/features/forms`, `test/features/properties`,
  `test/core/widgets`, `system_bar_guard` and `core/system_bar_scan`.
- QA added no tests and used no probes. There were no shard runs.
