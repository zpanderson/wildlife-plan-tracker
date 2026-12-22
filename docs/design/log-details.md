# What Log work asks for the annual report

Written by the architect on 2026-12-22, at `sprint-10`'s commit `64fcaf7`
(v0.7.3 plus O89; schema v7; form file version 2; catalog version 6). Line
numbers are that commit's. It answers O89: the owner's 2026 PWD-888 printed
"Food plots, Size: 4" for the same 2 acres planted twice, both crop lines
were blank, and nothing in the app had asked what was planted.

Developers: read the sections your story cites. Section 5 is the table of
what is asked for every practice.

## 1. Verdict

The report's foundations hold: the form as data, fill rules named in the
form's file, one answer per field and year, and a form that is worked out
and never stored. What is missing is a place for the facts of one job, and
**that needs a schema change; "no schema change" is the wrong foundation.**
What was planted on April 12 belongs to that entry: it must follow the
entry when its date moves to another year, go when the entry is deleted,
survive two people logging on two phones, and show beside the entry as
evidence. A year's answer can do none of those. So: one new table,
`entry_details` (schema v8, this sprint), and the facts that describe a
standing setup (fenced, feeder type, grazing system) stay where they are,
as the year's answers. What Log work asks is a data file, and how answers
reach the form is the form file's fill rules, so all 51 practices arrive
as data, with five kinds of question and seven new rules in code. Work
logged in v0.7.3 needs no migration: its entries simply have no details
yet, and the review will list them.

## 2. What was checked

- `app/assets/forms/pwd_888.json` (version 2): 439 fields, 281 with no fill
  rule, read by script (section 5, "How the table was checked").
- `app/assets/catalog/practices.json` (version 6): 51 practices; their
  units and frequencies decide what is a job's fact and what is standing.
- `core/domain/report/form_values.dart`, `fill_rules.dart`,
  `report_review.dart`; `features/reports/form_review.dart`,
  `report_screen.dart`; `features/log/entry_form_screen.dart`;
  `core/data/entry_service.dart`, `report_service.dart`,
  `write/table_registry.dart`; the tables `log_entries` and
  `report_answers`.
- `reports.md` 6.2, 6.4, 6.6, 6.10, 6.11 and 7; `census.md` 6.4 and D57 to
  D65; `nest-boxes.md` 1.6 and 5.3; `sync.md` 6.1 and 6.2; `ux-review.md`
  (L2, Q289); D1 to D65 and O1 to O89.
- Not run: `flutter analyze` and `flutter test`. This pass changes no code.

## 3. What is sound and stays

- **D50, D51, D52.** A field's value is the year's answer, else its rule,
  else blank (`form_values.dart:537-557`). Details only add rules.
- **Fill rules as data** (D65's way for census: `observedFrom`,
  `harvestHas`). A rule an older build doesn't know fills nothing
  (`form_file.dart:261`).
- **The entry owns its facts** (D57). Details are one more thing an entry
  owns, saved in the entry's own transaction.
- **"More details"** (O87, `entry_form_screen.dart:1978-1989`) and the
  census parts' slots (`census_part.dart`): the form already has the two
  places questions go.
- **The item editor** behind each item's pencil
  (`features/reports/item_editor_screen.dart`) already edits every line of
  an item as the year's answer. Standing facts reuse it.

## 4. Findings, ranked by the cost of fixing them later

| # | Finding | Cost now | Cost later |
| --- | --- | --- | --- |
| F1 | A job's facts have nowhere to live | One table, one migration that moves nothing | Every answer typed meanwhile is a year's answer that can't be tied back to an entry |
| F2 | Amounts are added across practices | Two rules and the form file | The same, plus every report built meanwhile |
| F3 | A practice is placed in an item whole; an entry can't say which | A rework of `_place`, before any detail rule reads "the item's work" | Every detail rule written on the old shape is rewritten |
| F4 | The review hides empty lines of work that was logged | A small rule and a mark | The same |
| F5 | "Start from last year" is offered only while the year has no answer | One condition | A year's answers quietly never copied, once Log work writes answers all year |
| F6 | Lines a job fills would copy forward from last year | `carry` flags in the form file | Last year's crops printed on this year's form |

### F1. A job's facts have nowhere to live

`log_entries` holds the date, amount, hours, cost, who and notes
(`tables/log_entries.dart:19-76`); nothing else. `report_answers` holds one
value per property, year and field (`tables/report_answers.dart`). If Log
work wrote "what was planted" into the year's answer:

- two plantings under one practice would have to be merged into one text
  by the app, and stored as if a person wrote it, which P3 and D51 forbid
  (`reports.md` P3: only what a person wrote may be stored);
- deleting or re-dating one of the entries could not take its part back
  out, because the row's id includes the year (`reportAnswerId`);
- two phones logging on the same day would write the same row, and one
  person's crops would be lost at the merge (SYN-4);
- the Entry screen, Work by activity and the CSV would have nothing to show
  for the job, and those are the evidence.

Rows of `report_answers` under a key such as `entry.<id>.<question>` would
avoid the migration, but they keep the year in the id, are not deleted
with the entry, and add a fault: `yearHasAnswers`, "Start from last
year" and the review would all have to learn to skip them. **Recommended:
`entry_details` (6.1).** It is schema v8. Nest boxes and sync each planned
to be v8 (`nest-boxes.md` 1.6, `sync.md` 6.1); they become v9 and v10 in
the order they are built. Each of the three only creates tables or adds a
nullable column and moves no data, so the order is free.

### F2. Amounts are added across practices

`_totals` adds every practice of an item by unit
(`form_values.dart:400-413`); `loggedAmount` prints it (`:576-579`) and
`workSummary` repeats it (`:591-605`, `fill_rules.dart:114`). Food plots is
the only item whose amount line spans two practices, hence "Size: 4". The
summary has the same fault in three more places: the watering item (three
practices counted in "each"), predator control's one "Additional
Information" line (`scope: activity`, every predator practice's "head"
added), and any item a practice is placed in beside another.
**Recommended:** amounts are never added across practices. A summary over
several practices is one sentence per practice, each led by the
practice's name; "Size:" takes a new rule (6.6). Within one practice
amounts still add, as Home shows them (LOG-6), so the form and Home agree.

### F3. A practice is placed in an item whole

`_place` puts a practice in an item, and every rule then reads all of that
practice's entries (`form_values.dart:448-511`, `_entriesOf` at `:392`).
The five practices that fit several items wait for a "Put it here" answer
per item (`item_for`), which is how "which animal" ended up as a choice on
the review. Once an entry can say "coyotes and raccoons", placement must be
per entry. **Recommended:** an item's work becomes a list of (practice,
entries), filled by 6.5's rule. Do it in the same story as the first
detail rule, because every new rule reads "the item's work".

### F4. The review hides empty lines of work that was logged

`showsField` lists a field only when it prints something or has an answer
(`report_review.dart:170`), and only Part I gets the "Missing" mark
(`form_review.dart:340`). So the two blank crop lines were invisible on the
review of a year with two plantings. **Recommended:** 6.8.

### F5. "Start from last year" disappears after the first answer

`offerFromYear: earlier != null && !yearHasAnswers(report)`
(`report_screen.dart:516`). The service itself only fills gaps and can run
any number of times (`report_service.dart:559`). Once Log work can write a
standing answer in January, the offer is gone for the year and nothing
else copies. **Recommended:** offer it while it would copy at least one
answer (S06-9 AC4 changes).

### F6. Lines a job fills would copy forward

