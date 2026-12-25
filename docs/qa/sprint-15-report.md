# Sprint 15 QA report (v0.12.0)

## Round 1: S15-1 to S15-11 (2026-12-25, commit d6c64ef)

Six stories **Done**; five **Failed QA**, with four defects. No data was lost or stored wrongly.

| Story | Result | Evidence |
| --- | --- | --- |
| S15-1 | Done | `draw_screen_test`, `drawing_controller_test`; journey: boundary and two plots drawn. Needs device: a phone in airplane mode |
| S15-2 | Done | `add_place_button_test`, `picked_places_test` |
| S15-3 | Done | `boundary_section_test`; journey: "Use 262.3", then 262.3 acres on Review; the boundary outlives a discarded import |
| S15-4 | Done | `migration_v8_to_v9_test`, `feature_practice_repository_test`, `place_uses_test`; probes 2 to 4 |
| S15-5 | Done | `used_for_screen_test`, `feature_form_discard_test`; `feature_sheet_test` after its outdated test was changed (below) |
| S15-6 | **Failed QA** (D15-4) | `choose_places_screen_test`, `places_offer_test` pass; pictures at 320 dp and 2.0x |
| S15-7 | **Failed QA** (D15-2) | `practice_places_row_test`, `practice_where_test`, `practice_on_map_test`, `plan_edit_unchanged_test` pass; probes 2, 3 and 5 |
| S15-8 | **Failed QA** (D15-1) | `target_suggestion_test`, `target_from_places_test` pass; probe 1 |
| S15-9 | Done | The S15-9 tests in `practice_places_row_test`, `plan_screen_test`. It shows S15-7's row, so D15-2 is seen here too |
| S15-10 | **Failed QA** (D15-3) | `places_field_test`, `picked_places_test` pass; probes 1 and 4 |
| S15-11 | **Failed QA** (D15-2) | `map_key_test`, `report_layout_test`, `report_service_test`, `dashboard_test`, `log_work_test` pass; probe 3 |

### Defects

- **D15-1** (S15-8, major). A target taken from the map may never be met. Steps: choose plots of 4.5 and
  2.0 acres for a practice with no target; tap "Use the map: 6.5 acres"; save the plan; log work with both
  plots. Seen: Log work gives 6.49 acres; Home says "6.49 of 6.5 acres" and "Started". Expected: "Done". The
  offer rounds each place to a tenth and Log work to a hundredth, so any offer rounded up does this. A place
  counts once a year, so logging it again doesn't help; only a typed amount does. Test:
  `target_suggestion_test` (as built).
- **D15-2** (S15-7, S15-11, minor). A place that has ended is still given as where to do the work. Steps:
  choose North plot (4.5) and Creek plot (2.0) for a practice; on the map, Remove North plot, "No longer
  there". Seen on Home, that day and the next year: "Creek plot, North plot"; on the Plan screen: "Creek
  plot, North plot · 2 of the plan's 8 acres". With only North plot chosen, both name it alone. Expected: it
  isn't named, or is marked as Choose places does ("Not there today"), so names and acres agree. The Practices
  step and Review use the same two lines. Test: `practice_on_map_test` (as built).
- **D15-3** (S15-10, minor). "Use these" seems to do nothing. Steps: choose North plot for a practice; its
  last entry was at South plot; Log work, the plots row, "Use these" beside "Same place as Apr 20, 2026?".
  Seen: the line goes, North plot stays unticked, and "Other food plots" stays closed with no count. South
  plot is ticked inside it; only the form shows that, after Done. Expected: the fold opens, or says "1
  chosen". Likely after the upgrade, when one of several plots had a practice. Test: `places_field_test`
  (as built).
- **D15-4** (S15-6, minor). The title of Choose places cuts off the practice's name, which is nowhere else on
  the screen. Steps: open it at 320 dp and 2.0x text. Seen: "Places for Warm-season food plo…"; for a longer
  one, "Places for Establish and m…" (393 dp and normal text also cut that one). Expected: the whole name can
  be read. No test: `ellipsis` after two lines is in the code on purpose.

### Probes

Run through the real app and router with a test database and a stand-in map; all data invented.

