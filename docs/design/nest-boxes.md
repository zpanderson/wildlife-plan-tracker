# Nest box checks and the species list: design

Written by the architect on 2026-12-20, at `sprint-08`'s commit `7ce214f`
(v0.7.0 released; schema v7). Line numbers are that commit's. It answers two
things the owner raised after testing v0.7.0: the species list has no
bluebirds, and there is no plain way to record a walk of the nest boxes.

## 1. For the owner

### 1.1 Verdict

The foundations hold. Nest box checks fit what v0.7.0 built without changing
any of it: a walk of the boxes is one ordinary "Log work" entry, the boxes are
the map's nest boxes, and what was found in each box is one new small table.
Nothing stored is renamed, and the design works with sync as designed. Two
things must **not** be done the easy way, because both would be expensive to
undo: eggs and young must not be squeezed into the existing counts table
(an older phone would add eggs to birds), and the check must not hang off the
census survey row (it would then be barred from your shelter practice). The
species list needs 17 additions; that is a data change with no migration.

### 1.2 The species list

TPWD's own tables of "minimum requirements for supplemental shelter" name
the species people put boxes up for. None is in the app's list today. Add
these 17 (section 4 has the exact entries and sources):

| For | Species to add |
| --- | --- |
| Songbird boxes | Eastern bluebird, Carolina chickadee, Tufted titmouse, Black-crested titmouse, Carolina wren, Bewick's wren, Great crested flycatcher, Ash-throated flycatcher |
| Martin houses | Purple martin |
| Duck boxes | Wood duck, Black-bellied whistling duck |
| Owl and kestrel boxes | Eastern screech-owl, Barn owl, American kestrel |
| Bat houses | Bats |
| The two birds that take over boxes | House sparrow, European starling |

The six species a new property shows first stay as you chose them (O81). A
nest box screen shows box species first instead, so you never dig for
"Eastern bluebird" under "More species".

### 1.3 A nest box check, as you would use it

From the map, tap a box and "Check this box"; or Log work, "Nest box checks",
"Check boxes". One box at a time, large buttons:

```
Box 7 · for Eastern bluebird                      3 of 12
Last check Mar 14: Eastern bluebird · 4 eggs

What's in it?
[Empty] [Nest] [Eggs] [Young] [Fledged] [Failed] [Roosting]

Whose?
[Eastern bluebird] [Carolina chickadee] [House sparrow] [Not sure] [Other]

Eggs  [-] 4 [+]        Young  [-] 0 [+]

Done here (optional)
[Cleaned out] [Removed nest] [Repaired] [Removed wasps or ants]

Note                                   [Skip]  [Save and next]
```

An empty box is two taps: "Empty", "Save and next". Each box is saved as you
leave it, so a dead battery loses nothing. The box says whether its occupant
is the species the box is for, another native bird, or a house sparrow or
starling. At the end you have one entry: "Nest box check · 12 boxes · 5 in
use · 1 house sparrow".

Over the season the app works out, per box and for the property: boxes
checked, boxes used and by which species, nests, eggs, young, young fledged
(an estimate, and it says so), and boxes with house sparrows or starlings.
The year's report gets a "Nest boxes" section, and the PWD-888's nest box and
nongame census items are filled from it.

### 1.4 Which activity it counts toward

**The practice you log it under decides, and one walk counts toward one
activity.**

- **Putting up, cleaning and repairing boxes is Supplemental shelter.** TPWD:
  "NEST BOXES, BAT BOXES. The installation of artificial boxes or cavities to
  provide nesting or denning habitat for selected species."
- **Recording what uses them is Census**, under TPWD's item "Census and
  monitoring of nongame wildlife species": "Regular, periodic counts of
  nongame wildlife species used to enhance management". The census text also
  says: "Results of annual surveys should be recorded on appropriate forms as
  evidence of completion of this practice." TPWD's guidelines do not name
  nest box checks as a census method; they fit that item's words, and the
  plan form has a blank for it ("Method and dates:"). Whether your appraisal
  district accepts them as your census activity is the district's call and
  your plan's. The app records the evidence either way.
- **The 3-of-7 rule counts activities with a completed practice in your
  plan.** If your plan has a census practice for the boxes, log the season's
  checks there and the winter clean-out under the shelter practice: two
  activities, from two kinds of work at two times of year. If your plan has
  only the shelter practice, log the checks there; they then show as shelter
  work and census stays "Not in plan". The app never copies one walk into
  two activities.

### 1.5 What you decide

