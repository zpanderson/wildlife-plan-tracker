# Sprint 17: nest box checks (v0.13.0)

Source: O105, CEN-2; the design is `docs/design/nest-boxes.md` ("§" is its section; D78 to D83, D109). Schema v10.
No new package.

**How a story is done.** Its acceptance is the sections it reads, as changed below, each rule with a passing test named
after the story (T1). Read only the sections cited. Focused tests only: CI runs the full suite. The handoff is at most
8 lines. Every new dialog, sheet and route goes in `test/support/system_bar_surfaces.dart`.

| Story | Size | Reads | Who | After | Status |
| --- | --- | --- | --- | --- | --- |
| S17-1 Tables, saving, deleting and restoring (schema v10) | L | §5.3, 5.8 | Dev A | none | Done |
| S17-2 A box says which species it is for | S | §5.2 | Dev A | S17-1 | Done |
| S17-3 The nest box rules | M | §5.4, 5.6 | Dev B | none | Done |
| S17-4 The practice "Nest box checks" | S | §5.1 | Dev B | none | Done |
| S17-5 A round in Log work and on the Entry screen | M | §5.5 | Dev A | S17-1, S17-3, S17-4 | Done |
| S17-6 Checking box by box | L | §1.3, 5.5, 5.6 | Dev A | S17-5 | Done |
| S17-7 The season, on the round and on the box | M | §5.7 | Main session | S17-1, S17-3 | Done |
| S17-8 The report, TPWD's form and the CSV | M | §5.7 | Dev C | S17-1, S17-3 | Done |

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
to "Species you count"; checks of a deleted box are still read. 

### S17-3 (Dev B, 2026-12-29)

- `core/domain/census/nest_box_rules.dart` (boxes, occupant, attempts, season, chips, proposal, today's round) and
  `nest_box_texts.dart` (labels, lines, advice); the three field errors are in `census_validation.dart`.
- Verify: `nest_box_rules_test.dart`, `nest_box_texts_test.dart`, `census_validation_test.dart`.
- Read beyond the design: `fledged` or `failed` with another species in the open nest is its own attempt, so a
  sparrow's brood isn't the bluebirds'. A species no list names is "not known", never "native".
- Worded "A native species", not "bird": bats and squirrels use boxes. A box off the map that day has the advice every
  place has (`entryFeaturesAdvice`), so none was added.

### S17-4 (Dev B, 2026-12-29)

- `nest_box_checks` ends `practices.json` (version 10); `census.nongame` names it in `pwd_888.json` (version 5). It
  fits that item only, so its work goes there with no `nongame.kind` answer (`form_details_test.dart`).
- `pwd_885.json` (version 2) names it too, because the scan "Part VIII's 58 items are the PWD-888's" needs it. So a read
  plan with the nongame box ticked now asks which practice, survey or checks (`plan_proposals_test.dart`).
- `form_sources_test.dart` now asks `placeBy`'s question only of practices that fit several items.
- Left for S17-5: the kind in `census_kinds.dart`; `census_form_test.dart` switches over every kind, so it wouldn't
  compile. "Method and dates:" stays blank for checks until S17-8.

### S17-8, step 1: all but the reads (Dev C, 2026-12-29)

- `core/domain/report/`: `nest_box_section.dart` (section `nestBoxes`, after Census), `nest_box_columns.dart` (the CSV,
  17 columns, no "Location ID": no other list has one); the rule `boxTargetSpecies`, and `nestBoxChecks` in a
  `detailEach` rule's `with`. `pwd_888.json` stays version 5, not released yet.
- Verify: `nest_box_section_test.dart`, `nest_box_columns_test.dart`, `census_fill_rules_test.dart` (group S17-8).
- Assumed: "Logged at (UTC)" is when the box was checked; "Method and dates:" says "and 2 more" after ten dates.
- Changed (main session): the map fills "Target Species:" only when every nest box says what it is for, so bat houses or
  one labeled box never put aside a whole answer copied from last year.
- Step 2 (main session): `ReportService.readInputs` reads the checks and targets; `reportTables` has both tables.

### S17-5, S17-6 (Dev D, 2026-12-29)

- `features/log/census/`: `nest_box_part.dart` (the form), `nest_box_view.dart` (Entry screen), `box_check_screen.dart` and
  `box_card.dart` (box by box), `property_boxes.dart`; routes `/log/:entryId/boxes` and `/log/boxes` ("Check this box").
- `RoundBoxes` picks the boxes: the picked ones while one isn't checked, then every box on the map that day.
  `CensusService.startRound` writes a round from the map with its first box, so backing out leaves no entry.
- Verify: `nest_box_part_test.dart`, `box_check_screen_test.dart`, and "S17-5"/"S17-6" in the rules, texts and repository tests.
- Assumed: the last box's button reads "Save and finish"; "Skip" and Save go to the next box not checked, so a skipped box
  is reached again by "Previous box" or "Check boxes". An unplanned entry with no box checked is still a plain census entry.

### S17-7 (main session, 2026-12-29)

- `nestBoxSeasonProvider` and `NestBoxSeasonView` (the year's figures, last year's beside them, a line for each species);
  the box's sheet has its last check and, with more than one, the year's line (`feature_sheet.dart`, `_boxLines`).
- Verify: `nest_box_season_view_test.dart`, and "S17-7" in `for_species_test.dart`.
- The sheet's year is the one the map shows; a last check from an earlier year has its year. S17-5 places the view.

### D17-1, D17-2 (main session, 2026-12-29)

- Fixed: the box card is a `SingleChildScrollView`, so every field stays and Save checks them all. QA's four failing
  tests pass. The reminder editor is the only other form in a `ListView`; at 320 dp and 200% text its name is still checked.
