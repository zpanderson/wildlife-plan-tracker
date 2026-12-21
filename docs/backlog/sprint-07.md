# Sprint 07 backlog

Written by the analyst on 2026-12-12, at `sprint-07` commit `b90ebb6`
(v0.6.0 is released; schema v6). Sprint 7 builds on Sprint 6
(`sprint-06.md`) and ends with v0.7.0: census and harvest records.

Sources:

- the architect's census design, `docs/design/census.md`, as revised on
  2026-12-12 for O75 (quoted as "design 6.1" and so on). Its section 9
  proposes S07-1 to S07-17 with their build order and "Also for the
  analyst"; section 6 is the design, section 7 the decisions, section 10
  the requirements re-export and section 11 the risks;
- the decisions in `docs/design/decisions.md`: D57 to D65 (accepted on
  2026-12-12, O74), the owner's answers O75 to O83, and the earlier
  decisions they build on: D1 to D3, D5 to D11, D13 to D19, D27, D31,
  D35 to D38, D41 to D48, D51 to D56, O15, O18, O34, O64, O67;
- `docs/requirements.md` for requirement IDs and releases: "Census and
  wildlife observations" (CEN-1, CEN-3, CEN-4, CEN-6 to CEN-8 are MVP;
  CEN-2, CEN-5 and CEN-9 are Next), RPT-4, the NFRs and the release
  phases;
- `docs/backlog/sprint-06.md` for the format, its "Out of scope for
  v0.6.0" rows that the design brings into Sprint 7 (observations 3, 27,
  29 and 35), its test rules and its dates-in-tests rules;
- `docs/backlog/sprint-03.md`, S03-27 (the Drive sharing spike) with its
  note of 2026-12-12, carried here as S07-18.

**What this plan rests on.** D57 to D65 are accepted (O74): a census
record is a log entry with one detail row; counts are lines that add up;
species, classes, methods and measures are permanent keys; herd figures
are worked out by TPWD's pooled method and never stored; a route's
visible acres live with the route, by date; a count in progress is
ordinary rows; schema v7's number columns state their type; NFR-15
holds for census; and census reaches the report and the exports through
what exists. The owner then answered the design's questions:

- **O75:** census stays in "Log work". There is no Census screen, no
  row on Home and no tab. A count, an observation, another survey and a
  harvest record are logged, listed, opened, changed and deleted as
  every entry is.
- **O76:** the screen stays on during a count through the app's own
  Android code. No package.
- **O77:** the census year is the calendar year. A deer taken on Jan 3,
  2027 is in 2027.
- **O78:** a count may end after midnight. It belongs to the night it
  started; over 6 hours is advice.
- **O79:** a map feature ("at Stand 3") is where a deer was taken or
  seen in v0.7.0. No pin.
- **O80:** "Lactating" and an antler gross score are on the harvest
  record, both optional.
- **O81:** the species list as proposed. The owner reviews it on the
  phone.
- **O82:** a banner on Home and Entries while a count is in progress.
- **O83:** no herd line on Home in v0.7.0 (Q248). The herd figures show
  on each count's Entry screen and in the year's report.

No design question is open for the owner. This backlog asks the owner
nothing either: its questions (Q249 to Q260) are for the architect and
the main session, and each has an assumption the developers build on.
(Added 2026-12-16: Q263 asks the owner one thing during the phone
review, the observation form's order.)

**Story numbers.** S07-1 to S07-17 keep the design's numbers, so its
cross-references hold. S07-18 is S03-27, the Drive sharing spike, carried
from Sprint 3. S07-7 stays one story; where it would split is in its
notes ("If S07-7 is too large"). S07-19 stays reserved for that split,
so the stories added on 2026-12-14 for the developers' readings and QA's
observations are S07-20 to S07-22 ("Readings settled", at the end).
Those added on 2026-12-16 are S07-23 to S07-28 ("Readings settled
(analyst, round 2, 2026-12-16)", at the end).

**Where this plan departs from the design's section 9** (each is in
"Gaps and readings of the design", at the end):

- **6.6's validations go into S07-3** with the other pure rules, because
  S07-4's repositories call them (D11) and S07-4 comes before any form.
  6.6's advice is built with the story that shows it (S07-6, S07-8,
  S07-11, S07-12, S07-13), in one domain file.
- **TPWD's references go into `references.json` in S07-3**, so every
  later story's sourced advice can name them.
- **S07-7's counts table needs S07-5's species picker.** The design has
  S07-5 "built beside" S07-7; here S07-5's picker (AC6, AC7) lands
  before S07-7's counts table (AC5).
- **S07-7 proves the five ways to `/log/new` with a test-only map of
  kinds**, because the kinds those paths lead to (count, observation,
  harvest) are built later. S07-8, S07-10 and S07-11 each repeat the
  five paths with their own kind.
- **The test that the Entry screen and the report give the same
  numbers** is S07-13's (AC5), since the report comes after S07-12.
- **S07-17 can be built whenever a developer waits** (it is
  independent), not only last.

File references name a file and a search term, never a line number,
except where they quote the design. Names of new files are proposals;
the developer may choose others and says so in the handoff.

## Goal

The landowner logs spotlight counts, incidental observations, other
surveys and harvest records from "Log work", on the phone and offline: a
count is tallied at night in the truck, one tap a deer, with nothing lost
if the phone locks; a harvest is four taps. Each record is an ordinary
log entry, so it counts toward the plan, shows in Entries and on the map,
and goes in the year's report. The app works out acres per deer, bucks to
does and fawns per doe by TPWD's method, for each count and for the
season, shows them on the count's entry and prints them in the report's
new Census section, fills the PWD-888's census items, and exports census
counts and harvest records as CSV files. One schema change (v7: five new
tables, no existing table changed); no new package.

## What this plan covers

| Requirement or decision | Where |
| --- | --- |
| CEN-1: survey forms for spotlight counts, incidental observations, harvest records and a custom survey | S07-7 (the frame and "Other survey"), S07-8 (the count), S07-10 (observations), S07-11 (harvest) |
| CEN-3: a spotlight route is a line with its length and visible acres; each run records date, start and end time, observers, weather and counts by species and class | S07-6 (visible acres with the route), S07-20 (a stored date that isn't a real date replaced), S07-8 (the run), S07-9 (the tally), S07-16 (readings, optional); added 2026-12-16: S07-23 (the run's miles follow its route), S07-24 (a deleted route), S07-26 (the tally's undo bar) |
| CEN-4: acres per deer, bucks to does, fawns per doe, per run and for the season (by TPWD's pooled method, D60; requirements re-export, design 10.2) | S07-3 (the rules), S07-12 (on the count's entry), S07-13 (the report) |
| CEN-6: species, sex, age, weight, antler measurements, hunter, location and photo (and number, lactating and gross score, O80) | S07-1, S07-11; S07-28 (every measure in the report, added 2026-12-16) |
| CEN-7: a preloaded, editable species list | S07-2 (the file), S07-5 (the list and the picker), S07-21 (the picker's unlisted custom species) |
| CEN-8: saving a survey creates the census log entry, nothing entered twice (D57: the survey is the entry's detail row) | S07-1, S07-4, S07-7; S07-25 (a stored date range kept, added 2026-12-16) |
| RPT-2 section 5 (census in the report) | S07-13, S07-28 |
| RPT-4: entries, census counts and harvest records as CSV | S07-15 (the entries file is v0.6.0's) |
| RPT-9: the form filled in from the year's records | S07-14 |
| LOG-1: four taps for a basic record | S07-9 AC1 (three taps to the tally), S07-11 AC2 (four for a harvest) |
| LOG-2, LOG-14: the entry's places, photos and "Logged on site" | S07-4 AC1, S07-7, S07-10, S07-11 (no pin, O79) |
| LOG-5, LOG-7, PLN-11: progress, 3 of 7, unplanned work | Unchanged; S07-7 AC12 and S07-11 AC12 hold them for census entries |
| LOG-8: late entries | S07-7 AC12 |
| LOG-9: edits and deletes recorded | S07-4 AC12 |
| NFR-2: offline | Every app story: nothing in Sprint 7's app needs the network |
| NFR-3: lists stay fast | S07-4 AC7, S07-7 AC10, S07-10 AC6, S07-12 AC3, S07-27 (added 2026-12-16) |
| NFR-4: nothing lost if the app is killed | S07-4 AC5, S07-9 AC10 |
| NFR-5, NFR-10 (layout): 48 dp targets, 200% text | S07-5 AC8, S07-6 AC9, S07-7 AC11, S07-8 AC11, S07-9 AC8 |
| NFR-14: fields validate as typed; one field table | "Fields and their rules", S07-3 AC12 |
| NFR-15: rules advise, validations block | S07-3 AC12 (blocks), S07-6 AC6, S07-8 AC6, S07-11 AC9, S07-12 AC2, S07-13 AC9 (advice) |
| SYN-10: a backup restores (v0.6.0's backup into v0.7.0; v0.6.0 calls v0.7.0's newer, D56) | S07-1 AC11 |
| D57 | S07-1, S07-4, S07-7 |
| D58 | S07-1 AC2, S07-3 AC10 and AC11, S07-4 AC4 and AC5, S07-9 |
| D59 | S07-1, S07-2, S07-5, S07-11 AC5 |
| D60 | S07-3 AC5 to AC8, S07-12, S07-13 |
| D61 | S07-1 AC4, S07-3 AC1 to AC4, S07-6 |
| D62 | S07-9 |
| D63 (and v0.6.0 observation 3, for the new tables only) | S07-1 AC6 |
| D64 | S07-3 AC12, the advice criteria above |
| D65 | S07-13, S07-14, S07-15 |
| O75 (census in "Log work") | S07-7 to S07-12; no `features/census/` (S07-7 AC13) |
| O76 (the app's own keep-screen-on code) | S07-9 AC15 |
| O77 (the calendar year) | S07-3 AC5, S07-11 AC12, S07-12 AC6 |
| O78 (a count may end after midnight) | S07-3 AC9 and AC12, S07-8 AC4 |
| O79 (features for locations, no pin) | S07-10 AC2, S07-11 AC7 |
| O80 (lactating, gross score) | S07-1 AC3, S07-11 AC3 |
| O81 (the species list) | S07-2 AC4, "Release conditions" (the owner's review) |
| O82 (the count banner) | S07-9 AC11 to AC14 |
| O83 (no herd line on Home) | S07-12 AC3; "Out of scope for v0.7.0" |
| v0.6.0 observation 35 (tolerant reads of `documents.size_bytes`) | S07-17 |
| v0.6.0 observation 29 (the footers' assert) | S07-13 AC10 |
| v0.6.0 observation 27 (a test rule) | "The test rules", below |
| Release phases, Phase 0: the Drive sharing spike (O6) | S07-18 (doesn't hold v0.7.0) |

## Build order

Two developers, as in Sprint 6. Developer 1 has the data and the log
forms; Developer 2 has the species, the rules' screens on the map, and
the report. Each column is built top to bottom. S07-18 is built apart
(it touches no app file) and is listed after the table.

| Step | Developer 1: data, the log forms | Developer 2: species, rules, map, report | Why the pair can run side by side |
| --- | --- | --- | --- |
| 1 | S07-1 Schema v7 | S07-2 The species file; then S07-3 The census rules | S07-1 is alone in `database.dart`, the tables, the registry and `ids.dart`. S07-2 is a data file and `core/catalog/`. S07-3 is pure Dart in `core/domain/census/` and `references.json` |
| 2 | S07-4 Saving, deleting and restoring (its repositories first; the service's validations need S07-3 AC12 merged). If S07-3 isn't merged when the repositories are done, S07-17 meanwhile | S07-3 goes on | S07-4 needs S07-1 and S07-3 |
| 3 | S07-7 Census in "Log work" and on the entry screens (its counts table, AC5, after S07-5's picker) | S07-5 The species list (the picker first: AC6 and AC7); then S07-6 Routes and visible acres | S07-5 needs S07-2 and S07-4. S07-6 needs S07-3 and S07-4. S07-7 needs S07-3, S07-4 and S07-5's picker. S07-5 is `features/properties/` and `core/widgets/species_picker.dart`; S07-6 is `features/map/`; S07-7 is `features/log/` and `core/widgets/entry_tile.dart` |
| 4 | S07-8 The count's form | S07-21 The picker's unlisted custom species and S07-20 A measurement's unreadable date (added 2026-12-14, each about an hour); then S07-10 Observations | S07-21 needs S07-5; S07-20 needs S07-4 and S07-6; neither touches a Developer 1 file (S07-21 is `species_list.dart` and `species_picker.dart`; S07-20 is `MeasurementFields` and `measurement_editor.dart`). S07-8 and S07-10 both need S07-7. S07-8 needs S07-6 for "Add visible acres". They share `features/log/census/census_parts.dart` (one line each) and `core/domain/census/census_advice.dart`: whoever lands second rebases |
| 5 | S07-9 The tally | S07-11 Harvest records | S07-9 needs S07-8. S07-11 needs S07-7 and S07-5. They share `census_parts.dart` and `census_advice.dart` (as above) and `entry_tile.dart` (S07-9's chip, S07-11's line): whoever lands second rebases |
| 6 | S07-12 The herd figures on the count's entry | S07-13 Census in the report | S07-12 needs S07-8. S07-13 needs S07-8, S07-10 and S07-11 (the records exist), and S07-12 for AC5 only. They share `core/app/census_providers.dart` (S07-12's season provider, read by S07-13's test) |
| 6a (added 2026-12-16; before or beside step 7) | S07-8's fixes (D07-4, D07-5); then S07-25 (a stored range kept), S07-23 ("Counts as" follows the route), S07-24 (a deleted route's button) | S07-26 (the tally's undo bar); then S07-28 (the harvest's other measures in the report) once S07-12 and S07-13 are merged | Developer 1's are `entry_form_screen.dart` (S07-25 after D07-4's fix, which changes the same opened values; S07-23's `proposeAmount`), `count_part.dart` (S07-23, after D07-5's fix), `route_field.dart` and `count_view.dart` (S07-24). Developer 2's are `tally.dart` and `tally_screen.dart` (S07-26), and `census_section.dart` and `report_layout.dart` (S07-28). No file is shared between the columns. Step 7 may run beside this step, in either column: S07-28 shares S07-13's model with S07-14 and S07-15 but not their files |
| 7 | S07-15 The census and harvest CSVs | S07-14 The form's census items | Both need S07-13's model (AC1 to AC3). S07-15 is `core/domain/report/census_columns.dart`, `harvest_columns.dart`, the share sheet and the CSV export; S07-14 is `fill_rules.dart`, `form_file.dart` and `pwd_888.json` |
| 8 | S07-17 (if not done); then either takes S07-16 (optional, last) | | S07-16 needs S07-6, and comes after S07-20 (both touch `measurement_editor.dart`). S07-17 needs nothing |
| Any | S07-22 (test tidy-ups, added 2026-12-14) whenever a developer waits | | S07-22 needs nothing and touches no file under `lib/` |
| Any (added 2026-12-16) | S07-27 (lists keep their rows while census lines load) whenever a developer waits, after S07-12's merge | | S07-27 is `year_providers.dart`, `census_providers.dart` (after S07-12, which appends to it) and `feature_sheet.dart`'s `featureEntryRowsProvider` |

**S07-18** (the Drive sharing spike) is being built now, outside `app/`:
the prototype in `spikes/drive_sharing/` and a workflow that builds its
APK by hand. It waits for the owner's run with two Google accounts. It
shares no file with any other story.

**What depends on what** (complete):

- S07-1, S07-2, S07-3, S07-17 and S07-18 need nothing.
- S07-4 needs S07-1, and S07-3 for the validations (AC12) and the
  counts' differences (AC11).
- S07-5 needs S07-2 and S07-4 (`property_species`' repository).
- S07-6 needs S07-3 (rules 3 to 5) and S07-4 (`route_visibility`'s
  repository, `FeatureService.softDelete`).
- S07-7 needs S07-3 and S07-4; its AC5 needs S07-5 AC6 and AC7.
- S07-8 needs S07-7, and S07-6 for "Add visible acres" (AC6).
- S07-9 needs S07-8.
- S07-10 needs S07-7.
- S07-11 needs S07-7 and S07-5.
- S07-12 needs S07-8.
- S07-13 needs S07-8, S07-10 and S07-11; its AC5 needs S07-12.
- S07-14 needs S07-13 AC1 (the inputs).
- S07-15 needs S07-13 AC1 to AC3 (the model).
- S07-16 needs S07-6, and S07-20 if both are built (one editor).
- S07-20 needs S07-4 and S07-6. S07-21 needs S07-5. S07-22 needs
  nothing. (Added 2026-12-14.)
- S07-9's AC18 (added 2026-12-14) changes S07-4's `addTap`.
- (Added 2026-12-16.) S07-23 needs S07-8 with D07-5's fix. S07-24
  needs S07-8. S07-25 needs S07-7, and S07-8 with D07-4's fix. S07-26
  needs S07-9. S07-27 needs S07-7 and S07-12 (merged). S07-28 needs
  S07-13 (merged with S07-12). None of them needs another of them.

**Files each story touches** (paths under `app/` unless they start with
`docs/`, `spikes/` or `.github/`).

| Story | Files | Shared with |
| --- | --- | --- |
| S07-1 | `lib/core/data/tables/census_surveys.dart`, `census_counts.dart`, `harvest_records.dart`, `route_visibility.dart`, `property_species.dart` (new), `lib/core/data/database.dart` and its generated files, `drift_schemas/app_database/drift_schema_v7.json`, `lib/core/data/write/table_registry.dart`, `lib/core/domain/ids.dart`, `lib/core/domain/census/census_records.dart` (new: the rows as plain values), `lib/core/data/census_mappers.dart` (new), `test/drift/app_database/migration_v6_to_v7_test.dart` (new), `test/core/data/write/wire_names_test.dart`, the registry's test, the version pins in the existing migration and backup tests | — |
| S07-2 | `assets/catalog/species.json` (new), `pubspec.yaml` (only if the catalog folder isn't listed whole), `lib/core/domain/census/species.dart` (new: the file's types), `lib/core/catalog/species.dart` (new: the parser and its provider), `docs/catalog/species-review.md` (new) | — |
| S07-3 | `lib/core/domain/census/route_rules.dart`, `herd_figures.dart`, `count_lines.dart`, `census_kinds.dart`, `census_validation.dart`, `census_amount.dart`, `census_line.dart` (new), `assets/catalog/references.json` | — |
| S07-4 | `lib/core/data/repositories/census_survey_repository.dart`, `census_count_repository.dart`, `harvest_record_repository.dart`, `route_visibility_repository.dart`, `property_species_repository.dart` (new), `lib/core/data/census_service.dart` (new), `lib/core/data/entry_service.dart`, `lib/core/data/feature_service.dart`, `lib/core/data/providers.dart` (or wherever the services are provided) | — |
| S07-5 | `lib/features/properties/property_details_screen.dart`, `species_row.dart` and `species_screen.dart` (new), `lib/core/widgets/species_picker.dart` and `add_species_dialog.dart` (new), `lib/core/app/census_providers.dart` (new), `lib/core/app/app_routes.dart`, `lib/app.dart`, `test/support/surface_scan.dart` | `census_providers.dart`, `app_routes.dart` and `app.dart` with S07-6, S07-9, S07-12 |
| S07-6 | `lib/features/map/feature_sheet.dart` (`_Buttons`, the sheet's line), `visible_acres_screen.dart` and `measurement_editor.dart` (new), `lib/core/domain/census/census_advice.dart` (new), `lib/core/app/app_routes.dart`, `lib/app.dart`, `test/support/surface_scan.dart` | `census_advice.dart` with S07-8, S07-11, S07-12, S07-13, S07-16 |
| S07-7 | `lib/features/log/entry_form_screen.dart` (one place for a census part), `lib/features/log/entry_screen.dart` (one place for a census part; the delete dialog), `lib/features/log/census/` (new: `census_part.dart`, `census_parts.dart`, `counts_table.dart`, `other_survey_part.dart`, `kind_choice_sheet.dart`, `census_entry_view.dart`), `lib/core/widgets/entry_tile.dart`, `lib/core/app/census_providers.dart`, `lib/core/domain/photos/photo_messages.dart` (`deletedWithText`) or a census text beside it, `test/support/surface_scan.dart` | `census_parts.dart` with S07-8, S07-10, S07-11; `entry_tile.dart` with S07-9, S07-11; `entry_screen.dart` with S07-9 |
| S07-8 | `lib/features/log/census/count_part.dart`, `route_field.dart`, `weather_fields.dart`, `count_view.dart` (new), `census_parts.dart`, `lib/core/domain/census/census_advice.dart` | — |
| S07-9 | `lib/features/log/census/tally_screen.dart` (new), `count_part.dart` ("Start counting"), `lib/core/widgets/count_banner.dart` (new), `lib/core/widgets/entry_tile.dart` (the chip), `lib/features/home/home_screen.dart`, `lib/features/log/entries_screen.dart`, `lib/features/log/entry_screen.dart` ("Continue counting"), `lib/core/platform/screen_awake.dart` (new), `android/app/src/main/kotlin/com/wildlifeplantracker/app/MainActivity.kt`, `lib/core/data/repositories/local_settings_repository.dart` (`SettingKeys`), `lib/core/data/repositories/census_count_repository.dart` (`addTap`'s limit, AC18), `lib/core/app/census_providers.dart`, `lib/core/app/app_routes.dart`, `lib/app.dart`, `test/support/surface_scan.dart`, `test/core/layers_test.dart` only if the platform adapter needs a line | — |
| S07-10 | `lib/features/log/census/observation_part.dart`, `observation_view.dart` (new), `census_parts.dart` | — |
| S07-11 | `lib/features/log/census/harvest_part.dart`, `harvest_view.dart` (new), `census_parts.dart`, `lib/core/domain/census/measurements.dart` (new), `census_advice.dart`, `lib/core/widgets/entry_tile.dart` (via `census_line.dart`) | — |
| S07-12 | `lib/features/log/census/herd_figures_view.dart`, `season_view.dart` (new), `lib/core/app/census_providers.dart` (the season's provider), `census_advice.dart` | — |
| S07-13 | `lib/core/domain/report/report_inputs.dart`, `year_report.dart`, `report_layout.dart` (and observation 29's assert), `report_advice.dart`, `census_section.dart` (new), `lib/core/data/report_service.dart` (`readInputs`), the longest-value test | `report_advice.dart` with S07-14 |
| S07-14 | `lib/core/domain/report/fill_rules.dart` (or `census_fill_rules.dart`, new), `lib/core/catalog/form_file.dart`, `assets/forms/pwd_888.json` (`version` and six `fill` entries only), `report_advice.dart` | After S07-13 |
| S07-15 | `lib/core/domain/report/census_columns.dart`, `harvest_columns.dart` (new), `export_names.dart`, `lib/core/platform/share_sheet.dart`, `lib/features/reports/csv_export.dart`, `report_screen.dart` | — |
| S07-16 | `lib/features/map/visible_acres_screen.dart`, `readings_editor.dart` (new), `measurement_editor.dart`, `route_rules.dart` (the formula's steps), `census_advice.dart` | After S07-6 |
| S07-17 | `lib/core/data/repositories/document_repository.dart`, `plan_document_repository.dart`, `lib/core/data/mappers.dart` (`readStoredSizeBytes` moved there), their tests | — |
| S07-18 | `spikes/drive_sharing/` (new), `.github/workflows/drive-spike.yml` (new), `docs/design/drive-spike.md` (new). No file under `app/`, and `ci.yml` unchanged | — |
| S07-20 | `lib/core/data/repositories/route_visibility_repository.dart` (`MeasurementFields`), `lib/features/map/measurement_editor.dart`, their tests | `measurement_editor.dart` with S07-16 (S07-20 first) |
| S07-21 | `lib/core/domain/census/species_list.dart` (`moreSpecies`), `lib/core/widgets/species_picker.dart`, their tests | — |
| S07-22 | `test/support/import_rules.dart` (and the scan's test), `test/support/backup_support.dart`, `test/core/catalog/species_test.dart` (one comment), `form_session_qa_test.dart` (one test's name, AC4). No file under `lib/` | — |
| S07-23 | `lib/features/log/entry_form_screen.dart` (`proposeAmount`), `lib/features/log/census/count_part.dart`, `count_form_test.dart`, `count_part_qa_test.dart` (one test deleted) | `entry_form_screen.dart` with S07-25 (S07-25 first) |
| S07-24 | `lib/features/log/census/route_field.dart`, `count_view.dart`, maybe `lib/core/domain/census/census_advice.dart` or `count_runs.dart`, their tests, `count_view_qa_test.dart` (one test deleted) | — |
| S07-25 | `lib/features/log/entry_form_screen.dart` (`_openCensus`, `_setPart`, the opened values), its tests, `entry_form_screen_qa_test.dart` (one test deleted) | `entry_form_screen.dart` with S07-23 |
| S07-26 | `lib/core/domain/census/tally.dart`, `lib/features/log/census/tally_screen.dart`, their tests, `tally_screen_qa_test.dart` (three tests deleted) | — |
| S07-27 | `lib/core/app/year_providers.dart`, `lib/core/app/census_providers.dart`, `lib/features/map/feature_sheet.dart` (`featureEntryRowsProvider` only), their tests | `census_providers.dart` with S07-12 (S07-12 first) |
| S07-28 | `lib/core/domain/report/census_section.dart`, `report_layout.dart`, their tests and the longest-values test | After S07-13 |

**Every commit is safe.** A census kind is offered only once its part
is built: until S07-8, a "Spotlight counts" practice opens the Log work
form with the row, as for any census practice, and the row offers only
the kinds built (S07-7 AC1). Until S07-13, the report has no census
section and the census items fill as in v0.6.0. Until S07-15, "Export
CSV" shares the entries file alone.

**The schema change.** S07-1, first, is Sprint 7's only schema change
(D9), v6 to v7, through drift's `make-migrations` steps and generated
schema tests (O15). It creates the five tables and their indexes and
nothing else: no existing table changes, no row is rewritten, no id is
made. Anything a story finds it needs stored joins `_from6To7` before
S07-1 is merged; once S07-1 is merged, a stored change needs the
architect. `census.activeRun` is a local setting (S07-9), not a column.

**Stored names are permanent from v0.7.0** (D6, design risk 1). The
tables, columns and stored words in S07-1 and S07-2 are copied from
design 6.2 letter for letter; QA compares them with the design.

**S04-43's guard list.** Every story that adds a box, a sheet or a
screen (S07-5, S07-6, S07-7, S07-9, S07-16) adds it to
`test/support/surface_scan.dart` with a `shows` that names something only
the full surface has.

**What the new screens follow from the start** (design 6.1): a form
session (D42) with the discard question; a Save that gives the write path
what it opened with, so only what changed is written (D41); `WriteRefused`
for a refused write, read by its reason (D45); and after every wait, the
route check D48 will scan for (a pop, a push, a dialog or a message after
a wait needs its route to be the current one).

**The test rules** (CLAUDE.md, T1 to T4) hold for every story: tests are
filed by unit, no test imports a test (helpers in `test/support/`), an
"(as built)" test names its observation, and the full local run is the
committed shards, each named in the handoff with its count. **And one
more, from v0.6.0 observation 27:** a test that fails a watched
provider's read fails it with an `Exception`, never an `Error`, because
Riverpod 3's default retry passes over an `Error`, so a test with one
can't see whether the code turned the retry off. Drift's failures are
exceptions (`SqliteException`).

**Dates in tests** (carried from `sprint-06.md`). A test that expects a
calendar date derives it from its clock in the local zone
(`test/support/test_dates.dart`), or builds its clock as a local time;
the developer runs the story's changed date tests once with
`TZ=Australia/Sydney` and names that run in the handoff. A test about a
stored moment's local date uses a moment near midnight, on the side
where its UTC and local dates differ. Added for Sprint 7: **a count that
crosses midnight** (start 10:40 PM, end 12:50 AM) is tested in both
zones, and the run's date is the local date it started.

**Main session's edits** (not this backlog's): CLAUDE.md's layout gains
`core/domain/census/` (census records and rules) and
`core/platform/screen_awake.dart` (the tally's screen adapter), and says
`features/log` holds the census forms and the tally, with no
`features/census` (O75); `species.json` is already listed; no stack row
changes (design 9, "Also for the analyst"). S03-27 in `sprint-03.md`
may gain a line "Carried to Sprint 7 as S07-18". And the release notes
("For the release notes").

## Fields and their rules (NFR-14)

Design 6.6's first table, with each field's error. Each is checked as
the user types, shown under the field, and checked again by the
repository (D11), which refuses with `WriteRefused` and the reason
`invalid` (D45). Nothing else blocks a save (D64): every other rule is
advice. "Existing" marks a message the app already has.

| Field | Where | Rule | Error under the field |
| --- | --- | --- | --- |
| Date | Every census form (S07-7) | Required; a real date; not in the future (the entry's rule) | "Date can't be in the future" (existing, `futureDateMessage`) |
| Start time, End time | Count (S07-8) | Each a time of day, or empty. An end earlier than the start is not an error: the count ended after midnight (O78) | — (chosen with the time picker) |
| A count (a cell of the counts table; "Set the count") | S07-7, S07-9 | A whole number, 0 to 9,999. An empty cell is 0 | "Enter a whole number from 0 to 9,999" |
| Survey name | Other survey (S07-7) | Required; 100 characters at most | "Enter a survey name"; "Use 100 characters or fewer" (existing pattern, `tooLongMessage`) |
| Observers, Hunter | S07-7, S07-8, S07-10, S07-11 | 100 characters at most (`maxPerformedByLength`) | "Use 100 characters or fewer" (existing) |
| Notes | Every census form | 2,000 characters at most (`maxNotesLength`) | "Use 2,000 characters or fewer" (existing) |
| Temperature (°F) | Count (S07-8) | A whole number, -60 to 140 | "Enter a whole number from -60 to 140" |
| Wind (mph) | Count | A whole number, 0 to 200 | "Enter a whole number from 0 to 200" |
| Cloud cover (%) | Count | A whole number, 0 to 100 | "Enter a whole number from 0 to 100" |
| Weather notes | Count | 200 characters at most | "Use 200 characters or fewer" (existing pattern) |
| Species | Harvest (S07-11) | Required | "Choose a species" |
| Number harvested | Harvest | A whole number, 1 to 999 | "Enter a whole number from 1 to 999" |
| Age (years) | Harvest | 0 to 40, at most one decimal (Q258) | "Enter a number from 0 to 40"; "Use at most 1 decimal place" |
| Weight (lb) | Harvest | Over 0, up to 3,000, at most one decimal | "Enter a weight greater than 0"; "Use 3,000 or less" (existing pattern, `tooLargeMessage`); "Use at most 1 decimal place" |
| Antler points, left and right | Harvest | A whole number, 0 to 50 | "Enter a whole number from 0 to 50" |
| Inside spread, main beams, base circumferences (in) | Harvest | 0 to 99.9, at most three decimals (eighths) | "Enter a number from 0 to 99.9"; "Use at most 3 decimal places" |
| Gross score (in) | Harvest | 0 to 500, at most three decimals (Q258) | "Enter a number from 0 to 500"; "Use at most 3 decimal places" |
| Visible acres | Measurement (S07-6) | Over 0, up to 999,999, at most two decimals. Required in the editor while the measurement has no readings: empty says "Enter acres greater than 0" (analyst, 2026-12-14, S07-6's reading 5; the rule itself, S07-3 AC12, takes empty as valid) | "Enter acres greater than 0"; "Use 999,999 or less"; "Use at most 2 decimal places" (existing, `tooManyDecimalsMessage`) |
| A visibility reading, left or right | Readings (S07-16) | A whole number of yards, 0 to 999 | "Enter a whole number from 0 to 999" |
| Miles driven | Measurement (S07-6) | Over 0, up to 999, at most two decimals | "Enter miles greater than 0"; "Use 999 or less"; "Use at most 2 decimal places" |
| In effect from (a measurement's date) | Measurement (S07-6) | A real date, not in the future; or "From the beginning". Chosen with the date picker, which offers no day after today, so the error is the repository's check (S07-4) and no form shows it (analyst, 2026-12-14, S07-6's reading 5). A stored date that isn't a real date is kept as stored until it is replaced (S07-20) | "Date can't be in the future" (existing) |
| A custom species' name | "Add a species" (S07-5) | Required; 60 characters at most | "Enter a name" (existing); "Use 60 characters or fewer" |

A survey with no counts saves: zero deer is a result (design 6.6).
Numbers are read as the app reads them today (`readDecimal`: commas
allowed, no exponent). A whole-number field refuses "12.0"'s decimal
point as "Enter a whole number from …".

**Added by the architect on 2026-12-12 (no question asked it; found
while answering Q258).** `readDecimal` takes no sign
(`core/domain/number_input.dart`: "-3" is not a number), and
Temperature's range starts at -60. So Temperature's reader, alone, also
takes one "-" in front: "-5" is valid, "-0" is 0, and its field asks for
a keyboard with a minus key. Every other field still refuses a sign.
S07-3 AC12 tests it at -60 and -61.

## Texts and labels

New texts used by these stories; the stories quote them exactly.
"Design 6.1" and so on name the section that gives a text; "Analyst"
marks the analyst's wording where the design gives none; "File" marks a
text that comes from `species.json` (S07-2) and can change without a
code change. Following O67's pattern, the owner reviews them on the
phone before v0.7.0 ships; any one can still change, and nothing stored
depends on any text. Dates are shown as "Dec 12, 2026" (`formatDate`),
times of day as "9:42 PM", lengths of time as "2 h 10 min" or "45 min".
Names, numbers and years are examples. A sentence ends with a period; a
label, a button or a field's error doesn't.

**Log work and the census forms (S07-7, S07-8, S07-10, S07-11)**

| Where | Text | Source |
| --- | --- | --- |
| The row at the top of the Log work form (rule 2) | "Add counts or a harvest record" | Design 6.1 |
| The choice it opens: title and options, with "Cancel" | Title "Add counts or a harvest record"; "Spotlight count", "Observation", "Other survey", "Harvest record" (only the kinds built, S07-7 AC4) | Design 6.1 (options); Analyst (the title repeats the row) |
| "Performed by" on a census form | "Observers" (a count, an observation, another survey); "Hunter" (a harvest record) | Design 6.1 |
| "Location on map" on a count | "Route" | Design 6.1 |
| The route picker's rows (S07-8 AC3) | "North Loop · 7.70 miles · 420.00 visible acres"; with no measurement on the count's date, "North Loop · 7.70 miles · No visible acres"; a route not on the map on that date isn't listed; the first row "No route" | Analyst (design 6.1's content) |
| The fold for the entry's own fields | "More details" | Design 6.1 |
| The amount, under "More details" | "Counts as", with the practice's unit after the number as the Amount field shows it today | Design 6.4 |
| Another survey's name | "Survey name" | Design 6.1 |
| The counts table: heading, column labels, add a species | "Counts"; each species' class labels from the file (below); "Count another species" | Analyst; File |
| A count's times | "Start time", "End time"; under the end time when it is earlier than the start, "Ends after midnight" | Analyst |
| A count's weather | Heading "Weather"; "Temperature (°F)", "Wind (mph)", "Wind direction", "Cloud cover (%)", "Weather notes" | Analyst (the CSV's headers, design 6.8) |
| Wind direction's choices | "N", "NE", "E", "SE", "S", "SW", "W", "NW", "Calm", "Variable" | Design 6.8 (Q254) |
| TPWD's two counting rules, above "Start counting", as sourced advice (Appendix L) | "TPWD: count a group as Unidentified unless every deer in it can be identified." and "TPWD: don't count deer more than 250 yards from the vehicle." | Analyst (design 5's quotes) |
| An observation's place | "Observed from": "Feeder", "Food plot", "Blind", "Vehicle", "Other" | Design 6.1 |
| A harvest record's quick fields | "Species", the sex chips (the species' labels for its adult male and female: "Buck" and "Doe", "Gobbler" and "Hen", "Boar" and "Sow"; otherwise "Male" and "Female"), "Date", "Take photo", "Save" | Design 6.1; Analyst (the chips' labels) |
| A harvest record's "More details" | "Age (years)"; "Age class": "Juvenile", "Adult"; "Weight (lb)"; "Weight type": "Field dressed", "Live"; "Antler points, left", "Antler points, right", "Inside spread (in)", "Main beam, left (in)", "Main beam, right (in)", "Base circumference, left (in)", "Base circumference, right (in)", "Gross score (in)"; "Lactating": "Yes", "No" (neither chosen is not recorded); "Number harvested"; "Hunter"; "Location on map"; "Notes"; "Counts as" | Design 6.1, 6.8 (the CSV's words); Analyst (the field labels' forms) |
| "What was done" proposed for unplanned census work, when it is empty | "Spotlight count", "Incidental observation", "Census survey", "Harvest record" | Design 6.4 |
| A refused or failed Save of a census form | "The entry couldn't be saved." | Existing |
| A count's times' clear buttons (tooltips) | "Clear start time", "Clear end time" | Developer (S07-8's reading 7), accepted 2026-12-16 |
| "Wind direction" with nothing recorded | "None" (as "Location on map" says it) | Developer (S07-8's reading 7), accepted 2026-12-16 |
| The route picker's title, and a line with no miles on the count's date | "Route"; "North Loop · No visible acres" | Developer (S07-8's reading 7, QA round 5), accepted 2026-12-16 |

**The entry screens (S07-7 to S07-12)**

| Where | Text | Source |
| --- | --- | --- |
| The census part's heading on the Entry screen | "Spotlight count", "Observation", "Other survey", "Harvest record"; a method this build doesn't know, "Other survey" | Analyst (the row's words); design 6.2 |
| A count's time | "9:42 PM to 11:52 PM (2 h 10 min)"; after midnight, "10:40 PM to 12:50 AM (2 h 10 min)"; with only a start, "Started 9:42 PM" | Analyst |
| A count's route | "North Loop · 7.70 miles"; with none, "No route" | Analyst |
| A count's weather line | "72 °F · Wind 8 mph S · Cloud cover 20%", each part left out with its " · " when not recorded; the weather notes under it | Analyst |
| The counts, one line a species, most first | "White-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified (90)"; a species with one class, "Songbirds: 12"; a species this build doesn't know, "Unknown species: 3"; a class it doesn't know adds ", 2 other" | Analyst (design 6.2's "Unknown species" and "Other") |
| No counts on a survey | "Nothing counted" | Analyst |
| An observation's place | "Observed from: Feeder"; a stored word this build doesn't know, shown as stored ("Observed from: treeStand") | Analyst; design 6.2 |
| A harvest record's lines | "White-tailed deer · Buck"; "Age: 3.5 years · Adult"; "Weight: 142 lb, field dressed"; "Antler points: 4 left, 4 right"; "Inside spread: 16.25 in" and each measure on its own line with its CSV header's words; "Gross score: 142.625 in"; "Lactating: Yes"; "Number harvested: 12"; a measure this build doesn't know, its key and value as stored ("beard_length_in: 10.5") | Analyst (design 6.2: unknown keys shown as they are) |
| The entry tile's census line (count, observation, other survey) | "90 white-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified", then "; 2 feral hogs; 1 coyote" for the other species, most first; nothing counted, "Nothing counted" | Design 6.1 (its "90 deer" is read as the species' plural from the file, Q252) |
| The entry tile's census line (harvest) | "White-tailed deer · Buck · 3.5 years · 142 lb"; more than one, "12 mourning doves"; a part not recorded is left out with its " · " | Analyst |
| The tile's chip, and the Entry screen's first button, for the count in progress | "In progress"; "Continue counting" | Design 6.1 |
| "Delete entry"'s dialog, after "It will no longer count toward 2026 progress." | For a survey: "Its counts are deleted with it." or, with photos or documents, "Its counts and 2 photos are deleted with it." For a harvest record: "Its harvest details are deleted with it." or "Its harvest details and 1 photo are deleted with it." The gallery sentence follows as today | Analyst (the pattern of `deletedWithText`) |
| A count's time with only an end; lengths of whole hours or none | "Ended 11:52 PM"; "7 h"; "0 min" | Developer (S07-8's reading 7), accepted 2026-12-16 |
| The weather line's two words that aren't compass points | "Wind calm", "Wind 6 mph variable" (the form's choices read "Calm" and "Variable") | Developer (S07-8's reading 7), accepted 2026-12-16 |
| A count's route since deleted | "North Loop (deleted)", which opens nothing | As built (S07-8 AC7, QA round 5), accepted 2026-12-16 |
| "Performed by" and "Amount" on a census entry's Entry screen | Unchanged: "Observers" and "Counts as" are the census form's words only | Developer (S07-7's reading 9), accepted 2026-12-16; for the owner's text review |

**Starting, tallying and finishing a count (S07-9)**

| Where | Text | Source |
| --- | --- | --- |
| The count's form | "Start counting" | Design 6.1 |
| The banner on Home, Entries and a new count's form | "Count in progress · North Loop · started 9:42 PM", button "Continue"; with no route, "Count in progress · started 9:42 PM"; on another property, its name first: "Count in progress · Home Ranch · North Loop · started 9:42 PM"; started on an earlier day than today, "started Aug 12, 9:42 PM" | Design 6.1; Analyst (the variants) |
| The tally's top line | "North Loop · 1 h 12 min · 47 white-tailed deer" (the route, the time since the start, the total of the four buttons with the main species' plural, Q252); with no route, "1 h 12 min · 47 white-tailed deer" | Analyst (design 6.1's content) |
| The four buttons | The main species' labels with their counts: "Buck 14", "Doe 36", "Fawn 22", "Unidentified 18" | File; design 6.1 |
| The undo bar | "Doe · 12 · Undo" (the class, the count after the tap, the button); after "Set the count", the bar no longer names a tap of the pair set (S07-26) | Design 6.1 |
| Other species | Chips "Feral hog 2", "Coyote 1"; the last chip "+" with the tooltip "Count another species" | Design 6.1; Analyst (the tooltip) |
| A long press on a button or chip | Title "Set the count"; the field labeled with the class ("Doe") or the species ("Feral hog"); buttons "Cancel", "Set" | Design 6.1 (title); Analyst |
| "Finish" | Button "Finish"; dialog title "Finish this count?", text "The end time is saved as 11:52 PM. You can add the weather and notes next.", buttons "Keep counting", "Finish" | Design 6.1 (button); Analyst |
| A tap whose write fails | "That tap couldn't be saved." (the number steps back) | Analyst |
| A failed "Set the count" or "Finish" | "The count couldn't be saved." | Analyst |
| The tally's title | "Spotlight count" (the kind's label) | Developer (S07-9's reading 1), accepted 2026-12-16 |
| A failed "Undo" | "The count couldn't be saved." (the number comes back) | Developer (S07-9's reading 3), accepted 2026-12-16 |
| The undo bar after a chip's tap | "Feral hog · 6 · Undo" (the species, the chip's number after the tap) | Analyst, 2026-12-16 (S07-26; QA's observation 21) |

**The herd figures (S07-12)**

| Where | Text | Source |
| --- | --- | --- |
| The count's own figures: heading | "Herd figures" | Analyst |
| The route line | "North Loop · 7.70 miles · 420.00 visible acres" | Analyst (design 6.1's content) |
| Where the acres come from | "From 78 visibility readings, measured Jul 20, 2026"; "Entered, in effect from the beginning"; "Entered, in effect from Sep 1, 2026" | Design 6.7 |
| Each deer species counted, as a subheading | "White-tailed deer" (the file's name) | File |
| The three figures | "Acres per deer: 15.00"; "Bucks to does: 1 : 2.57 (14 bucks, 36 does)"; "Fawns per doe: 0.61" | Design 6.3 (the figures' forms); Analyst (the labels) |
| An absent figure, with its reason | "Acres per deer: No deer counted"; "Acres per deer: No visible acres for this route"; "Acres per deer: No route"; "Bucks to does: 3 bucks, 0 does"; "Fawns per doe: No does identified" | Design 6.3 |
| The season's heading | "2026 season · 3 counts · 23.10 miles" | Design 6.1 (with the miles, analyst) |
| Acres per deer from some of the counts | "Acres per deer: 14.00 (from 1 of 2 counts)" | Design 6.3 |
| The ratios with daylight observations | "With daylight observations: bucks to does 1 : 2.40; 0.58 fawns per doe" | Analyst |
| Last year, when it has any spotlight counts | "2025 season · 2 counts: 15.10 acres per deer; bucks to does 1 : 2.80; 0.55 fawns per doe", an absent figure left out with its "; " | Analyst (the pattern of `censusSummary`) |
| Readings in effect from the beginning | "From 78 visibility readings, in effect from the beginning" | Developers (S07-12's reading 2, S07-13's reading 3), accepted 2026-12-16 |
| The route line of a count naming several lines | "No route" | Developer (S07-12's reading 1), accepted 2026-12-16 |
| The season's heading with one count, and with no miles | "2026 season · 1 count · 7.70 miles"; "2026 season · 1 count" | Developer (S07-12's reading 10), accepted 2026-12-16 |
| Last year with none of the three figures | "2025 season · 2 counts" | Developer (S07-12's reading 9), accepted 2026-12-16 |
| The daylight line without a ratio of bucks to does | "With daylight observations: 3 bucks, 0 does", fawns per doe left out with no does | Developers (S07-12's reading 9, S07-13's reading 4), accepted 2026-12-16 |
| The season can't be read | "The herd figures couldn't be loaded." | Developer (S07-12's reading 10), accepted 2026-12-16 |

**Advice (design 6.6)**

Each is an `Advice` (`core/domain/advice.dart`). "Sourced" cites the
reference named, added to `references.json` by S07-3 (Q257 names their
ids); "Recommendation" shows the label and its reason; "Note" is the
text alone. None stops a save (D64).

| Case | Text | Kind | Story |
| --- | --- | --- | --- |
| The year has a spotlight run, fewer than 3 runs and under 15.00 miles | "1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed miles, each year." / "2 of 3 counts. …" | Sourced, Appendix A ("Spotlight Counts") | S07-12, S07-13 |
| A run with no route, or a route with no measurement on its date | "Acres per deer needs the route's visible acres.", with the button "Add visible acres" when the run has one route | Sourced, Appendix L | S07-8 |
| Several lines linked to a run | "This count names two routes. Remove one." (with three or more, "This count names 3 routes. Remove all but one.") | Recommendation | S07-8 |
| Two live runs, same route, same date | "Two counts of North Loop on Aug 12. If they are one count, delete one: each adds its acres." | Recommendation | S07-8, S07-12, S07-13 |
| A reading over 250 yards | "TPWD: readings go no farther than 250 yards from the road." | Sourced, Appendix L | S07-16 |
| The map's line and the measurement's miles differ by more than 0.10 mile | "The map's line is 7.42 miles; this measurement says 8.40." | Recommendation (O18) | S07-6 |
| The route's latest shape is dated after its latest measurement | "The route changed on Jun 1, 2027, after its visible acres were measured. Measure again." | Recommendation, based on Appendix L | S07-6, S07-8 |
| Fewer than 100 deer identified in the season's ratios (analyst, 2026-12-16: the year's spotlight counts and observations counted together, as Appendix M combines them, on the screen and in the report alike; S07-12 AC2, S07-13 AC9) | "72 deer identified. TPWD recommends at least 100 for the ratios." (Q252, answered 2026-12-12: one for each deer species, with its own word: "72 white-tailed deer identified. …") | Sourced, Appendix M | S07-12, S07-13 |
| Beside every acres per deer figure | "TPWD: spotlight counts aren't a reliable way to estimate deer density on small acreages." | Sourced, the guidelines ("Census"); shown beside the figure, not in the advice list | S07-12, S07-13 |
| A run's wind over 20 mph, or cloud cover over 50% | "Wind 25 mph. TPWD: winds under 20 mph." / "Cloud cover 80%. TPWD: under 50%." | Sourced, "Deer Census Techniques" | S07-8 (may be cut, "Release conditions") |
| A run longer than 6 hours | "This count ran 9 h 40 min. Check the times." | Recommendation | S07-8 |
| A deer's harvest record without its age, its weight, or (a buck) its antler data | "TPWD asks for the age, weight and antler data of every deer harvested." | Sourced, Appendix A ("Harvest Data Collection") | S07-11, S07-13 (the report counts them: "3 deer harvested without age, weight or antler data.") |
| The year has deer census work of only one or two of the three methods | "For deer, TPWD asks for spotlight counts, daylight or incidental observations, and harvest data together." | Sourced, Appendix A's note | S07-12, S07-13 |
| Two species with one name (S07-5 AC4) | "Another species is already called Coyote." | Recommendation | S07-5 |
| The entry's existing advice: unplanned work, a year the plan doesn't cover, a retired practice | As today | As today | S07-7 |

**Routes and visible acres (S07-6, S07-16)**

| Where | Text | Source |
| --- | --- | --- |
| A route's sheet line | "420.00 visible acres, from the beginning"; "380.00 visible acres, from Sep 1, 2026"; "Visible acres not measured yet" | Design 6.1 (the dated form is the analyst's) |
| The sheet's button, and the screen's title | "Visible acres" | Design 6.1 |
| The screen's line under the route's name | "The map's line is 7.42 miles." | Design 6.6 (its first half) |
| A measurement's row | "From Sep 1, 2026 · 380.00 visible acres", "From the beginning · 420.00 visible acres"; then "8.40 miles driven" when recorded, and "From 78 visibility readings" for a measurement from readings; the row in effect today carries the chip "In effect now". A stored date that isn't a real date shows as stored, never as "the beginning": "From 2026-02-30 · 400.00 visible acres", and the sheet's line "400.00 visible acres, from 2026-02-30" (analyst, 2026-12-14, S07-6's reading 8) | Analyst |
| No measurement yet | "No visible acres yet. Add the route's measurement to work out acres per deer." | Analyst |
| The button | "Add a measurement" | Design 6.1 |
| The editor | Title "Add a measurement" or "Edit measurement"; "In effect from", with the switch "From the beginning"; "Visible acres"; "Miles driven"; "Notes"; "Save"; "Delete measurement" | Analyst |
| Choosing how (S07-16) | "Enter visible acres", "Enter visibility readings" | Analyst |
| The readings (S07-16) | "Stop 0 (start)", "Stop 1", …; "Left (yd)", "Right (yd)"; "Add a stop"; the working "4,744 yards over 78 readings = 60.82 yards average", "60.82 × 7.70 miles × 1,760 ÷ 4,840 = 170.30 visible acres" | Analyst (design 6.3's formula) |
| Deleting a measurement | Title "Delete this measurement?"; "Counts from Sep 1, 2026 will use the measurement before it, if there is one."; for the one from the beginning, "Counts before the next measurement will have no visible acres."; buttons "Cancel", "Delete" | Analyst |
| A refused or failed write | "The measurement couldn't be saved." / "The measurement couldn't be deleted." | Analyst |
| The screen for a route since deleted | "This feature was deleted." | Analyst (the pattern of "This entry was deleted.") |
| The sheet, the "Visible acres" screen or the editor when the route or its measurements can't be read | "This feature couldn't be loaded." | Existing (the sheet's own); added here 2026-12-14 (S07-6's reading 6) |
| The editor of a measurement deleted meanwhile (on another phone, or before a link to it is opened) | "This measurement was deleted." | Analyst (the pattern of "This entry was deleted."); added 2026-12-14 (S07-6's reading 6) |

**Species (S07-2, S07-5)**

| Where | Text | Source |
| --- | --- | --- |
| Property details' row, after "Map icons" | "Species", with "6 listed" (one: "1 listed") | Design 6.1 |
| The screen's title, and its two parts | "Species"; "Shown in pickers"; "Not shown" | Design 6.1 (title); Analyst |
| The screen's button, and its box | "Add a species"; title "Add a species" (editing: "Edit species"); "Name", "Kind"; buttons "Cancel", "Add" (editing: "Save") | Design 6.1; Analyst |
| A kind (a group of the file) | "Deer", "Other hoofed animals", "Feral hogs", "Turkeys", "Game birds", "Waterfowl", "Predators", "Small game", "Nongame", "Other" | Analyst, in the file (Q251) |
| The picker | Title "Species"; the listed species; "More species" (a fold); "Add a species" | Design 6.1 |
| Class labels, by label set | `deer`: "Buck", "Doe", "Fawn", "Unidentified"; `turkey`: "Gobbler", "Hen", "Poult", "Unidentified"; `hog`: "Boar", "Sow", "Piglet", "Unidentified"; `sexed`: "Male", "Female", "Young", "Unidentified"; `aged`: "Adult", "Young", "Unidentified"; `count`: "Count". Each with its plural: "bucks", "does", "fawns", "unidentified"; "gobblers", "hens", "poults"; "boars", "sows", "piglets"; "males", "females", "young"; "adults", "young" | Design 6.2; File (the plurals, Q251) |
| Species names and plurals | As S07-2 AC4 lists them | File; design 6.2 |
| A species key this build doesn't know | "Unknown species" | Design 6.2 |
| A class key this build doesn't know | "Other" | Design 6.2 |
| The file can't be loaded: on the "Species" screen, in the picker and on Property details' "Species" row (the row: analyst, 2026-12-14, S07-5's reading 5) | "The species list couldn't be loaded." | Analyst (the pattern of "The annual report form couldn't be loaded.") |
| A refused or failed write | "The species list couldn't be saved." | Analyst |

**The report, the form and the CSVs (S07-13 to S07-15)**

| Where | Text | Source |
| --- | --- | --- |
| The section's title and bookmark | "Census" | Design 6.7 |
| Its parts | "Spotlight counts", "Incidental observations", "Other surveys", "Harvest records" | Design 6.7 |
| A route's line in the report | "North Loop · 7.70 miles · 420.00 visible acres", then "From 78 visibility readings, measured Jul 20, 2026" or "Entered, in effect from the beginning" | Design 6.7 |
| The runs' table headers | "Date", "Time", "Bucks", "Does", "Fawns", "Unidentified", "Total", "Acres per deer" (the species' plural labels, capitalized, for the class columns) | Analyst |
| The season's rows | "Season", then "2025 season" when last year has any spotlight counts | Analyst ("compared with last year", RPT-2) |
| The observations' table headers | "Date", "Observed from", "Species", the class labels, "Total" | Analyst |
| Other surveys | "Aug 3, 2026 · Stand count at the north feeder", then the counts' lines as on the Entry screen | Analyst |
| The harvest table's headers | "Date", "Species", "Number", "Sex", "Age", "Weight", "Points", "Spread", "Hunter" | Design 6.7 (the columns); Analyst (the words) |
| The harvest totals | "Totals: 4 white-tailed deer (1 buck, 3 does); 12 mourning doves" | Analyst |
| A census entry's line in "Work by activity" | Ends "See Census." | Design 6.7 |
| `censusSummary` on the form | "3 counts, 23.10 miles, 1,260.00 visible acres, 90 deer: 14.00 acres per deer; bucks to does 1 : 2.57; 0.61 fawns per doe. See Census."; "14 observations, 96 deer identified: bucks to does 1 : 2.40; 0.58 fawns per doe. See Census."; "6 records: 4 white-tailed deer (1 buck, 3 does), 12 mourning doves. See Census." With no census record behind the item, `workSummary`'s sentence. (Q252, answered 2026-12-12: "90 deer" and "96 deer identified" take the species' own word, "90 white-tailed deer", and a second deer species counted has its own part with its own figures; the analyst words that case) | Design 6.7 (the acres with two decimals, as everywhere, and the observations' sentence completed, analyst) |
| `censusSpecies`, `routeLength`, `routeVisibility` | "White-tailed deer, Feral hog"; "7.70 miles"; "420.00 visible acres"; with several routes, each by name: "North Loop 7.70 miles; Creek Road 4.10 miles" | Design 6.7 (the several-routes form is the analyst's) |
| A copied answer that differs from the app's value | "Copied from 2026: "7.7 miles". This year's counts give "8.10 miles"." | Design 6.7 |
| The files | "2026 census counts - Home Ranch.csv", "2026 harvest records - Home Ranch.csv" | Design 6.8 |
| The CSVs' headers and fixed words | As design 6.8, letter for letter (S07-15 AC1 and AC2) | Design 6.8 |
| The CSV files written but not shared | "The CSV files couldn't be shared." (plural when more than one file was offered) | Analyst (the pattern of "The CSV file couldn't be shared.") |
| A run's "Time" cell | "9:42 PM to 11:52 PM"; "9:42 PM" with only a start; "to 11:52 PM" with only an end; empty on the "Season" and "2025 season" rows | Developer (S07-13's reading 1), accepted 2026-12-16 |
| Each count's lines under the runs' tables | "Aug 12, 2026 · North Loop" ("No route"; several, "North Loop, Creek Road"); "Observers: …"; "Weather: …" (the Entry screen's line); "Weather notes: …"; "Other species: 2 feral hogs; 1 coyote"; then the notes | Developer (S07-13's reading 2), accepted 2026-12-16 |
| An observation's own line, and the daylight ratios | "Aug 3, 2026 · Observed from: Feeder"; the species' name, then "With daylight observations: …" | Developer (S07-13's reading 4), accepted 2026-12-16 |
| Another survey with no name | "Aug 5, 2026 · Other survey" | Developer (S07-13's reading 5), accepted 2026-12-16 |
| The harvest table's cells, and a record's own line | "3.5 years" (else the age class, "Adult"); "142 lb, field dressed"; "4 left, 5 right"; "16.25 in"; a record's notes under "Jan 10, 2026 · White-tailed deer" | Developer (S07-13's reading 6), accepted 2026-12-16 |
| The harvest's measures not in the table (S07-28) | "Main beam, left: 18.5 in · Main beam, right: 18.25 in · Base circumference, left: 4.5 in · Base circumference, right: 4.625 in · Gross score: 142.625 in"; "Lactating: Yes"; words and keys this build doesn't know as the Entry screen shows them | Analyst, 2026-12-16 (the Entry screen's words, S07-11 AC8) |
| The section's fifth part, and a piece of advice | Heading "Advice"; the advice's text ("Recommendation: …" for a Recommendation), then "Source: <title> (<address>)" or "Based on: <title> (<address>)" | Developer (S07-13's reading 7), accepted 2026-12-16 |

## Stories

In build order by column: Developer 1's S07-1, S07-4, S07-7, S07-8,
S07-9, S07-12, S07-15, S07-17; Developer 2's S07-2, S07-3, S07-5, S07-6,
S07-21, S07-20, S07-10, S07-11, S07-13, S07-14; S07-16 (optional) last,
by either; S07-22 by either, whenever one waits. S07-18 apart. They are
listed here by number (S07-19 is reserved for S07-7's split).

### S07-1 Schema v7: the five census tables

Status: Done (QA round 2, 2026-12-13: AC1 to AC11 pass, AC12 Needs device on the owner's list, no defect; `docs/qa/sprint-07-report.md`)
Traces: CEN-1, CEN-3, CEN-6, CEN-7, CEN-8, SYN-10, D1, D3, D5, D6, D8, D9, D14, D16, D17, D56, D57, D58, D59, D61, D63, O15, O80; design 6.2, 6.9; v0.6.0 observation 3 (new tables only)

Plumbing; nothing a user sees changes. Sprint 7's one schema change
(D9), built whole in one story. Every table, column and stored word is
permanent from v0.7.0 (D6): copied from design 6.2 letter for letter.

**Acceptance criteria**

1. Given schema v7, then `census_surveys` has the common columns
   (`id`, `created_at`, `created_by`, `updated_at`, `updated_by`,
   `deleted_at`), `property_id` (TEXT NOT NULL, foreign key to
   `properties`), `log_entry_id` (TEXT NOT NULL, foreign key to
   `log_entries`), `method` (TEXT NOT NULL, CHECK not blank, no list
   CHECK), `method_name` (TEXT NULL), `start_minute` and `end_minute`
   (INTEGER NULL), `observed_from` (TEXT NULL, no list CHECK),
   `temperature_f` and `wind_mph` (INTEGER NULL), `wind_direction` (TEXT
   NULL, no list CHECK), `cloud_cover_pct` (INTEGER NULL) and
   `weather_notes` (TEXT NULL); with the indexes on `log_entry_id` and on
   `property_id`, and no UNIQUE. [unit]
2. Given schema v7, then `census_counts` has the common columns,
   `property_id` (TEXT NOT NULL, foreign key to `properties`),
   `survey_id` (TEXT NOT NULL, foreign key to `census_surveys`),
   `species_key` and `class_key` (TEXT NOT NULL, CHECK not blank, no list
   CHECK) and `count` (INTEGER NOT NULL); with the index on `survey_id`
   and no UNIQUE. [unit]
3. Given schema v7, then `harvest_records` has the common columns,
   `property_id`, `log_entry_id` (TEXT NOT NULL, foreign keys as AC1),
   `species_key` (TEXT NOT NULL, CHECK not blank), `quantity` (INTEGER
   NOT NULL, default 1), `sex` (TEXT NULL, CHECK `male` or `female`: the
   one list CHECK, since that list can't grow), `age_years` (REAL NULL),
   `age_class` (TEXT NULL, no list CHECK), `weight_lb` (REAL NULL),
   `weight_kind` (TEXT NULL, no list CHECK), `lactating` (INTEGER NULL)
   and `measurements` (TEXT NOT NULL, default `'{}'`, CHECK `json_valid`
   and a JSON object); with the indexes on `log_entry_id` and on
   `property_id`, and no UNIQUE. [unit]
4. Given schema v7, then `route_visibility` has the common columns,
   `property_id`, `map_feature_id` (TEXT NOT NULL, foreign key to
   `map_features`), `effective_from` (TEXT NULL, CHECK the date shape the
   placements use: the shape only, four digits, a hyphen, two digits, a
   hyphen, two digits, so '2026-02-30' passes, and is read as AC9 says;
   analyst, 2026-12-14, S07-1's reading 4), `visible_acres` (REAL
   NULL), `readings` (TEXT NULL, CHECK `json_valid`), `route_miles` (REAL NULL) and `notes` (TEXT
   NULL), with the index on `map_feature_id`; and `property_species` has
   the common columns, `property_id`, `species_key` (TEXT NOT NULL, CHECK
   not blank), `name` and `species_group` (TEXT NULL) and `listed`
   (INTEGER NULL), with the index on `property_id`. No UNIQUE on either.
   [unit]
5. Given each INTEGER and REAL column of the five tables, then one CHECK
   states its type and its widest range together (D63), for example
   `CHECK (typeof(count) = 'integer' AND count BETWEEN 0 AND 1000000000)`
   and `CHECK (visible_acres IS NULL OR (typeof(visible_acres) = 'real'
   AND visible_acres > 0 AND visible_acres <= 10000000))`. The ranges
   fixed by definition are exact: minutes 0 to 1439, cloud cover 0 to
   100, `lactating` and `listed` 0 or 1. The others are the widest that
   could ever be true: never a form's narrower range, which is a
   validation (D11). No CHECK spans two merge fields. (Changed
   2026-12-12, Q250: the thirteen columns' ranges are the architect's,
   in "The architect's answers in full"; `count` goes to 1,000,000,000,
   where this example had 1,000,000.) [unit]
6. Given each CHECK of AC1 to AC5, then a test refuses text (`'abc'`), a
   fraction in an INTEGER column (1.5), a value just outside its range,
   a blank or whitespace-only key (spaces, tabs, line breaks: the
   `trim(x, char(9, 10, 13, 32))` S06-1 used), invalid JSON, a JSON array
   in `measurements`, and a date of another shape in `effective_from`;
   and accepts NULL where the column allows it and the range's two ends.
   One test per CHECK. Text that a column's affinity turns into a number
   before the CHECK runs ('12' or ' 12 ' in an INTEGER column, stored as
   the integer 12; '5.5' in a REAL column) is that number and passes,
   since nothing that tells it from the number is stored; text that stays
   text ('abc', '1.5' and '1e3x' in an INTEGER column) is refused
   (analyst, 2026-12-14, S07-1's reading 3). [unit]
7. Given the registry (`table_registry.dart`), then the five tables have
   design 6.2's roles: set once (`id`, `created_*`, `property_id`,
   `log_entry_id`, `survey_id`, `map_feature_id`, `method`, and
   `census_counts.species_key` and `class_key`, `property_species
   .species_key`) and shared (every other column); merge groups
   `{age_years, age_class}`, `{weight_lb, weight_kind}` and
   `{visible_acres, readings, route_miles}`, with `measurements` and
   `effective_from` each a field of its own; history for every shared
   field of `census_surveys` and `harvest_records`, for `census_counts
   .count`, and for `route_visibility`'s date and measurement; and design
   6.2's rules for the sync pass, each as a line ("the id is derived from
   `log_entry_id`", "an entry has at most one of the two", "a deleted
   survey's lines take its `deleted_at`", and so on). The registry test
   and `wire_names_test.dart` pass with the tables, their columns and
   their stored words listed: methods `spotlight`, `incidental`,
   `custom`; classes `adultMale`, `adultFemale`, `young`, `adult`,
   `unidentified`; `observed_from`'s five; `sex`'s two; `age_class`'s
   two; `weight_kind`'s two; `wind_direction`'s ten; the eight
   measurement keys; and the prefix `custom.`. A check holds that no
   CHECK lists any of them but `sex`. [unit]
8. Given the id helpers in `core/domain/ids.dart`, then
   `censusSurveyId(logEntryId)` is `derivedId(['census_surveys',
   logEntryId])`, `harvestRecordId(logEntryId)` is
   `derivedId(['harvest_records', logEntryId])`,
   `firstRouteVisibilityId(featureId)` is `derivedId(['route_visibility',
   featureId])` and `propertySpeciesId(propertyId, speciesKey)` is
   `derivedId(['property_species', propertyId, speciesKey])`: the same on
   any phone, different when any part differs, each pinned by one known
   value worked out outside Dart (as S06-1 AC6 did with Python's
   `uuid5`). [unit]
9. Given rows that pass the CHECKs but hold what this build doesn't know
   (a method, class, `observed_from`, `age_class`, `weight_kind` or
   `wind_direction` word; a `species_key` in neither the file nor the
   property's rows; `readings` that are valid JSON but not a list of
   pairs of numbers; a `measurements` value that isn't a number, or a key
   this build doesn't know), when the mappers read them into
   `core/domain/census/` values, then nothing throws, every stored word
   and key is kept as stored, and the value says what design 6.2's
   tolerant-read table says (an unknown word is "not recorded" for the
   rules, an unreadable reading list is "no readings", a measure that
   isn't a number is "not recorded" and kept). Exactly (analyst,
   2026-12-14, S07-1's readings 1, 2 and 4): `readings` reads as "no
   readings" when none is stored, when it is an empty list, and when it
   is anything but a list of pairs of finite numbers of 0 or more (a
   negative or infinite yard count, or a third number, included); a pair
   of numbers that aren't whole yards still reads. A measure is "a
   number" only when it is a finite JSON number: text, `true`, null, a
   list, an object and 1e999 (which decodes as infinity) are "not
   recorded" and kept. An `effective_from` that isn't a real date
   ('2026-02-30') keeps its text, reads as no date
   (`RouteVisibilityInfo.effectiveFrom` null, with `unreadableDate` set,
   never "from the beginning"), and the rules order it by its stored
   text, so it falls between Feb 28 and Mar 1. [unit]
10. Given a schema 6 database with properties, plans, entries, photos,
    documents, map features with placements, a boundary, owners,
    accounts, answers and a built report's row, when it upgrades
    (`_from6To7`), then every existing value is unchanged (compared by
    storage class and bytes), the five new tables are empty, the foreign
    key check passes, `integrity_check` is ok, and drift's generated
    schema test for 6 to 7 passes. [unit]
11. Given a backup made at schema 6, when it is restored into this build,
    then it is upgraded through `_from6To7` with every row and file as it
    was; and given a schema 7 manifest checked by `checkBackupManifest`
    with 6 as the newest schema it reads, then it is refused as made by a
    newer version (D56). The backup's `format` doesn't change. [unit]
12. Given the owner's phone with v0.6.0 and its data, when v0.7.0 is
    installed over it, then the app opens with every property, plan,
    entry, feature, photo, document and built report as before. [manual,
    Needs device]

**Notes for the developer**

- **Steps,** as S06-1 did for v6: the five tables in
  `core/data/tables/`; add them to `database.dart`; raise
  `schemaVersion` to 7; `dart run drift_dev make-migrations` (writes
  `drift_schema_v7.json`, regenerates `database.steps.dart` and
  `test/drift/app_database/generated/`); write `_from6To7` (create the
  five tables and their seven indexes, nothing else) and add it to
  `stepByStep`; the registry; `build_runner`.
- **REAL columns:** with REAL affinity SQLite stores a whole number as a
  REAL, so `typeof(x) = 'real'` holds for 5 as for 5.5, and text that
  doesn't look like a number stays text and is refused. INTEGER columns
  keep a fraction as REAL, which `typeof(x) = 'integer'` refuses. Both
  were checked by the architect (design 2).
- **Drift's column types:** `IntColumn` and `RealColumn`, with the
  CHECKs written as `customConstraint` or table-level `check`s, as the
  existing tables do. The generated `Insertable`s must not hide a CHECK.
- **The mappers** live in `core/data/census_mappers.dart` and return the
  plain values of `core/domain/census/census_records.dart` (D10: no
  Drift type leaves `core/data/`). How an unknown word reads for a rule
  is S07-3's; the mapper keeps the stored text.
- **Version pins:** existing tests that pin the latest version (6)
  change to 7 with a dated "S07-1 (2026)" comment, as S06-1 did; no test
  is weakened.
- No screen, no text, no package. No row is created, so there is no id
  to derive in the step.

**Handoff** (developer, 2026-12-12)

What changed (paths under `app/`):

- Tables: `lib/core/data/tables/census_surveys.dart`, `census_counts.dart`,
  `harvest_records.dart`, `route_visibility.dart`, `property_species.dart`
  (new). Every CHECK is a table-level `customConstraints` entry, in the
  architect's wording (Q250 answer, f501d3f): `count` to 1,000,000,000,
  `age_years >= 0 AND age_years <= 1000`. `lactating` and `listed` are
  `IntColumn`s, not `BoolColumn`s, so each has the one CHECK of AC5 (a
  `BoolColumn` adds Drift's own `IN (0, 1)` CHECK). Drift data classes:
  `CensusSurvey`, `CensusCount`, `HarvestRecord`, `RouteVisibilityRow`,
  `PropertySpeciesRow` (the last two named with `@DataClassName`).
- `lib/core/data/database.dart`: the five tables, `schemaVersion` 7,
  `_from6To7` (five tables, seven indexes, nothing else) in `stepByStep`.
  Generated: `database.g.dart`, `database.steps.dart`,
  `drift_schemas/app_database/drift_schema_v7.json`,
  `test/drift/app_database/generated/schema.dart` and `schema_v7.dart`
  (`dart run drift_dev make-migrations`, then `build_runner`; both
  rerun with no change).
- `lib/core/data/write/table_registry.dart`: the five tables' roles,
  groups, history and design 6.2's rules as `RowRule` lines.
- `lib/core/domain/ids.dart`: `censusSurveyId`, `harvestRecordId`,
  `firstRouteVisibilityId`, `propertySpeciesId`.
- `lib/core/domain/census/census_records.dart` (new): the stored words
  (`CensusMethods`, `CensusClassKeys`, `ObservedFromWords`,
  `WindDirections`, `HarvestSexes`, `AgeClasses`, `WeightKinds`,
  `HarvestMeasureKeys`, `customSpeciesKeyPrefix`) and the rows as plain
  values (`CensusSurveyInfo`, `CensusCountLine`, `HarvestInfo` with
  `HarvestMeasurements`, `RouteVisibilityInfo` with
  `readVisibilityReadings`, `PropertySpeciesInfo`; `CensusRowStamps`).
- `lib/core/data/census_mappers.dart` (new): `toInfo()` / `toLine()` on
  the Drift rows.

Tests: `test/drift/app_database/migration_v6_to_v7_test.dart` (new; AC1
to AC6, AC10, AC11), `test/core/data/census_mappers_test.dart` and
`test/core/domain/census/census_records_test.dart` (new; AC9),
`test/core/data/write/table_registry_test.dart` and `wire_names_test.dart`
(AC7), `test/core/domain/ids_test.dart` (AC8, values from Python's
`uuid5`), `test/core/domain/backup_test.dart` (AC11's manifest). Version
pins 6 to 7, each with an "S07-1 (2026-12-12)" comment, in
`test/drift/app_database/` (migration, QA, recheck, v3 to v4, v4 to v5,
v5 to v6 tests: the recheck test's ignored-statement count goes 12 to 13,
one more `user_version` write) and `test/core/data/` (database, schema v2
and v3, backup service, restore QA, recovery, schema v3 backup, map icons
backup, hostile zip: "newer" is now 8). `backup_service_test.dart`'s
S06-20 AC4 pins gain `(schemaVersion: 7, format: 1)` with schema 6's set
of names (no new kind of file); `row_writer_test.dart`'s every-table test
writes a row to each census table (18 to 23 tables). No test weakened.

How to verify: from `app/`, `flutter analyze` (no issues), `dart format
--set-exit-if-changed lib test tool` (no change), then the shards one at
a time: shard 1 of 3, 3,554 passed, 2 skipped; shard 2 of 3, 3,759
passed, 7 skipped; shard 3 of 3, 3,466 passed, 3 skipped. The new and
changed date tests (mappers, records, migration, ids) also pass with
`TZ=Australia/Sydney` (64 tests).

Assumed or deferred:

- AC12 is manual (Needs device): not done here.
- The stored words live in `census_records.dart` as the one list of
  them; S07-3's `census_kinds.dart` and S07-2's "no catalog key starts
  with `custom.`" can read them from there rather than repeat them.
- `readings` reads as "no readings" when it is empty or holds a
  negative or infinite yard count, as well as when it isn't a list of
  pairs of numbers (design 6.2 says only "pairs of numbers").
- A measure is "a number" when it is a finite JSON number; `true`, text,
  `null`, lists and 1e999 are "not recorded" and kept.
- The species keys in the tests (`white_tailed_deer`, `feral_hog`,
  `bobcat`) are examples, not S07-2's file.

### S07-2 The species file

Status: Done (QA round 1, 2026-12-13: AC1 to AC7 pass, no defect; `docs/qa/sprint-07-report.md`)
Traces: CEN-7, D13, D16, D17, D59, O81; design 6.2 ("The species file")

Data and its parser. The owner reviews the list on the phone (O81).

**Acceptance criteria**

1. Given `assets/catalog/species.json`, then it has `format` 1,
   `version` 1, its source and the date it was checked
   (`"retrievedOn": "2026-12-12"` or the day the check in AC7 is done),
   and three lists: `classLabels`, `groups` and `species`. [unit]
2. Given `classLabels`, then it has six label sets with these keys and
   labels, each class with a `label`, a `singular` and a `plural`: `deer`
   (`adultMale` "Buck"/"buck"/"bucks", `adultFemale` "Doe"/"doe"/"does",
   `young` "Fawn"/"fawn"/"fawns", `unidentified`
   "Unidentified"/"unidentified"/"unidentified"); `turkey` (Gobbler,
   Hen, Poult, Unidentified); `hog` (Boar, Sow, Piglet, Unidentified);
   `sexed` (Male, Female, Young, Unidentified, on `adultMale`,
   `adultFemale`, `young`, `unidentified`); `aged` (Adult, Young,
   Unidentified, on `adult`, `young`, `unidentified`); `count` (one class,
   `unidentified`, labeled "Count"/"count"/"count"). The plurals are
   those in "Texts and labels". (Changed 2026-12-12, Q251: `singular`
   added; every word is in "The architect's answers in full".) [unit]
3. Given `groups`, then it has ten groups with permanent keys and a
   `name` each: `deer` ("Deer"; labels `deer`; herd figures, antler
   measures and lactation; the form's "Deer" box), `hoofed` ("Other
   hoofed animals"; `sexed`), `hog` ("Feral hogs"; `hog`), `turkey`
   ("Turkeys"; `turkey`; the form's "Game birds" box), `gameBird` ("Game
   birds"; `count`; "Game birds" box), `waterfowl` ("Waterfowl"; `count`;
   "Game birds" box), `predator` ("Predators"; `count`), `smallGame`
   ("Small game"; `count`), `nongame` ("Nongame"; `count`) and `other`
   ("Other"; `count`). Each group's facts are named fields (`labels`,
   `herdFigures`, `antlers`, `lactation`, `formBox`), so a new fact is a
   new field. (Q251 and Q253 are the architect's for the names, the
   plurals, turkey's box and the label sets not given by the design.
   Answered 2026-12-12: as written here; `formBox` is `deer` or
   `gameBirds`, and absent where a group has none.) [unit]
4. Given `species`, then it has these 32, each with a permanent `key`, a
   `name`, a `singular`, a `plural`, a `group` and `listed` (true for the
   six of O81):
   `white_tailed_deer` "White-tailed deer" ("white-tailed deer", deer,
   listed), `mule_deer` "Mule deer", `axis_deer` "Axis deer",
   `fallow_deer` "Fallow deer", `sika_deer` "Sika deer" (deer);
   `pronghorn` "Pronghorn", `javelina` "Javelina" ("javelinas"),
   `aoudad` "Aoudad", `blackbuck` "Blackbuck", `nilgai` "Nilgai"
   (hoofed); `feral_hog` "Feral hog" ("feral hogs", hog, listed);
   `rio_grande_turkey` "Rio Grande turkey" ("Rio Grande turkeys", turkey,
   listed), `eastern_turkey` "Eastern turkey" (turkey); `bobwhite_quail`
   "Bobwhite quail" (gameBird, listed), `scaled_quail` "Scaled quail",
   `mourning_dove` "Mourning dove" ("mourning doves", gameBird, listed),
   `white_winged_dove` "White-winged dove", `sandhill_crane` "Sandhill
   crane" (gameBird); `ducks` "Ducks", `geese` "Geese" (waterfowl);
   `coyote` "Coyote" ("coyotes", predator, listed), `bobcat` "Bobcat",
   `gray_fox` "Gray fox", `raccoon` "Raccoon", `striped_skunk` "Striped
   skunk", `mountain_lion` "Mountain lion" (predator);
   `cottontail_rabbit` "Cottontail rabbit", `black_tailed_jackrabbit`
   "Black-tailed jackrabbit", `fox_squirrel` "Fox squirrel" (smallGame);
   `nine_banded_armadillo` "Nine-banded armadillo", `virginia_opossum`
   "Virginia opossum", `songbirds` "Songbirds" (nongame). A plural not
   given here is the name in lower case with an "s" ("bobcats"), or the
   name unchanged where the plural is the same ("pronghorn", "aoudad",
   "blackbuck", "nilgai", "bobwhite quail", "scaled quail", "ducks",
   "geese", "songbirds"); proper names keep their capitals ("Rio Grande
   turkeys", "Virginia opossums"). The file holds every plural written
   out. (Changed 2026-12-12, Q251: "gray foxes", not the rule's "gray
   foxs". Each species also has a `singular`, the word after a count of
   1: its name in lower case, except proper names ("Rio Grande turkey",
   "Virginia opossum") and "duck", "goose" and "songbird".
   `sandhill_crane` moved from waterfowl to gameBird, by TPWD's
   definition of waterfowl. All 32 are written out in "The architect's
   answers in full".) [unit]
5. Given the bundled file, then a test holds: keys unique within each
   list; every species key and label-set key matches `^[a-z][a-z0-9_]*$`,
   and the group and class keys are design 6.2's (`gameBird`,
   `smallGame`, `adultMale` and the like match `^[a-z][a-zA-Z0-9_]*$`),
   so no key starts with `custom.` or has a dot (corrected on
   2026-12-13 by the main session: AC3 and design 6.2 name camel-case
   group and class keys, which are stored and permanent; S07-2's
   reading 1); every species' group and every group's
   label set is in the file; every label set names only the five class
   keys; and the 32 species keys, the 10 group keys and the 6 label-set
   keys are pinned whole, so a rename fails the test. (Added 2026-12-12,
   Q255: and every group with `herdFigures` has a label set that names
   `adultMale`, `adultFemale`, `young` and `unidentified`, which the
   ratios and the tally's four buttons need.) [unit]
6. Given the parser (`core/catalog/species.dart`) and its provider, then
   it reads the bundled file; a `format` above 1 is refused, and the
   screens that need it say "The species list couldn't be loaded.";
   within `format` 1, an entry with an unknown group reads as group
   `other`, an unknown field is ignored, and a duplicate key keeps the
   first (D16, D17). [unit]
7. Given `docs/catalog/species-review.md`, then each of the 32 species
   is checked against a TPWD species page or TPWD's hunting regulations
   (address and date), with the name TPWD uses, its group, and any
   difference from the design's list noted with what the file does
   about it, as `practices-review.md` does. [manual]

**Notes for the developer**

- The file is data, not code (D13): a later version adds species,
  groups, labels and plurals without a migration. Names and plurals are
  never stored (`property_species.name` is null for a catalog species).
- The types (`SpeciesCatalog`, `SpeciesGroup`, `ClassLabels`) live in
  `core/domain/census/species.dart` so the rules can use them with no
  Flutter import; the loader in `core/catalog/` follows the other
  catalogs' (`practices.json`'s) pattern.
- Which species check the form's "Game birds" box (S07-14) is the
  group's `formBox`. Q253 asks the architect whether turkeys do; the
  file says yes meanwhile.
- No screen. About doesn't change: the list is names checked against
  TPWD's pages, not a copied data file (Q251 asks the architect to
  confirm).

**Handoff (developer, 2026-12-12).** Built to the architect's answers of
2026-12-12 (Q251, Q253, Q255; `f501d3f`'s "The architect's answers in
full"): every word of the file is written there and copied exactly. Left
**In progress** only because AC5, as written, can't pass: it asks that
"every key matches `^[a-z][a-z0-9_]*$`", but AC3 and design 6.2 give the
group keys `gameBird` and `smallGame` (stored in
`property_species.species_group`, so permanent), and the class keys
(`adultMale`, ...) are camel case too. The file keeps the design's keys.
The test holds AC5's pattern for every species and label-set key and for
the other eight group keys, and holds the two camel-case group keys to
`^[a-z][a-zA-Z0-9_]*$` (no dot, never `custom.`). For the analyst: reword
AC5 (for example, "every species and label-set key matches ...; group and
class keys are design 6.2's"), and the story can go to QA as it is.
- What changed: `app/assets/catalog/species.json` (new; `format` 1,
  `version` 1, `updated` and `source` with `name`, `url`, `retrievedOn`
  2026-12-12, as `counties.json`; `classLabels` with `class`, `label`,
  `singular`, `plural`; `groups` with `formBox` only where a group has
  one; the 32 species with `singular` and `plural`, `sandhill_crane` in
  `gameBird`); `app/lib/core/domain/census/species.dart` (new: the types,
  `resolveSpecies`, `PropertySpecies`, `listedSpecies` and
  `mainSpeciesKey`, the last two for S07-3 AC19);
  `app/lib/core/catalog/species.dart` (new: `parseSpeciesCatalog`) and
  `app/lib/core/catalog/species_provider.dart` (new:
  `speciesCatalogProvider`, no retry; the provider is its own file, as
  `references_provider.dart` is); `docs/catalog/species-review.md` (new,
  AC7). `pubspec.yaml` unchanged (the catalog folder is listed whole).
- Tests: `test/core/catalog/species_test.dart` (AC1 to AC6),
  `test/core/catalog/species_provider_test.dart` (AC6: the bundled file
  through `rootBundle`; a `format` 2 file is an `AsyncError` at once with
  no retry), `test/core/domain/census/species_test.dart` (words read for
  showing), and `species.json` joins S02-22's checks in
  `test/core/catalog/data_file_format_test.dart` (format first and 1,
  version a positive integer).
- Reading tolerantly (AC6, D16, D17): an unknown group reads as `other`;
  unknown fields are ignored; the first of two keys is kept; an entry
  with no usable key or name is skipped; a class whose `class` isn't one
  of the five is dropped (so it reads as "Other"); a group whose `labels`
  names no set counts with `count`; a missing fact is false; a missing
  word falls back to one given (a species' name, a class's plural or
  label), never lower-cased by code. The file itself must have a usable
  `other` group and `count` set, or it is refused.
- AC6's message, "The species list couldn't be loaded.", is
  `speciesListLoadFailedMessage`; no screen reads the provider yet
  (S07-5's).
- AC7 (manual): every species checked on 2026-12-12 against TPWD's
  Outdoor Annual (season pages, definitions, nongame, exotic and
  fur-bearing rules), the fact sheets, Turkey in Texas and Wild Pigs;
  pages fetched into a scratch folder, read as text, not committed. Six
  notes in the review; the gray fox has no current TPWD page (the
  furbearer rules say "fox").
- How to verify: `flutter test test/core/catalog
  test/core/domain/census/species_test.dart`.
- Checks: as S07-3's handoff (one run for both stories).

### S07-3 The census rules

Status: Done (QA round 1, 2026-12-13: AC1 to AC19 pass, no defect; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, CEN-4, CEN-8, NFR-14, NFR-15, D2, D7, D11, D35, D37, D58, D60, D61, D64, O77, O78; design 6.1 (`censusFormFor`, `censusKindOf`, a count in progress), 6.3, 6.4, 6.6 (blocks)

Pure Dart in `core/domain/census/`: no clock, no Flutter, no Drift
(D10). Every function takes plain values. The examples are design 6.3's,
each number as printed.

**Acceptance criteria**

1. Given a run and its entry's linked features, then its route is the
   one linked line: none linked gives no route; several lines give no
   single route and say "several"; linked points and areas are ignored
   (design 6.3, rule 1). [unit]
2. Given the route and the run's date, then its shape is its place on
   that date (`PlaceHistory.onDate`) and its mapped length is
   `lengthMeters` of that shape; a route not on the map on that date has
   no shape and no mapped length (rule 2). [unit]
3. Given a route's `route_visibility` rows and a run's date, then the
   measurement in effect is the last live row in D35's order (no date
   first, then date, then created, then id) whose date is none or on or
   before the run's date; a row dated after the run doesn't apply; a
   deleted row and a row with neither acres nor readable readings are
   ignored (rule 3). [unit]
4. Given the measurement in effect, then the run's miles are its
   `route_miles`, else the mapped length; and its visible acres are,
   with readable readings, `sum of (left + right) / number of readings
   × miles × 1,760 / 4,840`, else its `visible_acres`, else none (rules
   4 and 5). **Example A:** 7.7 miles, 78 readings totaling 4,744 yards
   gives 170.2974…, shown "170.30". [unit]
5. Given design 6.3's Examples B to H, then the figures are exactly as
   printed: B, the season 14.00 from 1,260 acres and 90 deer, with the
   three runs 15.00, 12.00 and 15.56; C, bucks to does "1 : 2.57" and
   fawns per doe "0.61", the 18 unidentified in the 90 and in neither
   ratio; D, the empty run "No deer counted" and the season 60.00; E,
   14.00 "from 1 of 2 counts" with the ratios over both runs; F, 14.70
   from 1,220 acres and 83 deer; G, "3 bucks, 0 does" with no ratio and
   fawns per doe absent ("No does identified"); H, the season is the one
   run. The season is the runs whose entry's start date falls in the
   calendar year (O77): a run on Dec 31 at 11:40 PM is that year's, a
   harvest on Jan 3 the next. [unit]
6. Given rounding, then each figure is rounded once, when shown, to two
   decimals, half up, from the unrounded sums: a ratio of two whole
   counts in whole-number arithmetic (1 / 8 gives "0.13"; 5 / 8 gives
   "0.63"), acres per deer to hundredths, half up on its shortest
   decimal text, so a value whose binary form sits just under a half
   (2.675) still rounds up ("2.68") (corrected on 2026-12-13 by the main
   session: `practice_progress.dart`'s `(value * 100).round()` gives
   2.67 there, so it isn't the model; S07-3's reading 2). Per-run figures are never averaged. [unit]
7. Given a line whose class this build doesn't know, then it counts in
   its species' total (so in acres per deer) and in no ratio, labeled
   "Other"; given a species key in neither the file nor the property's
   rows, then its lines read as "Unknown species", in the survey's own
   totals and in no species' figures. [unit]
8. Given the year's incidental observations, then the ratios with
   daylight observations are worked out over the spotlight runs and the
   observations together, as a second result present only when the year
   has observations; density never uses them. [unit]
9. Given a run's start and end minutes, then its length is `(end −
   start)` modulo 24 hours: 22:40 to 00:50 is 2 h 10 min, 21:00 to 21:00
   is 0 min; with no end, none. A season's miles are its runs' miles
   added up, runs without miles adding nothing. [unit]
10. Given a survey's lines, then the count of a species and class is the
    sum of its live lines; deleted lines add nothing. [unit]
11. Given the lines of a species and class as stored and the number a
    form or "Set the count" was given, then the writes are: a rise adds
    one line holding the difference; a fall lowers the pair's lines,
    newest first (by `created_at`, then id), soft-deleting a line that
    reaches zero, and stops at zero; no change, no write (design 6.4).
    Examples: lines 5, 3 (3 newest) set to 10 adds a line of 2; set to 6
    lowers 3 to 1; set to 2 deletes the 3 and lowers 5 to 2; set to 0
    deletes both. [unit]
12. Given design 6.6's blocks ("Fields and their rules"), then one pure
    function per field returns its error text or null, each tested at
    both ends of its range, one step past each, with too many decimals,
    and with text; an end time earlier than the start is valid (O78).
    [unit]
13. Given a practice's `catalogKey`, then `censusFormFor` gives the count
    for `spotlight_counts`, the observation for
    `incidental_observations`, the harvest for `harvest_records`, and
    none for any other key or none (the Log work form, with the row).
    Given an entry's detail rows, then `censusKindOf` gives the count
    (`method` `spotlight`), the observation (`incidental`), another
    survey (`custom`, and any method this build doesn't know), the
    harvest (a harvest row), or plain (neither, or a detail row that is
    deleted). [unit]
14. Given `census.activeRun`'s value and the entries and surveys it may
    name, then a count is in progress when the value names a live
    entry with a live spotlight survey and no end minute; a value naming
    anything else (no such entry, a deleted one, another kind, a count
    with an end time) says "clear it". [unit]
15. Given a kind, the practice's unit, a harvest's number and a run's
    miles, then the proposed amount (design 6.4) is: 1 for a count, an
    observation or another survey when the unit is `each`; the number
    harvested when the unit is `head` or `each`; the run's miles,
    rounded to two decimals, when the unit is `miles`; otherwise none.
    [unit]
16. Given a survey's totals and the species file, then the entry's
    census line is "Texts and labels"' tile line: the species most
    counted first (ties by name), the first with its classes, the
    others as totals; a harvest's line from its species, sex, age and
    weight. (Added 2026-12-12, Q251 and Q252: each word is the file's
    `plural`, or its `singular` after a count of 1, "1 coyote"; a custom
    species' name stands as typed.) [unit]
17. Given `assets/catalog/references.json`, then it gains TPWD's census
    references (Q257): Appendix A "Census", Appendix L, Appendix M, the
    guidelines' "Census" and "Deer Census Techniques", each with its
    title, address, publisher and `retrievedOn` from design 13; its
    `version` goes to 2; and the catalog's existing checks pass.
    (Changed 2026-12-12, Q257: the five ids, titles and addresses are
    those in "The architect's answers in full"; `updated` goes to the
    day the file is changed, 2026-12-12 or later, with the version; and
    the tests that pin the file as it is today, named there, change
    with it under a dated comment, none weakened.) [unit]
18. Given `test/core/layers_test.dart`, then `core/domain/census/`
    imports nothing outside `core/domain/`, no Flutter and no Drift, and
    reads no clock or time zone. [unit]
19. (Added 2026-12-12, Q255.) Given the species file and a property's
    `property_species` rows, then the main species is the first listed
    species, in the picker's order (the file's, then custom species by
    name), whose group has `herdFigures`; with none listed, the file's
    first species of such a group (white-tailed deer). It is one pure
    function, read by the tally (S07-9) and by S07-12 AC1. [unit]

**Notes for the developer**

- "Both time zones run" (design 9): the rules take dates as values, so
  a run's date is decided before they are called; the tests still run
  in UTC and `TZ=Australia/Sydney`.
- Rounding: whole-number arithmetic for ratios (`(2 × 100 × a + b) ~/ (2
  × b)` or the like) and the existing hundredths rounding for acres; no
  `toStringAsFixed` on a double, which rounds half to even in some
  cases.
- 6.6's advice is not here: each advice function is written by the story
  that shows it, in `census_advice.dart` (S07-6 first).
- The amount, the census line and the kinds are here so that S07-4 and
  the forms share one rule each.

**Handoff (developer, 2026-12-12).** Pure Dart in
`app/lib/core/domain/census/`, built to the architect's answers of
2026-12-12 (Q252, Q255, Q257, Q258; AC16, AC17 and AC19 as reworded at
`f501d3f`).
- Files (all new unless named): `route_rules.dart` (AC1 to AC4: the
  route, its shape and length on the run's date, the measurement in
  effect, the run's miles and acres, readings read tolerantly);
  `herd_figures.dart` (AC5 to AC9: rounding, the figures, the season by
  calendar year, the ratios with daylight observations, a season's
  miles); `count_lines.dart` (AC10, AC11); `census_kinds.dart` (AC9's run
  length, AC13, AC14); `census_validation.dart` (AC12);
  `census_amount.dart` (AC15); `census_line.dart` (AC16);
  `species.dart` (S07-2's, with AC19's `mainSpeciesKey`);
  `app/assets/catalog/references.json` and `app/lib/core/domain/advice.dart`
  (AC17: the five ids in `ReferenceIds`).
- Tests, one file per unit in `app/test/core/domain/census/`:
  `route_rules_test.dart`, `herd_figures_test.dart` (Examples B to H, each
  number as printed; AC6, AC7, AC8, AC9's miles),
  `count_lines_test.dart`, `census_kinds_test.dart`,
  `census_validation_test.dart`, `census_amount_test.dart`,
  `census_line_test.dart`, `species_test.dart` (AC19); AC17 in
  `app/test/core/catalog/references_test.dart`; AC18 in
  `app/test/core/layers_test.dart`.
- AC17: the three tests the architect named change with the file, each
  under a dated "S07-3 (2026-12-12)" comment, none weakened: version 1 is
  kept whole as `test/core/catalog/fixtures/references_v1.json` (the file
  at `2363380`), and the old pins (version 1, `updated` 2026-11-30, the
  three references, every link on `comptroller.texas.gov`, S02-22 AC5's
  hash) read it; the bundled file is pinned as version 2, `updated`
  2026-12-12, version 1's three first and unchanged, then the five
  (titles, addresses with `#page=35` and `#page=3`, publisher,
  `retrievedOn`), every TPWD link on `tpwd.texas.gov`, the longest title
  133.
- Readings to settle (analyst):
  1. AC6 says acres per deer rounds "as `practice_progress.dart` rounds
     hundredths" and also that 2.675 gives "2.68". That file's
     `(value * 100).round()` gives 267 for 2.675, so the two can't both
     hold. Built: `hundredthsHalfUp` rounds the shortest decimal text of
     the double (2.675 gives 268, 1.005 gives 101), and ratios use
     `(200a + b) ~/ 2b`. `practice_progress.dart` is unchanged.
  2. AC12: a time out of range has no text in "Fields and their rules"
     (the picker can't make one). `countTimeError` returns "Enter a time
     of day" for the repository's check; no form shows it.
  3. AC12: Temperature alone reads one "-" (`readWholeNumber(signed:
     true)`), as the architect added; "-0" is 0, "--5" and "- 5" are
     refused. Empty optional fields are valid; "Number harvested" empty
     is "Enter a whole number from 1 to 999". Visible acres empty is
     valid here; whether the editor needs it is S07-6's.
  4. AC1 to AC4: a run's acres from readings need miles; with readings
     and no miles at all, the entered acres apply, else none. Acres per
     deer is absent as "No route" when no run has a route, "No visible
     acres for this route" when a run has one but none has acres, then
     "No deer counted".
  5. AC8: the daylight ratios are present when the year has any
     incidental observation, whatever species it counted.
  6. AC16: classes the species' labels don't name are added up as one
     "N other" at the end; a one-class species (or an unknown one) shows
     its total alone; ties by name, then key.
- Dependency on S07-1: the rules take plain values defined here
  (`CountLine`, `VisibilityMeasurement`, `SurveyDetail`, `HarvestDetail`,
  `ActiveRunEntry`, `PropertySpecies`, `SpotlightRun`,
  `IncidentalObservation`), not S07-1's records; S07-4 maps rows to them.
  If S07-1's `census_records.dart` picks one of these names, one of the
  two is renamed when both are imported together.
- Not here, as the story says: 6.6's advice (S07-6 on), the
  `census.activeRun` setting key (S07-9's `SettingKeys`), and Q258's
  `measurements` JSON rules (S07-4, S07-11).
- How to verify: `flutter test test/core/domain/census
  test/core/catalog/references_test.dart test/core/layers_test.dart`;
  the census tests also pass with `TZ=Australia/Sydney` (94 tests; the
  rules take dates as values).
- Checks (S07-2 and S07-3 together, from `app/`): `flutter analyze` no
  issues; `dart format --set-exit-if-changed lib test tool` clean; the
  committed shards one at a time, `dart run tool/test_shards.dart --shard
  k --of 3 --run`: shard 1, 3,380 passed and 8 skipped; shard 2, 3,473
  passed; shard 3, 3,975 passed and 4 skipped.

### S07-4 Saving, deleting and restoring a census record

Status: Done (QA round 3, 2026-12-14: D07-2 fixed; AC1 to AC12 pass, no defect open; `docs/qa/sprint-07-report.md`)
Traces: CEN-1, CEN-6, CEN-8, LOG-9, LOG-14, NFR-3, NFR-4, NFR-15, D3, D5, D11, D41, D45, D57, D58, D59, D61; design 6.2 (the registry's rules), 6.4, 6.10

Plumbing; nothing a user sees changes. One service owns a census write
across repositories (D10).

**Acceptance criteria**

1. Given `CensusService.add` with an entry, a survey (or a harvest
   record), feature links, count lines and photos, then all of them are
   written in one transaction: the entry through the existing entry
   write (its `activity` `census`, its "logged" position and time as
   `EntryService.add` records them, LOG-14), the detail row with its
   derived id and the entry's `property_id`, each line with a UUID v4.
   If any write is refused or throws, nothing is written. [unit]
2. Given a saved plain entry whose activity is `census`, when a detail
   row is added to it (the row "Add counts or a harvest record"), then
   the survey or harvest record is written with the id derived from the
   entry's, and no entry field changes. Adding a second detail row of
   either kind, or one to an entry whose activity isn't `census`, is
   refused (`WriteRefused`, `invalid`); a detail row whose derived id
   already exists (another phone's) is read and updated, never doubled.
   Exactly (analyst, 2026-12-14, S07-4's reading 1): refused are a
   detail row of the other kind (a harvest record on an entry with a
   live survey, or the reverse), a survey whose method differs from the
   stored survey's, and any detail row on an entry whose activity isn't
   `census`. A survey of the same method, or a harvest record, whose
   derived row already exists, live or deleted, is that row: the fields
   the add sets are written over it as an edit from empty values (D41),
   a deleted one is brought back, and the counts given are added as new
   lines (D58). One phone's second Save of the row is S07-7's to prevent
   (QA round 2's observation 9). [unit]
3. Given `CensusService.update` with the values a form opened with and
   the values now (D41), then only the fields that differ are written:
   a field another writer changed meanwhile survives a Save of another
   field; the route is saved as the links added and removed, the
   entry's other features untouched; the counts are saved as S07-3
   AC11's differences against the lines as stored at the moment of the
   write. A Save of the entry's fields alone writes no census row, and
   a Save of the counts alone writes no entry field. [unit]
4. Given a counts table's Save while another phone's lines arrive for the
   same survey (simulated by writing lines after the form opened), then
   those lines are kept and add to the total. A Save whose difference
   would take a species and class's total, with the lines as stored,
   past 9,999 is refused (`invalid`), writing nothing; a fall stops at
   zero (design 6.4) (analyst, 2026-12-14, S07-4's reading 2). [unit]
5. Given the tally's writes, then `addTap(survey, species, class)` commits
   one line of 1 and returns its id once committed; `undoTap(lineId)`
   soft-deletes that line; `setCount(survey, species, class, n)` writes
   S07-3 AC11's differences; `start` writes the entry and the survey
   with its start minute (as AC1); and `finish(survey, endMinute)`
   writes the end minute only. Each refused write (a deleted survey:
   `gone`; a count out of range: `invalid`) writes nothing. "A count
   out of range" is a tap, or a `setCount`, that would take the species
   and class's total past 9,999, or a `setCount` below 0 (analyst,
   2026-12-14, S07-4's reading 2; backlog gap 14). [unit]
6. Given `EntryService.softDelete` on a census entry, then its survey,
   all its live lines, or its harvest record, with its photos and
   documents, take one `deleted_at` (D3); `restore` brings back exactly
   the rows that share it, so a line undone earlier stays deleted, and a
   delete, restore, delete, restore leaves the same live rows each time.
   [unit]
7. Given a list of entries (a year's, a property's or a feature's), then
   one repository method returns every census total and harvest summary
   the list's tiles need in one query, read from live rows only; no
   screen reads lines (design risk 3). [unit]
8. Given `FeatureService.softDelete` on a line ("it should never have
   been on the map", D38), then its `route_visibility` rows take its
   `deleted_at` and its restore brings them back; "No longer there"
   leaves them live. The restore is `FeatureService.restore(featureId,
   deletedAt)`, new: it brings back the feature, its placements, photos
   and measurements that share that `deleted_at`, and nothing deleted
   before it; no screen calls it in v0.7.0 (analyst, 2026-12-14, S07-4's
   reading 4). [unit]
9. Given `route_visibility`'s repository, then a route's first
   measurement gets the id derived from the feature's, later ones a UUID
   v4; a measurement is added, updated (D41) and soft-deleted; a feature
   that isn't a line of the same property is refused (`invalid`). "First"
   means no row has the derived id yet, deleted or not: once that row
   exists, every later measurement takes a UUID v4, and adding one after
   the first was deleted doesn't bring the first back (unlike a
   boundary's first row, which a property keeps: a route has many dated
   measurements, and a deleted one is one the user removed) (analyst,
   2026-12-14, S07-4's reading 3). [unit]
10. Given `property_species`' repository, then listing and unlisting a
    catalog species writes the row with the derived id (`listed` 1 or
    0), never deleting it; adding a custom species writes `custom.` and a
    UUID v4 as its key, its name and group, `listed` 1; renaming changes
    `name` and `species_group` only; a custom row without a name is
    refused. A custom species' group isn't checked against the file's
    groups: "Fields and their rules" has no such rule, the list is open
    (D17), and a group the file doesn't know reads as `other` (analyst,
    2026-12-14, S07-4's reading 6). [unit]
11. Given every write of this story, then the repositories run S07-3
    AC12's validations again and refuse a value out of shape with
    `WriteRefused` and the reason `invalid` (D11, D45), writing nothing.
    The amount is written only when the form gives it: no update of
    counts, route or harvest fields rewrites `log_entries.amount`
    (D57). [unit]
12. Given each write, then the `changes` history is recorded as the
    registry says (S07-1 AC7): every changed shared field of the survey
    and the harvest record, a line's `count`, a measurement's date and
    values (LOG-9). The survey's and the harvest record's deletes are
    recorded (their history is on); a measurement's and a line's are
    not, since the registry keeps only those columns for them
    (analyst, 2026-12-14, S07-4's reading 5). [unit]

**Notes for the developer**

- `CensusService` (`core/data/census_service.dart`) writes through the
  existing repositories and `RowWriter`; it doesn't duplicate
  `EntryService`'s entry write but calls the same code in the same
  transaction.
- "One query for the list" (AC7) serves S07-7 AC10, S07-10 AC6 and the
  feature sheet's "Log entries"; a stream that reruns when a line is
  added is fine (the tally adds one line a tap).
- A tap is a database write (design risk 2): keep `addTap` to one
  insert; the number on screen changes first (S07-9).
- `census.activeRun` isn't written here: it is a local setting, S07-9's.
- No screen, no text, no package.

**Handoff (developer, 2026-12-13)**

- What changed: `CensusService` (`app/lib/core/data/census_service.dart`)
  writes a census record over `EntryService` in one transaction: `add`,
  `start`, `addDetail` ("Add counts or a harvest record"), `update` (D41,
  with `CensusFormValues` as opened and now), and the tally's `addTap`,
  `undoTap`, `setCount`, `finish`. Five repositories in
  `app/lib/core/data/repositories/`: `census_survey_repository.dart`
  (with AC7's one query, `watchSummaries` / `getSummaries`),
  `census_count_repository.dart`, `harvest_record_repository.dart`,
  `route_visibility_repository.dart`, `property_species_repository.dart`.
  A form's values and their rules by column in
  `app/lib/core/data/census_fields.dart` (`SurveyFields`,
  `HarvestFields`; `MeasurementFields` is in the visibility repository).
  `EntryService.softDelete` and `restore` take the survey with its live
  lines, or the harvest record; `FeatureService.softDelete` takes a
  route's measurements, and `FeatureService.restore` (new, with
  `MapFeatureRepository.restore`) brings back the feature, its
  placements, photos and measurements that share its `deleted_at`.
  Providers: `censusServiceProvider`, `routeVisibilityRepositoryProvider`,
  `propertySpeciesRepositoryProvider`. Every refusal is `WriteRefused`:
  `invalid` for a value out of shape (the entry's own rules included,
  converted from their `ArgumentError`), `gone` for a deleted or missing
  row. A caller's mistake (counts on a harvest, a method changed on
  update, a different detail kind on update) is an `ArgumentError`.
- One home for the stored words, and one place for the mapping: S07-3's
  `SurveyMethods`, `HarvestSex` and S07-2's `CountClasses` and
  `customSpeciesPrefix` are gone; their uses read `CensusMethods`,
  `HarvestSexes`, `CensusClassKeys` and `customSpeciesKeyPrefix` /
  `isCustomSpeciesKey` from `census_records.dart` (`CensusClassKeys`
  took `CountClasses`' doc comments). `route_rules.dart`'s copy of
  `VisibilityReading` and `readVisibilityReadings` is gone; it imports and
  re-exports `census_records.dart`'s. QA round 1's observation 1: the
  domain value `PropertySpecies` (`core/domain/census/species.dart`) is
  renamed `PropertySpeciesChoice`, so it never clashes with the
  `PropertySpecies` table class; the stored name `property_species` is
  unchanged. `census_mappers.dart` maps the stored rows' values to the
  rules' inputs in one place: `toDetail()` (`SurveyDetail`,
  `HarvestDetail`), `toCountLine()`, `toMeasurement()`
  (`VisibilityMeasurement`), `toPropertySpeciesChoice()`. Renames for
  QA's files merged at `e6e1bab`: `species_qa_test.dart` names
  `PropertySpecies(...)` eight times, which become
  `PropertySpeciesChoice(...)`; the other three QA files name none of
  the removed names.
- Value types that could go (not refactored, as asked): `CountLine` is
  `CensusCountLine` less its stamps; `VisibilityMeasurement` is
  `RouteVisibilityInfo` less its stamps; `PropertySpeciesChoice` is
  `PropertySpeciesInfo` less its stamps and property; `SurveyDetail` and
  `HarvestDetail` are subsets of `CensusSurveyInfo` and `HarvestInfo`.
  The rules could take S07-1's values directly and the second set go.
- Tests, by AC:
  - AC1: `test/core/data/census_service_test.dart`, group "S07-4 AC1"
    (4 tests: everything written with derived ids, UUID v4 lines and
    the logged position; a harvest record; refused values write
    nothing; a later throw rolls back).
  - AC2: same file, group "S07-4 AC2" (5 tests).
  - AC3: same file, group "S07-4 AC3" (6 tests); the harvest's merge
    groups and measures in `harvest_record_repository_test.dart`; the
    measurement's in `route_visibility_repository_test.dart`.
  - AC4: same file, group "S07-4 AC4" (2 tests).
  - AC5: same file, group "S07-4 AC5" (4 tests); the tap's limit in
    `census_count_repository_test.dart`.
  - AC6: `test/core/data/entry_service_test.dart`, group "S07-4 AC6"
    (3 tests).
  - AC7: `test/core/data/census_survey_repository_test.dart`, group
    "S07-4 AC7" (2 tests; one counts the SELECTs through a drift
    `QueryInterceptor`: one).
  - AC8: `test/core/data/feature_service_test.dart`, group "S07-4 AC8"
    (2 tests).
  - AC9: `test/core/data/route_visibility_repository_test.dart` (4
    tests).
  - AC10: `test/core/data/property_species_repository_test.dart` (4
    tests).
  - AC11: in each repository's file (survey, harvest, lines,
    measurement, species) and `census_service_test.dart`'s group "S07-4
    AC11" (the amount never rewritten; a stored value out of range never
    stops a Save of another field).
  - AC12: one test each in the survey, harvest, count and visibility
    repositories' files.
  - The mapping: `test/core/data/census_mappers_test.dart`, group
    "S07-4". Shared setup: `test/support/census_helpers.dart`.
- How to verify: `flutter test test/core/data/census_service_test.dart
  test/core/data/census_survey_repository_test.dart
  test/core/data/census_count_repository_test.dart
  test/core/data/harvest_record_repository_test.dart
  test/core/data/route_visibility_repository_test.dart
  test/core/data/property_species_repository_test.dart
  test/core/data/entry_service_test.dart
  test/core/data/feature_service_test.dart
  test/core/data/census_mappers_test.dart`.
- Readings to settle (analyst):
  1. AC2 says both "adding a second detail row of either kind ... is
     refused" and "a detail row whose derived id already exists ... is
     read and updated". Built: a detail row of the other kind (a harvest
     on an entry with a live survey, or the reverse) and a survey of
     another method are refused (`invalid`); a survey of the same method,
     or a harvest record, whose derived row exists is that row: the
     fields the add sets are written over it (as an edit from empty
     values, D41), a deleted one is brought back, and its counts add.
  2. AC5, "a count out of range": a tap that would take a species and
     class's total past 9,999 is refused (`invalid`), as gap 14 reads;
     so is a counts-table Save whose difference would. A Save that would
     go below zero stops at zero (design 6.4).
  3. AC9, "first measurement": the derived id is used when no row has it
     yet, deleted or not; a route whose first row was deleted gets a UUID
     v4 for the next. (A boundary instead restores its first row; say if
     a measurement should too.)
  4. AC8, "its restore": no feature restore existed. `FeatureService.
     restore(featureId, deletedAt)` is new; no screen calls it yet.
  5. A `route_visibility` row's and a line's deletes aren't in `changes`
     (the registry keeps only `effective_from` and the measurement, and a
     line's `count`), as S07-1 AC7 says; the survey's and the harvest
     record's deletes are, since their history is on.
  6. A custom species' kind isn't checked against the file's groups (no
     rule in "Fields and their rules"); a group the file doesn't know
     reads as `other` (D17).
- Checks (from `app/`): `flutter analyze` no issues; `dart format
  --set-exit-if-changed lib test tool` clean; `build_runner` not needed
  (no Drift table changed). Affected folders (`test/core/data`,
  `test/core/domain/census`, `test/core/catalog`, the import and layer
  scans): 2,133 passed, 1 skipped. Committed shards, one at a time,
  `dart run tool/test_shards.dart --shard k --of 3 --run`: shard 1,
  3,615 passed and 3 skipped; shard 2, 3,599 passed and 1 skipped;
  shard 3, 3,731 passed and 8 skipped.

**Fixed D07-2 (developer, 2026-12-14, on `2df2601`):** both updates now
run the rules before they encode anything, in the same one transaction
per save. `HarvestRecordRepository._changes` checks the changed columns
(with `measurements` when a measure changed) before
`applyMeasureChanges` encodes the measures.
`RouteVisibilityRepository.update` checks
`MeasurementFields.changedColumnsFrom(opened)`, new: the columns
`changesFrom` writes, found by comparing the readings as text built
from each number's `toString` (equal exactly when their JSON is) rather
than by `jsonEncode`; `changesFrom` is built on it and encodes only
after the rules pass. A non-finite measure or reading on an update is
now `WriteRefused` `invalid`, writing nothing. QA's two tests `QA S07-4
AC11 (round 2, D07-2): …` (`app/test/core/data/
harvest_record_repository_qa_test.dart`,
`route_visibility_repository_qa_test.dart`) have their `skip` removed
(both failed before the fix, and pass with it; `dart format` reflowed
their headers, nothing else). New test: `S07-4 AC11 (D07-2): the
columns an update checks are the ones it writes, found without encoding
the readings` (`route_visibility_repository_test.dart`). The other
census write paths were checked for the same order and have none:
`CensusSurveyRepository` encodes nothing; both `addForEntry` paths and
`CensusService.add` run `refuseInvalid` on every field first;
`CensusCountRepository` checks its counts before writing.
Files: `app/lib/core/data/repositories/harvest_record_repository.dart`,
`app/lib/core/data/repositories/route_visibility_repository.dart` and
the three tests above. Checks: from `app/`, `build_runner` wrote nothing new; `flutter analyze` no
issues; `dart format --set-exit-if-changed lib test` clean;
`test/core/data` and `test/drift`, 1,881 passed and 1 skipped; the
committed shards one at a time (`dart run tool/test_shards.dart --shard
k --of 3 --run`, `TMPDIR` on disk): shard 1, 3,331 passed and 7
skipped; shard 2, 3,951 passed and 2 skipped; shard 3, 3,730 passed and
3 skipped (11,012 passed, 12 skipped: round 1's 12; QA's 3 D07 tests
now run). Status left for QA.

### S07-5 The species list (CEN-7)

Status: Done (QA round 3, 2026-12-14: AC1 to AC10 pass, no defect; observations 13 to 15; `docs/qa/sprint-07-report.md`)
Traces: CEN-7, NFR-5, NFR-14, NFR-15, D10, D27, D42, D45, D48, D59, O18, O81; design 6.1 ("Species")

As a landowner, I want my pickers to show the species I count and to add
my own, so that I pick from a short list in the field.

**Acceptance criteria**

1. Given Property details, then a "Species" row follows "Map icons",
   built like it, reading "6 listed" (the species shown in pickers:
   the file's defaults with the property's own choices applied, and the
   listed custom species), and opens "Species" at
   `/properties/<id>/species` (`AppRoutes.species`). While the list
   loads, the row shows its label alone; when the species file can't be
   read, it says "The species list couldn't be loaded." (analyst,
   2026-12-14, S07-5's reading 5). [widget]
2. Given the "Species" screen, then "Shown in pickers" lists the listed
   species (the file's order, then custom species by name) and "Not
   shown" the rest of the bundled list and the unlisted custom species,
   each with a switch and, for a custom species, its kind; turning a
   switch moves the species between the two parts and writes the
   property's row (S07-4 AC10); nothing is ever deleted. The screen's
   "Add a species" button sits under "Shown in pickers", where a new
   species lands, before "Not shown" (analyst, 2026-12-14, S07-5's
   reading 4). [widget]
3. Given "Add a species", then a box asks "Name" (required, 60
   characters, checked as typed) and "Kind" (the file's groups, each
   shown by its name, in the file's order, so "Other" is last; "Other"
   chosen by default; analyst, 2026-12-14, S07-5's reading 1); "Add"
   writes a custom species, listed, whose key is made once and never
   changes; tapping a custom species opens "Edit
   species" with the same fields and "Save", which changes its name and
   kind only. A catalog species' name can't be edited (it is the
   file's). [widget]
4. Given a name already used by another species of the property,
   catalog or custom (compared trimmed and without case), then the box
   advises "Another species is already called Coyote." as a
   Recommendation, and "Add" still saves (O18). "Another species" is
   every species the property has but the one being edited, shown in
   pickers or not, catalog or custom, and the advice names it as it is
   shown ("Coyote" when "coyote " is typed) (analyst, 2026-12-14, S07-5's
   reading 6). [widget]
5. Given the box with a change, when it is left, then the discard
   question shows (D42); a refused or failed write says "The species
   list couldn't be saved." and keeps what was typed. [widget]
6. Given the species picker (`core/widgets/species_picker.dart`), then it
   shows the listed species, then "More species" (the rest of the
   bundled list), then "Add a species"; picking from "More species" lists
   that species for the property and returns it; it is tested on its
   own, with no form. "More species" is a fold, closed when the picker
   opens; opened, it lists the rest of the bundled list in the file's
   order, and "Add a species" follows it (analyst, 2026-12-14, S07-5's
   reading 2). As built, a custom species the user turned off isn't in
   the picker; S07-21 adds the unlisted custom species to the fold
   (S07-5's reading 3, changed). [widget]
7. Given the picker's "Add a species", then it opens AC3's box and, on
   "Add", returns the new species picked. [widget]
8. Given a 320 dp wide screen at 200% text, then the row, the screen, the
   box and the picker don't overflow and every switch and row is at
   least 48 dp high. [widget]
9. Given the species file can't be loaded, then the screen and the
   picker show "The species list couldn't be loaded.", and so does
   Property details' row (AC1). [widget]
10. Given every wait on these surfaces, then what pops, opens or
    announces after it checks that its route is the current one (D48);
    the box and the picker are in `surface_scan.dart`. [widget]

**Notes for the developer**

- The picker and the box are shared by `features/properties/` and
  `features/log/`, so they are in `core/widgets/` (D10); the screen is
  `features/properties/`'s.
- The listed set is the file's `listed` for a species with no row, else
  the row's `listed`; one provider in `core/app/census_providers.dart`
  gives it.
- The "Kind" of an existing custom species can change; its counts keep
  their key, and a changed group changes only how the species is labeled
  and figured from then on (D59).

**Handoff** (developer, 2026-12-13)

What changed (paths under `app/`):

- `lib/core/domain/census/species_list.dart` (new, pure Dart):
  `SpeciesTexts` (every S07-5 text), `PropertySpeciesList.of(catalog,
  rows)` with `shown` (S07-3's `listedSpecies`), `notShown` (the rest of
  the bundled list in file order, then the unlisted custom species by
  name), `moreSpecies` (the bundled rest alone), `listedCount`, `kinds`
  (the file's groups, file order), `defaultKind` (`other`),
  `kindNameOf`, and `sameNameAdvice(name, except:)` (AC4: trimmed,
  without case, against every catalog species and every custom species,
  shown or not; a Recommendation).
- `lib/core/app/census_providers.dart` (new): `propertySpeciesRowsProvider`
  (the rows, watched) and `propertySpeciesListProvider`, the one provider
  of the listed set (the notes).
- `lib/core/app/app_routes.dart`: `AppRoutes.species(propertyId)`;
  `lib/app.dart`: the route `/properties/:propertyId/species`.
- `lib/core/widgets/species_box.dart` (new): `showSpeciesBox` and
  `SpeciesBox`, "Add a species" / "Edit species" (AC3 to AC5). A form
  session (D42) with its `DiscardGuard`; Save through `FormSession.save`;
  a refusal shows over the box (the box has its own messenger) and keeps
  what was typed. "Save" writes the name and the kind only when changed
  (D41); a stored kind this build doesn't know shows as "Other" and is
  kept unless another is picked.
- `lib/core/widgets/species_picker.dart` (new): `SpeciesPicker` and
  `SpeciesPicker.open(context, propertyId:)`, returning a `SpeciesInfo`
  (AC6, AC7).
- `lib/features/properties/species_row.dart` (new): the row, built like
  `MapIconsRow`; `property_details_screen.dart` shows it after "Map icons".
- `lib/features/properties/species_screen.dart` (new): the screen (AC2,
  AC3).
- Tests: `test/core/domain/census/species_list_test.dart`,
  `test/core/app/census_providers_test.dart`,
  `test/core/widgets/species_box_test.dart`,
  `test/core/widgets/species_picker_test.dart`,
  `test/features/properties/species_screen_test.dart` (all new);
  `test/support/species_helpers.dart` (new: a repository that can fail or
  hold, the picker and box on their own, the large-text view);
  `test/support/test_app.dart` (the species file read from disk, and
  `speciesCatalog:` to replace it); `test/support/system_bar_surfaces.dart`
  (three rows: the screen, the box, the picker);
  `test/core/widgets/form_session_qa_test.dart` (its pinned list of forms
  that make a `FormSession` gains `species_box.dart`; every check still
  runs on it).

Each AC and its tests:

1. `species_screen_test.dart` "S07-5 AC1: after "Map icons", built like
   it, it reads "6 listed" ..." (position, "Species\n6 listed" as one
   button, 48 dp, "7 listed" and "1 listed" as rows change, opens
   `SpeciesScreen` at `/properties/<id>/species`), and the AppRoutes test;
   `species_list_test.dart` AC1 tests; `census_providers_test.dart`.
2. `species_screen_test.dart` AC2 tests (order of both parts, a switch on
   every row, kinds on custom rows; switches move species and write rows,
   none deleted); `species_list_test.dart` AC2 tests.
3. `species_box_test.dart` AC3 tests (fields, kinds, "Other" by default,
   60 characters and "Enter a name" as typed, `custom.` + UUID v4 key,
   "Edit species" with "Save" changing name and kind only, key kept);
   `species_screen_test.dart` AC3 tests (from the screen; a catalog
   species can't be edited).
4. `species_box_test.dart` AC4 tests (catalog and custom names, trimmed,
   without case, labeled "Recommendation", "Add" still saves);
   `species_list_test.dart` AC4 tests.
5. `species_box_test.dart` AC5 tests (Cancel, system Back and a tap
   outside, each with "Keep editing" and "Discard"; a kind change asks;
   refused and failed writes); `species_screen_test.dart` AC5 tests (a
   refused or failed switch).
6. `species_picker_test.dart` AC6 tests (order, the fold, custom species,
   a listed pick writes nothing, a "More species" pick lists and returns,
   refused and failed writes, Back), opened with no form.
7. `species_picker_test.dart` AC7 tests.
8. AC8 tests in the box, picker and screen files, light and dark (320 dp,
   2.0x text, Roboto: no overflow or cut text, rows and switches at least
   48 dp, the tap-target, label and contrast guidelines); plus the
   system bar guard's four views for the three new surfaces.
9. `species_screen_test.dart` AC9 tests (screen and row),
   `species_picker_test.dart` AC9 test, `census_providers_test.dart`.
10. `species_screen_test.dart` AC10 tests (S05-18's scan on the three
    files: no problem, no exemption; the three scan keys on the guard's
    list; a late failure on the screen says nothing), and the late-answer
    tests in the box and picker files. The scan test
    (`system_bar_scan_test.dart`) and guard (`system_bar_guard_test.dart`)
    pass with the three new rows.

How to verify: `flutter analyze`; `dart format --set-exit-if-changed lib
test tool`; the files above; then the shards (T4), run one at a time,
all passing: shard 1 of 3, 265 files, 3,729 passed, 6 skipped; shard 2 of
3, 264 files, 3,543 passed, 2 skipped; shard 3 of 3, 264 files, 3,786
passed, 4 skipped.

Readings for the analyst (built as below; none changes an AC):

- "Kind (the file's groups by name)": read as each group shown by its
  name, in the file's order (so "Other" is last), not sorted by name.
- The picker's "More species" is a fold, closed when the picker opens,
  so the field's list stays short; opened, it lists the rest of the
  bundled list in file order, and "Add a species" follows it.
- The picker's "More species" is the bundled list only (AC6, design
  6.1): a custom species the user turned off isn't in the picker until
  it is turned on again on the screen (or added again, with AC4's advice).
- The screen's "Add a species" button sits under "Shown in pickers",
  where a new species lands, before "Not shown" (the design says only
  "and 'Add a species'").
- Property details' row shows only its label while the list loads, and
  "The species list couldn't be loaded." when it can't be read (AC9 names
  the screen and the picker; the row says the same).
- AC4 compares with every species the property has, shown or not,
  catalog or custom, and names the other species as it is shown ("Coyote"
  for "coyote ").

### S07-6 Routes and visible acres (CEN-3)

Status: Done (QA round 6, 2026-12-16: D07-3 fixed, AC1's clause passes; AC1 to AC10 pass (AC2 to AC10 in round 4), no defect open; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, MAP-2, NFR-5, NFR-15, D18, D35, D37, D38, D40, D42, D45, D47, D48, D61, D64, O18, O75; design 6.1 ("Routes and visible acres"), 6.5, 6.6

As a landowner, I want to keep my spotlight route's visible acres with
the route, so that every count on it can work out acres per deer.

**Acceptance criteria**

1. Given a spotlight route's sheet on the Map tab, then it shows a line
   for the measurement in effect on the date the map shows the route for
   (today on today's map, the view's date on a past year's): "420.00
   visible acres, from the beginning", "380.00 visible acres, from Sep 1,
   2026", or "Visible acres not measured yet"; and a "Visible acres"
   button beside "Where it's been". A line of another type shows both
   only once it has a live measurement; a point or an area never. The
   date read, exactly (analyst, 2026-12-14, S07-6's reading 1): a map on
   a date reads that date; a year's map reads the last day the route
   stood that year, which is Dec 31 for a past year, today for the
   current year, and the day before it was taken down when that was
   during the year; a link with a date opens the map on that date only
   when the route stood elsewhere then (S05-12 AC2 (a)), and otherwise
   the sheet is today's and reads today. A route or measurements that
   can't be read say "This feature couldn't be loaded." (existing). A
   measurement whose stored date isn't a real date ('2026-02-30') reads
   "400.00 visible acres, from 2026-02-30", never "from the beginning"
   (S07-6's reading 8). [widget]
2. Given "Visible acres" (`/map-features/<id>/visible-acres`,
   `AppRoutes.routeVisibility`), then it shows the route's name, "The
   map's line is 7.42 miles." (today's shape), and its live measurements
   newest first, each "From Sep 1, 2026 · 380.00 visible acres" or "From
   the beginning · 420.00 visible acres", with its miles driven and its
   notes, the one in effect today chipped "In effect now"; with none,
   "No visible acres yet. Add the route's measurement to work out acres
   per deer." and "Add a measurement". Exactly (analyst, 2026-12-14,
   S07-6's readings 4, 6, 7 and 8): a route or measurements that can't
   be read say "This feature couldn't be loaded." on the screen and in
   the editor; "today's shape" is the route as it last stood when it is
   no longer on the map, and a line this build can't
   read shows no "The map's line is …"; a row whose stored date isn't a
   real date reads its stored text, "From 2026-02-30 · 400.00 visible
   acres"; and a feature that isn't a line, reached only by a typed
   link, shows its name and no line, and "Add a measurement"'s Save is
   refused by the repository ("The measurement couldn't be saved.").
   [widget]
3. Given "Add a measurement", then the editor asks "In effect from" (a
   date, or the switch "From the beginning", on for the route's first
   measurement and off with today's date for later ones), "Visible
   acres", "Miles driven" and "Notes", each checked as typed ("Fields and
   their rules"); "Save" writes the measurement (the route's first with
   its derived id, S07-4 AC9) and returns to the list. "Visible acres"
   is required while the measurement has no readings (empty says "Enter
   acres greater than 0"), since a measurement with neither acres nor
   readings says nothing (design 6.2); "In effect from" is chosen with
   the date picker, which offers no day after today, so "Date can't be
   in the future" is the repository's check alone (analyst, 2026-12-14,
   S07-6's reading 5). [widget]
4. Given a measurement's row, when it is tapped, then "Edit measurement"
   opens with its values and "Save" writes only what changed (D41);
   "Delete measurement" asks "Delete this measurement?" with "Counts from
   Sep 1, 2026 will use the measurement before it, if there is one." (or,
   for the one from the beginning, "Counts before the next measurement
   will have no visible acres.") and soft-deletes it. A measurement
   deleted meanwhile opens as "This measurement was deleted." A
   measurement whose stored date isn't a real date opens with the switch
   off and its stored text ("2026-02-30") in the date field, and a Save
   that picks no date keeps it as stored (D16); turning "From the
   beginning" on for it is S07-20's (analyst, 2026-12-14, S07-6's
   readings 6 and 8). [widget]
5. Given the editor with a change, when it is left, then the discard
   question shows (D42); a refused or failed write says "The measurement
   couldn't be saved." or "The measurement couldn't be deleted." and
   keeps the screen. [widget]
6. Given the measurement's miles and the map's line differing by more
   than 0.10 mile, then the screen advises "The map's line is 7.42 miles;
   this measurement says 8.40." (Recommendation, O18); given the route's
   latest shape dated after its latest measurement, then the screen and
   the sheet advise "The route changed on Jun 1, 2027, after its visible
   acres were measured. Measure again." (Recommendation, based on
   Appendix L). Neither blocks anything. Both are pure functions in
   `census_advice.dart`, tested at the 0.10 mile and same-day edges.
   Exactly (analyst, 2026-12-14, S07-6's readings 2 and 3): the miles
   are compared as shown, in hundredths rounded half up, so 7.30 and
   7.40 say nothing and 7.30 and 7.41 advise; the miles advice shows
   only under the measurement in effect today, against today's line
   (older measurements aren't compared with a line that may since have
   been redrawn). "The route changed on" is the date of the route's last
   change of shape, a place whose line differs from the one before it;
   a route put in on a date ("On the property since") or put back as it
   was ("It's back") hasn't changed. That advice shows on the sheet
   whatever date the map shows, and on the screen. [unit, widget]
7. Given a route deleted as "it should never have been on the map", then
   its measurements go with it and its screen says "This feature was
   deleted."; given "No longer there", then its measurements stay and
   apply to the runs before it left. [widget]
8. Given a route that was redrawn ("It changed", D40), then each date
   keeps reading its own shape and the measurement in effect then (S07-3
   AC2 and AC3); the screen's mapped length is today's shape. [unit]
9. Given the sheet with the new button on a 320 dp screen at 200% text,
   then its buttons wrap, nothing is squeezed or overflows, and every
   button is at least 48 dp high (D47); the screen and the editor too.
   [widget]
10. Given every wait, then D48's route check; the screen, the editor and
    the delete box are in `surface_scan.dart`. [widget]

**Notes for the developer**

- The screen is `features/map/`'s; the count's form reaches it through
  `AppRoutes.routeVisibility` (S07-8), as the log and the map features
  already reach each other (D10).
- "Which measurement a date reads" is S07-3 AC3; the screen shows the
  measurements in that order and says which applies today, and the
  sheet's line names the one on the view's date (design 9).
- No list of routes is built (O75).
- Readings are S07-16's (optional). Until then a measurement holds acres
  only, and a measurement with readings made on another phone shows
  "From 78 visibility readings" and can be edited for its date, miles
  and notes, its readings kept (D41).

**Handoff (developer, 2026-12-13).**
- Files (new unless named), under `app/`:
  `lib/core/domain/census/census_advice.dart` (AC6: `routeMilesAdvice`,
  `routeShapeChangedOn`, `latestMeasurement`, `routeChangedAdvice`);
  `lib/core/domain/census/visible_acres.dart` (the texts as
  `VisibleAcresTexts`, the sheet's line, the rows, "The map's line is …",
  the delete box's text, `newestFirst`, `routeDateShown` (AC1's date)
  and `routeLineToday` (AC2, AC8)); `lib/core/app/route_visibility.dart`
  (`routeMeasurementsProvider`, `routeRuleMeasurements`,
  `routeFeatureProvider`: a new file so S07-5's `census_providers.dart`
  isn't touched; S07-8's route picker can read them);
  `lib/features/map/visible_acres_screen.dart`,
  `lib/features/map/measurement_editor.dart`;
  `lib/features/map/feature_sheet.dart` (the line under the length, its
  advice, the button after "Where it's been"); `lib/core/app/app_routes.dart`
  (`routeVisibility`, `newRouteMeasurement`, `editRouteMeasurement`, next
  to `featurePhoto`); `lib/app.dart` (one `GoRoute` with `new` and
  `:measurementId` under it, after the feature form's).
- Tests: `test/core/domain/census/census_advice_test.dart` (AC6, the
  0.10 mile and same-day edges), `visible_acres_test.dart` (AC1's texts
  and date, AC2, AC4's text, AC8);
  `test/features/map/feature_sheet_visible_acres_test.dart` (AC1, AC6 on
  the sheet, AC9 for the sheet), `visible_acres_screen_test.dart` (AC2,
  AC6, AC7, AC9), `measurement_editor_test.dart` (AC3, AC4, AC5, AC9,
  AC10's scan with its mutations); shared helpers in
  `test/support/route_visibility_helpers.dart`; AC10's three routes and
  the delete box are rows of `test/support/system_bar_surfaces.dart` (the
  list `surface_scan.dart` checks against), opened with a route and a
  measurement seeded by the row. `test/core/widgets/form_session_qa_test.dart`'s
  list of every form that makes a `FormSession` gains the editor (its
  checks then hold for it too; nothing else in the file changed).
- How to verify: `flutter test test/core/domain/census
  test/features/map/feature_sheet_visible_acres_test.dart
  test/features/map/visible_acres_screen_test.dart
  test/features/map/measurement_editor_test.dart
  test/system_bar_guard_test.dart`; the five new files also pass with
  `TZ=Australia/Sydney`. On the phone: draw a spotlight route, open its
  sheet, "Visible acres", "Add a measurement".
- Readings made (analyst, please settle):
  1. AC1, "the view's date on a past year's": a year's map reads the last
     day the route stood that year: Dec 31 of a past year, today for the
     current year, and the day before it was taken down when that was
     during the year (`routeDateShown`). A map on a date reads its date.
     A link with a date opens the map on that date only when the route
     stood elsewhere then (S05-12 AC2 (a)); otherwise the sheet is
     today's and reads today.
  2. AC6, "the route's latest shape dated after its latest measurement":
     read as the date of the route's last change of shape (a place whose
     line differs from the one before it). A route put in on a date
     ("On the property since") or put back as it was ("It's back") hasn't
     changed, so a measurement from the beginning isn't asked to be
     measured again for them. The advice shows on the sheet in every
     view.
  3. AC6, the miles: compared as shown, in hundredths rounded half up,
     so 7.30 and 7.40 say nothing and 7.30 and 7.41 advise; shown only
     under the measurement in effect today (the latest), compared with
     today's line. Older measurements aren't compared with today's line,
     which may since have been redrawn (that is the other advice).
  4. AC2, "today's shape": a route no longer on the map is measured as
     it last stood; a line this build can't read shows no "The map's
     line is …".
  5. AC3: "Visible acres" is required in the editor (empty says "Enter
     acres greater than 0"), since a measurement with neither acres nor
     readings says nothing (design 6.2). "In effect from" is chosen with
     the date picker, which offers no day after today, so "Date can't be
     in the future" can't be reached from the form (the repository still
     checks it, S07-4).
  6. Two texts not in "Texts and labels", for cases a user reaches only
     by a link: "This feature couldn't be loaded." (the sheet's, when the
     route or its measurements can't be read) and "This measurement was
     deleted." (the editor of a measurement deleted on another phone).
  7. A screen for a point or an area isn't refused by the route: the
     screen shows its name and no line, and "Add a measurement"'s Save is
     refused by the repository ("The measurement couldn't be saved.").
     Only a hand-made link reaches it.
  8. A stored date this build can't read (`2026-02-30`, D16; QA round
     2's observation 7) is never read as "from the beginning": the
     screen, the sheet and the delete box read the stored text
     (`VisibilityMeasurement.effectiveFrom`), so its row says "From
     2026-02-30 · 400.00 visible acres" and its editor opens with the
     switch off and "2026-02-30" in the date field (widget test "S07-6 AC2
     (QA observation 7)" in `visible_acres_screen_test.dart`; unit test in
     `visible_acres_test.dart`). It is kept on Save unless a date is picked; turning "From the
     beginning" on for such a row writes nothing for the date, because
     `MeasurementFields` can't tell that row's date from "from the
     beginning" (S07-4's D41 comparison). Reachable only from another
     version's data.
- Not built here: the readings calculator (S07-16), and no list of
  routes (O75).
- Checks (from `app/`, at base `c9d143f`): `flutter analyze` no issues;
  `dart format --set-exit-if-changed lib test tool` clean; the committed
  shards one at a time, `dart run tool/test_shards.dart --shard k --of 3
  --run`: shard 1, 3,871 passed and 8 skipped; shard 2, 3,392 passed and
  1 skipped; shard 3, 3,800 passed and 3 skipped. (A first shard 2 run
  failed one of this story's tests, which compared two rows in the
  repository's order; both rows share the test clock's created time, so
  that order is by random id. The test now compares them as a set. A
  first shard 3 run failed `form_session_qa_test.dart`'s list of forms,
  which the editor joined; see above.)

**Fixed D07-3 (developer, 2026-12-15).** QA round 4 had failed AC1
on one clause (D07-3, minor: the sheet showed no line and no message
when the route's measurements couldn't be read). `_routeAcres` in
`lib/features/map/feature_sheet.dart` now reads the provider's error
apart from loading: measurements that can't be read put the sheet's
"This feature couldn't be loaded." (now `FeatureSheetTexts.loadFailed`,
also used where the sheet already said it) in the visible acres line,
and the sheet has no "Visible acres" button. This holds for any line,
not only a spotlight route, since whether a road has a measurement
can't be known (a reading; the rest of the sheet still shows). Tests:
QA's "QA S07-6 AC1 (round 4, D07-3) …" in
`test/features/map/feature_sheet_qa_test.dart`, its `skip` removed, and
"S07-6 AC1 (D07-3): a spotlight route's line says … a road's line says
it too" in `feature_sheet_visible_acres_test.dart` (an `Exception`, the
button gone, a road); both failed before the fix and pass after. Both
files also pass with `TZ=America/Chicago` and `TZ=Australia/Sydney`; the
committed shards' counts are in S07-11's handoff (the same batch).

### S07-7 Census in "Log work" and on the entry screens

Status: Done (QA round 4, 2026-12-15: AC1 to AC13 pass, no defect; QA round 1's observation 3 closed; observations 16 and 17; `docs/qa/sprint-07-report.md`)
Traces: CEN-1 (a custom survey), CEN-8, LOG-1, LOG-2, LOG-5, LOG-7, LOG-8, LOG-9, PLN-11, NFR-3, NFR-14, NFR-15, D10, D31, D41, D42, D45, D48, D57, D59, O75; design 6.1, 6.4

As a landowner, I want to log census work from "Log work" with its
counts, so that the counts and the work are one record.

The frame every census form uses, proven with the simplest kind,
"Other survey".

**Acceptance criteria**

1. Given `/log/new` with a practice, then the form is chosen at the
   route by `censusFormFor` (S07-3 AC13) from the practice's
   `catalogKey`, through `census_parts.dart`'s map of the kinds built:
   a kind whose part is built opens the Log work form with that part; a
   kind not built yet, or none, opens the Log work form with the row
   (AC4). Given `/log/<id>/edit`, then the form follows what the entry
   has (`censusKindOf`), never its practice. (Analyst, 2026-12-16,
   readings 3 and 4: a kind the practice names whose part isn't built
   is "a census practice without a kind", so the row offers the kinds
   built. "Edit entry" of an entry whose detail row is of a kind this
   build has no part for is the plain form without the row, its activity
   locked to Census; its Save writes the entry's fields through
   `EntryService` and leaves the detail row as stored.) [widget]
2. Given the five ways to `/log/new` ("Pick a practice"; Home's
   "Scheduled in …" and "Overdue practices" rows; the Agenda's row;
   the map sheet's "Log work here"; a chore notification's route as
   v0.6.0 wrote it in `chore_reminders.dart`), with a test-only map in
   which `spotlight_counts` opens the Other survey part, then each opens
   the form the map names. (S07-8, S07-10 and S07-11 repeat this with
   their own parts.) [widget]
3. Given a saved plain entry under "Spotlight counts" (made before
   v0.7.0), when "Edit entry" opens it, then it is the plain Log work
   form with the row, and saving it changes its fields and adds no
   survey. [widget]
4. Given the Log work form, then the row "Add counts or a harvest
   record" shows at its top while the activity is Census and "Date
   range" is off, for a new entry (unplanned census work, a census
   practice typed by hand, the catalog's census practices without a
   kind) and a saved plain census entry; it hides when "Date range" is
   turned on or the activity changes. Tapping it offers the kinds built
   ("Other survey" here; each later story adds its own), except on a
   saved entry whose practice's `catalogKey` names a kind, where that
   kind is added without asking (design 6.4). Once a kind is added, the
   activity stays Census and "Date range" is hidden. [widget]
5. Given the Other survey part, then it shows "Survey name", proposed
   once from the planned practice's description (empty for unplanned
   work) and required, and the counts table: one row a species (the
   picker of S07-5 for "Count another species"), one number field a
   class of the species' label set ("Fields and their rules"), and the
   sums as stored. [widget]
6. Given a census form, then the census part comes first; it has one
   "Date" and no "Date range"; "Performed by" reads "Observers"; the
   entry's amount ("Counts as", proposed once by S07-3 AC15 when empty),
   hours, cost and receipts sit under "More details", closed at first
   and open when any of them has a value; "What was done" for unplanned
   work is proposed "Census survey" when it is empty. (Analyst,
   2026-12-16, readings 1, 2 and 9: "first" is first after the form's
   heading: the practice for planned work; for unplanned work "Activity"
   and "What was done" stay at the top, "Activity" locked to Census once
   a kind is added, and the row sits in the same place. "Open when any
   of them has a value" means a value of the user's: an amount the form
   proposed isn't one, so a new survey under a practice counted "each"
   opens with the fold closed and "Counts as" holding 1. "Observers"
   replaces "Performed by" on the census form only; the Entry screen
   keeps "Performed by" and "Amount", for the owner's text review.)
   [widget]
7. Given "Save" on a census form, then it saves through `CensusService`
   with the values the form opened with (S07-4 AC1 to AC3), ends the
   form's session (D42) and returns as the Log work form does today; a
   refused or failed save shows "The entry couldn't be saved." and
   keeps the form. Leaving with a change to any field, counts included,
   asks the discard question. [widget]
8. Given the Entry screen of an entry with a detail row, then a census
   part under the entry's fields shows the kind's heading, the survey's
   name, and its counts as "Texts and labels" gives them, "Unknown
   species" and "Other" included; a plain entry shows none. (Analyst,
   2026-12-16, readings 7 and 8: classes counted 0 are left out, as on
   the tile; a species of several classes with one counted still shows
   its total, "Feral hog: 2 sows (2)"; "a species with one class" is a
   one-class label set, "Songbirds: 12". Unknown species are added up
   into one part, "Unknown species: 5", closing QA round 1's
   observation 3.) [widget]
9. Given "Delete entry" on a census entry, then its question adds "Its
   counts are deleted with it." (or names them with its photos and
   documents, "Texts and labels"); after the delete, "Undo" restores the
   entry with its census rows (S07-4 AC6). [widget]
10. Given the Entries tab, Home's "Recent entries" and a map feature's
    "Log entries", then each census entry's tile carries its census line
    (S07-3 AC16), read from one query for the whole list (S07-4 AC7),
    not one per tile. (Analyst, 2026-12-16, readings 5 and 6: the query
    covers the list's entries whose activity is Census, plain ones
    included, since any may gain a detail row; a list with none reads
    nothing. Home's "Recent entries" and the Entries tab share one query
    for the year; a feature's "Log entries" is one query whatever years
    its entries are in. When the lines can't be read, the list still
    shows, without them; the Entry screen's part then says "This entry
    couldn't be loaded.", and the counts table and the part say "The
    species list couldn't be loaded." when the species file can't be
    read.) [widget, unit]
11. Given the census form and the Entry screen on a 320 dp screen at
    200% text, then the counts table scrolls sideways, no field is
    squeezed below its width or overflows, and every field and button
    is at least 48 dp high. (Analyst, 2026-12-16, reading 10: a cell
    keeps a width of 132 dp times the text size, room for
    "Unidentified"; a cell refuses "12.0" with its message ("Fields and
    their rules"), not by a keyboard filter.) [widget]
12. Given census entries, then they count as any entry: "Spotlight
    counts, 3 each" reads "2 of 3 each" after two runs and Done after
    three, and Census is one activity of the 3 of 7 however many kinds
    are logged; an entry for 2026 logged in 2027 shows "Late"; unplanned
    census work shows "Unplanned" and doesn't count (PLN-11); a date in
    a year the plan doesn't cover gets the existing advice. [widget]
13. Given `test/core/layers_test.dart`, then there is no
    `features/census/`, and no feature imports another (D10); the
    kind's choice box is in `surface_scan.dart`; every wait is followed
    by D48's check. [unit]

**Notes for the developer**

- `entry_form_screen.dart` is 1,456 lines: it gains one place for a
  census part, which gives its inputs to the form's one session (D42),
  and otherwise stays as it is. A form with a part saves through
  `CensusService`, a form without through `EntryService` as today.
- One file per kind under `features/log/census/`, and `census_parts.dart`
  maps a kind to its part, so S07-8, S07-10 and S07-11 each add a file
  and a line.
- The proposed survey name, amount and "What was done" are proposals:
  each is set once when the part is added, and the user's text then
  stays.
- **If S07-7 is too large for one story,** its second half (AC8, AC9 and
  AC10: the Entry screen's part, the delete and the tile's line) becomes
  a story numbered after S07-18, S07-19, with the same criteria; the
  first half (AC1 to AC7 and AC11 to AC13) is S07-7 (design 9).

**Handoff** (developer, 2026-12-14)

Built whole: no split, no S07-19. Paths under `app/`.

What changed:

- `lib/features/log/census/` (new, one file per kind): `census_part.dart`
  (`CensusPart`, a `ChangeNotifier` with its inputs, its detail fields as
  opened and now, its counts as opened and now; `CensusPartSetup`);
  `census_parts.dart` (`builtCensusParts`, today `{otherSurvey:
  OtherSurveyPart.new}`, and `censusPartsProvider`, which a test
  overrides: AC2's test-only map; S07-8, S07-10 and S07-11 each add a
  line); `other_survey_part.dart` ("Survey name" and the counts table);
  `counts_table.dart` (`CountsTableController`, `CountsTable`: one row a
  species from S07-5's `SpeciesPicker`, one number field a class, the sums
  as stored, scrolling sideways); `kind_choice_sheet.dart`
  (`showKindChoice`, `KindChoiceSheet`); `census_entry_view.dart` (the
  Entry screen's part).
- `lib/features/log/entry_form_screen.dart`: one place for a census part
  (`_part`). `_openCensus` chooses at the route: new work by
  `censusFormFor(planned.catalogKey)`, "Edit entry" by what the entry has
  (`EntryCensus.kind`, `censusKindOf`), a kind with no part built giving
  the plain form. The row (`_CensusRow`), its choice, `_setPart` (activity
  stays Census, no "Date range", the proposals once), "More details"
  (`_MoreDetails`: "Counts as", hours, cost, receipts; kept built while
  closed, so Save checks them, and opened by Save when one has an error).
  The part's inputs join the form's one session (D42). A form with a part
  saves through `CensusService` (`_writeCensus`: `add`, or `update` with
  the values it opened with, D41); without, through `EntryService` as
  before. To place the part and the fold without a second copy of each
  field, the build's field list moved into `_fields` and the write's
  `EntryFields` into `_entryFields`, each widget and value as it was.
- `lib/features/log/entry_screen.dart`: the census part under the entry's
  fields; "Delete entry"'s question names the counts or harvest details;
  its two waits now check the route (D48, `SheetAsking`).
- `lib/core/app/census_providers.dart`: `entryCensusProvider` (an entry's
  survey with its totals, or its harvest record); `censusSummariesProvider`
  and `censusLinesProvider` (a list's lines, from S07-4 AC7's
  `watchSummaries`, one query for the list's census entries);
  `watchCensusLines` for the row providers.
- `lib/core/domain/entry_list.dart`: `EntryRow.censusLine`, `entryRows`'s
  `censusLines`. `lib/core/app/year_providers.dart` (`entryRowsProvider`:
  the Entries tab and Home's "Recent entries") and
  `lib/features/map/feature_sheet.dart` (`featureEntryRowsProvider` only,
  one hunk near the top, away from S07-6's `_Buttons`) read the lines;
  `lib/core/widgets/entry_tile.dart` shows them.
- `lib/core/domain/census/census_texts.dart` (new): the row's, the kinds'
  and the form's words. `census_line.dart`: `surveyCountLines` (the Entry
  screen's lines) and QA round 1's observation 3 (unknown species added
  up into one part). `lib/core/domain/photos/photo_messages.dart`:
  `deletedWithText(census:)`.
- `lib/core/data/census_service.dart`: `update` with no detail row as
  opened and one now adds it after the entry's changed fields, in the
  same transaction (the row on a saved plain entry, saved with the
  entry's own changes). One case in `_applyDetail`.
- Observation 9: the row shows only while the entry has no detail row (a
  kind not built included; such an entry also keeps its activity
  Census), and Save is one-shot (the form's session refuses a second
  Save while one runs; the tests tap twice in one frame and again while
  the write waits).

Tests, by AC (new files under `test/features/log/census/` unless named):

1. `census_form_test.dart`, group "S07-7 AC1" (4 tests) and one more (an
   unplanned entry with a kind not built).
2. `census_paths_test.dart` (5 tests: "Pick a practice"; Home's
   "Scheduled in December" and "Overdue practices"; the Agenda; a chore
   notification tapped with v0.6.0's route; "Log work here" on a
   spotlight route, with the route as its place).
3. `census_form_test.dart`, group "S07-7 AC3" (1 test, under the test map,
   so the form follows the rows, not the practice).
4. `census_form_test.dart`, group "S07-7 AC4" (8 tests, observation 9's
   included); `test/core/data/census_service_test.dart`, group "S07-7 AC4,
   AC7" (3 tests).
5. `census_form_test.dart`, group "S07-7 AC5" (6 tests).
6. `census_form_test.dart`, group "S07-7 AC6" (5 tests);
   `test/core/domain/census/census_texts_test.dart` (4 tests).
7. `census_form_test.dart`, group "S07-7 AC7" (11 tests: the double taps,
   refused and failed Saves, D41's opened values with another phone's
   line and another writer's notes, the discard question).
8. `census_entry_view_test.dart`, group "S07-7 AC8" (6 tests);
   `test/core/domain/census/census_line_test.dart`, groups "S07-7 AC8"
   and observation 3's (5 tests).
9. `census_entry_view_test.dart`, group "S07-7 AC9" (5 tests: the texts,
   with photos, a harvest record, a plain entry, "Undo");
   `test/core/domain/photos/photo_item_test.dart` (1 test).
10. `test/core/widgets/entry_tile_test.dart` (4 tests: Entries, Home,
    a feature's "Log entries", a line that follows a tap; each counts the
    summary queries); `test/core/app/census_providers_test.dart`, group
    "S07-7 AC10" (3 tests); `test/core/domain/entry_list_test.dart` (1
    test).
11. `census_form_test.dart`, group "S07-7 AC11" (2 tests, light and dark);
    `census_entry_view_test.dart`, group "S07-7 AC11" (2 tests).
12. `census_progress_test.dart` (6 tests).
13. `census_scan_test.dart` (5 tests); `test/support/system_bar_surfaces
    .dart` gains the choice's row (the guard's list; the story's notes
    call it `surface_scan.dart`, as S07-5's did).

Shared helpers: `test/support/census_form_helpers.dart` (new).

How to verify: `flutter test test/features/log/census
test/core/widgets/entry_tile_test.dart test/core/app/census_providers_test.dart
test/core/data/census_service_test.dart test/core/domain/census
test/core/domain/entry_list_test.dart test/core/domain/photos/photo_item_test.dart`;
then the system bar guard and scan tests.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed (no
table changed). Committed shards, one at a time, `TMPDIR` on disk
(`dart run tool/test_shards.dart --shard k --of 3 --run`): shard 1 of 3,
270 files, 3,662 passed and 7 skipped; shard 2 of 3, 270 files, 3,765
passed and 4 skipped; shard 3 of 3, 269 files, 3,751 passed and 4
skipped. The story's date tests (`test/features/log/census`,
`entry_tile_test.dart`, `census_providers_test.dart`,
`entry_list_test.dart`) also with `TZ=Australia/Sydney`: 85 passed.

Readings for the analyst (built as below; none changes an AC):

1. "The census part comes first": first after the form's heading. For
   planned work the heading is the practice; for unplanned work it is
   "Activity" and "What was done", which stay at the top, with "Activity"
   locked to Census once a kind is added. The row sits in the same place.
2. "More details ... open when any of them has a value": a value of the
   user's. The amount the form proposed (S07-3 AC15) isn't one, so a new
   survey under a practice counted "each" opens with the fold closed and
   "Counts as" holding 1.
3. A kind the row offers that the practice names but isn't built yet
   ("Spotlight counts" until S07-8) is "a census practice without a
   kind": the row offers the kinds built, as "Every commit is safe" says.
4. "Edit entry" of an entry whose detail row is of a kind not built (a
   spotlight survey written by a later build) is the plain form without
   the row (observation 9), its activity locked to Census; its Save writes
   the entry's fields through `EntryService` and leaves the detail row.
5. AC10's one query covers the list's entries whose activity is Census,
   plain ones included (any may gain a detail row). A list with none reads
   nothing. When the lines can't be read, the list still shows, without
   them; the Entry screen's part says "This entry couldn't be loaded." and
   the counts table and the part "The species list couldn't be loaded."
   when the species file can't be read (existing texts).
6. Home's "Recent entries" and the Entries tab share one query (the same
   year's rows); a feature's "Log entries" is one query whatever years its
   entries are in.
7. The Entry screen's counts: classes of 0 left out, as on the tile; a
   species of several classes with one counted still shows its total
   ("Feral hog: 2 sows (2)"). The harvest record's part is its heading and
   its tile line until S07-11.
8. QA round 1's observation 3: done ("5 unknown species"; "Unknown species:
   5" on the Entry screen).
9. "Performed by" reads "Observers" on the census form only; the Entry
   screen keeps "Performed by" and "Amount".
10. The counts table's cells keep a width of 132 dp times the text size,
    room for "Unidentified", and the table scrolls sideways; a cell
    refuses "12.0" by its message rather than by a keyboard filter.

### S07-8 The count's form (CEN-1, CEN-3)

Status: Done (QA round 7, 2026-12-17: D07-4 and D07-5 fixed; AC2 and AC3 pass in full, AC1 and AC4 to AC11 passed in round 5; no defect open; observations 18 and 19 (round 5) and 24; `docs/qa/sprint-07-report.md`)
Traces: CEN-1, CEN-3, LOG-1, LOG-2, LOG-14, NFR-14, NFR-15, D2, D19, D37, D41, D42, D61, D64, O78; design 6.1 ("A spotlight count", "The count's form"), 6.4, 6.6

As a landowner, I want to record a spotlight count's route, times,
weather and counts, so that the run is complete for TPWD.

**Acceptance criteria**

1. Given the five ways to `/log/new` (S07-7 AC2) with the real map and a
   "Spotlight counts" practice, then each opens the count's form; the
   row on a plain census entry now offers "Spotlight count" too. [widget]
2. Given a new count's form, then the date (today), the route (the
   property's last count's route, or the line "Log work here" named)
   and the observers (the last count's) come first, filled in; then
   TPWD's two counting rules as sourced advice (Appendix L); then the
   counts table (S07-7), the start and end times, the weather, and "More
   details". With nothing to propose, each is empty. (Analyst,
   2026-12-16, readings 1 and 2: the order is Date, Route, Observers,
   the counting rules, the counts table, Start time and End time, the
   weather, the entry's Notes and Photos, then "More details". A count
   shows no "Location on map": "Route" is its place, and points or areas
   the entry names stay linked, unseen on the form and listed on the
   Entry screen's "Location on map". "The last count" is the property's
   latest live spotlight survey of a live entry by the survey's
   `created_at`, then entry id; its route is proposed only when it is
   one live line on the map on the count's date. A line the form already
   names ("Log work here" on a line, or a line chosen under "Location on
   map" before the count is added) is the route, and the last count's
   route doesn't join it (D07-5); on a point or an area, the last count's
   route joins it. The proposals are read before a new form shows and
   kept once it shows, and aren't a change (D42); "Edit entry" proposes
   nothing.) [widget]
3. Given "Route", then its picker lists the property's lines on the
   count's date, spotlight routes first, each "North Loop · 7.70 miles
   · 420.00 visible acres" (or "· No visible acres"), and "No route";
   choosing one changes only that link: the entry's other features stay
   (D41). (Analyst, 2026-12-16, reading 7: the picker's title is
   "Route"; a line with no miles on that date reads "North Loop · No
   visible acres". "The entry's other features stay" includes a link
   another writer added while the form was open (D07-4).) [widget]
4. Given "Start time" and "End time", then each is a time of day or
   empty; an end earlier than the start is accepted with "Ends after
   midnight" under it (O78), and the Entry screen shows "10:40 PM to
   12:50 AM (2 h 10 min)". (Analyst, 2026-12-16, reading 7: each time
   has a clear button, "Clear start time" and "Clear end time"; a time
   set and cleared again is no change.) [widget]
5. Given the weather fields, then each is checked as typed ("Fields and
   their rules"); "Wind direction" offers its ten words. (Analyst,
   2026-12-16, readings 7 and 8: "Wind direction" also offers "None"
   (not recorded); a stored word this build doesn't know is shown as
   stored and kept (D16). The wind and cloud advice under the fields
   shows only for a value in range; out of range, the field's error
   shows alone.) [widget]
6. Given a count, then its advice shows on the form and on the Entry
   screen (design 6.6), each a pure function in `census_advice.dart`
   tested at its edges: "Acres per deer needs the route's visible
   acres." with "Add visible acres" (opening S07-6's screen for the
   route) when it has one route and no measurement on its date, and
   without the button when it has no route; "This count names two
   routes. Remove one."; "Two counts of North Loop on Aug 12. …"; "The
   route changed on …"; the wind and cloud advice over 20 mph and 50%
   (may be cut, "Release conditions"); and "This count ran 9 h 40 min.
   Check the times." over 6 hours. None blocks Save. (Analyst,
   2026-12-16, readings 4 to 6: the acres advice shows, with one route,
   when the count's date has no visible acres (no measurement in effect,
   or one giving none); with several routes, only their own advice
   shows; "Add visible acres" pushes S07-6's screen over the form or the
   Entry screen; for a deleted route, see S07-24. "The route changed on
   …" shows on a count dated on or after the change; a count before it
   read the shape and measurement of its night. With three or more
   counts: "3 counts of North Loop on Aug 12. If they are one count,
   delete one: each adds its acres."; a count naming several routes has
   no route of its own and matches none.) [unit, widget]
7. Given the Entry screen of a count, then its part shows the time,
   "North Loop · 7.70 miles", the weather line and notes, and the counts;
   the route's link opens the map on the run's date
   (`AppRoutes.mapFeature(on:)`). (Analyst, 2026-12-16, readings 7 and
   10: the count's own part replaces S07-7's generic part for the kind,
   and its counts read as S07-7's, "Feral hog: 2 unidentified (2)"; with
   only an end time the line reads "Ended 11:52 PM"; whole hours read
   "7 h"; the weather line uses "Wind calm" and "Wind 6 mph variable".
   A deleted route reads "North Loop (deleted)" and opens nothing.)
   [widget]
8. Given "Save" on a count's form opened from "Edit entry", then the
   counts are saved as differences (S07-4 AC3), and lines added by a
   tally meanwhile (simulated) are kept. [widget]
9. Given "Counts as" under "More details", then it is proposed once
   (S07-3 AC15): 1 for a practice counted `each`, the run's miles for
   one counted in `miles`, blank otherwise; the user's value stays.
   (Analyst, 2026-12-16, reading 3: the miles are the proposed route's
   on the count's date (the measurement's miles, else the map's),
   proposed when the part is added and again when a route is chosen
   while "Counts as" is empty, on a new count only; a typed value stays.
   S07-23 extends "empty" to "still holding what the form proposed"
   (QA's observation 18).) [widget]
10. Given a count's date moved to a year the plan doesn't cover, then
    the entry's existing advice shows; moved to another year, the run
    joins that year's season (S07-12). (Analyst, 2026-12-16, reading 9:
    S07-8 tests the move as the entry's date and census year with its
    survey kept; the season shown is S07-12 AC6's.) [widget]
11. Given the count's form on a 320 dp screen at 200% text, then the
    table scrolls and no field is squeezed; the discard question shows
    after any change (D42). [widget]

**Notes for the developer**

- "The last count" is the property's latest live spotlight survey's
  entry, by `created_at`: no setting is stored for it.
- The form's "Route" is the entry's one linked line (D61), saved as a
  link added and one removed. A run that already has several lines
  shows them all with the advice, and choosing one route removes the
  other lines only, leaving points and areas.
- "Start counting" is S07-9's: until it lands, a count is entered as a
  past count, by typing the table and tapping "Save".

**Handoff** (developer, 2026-12-14)

Built on `876f551`. Every AC is built, the wind and cloud advice
included (not cut). Paths under `app/`.

What changed:

- `lib/features/log/census/` (new files): `count_part.dart`
  (`CountPart`: the count's part; `CountProposals` and
  `countProposalsProvider`, what a new count proposes); `route_field.dart`
  ("Route", its advice and "Add visible acres"; the picker
  `showRoutePicker` / `RoutePickerSheet`; `routeChoices`,
  `routeAcresOn`, `countRouteAdvice`); `count_times.dart` ("Start time",
  "End time", "Ends after midnight", the length advice);
  `weather_fields.dart` (the five weather fields, the wind and cloud
  advice); `count_view.dart` (`CountView`, the Entry screen's part).
- `census_parts.dart`: the count's line in `builtCensusParts`, and two
  maps beside it, `censusProposals` (a kind's proposals, read before a
  new form shows) and `censusEntryViews` (a kind's own Entry screen
  part). S07-10 and S07-11 add a line to whichever they need.
- `census_part.dart`, additive: `CensusPartSetup.host` and `.proposals`;
  `CensusFormHost` (the form's date, entry id, features, "Performed by"
  and `proposeAmount`); `CensusFormSlots`; `CensusPart.propose()` and
  `CensusPart.layout()`, whose default is S07-7's order, so Other survey
  is unchanged.
- `census_entry_view.dart`: a kind in `censusEntryViews` shows its own
  part (one `if`).
- `lib/features/log/entry_form_screen.dart`: `_EntryFormState` implements
  `CensusFormHost`; a part lays out the form's fields (`part.layout`);
  `_setPart` calls `part.propose()` before the amount's proposal;
  `EntryFormScreen` waits for the census proposals of census work before
  the form shows (so D42's snapshot holds them) and keeps them once shown.
- `lib/core/domain/census/`: `count_texts.dart` (new: the labels, time,
  route, weather lines and picker rows, `durationText`); `count_runs.dart`
  (new: `LoggedRun`, `lastLoggedRun`, `runsOnRoutes`, `withRoute`);
  `census_advice.dart` (additive, after S07-6's: `countingRulesAdvice`,
  `countAcresAdvice`, `severalRoutesAdvice`, `sameRouteSameDateAdvice`,
  `countRouteChangedAdvice`, `countWindAdvice`, `countCloudAdvice`,
  `countLengthAdvice`).
- `lib/core/data/repositories/census_survey_repository.dart`:
  `watchSpotlightRuns(propertyId)` (one joined query: live spotlight
  surveys of live entries, with date, observers, created time and live
  links). `lib/core/app/census_providers.dart`: `spotlightRunsProvider`
  (appended).
- `test/support/system_bar_surfaces.dart`: the route picker's row (the
  guard's list; the story's notes say `surface_scan.dart`, as S07-5's and
  S07-7's did).

Tests, by AC (under `test/`; new files unless named):

1. `features/log/census/census_paths_test.dart`, group "S07-8 AC1" (6:
   the five paths with the built map, "Log work here" with the route as
   "Route", and the row offering "Spotlight count").
2. `features/log/census/count_form_test.dart`, group "S07-8 AC2" (5: the
   order and proposals, no discard question for proposals; "Log work
   here" on a line and on a point; nothing to propose; a last route off
   the map that day; the form keeps what it opened with, failing before
   the keep was added).
3. `count_form_test.dart`, "S07-8 AC3" (3: the picker's rows, order and
   date; a route changes only the line links; several lines);
   `core/domain/census/count_runs_test.dart` (3);
   `core/data/census_survey_repository_test.dart`, group "S07-8" (2).
4. `count_form_test.dart`, "S07-8 AC4" (2: 10:40 PM to 12:50 AM with
   "Ends after midnight", stored 1360 and 50 on the night it started, and
   the Entry screen's line; times emptied); `core/domain/census/
   count_texts_test.dart` (9: times, lengths, routes, weather).
5. `count_form_test.dart`, "S07-8 AC5" (3: each field at both ends and one
   past, "72.0", text; the ten words and saving; an unknown word kept).
6. `core/domain/census/census_advice_test.dart`, the "S07-8" groups (14,
   each rule at its edges: 20/21 mph, 50/51%, 6 h/6 h 1 min, an end after
   midnight, same day/next day, measured on the change day);
   `count_form_test.dart`, "S07-8 AC6" (5: no route, a route without acres
   and "Add visible acres" opening S07-6's screen, two counts, the route
   changed, weather and length with Save not blocked);
   `features/log/census/count_view_test.dart`, "S07-8 AC6" (2).
7. `count_view_test.dart`, "S07-8 AC7" (3: the lines; the route's link
   opening the map on the count's date, with the visit card; "No route",
   "Started …", "Wind calm", "Nothing counted").
8. `count_form_test.dart`, "S07-8 AC8" (1: differences, a tally's lines
   kept).
9. `count_form_test.dart`, "S07-8 AC9" (4: 1 each and the user's value;
   miles proposed with the route and on choosing one; blank for
   unplanned work; never on "Edit entry").
10. `count_form_test.dart`, "S07-8 AC10" (1).
11. `count_form_test.dart`, "S07-8 AC11" (2, light and dark).

Also changed (S07-7's tests, nothing weakened): four tests that used the
built parts to stand for "a kind not built" (the count) now give
`otherSurveyOnly` (`test/support/census_form_helpers.dart`), with a dated
comment. Shared helpers: `test/support/count_form_helpers.dart` (new;
its clock is 3 PM local time, so today is Nov 28 in every zone).

How to verify: `flutter test test/features/log/census
test/core/domain/census test/core/data/census_survey_repository_test.dart
test/core/system_bar_scan_test.dart test/system_bar_guard_test.dart`. On
the phone: "Log work", "Spotlight counts", choose a route, type the
table and the times 10:40 PM to 12:50 AM, Save, open the entry.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed (no
table changed). The story's tests (the seven files above) pass with
`TZ=UTC`, `TZ=America/Chicago` and `TZ=Australia/Sydney` (86 each).
Committed shards, one at a time, `TMPDIR` on disk (`dart run
tool/test_shards.dart --shard k --of 3 --run`; shards 2 and 3 with
`-- --concurrency=2`, after a run was killed for want of memory):
shard 1 of 3, 273 files, 3,987 passed and 1 skipped; shard 2 of 3, 273
files, 3,485 passed and 7 skipped; shard 3 of 3, 272 files, 3,862 passed
and 4 skipped.

Readings for the analyst (built as below; none changes an AC):

1. AC2's order on a count: Date, Route, Observers, the counting rules,
   the counts table, Start time and End time, the weather, then the
   entry's Notes and Photos (AC2 doesn't place them), then "More details".
   "Location on map" doesn't show on a count: "Route" is its place, and
   points or areas the entry names stay linked, unseen on the form and
   listed on the Entry screen's "Location on map" as for any entry.
2. "The last count" is the latest live spotlight survey by its own
   `created_at`, then entry id. Its route is proposed only when it is one
   live line on the map on the count's date. "Log work here" on a line
   names the route; on a point or an area, the last count's route joins
   it. The proposals are read before a new form shows and kept once it
   shows; "Edit entry" proposes nothing, and nor does unplanned work whose
   activity is changed to Census inside the form.
3. AC9 in miles: proposed when the part is added, from the proposed
   route's miles on the date (the measurement's miles, else the map's),
   and again when a route is chosen while "Counts as" is empty, on a new
   count only. A typed value stays.
4. AC6's acres advice: with one route, it shows when the date has no
   visible acres (no measurement in effect, or one giving no acres); with
   several routes, only their own advice shows. "Add visible acres" pushes
   S07-6's screen over the form or the Entry screen.
5. "The route changed on …" shows on a count dated on or after the change
   (design 6.5, "the runs after that date"); a count before it read the
   shape and measurement of its night.
6. "Two counts of …" with three or more reads "3 counts of North Loop on
   Aug 12. If they are one count, delete one: each adds its acres." A
   count naming several routes has no route of its own and matches none.
7. Texts not in "Texts and labels": the clear buttons' tooltips "Clear
   start time" and "Clear end time"; "None" in "Wind direction" (as
   "Location on map" says it); the Entry screen's "Ended 11:52 PM" with
   only an end; "7 h" for whole hours and "0 min"; a picker row with no
   miles that day, "North Loop · No visible acres". The weather line uses
   the stored words for the two non-points: "Wind calm", "Wind 6 mph
   variable"; the picker shows "Calm" and "Variable". A stored word this
   build doesn't know is shown as stored and kept (D16).
8. The wind and cloud advice under the form's fields shows only for a
   value in range; out of range, the field's error shows alone.
9. AC10: S07-12 isn't built, so "joins that year's season" is tested as
   the moved entry's date and census year (`censusYearOf`), with its
   survey kept.
10. The Entry screen's part for a count replaces S07-7's generic part for
    that kind (`censusEntryViews`); its counts read as S07-7's
    (`surveyCountLines`), so "Feral hog: 2 unidentified (2)" (S07-7's
    reading 7).

**Fixed D07-4 (developer, 2026-12-16, on `daf04d1`).** QA round 5 had
failed AC3 on its D41 clause: "Edit entry" of a census entry removed a
link another writer added while the form was open. QA round 6 found the
same in "Start counting" on a saved count. Cause: both census writes in
`lib/features/log/entry_form_screen.dart` (`_writeCensus`, the census
Save, and `_saveStarted`, "Start counting" on a saved count) gave
`CensusService.update` `opened.featureIds: widget.featureIds`, and
`EditEntryScreen` rebuilds the form with the entry's links as they are
now, so a new link read as one the user removed. Fix: the form keeps
the features it opened with (`_openedFeatureIds`, set once in
`initState`) and both writes give those as "opened". This is S07-7's
census Save, so observations and other surveys are fixed with counts.
Tests: QA's two "QA S07-8 AC3 (round 5, D07-4) …" in
`test/features/log/census/route_field_qa_test.dart` and QA's "QA S07-8
AC3 (round 6, D07-4) …" in `test/features/log/entry_form_screen_qa_test.dart`
(from `c73e59b`), their `skip` removed; and "D07-4 (S07-8 AC3, D41): a
link another writer adds while "Edit entry" of an observation is open
stays …" in `test/features/log/census/observation_part_test.dart` (the
user removes one link and changes the notes; the other writer's link
stays, the removed one goes, the counts are kept). Each failed before
the fix (the "Start counting" one checked with `_saveStarted` alone put
back) and passes after. Not changed, for the analyst: a plain entry's
Save (not census) doesn't keep its opened links either.
`EntryService.update` compares the form's links with the stored ones and
writes the form's set whole (`setFeatures`), so a link another writer
added while a plain entry's "Edit entry" was open is removed by its
Save. No phone can do that today (only sync could); it is D41's case for
the sync sprint, or a story of its own.

**Fixed D07-5 (developer, 2026-12-16, on `daf04d1`).** QA round 5 had
failed AC2 on one clause: on new unplanned census work whose "Location
on map" already named a line, adding a count through the row also added
the last count's route ("Creek Road, North Loop", "This count names two
routes. Remove one."). Cause: `CountPart.propose()` added the proposed
route whenever the form didn't hold it, without asking whether the form
already named a line. Fix: `CountProposals` gains `lineIds`, the
property's lines (deleted ones included), and `propose()` adds the
proposed route only when the form names no line, so a line already on
the form is the count's route. The observers are still proposed, and a
point or an area on the form still takes the last count's route
("Log work here" on a feeder, QA's merge check with "Counts as" 7.7, still
passes). With a line already named, no miles are proposed from the last
count's route; choosing a route in "Route" proposes its miles as
before. Tests: QA's "QA S07-8 AC2 (round 5, D07-5) …" in
`test/features/log/census/count_part_qa_test.dart`, its `skip` removed,
and "D07-5 (S07-8 AC2): unplanned census work with the road "Ranch Road"
…" in `test/features/log/census/count_form_test.dart` (a road, not a
spotlight route, is the route; the observers proposed; Save links the
road alone). Both failed before the fix and pass after.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean. The five changed test files
(91 tests) pass with `TZ=UTC`, `TZ=America/Chicago` and
`TZ=Australia/Sydney`; `observation_part_test.dart` carries QA round 6's
clock fix for Sydney (observation 23, from `c73e59b`, the same lines).
All of `test/features/log/census` passes (227). Committed shards, one at a
time, `TMPDIR` on disk (`dart run tool/test_shards.dart --shard k --of 3
--run -- --concurrency=2`): shard 1 of 3, 281 files, 3,926 passed and
2 skipped; shard 2 of 3, 281 files, 3,917 passed and 6 skipped; shard 3
of 3, 281 files, 3,835 passed and 4 skipped (843 files). The three ran
to the end before the container restarted on 2026-12-16; after it, the
five changed files ran again in UTC (91 passed) with analyze and format.

### S07-9 The tally

Status: Done (QA round 6, 2026-12-16: AC1 to AC16 and AC18 pass, AC15's Android half by CI's build and the phone check, AC17 Needs device on the owner's list; no defect; observations 21 and 22; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, LOG-1, LOG-14, NFR-4, NFR-5, D10, D31, D42, D45, D47, D48, D58, D62, O76, O82; design 6.1 ("The tally", "A count in progress"), 6.10, 6.12

As a landowner, I want to count deer at night with one tap each, so that
I keep my eyes on the field and lose nothing if the phone locks.

**Acceptance criteria**

1. Given the count's form while its date is today and it has no end time
   (a new count, or "Edit entry" on such a count), then "Start counting"
   shows under the date, the route and the observers; tapping it runs
   the form's validations, saves the entry and the survey (S07-4 AC5's
   `start`, with the typed start time, else now, and the phone's
   position, LOG-14), ends the form's session (D42), sets
   `census.activeRun` to the entry, and puts the tally in the form's
   place, so Back from the tally returns to where "Log work" was
   tapped. From Home it is three taps: "Log work", "Spotlight counts",
   "Start counting". (Added 2026-12-12, Q249: on a saved count it saves
   the form's changes through `CensusService.update` (D41) instead of
   `start`, sets the start time to now only when the count has none,
   writes no position (the entry's is set once), and Back from the
   tally returns to the count's Entry screen; when the saved count
   already has a start time the button reads "Continue counting".
   `census.activeRun` names one count: this moves it and writes nothing
   to the count it named before.) [widget]
2. Given the tally (`/log/<id>/tally`, `AppRoutes.tally`), then it is
   dark whatever the phone's theme (built from the app's dark theme),
   and `ScreenAwake` is on while it shows and off once it doesn't, by
   any way out (Back, "Finish", a route replacing it, the screen
   disposed). (Analyst, 2026-12-16, readings 1 and 4: its title is
   "Spotlight count"; the screen is kept on while the tally's route
   shows, under its own dialogs and the species picker too; another
   screen over it (a reminder's) lets the screen sleep until the tally
   shows again.) [widget, with a fake `ScreenAwake`]
3. Given the four buttons, labeled from the main species' label set
   with their counts, then a tap anywhere on a button adds one at once,
   commits one line (S07-4 AC5) and calls `HapticFeedback`; ten taps in
   quick succession make ten lines and show 10; a write that fails
   steps the number back and says "That tap couldn't be saved." [widget]
4. Given taps made in this tally, then the undo bar names the last
   ("Doe · 12 · Undo"); "Undo" removes that tap's line and the bar then
   names the one before; with none left, the bar is hidden. (Analyst,
   2026-12-16, reading 3: a failed "Undo" says "The count couldn't be
   saved." and the number comes back. QA's observations 21 and 22, the
   bar after a chip's tap and after "Set the count", are S07-26's.)
   [widget]
5. Given a long press on a button, then "Set the count" opens with the
   class's count; "Set" writes the difference (S07-4 AC5), checked as
   typed (0 to 9,999). [widget]
6. Given other species, then a chip shows for each species other than
   the main one counted in this run, with its total ("Feral hog 2"), and
   a last chip "+" opens the species picker (S07-5); a chip's tap adds
   one line of its class `unidentified` ("Count" for most species), and
   a long press sets its count. (Added 2026-12-12, Q255: "Set the
   count" on a chip opens with the species' total, the number the chip
   shows, and "Set" writes the difference to the species' `unidentified`
   lines; a total below what its other classes hold is refused under
   the field, "Enter a whole number from 3 to 9,999".) (Analyst,
   2026-12-16, readings 2 and 5: "+" counts the species picked once,
   one `unidentified` line named on the undo bar, so a sighting is two
   taps; picking the main species adds to its "Unidentified" button. The
   species picker is S07-5's shared widget and opens in the phone's
   theme, not dark; its brightness at night is a phone check.) [widget]
7. Given the top line, then it shows the route, the time since the
   start ("1 h 12 min") and the four buttons' total ("47 white-tailed
   deer"). [widget]
8. Given a 320 dp wide screen at 200% text, then nothing overflows, each
   count button is at least 72 dp high, the four buttons fill the lower
   two thirds and keep their size, and the top line scrolls (D47).
   [widget]
9. Given "Finish", then it asks once ("Finish this count?"); "Finish"
   stores the end time (now), clears `census.activeRun`, and replaces
   the tally with the count's Entry screen (`/log/<id>`) with its form
   open on top for the weather and notes; closing that form, saved or
   not, leaves the Entry screen; "Delete entry" there still offers
   "Undo" afterwards, though `openEntry` didn't open it. (Analyst,
   2026-12-16, readings 6 and 7: the end time stored is the one the
   question named, the time it was asked, so the dialog and the record
   agree; that "Undo" shows in the app's messenger, above the tabs.)
   [widget]
10. Given the tally left any other way (Back, the phone locked, a call,
    the app closed), then every tap is already a row: opening the tally
    again shows the same counts. [widget]
11. Given a count in progress (S07-3 AC14), then Home and Entries show
    the banner "Count in progress · North Loop · started 9:42 PM" with
    "Continue", which opens the tally; it names the property when it
    isn't the current one, the start's date when it isn't today, and
    leaves out the route when there is none; with no count in progress
    it isn't there. It sits in the tab's own Scaffold beside "Log work",
    so a message of that tab still shows. [widget]
12. Given a new count's form while another count is in progress, then
    the same banner shows on it, as advice: "Start counting" still
    works. (Analyst, 2026-12-16, reading 9: on a new count's form only,
    not on "Edit entry".) [widget]
13. Given the count in progress, then its tile shows the chip "In
    progress" and its Entry screen "Continue counting" as its first
    button. [widget]
14. Given `census.activeRun` naming a count since deleted, finished in
    its form (an end time saved), lost to a restore (the key is in
    `SettingKeys.clearedByRestore`), or naming nothing live, then the
    value is cleared and the banner, the chip and "Continue counting"
    go. The app doesn't open the tally by itself when it starts.
    (Analyst, 2026-12-16, readings 8 and 10: a stale value is cleared
    when the count in progress is read (Home, Entries, a tile, an Entry
    screen or a new count's form), only while it still names that entry,
    not at start-up; "Undo" of a deleted count restores the entry but not
    as the count in progress, and "Continue counting" on its Entry screen
    makes it so again.) [unit, widget]
15. Given `core/platform/screen_awake.dart`, then `ScreenAwake` is an
    interface with a fake for tests and an adapter that calls one method
    on the app's own channel in `MainActivity.kt`, which sets and clears
    Android's `FLAG_KEEP_SCREEN_ON`: no permission and no package (O76).
    [unit; manual: the diff]
16. Given every wait on the tally, the banner and the dialogs, then
    D48's route check; "Finish this count?" and "Set the count" are in
    `surface_scan.dart`. [widget]
17. Given the owner's phone, then these are recorded: a count of 30
    minutes at night, with one hand; the app closed and the phone locked
    mid-count, and the count found again from Home; the time from a tap
    to the number changing (design risk 2); the screen staying on.
    [manual, Needs device]
18. (Added 2026-12-14, QA round 2's observation 8.) Given a pair
    (survey, species, class) with 300 live lines and 2 deleted ones,
    when `addTap` checks the 9,999 limit, then it reads the pair's live
    total as one row (a `SUM` in SQL), not every line, and still writes
    one insert; the limit holds as S07-4 AC5 says (a tap to 9,999 taken,
    the next refused `invalid`, deleted lines adding nothing). A test
    holds that no read during the tap returns more than one row (a drift
    `QueryInterceptor`, as S07-4 AC7's test uses). `setCount` is
    unchanged: it needs the lines to lower them newest first. [unit]

**Notes for the developer**

- **The main species** is the property's first listed species of group
  `deer` in the file's order (white-tailed deer by default); the top
  line names it through its plural ("47 white-tailed deer"; Q252).
  Other deer go through the chips (Q255). (Answered 2026-12-12, Q255:
  it comes from S07-3 AC19's function, which reads the group's
  `herdFigures`, not the key `deer`; the four buttons are `adultMale`,
  `adultFemale`, `young` and `unidentified`, in that order.)
- **A tap is a write** (design risk 2): the number changes first, the
  write follows, and a failure steps it back. If the phone check finds
  it slow, taps can be batched within a second without changing what is
  stored; that is a later change.
- `census.activeRun` is a key in `SettingKeys` (local, never synced) and
  in `clearedByRestore`.
- The banner is one widget in `core/widgets/count_banner.dart` over a
  provider in `core/app/census_providers.dart`, used by Home and
  Entries as `LogWorkFab` is.

**Handoff** (developer, 2026-12-15)

Built on `47ae3ef`. All eighteen ACs are built; AC17 is the owner's phone
check (below). Paths under `app/`.

What changed:

- `lib/features/log/census/tally_screen.dart` (new): `TallyScreen` at
  `/log/<id>/tally` (`AppRoutes.tally`, the route in `lib/app.dart`);
  `tallyTheme` (the app's dark theme on black); `replaceWithTally`, which
  pops the form and the "Log work" steps under it ("Pick a practice",
  "Unplanned work") and pushes the tally, so Back returns to where "Log
  work" was tapped (or to the Entry screen under "Edit entry"; a form a
  notification opened alone is replaced, and the tally's Back then goes
  Home). The four buttons, the undo bar, the chips and "+", "Set the
  count", "Finish", the top line (refreshed every 20 s), `HapticFeedback`
  on each tap, `ScreenAwake` on and off.
- `lib/core/domain/census/tally.dart` (new, pure): `TallyTexts`,
  `tallyButtonClasses`, `tallyChipClass`, `countBannerText`,
  `tallyTopLine`, `undoBarText`, `readSetCount`, `setCountError`, and
  `TallyLedger`, which shows a tap at once and steps back a failed one,
  never counting a tap twice (its line id is made with the tap).
- `lib/core/platform/screen_awake.dart` (new): `ScreenAwake`,
  `ChannelScreenAwake` (channel `com.wildlifeplantracker.app/screen_awake`,
  method `keepScreenOn`, argument `on`; any error is swallowed). Fake:
  `test/support/screen_awake_fake.dart`, given by `TestApp`.
- `android/.../MainActivity.kt`: the channel's handler (diff below).
- `lib/core/widgets/count_banner.dart` (new): `CountBanner`, on Home and
  Entries (top of each tab's own Scaffold, beside "Log work") and at the
  top of a new count's form (`count_part.dart`).
- `lib/core/app/census_providers.dart`: `screenAwakeProvider`,
  `activeRunSettingProvider`, `countRouteNameProvider`, `CountInProgress`
  and `countInProgressProvider` (S07-3 AC14's `activeRunState`; a value
  naming nothing in progress is cleared with `removeValue`, only while it
  still names that entry).
- `lib/core/data/repositories/local_settings_repository.dart`:
  `SettingKeys.censusActiveRun` (`census.activeRun`), in
  `clearedByRestore`; `removeValue(key, value)`.
- `lib/core/data/repositories/census_count_repository.dart` (AC18):
  `addTap` reads the pair's live total with one `SUM` (`_liveTotal`) and
  takes an optional `lineId` (the tally's UUID v4); `setCount`,
  `applyChange` and `addCounts` are unchanged.
  `lib/core/data/census_service.dart`: `addTap`'s `lineId`; `start` takes
  the counts, photos and documents the form holds (passed to `add`).
- `lib/features/log/census/count_part.dart`: "Start counting" / "Continue
  counting" under TPWD's rules, above the counts table; the banner on a
  new count's form. `census_part.dart`: `CensusFormHost` gains `today`,
  `startCounting()` and `canSave`.
- `lib/features/log/entry_form_screen.dart`: "Start counting" is a
  session Save (`_startCounting`, `_checkStart`, `_writeStart`,
  `_saveStarted`, `_markTallying`, `_openTally`): the form's checks,
  the photo and position waits, then `CensusService.start` (new count,
  with the position) or `CensusService.update` (saved count, D41, no
  position; start set to now only when empty), `census.activeRun` set,
  the session left after the frame and the tally in the form's place.
  Save's "More details" reveal is shared (`_revealMoreDetails`).
- `lib/core/widgets/entry_tile.dart`: the "In progress" chip;
  `offerUndoOfDelete`, which `openEntry` and the tally's "Finish" share.
  `lib/features/log/entry_screen.dart`: "Continue counting", first.
  `lib/features/home/home_screen.dart`, `entries_screen.dart`: the banner.
- `lib/core/app/app_theme.dart` (new): the theme moved out of `app.dart`
  (which re-exports it) so the tally can build from it without importing
  the app file (D10).
- `test/support/system_bar_surfaces.dart`: the tally's route (opened by
  "Start counting") and its two dialogs.

Tests, by AC (new files unless named):

1. `features/log/census/count_form_test.dart`, group "S07-9 AC1" (7:
   three taps from Home with the start time and position, Back to Home;
   a typed start kept; validations; a refused write; shown only today
   with no end time; Q249 on a saved count with D41, no position and
   `activeRun` moved, Back to the Entry screen; "Continue counting").
2. `features/log/census/tally_screen_test.dart`, "S07-9 AC2" (5: dark
   on a light phone; `ScreenAwake` off by Back, "Finish", a `go`, the
   screen disposed, another screen over it, and kept on under its own
   dialogs and picker).
3. Same file, "S07-9 AC3" (4: labels and counts; at once before the
   write, one line, the vibration; ten fast taps; a failed write).
   `core/domain/census/tally_test.dart` (the ledger, 8).
4. `tally_screen_test.dart`, "S07-9 AC4" (2); `tally_test.dart` (1).
5. `tally_screen_test.dart`, "S07-9 AC5" (1); `tally_test.dart` (1).
6. `tally_screen_test.dart`, "S07-9 AC6" (3: chips with other deer, the
   chip's "Set the count" from 3, "+" and the picker); `tally_test.dart`.
7. `tally_screen_test.dart`, "S07-9 AC7" (2); `tally_test.dart` (2).
8. `tally_screen_test.dart`, "S07-9 AC8" (2, light and dark phones).
9. `tally_screen_test.dart`, "S07-9 AC9" (4: "Keep counting"; end time,
   `activeRun` cleared, Entry screen with its form; the form saves and
   leaves the Entry screen; "Delete entry" offers "Undo").
10. `tally_screen_test.dart`, "S07-9 AC10" (2: Back and again; the app
    closed and opened again).
11. `core/widgets/count_banner_test.dart`, "S07-9 AC11" (5);
    `tally_test.dart` (5).
12. `count_form_test.dart`, "S07-9 AC12" (1).
13. `core/widgets/entry_tile_test.dart` (1, the chip);
    `features/log/entry_screen_test.dart` (1, "Continue counting").
14. `count_banner_test.dart`, "S07-9 AC14" (3: deleted, finished in its
    form, nothing live and no tally at start);
    `core/app/census_providers_test.dart`, "S07-9 AC14" (6);
    `core/data/local_settings_repository_test.dart` (2).
15. `core/platform/screen_awake_test.dart` (5: the channel call, errors
    swallowed, the fake, the Kotlin read, no permission or package).
16. `tally_screen_test.dart`, "S07-9 AC16" (2: D48's scan on the census
    folder, the tally, the banner and the form's new waits; the guard's
    list).
18. `core/data/census_count_repository_test.dart`, "S07-9 AC18" (3: 300
    live and 2 deleted lines, a `QueryInterceptor` holding no read over
    one row, one `SUM`, one insert; the limit; `setCount` unchanged). It
    fails with the old `_total` (checked).

Also: a count that crosses midnight (start 10:40 PM, end 12:50 AM; "2 h
10 min", "started Nov 28, 10:40 PM", the entry on Nov 28) in
`tally_screen_test.dart`. Changed, nothing weakened:
`core/app/restore_scheduled_at_round10b_qa_test.dart` pins
`clearedByRestore` exactly, so it gains `censusActiveRun` (dated
comment), as does `core/data/backup_restore_qa_test.dart`'s round trip
(with the source holding none); `android_photos_setup_test.dart` pins the app's own platform
channels, so it gains `screen_awake.dart` beside `disk_space.dart` (dated
comment; the photo code still has none). Shared helpers:
`test/support/tally_helpers.dart` (new).

The Kotlin diff (AC15's manual check):

```diff
 import android.os.StatFs
+import android.view.WindowManager
 import io.flutter.embedding.android.FlutterActivity
@@ configureFlutterEngine, after the disk_space channel
+        // S07-9: keeps the screen on while the tally shows, read by
+        // ChannelScreenAwake (lib/core/platform/screen_awake.dart). The
+        // window's flag needs no permission (O76).
+        MethodChannel(
+            flutterEngine.dartExecutor.binaryMessenger,
+            "com.wildlifeplantracker.app/screen_awake",
+        ).setMethodCallHandler { call, result ->
+            if (call.method != "keepScreenOn") {
+                result.notImplemented()
+                return@setMethodCallHandler
+            }
+            val on = call.argument<Boolean>("on")
+            if (on == null) {
+                result.error("no_on", "on is missing", null)
+                return@setMethodCallHandler
+            }
+            if (on) {
+                window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
+            } else {
+                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
+            }
+            result.success(null)
+        }
```

It wasn't compiled here (no Android SDK); CI's APK build compiles it.

AC17, for the owner's phone checklist (Needs device):

1. A count of 30 minutes at night, holding the phone in one hand: taps on
   all four buttons and a chip, an "Undo", a long press to set a count,
   "Finish". Note anything hard to reach or read.
2. Mid-count, close the app (swipe it away) and lock the phone; open the
   app again: Home shows "Count in progress · …"; "Continue" shows the
   same counts. Also lock and unlock without closing: the tally is still
   there.
3. The time from a tap to the number changing (design risk 2): it should
   feel instant, also after a few hundred taps; note any lag.
4. The screen stays on with the tally showing for longer than the phone's
   screen timeout, and sleeps as usual after leaving the tally (Back or
   "Finish").

How to verify: `flutter test test/features/log/census
test/core/widgets/count_banner_test.dart
test/core/widgets/entry_tile_test.dart
test/features/log/entry_screen_test.dart test/core/domain/census/tally_test.dart
test/core/data/census_count_repository_test.dart
test/core/app/census_providers_test.dart test/core/platform/screen_awake_test.dart`.
On the phone: AC17's list.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed (no
table changed). The story's tests (306, the files above with the layer,
scan and app tests) pass with `TZ=UTC`, `TZ=America/Chicago` and
`TZ=Australia/Sydney`. Committed shards, one at a time, `TMPDIR` on disk (`dart run
tool/test_shards.dart --shard k --of 3 --run -- --concurrency=2`): shard 1
of 3, 276 files, 4,184 passed and 5 skipped; shard 2 of 3, 275 files,
3,634 passed and 4 skipped; shard 3 of 3, 275 files, 3,646 passed and 3
skipped (826 files). The first runs of shards 2 and 3 each failed one
pin of what S07-9 changes (the app's channels; `clearedByRestore` in the
backup round trip); both were updated as above and the two shards run
again clean.

Readings for the analyst (built as below; none changes an AC):

1. The tally's title is "Spotlight count" (the kind's label); not in
   "Texts and labels".
2. "+" counts the species picked once (one `unidentified` line, named on
   the undo bar), so a sighting is two taps; picking the main species
   adds to its "Unidentified" button.
3. A failed "Undo" says "The count couldn't be saved." and the number
   comes back.
4. The screen is kept on while the tally's route shows, and also under
   its own dialogs and the species picker; another screen over it (a
   reminder's) lets the screen sleep until the tally shows again.
5. The species picker opens in the phone's theme, not dark: it is S07-5's
   shared widget.
6. "Finish" stores the end time the question named (the time it was
   asked), so the dialog and the record agree.
7. After "Finish", a deletion's "Undo" shows in the app's messenger, above
   the tabs, rather than in a tab's own (the tally isn't `openEntry`'s).
8. "Undo" of a deleted count restores the entry but not as the count in
   progress: the setting was cleared when it named a deleted count.
9. The banner shows on a new count's form only, not on "Edit entry".
10. A stale `census.activeRun` is cleared when the count in progress is
    read (Home, Entries, a tile, an Entry screen or a new count's form),
    not at start-up.

### S07-10 Observations (CEN-1)

Status: Done (QA round 5, 2026-12-15: AC1 to AC6 pass, no defect; observation 20; `docs/qa/sprint-07-report.md`)
Traces: CEN-1, LOG-2, MAP-5, NFR-3, D19, D41, D57, O79; design 6.1 ("An observation"), 6.4

As a landowner, I want to note deer I see from a feeder or the truck, so
that daylight sightings add to the herd's ratios.

**Acceptance criteria**

1. Given the five ways to `/log/new` with an "Incidental observations"
   practice, then each opens the observation's form; the row now offers
   "Observation". [widget]
2. Given the observation's form, then it shows the date (today),
   "Observed from" ("Feeder", "Food plot", "Blind", "Vehicle", "Other"),
   "Location on map" (the entry's features, as "Log work here" sets
   them), the counts table, "Observers", notes and photos. (Analyst,
   2026-12-16, reading 5: tapping the selected "Observed from" chip
   clears it (not recorded). The order is S07-7's frame: the part
   ("Observed from", the counts table) first, then the date, "Observers",
   notes, "Location on map", photos; whether "Location on map" moves up
   beside "Observed from" is the owner's, on the phone (Q263, QA's
   observation 20).) [widget]
3. Given a linked feature of type feeder, food plot, or blind or stand,
   then "Observed from" is proposed from it once and stays the user's
   choice. (Analyst, 2026-12-16, readings 2 to 4: proposed only for an
   observation being added (a new entry, or the row on a saved plain
   entry), never on "Edit entry" of a saved observation; the first time
   a qualifying feature is under "Location on map" (as the form opens or
   when one is chosen later) while no chip has been touched, and never
   again, even if the features change or the user clears it. Features
   naming different places (a feeder and a blind) propose nothing;
   features naming one place, with others of other types, propose it.
   The proposal isn't a change: leaving a form whose only difference is
   a proposed place asks nothing.) [widget]
4. Given the Entry screen of an observation, then its part shows
   "Observed from: Feeder" and its counts; an `observed_from` word this
   build doesn't know shows as stored, reads as not recorded in the
   form, and a Save that doesn't change it leaves it as stored (D41).
   (Analyst, 2026-12-16, readings 5 and 6: with a stored word this build
   doesn't know, no chip is selected, and only a chosen place replaces
   it; it can't be cleared to "not recorded" from the form (D16, D41).
   With none recorded the Entry screen shows no "Observed from" line;
   the line comes before the counts.) [widget]
5. Given unplanned census work saved as an observation, then "What was
   done" is proposed "Incidental observation" when empty; "Counts as" is
   proposed 1 for a practice counted `each`. [widget]
6. Given a year with 500 observation entries, then the Entries list's
   tiles are read with one query (S07-4 AC7) and the list builds within
   the time the existing list's test allows. (Analyst, 2026-12-16,
   reading 1: no existing list test has a time limit, so the limit is
   NFR-3's home screen limit, 1 s on the test host, with the list lazy
   (fewer than 100 tiles built) and one `watchSummaries` call; the
   phone's own time is a phone check.) [unit, widget]

**Notes for the developer**

- The observation reuses S07-7's counts table and adds one field.
- Observations feed S07-12's "With daylight observations" line and
  S07-13's table; neither is built here.

**Handoff** (developer, 2026-12-15)

Paths under `app/`.

What changed:

- `lib/features/log/census/observation_part.dart` (new): `ObservationPart`,
  "Observed from" (five `ChoiceChip`s in a `Wrap`, keys
  `observed-from-<word>`; tapping the selected one leaves none) and S07-7's
  counts table; saved as a `census_surveys` row of method `incidental`.
  "Edit entry" passes every other column as opened (D41).
- `lib/features/log/census/census_parts.dart`: one line,
  `CensusKind.observation: ObservationPart.new` (and its import).
- `lib/features/log/census/census_part.dart`: one no-op hook,
  `featuresChanged(List<MapFeatureType> types)`, for AC3.
- `lib/features/log/entry_form_screen.dart` (22 lines, additive):
  `_tellPartFeatures()` gives the part the types of the features under
  "Location on map": from `_setPart`, after "Location on map"'s picker
  returns, and from a `ref.listenManual` on `propertyMapFeaturesProvider`
  (the features load after the form opens).
- `lib/features/log/census/census_entry_view.dart`: an observation's lines
  start with "Observed from: Feeder" (one list entry, before the counts).
  No `observation_view.dart` was needed (the file list's plan).
- `lib/core/domain/census/observation.dart` (new, pure):
  `observedFromLabel`, `observedFromLine`, `observedFromOf(MapFeatureType)`,
  `proposedObservedFrom`. `census_advice.dart` and `census_texts.dart` are
  untouched.
- AC5 needed no code: S07-7's frame proposes "Incidental observation" and
  the amount (S07-3 AC15) for the kind.

Tests, by AC:

1. `test/features/log/census/observation_part_test.dart`, group "S07-10
   AC1" (6: "Pick a practice"; Home's "Scheduled in December" and "Overdue
   practices"; the Agenda; a chore notification with v0.6.0's route; "Log
   work here" on a stand; the row offering "Observation").
   `census_form_test.dart`: S07-7 AC4's choice test now expects
   "Observation" offered (renamed "S07-7 AC4, S07-10 AC1: ..."), and S07-7
   AC1's "kind not built" test now checks only that `count` isn't built,
   not the whole map.
2. `observation_part_test.dart`, group "S07-10 AC2" (3: the fields; Save
   of a new observation with its feature, place and counts; "Edit entry"
   with its place, the discard question and a changed place saved);
   `test/core/domain/census/observation_test.dart` (the labels).
3. `observation_part_test.dart`, group "S07-10 AC3" (10: opened at a
   feeder, a food plot, a blind or stand; proposed once from "Location on
   map"; the user's choice stays; a cleared place isn't proposed again;
   another type and two places propose nothing; the proposal isn't a
   change; "Edit entry" proposes nothing; the row on a saved plain entry at
   a feeder); `observation_test.dart` (2).
4. `test/features/log/census/census_entry_view_test.dart`, group "S07-10
   AC4" (2: "Observation", "Observed from: Feeder" and its counts; an
   unknown word shown as stored, none recorded shows no line);
   `observation_part_test.dart`, group "S07-10 AC4" (2: an unknown word
   reads as none and a Save of notes and counts leaves it and the survey
   row unwritten; a chosen place replaces it); `observation_test.dart` (1).
5. `observation_part_test.dart`, group "S07-10 AC5" (3: "What was done"
   proposed and kept when typed; "Counts as" 1 for `each`; blank for
   `hours`).
6. `test/core/widgets/entry_tile_test.dart` (1, widget: 500 observations,
   the Entries tab's one `watchSummaries` call with the 500 ids, no
   `getSummaries`, fewer than 100 tiles built, built within 1 s);
   `test/core/app/census_providers_test.dart` (1, unit: the year's 500 rows
   each carry the line, from one query).

Shared helper: `logObservations` and `observationTileLine`, appended to
`test/support/census_form_helpers.dart`.

How to verify: `flutter test test/features/log/census
test/core/domain/census/observation_test.dart
test/core/widgets/entry_tile_test.dart test/core/app/census_providers_test.dart`.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed (no
table changed). Committed shards, one at a time, `TMPDIR` on disk:
`dart run tool/test_shards.dart --shard k --of 3 --run -- -j 4`: shard 1
of 3, 274 files, 4,186 passed and 1 skipped; shard 2 of 3, 273 files,
3,515 passed and 8 skipped; shard 3 of 3, 273 files, 3,638 passed and 3
skipped. Before them, `test/features/log`, `entry_tile_test.dart`,
`census_providers_test.dart`, `test/core/domain/census` and
`layers_test.dart`: 721 passed and 1 skipped.

Merge notes for S07-8 (Developer 1): `census_parts.dart` gains one line
each; both stories edit S07-7's choice test in `census_form_test.dart`
(S07-8 will also expect "Spotlight count") and S07-7 AC1's "kind not
built" test (which S07-8 makes untrue for `count`); `census_entry_view.dart`'s
last `_Part(...)` call is the one place this story changed there.

Readings for the analyst (built as below; none changes an AC):

1. AC6's "the time the existing list's test allows": no test of the
   Entries list has a time limit (searched `test/` for timers and large
   lists). The test uses NFR-3's home screen limit, 1 s (with 5,000
   entries), for the Entries tab's build with 500 observations, and checks
   the list is lazy (fewer than 100 tiles built). The analyst may name
   another limit.
2. AC3's "proposed from it once": only for an observation being added (a
   new entry, or the row on a saved plain entry), never on "Edit entry" of
   a saved observation; it is proposed the first time a qualifying feature
   is under "Location on map" (when the form opens, or when one is
   chosen later) while the user hasn't touched a chip, and never again,
   even if the features change or the user clears it.
3. Several linked features naming different places (a feeder and a blind)
   propose nothing; features naming one place, with others of other types,
   propose it.
4. The proposal isn't a change of the user's (as S07-7's reading 2 for the
   amount): leaving a form whose only difference is a proposed place asks
   nothing. Choosing a feature is itself a change, as before.
5. "Observed from" can be cleared by tapping the selected chip (not
   recorded). On a stored word this build doesn't know, no chip is
   selected; leaving none selected keeps the stored word, and only a
   chosen place replaces it.
6. The Entry screen shows no "Observed from" line when none is recorded,
   and the line comes before the counts.

### S07-11 Harvest records (CEN-6)

Status: Done (QA round 6, 2026-12-16: AC1 to AC12 pass, no defect; `docs/qa/sprint-07-report.md`)
Traces: CEN-6, LOG-1, LOG-2, LOG-3, PHO-1, PHO-4, MAP-5, NFR-14, NFR-15, D16, D41, D57, D59, D64, O77, O79, O80; design 6.1 ("A harvest record"), 6.2, 6.4, 6.6

As a hunter, I want to record a harvest in four taps, with its photo, so
that the data TPWD asks for is kept from the field.

**Acceptance criteria**

1. Given the five ways to `/log/new` with a "Harvest records" practice,
   then each opens the harvest's form; the row now offers "Harvest
   record". [widget]
2. Given the harvest's form, then it shows "Species" (the property's
   last harvest's species, else white-tailed deer), the sex chips (the
   species' labels for its adult male and female, else "Male" and
   "Female"), "Date" (today), a large "Take photo" button and "Save".
   With the plan's harvest practice, a record without a photo is four
   taps from Home: "Log work", the practice, the sex, "Save". (Analyst,
   2026-12-16, reading 1: "else white-tailed deer" is S07-3 AC19's main
   species, so no species name is in code. The last harvest is the
   latest live record of a live entry by its `created_at`; its hunter is
   its entry's "Performed by". Both are proposed only on a new record,
   each when empty, and aren't a change (D42).) [widget]
3. Given "More details", then it holds "Age (years)", "Age class",
   "Weight (lb)", "Weight type", the antler fields (shown only for a
   male of a group with antler measures), "Lactating" (only for a female
   of a group with lactation), "Number harvested" (1), "Hunter" (the
   last harvest's), "Location on map", "Notes" and "Counts as"; each is
   checked as typed ("Fields and their rules"). (Analyst, 2026-12-16,
   reading 2: in that order, then the entry's hours, cost and receipts;
   "Photos" shows under "Take photo". The fold opens on "Edit entry"
   when a harvest field, the hunter or the notes hold a value, and on
   Save for an error in any field it holds.) [widget]
4. Given a field hidden by a change of species or sex, then its stored
   value is kept and isn't written (D41); it shows again when the field
   does. (Analyst, 2026-12-16, readings 6 and 7: a field hidden and
   shown again shows what was last typed in it; any field's change,
   a hidden one's too, counts for the discard question; a hidden
   field's error doesn't block Save. A stored number is written only
   when its text changes, so a value with more decimals than the field
   shows isn't rewritten by another field's Save.) [widget]
5. Given a Save that changes one measure, then `measurements` is written
   as the stored object with that key changed, never rebuilt (D59): a
   key this build doesn't know is kept, and shown on the Entry screen as
   stored. (Added 2026-12-12, Q258: every value is written as a JSON
   number, the two point counts whole; a measure the user clears has its
   key removed, never set to null.) [unit, widget]
6. Given "Take photo", then the photo is the entry's, taken through the
   existing photo path, with "Include in report" on. (Analyst,
   2026-12-16, reading 8: "Take photo" opens the camera at once, without
   the sheet; "Add photos" under "Photos" still offers the gallery.)
   [widget, with the fake photo source]
7. Given "Log work here" on a stand, a feeder or a food plot, then the
   record's "Location on map" is that feature; a stand's sheet then
   lists the record under "Log entries". [widget]
8. Given the Entry screen of a harvest record, then its part shows the
   lines of "Texts and labels"; its tile shows "White-tailed deer · Buck
   · 3.5 years · 142 lb". (Analyst, 2026-12-16, reading 5: "Number
   harvested: N" shows only above 1. A known measure whose stored value
   isn't a number, and a key this build doesn't know, show as stored
   with the value in JSON (`inside_spread_in: "wide"`); an age class or
   weight type word this build doesn't know shows as stored ("Age:
   subadult").) [widget]
9. Given a deer's harvest record without its age, its weight, or (a
   male) any antler data, then the form and the Entry screen advise "TPWD
   asks for the age, weight and antler data of every deer harvested."
   (sourced, Appendix A); a record that has them gets none; a species of
   another group gets none. (Analyst, 2026-12-16, reading 3: "a deer" is
   a species whose group has herd figures; "its age" is "Age (years)",
   an age class alone isn't one; "antler data" is any of the eight
   measures, asked of a male of a group with `antlers`; a doe, or a deer
   whose sex isn't recorded, needs its age and weight. The advice sits
   above "More details" on the form and under the Entry screen's lines.)
   [unit, widget]
10. Given unplanned census work saved as a harvest, then "What was done"
    is proposed "Harvest record" when empty; "Counts as" is proposed as
    the number harvested for a practice counted `head` or `each` (S07-3
    AC15). (Analyst, 2026-12-16, reading 4: "Counts as" follows the
    number harvested while it is empty or still holds what the form
    proposed; once the user types one, it stays. Never on "Edit
    entry".) [widget]
11. Given "Species", then it uses the picker (S07-5), and a record can't
    be saved without one ("Choose a species"). [widget]
12. Given a harvest dated Jan 3, 2027, under a "Harvest records" practice
    whose window is Nov–Jan, then it counts toward 2027's progress for
    the plan version in effect in 2027, and is in 2027's season and
    report (O77). [widget]

**Notes for the developer**

- Which fields show is the species' group's facts (S07-2 AC3: `antlers`,
  `lactation`) and the sex; no species name is tested in code.
- The age is a number of years (0.5, 1.5, … for a deer); "Age class" is
  separate and both are optional.
- Number formatting on the Entry screen: up to the field's decimals,
  trailing zeros dropped ("16.25 in", "142.625 in").

**Handoff** (developer, 2026-12-15)

Built on `9415200`, with D07-3's fix (S07-6) in the same batch. Every AC
is built. Paths under `app/`.

What changed:

- `lib/core/domain/census/harvest.dart` (new, pure; the file list's
  `measurements.dart`, named for all of the harvest's rules): the texts
  (`HarvestTexts`, `ageClassLabel`, `weightKindLabel`); the eight measures
  in the form's order with their labels, the Entry screen's words (the
  CSV headers'), decimals and rules (`harvestMeasures`); which fields show
  (`harvestShowsAntlers`, `harvestShowsLactation`: the group's `antlers`
  and `lactation` facts and the sex, never a species' name); the sex
  chips (`harvestSexChips`); the measures a Save writes
  (`harvestMeasuresNow`, AC4 and AC5); the form's texts of stored numbers
  (`harvestFieldText`); the Entry screen's lines (`harvestRecordLines`,
  `harvestNumberText`); `LastHarvest`.
- `lib/core/domain/census/census_advice.dart` (appended):
  `harvestDataAdvice` (AC9), sourced to Appendix A
  (`tpwd_guidelines_epxt_appendix_a_census`, already in
  `references.json`).
- `lib/core/data/repositories/harvest_record_repository.dart`:
  `watchLastHarvest(propertyId)` (one joined query: the live record of a
  live entry made last, with its species and its entry's hunter).
- `lib/features/log/census/harvest_part.dart` (new): `HarvestPart`;
  `HarvestProposals`, `lastHarvestProvider` and `harvestProposalsProvider`
  (read before the form shows, as S07-8's count proposals).
- `lib/features/log/census/census_parts.dart`: the harvest's line in
  `builtCensusParts` and in `censusProposals`.
- `lib/features/log/census/census_entry_view.dart`: the harvest's branch
  shows `harvestRecordLines` and the AC9 advice (`_Part` gained an
  optional advice). No `harvest_view.dart` was needed (the file list's
  plan), as S07-10 found for its view.
- `lib/features/log/census/census_part.dart` (additive):
  `CensusFormSlots.moreDetailsWith` (the fold with a part's fields before
  the amount) and `.takePhoto`; `CensusPart.entryFieldsInMoreDetails`,
  `moreDetailsHaveError` and `moreDetailsHaveValue`, each a no-op by
  default.
- `lib/features/log/entry_form_screen.dart`: builds the two new slots;
  "More details" opens on Save for an error in a part's own fields or in
  the entry's fields the part puts there, and opens on "Edit entry" when
  they hold a value; `proposeAmount` lets a harvest's "Counts as" follow
  its number harvested (AC10; the count's miles as before);
  `_addPhotos(only:)`.
- `lib/core/widgets/add_photos_sheet.dart`: `addPhotos(only:)` opens that
  source at once without the sheet (AC6's "Take photo"); when no more fit,
  the sheet's "full" text shows as a message instead.

The form, top to bottom: "Species" (the picker), the sex chips, "Date", a
72 dp "Take photo", "Photos", AC9's advice, then "More details": "Age
(years)", "Age class", "Weight (lb)", "Weight type", the eight antler
fields (a male of a group with `antlers`), "Lactating" (a female of a
group with `lactation`), "Number harvested", "Hunter", "Location on map",
"Notes", then the entry's "Counts as", hours, cost and receipts.

Tests, by AC (new files unless named):

1. `test/features/log/census/harvest_part_test.dart`, group "S07-11 AC1"
   (6: "Pick a practice"; Home's "Scheduled in December" and "Overdue
   practices"; the Agenda; a chore notification with v0.6.0's route; "Log
   work here" on a stand; the row offering "Harvest record"). Updated, with
   dated comments, nothing weakened: `census_paths_test.dart`'s "S07-8 AC1
   … offers 'Spotlight count' too" now expects "Harvest record" fourth;
   `census_form_test.dart`'s "S07-7 AC4, S07-10 AC1" (renamed "…, S07-11
   AC1") gives the built harvest part in its map and expects "Harvest
   record" offered (it expected it absent).
2. `harvest_part_test.dart`, "S07-11 AC2" (3: the fields and their order,
   "Buck" and "Doe", today, the 72 dp button; the last harvest's species
   and chips, "Boar" and "Sow"; four plain taps from Home on a 393 by 851
   dp screen, nothing scrolled, saving white-tailed deer, male, 1 head);
   `test/core/domain/census/harvest_test.dart`, "S07-11 AC2" (1: the chips
   for each label set and an unknown species).
3. `harvest_part_test.dart`, "S07-11 AC3" (5: the order with the last
   hunter and "Counts as" 1; a doe's "Lactating", a hog's neither; every
   field at its edges with "Fields and their rules"' errors and nothing
   written; an error under the closed fold opens it on Save; "Edit entry"
   opens the fold for a stored value); `harvest_test.dart` (2: the facts,
   and a custom species of kind Deer).
4. `harvest_part_test.dart`, "S07-11 AC4" (2: a buck's antler data, changed
   then hidden by "Doe", not written and shown again with "Buck";
   "Lactating" kept when hidden by another species; a new record's hidden
   fields not written); `harvest_test.dart` (1).
5. `harvest_part_test.dart`, "S07-11 AC5" (2: a changed, a cleared and a
   new measure written by key with another build's key kept, and the Entry
   screen's "beard_length_in: 10.5"; measures as opened (16.0 shown "16")
   write nothing); `harvest_test.dart` (4: the merge through
   `measuresChangedFrom` and `applyMeasureChanges`, ints for points,
   texts, readers).
6. `harvest_part_test.dart`, "S07-11 AC6" (1: the fake camera at once, no
   sheet, "1 photo", saved with `include_in_report` on).
7. `harvest_part_test.dart`, "S07-11 AC7" (1: a feeder, a food plot and a
   stand, each the record's one link and its "Location on map"; the
   stand's sheet then lists "White-tailed deer · Buck").
8. `test/features/log/census/census_entry_view_test.dart`, "S07-11 AC8,
   AC9" (2 for AC8: every line of a full record and its tile; a bag of
   birds, "Number harvested: 12" and "12 mourning doves");
   `harvest_test.dart` (4: the lines, the optional ones, unknown keys and
   words as stored, the decimals). S07-7 AC9's harvest test now expects
   these lines (dated comment) in place of the tile line S07-7 showed.
9. `census_advice_test.dart`, "S07-11 AC9" (3: each missing datum, any
   antler measure, an unknown key isn't one; a doe or no sex; every other
   group and an unknown one); `harvest_part_test.dart`, "S07-11 AC9" (2:
   the advice following the fields, a doe, a hog; Save not blocked);
   `census_entry_view_test.dart` (1: a buck advised, a doe and a hog not).
10. `harvest_part_test.dart`, "S07-11 AC10" (4: "What was done" proposed
    and kept; "Counts as" follows the number harvested in head until typed;
    `each` proposed, `hours` not; "Edit entry" proposes nothing).
11. `harvest_part_test.dart`, "S07-11 AC11" (2: the picker's "More
    species"; "Choose a species" with nothing proposed, gone once one is
    picked).
12. `test/features/log/census/census_progress_test.dart` (1: version 2
    from Jan 1, 2027; the form at 8 PM local on Jan 3, 2027 dates the
    harvest Jan 3; version 2; "1 of 10 head" on 2027's Home; census year
    2027; in 2027's entries, which the report reads, not 2026's; its tile
    in 2027's Entries).

Also: `test/core/data/harvest_record_repository_test.dart`, "S07-11 AC2,
AC3" (2: the last harvest, another property's, a deleted entry's; it
follows a save); `harvest_part_test.dart`, "S07-11: leaving the form"
(1: proposals aren't a change, a sex is). Shared helpers:
`test/support/harvest_helpers.dart` (new).

How to verify: `flutter test test/features/log/census
test/core/domain/census test/core/data/harvest_record_repository_test.dart`.
On the phone: "Log work", "Harvest records", "Buck", "Save" (four taps);
then "Take photo"; then "Log work here" on a stand.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed (no
table changed). AC12's test, and `harvest_part_test.dart`,
`census_entry_view_test.dart` and `harvest_test.dart`, pass with
`TZ=UTC`, `TZ=America/Chicago` and `TZ=Australia/Sydney`. Committed shards, one at a time, `TMPDIR` on disk
(`dart run tool/test_shards.dart --shard k --of 3 --run --
--concurrency=2`): shard 1 of 3, 278 files, 3,588 passed and 5 skipped;
shard 2 of 3, 277 files, 3,966 passed and 4 skipped; shard 3 of 3, 277
files, 3,951 passed and 3 skipped. (These cover D07-3's fix too.)

Readings for the analyst (built as below; none changes an AC):

1. AC2's "else white-tailed deer" is S07-3 AC19's main species (the first
   listed species of a group with herd figures; white-tailed deer by
   default), so no species name is in code. The last harvest is the
   latest live record of a live entry by its `created_at`; its hunter is
   its entry's "Performed by". Both are proposed only on a new record,
   each when empty, and aren't a change (D42).
2. AC3's "Hunter", "Location on map" and "Notes" sit in "More details"
   after "Number harvested", as AC3 lists them; "Photos" shows under "Take
   photo" (AC2 doesn't place it). The fold opens on "Edit entry" when a
   harvest field, the hunter or the notes hold a value.
3. AC9's "a deer" is a species whose group has herd figures (the file's
   `herdFigures`); "its age" is "Age (years)" (an age class alone isn't
   one); "antler data" is any of the eight measures, asked of a male of a
   group with `antlers`. A doe, or a deer whose sex isn't recorded, needs
   its age and weight. The advice sits above "More details" and under the
   Entry screen's lines.
4. AC10: "Counts as" follows the number harvested while it is empty or
   still holds what the form proposed; once the user types one, it stays.
   Never on "Edit entry".
5. AC8: "Number harvested: N" shows only above 1 (one animal is the
   first line). A known measure whose stored value isn't a number, and a
   key this build doesn't know, show as stored with the value in JSON
   (`inside_spread_in: "wide"`). An unknown age class or weight type word
   shows as stored ("Age: subadult").
6. AC4: a field hidden then shown again shows what was last typed in it.
   Any field's change counts for the discard question, a hidden one's too.
7. A stored number the form shows is written only when its text changes,
   so a value with more decimals than the field shows isn't rewritten by
   another field's Save (D41).
8. "Take photo" opens the camera at once (the existing path with
   `addPhotos(only:)`); "Add photos" under "Photos" still offers the
   gallery.

### S07-12 The herd figures on the count's entry (CEN-4)

Status: Done (QA round 7, 2026-12-17: AC1 to AC6 pass, no defect; observations 25 to 27; `docs/qa/sprint-07-report.md`)
Traces: CEN-4, NFR-3, NFR-15, D10, D60, D61, D64, D65, O77, O83; design 6.1 ("The herd figures"), 6.3, 6.6

As a landowner, I want to see acres per deer and the herd's ratios right
after a count, for that count and the season, so that I know how the herd
is doing.

**Acceptance criteria**

1. Given a spotlight count's Entry screen, then under its counts a
   "Herd figures" block shows the route, its miles and visible acres,
   where the acres come from ("From 78 visibility readings, measured Jul
   20, 2026" or "Entered, in effect from the beginning"), and for each
   species of group `deer` counted (or the main species when none was),
   acres per deer, bucks to does and fawns per doe, each absent figure
   with its reason (S07-3 AC5, "Texts and labels"). (Analyst,
   2026-12-16, readings 1 to 3: a count naming several lines has no
   single route (rule 1), so its route line reads "No route", as its
   acres per deer does. "Measured Jul 20, 2026" is the measurement's
   "In effect from" date; readings in effect from the beginning read
   "From 78 visibility readings, in effect from the beginning"; the
   readings are named only when the acres came from them, otherwise
   "Entered, …". A deer species is one whose group has herd figures
   (the file's `deer`, and a custom species of kind "Deer"); the count's
   block shows those it counted, most first, ties by name.) [widget]
2. Given the same screen, then under the count's figures the season's
   block shows "2026 season · 3 counts · 23.10 miles" for the calendar
   year of the count's date, the pooled figures for each deer species
   counted that year ("from 1 of 2 counts" when only some runs have
   acres), the line "With daylight observations: …" when the year has
   observations, last year's line when last year has spotlight counts,
   the season's advice (the counts' minimum, the 100 identified deer,
   the methods for deer, two counts of one route on one date), and
   TPWD's note on small acreages beside every acres per deer figure.
   (Analyst, 2026-12-16, readings 3 to 11: the season's species are
   those the year's spotlight counts counted, else the main species;
   observations add no species of their own here. The note shows beside
   each acres per deer figure that is present (the count's, the
   season's, last year's), never beside an absent one. The 100
   identified is one piece of advice for each deer species shown,
   counting the year's spotlight counts and observations together, as
   Appendix M combines them, so it agrees with the "With daylight
   observations" line; with no observations it is the spotlight count's;
   it shows at 0 identified too. The methods for deer: any spotlight
   count of the year (one of no deer included), an incidental
   observation that counted a deer species, a harvest record of a deer
   species; other surveys don't count; it shows with one or two of the
   three, never with none or all three. "1 of 3 counts" compares the
   miles as shown, in hundredths (14.995 reads "15.00" and says
   nothing); counts with no miles are under 15. "Two counts of …" is one
   piece for each route and date shared, by date then route name, left
   out of the season on the Entry screen of a count it names (its own
   part shows it). Last year's line shows under each deer species shown,
   with that species' figures; with none of the three, "2025 season · 2
   counts". The daylight line without a ratio of bucks to does shows the
   two numbers ("3 bucks, 0 does") and leaves out fawns per doe with no
   does. Nothing shows while the season loads; when it can't be read,
   the block says "The herd figures couldn't be loaded." and the season
   shows nothing.) [widget]
3. Given the provider in `core/app/census_providers.dart` that both
   blocks read, then it calls S07-3's functions and works nothing out
   itself; only a count's Entry screen reads it, so Home and Entries
   don't build it (a test holds it). No line is added to Home (O83).
   (Analyst, 2026-12-16, reading 12: the provider reads the property's
   features through its own private provider, since `core/` can't
   import `features/log/`'s, so a count's Entry screen runs that query
   twice; accepted for v0.7.0.) [unit, widget]
4. Given a year with counts on two routes, a year with one count, and a
   count with no route, then the blocks read as Examples B to H say.
   [widget]
5. Given an observation's, another survey's or a harvest's Entry screen,
   then no herd figures show. [widget]
6. Given a count's date changed to another year, then its Entry screen's
   season is the new year's. (Analyst, 2026-12-16, reading 11: a count
   that isn't yet among the season's counts, for a moment while its date
   changes, shows no blocks.) [widget]

**Notes for the developer**

- The season's advice functions go in `census_advice.dart`, beside
  S07-8's, each tested at its edges (3 runs, 15.00 miles, 100
  identified).
- The block is `features/log/`'s (D10); if Home ever gains a line
  (O83's "later"), the line moves to `core/widgets/` and nothing else
  changes.
- That the same rows give the same numbers here and in the report is
  S07-13 AC5's test.

**Handoff** (developer, 2026-12-16)

Built on `2f2cd3b`. Every AC is built; no AC is changed and no package
added. Paths under `app/`.

What changed:

- `lib/core/domain/census/census_season.dart` (new, pure): `SeasonRun`
  and `seasonRunOf` (a logged count read with S07-3's rules 1 to 5: its
  route, its name as an entry names it, `runAcres` from
  `measurementInEffect` and the mapped length on its date);
  `seasonLineIds` (the routes whose measurements a season reads);
  `censusSeason` and `CensusSeason` (the year's counts by date, their
  miles, `SeasonSpecies` for each deer species with `seasonFigures` and
  last year's `herdFigures`, the advice, `runFigures(entryId)` and
  `adviceBeside(entryId)`). Every number is `herd_figures.dart`'s.
- `lib/core/domain/census/herd_texts.dart` (new, pure): the block's
  words: `herdRouteLine`, `acresSourceLine`, `acresPerDeerLine`,
  `bucksToDoesLine`, `fawnsPerDoeLine`, `seasonHeading`, `daylightLine`,
  `lastYearLine`, `HerdTexts`.
- `lib/core/domain/census/census_advice.dart` (additive, its own section
  at the end): `seasonCountsAdvice`, `identifiedDeerAdvice`,
  `deerMethodsAdvice` (and `deerMethodsAdviceText`),
  `seasonSameRouteAdvice` (and the `SameRouteAdvice` typedef),
  `smallAcreagesNote`. One import gains `SpeciesInfo`.
- `lib/core/app/census_providers.dart` (additive, its own section at the
  end, plus five imports): `CensusSeasonKey` and `censusSeasonProvider`,
  with two private stream providers beside it (the property's features,
  deleted ones included, and the years' records).
- `lib/core/data/repositories/census_survey_repository.dart` (additive):
  `watchSummariesInYears(propertyId, fromYear:, toYear:)`, one statement
  like the tiles' (`_summaries`) filtered by property and the entries'
  dates, each summary with its entry's date (`DatedCensusSummary`).
  Not in the story's file list: the season needs the year's
  observations and harvests with their dates, and no query gave them.
- `lib/features/log/census/herd_figures_view.dart` (new): `HerdFiguresView`
  (AC1) and the blocks' shared `HerdBlock`, `herdSubheading`, `herdLine`.
  `lib/features/log/census/season_view.dart` (new): `SeasonView` (AC2).
- `lib/features/log/census/count_view.dart`: one place, after the
  count's advice: the two views (and their imports).

**For S07-13 AC5 (the provider, exactly):**
`censusSeasonProvider` in `lib/core/app/census_providers.dart`, a
`Provider.autoDispose.family<AsyncValue<CensusSeason>, CensusSeasonKey>`
with `typedef CensusSeasonKey = ({String propertyId, int year})` (a
record, so it compares by value). Read it as
`container.read(censusSeasonProvider((propertyId: id, year: 2026)))`
with the app's overrides (keep a `listen` open until it has a value;
see `seasonOf` in `test/core/app/census_providers_test.dart`). Its value:
`season.runs` (each `SeasonRun`: `entryId`, `route`, `routeName`,
`acres` (`RunAcres`: `miles`, `visibleAcres`, `measurement`), `run`
(S07-3's `SpotlightRun`)), `season.miles`, `season.species` (each
`SeasonSpecies`: `species`, `figures` (S07-3's `SeasonFigures`:
`spotlight` is a `HerdFigures`, `withDaylight` a `HerdRatios?`),
`lastYear` (`HerdFigures?`), `identified`), `season.lastYearRuns`,
`season.advice`, `season.runFigures(entryId)`. Its inputs: S07-8's
`spotlightRunsProvider(propertyId)`, the property's map features
(deleted ones included), `routeMeasurementsProvider` for each line the
two years' counts name, `watchSummariesInYears(propertyId, year - 1,
year)` and `propertySpeciesListProvider(propertyId)`. The report can
call `seasonRunOf` and `censusSeason` itself from `ReportInputs` with the
same plain values, so both sides go through one function.

Tests, by AC (under `test/`; new files unless named):

1. AC1: `features/log/census/herd_figures_view_test.dart`, "S07-12 AC1"
   (3: the block under the counts with the route, "Entered, in effect
   from the beginning", the figures and the note; "From 78 visibility
   readings, measured Jul 20, 2026"; each deer species most first, no
   hog, the main species when none); `core/domain/census/herd_texts_test.dart`
   (10: every line of "Texts and labels", each absence, a date that
   isn't a real date); `core/domain/census/census_season_test.dart`,
   "S07-12: a count read with its route" (5, Example A's readings among
   them) and "which species" (4).
2. AC2: `features/log/census/season_view_test.dart`, "S07-12 AC2" (3:
   Examples B and C with "2026 season · 3 counts · 23.10 miles", the note
   and the advice; the daylight line, last year's line with its note, the
   methods complete with a harvest; two counts of one route named on a
   third count's screen and only once on theirs) and "320 dp and 200%
   text" (2, light and dark); `core/domain/census/census_advice_test.dart`,
   the "S07-12" groups (8: 1, 2, 3 and 0 counts; 14.99, 14.994, 14.995,
   15.00 and 15.01 miles; 99, 100, 101, 72, 1 and 0 identified; all eight
   cases of the three methods; the season's groups of two counts; the
   note's source); `census_season_test.dart`, "the season's advice" (3).
3. AC3: `core/app/census_providers_test.dart`, "S07-12 AC3" (3: for the
   same rows the provider gives S07-3's functions' figures; it follows
   a count added and a date moved; records that can't be read are an
   error, an `Exception`); `herd_figures_view_test.dart`, "S07-12 AC3"
   (1: a `ProviderObserver` sees no `censusSeasonProvider` built on Home
   or Entries, both showing the count's tile, and sees it built, for
   (property, 2026), on the count's Entry screen);
   `core/data/census_survey_repository_test.dart`, "S07-12" (2: the
   years' records with their dates, other years, properties and deleted
   rows left out; one statement, run again on a tap and on a date moved).
   No line is added to Home.
4. AC4: `census_season_test.dart`, "design 6.3's examples through the
   season" (7: B and C, D, E, F, G, H, two routes);
   `herd_figures_view_test.dart`, "S07-12 AC4" (1: no route, a route
   without a measurement, Example G); `season_view_test.dart`, "S07-12
   AC4" (4: two routes with Example E, Example H, no route, a count from
   11:40 PM on Dec 31 to 12:50 AM in its start's year).
5. AC5: `herd_figures_view_test.dart`, "S07-12 AC5" (1: an observation, an
   other survey and a harvest record).
6. AC6: `herd_figures_view_test.dart`, "S07-12 AC6" (1: the count's date
   moved from 2026 to 2025 while its Entry screen shows; the heading
   reads "2025 season · 2 counts · 15.40 miles").

Also changed (nothing weakened): `features/log/census/count_view_test.dart`'s
S07-8 AC6 test of a count naming two routes looked for "Two counts of"
anywhere on the screen; the season's advice under it now rightly names
the year's two counts of North Loop (AC2), so the finder is the count's
own advice, and the season's is checked beside it (dated comment).

How to verify: `flutter test test/core/domain/census
test/core/app/census_providers_test.dart
test/core/data/census_survey_repository_test.dart
test/features/log/census`. On the phone: three counts of one route, then
open one: "Herd figures" and "2026 season · 3 counts · …" under its
counts.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed (no
table changed). The story's changed tests (the eight files above, 111)
pass with `TZ=UTC`, `TZ=America/Chicago` and `TZ=Australia/Sydney`.
The layer, import and census scans pass. Committed shards, one at a
time, `TMPDIR` on disk (`dart run tool/test_shards.dart --shard k --of 3
--run -- --concurrency=2`): shard 1 of 3, 280 files, 4,104 passed and
6 skipped; shard 2 of 3, 280 files, 3,699 passed and 3 skipped; shard 3
of 3, 280 files, 3,847 passed and 3 skipped (840 files).

Readings for the analyst (built as below; none changes an AC):

1. A count naming several lines has no single route (rule 1), so its
   route line reads "No route", as its acres per deer does. The count's
   part above still lists the lines with "This count names two routes."
2. "Measured Jul 20, 2026" is the measurement's "In effect from" date.
   Readings in effect from the beginning read "From 78 visibility
   readings, in effect from the beginning" (not in "Texts and labels").
   The readings are named only when the acres came from them (they need
   miles, S07-3's reading 4); otherwise "Entered, …".
3. Deer species are the species whose group has herd figures (the file's
   `deer`, and a custom species of kind "Deer"). The count's block shows
   those it counted, most first (ties by name); the season's, those the
   year's spotlight counts counted; with none, the main species (S07-3
   AC19). Observations add no species of their own.
4. TPWD's note shows beside each acres per deer figure that is present:
   under the count's own, under the season's, and under last year's line
   when it has one. It isn't shown beside an absent figure.
5. The 100 identified: one piece of advice for each deer species shown,
   counting the year's observations with the counts when there are any
   (Appendix M combines them), so it agrees with the "With daylight
   observations" line; it shows at 0 identified too.
6. The methods for deer: spotlight counts are any spotlight count of the
   year (a count of no deer is still one); observations are an
   incidental observation that counted a deer species; harvest data is a
   harvest record of a deer species. Other surveys don't count. It shows
   with one or two of the three, never with none or all three.
7. "1 of 3 counts" compares the miles as shown, in hundredths (14.995
   reads "15.00" and says nothing), like S07-6's reading 3. Counts with
   no miles at all are under 15.
8. The season's "Two counts of …": one for each route and date shared,
   by date then route name. On the Entry screen of a count it names, the
   season leaves it out, since the count's own part already shows it
   (S07-8 AC6); on another count's screen the season shows it.
9. Last year's line shows under each deer species shown, with that
   species' figures; with none of the three figures, "2025 season · 2
   counts". The daylight line without a ratio of bucks to does shows the
   two counts ("3 bucks, 0 does"), and leaves out fawns per doe with no
   does.
10. Text not in "Texts and labels": "The herd figures couldn't be
    loaded." (the herd block, when the season can't be read; the
    season's block then shows nothing); "2026 season · 1 count" with no
    miles (the miles left out).
11. Nothing shows while the season loads; a count that isn't among the
    season's counts (a moment while its date changes) shows no blocks.
12. The provider reads the property's features in its own private
    provider (`features/log/entry_providers.dart`'s
    `propertyMapFeaturesProvider` is a feature's, which `core/` can't
    import), so a count's Entry screen runs that query twice.

**Unified at the merge** (developer, 2026-12-16; `a6c1d33` into
`daf04d1`, with S07-13). This story's season code is the one kept:
`census_season.dart` (`seasonRunOf`, `censusSeason`), `herd_texts.dart`
and the season advice in `census_advice.dart`. The report's Census
section (S07-13) now builds its season with `seasonRunOf` and
`censusSeason`, so the Entry screen and the report give the same figures
(S07-13 AC5's test). S07-13's duplicate advice functions and its
`figure_texts.dart` were removed; `herd_texts.dart` gained
`acresPerDeerValue` (the report's table cell), used by
`acresPerDeerLine`, and its tests gained S07-13's that weren't here.
Nothing of this story's behavior changed.

### S07-13 Census in the report

Status: Done (QA round 9, 2026-12-18: D07-6 fixed, AC3 passes; AC1, AC2, AC4 to AC11 pass as in round 7, AC12 Needs device on the owner's list; `docs/qa/sprint-07-report.md`)
Traces: RPT-1, RPT-2, CEN-4, CEN-6, D37, D51, D52, D53, D60, D65, O77; design 6.7; v0.6.0 observation 29

As a landowner, I want my counts, observations and harvests in the
year's report, so that the district sees the census with its figures.

**Acceptance criteria**

1. Given `ReportInputs`, then `readInputs` adds the year's and the year
   before's census records: surveys with their totals, harvest records,
   the routes' measurements and shapes for the runs' dates, and the
   species' names (the file's and the property's). [unit]
2. Given `buildYearReport`, then it adds `ReportSection.census` when the
   year has a live survey or harvest record, built with S07-3's
   functions; with none, the section is absent from the model, the
   index and the build's `sections` (D52). Its title is "Census", after
   "Work by activity". (Analyst, 2026-12-16, reading 11: with the
   species file not loaded the section is still built, every species
   reads "Unknown species" and no figure is worked out; with the
   references not loaded, advice prints no source; the report waits for
   both while they load.) [unit]
3. Given `layoutReport`, then the section has design 6.7's five parts in
   order: spotlight counts (each route's line and where its acres come
   from, a table of runs, the season's row and last year's), incidental
   observations (a table, then the ratios with daylight observations),
   other surveys, harvest records (a table, then totals by species and
   sex), and the advice that applies with its sources. A part with
   nothing behind it is left out. (Analyst, 2026-12-16, readings 1 to
   7, "Texts and labels" (the report): **runs** are one table for each
   deer species counted on the year's counts, most first (else the main
   species), class columns the label set's plurals, capitalized
   ("Bucks"); "Time" reads "9:42 PM to 11:52 PM", "9:42 PM" with only a
   start, "to 11:52 PM" with only an end, empty on the "Season" and
   "2025 season" rows; under the table the season's heading, S07-12's
   three figure lines, last year's line, and TPWD's note with its source
   when any acres per deer figure is present. Each count's line follows:
   "Aug 12, 2026 · North Loop" ("No route"; several, "North Loop, Creek
   Road"), then "Observers: …", "Weather: …", "Weather notes: …",
   "Other species: 2 feral hogs; 1 coyote" (species with no table of
   their own) and the notes. **A route** has one line for each
   measurement the year's counts read. **Observations** are one table
   for each set of class labels, a row per observation and species,
   class columns the labels ("Buck"); a species with one class or an
   unknown one has "Total" alone; an observation's own line ("Aug 3,
   2026 · Observed from: Feeder") shows only with observers, notes or
   nothing counted; the daylight ratios name the species, for the runs'
   deer species and any other deer species observed. **Other surveys**
   read "Aug 5, 2026 · Other survey" when the name is empty, then the
   counts as on the Entry screen, observers, weather and notes. **The
   harvest table**'s "Age" is "3.5 years", else the age class; "Weight"
   "142 lb, field dressed"; "Points" "4 left, 5 right"; "Spread" "16.25
   in"; main beams, bases, the gross score, "Lactating" and stored words
   this build doesn't know aren't in the table, and S07-28 prints them
   on a line under the row; the totals name the sexes in the species'
   words, else "male" and "female", and a record with no sex counts in
   the total only; a record's notes print under "Jan 10, 2026 ·
   White-tailed deer". **The fifth part** is headed "Advice"; each piece
   prints its text ("Recommendation: …" for a Recommendation), then
   "Source: <title> (<address>)" or "Based on: <title> (<address>)".)
   [unit]
4. Given a past year rebuilt today, then its runs read that year's
   route shapes and the measurements in effect then (D37, D51).
   (Analyst, 2026-12-16, reading 9: a count's route is its entry's
   linked line, a deleted feature included, as the count's Entry screen
   reads it; a deleted route's measurements go with it, so such a count
   has its line's miles and no acres.) [unit]
5. Given the same rows, then S07-12's provider and the report's section
   give the same figures for the same year (one test builds both). [unit]
6. Given D53, then every table cell is a date, a number or a value of
   100 characters or fewer, observers, weather notes and notes are
   blocks of their own, and the test that builds the longest allowed
   value of every field gains census's fields and finds every character
   on the pages. (Analyst, 2026-12-16, reading 10: a cell holds 100
   characters at most; a longer value, which only a stored word this
   build doesn't know can be, is left empty and printed after its row
   ("Observed from: …").) [unit]
7. Given a census entry in "Work by activity", then its line ends "See
   Census."; its photos stay where they are (the entry's). [unit]
8. Given last year has spotlight counts, then their figures show beside
   this year's (may be cut, "Release conditions"). (Analyst,
   2026-12-16, reading 12: only beside this year's counts; a year with
   last year's counts and none of its own has no spotlight part.) [unit]
9. Given the census advice of design 6.6 that applies to the year
   (including "3 deer harvested without age, weight or antler data."),
   then it is in the section and in the report screen's "Before you
   build", with its sources; none stops a build (D55). (Analyst,
   2026-12-16, readings 7 and 8: in "Before you build" the census
   advice comes after the copied answers and the items with several
   candidates, before the photos and documents. The counts' minimum
   applies with 1 or 2 counts under 15.00 miles, compared as shown in
   hundredths; "Two counts of …" once for each route and date; the
   methods for deer with any spotlight count, an observation that
   counted a deer and a harvest record of a deer; the harvest data
   count adds the records' numbers harvested and always says "deer".
   **Changed:** the 100 identified is one piece for each deer species of
   the runs' tables, counting the year's spotlight counts and
   observations together (Appendix M; S07-12 AC2), not the spotlight
   counts alone as first built. The screen and the report keep one
   function for it, at S07-12's and S07-13's merge, and give the same
   advice for the same rows.) [unit]
10. Given `_ReportLayouter.run`, then its `assert(_pending.isEmpty, …)`
    comes after the footers' `_p(…, repeat: true)`, so a place recorded
    and never taken is caught there too; a test holds it (observation
    29). [unit]
11. Given a year with 50 harvest records with a photo each, then the
    build runs within the existing limits in CI, and its time and size
    are recorded in the handoff. [unit]
12. Given the owner's phone, then one report with census in it is built
    and looked at. [manual, Needs device]

**Notes for the developer**

- Census photos are entry photos: they are already in "Work by activity"
  and the photo appendix; `estimatedPdfBytes` doesn't change
  (observation 36 waits for the sync sprint).
- The section's model lives in `core/domain/report/census_section.dart`;
  6.3's functions are called, never copied.

**Handoff** (developer, 2026-12-16)

Built on `2f2cd3b` (S07-8, S07-10 and S07-11 merged; S07-12 not yet).
Every AC is built but AC5, which waits for S07-12's season provider
(below). AC8 is built, not cut. No package added; no table changed.
Paths under `app/`.

What changed:

- `lib/core/domain/report/report_inputs.dart`: `ReportSurvey` (a survey
  with its entry's date, live links and the sums of its live lines),
  `ReportHarvest`, `ReportReference`; `ReportInputs` gains `surveys`,
  `harvests`, `measurements` (by route, as the route rules read them),
  `species` (the species file, or null), `propertySpecies` and
  `references`.
- `lib/core/domain/report/census_section.dart` (new): the model
  (`CensusSection`, `CensusRun`, `CensusRouteLine`,
  `CensusSpeciesFigures`, `CensusSurveyRecord`, `CensusHarvestRecord`,
  `CensusHarvestTotal`), `buildCensusSection` (calls `runRouteOf`,
  `linkedShapes`, `mappedLengthMetersOn`, `featureHistory`,
  `measurementInEffect`, `runAcres`, `herdFigures`, `seasonFigures`,
  `seasonMiles`, `mainSpeciesKey`, `resolveSpecies`, `harvestDataAdvice`
  and `sameRouteSameDateAdvice`; copies none), `CensusSection.seasonOf`
  (the season's figures for a species, what AC5 compares), the section's
  texts (`CensusReportTexts`) and its row and line texts
  (`harvestRowCells`, `harvestTotalsText`, `runTimeText`, `runLineText`,
  `otherSpeciesText`, `adviceSourceText`, `adviceText`).
- `lib/core/domain/census/figure_texts.dart` (new, shared with S07-12):
  the figures' lines ("Acres per deer: 14.00 (from 1 of 2 counts)",
  "Bucks to does: 1 : 2.57 (14 bucks, 36 does)", "Fawns per doe: No does
  identified"), the season's heading, last year's line, the daylight
  line, and where the acres come from.
- `lib/core/domain/census/census_advice.dart` (appended, its own section
  "S07-13 AC9"): `seasonCountsAdvice`, `identifiedDeerAdvice`,
  `smallAcreagesNote`, `deerMethodsAdvice`, `harvestDataCountAdvice`.
- `lib/core/domain/report/year_report.dart`: `YearReport.census`,
  `ReportSection.census` in `sections` after the work (D52),
  `ReportWorkEntry.seeCensus`.
- `lib/core/domain/report/report_layout.dart`: "Census" as the section's
  title; `_census()` and its parts; `maxTableValueLength` (100);
  `entryLineText` ends "See Census."; AC10's assert moved after the
  footers' `_p(…, repeat: true)`.
- `lib/core/domain/report/report_advice.dart`: the census advice in
  "Before you build". `report_review.dart`: "Census" in "The package".
- `lib/core/data/report_service.dart`: `readInputs(…, species:,
  references:)` and `_readCensus` (four queries: surveys of live entries
  of the two years, their live lines in one join, harvest records, the
  routes' live measurements; plus the property's live species rows).
- `lib/core/data/report_build_service.dart`: `ReportBuildRequest.species`
  and `.references`. `lib/core/app/report_providers.dart`: `reportTables`
  gains the five census tables; `yearReportProvider` waits for the
  species file and the references, as for the catalog.
  `lib/features/reports/report_screen.dart`: the build's request passes
  both.

Tests, by AC (under `test/`; new files unless named):

1. `core/data/report_service_test.dart`, group "S07-13 AC1" (1: through
   the census write path; two years' surveys with dates, live links and
   live lines' sums, an undone tap adding nothing, a count of Dec 31 that
   crossed midnight, harvest records, a deleted measurement left out, the
   property's own species, the species file and references as given;
   nothing of 2024, of a deleted entry or another property; 2027's report
   reads 2026's count as last year's). The existing "QA S06-5 AC2 (round
   2)" test holds `reportTables` to the tables read, census included.
2. `core/domain/report/census_section_test.dart`, "S07-13 AC2" (4: the
   section after the work in `sections`; a harvest record alone; absent
   with a census entry with no record, a deleted survey, last year's
   count, a record whose entry isn't the year's; the night of Dec 31 and a
   deer of Jan 3 in their years).
3. `core/domain/report/report_layout_test.dart`, "S07-13 AC3" (3: every
   block of a full section, in order, with the index line; a part with
   nothing behind it left out; no route, two routes and no acres);
   `census_section_test.dart`, "S07-13 AC3" (6) and "the section's texts"
   (2); `core/domain/census/figure_texts_test.dart` (8).
4. `census_section_test.dart`, "S07-13 AC4" (1: a route redrawn and
   measured again on Jun 1, 2027; the 2026 report built in 2027 reads the
   2026 line and 420 acres, 2027's the new line and 380).
5. `test/core/app/census_providers_test.dart`, "S07-13 AC5" (1; added
   at the merge of S07-12, below).
6. `report_layout_test.dart`, "S07-13 AC6" (1), and S06-12 AC1's worst
   case (`worstCaseInputs`) gains census's fields: its 100 unplanned
   entries are 25 counts, 25 observations, 25 other surveys and 25 harvest
   records, every field at its longest or widest (a 100-character route
   and survey name, a 60-character own species, 200-character weather
   notes with a typed line break, counts of 9,999, 999 harvested, the
   antler measures at their maximum, 10 counts of last year, a 150-character
   stored place this build doesn't know). Every census table cell is 100
   characters or fewer, the 150-character place prints after its row, and
   every character of each typed text is on the pages. S06-21 AC3's place
   shapes gain "Census" and "Census, Aug 12, 2026" (dated comment, nothing
   weakened); the worst case lays out in about 250 ms (5 s limit).
7. `report_layout_test.dart`, "S07-13 AC7" (1: "… · See Census.", a census
   entry with no record without it, the harvest's thumbnails under its
   line); `census_section_test.dart`, "S07-13 AC7" (1: the model's mark and
   the photo in the work and the appendix).
8. `census_section_test.dart`, "S07-13 AC8" (1: 14.48, 1 : 2.80, 0.57 and
   15.40 miles; none without last year's counts); the "2025 season" row
   and line in AC3's layout test; `figure_texts_test.dart` (1).
9. `census_section_test.dart`, "S07-13 AC9" (2: five pieces in order with
   their kinds and sources; none when all is met);
   `core/domain/census/census_advice_test.dart`, "S07-13 AC9" (5: each at
   its edges: 1, 2 and 3 counts, 14.994 and 14.995 miles, 99 and 100
   identified, the eight method sets, 0, 1 and 3 deer, the note);
   `core/domain/report/report_advice_test.dart`, "S07-13 AC9" (2: in
   "Before you build" in the section's order with its sources, before the
   form's revision, no error level; none without census).
10. `report_layout_test.dart`, "S07-13 AC10" (1: a scan of
    `_ReportLayouter.run` with the analyzer: its one assert comes after
    the footers' `_p(…, repeat: true)`). With the assert moved back, the
    test fails (checked by hand).
11. `core/data/report_build_service_test.dart`, "S07-13 AC11" (1: 50
    census entries with a harvest record and a stored photo each, read by
    `readInputs` and built by `pdf`'s renderer with the app's copies
    maker; the time and size printed). Recorded run: **built in 2,344 ms,
    49 pages, 16,147,173 bytes** (sections form, cover, work, census,
    photos), within the 3-minute render limit and under the 20 MB mail
    limit. The copies are S06-12's fake JPEGs, sized as the estimate's
    250 KB a photo (1,280 px × 200 bytes), so the size is the estimate's,
    not a phone's.
12. Needs device.

Also changed: `core/domain/report/report_review_test.dart`'s S06-8 AC6
expects "Census" in `packageSectionsText(ReportSection.values)` (dated
comment). Shared helpers: `test/support/census_report_fixtures.dart`
(new).

**Unified at the merge of S07-12** (developer, 2026-12-16; merge of
`a6c1d33` into `daf04d1`). The report's section now goes through
S07-12's path: each count is read by `seasonRunOf` and the season by
`censusSeason` (S07-3's functions inside), and `CensusSection.season` is
that `CensusSeason`; `CensusRun` wraps a `SeasonRun`, and
`CensusSpeciesFigures` a `SeasonSpecies` with each run's own
`herdFigures`. The section's advice is the season's advice, then
`harvestDataCountAdvice`. Kept: S07-12's season advice in
`census_advice.dart` (`seasonCountsAdvice`, `identifiedDeerAdvice`,
`deerMethodsAdvice`, `seasonSameRouteAdvice`, `smallAcreagesNote`) and
S07-12's `herd_texts.dart`, which gained `acresPerDeerValue` (the
tables' cell). Removed: S07-13's duplicate advice functions and
`figure_texts.dart` with its test file; the tests not already in
`census_advice_test.dart` and `herd_texts_test.dart` moved there (the
harvest count; the tables' value, readings without miles, a hog's
words). S07-13's own lines now follow S07-12's rules, so its readings 1,
2 ("No route" for several routes), 4 (the daylight line) and 8 (the
advice) read as S07-12's readings 1, 5, 8 and 9 below and above; see
"Rules that differed".

AC5: `test/core/app/census_providers_test.dart`, group "S07-13 AC5" (1:
one database through the census write path; in 2026 two counts of North
Loop on one date (420 acres), one of Creek Road (no visible acres) and
one with no route, in 2025 a count of North Loop and one with no route,
an observation and a harvest record; for 2026 and 2025,
`censusSeasonProvider` and the section built from `readInputs` give the
same counts, routes, miles, acres, each species' figures, last year's,
the daylight ratios, the identified and the advice). With the report's
measurements left out, the test fails (checked by hand).

Rules that differed between the two builds (for the analyst; S07-12's
kept in each, as the story that owns the season):

1. The 100 identified: S07-13 counted the spotlight season's ratios
   only; S07-12 counts the observations with the counts when the year
   has any (its reading 5). Kept S07-12's, as the analyst ruled (S07-13
   reading 8, round 2, 2026-12-16; S07-12 AC2, S07-13 AC9, gap 25): one
   function, `identifiedDeerAdvice` over `SeasonSpecies.identified`, for
   the Entry screen and the report. The report now says "81 white-tailed
   deer identified" where it said 72.
2. The advice's order: S07-13 had design 6.6's table order (counts, two
   counts of one route, identified, methods); S07-12 has counts,
   identified, methods, then two counts of one route. Kept S07-12's; the
   report adds the harvest count last.
3. A count naming several routes: S07-13's line named them ("North Loop,
   Creek Road"); now "No route", as the Entry screen. A deleted route
   now reads "North Loop (deleted)" in the report too.
4. The daylight line with no bucks-to-does ratio: S07-13 left it out;
   now its two counts show, then fawns per doe when there are does ("0
   bucks, 4 does; 0.50 fawns per doe").
5. The counts' order on a day: S07-13 by when logged, then id; now by
   entry id, as the season orders them.

How to verify: `flutter test test/core/domain/report
test/core/domain/census/figure_texts_test.dart
test/core/domain/census/census_advice_test.dart
test/core/data/report_service_test.dart
test/core/data/report_build_service_test.dart`. On the phone (AC12): log
counts, an observation and a harvest with a photo, then "Annual report",
"Build PDF", and open the Census pages.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed.
The story's changed tests (eight files, 201 tests) pass with
`TZ=America/Chicago` and `TZ=Australia/Sydney`. Committed shards, one at
a time, `TMPDIR` on disk, `dart run tool/test_shards.dart --shard k --of 3
--run -- --concurrency=2`: shard 1 of 3, 280 files, 3,888 passed and 4
skipped; shard 2 of 3, 279 files, 3,953 passed and 5 skipped; shard 3 of
3, 279 files, 3,791 passed and 3 skipped.

Readings for the analyst (built as below; none changes an AC):

1. The runs' table is one for each deer species (Q252): each species of a
   group with herd figures counted on the year's counts, most first, or
   the main species when none was (as S07-12 AC1). Its class columns are
   the species' label set's plurals, capitalized ("Bucks"). "Time" reads
   "9:42 PM to 11:52 PM", "9:42 PM" with only a start, "to 11:52 PM" with
   only an end. The "Season" and "2025 season" rows leave "Time" empty.
   Under the table: "2026 season · 3 counts · 23.10 miles", S07-12's three
   figure lines, last year's line, and TPWD's note with its source when
   any acres per deer figure is present.
2. Each count's line under the tables: "Aug 12, 2026 · North Loop" ("No
   route"; several, "North Loop, Creek Road"), then "Observers: …",
   "Weather: …" (the Entry screen's line), "Weather notes: …", "Other
   species: 2 feral hogs; 1 coyote" (the species with no table of their
   own) and the notes. The four labels are the app's (not in "Texts and
   labels").
3. A route's lines: one for each measurement the year's counts read, by
   name (Example F's North Loop has two). Readings from the beginning
   read "From 78 visibility readings, in effect from the beginning".
4. Observations: one table for each set of class labels (deer's "Buck",
   "Doe", "Fawn", "Unidentified"; hogs' "Boar", …), a row per observation
   and species; a species with one class or an unknown one has "Total"
   alone. The observations' class columns use the labels, as "Texts and
   labels" has it, where the runs' use the plurals. An observation's own
   line ("Aug 3, 2026 · Observed from: Feeder") shows only with observers,
   notes or nothing counted ("Nothing counted"). The daylight ratios: the
   species' name, then "With daylight observations: …", for the runs'
   deer species and any other deer species observed; one ratio absent is
   left out with its "; ", both absent read "3 bucks, 0 does".
5. Other surveys: "Aug 5, 2026 · Other survey" when the name is empty (an
   unknown method); its counts as on the Entry screen, then observers,
   weather and notes.
6. The harvest table: "Age" is "3.5 years", else the age class ("Adult");
   "Weight" "142 lb, field dressed"; "Points" "4 left, 5 right";
   "Spread" "16.25 in". A stored word this build doesn't know (an age
   class or weight type) is left out of the table. Beams, bases, the
   gross score and "Lactating" aren't printed (design 6.7's columns). The
   totals name the sexes in the species' words, else "male" and
   "female"; a record with no sex counts in the total only. A record's
   notes print under "Jan 10, 2026 · White-tailed deer".
7. The fifth part's heading is "Advice" (not in "Texts and labels"). Each
   piece prints its text ("Recommendation: …" for a Recommendation), then
   "Source: <title> (<address>)" or "Based on: …". In "Before you build"
   the census advice comes after the copied answers and the items with
   several candidates, before the photos and documents.
8. Which advice applies: the counts' minimum for 1 or 2 counts under
   15.00 miles (compared as shown, in hundredths); "Two counts of …" once
   for each route and date; the 100 identified for each deer species of
   the runs' tables, over the spotlight season's ratios (not with
   daylight); the methods for deer counting any spotlight count, an
   observation that counted a deer and a harvest record of a deer; the
   harvest data count adds the records' numbers harvested and always
   says "deer".
9. A count's route is its entry's linked line, a deleted feature included,
   as the count's Entry screen reads it (S07-8); a deleted route's
   measurements are deleted with it, so such a count has its line's miles
   and no acres.
10. A table cell holds 100 characters at most (D53 as design 6.7 has it);
    a longer value, which only a stored word this build doesn't know can
    be, is left empty and printed after its row ("Observed from: …").
11. With the species file not loaded the section is still built: every
    species reads "Unknown species" and no figure is worked out; with the
    references not loaded, advice prints no source. The report waits for
    both while they load.
12. Last year's row and line show only beside this year's counts: a year
    with last year's counts and none of its own has no spotlight part.

**Fixed D07-6** (developer, 2026-12-17, with S07-15). A count naming
several routes read "Aug 11, 2026 · No route" on its report line; AC3
and "Texts and labels" say "Aug 11, 2026 · North Loop, Creek Road".

- **Cause:** at the merge of S07-12 the report's `runLineText` took the
  season run's `routeName`, which is null for several routes (S07-12's
  reading 1).
- **Fix:** `CensusRun.routeNames` (`census_section.dart`) holds the names
  of the lines the count's entry names, in the order linked, a deleted one
  as "North Loop (deleted)". `runLineText` prints them: none gives "No
  route", one its name, several "North Loop, Creek Road". The Entry
  screen's herd figures still say "No route" for several routes (S07-12's
  reading 1), and the figures are unchanged (the count still has no single
  route, rule 1).
- **Tests:** QA's `census_section_qa_test.dart`, "QA S07-13 AC3 (round 7,
  D07-6)", now runs and passes (its `skip` removed). The
  developer's tests changed at the merge are back to AC3:
  - `census_section_test.dart`'s routes test expects `routeNames` and
    "Aug 14, 2026 · North Loop, Creek Road";
  - `report_layout_test.dart`'s "no route, two routes" test expects "Aug
    11, 2026 · North Loop, Creek Road".
- **Checks:** with S07-15's below.

### S07-14 The form's census items

Status: Done (QA round 8, 2026-12-17: AC1 to AC7 pass, no defect; observations 31 and 32; `docs/qa/sprint-07-report.md`)
Traces: RPT-9, CEN-1, D13, D16, D49, D50, D65, O64; design 6.7 ("The form's part 7")

As a landowner, I want the PWD-888's census items filled in from my
records, so that I don't type what the app knows.

**Acceptance criteria**

1. Given six new fill rules in `core/domain/report/`
   (`censusSpecies`, `routeLength`, `routeVisibility`, `censusSummary`,
   `observedFrom` with its `from`, `harvestHas` with its `what`), then
   each gives design 6.7's value from "the item's records": the year's
   live surveys or harvest records whose entry counts toward the item's
   practices, the same entries `workLogged` counts; unplanned census
   work fills nothing by itself (O64). [unit]
2. Given `pwd_888.json`, then its `version` is 2 (`format` stays 1) and
   its `fill` entries name the new rules for the fields design 6.7's
   table lists, `date_a` to `_c` and `dates` unchanged; nothing in
   `parts` but those `fill` entries, nor in `layout`, changes. [unit]
3. Given the form's parser with v0.6.0's list of rules, then version 2
   parses, each new rule is kept and fills nothing (`_fill`). [unit]
4. Given an item with no census record behind it, then `censusSummary`
   gives `workSummary`'s sentence, so a plain entry reads as in v0.6.0;
   given a year's answer, it still wins over the app's value (D50).
   [unit]
5. Given a copied answer (`carry`) that differs from what the app now
   works out for the field, then the review's advice says "Copied from
   2026: "7.7 miles". This year's counts give "8.10 miles"."; one rule
   for every field that has both. [unit]
6. Given the form with no answers, then its pages still match TPWD's
   (D49's tests pass unchanged). [unit]
7. Given design 6.7's examples, then the strings are as "Texts and
   labels" gives them; a game bird's record (by its group's `formBox`)
   checks "Game birds"; a deer's checks "Deer". [unit]

**Notes for the developer**

- The form's file is data with a format (D13). Its `version` 2 and the
  six `fill` entries are the only changes; S06-17's measured file and
  the generator don't change.
- The `pwd888.` keys are the form file's own; the design names them
  without the prefix.

**Handoff** (developer, 2026-12-17)

Built on `2eac358`, after S07-28 in the same batch. Every AC is built. No
package added. Paths under `app/`.

What changed:

- `lib/core/domain/report/form_definition.dart`: `FillRuleName` gains the
  six rules, after `attachments`. `FillRule` gains `from` and `what`.
- `lib/core/catalog/form_file.dart`: reads `from` and `what`. A census
  rule without its parameter is kept and fills nothing, as a known rule
  whose parameters can't be read does. `parseFormDefinition(json,
  rules:)` takes the rules a build knows (all by default), so a test
  reads the file as v0.6.0 would (AC3).
- `lib/core/domain/report/census_fill_rules.dart` (new; the file list's
  name):
  - `CensusItemRecords`: the records behind an item, filtered from S07-13's
    Census section by the entries the item's practices count.
  - The six rules' values: `censusSpeciesText`, `routeLengthText`,
    `routeVisibilityText`, `censusSummaryText`, `observedFromChecked`,
    `harvestHasChecked`.
  - The figures come from S07-3's `herdFigures`, `HerdRatios.of` and
    `seasonMiles`, over the item's records only. The words are the
    section's (`harvestTotalText`, `visibleAcresText`).
- `lib/core/domain/report/form_values.dart`: the six cases in
  `_ruleValue`, over `_records(practices)`, which takes the same entries
  `workLogged` counts. `censusSummary` falls back to `workSummaryText`.
- `lib/core/domain/report/census_section.dart`: `harvestTotalsOf`, the
  section's totals by species, shared with `censusSummary`.
- `lib/core/domain/report/report_advice.dart`: `_copiedDiffers`, after the
  copied-answers note (AC5).
- `assets/forms/pwd_888.json`: `version` 2, and 23 `fill` entries.
  - Design 6.7's table: the spotlight counts' species, length, visibility
    and summary; the incidental observations' species, five places and
    summary; the harvest data's two boxes, five data and summary.
  - The "Species" blanks of the aerial counts, protected species, nongame
    and miscellaneous counts.
  - The three summaries were `workSummary`. Nothing else changed.

Tests, by AC:

1. `test/core/domain/report/census_fill_rules_test.dart` (new; 12 tests):
   - the spotlight counts' item (Example B; several routes; a second deer
     species; O64: unplanned and another item's records fill nothing here,
     and unplanned work alone fills nothing at all);
   - the observations' item (places checked, a place this build doesn't
     know checks nothing);
   - the harvest data's item;
   - an empty set of records.

   `test/core/catalog/form_file_test.dart`, "S07-14 AC1" (each rule and
   its parameter read; missing ones fill nothing).
2. `test/core/catalog/pwd_888_bundled_test.dart`, group "S07-14 AC2" (2):
   - version 2, format 1, the 23 fields and their rules listed whole, the
     dates still `workDate` and `workDates`;
   - with the census rules taken back out, the file hashes as version 1
     did (the decoded file re-encoded without `version`, SHA-256 pinned
     from `2eac358`), so `parts` and `layout` are otherwise unchanged.
3. `form_file_test.dart`, "S07-14 AC3" (the bundled version 2 read with
   v0.6.0's 17 rules: it parses, the 23 census fills are kept by name and
   known to none, every other rule as before); `census_fill_rules_test.dart`,
   "S07-14 AC3" (filled with that form, the census fields print blank and
   the rest still fills).
4. `census_fill_rules_test.dart`, "S07-14 AC4" (plain entries under the
   practice give "2 entries, Aug 12 to Aug 26, 2026. See Work by
   activity."; the year's answer wins, with the app's value beside it).
5. `test/core/domain/report/report_advice_test.dart`, "S07-14 AC5" (one
   note for the copied blank that differs; none for one that agrees, one
   not copied, a box, a blank the app has nothing for; after the copied
   answers' note).
6. Unchanged and passing: `form_layout_test.dart`, `form_layout_qa_test.dart`,
   `pdf_report_renderer_test.dart` and `pdf_report_renderer_pdfium_test.dart`.
   The blank form's pages are read back with PDFium against TPWD's table.
7. `census_fill_rules_test.dart`, "S07-14 AC1, AC7" (design 6.7's
   strings; "Deer" and "Game birds" by the groups' form boxes, a feral hog
   neither).

Also changed, with dated comments, nothing weakened:

- `pwd_888_bundled_test.dart`:
  - S06-2 AC1 pins version 2;
  - the three census summaries are `censusSummary`;
  - the S06-2 list of proposed rules leaves the census rules to S07-14
    AC2's test;
  - the census rules' fields carry.
- `answer_rules_test.dart`'s S06-4 AC5: the census rules' fields carry
  (design 6.7: "These fields are marked carry").

Shared helpers: `test/support/census_report_fixtures.dart` gains a
practice for `censusEntry`, and answers and a form for
`censusReportOf`.

How to verify: `flutter test test/core/domain/report/census_fill_rules_test.dart
test/core/catalog test/core/domain/report/report_advice_test.dart
test/core/domain/report/answer_rules_test.dart`.

Readings for the analyst (built as below; none changes an AC):

1. "The 'Species' blanks of the other census items" (design 6.7's last
   row) are the aerial counts', protected species', nongame and
   miscellaneous counts' (four). Their "Additional Information" stays
   `workSummary`.
2. `censusSpecies` names every species the item's surveys counted (above
   0), most first, each once. "Unknown species" is named once for those
   this build doesn't know. Harvest records add no species.
3. `routeLength` and `routeVisibility`: one route with one value is the
   value alone. Otherwise each route is named, in the order of its first
   count, as "Texts and labels" orders them. A route measured again with
   other miles or acres gives each value with its name. A count with no
   route, or several, adds nothing.
4. `censusSummary`'s two deer species (Q252, left to the analyst): the
   first species is in the counts' sentence and each other species has a
   sentence of its own: "1 count, 7.70 miles, 420.00 visible acres, 20
   white-tailed deer: 21.00 acres per deer; bucks to does 1 : 2.50; 0.60
   fawns per doe. 3 mule deer: 140.00 acres per deer; …. See Census."
   - Acres per deer from some counts carries "(from 4 of 5 counts)", as on
     the screen.
   - An absent figure is left out with its "; ".
   - The miles and acres are left out when no count has them.
   - Observations of no deer read "1 observation." alone.
   - An item with records of several kinds has a sentence for each, then
     "See Census."; other surveys read "2 other surveys.".
5. The harvest's sentence lists species most first, as the section's
   totals do: "5 records: 12 mourning doves, 4 white-tailed deer (1 buck,
   3 does). See Census." The design's example has the deer first. If
   that order is wanted, the section's totals change with it.
6. `harvestHas`: `age` is years or an age class; `antlerData` is any of
   the eight antler measures as a number; `harvestDate` is any record (a
   record always has its date); `deer` and `gameBirds` are the species'
   group's `formBox` (Q253). A `from` or `what` this build doesn't know
   checks nothing.
7. AC5's note is a Note. It is given only for the four census blanks
   (`censusSpecies`, `routeLength`, `routeVisibility`, `censusSummary`)
   whose answer was copied and differs from a non-empty app value. Boxes
   don't get one: a copied box's "yes" against an app's empty value would
   say only that this year has no record. Its words say "counts" for every
   item, as AC5 gives them.
8. An older build (v0.6.0) reading version 2 fills nothing in the three
   summaries, where it printed `workSummary` before. That is design 6.7's
   rule for a rule it doesn't know (`_fill`).

Checks (S07-28 and S07-14 together, from `app/`):

- `flutter analyze`: no issues. `dart format --set-exit-if-changed lib test
  tool`: clean. `build_runner`: not needed.
- The changed test files (eight, 188 tests) pass with `TZ=UTC`,
  `TZ=America/Chicago` and `TZ=Australia/Sydney`.
- The committed shards, run one at a time with at least 6 GB free, `TMPDIR`
  on disk, `-- --concurrency=2`:
  - shard 1 of 3: 284 files, 3,964 passed, 2 skipped;
  - shard 2 of 3: 284 files, 3,918 passed, 4 skipped. That is its second
    run. The first failed one test, QA's "QA S07-9 AC14 (round 6): a value
    naming a deleted count, read just as another count is started, …" in
    `census_providers_qa_test.dart`, which neither story touches. Its
    `inProgress` helper waits at most a second, then reads
    `countInProgressProvider` with `requireValue`, which found it loading
    under the shard's load. The file passes alone three times out of
    three. It is for QA: a flaky wait, not a defect of these stories.
  - shard 3 of 3: 283 files, 3,877 passed, 10 skipped.

### S07-15 The census and harvest CSVs (RPT-4)

Status: Done (QA round 9, 2026-12-18: AC1 to AC6 pass, no defect; `docs/qa/sprint-07-report.md`)
Traces: RPT-4, RPT-3, D54, D65; design 6.8

As a landowner, I want my census counts and harvest records as
spreadsheets, so that I can keep my own records over the years.

**Acceptance criteria**

1. Given "Census counts, version 1" (`census_columns.dart`), then its 27
   headers, their order and their types are design 6.8's, letter for
   letter, pinned whole by a test; one row per survey, species and class
   (the sum of the live lines), by date, then when logged, then species;
   a survey with no counts has one row with no species and a count of
   0. [unit]
2. Given "Harvest records, version 1" (`harvest_columns.dart`), then its
   28 headers, order and types are design 6.8's, pinned whole; one row a
   record, by date, then when logged. [unit]
3. Given the fixed lists ("Survey", "Observed from", "Wind direction",
   "Class", "Sex", "Age class", "Weight type", yes or no), then each
   column writes from its own list, the words never reworded (D54 as
   amended); a stored word this build doesn't know writes as stored.
   [unit]
4. Given column 26 of the census counts ("Last changed at (UTC)"), then
   it is the latest of the entry's, the survey's and its lines' changes
   (Q259). (Answered 2026-12-12: the latest `updated_at` of the three,
   deleted lines included, the same on every row of the survey; the
   harvest file's column 27 is the later `updated_at` of the entry and
   the harvest record.) [unit]
5. Given the rows, then they come from the report's model (S07-13), and
   the writer's formula guard covers the new text cells. [unit]
6. Given "Export CSV", then the entries file is shared always and each
   of "2026 census counts - Home Ranch.csv" and "2026 harvest records -
   Home Ranch.csv" when it has rows, in one share sheet, through a new
   `ShareSheet` method for several files. A file not written says "The
   CSV file couldn't be written."; files written but not shared say "The
   CSV files couldn't be shared." [widget, with a fake share sheet]

**Notes for the developer**

- No figure is exported (D51): acres per deer and the ratios are worked
  out from columns 17 and 20 to 22.
- The Sheet's tabs (SYN-8) will be written from the same two lists
  later.

**Handoff** (developer, 2026-12-17)

Built on `a4f311c`. Every AC is built. No package added, nothing stored
changes. D07-6 (S07-13) is fixed in the same batch. Paths under `app/`.

What changed:

- `lib/core/domain/report/census_columns.dart` (new):
  - `censusCountColumns`, "Census counts, version 1": 27 columns, design
    6.8's headers and types.
  - The fixed lists' own words: `exportSurveyText`,
    `exportObservedFromText`, `exportWindDirectionText`, `exportClassText`.
  - `fixedWord`: a stored word this build doesn't know writes as stored.
  - `ExportedCensusCount` and `exportedCensusCounts(YearReport)`: the rows,
    from S07-13's Census section (its counts, observations and other
    surveys) and their "Work by activity" entries.
- `lib/core/domain/report/harvest_columns.dart` (new):
  - `harvestColumns`, "Harvest records, version 1": 28 columns.
  - "Sex", "Age class" and "Weight type" words.
  - `ExportedHarvest` and `exportedHarvests(YearReport)`.
- `lib/core/domain/report/report_inputs.dart`: `ReportSurvey.linesChangedAt`.
  `lib/core/data/report_service.dart`: the census lines are read with the
  deleted ones (one query), the totals still adding the live ones, and
  `linesChangedAt` is their latest `updated_at` (AC4, Q259).
- `lib/core/domain/report/export_names.dart`: `censusCountsFileName` and
  `harvestRecordsFileName`; `isCsvExportFileName` matches all three
  exports, so the next export deletes them all.
- `lib/core/platform/share_sheet.dart`: `ShareSheet.shareFiles` (one
  `share_plus` call with every file).
- `lib/features/reports/csv_export.dart`: `CsvExporter.writeAll` deletes
  earlier exports once, then writes every file. When one fails, none is
  left and it throws. `write` is `writeAll` of one.
- `lib/features/reports/report_screen.dart`: "Export CSV" writes the
  entries and each census file that has rows.
  - One file: `write` and `shareFile`, as before.
  - Several: `writeAll` and `shareFiles`, in one sheet.
  - A failed write says "The CSV file couldn't be written."; a failed share
    of several says "The CSV files couldn't be shared."
    (`csvFilesShareFailedMessage`).

Tests, by AC (under `test/`):

1. `core/domain/report/census_columns_test.dart` (new), "S07-15 AC1" (2):
   - the 27 headers and types listed whole, and the header line written;
   - the rows of five surveys in order (by date, then when logged, then
     species name), classes in the labels' order then unknown ones, a
     survey with no counts as one row with no species and a count of 0;
   - one row written whole (the route's "7.70" and "420.00", "21:42" and
     "00:50", the entry's practice, status, map features and photos);
   - no Census section, no rows.
2. `core/domain/report/harvest_columns_test.dart` (new), "S07-15 AC2" (2:
   the 28 headers and types; the rows by date, then when logged; a buck
   written whole).
3. `census_columns_test.dart` and `harvest_columns_test.dart`, "S07-15
   AC3":
   - each list's words;
   - a method, place, class key, age class or weight type this build
     doesn't know, as stored ("cameraSurvey", "treeStand", "yearling",
     "subadult", "hanging"); "Calm".
4. "S07-15 AC4" in both files (the lines' change, the entry's, the same
   on every row; the later of entry and record).
   `core/data/report_service_test.dart`, "S07-15 AC4" (through the write
   path: an undone tap's deleted line moves `linesChangedAt`, and the
   totals add the live lines alone).
5. "S07-15 AC5" in both files (each row's survey or record and entry are
   the report's model's; "=", "-", "+" and "@" cells guarded in the
   written text).
6. `features/reports/report_screen_test.dart`, "S07-15 AC6" (3, with the
   fake share sheet):
   - three files written and shared together, each byte for byte the
     model's;
   - a harvest record alone gives two files; no census record gives the
     entries file alone, through `shareFile` as before;
   - "The CSV file couldn't be written." with nothing shared, and "The CSV
     files couldn't be shared.".

   `features/reports/csv_export_test.dart`, "S07-15 AC6" (2: `writeAll`
   writes all three after deleting earlier exports of all three; one that
   can't be written leaves none). `core/domain/report/export_names_test.dart`:
   the two names, made safe and cut as the entries' is, and
   `isCsvExportFileName` for all three (S06-7 AC4's test gained two
   names).

Shared helpers: `test/support/census_report_fixtures.dart` takes
`updatedAt` for an entry, a survey or a harvest record, and
`linesChangedAt` for a survey. `csv_export_fakes.dart` gains `writeAll`
(and `batches`), and `backup_fakes.dart`'s `FakeShareSheet` gains
`shareFiles` (and `sharedTogether`).

How to verify: `flutter test test/core/domain/report/census_columns_test.dart
test/core/domain/report/harvest_columns_test.dart
test/features/reports test/core/domain/report/export_names_test.dart
test/core/data/report_service_test.dart`. On the phone: "Annual report",
"Export CSV" with counts and a harvest in the year; the share sheet
offers three files.

Checks (from `app/`, S07-15 and D07-6 together):

- `flutter analyze`: no issues. `dart format --set-exit-if-changed lib test
  tool`: clean. `build_runner`: not needed.
- The changed test files (nine, 168 tests) pass with `TZ=UTC`,
  `TZ=America/Chicago` and `TZ=Australia/Sydney`.
- The committed shards, one at a time, each with at least 6 GB free,
  `TMPDIR` on disk, `-- --concurrency=2`:
  - shard 1 of 3: 285 files, 3,973 passed, 1 skipped;
  - shard 2 of 3: 285 files, 3,896 passed, 4 skipped;
  - shard 3 of 3: 284 files, 3,924 passed, 7 skipped.

Readings for the analyst (built as below; none changes an AC):

1. **"Class" for a class key this build doesn't know writes the key as
   stored**, as AC3 says, rather than design 6.8's "Other". "Class label"
   (the species' own word) says "Other" for a class its labels don't name,
   as the screens do. A known key on a species whose labels don't name it
   (an "adult" deer line) writes "Adult" and "Other".
2. A survey's rows are its species by name (then key), each species'
   classes in its labels' order, then the classes they don't name. A class
   whose live lines add up to 0 has no row; a survey with no row left has
   the one empty row.
3. "Survey" for a method this build doesn't know writes the method as
   stored; "Survey name" is the custom survey's name.
4. "Route miles" and "Visible acres" are the count's (S07-12's
   `seasonRunOf`), rounded once, half up, to two decimals as the app shows
   them (D60's rounding), so the file and the report agree. They're blank
   for observations and other surveys.
5. "Map features" and "Practice", "Plan status", "Photos" and "Logged on
   site" are the entry's as the entries' file writes them. A measure
   stored as something other than a number is blank (D16: not recorded).
6. With only the entries file to share, the export calls `write` and
   `shareFile` as before, and its messages are S06-7's. With several
   files, the whole lot is written or none (`writeAll`), and a share
   failure says "files".

### S07-16 Visibility readings (optional, last)

Status: Todo
Traces: CEN-3, NFR-4, NFR-14, NFR-15, D61, D64; design 6.1 ("Add a measurement"), 6.3 (rule 5), 6.5

As a landowner, I want to enter my route's visibility readings and let
the app work out the visible acres, so that I use TPWD's method as
written.

**Acceptance criteria**

1. Given "Add a measurement", then it offers "Enter visible acres" (as
   S07-6) and "Enter visibility readings". [widget]
2. Given the readings, then each stop is a row ("Stop 0 (start)", "Stop
   1", …) with "Left (yd)" and "Right (yd)", each checked as typed (0
   to 999); "Add a stop" adds a row, and moving from a right reading to
   the next stop's left keeps the keyboard open. [widget]
3. Given the readings so far, then the screen shows the running total
   and each step of TPWD's formula ("4,744 yards over 78 readings =
   60.82 yards average", "60.82 × 7.70 miles × 1,760 ÷ 4,840 = 170.30
   visible acres"), with "Miles driven" proposed from the map's line on
   the measurement's date. [widget]
4. Given a reading over 250 yards, then it advises "TPWD: readings go no
   farther than 250 yards from the road." (sourced, Appendix L) and
   doesn't block. [widget]
5. Given the app closed while readings are entered, then what was
   entered is there when the screen is opened again (Q260). (Answered
   2026-12-12: a stop is written when both its sides are valid, never
   half a stop, so the stored list, `[[left, right], …]` in whole yards
   in route order with the start first, is always readable; the
   measurement applies as it stands, and its row says "From 12
   visibility readings" as any other, with no "so far".) [widget]
6. Given a measurement with readings, then S07-3 AC4 works out its
   acres, and S07-6's rows say "From 78 visibility readings". [unit,
   widget]

**Notes for the developer**

- 156 numbers on a phone (78 stops): one stop per row, a lazy list.
- If this story slips, entered acres cover CEN-3 and the `readings`
  column is already there (design 9).

### S07-17 Tolerant reads of `documents.size_bytes`

Status: Done (QA round 3, 2026-12-14: D07-1 fixed; AC1 to AC3 and the definition of done pass; `docs/qa/sprint-07-report.md`)
Traces: D16, D17, O15, SYN-10; v0.6.0 observation 35 (`sprint-06.md`, "Out of scope for v0.6.0")

Plumbing; nothing a user sees changes.

**Acceptance criteria**

1. Given rows of `documents` whose `size_bytes` is 'abc', '', 1.5, -1 or
   a blob, when they are read through `DocumentRepository.getById`,
   `watchForProperty`, `withoutContentHash`, `allIncludingDeleted` and
   `PlanDocumentRepository.documentsFor`, then nothing throws, the size
   reads as unknown (null), and the rest of the row is intact. [unit]
2. Given such a row, then `FileSweep.run` and `ContentHashBackfill.run`
   complete. [unit]
3. Given every read of `documents`, then `size_bytes` is mapped through
   one tolerant reader (`readStoredSizeBytes`, moved to
   `core/data/mappers.dart`, or a column converter); a whole number of
   zero or more reads as itself. [unit]

**Notes for the developer**

- Whether the whole-`double` branch SQLite never reaches stays is the
  developer's choice (QA's side note in round 11).
- Whether a restore or a merge also refuses or cleans such values is the
  sync design pass's question (observation 3), not this story's.

**Handoff** (developer, 2026-12-13)

Built on `47d99b8`. Nothing a user sees changes; no package, no schema
version, no migration.

What changed (paths under `app/`):

- **AC3's "column converter" route.** `lib/core/data/converters.dart`:
  `readStoredSizeBytes` moved here from `report_service.dart`, unchanged
  (the whole-`double` branch stays, with a comment that SQLite doesn't
  reach it: harmless, and its tests already cover it). Beside it,
  `StoredSizeBytesType` (a drift `CustomSqlType<int>` whose SQL type is
  still INTEGER and whose `read` calls `readStoredSizeBytes`, giving the
  sentinel `unknown` (-1) for anything else) and
  `StoredSizeBytesConverter` (`fromSql`: a negative or null reads as null;
  `toSql`: unchanged). A converter alone can't do it: drift reads an
  INTEGER column with its own int read before any converter runs, and
  that read throws on 'abc', '' and a blob and cuts 1.5 to 1. A custom
  type's `read` must return a value, hence the sentinel and the
  converter.
- `lib/core/data/tables/documents.dart`: `sizeBytes` is
  `customType(const StoredSizeBytesType()).nullable().map(const
  StoredSizeBytesConverter())()`. `database.g.dart` regenerated
  (`build_runner`): `$DocumentsTable.map`, `toColumns` and the companion
  now go through the type and the converter. So every read of
  `documents` (`select`, `watch`, joins' `readTable`, `selectOnly` with
  `readWithConverter`, and the rows the write path reads back) maps the
  column through the one reader. `Document.sizeBytes` stays `int?`, so
  no caller changes. The CREATE TABLE is unchanged (`"size_bytes"
  INTEGER NULL`); `schemaShape` and the v7 schema tests see no
  difference, and drift_dev dumps a custom type by its runtime SQL, so a
  future schema dump still says `int`.
- `lib/core/data/report_service.dart`: `readInputs` reads `d.sizeBytes`
  with `readWithConverter` instead of its own `dartCast<DriftAny>` and
  `readStoredSizeBytes`.
- `document_repository.dart`, `plan_document_repository.dart` and
  `mappers.dart` needed no change: their reads go through the column.
  Files beyond the story's list: `tables/documents.dart`,
  `converters.dart` and `database.g.dart`, which the converter route
  needs (S07-4 changes no table, so `database.g.dart` merges with it
  cleanly; regenerate if not).

Tests (new: `test/core/data/stored_size_bytes_test.dart`, 13 tests):

- AC1: for each of 'abc', '', 1.5, -1 and a blob, written with raw SQL
  (SQLite keeps each as written, checked with `typeof`), `getById`,
  `watchForProperty`, `withoutContentHash`, `allIncludingDeleted` and
  `documentsFor` (and `watchById`, `watchDocumentsFor`) return the row
  equal to the one written with only `sizeBytes` null, and the stored
  value is unchanged afterwards. A receipt with each value lists through
  `watchItemsForEntry` and `watchForEntry` with a null size, and
  `setKind` (the write path reads the row back) works and leaves the
  stored value as it was (D16).
- AC2: `ContentHashBackfill.run` fills all five such documents (their
  sizes still as stored); `FileSweep.run` completes over them, keeps
  their files and deletes an old orphan.
- AC3: `readStoredSizeBytes`'s S06-25 test, moved from
  `report_service_test.dart` with its unit (T1, its name kept); the
  column's type and converter, and `pragma_table_info` still INTEGER;
  type plus converter read exactly what `readStoredSizeBytes` reads; 0,
  1, 14,000,000, 2^53+1, 2^63-1 and '8000000' (stored as an INTEGER) read
  as themselves through the five methods; a scan of `lib/` (generated
  files left out): `readStoredSizeBytes` declared and called only in
  `converters.dart`, and no bare `.read(…sizeBytes)`, `rawSqlValue` or
  `sizeBytes.dartCast`. `report_service_test.dart`'s other S06-25 tests
  (readInputs, QA round 11's SQLite cases) pass unchanged.

How to verify: from `app/`, `flutter analyze` (no issues), `dart format
--set-exit-if-changed lib test tool` (no change), `flutter test
test/core/data/stored_size_bytes_test.dart`, then the shards one at a
time: shard 1 of 3, 3,840 passed, 9 skipped;
shard 2 of 3, 3,507 passed, 1 skipped; shard 3 of 3, 3,561 passed, 2
skipped. Before the shards, the affected files (`test/core/data/`'s
document, plan file, sweep, hash, import, report service, attachment,
database and backup tests, `test/core/data/write/`, `test/drift/` and
`test/features/`' document, plan file and attach tests): 855 passed.

Not done here, by the notes: whether a restore or a merge refuses or
cleans such values (the sync design pass, observation 3).

**Fixed D07-1 (developer, 2026-12-14, on `2df2601`):**
`app/drift_schemas/app_database/drift_schema_v7.json` deleted and made
again with `dart run drift_dev make-migrations` (from `app/`; exit 0, and
a second run exits 0 with no change). Only that file changed: five
lines, `documents.size_bytes`' `type_converter`
(`const StoredSizeBytesConverter()`, `int?`); `database.steps.dart` and
the generated schema tests are unchanged. QA's test `QA S07-17 (round 2,
D07-1): the committed v7 schema dump is today's: …`
(`app/test/drift/app_database/migration_v6_to_v7_qa_test.dart`) has its
`skip` removed and passes. Checks: as under S07-4's D07-2 fix. Status
left for QA.

### S07-18 Drive sharing spike: two accounts, one folder, `drive.file`

Status: Todo (the prototype and its workflow are being built; AC5 to
AC7 wait for the owner's run)
Carried from: S03-27 (`sprint-03.md`, with its note of 2026-12-12)
Traces: Release phases (Phase 0 spike: "Drive sharing between two accounts under drive.file"), Risks ("A spouse's app can't read a shared folder under the narrow drive.file permission"), SYN-2, SYN-3, SYN-7, SYN-9, USR-4, USR-7, NFR-6; O6, O20

Spike story. A throwaway prototype, kept out of the app, answers the
requirements' biggest open risk before any sync code is written: can a
second Google account's app read, and write into, a folder the owner
shares, including files added later, under the narrow `drive.file`
scope? Its output, `docs/design/drive-spike.md`, is the input to the
architect's sync design pass. It doesn't hold v0.7.0 and touches no app
file.

**The owner's setup is done** (Q96; main session, 2026-12-12): a Google
Cloud project with the Drive API on; a consent screen in Testing with
the `drive.file` scope and both accounts as test users; an Android
client for `com.wildlifeplantracker.drivespike` with **the committed
debug key's** SHA-1 (`app/android/keystores/debug.keystore`), so the
spike is built and signed without the owner's secrets; and a Web
application client whose id is the repository secret
`WPT_GOOGLE_WEB_CLIENT_ID`, passed only at build time. This replaces
S03-27's "signed with S02-20's release key secrets".

**Acceptance criteria**

1. Given the repository, then the prototype is its own Flutter project in
   `spikes/drive_sharing/`, with its own `pubspec.yaml`, the application
   id `com.wildlifeplantracker.drivespike` (so it installs beside the
   app) and a README saying how to build and run it. Nothing under
   `app/` changes, `app/pubspec.yaml` gains no package, and `ci.yml`'s
   jobs don't analyze, build or test the spike. [manual: the diff]
2. Given the spike's `pubspec.yaml`, then it uses `google_sign_in` and
   `googleapis` (approved, CLAUDE.md's "Later sprints" row), added with
   `flutter pub add`; their versions and release dates are recorded in
   `drive-spike.md`, and every other package its lock file brings is
   listed in the handoff with its publisher (Q256). [manual]
3. Given the repository, then it holds no OAuth client id or secret, no
   token, no key fingerprint and no account address; the web client id
   reaches the build only through `--dart-define` from the secret
   `WPT_GOOGLE_WEB_CLIENT_ID`; a search for `apps.googleusercontent.com`
   finds nothing. Given `.github/workflows/drive-spike.yml`, then it runs
   only when started by hand (`workflow_dispatch`), builds the APK
   signed with the committed debug key, and uploads it as an artifact
   kept for 7 days. [manual]
4. Given the prototype, then it asks only for
   `https://www.googleapis.com/auth/drive.file`, has one button per
   check in AC5, and shows each call's result, or its full error, on
   screen and in a log that can be copied. [manual]
5. Given account A (the owner) and account B (a second account), on one
   or two phones, then each of S03-27 AC5's ten checks is run and
   recorded as passed or failed, with the exact error where it failed:
   (1) A creates a folder "WPT spike <date>" and `a1.json` in it; (2) A
   shares the folder with B as a writer through the API, and a second
   folder from Drive's web page; (3) B finds each folder, by listing
   what is shared and by the pasted id; (4) B reads `a1.json`; (5) A adds
   `a2.json` after sharing and B reads it, with nothing done in Drive's
   own apps; (6) B creates `b1.json` and `b2.json`, and A lists and reads
   both; (7) B replaces `b1.json`'s content and A reads it; (8) A finds
   B's new file through the changes feed or by `modifiedTime`, timed;
   (9) A removes B's access and B's next read fails, error noted
   (USR-7); (10) A shares again and offers B ownership of the folder; B
   accepts (in the app if `drive.file` allows it, else in Drive's app,
   noted), adds `b3.json`, and A still lists and reads every file (O20).
   [manual, Needs device and two Google accounts]
6. Given a check that fails under `drive.file`, then the spike notes what
   would make it pass (Google's file picker opening the folder in B's
   app, or the broader `drive` scope, which would need Google's
   verification for the Play Store) and may try it in the prototype if
   it needs no new package. It never changes the app's scope. [manual]
7. Given `docs/design/drive-spike.md`, then it records the date, the
   phones and Android versions, the package versions, the consent
   screen's status and what each account saw when signing in, a table of
   AC5's checks with their results, the timings, and a conclusion with
   the evidence on whether SYN-2, SYN-3, SYN-7 and SYN-9 can work under
   `drive.file`, and what the architect's sync pass must decide. It names
   no account and holds no id. [manual; the architect reads it]
8. Given the spike is done, then the prototype stays out of `app/` and
   can be deleted once the architect's sync pass no longer needs it.
   [manual]

**Notes for the developer**

- The owner runs AC5 with the two accounts and sends the copied logs;
  the developer turns them into `drive-spike.md`, without addresses or
  ids.
- Check `google_sign_in`'s current API for asking for a scope (it has
  changed between major versions) and use `googleapis`' `DriveApi` with
  the access token it gives.
- Keep the code short and plain: it is evidence, not a base for the
  sync code.
- A debug-key build is fine for a prototype the owner installs by hand;
  it never reaches the Play Store.

### S07-20 A measurement's unreadable date can be replaced

Status: Done (QA round 5, 2026-12-15: AC1 to AC5 pass, no defect; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, D16, D41, D45, D61; S07-6's reading 8; QA round 2's observation 7
Added by the analyst on 2026-12-14.

As a landowner, I want to set a measurement's start to "From the
beginning" even when its stored date is broken, so that my Save does
what the screen shows.

A measurement whose stored `effective_from` passes the CHECK's shape but
isn't a real date ('2026-02-30', S07-1 AC4) is shown as stored (S07-6
AC2, AC4). Today, turning "From the beginning" on for it and tapping
"Save" writes nothing for the date and reports no error, because
`MeasurementFields` holds "from the beginning" and "a date this build
can't read" as the same null, so D41's comparison finds no change. Only
another version's data, a hand-edited backup or a later merge can hold
such a date, but a Save that silently drops the user's choice is wrong.

**Acceptance criteria**

1. Given a measurement stored with `effective_from` '2026-02-30', when
   "Edit measurement" opens, "From the beginning" is turned on and
   "Save" is tapped, then `effective_from` is written NULL in one
   update, its row then reads "From the beginning · 400.00 visible
   acres", and `changes` records the date's change from '2026-02-30' to
   none (LOG-9). [unit, widget]
2. Given the same measurement, when a date is picked (Sep 1, 2026) and
   "Save" is tapped, then '2026-09-01' is written and the row reads
   "From Sep 1, 2026 · 400.00 visible acres". [widget]
3. Given the same measurement, when only its acres, miles or notes
   change and "Save" is tapped, then `effective_from` isn't written and
   keeps '2026-02-30' (D16, D41), and no date error is shown or raised
   for the kept text. [unit, widget]
4. Given `MeasurementFields`, then it tells apart from the beginning, a
   real date and a stored text that isn't a real date, which it carries
   only as the value a form opened with: `changedColumnsFrom` names
   `effective_from` exactly when the date a Save gives differs from the
   one stored (text against text); and neither `add` nor `update` can
   write a text that isn't a real date: a Save that would is refused
   `WriteRefused` `invalid`, writing nothing. (Analyst, 2026-12-16, the
   handoff's reading: an `unreadableDate` that holds a real date's text
   is refused like any other, not normalized; only
   `MeasurementFields.opened` sets it, from a row whose text isn't a
   real date.) [unit]
5. Given a measurement from the beginning or with a real date, then the
   editor and the repository behave exactly as S07-6 AC3 and AC4 and
   S07-4 AC9 say: their tests pass unchanged. [unit, widget]

**Notes for the developer**

- Files: `MeasurementFields` in
  `lib/core/data/repositories/route_visibility_repository.dart` (for
  example a date value with three cases, or the stored text kept beside
  `effectiveFrom` for the comparison), and `_opened` in
  `lib/features/map/measurement_editor.dart`, which builds the opened
  fields from `RouteVisibilityInfo.effectiveFromText`. Tests in
  `route_visibility_repository_test.dart` and
  `measurement_editor_test.dart`.
- The rules check only the changed columns (`refuseInvalid(…, columns:)`),
  so a kept unreadable date never trips "Date can't be in the future".
- S07-6's widget test "S07-6 AC2 (QA observation 7)" and its unit test
  stay; the handoff names any test whose name changes.
- No schema change, no new text. Build it before S07-16, which also
  changes the editor.

**Handoff (developer, 2026-12-14).**
- What changed: `MeasurementFields` (in
  `app/lib/core/data/repositories/route_visibility_repository.dart`)
  gains `unreadableDate`, the stored text that isn't a real date, beside
  `effectiveFrom`, so its date is one of three: from the beginning (both
  null), a real date, or that text (an assert keeps the two apart). The
  new `MeasurementFields.opened(RouteVisibilityInfo)` builds a form's
  opened fields from the row (`RouteVisibilityInfo.unreadableDate`, which
  S07-1 already had). The date's text for the comparison and the write
  is the real date's, the kept text, or null, so `changedColumnsFrom`
  compares text against text. `errors()` gives an `effective_from` error
  for any `unreadableDate` (internal text "not a real date: …", never
  shown: no form can give one, so no new text), so `add` always refuses
  it, and `update` refuses it exactly when the date changed to it; a kept
  one isn't a changed column, so it is neither checked nor written.
  `changedColumnsFrom` still builds no encoded value (D07-2), and
  `changesFrom` still derives its columns from it.
  `app/lib/features/map/measurement_editor.dart`: `_opened` is
  `MeasurementFields.opened(initial)`; `_now()` carries the kept text
  while "From the beginning" is off and no date has been picked, and
  none when the switch is on (AC1) or a date is picked (AC2). Turning
  the switch on and off again keeps the text (the field still shows it).
  No schema change, no new text, no new package.
- Tests, by criterion:
  - AC1: `test/core/data/route_visibility_repository_test.dart` "S07-20
    AC1: …" (one update, NULL written, `changes` reads `effective_from:
    "2026-02-30" -> null`); `test/features/map/measurement_editor_test.dart`
    "S07-20 AC1: …" (the switch on, Save, the row reads "From the
    beginning · 400.00 visible acres"). The widget test fails on the code
    before this story (checked).
  - AC2: the editor's "S07-20 AC2: …" (Sep 1, 2026 picked, '2026-09-01'
    written, "From Sep 1, 2026 · 400.00 visible acres"), and a unit
    "S07-20 AC2 (unit): …" with its `changes` line.
  - AC3: the repository's "S07-20 AC3: …" (acres, then miles, then
    notes: no `effective_from` column, the text kept, no date line in
    `changes`, an unchanged Save writes nothing); the editor's three
    "S07-20 AC3: only its acres/miles/notes changed …" and "S07-20 AC3:
    "From the beginning" turned on and off again keeps '2026-02-30' too".
  - AC4: the repository's "S07-20 AC4: it tells apart …" (five forms,
    every pair: `effective_from` named exactly when the texts differ, and
    `changedColumnsFrom` equals `changesFrom`'s keys; the three cases as
    opened from a row) and "S07-20 AC4: neither add nor update writes a
    text that isn't a real date …" (`add`, `update` into it with and
    without another change, and one unreadable text to another: each
    `invalid`, nothing written).
  - AC5: unchanged and passing: S07-6's editor and screen tests,
    including "S07-6 AC2 (QA observation 7)", and S07-4's repository
    tests, including "S07-4 AC11 (D07-2): the columns an update checks
    are the ones it writes, found without encoding the readings". No
    test was renamed, weakened or deleted.
- How to verify: from `app/`, `flutter test
  test/core/data/route_visibility_repository_test.dart
  test/core/data/route_visibility_repository_qa_test.dart
  test/features/map/measurement_editor_test.dart
  test/features/map/visible_acres_screen_test.dart`. On a phone: no form
  can make such a date; it needs a hand-edited backup.
- Full run (T4), for both stories: `dart run tool/test_shards.dart
  --shard k --of 3 --run`, one at a time, on this worktree before QA
  round 3's four species files were brought in: shard 1, 3,819 passed
  and 1 skipped; shard 2, 3,520 passed and 8 skipped; shard 3, 3,852
  passed and 3 skipped; none failed. Then, with QA round 3's four files
  added (from `f8aa9f9`, see S07-21's handoff), those four (21 tests)
  and the four species files of S07-5 and S07-21 passed (90 tests in
  all), and `flutter analyze` and `dart format --set-exit-if-changed lib
  test tool` were clean. The shards weren't run again with the four
  files in: adding files moves others between shards.
- Readings: none new. `MeasurementFields` with an `unreadableDate` that
  is in fact a real date's text ('2026-09-01') isn't normalized: it is
  refused like any other; only `MeasurementFields.opened` sets it, from
  `RouteVisibilityInfo.unreadableDate`, which is null for a real date.

### S07-21 The picker's "More species" lists unlisted custom species

Status: Done (QA round 5, 2026-12-15: AC1 to AC5 pass, no defect; QA round 3's observation 13 closed; `docs/qa/sprint-07-report.md`)
Traces: CEN-7, D59, O18; design 6.1 ("Species"); S07-5's reading 3
Added by the analyst on 2026-12-14.

As a landowner, I want a species of my own that I turned off to be one
tap away in a form, so that I don't add it again under a new key and
split its counts.

As built (S07-5), the picker's "More species" holds the bundled list
only, so a custom species the user turned off can't be picked in a form;
adding it again gives AC4's advice but saves a second custom species
with a new key, and its counts then split between two keys (D59). The
picker's fold now holds what the "Species" screen's "Not shown" holds.
This departs from design 6.1's "the rest of the bundled list" ("Gaps
and readings of the design", 23).

**Acceptance criteria**

1. Given a property with a custom species turned off ("Red stag",
   `listed` 0), when the picker opens and "More species" is opened, then
   it lists the rest of the bundled list in the file's order, then the
   unlisted custom species by name, then "Add a species": the same
   species, in the same order, as the "Species" screen's "Not shown".
   [widget]
2. Given "Red stag" picked from "More species", then its row is written
   `listed` 1 with its key unchanged and no new row (S07-4 AC10), and
   the picker returns it; it is then among the listed species. [widget]
3. Given that pick's write refused or failed, then "The species list
   couldn't be saved." shows and the picker stays open, as for a
   catalog species (S07-5 AC6). [widget]
4. Given `PropertySpeciesList`, then `moreSpecies` equals `notShown`
   for any catalog and rows, in the same order. [unit]
5. Given a 320 dp wide screen at 200% text, then the open fold with a
   custom species doesn't overflow and each row is at least 48 dp high.
   [widget]

**Notes for the developer**

- Files: `lib/core/domain/census/species_list.dart` (`moreSpecies`),
  `lib/core/widgets/species_picker.dart`; tests in
  `species_list_test.dart` and `species_picker_test.dart`. S07-5's tests
  that pin "More species" as the bundled list alone change with a dated
  "S07-21 (2026-12-14)" comment, none weakened.
- A custom species row in the fold shows its name as typed, as on the
  screen; its kind isn't shown in the picker.
- No new text, no new route, no schema change.

**Handoff (developer, 2026-12-14).**
- What changed: `PropertySpeciesList.moreSpecies`
  (`app/lib/core/domain/census/species_list.dart`) is now `notShown`
  itself: the rest of the bundled list in file order, then the
  property's own unlisted species by name. `SpeciesTexts.moreSpecies`'s
  doc comment and `app/lib/core/widgets/species_picker.dart`'s doc
  comment say so. The picker needed no code change: its fold already
  shows each species' name only (no kind) and lists a picked species
  with `setListed(…, listed: true)`, which updates a custom species' own
  row (key unchanged, no new row, S07-4 AC10) and returns it. Its public
  API (`SpeciesPicker.open(context, propertyId:)` returning
  `SpeciesInfo?`) is unchanged, so S07-7 merges as it is. No new text,
  route, schema change or package.
- Tests, by criterion:
  - AC1: `test/core/widgets/species_picker_test.dart` "S07-21 AC1: …":
    "Red stag" and "Emu" turned off, "Bison" listed, coyote turned off;
    the "Species" screen's "Not shown" is read from the whole app, then
    the picker's fold equals it key for key, after the bundled rest,
    "Emu" then "Red stag", and "Add a species" last; each custom row
    shows its name, without its kind; "Bison" stays with the listed.
  - AC2: "S07-21 AC2: …": the pick writes `listed` 1 on the same row id
    and key, no row is added, the picker returns "Red stag" (hoofed), and
    opened again it is among the listed and not in the fold.
  - AC3: "S07-21 AC3: a refused/failed write for "Red stag" …" (two
    tests): the message, the picker stays, the row stays unlisted, then
    a retry returns it.
  - AC4: `test/core/domain/census/species_list_test.dart` group "S07-21
    AC4": the bundled file with no rows and with rows of every kind
    (unknown keys too); an empty file and one with every species listed
    by default; 200 seeded catalogs and row sets.
  - AC5: "S07-21 AC5 (light)" and "(dark)": 320 dp at 200% text, the
    fold open with a long custom name: the guidelines, each row at least
    48 dp, no text cut, no overflow.
  - Every new test fails on the code before this story (checked).
- Tests changed with a dated "S07-21 (2026-12-14)" comment, none
  weakened: in `species_list_test.dart`, "S07-5 AC6: "More species" is
  the rest of the bundled list alone, in file order" is now "S07-5 AC6,
  S07-21 AC1: "More species" is the rest of the bundled list in file
  order, then the unlisted custom species" (the bundled part still
  pinned in file order, the custom one now expected after it, the listed
  custom one still out). In `species_picker_test.dart`, "S07-5 AC6: the
  property's own listed species follow the file's, by name, with their
  kind; unlisted ones aren't in the picker" is now "… unlisted ones are
  in "More species" (S07-21)" (the unlisted one expected in the fold, the
  listed one still only with the listed).
- QA round 3's files (committed at `f8aa9f9`, not yet merged into
  `sprint-07`) were checked out into this worktree as the main session
  asked: `test/core/widgets/species_picker_qa_test.dart`,
  `test/core/domain/census/species_list_qa_test.dart`,
  `test/core/widgets/species_box_qa_test.dart` and
  `test/features/properties/species_screen_qa_test.dart`. S07-21 made
  two of their assertions untrue. Each now checks the new behavior, with
  a dated "S07-21 (2026-12-14)" comment and a name that says "changed by
  S07-21" (T3). Every other assertion is as QA wrote it:
  - `species_picker_qa_test.dart`, was "QA S07-5 AC6, AC7 (round 3): the
    property's own species turned off is in neither part of the picker;
    …", now "QA S07-5 AC6, AC7 (round 3), S07-21 AC1: the property's own
    species turned off is in "More species" alone (changed by S07-21);
    …". The species turned off, once in no row, is now in exactly one
    row, `species-more-<key>` (QA's observation 13, which is this gap).
    Its second half is unchanged: "Add a species" with the same name
    still advises it, adds a second species with a new key and leaves
    the first one off. S07-21 doesn't change the box (O18: advice, not a
    block).
  - `species_list_qa_test.dart`, was "QA S07-5 AC2 (round 3): two
    custom species of one name are both listed, by name and then by key,
    whatever the names' case", now "QA S07-5 AC2 (round 3), S07-21 AC4:
    … ; the unlisted ones end "More species" (changed by S07-21)". The
    custom keys in `moreSpecies`, once expected empty, are now
    `['custom.e', 'custom.d']` ("aardvark", then "Ringtail", by name, as
    in `notShown`).
  - `species_box_qa_test.dart`'s "QA S07-5 AC4 (round 3): the name of
    the property's own species that is turned off is advised too, and
    "Add" still adds a second species …" is about the box alone and
    still holds, so it is unchanged, as is `species_screen_qa_test.dart`.
- For S07-7's developer: a test that pins the fold as the bundled list
  alone changes with this story (the analyst's note "For S07-7's QA").
- How to verify: from `app/`, `flutter test
  test/core/domain/census/species_list_test.dart
  test/core/domain/census/species_list_qa_test.dart
  test/core/widgets/species_picker_test.dart
  test/core/widgets/species_picker_qa_test.dart
  test/core/widgets/species_box_qa_test.dart
  test/features/properties/species_screen_test.dart
  test/features/properties/species_screen_qa_test.dart`.
- Full run (T4): see S07-20's handoff (one run for both stories).

### S07-22 Test tidy-ups from QA's observations

Status: Todo
Traces: D10 (the domain's purity), T1 to T4; QA round 1's observations 5 and 6, round 2's observation 12, round 3's observation 14 (AC4, added 2026-12-16)
Added by the analyst on 2026-12-14.

Plumbing; no file under `lib/` changes, and nothing a user sees. It can
be built whenever a developer waits and doesn't hold v0.7.0.

**Acceptance criteria**

1. Given `test/support/import_rules.dart`'s domain scan, then besides
   `DateTime.now()` and `toLocal()` it flags `toUtc()`,
   `timeZoneOffset` and `timeZoneName` in `lib/core/domain/`, with an
   allow-list of today's uses (file and count) that can only shrink, as
   S05-23's import allow-list does; a test proves the scan on a sample
   source with each of the three. `core/domain/census/` has no entry in
   the allow-list (QA round 1 found none there). [unit]
2. Given `test/support/backup_support.dart`'s `files()`, then the map it
   builds is in sorted path order, so a folder's listing order no longer
   matters: `restore_kill_round6a_qa_test.dart` passes with the
   temporary folder in memory (`TMPDIR=/dev/shm`) as on disk. [unit;
   manual: that run named in the handoff with its count]
3. Given `test/core/catalog/species_test.dart`'s S07-2 AC5 test, then
   its comment says that the strict pattern holds for every species and
   label-set key and for the group keys other than `gameBird` and
   `smallGame`, which follow design 6.2's camel case (AC5 as corrected on
   2026-12-13); no assertion changes. [manual: the diff]
4. (Added 2026-12-16, QA round 3's observation 14.) Given
   `form_session_qa_test.dart`'s test "QA S06-9 (round 4): every form in
   lib/ that makes a FormSession (seven, …)", then its name no longer
   gives a number of forms (it pins eight files since S07-5, and a later
   form would make any number stale again); its checks don't change.
   [manual: the diff]

**Notes for the developer**

- T1: no test file is renamed or moved; the scan's new cases go in its
  existing test file.
- If `toUtc()` has many uses in `core/domain/` today, the allow-list
  names them; the point is that a new one in a file that has none fails.
- If the shards' run time changes, say so in the handoff (T4).

### S07-23 A count's "Counts as" follows its route while the form's proposal stands

Status: Done (QA round 9, 2026-12-18: AC1 to AC7 pass, no defect; observation 18 closed; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, LOG-3, LOG-5, D42, D57; S07-8 AC9, its reading 3; QA round 5's observation 18
Added by the analyst on 2026-12-16.

As a landowner, I want a new count's miles to follow the route I pick,
so that the count adds the miles I drove, not the last route's.

As built (S07-8 AC9, reading 3), a new count under a practice counted
in miles proposes "Counts as" from the proposed route's miles, and
proposes again on a route chosen only while "Counts as" is empty. So a
count proposed on North Loop (7.70 miles) and then moved to Creek Road
(4.10) keeps 7.7, hidden under the closed "More details", and adds 7.7
miles toward the practice. The 7.7 was the form's, not the user's
(S07-7 AC6 treats a proposed amount so), and a harvest's "Counts as"
already follows its number while it holds the proposal (S07-11 AC10).

**Acceptance criteria**

1. Given a new count under a practice counted in miles, proposed on
   North Loop with "Counts as" 7.7 untouched, when Creek Road (4.10
   miles on the count's date) is chosen, then "Counts as" reads 4.1, and
   "Save" writes the entry's amount 4.1. [widget]
2. Given the same count, when the count's date is moved to a day on
   which the chosen route's miles differ (a route redrawn or measured
   again), then "Counts as" follows that day's miles while it still
   holds what the form proposed. [widget]
3. Given "Counts as" holding the form's proposal, when "No route" or a
   route with no miles on the date is chosen, then "Counts as" is
   emptied, as AC9's "blank otherwise" says. [widget]
4. Given a value the user typed in "Counts as" (8), when another route
   is chosen, then it stays. (A value typed equal to the proposal reads
   as the proposal, as for a harvest's number, S07-11 AC10.) [widget]
5. Given "More details" closed, when the proposal follows a route
   chosen, then the fold stays closed: a proposed amount isn't a value
   of the user's (S07-7 AC6). [widget]
6. Given "Edit entry" of a saved count, or a practice not counted in
   miles, then choosing a route proposes nothing (S07-3 AC15). [widget]
7. Given QA's "QA S07-8 AC9 (round 5, as built, observation 18)" test
   in `count_part_qa_test.dart`, then this story deletes it (T3); AC1's
   test takes its place. [manual: the diff]

**Notes for the developer**

- `proposeAmount` in `lib/features/log/entry_form_screen.dart`: a count's
  condition becomes the harvest's ("empty or still holds
  `_proposedAmountText`"), and a route or date that gives no miles empties
  a value that is still the proposal. `count_part.dart` already calls
  `proposeAmount` when a route is chosen; the date's change needs the
  same call. Tests in `count_form_test.dart`'s S07-8 AC9 group.
- Build it after D07-5's fix (the count's proposals, the same files).
- No new text, no schema change.

**Handoff** (developer, 2026-12-18). Files: `entry_form_screen.dart`
(`proposeAmount({whenEmpty})`), `census/census_part.dart`, `count_part.dart`
(`_dateMoved`), `route_field.dart` (`onDateMoved`). Tests in
`count_form_test.dart`, group "S07-23": AC1 and AC5 (7.7 to 4.1, the fold
stays closed, saved 4.1); AC2 (8.1 to 7.7 and back with the date, a typed 8
stays); AC3 ("No route", and a date when the route is off the map, both
empty it); AC4 (8 stays; "7.7" typed reads as the proposal); AC6 ("Edit
entry", and a practice counted each). AC7: QA's observation 18 test deleted.
Reading: with D07-5 (a line already named), nothing is proposed until a
route is chosen; a moved date then proposes nothing.

### S07-24 A deleted route offers no "Add visible acres"

Status: Done (QA round 9, 2026-12-18: AC1 to AC5 pass, no defect; observation 19 closed; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, CEN-4, NFR-15, D38, D64; S07-8 AC6 and AC7, its reading 4; QA round 5's observation 19
Added by the analyst on 2026-12-16.

As a landowner, I want no button that leads nowhere on a count whose
route I deleted, so that the advice tells me what I can do.

A deleted route's measurements go with it (D38), so a count of it has
no visible acres, and the form and the Entry screen show "Acres per deer
needs the route's visible acres." with "Add visible acres", which opens
"This feature was deleted.". A deleted route can't be measured; the
count can be given another route.

**Acceptance criteria**

1. Given a count whose one linked line is a deleted feature, when its
   "Edit entry" opens, then "Acres per deer needs the route's visible
   acres." shows without "Add visible acres", as for a count with no
   route (S07-8 AC6), and "Route" still offers the live routes. [widget]
2. Given the same count's Entry screen, then the advice shows without
   the button, and the route's line reads "North Loop (deleted)" and
   opens nothing (S07-8 AC7, unchanged). [widget]
3. Given the rule that offers the button, then it is offered only for
   one live route without visible acres on the count's date; a deleted
   one, several routes and no route get none. [unit]
4. Given a live route without visible acres, then "Add visible acres"
   still shows and opens S07-6's screen (S07-8 AC6, unchanged). [widget]
5. Given QA's "QA S07-8 AC6, AC7 (round 5, as built, observation 19)"
   test in `count_view_qa_test.dart`, then this story deletes it (T3);
   AC1's and AC2's tests take its place. [manual: the diff]

**Notes for the developer**

- `lib/features/log/census/route_field.dart` (where the button is
  offered beside `countAcresAdvice`) and `count_view.dart`; the
  "deleted" fact is the one the route's line already reads. If the
  button's rule is a pure function, it goes in `census_advice.dart` or
  `count_runs.dart` with its unit test.
- No new text. The herd figures (S07-12) and the report (S07-13) are
  unchanged: such a count has its line's miles and no acres.

**Handoff** (developer, 2026-12-18). Files: `census_advice.dart`
(`offersAddVisibleAcres`), `census/route_field.dart`, `count_view.dart`;
`test/support/count_form_helpers.dart` (`deleteRoute`, through
`FeatureService.softDelete`). Tests: AC3 in `census_advice_test.dart`, "S07-24
AC3" (2); AC1 in `count_form_test.dart`, "S07-24" (the advice with no button;
"Route" offers live routes; Creek Road brings the button back); AC2 and AC4
in `count_view_test.dart`, "S07-24" (2). AC5: QA's observation 19 test
deleted, with its unused import. No new text.

### S07-25 A census entry stored with a date range keeps its end date

Status: Done (QA round 9, 2026-12-18: AC1 to AC5 pass, no defect; observation 17 closed; `docs/qa/sprint-07-report.md`)
Traces: CEN-1, CEN-8, LOG-2, LOG-9, D16, D41; S07-7 AC7; QA round 4's observation 17
Added by the analyst on 2026-12-16.

A census form has one "Date" (S07-7 AC6). On "Edit entry" of a census
entry stored with a date range (Aug 1 to Aug 5), the form turns "Date
range" off after reading the values it opened with, so a Save of the
notes alone writes the end date as Aug 1, which D41 says a Save doesn't
do. No v0.7.0 form writes such an entry, but a later version, a restored
backup or a later sync can bring one.

**Acceptance criteria**

1. Given a count, an observation, another survey and a harvest record
   each stored from Aug 1 to Aug 5, 2026, when "Edit entry" changes only
   the notes and "Save" is tapped, then the end date stays Aug 5: it
   isn't written, and `changes` names the notes alone (LOG-9). [widget]
2. Given the same entry, when the user changes "Date" to Aug 2, then the
   entry is saved with the one date Aug 2, as the census form writes a
   new entry's date, so no end date is left before its start. [widget]
3. Given the same count with today as its start and no end time, when
   "Start counting" or "Continue counting" saves it (S07-9 AC1), then
   the end date is kept as in AC1. [widget]
4. Given the same entry's Entry screen, then it shows its stored range
   as any entry's Entry screen does. [widget]
5. Given QA's "QA S07-7 AC7 (round 4, as built, observation 17)" test
   in `entry_form_screen_qa_test.dart`, then this story deletes it (T3);
   AC1's test takes its place. [manual: the diff]

**Notes for the developer**

- `lib/features/log/entry_form_screen.dart` (`_openCensus`, `_setPart`
  and the values the census Save and `_saveStarted` give as opened).
  Build it after D07-4's fix, which changes the same opened values.
- No new validation: the census write path still accepts what it
  accepts today. Nothing in v0.7.0 sends a range through it, and what
  rows arriving from elsewhere must satisfy is the sync design pass's,
  with Q262.
- No new text, no schema change.

**Handoff** (developer, 2026-12-18). File: `entry_form_screen.dart`.
`_setPart` keeps the stored end date when it turns off a range the form
opened with (`_keptEnd`). `_entryFields` writes that end date while the date
is unchanged, else the one date, for both Save and `_saveStarted`. Tests in
`census/census_form_test.dart`, group "S07-25" (8): AC1 for each of the four
kinds (Aug 5 kept; `changes` names `notes` alone); AC2 (moved to Aug 2: Aug 2
to Aug 2); AC3 ("Start counting" and "Continue counting"); AC4 (the Entry
screen's range). AC5: QA's observation 17 test deleted.

### S07-26 The tally's undo bar after a chip's tap and after "Set the count"

Status: Done (QA round 8, 2026-12-17: AC1 to AC6 pass, no defect; observations 28 and 29; `docs/qa/sprint-07-report.md`)
Traces: CEN-3, LOG-1, D58, D62; S07-9 AC4 to AC6, its reading 3; QA round 6's observations 21 and 22
Added by the analyst on 2026-12-16.

As a landowner counting at night, I want the undo bar to show the number
I just saw change, and "Undo" never to reach behind a count I set, so
that I can trust it without thinking.

As built, a chip's tap names the species' unidentified count on the bar
("Feral hog · 3" beside the chip "Feral hog 6"), and after "Set the
count" the bar still names the last tap, whose "Undo" then fails or
removes a line the set kept.

**Acceptance criteria**

1. Given 3 boars and 2 unidentified feral hogs (the chip "Feral hog 5"),
   when the chip is tapped, then the chip reads "Feral hog 6" and the
   bar "Feral hog · 6 · Undo": a chip's tap names the chip's number
   after the tap. A button's tap is unchanged ("Doe · 12 · Undo").
   [unit, widget]
2. Given that "Undo", then the chip reads 5 and the bar names the tap
   before, as S07-9 AC4 says. [widget]
3. Given taps of Doe (the bar "Doe · 12"), when "Set the count" sets Doe
   to 5 and the write succeeds, then the taps of that species and class
   leave the undo history: the bar names the latest tap of another
   class or species, or hides, and no "Undo" removes a line of the pair
   the set wrote. [widget]
4. Given a chip's "Set the count" (Q255: it writes to the species'
   `unidentified` lines), then the chip's taps leave the history in the
   same way. [widget]
5. Given a "Set the count" that fails ("The count couldn't be saved."),
   then the history is as it was. [widget]
6. Given QA's three "(as built, observation 21)" and "(as built,
   observation 22)" tests in `tally_screen_qa_test.dart`, then this
   story deletes them (T3); AC1's and AC3's tests take their place.
   [manual: the diff]

**Notes for the developer**

- `lib/core/domain/census/tally.dart` (`undoBarText`, `TallyLedger`) and
  `lib/features/log/census/tally_screen.dart`. The ledger's "never
  counts a tap twice" rules (S07-9 AC3) don't change; QA round 6's four
  ordering tests still pass.
- The bar's text pattern is "Texts and labels"' ("the label · the count
  after the tap · Undo"); the chip's case is added there.
- No schema change; nothing stored changes.

**Handoff** (developer, 2026-12-17)

Built on `99b6334`. AC1 to AC6 are built. Paths under `app/`. No schema
change, nothing stored changes, no package added. The ledger
(`TallyLedger`) is unchanged, so S07-9 AC3's rules hold, and QA round 6's
four ordering tests in `tally_screen_qa_test.dart` pass unchanged.

What changed:

- `lib/core/domain/census/tally.dart`: `undoBarCount(shown, speciesKey,
  classKey, chip:)`, the number the bar names after a tap: a button's
  class count, a chip's species total (AC1). `undoBarText` is unchanged.
- `lib/features/log/census/tally_screen.dart`: `_tap` takes `chip:` (a
  chip's tap and "+" picking a species other than the main one name the
  chip's number; "+" picking the main species is the "Unidentified"
  button's tap, as before). `_setCount` takes the pair's taps out of the
  undo history once the set is written: the taps in the history when
  "Set" was tapped, so a tap made while the write runs stays (AC3, AC4);
  a failed set returns before that, leaving the history as it was (AC5).
  The check after the write is a `_Mounted` token, as `_writeTap`'s is
  (D48: the history is the tally's own).
- `test/support/tally_helpers.dart`: `HeldCensus.setFails`, a "Set the
  count" that throws (AC5).
- No other file changed. The "Texts and labels" line for the chip's case
  ("Feral hog · 6 · Undo") and the "after 'Set the count'" note on the
  undo bar's row were already there (the analyst's, 2026-12-16), so that
  table is unchanged.

Tests, by AC:

1. `test/core/domain/census/tally_test.dart`, "S07-26 AC1" (1: 3 boars, 2
   unidentified hogs and the tap give 6, not the class's 3; a Doe tap
   gives 12). `test/features/log/census/tally_screen_test.dart`, group
   "S07-26: the undo bar after a chip and after a set", "S07-26 AC1" (2:
   the chip's tap "Feral hog 6" and "Feral hog · 6", then a Doe tap "Doe ·
   12"; "+" picking feral hog names "Feral hog · 6").
2. Same group, "S07-26 AC2" (1: Doe, chip, chip; "Undo" twice: the chip
   reads 6 then 5, the bar "Feral hog · 6" then "Doe · 12").
3. Same group, "S07-26 AC3" (3: Doe, Buck, Doe, then Doe set to 5: the bar
   "Buck · 1", its "Undo" leaves 5 and hides the bar; a set lowering below
   the tap's newest line hides the bar, no refused "Undo"; a set raising
   to 20 hides the bar, and a tap after it undoes to 20), and "S07-26 AC3
   (reading)" (1, reading 1 below).
4. Same group, "S07-26 AC4" (1: Doe, chip, chip, the chip set to 4: the
   bar "Doe · 12", its "Undo" leaves the hogs at 4 and hides the bar).
5. Same group, "S07-26 AC5" (1: a chip's and a button's failed set each
   say "The count couldn't be saved.", the bar still "Doe · 12"; "Undo"
   then reaches both taps).
6. `test/features/log/census/tally_screen_qa_test.dart`: QA's three
   "(as built, observation 21/22)" tests deleted, with their two groups;
   the header comment says so. The four round 6 ordering tests are
   untouched.

Eight of the nine new widget tests fail on the old `tally_screen.dart`
(checked); AC5's passes there, as the old build kept the history too.

How to verify: `flutter test test/core/domain/census/tally_test.dart
test/features/log/census/tally_screen_test.dart
test/features/log/census/tally_screen_qa_test.dart` (62 tests); on the
phone, S07-9 AC17's count with a chip and a long press.

Checks (from `app/`): `flutter analyze` no issues; `dart format
--set-exit-if-changed lib test tool` clean; `build_runner` not needed.
The three files above pass in `TZ=UTC`, `TZ=America/Chicago` and
`TZ=Australia/Sydney` (62 passed each). Committed shards, one at a time,
`TMPDIR` on disk (`dart run tool/test_shards.dart --shard k --of 3 --run
-- --concurrency=2`): shard 1 of 3, 283 files,
3,920 passed and 2 skipped; shard 2 of 3, 282 files, 3,977 passed and 4
skipped; shard 3 of 3, 282 files, 3,797 passed and 10 skipped (847
files, all passed). Shard 1's first run was stopped by a container
restart, not a failure, and was run again whole.

Readings for the analyst (built as below; none changes an AC):

1. "Set" with the number already shown writes nothing (as before) and
   still takes the pair's taps out of the history, so "Undo" never
   reaches behind a count the user confirmed; "Cancel" keeps them.
2. A Set takes out only the taps of the pair it wrote (a chip's:
   the species' `unidentified` taps, the only ones a chip makes); the
   bar then names the latest remaining tap, or hides.

### S07-27 Lists and "Edit entry" keep what they show while census lines load

Status: Todo
Traces: NFR-3, CEN-8, D42; S07-7 AC10; QA round 4's observation 16
Added by the analyst on 2026-12-16.

As a landowner, I want the Entries list to stay where I was when I log or
delete a census entry, so that I don't lose my place.

`entryRowsProvider` and `featureEntryRowsProvider` return a bare loading
state while the census lines' query for a new set of entry ids loads,
and `entryCensusProvider` does the same while a new survey's lines load,
so on the phone, where drift's queries answer on their own isolate, a
list can flash its spinner or lose its scroll position after a census
entry is saved, deleted or brought back, and "Edit entry" can rebuild
its form. The tests' first value comes before the next frame, so they
don't see it.

**Acceptance criteria**

1. Given the Entries tab scrolled down, with a fake census repository
   whose lines for a new set of ids answer only after a delay, when a
   census entry is added, deleted, or brought back with "Undo", then
   the list keeps its rows and scroll position with no spinner, showing
   the lines it had until the new ones come. [widget]
2. Given Home's "Recent entries" and a feature's "Log entries", then the
   same holds. [widget]
3. Given "Edit entry" of a census entry with text typed, when the
   survey's lines are read again under a new key with a delay, then the
   form stays, with what was typed. [widget]
4. Given a list's or an entry's first load, then it shows its loading
   state as today; a lines query that fails still leaves the list
   without lines (S07-7 AC10). [widget]

**Notes for the developer**

- `lib/core/app/year_providers.dart` (`entryRowsProvider`),
  `lib/features/map/feature_sheet.dart` (`featureEntryRowsProvider`),
  `lib/core/app/census_providers.dart` (`entryCensusProvider`): keep the
  previous value while the next loads (`copyWithPrevious`, or watching
  the lines without returning loading once there is a value).
- It doesn't hold v0.7.0 ("Release conditions"); the phone check of
  observation 16 stays on the list either way.

### S07-28 The harvest record's other measures in the report

Status: Done (QA round 8, 2026-12-17: AC1 to AC5 pass, no defect; observation 30 (AC1's example and the Entry screen's words); `docs/qa/sprint-07-report.md`)
Traces: CEN-6, RPT-2, D16, D53, D65, O80; S07-13 AC3, its reading 6; design 6.7
Added by the analyst on 2026-12-16.

As a landowner, I want everything I recorded about a harvest in the
year's report, so that the district sees the data TPWD asks for.

Design 6.7's harvest table has date, species, number, sex, age, weight,
points, spread and hunter. The main beams, the base circumferences, the
gross score and "Lactating" (O80) aren't printed anywhere in the report,
though TPWD's minimum for a harvested deer includes "main beam lengths,
circumference of antler bases" and "presence or absence of lactation"
(design 5, Appendix F); nor is an age class, weight type or measure that
this build doesn't know (D16 shows them as stored everywhere else). The
table keeps its columns; the rest prints under the row, as the record's
notes do.

**Acceptance criteria**

1. Given a buck's harvest record with both main beams, both base
   circumferences and a gross score, then under its row the report
   prints one block in the Entry screen's words and order (S07-11 AC8),
   joined with " · ": "Main beam, left: 18.5 in · Main beam, right:
   18.25 in · Base circumference, left: 4.5 in · Base circumference,
   right: 4.625 in · Gross score: 142.625 in", before the record's
   notes. [unit]
2. Given a doe's record with "Lactating" recorded, then the block reads
   "Lactating: Yes" (or "No"). [unit]
3. Given a record with an age class, a weight type or a measure key
   this build doesn't know, then the block shows each as the Entry
   screen does ("Age: subadult", "beard_length_in: 10.5"). [unit]
4. Given a record with none of these, then no block prints. [unit]
5. Given S07-13 AC6's longest-values test, then it gains these measures
   at their longest and a 100-character unknown key, and every
   character is on the pages. [unit]

**Notes for the developer**

- `lib/core/domain/report/census_section.dart` (the record's model) and
  `report_layout.dart`; the words come from `harvest.dart`'s
  `harvestRecordLines`, never copied.
- Build it once S07-12 and S07-13 are merged. Nothing stored changes;
  the CSV (S07-15) already carries every measure.
- This departs from design 6.7's columns by adding a line, not a column
  ("Gaps and readings of the design", 24). The owner sees it in S07-13
  AC12's report on the phone.

**Handoff** (developer, 2026-12-17)

Built on `2eac358`. Every AC is built. No package added, nothing stored
changes. Paths under `app/`.

What changed:

- `lib/core/domain/census/harvest.dart`: `harvestRecordLineParts` gives
  `harvestRecordLines`' lines, unchanged and in the same order, each with
  what it says (`HarvestLineKind`) and a measure's key. `harvestRecordLines`
  now maps over it, so the Entry screen's words are the one source.
- `lib/core/domain/report/census_section.dart`: `harvestOtherMeasuresText`
  picks the lines the table's row doesn't hold and joins them with " · ".
  These are the beams, bases and gross score, "Lactating", and the
  measures shown as stored, plus the age or weight line when the row's
  cell can't hold it all (reading 2).
- `lib/core/domain/report/report_layout.dart`: under each record's own
  line ("Jan 10, 2026 · White-tailed deer"), the block comes first, then
  the notes. A record with neither has no line, as before.

Tests, by AC:

1. `test/core/domain/report/census_section_test.dart`, group "S07-28"
   (AC1: the five measures in order, each a line of the Entry screen's);
   `report_layout_test.dart`, group "S07-28" (AC1, AC2, AC4 laid out: the
   block a paragraph under the record's line, before its notes, never a
   cell; the table's headers unchanged).
2. `census_section_test.dart`, "S07-28 AC2" ("Lactating: Yes" and "No").
3. `census_section_test.dart`, "S07-28 AC3" ("Age: subadult · Weight: 142
   lb, hanging · beard_length_in: 10.5"; an age class beside the years
   and a weight type with no weight).
4. `census_section_test.dart`, "S07-28 AC4" (a buck the row holds whole, a
   bag of doves, a known age class alone: no block);
   `report_layout_test.dart` (the dove's record has no line).
5. `report_layout_test.dart`, S07-13 AC6's worst case: its harvest records
   gain a 100-character unknown key (`worstMeasureKey`) beside the
   measures at their longest. Each record's block, with "Gross score: 500
   in", "Main beam left: 99.999 in", "Lactating: Yes" and the key, is a
   paragraph of the section.

Also: `test/core/domain/census/harvest_test.dart`, group "S07-28" (the
parts give the same lines in the same order, each kind and key).

How to verify: `flutter test test/core/domain/report/census_section_test.dart
test/core/domain/report/report_layout_test.dart
test/core/domain/census/harvest_test.dart`.

Readings for the analyst (built as below):

1. **AC1's example and the Entry screen's words differ.** AC1 and its
   notes say the block uses the Entry screen's words, from
   `harvestRecordLines`, never copied. The Entry screen says "Main beam
   left: 18.5 in" (S07-11 AC8, the CSV headers' words; pinned by
   `census_entry_view_test.dart` and `harvest_test.dart`). AC1's example
   and "Texts and labels" say "Main beam, left: 18.5 in". Built to the
   rule: "Main beam left: 18.5 in · Main beam right: 18.25 in · Base
   circumference left: 4.5 in · Base circumference right: 4.625 in · Gross
   score: 142.625 in". If the commas are wanted, both the Entry screen and
   the report should change together, in S07-11's `lineLabel`s. I didn't
   change the AC or the "Texts and labels" line.
2. The age and weight lines print when the row's cell leaves part out,
   not only for a word this build doesn't know. That covers an age class
   beside the years ("Age: 3.5 years · Adult"; the cell says "3.5
   years"), and a weight type with no weight ("Weight: live"; the cell is
   empty). A known age class alone is in the cell ("Adult"), so it adds
   nothing.
3. A known measure whose stored value isn't a number ("inside_spread_in":
   "wide") prints as stored in the block, as on the Entry screen; its cell
   is empty.

Checks (S07-28 and S07-14 together, from `app/`):

- `flutter analyze`: no issues. `dart format --set-exit-if-changed lib test
  tool`: clean. `build_runner`: not needed.
- The changed test files (eight, 188 tests) pass with `TZ=UTC`,
  `TZ=America/Chicago` and `TZ=Australia/Sydney`.
- The committed shards, run one at a time with at least 6 GB free, `TMPDIR`
  on disk, `-- --concurrency=2`:
  - shard 1 of 3: 284 files, 3,964 passed, 2 skipped;
  - shard 2 of 3: 284 files, 3,918 passed, 4 skipped. That is its second
    run. The first failed one test, QA's "QA S07-9 AC14 (round 6): a value
    naming a deleted count, read just as another count is started, …" in
    `census_providers_qa_test.dart`, which neither story touches. Its
    `inProgress` helper waits at most a second, then reads
    `countInProgressProvider` with `requireValue`, which found it loading
    under the shard's load. The file passes alone three times out of
    three. It is for QA: a flaky wait, not a defect of these stories.
  - shard 3 of 3: 283 files, 3,877 passed, 10 skipped.

### S07-29 "Location on map" under "Observed from" on the observation form

Status: Done (QA round 9, 2026-12-18: AC1 and AC2 pass, no defect; observation 20 closed; `docs/qa/sprint-07-report.md`)
Traces: CEN-1, O84, Q263; S07-10 AC2; QA round 5's observation 20
Added by the main session on 2026-12-18 from the owner's answer (O84).

As a landowner logging what I saw, I want "Location on map" right under
"Observed from", so that the two places I'm asked about sit together.

**Acceptance criteria**

1. Given the observation form (new, and "Edit entry"), then "Location on
   map" is directly under "Observed from"; every other field keeps its
   order. [widget]
2. Given a place picked there, then "Observed from" is still proposed
   from it as before (S07-10 AC2). Nothing stored changes. [widget]

**Handoff** (developer, 2026-12-18). File: `census/observation_part.dart`.
Its `layout` puts "Location on map" inside the part, between "Observed from"
and the counts table; the rest keep S07-7's order. Test in
`observation_part_test.dart`, "S07-29" (1): AC1, the order on a new
observation and on "Edit entry" (it failed before the change); AC2, a feeder
picked there proposes "Feeder", which is saved.

### S07-30 Shelter and nest-box species, grouped under headings that expand

Status: Ready for QA
Traces: CEN-7, D59, O81, O85, Q274; `docs/design/nest-boxes.md` (sprint-08) sections 1.2 and 4
Added by the main session on 2026-12-21 from the owner's answer (O85). For v0.7.1.

As a landowner with nest boxes, I want the birds I put boxes up for in the
species list, and the list in groups I can open, so that I find a species
without scrolling.

**Acceptance criteria**

1. Given `species.json` version 2, then it holds the 17 species of
   nest-boxes.md section 4 (eastern bluebird to European starling), with
   its two new fields read by the parser and absent as false; no stored key
   changes (D6); O81's first six are unchanged. [unit]
2. Given the picker's "More species" and the Species screen (Property
   details), then each group shows as a heading with its count that opens
   and closes; all start closed, and a search or filter, if there is one,
   opens the groups that match. [widget]
3. Given a species shown first (O81) or turned on, then it stays where it
   is today, above the groups. [widget]
### D07-7 The PDF can't be built on a phone

Status: Done (owner, 2026-12-21: the PDF builds on v0.7.1 on his phone; the cause in v0.7.0 was never seen. CI's emulator check now builds a report on every push)
Found by the owner on v0.7.0 (Pixel 10, Android 17): "Build PDF" says only "The PDF couldn't be built."

**Handoff** (developer, 2026-12-21). No host-side cause: the app's own wiring (rootBundle, path_provider, the spawned render isolate, PDFium) builds a plan, entries, a spotlight count, a photo and an attached PDF on a fresh and a v1-migrated database; the render also passes AOT-compiled with unmodifiable asset bytes; 72 census, species and custom-species combinations render.
- Details: a failure now names its step, error and stack trace (`ReportBuildStep`; the render isolate also reports errors it left uncaught, which ended "with no result" before). The message has "Details" (read, "Copy details"), paths cut to `<app>/…` or `<path>` (`core/domain/report/build_failure_details.dart`, `features/reports/build_failure_dialog.dart`).
- Emulator: `integration_test/report_build_test.dart` (seeded by `test/support/report_build_seed.dart`) and CI job `android-report` (API 35 x86_64, `reactivecircus/android-emulator-runner` v2.38.0 pinned by commit; branch pushes and PRs; no release job waits for it). `integration_test` (Flutter SDK) is a new dev dependency: add it to CLAUDE.md's table.
- Tests: `build_failure_details_test` (6), `render_isolate_test` "D07-7" (2), `report_build_service_test` "D07-7" (2), `build_progress_test` "D07-7" (1), `report_providers_test` "D07-7" (1), `ci_workflow_test` (1 new, 3 updated). Run: the four report folders, `test/core/data`, those files and the scans: 2,399 passed, 1 skipped; analyze and format clean.
- Next: the owner builds once on v0.7.1 and sends "Details"; the emulator job's first run says whether Android itself fails.


### S07-31 "Counts as" says what a census entry counts

Status: Todo
Traces: LOG-1, CEN-1, Q280 (owner, 2026-12-21: "Both"); `docs/design/nest-boxes.md` (sprint-08) section 8, N6
Added by the main session on 2026-12-21. For v0.7.1.

As a landowner logging a count, I want "Counts as" to name what it counts,
so that "1 each" doesn't read as nonsense.

**Acceptance criteria**

1. Given a census form whose practice's unit is `each`, then "Counts as"
   reads "1 count" for a spotlight count, "1 observation", "1 survey" and
   "1 harvest record" (plural for more than one); other units are unchanged,
   and nothing stored changes. [widget]
2. Given the Entry screen and the entry tile, then they use the same words.
   [widget]

**Handoff (developer, 2026-12-21).** `species.json` version 2 (updated 2026-12-21, retrievedOn 2026-12-20): the 17 species and `fox_squirrel`'s `nestBox`, as nest-boxes.md section 4; `CatalogSpecies.nestBox`/`unprotectedBird`, parsed `== true`, written to the file only when true. `species-review.md` gains the version 2 rows.
Grouping: `PropertySpeciesList.notShownByGroup` (domain) and the new `core/widgets/species_group_heading.dart` (56 dp, count, expanded state), used by `species_picker.dart` and `species_screen.dart`. On the screen a species turned off opens its group so it stays in sight.
AC2's search clause: neither surface has a search or filter, so nothing to open.
On touch (S07-5 round 3, observation 15): `isListed` removed (its 5 test uses now read `shown`), `sameNamed` made private.
Tests: AC1 `species_test.dart` (S07-30 group; S07-2's pins grown to 49, version 2, dated); AC2 and AC3 `species_list_test.dart`, `species_picker_test.dart`, `species_screen_test.dart` (S07-30 groups). Existing picker, screen and harvest tests open groups first (`openSpeciesGroups` in `test/support/species_helpers.dart`).
Not done: the three regional shelter tables (section 9), a nest box screen's box-species-first order.

### S07-31 "Counts as" says what a census entry counts

Status: Ready for QA
Traces: LOG-1, CEN-1, Q280 (owner, 2026-12-21: "Both"); `docs/design/nest-boxes.md` (sprint-08) section 8, N6
Added by the main session on 2026-12-21. For v0.7.1.

As a landowner logging a count, I want "Counts as" to name what it counts,
so that "1 each" doesn't read as nonsense.

**Acceptance criteria**

1. Given a census form whose practice's unit is `each`, then "Counts as"
   reads "1 count" for a spotlight count, "1 observation", "1 survey" and
   "1 harvest record" (plural for more than one); other units are unchanged,
   and nothing stored changes. [widget]
2. Given the Entry screen and the entry tile, then they use the same words.
   [widget]

**Handoff (developer, 2026-12-21).** `censusEachWord`/`censusUnitWord` (`core/domain/census/census_amount.dart`) give the word; `formatAmount` takes an optional `unitWord`.
Form: the census "Counts as" suffix (`entry_form_screen.dart`) follows the typed amount ("count" when empty or 1).
Tile: `entryRows(censusKinds:)`, filled by `watchCensusKinds` (`core/app/census_providers.dart`, same summaries query as the lines) in `year_providers.dart` and `features/map/feature_sheet.dart`. Entry screen: `entryDetail(censusKind:)` from `entryCensusProvider` (`features/log/entry_providers.dart`); the unit's word shows until the record reads.
Tests: `census_amount_test.dart` (S07-31 group, unit), `census_form_test.dart` (S07-31 AC1, 5 widget), `census_entry_view_test.dart` (S07-31 AC2). S07-7 AC6's suffix pin now reads "survey" (dated comment).
Assumed: singular only for exactly 1 (0.5 reads "counts"). Reports and the CSV are untouched (`core/report` not changed), so the PDF still says "each".

## Out of scope for v0.7.0

What a reader might expect here, and where it goes instead.

| Item | Requirement IDs | When |
| --- | --- | --- |
| A Census screen, a row on Home or a tab | CEN-* | Not planned (O75): census lives in "Log work" |
| The season's herd figures on Home | CEN-4 | Not in v0.7.0 (O83); one widget later, nothing stored |
| A filter by activity on Entries, to find a year's census records | LOG-11 (Next) | With LOG-11; the consistent answer if the phone review finds census records hard to find (design risk 15) |
| Camera, aerial, nest box, bird point, browse and track surveys, and the camera survey's estimate | CEN-2, CEN-5 (Next) | Later: a new `method` and form each, nullable columns (design 6.11) |
| Charts of counts and herd figures year over year; a "hunting season" view of harvests | CEN-9 (Next) | Later; 6.3's functions called once a year (O77) |
| An exact pin for a sighting or a harvest | LOG-2 | Later, for every entry at once (O79) |
| A route recorded by GPS; where each deer was seen | NFR-8 | Later: nullable position columns on lines (design 6.11) |
| A start time checked against sunset; humidity; the moon | — | Later (design 6.6) |
| An estimated herd for the whole property; the herd's makeup in percent | CEN-4 | Later (design 12): one pure function each |
| Antler scoring beyond the gross score | CEN-6 | Later |
| Matching a plan's free-text target species to species keys | PLN-* | Later (design 12) |
| A "No counts for this entry" choice on a count's or observation's form (design risk 16) | CEN-1 | Only if the phone review meets the case: a screen change |
| Restoring a deleted census record after "Undo" has gone | LOG-10 (Next) | With LOG-10: a census record is an entry |
| Weather filled in when online | LOG-12 (Later) | Later: it can propose the survey's weather fields |
| TPWD's intensity by ecoregion (the 3 counts or 15 miles as data) | LOG-13 (Later) | Later; risk 9: other ecoregions' editions not read |
| Screen-reader labels for the tally beyond its buttons' text | NFR-10 (Next) | Later |
| Spanish names of species and classes | NFR-13 (Later) | Later: labels come from the file and the screens; stored keys and CSV words don't change |
| The Sheet's Census and Harvest tabs | SYN-8 (Next) | The sync sprint, from S07-15's two lists |
| Sync, members, roles; D41 for the existing forms, `WriteRefused` everywhere, D48's scan | USR-*, SYN-*, D41, D45, D48 | The sync design pass and the sprint that starts sync. Census's own screens follow all three from the start |
| A `typeof` CHECK on the existing tables' INTEGER columns (v0.6.0 observation 3) | D8, D16, D63 | The sync design pass; the new tables have it (S07-1) |
| Two unknown species in one survey added into one part ("3 unknown species; 2 unknown species" on the tile, two "Unknown species" lines on the Entry screen; QA round 1's observation 3) | CEN-7, D16 | No change in v0.7.0 (analyst, 2026-12-14): no v0.7.0 phone can hold a species key it doesn't know (a custom species' row is written before its counts and never deleted, catalog keys are permanent, D56 refuses a newer backup, and there is no sync), so S07-3's line and S07-7's screens stay as built. The sync sprint, which first lets rows arrive before their species (design 6.10), decides. (Superseded 2026-12-16: S07-7 added them up after all, "5 unknown species" and "Unknown species: 5", its reading 8; QA round 4 closed observation 3. Nothing waits for the sync sprint here.) |
| `schemaShape` comparing the tables' CHECKs, so an upgrade that lost one fails the "same as a fresh database" test (QA round 2's observation 10) | D9, O15 | The next story with a schema step (none is left in Sprint 7: S07-1 was its only one, and its tests check every CHECK and compare the CREATE statements) |
| A photo not on this phone adding nothing to the size estimate, and the per-photo constant (v0.6.0 observation 36) | RPT-1 | With S06-12 AC7's device check, and in the sync sprint at the latest (`sprint-06.md`) |
| The two items that wait for the owner's phone run (v0.6.0 observations 16 and 32; observation 33) | RPT-1, RPT-9 | As `sprint-06.md` says |
| The doc comments and test names marked "on touch" | — | The next story that changes each file, as `sprint-06.md` says |
| `PropertySpeciesList.isListed` with no caller in `lib/`, and `sameNamed` public though only `sameNameAdvice` calls it (QA round 3's observation 15; `info` now has callers: the counts table, the tally, the harvest) | CEN-7 | On touch (analyst, 2026-12-16): the next story that changes `species_list.dart` removes `isListed` or gives it a caller, and makes `sameNamed` private |
| One query for a property's features shared by a count's Entry screen and its herd figures (S07-12's reading 12: the query runs twice) | NFR-3 | On touch: when `propertyMapFeaturesProvider` moves to `core/app/` for another reason |
| Everything else in `sprint-06.md`'s "Out of scope for v0.6.0" | see `sprint-06.md` | As that table says |
| Not recommended (design 12): a survey's own date, observers or notes beside its entry's; an amount worked out again from counts; one row a class holding a total; visible acres on each run; a `route_feature_id` column; a new parent column on `photos`; a count kept in a form or draft until "Finish"; storing any figure; averaging per-run acres per deer; blocking a save for the first of three counts, high wind or an end after midnight; names as stored values or CHECKs listing them; a column a measure or a species in the CSV; a package to keep the screen on; census screens in a feature of their own; a new step in "Pick a practice"; opening the tally by itself at start; the figures on the 3-of-7 card, a practice's row or the plan screen; changing any existing table in v7 | — | — |

## Open questions

Numbered from Q249. **None is for the owner:** the design's questions
were answered (O74 to O83), and each text here is the analyst's under
O67's pattern, reviewed on the phone before v0.7.0 ships. Q249 to Q255
and Q257 to Q260 are the architect's; Q256 is the main session's. None
changes a table or a column of S07-1. Q251 and Q253 change data in
`species.json` before v0.7.0 ships its keys; the others change a text or
a screen. Each has the assumption the developers build on meanwhile.
Q261 is the next number. (Added 2026-12-14: Q261 and Q262, from QA's
observations 2 and 11, are for the architect; neither is for the owner,
and neither changes a story already built while it is open. Q263 is the
next number.) (Added 2026-12-16: Q263, from QA's observation 20, is for
the owner, to answer during the phone review of Sprint 7's screens;
nothing is built differently while it is open. Q264 is the next number.)

| # | For | Question | Recommended | Assumption meanwhile |
| --- | --- | --- | --- | --- |
| Q249 | The architect | "Start counting" shows "while the count's date is today and it has no end time" (6.1). Does that hold on "Edit entry" of a saved count too (one typed into the table today, or another phone's count), and what does it do there? | Yes: on a saved count it saves the form (D41) and opens the tally for that entry, keeping a start time already set | As recommended (S07-9 AC1). **Answered by the architect (2026-12-12):** Accepted, made exact. "Start counting" shows while the form's date is today and its end time is empty, on a new count and on "Edit entry" alike. On a saved count it runs the form's validations, saves the form's changes through `CensusService.update` (D41), sets the start time to now only when the count has none (a stored or typed start time is kept), sets `census.activeRun` to that entry, ends the session (D42) and puts the tally in the form's place, so Back returns to the count's Entry screen. It writes no position: the logged position and time are set once, when the entry was made (LOG-14). On a saved count that already has a start time the button reads "Continue counting". `census.activeRun` names one count: starting or continuing another moves it and writes nothing to the count it named before. This is also how a second phone joins a count once phones sync (D58). S07-9 AC1 is reworded |
| Q250 | The architect | The widest ranges for the CHECKs (6.9 gives two examples). | `count` 0 to 1,000,000 (6.9); `quantity` 1 to 1,000,000; `temperature_f` -200 to 200; `wind_mph` 0 to 1,000; `age_years` 0 to 1,000; `weight_lb` over 0 to 1,000,000; `visible_acres` over 0 to 10,000,000 (6.9); `route_miles` over 0 to 100,000; exact: minutes 0 to 1439, cloud cover 0 to 100, `lactating` and `listed` 0 or 1 | As recommended (S07-1 AC5). **Answered by the architect (2026-12-12):** Accepted, with one change: `count` goes up to 1,000,000,000, not 1,000,000. A CHECK can't be widened later without rebuilding the table on every phone, and until then an older phone refuses the wider row (D63), so the bound must be one no count reaches. One line can hold a roost or a bat flight, and Texas bat caves run to millions. 1,000,000,000 still keeps every sum exact in a 64-bit integer. The form's 0 to 9,999 doesn't change. The others as recommended: `quantity` 1 to 1,000,000; `temperature_f` -200 to 200; `wind_mph` 0 to 1,000; `age_years` 0 to 1,000, both ends allowed; `weight_lb` over 0 to 1,000,000; `visible_acres` over 0 to 10,000,000; `route_miles` over 0 to 100,000; `start_minute` and `end_minute` 0 to 1439; `cloud_cover_pct` 0 to 100; `lactating` and `listed` 0 or 1. All thirteen columns and the CHECKs' wording are under "The architect's answers in full", below. S07-1 AC5's example is changed |
| Q251 | The architect | The species file needs what 6.2 doesn't list: a display name for each group (for "Add a species"'s "Kind"), a plural for each species and class (for the tile's line, "14 bucks", "2 feral hogs"), and the label sets of `gameBird`, `waterfowl`, `predator`, `smallGame` and `nongame` (6.2 gives `deer`, `hoofed`, `hog`, `turkey` and `other`'s). And does About list the species file as a data source (D39)? | Add `name` to groups and `plural` to species and classes (data, D13); the five groups count with `count` (one class); no About row, since the file is the app's own list | As recommended (S07-2 AC2 to AC4). **Answered by the architect (2026-12-12):** Accepted, with three changes. The whole file is under "The architect's answers in full", below. (1) Every species and class also has a `singular`, the word after a count of 1. The name in lower case is wrong for "Rio Grande turkey" and "Virginia opossum", and for "Ducks", "Geese" and "Songbirds" ("1 duck", not "1 ducks"). (2) "Gray fox" has the plural "gray foxes"; the rule "add an s" gave "gray foxs". (3) `sandhill_crane` is in group `gameBird`, not `waterfowl`: TPWD's own definition of waterfowl says "Does not include Sandhill Crane" (Q253's page). Its labels (`count`) and its form box are the same in both groups. As recommended: the ten group names as S07-2 AC3 has them; `gameBird`, `waterfowl`, `predator`, `smallGame` and `nongame` count with `count`, because a group can move to a richer label set later with its stored lines still valid, and can't move back; and no About row, since D39 asks for one when a publisher's terms require a credit, and this is the app's own list of common names. `aged` stays in the file, used by no group in version 1. S07-2 AC2, AC4 and AC5 are reworded |
| Q252 | The architect | The tile's line in 6.1 reads "90 deer: …". With white-tailed and mule deer both possible, is "deer" the species' word, or should it be its plural ("90 white-tailed deer: …")? | The species' plural from the file, so two deer species are told apart | "90 white-tailed deer: 14 bucks, …" (S07-3 AC16). **Answered by the architect (2026-12-12):** Accepted: the species' own word from the file, its `plural`, or its `singular` after a count of 1 (Q251): "90 white-tailed deer: 14 bucks, …", "1 coyote". A custom species' name stands as typed for both ("3 Red stag"). The same reading holds for the other "N deer" of design 6.6 and 6.7 (`censusSummary`'s "90 deer" and "96 deer identified", the advice's "72 deer identified"): the figures are per species (D60), so each deer species counted has its own word and its own figures, and two species are never added into one figure. Those texts are marked in their two rows; the analyst words the case of two deer species before S07-12 to S07-14 are built. S07-3 AC16 gains a clause |
| Q253 | The architect | 6.2's groups list reads "`hog`, `turkey` and `gameBird` and `waterfowl` (the form's "Game birds" box)". Does a turkey check the PWD-888's "Game birds" box? | Yes: wild turkey is a game bird in Texas | `turkey`'s `formBox` is `gameBirds` (S07-2 AC3, S07-14 AC7). **Answered by the architect (2026-12-12):** Yes. TPWD's Outdoor Annual defines an upland game bird as "Wild turkey, wild grouse, …" (`https://tpwd.texas.gov/regulations/outdoor-annual/hunting/general-regulations/definitions`, read 2026-12-12). `formBox` is `gameBirds` for `turkey`, `gameBird` and `waterfowl`, `deer` for `deer`, and absent for the other six groups. A value this build doesn't know checks no box |
| Q254 | The architect | `wind_direction` is "`N`, `NE`, … `NW`, `calm`, `variable`": eight compass points? | Eight: N, NE, E, SE, S, SW, W, NW, plus `calm` and `variable` | As recommended (S07-1 AC7, S07-8 AC5). **Answered by the architect (2026-12-12):** Yes, eight. The ten stored words, exactly: `N`, `NE`, `E`, `SE`, `S`, `SW`, `W`, `NW`, `calm`, `variable` (the points in capitals, the two words in lower case). The value is the direction the wind blows from, as weather reports give it. The CSV's words are "N" to "NW", "Calm" and "Variable". With no list CHECK (D17), sixteen points can come later with no migration |
| Q255 | The architect | The tally's four buttons count which species, and what does a chip add? 6.1 names the buttons Buck, Doe, Fawn, Unidentified and the chips "Feral hog 2". | The buttons count the property's first listed `deer`-group species; every other species (other deer included) is a chip, whose tap adds one `unidentified` and whose long press sets its count | As recommended (S07-9 AC3 and AC6, notes). **Answered by the architect (2026-12-12):** Accepted, made exact in three places. (1) The main species is the first listed species, in the picker's order (the file's, then custom species by name), whose group has `herdFigures`; with none listed, the file's first such species (white-tailed deer). It is read from the group's fact, not from the key `deer`, and it is one pure function in `core/domain/census/` (S07-3 AC19, new), because the tally and S07-12 AC1 both read it. (2) The four buttons are the classes `adultMale`, `adultFemale`, `young` and `unidentified`, in that order, with the main species' labels. (3) A chip shows its species' total, and a tap adds one line of class `unidentified`. "Set the count" opens with the number its button or chip shows and sets that number: for a chip, by writing the difference to the species' `unidentified` lines, and a total below what its other classes hold is refused under the field ("Enter a whole number from 3 to 9,999"). Nothing stored depends on any of this. S07-9 AC6 and its note are reworded |
| Q256 | The main session | The spike's `google_sign_in` and `googleapis` are approved, but their lock file may bring packages from other publishers (for example `_discoveryapis_commons`, published by google.dev). O69 and O72 asked the owner about such packages for the app. Does the spike, outside the app and never shipped, need that? | No question to the owner unless a package outside google.dev, flutter.dev, dart.dev and tools.dart.dev appears; list them in the handoff | Listed in S07-18's handoff (AC2); the main session decides. **Answered by the main session (2026-12-12):** moot. The spike uses `google_sign_in` 7.2.0 and `http` 1.7.0 only; every package in its lock is from flutter.dev or dart.dev, apart from Flutter's own template's (as in `app/`). `googleapis` was left out because it needs `_discoveryapis_commons` (google.dev), so no question goes to the owner now. Whether the real sync code uses `googleapis` is the sync design pass's question |
| Q257 | The architect | Which `references.json` ids, titles and addresses do census's sourced advice cite? | Five references from design 13: `tpwd_epxt_census` (Appendix A), `tpwd_spotlight_surveys` (Appendix L), `tpwd_herd_composition` (Appendix M), `tpwd_epxt_guidelines` (the guidelines, "Census"), `tpwd_deer_census_techniques`; `retrievedOn` 2026-12-12 | As recommended (S07-3 AC17). **Answered by the architect (2026-12-12):** The five references as recommended, with other ids. Ids are permanent (D13), and three of the recommended ones don't say which edition or appendix they are, which LOG-13's other ecoregions will need. They follow `ecoregions.json`'s `tpwd_guidelines_epxt`: `tpwd_guidelines_epxt_appendix_a_census`, `tpwd_guidelines_epxt_appendix_l`, `tpwd_guidelines_epxt_appendix_m`, `tpwd_guidelines_epxt_census` and `tpwd_deer_census_techniques`. Their titles and addresses, and which advice cites each, are under "The architect's answers in full", below. Every quote was found again in the files fetched on 2026-12-12, so `retrievedOn` is 2026-12-12. The file's `updated` becomes the day it is changed, 2026-12-12 or later (the parser refuses a `retrievedOn` after it), and the existing tests that pin the file whole change with it. S07-3 AC17 is reworded |
| Q258 | The architect | 6.6 doesn't say how many decimals the age and the gross score take. | Age one decimal (0.5, 1.5, …); gross score three, like the other measures (eighths) | As recommended ("Fields and their rules"). **Answered by the architect (2026-12-12):** Accepted. Age: 0 to 40, at most one decimal. Gross score: 0 to 500, at most three decimals. In `measurements` every value is a JSON number: the two point counts as whole numbers (`4`), the six inch measures as typed (`16.25`, `142.625`); a reader takes `4` and `4.0` alike. A measure the user clears has its key removed, never set to null |
| Q259 | The architect | The census CSV's "Last changed at (UTC)" is "the entry's or the survey's, the later". A count changed in the form writes only lines, so that time wouldn't move. Include the lines? | Yes: the latest of the entry, the survey and its lines (live or deleted) | As recommended (S07-15 AC4). The header and its place don't change, only what the value reads. **Answered by the architect (2026-12-12):** Accepted: column 26 is the latest `updated_at` of the entry, the survey and all the survey's lines, deleted lines included (an undone tap changed the count), and is the same on every row of that survey. The harvest file's column 27 is the later `updated_at` of the entry and the harvest record. S07-15 AC4 is reworded |
| Q260 | The architect | S07-16 saves readings "as it is built, as a count is". `readings` is one JSON list in one row, and rule 5 uses any readable readings, so a half-entered measurement applies to the runs in its dates while it is entered. Is that intended? | Save each stop as it is entered (one merge field rewritten, D61), and show "12 readings so far" on the row; a half-entered measurement applies like any other | As recommended (S07-16 AC5). **Answered by the architect (2026-12-12):** Yes, it is intended: readings are saved stop by stop, and the measurement applies as it stands (D61's one merge group, rewritten whole). Two things made exact. The stored list is `[[left, right], …]` in whole yards, in route order with the start first, and a stop is written only when both its sides are valid, so the list is always readable (one half-typed stop would make the whole list read as "no readings", design 6.2). And no "so far" is shown: a row can't tell a finished list from an unfinished one without a stored flag, and none is added. The row and every figure's source line already say "From 12 visibility readings". If the phone review finds partly entered acres misleading, the answer is one piece of advice that compares the number of readings with the route's miles (Appendix L's tenth of a mile), which stores nothing. S07-16 AC5 is reworded |
| Q261 | The architect (added 2026-12-14; QA round 1's observation 2) | A reading may be 0 yards ("Fields and their rules", 0 to 999), so a measurement whose readings total 0 yards is readable: rule 5 gives 0 visible acres, and the run's and the season's acres per deer read "0.00" rather than absent. Entered acres can't be 0 (the field and S07-1's CHECK say over 0), and D60 makes a figure absent rather than zero or infinite when its divisor is 0, but says nothing of a numerator of 0. Is 0 visible acres "no acres"? A half-entered list can start with zeros (Q260 writes stop by stop). | Yes: rule 5 gives none when the readings total 0 yards, so the entered acres apply, else none, and the figure is absent with "No visible acres for this route", as for entered acres, which must be over 0. A list that totals more than 0 is read as today. S07-16, the story that makes readings enterable, carries the change in `route_rules.dart` with a test, and deletes QA's "(as built, observation 2)" test (T3); if S07-16 is cut, the change is one line of S07-3's rule and its test, as a story of its own | As built: 0 yards give 0 acres and "0.00". No v0.7.0 form writes readings until S07-16, so no user meets it before then; QA's "(as built, observation 2)" test in `route_rules_qa_test.dart` stays until this is answered |
| Q262 | The architect (added 2026-12-14; QA round 2's observation 11) | A blob passes v7's TEXT CHECKs (`length(trim(x, …)) > 0` on the keys, the date GLOB on `effective_from`), as it would every TEXT column in the schema, and drift reads a TEXT column as a `String`. Only a hand-edited backup or a later merge can store one. Should v7's new tables gain `typeof(x) = 'text'` in their TEXT CHECKs before v0.7.0 ships (once it ships, a CHECK can't change without rebuilding the table), or is it the sync design pass's, with v0.6.0 observation 3? And does a typed read of such a row throw, as `documents.size_bytes` did before S07-17? | Leave v7's CHECKs as they are (S07-1 is Done, and its CHECKs are D63's for numbers): a TEXT type CHECK on the five new tables alone would leave every older table's TEXT columns open and give two rules. The sync design pass decides one rule for every table, with observation 3: refuse such values where rows enter (a restore and a merge), or add the CHECKs in the sync sprint's schema step. Before v1.0, a hand-edited backup is outside O15's promise | No change: S07-1 stays Done and no story changes a CHECK. If the architect answers "add the CHECKs now", that is a change to `_from6To7` before v0.7.0 ships, as a new story |
| Q263 | The owner (added 2026-12-16; QA's observation 20; **answered 2026-12-18, O84: yes, move "Location on map" up under "Observed from"; the analyst writes the story**) | On the observation form ("Log work", "Incidental observations"), "Observed from" and the counts come first, then the date, "Observers", notes, "Location on map" and photos. The app suggests "Observed from" from the place chosen in "Location on map" (a feeder suggests "Feeder"), but the two are far apart on the screen. Should "Location on map" move up, right under "Observed from"? | Yes: put "Location on map" directly under "Observed from", as a spotlight count puts its "Route" near the top. The two say where you were, and picking the place fills in "Observed from". It changes the order on the screen only, nothing saved, and is about an hour's work as a new story | As built (S07-10 AC2): the order above. If the owner says yes, the change is a small story in the next batch; if no, observation 20 closes with no change |

### The architect's answers in full

Added by the architect on 2026-12-12. Q249 to Q255 and Q257 to Q260 are
answered in their rows. No answer needs the owner, so Q261 is still the
next number. No table or column of S07-1 changes; one CHECK's range
does (`count`, Q250). Where an answer differs from the recommendation:
Q250 (`count`'s range), Q251 (`singular`, "gray foxes", sandhill crane's
group), Q257 (the ids) and Q260 (no "so far"). Q249 and Q255 are the
recommendation made exact.

Story wording changed for the answers, each place dated: S07-1 AC5;
S07-2 AC2 to AC5; S07-3 AC16, AC17 and AC19 (new); S07-9 AC1, AC6 and
its note on the main species; S07-11 AC5; S07-15 AC4; S07-16 AC5; and
two text rows for Q252. One thing no question asked is added to "Fields
and their rules": Temperature's reader takes a minus sign.

**Q250: the number columns' CHECKs (S07-1 AC5).** Thirteen columns. The
range is part of the CHECK with the type (D63).

| Table | Column | Null allowed | Type and range |
| --- | --- | --- | --- |
| `census_surveys` | `start_minute`, `end_minute` | Yes | Integer, 0 to 1439 |
| `census_surveys` | `temperature_f` | Yes | Integer, -200 to 200 |
| `census_surveys` | `wind_mph` | Yes | Integer, 0 to 1,000 |
| `census_surveys` | `cloud_cover_pct` | Yes | Integer, 0 to 100 |
| `census_counts` | `count` | No | Integer, 0 to 1,000,000,000 |
| `harvest_records` | `quantity` | No | Integer, 1 to 1,000,000 |
| `harvest_records` | `age_years` | Yes | Real, 0 to 1,000, both ends allowed |
| `harvest_records` | `weight_lb` | Yes | Real, over 0, up to 1,000,000 |
| `harvest_records` | `lactating` | Yes | Integer, 0 or 1 |
| `route_visibility` | `visible_acres` | Yes | Real, over 0, up to 10,000,000 |
| `route_visibility` | `route_miles` | Yes | Real, over 0, up to 100,000 |
| `property_species` | `listed` | Yes | Integer, 0 or 1 |

The five wordings, one of each kind. The architect ran them against
SQLite 3.53.1 in a throwaway script: each refuses text, a fraction in an
INTEGER column, a value just outside its range and an infinite number,
and accepts both ends of its range and NULL where the column allows it.

```
CHECK (typeof(count) = 'integer' AND count BETWEEN 0 AND 1000000000)
CHECK (temperature_f IS NULL OR (typeof(temperature_f) = 'integer' AND temperature_f BETWEEN -200 AND 200))
CHECK (lactating IS NULL OR (typeof(lactating) = 'integer' AND lactating IN (0, 1)))
CHECK (age_years IS NULL OR (typeof(age_years) = 'real' AND age_years >= 0 AND age_years <= 1000))
CHECK (weight_lb IS NULL OR (typeof(weight_lb) = 'real' AND weight_lb > 0 AND weight_lb <= 1000000))
```

**Q251, Q253: `species.json` in full (S07-2).**

The header follows `counties.json`: `format` 1, `version` 1, `updated`,
and `source` with `name`, `url` and `retrievedOn` (the day of AC7's
check). The source is the app's own list of common names, checked
against TPWD's species pages
(`https://tpwd.texas.gov/huntwild/wild/species/`) and hunting
regulations; no terms apply and About gains no row. Three lists follow,
each in the order the app shows it:

- `classLabels`: each set has a `key` and `classes`, a list in the order
  of the columns and buttons; each class has `class` (the class key),
  `label`, `singular` and `plural`.
- `groups`: each has `key`, `name`, `labels` (a label set's key),
  `herdFigures`, `antlers` and `lactation` (true or false), and
  `formBox` only where it has one.
- `species`: each has `key`, `name`, `singular`, `plural`, `group` and
  `listed` (true or false).

`classLabels`:

| Set | Class | `label` | `singular` | `plural` |
| --- | --- | --- | --- | --- |
| `deer` | `adultMale` | Buck | buck | bucks |
| `deer` | `adultFemale` | Doe | doe | does |
| `deer` | `young` | Fawn | fawn | fawns |
| `deer` | `unidentified` | Unidentified | unidentified | unidentified |
| `turkey` | `adultMale` | Gobbler | gobbler | gobblers |
| `turkey` | `adultFemale` | Hen | hen | hens |
| `turkey` | `young` | Poult | poult | poults |
| `turkey` | `unidentified` | Unidentified | unidentified | unidentified |
| `hog` | `adultMale` | Boar | boar | boars |
| `hog` | `adultFemale` | Sow | sow | sows |
| `hog` | `young` | Piglet | piglet | piglets |
| `hog` | `unidentified` | Unidentified | unidentified | unidentified |
| `sexed` | `adultMale` | Male | male | males |
| `sexed` | `adultFemale` | Female | female | females |
| `sexed` | `young` | Young | young | young |
| `sexed` | `unidentified` | Unidentified | unidentified | unidentified |
| `aged` | `adult` | Adult | adult | adults |
| `aged` | `young` | Young | young | young |
| `aged` | `unidentified` | Unidentified | unidentified | unidentified |
| `count` | `unidentified` | Count | count | count |

`groups`:

| `key` | `name` | `labels` | `herdFigures` | `antlers` | `lactation` | `formBox` |
| --- | --- | --- | --- | --- | --- | --- |
| `deer` | Deer | `deer` | true | true | true | `deer` |
| `hoofed` | Other hoofed animals | `sexed` | false | false | false | — |
| `hog` | Feral hogs | `hog` | false | false | false | — |
| `turkey` | Turkeys | `turkey` | false | false | false | `gameBirds` |
| `gameBird` | Game birds | `count` | false | false | false | `gameBirds` |
| `waterfowl` | Waterfowl | `count` | false | false | false | `gameBirds` |
| `predator` | Predators | `count` | false | false | false | — |
| `smallGame` | Small game | `count` | false | false | false | — |
| `nongame` | Nongame | `count` | false | false | false | — |
| `other` | Other | `count` | false | false | false | — |

`species` (32; `listed` is true for the six marked, false for the rest):

| `key` | `name` | `singular` | `plural` | `group` | Listed |
| --- | --- | --- | --- | --- | --- |
| `white_tailed_deer` | White-tailed deer | white-tailed deer | white-tailed deer | `deer` | Yes |
| `mule_deer` | Mule deer | mule deer | mule deer | `deer` | |
| `axis_deer` | Axis deer | axis deer | axis deer | `deer` | |
| `fallow_deer` | Fallow deer | fallow deer | fallow deer | `deer` | |
| `sika_deer` | Sika deer | sika deer | sika deer | `deer` | |
| `pronghorn` | Pronghorn | pronghorn | pronghorn | `hoofed` | |
| `javelina` | Javelina | javelina | javelinas | `hoofed` | |
| `aoudad` | Aoudad | aoudad | aoudad | `hoofed` | |
| `blackbuck` | Blackbuck | blackbuck | blackbuck | `hoofed` | |
| `nilgai` | Nilgai | nilgai | nilgai | `hoofed` | |
| `feral_hog` | Feral hog | feral hog | feral hogs | `hog` | Yes |
| `rio_grande_turkey` | Rio Grande turkey | Rio Grande turkey | Rio Grande turkeys | `turkey` | Yes |
| `eastern_turkey` | Eastern turkey | eastern turkey | eastern turkeys | `turkey` | |
| `bobwhite_quail` | Bobwhite quail | bobwhite quail | bobwhite quail | `gameBird` | Yes |
| `scaled_quail` | Scaled quail | scaled quail | scaled quail | `gameBird` | |
| `mourning_dove` | Mourning dove | mourning dove | mourning doves | `gameBird` | Yes |
| `white_winged_dove` | White-winged dove | white-winged dove | white-winged doves | `gameBird` | |
| `sandhill_crane` | Sandhill crane | sandhill crane | sandhill cranes | `gameBird` | |
| `ducks` | Ducks | duck | ducks | `waterfowl` | |
| `geese` | Geese | goose | geese | `waterfowl` | |
| `coyote` | Coyote | coyote | coyotes | `predator` | Yes |
| `bobcat` | Bobcat | bobcat | bobcats | `predator` | |
| `gray_fox` | Gray fox | gray fox | gray foxes | `predator` | |
| `raccoon` | Raccoon | raccoon | raccoons | `predator` | |
| `striped_skunk` | Striped skunk | striped skunk | striped skunks | `predator` | |
| `mountain_lion` | Mountain lion | mountain lion | mountain lions | `predator` | |
| `cottontail_rabbit` | Cottontail rabbit | cottontail rabbit | cottontail rabbits | `smallGame` | |
| `black_tailed_jackrabbit` | Black-tailed jackrabbit | black-tailed jackrabbit | black-tailed jackrabbits | `smallGame` | |
| `fox_squirrel` | Fox squirrel | fox squirrel | fox squirrels | `smallGame` | |
| `nine_banded_armadillo` | Nine-banded armadillo | nine-banded armadillo | nine-banded armadillos | `nongame` | |
| `virginia_opossum` | Virginia opossum | Virginia opossum | Virginia opossums | `nongame` | |
| `songbirds` | Songbirds | songbird | songbirds | `nongame` | |

How the words are read (S07-2 AC6, S07-3):

- After a count of 1 the `singular` is used, otherwise the `plural`: "1
  buck, 3 does", "1 duck", "2 feral hogs". No code puts a file word in
  lower case; a plural's first letter is capitalized where it starts a
  header or a label ("Bucks", "Bucks to does").
- A custom species has only its name, which stands as typed for both ("3
  Red stag").
- A class key that a species' label set doesn't name (an `adult` line on
  a deer, or lines kept after a custom species changed kind) reads as
  design 6.2's unknown class: in the species' total, in no ratio,
  labeled "Other".
- A group whose `labels` names no set in the file counts with `count`; a
  fact that is absent is false; a `formBox` this build doesn't know
  checks no box.
- `aged` is used by no group in version 1. It stays because `adult` is
  one of the five permanent class keys (the CSV's "Adult"), and a group
  can take the set in a later version of the file with no migration.

**Q257: the five references (S07-3 AC17).** Added after the three the
file has, in this order, each with the publisher "Texas Parks and
Wildlife Department" and `retrievedOn` "2026-12-12". The ids go in
`ReferenceIds` (`core/domain/advice.dart`). `B` stands for
`https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/`
and `P` for `https://tpwd.texas.gov/publications/pwdpubs/media/`; the
file holds each address whole.

| `id` | `title` | `url` | Cited by |
| --- | --- | --- | --- |
| `tpwd_guidelines_epxt_appendix_a_census` | Appendix A: Census (Edwards Plateau and Cross Timbers & Prairies) | `B` + `app_a_census.pdf` | Three counts or 15 miles, and the methods for deer (its page 1); the data asked of each deer harvested (its page 2) |
| `tpwd_guidelines_epxt_appendix_l` | Appendix L: Conducting White-tailed Deer Spotlight Surveys in Central Texas | `B` + `Appendix%20L%20Conducting%20White-tailed%20Deer%20Spotlight%20Surveys%20in%20Central%20Texas.pdf` | The two counting rules; "Acres per deer needs the route's visible acres."; readings over 250 yards; "Based on" for the route changed after it was measured |
| `tpwd_guidelines_epxt_appendix_m` | Appendix M: Herd Composition: An Essential Element of White-tailed Deer Population and Harvest Management in Central Texas | `B` + `Appendix%20M%20Herd%20Composition-%20An%20Essential%20Element%20of%20White-tailed%20Deer%20Population%20and%20Harvest%20Management%20in%20Central%20Texas%20.pdf` (TPWD's file name has that last `%20`) | 100 deer identified |
| `tpwd_guidelines_epxt_census` | Comprehensive Wildlife Management Planning Guidelines for the Edwards Plateau and Cross Timbers & Prairies Ecological Regions: Census | `P` + `pwd_bk_w7000_0788.pdf#page=35` | The note on small acreages |
| `tpwd_deer_census_techniques` | Deer Census Techniques (PWD BK W7000-083) | `P` + `pwd_bk_w7000_0083.pdf#page=3` | Wind and cloud cover |

The longest title is 133 characters (the limit is 150). The file's
`version` becomes 2 and its `updated` the day it is changed (2026-12-12
or later: the parser refuses a `retrievedOn` after it). Tests that pin
the file as it is today change with it, each with a dated "S07-3 (2026)"
comment and none weakened: `references_test.dart` (version 1, `updated`),
`references_qa_test.dart` (exactly three references, every link on
`comptroller.texas.gov`, the longest title 117) and
`data_file_format_test.dart` (S02-22 AC5's version, `updated` and hash).

## Phone checks

Recorded when the owner sends them; none holds v0.7.0 by itself
("Release conditions" says what the main session asks before the
release). The complete list for v0.7.0 (brought up to date on
2026-12-16 from QA rounds 4 to 6 and the handoffs). For each, note
anything hard to reach, read or understand.

**Installing**

1. S07-1 AC12: install v0.7.0 over v0.6.0 with its data. Everything is
   still there.

**Routes and visible acres (S07-6)**

2. Draw a spotlight route, open its sheet, tap "Visible acres", then
   "Add a measurement", and save one. Do the words read well?

**Logging a count (S07-8, S07-12)**

3. "Log work", "Spotlight counts", choose a route, type some counts,
   set the times 10:40 PM to 12:50 AM, Save, and open the entry. Does
   the form's order read well? Is "10:40 PM to 12:50 AM (2 h 10 min)"
   right?
4. A count whose entry also has a point on the map (from "Log work
   here" on a feeder): the point isn't shown on the count's form, only
   on its Entry screen. Is that clear enough?
5. Log three counts of one route, then open one: "Herd figures" and
   "2026 season · 3 counts · …" show under its counts. Do they make
   sense?

**Counting at night (S07-9)**

6. A count of about 30 minutes at night, holding the phone in one hand:
   all four buttons, a chip, "Undo", a long press to set a count, then
   "Finish". (S07-9 AC17)
7. Mid-count, swipe the app away and lock the phone; open the app:
   Home shows "Count in progress · …", and "Continue" shows the same
   counts. Also lock and unlock without closing: the tally is still
   there. (S07-9 AC17)
8. Does the number change at once when you tap, also after a few
   hundred taps? Note any lag. (S07-9 AC17)
9. With the tally showing, the screen stays on past the phone's
   timeout, and sleeps as usual after Back or "Finish". (S07-9 AC17;
   also AC15's Android half)
10. At night, tap "+" on the tally: the species list opens in the
    phone's normal theme, not dark. Is it too bright?

**Observations (S07-10)**

11. "Log work", "Incidental observations": "Location on map" sits below
    "Observers" and the notes, far from "Observed from". Should it move
    up, right under "Observed from"? (Q263)
12. With a year of a few hundred entries, the Entries tab opens and
    scrolls without a pause. (S07-10 AC6)
13. With a few screens of entries, scroll down in Entries, open a census
    entry, delete it and tap "Undo"; then log another survey from the
    tab. Does the list flash a spinner or jump to the top? (QA's
    observation 16; S07-27)

**Harvest records (S07-11)**

14. "Log work", "Harvest records", "Buck", "Save": four taps. Then a
    record with "Take photo". Then "Log work here" on a stand.

**The report (S07-13)**

15. S07-13 AC12: log counts, an observation and a harvest with a photo,
    then "Annual report", "Build PDF", and look at the Census pages,
    including a buck's main beams and bases under its row (S07-28).

**Texts and the species list**

16. The species list (O81) and Sprint 7's texts (O67's pattern),
    including the texts added on 2026-12-16 and "Performed by" and
    "Amount" still on a census entry's Entry screen where its form says
    "Observers" and "Counts as".

**Elsewhere**

17. S07-18 AC5: the owner's run with two Google accounts.
18. Everything carried in `sprint-06.md`'s "Phone checks carried from
    Sprint 5" and its "Recorded when the owner sends them".

## For the next requirements re-export

From design section 10 and the owner's answers. The main session
updates `docs/requirements.md` from this list; the wording is the
design's.

1. **CEN-3:** "A spotlight route is a line on the map. Its length is
   worked out from the line. Its visible acres are kept with the route
   by date: entered, or worked out from visibility readings by TPWD's
   formula, and measured again when the route or its cover changes. Each
   run records date, start and end time, observers, weather, and counts
   by species and class, and uses the route and the acres in effect on
   its date."
2. **CEN-4 and the formula:** "acres per deer = the runs' visible acres,
   added up ÷ the deer counted on those runs, added up", with every deer
   counted, unidentified included; the ratios from identified deer only.
   It equals the present formula when every run has the same acres.
3. **CEN-6:** add number, lactating, the weight's kind and the gross
   score (O80).
4. **CEN-8:** "A survey or a harvest record is a log entry with its
   census details attached; it is saved, changed and deleted as one."
5. **PHO-1:** photos on a survey or a harvest record are its entry's.
6. **RPT-4:** three files: entries, census counts, harvest records.
7. **Data model:** `CensusSurvey` (method, name, times, observed from,
   weather; the date, observers, route and notes are its entry's);
   `CensusCount` (species, class, count; lines add up); `HarvestRecord`
   (species, number, sex, age, weight, measurements, lactating; the
   date, hunter and location are its entry's); add `RouteVisibility`
   (route, from date, visible acres or readings, miles) and
   `PropertySpecies` (species, name, kind, listed).
8. **The census section's introduction** (O75): census is logged from
   "Log work"; each survey method has its own form there.

## Release conditions

**Required for v0.7.0, each `Done`:** S07-1 to S07-15, and S07-20 and
S07-21 (added 2026-12-14), and S07-23 to S07-26 and S07-28 (added
2026-12-16, each a few hours or less). Stories that may not be `Done` by
then don't hold the release:

- **S07-16** (visibility readings) is optional and the first to cut
  (design risk 14). Entered acres cover CEN-3.
- **S07-17** (tolerant reads of `size_bytes`) doesn't hold v0.7.0: no
  app version writes anything but a whole number there. If it isn't
  `Done`, it moves to the next sprint, before the sync sprint's first
  merge of rows and before v1.0 at the latest.
- **S07-18** (the Drive spike) doesn't hold v0.7.0: it touches no app
  file and waits for the owner's run.
- **S07-19,** if S07-7 splits, is required like S07-7.
- **S07-22** (test tidy-ups) doesn't hold v0.7.0: it changes no app
  file. If it isn't `Done`, it moves to the next sprint.
- **S07-27** (lists keep their rows while census lines load, added
  2026-12-16) doesn't hold v0.7.0: what it prevents is a moment's
  spinner or a lost scroll position, and "Edit entry"'s case needs
  another writer (sync). If it isn't `Done`, it moves to the next
  sprint and phone check 13 says how much it matters.
- **A story from Q263** (the observation form's order), if the owner
  asks for one, is required only if it is ready before the Release
  run; otherwise it is the next sprint's.

**What may be cut from required stories, in this order, and only by the
owner's decision** when the sprint must shrink (design risk 14), after
S07-16: the weather advice (S07-8 AC6's wind and cloud) and the ratios
with daylight observations (S07-12 AC2's line, S07-13 AC3's observations
ratios); then last year's figures in the report (S07-13 AC8). The
schema is the same either way; a cut criterion is marked "Cut (owner,
date)" and listed in the release notes.

**What remains before the release is the main session's:** the version
0.7.0 in `app/pubspec.yaml`, `docs/releases/v0.7.0.md` written from "For
the release notes", the merge of `sprint-07` to `main`, and the Release
run (CLAUDE.md).

**Before v0.7.0 ships, by the record, and the owner's.** The main
session asks the owner whether each is done or waived before the
Release run: the owner's phone review of Sprint 7's texts ("Texts and
labels", O67's pattern) and of the species list (O81).

**Manual criteria recorded before the release** (in the cloud): S07-2
AC7 (`species-review.md`), S07-9 AC15 (the diff), S07-13 AC11 (the time
and size). The phone checks ("Phone checks") are recorded when the
owner sends them.

## For the release notes

A draft of the facts the notes need; the main session may rephrase, but
not the facts.

1. **Backups:** "A backup made with v0.7.0 can only be restored with
   v0.7.0 or later; v0.6.0 says it was made by a newer version. Update
   the app before restoring." (D56: v0.6.0 checks the schema first.)
2. **Where census is:** counts, observations, other surveys and harvest
   records are logged from "Log work", like any work, and listed with
   the other entries (O75). A count in progress shows a banner on Home
   and Entries (O82).
3. **The herd figures follow TPWD's method:** the season pools all its
   counts (the total visible acres over the total deer), rather than
   averaging each count's figure; with the same acres on every count the
   two agree. Figures are rounded to two decimals, so they may differ by
   a hundredth from TPWD's printed examples, which cut digits off.
4. **Small tracts:** TPWD's note that spotlight counts aren't reliable on
   small acreages shows beside every acres per deer figure.
5. **The calendar year:** a deer taken in January is in that year's
   records and report (O77).
6. **If S07-16 is not in v0.7.0:** visible acres are entered as a
   number; entering visibility readings comes later.
7. **Any criterion cut** ("Release conditions"), one sentence each.

## Gaps and readings of the design

Where the design leaves something undecided or reads two ways, and what
this backlog does. Q249 to Q260 are in "Open questions".

1. **The validations' story** (design 9). 6.6's blocks are named in
   S07-8's "Delivers", but S07-4's repositories call them (D11) and come
   first. Read: S07-3 AC12 builds them all as pure functions; the forms
   show them.
2. **The advice's story.** 6.12 puts 6.6's advice in
   `core/domain/census/`; design 9 spreads its showing over S07-6,
   S07-8, S07-11 and S07-12. Read: each story writes the functions it
   shows, in one file, `census_advice.dart`; the references they cite
   come first, in S07-3 AC17 (Q257).
3. **S07-7's counts table and S07-5's picker.** Design 9 has S07-5 built
   "beside" S07-7, whose counts table needs the picker. Read: S07-5's
   picker lands first ("Build order", step 3).
4. **Proving the five paths before their kinds exist.** Design 9 asks
   S07-7 for a test of each way to `/log/new`, but the kinds those
   paths lead to come later. Read: S07-7 proves the mechanism with a
   test-only map (AC2); S07-8, S07-10 and S07-11 prove their own kinds.
5. **The same numbers on the entry and in the report** is in S07-12's
   risky parts, but the report comes after. Read: S07-13 AC5.
6. **"Start counting" on a saved count:** Q249.
7. **The CHECKs' widest ranges:** Q250.
8. **What the species file lacks** (group names, plurals, five label
   sets) and the tile's "90 deer": Q251, Q252.
9. **Turkeys and the "Game birds" box:** Q253.
10. **Wind directions:** Q254.
11. **The tally's species:** Q255.
12. **Editing and deleting a route's measurement.** 6.1 gives "Add a
    measurement" only; D61 says a measurement is "entered and fixed
    once", in one place. Read: a measurement can be edited (D41) and
    soft-deleted from its row (S07-6 AC4), with the history the registry
    keeps (S07-1 AC7).
13. **A count left unfinished.** A count with no end time stays in
    progress until it is finished, deleted or ended in its form; the
    design doesn't say what the banner shows days later. Read: it keeps
    showing, with the start's date (S07-9 AC11), until the user
    finishes it.
14. **A count's total beyond 9,999 from the tally.** The field table
    limits a count to 9,999; the tally adds lines. Read: the limit holds
    for a species and class's total, and a tap past it is refused by the
    repository like any failed tap (S07-9 AC3), which no real count
    reaches.
15. **"The last one used"** (route, species, observers, hunter) is read
    from the property's latest record of that kind, not stored (S07-8
    notes, S07-11 AC2): no new setting.
16. **"1 of 3 counts" with a spotlight practice and no run.** 6.6 shows
    it when "the year has a spotlight run or a spotlight practice", but
    with no run there is no count's Entry screen and no census section
    (S07-13 AC2). Read: it shows where there is a run; with none, Home's
    practice row already says "0 of 3".
17. **The census CSV's "Last changed at":** Q259.
18. **Half-entered readings:** Q260.
19. **Age and gross score decimals:** Q258.
20. **Section 8 and "Also for the analyst" still call Q248 open.** O83
    answered it on 2026-12-12 (no line on Home); `decisions.md` is the
    record.
21. **CEN-4's "averaged over the season"** differs from D60's pooled
    figure. D60 is accepted (O74) and gives the same number when every
    run has the same acres; the requirements' re-export changes CEN-4
    ("For the next requirements re-export", 2).
22. **S07-17's place in the order.** Design 9 puts it last; it is
    independent, so it fills a developer's wait (step 2) and doesn't
    hold the release.
23. **The picker's "More species" and unlisted custom species** (added
    2026-12-14, S07-5's reading 3). Design 6.1 has the fold hold "the
    rest of the bundled list", which leaves a custom species the user
    turned off out of every form, so it gets added again under a new key
    and its counts split (D59). Read: the fold holds what the "Species"
    screen's "Not shown" holds, the unlisted custom species after the
    bundled ones (S07-21). Nothing stored changes.
24. **The harvest table's columns** (added 2026-12-16, S07-13's reading
    6). Design 6.7's table leaves out the main beams, the base
    circumferences, the gross score and "Lactating", which TPWD's
    minimum lists (design 5, Appendix F) and the owner added (O80), so
    nothing in the report showed them. Read: the table keeps design
    6.7's columns, and the rest prints under the row in the Entry
    screen's words, as the notes do (S07-28). Nothing stored changes.
25. **"Fewer than 100 identified in the season's ratios"** (added
    2026-12-16; S07-12's reading 5 and S07-13's reading 8 read it two
    ways). Design 6.6 doesn't say whether the 100 counts the spotlight
    counts alone or with the year's observations. Read: together, as
    Appendix M combines them ("spotlight and daylight observations
    combined", design 5); with no observations it is the spotlight
    counts' number. The screen and the report keep one function, so
    they agree (S07-12 AC2, S07-13 AC9).

## QA round 1's observations

From `docs/qa/sprint-07-report.md` (round 1, 2026-12-13, S07-2 and
S07-3, both Done with no defect). None blocks a story; each names who it
is for.

1. **S07-1's names meet S07-2's and S07-3's** (S07-1, S07-4; the main
   session at S07-1's merge). In S07-1's work in progress: the drift table
   `PropertySpecies` and the domain value `PropertySpecies`
   (`core/domain/census/species.dart`) are ambiguous in any file that
   imports both (`census_mappers.dart`, the species repository); the
   typedef `VisibilityReading` is declared in both `census_records.dart`
   and `route_rules.dart`; and the stored words get a second set of
   constants (`CensusMethods`, `CensusClassKeys`, `HarvestSexes` beside
   `SurveyMethods`, `CountClasses`, `HarvestSex`). Suggested: rename the
   domain value, keep one typedef and one set of constants.
2. **Readings of 0 yards give 0 visible acres and acres per deer "0.00"**
   (the architect). Entered acres can't be 0; design 6.3 doesn't say
   whether 0 acres is "no acres". Suggested: read 0 as none ("No visible
   acres for this route"), or advice in S07-16. Pinned "(as built)" in
   `route_rules_qa_test.dart`.
3. **Two unknown species in one survey read "3 unknown species; 2
   unknown species"** on the tile's line (S07-7): add them up into one
   part, or accept it.
4. **Design 6.3's "Rounding" still says acres per deer rounds as
   `practice_progress.dart` does** (the architect or the main session):
   update it to AC6 as corrected on 2026-12-13.
5. **The domain scan looks for `DateTime.now()` and `toLocal()` only**
   (a later story that touches `test/support/import_rules.dart`): add
   `toUtc()`, `timeZoneOffset` and `timeZoneName`. None is in
   `core/domain/census/`.
6. **A stale comment in `test/core/catalog/species_test.dart`'s AC5 test**
   (on touch): it still says the camel-case group keys break AC5's
   pattern.

## QA round 2's observations

From `docs/qa/sprint-07-report.md` (round 2, 2026-12-13: S07-1 Done;
S07-4 Failed QA with D07-2; S07-17 Failed QA with D07-1). None blocks a
story; each names who it is for.

7. **`RouteVisibilityInfo.effectiveFrom` is null for two things** (S07-6):
   from the beginning, and a stored date that isn't a real date
   ('2026-02-30', which the CHECK's shape takes). Read `effectiveFromText`
   or `unreadableDate` to label "From the beginning".
8. **A tap reads every line of its pair** to check the 9,999 limit
   (S07-9, low): one insert, as design risk 2 asks, but a few hundred rows
   read a tap late in a long count, where a `SUM` would read one. S07-9's
   timing on the phone will say whether it matters.
9. **Adding a detail row twice adds its counts twice** (S07-7): by S07-4's
   reading 1, right across phones (D58), but a double tap of "Add counts
   or a harvest record"'s Save on one phone doubles the counts. Show the
   row only while the entry has no detail row, and make its Save one-shot.
10. **`schemaShape` doesn't compare CHECKs** (a later migration story):
    it lists columns, keys and indexes, not the tables' SQL, so an upgrade
    that lost a CHECK would still match a fresh database by it. S07-1's
    tests check the CHECKs separately; adding the normalized table SQL to
    `schemaShape` would cover every later step.
11. **A blob passes a TEXT key's CHECK** (the sync design pass, with
    v0.6.0 observation 3): `length(trim(x, …)) > 0` and the date GLOB read
    a blob's bytes, as for every TEXT column in the schema. Only a
    hand-edited backup or a merge could store one; whether the sync pass
    refuses or reads such values is the question S07-17's notes leave to
    it.
12. **`backup_support.dart`'s `files()` depends on the folder's listing
    order** (a later story that touches it): `restore_kill_round6a_qa_test
    .dart` compares its maps by `toString()`, so with the temporary folder
    on tmpfs four tests fail though the files are the same (on disk they
    pass). Sort the paths, or compare with `equals`.

## Readings settled (analyst, 2026-12-14)

At `sprint-07` `273b77b` (S07-1 to S07-6 and S07-17 merged). Each
developer's reading is accepted, with its criterion made exact and dated
"(analyst, 2026-12-14)" so the next reader needn't open the handoff, or
changed, with the story that carries the change. No `Status:` line,
handoff note or "Fixed D07-N" note was changed, and S07-7's text wasn't
touched. New stories: S07-20 to S07-22 (S07-19 stays reserved for
S07-7's split). New questions: Q261 and Q262, for the architect. None is
for the owner.

**S07-1** (QA round 2 agreed with all four)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. Readings with a negative or infinite yard count, an empty list or a third number read as "no readings" | Accepted | S07-1 AC9 |
| 2. A measure is a number only when it is a finite JSON number; anything else is "not recorded" and kept | Accepted | S07-1 AC9 |
| 3. Text an INTEGER column's affinity stores as an integer ('12') passes its CHECK | Accepted: nothing distinguishable is stored | S07-1 AC6 |
| 4. `effective_from`'s CHECK is the shape only, so '2026-02-30' passes; it reads as no date, never "from the beginning", ordered by its text | Accepted | S07-1 AC4 and AC9; its replacement is S07-20 |

**S07-4** (QA round 2 agreed with all six)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. The other kind and another method refused; the same method's or a harvest record's existing derived row is that row, updated, brought back, its counts added | Accepted. One phone's double Save is S07-7's (observation 9, with its developer) | S07-4 AC2 |
| 2. A tap or a Save that would take a pair past 9,999 refused; a fall stops at zero | Accepted | S07-4 AC4 and AC5 |
| 3. The derived id only while no row has it, deleted or not; a deleted first measurement isn't brought back | Accepted (not as a boundary's first row) | S07-4 AC9 |
| 4. `FeatureService.restore` is new; no screen calls it | Accepted | S07-4 AC8 |
| 5. A measurement's and a line's deletes aren't in `changes`; the survey's and harvest record's are | Accepted | S07-4 AC12 |
| 6. A custom species' kind isn't checked against the file's groups | Accepted (D17) | S07-4 AC10 |

**S07-5** (QA round 3 is checking S07-5; its view wasn't in)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. "Kind" lists the groups by name in the file's order, "Other" last | Accepted | S07-5 AC3 |
| 2. The picker's "More species" is a fold, closed when the picker opens | Accepted | S07-5 AC6 |
| 3. The picker's "More species" holds the bundled list only | **Changed:** the fold also lists the unlisted custom species, after the bundled ones, so a species turned off isn't added again under a new key (gap 23) | S07-21 (new); S07-5 AC6 notes it |
| 4. The screen's "Add a species" sits under "Shown in pickers" | Accepted | S07-5 AC2 |
| 5. Property details' row: its label alone while loading, "The species list couldn't be loaded." when the file can't be read | Accepted | S07-5 AC1 and AC9; "Texts and labels" (Species) |
| 6. AC4 compares with every species but the one edited, shown or not, and names it as shown | Accepted | S07-5 AC4 |

**S07-6**

| Reading | Decision | Where |
| --- | --- | --- |
| 1. The sheet's date: a dated map's date; a year's map, the route's last day that year | Accepted | S07-6 AC1 |
| 2. "The route changed on" is the last change of shape; "On the property since" and "It's back" aren't changes; shown in every view | Accepted | S07-6 AC6 |
| 3. Miles compared as shown, in hundredths; only for the measurement in effect today, against today's line | Accepted | S07-6 AC6 |
| 4. "Today's shape": as the route last stood; none for a line this build can't read | Accepted | S07-6 AC2 |
| 5. Visible acres required in the editor without readings; the date picker can't pick a later day | Accepted | S07-6 AC3; "Fields and their rules" (two rows) |
| 6. Two texts not in "Texts and labels" | Accepted: both added to "Routes and visible acres" ("This feature couldn't be loaded.", existing; "This measurement was deleted.", analyst) | "Texts and labels"; S07-6 AC2 and AC4 |
| 7. A point or an area reached by a typed link: no line shown, Save refused | Accepted | S07-6 AC2 |
| 8. A stored date that isn't a real date shows as stored and is kept; turning "From the beginning" on for it writes nothing | Showing and keeping it: accepted (S07-6 AC1, AC2, AC4). **The silent no-op is a gap, fixed by S07-20** (new, small, required for v0.7.0), not a defect against S07-6: S07-6's criteria hold as written, and QA round 4 can verify S07-20 beside S07-6 | S07-20 |

**QA's observations**

| Observation | Decision | Where |
| --- | --- | --- |
| 2. Readings of 0 yards give 0 acres and "0.00" | Open question for the architect | Q261 |
| 3. Two unknown species read as two parts | No change in v0.7.0: no v0.7.0 phone can hold an unknown species key; the sync sprint decides | "Out of scope for v0.7.0" |
| 5. The domain scan sees `DateTime.now()` and `toLocal()` only | Changed: the scan adds `toUtc()`, `timeZoneOffset`, `timeZoneName`, with an allow-list | S07-22 AC1 (new) |
| 6. A stale comment in `species_test.dart` | Fixed with the other test tidy-ups rather than left for a touch that may not come | S07-22 AC3 |
| 8. A tap reads every line of its pair | Changed: `addTap` reads the pair's total as one row | S07-9 AC18 (added) |
| 10. `schemaShape` doesn't compare CHECKs | No change in Sprint 7 (no schema step is left in it; S07-1's tests cover v7's CHECKs) | "Out of scope for v0.7.0": the next story with a schema step |
| 11. A blob passes a TEXT key's CHECK | Open question for the architect | Q262 |
| 12. `files()` depends on the folder's listing order | Changed: sorted paths | S07-22 AC2 |

Observation 7 is S07-6's (its reading 8, above) and observation 9 is
with S07-7's developer; neither changed here.

**For S07-7's QA** (S07-7's text isn't changed while it is built):

- Two unknown species in one survey show as two parts on the tile and
  the Entry screen. That is accepted for v0.7.0 ("Out of scope"), not a
  defect.
- S07-21 adds unlisted custom species to the picker's "More species".
  S07-7's counts table uses the picker as it is; a test of S07-7 that
  pins the fold as the bundled list alone will change with S07-21.
- S07-4 AC2 now says exactly what a second detail row does; the
  one-phone double Save (observation 9) is S07-7's to prevent, as its
  developer was told.

## QA round 3's observations

From `docs/qa/sprint-07-report.md` (round 3, 2026-12-14: S07-5 Done with
no defect; S07-4 Done with D07-2 fixed; S07-17 Done with D07-1 fixed).
None blocks a story; each names who it is for.

13. **A custom species turned off can't be picked in the field** (the
    owner's phone review of the species list, O81; S07-7): the picker's
    "More species" is the bundled list only (AC6, reading 3), so "Add a
    species" with the same name, which AC4 advises against, is the only
    way from a form, and splits the species' counts between two keys.
    Turning it on again on the screen keeps one key. If the owner wants
    it, "More species" could also list the property's own turned-off
    species after the bundled ones (a change to AC6 and design 6.1's
    wording, not to the data).
14. **`form_session_qa_test.dart`'s test name says "seven" forms** (on
    touch): it pins eight files since S07-5; its checks are whole.
15. **`PropertySpeciesList.isListed` and `info` have no caller in `lib/`
    yet, and `sameNamed` is public though only `sameNameAdvice` calls it**
    (S07-7 or a later clean-up, low).

## Readings settled (analyst, round 2, 2026-12-16)

At `sprint-07` `4d32e6b` (S07-1 to S07-11, S07-13, S07-17, S07-20 and
S07-21 merged; QA rounds 1 to 6 in `docs/qa/sprint-07-report.md`).
S07-12's twelve readings were read from its handoff at `a6c1d33`, not
yet merged. Each reading is accepted, with its criterion made exact and
dated "(Analyst, 2026-12-16, …)" in the AC so the next reader needn't
open the handoff, or changed, with the story that carries the change.
No `Status:` line, handoff note or "Fixed D07-N" note was changed, and
S07-8's text gained AC notes only. New texts the readings name are added
to "Texts and labels", each marked "accepted 2026-12-16", for the
owner's phone review (O67's pattern).

New stories: S07-23 to S07-28 (in "Build order" step 6a and "Any", and
in "What depends on what"). New question: Q263, for the owner, answered
during the phone review. None for the architect: nothing here changes a
table, a stored word, sync or an accepted decision; two readings of the
design are recorded in "Gaps and readings of the design", 24 and 25.

**S07-7** (QA round 4 agreed with all ten)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. The census part first after the heading; for unplanned work after "Activity" and "What was done", "Activity" locked to Census | Accepted | S07-7 AC6 |
| 2. "More details" opens for a value of the user's; the proposed amount isn't one | Accepted | S07-7 AC6 |
| 3. A kind the practice names but isn't built is "a census practice without a kind" | Accepted | S07-7 AC1 |
| 4. "Edit entry" of a detail row of a kind not built: the plain form without the row, activity locked, Save through `EntryService`, the detail row left | Accepted (D57's split) | S07-7 AC1 |
| 5. AC10's one query covers census-activity entries, plain ones included; none reads nothing; unreadable lines leave the list without them; the existing messages | Accepted | S07-7 AC10 |
| 6. Home and Entries share one query; a feature's "Log entries" is one query across years | Accepted | S07-7 AC10 |
| 7. Classes of 0 left out; a several-class species with one counted shows its total | Accepted | S07-7 AC8 |
| 8. QA round 1's observation 3 done (unknown species added up) | Accepted; the "Out of scope" row that kept them apart is marked superseded | S07-7 AC8; "Out of scope for v0.7.0" |
| 9. "Observers" on the census form only; the Entry screen keeps "Performed by" and "Amount" | Accepted; on the owner's text review | S07-7 AC6; "Texts and labels" (entry screens); phone check 16 |
| 10. Cells 132 dp times the text size; "12.0" refused by its message | Accepted | S07-7 AC11 |

**S07-8** (QA round 5 agreed with all ten, with notes on 1, 2, 3, 4 and 7)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. The form's order; no "Location on map" on a count, its points and areas kept and listed on the Entry screen | Accepted; the owner looks at it on the phone (QA's note) | S07-8 AC2; phone check 4 |
| 2. "The last count", its route only when one live line that day; "Log work here" on a line names it, on a point the last route joins; proposals kept; none on "Edit entry" | Accepted, with QA's note made exact: a line the form already names is the route and the last count's doesn't join it. The build's departure from this is D07-5, being fixed under S07-8 | S07-8 AC2 |
| 3. AC9's miles proposed again only while "Counts as" is empty | **Changed** (QA's observation 18): they follow the route while "Counts as" still holds the form's proposal, as a harvest's number does (S07-11 AC10) | S07-23 (new); S07-8 AC9 notes it |
| 4. The acres advice with one route and no acres; several routes their own advice; "Add visible acres" over the form or the Entry screen | Accepted; a deleted route's button is S07-24's (observation 19) | S07-8 AC6 |
| 5. "The route changed on …" on a count dated on or after the change | Accepted | S07-8 AC6 |
| 6. "3 counts of North Loop on Aug 12. …"; a count with several routes matches none | Accepted | S07-8 AC6 |
| 7. Texts not in "Texts and labels" | Accepted, with QA's addition (the picker's title "Route"); all added to "Texts and labels" | S07-8 AC3, AC4, AC5, AC7; "Texts and labels" |
| 8. Wind and cloud advice only for a value in range | Accepted | S07-8 AC5 |
| 9. AC10 tested as the date and census year | Accepted; the season shown is S07-12 AC6's | S07-8 AC10 |
| 10. The count's own Entry screen part; its counts read as S07-7's | Accepted | S07-8 AC7 |

**S07-9** (QA round 6 agreed with all ten)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. The tally's title "Spotlight count" | Accepted | S07-9 AC2; "Texts and labels" (tally) |
| 2. "+" counts the species picked once; the main species goes to "Unidentified" | Accepted | S07-9 AC6 |
| 3. A failed "Undo" says "The count couldn't be saved." | Accepted. The bar's two cases a user meets without a failure (observations 21 and 22) are S07-26's | S07-9 AC4; "Texts and labels" (tally) |
| 4. Kept on under its own dialogs and the picker; another screen over it lets it sleep | Accepted | S07-9 AC2 |
| 5. The species picker in the phone's theme | Accepted for v0.7.0; the owner judges it at night. If too bright, the picker opens in the tally's dark theme, a small story | S07-9 AC6; phone check 10 |
| 6. "Finish" stores the time the question named | Accepted | S07-9 AC9 |
| 7. "Undo" of a deletion after "Finish" in the app's messenger | Accepted | S07-9 AC9 |
| 8. "Undo" of a deleted count doesn't make it the count in progress | Accepted | S07-9 AC14 |
| 9. The banner on a new count's form only | Accepted | S07-9 AC12 |
| 10. A stale value cleared when read, not at start-up | Accepted | S07-9 AC14 |

**S07-10** (QA round 5 agreed with all six)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. AC6's limit: NFR-3's 1 s on the host, the list lazy, one query | Accepted; the phone's own time is a phone check | S07-10 AC6; phone check 12 |
| 2. Proposed once, on an observation being added, never on "Edit entry" or again | Accepted | S07-10 AC3 |
| 3. Different places propose nothing; one place with other types proposes it | Accepted | S07-10 AC3 |
| 4. The proposal isn't a change | Accepted | S07-10 AC3 |
| 5. Cleared by tapping the selected chip; an unknown word kept unless a place is chosen | Accepted (D16, D41): an unknown word can be replaced, not cleared | S07-10 AC2, AC4 |
| 6. No line when none is recorded; the line before the counts | Accepted | S07-10 AC4 |

**S07-11** (QA round 6 agreed with all eight; the handoff has eight
readings, not six)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. "Else white-tailed deer" is the main species; the last harvest and its hunter; proposed only on a new record, not a change | Accepted | S07-11 AC2 |
| 2. "Hunter", "Location on map", "Notes" in "More details"; "Photos" under "Take photo"; the fold opens on "Edit entry" for a value | Accepted | S07-11 AC3 |
| 3. AC9's "deer", "age", "antler data"; a doe or no sex needs age and weight | Accepted | S07-11 AC9 |
| 4. "Counts as" follows the number while empty or as proposed | Accepted (and S07-23 gives a count's miles the same rule) | S07-11 AC10 |
| 5. "Number harvested: N" only above 1; unknown values as stored, in JSON | Accepted | S07-11 AC8 |
| 6. A field hidden and shown again shows what was typed; a hidden field's change counts for the discard question | Accepted | S07-11 AC4 |
| 7. A stored number written only when its text changes | Accepted (D41) | S07-11 AC4 |
| 8. "Take photo" opens the camera at once; "Add photos" still offers the gallery | Accepted | S07-11 AC6 |

**S07-12** (Ready for QA at `a6c1d33`, not yet merged; QA hasn't read
these)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. A count naming several lines: its route line "No route" | Accepted | S07-12 AC1; "Texts and labels" (herd figures) |
| 2. "Measured" is the measurement's "In effect from" date; "From 78 visibility readings, in effect from the beginning"; readings named only when the acres came from them | Accepted | S07-12 AC1; "Texts and labels" (herd figures) |
| 3. Deer species are those of a group with herd figures; the count's block shows those it counted, the season's those the year's counts counted, else the main species; observations add none | Accepted. The report's observations part may also name a deer species only observed (S07-13's reading 4): that part is about observations, and AC5 compares the species both show | S07-12 AC1, AC2 |
| 4. TPWD's note beside each acres per deer figure present | Accepted | S07-12 AC2 |
| 5. The 100 identified counts the year's observations with the counts (Appendix M) | Accepted as the one rule for the screen and the report; S07-13's reading 8 is changed to it | S07-12 AC2; S07-13 AC9; gap 25 |
| 6. The methods for deer: which records count; shown with one or two of the three | Accepted (S07-13's reading 8 agrees) | S07-12 AC2 |
| 7. "1 of 3 counts" compares the miles as shown; no miles is under 15 | Accepted | S07-12 AC2 |
| 8. The season's "Two counts of …", one a route and date, left out on the screen of a count it names | Accepted | S07-12 AC2 |
| 9. Last year's line under each deer species; "2025 season · 2 counts" with no figure; the daylight line's "3 bucks, 0 does" | Accepted | S07-12 AC2; "Texts and labels" (herd figures) |
| 10. "The herd figures couldn't be loaded."; "2026 season · 1 count" with no miles | Accepted | S07-12 AC2; "Texts and labels" (herd figures) |
| 11. Nothing while the season loads; no blocks for a count not yet among the season's | Accepted | S07-12 AC2, AC6 |
| 12. The property's features read twice on a count's Entry screen | Accepted for v0.7.0; one shared query on touch | S07-12 AC3; "Out of scope for v0.7.0" |

**S07-13** (Ready for QA; QA hasn't read these)

| Reading | Decision | Where |
| --- | --- | --- |
| 1. One runs' table per deer species, plural class columns; the "Time" cell's forms; what follows the table | Accepted | S07-13 AC3; "Texts and labels" (report) |
| 2. Each count's line and its four labels ("Observers", "Weather", "Weather notes", "Other species") | Accepted | S07-13 AC3; "Texts and labels" (report) |
| 3. A route's lines, one per measurement read | Accepted | S07-13 AC3 |
| 4. One observations' table per label set, singular class labels; an observation's own line; the daylight ratios per species | Accepted. The runs' plural and the observations' singular column labels both follow "Texts and labels"; the owner sees them in phone check 15 | S07-13 AC3; "Texts and labels" (report) |
| 5. Other surveys with no name: "Aug 5, 2026 · Other survey" | Accepted | S07-13 AC3; "Texts and labels" (report) |
| 6. The harvest table's cells; beams, bases, gross score, "Lactating" and unknown words not printed | The table and its cells: accepted. **Changed:** what the table leaves out prints under the row, in the Entry screen's words (TPWD's minimum and O80; gap 24) | S07-13 AC3; S07-28 (new) |
| 7. The heading "Advice"; "Source: …" and "Based on: …"; the order in "Before you build" | Accepted | S07-13 AC3, AC9; "Texts and labels" (report) |
| 8. Which advice applies; the 100 identified over the spotlight counts alone | Accepted but for the 100 identified, which is **changed** to S07-12's reading 5 (spotlight counts and observations together), so the screen and the report agree. Carried by S07-13 at its merge with S07-12, which keeps one function | S07-13 AC9; gap 25 |
| 9. A count's route includes a deleted feature; its measurements gone, so miles and no acres | Accepted | S07-13 AC4 |
| 10. A cell of 100 characters at most; a longer value printed after its row | Accepted (D53) | S07-13 AC6 |
| 11. The species file or references not loaded: the section still built | Accepted | S07-13 AC2 |
| 12. Last year's row and line only beside this year's counts | Accepted | S07-13 AC8 |

**S07-20 and S07-21**

| Reading | Decision | Where |
| --- | --- | --- |
| S07-20: an `unreadableDate` holding a real date's text is refused, not normalized (QA round 5 agreed) | Accepted | S07-20 AC4 |
| S07-21: none | — | — |

**QA's observations 14 to 23**

| Observation | Decision | Where | Its "(as built)" test (T3) |
| --- | --- | --- | --- |
| 14. `form_session_qa_test.dart`'s test name says "seven" forms | Changed: the name gives no number, so it can't go stale again | S07-22 AC4 (added) | None |
| 15. `isListed` has no caller; `sameNamed` public | No change in v0.7.0: `info` now has callers (the counts table, the tally, the harvest); the other two go on touch of `species_list.dart` | "Out of scope for v0.7.0" | None |
| 16. A list or "Edit entry" can drop to its loading state when census lines load | Changed: keep the previous value while the next loads. Doesn't hold v0.7.0 | S07-27 (new); phone check 13 | None |
| 17. A census entry stored with a date range loses its end date on "Edit entry" | Changed: the stored end date is kept unless the date is changed (D41); no new validation | S07-25 (new) | `entry_form_screen_qa_test.dart`, "QA S07-7 AC7 (round 4, as built, observation 17)": S07-25 deletes it |
| 18. "Counts as" keeps the first route's miles | Changed: it follows the route while it holds the form's proposal | S07-23 (new) | `count_part_qa_test.dart`, "QA S07-8 AC9 (round 5, as built, observation 18)": S07-23 deletes it |
| 19. A deleted route still offers "Add visible acres" | Changed: the advice stays, as for a count with no route; the button goes | S07-24 (new) | `count_view_qa_test.dart`, "QA S07-8 AC6, AC7 (round 5, as built, observation 19)": S07-24 deletes it |
| 20. An observation's "Location on map" far from "Observed from" | For the owner, on the phone: Q263 (recommended: move it up under "Observed from"); as built until answered | Q263; phone check 11; S07-10 AC2 | None |
| 21. After a chip's tap the bar shows the class's count, not the chip's | Changed: a chip's tap names the chip's number ("Feral hog · 6") | S07-26 (new) | `tally_screen_qa_test.dart`, "QA S07-9 AC4, AC6 (round 6, as built, observation 21)": S07-26 deletes it |
| 22. "Set the count" leaves the bar naming the last tap | Changed: a Set takes the taps of the pair it set out of the undo history | S07-26 (new) | `tally_screen_qa_test.dart`, the two "QA S07-9 AC4, AC5 (round 6, as built, observation 22)" tests: S07-26 deletes them |
| 23. S07-10 AC2's form test depended on the zone | Closed: fixed by QA in round 6 (its clock is `localMoment`); a Sydney run of the census folder found no other. The "Dates in tests" rule already covers it | — | None |

Once S07-23 to S07-26 are `Done`, the one "(as built)" test left is QA
round 1's observation 2 in `route_rules_qa_test.dart`, which S07-16
deletes (Q261), or a story of its own if S07-16 is cut.

**Also updated here:** "Phone checks" (one numbered list for v0.7.0,
with QA rounds 4 to 6's checks: S07-6's texts, S07-8's form, S07-9
AC17's four checks, the tally's picker at night, S07-10 AC6's long
list, observation 16's list, observation 20's order, S07-11's four taps,
S07-12's season, S07-13 AC12); "Release conditions" (S07-23 to S07-26
and S07-28 required; S07-27 not); "What this plan covers"; "Files each
story touches"; and the advice table's 100-identified row.