Today almost every line of Part IV is `carry`. With a rule behind it, a
copied answer still wins (D50), so 2027's form would print 2026's crops,
marked "Copied from 2026", over what 2027's entries say. **Recommended:**
a field that a job's answer fills is a year's fact, like amounts and dates
(`reports.md` 6.6, "What doesn't"): it loses `carry` in form file version 3.
Log work offers last time's answers instead (6.7). Twenty census fields
have both a rule and `carry` today (`census.spotlight.species` and the
rest); they are left as they are, for a census pass to judge.

## 5. What is asked, practice by practice

**Reading the table.**

- **Asked.** "Job" lines are asked on the Log work form and stored with
  the entry: "first" shows under the amount, "folded" under "More
  details", "with X" appears when option X is chosen. "Year" lines are the
  form's own lines, stored as the year's answers as today, and reached
  from Log work through one row, "About … in 2026" (6.7): "first" is at
  the top of that screen, "more" under "All of TPWD's lines". "From the
  entry" is not asked. "Review" is offered only on the report's review.
- **Kind.** `text` (up to 200 characters), `number`, `yesNo`, `choice`
  (one) and `choices` (any number). An option's key is in code type; its
  label is TPWD's wording for the box of the same name unless the table
  gives one in brackets.
- **Fills.** Field keys of `pwd_888.json` without the `pwd888.` prefix;
  `{a,b}` stands for each of a and b. Every item's own box and
  "Additional Information" are filled as today and are not listed.
- **Several entries.** "any": the box is ticked when any of the year's
  entries says so. "list": each different text once, in date order, joined
  with "; ". "yes wins": Yes when any entry says yes, else No when one
  says no. "sum": the numbers added. "each": one phrase per entry.
  "places": 6.5. A person's own answer on the review wins over all of
  them (6.4).