1. **Journey** (import, boundary, two plots drawn from a new practice, a second practice at one of them,
   save, log from Home). Names and "For this practice" agree on Review, Home, Plan, Log work, the map and
   the report's key. Acres agree but for D15-1's hundredth.
2. **Discards.** Both dialogs keep their word. Edit plan: the saved practice kept its new places, the draft's
   own practice and its use went, no version was made. Import: the boundary and the plot stayed, with no use.
3. **One place, two practices.** Deleting the place takes it off every screen, and the plan's words show
   instead. Restoring it brings both uses back; the app has no undo for a delete, so this was done in the
   database code. Removing one practice leaves the other's use. Ending the place: D15-2.
4. **Upgrade.** A v0.11.0 (schema 8) file with a plot that had a practice, and entries at it and at another
   plot, reads right on Home, Plan, the map's sheet and form, "Used for", the entries and Edit entry.
5. **320 dp, 2.0x, long names.** Rows wrap whole, targets are at least 48 dp, labels say the place, its type
   and size. Cut off: D15-4, and "Window starts" and "Window ends" in the editor, which aren't new.

### What may confuse an owner (no defect)

- A place drawn from a practice opens a form that says "Used for: No practice".
- While a plan is being set up, the map says "Used for A practice in a plan not saved yet (not in this
  year's plan)".
- With more on the map than planned: "6.5 of the plan's 4.5 acres".
- Unticking a place while editing also stays after a discard; the dialog speaks only of places chosen.

### Runs

- The "Verify" files, with all of `test/core/domain/map`, once: 1,614 passed, 1 failed. The failure was an outdated test, not the app:
  `feature_sheet_test`, "S03-10 AC7: a practice in the plan for today's year", looked for "Location on map",
  which S15-10 replaced with the places row. QA changed it (dated). **d6c64ef still has the
  old test, so expect CI on that commit to fail on it.**
- After QA's changes, the four files touched: 79 passed.
- "(as built)" tests that remain: D15-1, D15-2, D15-3, until each is fixed.
- Not run here: the full suite and the emulator job (CI run 51831856443, unfinished when this was written).
- Not checked by anyone: a real phone, airplane mode, a real screen reader, and drawing on real imagery.

## Round 2: D15-1 to D15-4 retested (2026-12-25, commit e498d08)

**All four are fixed.** S15-6, S15-8, S15-10 and S15-11: **Done**. S15-7: **Failed QA** on one new minor
defect, D15-5, which came with D15-2's fix.

| Defect | Retest | Result |
| --- | --- | --- |
| D15-1 | Target taken with "Use the map", then every plot logged, for 2, 3 and 4 plots (6.49, 13.5 and 10.23 acres), in one entry and in one entry per plot: Home says "Done" all six times, "6.49 of 6.49 acres" | Fixed |
| D15-2 | North plot ended: Home and Plan name only Creek plot, with its own acres, that day and the next year; with no other place, the plan's words. "Use it" adds Creek plot and keeps North plot stored | Fixed |
| D15-3 | "Use these" opens "Other food plots" with South plot ticked. "Other places" wasn't tried by hand | Fixed |
| D15-4 | At 320 dp and 2.0x both practices' names from round 1 show whole under "Choose places" | Fixed |

- **D15-5** (S15-7, minor). "Choose it" seems to do nothing for a place that has ended. Steps: a practice whose
  plan's words are "North plot"; on the map, North plot is "No longer there"; open the practice. Seen:
  "North plot" is on your map. "Choose it"; after the tap the line goes and the row still says "None chosen",
  though Save stores the place. Expected: no offer for a place not there today. Before the fix the row said
  "1 chosen". Test: `practice_on_map_test` (as built).

Round 1's discard and one-place-two-practices probes pass again, with the new words. Runs: seven test files
next to the fixes, 119 passed; the full suite is CI's. The one "(as built)" test that remains is D15-5's.

### After round 2

**D15-5 is fixed.** The main session made the one-line fix (a place not there today isn't offered for the plan's
words) and turned QA's "(as built)" test into one of the right behavior in `practice_on_map_test`. It also added
the check round 2 left open: "Use these" opens "Other places" (`places_field_test`). No "(as built)" test of this
sprint remains. S15-7 is **Done**, so all eleven stories are.
