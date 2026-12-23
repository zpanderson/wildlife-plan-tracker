# The map as the source of what was worked on, and the map in the report

Written by the architect on 2026-12-23, at `sprint-11`'s commit `574921d`
(v0.8.0 released; schema v8; catalog version 6). Line numbers are that
commit's. It answers the map parts of O91. Field help is S11-4 and is not
here. (S11-4 took catalog version 7 for its help texts, so `places` comes
with version 8.)

## 1. For the owner

### 1.1 Verdict

Yes to both, and **neither needs a database change.** The app already
stores "this entry was at these places" (the links behind "Location on
map") and can already measure a place's acres and miles. What is missing
is that Log work doesn't use them: it hides the places under "More
details" and asks for the number separately. The design moves the places
up beside the amount and lets them give the number. Then, because the app
knows *which* boxes or plots an entry worked, it can count a place once a
year however often it was worked, which is what finally fixes "the same 2
acres twice". The report gets a map page drawn from the same places, with
a numbered list that ties each place to its work.

One thing I recommend against: making the map compulsory. You said "you
have to set up the boxes on the map". The app's rule is that advice never
stops a save (NFR-15), and a block here would stop you logging work in a
pasture with no signal, or work on a plot you haven't drawn yet. So the
map comes first and typing a number is one tap away (Q295).

### 1.2 What you would see

**Log work, nest boxes on the map:**

```
Nest box setup and cleaning
Date        [ Jan 14, 2026 ]
Boxes       12 of 14 chosen                          ›
            12 boxes · from the map
            Type a number instead
Notes
Photos
```

**The list behind "Boxes":**

```
Choose nest boxes                      [ All ] [ None ]
Same 12 as Aug 9, 2025?                  [ Use these ]
☑ Box 1     for Eastern bluebird
☑ Box 2
☐ Box 3     worked Jan 3 · counts once this year
…
+ Add a box here        (uses where you are standing)
Other places  ⌄                           [ Done ]
```

**No boxes on the map yet:**

```
Boxes       None on the map yet
            + Add a box here   ·   Type a number instead
```

**Home, after cleaning the same 12 boxes in January and August:**
"12 of 12 boxes · 2 entries" (today: "24 of 12").

**The report's map page:**

```
Oak Hollow · 2026 map                       N ↑   0 ─── 500 ft
┌──────────────────────────────────────────────┐
│  aerial imagery, the boundary, every place   │
│  that was there in 2026, numbered; places    │
│  worked this year in full color              │
└──────────────────────────────────────────────┘
Imagery: USDA, USGS The National Map: Orthoimagery.
 1  Box 1        Nest box    Cleaned Jan 14, Aug 9
 2  North plot   Food plot   2.0 acres · Planted Apr 12, Oct 3
 3  Feeder 4     Feeder      No work logged in 2026
```

### 1.3 What you decide

Answered on 2026-12-23 (O92): all as recommended.

| # | Question | Recommendation |
| --- | --- | --- |
| Q295 | Must places be picked from the map before work can be saved, or is the map offered first with "Type a number instead" one tap away? | Offered first, never required. The review then says which entries weren't tied to the map. |
| Q296 | A place worked twice in a year (12 boxes cleaned in January and August; 2 acres disked, then planted): does it count once or twice toward the plan's amount? | Once, shown as "12 of 12 boxes · 2 entries". It applies only to entries whose places were picked; every entry you have today counts exactly as it does now until you open it and pick its places. |
| Q297 | The map page: one page of the whole property with a numbered list of places and their work, extra close-up pages only when markers would cover each other, and aerial imagery when it is on the phone (plain ground and a note when it isn't)? | Yes. |
| Q298 | The report should say what it leaves out, and print who did the work and the hours on each entry's line? (Cost waits for the expenses section.) | Yes to both. Section 4.7 lists what is left out today. |
| Q299 | Build in this order: picking places on Log work first (no database change); then counting once, the form's lines from the map and the map page; then box-by-box checks (database v9, as planned)? And accept D89 to D93? | Yes. Bat houses and raptor poles become map types of their own in the second step, so the form's three counts fill themselves. |

## 2. Findings, ranked by the cost of fixing them later

| # | Finding | Recommended | Cost now | Cost later |
| --- | --- | --- | --- | --- |
| W1 | An entry's amount and its places are unrelated. `evaluatePractice` adds `amount` per entry (`practice_progress.dart:121`); the links are only names on a line (`report_layout.dart:1527`). Nothing can tell repeat work from new ground | An entry says when its amount is its places (4.2), from the first release that offers picking | One reserved detail key | Every entry logged with picked places before the mark exists can't be counted once without being opened again |
| W2 | Counting once changes LOG-5 and LOG-6 at the five call sites of `evaluatePractice` (`dashboard.dart:339`, `schedule.dart:266`, `reminders/schedule_progress.dart:39`, `retired_practices.dart:142`, `report/form_values.dart:468`) and every screen that reads them | One pure function applied where entries are read, before any of them (4.3) | L, once | The same rule written five times, or Home and the form disagreeing |
| W3 | `nest-boxes.md` 5.3 adds one column, `map_features.target_species_key`. A second fact about a place is already wanted (the kind of waterer, ten on the form) | At schema v9, a keyed table of a place's facts, shaped as `entry_details` is (D84), instead of the column | Nothing: not built | A migration for each new fact |
| W4 | What a practice measures on the map is in no data file. `suggestedActivity` on the type (`map_feature.dart`) is the only tie | The catalog says it, per practice (4.1) | S, data | Code per practice |
| W5 | The report leaves evidence out without saying so (4.7): the package line counts what is in, never what is out (`report_review.dart:334`) | One line per kind left out, with a way to it | S | The same |
| W6 | "Location on map" cannot add a place; with none it says "Add them on the Map tab" (`map_location_picker.dart`, `empty`) | Add a point from the picker (4.1) | M | The same |

## 3. What on the map gives the amount, for all 51 practices

The amount follows the map only when the practice's unit in the plan is
the one the map measures (acres for areas, miles for lines, `each` for
points). "Any area" lists areas tied to the practice first, then areas of
its activity, then the rest.

| Practices | Unit | Picked from | The map gives |
| --- | --- | --- | --- |
| `food_plots_warm_season`, `food_plots_cool_season` | acres | Food plot | Acres |
| `prescribed_burning` | acres | Burn unit | Acres |
| `brush_management` | acres | Brush treatment | Acres |
| `grazing_management`, `tame_pasture_old_fields_cropland`, `forage_grazing_burning_reseeding`, `tame_grass_transition`, `hay_meadow_pasture_cover` | acres | Pasture, then any area | Acres |
| `range_reseeding`, `forest_management`, `riparian_wetland_management`, `species_of_concern_habitat`, `exotic_invasive_control`, `wildlife_restoration`, `gully_shaping`, `bank_revegetation`, `critical_area_planting`, `fire_ant_control`, `marsh_wetland_development`, `half_cutting`, `woody_cover_planting` | acres | Any area | Acres |
| `fence_line_management`, `fence_modification` | miles | Fence | Miles |
| `nest_boxes` | each (boxes) | Nest box; new types Bat house and Raptor pole | A count |
| `feeders_and_minerals` | each (feeders) | Feeder | A count |
| `troughs_and_drinkers`, `well_windmill_overflow`, `spring_development`, `pond_tank_improvements` | each | Water source | A count |
| `pond_construction`, `dike_levee_management`, `water_diversion` | each | Erosion structure | A count |
| `brush_piles_slash`, `snags` | each | Other point (not every point, so "All" never counts a nest box as a brush pile) | A count, when mapped. Typing stays the usual way: nobody maps forty brush piles |
| `water_source_checks` | each (checks) | Water source | Nothing: a check is a visit. The places say where |
| `predator_management`, `predator_control_pre_fawning`, `feral_hog_control`, `cowbird_control`, `grackle_starling_sparrow_control` | head | Trap | Nothing: the amount is animals |
| `spotlight_counts` | each (counts) | Spotlight route | As today: the route, and its miles when the unit is miles (D57) |
| `stand_counts`, `incidental_observations`, `daylight_herd_composition` | each (counts) | Blind or stand | Nothing for the amount. Stands fill "Number of stands" (4.4) |
| `camera_survey` | each (surveys) | Game camera | Nothing |
| `aerial_counts`, `track_scent_stations`, `harvest_records`, `browse_surveys`, `nongame_species_surveys` | each, head | No type of their own | Nothing; "Location on map" stays under "More details" |

**New feature types.** None is needed for an amount: any area, line or
point can be picked. Two are needed for form lines: `batHouse` and
`raptorPole` (points, supplemental shelter), so "Bat boxes #" and "Raptor
pole #" can be counted (4.4; `nest-boxes.md` Q279 asks for the first).
`brushPile` and `snag` are optional and only give those points their own
picture. A type is text with no list CHECK (D17), so none is a schema
change; each needs a picture (D26).

A practice in the plan's own words has no catalog entry: it is offered
areas when its unit is acres and lines when it is miles, and nothing
otherwise, because "each" alone doesn't say whether it counts things or
visits.

## 4. The design

### 4.1 Picking on Log work

- **The catalog says what a practice picks** (W4). `practices.json`
  version 8 gives a practice an optional `places`: `types` (stored type
  names, in the order offered) and `measure` (`count`, `acres`, `miles`,
  or absent for "where only"). A build that doesn't know the property
  ignores it (to be held by a parser test, as `countWord` is read at
  `catalog.dart:245`).
- **Where it sits.** A practice with `places` shows one row directly
  under the date, in place of the amount field, named for what is picked
  ("Boxes", "Food plots", "Fence"). The same links are stored as today
  (`entry_features`, D19), so the row replaces "Location on map" under
  "More details" for that practice (`entry_form_screen.dart:2053`); other
  practices keep it there. With `measure`, the line under the row shows
  the amount and "from the map"; "Type a number instead" shows the amount
  field as today and the places stay as "where".
- **The list** is today's picker (`map_location_picker.dart`) with: the
  practice's types first, by name with numbers in order ("Box 2" before
  "Box 10"), nearest first when location is on (`nest-boxes.md` Q278);
  "All" and "None"; places not there on the entry's date under "Not there
  on that date", as today (D37); a line on a place already worked this
  year under the same practice; and "Same as last time?", which ticks the
  last entry's places and is never applied unasked (D88).
- **Adding a place without leaving the form.** For a point: "Add a box
  here" pushes the feature form that exists (`AppRoutes.newMapFeature`,
  `app_routes.dart:75`) with the phone's position, the type and the next
  name filled in. On Save it comes back ticked. With no position it opens
  on a crosshair over the property instead. The place is saved to the map
  at once, as its own row, and stays if the entry is discarded; the form
  says so. For an area or a line: not in the first release. The row says
  "Draw it on the Map tab, or type the acres now", and the entry can be
  opened later to pick it. Drawing from the form needs the map's tools
  outside the Map tab (a later story, L).
