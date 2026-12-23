# Census and harvest records design

Written by the architect on 2026-12-12, at `sprint-07`'s first commit,
`e43b36e` (v0.6.0 released; schema v6). Line numbers are that commit's;
every reference also names what to search for.

> **Revision of 2026-12-12 for O75.** The owner accepted D57 to D65 (O74)
> and answered Q241 against the recommendation: "I think it should just
> stay in log work for consistency." (O75). So there is no "Census" row
> on Home, no tab and no Census screen. This revision moves what that
> screen held and changes nothing that is stored.
>
> - **6.1 is rewritten.** A count, an observation, another survey and a
>   harvest record are logged through "Log work" and its form, and are
>   listed, opened, changed and deleted as every entry is. A count in
>   progress is found again by a banner on Home and Entries. The herd
>   figures show on the count's own entry. Visible acres are managed
>   from the route's sheet on the map, and the species list from
>   Property details.
> - **What follows from it:** finding C10; 6.4 ("The practice", "Entries
>   made before v0.7.0", "Deletes"); 6.5; a sentence in 6.10; 6.11's row
>   for charts; 6.12; risks 7 and 14 and the new risks 15 and 16;
>   section 12; and a sentence each in sections 1, 2 and 7.
> - **Section 8:** Q240 to Q247 are marked answered (O74 to O81). Q248
>   is new: whether Home should also show the season's herd figures.
> - **Section 9:** S07-5, S07-6, S07-7 and S07-12 are rewritten; S07-8
>   to S07-11 change where their screens are; "other surveys" moved from
>   S07-10 to S07-7; S07-3 and S07-4 gain a line each; S07-7 now comes
>   before the forms. No story has gone and none is renumbered.
> - **No decision is amended.** D57 to D65 stand as accepted. Sections
>   5, 6.2, 6.3 and 6.6 to 6.9 are as they were: no table, column,
>   stored word, rule, figure, CSV column or fill rule changes.
>
> App code is the same at this revision's commit (`97504e0`) as at
> `e43b36e`, so the line numbers hold.

> **Round 3 (2026-12-12): the backlog's questions.** The analyst's
> backlog asked the architect Q249 to Q260
> (`docs/backlog/sprint-07.md`, "Open questions"). The answers are in
> its rows, and the CHECKs, the species file and the references are
> written out there under "The architect's answers in full". No decision
> is amended, no table or column changes, and nothing went to the owner.
> What the answers change or add here:
>
> - **6.9, a changed example (Q250).** `count`'s CHECK goes to
>   1,000,000,000, where the example reads 1,000,000. A CHECK can't be
>   widened later without rebuilding the table on every phone, and one
>   line can hold a roost or a bat flight of millions. The other ranges:
>   `quantity` 1 to 1,000,000; `temperature_f` -200 to 200; `wind_mph` 0
>   to 1,000; `age_years` 0 to 1,000; `weight_lb` over 0 to 1,000,000;
>   `route_miles` over 0 to 100,000; `visible_acres` as printed. The
>   wordings were run against SQLite 3.53.1 in a throwaway script.
> - **6.2, wind (Q254).** Eight compass points, so ten stored words:
>   `N`, `NE`, `E`, `SE`, `S`, `SW`, `W`, `NW`, `calm`, `variable`. The
>   value is the direction the wind blows from.
> - **6.2, the species file (Q251, Q253).** A group has a `name`. Every
>   species and class has a `singular` and a `plural` beside its name or
>   label, written out, because lower case is wrong for "Rio Grande
>   turkey" and "Ducks". `gameBird`, `waterfowl`, `predator`, `smallGame`
>   and `nongame` count with `count`: a group can move to a richer set
>   later with its stored lines still valid, and can't move back. `aged`
>   is used by no group in version 1. `formBox` is `deer` or `gameBirds`;
>   a turkey checks "Game birds". **A correction to 6.2's table:**
>   `sandhill_crane` is in `gameBird`, not `waterfowl`. TPWD's Outdoor
>   Annual defines waterfowl as "Ducks (including teal), geese,
>   mergansers, and coots. Does not include Sandhill Crane", and an
>   upland game bird as "Wild turkey, wild grouse, …"
>   (`https://tpwd.texas.gov/regulations/outdoor-annual/hunting/general-regulations/definitions`,
>   read 2026-12-12). A class key that a species' label set doesn't name
>   reads as the unknown class of 6.2's table. About gains no row (D39).
> - **6.1, 6.6 and 6.7, "90 deer" (Q252).** It was shorthand. The app
>   writes the species' own word ("90 white-tailed deer", "1 coyote"),
>   on the tile, in `censusSummary` and in the advice on 100 identified
>   deer. Each deer species has its own figures (D60); two species are
>   never added into one figure.
> - **6.1, "Start counting" on a saved count (Q249).** It shows on "Edit
>   entry" too, while the form's date is today and its end time is
>   empty. There it saves the form's changes (D41), sets the start time
>   only when the count has none, writes no position, moves
>   `census.activeRun` to that count and opens the tally; with a start
>   time already stored it reads "Continue counting". This is how a
>   second phone will join a count (D58).
> - **6.1, the tally (Q255).** The four buttons count the main species:
>   the first listed species whose group has `herdFigures`, else the
>   file's first such species. One pure function says which. Every other
>   species is a chip: a tap adds one `unidentified`; "Set the count"
>   sets the number the chip shows, the species' total, through its
>   `unidentified` lines.
> - **6.6, three field rules (Q258).** Age takes one decimal, the gross
>   score three. In `measurements` every value is a JSON number, and a
>   cleared measure's key is removed, never set to null. Not asked, and
>   found on the way: Temperature's reader takes a minus sign, which the
>   app's `readDecimal` (`core/domain/number_input.dart`) refuses.
> - **6.8, "Last changed at" (Q259).** The census file's column 26 is
>   the latest `updated_at` of the entry, the survey and its lines,
>   deleted lines included. The harvest file's column 27 is the later of
>   the entry's and the record's.
> - **6.3 rule 5 and S07-16, readings (Q260).** Readings are saved stop
>   by stop and the measurement applies as it stands. The stored list is
>   `[[left, right], …]` in whole yards, in route order with the start
>   first, and a stop is written only when both sides are valid, so the
>   list is always readable. No "finished" flag is stored.
> - **Section 13, the references' ids (Q257).** In `references.json`:
>   `tpwd_guidelines_epxt_appendix_a_census`,
>   `tpwd_guidelines_epxt_appendix_l`, `tpwd_guidelines_epxt_appendix_m`,
>   `tpwd_guidelines_epxt_census` (the complete guidelines at
>   `#page=35`) and `tpwd_deer_census_techniques` (at `#page=3`), named
>   after `ecoregions.json`'s `tpwd_guidelines_epxt` so that another
>   ecoregion's edition can be added beside them (risk 9). The five
>   files were fetched again on 2026-12-12 and each quote of section 5
>   that the advice uses was found on the page named.

Sprint 7 (v0.7.0) builds the MVP part of "Census and wildlife
observations": survey forms (CEN-1), the spotlight route and its runs
(CEN-3), the herd figures (CEN-4), harvest records (CEN-6), the species
list (CEN-7), the log entry a survey makes (CEN-8), the census and harvest
CSVs (the rest of RPT-4), and census in the year's report, which v0.6.0
left out (`docs/backlog/sprint-06.md`, "Out of scope for v0.6.0"). This
design says how, so that the later census features (CEN-2, CEN-5, CEN-9)
and Drive sync (SYN-3, SYN-4) need no migration that rewrites stored data
(O15).

It builds on the [foundations review](foundations-review.md), the
[map](map.md) and [map history](map-history.md) designs, the
[reports design](reports.md) and [D1 to D56](decisions.md).

## 1. Verdict

**The foundations take census without changing a single existing table,
provided nine things are decided before the first story (D57 to D65).**
Schema v7 is five new tables and nothing else: no column added to
`log_entries`, `photos` or `map_features`, and no stored row rewritten.
That is possible because v0.6.0 already has what a census record mostly
is: a log entry has a date, a plan practice, who did it, notes, map
features, photos, documents, where it was logged, a history and a place in
the 3-of-7 rule, the report and the CSV. So a survey or a harvest record
is designed as **a log entry with one detail row** (D57), and CEN-8
("nothing is entered twice") holds by construction rather than by a copy
that must be kept in step. Three more choices are expensive to change once
data exists or phones sync, and are made here against the requirements'
first sketch: counts are **lines that add up**, so a tap is saved when it
is made and two phones' tallies add instead of overwriting (D58); a
route's **visible acres are kept with the route, by date**, as places are
(D61), not copied onto each run; and species, classes and methods are
**permanent keys with data behind them** (D59), which needs the
`species.json` CLAUDE.md lists and the repository doesn't have. The herd
figures follow TPWD's published method, which pools the season (total
visible acres divided by total deer) rather than averaging ratios (D60).
No new package is needed. Since O75, census has no screen of its own: it
is logged through "Log work" and shown on the entry screens (6.1), which
suits D57 and changes no table and no decision.

## 2. What was checked

- **Requirements:** CEN-1 to CEN-9, the spotlight formula, MAP-2 to
  MAP-5, MAP-9, PHO-1, RPT-2 (section 5), RPT-4, LOG-1 to LOG-9, LOG-12,
  LOG-14, PLN-8, PLN-11, SYN-3, SYN-4, SYN-8, NFR-3 to NFR-5, NFR-8,
  NFR-14, NFR-15, and the data model's `CensusSurvey`, `CensusCount` and
  `HarvestRecord` (`docs/requirements.md`, "Data model").
