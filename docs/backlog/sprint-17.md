# Sprint 17: nest box checks (v0.13.0)

Source: O105, CEN-2; the design is `docs/design/nest-boxes.md` ("§" is its section; D78 to D83, D109). Schema v10.
No new package.

**How a story is done.** Its acceptance is the sections it reads, as changed below, each rule with a passing test named
after the story (T1). Read only the sections cited. Focused tests only: CI runs the full suite. The handoff is at most
8 lines. Every new dialog, sheet and route goes in `test/support/system_bar_surfaces.dart`.

| Story | Size | Reads | Who | After | Status |
| --- | --- | --- | --- | --- | --- |
| S17-1 Tables, saving, deleting and restoring (schema v10) | L | §5.3, 5.8 | Dev A | none | Ready for QA |
| S17-2 A box says which species it is for | S | §5.2 | Dev A | S17-1 | Ready for QA |
| S17-3 The nest box rules | M | §5.4, 5.6 | Dev B | none | To do |
| S17-4 The practice "Nest box checks" | S | §5.1 | Dev B | none | To do |
| S17-5 A round in Log work and on the Entry screen | M | §5.5 | Dev A | S17-1, S17-3, S17-4 | To do |
| S17-6 Checking box by box | L | §1.3, 5.5, 5.6 | Dev A | S17-5 | To do |
| S17-7 The season, on the round and on the box | M | §5.7 | Dev B | S17-1, S17-3 | To do |
| S17-8 The report, TPWD's form and the CSV | M | §5.7 | Dev B | S17-1, S17-3 | To do |

## The design, changed

It was written at v0.7.0. Where it differs from this list, this list wins.

1. **Already shipped:** the species (§4), the bat house type, box order (`boxes` by name, numbers as numbers), and the
   rewording of "Counts as". The next schema is **v10**, not v8.
2. **What a box is for** is a row of the new table `feature_facts`, key `nest_box.target_species` (D109), not a column of
   `map_features`: id `derivedId(['feature_facts', map_feature_id, fact_key])`, columns `property_id`, `map_feature_id`,
   `fact_key` (not blank), `value` (null when cleared). Built, registered and tested as `entry_details` is.
3. **"Box" means a `nestBox` or a `batHouse`,** everywhere. A bat house with nothing set is for `bats`.
4. **Census only.** The check opens for the practice "Nest box checks" and is offered by "Add counts or a harvest record"
   on other census entries. The row on shelter entries (§5.5, item 3), the shelter amount and the shelter advice (§5.6,
   last item) are left out.
5. **Boxes are picked as places are today.** The form keeps its places field, with the boxes offered first. "Check boxes"
   goes through the picked ones, or through every box on the map that day when none is picked. A picked box with no
   finding stays linked and reads "Not checked"; it is in no figure. So "Skip" on a picked box writes nothing.
6. **"Check this box"** on a box's sheet continues today's round, else starts one under the plan's "Nest box checks",
   else as unplanned "Nest box checks" work.
7. **The amount** of a round is 1, proposed as other counts are.

`lib/core/domain/census/nest_box_check.dart` holds the words and the two records every story shares. Add to it; don't
rename what is there.

## Whose files

Dev A works in the main checkout: `core/data/`, `features/log/`, `features/map/`'s form. Dev B works in a worktree:
`core/domain/`, `assets/catalog/`, `assets/forms/`, `core/report/`, the box's sheet and the round's season part. Dev B's
report reads go through a `NestBoxCheckRepository` read that S17-1 provides (`watchForProperty`, `getForProperty`: every
live check as a `BoxCheck`, of live entries and links).

## Handoffs

**S17-1, S17-2 (Dev A).** Schema v10 adds `nest_box_checks` and `feature_facts`, moving no data (`_from9To10`).
`NestBoxCheckRepository` saves, removes and reads checks and finds a day's round (`roundOn`); `EntryService` and
`EntryFeatureRepository` delete and restore checks with the entry and the link. `FeatureFactRepository` holds what a box
is for; the map form's "For (species)" and the sheet's "For ..." line read it through `targetSpeciesProvider`.
Verify: `nest_box_check_repository_test`, `feature_fact_repository_test`, `migration_v9_to_v10_test`,
`for_species_test`, and "S17-1" in the registry, wire name and id tests; earlier tests' version pins moved from 9 to 10.
Assumed: a survey, a harvest record and checks exclude each other on one entry; a species picked for a box isn't added
to "Species you count"; checks of a deleted box are still read. Left for S17-8: `reportTables` gains both tables.