<!-- table:start -->
| Practice (catalog key) | Asks (detail key) | Kind: choices | Asked | Fills | Several entries |
| --- | --- | --- | --- | --- | --- |
| `grazing_management` | Nothing per job: an entry's acres and dates say it | | | | |
| | Which grazing system? (TPWD's six boxes) | The form's boxes | Year, first | `habitat.grazing_management.{one_herd_three_pastures,one_herd_four_pastures,one_herd_multiple_pastures,hilf,short_duration,other,other.describe}` | One answer for the year |
| `prescribed_burning` | Nothing: acres and the burn date come from the entry | | | | |
| `range_reseeding` | How was it seeded? (`reseeding.method`) | choices: `broadcast`, `drilled`, `native_hay` | Job, first | `habitat.range_enhancement.{broadcast,drilled,native_hay}` | any |
| | Seed mix (`reseeding.mixture`) | text | Job, first | `habitat.range_enhancement.mixture` | list |
| | Fertilized? (`reseeding.fertilized`) | yesNo | Job, folded | `habitat.range_enhancement.fertilized` | yes wins |
| | Weed control needed to get it established? (`reseeding.weed_control`) | yesNo | Job, folded | `habitat.range_enhancement.weed_control` | yes wins |
| `brush_management` | How was the brush cleared? (`brush.method`) | choices: `grubber`, `chain`, `roller_chopper`, `rhome_disc`, `brush_hog`, `dozer`, `hand_cutting`, `hydraulic_shears`, `other` (Other machine or tool), `chemical` (Herbicide) | Job, first | `habitat.brush_management.mechanical{,.grubber,.chain,.roller_chopper,.rhome_disc,.brush_hog,.dozer,.hand_cutting,.hydraulic_shears,.other}` (the Mechanical box itself: any option but Herbicide), `habitat.brush_management.chemical` | any |
| | Other method (`brush.other_method`) | text | Job, with `other` | `habitat.brush_management.mechanical.other.describe` | list |
| | Herbicide (`brush.herbicide`); Rate (`brush.rate`) | text; text | Job, with `chemical` | `habitat.brush_management.chemical.{kind,rate}` | list |
| | Pattern (`brush.pattern`) | choice: `block`, `mosaic`, `strips` | Job, folded | `habitat.brush_management.design{,.block,.mosaic,.strips}` (the design box itself: any) | any |
| | Strip width (`brush.strip_width`); Strip length (`brush.strip_length`) | text; text | Job, with `strips` | `habitat.brush_management.design.strips.{width,length}` | list |
| `forest_management` | Nothing: TPWD's form has no item for it; it prints on a line of its own | | | | |
| `riparian_wetland_management` | Where was the work? (`riparian.where`) | choices: `riparian` (Along a creek, river or draw), `wetland` (In a wetland or marsh) | Job, first | Places the entry in `habitat.riparian_management`, `habitat.wetland_enhancement` or both (6.5) | places |
| | What did you do there? (`riparian.work`) | choices: `fenced_all`, `fenced_part`, `deferred_all` (Kept livestock off all of it), `deferred_part`, `planted_trees`, `planted_shrubs`, `planted_herbaceous` (Planted grasses or forbs) | Job, with `riparian` | `habitat.riparian_management.fencing{,.complete,.partial}`, `habitat.riparian_management.deferment{,.complete,.partial}`, `habitat.riparian_management.vegetation{,.trees,.shrubs,.herbaceous}` (a parent box: any of its options) | any |
| | Season livestock were kept off (`riparian.season`) | text | Job, with `deferred_all` or `deferred_part` | `habitat.riparian_management.deferment.season` | list |
| | Trees planted (`riparian.trees`); Shrubs planted (`riparian.shrubs`); Grasses and forbs planted (`riparian.herbaceous`) | text each | Job, with its `planted_…` option | `habitat.riparian_management.vegetation.{trees,shrubs,herbaceous}.species` | list |
| | What did you do in the wetland? (`riparian.wetland_work`) | choices: `seasonal_water`, `permanent_water`, `moist_soil`, `other` | Job, with `wetland` | `habitat.wetland_enhancement.{seasonal_water,permanent_water,moist_soil,other}` | any |
| | Other wetland work (`riparian.wetland_other`) | text | Job, with `other` | `habitat.wetland_enhancement.other.describe` | list |
| `species_of_concern_habitat` | What did you do? (`species_of_concern.work`) | choices: `fencing`, `firebreaks`, `prescribed_burning`, `nest_parasites` (Controlled nest parasites), `habitat_manipulation` (Thinned or changed the habitat), `ungulate_control` (Controlled deer or exotics), `other` | Job, first | `habitat.species_of_concern.{fencing,firebreaks,prescribed_burning,nest_parasites,habitat_manipulation,ungulate_control,other}` | any |
| | Other work (`species_of_concern.other`) | text | Job, with `other` | `habitat.species_of_concern.other.describe` | list |
| `exotic_invasive_control` | What did you control? (`control.what`) | choices: `vegetation` (Plants), `animals` | Job, first | `habitat.prescribed_control.{vegetation,animals}` | any |
| | Which species? (`control.species`) | text | Job, first | `habitat.prescribed_control.species_controlled{,.species}` (the box: when the line has text) | list |
| | How? (`control.method`) | text | Job, first | `habitat.prescribed_control.method{,.describe}` (the box: when the line has text) | list |
| `wildlife_restoration` | What was restored? (`restoration.what`) | choices: `habitat`, `wildlife` | Job, first | `habitat.wildlife_restoration.{habitat,wildlife}` | any |
| | Target species (`restoration.species`) | text | Job, first | `habitat.wildlife_restoration.target_species{,.species}` | list |
| | How? (`restoration.method`) | text | Job, folded | `habitat.wildlife_restoration.method{,.describe}` | list |
| `fence_modification` | What did you do to the fence? (`fence_mod.technique`) | choices: `fold_up_bottom`, `replace_sections`, `replace_entire` | Job, first | `habitat.fence_modification.{fold_up_bottom,replace_sections,replace_entire}` | any |
| | Gap width (`fence_mod.fold_gap`) | text | Job, with `fold_up_bottom` | `habitat.fence_modification.fold_up_bottom.gap_width` | list |
| | Gap width (`fence_mod.sections_gap`) | text | Job, with `replace_sections` | `habitat.fence_modification.replace_sections.gap_width` | list |
| | Not asked: the entry's miles | | From the entry | `habitat.fence_modification.{replace_sections,replace_entire}.miles` | The miles of the entries with that option, added |
| | Which animals is it for? (`fence_mod.species`) | choices: `pronghorn`, `bighorn_sheep` | Job, folded | `habitat.fence_modification.{pronghorn,bighorn_sheep}` | any |
| `pond_construction` | Surface area, acres (`pond.surface_acres`) | number | Job, first | `erosion.pond_construction.surface_acres` | list |
| | Soil moved, cubic yards (`pond.cubic_yards`); Dam length, feet (`pond.dam_length`) | number; number | Job, folded | `erosion.pond_construction.{cubic_yards,dam_length}` | list |
| `gully_shaping` | Seed mix used (`gully.seeding_mix`) | text | Job, first | `erosion.gully_shaping.seeding_mix` | list |
| | Total acres the project will treat | The form's line | Year, first | `erosion.gully_shaping.total_acres` | One answer for the year |
| `bank_revegetation` | What did you use? (`revegetation.techniques`) | choices: `native_hay_bales`, `fencing`, `filter_strips`, `upland_buffer` (Seeded an upland buffer), `rip_rap`, `stream_crossings`, `other` | Job, first | `erosion.revegetation.{native_hay_bales,fencing,filter_strips,upland_buffer,rip_rap,stream_crossings,other}` | any |
| | Other technique (`revegetation.other`) | text | Job, with `other` | `erosion.revegetation.other.describe` | list |
| `critical_area_planting` | What was it for? (`critical_area.purpose`) | choices: `windbreak`, `shrub_mottes`, `plant_diversity`, `wildlife_habitat`, `no_till`, `crp_cover` | Job, first | `erosion.critical_areas.{windbreak,shrub_mottes,plant_diversity,wildlife_habitat,no_till,crp_cover}` | any |
| `dike_levee_management` | What did you do? (`dike.work`) | choices: `reshaping` (Reshaped or repaired erosion damage), `revegetating`, `water_control` (Put in a water control structure), `fencing` | Job, first | `erosion.dike_levee.{reshaping,revegetating,water_control,fencing}` | any |
| `water_diversion` | Type (`diversion.type`) | choice: `channel`, `ridge` | Job, first | `erosion.water_diversion.{channel,ridge}` | any |
| | Length, feet (`diversion.length`) | number | Job, first | `erosion.water_diversion.length` | list |
| | Slope (`diversion.slope`) | choice: `level`, `graded` | Job, folded | `erosion.water_diversion.{level,graded}` | any |
| | Planted? (`diversion.vegetated`) | yesNo | Job, folded | `erosion.water_diversion.vegetated` | yes wins |
| | Planted with (`diversion.cover`) | choices: `native`, `crop` | Job, with Planted: yes | `erosion.water_diversion.{native,crop}` | any |
| | Native plants (`diversion.native_species`); Crop (`diversion.crop`) | text; text | Job, with `native`; with `crop` | `erosion.water_diversion.native.species`, `erosion.water_diversion.crop.kind` | list |
| `predator_management`, `predator_control_pre_fawning` | Which animals? (`predator.species`) | choices: `coyotes`, `raccoon`, `skunk`, `bobcat`, `mountain_lion`, `rat_snakes`, `feral_cats_dogs` | Job, first | Places the entry in each chosen `predator.<option>` item (6.5) | places |
| | How? (`predator.method`) | choices: `trapping`, `shooting`, `m44` (M-44, licensed applicator), `poison_collars` (licensed applicator), `other` | Job, first | `predator.predator_control_method.{trapping,shooting,m44,poison_collars,other}` | any |
| | Other method (`predator.other_method`) | text | Job, with `other` | `predator.predator_control_method.other.describe` | list |
| `feral_hog_control` | How? (`hog.method`) | choices: `trapping`, `shooting`, `other` | Job, first | `predator.predator_control_method.{trapping,shooting,other}` | any |
| | Other method (`hog.other_method`) | text | Job, with `other` | `predator.predator_control_method.other.describe` | list |
| `fire_ant_control` | Nothing: the form has only its box, and the acres are the entry's | | | | |
| `cowbird_control`, `grackle_starling_sparrow_control` | How? (`bird_control.method`) | choices: `trapping`, `shooting`, `baiting`, `scare_tactics` | Job, first | `predator.bird_control_method.{trapping,shooting,baiting,scare_tactics}` | any |
| | Scare tactics used (`bird_control.scare_tactics`) | text | Job, with `scare_tactics` | `predator.bird_control_method.scare_tactics.describe` | list |
| `troughs_and_drinkers`, `well_windmill_overflow` | What did you do? (`water_work.work`) | choices: `waterer` (Put in, cleaned or fixed a trough or guzzler; fills no line, so the work has a true answer; added after QA's round 1), `new_well` (Drilled a well), `windmill`, `pump`, `pipeline` (Ran pipeline), `fencing` (Fenced a water source), `overflow` (Added an overflow), `trough` (Changed a trough for wildlife), `pipeline_change` (Changed pipeline) | Job, first | `water.watering_facilities.{new_well,windmill,pump,pipeline}`, `water.watering_facilities.modification{,.fencing,.overflow,.trough,.pipeline}` (the Modification box itself: any of the last four; its Pipeline box: "Changed pipeline") | any |
| | Well depth (`water_work.well_depth`); Gallons per minute (`water_work.well_flow`) | text; text | Job, with `new_well` | `water.watering_facilities.new_well.{depth,gallons_per_minute}` | list |
| | Pipe size (`water_work.pipe_size`); Pipe length (`water_work.pipe_length`) | text; text | Job, with `pipeline` | `water.watering_facilities.pipeline.{size,length}` | list |
| the two above and `water_source_checks` (asked nothing per job: a check is its date) | Which kinds of waterers do you have, and how many of each? | The form's ten kinds, each with its number, and Other | Year, first | `water.watering_facilities.{pvc_pipe,drum,small_game_guzzler,pipe_dripper,plastic_container,bowl_trough,big_game_guzzler,umbrella_guzzler,flying_saucer_guzzler,ranch_specialties_guzzler}{,.number}`, `water.watering_facilities.other{,.describe}` | One answer for the year |
| | Distance between water sources | The form's line | Year, more | `water.watering_facilities.distance` | One answer for the year |
| `marsh_wetland_development` | What kind of work? (`marsh.work`) | choices: `greentree_reservoirs`, `roost_pond`, `flooded_crops`, `artificial_wetlands`, `marsh_restoration`, `prairie_pothole`, `moist_soil_units` | Job, first | `water.marsh_wetland.{greentree_reservoirs,roost_pond,flooded_crops,artificial_wetlands,marsh_restoration,prairie_pothole,moist_soil_units}` | any |
| `spring_development` | What did you do? (`spring.work`) | choices: `fencing`, `diversion` (Water diversion or pipeline), `brush_removal`, `clean_out`, `other` | Job, first | `water.spring_development.{fencing,diversion,brush_removal,clean_out,other}` | any |
| | Other work (`spring.other`) | text | Job, with `other` | `water.spring_development.other.describe` | list |
| `pond_tank_improvements` | Nothing: TPWD's form has no item for it; it prints on a line of its own | | | | |
| `food_plots_warm_season`, `food_plots_cool_season` | What did you plant? (`food_plot.crops`) | text | Job, first | `food.food_plots.warm_season.crops` from warm-season entries, `food.food_plots.cool_season.crops` from cool-season ones | each: "Milo, cowpeas (2 acres, Apr 12)", one per planting (6.6) |
| | Total acres in food plots; Fenced?; Irrigated? | The form's lines (`size` has a rule already, 6.6) | Year, first | `food.food_plots.{fenced,irrigated}` | One answer for the year |
| | A native plant mix, annual or perennial, and what is in it | The form's lines | Year, more | `food.food_plots.{annual_native,perennial_native}{,.plants}` | One answer for the year |
| `feeders_and_minerals` | Nothing per job: filling feeders is the same every week | | | | |
| | What are the feeders for?; Which wildlife?; Feed; Kind of feeder; All year, or when? | The form's lines | Year, first | `food.feeders_minerals.{supplementation,harvesting,species,feed_type,feeder_type,year_round,when}` | One answer for the year |
| | Mineral, how it is put out, and at how many places | The form's lines | Year, more | `food.feeders_minerals.{mineral_type,mineral_dispensing,mineral_locations}` | One answer for the year |
| `tame_pasture_old_fields_cropland` | What did you do? (`tame_pasture.work`) | choices: `overseeding` (Overseeded legumes or small grains), `disturbance` (Disked, mowed or shredded), `no_till` | Job, first | `food.tame_pasture.{overseeding,disturbance,no_till}` | any |
| `forage_grazing_burning_reseeding` | What was the work? (`forage.work`) | choices: `grazing_management`, `prescribed_burning`, `range_enhancement` (Range reseeding) | Job, first | Places the entry in each chosen `food.<option>` item (6.5) | places |
| `tame_grass_transition` | What did you overseed with? (`transition.species`) | choices: `clover`, `peas`, `vetch`, `other` | Job, first | `food.transition_management.{overseed,clover,peas,vetch,other}` (the Overseed box: any option) | any |
| | Other species (`transition.other`) | text | Job, with `other` | `food.transition_management.other.describe` | list |
| `nest_boxes` | Nothing per job: the boxes cleaned or put up are the entry's amount | | | | |
| | Which birds are the boxes for?; How many cavity boxes, bat boxes and raptor poles? | The form's lines | Year, first | `shelter.nest_boxes.target_species`, `shelter.nest_boxes.{cavity,bat_boxes,raptor_poles}{,.number}` | One answer for the year (nest-boxes.md later proposes them from the map) |
| `brush_piles_slash` | What did you make? (`brush_piles.type`) | choices: `brush_piles`, `slash` (Left slash) | Job, first | `shelter.brush_piles.type{,.slash,.brush_piles}` (the Type box itself: any) | any |
| | About how many per acre? (`brush_piles.per_acre`) | number | Job, folded | `shelter.brush_piles.per_acre` | list |
| `fence_line_management` | What grows there? (`fence_line.plants`) | choices: `trees`, `shrubs`, `forbs`, `grasses` | Job, first | `shelter.fence_line.{trees,shrubs,forbs,grasses}` | any |
| | First-time planting? (`fence_line.initial`) | yesNo | Job, folded | `shelter.fence_line.initial_establishment` | yes wins |
| `hay_meadow_pasture_cover` | What did you do? (`hay_meadow.work`) | choices: `deferred_mowing` (Put off mowing), `mowing`, `no_till`, `roadside`, `terraces`, `field_borders`, `shelterbelts`, `crp_lands` | Job, first | `shelter.hay_meadow.{deferred_mowing,mowing,no_till,roadside,terraces,field_borders,shelterbelts,crp_lands}` | any |
| | When was mowing put off? (`hay_meadow.period`) | text | Job, with `deferred_mowing` | `shelter.hay_meadow.deferred_mowing.period` | list |
| | Not asked: the entry's acres | | From the entry | `shelter.hay_meadow.mowing.acres` | The acres of the entries with `mowing`, added |
| | Kind of plants (`hay_meadow.vegetation`); Species and percent of the mix (`hay_meadow.mixture`) | choices: `annual`, `perennial`; text | Job, folded | `shelter.hay_meadow.{annual,perennial,mixture}` | any; list |
| `half_cutting` | How many half-cuts? (`half_cutting.cuts`) | number | Job, first | `shelter.half_cutting.half_cuts` | sum |
| `woody_cover_planting` | What did you plant? (`woody.species`) | text | Job, first | `shelter.woody_plant.species` | list |
| | Pattern (`woody.pattern`); Spacing (`woody.spacing`) | choice: `block`, `mosaic`, `strips`; text | Job, folded | `shelter.woody_plant.{block,mosaic,strips,spacing}` | any; list |
| | Strip width (`woody.strip_width`) | text | Job, with `strips` | `shelter.woody_plant.strips.width` | list |
| `snags` | Tree species (`snags.species`) | text | Job, first | `shelter.snags.species` | list |
| | Size (`snags.size`); About how many per acre? (`snags.per_acre`) | text; number | Job, folded | `shelter.snags.{size,per_acre}` | list |
| `spotlight_counts` | Nothing more: the count's own form fills every line (census.md) | | | | |
| `incidental_observations` | Nothing more: the observation's form fills the item | | | | |
| | What "Other" was, under "Observations from" | The form's line | Year, more | `census.incidental.other.describe` | One answer for the year; the observation form stores no words for "Other" |
| `stand_counts` | How many stands? | The form's line | Year, first | `census.stand_counts.stands` | One answer for the year |
| `aerial_counts` | Aircraft (`aerial.aircraft`) | choice: `helicopter`, `fixed_wing` | Job, first | `census.aerial.{helicopter,fixed_wing}` | any |
| | How much of the property was flown? (`aerial.area`) | choice: `total` (All of it), `half`, `other` | Job, first | `census.aerial.{total,half,other}` | any |
| | Percent flown (`aerial.percent`) | text | Job, with `other` | `census.aerial.other.percent` | list |
| `track_scent_stations` | What were you tracking? (`tracks.animals`) | choices: `predators`, `furbearers`, `deer`, `other` | Job, first | `census.track_counts.{predators,furbearers,deer,other}` | any |
| | Other animals (`tracks.other`) | text | Job, with `other` | `census.track_counts.other.describe` | list |
| `daylight_herd_composition` | Which animals were you counting? (`daylight.species`) | choices: `deer`, `turkey`, `dove`, `quail`, `other` | Job, first | `census.daylight_counts.{deer,turkey,dove,quail,other}` | any |
| | Other animals (`daylight.other`) | text | Job, with `other` | `census.daylight_counts.other.describe` | list |
| `harvest_records` | Nothing more: the harvest record fills every line | | | | |
| `browse_surveys` | Nothing: the form has only its box and "Additional Information" | | | | |
| `nongame_species_surveys` | Which wildlife? (`nongame.kind`) | choices: `nongame` (Nongame wildlife), `protected_species` (Endangered, threatened or protected) | Job, first | Places the entry in `census.nongame`, `census.protected_species` or both (6.5) | places |
| | Method (`nongame.method`) | text | Job, first | `census.{nongame,protected_species}.method_dates`, in the items the entry is placed in | each: "Point count (May 3)", one per survey |
| `camera_survey` | Nothing per job: "Remote detection (i.e., cameras)" is ticked by the work | | | | |
| | The item's other count methods (Hahn line, roost counts and the rest) | The form's boxes | Year, more | `census.miscellaneous.{hahn_line,roost,booming_ground,time_area,songbird,quail_call,point_counts,small_mammal_traps,drift_fences,bat_departures,dove_call,chachalaca,turkey_hen,waterfowl,alligator,other,other.describe}` | One answer for the year. They are other counts than cameras; a count of that kind is a practice in the plan's own words and prints on its own line |
| No practice | Are you a member of a wildlife property association, and its name | The form's lines | Review | `part3.{member,association_name}` | One answer for the year. Not about any work; it copies forward |
| No practice | The date beside the signature | | Not ours | `certification.date` | Left blank for ink (S06-6 AC10) |
<!-- table:end -->

**By count.** Of the 281 fields with no rule today: 205 are filled from 91
per-job questions (41 asked first, never more than 3 for one practice; 17
folded; 33 that appear with an option), 47 are year lines asked first, 26
are year lines under "All of TPWD's lines", 2 are left to the review (Part
III) and 1 is not the app's (the certification's date). Fourteen practices
are asked nothing per job, each with its reason in the table.

**The two biggest items.**

- *Watering facilities (36 fields).* A job is asked one question, "What
  did you do?" (eight boxes), and up to four follow-ups (well depth and
  flow, pipe size and length): 13 fields. The ten kinds of waterer with
  their numbers are what the property has, not what one job did, so they
  are year lines asked first (22 fields); the distance between sources is
  a year line under "more". A monthly water check is asked nothing.