- **Decisions:** D1 to D56 and O1 to O73. The ones this design leans on:
  D1 (derived ids), D2 (dates and minutes), D3 (deletes together), D5
  (the write path and registry), D6 (wire names), D7 (derived values), D8
  (CHECKs), D11 (validations), D13 (data files), D16 and D17 (tolerant
  reads), D19 (links), D27 (a per-property setting's shape), D35 to D38
  (places by date), D41 (a Save changes only what changed), D42 (form
  sessions), D45 (`WriteRefused`), D48, D51 to D55 (the report), D56
  (backups), O15, O18, O64.
- **Code:** `app/lib/core/data/tables/` (all 21 tables), the registry
  (`core/data/write/table_registry.dart`), `RowWriter`
  (`core/data/write/row_writer.dart`), `EntryService`
  (`core/data/entry_service.dart`), `FeatureService`, the upgrade
  (`core/data/database.dart:237`, `_upgrade`), `core/domain/`
  (`three_of_seven.dart`, `practice_progress.dart`, `entry_rules.dart`,
  `entry_validation.dart`, `map/placements.dart`, `map/geometry.dart`,
  `map/map_feature.dart`, `report/`), the form's file
  (`app/assets/forms/pwd_888.json`, part 7) and its parser
  (`core/catalog/form_file.dart`), the catalog
  (`app/assets/catalog/practices.json`, its ten census practices), the
  routes (`core/app/app_routes.dart`) and the shell (`app.dart:549`, four
  tabs).
- **TPWD's guidance,** fetched from tpwd.texas.gov on 2026-12-12 and read
  as data (section 5 and section 13).
- **For the revision of 2026-12-12 (O75):** `features/log/` (how
  `/log/new`, `/log/<id>` and `/log/<id>/edit` open, what the Log work
  form holds and how it saves; `entry_form_screen.dart` was not read
  line by line), `features/home/`, `features/plan/plan_screen.dart`,
  `features/properties/property_details_screen.dart` and
  `map_icons_row.dart`, `features/map/feature_sheet.dart`,
  `features/reports/report_screen.dart`, `core/widgets/entry_tile.dart`,
  `log_work_fab.dart` and `schedule_widgets.dart`, the router
  (`app.dart:350` to `:403`), and every caller of `AppRoutes.logPick`,
  `logPractice`, `entry` and `editEntry`. Nothing was run.
- **Two throwaway checks** outside the repository: SQLite's handling of
  text in an INTEGER column with and without a `typeof` CHECK, and TPWD's
  worked examples recomputed (section 6.3).

Not checked: anything on a phone (the tally at night, the screen staying
on, write latency per tap); the other ecoregions' editions of TPWD's
guidelines (section 11, risk 9); `pub.dev` beyond one package's metadata
(section 6.12).

## 3. What is sound and stays

| What | Where | Why it matters here |
| --- | --- | --- |
| A log entry already carries the date, practice, amount, who did it, notes, where it was logged, and has photos, documents and feature links | `core/data/tables/log_entries.dart`; `photos.dart`; `entry_features.dart`; `EntryService.add` (`entry_service.dart:61`) | A census record needs all of them and none again (D57) |
| Progress and 3-of-7 count entries by `practice_key`, whatever made them | `evaluatePractice` (`practice_progress.dart:119`); `evaluateThreeOfSeven` (`three_of_seven.dart:120`) | A run counts toward "Spotlight counts" with no rule changed |
| The form's census items are filled from entries: the box (`workLogged`), dates A, B and C (`workDate`), "Dates:" (`workDates`) | `pwd_888.json`, `census.spotlight`, `census.incidental`, `census.harvest_data` | They work for census entries the day those exist |
| A fill rule this build doesn't know is kept and fills nothing | `_fill` (`core/catalog/form_file.dart:251`) | Census's new rules are a data change (D65) |
| A spotlight route is already a line type, with a length worked out when shown | `MapFeatureType.spotlightRoute` (`map_feature.dart:45`); `lengthMeters` (`geometry.dart:559`) | CEN-3's line and length need no schema |
| A place is read for a date | `PlaceHistory.onDate` (`placements.dart:121`); D37 names "a census run's route" | A 2025 run keeps the 2025 route |
| The report's `census` section key is reserved and absent | `ReportSection.census` (`year_report.dart:50`); `report_layout.dart:93` | The section is added, not migrated (D51, D52) |
| One list of columns per exported record | `entry_columns.dart`; D54 | Two more lists, same writer |
| Soft deletes that take rows together, and their undo | `EntryService.softDelete` and `restore` (`entry_service.dart:133`, `:145`) | Census rows join the same delete (D3) |
| An app-owned platform channel behind an interface | `MainActivity.kt`; `core/platform/disk_space.dart` | Keeping the screen on needs no package (6.12) |

## 4. Findings, ranked by the cost of fixing them later

Each says what it is, why it matters, the change, and the cost now and
later.

### C1. A census record's shared facts need one home (high)

**What.** The requirements' data model gives `CensusSurvey` its own date,
observers and "linked log entry", and `HarvestRecord` its own date, hunter
and location (`docs/requirements.md`, "Data model"). A log entry has the
same facts: `start_date`, `performed_by`, feature links
(`log_entries.dart`, `entry_features.dart`). Built as sketched, every
survey stores its date twice.

**Why it matters.** Two copies drift: under SYN-4 one phone changes the
survey's date while another changes the entry's, and both edits survive in
different rows. D7 allows a copy only as a derived column, and a column's
role is per table in the registry (`table_registry.dart:402`,
`log_entries`): `start_date` can't be "shared for most rows, derived for
census rows". A third photo parent would also need the `photos` CHECK
rewritten (`photos.dart:102`, "exactly one of entry or feature"), which is
a table rebuild.

**Change.** D57: the entry owns what every piece of work has, the detail
row owns only what is census's, and the detail row's id is derived from
the entry's.

**Cost.** Now: none beyond designing it. Later: a migration that moves
values between tables and picks a winner where copies differ, on every
phone, after sync.

### C2. Counts stored as totals lose taps (high)

**What.** The sketch's `CensusCount` is "species, class, count": one
number per class, overwritten as the tally goes.

**Why it matters.** NFR "never lose an entry" and the brief's "nothing
lost if the app is closed or the phone locks mid-run" need each tap saved
when made. And SYN-4 merges a field by "the later one wins": two observers
tallying one run on two phones (the left and the right side of the truck)
would each write `does = 5` and `does = 7`, and the merge keeps 7 of the
12.

**Change.** D58: a count is the sum of its lines; a tap adds a line.

**Cost.** Now: one reading rule ("sum the live lines"). Later: no
migration could recover lost counts, and changing "one row per class" to
"lines" after rows have derived ids is a rewrite.

### C3. Visible acres on each run, or with the route (high)

**What.** The data model puts `visible acres` on `CensusSurvey`; CEN-3
says the route is saved "with its length and visible acres"; `map.md` 3.6
says "Visible acres is entered on the survey". TPWD measures it once per
route and reuses it "for several years unless significant changes in
vegetation has occurred" (section 5).

**Why it matters.** On the run, three runs hold three copies of one
measurement, a fix must be made three times, and the readings behind the
number (78 pairs for a 7.7 mile route) have nowhere to live. On the
feature as a plain column, a re-measurement in 2027 changes 2025's
figures, against D37.

**Change.** D61: rows that say "from this date, these visible acres",
with the route, read for the run's date.

**Cost.** Now: one small table. Later: moving a value from every run to
its route, guessing which runs shared a measurement.

### C4. Species and classes need permanent keys, and `species.json` doesn't exist (high)

**What.** CLAUDE.md's layout lists `assets/catalog/species.json`; the
folder holds `counties.json`, `ecoregions.json`, `practices.json` and
`references.json` only (foundations review F12 said so). The only species
in the database are free text (`plan_versions.target_species`,
`plan_versions.dart`).

**Why it matters.** Counts, harvest records, the CSV's values (D54) and
later the Sheet (SYN-8) and charts (CEN-9) join on a species. Names
change, are edited (CEN-7) and are translated (NFR-13); keys must not.

**Change.** D59: a bundled data file with permanent keys (D13), a
property's own species as rows, and class keys that don't depend on the
species.

**Cost.** Now: a data file and a table. Later: matching stored names to
keys by guesswork.

### C5. INTEGER and REAL columns accept text (medium)

**What.** v0.6.0's observations 3 and 35: `size_bytes` and `page_count`
take text and fractions, and a typed read of such a row throws. A range
CHECK doesn't help: in SQLite text compares greater than any number, so
`CHECK (n >= 0)` lets `'abc'` in (checked, section 2).

**Why it matters.** Census is mostly whole numbers. A new table can state
its types for free; an existing one needs a rebuild.

**Change.** D63: v7's tables state type and range together. The existing
tables stay the sync design pass's question.

**Cost.** Now: a few words per column. Later: a table rebuild for each
census table, or a tolerant reader for every number.

### C6. A two-hour count against "nothing is kept as a draft" (medium)

**What.** D31 says a form keeps no draft, and D42 gives a form one
session that ends in a write or a discard. A spotlight count runs for an
hour or more with the phone locking in between.

**Why it matters.** Held in a form, the count dies with the process. A
separate draft store would be a second representation of the same data,
with its own conversion and resume code.

**Change.** D62: the count is ordinary rows from "Start"; it isn't a
form.

**Cost.** Now: none. Later: rewriting the screen and its tests.

### C7. The CSVs' headers and values become permanent when v0.7.0 ships (medium)

D54. Section 6.8 fixes them: a long format for counts (one row per
survey, species and class) so a new species, class or method never needs
a new column.

### C8. The requirement's formula isn't quite TPWD's (low now)

The requirements' "visible acres on the route ÷ average deer counted per
run" equals TPWD's method only while every run has the same visible
acres. D60 uses TPWD's pooled form, which gives the same number in that
case and a defined one in the others (section 6.3).

### C9. "An end before its start" doesn't hold for a night count (low)

NFR-15 lists it among blocks, for dates. A count that starts at 10:40 PM
and ends at 12:50 AM is right. D64, and Q244.

### C10. The log feature must open census records without importing them (low)

D10: a feature imports `core/` and itself. Since O75 this is met by where
the code is, not by routing: the census forms, the tally and the entry's
census part are the log feature's own (6.1, 6.12), and which form opens
is a pure function in `core/domain/census/`. The map's "Visible acres"
and the properties' "Species" are reached through `AppRoutes`, as the
log and map features already reach each other.

## 5. What TPWD asks for

All from TPWD's own publications (section 13). Quotes are TPWD's words.

**The spotlight count** (Appendix L, "Conducting White-tailed Deer
Spotlight Surveys in Central Texas"; "Deer Census Techniques", PWD BK
W7000-083):

- **Visible acres** are "determined by taking a series of visibility
  readings along the designated route at 10th mile intervals": at each
  stop, how far a deer can be seen to the left and to the right, "up to
  maximum of 250 yards from the road", with a reading at the start too;
  every 2/10 mile on routes of 12 miles or more. "When conducting
  additional counts on the same census route, it is not necessary to
  retake visibilities. Visibility estimates may be used for several years
  unless significant changes in vegetation has occurred along the route."
- **The formula:** "Total yards of visibilities / number of 1/10mile
  stops +1 X Number of miles X 1,760 / 4,840 = Visible Acres", with the
  example "4,744 / 77 + 1 X 7.7 X 1,760 / 4,840 = 170.29 ac." That is
  the average strip width in yards times the route's length in yards,
  divided by the square yards in an acre ("Deer Census Techniques" says
  the same in words).
- **How many runs:** "Each route should be counted 3-4 times"; and from
  Appendix A, "A minimum of three counts, or a minimum of 15 surveyed
  miles, must be completed annually." The PWD-888 prints "Dates (3
  required)".
- **What is recorded:** "Record deer as bucks, does, fawns, or
  unidentified." "Unless all deer observed in a group can be identified
  by sex and age-class, record ALL these deer as unidentified." "Deer
  observed over 250 yds. from the vehicle should not be recorded."
- **How runs combine:** "Divide the total number of deer into the total
  number of visible acres observed to determine the number of acres per
  deer on the route. For example: 1,260 acres (one spotlight survey route
  counted 3 times with 420 acres of visibility) divided by 90 (total
  number of deer observed on one spotlight survey route counted 3 times)
  = one deer per 14.00 acres." So the season is pooled: every deer,
  unidentified included, over every run's acres.
- **The ratios** come from identified deer only: "179 does / 71 bucks =
  2.52 does per buck" and "107 fawns / 179 does = 0.59 fawns per doe";
  Appendix M: "divide the number of identified does by the number of
  identified bucks" and "identified fawns by the number of identified
  does", with "a minimum of 100 individual deer" identified if possible,
  and spotlight and daylight observations combined.
- **When and how:** August to early October; begin "one hour after
  official sunset"; 5 to 8 mph; not "during rain, high wind"; "Deer Census
  Techniques" adds winds under 20 mph and cloud cover under 50%.
- **Small tracts:** "Spotlight surveys are not a reliable method for
  determining white-tailed deer densities on small acreages" (the
  guidelines, "Census").

**Incidental observations** (the guidelines' Appendix F; Appendix M):
"recorded by sex, age (adult or fawn)"; "a simple form that has columns
for the date, bucks, does, fawns, and total"; the PWD-888 asks where from:
Feeders, Food plots, Blinds, Vehicle, Other.

**Harvest records** (Appendix A; Appendix F, "Records Management"):
"Collect all age, weight, and antler development data from harvested
deer. Age and sex information should be obtained from game birds and
waterfowl". As a minimum: "field dressed weight"; "antler measurements:
inside spread, number of points, main beam lengths, circumference of
antler bases"; age; "presence or absence of lactation (milk production)
of does". The PWD-888 asks which were kept: Deer, Game birds, Age,
Weight, Sex, Antler data, Harvest date.

**For deer, one method isn't enough** (Appendix A's note): "this will
require spotlight surveys, daylight or incidental observations, and
harvest data for all deer".

Two of TPWD's printed examples cut digits off instead of rounding:
170.2974 is printed as 170.29, and 107 / 179 = 0.5978 as 0.59 (Appendix M
prints 0.60 for 30 / 50). The app rounds (D60); the difference is one
hundredth and is named in the worked examples.

## 6. The design

### 6.1 What the user does

Rewritten on 2026-12-12 for O75. Each choice has its reason, marked
*Why*.

**Where census lives: in "Log work" and on the entry screens.** There is
no Census screen, no row on Home and no tab. A count, an observation,
another survey and a harvest record are logged, listed, opened, changed
and deleted as every entry is, by the routes every entry has: `/log/new`,
`/log/<id>` and `/log/<id>/edit` (`app.dart:366`, `:394`, `:399`). One
route is new: the tally, `/log/<id>/tally`.

**Logging one.** "Log work" and "Pick a practice" stay exactly as they
are (`core/widgets/log_work_fab.dart:22`,
`features/log/pick_practice_screen.dart:128`). What changes is the form
that `/log/new` shows (`EntryFormScreen`,
`features/log/entry_form_screen.dart:70`), by two rules:

1. **The practice says which form.** "Spotlight counts" opens the count's
   form, "Incidental observations" the observation's and "Harvest
   records" the harvest's: `censusFormFor`, one pure function of the
   practice's `catalogKey`, in `core/domain/census/`. *Why:* picking the
   practice already said what the work is, so nothing more is asked and
   a basic record stays within LOG-1's four taps.
2. **Every other census entry opens the Log work form as today, with one
   new row at its top: "Add counts or a harvest record".** That is
   unplanned census work ("Unplanned work", then "Census",
   `features/log/unplanned_activity_screen.dart:31`), a census practice
   typed by hand (it has no `catalogKey`), and the catalog's seven other
   census practices. The row asks which: Spotlight count, Observation,
   Other survey or Harvest record, and the form then shows that kind's
   fields. It shows while the form's activity is Census and "Date range"
   is off; once a kind is added, the activity stays Census. *Why a row,
   and not a new step after "Pick a practice":* the two pick screens
   don't change; a spotlight practice typed by hand can still hold a
   count; and the same row serves an entry made before v0.7.0 (6.4).

**The form is chosen at the route, not before it.** Five paths lead to
`/log/new`, and only one passes "Pick a practice". The others are Home's
"Scheduled in …" and "Overdue practices" rows and the Agenda's
(`logPracticeToday`, `core/widgets/schedule_widgets.dart:38`), the map
sheet's "Log work here" (`features/map/feature_sheet.dart:313`), and a
chore's notification, whose route is written out in
`core/domain/reminders/chore_reminders.dart:185` and may have been
scheduled by v0.6.0. Chosen at the route, each opens the right form with
no change of its own: "Log work here" on a spotlight route leads to a
count on that route, and on a stand to a harvest or a sighting there.

**A census form is the Log work form with a census part.** It has the
same title, the practice as its heading, "Save", the discard question
(D31, D42) and the entry's own fields. So "Counts toward" is not a
field: it is the practice that was picked, as for any entry. Three
things differ: a census form has one date and no "Date range";
"Performed by" reads "Observers" or "Hunter"; and on a count "Location
on map" reads "Route" and takes one line. The census part comes first;
the entry's amount ("Counts as", 6.4), hours, cost and receipts sit
under "More details". *Why not screens of their own:* an entry's hours,
cost and receipts stay editable once it has counts; there is one form
to keep right, not two that drift apart; and whatever an entry gains
later (a pin, a member, weather) reaches census with no work (D57).

