# Map history design: changes to the map by year

Written by the architect on 2026-12-04, at `sprint-04` commit `1e1ff3a`
(schema v4; v0.3.1 released, v0.4.0 in progress). Line numbers are that
commit's.

The owner asked: "How can we handle changes to the map by year? I've had to
move things around in different years for sure." This designs how the app
keeps where things were, so that a feeder moved in 2024 shows in its old
place on the 2023 map, a 2023 entry for it still points to where it stood
then, and the 2023 report shows the 2023 map. It builds on the
[map design](map.md), the [foundations review](foundations-review.md) and
[D1 to D31](decisions.md). The decisions it proposes are numbered after the
[overview design](map-overview.md)'s D32 to D34.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [What is sound and should stay](#3-what-is-sound-and-should-stay)
4. [Findings, ranked by the cost of fixing them later](#4-findings-ranked-by-the-cost-of-fixing-them-later)
5. [Options](#5-options)
6. [The design](#6-the-design)
7. [Architecture decisions to record](#7-architecture-decisions-to-record)
8. [For the owner](#8-for-the-owner)
9. [Proposed requirement text](#9-proposed-requirement-text)
10. [Proposed stories](#10-proposed-stories)
11. [Left for later, and not recommended](#11-left-for-later-and-not-recommended)

## 1. Verdict

**The map as built can't say where anything was last year: a feature has one
shape, and saving a move replaces it for every year. The change that fixes
it is small and only adds to the schema, provided it is made before sync
exists.** Keep each feature's places as rows that say "from this date, here"
or "from this date, gone", and work out the place for a date or a year with
one pure function. Entry links, photos, the scene builder and the map
surface don't change: they are handed features already resolved for the
date or year in question. The boundary gets the same treatment, because
"Logged on site" is evidence and is judged against it.

Three things would be expensive to get wrong:

1. **Where a shape's truth lives.** Today it is the column
   `map_features.geometry`. Once phones sync, moving it to history rows
   would need a translation between app versions for good (D6), the same
   trap map design M1 avoided for entry links. Before sync it is one
   migration that adds two tables and copies one row per feature.
2. **What "remove" means.** "Delete" is the only way to take a feature off
   the map today, and it takes it off every year. A feeder taken down in
   2025 has to stay on the 2023 map, so "no longer there" must be a fact
   with a date, not a delete.
3. **Dates, not years.** The owner said "in different years", and the
   report is yearly, but entries have dates. A feeder moved in June should
   leave February's entry at the old place. A date gives the year for free;
   a stored year can never give the date back.

It belongs in **v0.5.0**, as that sprint's one schema change (schema v5),
ahead of the sync design pass and of any report story that draws a map.
v0.4.0 needs nothing from it.

## 2. What was checked

- Read: `CLAUDE.md`, `docs/requirements.md` (MAP-1 to MAP-13, LOG-8, LOG-14,
  PLN-7 to PLN-9, PHO-1, PHO-2, PHO-8, CEN-3, RPT-1 to RPT-6, SYN-4, SYN-10,
  SYN-12, USR-4, NFR-15, the data model, "Mid-year changes"), `docs/design/`
  (D1 to D31, O1 to O42, map design M1 to M11 and its section 7), and
  `docs/backlog/sprint-04.md` (S04-31, S04-38, the v0.4.0 plan).
- The schema at v4 (`core/data/tables/`, `core/data/database.dart`,
  `write/table_registry.dart`) and everything that reads a feature's shape
  or the boundary, found by searching `lib/` for the repositories' and the
  rules' callers: the map (`features/map/map_data.dart`, `map_screen.dart`,
  `feature_sheet.dart`, `move_point.dart`, `filters_sheet.dart`,
  `boundary_sheet.dart`), the filter and the scene
  (`core/domain/map/map_filter.dart`, `core/map/map_scene.dart`), entries
  (`features/log/entry_providers.dart`, `map_location_picker.dart`,
  `logged_site_line.dart`), photos (`core/domain/photos/photo_location.dart`,
  `core/data/photo_providers.dart`), the property's point
  (`core/domain/map/inner_point.dart`), saved imagery, and the backup
  (`core/domain/backup.dart`, `core/data/backup_service.dart`).
- **Not checked, and how to check it:**
  - *How drift's `make-migrations` step reads for two new tables with a row
    copy.* `_from2To3` and `_ownersAndAccountsFromLists`
    (`database.dart:320`, `:408`) already do both, so it is the same
    pattern; the developer's schema tests prove it.
  - *How the two buttons in "Move Feeder 4 here?" feel in gloves.* A
    manual check in the story (S05-4).
  - *Whether the owner's past moves are few enough to enter one by one.*
    Question 8.
  - No app code was changed and no tests were run; this is design only.

## 3. What is sound and should stay

- **An entry's link to a feature has no place of its own**
  (`tables/entry_features.dart`, D19). The place comes from the feature, so
  "where it stood on the entry's date" needs nothing stored on the link,
  and no link is ever re-pointed.
- **A shape is one merge field in one written form** (D15). History rows
  keep that.
- **The scene builder takes features and draws them** (`buildMapScene`,
  `core/map/map_scene.dart:389`; D21). It doesn't need to know about time:
  it is given the features as they were.
- **Plan versions already resolve by date and by year.**
  `versionInEffectOn` and `versionForYear` (`core/domain/plan_rules.dart:178`,
  `:199`) are the pattern: effective dates, the rule in pure Dart, and
  "the one in effect at the end of the year" for a year.
- **Earlier shapes are already kept in `changes`** (`table_registry.dart:516`
  for a feature's `geometry`, `:275` for the boundary; M10). That stays as
  the record of who changed what. It is not the map's history (H6).
- **Features aren't tied to plan versions** (M2), so nothing here touches
  the plan.

## 4. Findings, ranked by the cost of fixing them later

| # | Finding | Cost of changing it later |
| --- | --- | --- |
| H1 | A feature has one shape, and a move replaces it for every year | After sync: a permanent translation between app versions (D6). And every month before it adds real moves saved as overwrites, to be put back by hand |
| H2 | "Delete" is the only way to take a feature off the map, and it takes it off every year | Features deleted because they were taken down can't be told from mistakes afterward |
| H3 | "Logged on site" is judged against today's boundary, and the boundary has one shape | As H1 for `properties.boundary`; and evidence in a rebuilt report changes when land is sold |
| H4 | The year filter chooses which features show, never where they are drawn | Low: pure functions over nothing stored, once H1 is fixed |
| H5 | A photo with no position of its own takes its feature's shape as it is today | Low: the same |
| H6 | The only earlier shapes are in `changes`, dated by when they were typed | None, as long as nothing is built to read history from there |
| H7 | A property's acres, owners and accounts have one value for every year | Not part of this design; for the report design pass |

**H1.** `map_features.geometry` (`tables/map_features.dart:27`) is the
shape. "Move" and "Edit shape" write it through `setGeometry`
(`repositories/map_feature_repository.dart:192`; called at
`features/map/map_screen.dart:795` and `:650`). The map
(`map_data.dart:18`), the entry form's picker (`entry_providers.dart:76`),
an entry's linked features and the photo rules all read that one column,
so all of them show today's place for every date.

**H2.** `FeatureService.softDelete` (`core/data/feature_service.dart:26`)
is what "Delete" calls, with the message "It will be removed from the map."
(`core/domain/map/feature_details.dart:217`). The map reads live rows only
(`map_feature_repository.dart:221` to `230`), and an entry then names it
"Feeder 4 (deleted)".

**H3.** `LoggedSiteStatus` is "worked out from today's boundary each time
it is shown" (`core/domain/map/logged_site.dart:8`; Q75), and so is a
photo's fallback (`photo_location.dart:86`). The boundary is one column
(`tables/properties.dart:64`), replaced by `setBoundary`
(`property_repository.dart:490`). If a pasture is sold and the boundary
redrawn, every earlier entry logged in that pasture turns from "Logged on
site" to outside.

**H4.** `MapFilter.hidesByYear` and `visibleFeatures`
(`core/domain/map/map_filter.dart:174`, `:227`) keep or drop a feature by
the years of its entries. The scene then draws `feature.geometry`
(`map_scene.dart:398`).

**H5.** `photoLocation` reads `feature.geometry`
(`photo_location.dart:128`), fed by `watchFeature`
(`core/data/photo_providers.dart:73`).

**H6.** A `changes` row has the old and new text and the time the edit was
saved. It can't say when the feeder moved (a move entered in March may
have happened in November), it can't tell a move from a correction, and
it can't hold a move that happened before the app. SYN-12 also lets a new
phone start from a snapshot "rather than replaying all history", so
history can't be where the map's past lives.

**H7.** `properties.total_acres` and the owners and accounts are current
values. If the boundary changes by year (6.5), a year's computed acreage
can differ from the typed total. Whether a year's report freezes these is
for the report design pass; nothing here blocks either answer.

## 5. Options

| | Option | For | Against |
| --- | --- | --- | --- |
| A | **Read the past from `changes`.** No schema change. | Nothing to build in storage | H6: wrong dates, no way to tell a move from a fix, no back-filling, and the log may be trimmed |
| B | **A new feature row for each move**, tied to the old one by a shared key, as practices are across plan versions (PLN-8). | Every reader keeps "one row, one shape" | The feature's name, notes, photos and entries split across rows. Back-dating a move means re-pointing entries. Two phones moving the same feeder make two successors with nothing to merge them. MAP-4's "lists its log entries" has to gather a chain |
| C | **One shape per feature per year.** | It is how the owner put it, and the picker is a year | A move in June puts February's entry at the new place. It costs the same table as E, and a year can't be turned back into a date later |
| D | **Earlier shapes as rows with an end date;** today's shape stays in the feature's column. | The smallest change: nothing existing changes meaning | A move is two writes in two places that merge separately. One phone's move and another's fix of the same feeder can leave a break in its history with no move in it. "Gone" needs something else again |
| E | **Placements: rows that say "from this date, here" or "from this date, gone".** The feature's own column becomes a copy of the latest. | Each row is one whole fact. Two phones' moves both survive; a move and a fix touch different rows or fields. One rule answers where a feature was on any date, including before it was added and after it was removed. Entries, photos and the scene need nothing new stored | `map_features.geometry` changes role, from the shared truth to a derived copy. Every reader has to say for when it is asking |

**E is recommended.** Its one real cost, the column's change of role, is
free before sync and expensive after (H1). The rest of this document is E.

## 6. The design

### 6.1 What the user does

Kept to what one landowner does in the field. Nothing new is asked unless a
place or shape is being changed.

| What happened | What the user does | What is stored |
| --- | --- | --- |
| A feeder was moved | "Move", drag it or "Use my location", as today. The dialog "Move Feeder 4 here?" now has two answers in place of "Move": **"It moved"** and **"Fix position"**. Under "It moved": "From today. Earlier dates keep the old place.", with "Change date" | A new placement from that date |
| The pin was never in the right place | The same, then **"Fix position"**: "It was always here." | The shape of the placement being shown changes; its earlier text stays in `changes`, as today |
| A food plot was made bigger | "Edit shape", then Save asks the same: **"It changed"** (from today, or another date) or **"Fix the outline"** | As above |
| A feeder was taken down | The sheet's "Delete" becomes "Remove", with two answers: **"No longer there"** (from today, or another date; "It stays on earlier years' maps with its entries and photos") and **"Delete"** ("It was a mistake. It goes from every year.") | A "gone" placement from that date; or the soft delete of today |
| A new feeder was put in | "Add", as today. The feature's form has an optional "On the property since". Blank means it has always been there | The first placement's date, or none |
| It was somewhere else before (a move from an earlier year, or from before the app) | The sheet's **"Where it's been"**, then "Add an earlier place": the day it moved from there, then place it on the map | A new placement with the old shape, which takes the earliest placement's date (usually none: from the beginning); the placement that was earliest gets the day of the move |
| A date was wrong, or a move shouldn't have been recorded | "Where it's been" lists each place with its dates: "Show", "Change date", "Remove this change" | The row's date changes, or the row is soft-deleted |
| Look at an earlier year | "Filters", "Year", 2023: the map of 2023 | Nothing |

- **One tap in the field.** Moving a feeder is still: drag, then one
  button. "It moved" takes today unless the date is changed.
- **Not asked when the answer is plain.** On the day a feature is added, or
  on the day of its latest move, another change to its place is a fix and
  is saved as one, with the dialog as it is today. A pure rule decides,
  from the placement's date, the day the feature was added and today.
- **A date, with an easy answer for "some time in 2022".** The date picker
  defaults to today. Its helper says "Not sure of the day? Use Jan 1 of
  that year."
- **A past year is for looking.** While the map shows an earlier year,
  "Add", "Move", "Edit shape" and "Remove" are off, with "You're looking at
  2023. Show today's map to change things." and a "Show today" button. The
  past is corrected from "Where it's been", which always says which place
  and dates it is changing.
- **Names, types, activities and notes are not kept by date.** Renaming
  "Feeder 4" renames it in every year. That is what a correction should
  do, and nobody asked for more (section 11).

### 6.2 The data model

Two new shared tables of one shape, and two columns that change role.

```
map_feature_placements                      property_boundaries
  the common columns                          the common columns
  property_id     TEXT NOT NULL  FK           property_id     TEXT NOT NULL  FK
  map_feature_id  TEXT NOT NULL  FK
  effective_from  TEXT NULL                   effective_from  TEXT NULL
  geometry        TEXT NULL                   boundary        TEXT NULL
```

- **`effective_from`** is a work date, `YYYY-MM-DD` (D2), the first day the
  row holds. Null means "from the beginning": as far back as the map goes.
- **`geometry`** and **`boundary`** are a shape in D15's written form, as
  plain text with no converter (D16). Null means "not there from this
  date": the feature was taken down, or the property has no boundary.
- **CHECKs** (D8, true whoever writes): `effective_from` is null or matches
  the date pattern `log_entries` uses; the shape is null or `json_valid`.
  **No CHECK joins the two columns,** so they stay separate merge fields:
  one phone can fix a place's shape while another changes its date.
- **Indexes** on `property_id` and on `map_feature_id`. No UNIQUE (D8).
- **Ids (D1, D9).** The placement made with its feature, and the one the
  migration makes for each existing feature, has the UUID v5 of the table
  name and the feature id. A property's first boundary row has the UUID v5
  of the table name and the property id, and drawing a boundary when no
  live row exists writes that row, restoring it if it was deleted (as an
  entry link is restored, D19). So two phones that each draw a property's
  first boundary make one row. Every later row is a UUID v4.
- **`map_features.geometry` and `properties.boundary` keep their names
  (D6) and become derived (D7):** a copy of the latest placement that has
  a shape, and of the latest boundary row's shape, written by one function
  after any change to the rows, through `RowWriter.setDerived`, as
  `properties.owners` is kept from `property_owners` today
  (`property_owner_repository.dart:222`). `map_features.geometry` is NOT
  NULL, so it has to hold something; keeping it true means a plain reader
  of the table (a backup check, the readable map file for Drive) still
  sees where a feature is or last was.

**The registry** (`write/table_registry.dart`):

| Table | Column | Role |
| --- | --- | --- |
| `map_feature_placements` | `property_id`, `map_feature_id` | Set once |
| | `effective_from`, `geometry` | Shared, each its own merge field, history kept for both (M10: a slip in "Edit shape" replaces minutes of drawing) |
| `property_boundaries` | `property_id` | Set once |
| | `effective_from`, `boundary` | Shared, each alone, history kept for both |
| `map_features` | `geometry` | Derived (was shared, with history) |
| `properties` | `boundary` | Derived (was shared, with history) |

Rules no CHECK states, for the registry's `rules` and the sync design pass:
a live feature has at least one live placement with a shape; a placement's
shape has its feature's kind (D15); a row with no date and no shape says
nothing and is ignored.

### 6.3 The rules

Pure Dart in `core/domain/map/` (for example `placements.dart`). No clock:
callers pass the date or the year.

- **Order.** A feature's live placements in date order, "from the
  beginning" first. Two with the same date: the one created later counts
  (then the higher id), and the other is listed as replaced. The same rows
  give the same order on every phone.
- **On a date.** The placement in effect is the last one whose date is on
  or before it. If that one is "gone", the feature wasn't there. If the
  date is before the first placement's date, it wasn't there yet.
- **Today's map.** The last placement in order; when that one is "gone",
  the feature isn't on today's map. Dates in the future can't be entered
  (below), so this needs no clock. The derived column holds the same
  shape, or for a feature that is gone, the last one it had.
- **A year's map.** Every feature that was there on some day of the year,
  each with the last shape it had that year. A feature taken down in June
  is on that year's map, and its sheet says "Removed Jun 2". This follows
  `versionForYear`: the year reads as it stood at its end.
- **An entry's place.** The feature's shape on the entry's start date
  (PLN-9 uses the start date the same way). Worked out when shown, never
  stored (D7, D18).
- **A shape this version can't read** (D16) is still a placement: the
  feature was there, and it is listed and not drawn.

**Validations, which block (NFR-15, D11),** called by the forms and by the
repositories: a date is a real date and not in the future, as an entry's
date; a shape passes the rules it passes today (S03-6 AC3 and AC4, the
point limit) and has the feature's kind; "No longer there" needs a date;
the last placement with a shape can't be removed (the feature is deleted
instead).

**Advice, which never blocks (O18):** an entry dated when a feature it
names wasn't there ("Feeder 4 wasn't on the map on Mar 3, 2021. The entry
keeps it."); a "No longer there" date with entries after it; and, under
"It moved", a line saying how many entries stay at the old place and how
many move to the new one for the chosen date.

**`MapFeatureInfo`** (`core/domain/map/map_feature.dart:133`) gains the
feature's placements, with a default of one placement from the beginning
holding `geometry`, so the many places that build one today don't change.
`geometry` stays "the shape on today's map, or where it last stood".

### 6.4 What reads a place, and for when

Every reader says for when it is asking: today, a date, or a year.

| Reader | Today's code | With this design |
| --- | --- | --- |
| The property map, "Any year" | `mapViewProvider` (`features/map/map_data.dart:161`) from `mapFeaturesProvider` (`:18`) | Today's map: features that are there now. One call resolves the list before the filter and the scene see it |
| The property map with a year (MAP-9, S04-31, S04-38) | `MapFilter.year`, `hidesByYear`, `visibleFeatures` (`map_filter.dart:174`, `:227`) | That year's map first, then the filter as built. A new switch under "Year", "Only features with work logged", is on by default, which is MAP-9 as it works today; off, the map shows everything that was there that year |
| "Show" on a hidden feature | `MapFilter.showing` (`map_filter.dart:156`) | "The year hides it" now also covers "it wasn't there that year"; the year goes to "Any year", as S04-38 has it |
| The scene, the legend, the counts, the camera's start | `buildMapScene` (`map_scene.dart:389`), `MapLegend.of`, `FeatureCounts.of`, `mapStart` | Unchanged. They are given resolved features |
| An entry's "Location on map" | `AppRoutes.mapFeature` (`core/app/app_routes.dart:29`) | The link carries the entry's start date. When the feature's place on that date isn't today's, the Map tab shows that year for this visit, with "Showing 2023" and "Show today". The saved filter isn't changed |
| The entry form's feature picker | `propertyMapFeaturesProvider` (`features/log/entry_providers.dart:76`), `map_location_picker.dart:96` | Features there on the entry's date first; the others under "Not there on that date", still choosable, with the advice above. A feature the entry already names always shows |
| A photo with no position of its own (S03-14 AC11) | `photoLocation` (`photo_location.dart:107`, `:128`), `photo_providers.dart:58`, `:73` | Its feature's shape on the photo's date: when it was taken, else its entry's start date, else the day it was added |
| "Logged on site" (LOG-14) | `loggedSiteStatus` (`logged_site.dart:39`), `watchLoggedSite` (`features/log/logged_site_line.dart:16`), `photo_location.dart:86` | The boundary on the entry's start date (6.5) |
| The feature's sheet and form | `feature_sheet.dart`, `feature_form_screen.dart` | "Here since Jun 14, 2024" or "Removed Jun 2, 2025"; "Where it's been"; "On the property since" |
| The overview's property point (D22) | `propertyMapPoint` (`core/domain/map/inner_point.dart:153`) | Unchanged: the overview is today, and `properties.boundary` is today's boundary |
| "Place on map", saved imagery | `place_on_map_screen.dart`, `core/map/saved_imagery_section.dart:313` | Unchanged: today's boundary |
| The boundary's acreage (MAP-6) | `boundary_sheet.dart:92`, `:254` | Today's boundary; in a year's view, that year's (6.5) |
| The year-end report (RPT-2 sections 4 and 6, RPT-6) | Not built | The year's features and the year's boundary into the same scene (D21); each entry's "Logged on site" by its own date |
| Backups (SYN-10) | The database file (`core/domain/backup.dart`) | The new tables travel in it; a schema 4 backup is upgraded as it is restored (`backup_service.dart:77`) |

Two things keep this from spreading:

- **One place resolves.** `mapViewProvider` and the entry and photo
  providers call the rules of 6.3 and pass on plain `MapFeatureInfo`s.
  Nothing below them learns about dates.
- **The table is the whole list.** It was made by searching `lib/` for
  every caller of the repositories and rules that hand out a shape or the
  boundary (section 2). Each reader that needs a date has a criterion in
  section 10, and the two derived columns can only be written by the one
  function that keeps them (a source scan, as the write-path scan of
  D03-50). A reader added later follows D37: it says for when.

### 6.5 The boundary

**The boundary changes by year too, and gets the same history, in its own
table.** Land is bought and sold, and O17 already has tracts across county
lines. It matters for three things:

- **"Logged on site" is evidence** (LOG-14). It should say whether the
  entry was inside the property as it was on that day. With one row, the
  answer is the same as today's.
- **A year's map and report** draw that year's boundary.
- **A year's acreage** (MAP-6) is worked out from that year's boundary,
  when shown (D18). The typed total acres stay one number (H7).

Why its own table, and not placements with no feature: who may change the
boundary will differ from who may change a pin (USR-4 gives Editors "map
pins"), and the role check attaches per table (D5). Map design M5 kept
the boundary out of `map_features` for the same reason.

Why now, when the owner asked about features: after sync,
`properties.boundary` can't change role any more cheaply than
`map_features.geometry` can (H1), and the two tables, their rules and
their migration are one piece of work.

For the user it is the same question in the same place. Saving an edited
boundary asks **"The property changed"** (from today, or another date) or
**"Fix the outline"**. "Delete boundary" asks "No boundary from" a date, or
"Remove it from every year". The overview and the property's map point
(D22) stay on today's boundary.

### 6.6 Soft deletes, sync and backups

- **Delete means it never should have been there** (D3). A deleted feature
  is gone from every year, and its placements get its `deleted_at`, as its
  photos do (`feature_service.dart:26` to `35`), so a restore brings all
  of them back. "No longer there" is not a delete.
- **A removed placement** ("Remove this change") is a soft delete of that
  row alone.
- **Merging two phones' changes (SYN-4).** Each row is one fact, so most
  pairs of changes don't touch the same field:

  | Before they sync | After |
  | --- | --- |
  | A saves "It moved"; B saves "Fix position" | Both. A's new row, and B's fix to the old row's shape |
  | A and B each save "It moved", on different days | Two rows. The history has both moves in date order |
  | A and B each save "It moved" with the same date | Two rows with one date. The one created later counts; the other shows in "Where it's been" as replaced, for the user to remove |
  | A adds an earlier place; B fixes today's place | Both. A wrote a new row and the old row's date; B wrote the old row's shape |
  | A deletes the feature; B moves it | The feature is deleted. B's row stays live under it, is ignored, and counts again if the feature is restored |
  | A marks it "No longer there"; B logs work on it for a later date | Both kept; the entry shows the advice |
  | A and B each draw the property's first boundary | One row (its id is derived); the later shape wins, the earlier is in its history |

  After any merge the two derived columns are worked out again (D7).
- **Backups.** The format doesn't change: a backup is the database file and
  the stored files. A backup from schema 4 restores into v0.5.0 through the
  same upgrade step.
- **`changes`.** Rows already recorded for `map_features.geometry` and
  `properties.boundary` stay as they are. From schema 5 the history of a
  shape is recorded against the new tables' rows.

### 6.7 The migration from schema v4

One `make-migrations` step, `from4To5`, in the upgrade's one transaction
(D9, O15):

1. Create `map_feature_placements` and `property_boundaries` with their
   indexes.
2. For every `map_features` row, deleted ones included, insert one
   placement: id the UUID v5 of `map_feature_placements` and the feature's
   id; the feature's `created_at`, `created_by`, `updated_at`,
   `updated_by` and `deleted_at`, copied as stored; its `property_id` and
   id;
   `effective_from` null; `geometry` the feature's, copied as stored and
   unread (D16).
3. For every `properties` row with a boundary, insert one row the same
   way: id the UUID v5 of `property_boundaries` and the property's id;
   `effective_from` null; `boundary` copied as stored.

- **No existing table is rebuilt and no existing value changes.** That
  makes it the safest kind of step: if it fails it rolls back to a
  schema 4 file that is exactly as it was.
- **Every existing shape becomes "from the beginning".** So after the
  upgrade every year's map is today's map, which is what the app showed
  before. Nothing moves until the user says something moved.
- **Edits made so far aren't turned into moves.** The map has existed
  since v0.3.0, days ago, and its edits were made while first drawing
  things. They are fixes.
- **It uses only SQL and the versioned schema, and derives every id,** so
  it makes the same rows on every phone and from every backup (D9), as
  `_ownersAndAccountsFromLists` does (`database.dart:408`).
- **From v1.0** the step stays in the chain like every other, so any
  earlier database still opens (O15). Reading stays tolerant: a placement
  whose shape a version can't read is listed and never rewritten (D16).

### 6.8 Later features

| Later feature | What it needs from this | Settled now by |
| --- | --- | --- |
| Drive sync (SYN-4) | The registry rows of 6.2; the derived columns rerun after a merge; a repair rule for a feature that arrives with no live placement | D35, D36 |
| Members and roles (USR-4) | The role check per table: placements go with features, boundary rows with the boundary | Two tables (6.5) |
| Restoring deleted things (LOG-10's pattern) | A feature's placements share its `deleted_at` | D3, D38 |
| KML, KMZ and GeoJSON import (MAP-7) | An imported feature gets one placement from the beginning. Importing a boundary over an existing one asks the same "changed or fix" question | 6.1, 6.5 |
| The report (RPT-2, RPT-6) | The year's features and boundary, from the rules of 6.3, into the scene it already shares with the screen | D37 |
| Spotlight routes (CEN-3, CEN-4) | A run reads its route's shape on the run's date, so earlier runs keep the old route's length when the route changes | D37 |
| Photo points (PHO-8) | Moving a photo point breaks its year-by-year series. Advice on "It moved" for a photo point with photos, when PHO-8 is built | — |
| The readable map file in Drive (SYN-8) | Today's map from the derived columns; each feature can also carry its dates | D36 |
| Plan versions (PLN-*) | Nothing. Features aren't tied to versions (M2); both resolve by date | — |
| A property's acres, owners and accounts by year | Not covered (H7). The report design pass decides whether a year's report freezes them | — |
| The Play Store (NFR-*) | Nothing | — |

### 6.9 Which release

**v0.5.0, as Sprint 5's one schema change (schema v5).**

- *Not v0.4.0.* Sprint 4 has made its schema change (v4), and v0.4.0's
  plan says "Nothing in it needs a network, a schema change or a new
  package". Nothing v0.4.0 builds gets in the way: S04-31 and S04-38
  change the filter, which this design builds on.
- *Not later than the sync design pass.* That pass (O6) fixes how shapes
  merge. It should start from D35 and D36.
- *Before any report story draws a map,* so the report is built on the
  year's map from the start.
- *Meanwhile,* a move saved in v0.4.0 replaces the shape, as today. The
  earlier shape is in `changes`, and once v0.5.0 is installed "Add an
  earlier place" puts it back.

## 7. Architecture decisions to record

Proposed, to follow D32 to D34 in `docs/design/decisions.md` once the owner
accepts them. D36 changes the role of two columns and replaces no decision:
D15's "a shape is one merge field" now describes a placement's shape, and
D7 gains two derived values. D37 amends Q75's "from today's boundary" for
"Logged on site".

| # | Decision | Consequences |
| --- | --- | --- |
| D35 | *Proposed.* Where a map feature is over time is a list of placements: shared rows that each say "from this date, this shape" or "from this date, not there", with no date meaning from the beginning. A move or a change of shape adds a row; a correction changes a row's shape; taking a feature down adds a "not there" row. The date and the shape are separate merge fields with no CHECK across them. The placement made with its feature has an id derived from the feature's (D1, D9). The map's past is never read from `changes`. (H1, H2, H6) | Two phones' moves both survive, a move and a fix don't collide, and back-filling an earlier year is an ordinary write. |
| D36 | *Proposed.* The property boundary's history is kept the same way, in its own table, and its first row's id is derived from the property's. `map_features.geometry` and `properties.boundary` keep their names (D6) and become derived copies (D7) of the latest placement with a shape and of the latest boundary row, written by one function after any change to the rows. (H1, H3) | Readers of today's map, the overview's point (D22) and plain readers of the tables go on working; the role check for the boundary stays separate from the one for features (USR-4). |
| D37 | *Proposed.* Whatever reads a place says for when: today (the map with "Any year", the overview, saved imagery), a date (an entry's place, "Logged on site", a photo's fallback, a census run's route) or a year (the year's map and the report: everything that was there that year, each as it last was that year). Each is one pure function in `core/domain/map/` that takes the date or year and no clock. The scene builder is given resolved features and doesn't change (D21). Nothing resolved is stored (D7, D18), and links between entries and features stay as they are (D19). (H3, H4, H5) | The screen, the report and an entry can't disagree about where a feature was, and a 2023 report rebuilt in 2026 draws the 2023 map. |
| D38 | *Proposed.* "Delete" means the feature should never have been on the map: a soft delete (D3) that hides it in every year and takes its placements with it. "No longer there" is a placement, not a delete. Placement dates are data validations (a real date, not in the future) and block; a mismatch between an entry's date and its feature's dates is advice and never blocks (NFR-15, O18). (H2) | A feeder taken down stays on earlier years' maps with its entries and photos, and nothing a user logs is refused because of the map's history. |

## 8. For the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | **When you move something and save, should the app ask whether it really moved or you're fixing where the pin was?** "It moved" keeps the old place for earlier dates. "Fix position" means it was always here, and every year shows the new place. | Yes, as two buttons on the "Move Feeder 4 here?" box that is already there, so it costs no extra tap. The same when you reshape an area ("It changed" or "Fix the outline"). It doesn't ask on the day you add something, when a nudge is always a fix. |
| 2 | **How exact should "when" be: a date, or just a year?** | A date, filled in as today. Then work you logged in February stays at the old place when the feeder moved in June. If you only remember the year, pick Jan 1 of it. |
| 3 | **When something moved partway through a year, where does that year's map show it?** | Where it last stood that year, the way a year's plan is the one in effect at year end. Each log entry still points to where the feeder stood on the entry's own date. |
| 4 | **When you pick a year on the map, should it show everything that was there that year, or only the features with work logged that year (as it does now)?** | Keep today's behavior as the default, and add a switch, "Only features with work logged", that you can turn off to see the whole map as it was. |
| 5 | **Taking something down: "No longer there" or "Delete"?** "No longer there" keeps it on earlier years' maps with its entries and photos. "Delete" is for a mistake and removes it from every year. | Offer both when you tap "Remove", with "No longer there" first. |
| 6 | **Should a new feature ask when it was put in?** Without a date it counts as always having been there, so a feeder added in 2026 would also be on the 2022 map when the switch in question 4 is off. | An optional "On the property since" on the feature's form, left blank unless you fill it in. Adding a point in the field stays as quick as it is. |
| 7 | **Does the property boundary change by year too** (land bought or sold, a tract added)? | Yes, keep its history the same way. When you edit the boundary the app asks "The property changed" or "Fix the outline". "Logged on site" is then judged against the boundary as it was on the entry's date, which is what you'd want an appraiser to see. The acres you type in Property details stay one number for now. |
| 8 | **Moves from before now: is entering them one feature at a time acceptable?** Each feature's sheet gets "Where it's been", with "Add an earlier place": say when it moved, then put it where it used to be. | Yes. There is no way to guess past moves, and it is the same tool you'd use to fix a date later. Tell us if you have dozens, and a quicker way can be looked at. |
| 9 | **While you're looking at an earlier year, should moving and adding be switched off?** | Yes, with a "Show today" button. Changing the map while looking at 2023 would leave it unclear which year you meant. The past is fixed from "Where it's been". |
| 10 | **When should this be built?** | In v0.5.0, the release after the one in progress, and before Drive sync. After sync exists it becomes much more expensive to change how places are stored. v0.4.0 isn't held up. |

Things to know, with no decision needed unless you disagree:

- **Nothing you've drawn so far changes.** After the update every year's
  map is the map you have today, until you record a move.
- **Log entries and photos need nothing redone.** An entry that names
  "Feeder 4" keeps naming it, and the app works out where Feeder 4 stood
  on that entry's date.
- **Renaming a feature, or changing its type or activity, changes it in
  every year.** Only places and shapes are kept by date.
- **A report for an earlier year will draw that year's map,** once reports
  are built.
- **Until v0.5.0,** moving something replaces its place for every year, as
  it does today. The earlier place isn't lost: the app keeps it in its
  history, and you can put it back with "Add an earlier place" afterward.

## 9. Proposed requirement text

For the owner's requirements doc, at the next re-export. New IDs continue
the MAP series after MAP-14 (the overview, O17).

| ID | Requirement | Release |
| --- | --- | --- |
| MAP-15 | The map keeps where each feature was over time. Saving a move or a change of shape asks whether it changed from a date (earlier dates keep the old place or shape) or was a correction (every date shows the new one). The date defaults to today and can't be in the future. | MVP |
| MAP-16 | A feature can be marked "no longer there" from a date without deleting it: it stays on earlier years' maps with its entries and photos. A feature can have a date it was put in. Deleting a feature is for mistakes and removes it from every year. | MVP |
| MAP-17 | Choosing a year shows the map of that year: each feature where it last stood that year, without features that weren't there. A log entry's location on the map, and a photo with no position of its own, use the feature's place on the entry's or photo's date. Each feature lists where it has been, and an earlier place can be added, re-dated or removed. | MVP |
| MAP-18 | The property boundary keeps its history the same way. "Logged on site" is judged against the boundary on the entry's date, and a year's map and computed acreage use that year's boundary. | MVP |

Changes to existing text:

- **MAP-9:** "Features can be shown or hidden by activity, by feature type
  and by year. A year shows that year's map (MAP-17), by default only the
  features with work logged that year. Filters are remembered per
  property."
- **LOG-14:** "…Entries logged inside the property boundary as it was on
  the entry's date show 'Logged on site'…"
- **RPT-6:** "The map page (section 6) shows an aerial snapshot of that
  year's map with the year's work marked."
- **NFR-15,** to its list of validations: "a map change dated in the
  future"; to its list of advice: "work logged on a feature for a date it
  wasn't on the map".
- **Data model:** MapFeature's "geometry" becomes "its places over time";
  add "FeaturePlacement: from date, geometry (or not there); belongs to a
  MapFeature" and "PropertyBoundary: from date, boundary (or none);
  belongs to a Property".

## 10. Proposed stories

For the analyst, for Sprint 5 (v0.5.0). Numbers are suggestions. The order
puts the storage and the pure rules first; S05-3 to S05-8 each need S05-1
and S05-2. S05-8 can slip to the next release without a schema change,
because S05-1 already stores the boundary's rows.

### S05-1 Schema v5: where features and the boundary were

Traces to MAP-15 to MAP-18, D1, D3, D5 to D9, D14 to D16, D35, D36, O15.
Plumbing; nothing a user sees changes.

Criteria must pin:

1. The two tables of 6.2, with their CHECKs and indexes, in the registry
   with the roles of 6.2's table; the registry test passes. `[unit]`
2. `from4To5` (6.7): a schema 4 database with live and deleted features, a
   feature whose shape is JSON this version can't read, a property with a
   boundary and one without, upgrades to one placement per feature and one
   boundary row per boundary, with derived ids, the copied stamps and
   `deleted_at`, null dates, and the shapes' text unchanged. No existing
   row changes. Running it on two copies gives the same rows. `[unit]`
3. A schema 4 backup restores into the new build and shows the same map.
   `[unit]`
4. Adding a feature writes the feature and its placement in one
   transaction, the placement's id derived. Every write to a placement or
   a boundary row goes through the write path, and afterward the derived
   column equals the latest row's shape: for a feature, the latest with a
   shape; for the boundary, the latest row's, null included. `[unit]`
5. A source scan fails when `map_features.geometry` or
   `properties.boundary` is written anywhere but through `setDerived`.
   `[unit]`
6. Deleting a feature gives its placements its `deleted_at`. `[unit]`
7. Drawing a property's first boundary writes the row with the derived
   id, and restores that row when it was deleted. `[unit]`
8. Reading never throws on a row: an unreadable shape, a date that isn't
   a date, or a row with no date and no shape (D16). `[unit]`
9. The existing map, entry and photo tests pass unchanged: with one
   placement from the beginning, everything reads as before. `[unit]`
   `[widget]`

### S05-2 Places over time: the rules

Traces to MAP-15 to MAP-18, D2, D37, D38, NFR-15. Pure Dart; no screen.

Criteria must pin:

1. The order of placements, with the same-date tie. `[unit]`
2. The place on a date: before the first dated placement, on a move's own
   day, between moves, after "gone", after being put back. `[unit]`
3. Today's map: the latest placement; a "gone" feature isn't on it.
   `[unit]`
4. A year's map: moved in June (the new place); taken down in June (on
   that year's map, off the next); put in during the year; not there at
   all that year; a year before the first dated placement. `[unit]`
5. The boundary on a date and in a year, by the same rules. `[unit]`
6. The validations of 6.3, each with its message, as functions the forms
   and repositories both call. `[unit]`
7. The advice of 6.3, as `Advice`, with its counts. `[unit]`
8. The rule for when "It moved or Fix?" is asked (6.1). `[unit]`
9. `core/domain/` stays pure, and no rule reads a clock. `[unit]`

### S05-3 The year's map

Traces to MAP-9, MAP-17, S04-31, S04-38, D37.

Criteria must pin:

1. With a year chosen, each feature is drawn where it last stood that
   year, and features that weren't there aren't drawn. With "Any year",
   today's map. `[widget]`
2. "Only features with work logged" is on by default and behaves as MAP-9
   does today; off, everything that was there shows. It is saved with the
   filter, and a filter saved before it reads as on. `[unit]` `[widget]`
3. The legend, "Showing 8 of 12 features" and the camera's start follow
   the year's features. `[widget]`
4. The boundary drawn is that year's. `[widget]`
5. While a past year shows, "Add", "Move", "Edit shape" and "Remove" are
   off, with the message and "Show today". `[widget]`
6. "Show" on a feature the year hides, or that wasn't there that year,
   goes to "Any year" (S04-38's rule, extended). `[widget]`
7. An unreadable shape in the year's placement lists the feature and
   doesn't draw it, as today (D16). `[widget]`

### S05-4 "It moved" or "Fix position"

Traces to MAP-15, D35, NFR-5.

Criteria must pin:

1. "Move Feeder 4 here?" offers "It moved" and "Fix position", each at
   least 48 dp, with the lines of 6.1. "It moved" adds a placement from
   today; "Fix position" changes the shown placement's shape. `[widget]`
2. "Change date" under "It moved" takes a date up to today; a future date
   is refused under the field. The advice line shows how many entries
   stay and how many move. `[widget]`
3. "Edit shape" on a line or an area asks "It changed" or "Fix the
   outline" on Save, when the shape changed. `[widget]`
4. On the day a feature was added, and on the day of its latest move, the
   dialog is today's and the save is a fix. `[widget]`
5. After "It moved", today's map shows the new place, last year's map the
   old one, and an entry dated before the move opens on the old place.
   `[widget]`
6. On the phone: move a point with "Use my location" and choose "It
   moved" with gloves on. `[manual]`

### S05-5 "No longer there", and "On the property since"

Traces to MAP-16, D38.

Criteria must pin:

1. The sheet's button reads "Remove" and offers "No longer there", with a
   date up to today, and "Delete", each with its line. `[widget]`
2. "No longer there" keeps the feature, its entries and its photos; it is
   off today's map and on the maps of the years it was there. `[widget]`
3. "Delete" behaves as today (S03-10 AC6, S03-17 AC5). `[widget]`
4. The feature's form has "On the property since", optional. With a date,
   the feature isn't on earlier years' maps. `[widget]`
5. A removed feature's sheet, reached from an entry or an earlier year,
   says "Removed Jun 2, 2025" and offers "It's back", which adds a
   placement from a date. `[widget]`

### S05-6 "Where it's been"

Traces to MAP-17, D35.

Criteria must pin:

1. A feature's sheet lists its places, newest first, each with its dates
   ("Since Jun 14, 2024", "Until Jun 13, 2024", "Removed Jun 2, 2025"),
   and "Show", which shows that place on the map. `[widget]`
2. "Add an earlier place": the day it moved from there (up to today, and
   before the next move), then the place (a point is placed; a line or
   area starts from the earliest shape). Saving writes the new placement
   with the earliest placement's date, or none, and gives the placement
   that was earliest the day of the move, in one transaction. `[widget]`
3. "Change date" and "Remove this change" on a row; the only placement
   with a shape can't be removed. `[widget]`
4. "Fix position" on an earlier place changes that row's shape only.
   `[widget]`
5. Two placements with one date show the earlier as replaced. `[widget]`

### S05-7 Entries and photos use the place on their date

Traces to MAP-5, MAP-17, PHO-2, D37, O18.

Criteria must pin:

1. An entry's "Location on map" opens the feature where it stood on the
   entry's start date. When that isn't today's place, the map shows that
   year for the visit, with "Showing 2023" and "Show today", and the saved
   filter doesn't change. `[widget]`
2. The entry form's picker lists the features there on the entry's date
   first and the others under "Not there on that date". Changing the
   entry's date regroups them. `[widget]`
3. An entry that names a feature for a date it wasn't there shows the
   advice and saves. `[widget]`
4. A photo with no position of its own shows its feature's place on the
   photo's date (taken, else the entry's start date, else the day it was
   added). `[unit]` `[widget]`
5. The links themselves don't change: `entry_features` rows are as
   before. `[unit]`

### S05-8 The boundary by date

Traces to MAP-6, MAP-18, LOG-14, D36, D37. Can slip one release.

Criteria must pin:

1. Saving an edited boundary asks "The property changed" (a date up to
   today) or "Fix the outline"; not on the day it was first drawn.
   `[widget]`
2. "Delete boundary" asks "No boundary from" a date, or "Remove it from
   every year". `[widget]`
3. "Logged on site" for an entry uses the boundary on its start date: an
   entry logged in a pasture later sold still reads "Logged on site".
   `[unit]` `[widget]`
4. The boundary sheet shows the acreage of the boundary in view; "Use"
   (S03-12 AC5) is offered only for today's. `[widget]`
5. The overview's point, "Place on map" and saved imagery use today's
   boundary, unchanged. `[unit]`

### Also for the analyst

- **Open questions:** section 8's questions, with the recommendations as
  the assumptions in use. Questions 1 to 6, 8 and 9 are screen choices and
  can change with no data change. Question 7 decides whether S05-8 is
  built; S05-1 stores the boundary's rows either way. Question 10 is the
  schedule.
- **The sync design pass (O6)** should take D35 to D38 as given.
- **Texts** to pin, from 6.1: "It moved", "Fix position", "It changed",
  "Fix the outline", "The property changed", "No longer there", "Remove",
  "Where it's been", "Add an earlier place", "On the property since",
  "Only features with work logged", "Show today", and the lines under
  them.

## 11. Left for later, and not recommended

Left for later, because each is cheap then:

- **Old places drawn faintly on today's map,** or a slider through the
  years. Both are views over the same rows.
- **Offering shapes from `changes` as "was this a move?"** for edits made
  before v0.5.0. The rows are kept.
- **Names, types and activities by date.** If a pasture ever becomes a
  food plot and both years must read right, the placement row can take
  those columns, nullable, with no change to the rest.
- **A quicker way to enter many past moves** (question 8).
- **A year on the overview of all properties.** The overview is today.
- **A property's acres, owners and accounts by year** (H7): for the report
  design pass.

Not recommended:

- **Reading the map's past from `changes`** (option A, H6).
- **A new feature row per move** (option B): it splits a feature's
  entries and photos, and back-dating a move would re-point links.
- **One shape per year** (option C): it loses the date for no saving.
- **Keeping today's shape as the truth and adding only past rows**
  (option D): the smallest change now, and the one that merges worst.
- **A copy of the whole map per year,** made at year end. Every feature
  would be stored every year, a correction would have to be made in each
  copy, and two phones would merge copies, not facts.
- **Storing an entry's place on its link, or a resolved shape anywhere**
  (D7, D18): it would go stale the first time a date is corrected.
- **A CHECK tying a placement's date to its shape.** It would make them
  one merge group (D8) and lose the clean merge of 6.6.
- **Building this after sync.** See H1.