- **"You have to set up the boxes on the map."** Settled as advice
  (Q295): the map is first, the number is one tap away, nothing blocks.
  The review's "Before you build" gains one line, "4 entries aren't tied
  to places on the map", with a way to each. What blocks is only a
  value's own shape, as today (D11).

### 4.2 What is stored and what is worked out

| Fact | Stored or worked out | Where |
| --- | --- | --- |
| Which places an entry worked | Stored, as today | `entry_features` rows |
| The entry's amount | Stored, as today. With picked places it is proposed from them as they were on the entry's date and written at Save, as a count's miles are (D57: proposed once, a person's statement) | `log_entries.amount` |
| That the amount is its places | Stored: one `entry_details` row, key `entry.amount_from`, value `places`. Cleared when the person types a number | W1; the set name `entry` is reserved, as `item_for` is in the form's keys |
| A place's acres, miles and where it was on a date | Worked out (D18, D37) | `areaAcres`, `lengthMeters`, `featuresIn` |
| The year's amount for a practice | Worked out (4.3) | One pure function |
| "Worked Jan 3 · counts once" | Worked out | The same function |

**When the map changes later.**

| The place | The entry |
| --- | --- |
| Moves ("It moved") | Unchanged. It is the same place; the entry's own map shows where it was that day (D37) |
| Changes size from a later date ("It changed") | Unchanged: the entry reads the shape of its own date |
| Has its shape corrected ("Fix the shape") | Its stored amount stays as logged. The Entry screen advises "The map now measures 2.0 acres" with "Update amount" (O18: a mismatch is advice). The year's amount uses the map's measure (4.3) |
| Is taken down ("No longer there") after the entry | Unchanged; it still counts for that year (D38) |
| Is deleted (it should never have been on the map) | The link reads as gone. The entry keeps its amount and says "1 place was deleted from the map". An entry left with no place counts its stored amount, so deleting a place never erases logged work |

