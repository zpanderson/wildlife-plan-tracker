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