**Entries.** A census entry is in the Entries tab, in Home's "Recent
entries" and in a map feature's "Log entries" like any entry. Its tile
(`core/widgets/entry_tile.dart`) gains a line ("90 deer: 14 bucks, 36
does, 22 fawns, 18 unidentified"), from a pure function. Tapping it
opens the Entry screen (`/log/<id>`,
`features/log/entry_screen.dart:36`), the one screen for every entry,
which gains a census part under the entry's fields: the counts by
species and class with the times and weather, or the harvest's fields,
and for a spotlight count the herd figures (below). "Edit entry" opens
`/log/<id>/edit`, which shows the form for what the entry **has**:
`censusKindOf`, a pure function of its detail row. A new entry's form
follows its practice; a saved entry's follows its rows. So a plain entry
under "Spotlight counts" from last year edits as the plain entry it is,
with rule 2's row, and gains no survey by being saved. *Why:* because
the screen at the route chooses, `openEntry` (`entry_tile.dart:17`) and
its three callers don't change, and no path can open the wrong editor
(risk 7). "Delete entry" is the Entry screen's (6.4).

**A spotlight count, at night from a truck.** "Log work", then
"Spotlight counts" (under "Recent" after the first time). The count's
form opens with three things first, each already filled in: the date
(today), the route (the last one used, or the one "Log work here"
named) and the observers (the last ones typed). Under them is **"Start
counting"**, then the counts table and the rest of the form. "Start
counting" saves the entry and the survey at once (D62), with the start
time and where the phone is (LOG-14), and puts the tally in the form's
place: three taps from Home. It shows while the count's date is today
and it has no end time. Typing the counts into the table and tapping
"Save" is how a past count is entered; there is no separate "Enter a
past count". TPWD's two counting rules show above "Start counting", as
advice with their source: a group that can't all be identified is
counted as Unidentified, and deer beyond 250 yards aren't counted.

The tally (`/log/<id>/tally`):

- **Always dark,** whatever the phone's theme: a black ground and dim
  text, built from the app's dark theme. The screen stays on while the
  tally shows (6.12).
- **Four buttons fill the lower two thirds:** Buck, Doe, Fawn,
  Unidentified, each showing its count. The whole button adds one, with a
  short vibration (Flutter's `HapticFeedback`), so it can be used without
  looking. Each is far above 48 dp (NFR-5) at every text size; the layout
  follows D47's rule that nothing is squeezed: at 200% text the top line
  scrolls, the buttons don't shrink.
- **Undo** is one bar above the buttons, naming the last tap ("Doe · 12 ·
  Undo"). A long press on a button opens "Set the count".
- **Other species** is a row of chips under the buttons ("Feral hog 2",
  "Coyote 1", "+"), each adding one.
- **The top line** shows the route, the time since the start and the
  total.
- **Nothing is confirmed while counting.** "Finish" (top right) asks
  once, stores the end time, and shows the count's entry (`/log/<id>`)
  with its form open on top for the weather and notes. Closing that
  form, saved or not, leaves the count's entry, which shows this count's
  figures and the season's. Leaving the tally any other way (back, a
  lock, a call, the app closed) loses nothing: every tap is already a
  saved row (D58, D62).

**A count in progress is found again in three places (D62).** A count is
in progress on this phone while `census.activeRun` (6.10) names a live
spotlight count with no end time; one pure function says so.

1. **A banner at the top of Home and of Entries:** "Count in progress ·
   North Loop · started 9:42 PM", with "Continue", which opens the
   tally. It is one widget in `core/widgets/`, as `LogWorkFab` is for
   the same two tabs, over a provider in `core/app/`. It shows only
   while a count is in progress and is not a way in to census. *Why this
   is the main way:* Home is what the app opens on after it was closed,
   and the banner doesn't depend on the year or the property the lists
   are showing. Listing the count first in Entries was the other
   candidate: that list is the shown year's, in one order (date, then
   when logged), so a count begun before midnight on Dec 31, or on
   another property, wouldn't be in it. The banner names the property
   when it isn't the current one.
2. **The count's own entry:** its tile carries an "In progress" chip,
   and its Entry screen has "Continue counting" as its first button.
3. **A new count's form** shows the same banner while another count is
   in progress, so "Log work" doesn't quietly start a second count for
   the same night (6.6's advice on two counts; risk 6). It advises and
   never blocks.

The app doesn't reopen the tally by itself when it starts: that would
race a tapped notification's route (D31), and the banner is one tap. If
the phone only locked, the tally is still on screen when it unlocks.

**The count's form** (a past count, and "Edit entry" on any count) is an
ordinary form (D31, D42): date, start and end time, route, observers, a
table of counts by species and class (number fields), temperature, wind,
cloud cover, weather notes, and the entry's notes, photos and other
fields.

**An observation:** date (today), "Observed from" (Feeder, Food plot,
Blind, Vehicle, Other), location on the map (the entry's features),
species and counts by class, notes, photos. **Another survey** (from
rule 2's row): the same form with a "Survey name", proposed from the
practice's description, and no "Observed from".

**A harvest record, in the field.** "Log work", then "Harvest records":
species (the last one used), a sex chip, the date (today), a large "Take
photo" button, and "Save". Without the photo that is four taps from
Home: "Log work", the practice, the sex, "Save". "Log work here" on a
stand sets where it was taken. "More details" opens age, weight, the
antler measurements (for a male of a species with antlers), "Lactating"
(for a female deer), number harvested (1), hunter (the last one typed),
location on the map, and notes.

**The herd figures (CEN-4).**

- **For each count:** on the count's Entry screen, under its counts: the
  route, its miles and its visible acres with the measurement they come
  from (risk 5), then acres per deer, bucks to does and fawns per doe,
  each absent figure with its reason (6.3).
- **For the season:** on the same screen, under the count's own figures:
  "2026 season · 3 counts", with the pooled figures (D60) for each deer
  species counted, last year's beside them, and the season's advice
  (6.6). The season is the calendar year of the count's date (O77).
  *Why here:* it is the screen "Finish" leads to, so the season shows
  beside the count that just changed it, and no screen has to be
  invented. The year's report stays the year-end place and needs nothing
  new: its review already shows the season in the form's part 7
  (`censusSummary`, 6.7; `features/reports/report_screen.dart:408`), and
  the PDF has the Census section.
- **Considered and not recommended:** the 3-of-7 card's Census row
  (`features/home/three_of_seven_card.dart:52`) is one word of state per
  activity, and a density there would read as part of the rule. Home's
  practice row (`features/home/practice_row.dart`) belongs to one
  practice, while the season pools every spotlight count of the year,
  whichever practice it counts toward and unplanned ones too; and the
  row has no room for TPWD's note on small acreages (6.6). The plan
  screen (`features/plan/plan_screen.dart:224`) shows a plan version,
  not a year. Whether Home should also carry one line is Q248.
- **D10:** both blocks are widgets of `features/log/`. Their numbers
  come from one provider in `core/app/` that calls 6.3's functions, the
  functions the report's section calls (D60, D65). If Q248 puts a line
  on Home, that widget moves to `core/widgets/` and nothing else
  changes.

**Routes and visible acres (CEN-3): on the map, with the route.** A
route is a line feature, so its visible acres are managed from its sheet
on the Map tab (`features/map/feature_sheet.dart`). A spotlight route's
sheet gains a line ("420.00 visible acres, from the beginning", or
"Visible acres not measured yet") and a "Visible acres" button beside
"Where it's been" (`_Buttons`, `:1072`). The button opens "Visible
acres" (`/map-features/<id>/visible-acres`, a screen of
`features/map/`): the route's measurements by date, newest first. "Add a
measurement" takes either the visible acres as a number, or the
visibility readings: a list of stops, each "left" and "right" in yards,
with the app's running total and TPWD's formula shown. The count's form
reaches the same screen through `AppRoutes`: under "Route", the advice
"Acres per deer needs the route's visible acres." carries "Add visible
acres". That is also how a line of another type gets its first
measurement; its sheet has the button from then on. There is no list of
routes of its own: the form's "Route" picker lists the property's lines,
spotlight routes first, each with its miles and its visible acres on the
count's date, and a route is drawn on the Map tab as today. *Why the
map:* the route's shape, where it has been and its acres by date are
then in one place, so a route that was redrawn is seen beside the acres
that no longer match it (6.5).

**Species (CEN-7): in Property details, and in the picker.** Property
details gains a "Species" row after "Map icons"
(`features/properties/property_details_screen.dart:169`), built like it
(`features/properties/map_icons_row.dart`): "6 listed", opening
"Species" (`/properties/<id>/species`, a screen of
`features/properties/`). The list: the species shown in pickers first,
then the rest of the bundled list, each with a switch, and "Add a
species" (a name and a kind). *Why not Settings:* the app's settings
(Reminders, Backup and restore) are the phone's, for every property; the
species list is one property's shared rows (D59), as its map icons are
(D27). And no one has to leave a form for it: the forms' picker shows
the listed species, then "More species" (the rest of the bundled list;
picking one lists it), then "Add a species".

**Routes** (in `core/app/app_routes.dart`). Used as they are:
`logPractice`, `logUnplannedWork`, `entry`, `editEntry`. New:
`tally(entryId)`, `routeVisibility(featureId)` and `species(propertyId)`.
Not built: a census screen's route, a census record's own view and edit
routes, and "new survey" and "new harvest" routes.

**As for any work,** "Log work" shows once the property has a plan
(`features/home/home_screen.dart:180`,
`features/log/entries_screen.dart:78`).

**What the screens follow from the start:** a form session (D42); a Save
that gives the write path what it opened with (D41, as that decision asks
of every later form); `WriteRefused` for a refused write (D45); and after
a wait, the route check D48 will scan for.

### 6.2 The data model

Schema v7 adds five shared tables. Every one has the common columns and
`property_id` (D14). No existing table changes. The ranges in these
tables are what the forms accept (6.6); each column's CHECK states its
type and a wider range that can never be wrong (6.9; D8, D63).

```
log_entries 1 ── 0..1 census_surveys 1 ── * census_counts
log_entries 1 ── 0..1 harvest_records
map_features (a line) 1 ── * route_visibility
properties 1 ── * property_species
```

**`census_surveys`: what a survey has beyond its entry.**

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | `derivedId(['census_surveys', log_entry_id])` (D1): one survey per entry, on every phone |
| `property_id` | text, FK | set once | |
| `log_entry_id` | text, FK `log_entries` | set once | The entry it belongs to |
| `method` | text | set once | `spotlight`, `incidental`, `custom`. No list CHECK (D17): CEN-2 adds names |
| `method_name` | text, null | shared | A custom survey's name, 100 characters at most |
| `start_minute`, `end_minute` | integer, null | shared | Minutes after midnight (D2), 0 to 1439 |
| `observed_from` | text, null | shared | `feeder`, `foodPlot`, `blind`, `vehicle`, `other`. No list CHECK |
| `temperature_f` | integer, null | shared | -60 to 140 |
| `wind_mph` | integer, null | shared | 0 to 200 |
| `wind_direction` | text, null | shared | `N`, `NE`, … `NW`, `calm`, `variable`. No list CHECK |
| `cloud_cover_pct` | integer, null | shared | 0 to 100 |
| `weather_notes` | text, null | shared | 200 characters at most |

Not here, on purpose: the date, the observers, the notes, the route, the
photos, the practice and the amount. They are the entry's (6.4).

**`census_counts`: lines that add up (D58).**

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | UUID v4, always |
| `property_id` | text, FK | set once | |
| `survey_id` | text, FK `census_surveys` | set once | |
| `species_key` | text | set once | A catalog key or a custom key (D59) |
| `class_key` | text | set once | `adultMale`, `adultFemale`, `young`, `adult`, `unidentified`. No list CHECK |
| `count` | integer | shared | 0 to 9,999 |

The count of a species and class in a survey is the sum of its live
lines. Only `count` and `deleted_at` ever change on a line.

**`harvest_records`: what a harvest has beyond its entry.**

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | `derivedId(['harvest_records', log_entry_id])` |
| `property_id` | text, FK | set once | |
| `log_entry_id` | text, FK `log_entries` | set once | |
| `species_key` | text | shared | |
| `quantity` | integer | shared | 1 to 999, default 1: one deer, or a bag of birds of one kind |
| `sex` | text, null | shared | `male` or `female`, with a CHECK: the list can't grow (D17). Null is not recorded |
| `age_years` | real, null | shared | 0 to 40; a deer's is 0.5, 1.5, … |
| `age_class` | text, null | shared | `juvenile`, `adult`. No list CHECK |
| `weight_lb` | real, null | shared | Over 0, up to 3,000 |
| `weight_kind` | text, null | shared | `fieldDressed`, `live`. No list CHECK |
| `lactating` | integer, null | shared | 0 or 1 (Q246) |
| `measurements` | text | shared | A JSON object of numbers by permanent key, `{}` by default; `json_valid` |

Merge groups: `{age_years, age_class}` and `{weight_lb, weight_kind}`.
`measurements` is one merge field, as a shape is (D15): one person
measures one animal at one time. Its keys in v0.7.0, all inches except
the points: `points_left`, `points_right`, `inside_spread_in`,
`main_beam_left_in`, `main_beam_right_in`, `base_left_in`,
`base_right_in`, `gross_score_in`. A turkey's beard or a hog's tusks are
new keys later, with no migration. A key this build doesn't know is kept
and shown as it is; a Save that changes one measure writes the stored
object with that key changed, never a rebuilt one (D16).

**`route_visibility`: a route's visible acres, by date (D61).**

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | The route's first row: `derivedId(['route_visibility', map_feature_id])`; later rows UUID v4 (as D35's placements) |
| `property_id` | text, FK | set once | |
| `map_feature_id` | text, FK `map_features` | set once | The route, a line |
| `effective_from` | text, null | shared | A work date; null means from the beginning (D35) |
| `visible_acres` | real, null | shared | Entered: over 0, up to 999,999 |
| `readings` | text, null | shared | A JSON list of `[left, right]` yards; `json_valid` |
| `route_miles` | real, null | shared | The miles driven while reading; over 0, up to 999 |
| `notes` | text, null | shared | 2,000 characters at most |

Merge group: `{visible_acres, readings, route_miles}`, so a measurement
merges whole; `effective_from` is its own field, as a placement's date is.

**`property_species`: the property's species list (CEN-7; D27's shape).**

| Column | Type | Role | Notes |
| --- | --- | --- | --- |
| `id` | text | set once | `derivedId(['property_species', property_id, species_key])` |
| `property_id` | text, FK | set once | |
| `species_key` | text | set once | A catalog key, or `custom.` and a UUID v4 for the property's own |
| `name` | text, null | shared | A custom species' name, 60 characters at most; null for a catalog species (its name is the file's, never stored) |
| `species_group` | text, null | shared | A custom species' kind (a group key of the file); null for a catalog species |
| `listed` | integer, null | shared | 1 shown in pickers, 0 not; null means the file's default |

A row is never deleted by the app: "remove" writes `listed = 0`, so a
count never points at a species with no name.