Older builds: `entry.amount_from` is a key v0.8.0 doesn't know, so it
shows "1 answer from a newer version of the app" on such an entry. That
only matters once two versions share data (sync). The new build leaves
`entry.` keys out of "Details", the PDF block and the CSV column
(S11-3).

### 4.3 The same place worked twice

**The rule** (D91). For a practice whose `measure` matches its unit, the
year's amount is:

- each distinct place picked by the year's entries that say "from
  places", counted once: 1 for a point, its acres for an area, its miles
  for a line. It counts at the largest size it had on a day it was worked
  (S13-1), so ground added after the last work isn't claimed and a plot
  that shrank takes nothing back;
- plus the amount of every other entry, as today.

It is one pure function in `core/domain/`, `countedOnce(entries, links,
places, year)`, which gives each entry the amount it adds: in date order,
the measure of its places not already counted for that practice. Every
reader of `evaluatePractice` gets its entries through it (W2), so Home,
Pick a practice, the schedule, reminders, 3 of 7 and the form's
`loggedAmount`, `largestAmount` and `workSummary` agree by construction.
An entry's own line still shows what it logged.

**What it settles.**

- 12 boxes cleaned in January and August: 12 boxes, 2 entries.
- 2 acres disked, then planted, under one practice: 2 acres.
- The same plot under the warm and the cool season practice: each
  practice has 2 acres; "Size:" is the plots themselves (4.4).