- *Brush management (20 fields).* One question first, "How was the brush
  cleared?" (ten boxes), with a text for "other" and two for herbicide;
  "Pattern" and its strip sizes are folded. All 20 are a job's facts.

**How the table was checked.** A script read the table above from this
file, expanded each `{a,b}`, and compared the result with
`app/assets/forms/pwd_888.json` and `app/assets/catalog/practices.json`.
It passed with: every one of the 281 no-rule fields in exactly one group
(job 205, year first 47, year more 26, review 2, not ours 1); no key that
the form doesn't have; no field that already has a rule; all 51 catalog
keys present; 91 detail keys, each defined once. Two deliberate breaks
(a row removed; `size` added to a year line) each made it fail. The script
is not in the repository; S10-3's cross-file test (section 9) is the
lasting form of this check.

## 6. The design

### 6.1 Where a detail is stored (schema v8)

**By kind of fact.**

| Fact | Example | Stored |
| --- | --- | --- |
| Of one job | What was planted; how the brush was cleared; which animals | `entry_details`, with the entry |
| Of the year's standing setup | Fenced; kind of feeder; grazing system; kinds of waterer | `report_answers`, as today (D50), whichever screen asks |

No fact is stored in both, and nothing worked out from details is stored
(D7, D51).

**`entry_details`** (shared; common columns):