**The species file,** `assets/catalog/species.json` (D13: `format` 1,
`version` 1, its source and date). Three lists, all with permanent keys:

- **`classLabels`:** what each class key is called for a kind of animal.
  `deer`: Buck, Doe, Fawn, Unidentified. `turkey`: Gobbler, Hen, Poult,
  Unidentified. `hog`: Boar, Sow, Piglet, Unidentified. `sexed`: Male,
  Female, Young, Unidentified. `aged`: Adult, Young, Unidentified.
  `count`: one class, Unidentified, labeled "Count".
- **`groups`:** `deer` (labels `deer`, herd figures, antler measures, the
  form's "Deer" box), `hoofed` (`sexed`), `hog`, `turkey` and `gameBird`
  and `waterfowl` (the form's "Game birds" box), `predator`, `smallGame`,
  `nongame`, `other` (`count`).
- **`species`:** key, name, group, and whether it is listed by default.
  Proposed, for the analyst to check against TPWD's species pages, as the
  practices were (`docs/catalog/practices-review.md`):

| Group | Species (listed by default in bold) |
| --- | --- |
| `deer` | **white-tailed deer**, mule deer, axis deer, fallow deer, sika deer |
| `hoofed` | pronghorn, javelina, aoudad, blackbuck, nilgai |
| `hog` | **feral hog** |
| `turkey` | **Rio Grande turkey**, eastern turkey |
| `gameBird` | **bobwhite quail**, scaled quail, **mourning dove**, white-winged dove |
| `waterfowl` | ducks, geese, sandhill crane |
| `predator` | **coyote**, bobcat, gray fox, raccoon, striped skunk, mountain lion |
| `smallGame` | cottontail rabbit, black-tailed jackrabbit, fox squirrel |
| `nongame` | nine-banded armadillo, Virginia opossum, songbirds |

A catalog key never starts with `custom.` (a test holds it).
`plan_versions.target_species` stays free text; nothing in census reads
it.

**Reading tolerantly (D16, D17).** None of these stops a list, a figure
or a report, and none is rewritten:

| A row holds | It reads as |
| --- | --- |
| A `species_key` in neither the file nor the property's rows | "Unknown species", in the survey's own totals, in no species' figures |
| A `class_key` this build doesn't know | Counted in the species' total (so in acres per deer), in no ratio, labeled "Other" |
| A `method` this build doesn't know | "Other survey": listed, its counts shown, no method's rules applied |
| An `observed_from`, `age_class`, `weight_kind` or `wind_direction` it doesn't know | Not recorded, for rules and the form; the stored word in the record's own view |
| `readings` that aren't a list of pairs of numbers | No readings: the entered acres apply, else none |
| A `measurements` value that isn't a number | That measure not recorded |
| A survey or harvest row whose entry is deleted or missing | Not there (6.10) |

**Stored and computed.** Stored: what a person counted, measured or
typed. Computed, each by one pure function and never stored (D7, D18,
D51): a survey's totals; a run's route, its length and its visible acres;
every herd figure, per run and per season; a season's miles; last year's
figures beside this year's; an entry's census line.

**The registry** (`table_registry.dart`) gains the five tables with the
roles above, and these rules for the sync design pass:

- `census_surveys`, `harvest_records`: the id is derived from
  `log_entry_id`; `property_id` is the entry's; the entry's activity is
  `census`; an entry has at most one of the two; a live row whose entry is
  deleted takes the entry's `deleted_at` (D3).
- `census_counts`: `property_id` is the survey's; a deleted survey's
  lines take its `deleted_at`.
- `route_visibility`: the feature is a line of the same property; a
  deleted feature's rows take its `deleted_at`, as its placements do; a
  row with neither acres nor readable readings says nothing and is
  ignored.
- `property_species`: the id is derived; a custom key has a name.

History (`changes`): `census_surveys` and `harvest_records` keep every
field's changes, as their entry does (LOG-9); `census_counts` keeps
`count`; `route_visibility` keeps its date and its measurement.

### 6.3 The rules

Pure functions in `core/domain/census/`, with no clock, no Flutter and no
Drift (D10). Every one takes plain values and is tested with the examples
below.

**A run's route and its acres (D61, D37).**

1. The run's route is its entry's linked feature that is a line, when
   exactly one is linked. With none, the run has no route. With several
   (two phones each changed the route), it has no single route until one
   is unlinked, and 6.6 says so. A feature's kind never changes (D15), so
   this reading can't change under a rename or a new type.
2. The route's shape is its place on the run's date
   (`PlaceHistory.onDate`, `placements.dart:121`); its mapped length is
   `lengthMeters` of that shape (`geometry.dart:559`).
3. The measurement in effect is the route's last live `route_visibility`
   row, in D35's order (date, none first; then created; then id), whose
   date is none or on or before the run's date.
4. The run's miles are the measurement's `route_miles` when it has them,
   else the mapped length.
5. The run's visible acres are, from that measurement: with readable
   readings, `sum of (left + right) / number of readings × miles × 1,760
   / 4,840`; else its `visible_acres`; else none. "Number of readings" is
   TPWD's "stops + 1": the start is a reading.

**Example A (TPWD's own).** 7.7 miles, 78 readings (77 stops and the
start) totaling 4,744 yards: 4,744 / 78 = 60.82 yards average; × 7.7
miles × 1,760 = 824,240 square yards; / 4,840 = **170.30 acres**. TPWD
prints 170.29 (section 5).

**What counts as "deer counted".** For one species: every live line of
that species in the run, whatever its class: bucks, does, fawns,
unidentified and any class this build doesn't know. Every spotlight run
of the year is a run for every species: a run in which no deer was
tallied is a run with zero deer, and its acres count.

**The figures (D60),** for a set of runs: one run for the run's own
figures, the year's spotlight runs for the season's. The year is the
calendar year of the entry's start date, as everywhere else.

- **Acres per deer** = the visible acres of the runs that have them,
  added up, divided by the deer of those same runs, added up. Absent when
  no run has acres, or when those runs counted no deer.
- **Bucks to does** = does (`adultFemale`) divided by bucks
  (`adultMale`), over all the runs, shown as "1 : 2.57". Absent unless
  both are above zero; the two counts always show.
- **Fawns per doe** = fawns (`young`) divided by does. Absent with no
  does. Zero fawns gives 0.00, which is a finding, not a gap.
- **With daylight observations:** the same two ratios over the spotlight
  runs and the year's incidental observations together, on a second line
  when the year has any, as Appendix M combines them. Density never uses
  them.
- **Rounding:** once, when shown, to two decimals, half up, from the
  unrounded sums. A ratio of two whole counts is rounded in whole-number
  arithmetic; acres per deer to hundredths, half up on its shortest
  decimal text, so 2.675 gives 2.68 (corrected on 2026-12-13 with S07-3
  AC6: `practice_progress.dart`'s `(value * 100).round()` gives 2.67
  there; QA Sprint 7 round 1, observation 4). Per-run figures are never
  averaged.
- **An absent figure is absent:** never 0, never infinity, never "N/A"
  in a number's place. The line says why: "No deer counted", "No visible
  acres for this route", "No does identified".

**Example B (TPWD's own).** One route with 420 visible acres, counted
three times: 28, 35 and 27 deer.

| Run | Acres | Deer | Acres per deer |
| --- | --- | --- | --- |
| Aug 12 | 420 | 28 | 15.00 |
| Aug 26 | 420 | 35 | 12.00 |
| Sep 9 | 420 | 27 | 15.56 |
| **Season** | **1,260** | **90** | **14.00** |

1,260 / 90 = 14.00, TPWD's figure. The average of the three runs' own
figures would be 14.19; it is not used. The requirements' formula (420 /
30 deer per run) also gives 14.00 here, because the acres don't change.

**Example C: the ratios.** The season's 90 deer were 14 bucks, 36 does,
22 fawns and 18 unidentified. Bucks to does: 36 / 14 = 2.571… → "1 :
2.57". Fawns per doe: 22 / 36 = 0.611… → "0.61". The 18 unidentified are
in the 90 and in neither ratio. 72 identified is under TPWD's 100, which
is advice (6.6).

**Example D: a run with no deer.** Runs of 420 acres counting 12, 0 and
9: the second run reads "No deer counted" and has no figure of its own;
the season is 1,260 / 21 = 60.00 acres per deer. Leaving the empty run
out would give 40.00, which overstates the herd.

**Example E: a run without visible acres.** Run 1: 420 acres, 30 deer.
Run 2: no route, 25 deer (10 does, 4 bucks). Acres per deer = 420 / 30 =
14.00, labeled "from 1 of 2 counts"; the ratios use both runs.

**Example F: the route was measured again.** 420 acres until a
measurement dated Sep 1 gives 380. Runs on Aug 10 (30 deer), Aug 24 (28)
and Sep 12 (25): (420 + 420 + 380) / (30 + 28 + 25) = 1,220 / 83 = 14.70.
Next year's runs read 380; this August's keep 420.

**Example G: no does, or no bucks.** 3 bucks, 0 does, 2 fawns: "3 bucks,
0 does" with no ratio, and fawns per doe "No does identified".

**Example H: a single run.** The season is that run. The advice says one
of three counts is done (6.6).

**A run's length in time** is `(end − start)` modulo 24 hours: 10:40 PM
to 12:50 AM is 2 h 10 min. The run belongs to the date it started.

**A season's miles** are its runs' miles added up (for TPWD's 15 miles).

### 6.4 CEN-8: a survey and its log entry

**One entry for each run, each observation, each other survey and each
harvest record** (D57). A season of three counts is three entries, as
TPWD's "3 counts" and the form's dates A, B and C are three pieces of
work.

**Who owns what.**

| Fact | Lives on | In the census form it is |
| --- | --- | --- |
| Date | `log_entries.start_date` (= `end_date`) | "Date" |
| What it counts toward | `log_entries.practice_key`, `activity` = `census` | The form's heading: the practice picked in "Log work" (6.1) |
| Amount toward the plan's target | `log_entries.amount`, `unit` | "Counts as" (below) |
| Observers, or the hunter | `log_entries.performed_by` | "Observers", "Hunter" |
| Notes | `log_entries.notes` | "Notes" |
| The route; where it was seen or taken | `entry_features` (D19) | "Route", "Location on map" |
| Photos, documents | `photos.log_entry_id`, `documents.log_entry_id` | "Photos" |
| Where the phone was, and when | `logged_*`, `created_at` (LOG-14) | "Logged on site" |
| The plan version | `plan_version_id`, derived (D7) | — |
| Method, times, weather, observed from | `census_surveys` | their fields |
| Counts | `census_counts` | the tally, the table |
| Species, sex, age, weight, measures | `harvest_records` | their fields |

**Saving.** One service, `CensusService` in `core/data/` (D10: a service
owns a write across repositories), writes the entry, the detail row, the
links, the lines and the photos in one transaction, through the existing
repositories and `RowWriter`. A census form's Save gives it the values
the form opened with beside the values now, and only the fields that
differ are written (D41); the route and the counts are saved as what was
added, changed and removed.

**The counts table's Save (D58).** For each species and class whose
number the user changed, the difference is written against the lines as
stored then: a rise adds one line holding the difference; a fall lowers
the pair's lines, newest first, deleting a line that reaches zero, and
stops at zero. So a tally still running on another phone keeps adding,
and the form never replaces a total.

**The amount** is the entry's own field, what counts toward the plan
practice's target in the practice's unit (LOG-3). The form proposes it
once: 1 for a run, an observation or a survey when the unit is `each`;
the number harvested when the unit is `head` or `each`; the run's miles
when the unit is `miles`; otherwise blank. The user can change it under
"Counts as". It is not worked out again afterwards, so it is a person's
statement like any entry's amount, not a derived copy.

**The practice** is the one picked in "Log work", as for any entry
(6.1; revised for O75). It is the form's heading, and the form neither
chooses nor changes it. A practice's `catalogKey` (`spotlight_counts`,
`incidental_observations`, `harvest_records`) says which form a new
entry opens with. For unplanned census work (PLN-11), the entry's "What
was done" is proposed as the kind's fixed words ("Spotlight count",
"Incidental observation", "Census survey", "Harvest record") when it is
empty, and stays the user's. Nothing blocks (NFR-15).

**3 of 7 and the plan.** Nothing changes. `evaluatePractice`
(`practice_progress.dart:119`) counts the practice's entries and their
amounts, so "Spotlight counts, 3 each" reads "2 of 3 each" after two
runs and Done after three, and Census is Met. A census practice with no
target is In progress until marked Done by hand (LOG-5), as today.
Unplanned census work is flagged and doesn't count (Q1), as today.

**Entries made before v0.7.0.** A census entry logged as plain work stays
a plain entry and counts as it did: its "Edit entry" form is the plain
one, whatever its practice (6.1). The row "Add counts or a harvest
record" on it adds the detail row (its id comes from the entry's): of
the practice's kind when the `catalogKey` names one, and of the kind the
user picks otherwise. So last August's entries can get their counts
without being entered again and without a migration.

**Edits.** Any field is changed in one place: the date on the entry, the
weather on the survey. Changing the date to another year moves the run to
that year's season, and the plan version follows as for any entry.

**Deletes.** There is one delete: the entry's. `EntryService.softDelete`
(`entry_service.dart:133`) takes the survey, its lines and the harvest
record with the photos and documents, all with one `deleted_at` (D3), and
`restore` brings back the rows that share it. "Delete entry" on the Entry
screen is the only way to it (6.1), and its question names the counts
that go with the entry, as it names the photos today. A survey is never
deleted apart from its entry in v0.7.0.

**Under sync** (6.10): the detail row can't be doubled (its id is
derived), no fact can disagree with itself (it has one home), and lines
only add.

### 6.5 The map

- **The route** is a line feature of type `spotlightRoute` (MAP-2), drawn
  with the existing tool. Any line can be a run's route; the picker lists
  spotlight routes first.