- Six boxes in January and six others in August: 12.

**What changes for existing entries: nothing.** No entry has the mark
until it is saved with picked places, so every year already logged adds
up exactly as it does today, and a report built again prints the same
amounts. To have 2026's repeat work counted once, open the entries and
pick their places.

**Care (LOG-5, 3 of 7).** A practice is Done when its amount reaches its
target. Counting once can only lower an amount, and only after the person
picks places. A plan whose target was written as visits ("24" for 12
boxes twice) would then never read Done; the pick list's line "counts
once this year" and the progress line's "2 entries" say why, and "Type a
number instead" counts as before. Practices that count visits or animals
have no `measure` and are untouched.

### 4.4 Form lines the map can fill

Each is a rule in the form's file (D65, D85); the year's answer still
wins (D50).

| Line | Filled with | Needs |
| --- | --- | --- |
| Nest boxes: "Cavity type" and its # | Nest boxes on the year's map (`featureCount`, the rule that fills feeders, `form_values.dart:774`) | A box ticked when the count isn't zero: one small rule, `featureAny` |
| "Bat boxes" #, "Raptor pole" # | The same, by type | The two new types |
| Food plots: "Size:" | Acres of the distinct food plots worked in the year; with none picked, the larger season's acres as today (O90) | A rule over 4.3, `placesAmount` |
| Stand counts: "Number of stands" | Distinct stands the year's stand counts picked | The same rule, counting |
| The nine "acres" and "length" lines (burning, brush, reseeding, fence line and the rest) | Nothing new: they read the practice's amount, now counted once | 4.3 |
| Nest boxes: "Target Species:" | Each box's "for" species | Schema v9 (W3; `nest-boxes.md` 5.7) |
| Watering facilities: the ten kinds and their numbers | Each water source's kind | Schema v9 (W3). Until then they stay year lines on "About your water sources" |
| "Distance between water sources" | Not recommended: a worked-out distance would need a rule nobody could check by eye | — |

### 4.5 How this and nest-boxes.md fit

- Picking boxes writes exactly the rows `nest-boxes.md` builds on: a
  check is "the detail row of an entry's link to a box" (its D78). A
  round logged by picking today gains its per-box findings later with no
  rework; the pick list is that design's "Boxes" list with "Not checked"
  on every row.
- Adopted from it now: the order of boxes (Q278), the bat house type
  (Q279), and that the entry's places replace "Location on map" (5.5).
- Changed in it: 5.3's one column becomes a keyed table at v9 (W3), and
  its `featureCount` line for "Cavity type" moves here (4.4).
- Still its own, and still waiting on Q275 to Q281: the census practice
  "Nest box checks", the card per box, the season's figures and section.
- A check round under a census practice counts visits, so it takes no
  `measure`: its amount stays "Counts as" (its Q280).

### 4.6 The map page (RPT-6)

- **Drawn by the report, with no screen** (`map.md` 3.6; D21): the pure
  `MapScene` for the year, the tile store's files, and the Web Mercator
  functions that exist (`tile_math.dart:83-117`). The fit of bounds to a
  page is one pure function (D46; review item L4).
- **What is drawn.** The year's boundary and every place that was there
  in the year, each as it last was (D37), with its picture (D26) and a
  number. Places an entry of the year picked are in full color with a
  ring; the rest are gray. A title, a north arrow, a scale bar and the
  activity colors' legend.