| Column | Type | Role (D5) | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | `entryDetailId(logEntryId, detailKey)`: `derivedId(['entry_details', logEntryId, detailKey])` (D1). Two phones that answer one question of one entry make one row |
| `property_id` | text, references `properties` | set once | The entry's (D14) |
| `log_entry_id` | text, references `log_entries` | set once | |
| `detail_key` | text | set once | `<set>.<question>`, such as `food_plot.crops` (6.2). CHECK: not blank. No list CHECK (D17) |
| `value` | text, nullable | shared | The answer. Null: not answered. No CHECK |

- Indexes on `log_entry_id` and `property_id`. No UNIQUE (D8). No merge
  groups: `value` is the one field that changes.
- History: `historyColumns: {'value'}` (LOG-9, SYN-4).
- The app never deletes a row; clearing an answer writes null (D27). A
  deleted entry gives its details its `deleted_at`, and a restore clears
  it on the rows that share it (D3), in `EntryService.softDelete` and
  `restore` beside photos and surveys (`entry_service.dart:158-185`).
- The migration creates one table and two indexes. It moves no data.

**What `value` holds** (a wire format once v0.8.0 ships, D6):

| Kind | `value` |
| --- | --- |
| `text` | The text, trimmed, 1 to 200 user-perceived characters |
| `number` | A plain decimal with a point, no unit: `2.5` |
| `yesNo` | `yes` or `no` |
| `choice` | One option's key |
| `choices` | A JSON list of option keys in one written form: sorted, each once, never empty (`["shooting","trapping"]`), as `nest_box_checks.actions` is planned |

An empty answer is written as null. A key, a kind or an option this build
doesn't know is kept, read as not answered and never rewritten; a Save
that changes one option of a `choices` answer writes the stored list with
that one changed (D16).

**Writing.** `EntryDetailRepository.applyChanges(entryId, changes)` through
`RowWriter`, called inside `EntryService.add` and `update` and
`CensusService`'s saves, in the entry's transaction. The form gives what
it opened with beside what it has now, and only answers that differ are
written (D41). A change to details alone leaves the entry's `updated_at`
as it was, as a change of links or photos does (Q71).

**The registry** gains `entry_details` (shared, its own property column)
with these rules: the id is the derived one; `property_id` is the entry's;
a live detail whose entry is deleted takes the entry's `deleted_at`. Add
it to `wire_names_test.dart`.

**Rejected.** A JSON column on `log_entries` is also a schema change, and
makes all of an entry's answers one merge field with one history line. A
row per option of a `choices` answer merges finer than anyone needs and
triples the rows.

**For the main session.** `sprint-09.md`'s "Out of scope" parks a typed
count word for hand-entered practices "with schema v8". If the owner
wants it, it is one nullable column that can join this migration; it is
not designed here.

### 6.2 What defines the questions

**Data defines them; code knows only kinds and rules.** A new bundled
file, `app/assets/catalog/work_details.json`, read by a parser in
`core/catalog/` into a pure model in `core/domain/details/` (D10, D13).

```json
{
  "format": 1,
  "version": 1,
  "updated": "2026-12-22",
  "form": "pwd888",
  "sets": [
    {
      "key": "brush",
      "catalogKeys": ["brush_management"],
      "questions": [
        { "key": "method", "kind": "choices", "ask": "first",
          "label": "How was the brush cleared?",
          "options": [
            { "key": "dozer", "label": "Dozer" },
            { "key": "chemical", "label": "Herbicide" }
          ] },
        { "key": "herbicide", "kind": "text", "label": "Herbicide",
          "showWhen": { "question": "method", "options": ["chemical"] } }
      ]
    },
    {
      "key": "food_plot",
      "catalogKeys": ["food_plots_warm_season", "food_plots_cool_season"],
      "about": "your food plots",
      "questions": [
        { "key": "crops", "kind": "text", "ask": "first",
          "label": "What did you plant?", "hint": "Milo, cowpeas" }
      ],
      "yearFirst": [
        { "label": "Total acres in food plots", "fields": ["food.food_plots.size"] },
        { "fields": ["food.food_plots.fenced"] },
        { "fields": ["food.food_plots.irrigated"] }
      ]
    }
  ]
}
```

- **Keys.** A set's key and a question's key are lowercase words
  (`^[a-z][a-z0-9_]*$`); the stored `detail_key` is the two joined with a
  dot. Set, question and option keys are never renamed, reused or given a
  new meaning (D6). A later `version` only adds.
- **A set** names the catalog practices it is asked for. A catalog key is
  in at most one set. Which set an entry is asked is its practice's
  `catalogKey`, as `censusFormFor` already chooses a census form
  (`census_kinds.dart:38`). Stored details are read by their key, whatever
  the entry's practice is today.