- **Its length** is worked out from its shape (D18) and shown in miles
  (`lengthLabel`, `geometry.dart:599`). The miles a measurement records
  (`route_miles`, the odometer's) are a person's statement beside it;
  when the two differ by more than a tenth, the route's "Visible acres"
  screen says so (O18) and blocks nothing.
- **Its visible acres** are the measurements of 6.2 and the rule of 6.3:
  entered, or worked out from readings by TPWD's formula. They are
  managed from the route's sheet on the Map tab, which opens "Visible
  acres" (6.1; since O75 there is no list of routes apart from the map).
  The readings screen shows each step of the arithmetic.
- **A route changed by the map's history.** A run reads the route's shape
  on its own date (D37), so "It changed" on the route in 2027 leaves
  2026's runs their length, and "Fix the outline" corrects every year it
  held, as for any feature (D40). The acres don't follow a shape: they
  are measured. So when the route's latest shape is dated after its
  latest measurement, the route's sheet, its "Visible acres" screen and
  the runs after that date advise measuring again; the old acres still
  apply until then.
- **A route deleted** ("it should never have been on the map", D38) takes
  its measurements with it, and its runs then have no acres. "No longer
  there" keeps both. The remove box already offers "No longer there"
  first (O49).
- **Where an observation or a harvest was** is the entry's "Location on
  map": the stand, feeder or food plot (MAP-5), with the entry's logged
  position as evidence (LOG-14) and each photo's own position (PHO-2). A
  stand's sheet then lists its harvests and sightings, and the year
  filter shows the route and the stands with census work, with no change
  to the map (MAP-4, MAP-9). An exact pin is the entry's own later column
  (`log_entries.location`, `map.md` 3.6, LOG-2), which will serve every
  entry, census included (Q245).
- **The entry's link opens the route as it was** on the run's date
  (`AppRoutes.mapFeature(on:)`, `app_routes.dart:40`), as it does for any
  entry.

### 6.6 What blocks and what advises (NFR-15)

**Blocks** are a value's own shape and range, checked as the user types
(NFR-14), by the form and again by the repository (D11); a refused write
is `WriteRefused` with the reason `invalid` (D45). For the backlog's
field table:

| Field | Rule |
| --- | --- |
| Date | Required; a real date; not in the future (the entry's existing rule, `entryDateError`) |
| Start and end time | Each a time of day, or empty. **An end earlier than the start is not an error:** the count ended after midnight (Q244) |
| A count | A whole number, 0 to 9,999 |
| Survey name (another survey) | Required; 100 characters at most |
| Observers, hunter | 100 characters at most (`maxPerformedByLength`) |
| Notes | 2,000 characters at most (`maxNotesLength`) |
| Temperature | A whole number, -60 to 140 °F |
| Wind | A whole number, 0 to 200 mph |
| Cloud cover | A whole number, 0 to 100 |
| Weather notes | 200 characters at most |
| Species (harvest) | Required |
| Number harvested | A whole number, 1 to 999 |
| Age | 0 to 40 years |
| Weight | Over 0, up to 3,000 lb, one decimal |
| Antler points, each side | A whole number, 0 to 50 |
| Spread, beam, base | 0 to 99.9 inches, up to three decimals (eighths) |
| Gross score | 0 to 500 inches |
| Visible acres | Over 0, up to 999,999, two decimals |
| A visibility reading | A whole number of yards, 0 to 999, each side |
| Miles driven | Over 0, up to 999, two decimals |
| A measurement's date | A real date, not in the future |
| A custom species' name | Required; 60 characters at most |

A survey with no counts saves: zero deer is a result.

**Advice** never stops a save. Each is a pure function that returns
`Advice` with its source, or "Recommendation" with a reason (D11):

| Advice | When | Source |
| --- | --- | --- |
| "1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed miles, each year." | The year has a spotlight run or a spotlight practice, fewer than 3 runs and under 15 miles | Appendix A, "Spotlight Counts" |
| "Acres per deer needs the route's visible acres." | A run with no route, or a route with no measurement on its date | Appendix L |
| "This count names two routes. Remove one." | Several lines linked (6.3, rule 1) | Recommendation |
| "Two counts of North Loop on Aug 12. If they are one count, delete one: each adds its acres." | Two live runs, same route, same date | Recommendation |
| "TPWD: readings go no farther than 250 yards from the road." | A reading over 250 | Appendix L |
| "The map's line is 7.42 miles; this measurement says 8.40." | They differ by more than a tenth | Recommendation (O18) |
| "The route changed on Jun 1, 2027, after its visible acres were measured. Measure again." | The latest shape is dated after the latest measurement | Recommendation; Appendix L ("unless significant changes") |
| "72 deer identified. TPWD recommends at least 100 for the ratios." | Fewer than 100 identified in the season's ratios | Appendix M |
| "TPWD: spotlight counts aren't a reliable way to estimate deer density on small acreages." | Beside every acres per deer figure, as a note | The guidelines, "Census" |
| "Wind 25 mph. TPWD: winds under 20 mph." "Cloud cover 80%. TPWD: under 50%." | A run's weather over either | "Deer Census Techniques" |
| "This count ran 9 h 40 min. Check the times." | A run longer than 6 hours | Recommendation |
| "TPWD asks for the age, weight and antler data of every deer harvested." | A deer's harvest record without one of them; the report's list counts them | Appendix A, "Harvest Data Collection" |
| "For deer, TPWD asks for spotlight counts, daylight or incidental observations, and harvest data together." | The year has deer census work of only one or two of the three | Appendix A's note |
| The entry's existing advice: unplanned work, a year the plan doesn't cover, a retired practice | As for any entry | As today |

Not built: a check of the start time against sunset (it needs the sun's
position), and anything about humidity or the moon.

### 6.7 The report and the form

**The model.** `ReportInputs` (`report_inputs.dart:230`) gains the year's
and the year before's census records: surveys with their lines, harvest
records, the routes' measurements and the species' names. `buildYearReport`
adds `ReportSection.census` (`year_report.dart:50`) when the year has a
live survey or harvest record, built with 6.3's functions; with none the
section is absent from the model, the index and the build's `sections`
(D52). Nothing is stored: a rebuilt 2026 report reads 2026's rows, the
route as it was and the measurement then in effect (D51, D37). Its title
is "Census" (`reportSectionTitle`, `report_layout.dart:86`), after "Work
by activity", as RPT-2's order has it.

**What the section shows,** as `layoutReport` blocks:

1. **Spotlight counts.** For each route: its name, miles and visible
   acres, and where the acres come from ("from 78 visibility readings,
   measured Jul 20, 2026" or "entered, in effect from the beginning").
   Then a table, one row per run: date, start to end, deer by class,
   total, acres per deer. Then the season's line and its figures, and the
   same figures for last year beside them when last year has any
   ("compared with last year", RPT-2).
2. **Incidental observations.** A table: date, observed from, species,
   counts by class. Then the ratios with daylight observations.
3. **Other surveys.** Each: date, name, species and counts.
4. **Harvest records.** A table: date, species, number, sex, age, weight,
   points and spread, hunter. Then totals by species and sex.
5. **The advice** that applies, with its sources.

Every table cell is a date, a number or a value of 100 characters or
fewer, so D53's 200-character rule for cells holds; observers, weather
notes and notes are blocks of their own under their table. Census photos
are the entry's, so they are already in "Work by activity" and the photo
appendix; the entry's line there ends "See Census".

**The form's part 7.** The census items are filled from entries today.
Census adds six fill rules to the form's file: a data change (`version`
2, `format` 1), because a build that doesn't know a rule keeps it and
fills nothing (`_fill`, `form_file.dart:251`). "The item's records" are
the year's live surveys or harvest records whose entry counts toward the
item's practices, the same entries `workLogged` counts; unplanned census
work fills nothing by itself (O64).

| Field | Today | From v0.7.0 | Gives |
| --- | --- | --- | --- |
| `census.spotlight.species` | An answer | `censusSpecies` | "White-tailed deer, Feral hog": the species counted, most first |
| `census.spotlight.route_length` | An answer | `routeLength` | "7.70 miles"; with several routes, each by name |
| `census.spotlight.visibility` | An answer | `routeVisibility` | "420.00 visible acres"; with several, each by name |
| `census.spotlight.date_a`, `_b`, `_c` | `workDate` | No change | The first three runs' dates |
| `census.spotlight.additional` | `workSummary` | `censusSummary` | "3 counts, 23.10 miles, 1,260 visible acres, 90 deer: 14.00 acres per deer; bucks to does 1 : 2.57; 0.61 fawns per doe. See Census." |
| `census.incidental.species` | An answer | `censusSpecies` | |
| `census.incidental.feeders`, `.food_plots`, `.blinds`, `.vehicle`, `.other` | Answers | `observedFrom` (`from`) | Checked when an observation was made from there |
| `census.incidental.dates` | `workDates` | No change | |
| `census.incidental.additional` | `workSummary` | `censusSummary` | "14 observations, 96 deer identified: …" |
| `census.harvest_data.deer`, `.game_birds` | Answers | `harvestHas` (`what`) | Checked when a record's species is a deer, or a game bird (the group's form box) |
| `census.harvest_data.age`, `.weight`, `.sex`, `.antler_data`, `.harvest_date` | Answers | `harvestHas` (`what`) | Checked when any record has it |
| `census.harvest_data.additional` | `workSummary` | `censusSummary` | "6 records: 4 white-tailed deer (1 buck, 3 does), 12 mourning dove. See Census." |
| The "Species" blanks of the other census items | Answers | `censusSpecies` | For another survey logged under that practice |

With no census record behind an item, `censusSummary` gives
`workSummary`'s sentence, so a plain entry reads as it did in v0.6.0. A
year's answer still wins over the app's value (D50). These fields are
marked `carry`, so an answer typed for 2026 is copied to 2027. (Updated
on 2026-12-23, D13-1: once this year's counts give a value, it prints
and the copied one gives way. Only a copied "Additional Information"
still prints over the app's summary, and the review's advice says so.)

### 6.8 The CSVs

Two more lists of columns in `core/domain/report/` (D54), written by the
same writer as the entries'. Headers and order are permanent from v0.7.0;
a column is only added at the end; a fixed list's values are never
reworded and only grow.

**Census counts, version 1.** One row per survey, species and class (the
sum of its lines), by date, then when logged, then species. A survey with
no counts gets one row with no species and a count of 0, so a run with no
deer is in the file.

| # | Header | Type | Value |
| --- | --- | --- | --- |
| 1 | Date | date | |
| 2 | Survey | text | "Spotlight count", "Incidental observation", "Other survey". The list grows with CEN-2 |
| 3 | Survey name | text | Another survey's name |
| 4 | Practice | text | As the entries' column 4 |
| 5 | Plan status | text | As the entries' column 5 |
| 6 | Map features | text | The route or location: names joined with "; " |
| 7 | Start time | text | "21:42", 24 hours, as entered |
| 8 | End time | text | |
| 9 | Observers | text | |
| 10 | Observed from | text | "Feeder", "Food plot", "Blind", "Vehicle", "Other" |
| 11 | Temperature (F) | number | |
| 12 | Wind (mph) | number | |
| 13 | Wind direction | text | "N", "NE", … "Calm", "Variable" |
| 14 | Cloud cover (%) | number | |
| 15 | Weather notes | text | |
| 16 | Route miles | number | The run's miles (6.3), two decimals |
| 17 | Visible acres | number | The run's visible acres, two decimals |
| 18 | Species | text | The name |
| 19 | Species key | text | The catalog key or the custom key |
| 20 | Class | text | "Adult male", "Adult female", "Young", "Adult", "Unidentified", "Other" |
| 21 | Class label | text | The species' own word: "Buck", "Doe", "Fawn" |
| 22 | Count | number | |
| 23 | Notes | text | |
| 24 | Photos | number | How many |
| 25 | Logged at (UTC) | instant | |
| 26 | Last changed at (UTC) | instant | The entry's or the survey's, the later |
| 27 | Entry ID | text | |

No figure is exported: acres per deer and the ratios can be worked out
from columns 17 and 20 to 22, and a stored figure would go stale (D51).

**Harvest records, version 1.** One row per record, by date, then when
logged.

| # | Header | Type | Value |
| --- | --- | --- | --- |
| 1 | Date | date | |
| 2 | Species | text | |
| 3 | Species key | text | |
| 4 | Number | number | |
| 5 | Sex | text | "Male", "Female" |
| 6 | Age (years) | number | |
| 7 | Age class | text | "Juvenile", "Adult" |
| 8 | Weight (lb) | number | |
| 9 | Weight type | text | "Field dressed", "Live" |
| 10 | Antler points (left) | number | |
| 11 | Antler points (right) | number | |
| 12 | Inside spread (in) | number | |
| 13 | Main beam left (in) | number | |
| 14 | Main beam right (in) | number | |
| 15 | Base circumference left (in) | number | |
| 16 | Base circumference right (in) | number | |
| 17 | Gross score (in) | number | |
| 18 | Lactating | yes or no | |
| 19 | Hunter | text | |
| 20 | Map features | text | |
| 21 | Practice | text | |
| 22 | Plan status | text | |
| 23 | Logged on site | yes or no | As the entries' column 12 |
| 24 | Notes | text | |
| 25 | Photos | number | |
| 26 | Logged at (UTC) | instant | |
| 27 | Last changed at (UTC) | instant | |
| 28 | Entry ID | text | |

**The files:** "2026 census counts - Home Ranch.csv" and "2026 harvest
records - Home Ranch.csv", beside "2026 entries - Home Ranch.csv". "Export
CSV" shares the entries file always and each of the other two when it has
rows, in one share sheet: `ShareSheet` (`core/platform/share_sheet.dart:10`)
gains a method for several files, which `share_plus` already offers. The
Sheet's "Census" and "Harvest" tabs (SYN-8) are later written from the
same two lists.

### 6.9 The migration from schema v6

One step, `_from6To7`, in the existing upgrade (`database.dart:237`): one
transaction, with the foreign key check, written with `make-migrations`
(D9). It creates the five tables and their indexes and does nothing else:
no existing table changes, no row is rewritten, no id is made.

- **Indexes:** `census_surveys` by `log_entry_id` and by `property_id`;
  `census_counts` by `survey_id`; `harvest_records` by `log_entry_id` and
  by `property_id`; `route_visibility` by `map_feature_id`;
  `property_species` by `property_id`. No UNIQUE (D8): the derived ids
  make a second row impossible from this app.
- **CHECKs (D8, D63).** Each INTEGER or REAL column states its type with
  its range, for example `CHECK (typeof(count) = 'integer' AND count
  BETWEEN 0 AND 1000000)` and `CHECK (visible_acres IS NULL OR
  (typeof(visible_acres) = 'real' AND visible_acres > 0 AND visible_acres
  <= 10000000))`. The range in a CHECK is the widest that could ever be
  true, so a later version that widens a form is not refused by an older
  phone; 6.6's narrower ranges are the validations (D11). Fixed by
  definition and stated exactly: minutes 0 to 1439, cloud cover 0 to 100,
  `sex` in `male`, `female`, the two yes-or-no columns. Text keys are
  non-blank; `measurements` and `readings` are `json_valid`, and
  `measurements` is an object; `effective_from` has the placements' date
  shape. No CHECK lists a method, a class, a species or a group (D17), and
  none spans two merge fields.
- **Tests:** the generated schema test for v6 to v7; a v6 database with
  entries, photos and features opens at v7 with every row unchanged; the
  registry test (`tableRegistry` lists every table and column); each
  CHECK refuses text, a fraction and an out-of-range value, and accepts
  null where the column allows it.
- **Backups (D56):** v0.7.0 writes schema version 7, so v0.6.0 refuses a
  v0.7.0 backup as made by a newer version, and v0.7.0 restores a v0.6.0
  backup through this step. The backup's `format` doesn't change: no new
  kind of file is added (census photos are entry photos).

### 6.10 Sync, soft deletes and backups

Nothing here is built in Sprint 7; it is what the model is shaped for.

| When | What happens |
| --- | --- |
| Two phones add counts to one run | Each tap is its own line (a UUID v4), so both phones' lines arrive and the totals add (D58) |
| Two phones change one line's count | One field; the later wins, the earlier is in the history (SYN-4) |
| One phone lowers a total in the form while another tallies | The form wrote a difference (6.4), so the other phone's lines still add |
| Two phones make "the" survey for one entry ("Add counts or a harvest record" twice) | One row: the id is derived from the entry's (D57) |
| One phone changes a run's date, another its weather | Different rows and fields; both survive |
| Two phones change a run's route | Two links arrive; the run reads as having no single route and says so (6.3, 6.6). Nothing is silently wrong |
| One phone deletes the entry while another adds counts | The entry, the survey and the lines known then share one `deleted_at`. A line that arrives later for a deleted survey is read as not there; the sync pass gives it the survey's `deleted_at` (6.2's rules) |
| A survey arrives before its entry, or without it | Not shown until the entry is there. An entry without its survey is a plain entry meanwhile |
| Two phones each start their own run for the same count | Two runs, each with part of the deer and all of the acres. The same-route, same-date advice names them (6.6); the user deletes one or moves its counts |
| Two phones first measure one route | One row, by its derived id; the measurement merges whole |
| A count's species was added on another phone | The key reads as "Unknown species" until the `property_species` row arrives; nothing is rewritten |
| A newer version's method, class or measure reaches an older one | Listed and kept, by 6.2's table (D16, D17) |
| Roles (USR-4) | Editors log census: the role check attaches at the write path (D5). Species and measurements follow the feature's rule: Owners and Editors |