- **The key** follows the map: number, name, type, its acres or miles,
  and the year's work there (dates and practices), or "No work logged".
  This is how a marked place leads to its entries; Work by activity
  already names each entry's places. Links inside the PDF are a later
  nicety and need nothing stored. A place's notes print under its row.
- **Imagery and its credit.** Tiles are read from the store at the zoom
  that gives the page about 150 dots per inch, never above the layer's
  native zoom (16, `base_layer.json:10`). The layer's `attribution` is
  printed under every map (D39). Before the build starts, with signal,
  the builder fetches the page's missing tiles through the store
  (`fetchAndStore`, O41's 60 seconds); the isolate does no network.
- **No saved imagery, or no signal.** A page is drawn with imagery only
  when every tile of it is on the phone; else on a plain ground with the
  line "Aerial imagery wasn't on this phone when this report was built."
  The advice list says so before the build and offers "Save imagery"
  (D20). The build never waits and never fails for imagery (D55).
- **One page or more.** Page one is always the whole property. One pure
  function (as D29's grouping) finds numbers that would cover each other
  at page scale and adds a close-up page for each such group, four at
  most; the rest share a marker listed as "5 to 9" in the key. A group gets
  a close-up only if at least one of its places was worked in the report's
  year, those with the most worked places first, then the most places.
- **File size.** A page is about 30 tiles; they go in as the JPEG files
  they are, not re-encoded (to be confirmed with `pdf` in the story).
  Expect under 1 MB a page; the story measures it and the estimate and
  the 20 MB advice include it.
- **Absent** when the year has no boundary and no place (D52).

### 4.7 "All evidence that was added"

Read in code; "says so" means the report screen or the PDF tells the
person.

| What a person adds | In the report? | Says so? | Smallest fix |
| --- | --- | --- | --- |
| An entry's photos | Yes, unless switched off; on by default (`photo_list.dart:190`) | The count in "The package" | — |
| A map place's photos | Only when switched on, and off by default (`photo_repository.dart:253`); only if taken in the report's year (`year_report.dart:365`) | No | "The package" says "8 photos of map places are not included" and opens them. With the map page, a place's photos print under its row in the key |
| An entry's receipts and documents | Yes, unless switched off. Images and PDFs as pages; Word and text files listed "Sent separately" | Yes | — |
| The property's own documents | Only when chosen (`year_report.dart:397-398`) | No count of those left out | The same kind of line |
| The plan's own files | Never, whatever is chosen (`planSource`, `:397`) | No | One sentence in "The package" |
| Hours, cost, who did it | In the CSV only: an entry's line has neither (`report_layout.dart:1510-1532`) | No | Who did it and hours on the line. Cost with RPT-7's expenses section |
| Map places and their notes | Only a place's name on an entry's line | No | The map page and its key (4.6) |
| Answers to Log work's questions | From v0.8.1 (S11-3) | — | — |
| Census records, notes, weather | Yes, in the census section | — | Not re-read in this pass |
| Unplanned work | Printed, and ticks nothing (O64) | Yes, a hint | — |

Not checked: captions over a length, and what a photo's "Taken in the
app" line prints (S06-12).

## 5. Decisions (accepted, O92)

| # | Decision | Consequences |
| --- | --- | --- |
| D89 | What a practice picks on the map, and what the map measures for it, is data in the catalog: types and a measure (count, acres, miles) or none. The amount follows the map only when the plan's unit is the measure's. Code knows measures, never a practice. (W4; D13, D85) | A new practice or type is a data change. Visits and animals are never measured from places |
| D90 | An entry's places are its links (D19), and there is one kind of link. With picked places the amount is proposed from them as they were on its date and stored as the person's (D57); a reserved detail, `entry.amount_from`, says the amount is its places. Nothing measured is stored beside it. (W1; D7, D18, D37, D84) | Every reader of an amount works unchanged. Box-by-box checks hang off the same links (D78) |
| D91 | A place counts once a year for a practice. The year's amount is worked out by one function from entries, links and the year's map: distinct places of entries that say "from places", plus every other entry's amount. Every reader of progress goes through it. Entries without the mark count as before. (W2; LOG-5, LOG-6, D7, D86) | Repeat work no longer doubles an amount. No past year changes until its entries are opened |
| D92 | NFR-15 for places. The map is offered first and never required: an amount can always be typed, a missing place is advice on the review, and a mismatch between an entry's amount and the map is advice (O18). A place added from Log work is saved at once and outlives a discarded entry. (Q295; D11, D88) | Work is never refused for want of a drawn plot or a signal |
| D93 | The report's map is drawn by the report from the year's scene and the tile store, credited under every map, with imagery only when all of a page's tiles are on the phone. A numbered key ties each place to the year's work. The report says, per kind, what it leaves out. (4.6, 4.7; D20, D21, D37, D39, D52, D55) | The map page needs no screen and no signal, and a build never waits for imagery. Nothing is left out silently |

For schema v9, to settle with `nest-boxes.md`: a place's own facts (what a
box is for, the kind of waterer) are rows of a keyed table shaped as D84,
not a column each (W3). It amends that design's D82 before it is built.

## 6. Stories, by release

**No schema change in any of them.** Schema v9 stays nest boxes' (with
W3), and v10 sync's. Sizes: S, M, L. The analyst numbers them.

