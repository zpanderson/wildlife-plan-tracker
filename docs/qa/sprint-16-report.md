# Sprint 16 QA report (v0.12.1)

## Round 1: S16-1 (2026-12-29, commit 2d8a737)

**Failed QA** in this round, with two defects. Nothing is lost or stored wrongly. Both are fixed; see "After the
fixes".

| Criterion | Evidence | Result |
| --- | --- | --- |
| 1. All plots worked: 2 of 2, Done, form size 2 | "S16-1" in `year_work_test` (Home, Pick a practice, schedule, report, form, reminders) and `plan_amount_test` | PASS that year; D16-1 the next |
| 2. Only some worked: measured acres | `plan_amount_test` (separate days; small plot left) and `year_work_test` | PASS |
| 3. Log work: "2 acres · from your plan", saves 2 | `places_field_test`, "both plots at 1.99 acres" | PASS |
| 4. Over a tenth apart: measured, with advice | `plan_amount_test`, `places_field_test`, "more than a tenth apart" | PASS; D16-2 for some of the plots |
| 5. Counts, typed amounts, no target, no places | `plan_amount_test`, "11 boxes", "no places chosen" | PASS |
| 6. A later or deleted plot takes nothing back | `plan_amount_test`, `feature_practice_repository_test` | PASS; D16-1 for one taken off |
| 7. The Entry screen says nothing | `plan_amount_test`, `places_field_test`, "saved at 1.99" | PASS |

### Probes: `group('QA S16-1 (round 1)')` in three test files
1. `places_field_test`: a 0.49-mile fence, target 0.5: Log work, the entry and Home say 0.5. Pass.
2. `plan_amount_test`: practices sharing plots, targets 2 and 3, 2 and 8, 2 and 1.8: each total and the form's size. Pass.
3. `plan_amount_test`: a target changed, or a practice dropped, mid-year; a plot that grew between two entries. Pass.
4. `year_work_test`: other plots chosen next year. **Fails**, D16-1.
5. `places_field_test`: a date in an earlier year. **Fails**, D16-2.

### Defects
- **D16-1** (major). Changing a practice's plots next year undoes this year's "Done". Steps: target 2, Creek and
  North chosen (1.99 acres), both worked in 2026; in January 2027, take North off the practice and choose East.
  Expected: 2026 stays "Done: 2 of 2 acres". Actual: "In progress: 1.99 of 2 acres" on Home, Pick a practice, the
  schedule and the report, and 1.99 on the PWD-888, while the entry says 2. AC6 names only added and deleted plots.
- **D16-2** (minor). Log work compares one plot with the whole plan when the work is dated before the year the
  plots were chosen. Steps: target 2, two plots chosen in 2026; tick only Creek (0.94) and date it Sep 1, 2025.
  Expected: no advice, as in 2026. Actual: "Your plan says 2 acres. The places you chose measure 0.94 acres." The
  0.94 recorded is right. Anyone who sets up in January and logs last year's work plot by plot sees it each time.

### Release notes and checks
- `v0.12.1.md`: button names, the 10%, miles and the backup limit match the code. "Work you've already logged is
  counted this way too" isn't true after D16-1's steps.
- `flutter analyze`: no issues. The four test files above, `counted_once_test` and `target_suggestion_test`: only
  probes 4 and 5 fail. Full suite: left to CI.

## After the fixes (main session, 2026-12-29)

D16-1 and D16-2 are fixed: a year goes by the places chosen for it, not only by those chosen now. Probes 4 and 5
pass unchanged, with new unit tests named D16-1 and D16-2 in `plan_amount_test`. The main session ran them; QA
hasn't done a second round. The release note's "Work you've already logged is counted this way too" is true again.