Deletes follow D3 throughout: an entry takes its census rows, a survey
its lines, a feature its measurements; a restore clears the rows that
share the stamp. The start-up file sweep needs nothing: census adds no
file of its own.

**Which run this phone is tallying** is a local setting,
`census.activeRun` (the entry's id), never shared, never synced, and in
`SettingKeys.clearedByRestore` (`local_settings_repository.dart:65`): a
restored database is another phone's. A value that names no live run is
ignored and cleared. It is what the count-in-progress banner reads
(6.1).

### 6.11 Later features

| Feature | What it needs | Settled now by |
| --- | --- | --- |
| Camera, aerial, nest box, bird point and track surveys (CEN-2) | A new `method` name and form each. Counts by station: a nullable `map_feature_id` on `census_counts` (lines already have their own ids, so a station never collides with a total). Aerial's "percent surveyed" and the like: nullable columns on `census_surveys` | D17 (methods), D58 (lines), D59 |
| Browse surveys (CEN-2) | Plants and percent use, not animals and counts: a table of its own, hanging off the same `census_surveys` row | D57 |
| The camera survey's estimate (CEN-5) | Lines by station and class, plus a class for "unique" animals or a nullable `tally_kind`; the estimate is a pure function beside 6.3's | D58, D60 |
| Charts year over year (CEN-9) | 6.3's functions called once per year; nothing stored. Where they show is that design's question: since O75 there is no Census screen to put them on | D60 |
| Drive sync (SYN-3, SYN-4) | 6.10 and the registry's rules | D57, D58, D61 |
| The Sheet's Census and Harvest tabs (SYN-8) | 6.8's two lists, written as raw values | D54, D65 |
| Where each deer was seen along the route; a route recorded by GPS (NFR-8) | Nullable position columns on `census_counts`; a line's time is already its `created_at`. A recorded route is an ordinary line, simplified before it is stored (`map.md` 3.6) | D58 |
| A pin for a sighting or a harvest (LOG-2) | `log_entries.location`, for every entry (`map.md` 3.6) | D57 |
| Weather filled in when online (LOG-12) | It can propose the survey's weather fields; what the observers recorded stays theirs | — |
| Entry search (LOG-11), restore (LOG-10) | A census record is an entry: found and restored with it | D57, D3 |
| Members as observers or hunter (USR-4) | The entry's "who did it" gains a member, once, for every entry | D57 |
| Game-camera photo import (PHO-9) | Photos on an entry; species tags are a table of their own then | D57 |
| The report's map page (RPT-6) | The year's routes are features of the year's map already | D37 |
| TPWD's intensity by ecoregion (LOG-13) | 6.6's "3 counts or 15 miles" becomes one row of that data | D64 |
| Spanish (NFR-13) | Labels come from the species file and the screens; stored keys and the CSVs' words don't change | D59, D54 |
| Screen readers (NFR-10) | Each tally button's label says its class and count | — |
| The Play Store | No new permission: keeping the screen on needs none | 6.12 |

### 6.12 Layers and packages

**Where the code goes (D10).** Revised for O75: there is no
`features/census/`.

- `core/domain/census/`: the records as plain values, 6.3's rules, 6.6's
  validations and advice, `censusFormFor` (a new entry's form, from its
  practice), `censusKindOf` (a saved entry's kind, from its detail row),
  the rule for a count in progress, the entry's census line. Pure Dart.
- `core/domain/report/`: the two column lists; the section's model.
- `core/catalog/`: `species.dart` and its provider, as the other files'.
- `core/data/tables/` and `repositories/`: one each per table;
  `core/data/census_service.dart`. `EntryService` takes the census rows
  in its delete and restore; `FeatureService.softDelete`
  (`feature_service.dart:28`) takes a route's measurements.
- `core/app/`: the three new routes; the census providers (this phone's
  count in progress; a year's season figures).
- `core/widgets/`: what more than one feature shows: the
  count-in-progress banner (Home and Entries), the entry tile's census
  line and "In progress" chip (`entry_tile.dart`), and the species
  picker with "Add a species" (the log forms and the Species screen).
- `core/platform/screen_awake.dart`: an interface with a fake in tests.
- `features/log/`: the census parts of the Log work form and of the
  Entry screen, and the tally, in a folder of their own
  (`features/log/census/`), one file per kind. The Log work form
  (`entry_form_screen.dart`, 1,456 lines) gains one place for a census
  part and is otherwise left alone: the part gives its inputs to the
  form's one session (D42), and a form with a part saves through
  `CensusService` (6.4), a form without through `EntryService` as today.
- `features/map/`: the route sheet's line and button, and "Visible
  acres".
- `features/properties/`: the "Species" row and screen.
- `test/core/layers_test.dart` needs no change: no feature imports
  another.

**Packages: none new.**

- **Keeping the screen on** during a tally is one method on the app's own
  channel in `MainActivity.kt`, beside the one that reads free space
  (`core/platform/disk_space.dart`): it sets and clears Android's
  `FLAG_KEEP_SCREEN_ON`, which needs no permission. The alternative is
  the package `wakelock_plus`: its publisher is fluttercommunity.dev, not
  flutter.dev, dart.dev or tools.dart.dev, so it would need the owner's
  approval, and its 1.8.2 (2026-10-22) declares `package_info_plus`,
  `dbus`, `win32`, `web` and its own platform interface besides Flutter.
  Not recommended: about ten lines of Kotlin do the same (Q242).
- **The vibration** on a tap is `HapticFeedback`, in Flutter itself.
- **Sharing several files** is `share_plus`, already approved.

## 7. Proposed decisions

**Accepted by the owner on 2026-12-12 (O74)** and recorded in
`docs/design/decisions.md`, under "From the census design". The revision
for O75 amends none of them: O75 moves screens, and D57 to D65 are about
what is stored, how it is worked out and how a count is saved. "The
screen" in D60 and D65 is now the count's Entry screen.

| # | Decision | Consequences |
| --- | --- | --- |
| D57 | A census record is a log entry with one detail row. A survey (`census_surveys`) or a harvest record (`harvest_records`) belongs to exactly one entry, and its id is derived from the entry's (D1). The entry owns what every piece of work has: the date, the practice, the amount, who did it, the notes, the places (its features), the photos and documents, and where it was logged. The detail row owns only what is census's. No fact is stored in both, and the amount is proposed once, never worked out again. Deleting or restoring the entry takes the detail rows with it (D3); there is no survey without its entry. (C1; CEN-8, PHO-1) | Nothing is entered twice and nothing can disagree with itself. The 3-of-7 rule, practice progress, the form's boxes and dates, "Logged on site", the entries CSV, the map's lists and the photo appendix work for census with no change. No existing table changes. A later pin, member or weather on the entry serves census too. |
| D58 | Counts are lines that add up. A `census_counts` row is one line: a survey, a species, a class and a whole number, with a UUID v4, never a derived id. The count of a species and class in a survey is the sum of its live lines. A tally adds a line for each tap; a form writes the difference it was given. Only a line's count and its deletion ever change. (C2; SYN-4, NFR-4) | A tap is saved when it is made, so a closed app or a locked phone loses nothing. Two phones' tallies of one run add. A station, a time or a position per line is a nullable column later. Every reader sums. |
| D59 | Species, classes, methods and measures are permanent keys with data behind them. Species come from a bundled data file (D13) with groups that say how a species is counted and measured; a property's own species and its choices are rows (`property_species`, D27's shape), a custom key is `custom.` and a UUID, and a row is unlisted, never deleted. The five class keys don't depend on the species; what a class is called does. Methods, classes and the other lists that will grow are text with no list CHECK, read with a fallback and never rewritten (D16, D17). A harvest's measurements are one JSON object of numbers by key, one merge field, whose unknown keys are kept. (C4; CEN-7) | A new species, class, method or measure needs no migration and isn't refused by an older phone. Names can be corrected or translated without touching a count. A count never points at a species with no name. |
| D60 | Herd figures are worked out, never stored (D7, D51), by pure functions in `core/domain/census/`, by TPWD's method: acres per deer is the visible acres of the runs that have them, added up, over those runs' deer, added up, with every deer of the species counted, unidentified included, and a run with no deer counting its acres. The ratios use identified deer only. A figure whose divisor is zero is absent, never zero or infinite. Rounding is once, when shown, to two decimals, half up; per-run figures are never averaged. (C8; CEN-4) | The screen, the report, the form and a later chart give one number. A corrected count, route or measurement reaches every figure. The requirement's formula is the special case with equal acres. |
| D61 | A route's visible acres are kept with the route, by date: rows of `route_visibility` that each say "from this date (or from the beginning), these visible acres", entered or worked out from visibility readings by TPWD's formula; the route's first row has an id derived from the feature's (as D35). A run reads its route's shape and its visible acres for the run's own date (D37). The run's route is its entry's one linked line (D19), and no column repeats it. Nothing resolved is stored. A deleted route takes its measurements (D38). (C3; CEN-3) | A measurement is entered and fixed once. A route measured again or redrawn leaves earlier runs their figures, and a 2025 report rebuilt later uses 2025's. The readings behind the acres can be shown as evidence. |
| D62 | A count in progress is ordinary rows, not a draft and not a form. "Start" saves the entry and the survey; each tap saves a line; "Finish" stores the end time. Which run a phone is tallying is a local setting, never shared. The tally screen is dark whatever the theme and keeps the screen on through the app's own platform channel, behind an interface in `core/platform` (D10). It adds to D31 and D42, which stand for every census form. (C6; NFR-4, NFR-5) | One representation of a count, whether it is being made, was interrupted or is edited a month later. Resuming is reading the rows. No package is added. |
| D63 | From schema v7, a new table's INTEGER and REAL columns state their type and their range in one CHECK, because a range alone lets text in. The range in a CHECK is the widest that could ever be true; a form's narrower range is a validation (D8, D11). Existing tables stay the sync design pass's question. (C5; v0.6.0 observations 3 and 35) | A typed read of a census row can't throw on a value from a backup or another phone, at no migration cost. The sync design pass decides the older tables knowing the new ones are done. |
| D64 | NFR-15 for census. What blocks is a value's own shape: a count that isn't a whole number in range, a number out of range, a length, a required species, date or survey name, a date in the future. TPWD's method is advice with its source and never stops a save: three counts or 15 miles, 250 yards, wind and cloud, 100 identified deer, the data asked of each deer harvested, several methods for deer. A count that ends after midnight is not an end before its start. A mismatch between related records (a route's two lengths, a route changed after it was measured, two counts of one route on one date, a run with two routes) is advice that names it (O18). (C9) | A count made at night in bad weather on a short route is still saved. Every later check has one list to join. |
| D65 | Census reaches the report and the exports through what exists. The `census` section is built in `YearReport` by the same functions as the screen and is absent with nothing behind it (D52). The form's census items are filled by fill rules named in the form's file, a data change; unplanned census work fills nothing by itself (O64). Census counts and harvest records each have one list of columns (D54): counts in a long format, one row per survey, species and class, with no stored figure. (C7; RPT-2, RPT-4, RPT-9) | The screen, the PDF and the CSV can't disagree. A new species, class or method never needs a new CSV column. An older build still reads the form's file. |

## 8. For the owner

Q240 to Q247 were answered by the owner on 2026-12-12; the answers are
O74 to O81 in [decisions.md](decisions.md). Q248 is new, from the
revision for O75, and is the only open question.

**Answered:**

| # | Question | Recommended | The owner's answer |
| --- | --- | --- | --- |
| Q240 | Accept D57 to D65? In short: a count or a harvest is a log entry with its counts attached, so nothing is typed twice; every tap of a count is saved at once; a route's visible acres are kept with the route and can be measured again later without changing earlier years; the species list can grow; and the herd figures follow TPWD's published method. | **Yes to all nine** | **O74: Yes to all nine.** |
| Q241 | Where should census live: a "Census" row on Home that opens its own screen, with counts and harvests also started from "Log work" (recommended), or a fifth tab at the bottom? | The Home row and "Log work": census is busy for a few months a year, and "Log work" is already where work is logged | **O75: Neither.** "I think it should just stay in log work for consistency." Counts, surveys and harvests start from "Log work" and are listed with the other entries. 6.1 is rewritten for it |
| Q242 | During a spotlight count the screen should stay on. May the app do this with about ten lines of its own Android code, as it already does to read free space (recommended)? The other ways are a package from another publisher, which needs your approval and brings five more, or leaving it to the phone's own screen timeout. | **The app's own code** | **O76: The app's own code.** No new package |
| Q243 | A year's census is the calendar year, like everything else in the app. So a deer taken on Jan 3, 2027 is in 2027's report, though it belongs to the 2026 hunting season. Is that right for now? | **Yes.** The PWD-888 is for a calendar year. A "hunting season" view can come with the charts (CEN-9) and needs no stored change | **O77: Yes.** |
| Q244 | A count that starts at 10:40 PM and ends at 12:50 AM: the app would read the end as the next morning and save it, where the general rule blocks "an end before its start". OK? | **Yes.** It belongs to the night it started. Over 6 hours it advises checking the times | **O78: Yes.** |
| Q245 | For where a deer was taken or seen, is "at Stand 3" (a feature on the map) enough for v0.7.0, with the photo's own position and where the phone was when it was logged? An exact pin dropped on the map would come later, for every kind of entry at once (LOG-2). | **Yes, features now and the pin later** | **O79: Yes.** No pin in v0.7.0 |
| Q246 | Two fields beyond CEN-6 that TPWD's guidelines ask for or mention: whether a doe was lactating ("presence or absence of lactation"), and an antler gross score. Add them to the harvest record? Both are optional when entering. | **Yes to both.** The lactating column costs nothing now and a migration later | **O80: Yes to both,** optional when entering |
| Q247 | Which species should a new property's pickers show first? Proposed: white-tailed deer, feral hog, Rio Grande turkey, bobwhite quail, mourning dove and coyote, with about 25 more one switch away and "Add a species" for anything else (6.2). | **As proposed;** you review the list on the phone | **O81: As proposed.** The owner reviews the list on the phone |

**Open:**

| # | Question | Recommended | Assumed meanwhile |
| --- | --- | --- | --- |
| Q248 | With census kept in "Log work", the season's herd figures (acres per deer, bucks to does, fawns per doe, with last year's beside them) show on each spotlight count's own entry, under that count's figures, and in the year's report. Should Home show them too, as one line under the plan's census practices ("White-tailed deer · 3 counts · 14.00 acres per deer") that opens the latest count? | **Not in v0.7.0.** Home is about the plan's progress and already says "2 of 3" for the counts; the figure needs TPWD's note on small acreages beside it, which a line has no room for. Adding the line later is one widget and stores nothing | No line on Home |