| # | Question | Recommendation |
| --- | --- | --- |
| Q274 | Add the 17 species of 1.2, and keep the six shown first on a new property as they are (O81)? | Yes to both. Rarer box species (nuthatches, prothonotary warbler, barred owl, the South Texas owls and woodpeckers) stay under "Add a species"; adding one later costs nothing. |
| Q275 | Accept 1.4: the practice decides the activity; the catalog gains a census practice "Nest box checks"; the check is also offered under shelter practices? | Yes. |
| Q276 | Should each box say which species it is for ("for Eastern bluebird"), so the app can tell "right species" from "another native bird"? Or is "native, or house sparrow and starling" enough? | Each box says, optionally. A box with none set treats any native bird as right. It also fills the form's "Target Species:" line. |
| Q277 | Is this enough per box: what's in it (seven choices), whose, eggs, young, adults (for bats, a roosting owl, a hen on the nest), four actions and a note? | Yes. Dead young, unhatched eggs and cowbird eggs can be added later with no rework. |
| Q278 | In what order should the boxes come? | By name, numbers in order ("Box 2" before "Box 10"), with a "Nearest first" switch when location is on. A walking order you set yourself can come later if names aren't enough. |
| Q279 | Give bat houses their own map point type, so the form's "Bat boxes #" is filled and a bat house isn't counted as a bird box? | Yes, as a small story after the checks. Until then a bat house is a nest box "for Bats". |
| Q280 | By "the count each" did you mean the field "Counts as … each" under "More details"? | I read it so. Reword it to say what is counted ("Counts as 1 check", "12 boxes", "1 count") and propose it for you. Nothing stored changes. If you meant the counts table's "Count" column, say so; the nest box check has neither. |
| Q281 | Build nest box checks before sync? | Yes: species first (with the PDF fix), then the checks, so they are on your phone before boxes are used in late February. Sync's schema change then takes the next number (1.6). |

### 1.6 One thing for the main session

`sync.md` 6.1 plans its tables as schema v8, and so does this design. D9
allows one schema change per sprint. Whichever is built first is v8; if both
land in one sprint they are one migration step. Nothing else in `sync.md`
changes; sections 5.3 and 5.8 give the registry entry and the repairs it
needs.

## 2. What TPWD says

Read on 2026-12-20 from tpwd.texas.gov (section 9 lists each address).

- **Shelter.** Appendix A, "Providing Supplemental Shelter", Edwards Plateau
  and Cross Timbers edition: "NEST BOXES, BAT BOXES. The installation of
  artificial boxes or cavities to provide nesting or denning habitat for
  selected species. Number and location of nest boxes should be consistent
  with habitat needs and territorial requirements of the target species".
  The plan form (PWD-885, item 6) and the report form ask: "Nest boxes
  Target Species: / Cavity type. # / Bat boxes. # / Raptor pole. #".
- **How many, and for which species.** Appendix AA (Edwards Plateau,
  Cross Timbers), guidance only:

  | Species | Shelter | Minimum per area of suitable habitat |
  | --- | --- | --- |
  | Bats | Bat house | 1 per 30 acres |
  | Great crested flycatcher, E. bluebird, Carolina chickadee, tufted titmouse, white-breasted nuthatch, brown-headed nuthatch, Bewick's wren, Carolina wren, prothonotary warbler | Nest box | 1 per 5 acres; 40 at most in the aggregate |
  | Squirrel | Nest box | 1 per 5 acres |
  | Various woodpeckers | Resting cavity | 1 per 10 acres |
  | Wood duck, black-bellied whistling duck | Nest box | 1 per 8 acres |
  | American kestrel, barn owl, eastern screech owl, barred owl | Nest box | 1 per 10 acres |
  | Purple martin | Nest box | 1 site per 30 acres, 8 cavities at least per site |

  The Post Oak Savannah table names E. bluebird, tufted titmouse, Bewick's
  wren, Carolina chickadee, screech owl, wood duck and bats. The Gulf
  Prairies and South Texas tables add black-crested titmouse, brown-crested
  and ash-throated flycatchers, elf and ferruginous pygmy owls, two
  woodpeckers and two parrots. The Pineywoods, High Plains and Trans-Pecos
  tables were not read.
- **The competitors.** The guidelines, under predator control: "European
  Starlings and English sparrows displace native cavity nesting birds such
  as eastern bluebirds, woodpeckers and purple martins, by taking over and
  actively defending nest cavities." TPWD's bluebird page names "competition
  for nesting sites by introduced house sparrows and starlings". The Outdoor
  Annual: "Birds not protected by any state or federal law include European
  starlings, English sparrows (house sparrow) … these species may be killed
  at any time, their nests or eggs destroyed", and "All indigenous birds …
  are protected … and may not be killed, taken from the nest, picked up, or
  possessed for any reason". TPWD's purple martin booklet: "Except for those
  of House Sparrows and starlings, never remove eggs or completed nests".
- **Census.** Appendix A, "Census": "CENSUS AND MONITORING OF NONGAME
  WILDLIFE SPECIES. Regular, periodic counts of nongame wildlife species
  used to enhance management or increase knowledge of local, regional, or
  state status." The forms ask "Species:" and "Method and dates:". The
  miscellaneous counts listed (time/area, roost, songbird transects, point
  counts, bat departures and others) do not include nest box checks.
- **Monitoring helps.** The bluebird page: "properly designed and placed
  nest boxes that were carefully monitored could help to increase local
  populations". The martin booklet: landlords "managing their sites through
  nest checks are going to have greater success".
- **Three of seven.** TPWD's FAQ: "the landowner selects at least 3 of the 7
  wildlife management practices"; census is not required. Nothing read says
  whether one visit may be reported under two activities. The forms list
  each practice under one activity, and so does the app.
