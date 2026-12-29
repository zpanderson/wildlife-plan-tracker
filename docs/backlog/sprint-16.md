# Sprint 16: the plan's acres for places that match it (v0.12.1)

Source: O103, which answers Q311. D108. No schema change, no new package.
Focused tests only: CI runs the full suite.

| Story | Size | Who | Status |
| --- | --- | --- | --- |
| S16-1 Places that measure close to the plan count as its acres | S | Main session | Done |

## S16-1

As a landowner, I want work on all the plots I chose for a practice to count
as my plan's acres when the outlines measure about that much, so that a
hand-drawn outline of 1.99 acres doesn't leave a 2-acre practice unfinished.

1. **Given** a target of 2 acres and chosen plots that measure 1.99, **when**
   all of them are worked, in one entry or several, **then** the year reads "2
   of 2 acres" and Done on Home, Pick a practice, the schedule, the reminders
   and the report, and the PWD-888's size is 2. `[unit]`
2. **Given** only some of them worked, **then** the measured acres show. `[unit]`
3. **Given** Log work with all of them ticked, **then** it says "2 acres · from
   your plan" and "The map measures 1.99 acres.", and saves 2. `[widget]`
4. **Given** a difference of more than a tenth of the target, **then** the
   measured acres are recorded, with "Your plan says 8 acres. The places you
   chose measure 6.49 acres." as advice. `[unit]` `[widget]`
5. Counts, typed amounts, and practices with no target or no chosen places are
   as they were. `[unit]`
6. A plot chosen in a later year, taken off in a later year, or deleted takes
   nothing back from a year (D16-1). Work dated before any plot was chosen goes
   by the first ones chosen (D16-2). `[unit]`
7. The Entry screen says nothing of the plan's 2 acres, nor of an older entry's
   1.99. `[unit]` `[widget]`

**Handoff (main session).** The rule is `core/domain/map/plan_amount.dart`;
`countedOnce` applies it, so every reader has it, past years too. Log work's
form uses `workAmount`. `PlaceUses.everChosenFor` adds the years a
place was chosen and taken off, and deleted places. Verify: `plan_amount_test.dart`, "S16-1" in
`year_work_test.dart`, `places_field_test.dart` and
`feature_practice_repository_test.dart`.