## 9. Proposed stories

For the analyst. Small stories in build order; each says what it delivers
and where the risk is. S07-1 to S07-4 are the foundation and come first,
in that order. S07-7 is next: it makes the place for a census part in
the Log work form and on the Entry screen, which S07-8 to S07-12 fill.
S07-5 and S07-6 touch other features and can be built beside it. S07-8,
S07-10 and S07-11 can then be built two at a time; S07-9 and S07-12
need S07-8; S07-13 and S07-14 need the forms; S07-15 follows S07-13,
whose model it reads; S07-16 and S07-17 are independent and last.

**Changed by the revision for O75:** S07-5, S07-6, S07-7 and S07-12 are
rewritten. S07-8 to S07-11 keep what they deliver and change where it
shows. "Other surveys" moved from S07-10 to S07-7. S07-3 and S07-4 gain
a line each. No story has gone and none is renumbered; the "Routes and
visible acres" list and the Census screen are no longer built.

### S07-1 Schema v7: the five census tables

**Delivers:** 6.2's tables, 6.9's step, the registry's entries and rules,
the derived-id helpers in `core/domain/ids.dart` (`censusSurveyId`,
`harvestRecordId`, `firstRouteVisibilityId`, `propertySpeciesId`), the
row-to-value mappers with 6.2's tolerant reads, and 6.9's tests.

**Risky parts:** every table, column and stored word is permanent from
the release (D6): the analyst copies them from 6.2 letter for letter and
QA compares. The CHECKs' wording (D63): one test per CHECK. The id
helpers' parts are a wire format (`ids.dart`'s header). Nothing may touch
an existing table.

### S07-2 The species file

**Delivers:** `assets/catalog/species.json` (6.2), its loader and
provider in `core/catalog/`, a test over the bundled file (keys unique
and permanent in shape, none starting with `custom.`, every group and
label set known), the source and date in the file, and
`docs/catalog/species-review.md` with what was checked against TPWD.

**Risky parts:** keys and group keys are permanent. Which species are in
a game bird group decides a box on the form. The owner reviews the list
(Q247).

### S07-3 The census rules