- **Not found:** how often TPWD wants boxes checked. So the app gives no
  advice on frequency (D64: TPWD's method is advice with its source).

## 3. Findings, ranked by the cost of fixing them later

**N1. Eggs and young stored as count classes would corrupt counts (high).**
`census.md` 6.11 planned nest box checks as a new survey `method` with counts
by station. But a count line is "a species, a class and a whole number"
(`core/data/tables/census_counts.dart:17-31`), and a class a build doesn't
know is "Counted in the species' total" (`census.md:830`,
`core/domain/census/species.dart:332-339`). An `egg` class would make an
older phone report 4 eggs as 4 bluebirds, and "empty", "failed" and "cleaned
out" are not numbers at all. *Change:* what a check found is a row of its
own (5.3). Station counts on `census_counts` stay the plan for cameras and
point counts. *Cost now:* nothing built yet. *Later:* stored class keys are
permanent (D6), so a wrong start is carried forever.

**N2. A check hung off `census_surveys` could not be shelter work (high).**
The registry says of a survey's entry "the entry's activity is census" and
"an entry has at most one of the two: a census_surveys row or a
harvest_records row" (`core/data/write/table_registry.dart:870`, `875`).
`log_entries.activity` is one activity per entry
(`core/data/tables/log_entries.dart:24`). A plan with only the shelter
practice "Nest box setup and cleaning" (`practices.json`, `nest_boxes`)
would have no home for its checks, and unplanned census work never moves
3-of-7 (`core/domain/three_of_seven.dart:24-36`: an activity is met by a
Done practice). *Change:* the check hangs off the entry's link to the box,
with no survey row and no rule about the activity (5.3). *Cost now:* none.
*Later:* a table moved from one parent to another under sync is a new table
and a data migration on every phone.

**N3. Every species picker opens on six species, none of them a box
species (medium).** The pickers show the property's listed species, then a
flat "More species" in file order (`core/domain/census/species_list.dart:57-66`,
`116-123`); the six listed are deer, hog, turkey, quail, dove and coyote
(`assets/catalog/species.json:31-51`). Groups can't say "this is a box
species": wood duck is waterfowl, bluebird nongame. *Change:* two
species-level facts in the file, `nestBox` and `unprotectedBird` (section
4), which the parser already tolerates as unknown fields
(`core/catalog/species.dart:22-31`). *Cost now:* small. *Later:* the same,
plus every box form built on the wrong list.

**N4. One nest box type, where the form asks for three numbers (low).**
`MapFeatureType.nestBox` is the only box type
(`core/domain/map/map_feature.dart:23-28`). The form asks "Cavity type. #",
"Bat boxes. #" and "Raptor pole. #" (`assets/forms/pwd_888.json:1410-1439`),
all typed by hand today, though the rule that could fill them exists
(`featureCount`, line 1352; `core/domain/report/form_values.dart:583`).
*Change:* fill "Cavity type. #" from the map now; a `batHouse` type later
(Q279). Types are a list that grows (D17), so later costs the same.

**N5. The form's census rules read surveys only (low).**
`CensusItemRecords` gathers runs, observations, other surveys and harvests
(`core/domain/report/census_fill_rules.dart:25-46`). Nest box checks must
join it or the form's nongame item stays blank. *Change:* in the report
story (section 8).

**N6. "Counts as … each" (low).** A census form's amount field is labeled
"Counts as" with the unit's bare word as its suffix
(`features/log/entry_form_screen.dart:1739-1741`,
`core/domain/practice_unit.dart:13`), so it reads "Counts as 1 each".
*Change:* say what is counted (Q280). Text only.

**N7. "More species" is a flat list (low).** It grows from 26 to 43 rows
(`species_list.dart:116-123`). *Change:* group headings in the fold, using
each group's `name`. Optional.

**N8. Two designs claim schema v8 (low, if ordered now).** See 1.6.

## 4. The species file: exact changes

`assets/catalog/species.json` goes to `version` 2, with new `updated` and
`retrievedOn` dates. `format` stays 1. No key, group or label set is renamed
or removed (D6, D59), and `listed` stays true for O81's six only.

**Two new species-level fields,** each absent meaning false, read by the
parser as named facts (S07-2 AC3's rule: a new fact is a new field):

- `nestBox`: TPWD's shelter tables name the species for a box or house. Box
  screens offer these first, in file order.
- `unprotectedBird`: on TPWD's list of unprotected birds. Shown as a warning
  color on a box, counted in "boxes with house sparrows or starlings", and
  the only species whose nest the app's advice says may be removed.

**Seventeen new species,** all counted with `count` (one class) in ordinary
counts and observations. Eggs and young are fields of a check, never
classes (N1).

| Key | Name (singular, plural) | Group | Field | TPWD source |
| --- | --- | --- | --- | --- |
| `wood_duck` | Wood duck (wood duck, wood ducks) | `waterfowl` | `nestBox` | Appendix AA, all four tables read |
| `black_bellied_whistling_duck` | Black-bellied whistling duck (…duck, …ducks) | `waterfowl` | `nestBox` | Appendix AA; Gulf and South Texas tables |
| `house_sparrow` | House sparrow (house sparrow, house sparrows) | `predator` | `unprotectedBird` | Outdoor Annual, "Unprotected Birds"; guidelines, predator control |
| `european_starling` | European starling (European starling, European starlings) | `predator` | `unprotectedBird` | The same |
| `eastern_bluebird` | Eastern bluebird (eastern bluebird, eastern bluebirds) | `nongame` | `nestBox` | Appendix AA, all four; fact sheet `easternbluebird/` |
| `carolina_chickadee` | Carolina chickadee (Carolina chickadee, Carolina chickadees) | `nongame` | `nestBox` | Appendix AA, all four |
| `tufted_titmouse` | Tufted titmouse (tufted titmouse, tufted titmice) | `nongame` | `nestBox` | Appendix AA; Post Oak table |
| `black_crested_titmouse` | Black-crested titmouse (black-crested titmouse, black-crested titmice) | `nongame` | `nestBox` | Gulf and South Texas tables |
| `carolina_wren` | Carolina wren (Carolina wren, Carolina wrens) | `nongame` | `nestBox` | Appendix AA; Gulf and South Texas tables |
| `bewicks_wren` | Bewick's wren (Bewick's wren, Bewick's wrens) | `nongame` | `nestBox` | Appendix AA, all four |
| `great_crested_flycatcher` | Great crested flycatcher (…flycatcher, …flycatchers) | `nongame` | `nestBox` | Appendix AA; Gulf and South Texas tables |
| `ash_throated_flycatcher` | Ash-throated flycatcher (…flycatcher, …flycatchers) | `nongame` | `nestBox` | Gulf and South Texas tables |
| `purple_martin` | Purple martin (purple martin, purple martins) | `nongame` | `nestBox` | Appendix AA; TPWD's martin booklet |
| `eastern_screech_owl` | Eastern screech-owl (eastern screech-owl, eastern screech-owls) | `nongame` | `nestBox` | Appendix AA, all four; fact sheet `screech/` |
| `barn_owl` | Barn owl (barn owl, barn owls) | `nongame` | `nestBox` | Appendix AA; Gulf and South Texas tables |
| `american_kestrel` | American kestrel (American kestrel, American kestrels) | `nongame` | `nestBox` | Appendix AA; fact sheet `kestrel/` |
| `bats` | Bats (bat, bats) | `nongame` | `nestBox` | Appendix AA, all four ("Bats", "Bat spp.") |

**One changed entry:** `fox_squirrel` gains `nestBox` (Appendix AA:
"Squirrel … Nest Box … 1 per 5 acres"). Its key, name and group stay.

**Order in the file** (it is the pickers' order): the two ducks after
`geese`; the two unprotected birds after `mountain_lion`; the other
thirteen after `songbirds`, in the table's order.

**Why these groups.** A group says how the app counts a species, not how the
law classes it (`docs/catalog/species-review.md`). House sparrow and
starling go in `predator` because TPWD files their control under predator
control. `bats` is a collective entry, as `ducks` and `songbirds` are.

**Considered and left out,** each one "Add a species" away, and each a data
change with no migration if wanted later: white-breasted and brown-headed
nuthatch, prothonotary warbler, barred owl (one table each); brown-crested
flycatcher, elf owl, ferruginous pygmy-owl, golden-fronted and ladder-backed
woodpeckers, green parakeet, red-crowned parrot (Gulf and South Texas
only); brown-headed cowbird and grackles (control targets, not box users).

**Tests and the review.** S07-2 AC5's pins grow, never shrink: 49 species
keys, the same 10 groups and 6 label sets. `species-review.md` gains a row
per new species, and a check of the three regional tables not read here.

## 5. Nest box checks: the design

### 5.1 The activity and the practice

- The entry's practice decides the activity, as for every entry (1.4). No
  table rule ties a check to an activity.
- `practices.json` (version 6) gains **`nest_box_checks`**, "Nest box
  checks", activity `census`, unit `each`, `tpwdRef` "Appendix A: Census
  (\"Census and Monitoring of Nongame Wildlife Species\")". Its window
  (February to July) and frequency (ongoing) are the app's starter
  defaults, shown as a Recommendation, not TPWD's: TPWD gives neither.
- `nest_boxes` ("Nest box setup and cleaning", shelter) stays as it is.
- The check form is offered on any `census` or `supplementalShelter` entry,
  planned or not (5.5). A plan's own practice with no catalog key works the
  same way.

### 5.2 What is recorded per box

| Field | Values | Notes |
| --- | --- | --- |
| The box | A map feature of type `nestBox` | Through the entry's link to it (5.3) |
| What's in it (`status`) | `empty`, `nest`, `eggs`, `young`, `fledged`, `failed`, `roost` | A list that grows (D17). `roost` is adults or signs with no nest: bats, a wintering owl |
| Whose (`species_key`) | A species key, or none for "Not sure" | Not asked for an empty box |
| `adults`, `eggs`, `young` | Whole numbers, each optional | Blank means not counted, never zero |
| Done here (`actions`) | `cleaned`, `removedNest`, `repaired`, `removedPests` | A list that grows; any number of them |
| `notes` | Text, 500 characters at most | |

Not here, on purpose: the date, who checked, the round's notes and photos
(the entry's); which box (the link's); whether the species is the right one
(worked out, 5.4); when the box was checked (`created_at`).

A box's **target species** is the feature's: one new optional field,
`map_features.target_species_key` (Q276).

### 5.3 The data model (schema v8)

```
log_entries 1 ── * entry_features * ── 1 map_features (target_species_key)
                        1
                        │
                      0..1
                 nest_box_checks
```

**A check is the detail row of an entry's link to a box** (D19's
`entry_features` row): "what this entry found at this place". The round is
the entry, and there is no header row, because a round has no fact of its
own that an entry lacks.

**`nest_box_checks`** (shared; common columns):

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | `derivedId(['nest_box_checks', entry_feature_id])` (D1): one check per box per round, on every phone |
| `property_id` | text, FK | set once | The link's (D14) |
| `entry_feature_id` | text, FK `entry_features` | set once | The entry and the box are the link's; no column repeats them |
| `status` | text | shared | Not blank. No list CHECK (D17) |
| `species_key` | text, null | shared | A catalog or custom key (D59); not blank when set |
| `adults` | integer, null | shared | CHECK: integer, 0 to 1,000,000,000 (a bat colony). Form: 0 to 99,999 |
| `eggs`, `young` | integer, null | shared | CHECK: integer, 0 to 1,000,000. Form: 0 to 999 |
| `actions` | text | shared | A JSON list of keys, `[]` by default, in one written form (sorted, each once). CHECK: `json_valid` and `json_type = 'array'`. One merge field, as `measurements` is |
| `notes` | text, null | shared | |

Indexes on `entry_feature_id` and `property_id`. The CHECK wordings follow
D63 and were run against SQLite 3.53.1 in a throwaway script: text, 4.5, -1,
a blank status and a non-list are refused; an unknown status word and an
unknown action are stored.

**`map_features`** gains `target_species_key` (text, null, shared, a field
of its own, no CHECK beyond not blank). No other table changes.

**Why the link and not two id columns.** The link already says "this entry
concerns this box", and the map's lists, the year filter, the report and the
photo fallback all read it (`entry_feature_repository.dart:121-181`,
`report_service.dart:132`, `photo_providers.dart:134`). A check that named
the entry and the box itself would state the same fact twice, and sync
would need a repair to keep the two in step.

**The registry** gains `nest_box_checks` (shared, own property column,
history on for every field) with these rules:

- the id is derived from `entry_feature_id`; `property_id` is the link's;
- a live check whose link is deleted takes the link's `deleted_at`, and one
  whose link's entry is deleted takes the entry's (D3);
- when `status` is `empty`, the species and the three numbers are not read
  (the form clears them; a merge may leave them);
- a `status` or action word this build doesn't know is kept, read with a
  fallback and never rewritten (D16);
- an entry has at most one kind of detail: a survey, a harvest record, or
  nest box checks. Were two live after a merge, the survey reads first,
  then the harvest (as `census_kinds.dart:81-85` does today).

`census_surveys`' and `harvest_records`' rule "an entry has at most one of
the two" is reworded to match; no stored thing changes.

**The migration** creates one table and two indexes and adds one nullable
column. It moves no data.

### 5.4 The rules

Pure functions in `core/domain/census/` (no clock, no Drift), each with unit
tests. Nothing here is stored (D7, D51).

**Reading tolerantly.**

| A row holds | It reads as |
| --- | --- |
| A `status` this build doesn't know | In use, stage unknown: counted in "boxes used", in no nesting attempt, shown as the stored word |
| A `species_key` in neither the file nor the property's rows | "Unknown species" |
| An action it doesn't know | Kept, shown as the stored word; a Save that changes one action writes the stored list with that one changed |
| A check whose link or entry is deleted or missing | Not there |
| A check of a feature that isn't a nest box, or is deleted | Listed in its round; in no season figure |
| A `target_species_key` it doesn't know | "Unknown species"; no box matches it |

**Is it the right species?** One function of the check's species, the box's
target and the file:

| Result | When | Shown as |
| --- | --- | --- |
| Target | The species is the box's target | "The species this box is for" |
| Native | Any other species that isn't `unprotectedBird`; or the box has no target | "A native bird" (with a target: ", not the one this box is for") |
| Unprotected | The species is `unprotectedBird` | A warning color, and 5.6's advice |
| Not known | No species | Nothing |

**Nesting attempts.** Eggs seen on three visits are the same eggs, so
season totals can't be sums of checks. One function reads a box's checks in
date order (then `created_at`, then id) and groups them into attempts:

- `nest`, `eggs` or `young` joins the open attempt when the species agrees
  (or either is unknown) and the stage hasn't gone backwards; otherwise it
  closes that attempt and opens a new one (a second brood).
- `fledged` or `failed` closes the open attempt with that outcome; with none
  open it is an attempt of one check.
- `empty` closes the open attempt with its outcome not known. `roost` and an
  unknown status change nothing.
- An attempt's eggs are the most seen at one check; its young likewise; its
  young fledged are the young at its last `young` check when it ended
  `fledged`, labeled an estimate.

**The season** (a calendar year, O77), for the boxes on the year's map
(D37): boxes, boxes checked, rounds and checks; boxes used (any status but
`empty`); per species: boxes, attempts, eggs, young, young fledged
(estimated), attempts failed; boxes with an unprotected bird; nests removed
(checks with `removedNest`); and, of the boxes with a target, how many were
used by it.

**The order of boxes:** the property's nest boxes on the round's date
(D37), by name with numbers compared as numbers, then by id.

**The amount ("Counts as"),** proposed once and then the user's (D57): 1
under a census practice whose unit is `each`; under a shelter practice whose
unit is `each`, the number of boxes with an action in the round, blank when
none; otherwise blank.

### 5.5 The flow on a phone

**Starting.**

1. **Log work, "Nest box checks"** (the census catalog practice): the form
   opens as a nest box check, as "Spotlight counts" opens a count
   (`census_kinds.dart:36-41` gains a line).
2. **Any other census entry:** the row "Add counts or a harvest record"
   offers "Nest box check" as a fifth choice.
3. **Any supplemental shelter entry:** a row "Add nest box checks" in the
   same place. A plain clean-out entry stays as quick as it is (LOG-1).
4. **From the map:** a nest box's sheet gains "Check this box" beside "Log
   work here". It continues today's round if there is one; else it starts
   one under the box's own practice, else the plan's `nest_box_checks`,
   else `nest_boxes`, else "Pick a practice". It opens on that box.

**The form** is the Log work form with a nest box part, built as the other
census parts are (`features/log/census/`, one file, one line in
`census_parts.dart`): one "Date", "Observers", notes and photos, and a
"Boxes" list in order, each row showing the box, what it is for, and this
round's finding or "Not checked". No "Location on map" row: the boxes
checked are the entry's places. "Check boxes" saves the entry and opens the
box-by-box screen.

**Box by box** (1.3's card), as the tally is to a count (D62):

- "Save and next" writes that box's link and check in one transaction and
  moves to the next unchecked box. The first one also saves the entry, with
  where the phone was (LOG-14). "Skip" writes nothing. There is no draft
  and no "unsaved changes" question for a saved box.
- "Empty" hides the species, numbers and their values. The species chips
  are: the box's target; then what this box held at its last check this
  year; then species found in any box this year; then the file's
  unprotected birds; then "Not sure" and "Other", which opens the species
  picker with box species first. Six chips at most before "Other".
- Choosing a status never needs a number: "Eggs" with no count is valid.
- The species of the box's last check is proposed (highlighted) when that
  check was within 60 days and didn't end the nest. Numbers are never
  proposed.
- Every chip and stepper is at least 48 dp. Chips wrap; nothing scrolls
  sideways. Screen readers hear each chip's state and each stepper's value.
- Leaving and coming back the same day continues the round: "today's round"
  is the property's live entry with nest box checks dated today, the latest
  if there are two. It is found by that rule, with no setting and no banner.

**Afterward** the round is an entry like any other: listed with its line
("Nest box check · 12 boxes · 5 in use · 1 house sparrow"), opened, edited
and deleted as entries are. A past round can be typed in from paper: the
form's date can be any day not in the future.

**A box says what it is for:** the feature form shows "For (species)" on a
nest box, with box species first.

### 5.6 What blocks and what advises (NFR-15)

**Blocks:** a number that isn't whole or is out of the form's range; a note
over its length; the entry's own validations (a date in the future).

**Advises, never blocks,** each with its source:

- "Removed nest" on a box whose species isn't an unprotected bird, or isn't
  known: "Native birds, their nests and eggs are protected by law. TPWD
  lists house sparrows and European starlings among the few birds that are
  not." (TPWD, Outdoor Annual, "Protected Birds" and "Unprotected Birds".)
- An unprotected bird in a box: "House sparrows and starlings take nest
  sites from native birds. Their nests and eggs may be removed." (the same
  page; the guidelines' predator control text.)
- A mismatch that the app or a merge may have caused (O18): a check of a box
  that wasn't on the map on the round's date; two checks of one box on one
  date in different rounds; numbers on an empty box.
- A round logged under a shelter practice when the year's plan has no census
  practice: "Recording what uses the boxes can also be census work, under
  'Census and monitoring of nongame wildlife species', if your plan lists
  it." A Recommendation.

The app says nothing about how often to check (section 2).

### 5.7 The season, the report and the form

**In the app** (O75: no census screen):

- The round's Entry screen: its boxes and findings, then "This season" with
  5.4's figures for the entry's year, and last year's beside them.
- A nest box's sheet on the map: what it is for, its last check, and the
  year's line ("6 checks · Eastern bluebird · 2 nests · 9 eggs · 8 young ·
  about 7 fledged").

**The year's report** (D51, D52, D65): a section with the permanent key
`nestBoxes`, absent when the year has no check, built by the same functions:
the season's figures, a table with a row per box (box, for, checks,
species, nests, eggs, young, fledged, failed), and the rounds by date. Its
photos are the entries' photos.

**The PWD-888,** each a data change in the form's file plus a rule:

| Item | Field | Filled with |
| --- | --- | --- |
| 6, "Nest boxes" | "Cavity type. #" | `featureCount` of `nestBox` (the rule exists) |
| | "Target Species:" | The year's boxes' target species, each once (a new rule) |
| | Checked; "Additional Information:" | As today (`workLogged`, `workSummary`), now with the round's line |
| 7, "Census and monitoring of nongame wildlife species" | Checked | `nest_box_checks` joins the item's `catalogKeys` |
| | "Species:" | `censusSpecies`, which now also reads the item's checks' species, most boxes first |
| | "Method and dates:" | "Nest box checks: Mar 3, Mar 17, Apr 2" (a new rule over the item's records) |

Unplanned work fills nothing by itself (O64), and every filled value can be
overridden (D50).

**The CSV** (D54; RPT-4): one list, "Nest box checks", one row per check:
Date, Practice, Activity, Box, Box ID, For, Status, Species, Species key,
Adults, Eggs, Young, Actions, Notes, Observers, Logged at (UTC), Last
changed at (UTC). No worked-out figure. The headers become permanent when
it ships.

### 5.8 Sync, deletes, backups and versions

| Case | Result |
| --- | --- |
| Two phones check the same box in the same round | One row (derived id). For each field the later value stands; both are in history (`sync.md` 5.5, rules 2 and 4) |
| Two phones each start a round on one day | Two entries. Season figures read checks by box and date, so nothing is counted twice |
| A check arrives before its link, or a link before its entry | Held and tried again (`sync.md` S6, D71) |
| One phone unlinks a box while another edits its check | The check takes the link's deletion, with the edit kept inside it (rule 5) |
| Delete the entry | Its checks take its `deleted_at`; restore brings them back (D3), as surveys do (`entry_service.dart:158-185`) |
| Delete a box (D38) | Its checks leave every season figure; the rounds still list them |
| A box "no longer there" (D35) | Its earlier checks count; it is not offered after that date |
| A phone on an older build (after v1.0) | Holds the rows of a table it doesn't know (D71). The entry still reads as an entry with its boxes linked |

The two repairs (a check under a deleted link or entry) go in D72's list;
both only delete, as the existing ones do. Backups carry the table. From
v1.0 the table's names and words are fixed (D6, D70); new statuses and
actions need no migration, and a new count is a new nullable column.

### 5.9 Later, and not recommended

| Later feature | What it needs | Settled now by |
| --- | --- | --- |
| TPWD's intensity by ecoregion (LOG-13) | Appendix AA's "1 per 5 acres" as data, read against the year's boxes and their targets | Q276's target |
| Reminders (SCH-*) | "Nest box checks" has a window; a weekly chore is an ordinary reminder | 5.1 |
| A photo per box (PHO-*) | A nullable column on `photos`; today a photo names an entry or a feature, never both (`photos.dart:102`) | The round's photos work now |
| Boxes colored by their last finding (MAP-*) | A scene option reading 5.4's functions; nothing stored | D21 |
| Charts year over year (CEN-9) | The season function called per year | 5.4 |
| Dead young, unhatched eggs, cowbird eggs | A nullable column each | 5.3 |
| A walking order of your own; trails of boxes | A stored order, when names aren't enough (Q278) | — |
| Bat houses (Q279) | A point type `batHouse` (D17), its picture (D24), and `featureCount` for "Bat boxes. #" | 5.2's `roost` and `adults` |
| The Sheet's tab (SYN-8) | 5.7's CSV list, as raw values | D54 |

**Not recommended:** eggs and young as count classes (N1); a
`census_surveys` row for a round (N2); one entry per box (twelve entries a
walk, and "1 each" twelve times); a round header table; storing season
totals; a row per cavity of a martin house (the house is one box, with
totals); logging predator control from a removed nest (TPWD counts birds
removed, "at least 30", not nests); advice on how often to check.

## 6. Decisions proposed

For `decisions.md` when the owner accepts them. They follow D77 (`sync.md`).

| # | Decision | Consequences |
| --- | --- | --- |
| D78 *(proposed)* | A nest box check is the detail row of an entry's link to a box: one row per round and box, with an id derived from the link's. The round is an ordinary log entry and has no header row. The entry owns the date, the practice, the people, the notes and the photos; the link owns which box; the check owns what was found. Deleting the entry or the link takes the check (D3). (N2; CEN-2, D19, D57) | Nothing is stored twice. The map's lists, the year filter, 3-of-7 and the report read a round as they read any entry. Two phones' checks of one box in one round are one row. |
| D79 *(proposed)* | What a check found is words and numbers of its own: a status and actions from lists that grow, a species key, and counts of adults, eggs and young. Eggs and young are never count classes; D59's five class keys stand. (N1; D17, D58) | An older phone never adds eggs to birds. A new status, action or count needs no change to what exists. |
| D80 *(proposed)* | A round counts toward the activity of the practice it is logged under, and no other. No table rule ties a check to an activity, and the app never copies a round into a second activity. The form is offered on census and supplemental shelter entries. (1.4; LOG-7) | The plan decides, as TPWD's forms do. A plan with only a shelter practice still has a home for its checks. |
| D81 *(proposed)* | A season's nest box figures are worked out, never stored, from nesting attempts found by one pure function: an attempt's eggs and young are the most seen at one check, and young fledged is an estimate and says so. (5.4; D7, D51, D60) | Eggs are never counted once per visit. A corrected check reaches every figure, the report and the form. |
| D82 *(proposed)* | What a rule needs to know about a species is a named field of the species in the file (`nestBox`, `unprotectedBird`), absent meaning false, never inferred from its group or key. What a box is for is one optional field of the feature (`target_species_key`). (N3; D13, D59) | Box screens open on box species without changing O81. A species' legal standing has one source, with TPWD's page behind it. |
| D83 *(proposed)* | NFR-15 for nest boxes. What blocks is a value's own shape: a number, a length, a date in the future. Removing a native bird's nest, an occupant that isn't the box's target, and a round with no census practice in the plan are advice with their source. A round in progress is ordinary rows saved box by box (D62), and today's round is found by a rule, not a setting. (5.5, 5.6) | A check made in a hurry is still saved. Nothing is lost to a closed app. |

## 7. Questions for the owner

Q274 to Q281, in 1.5, each with its recommendation. None blocks the species
story; Q275 to Q277 should be answered before the nest box backlog is
written.

## 8. Proposed stories, for the analyst

Named by intent, in build order. S is half a day or less, M about a day, L
more. Tags suggest how each is verified.

### Now, with the PDF fix (no schema change)

- **The species list names the birds people put boxes up for** (S; CEN-7,
  D59; section 4). The file at version 2 with the 17 species, the two
  fields and `fox_squirrel`'s; the parser and `SpeciesInfo` read both
  fields, absent as false; the pins grow to 49; O81's six unchanged;
  `species-review.md` with a row and a TPWD source per species, and the
  three regional tables not read here. [unit]
- **"More species" has group headings** (S; N7). Optional. [widget]
- **"Counts as" says what it counts** (S; N6, Q280). On census forms whose
  unit is `each`: "1 count", "1 observation", "1 survey". [widget]

### Nest box checks (one sprint; schema v8, or one step with sync's)

- **Schema v8: a box's check and what a box is for** (M; D78, D79, D82;
  5.3). The table, its CHECKs and indexes, `target_species_key`, the
  registry entries and rules, the reworded "one kind of detail" rule, the
  migration from v7 with its generated tests. [unit]
- **The nest box rules** (M; D81; 5.4). Tolerant reads, the right-species
  function, attempts, the season, the box order, the proposed amount, the
  entry's line, 5.6's validations and advice, each with worked examples: a
  second brood, a takeover by house sparrows, a box found fledged, two
  checks on one date. [unit]
- **Saving, deleting and restoring a check** (M; D78; 5.3, 5.8). The link
  and the check in one transaction through the one write path (D5); a Save
  writes only what changed (D41); the entry's delete and restore take its
  checks; unlinking takes the check; today's round by rule. [unit]
- **The catalog has "Nest box checks"** (S; D80; 5.1). `practices.json`
  version 6, `practices-review.md`, the form file's `catalogKeys`. [unit]
- **A box says what it is for** (S; Q276). "For (species)" on a nest box's
  form, shown on its sheet. [widget]
- **A nest box check in "Log work"** (M; D80; 5.5). The kind, the four ways
  in, the form's part and its "Boxes" list, the Entry screen's part, the
  tile's line, the delete question's words. [widget]
- **Checking box by box** (L; D83; 5.5). The card, its chips and steppers,
  "Save and next", "Skip", the proposals, the order, continuing today's
  round, "Check this box" from the map, 48 dp targets, a narrow screen and
  large text. [widget, manual on the phone: twelve boxes, one hand]
- **The season on the round and on the box** (M; D81; 5.7). [widget]
- **Nest boxes in the report, the form and the CSV** (M; D65; 5.7, N4, N5).
  The `nestBoxes` section, the five form fills, the CSV list and its
  permanent headers. [unit, widget]

### After

- **Bat houses on the map** (S; Q279). The `batHouse` type, its picture,
  "Bat boxes. #". [unit, widget]
- **Nearest box first** (S; Q278). A switch on the round's list, using the
  existing location service. [widget, manual]

### For the next requirements export

- CEN-2: nest box checks move from Next to MVP. CEN-7: its examples name
  the eastern bluebird. MAP-2: "bat house" joins the point types if Q279 is
  yes. The census practices' table gains "nest box checks".

## 9. Sources, and what is not verified

Read on 2026-12-20 with `curl` into a scratch folder outside the repository,
as untrusted data:

| Short name | Address |
| --- | --- |
| Appendix A, Supplemental Shelter | `https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/app_a_supplemental_shelter.pdf` |
| Appendix A, Census | `…/epxt2010/app_a_census.pdf` |
| Appendix AA (Edwards Plateau, Cross Timbers) | `…/epxt2010/app_aa_requirements_supplemental_shelter.pdf` |
| Appendix AA (Post Oak Savannah, Blackland Prairie) | `…/pobl2010/Appendix AA Minimum Requirements for Supplemental Shelter POBL.pdf` |
| Appendix Y (Gulf Prairies and Marshes) | `…/gpm2010/Appendix Y Minimum Requirement for Supplemental Shelter in the Gulf Prairies and Marshes.pdf` |
| Appendix X (South Texas Plains) | `…/stx2010/Appendix X Min Req Suppl Shelter STx.pdf` |
| The guidelines, complete (Edwards Plateau edition) | `https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0788.pdf` |
| PWD-885 | `https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf` |
| Outdoor Annual, nongame and other species | `https://tpwd.texas.gov/regulations/outdoor-annual/hunting/nongame-and-other-species` |
| Eastern bluebird fact sheet | `https://tpwd.texas.gov/huntwild/wild/species/easternbluebird/` |
| The Purple Martin and Its Management in Texas (2012) | `https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0254.pdf` |
| Tax valuation FAQ | `https://tpwd.texas.gov/faq/huntwild/tax_valuation.phtml` |

The PWD-888's wording is the bundled `assets/forms/pwd_888.json`.

Not verified, and how to find out:

- **Whether an appraisal district accepts nest box checks as census.** No
  TPWD or Comptroller text read says yes or no. The owner's district, or
  the biologist who reviews the plan, can say.
- **The shelter tables of the Pineywoods, High Plains and Rolling Plains,
  and Trans-Pecos.** The species story checks them.
- **The default window (February to July).** TPWD's bluebird page says only
  that bluebirds "usually nest two or three times during a season". It is
  the app's starter default and is labeled so.
- **Which field "the count each" means** (Q280).
- **Nothing was run on a phone.** The card's layout on a narrow screen with
  large text is the box-by-box story's manual check.