- **A question** has a `kind`, a `label`, `ask` (`first` or `more`; absent
  with `showWhen`), an optional `hint`, its `options`, and an optional
  `showWhen` naming one question of the same set and the options (or `yes`
  or `no`) that reveal it. An answer whose `showWhen` no longer holds is
  not read, and the form clears it on Save.
- **`yearFirst`** lists the form's fields the "About" screen shows first,
  in groups, with a plain label where TPWD's own isn't one. They are field
  keys of the form named by `form`. Every other no-rule field of the
  practice's items is under "All of TPWD's lines" with no entry in the
  file. `about` gives the row its words.
- **Reading (D16).** An unknown property is ignored. A question of an
  unknown kind is not asked. A file that fails its checks is not used and
  the bundled one stands (D13).
- **Tests on the bundled file:** keys unique and well formed; every
  catalog key exists and is in one set; at most three `first` questions a
  set; every `showWhen` and every `yearFirst` key resolves; section 5's
  table holds (S10-3).

**A revised form.** Detail keys don't name the form. A new revision of the
PWD-888, or another form, maps the same answers with its own fill rules.
Only `yearFirst` names form fields, and a key this build's form lacks is
skipped.

### 6.3 How answers reach the form: form file version 3

New fill rules, named in `pwd_888.json` as census's are (D65). Names and
parameters are permanent once shipped. An older build fills nothing for a
rule it doesn't know, which is why each is a new name and not a new
parameter on an old rule.

| `rule` | Parameters | Gives |
| --- | --- | --- |
| `detailChecked` | `details` (keys), `options`? | Checked when an entry in scope chose one of the options in one of the details; with no `options`, when one has an answer at all (a box whose line has text) |
| `detailText` | `details` | "list" |
| `detailChoice` | `detail` | "yes wins", as the choice's `yes` or `no` |
| `detailSum` | `detail` | "sum", as a plain number |
| `detailEach` | `detail`, `with` (`amount`, `date`) | "each": "Milo, cowpeas (2 acres, Apr 12)"; entries without the answer are left out |
| `amountWhere` | `unit` | The amounts of the entries in scope, added (used with `when`) |
| `largestAmount` | `unit` | The largest of the item's practices' year totals (6.6) |

Every `detail…` rule and `amountWhere` also takes:

- `catalogKeys`?: the scope is these practices' work, even in an item that
  lists no practice (the two "Method of control" items). Without it the
  scope is the item's work (6.5).