**Delivers:** `core/domain/census/`: a run's route, miles and visible
acres for its date (6.3, rules 1 to 5); the figures (D60) per run and per
season, with daylight observations; a run's length in time; a season's
miles; the totals from lines; the difference a counts table's Save writes
(6.4); `censusFormFor` (a new entry's form, from its practice),
`censusKindOf` (a saved entry's kind, from its detail row) and the rule
for a count in progress (6.1). Unit tests are Examples A to H, each
number as printed.

**Risky parts:** the edge cases are the story: zero deer, zero does, zero
bucks, no acres, one run, a measurement dated after a run, two routes, a
route not on the map on the run's date, unknown classes and species.
Rounding half up without floating-point surprises. Both time zones run.
No clock, no Flutter, no Drift.

### S07-4 Saving, deleting and restoring a census record

**Delivers:** the five repositories and `CensusService`: add and update a
survey or a harvest record with its entry, links, lines and photos in one
transaction; adding a detail row to an existing plain entry (6.1's row
"Add counts or a harvest record"); the tally's add and undo;
`EntryService.softDelete` and `restore` taking census rows;
`FeatureService.softDelete` taking a route's measurements; validations
called by the repositories (D11); `WriteRefused` (D45); updates that
write only what changed from the opening values (D41).

**Risky parts:** a failure anywhere writes nothing. Delete and restore
are symmetric, including a restore after another delete. The amount is
proposed and never rewritten. A census row's `property_id` is its
entry's. An update under an open form: a field changed underneath
survives a Save of another field.

### S07-5 The species list (CEN-7)

**Delivers:** Property details' "Species" row and the "Species" screen
(`features/properties/`; 6.1): listed species first, a switch each, "Add
a species" (name and kind); its route; and the picker the forms use
(`core/widgets/`), with "More species" and "Add a species" in it.

**Risky parts:** "remove" unlists and never deletes. A custom species'
key is made once. Two species with one name are advised, not blocked.
The picker and "Add a species" are shared by two features, so they are
in `core/widgets/` (D10), and the picker is tested by itself: the forms
come later.

### S07-6 Routes and visible acres (CEN-3)

**Delivers:** on the Map tab, a spotlight route's sheet line and its
"Visible acres" button; the "Visible acres" screen (`features/map/`;
6.1): a route's measurements by date; "Add a measurement" with entered
acres; the mapped length beside the measured miles; the route and
measurement advice of 6.6; its route in `AppRoutes`. The list "Routes
and visible acres" is not built (O75).

**Risky parts:** which measurement a date reads (D35's order, "from the
beginning" first) and saying it plainly on the screen. The first row's
derived id. A route deleted or "no longer there". Which measurement the
sheet's line names when the map shows a past year: the one in effect on
the date the map shows the route for. The sheet's buttons wrap, and one
more squeezes nothing (D47). A line of another type shows the button
only once it has a measurement.

### S07-7 Census in "Log work" and on the entry screens

Was "The Census screen and the ways in"; rewritten for O75.

**Delivers:** the frame every census form uses, proven with the simplest
kind. The form chosen at `/log/new` by the practice (`censusFormFor`)
and at `/log/<id>/edit` by what the entry has (`censusKindOf`). A place
for a census part in the Log work form, with its inputs in the form's
one session (D42) and its Save through `CensusService` (S07-4). The row
"Add counts or a harvest record" and its choice of kind, on a new entry
and on a saved plain one. The kind "Other survey" whole: a survey name
and the counts table, which S07-8 and S07-10 reuse. A place for a census
part on the Entry screen, showing the counts. "Delete entry" naming the
counts that go with it. The entry tile's census line. The row offers the
other three kinds as their stories land.

**Risky parts:** D10: all of it is `features/log/`, `core/widgets/`,
`core/app/` and `core/domain/census/`; there is no `features/census/`.
`entry_form_screen.dart` is 1,456 lines and three later stories each add
a kind: the census part is a widget with a file per kind, so those
stories don't change one file at once. Every path to `/log/new` opens
the right form, with a test each: "Pick a practice", Home's scheduled
and overdue rows, the Agenda, "Log work here", and a chore
notification's route as v0.6.0 wrote it. A saved entry's form follows
its rows, not its practice: a plain entry under "Spotlight counts" edits
as plain and gains no survey by being saved. A Save of the entry's
fields doesn't touch the counts, and the reverse (D41). The row hides
while "Date range" is on or the activity isn't Census. The tile's line
comes from one query for the list, not one per row (NFR-3). D48's check
after every wait. If it is too large for one story, its second half (the
Entry screen's part, the delete and the tile's line) becomes a story
numbered after S07-17.

### S07-8 The count's form (CEN-1, CEN-3)

**Delivers:** the count's part of the Log work form, for a new count, a
past count and "Edit entry": start and end time, "Route", observers, the
counts table, weather, and "Counts as"; the count's part of the Entry
screen (times, route, weather); the validations and advice of 6.6, with
"Add visible acres" on the route's advice.

**Risky parts:** the counts table saves differences (6.4). An end after
midnight (O78). "Route" is the entry's one linked line (D61): the form
changes that link only, other features the entry names stay (D41), and
the route arrives set from "Log work here". Its picker lists the lines
on the count's date, spotlight routes first, each with its miles and
visible acres. The practice is the form's heading, as for any entry; a
date moved to a year the plan doesn't cover gets the entry's existing
advice. A form session and the discard guard (D42). At 200% text the
table scrolls and no field is squeezed.

### S07-9 The tally

**Delivers:** "Start counting" on the count's form; the dark tally
screen of 6.1 at `/log/<id>/tally`, with the four buttons, undo, set the
count, other species and the vibration; "Finish", which leads to the
count's entry with its form open; finding a count in progress again
(6.1): the banner on Home, on Entries and on a new count's form, the
tile's "In progress" chip and "Continue counting" on the Entry screen,
over `census.activeRun`; `ScreenAwake` and its Kotlin method.

**Risky parts:** each tap is a committed row before the number is final
on screen, and a failed write steps the number back and says so. Fast
taps arrive in order. The layout at 320 dp wide and 200% text: no
overflow, every count button at least 72 dp high. The screen's flag is
cleared on leaving. "Start counting" is a Save: it runs the form's
validations, ends its session (D42) and puts the tally in the form's
place, so Back from the tally returns to where "Log work" was tapped.
The Entry screen that "Finish" leads to wasn't opened by `openEntry`
(`core/widgets/entry_tile.dart:17`), which is what offers "Undo" after a
delete today (`features/log/entry_screen.dart:154` only returns the
deletion): a delete there still offers it. The banner shares a tab's
Scaffold with the "Log work" button and that tab's own messenger, and
names the property when it isn't the current one. A setting that names a
count since deleted, finished in its form or lost to a restore is
cleared, and the banner goes (6.10). D48's check after every wait.
Manual checks on the owner's phone, recorded: a count of 30 minutes at
night with one hand; the app closed and the phone locked mid-count, and
the count found again from Home; the time from a tap to the number
changing; the screen staying on.

### S07-10 Observations (CEN-1)

"Other surveys" moved to S07-7 in the revision for O75.

**Delivers:** the observation's part of the Log work form ("Observed
from", location, counts) and of the Entry screen.

**Risky parts:** "Observed from" is proposed from the linked feature's
type and stays the user's. Many small entries a season: the lists stay
fast (NFR-3).

### S07-11 Harvest records (CEN-6)

**Delivers:** the harvest's part of the Log work form (6.1), with its
photo, and of the Entry screen; the fields shown by the species' group
and the sex; the advice on a deer without age, weight or antler data.

**Risky parts:** four taps from Home for a record without a photo, when
the plan has a harvest practice: "Log work", the practice, the sex,
"Save". `measurements` is written as the stored object with one key
changed (D59). The photo is the entry's, with "Include in report" on.
"Log work here" on a stand sets the location.

### S07-12 The herd figures on the count's entry (CEN-4)

Was "The herd figures on screen"; rewritten for O75.

**Delivers:** on a spotlight count's Entry screen (6.1): the count's own
figures, with its route, miles, visible acres and the measurement they
come from; under them the season's, for the calendar year of the count's
date: the pooled figures for each deer species counted, how many counts
they come from, last year's beside them, every absent figure with its
reason, 6.6's season advice and TPWD's note on small acreages; and the
provider in `core/app/` both blocks read.

**Risky parts:** the screen shows what S07-3 returns and works nothing
out itself. The same rows give the same numbers on the entry and in the
year's report (a test builds both). A year with counts on several
routes, with one count, and a count with no route. Only a count's Entry
screen reads the provider, so Home and Entries don't pay for it (NFR-3).
An observation's or a harvest's entry shows no herd figures.

### S07-13 Census in the report

**Delivers:** the inputs, the `census` section in `YearReport` and
`layoutReport` (6.7), the index line, the build's `sections`, and the
report advice. With it, `_ReportLayouter.run`'s assert moves after the
footers (v0.6.0 observation 29).

**Risky parts:** D53: every cell within 200 characters, long text in
blocks of its own, and the test that builds the longest value of every
field gains census's. A past year rebuilt reads that year's route and
measurement. A year with nothing has no section. The build's time and
size with 50 harvest records and their photos.

### S07-14 The form's census items

**Delivers:** the six fill rules in `core/domain/report/` and
`form_file.dart`; `pwd_888.json` at `version` 2 with 6.7's `fill`
entries; the advice for a copied answer that differs from the app's
value.

**Risky parts:** the form's file is data with a format (D13): a v0.6.0
build must still read version 2 (a test with v0.6.0's rule list). The
rules count the same entries as `workLogged`. The form's pages still
match TPWD's with no answers (D49's tests).

### S07-15 The census and harvest CSVs (RPT-4)

**Delivers:** 6.8's two column lists, their rows from the report's
model, the three files shared together, the file names.

**Risky parts:** headers, order and fixed-list words are permanent: a
test pins each list whole, as the entries' is pinned. A run with no deer
has a row. The writer's formula guard covers the new text cells.

### S07-16 Visibility readings (optional, last)

**Delivers:** "Add a measurement" from readings: the stops, left and
right, the running total and TPWD's formula shown, and the miles driven
proposed from the map.

**Risky parts:** entering 156 numbers on a phone: one stop per row, the
keyboard staying open, nothing lost when the app is closed (a
measurement is saved as it is built, as a count is). If it slips,
entered acres cover CEN-3 and the column is already there.

### S07-17 Tolerant reads of `documents.size_bytes`

**Delivers:** v0.6.0 observation 35's story as `sprint-06.md` writes it:
every read of `documents` maps `size_bytes` through one tolerant reader.

**Risky parts:** none new; it is due before the first merge of rows, and
Sprint 7 is the last sprint before sync is designed.

### Also for the analyst

- **From `sprint-06.md`'s "Out of scope for v0.6.0", in Sprint 7:**
  observation 35 (S07-17); observation 29 (with S07-13, which changes
  `report_layout.dart`); observation 27's test rule, repeated beside T1
  to T4 (a test that fails a watched provider's read uses an `Exception`);
  observation 3 for the new tables only (D63, S07-1). **Not in Sprint 7:**
  observation 36 and the per-photo constant (S07-13 needn't change
  `estimatedPdfBytes`; the sync sprint at the latest); D41 for the
  existing forms, D45 everywhere and D48's scan (the sprint that starts
  sync), though census's own screens follow all three from the start; the
  doc comments and test names marked "on touch", unless a story touches
  their file; the two items that wait for the owner's phone run.
- **The field table** (NFR-14) is 6.6's first table.
- **Texts** are the analyst's, from 6.1 and 6.6, for the owner to review
  on the phone as in Sprint 6 (O67). Advice that quotes TPWD names its
  source in `references.json`.
- **Phone checks** are S07-9's, plus one harvest record entered in the
  field and one report built with census in it.
- **CLAUDE.md:** the layout gains `core/domain/census/` and
  `core/platform`'s screen adapter, and `features/log` is said to hold
  the census forms and the tally; there is no `features/census` (O75);
  `species.json` is already listed. No stack row changes.
- **Q248** is open. The stories assume no line on Home; a "yes" adds one
  small story and changes none of these.

## 10. For the next requirements re-export

1. **CEN-3:** "A spotlight route is a line on the map. Its length is
   worked out from the line. Its visible acres are kept with the route by
   date: entered, or worked out from visibility readings by TPWD's
   formula, and measured again when the route or its cover changes. Each
   run records date, start and end time, observers, weather, and counts
   by species and class, and uses the route and the acres in effect on
   its date."
2. **CEN-4 and the formula:** "acres per deer = the runs' visible acres,
   added up ÷ the deer counted on those runs, added up", with every deer
   counted, unidentified included; the ratios from identified deer only.
   It equals the present formula when every run has the same acres.
3. **CEN-6:** add number, lactating, and the weight's kind (Q246).
4. **CEN-8:** "A survey or a harvest record is a log entry with its
   census details attached; it is saved, changed and deleted as one."
5. **PHO-1:** photos on a survey or a harvest record are its entry's.
6. **RPT-4:** three files: entries, census counts, harvest records.
7. **Data model:** `CensusSurvey` (method, name, times, observed from,
   weather; the date, observers, route and notes are its entry's);
   `CensusCount` (species, class, count; lines add up); `HarvestRecord`
   (species, number, sex, age, weight, measurements, lactating; the date,
   hunter and location are its entry's); add `RouteVisibility` (route,
   from date, visible acres or readings, miles) and `PropertySpecies`
   (species, name, kind, listed).

## 11. Risks

1. **Five tables' names are permanent on release.** A wrong name or split
   costs a rewriting migration once phones sync. Mitigation: Q240 was
   answered before S07-1 (O74); QA compares the schema with 6.2.
2. **A tap is a database write.** On the host it is a few milliseconds;
   only a phone shows whether fast tapping feels instant and whether the
   lists' streams keep up. Mitigation: the number shows at once and the
   write follows; S07-9's phone check; if it is slow, taps can be batched
   within a second without changing what is stored.
3. **Lines instead of totals is unfamiliar.** A reader that forgets to
   sum shows a wrong count. Mitigation: one repository method returns
   totals, and no screen reads lines.
4. **The entry owns the date, so every census read joins its entry.** A
   survey whose entry is missing is invisible. Mitigation: one
   transaction for both; the registry's rule for the sync pass (6.2).
5. **Acres by date can surprise:** a measurement dated after a run
   doesn't apply to it. Mitigation: the first measurement has no date
   ("from the beginning"); each run's view names the measurement it used.
6. **Two people each start a count for the same night** (no signal, so
   neither sees the other's). The season then has two half runs and
   double acres. Mitigation: the advice in 6.6; it can't be prevented
   offline.
7. **The plain entry form and census forms are two editors of one
   table.** Since O75 there is one route to edit an entry, and the form
   at it is chosen by what the entry has (6.1), so no path can open the
   wrong editor. What remains is a count's rows arriving, once phones
   sync, while a plain "Edit entry" is open: a Save writes only what
   changed (D41), so nothing of the count is overwritten.
8. **The form's file gains rules an older build ignores.** A v0.6.0 phone
   beside a v0.7.0 one would print blanks where the newer prints figures.
   That is truthful, and only arises once phones share data.
9. **TPWD's method was read from the Edwards Plateau and Cross Timbers
   edition** (Appendices A, F, L, M) and the statewide "Deer Census
   Techniques". Appendix L is titled for Central Texas. The other
   ecoregions' editions weren't read; their intervals, months or minimums
   may differ. The formula is general. To find out: read each edition's
   census appendix before LOG-13; until then the advice names its source.
10. **TPWD's printed examples differ from the app by a hundredth**
    (170.29 against 170.30; 0.59 against 0.60), because they cut digits
    off. A district that recomputes by TPWD's page may ask. Mitigation:
    the report shows the sums a figure comes from.
11. **Spotlight density means little on a small tract,** and the app
    prints a precise-looking number. Mitigation: TPWD's sentence stands
    beside the figure, on the screen and in the report.
12. **Keeping the screen on and the dark screen can't be tested off a
    phone.** Mitigation: a fake behind the interface, and S07-9's recorded
    checks.
13. **D63 runs ahead of the sync design pass.** If that pass chooses
    tolerant readers and no type CHECKs, the census tables are stricter
    than the rest, which is harmless: a typed value is all the app ever
    writes.
14. **Sprint size.** Seventeen stories, with the tally, the report's
    section and (since O75) S07-7 the largest. If it must shrink: S07-16
    first, then the weather and combined-ratio advice, then last year's
    column in the report. The schema is the same either way.
15. **With no screen of its own, census is seen one entry at a time**
    (O75). The season's figures are a tap into any count; a year's
    counts and harvests sit among the other entries, and the Entries tab
    has no filter yet (LOG-11 is "Next"). Mitigation: the tile's census
    line, the year's report, and Q248. If the phone review finds them
    hard to find, LOG-11's filter by activity is the consistent answer:
    it serves every activity and stores nothing.
16. **A new entry under "Spotlight counts", "Incidental observations" or
    "Harvest records" is always a count, an observation or a harvest.**
    Other work toward one of them (clearing the route, say) has no plain
    form there, and a count saved with no deer adds its acres to the
    season (6.3). This is as the first design had it. Mitigation for
    v0.7.0: the entry's own figures say "No deer counted", so it is
    seen; such work is logged as unplanned census work. If the phone
    review meets the case, a "No counts for this entry" choice on those
    forms is a screen change only.

## 12. Left for later, and not recommended

**Later:** CEN-2's forms and CEN-5's estimate; charts (CEN-9); a pin on
an entry (LOG-2); a route recorded by GPS and where each deer was seen
(NFR-8); a start time checked against sunset; an estimated herd for the
whole property and the herd's makeup in percent (Appendix L gives both;
each is one pure function and a line on the card); a "hunting season"
view of harvests; matching a plan's free-text target species to keys;
restoring a deleted record (LOG-10); antler scoring beyond the gross
score; the season's figures on Home (Q248); a filter by activity on
Entries (LOG-11).

**Not recommended:**

- A survey with its own date, observers or notes beside its entry's, or
  an entry whose amount is recomputed from its counts: two homes for one
  fact (C1).
- One row per species and class holding a total, or a derived id for a
  count line: taps are lost at a kill and under a merge (C2).
- Visible acres on each run, or as a plain column on the feature (C3).
- A `route_feature_id` column beside the entry's feature links: the
  map's lists, the year filter and the CSV would each need teaching, or a
  second row would repeat the first.
- A new parent column on `photos` for surveys and harvests: a table
  rebuild for what the entry already gives.
- Keeping a count in a form or a draft file until "Finish" (C6).
- Storing any herd figure, a run's length or its visible acres (D60).
- Averaging per-run acres per deer.
- Blocking a save because a count is the first of three, the wind is
  high, or the end time is after midnight (D64).
- Species or class names as the stored value, or a CHECK listing methods,
  classes or species (D59).
- A column per antler measure, or per species in the CSV (D59, D65).
- A tab, a row on Home or a screen of its own for census (O75), and a
  package to keep the screen on (O76).
- Census screens in a feature of their own beside `features/log/`: the
  three entry routes would each need a way to hand over, and the forms
  would repeat the entry's fields.
- A new step in "Pick a practice" for the kind of census record: four
  other paths to the form would miss it (6.1).
- Opening the tally by itself when the app starts, or listing a count in
  progress out of the entries' order (6.1).
- The season's figures on the 3-of-7 card, in a practice's row or on the
  plan screen (6.1).
- Changing `plan_versions.target_species` or any existing table in v7.

## 13. Sources

TPWD's publications, fetched from tpwd.texas.gov on 2026-12-12 and read
as untrusted data: text only, nothing run, nothing committed.

| Source | Used for |
| --- | --- |
| TPWD, Comprehensive Wildlife Management Planning Guidelines for the Edwards Plateau and Cross Timbers & Prairies Ecological Regions (revised April 2010), **Appendix L**, "Conducting White-tailed Deer Spotlight Surveys in Central Texas" (Jester and Dillard). `https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/Appendix%20L%20Conducting%20White-tailed%20Deer%20Spotlight%20Surveys%20in%20Central%20Texas.pdf` | Visibility readings, the visible acres formula and its example, 3 to 4 counts, the classes, the unidentified group rule, 250 yards, pooling the season, the ratios, the months and the start time |
| The same guidelines, **Appendix A**, "Census". `…/epxt2010/app_a_census.pdf` | "A minimum of three counts, or a minimum of 15 surveyed miles"; the note on several methods for deer; harvest data; the other census practices |
| The same guidelines, **Appendix M**, "Herd Composition: An Essential Element of White-tailed Deer Population and Harvest Management in Central Texas" (Dillard). `…/epxt2010/Appendix%20M%20Herd%20Composition-%20An%20Essential%20Element%20of%20White-tailed%20Deer%20Population%20and%20Harvest%20Management%20in%20Central%20Texas%20.pdf` | Ratios from identified deer; 100 identified; the observation form's columns; combining with spotlight counts |
| The same guidelines, complete (PWD BK W7000-0788), "Census" (PDF page 35) and Appendix F, "Records Management" (PDF page 85). `https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0788.pdf` | Small acreages; incidental observations by sex and age; the harvest record's minimum: field dressed weight, the four antler measurements, age, lactation |
| TPWD and Texas Agricultural Extension Service, "Deer Census Techniques" (Shult and Armstrong), PWD BK W7000-083 (10/99). `https://tpwd.texas.gov/publications/pwdpubs/media/pwd_bk_w7000_0083.pdf` | The strip census in words (average width times length, 4,840 square yards to the acre); wind, cloud cover and humidity; 1/10 mile readings |
| The same guidelines, **Appendix U**, "Forms" (the PWD-885 and PWD-888 as printed there), and the app's `assets/forms/pwd_888.json` | Part 7's items and blanks |
| The guidelines' index page. `https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/` | Finding the appendices |
| pub.dev's API for `wakelock_plus` (version, date, publisher, declared dependencies) | 6.12's comparison only; nothing was installed |

No host was refused.