**Release 1: pick places (can follow v0.8.1 as v0.8.2).**

| Story | Size | Reads | Acceptance, in outline |
| --- | --- | --- | --- |
| A1 The catalog says what a practice picks | S | §3, 4.1; D89 | [unit] `practices.json` version 8 carries `places` for §3's rows; an unknown type or measure is ignored; all 51 keys are covered by a test that reads §3's groups |
| A2 Places beside the amount | L | §4.1, 4.2; D90, D92 | [widget] The row, its line and "Type a number instead", on Log work and Edit entry; the amount follows the ticks, measured on the entry's date; no row change for practices without `places`. [unit] `entry.amount_from` is written and cleared; `entry` is refused as a set name; `entry.` keys are left out of Details. [widget] "Same as last time?" ticks and never applies unasked |
| A3 Add a point from the list | M | §4.1; D92 | [widget] "Add a box here" with and without a position; back ticked; kept after a discard, and the form says so. [widget] The empty state's three lines for points, and the area's wording |
| A4 The report says what it leaves out | S | §4.7; D93 | [unit] The counts of place photos and property documents not included, and the plan files' sentence. [unit] Who did it and hours on an entry's line; D53 holds |

**Release 2: count once, and the map in the report (v0.9.0).**

| Story | Size | Reads | Acceptance, in outline |
| --- | --- | --- | --- |
| B1 A place counts once a year | L | §4.2, 4.3; D91 | [unit] `countedOnce` for §4.3's four cases, a place moved, resized, corrected, taken down and deleted, and an entry with no mark. [unit] Every reader of `evaluatePractice` gets entries through it (a source scan). [widget] "12 of 12 boxes · 2 entries"; the pick list's "counts once"; the Entry screen's "Update amount". [unit] A database with no marked entry gives v0.8.1's numbers everywhere |
| B2 Form lines from the map | M | §4.4 | [unit] Form file: `featureAny`, `placesAmount`; the nest box, bat house, raptor pole, stands and "Size:" lines. [unit] The two new types, each with a picture; an older build reads them as "Other point" (D16) |
| B3 The map page | L | §4.6; D93 | [unit] The fit; the page's tiles; all-or-plain; the credit; the section absent with nothing to draw. [unit] The PDF's size with 30 tiles, recorded. [manual] The owner's property, with and without saved imagery |
| B4 The key and close-up pages | M | §4.6 | [unit] Numbering, the key's rows and work lines, place notes and photos; which groups get a close-up, four at most |
| B5 Entries not tied to the map | S | §4.1 | [unit] The advice line and its list; never a block |

**Later, with schema v9:** a place's own facts (W3), "Target Species:"
and the watering kinds from the map (4.4), box-by-box checks
(`nest-boxes.md`), and drawing an area from Log work.

## 7. What was checked, and what wasn't

- Read: `nest-boxes.md` 5; `map.md` 3.3, 3.5, 3.6; `reports.md`'s map
  row; D1 to D88; the files cited above; `practices.json` for §3's units.
  §3's table was checked by script against the catalog: 51 keys, each
  once.
- Believed, not measured: that `pdf` embeds a JPEG tile without
  re-encoding it; the size of a map page. B3 measures both.
- Not run: `flutter analyze` and `flutter test`. This pass changes no
  code.
- Not recommended: making the map compulsory (1.1); a second kind of
  link for "worked" against "where" (one fact, one row, D19); storing a
  place's measure on the entry (D18); taking a screenshot of the map
  screen for the report (`map.md` 3.6).