- `when`? (`detail`, `options`): only entries whose answer has one of the
  options (the fence's miles by technique; mowed acres).

Also in version 3:

- `placeBy` (`detail`, `option`) on each candidate item (6.5).
- `workSummary` over several practices gives one sentence per practice
  with work, led by the practice's description as the plan has it, then
  "See Work by activity." once. One practice reads as today (F2).
- `food.food_plots.size`: `largestAmount`, and `carry` (6.6).
- Each of the 205 fields a job fills loses `carry` (F6). (O90: all in
  version 3; S10-10's placing is part of v0.8.0.)

"In scope" always means the entries `classifyEntries` counts toward the
year's practices or its retired ones, as for every rule today
(`form_values.dart:369-390`).

### 6.4 Several entries, one line

- **Order.** The year's answer, when a person wrote one on the review,
  wins (D50). Else the rule's value from the entries. Else blank. The
  review shows "You wrote this" with the app's value beside it and "Use
  the app's value", as it does today.
- **Entries that disagree are both true.** One job used a dozer and
  another a chainsaw: both boxes. Two seed mixes: both listed. Fertilized
  on one job and not another: Yes. Nothing is dropped and nothing is
  picked by date.
- **The same ground worked twice.** Across practices, amounts are never
  added (F2). Within a practice they add, on the form as on Home: disking
  2 acres and then planting them is 4 acres of work. Where the form asks
  for the size of something that stands (food plots), the line is a year's
  answer that, once given, no longer follows the log (6.6). A switch
  "same ground as an earlier entry" was weighed and left out: it would
  change Home's progress too, and the storage lets it be added later as
  one question and one rule.
- **Retired practices** with work in the year are asked and fill as any
  other, since their catalog key is known.
- **Practices in the plan's own words** (no catalog key) and **unplanned
  work** have no set, so nothing is asked. They print as today: a line of
  their own, or nothing (O64). Tying such a practice to a catalog entry
  later needs no change here.
- **Two phones, one entry, one question:** the later stamp wins the row
  and history keeps the other (SYN-4). Different questions of one entry
  are different rows and both survive.

### 6.5 Practices that fit several items

Four questions place work: `predator.species`, `riparian.where`,
`forage.work` and `nongame.kind`. Each candidate item names its option in
`placeBy`.

- An entry whose answer names an item is filled into that item, and into
  each item it names. That item's box, summary and other rules read only
  the entries placed in it.
- An entry that doesn't say (and a done mark) follows the practice's
  `item_for` answers, as today.
- **"May belong here" stays only for work that has neither.** It, and the
  practice's own line, show while the practice has such work; "Put it
  here" still writes `item_for`. So Log work's question replaces the
  review's choice for every entry that answers it, and the review's
  choice remains for work that doesn't say.
- An `item_for` answer of `no` reads as no answer, as today, so an
  entry's own answer is not overridden by it. To leave a box unticked a
  person clears the item's own box on the review, which wins (D50).
- Nothing is counted twice: no candidate item has an amount or a date
  rule (`reports.md` 6.6), and `nongame.method` prints in each item the
  entry is placed in.

In code this is F3: `_itemPractices` becomes the item's work as
(practice, entries).

### 6.6 What the food plot item prints

For the owner's 2026 (2 acres of warm-season crops on April 12, the same
2 acres in cool-season crops on October 3; dates here are examples):

| Line | Before details are added | After |
| --- | --- | --- |
| Food plots (box) | Checked | Checked |
| Size: | `2` | `2` |
| Fenced: / Irrigated: | Neither box; marked "Missing" on the review | As answered |
| Warm season annual crops: | Checked; blank; "Missing" | Checked; `Milo, cowpeas (2 acres, Apr 12)` |
| Cool season annual crops: | Checked; blank; "Missing" | Checked; `Wheat, oats, clover (2 acres, Oct 3)` |
| Annual and perennial native mixes | Unchecked | Unchecked unless answered |
| Additional Information: | `Warm-season food plots: 1 entry, 2 acres, Apr 12, 2026. Cool-season food plots: 1 entry, 2 acres, Oct 3, 2026. See Work by activity.` | The same |

- **"Size:"** is the year's answer to "Total acres in food plots" when
  there is one; it copies forward. Without one it is `largestAmount`: the
  larger of the two seasons' logged acres. The blank holds about nine
  characters, so it carries a number and nothing else. The app can't know
  whether two seasons, or two entries, were the same ground; the seasons'
  lines say what each planting was, and one typed answer settles the
  size for good (Q292).
- **A season's line** is one phrase per planting: what was planted, then
  its acres and date in brackets, joined with "; ". An entry that doesn't
  say what was planted (disking, mowing) is left out. When no entry says,
  the line is blank and the review marks it. The year isn't repeated; a
  range reads "Apr 12 to Apr 14". The blank is 206 pt (about 37
  characters at 11 pt). The two examples measure 154 and 173 pt in the
  bundled Liberation Sans, so each fits on one line; a longer line wraps
  and the row grows, as any long answer does (O62).
- **A native mix** is rare enough to stay a year line. A person who plants
  one under a season's practice and types it as the crop sees it on that
  season's line, and can move it on the review.

### 6.7 What the person sees

The plain Log work form, top to bottom:

```
Warm-season food plots                 the practice, as today
Date            [ Apr 12, 2026 ]
Took more than one day?
Acres           [ 2 ]
  Same as Apr 20, 2025? Milo           [ Use these ]      (S10-8)
What did you plant?  [ Milo, cowpeas ]                    first
Notes
Photos
About your food plots in 2026 · 1 of 3 answered  ›        (S10-7)
More details  ⌄
    folded questions, then hours, cost, who did it,
    location on map, receipts
```

- **First** questions sit under the amount: at most three, plus any that
  an option reveals, which appear directly under their question.
  **Folded** ones lead "More details", which opens when one of them has a
  value or an error, as it does for its other fields
  (`entry_form_screen.dart:1978`).
- **By kind:** `choices` and `choice` are chips with 48 dp targets, up to
  six options; with more, one row that opens a checklist sheet ("How was
  the brush cleared? · Dozer, Herbicide"). `yesNo` is two chips. `text`
  and `number` are fields.
- **Nothing is required and nothing here blocks Save** except a value's
  own shape (6.10). A practice with no set shows the form exactly as
  v0.7.3 does. LOG-1's four taps are untouched.
- **Last time's answers** are offered, never filled in unasked: one line
  above the first question, from the latest earlier entry of the same
  practice that has any answer, shown while this entry has none. "Use
  these" fills every question from it. LOG-4's one-tap repeat can copy
  details by the same function.
- **Standing facts** are one row, shown when the practice's set has
  `yearFirst`. It opens the item's editor for the entry's year (the route
  that exists, `AppRoutes.reportItem`; a route, so D10 holds), with the
  `yearFirst` lines at the top and the rest under "All of TPWD's lines".
  It saves on its own Save, as the year's answers, whatever happens to
  the entry form under it. When the year has no answer for the item and
  an earlier year has, it offers "Use 2025's answers" (the existing
  service, limited to the item's fields).
- **Census forms** get the same two places through `CensusFormSlots`: a
  `details` slot after the part's own fields, and folded questions first
  in its "More details".
- **Edit entry** shows the same questions with their stored answers. The
  questions are part of the form's inputs for the discard question (D42).

### 6.8 Work already logged, and the review

- **The review marks what is missing.** In an item with work in the year,
  a line shows with the amber "Missing" mark (Part I's, `missingLabel`)
  when it is empty and is either filled by a question asked first for a
  practice that has work, or is a `yearFirst` line. A group of boxes is
  missing when none is ticked. Lines asked "folded" or "more" stay
  hidden while empty, as today.
- **One line of advice** under "Before you build", never a block (D55):
  "Work you logged is missing details on 6 lines of the form." with "Add
  details".
- **"Add details"** lists the year's entries that have a first question
  with no answer, by practice ("Apr 12 · Warm-season food plots · 2
  acres · What did you plant?"). A row opens Edit entry. Year lines open
  the item's editor. The list shrinks as answers are saved.
- **The quickest way through 2026:** open the 2026 report, tap "Add
  details", answer each listed entry (after the first of a practice, "Use
  these" fills the next), then tap each "Missing" year line. For the food
  plots that is two entries and three year lines. Nothing is migrated and
  nothing built before is changed; a report built again prints the new
  lines.
- A person who prefers to type a line once on the review still can: the
  year's answer wins (6.4). It won't copy to 2027 (F6).

### 6.9 Where details also show

| Place | What shows | Notes |
| --- | --- | --- |
| Entry screen | "Details": each answered question as its label and answer, in the file's order | An answer this build can't read: one line, "1 answer from a newer version of the app" |
| Work by activity (PDF) | Under the entry's line: "What did you plant?: Milo, cowpeas. How?: Trapping, shooting." | A block of its own, never a table cell (D53) |
| Entries CSV | One column, `Details`, added after `Entry ID` (D54: only at the end): the same text | For reading, not parsing; its wording is not a wire format |
| Backup | The table is in the database file | Schema 8 in the manifest; an older app refuses it as newer (D56). Nothing to build |
| History | A changed answer is a `changes` row of the detail | |
| The review | 6.8 | |

### 6.10 What blocks and what advises (NFR-15)

**Blocks** (form and repository, D11; `WriteRefused` `invalid`, D45): a
text over 200 characters; a number that isn't one, is below 0 or above
1,000,000,000; a `yesNo`, `choice` or `choices` value that isn't of its
shape; a detail key that isn't well formed. A row from another phone
skips these (D11) and is read tolerantly (6.1).

**Advises, and never stops a save or a build:** details missing for
logged work (6.8). An unanswered question is never an error on Log work.

### 6.11 Sync, and later features

| Rule | `entry_details` |
| --- | --- |
| D1 | UUID v5 from the entry and the key |
| D3 | Deleted and restored with its entry |
| D5, D41 | One write path; a Save writes only answers that changed |
| D6 | The table, its columns, detail keys, option keys and what a value holds are permanent |
| D8, D63 | Only "the key isn't blank". No number columns |
| D14 | `property_id` |
| D16, D17 | Unknown keys, kinds and options are kept and never rewritten |

For the sync pass: one repair ("a live detail whose entry is deleted
takes its `deleted_at`"), no merge group, and nothing else in `sync.md`
changes. For nest boxes: `nest-boxes.md` 5.3's rule "an entry has at most
one kind of detail" is about surveys, harvests and box checks; an entry of
any kind may also have `entry_details` rows.

| Later feature | Effect |
| --- | --- |
| Plan versions (PLN-*) | None: details hang off the entry, and `practiceKey` is stable |
| Photos, documents (PHO-*) | None |
| Map (MAP-*) | Food plot areas, nest boxes and water sources on the year's map can later propose "Size:", the box counts and the kinds of waterer, each as a fill rule (a data change), as `featureCount` proposes feeders |
| Reminders (SCH-*), LOG-4 | A one-tap repeat copies the last entry's details |
| LOG-13 | TPWD's minimum intensity can read details |
| Another form, or a revised PWD-888 | New fill rules over the same answers (6.2) |
| Play Store (NFR-*) | None |

## 7. Decisions (accepted, O90)

| # | Decision | Consequences |
| --- | --- | --- |
| D84 | A fact of one job is stored with its entry: rows of `entry_details`, one per entry and question, with a UUID v5 id from the two. `value` is the one field that changes; null means not answered. Keys are permanent and have no list CHECK. A fact of the year's standing setup is the year's answer (D50), whichever screen asks it. No fact is stored in both, and nothing worked out from details is stored. (F1; D1, D7, D17, D51, D57) | A re-dated, deleted or restored entry takes its facts with it. Two phones' answers to different questions both survive. The Entry screen and the exports have the evidence |
| D85 | What Log work asks is a bundled data file: sets of questions by catalog key, each question with a permanent key, a kind, permanent option keys and where it is asked. How answers reach a form is that form's fill rules. Code knows kinds and rules, never a practice. A key, kind, option or rule a build doesn't know is kept, not asked or filled, and never rewritten. (6.2, 6.3; D13, D16, D65) | A new question, practice or form revision is a data change. An older phone can't spoil a newer one's answers |
| D86 | Several entries make one line by the rule's own way, and none loses an entry: boxes when any says so, texts listed once each, Yes over No, numbers added only where the rule says. The year's answer wins over what entries say. Amounts are never added across practices. A field a job's answer fills is a year's fact and does not copy forward. (F2, F6; 6.4) | No "Size: 4". A form can't print last year's job. The review's answer is always the last word |
| D87 | Which item an entry's work prints in is the entry's answer first, then the practice's `item_for` answers for work that doesn't say. "May belong here" shows only for work with neither. (F3; 6.5; amends D50's amendment of 2026-12-12) | A trapping job that names coyotes ticks Coyotes with no step on the review. Work logged earlier is placed as before |
| D88 | NFR-15 for details. Every question is optional. Only a value's own shape blocks. Details missing for logged work are advice on the review, with a way to each entry, and never an error on Log work or a stop to a build. Last time's answers are offered and never filled in unasked. (6.7, 6.8, 6.10) | Logging stays as quick as today. Nothing a person didn't say is stored as theirs |

## 8. For the owner

Answered on 2026-12-22 (O90): all as recommended, with S10-10 moved into
v0.8.0. D84 to D88 are accepted. `docs/backlog/sprint-10.md` holds the
stories as built; where it and section 9 differ, it wins.

| # | Question | Recommendation |
| --- | --- | --- |
| Q291 | Accept D84 to D88? They include a database change (schema v8) in Sprint 10, where I had said there might be none. Nest boxes and sync, which each planned to be v8, become v9 and v10. | Yes. Without the new table, what you planted can't stay with its entry (F1). The change adds one table and moves none of your data. |
| Q292 | What should "Size:" print for food plots when you haven't typed it: (a) the larger of the two seasons' logged acres ("2" for 2026), (b) nothing, marked "Missing" until you answer, or (c) the acres of the food plot areas drawn on the map? And should each season's line read "Milo, cowpeas (2 acres, Apr 12)"? | (a) now; (c) can be added later as data. Yes to the line. Type the size once on "About your food plots" and it is kept every year. |
| Q293 | Lines that a job fills (what was planted, how brush was cleared, methods of control: 205 of the form's lines) would stop copying from last year's report. Log work offers "Same as last time?" instead. Lines about your setup (fenced, feeders, grazing system, kinds of waterer) still copy. | Yes. Otherwise 2027's form can print 2026's crops. |
| Q294 | Ship in two steps: v0.8.0 with the questions on Log work, the form filled from them, and "Add details" for 2026's entries; then v0.8.1 with "About …" on Log work, "Same as last time?", details in the PDF's Work by activity and the CSV, and Log work's "which animals" replacing "may belong here"? | Yes. v0.8.0 alone completes the 2026 form; in it, setup lines are filled on the review, where "Missing" now points at them. Until v0.8.1, riparian and wetland work, forage work and nongame surveys are asked nothing and keep "may belong here", and predator work is asked how but not which animals; if your plan has one of them, S10-10 can move into v0.8.0. |

## 9. Proposed stories (Sprint 10)

One schema change (v8, D9), in S10-1. Sizes: S, M, L. "§" is this file's
section.

**v0.8.0**

| Story | Size | Reads | Acceptance, in outline |
| --- | --- | --- | --- |
| S10-1 Schema v8: an entry's details | M | §6.1, 6.10, 6.11; D84 | [unit] The table, indexes and CHECK as 6.1; the v7 to v8 step creates them and moves nothing, with the interruption tests (D9). [unit] `entryDetailId`; the registry entry and its rules; `wire_names_test`. [unit] `applyChanges` writes only answers that differ, null for a cleared one, and refuses 6.10's shapes. [unit] Deleting and restoring an entry takes and returns its details, in `EntryService` and for census entries. [unit] An unknown key or value is kept through a Save |
| S10-2 The questions file | M | §5, 6.2; D85 | [unit] `work_details.json` version 1 holds §5's "Job" rows, 79 questions, and every `yearFirst`. It leaves out the sets `riparian`, `forage` and `nongame` and the question `predator.species` (12 questions), which need S10-10's placing. [unit] The parser and the file's tests of 6.2. [unit] Pure functions: the set for a catalog key; which questions show for given answers; an answer's text for display |
| S10-3 The form worked out from details | L | §4 F2, F3; 6.3 to 6.6; D86 | [unit] Form file version 3: the rules and parameters of 6.3; `carry` as F6; `size` as 6.6. [unit] Each rule, with entries that agree, disagree and are absent; `when` and `catalogKeys`. [unit] `workSummary` per practice. [unit] The food plot item prints 6.6's two columns exactly, each example line on one line of its blank. [unit] Cross-file: every rule's detail and option exists; every question fills something; every form field has a rule, or is in an item that lists a practice, or is one of `part3.member`, `part3.association_name`, `certification.date`. [unit] S06-6 AC7's sum across practices is withdrawn (O89); an item's work is (practice, entries) |
| S10-4 Log work asks | L | §6.7, 6.10; D88 | [widget] First questions under the amount, folded ones leading "More details", revealed ones under their option; by kind as 6.7; on the plain form and each census form; on Edit entry with stored answers. [widget] A practice with no set shows the form as v0.7.3. [widget] Save with every question empty writes no detail row; a hidden answer is cleared. [widget] Back with a changed answer asks (D42). [unit] Saved in the entry's transaction |
| S10-5 Details on the Entry screen | S | §6.9 | [widget] The "Details" block; the line for answers this build can't read; nothing for an entry with none |
| S10-6 The review marks what is missing | M | §4 F4, F5; 6.8; D88 | [unit] Which lines are "Missing" (6.8). [widget] The mark, the advice line and "Add details"; the list opens Edit entry and shrinks. [unit] "Start from last year" is offered while it would copy an answer (S06-9 AC4 changes). [manual] The owner's 2026 food plots, start to built PDF |

**v0.8.1**

| Story | Size | Reads | Acceptance, in outline |
| --- | --- | --- | --- |
| S10-7 "About …" on Log work | M | §6.7 | [widget] The row and its count; the item's editor with `yearFirst` on top and "All of TPWD's lines"; "Use 2025's answers" for one item; saving it leaves the entry form as it was |
| S10-8 "Same as last time?" | S | §6.7; D88 | [unit] Which entry is "last time". [widget] Offered only while the entry has no answer; "Use these" fills and opens the fold when it must; never filled unasked |
| S10-9 Details in Work by activity and the CSV | M | §6.9 | [unit] The PDF block crosses a page (D53). [unit] The `Details` column is last; CSV escaping holds (D54) |
| S10-10 An entry's answer places its work | M | §6.5; D87 | [unit] `work_details.json` version 2 adds the 12 questions S10-2 left out; form file version 4 adds `placeBy` and the riparian, wetland and nongame rules. [unit] An entry is filled into each item it names; unplaced work follows `item_for`; "may belong here" and the own line show only for work with neither. [widget] The review after a trapping entry that names two animals |

**Changes to existing criteria** (for the analyst): S06-6 AC7 (no sum
across practices; `largestAmount`), S06-6 AC2 and "Texts and labels"
(`workSummary` per practice), S06-6 AC8 (one more line of advice),
S06-8 AC2 ("Missing" in Part IV), S06-9 AC4 (when "Start from last
year" is offered), S06-6 AC6 (placing, with S10-10). The texts in 6.7 and 6.8 are proposals for the analyst's
"Texts and labels".

## 10. Left for later, and not recommended

- **A "same ground as an earlier entry" switch** (6.4): only if summed
  acres within one practice prove a problem in use.
- **"Size:" and the box and waterer counts from the map** (6.11): data
  changes once wanted (Q292 c).
- **A kind for unplanned work and for practices in the plan's own words,**
  so they are asked too: needs a way to tie them to a catalog entry.
- **Census's own gaps:** words for "Other" under "Observations from";
  methods as keys so Miscellaneous Counts' sixteen boxes fill themselves
  (D59); the twenty census fields with both a rule and `carry` (F6).
- **Not recommended:** asking the watering item's ten kinds, or the
  feeders' lines, on every entry. They describe what stands, and a weekly
  job would answer them fifty times.
