# Sprint 05 backlog

**Draft, dated 2026-12-05, waiting for the owner's review. Not yet
approved.** Written by the analyst while the owner is asleep, at
`sprint-04` commit `6b1d1db` (v0.4.0's last stories still in QA). Sprint 5
builds on Sprint 4 (`sprint-04.md`) and ends with v0.5.0.

Sources:

- the architect's map history design, `docs/design/map-history.md`, as
  revised on 2026-12-05 for O49 and O50 (quoted as "design 6.1" and so
  on). Its section 10 proposes S05-1 to S05-12 and what their criteria
  must pin; its section 11 gives the build order and the other candidates;
- the decisions in `docs/design/decisions.md`: D35 to D38 (accepted, O49),
  O49 and O50, and the earlier decisions they build on: D1 to D3, D5 to
  D11, D14 to D16, D18, D19, D21, D22, D25, D28, D31, O15, O18, O34, O38;
- `docs/requirements.md` for requirement IDs and releases;
- `docs/backlog/sprint-04.md` for the format, its out of scope rows marked
  for later, and the phone checks still pending.

**What this plan rests on.** D35 to D38 were accepted by the owner on
2026-12-05 (O49), with the design's questions 1 to 8 answered as
recommended; question 9 was answered by O50 ("Allow fixes on the map but
make sure there's a confirmation showing it's a past year"). The boxes
that confirm a change, and the dates they name, rest on O49 and O50.

**D40 is proposed, not accepted.** It says a change made on the map starts
from the place the map shows, the confirmation names exactly the dates it
changes, and the write is refused, writing nothing, if those dates are no
longer what is stored (design section 7). `decisions.md` says no story
follows a decision until it is accepted (Q181). What rests on D40 alone is
the write's check against the dates the user was shown: **S05-9 AC2** and
**S05-10 AC10** (the second sentence of the design's S05-10 criterion 9).
Each is marked "Waits for D40 (Q204)". The rest of those stories, and every
other story, can be built meanwhile. If D40 isn't accepted when S05-9
starts, the main session asks the owner before AC2 is built (design 10,
"Also for the analyst").

**The design's three new questions** (its section 8, questions 11 to 13)
are Q201 to Q203 here. Each story that depends on one is built on the
design's recommendation as the assumption meanwhile, and names the
question in its traces. All three are screen choices: a different answer
changes no stored data.

**The requirement text is proposed.** MAP-15 to MAP-18 don't exist in
`docs/requirements.md` yet; the design's section 9 proposes them and
changes to MAP-9, LOG-14, RPT-6, NFR-15 and the data model. Stories trace
to them as "(proposed)", and the owner adds or confirms them at the next
re-export (Q205; "For the next requirements re-export", below).

Story numbers: S05-1 to S05-12 keep the design's numbers. Two of the
design's longer stories are split, and the second halves are S05-13 (from
S05-2) and S05-14 (from S05-11). S05-15 to S05-17 are the optional small
map items from Sprint 4's out of scope table that the design recommends.

## Goal

The map remembers where things were. A feeder moved in 2024 shows in its
old place on the 2023 map; a 2023 entry for it still points to where it
stood on the entry's date; a feeder taken down stays on the maps of the
years it stood, with its entries and photos; and the property boundary
keeps its history, so "Logged on site" is judged against the boundary of
the entry's date. Choosing a year shows that year's map, and a past year's
map can be corrected, each change confirmed in a box that names the year
and the dates it changes. Moving something on today's map stays one drag
and one tap. Alongside it, three small map fixes from Sprint 4 that share
these files (optional). Everything works with no signal; there is one
schema change (v5) and no new package.

Beside the build, and not a story here: the architect's design pass for
the annual report (RPT-1 to RPT-5, RPT-9 to RPT-11) and CSV export (RPT-4),
which can start once S05-2 is merged, for Sprint 6 (design 11; Q212).

## What this plan covers

| Requirement or decision | Where |
| --- | --- |
| MAP-15 (proposed): a move or a change of shape asks "changed from a date" or "a correction"; a date, today by default, never in the future | S05-4 (today's map), S05-10 (a past year and a date), S05-9 (the writes), S05-13 (the rules) |
| MAP-16 (proposed): "No longer there" from a date; a date it was put in; "Delete" for mistakes | S05-5 (today's map and the current year), S05-14 (a past year and a date), S05-11 (a past year's "Add") |
| MAP-17 (proposed): a year's map, corrections to it, entries and photos on their date, "Where it's been" | S05-2, S05-3 (the year's map), S05-10, S05-11, S05-14 (corrections), S05-12 (the map on a date), S05-7 (entries and photos), S05-6 ("Where it's been") |
| MAP-18 (proposed): the boundary's history, "Logged on site" on the entry's date, a year's boundary and acreage | S05-1, S05-2, S05-13, S05-8 |
| MAP-9 (changed wording proposed): a year shows that year's map, by default only features with work logged | S05-2 (the filter's switch and "Show"), S05-3 |
| MAP-3: moving vertices and deleting features | S05-4, S05-5, S05-10, S05-14 |
| MAP-5: an entry points to map features | S05-7, S05-12, S05-17 (optional) |
| MAP-6: the boundary's computed acreage | S05-8 AC4 |
| LOG-14 (changed wording proposed): "Logged on site" on the entry's date | S05-8 AC3 |
| PHO-2: a photo without a position takes its entry's | S05-7 AC4 |
| SYN-10: a backup restores on another phone | S05-1 AC3 |
| NFR-5: 48 dp touch targets; NFR-15: validations block, advice never blocks (wording proposed) | Every story with a box (AC "guard list and 48 dp"); S05-13 AC6 and AC7 |
| D35 (placements), D36 (the boundary's rows; two derived columns) | S05-1, S05-9; every screen story writes through S05-9 |
| D37 (every reader says for when) | S05-2, S05-3, S05-7, S05-8, S05-12 |
| D38 ("Delete" is for mistakes; placement dates are validations; mismatches are advice) | S05-5, S05-13, S05-14 |
| D40 (proposed): the change starts from the place shown, names its dates, and is refused when they changed | S05-13 AC4 (the dates), S05-9 AC2 and S05-10 AC10 (the check; wait for D40, Q204) |
| O49, questions 1 to 8 | Q1: S05-4; Q2: S05-4, S05-13; Q3: S05-2, S05-3; Q4: S05-2, S05-3; Q5: S05-5; Q6: S05-5; Q7: S05-8; Q8: S05-6 |
| O50 (a past year's map can be fixed, after a confirmation) | S05-10, S05-11, S05-14, S05-8 AC5 |
| Design questions 11 to 13 (Q201 to Q203) | S05-10 AC2 and AC3 (Q201); S05-14 AC1 (Q202); S05-11 AC1 (Q203) |
| Design findings H1 to H11 | H1, H2, H3: S05-1; H4: S05-3; H5: S05-7; H8: S05-13, S05-10; H9: S05-12, S05-7; H10: the "only while current" criteria of S05-4, S05-8, S05-10, S05-14; H11: no change (S05-3's notes) |
| Sprint 4 out of scope: a sign that the map's status cards scroll | S05-15 (optional), with S05-3 |
| Sprint 4 out of scope: "Go to my location"'s failure messages after the Map tab is left | S05-16 (optional), after S05-4 |
| Sprint 4 out of scope: a feature opened from an entry centered above its sheet | S05-17 (optional), with S05-12 |
| Sprint 4 out of scope: changes to the map by year | This sprint |
| S04-50 (optional in v0.4.0) | If it isn't `Done` when v0.4.0 ships, it moves to v0.5.0 under its own number (sprint-04.md's rule), in the column that doesn't hold `map_screen.dart` at the time; no new story |
| The annual report and CSV export (RPT-1 to RPT-5, RPT-9 to RPT-11; MVP) | Not a story: the architect's design pass, beside this sprint (Q212) |

## Build order

At most two developers. Each column is built top to bottom; stories on one
line run at the same time. The pairing follows design 11: from step 4 on,
every story that changes `features/map/map_screen.dart` is in Developer
1's column, except S05-11's small change (step 6), which is in other
functions. Stories that touch the same files never run at the same time.

| Step | Developer 1 | Developer 2 | Why the pair can run side by side |
| --- | --- | --- | --- |
| 1 | S05-1 Schema v5 | S05-2 Reading the map for a date or a year; then S05-13 What a change may do | S05-2 and S05-13 are pure Dart in `core/domain/map/` (and `map_filter.dart`) and need no table. S05-1 is alone in `database.dart`, the tables, the registry and the repositories. The one shared type, `MapFeatureInfo`, gains its placements in S05-1 with a default; S05-2 uses a plain placement value of its own, so neither waits |
| 2 | S05-9 The writes | S05-3 The year's map, with S05-15 (optional, one batch) | Both need step 1 merged. S05-9 stays in `core/data/` (repositories, services) and calls S05-13's rules; S05-3 is the first to change `map_screen.dart`, `map_data.dart`, `core/data/map_filter_store.dart`, `filters_sheet.dart`, `feature_sheet.dart` and `map_overlays.dart` |
| 3 | (S05-9, if still open) | S05-12 The map on a date, with S05-17 (optional, one batch) | S05-12 changes `map_screen.dart` (`_focusOnce`), `app.dart` and `app_routes.dart`, so it follows S05-3 in the same column; S05-9 touches none of them |
| 4 | S05-4 "It moved" or "Fix position", then S05-16 (optional, one batch) | S05-7 Entries and photos | From here Developer 1 has `map_screen.dart` and `move_point.dart`. S05-7 is in `features/log/`, `core/data/photo_providers.dart`, `core/domain/photos/photo_location.dart` and the photo viewer |
| 5 | S05-10 A past year's "Move" and "Edit shape" | S05-5 "No longer there" and "On the property since" | S05-10 builds on S05-4's dialog in `map_screen.dart` and `move_point.dart`. S05-5 is in `feature_sheet.dart`, `feature_form_screen.dart` and `feature_details.dart` |
| 6 | S05-8 The boundary by date | S05-11 A past year's "Add"; then S05-14 A past year's "Remove" | S05-8 reuses S05-10's boxes and changes `boundary_sheet.dart`, `_saveEdit`, `_saveBoundary` and the "Logged on site" readers S05-7 has finished with. S05-11 waits for S05-10 to merge; its change in `map_screen.dart` (the route's year in `_pushForm`, the message in `_announceAdded`) is in other functions than S05-8's, and the second to merge takes the first. S05-14 is in `feature_sheet.dart` after S05-5 and S05-11 |
| 7 | S05-6 "Where it's been" (whoever is free) | — | It needs S05-9, S05-10 and S05-12, and changes `feature_sheet.dart` after S05-5, S05-11 and S05-14 |

**What depends on what.** S05-13 needs S05-2. S05-9 needs S05-1 and
S05-13. S05-3 needs S05-1 and S05-2. S05-12 needs S05-3. S05-7 needs
S05-12. S05-4 needs S05-3 and S05-9. S05-10 needs S05-4 and S05-12. S05-5
needs S05-3 and S05-9. S05-11 needs S05-5 and S05-10. S05-14 needs S05-5,
S05-10 and S05-12. S05-8 needs S05-9 and S05-10. S05-6 needs S05-9, S05-10
and S05-12. S05-15 goes with S05-3, S05-16 after S05-4, S05-17 with
S05-12.

**Every commit is safe.** S05-3 and S05-12 land with the map's tools off
on a past year and on a date (S05-3 AC7, S05-12 AC5); S05-10, S05-11,
S05-14 and S05-8 turn them on, each with its box. If one of those slips,
that part of a past year is for looking only, and nothing changes
silently.

**What can slip without a schema change** (design 11), only by the owner's
decision: S05-8 first (S05-3 AC7 then stays in force for the boundary, so
its tools are off while a past year shows), then S05-6 (the year's map
covers most back-filling). S05-10, S05-11 and S05-14 are what O50 asked
for and shouldn't slip.

**The schema change.** S05-1, first, is Sprint 5's only schema change (D9:
one per sprint), schema v4 to v5, through drift's `make-migrations` steps
and generated schema tests (O15). Before v1.0 nothing more is needed: no
copy of the file before the upgrade and no tests that stop the upgrade at
every statement (O15; D9's extras wait for the "Ready for v1.0" story).
Anything else in Sprint 5 that needs a table or a column would have to
join `from4To5` and be designed before S05-1 starts; nothing here does.

**S04-43's guard list.** Every story that adds a box, a sheet or a screen
adds it to the guard list that keeps controls above Android's navigation
bar (`test/support/surface_scan.dart`; S04-43 AC5), with a `shows` that
names something only the full surface has. That is part of each story, not
a reason to reorder.

## Texts and labels

New texts used by these stories; the stories quote them exactly. "Design"
means design 6.1, 6.3 or 6.5 gives the words; the design calls the four
new answers' labels ("It moved later", "It changed later", "It wasn't
there yet", "It's back") proposals. "Proposal" means the design gives no
words and the analyst proposes them. Every row is open to the owner's
change (Q206); nothing stored depends on any of them. Dates are shown as
"Jun 14, 2022"; the names and years are examples.

| Where | Text | Source |
| --- | --- | --- |
| "Move Feeder 4 here?" (existing title), its two answers on today's map (S05-4) | "It moved", "Fix position" | Design |
| Under "It moved", with a "Change date" button (S05-4) | "From today. Earlier dates keep the old place." | Design |
| Under "Fix position" on today's map (S05-4) | "It was always here." | Design |
| The date picker's helper, in every "Change date" (S05-4, S05-5, S05-6, S05-10, S05-14) | "Not sure of the day? Use Jan 1 of that year." | Design |
| "Edit shape"'s Save box, its title (S05-4, S05-10) | "Save the new shape of Food plot 2?" | Proposal |
| Its two answers on today's map (S05-4) | "It changed", "Fix the outline" | Design |
| Under "It changed" / under "Fix the outline" on today's map (S05-4) | "From today. Earlier dates keep the old shape." / "It was always this shape." | Proposal (design: "As above") |
| The advice under "It moved", "It moved later" and "Fix position" (S05-13 AC7) | "1 entry from these dates will show Feeder 4 here." / "3 entries from these dates will show Feeder 4 here." (none: no line) | Proposal |
| The feature sheet's button, replacing "Delete" (S05-5) | "Remove" | Design |
| "Remove"'s box, its title on today's map (S05-5) | "Remove Feeder 4?" | Proposal |
| "Remove"'s answers and their lines (S05-5, S05-14) | "No longer there": "It stays on earlier years' maps with its entries and photos." / "Delete": "It was a mistake. It goes from every year." (followed by today's "Its 3 log entries are kept." when it has entries) | Design (the second sentence after "Delete" is S03-10 AC6's) |
| The feature form's optional date (S05-5, S05-11) | "On the property since" | Design |
| Under it on today's form (S05-5) | "Leave blank if it has always been there." | Proposal |
| A removed feature's sheet, and a year's map's sheet for a feature taken down that year (S05-3, S05-5) | "Removed Jun 2, 2025" | Design |
| A removed feature's sheet, its answer (S05-5, S05-14) | "It's back" | Design (proposal) |
| Under "It's back" (S05-5, S05-14) | "From today. Earlier dates keep it off the map." | Proposal |
| The sheet's line for the place shown, on a year's map or a date (S05-3) | "Here from Jun 14, 2022 to Mar 2, 2024", "Here since Jun 14, 2022", "Removed Jun 2, 2023" | Design |
| The filter sheet's switch under "Year" (S05-2, S05-3) | "Only features with work logged" | Design |
| The "Year" helper, replacing "Shows only features with work logged that year." (S05-3 AC2) | "Shows where things were that year." | Proposal |
| The past year's card, with its button (S05-3) | "Showing the 2023 map", "Show today" | Design |
| The line while a tool is off on a past year or a date, before S05-8, S05-10, S05-11 and S05-14 turn it on, with "Show today" (S05-3 AC7, S05-12 AC5) | "Changes to an earlier map come in a later version." for features; for the boundary while S05-8 hasn't shipped: "The boundary can be changed on today's map." | Proposal |
| A past year's box, its title (S05-10, S05-14, S05-8) | "Change the 2023 map?" | Design |
| "It moved later" and its lines, with "Change date" (S05-10) | "It moved later": "It was here until it moved on Jan 1, 2024." "This changes where Feeder 4 was up to Dec 31, 2023. From Jan 1, 2024 nothing changes." | Design |
| "Fix position" on a past year or a date, its line in each case (S05-10) | "This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024." / "This changes where Feeder 4 was from Jun 14, 2022 until today. Today's map changes too." / "This changes where Feeder 4 was in every year, today's map included." | Design |
| The maps a change reaches, under each answer's line (S05-10, S05-14, S05-8) | "Maps that change: 2022 to 2024." / "Maps that change: 2023." | Proposal |
| An area's or line's answers on a past year (S05-10) | "It changed later", "Fix the outline" (lines as "It moved later" and "Fix position", with "shape" for "place" where the sentence names it) | Design |
| One line when an answer isn't offered (S05-10, S05-14) | For example "Feeder 4 moved on Mar 3, 2024, so it was still there after 2023." | Design |
| The form opened from a past year, its section (S05-11) | "When was it there?", "On the property since", "Still there today", "Taken down on" | Design |
| A past year's "Add" box, its title, lines and buttons (S05-11) | "Add to the 2023 map?"; "Feeder 9 will be on the map from Jan 1, 2023 to Dec 31, 2023: the 2023 map only." or "Feeder 9 will be on the map from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's."; "Add", "Cancel" | Design (buttons: design 10) |
| Advice on a past year's "Add" (S05-11, S05-13) | "With these dates it won't be on the 2023 map." | Design |
| "Edit" opened from a past year, one line on the form (S05-11) | "Name, type, activity and notes are the same in every year." | Design |
| "It wasn't there yet" and its lines (S05-14) | "It wasn't there yet": "It was put in on Jan 1, 2024." "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes." | Design |
| "No longer there" on a past year, its lines (S05-14) | "It was taken down on Jan 1, 2023." "It comes off the 2023 map and every later one, today's included. Earlier maps keep it." | Design |
| Messages after a change (S05-4, S05-10, S05-11, S05-14) | "Feeder 4 was here until Dec 31, 2023.", "Feeder 9 added to the 2023 map.", "Feeder 4 is on the map from Jan 1, 2024." (and "Feeder 9 added. Your filters hide it." as today) | Design |
| A write refused because the place's dates changed while the box was open (S05-10 AC10) | "Feeder 4's dates changed meanwhile. Nothing was saved." | Proposal |
| The map on a date, its card and button (S05-12) | "Showing the map on Feb 3, 2023", "Show today" or "Show 2024" | Design |
| The entry form's picker, the group of features not there on the entry's date (S05-7) | "Not there on that date" | Design |
| Advice on an entry that names a feature for a date it wasn't there (S05-7, S05-13) | "Feeder 4 wasn't on the map on Mar 3, 2021. The entry keeps it." | Design |
| The sheet opened from such an entry's "Location on map" (S05-7) | "It wasn't on the map on Mar 3, 2021." | Design |
| Advice on a date with entries on the other side of it (S05-13, S05-14, S05-5) | "3 entries before Jan 1, 2024 name Feeder 4. They keep it." (and "after" for "No longer there") | Design |
| The feature sheet's row that opens the list of places, and the list's title (S05-6) | "Where it's been" | Design |
| Its rows' dates (S05-6) | "Since Jun 14, 2024", "Until Jun 13, 2024", "Jun 14, 2022 to Jun 13, 2024", "Removed Jun 2, 2025" | Design (the third: proposal, for a place between two moves) |
| Its rows' buttons, and the list's button (S05-6) | "Show", "Fix position" (or "Fix the outline"), "Change date", "Remove this change"; "Add an earlier place" | Design |
| A row replaced by another with the same date (S05-6) | "Replaced: another place has the same date." | Proposal |
| The boundary's answers (S05-8) | "The property changed", "Fix the outline", "No boundary from", "No boundary yet", "Remove it from every year" | Design |
| Validation messages (S05-13 AC6) | "Date can't be in the future" (the entry form's, reused); "Enter the date it was taken down."; "Must be after the date it was put in."; "Choose a date from Jan 1, 2024 to Mar 2, 2024." (the answer's limits); "The only place can't be removed. Delete the feature instead." | Proposal (the first is today's) |

## Stories

### S05-1 Schema v5: where features and the boundary were

Status: Todo
Traces: MAP-15 to MAP-18 (proposed, Q205), SYN-10, D1, D3, D5 to D9, D14 to D16, D35, D36, O15; design 6.2, 6.6, 6.7

Plumbing; nothing a user sees changes. Sprint 5's one schema change (D9),
built whole in one story so no build has half of it.

**Acceptance criteria**

1. Given schema v5, then `map_feature_placements` (the common columns;
   `property_id` and `map_feature_id`, TEXT NOT NULL with foreign keys;
   `effective_from` and `geometry`, TEXT NULL) and `property_boundaries`
   (the common columns; `property_id`; `effective_from` and `boundary`,
   TEXT NULL) exist, with indexes on `property_id` and on
   `map_feature_id`, no UNIQUE, and CHECKs only that `effective_from` is
   null or matches the date pattern `log_entries` uses and that the shape
   is null or `json_valid`; no CHECK joins the date and the shape (D8).
   The registry gives the roles of design 6.2's table: `property_id` and
   `map_feature_id` set once; `effective_from` and the shape shared, each
   its own merge field, with history kept; `map_features.geometry` and
   `properties.boundary` derived. The registry test passes. [unit]
2. Given a schema 4 database with a live feature, a deleted feature, a
   feature whose shape is JSON this version can't read, a property with a
   boundary and one without, when it upgrades to v5 (`from4To5`), then
   every feature, deleted ones included, has exactly one placement whose id
   is the UUID v5 of `map_feature_placements` and the feature's id, with
   the feature's `property_id`, `created_at`, `created_by`, `updated_at`,
   `updated_by` and `deleted_at` copied as stored, `effective_from` null
   and `geometry` the feature's text unchanged; the property with a
   boundary has one boundary row made the same way (the UUID v5 of
   `property_boundaries` and the property's id), and the other has none.
   No existing row changes, upgrading two copies of the file gives the
   same rows, and drift's generated schema check for 4 to 5 passes.
   [unit]
3. Given a backup made at schema 4, when it is restored into this build,
   then it is upgraded as it is restored and the map shows the same
   features and boundary as before. [unit]
4. Given a feature is added, then the feature and its first placement (its
   id derived as in AC2) are written in one transaction; given the add
   carries a first date, and a "not there" date with it (S05-5, S05-11),
   then those rows are written in the same transaction, the "not there"
   row with a UUID v4. Given any write to a placement or a boundary row,
   then it goes through the write path (D5), and afterward
   `map_features.geometry` equals the shape of the feature's latest
   placement that has one, and `properties.boundary` equals the latest
   boundary row's shape, null included, each written by one function
   through `RowWriter.setDerived` (D7). [unit]
5. Given a source scan of `app/lib/`, when `map_features.geometry` or
   `properties.boundary` is written anywhere but through `setDerived` in
   the function that keeps it, then the scan fails. [unit]
6. Given a feature with several placements, when it is deleted
   (`FeatureService.softDelete`), then each of its live placements gets the
   feature's `deleted_at`, as its photos do (D3). [unit]
7. Given a property with no live boundary row, when a boundary is drawn,
   then the row written has the derived id; given that row was
   soft-deleted, then drawing restores it with the new shape and writes no
   second row. [unit]
8. Given rows with a shape this version can't read, an `effective_from`
   that isn't a date, or neither a date nor a shape, when the repositories
   read them, then nothing throws (D16): the unreadable shape is handed
   out as stored and never rewritten, and the empty row is ignored. The
   feature repository hands out each feature with its live placements, and
   the property repository each property with its live boundary rows.
   `MapFeatureInfo` gains the placements, with a default of one placement
   from the beginning holding `geometry`, so the code that builds one
   today doesn't change. [unit]
9. Given the existing callers, until the screen stories change them, then
   `setGeometry` changes the shape of the feature's latest placement with a
   shape, `setBoundary` changes the latest boundary row's shape (or writes
   the first row, AC7), and `clearBoundary` soft-deletes every boundary
   row. Every existing map, entry and photo test passes unchanged, except
   those that pin a `changes` row for `map_features.geometry` or
   `properties.boundary` (S03-7 AC17; for example
   `test/core/data/map_history_round7_qa_test.dart` and the registry
   tests), which now expect it on the new tables' rows, each with a dated
   note. [unit, widget]

**Notes for the developer**

- **Steps** (design 11, as S04-2 did for v4): the tables in
  `app/lib/core/data/tables/map_feature_placements.dart` and
  `property_boundaries.dart`; add them to `database.dart`; raise
  `schemaVersion` to 5; run `dart run drift_dev make-migrations` (it
  writes `app/drift_schemas/app_database/drift_schema_v5.json` and
  regenerates `database.steps.dart` and `test/drift/app_database/generated/`);
  write `_from4To5` and add it to `stepByStep`; the registry
  (`write/table_registry.dart`); then `dart run build_runner build
  --delete-conflicting-outputs`.
- **The migration** uses only SQL and the versioned schema and derives
  every id (D9), as `_from2To3` and `_ownersAndAccountsFromLists` in
  `database.dart` do. Its data test goes beside
  `test/drift/app_database/migration_v3_to_v4_test.dart`
  (`migration_v4_to_v5_test.dart`). O15: no copy of the file first, no
  stop-at-every-statement tests.
- **The derived columns** are kept as `properties.owners` is kept from
  `property_owners` (`property_owner_repository.dart`, `setDerived`): one
  function per column, run after any change to the rows, in the same
  transaction. `map_features.geometry` is NOT NULL: for a feature whose
  latest placement is "not there", it keeps the last shape it had.
- **The source scan** (AC5) goes beside
  `test/core/data/write/write_path_scan_test.dart`, with the `analyzer`
  package already used there (dev only).
- **Rules no CHECK states** (design 6.2: a live feature has at least one
  live placement with a shape; a placement's shape has its feature's
  kind; a row with no date and no shape says nothing) go into the
  registry's `rules` for the sync design pass. Changes from another phone
  skip validations (D11).
- **Files likely touched:** the two new tables, `database.dart`,
  `write/table_registry.dart`, `repositories/map_feature_repository.dart`,
  `repositories/property_repository.dart`, `feature_service.dart`,
  `core/domain/map/map_feature.dart` (`MapFeatureInfo`). Probably not
  `backup_service.dart`: a schema 4 backup already upgrades on restore
  (AC3 proves it).
- `changes` rows already recorded for the two columns stay as they are;
  from schema 5 a shape's history is recorded against the new rows (M10).
- No screen changes, no new package.

### S05-2 Places over time: reading the map for a date or a year

Status: Todo
Traces: MAP-9, MAP-17, MAP-18 (proposed, Q205), D2, D16, D37, O38, O49 (questions 3 and 4); design 6.3 ("Reading", "Show"), 6.4; H4

Pure Dart; no screen. It doesn't need S05-1: a placement here is a plain
value (an id, a date or none, a shape or none, created time).

**Acceptance criteria**

1. Given a feature's live placements, then they are put in date order,
   "from the beginning" first; two with the same date are ordered by the
   one created later (then the higher id), which counts, and the other is
   reported as replaced. Each place that counts holds from its date to the
   day before the next one's date; the last holds "until today", with no
   end stored. [unit]
2. Given a date, then the place on that date is the last placement whose
   date is on or before it: before the first dated placement the feature
   wasn't there yet; on a move's own day it is at the new place; between
   moves at the earlier one; after a "not there" row it isn't there; after
   being put back it is at the place put back. [unit]
3. Given today's view, then each feature is at its last placement, and a
   feature whose last placement is "not there" isn't on today's map; no
   clock is read. [unit]
4. Given a year, then the year's map holds every feature that was there on
   some day of the year, each with the last shape it had that year: a
   feature moved in June shows at its new place; one taken down in June is
   on that year's map, with its "Removed" date, and not on the next; one
   put in during the year is on it; one not there at all that year isn't;
   a year before the first dated placement shows only what was there
   from the beginning; the current year is today's map plus what was taken
   down this year; a year after today's reads as today's map. [unit]
5. Given any of the three resolvers (today, a date, a year), then each
   feature comes with the place shown: the placement's id, its first day
   (or none), its last day (or "until today"), whether it is the
   feature's first, whether anything comes after it, and whether that is
   a "not there" row. [unit]
6. Given a placement whose shape this version can't read, then the feature
   was there: it is listed and not drawn (D16). A row with neither a date
   nor a shape is ignored. [unit]
7. Given boundary rows, then the boundary on a date and in a year come from
   the same functions (a row with no shape: no boundary from that date).
   [unit]
8. Given design 6.3's "Show" table, then a new function beside
   `MapFilter.showing` gives, for every row of the table, the feature's
   activity and type shown again and then the smallest change that shows
   it; where the year changes to the last year the feature was there, the
   "Only features with work logged" switch also goes off when it has no
   work logged in that year. It takes plain values (was it there in the
   year, is it on today's map, the last year it was there, its years with
   work), so `map_filter.dart` learns nothing about placements. No screen
   calls it until S05-3. [unit]
9. Given `MapFilter`, then it gains "only features with work logged": on by
   default; written to the filter's text as a new key; a filter saved
   without it reads as on; no existing key changes name or meaning (D6),
   so v0.4.0, which ignores keys it doesn't know, reads the rest (a test
   reads a v5 filter's text through the same parse v0.4.0 uses for its
   keys); equality and the default filter take it into account;
   `hidesByYear` is false when it is off. The tests that pin the filter's
   exact text change, each with a dated note. [unit]
10. Given `core/domain/`, then it stays pure (`test/core/layers_test.dart`)
    and no rule reads a clock: today, a date and a year are parameters
    (D2). [unit]

**Notes for the developer**

- **Files:** new `app/lib/core/domain/map/placements.dart` (the name is a
  suggestion), `app/lib/core/domain/map/map_filter.dart` (the new field
  and the new "Show" function), their tests under
  `test/core/domain/map/`.
- Follow `versionInEffectOn` and `versionForYear`
  (`core/domain/plan_rules.dart`): effective dates, pure rules, and "the
  one in effect at the end of the year" for a year.
- Dates are work dates, `YYYY-MM-DD` (D2). "From the beginning" is null.
- The fourth row of 6.3's table (a year, there that year, no work logged
  in it: the switch goes off and the year stays) changes what S04-31 and
  S04-38 built for the screen; that change lands in S05-3, which moves the
  callers. O38's words still hold: "Show" keeps the year unless the year
  is what hides the feature.

### S05-13 What a change may do: the answers, their dates, validations and advice

Status: Todo
Traces: MAP-15 to MAP-18 (proposed, Q205), NFR-15 (changed wording proposed), D11, D35, D38, D40 (proposed; the dates shown, Q204), O18, O49 (questions 1 and 2), O50; Q201, Q202, Q203; design 6.3 ("What a change may do", "Validations", "Advice"); H8

Split from the design's S05-2 (its criteria 6, 7, 8, 10's second half, 11
and 12). Pure Dart; no screen. The functions the boxes and the writes
both call.

**Acceptance criteria**

1. Given a feature's placements, the place shown, the view (today, a past
   year, the current year, a date) and today, then one function per
   question says whether it is offered, its default date and its limits,
   as design 6.3's table: "It moved" / "It changed" (today's view, nothing
   after the place shown); "Fix position" / "Fix the outline" (always);
   "It moved later" / "It changed later" (a past year, the place runs past
   Dec 31 of it; Q201); "It wasn't there yet" (a past year, the place is
   the first and runs past the year; Q202); "No longer there" (nothing
   after the place shown; by default today, on a past year Jan 1 of that
   year or the first day allowed, if later); "It's back" (the place shown
   is followed by "not there" and nothing else); a past year's "Add" (Q203:
   "On the property since" Jan 1 of the year by default, any day up to
   today, or blank; "Taken down on" after it, up to today, Jan 1 of the
   next year by default). Tests cover a place that ends inside the year,
   runs past it, runs until today, is the only one, is the first, and is
   followed by "not there". [unit]
2. Given the boundary's rows, then the same functions give its answers
   (design 6.5): "The property changed" or "Fix the outline"; "No
   boundary from" or "Remove it from every year"; on a past year "It
   changed later", "No boundary yet" and "Add to the 2023 map?"'s dates
   for a year with none (every year when the property has no boundary at
   all; up to the day before the first outline when one begins later;
   from Jan 1 of the year when it was removed before). [unit]
3. Given an answer that isn't offered, then the function gives the one
   line that says why, for example "Feeder 4 moved on Mar 3, 2024, so it
   was still there after 2023." [unit]
4. Given today's view, when the place shown began today or the feature was
   added today (passed in as a local date, D2), then a change of place is
   a fix and no question is asked (the plain case, O49). [unit]
5. Given an answer and its date, then one function gives the dates it will
   change (first and last day), whether today's map is among them, and
   which years' maps change (the years for which the year's map rule
   would draw the changed place); and given an "apply" function that
   applies the answer to the rows, then over generated histories (1 to 5
   places, random past years, no two places with one date) the place
   changes on exactly the days named, checked day by day, and the year's
   map shows the result. [unit]
6. Given the validations of 6.3, then each is a function with its message,
   called by the forms and the repositories alike (D11): a date is a real
   date and not in the future; a shape passes today's rules (S03-6 AC3 and
   AC4, the point limit) and has the feature's kind; "No longer there"
   and "Taken down on" need a date; "Taken down on" is after "On the
   property since"; each answer's date is inside its limits; the last
   placement with a shape can't be removed. [unit]
7. Given the advice of 6.3, then each is an `Advice` with its counts and
   never blocks (O18): an entry dated when a feature it names wasn't
   there; a "No longer there" or "It wasn't there yet" date with entries
   on the other side of it; under "It moved", "It moved later" and "Fix
   position", how many entries in the changed dates will show the feature
   at the new place; a "Change date" in "Where it's been" that passes or
   equals another place's date; a past year's "Add" whose dates keep the
   feature off the year shown. [unit]
8. Given the box's sentences in "Texts and labels", then one function
   builds each from the answer, its dates and the feature's name, in each
   of 6.1's cases (both dates; until today; the only place). [unit]
9. Given `core/domain/`, then it stays pure and no rule reads a clock.
   [unit]

**Notes for the developer**

- **Files:** `app/lib/core/domain/map/placements.dart` (or a sibling such
  as `placement_changes.dart`), `core/domain/` messages beside
  `entry_validation.dart`'s (reuse `futureDateMessage`), tests under
  `test/core/domain/map/`.
- The design's throwaway check (section 2) generated 137,317 histories;
  AC5's test needn't be that large, but it should be seeded and cover
  every answer.
- A move inside the year shown isn't offered as "It moved later": its
  date starts at Jan 1 of the next year (6.1). "No longer there"'s date on
  a past year can be inside the year; the feature then stays on that
  year's map marked "Removed …".
- One phone's histories only: two places with one date come from a merge
  (6.6), and the rules order them (S05-2 AC1); they needn't be generated.

### S05-3 The year's map

Status: Todo
Traces: MAP-9, MAP-17 (proposed, Q205), MAP-18 (proposed), S04-31, S04-38, D37, O38, O49 (questions 3 and 4); design 6.1 ("The map has three views"), 6.4, 6.10; H4, H11

As a landowner, I want to choose a year and see the map as it was then, so
that I can see where things stood that year.

**Acceptance criteria**

1. Given a year chosen in "Filters", when the map shows, then each feature
   is drawn where it last stood that year, and features that weren't there
   aren't drawn; given "Any year", then today's map; given the current
   year, then today's map and what was taken down earlier this year.
   [widget]
2. Given the filter sheet, then under "Year" a switch, "Only features with
   work logged", is on by default and behaves as MAP-9 does today; off,
   every feature that was there that year shows. It is saved with the
   filter, a filter saved before it reads as on, and a save that fails
   says so and the map stays as it was (S04-34 AC6). The helper under
   "Year" reads "Shows where things were that year." [unit, widget]
3. Given a year's view, then the legend and "Showing 8 of 12 features"
   count the view's features; when the view shows nothing, the camera
   starts where today's map would, and "Put your property on the map"
   shows only for a property with nothing in any year (S04-4 AC5, S04-35
   AC6); changing the year doesn't move the camera. [widget]
4. Given a year whose boundary differs from today's (rows written
   directly), then the boundary drawn is that year's. [widget]
5. Given a past year, then one card over the map reads "Showing the 2023
   map" with "Show today", and holds the count and "Clear" too when the
   filters hide something (one card, not two); it stays while a tool
   runs; it doesn't show for "Any year" or the current year. "Show today"
   saves the filter with "Any year" and keeps the other filters; a failed
   save says so and the map stays. [widget]
6. Given a feature's sheet opened on a year's map, then it shows the
   feature as the view draws it: its measurement from that shape, and
   "Here since …", "Here from … to …" or "Removed …". "Move" and "Edit
   shape" start from that shape. Given the view changed while the sheet
   was open, then neither starts. [widget]
7. Given a past year, then until S05-10, S05-11 and S05-14 are built (and
   S05-8 for the boundary), "Add", "Move", "Edit shape", "Remove" and the
   boundary's tools are off, with one line and "Show today" (Texts and
   labels); "Log work here" works as today. This is the starting state
   those stories replace, so no commit lets a past year be changed without
   its box. [widget]
8. Given a hidden feature, when "Show" is tapped on the snackbar or on the
   sheet's line, then it follows design 6.3's table through S05-2 AC8's
   function. S04-31's and S04-38's tests for a feature with no work in the
   chosen year change to expect "the switch goes off, the year stays",
   each with a dated note. [widget]
9. Given the year's placement has a shape this version can't read, then the
   feature is listed and not drawn, as today (D16). [widget]

**Notes for the developer**

- **Files:** `features/map/map_data.dart` (`mapViewProvider` resolves the
  list once, before the filter and the scene; its key gains the view),
  `features/map/map_screen.dart`, `features/map/filters_sheet.dart`,
  `features/map/feature_sheet.dart`, `core/data/map_filter_store.dart`,
  `features/map/map_overlays.dart` (the card), `core/domain/map/map_filter.dart`.
  `buildMapScene`, `MapLegend.of` and `FeatureCounts.of` don't change:
  they are given resolved features (D21).
- **One place resolves** (design 6.4): nothing below `mapViewProvider`
  learns about dates.
- The "Year" list stays the plan's years (`selectableYearsProvider`); no
  earlier years are offered (H11). A place from before the plan is
  entered in "Where it's been" (S05-6).
- The tools turned off in AC7 include `_openAddSheet`'s boundary row,
  which reads `widget.property.boundary`; on a year's view it reads
  whether the view has a boundary once S05-8 is built.
- With S05-15 (optional) in the same batch, the cards' column shows its
  sign when cut.

### S05-12 The map on a date

Status: Todo
Traces: MAP-5, MAP-17 (proposed, Q205), D25, D28, D37; design 6.1 ("On a date"), 6.4, 6.10; H9

As a landowner opening an entry's place, I want to see the map as it was
on the entry's date, so that a feeder moved in June still shows where it
stood for February's entry.

**Acceptance criteria**

1. Given the Map route that names a feature (`AppRoutes.mapFeature`), then
   it can also carry a date; a date that isn't a real date, or is in the
   future, reads as none. [unit]
2. Given a route with a feature and a date, when the feature's place on
   that date isn't the one today's map shows, then the Map tab shows every
   feature and the boundary as they stood that day, centers on the feature
   and opens its sheet; when it is the same place, the map opens as today
   (S03-10 AC9). For a feature moved in June, a February date opens on the
   old place and a July date on the new one. [widget]
3. Given a visit to a date, then a card reads "Showing the map on Feb 3,
   2023" with one button: "Show today", or "Show 2024" when a year is
   chosen in "Filters". The year in "Filters" doesn't apply during the
   visit; the other filters do. Nothing is saved. [widget]
4. Given a visit, then it ends with its button, when another property
   becomes current (D25), and when the overview opens (D28); a Map route
   that names a feature still ends the overview. [widget]
5. Given a visit, then until S05-10 and S05-14 are built, "Move", "Edit
   shape" and "Remove" are off, as S05-3 AC7; "Add" and the boundary's
   tools are never offered during a visit. [widget]

**Notes for the developer**

- **Files:** `core/app/app_routes.dart` (`mapFeature` gains an optional
  date), `app.dart` (the route), `features/map/map_screen.dart`
  (`_focusOnce`, the visit's state, which is never stored),
  `features/map/map_data.dart` (the view), `features/map/map_overlays.dart`
  (the card).
- A date is kept for the visit only, in the screen's state, never in the
  saved filter or `local_settings`.
- Entry links start carrying the date in S05-7; this story's tests open
  the route directly.
- A feature that wasn't there on the route's date isn't drawn on that
  day's map, so AC2 would open a visit without it. S05-7 AC3 says what
  opens instead (the sheet over today's map, with its line); until S05-7,
  such a route opens as today (S03-10 AC9).
- With S05-17 (optional) in the same batch: `_focusOnce` centers the
  feature above its sheet.

### S05-9 Changing a place: the writes

Status: Todo
Traces: MAP-15 to MAP-18 (proposed, Q205), D5, D11, D35, D36, D38, D40 (proposed; AC2 waits for it, Q204), S04-34, M10; design 6.3, 6.6, 6.10

Plumbing: every screen story calls these, so they are built once.

**Acceptance criteria**

1. Given a feature's placements or a property's boundary rows, then there
   is one function per change, each in one transaction: fix a place's
   shape; "it moved" (a new row from a date); "it moved later" and "add an
   earlier place" (a new row that takes a place's date, while that place
   takes the move's date); set a place's date ("It wasn't there yet", "On
   the property since", "Change date"); "not there from" a date; "it's
   back"; remove a row (soft delete). [unit]
2. **Waits for D40 (Q204).** Given each function is called with the
   placement's id and the dates the user was shown (its own date and the
   next place's), when the stored rows no longer match them, then it
   throws a `StateError` and writes nothing. [unit]
3. Given a feature that is deleted, or a place that is gone, when a change
   is asked for it, then it throws a `StateError` and writes nothing, as
   `setGeometry` refuses a deleted feature today. [unit]
4. Given each function, then it runs S05-13's validations before writing
   and throws an `ArgumentError` when one fails (D11); `isWriteRefusal` is
   true for every refusal in AC2 to AC4. [unit]
5. Given each change, then afterward the derived column is right (S05-1
   AC4), the changed rows are stamped, and `changes` holds one row per
   field changed, with the earlier shape (M10). [unit]
6. Given rows stored in the database, when each change is applied, then
   the place changes on exactly the days S05-13 AC5's function names, and
   no other. [unit]

**Notes for the developer**

- **Files:** `core/data/repositories/map_feature_repository.dart` (or a new
  placement repository), `core/data/repositories/property_repository.dart`
  (or a boundary repository), `core/data/feature_service.dart` for the
  writes across tables. Stay in `core/data/`; no screen changes.
- No new error type: `ArgumentError` for a validation, `StateError` for a
  feature that is gone or (AC2) a place whose dates changed (design 6.10;
  the out of scope table leaves a refusal type to the sync design pass).
- Changes from another phone skip the validations and AC2's check (D11).
- If D40 isn't accepted when this story starts, build AC1 and AC3 to AC6,
  leave AC2's parameters in the signatures, and the main session asks the
  owner.

### S05-4 "It moved" or "Fix position"

Status: Todo
Traces: MAP-3, MAP-15 (proposed, Q205), NFR-5, D35, D40 (proposed; the dates shown, Q204), O49 (questions 1 and 2); design 6.1 ("On today's map"), 6.10

Today's map only (and the current year chosen in "Filters", which counts as
today); S05-10 does a past year.

As a landowner who moved a feeder, I want to say it moved, so that earlier
entries keep its old place; and when the pin was just wrong, fix it
everywhere.

**Acceptance criteria**

1. Given "Move" on a point on today's map, when the drag ends, then "Move
   Feeder 4 here?" offers "It moved" and "Fix position", each at least 48
   dp, with the lines in "Texts and labels". "It moved" adds a placement
   from today; "Fix position" changes the shape of the placement shown.
   [widget]
2. Given "It moved", when "Change date" is tapped, then the picker offers
   only days after the current place began, up to today, with the helper
   "Not sure of the day? Use Jan 1 of that year."; the advice line shows
   how many entries in the changed dates will show the feature at the new
   place (S05-13 AC7). [widget]
3. Given "Edit shape" on a line or an area, when Save is tapped and the
   shape changed, then after the full shape check a box asks "It changed"
   or "Fix the outline"; an unchanged shape saves as today, with no box.
   [widget]
4. Given the day a feature was added, or the day of its latest move, then
   the dialog is today's ("Cancel" and "Move") and the save is a fix
   (S05-13 AC4). [widget]
5. Given "It moved" saved, then today's map shows the new place, last
   year's map shows the old one, and the map on a date before the move
   (S05-12's route with that date) shows the old place. [widget]
6. Given a box or a date picker open, then the answer is used only while
   the same property is current and the same point is being moved or the
   same edit is running (6.10); otherwise nothing is written. A refused
   write shows "The point couldn't be moved." or the shape's message, and
   the tool goes on with the drag kept. [widget]
7. Given Save's question showing over a shape edit, then "Cancel" returns
   to the edit with its moves; a tapped reminder asks "Discard changes to
   this shape?" and "Discard" ends the edit, closes the question and
   writes nothing; Save is disabled only while the write runs (S04-33 AC3
   and AC4). [widget]
8. Given the current year chosen in "Filters", then a feature on today's
   map gets the same two answers, and one taken down earlier this year,
   which that map still shows, gets "Fix position" alone, with the dates
   of the place shown. [widget]
9. Given the new "Edit shape" box, then it is on S04-43's guard list and
   its buttons are at least 48 dp. [widget]
10. On the phone: move a point with "Use my location" and choose "It
    moved" with gloves on; record the phone and whether either answer
    was hit by mistake. [manual]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart` (`_confirmMove`, `_saveEdit`,
  `_askingShape`), `features/map/move_point.dart`,
  `core/domain/map/feature_details.dart` (texts), and S05-9's writes in
  place of `setGeometry`.
- Keep the place shown (its id and dates) from before the first wait; it
  is what the write names (D40, once accepted).
- One box at a time, as `_askingShape` shares one today. `_savingShape`
  is true only for the write.
- The entry link's date is S05-7's; AC5 opens S05-12's route directly.

### S05-7 Entries and photos use the place on their date

Status: Todo
Traces: MAP-5, MAP-17 (proposed, Q205), PHO-2, D19, D37, O18, Q209; design 6.4; H5, H9

As a landowner reading an old entry, I want its "Location on map" and its
photos to show where the feeder stood that day, so that the record stays
true after a move.

**Acceptance criteria**

1. Given an entry that names a feature, when "Location on map" is tapped
   on the Entry screen, then the route carries the entry's start date, and
   the feature opens where it stood that day (S05-12 AC2). [widget]
2. Given the entry form's feature picker, then the features there on the
   entry's date are listed first and the others under "Not there on that
   date", still choosable; a feature the entry already names always
   shows; changing the entry's date regroups them. [widget]
3. Given an entry that names a feature for a date it wasn't there, then the
   entry form and the Entry screen show "Feeder 4 wasn't on the map on Mar
   3, 2021. The entry keeps it." and the entry saves. Its "Location on
   map" opens the feature's sheet on today's map with "It wasn't on the
   map on Mar 3, 2021."; when the feature isn't on today's map either,
   the sheet opens over today's map with that line and "Show", which
   follows design 6.3's table (Q209's assumption). [widget]
4. Given a photo with no position of its own (S03-14 AC11), then its place
   is its feature's shape on the photo's date (when it was taken, else its
   entry's start date, else the day it was added), in the entry and in
   the photo viewer. [unit, widget]
5. Given entries linked to features, then the links don't change:
   `entry_features` rows are as before, and nothing resolved is stored
   (D7, D18). [unit]

**Notes for the developer**

- **Files:** `features/log/entry_screen.dart` (the two calls to
  `AppRoutes.mapFeature`), `features/log/entry_providers.dart`
  (`propertyMapFeaturesProvider`), `features/log/map_location_picker.dart`,
  `features/log/entry_form_screen.dart`, `core/domain/map/feature_details.dart`
  (`pickerGroups`), `core/domain/photos/photo_location.dart`,
  `core/data/photo_providers.dart`, `features/photos/photo_viewer_screen.dart`.
- An entry's place uses its start date, as PLN-9 does (design 6.3).
- "Logged on site" is not this story: S05-8 AC3 changes its readers.

### S05-5 "No longer there", and "On the property since"

Status: Todo
Traces: MAP-3, MAP-4, MAP-16 (proposed, Q205), NFR-5, D3, D31, D38, O49 (questions 5 and 6), S04-34, D04-17, Q208, Q210; design 6.1 ("On today's map"), 6.6

Today's map and the current year only; S05-14 does a past year and a date.

As a landowner who took a feeder down, I want to mark it no longer there,
so that it stays on earlier years' maps with its entries and photos.

**Acceptance criteria**

1. Given a feature's sheet on today's map, then its button reads "Remove"
   and opens "Remove Feeder 4?", which offers "No longer there", with a
   date after the current place began and up to today (today by default),
   and "Delete", each with its line, each at least 48 dp (Q210's
   assumption: one box, no second "Delete Feeder 4?" dialog). [widget]
2. Given "No longer there" saved, then the feature, its entries and its
   photos are kept; it is off today's map and on the maps of the years it
   was there; the advice shows when entries name it after the date.
   [widget]
3. Given "Delete" chosen, then it behaves as today's "Delete" did (S03-10
   AC6, S03-17 AC5): a soft delete with its photos and placements, the
   sheet closes, and entries name it "Feeder 4 (deleted)". [widget]
4. Given the feature form, then it has "On the property since", optional;
   with a date, the feature isn't on earlier years' maps; it counts for
   "Discard changes?" (D31). On an existing feature it changes the first
   place's date, and shows S05-13's advice when it passes a later place's
   date; cleared, the first place is "from the beginning" again. [widget]
5. Given a feature taken down earlier this year, shown with the current
   year chosen in "Filters", then its sheet says "Removed Jun 2, 2026" and
   offers "It's back", which adds a placement from a date (today by
   default, after the "not there" date). [widget]
6. Given a failed or refused write, then it shows over the sheet, which
   stays open (S04-34 AC7); the sheet closes only while its route is
   current (D04-17). [widget]
7. Given "Remove Feeder 4?", then it is on S04-43's guard list. [widget]

**Notes for the developer**

- **Files:** `features/map/feature_sheet.dart`,
  `features/map/feature_form_screen.dart` (`_inputs` gains the date, D31),
  `core/domain/map/feature_details.dart` (`deleteFeatureMessage`'s second
  sentence is kept under "Delete"), `core/data/feature_service.dart`
  (through S05-9's writes).
- "It's back" on a past year and on a date is S05-14's (Q208).
- If the "Remove" result needs a change in `map_screen.dart` (closing the
  sheet, the message), keep it small; Developer 1 holds that file in this
  step, and the second to merge takes the first.

### S05-10 Fixing a past year's map: "Move" and "Edit shape"

Status: Todo
Traces: MAP-3, MAP-15 and MAP-17 (proposed, Q205), NFR-5, D35, D40 (proposed; AC10 waits for it, Q204), O50, Q201; design 5.1 (P3), 6.1 ("On a past year's map", "On a date", "What the map shows afterward"), 6.10; H8

As a landowner whose feeder stood by the creek in 2023 and is by the barn
now, I want to drag it to the creek on the 2023 map and say it moved
later, so that 2023 is right and today's map isn't touched.

**Acceptance criteria**

1. Given a past year, when "Move" on a point ends, then "Change the 2023
   map?" says the year is being changed and offers "Fix position" with the
   dates of the place shown, in 6.1's words for each case (both dates;
   until today, with "Today's map changes too."; the only place), and
   lists the years' maps that change. [widget]
2. Given the place shown runs past Dec 31 of the year (Q201's assumption),
   then "It moved later" is also offered, with "Change date" from Jan 1 of
   the next year to the place's last day or today, and its line names the
   dates that change and says later dates don't; given the place ended
   inside the year, then it isn't offered and one line says why. [widget]
3. Given "It moved later" saved, then the year's map and the earlier ones
   within the named dates show the new place; the next year's map, today's
   map and the derived column are unchanged; the map on a date before the
   move shows the new place and on a date after it the old place (Q201).
   [widget]
4. Given "Fix position" saved, then every date the box named shows the new
   place and no other date does. [widget]
5. Given a feature that moved within the year, then "Move" changes the
   later place, and the box names its dates ("from Jun 14, 2023 …").
   [widget]
6. Given "Edit shape" on a line or an area, when Save is tapped and the
   shape changed, then it asks "It changed later" or "Fix the outline" the
   same way. [widget]
7. Given any of these saved, then the map stays on the year, the camera
   doesn't move, and a message repeats the dates (for example "Feeder 4
   was here until Dec 31, 2023."). [widget]
8. Given the map on a date (S05-12), then "Move" and "Edit shape" offer
   "Fix position" and "Fix the outline" only, with the dates of the place
   shown. [widget]
9. Given these boxes, then S05-4 AC6 and AC7 hold for them (only while
   current; "Cancel" back to the edit; a tapped reminder's "Discard"), and
   they are on S04-43's guard list with every button at least 48 dp.
   [widget]
10. **Waits for D40 (Q204).** Given the place's dates changed while the box
    was open (rows written directly in the test), when an answer is
    tapped, then the write is refused, "Feeder 4's dates changed
    meanwhile. Nothing was saved." shows, and nothing changes. [widget]
11. On the phone: the box at Android's largest text size on a small
    screen; every answer and "Cancel" can be reached. [manual]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart` (`_confirmMove`, `_saveEdit`),
  `features/map/move_point.dart`, and the box built for S05-4. S05-13
  gives what is offered, the dates and the sentences; S05-9 the writes.
- The place shown (its id and dates) is taken from the view before the
  first wait, and is what the write names.
- If the owner answers Q201 "no", AC2 and AC3 go and nothing else moves.

### S05-11 A past year's map: "Add"

Status: Todo
Traces: MAP-16 and MAP-17 (proposed, Q205), NFR-5, D31, D35, D40 (proposed; the dates shown), O50, S04-30, S04-47, Q203; design 6.1 ("On a past year's map"), 6.10

As a landowner, I want to add a feeder that stood only in 2023 to the 2023
map, so that the 2023 map and its entries read right.

**Acceptance criteria**

1. Given a past year, when "Add" opens the feature form, then it ends with
   "When was it there?": "On the property since" filled with Jan 1 of that
   year (it can be cleared), "Still there today" on, and, with it off,
   "Taken down on" filled with Jan 1 of the next year (Q203's assumption).
   A line under them says which maps the feature will be on, and shows
   "With these dates it won't be on the 2023 map." when the dates keep it
   off the year shown. [widget]
2. Given a date in the future, or "Taken down on" not after "On the
   property since", then Save is blocked with the field's message. [widget]
3. Given the fields valid, when Save is tapped, then "Add to the 2023 map?"
   shows the dates and the maps; "Add" writes the feature and its rows in
   one write, and "Cancel" returns to the form. While the box shows, the
   form isn't busy: Back closes the box, nothing says "Saving…", and a
   tapped reminder isn't dropped (S04-47); a second box can't open.
   [widget]
4. Given the dates the form fills in, then they are part of its snapshot:
   an untouched form closes with no "Discard changes?", and a changed date
   asks (D31). [widget]
5. Given the feature saved, then the map stays on the year, "Feeder 9 added
   to the 2023 map." shows, and when the view hides the new feature, it
   says so with "Show", which follows 6.3's table (the switch goes off
   and the year stays). [widget]
6. Given the new-feature route, then it carries the year in view; a value
   that isn't a past year the app offers opens today's form (S04-30's rule
   for `accuracy`). [unit]
7. Given "Edit" on a feature while a past year shows, then the form has
   the line "Name, type, activity and notes are the same in every year."
   [widget]
8. Given the map on a date, then "Add" isn't offered. [widget]
9. Given "Add to the 2023 map?", then it is on S04-43's guard list with
   buttons at least 48 dp. [widget]

**Notes for the developer**

- **Files:** `features/map/feature_form_screen.dart` (the section, `_inputs`,
  and the box asked after the fields are checked and **before**
  `_saving`), `core/app/app_routes.dart` (`newMapFeature` gains the year),
  `app.dart`, `features/map/map_screen.dart` (`_pushForm`,
  `_announceAdded`), `features/map/add_sheet.dart` (turning "Add" on for a
  past year).
- If the box were asked inside `_save` as built, the form would say
  "Saving…" and drop reminders for as long as the box stayed open (6.10).
- The feature's rows (its first placement with the derived id, and a "not
  there" row when taken down) are one write (S05-1 AC4).

### S05-14 A past year's map: "Remove", and "It's back"

Status: Todo
Traces: MAP-16 and MAP-17 (proposed, Q205), NFR-5, D3, D38, D40 (proposed; the dates shown), O50, S04-34, D04-17, Q202, Q208; design 6.1 ("On a past year's map", "On a date"), 6.3

Split from the design's S05-11 (its criteria 7, 8, 10's second half and
11).

As a landowner whose 2023 map shows a feeder put in in 2024, I want to say
it wasn't there yet, so that it comes off 2023 and stays on today's map.

**Acceptance criteria**

1. Given a past year, when "Remove" is tapped on a feature's sheet, then a
   box titled "Change the 2023 map?" offers "It wasn't there yet", "No
   longer there" and "Delete", in that order (Q202's assumption), each with
   its line, date and limits (6.1); an answer that doesn't apply isn't
   offered, and one line says why. [widget]
2. Given "It wasn't there yet" saved, then the feature is off that year's
   map and earlier ones and unchanged from the date on; entries before the
   date show the advice. [widget]
3. Given "No longer there" saved from Jan 1 of the year, then the feature
   is off that year's map and later ones, today's included; given a date
   inside the year, then it is still on that year's map, marked "Removed
   …". [widget]
4. Given the map on a date (S05-12), then "Remove" offers what today's map
   would: "No longer there" when nothing comes after the place shown, and
   "Delete". [widget]
5. Given a feature whose place shown is followed by "not there" and
   nothing else, on a past year or a date, then its sheet offers "It's
   back" (Q208's assumption); on a past year it asks under "Change the
   2023 map?" with the dates it changes. [widget]
6. Given a failed or refused write, then S05-5 AC6 holds: it shows over the
   sheet, which stays open, and the sheet closes only while its route is
   current. [widget]
7. Given the new boxes, then they are on S04-43's guard list with buttons
   at least 48 dp. [widget]

**Notes for the developer**

- **Files:** `features/map/feature_sheet.dart`, the box built for S05-5,
  `core/domain/map/feature_details.dart` (texts). S05-13 gives what is
  offered and the sentences; S05-9 the writes.
- If the owner answers Q202 "no", AC1 loses its first answer and AC2
  goes.

### S05-8 The boundary by date

Status: Todo
Traces: MAP-6, MAP-18 (proposed, Q205), LOG-14 (changed wording proposed), D36, D37, D40 (proposed; the dates shown), O49 (question 7), O50; design 6.5, 6.10; H3

It can slip one release with no schema change (design 11): S05-3 AC7 then
stays in force for the boundary, so its tools are off while a past year
shows.

As a landowner who sold a pasture, I want entries logged there before the
sale to keep "Logged on site", so that the evidence stays true.

**Acceptance criteria**

1. Given an edited boundary on today's map, when Save is tapped, then it
   asks "The property changed" (a date up to today, today by default) or
   "Fix the outline"; not on the day the boundary was first drawn (the
   plain case). [widget]
2. Given "Delete boundary" on today's map, then it asks "No boundary from"
   a date, or "Remove it from every year". [widget]
3. Given an entry, then "Logged on site" uses the boundary on its start
   date: an entry logged in a pasture later sold still reads "Logged on
   site", on the Entry screen, in the entry form and for a photo's
   fallback. [unit, widget]
4. Given the boundary sheet, then it shows the acreage of the boundary in
   view; "Use the boundary's acreage?" and "Use as total acres" are
   offered only when today's boundary is the one changed or shown.
   [widget]
5. Given a past year (6.5's table), then "Edit shape" asks "It changed
   later" or "Fix the outline" under "Change the 2023 map?"; "Delete
   boundary" offers "No boundary yet", "No boundary from" and "Remove it
   from every year"; "Draw boundary" on a year with none asks "Add to the
   2023 map?"; each names the dates it changes. [widget]
6. Given the overview's point, "Place on map" and saved imagery, then they
   use today's boundary, unchanged. [unit]
7. Given another property made current while a box or the sheet is open,
   then nothing is written to either property and no offer shows (D04-13,
   D04-14). [widget]
8. Given the new boxes, then they are on S04-43's guard list with buttons
   at least 48 dp. [widget]

**Notes for the developer**

- **Files:** `features/map/boundary_sheet.dart`, `features/map/map_screen.dart`
  (`_saveEdit`, `_saveBoundary`, `_openBoundary`),
  `core/domain/map/logged_site.dart`, `features/log/logged_site_line.dart`,
  `features/log/entry_form_screen.dart` (its "Logged on site"),
  `core/domain/photos/photo_location.dart` (its fallback). `inner_point.dart`,
  `overview_data.dart`, `place_on_map_screen.dart` and
  `core/map/saved_imagery_section.dart` don't change (AC6).
- D37 amends Q75's "from today's boundary" for "Logged on site".
- `clearBoundary`'s interim behavior (S05-1 AC9) is replaced by AC2's
  answers.
- On a date, the boundary's tools stay off (6.5).

### S05-6 "Where it's been"

Status: Todo
Traces: MAP-17 (proposed, Q205), D35, D38, D40 (proposed; the dates shown), O49 (question 8), Q211; design 6.1, 6.3 ("Advice")

As a landowner, I want to see every place a feature has had and add the
ones from before, so that I can back-fill its history one feature at a
time.

**Acceptance criteria**

1. Given a feature's sheet, when "Where it's been" is opened, then it lists
   the feature's places, newest first, each with its dates ("Since Jun 14,
   2024", "Until Jun 13, 2024", "Jun 14, 2022 to Jun 13, 2024", "Removed
   Jun 2, 2025"), and "Show" on each place with a shape, which shows the
   map on that place's last day (S05-12; Q211's assumption for the current
   place). [widget]
2. Given "Add an earlier place", then the user gives the day it moved from
   there (up to today, and before the next move), then the place (a point
   is placed; a line or an area starts from the earliest shape); it is the
   same write as "It moved later": the new placement takes the earliest
   placement's date, or none, and the placement that was earliest gets
   the day of the move, in one transaction. [widget]
3. Given "Change date" on a row, then any day up to today is taken; a date
   that passes or equals another place's shows S05-13's advice and saves,
   and the list shows the new order. Given "Remove this change", then the
   row is soft-deleted; the only placement with a shape can't be removed.
   [widget]
4. Given "Fix position" (or "Fix the outline") on an earlier row, then the
   map on that place's last day opens with "Move" (or "Edit shape")
   started, and saving changes that row's shape only, after a box that
   names its dates (S05-10 AC8). [widget]
5. Given two placements with one date, then the one that doesn't count is
   shown as "Replaced: another place has the same date.", with "Remove
   this change". [widget]
6. Given a failed or refused write, then it shows over the sheet (S04-34
   AC7). [widget]
7. Given the list and its boxes, then they are on S04-43's guard list with
   buttons at least 48 dp. [widget]

**Notes for the developer**

- **Files:** `features/map/feature_sheet.dart` (the row), a new
  `features/map/places_sheet.dart` (the name is a suggestion),
  `features/map/map_screen.dart` (starting "Move" or "Edit shape" on a
  date visit).
- "Change date" in this list is free (any day up to today), unlike the
  boxes' limits: the order follows the dates and nothing is refused,
  because a merge can make the same thing (6.6).
- A "Removed" row has no shape: no "Show" and no "Fix position"; it has
  "Change date" and "Remove this change".

### S05-15 The map's status cards show they scroll (optional)

Status: Todo
Traces: MAP-1, MAP-14 (pending re-export), Sprint 4's out of scope row (QA round 21, v0.4.0 observation 79), D03-140, S04-16, Q207

Optional; built with S05-3, which adds the year's card to the same column.
If it isn't `Done` when the rest is, it moves to the next release.

**Acceptance criteria**

1. Given the property map's status cards or the overview's, on a 360 x 640
   dp phone with the center kept clear and the offline banner showing,
   when the cards' column is taller than its space, then a sign shows that
   it scrolls (Q207's assumption: the scrollbar's thumb stays visible
   while the column overflows); when everything fits, no sign shows.
   [widget]
2. Given the sign, then it is drawn once, by `MapOverlays`, for both maps;
   the cards' taps and their order don't change. [widget]
3. On the phone, at Android's largest text size, offline, with a past year
   shown: the sign is seen and the end of the offline banner is reached by
   scrolling. [manual]

**Notes for the developer**

- **Files:** `features/map/map_overlays.dart` and its tests; the
  property map and the overview pick it up from there.

### S05-16 "Go to my location"'s messages after the Map tab is left (optional)

Status: Todo
Traces: MAP-3, Sprint 4's out of scope row (v0.4.0 observation 2)

Optional; in Developer 1's column after S05-4, in the same file. If it
isn't `Done` when the rest is, it moves to the next release.

**Acceptance criteria**

1. Given "Go to my location" tapped, when the Map tab is left before the
   answer comes and the answer is a failure (permission denied, location
   off, timed out), then no message shows; it checks `_showing`, as the
   three requests that show "Finding your position…" do. [widget]
2. Given the tab still showing, then the failure messages show as today
   (S03-9 AC3), and a position found moves the camera as today. [widget]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart` (`_goToMyLocation`), its
  tests.

### S05-17 A feature opened from an entry is centered above its sheet (optional)

Status: Todo
Traces: MAP-5, S03-10 AC9, Sprint 4's out of scope row (v0.4.0 observation 27)

Optional; built with S05-12, which changes `_focusOnce`. If it isn't
`Done` when the rest is, it moves to the next release.

**Acceptance criteria**

1. Given an entry's "Location on map" (today's map or a date visit), when
   the map moves to the feature and its sheet opens, then a point is
   centered in the part of the map above the sheet at its first height,
   not under the sheet. [widget]
2. Given a line or an area, then its bounds fit in that part. [widget]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart` (`_focusOnce`), the map
  surface's move (`CenterOn`, `FitToBounds` padding, as S04-46 pads the
  overview's fit), their tests.

## Out of scope for v0.5.0

What a reader might expect here, and where it goes instead.

| Item | Requirement IDs | When |
| --- | --- | --- |
| The annual report and its map page, CSV export | RPT-1 to RPT-6, RPT-9 to RPT-11 | Designed by the architect during Sprint 5 (once S05-2 is merged), built in Sprint 6 (design 11). It needs a table, so a second schema change: not this sprint (D9). The report draws the year's map from S05-2's rules (D37) |
| Census basics | CEN-1, CEN-3, CEN-4, CEN-6 to CEN-8 | Not Sprint 5: it needs tables and a data model pass. A spotlight run reads its route on the run's date (D37) |
| Sign-in, Drive sync, members, roles and invites; the Drive sharing spike and the sync design pass | USR-3 to USR-7, SYN-2 to SYN-11 | After the owner's Google Cloud setup (Q96) and the sync design pass (O6), which takes D35 to D38, and D40 once accepted. O49 puts the map's history first |
| Importing a boundary or features | MAP-7 (Next) | After v0.5.0. An imported feature gets one placement from the beginning; an imported boundary over an existing one asks "changed or fix" (design 6.8). KML needs an XML parser, which the package policy sends to the owner first |
| Restoring a deleted map feature | LOG-10's pattern (Next), D3 | Not Sprint 5 unless the owner asks (design 11): placements share their feature's `deleted_at`, so it needs no schema; it has an open point of its own (v0.4.0 observation 39) |
| Entry search and filters, version history, one-tap logging from a reminder | LOG-11, PLN-10, LOG-4 (Next) | Not yet (design 11) |
| "Ready for v1.0" migration safety | O15, D9 | The sprint of the release before v1.0 |
| A property's acres, owners and accounts by year | H7 | The report design pass |
| Old places drawn faintly on today's map; a slider through the years | MAP-17 | Later, if asked: views over the same rows (design 12) |
| Offering edits saved before v0.5.0 (in `changes`) as "was this a move?" | MAP-15 | Later, if asked (design 12). The map's past is never read from `changes` (D35) |
| Names, types and activities by date | MAP-4 | Later, if asked: nullable columns on the placement (design 12) |
| A quicker way to enter many past moves | MAP-17 | Later, if asked (O49, question 8) |
| A year on the overview of all properties | MAP-14 | Later: the overview is today (design 12) |
| Years before the plan on the map's "Year" list | MAP-9 | Not planned: "Where it's been" takes any date (H11) |
| A gap in the middle of a feature's history | MAP-16 | Later, if the owner meets it: remove and add again meanwhile (design 12) |
| "Add" and "It moved later" on the map on a date | MAP-17 | Not planned: the visit is for one feature (design 12) |
| "Log work here" starting on a date in the year shown | LOG-8 | Not planned: it starts at today, as built (design 12) |
| Undo for a past year's change | MAP-17 | Not planned: "Where it's been" re-dates or removes any place (design 12) |
| Advice on "It moved" for a photo point with photos | PHO-8 (Next) | When PHO-8 is built (design 6.8) |
| Not recommended (design 12): reading the map's past from `changes`; a new feature row per move; one shape per year; today's shape as the truth with past rows beside it; a copy of the whole map per year; fencing a year with rows at its ends; saving a past year's drag without naming the dates; storing an entry's place or any resolved shape; a CHECK tying a placement's date to its shape; building this after sync | — | — |
| Everything in Sprint 4's out of scope table not named above, including the "Later" map rows (the empty start fitting `texasBounds`, saved imagery's small items, the lobe split's bound) | see `sprint-04.md` | As that table says |

## Open questions

Each has the assumption the developer uses until the owner answers.
Numbers start at Q201. Q201 to Q203 are the design's questions 11 to 13,
and their assumptions are the architect's recommendations; each is a
screen choice, reversible with no data change.

| # | Question | Assumption |
| --- | --- | --- |
| Q201 | (Design question 11.) You drag a feeder on the 2023 map. If the place you're correcting carries on into later years, should the box offer "It moved later" as well as "Fix position"? "It moved later": it stood here until a date you give, and from then on it is where the later maps already show it. "Fix position": the pin was wrong for the whole stretch, which usually includes today. | **Yes, both, each with the dates it changes** (S05-10 AC2, AC3). After the update the app thinks every feature has been in its place forever, so with only "Fix position", fixing 2023 would also move the feeder on today's map. Where the place ended before the next year began, only "Fix position" shows. If no: S05-10 loses AC2 and AC3, and nothing else moves. |
| Q202 | (Design question 12.) On a past year's map, should "Remove" offer "It wasn't there yet"? It sets the date the feature was put in, so it comes off that year's map and earlier ones, and stays on later ones and today's. | **Yes, first in the list,** above "No longer there" and "Delete" (S05-14 AC1, AC2). It is likely the most common fix of a past year: the 2023 map shows everything you have today until you say what came later. If no: S05-14 AC1 loses its first answer and AC2 goes. |
| Q203 | (Design question 13.) When you add something on a past year's map, what should the form assume? | **"On the property since" Jan 1 of that year, and "Still there today" on;** turning it off shows "Taken down on", filled with Jan 1 of the next year. The box at Save says which maps it will be on (S05-11 AC1). A wrong "still there" shows on today's map, where it is seen; a wrong "gone" would hide it. |
| Q204 | Accept D40 (design section 7)? A change to where something was starts from the place the map shows for its view, alters only the dates the user's answer and date say, shows those dates before saving (with the year when it isn't today's), never adds a place the user didn't state, and is refused, writing nothing, when the stored dates no longer match the ones shown. Changes from another phone aren't checked this way (D11). | **Not accepted yet; nothing is built on it alone** (`decisions.md`, Q181). S05-9 AC2 and S05-10 AC10 wait for it. Everything else, including the boxes and the dates they name (O49, O50), is built meanwhile. If D40 isn't accepted when S05-9 starts, the main session asks the owner. Recommended: accept. It is what makes a fix made while looking at 2023 unable to change another year silently, on one phone or after sync. |
| Q205 | Add the design's requirement text (section 9) at the next re-export: new MAP-15 to MAP-18 (MVP), and the changes to MAP-9, LOG-14, RPT-6, NFR-15 and the data model? | **The stories trace to the design's text as proposed** ("For the next requirements re-export", below). Wording changes don't change the stories unless they change what is built. |
| Q206 | The words. The design calls the four new answers' labels proposals ("It moved later", "It changed later", "It wasn't there yet", "It's back"), and gives no words for some texts the stories need: the "Year" helper, the "Edit shape" box's title and lines, the maps-that-change line, the refused-write message, the validations' messages, the line while a tool is off, and others marked "Proposal" in "Texts and labels". | **The words in "Texts and labels".** Each is one text in the code and its tests; nothing stored depends on any of them. |
| Q207 | S05-15 (optional): what should show that the map's status cards scroll when they're cut? Sprint 4 left the form open. | **The scrollbar's thumb, always visible while the cards' column overflows,** and nothing when it fits. A fade at the column's bottom edge is the other way. Either is one widget in `MapOverlays`. |
| Q208 | "It's back" outside today's map. Design 6.3 offers it whenever the place shown is followed by "not there" and nothing else, but 6.1's past-year table doesn't list it, and the design's S05-5 builds it for a sheet "reached from an entry or an earlier year", whose tools are off until the past-year stories. Where is it offered? | **In every view, by 6.3's rule:** with the current year chosen (S05-5 AC5); on a past year, inside "Change the 2023 map?" with the dates it changes, and on a date visit (S05-14 AC5). For the architect to confirm; nothing stored depends on it. |
| Q209 | An entry names a feature for a date it wasn't there; its "Location on map" opens the feature's sheet on today's map with "It wasn't on the map on Mar 3, 2021." (design S05-7). What if the feature isn't on today's map either (taken down since)? | **The sheet opens over today's map with that line and "Show",** which follows 6.3's table: the year becomes the last year it was there (S05-7 AC3). |
| Q210 | "Remove"'s "Delete": does it still lead to today's "Delete Feeder 4?" dialog, or delete from the "Remove" box? | **From the box:** "Delete" is one answer in "Remove Feeder 4?", its line followed by today's "Its 3 log entries are kept." (S05-5 AC1). It is the same number of taps as today's sheet button and dialog. |
| Q211 | "Where it's been" for the current place (the one today's map shows): "Show" and "Fix position" would open the map on its last day, today, which S05-12 AC2 opens as today's map, where "Move" offers "It moved" as well as "Fix position". Should the current place's row open a date visit anyway, so only "Fix position" is offered? | **No date visit for the current place:** its "Show" shows today's map, centered on the feature, and its "Fix position" starts "Move" on today's map with today's two answers. Earlier places open a date visit (S05-6 AC1, AC4). |
| Q212 | Sprint 5's scope beside the build: the architect's design pass for the annual report and CSV export during Sprint 5, for Sprint 6; census, sync and MAP-7 not in Sprint 5; restoring a deleted feature not in Sprint 5 unless asked. | **As the design recommends (section 11).** The main session starts the report design pass once S05-2 is merged, if the owner agrees. |

## Phone checks carried from Sprint 4

Recorded when the owner or QA sends them, as `sprint-04.md` says; none is
a story here and none holds a v0.5.0 story:

- From v0.3.1: S04-1 AC9 (the other address lookups), S04-3 AC9, D04-5
  criterion 7, S04-11 AC4.
- From v0.4.0, `[manual, Needs device]`: S04-15 AC12, S04-17 AC10 (with
  S04-46's checks), S04-24 AC6, S04-32 AC4, S04-33 AC5, S04-42 AC8, S04-43
  AC6, S04-45 AC12.
- Optional, from v0.4.0: S04-25's three steps with TalkBack; the owner
  card's box with TalkBack (S04-44) and its hint in daylight (S04-49);
  S04-18 AC3 with TalkBack; failed writes' messages over a sheet (S04-34);
  S04-47's photos after "Discard".

S04-15 AC12's check also tells whether S05-15 is needed sooner (Sprint 4's
out of scope row).

## For the next requirements re-export

From the design's section 9 (Q205). The main session updates
`docs/requirements.md` from this list; the wording is the design's.

1. **MAP-15 (MVP):** "The map keeps where each feature was over time.
   Saving a move or a change of shape asks whether it changed from a date
   (earlier dates keep the old place or shape) or was a correction. The
   date defaults to today and can't be in the future."
2. **MAP-16 (MVP):** "A feature can be marked "no longer there" from a
   date without deleting it: it stays on earlier years' maps with its
   entries and photos. A feature can have a date it was put in. Deleting a
   feature is for mistakes and removes it from every year."
3. **MAP-17 (MVP):** "Choosing a year shows the map of that year: each
   feature where it last stood that year, without features that weren't
   there. A past year's map can be corrected: a feature can be moved or
   reshaped, added, or marked as not there yet or no longer there. Each
   such change asks first, naming the year and the dates it changes, and
   changes no other date. A log entry's location on the map, and a photo
   with no position of its own, use the feature's place on the entry's or
   photo's date. Each feature lists where it has been, and an earlier
   place can be added, re-dated or removed."
4. **MAP-18 (MVP):** "The property boundary keeps its history the same
   way. "Logged on site" is judged against the boundary on the entry's
   date, and a year's map and computed acreage use that year's boundary."
5. **MAP-9:** "Features can be shown or hidden by activity, by feature
   type and by year. A year shows that year's map (MAP-17), by default only
   the features with work logged that year. Filters are remembered per
   property."
6. **LOG-14:** "…Entries logged inside the property boundary as it was on
   the entry's date show 'Logged on site'…"
7. **RPT-6:** "The map page (section 6) shows an aerial snapshot of that
   year's map with the year's work marked."
8. **NFR-15:** to its validations, "a map change dated in the future or
   outside the dates its question allows"; to its advice, "work logged on
   a feature for a date it wasn't on the map".
9. **Data model:** MapFeature's "geometry" becomes "its places over time";
   add "FeaturePlacement: from date, geometry (or not there); belongs to a
   MapFeature" and "PropertyBoundary: from date, boundary (or none);
   belongs to a Property".

MAP-14 (sprint-04.md's re-export list, item 1) comes first, so the new IDs
follow it.

## Release conditions

v0.5.0 ships when S05-1 to S05-14 are `Done`, with D40 accepted (Q204) or
the owner's decision on S05-9 AC2 and S05-10 AC10 recorded.

- **May slip, only by the owner's decision** (design 11): S05-8, then
  S05-6. With S05-8 out, S05-3 AC7 stays in force for the boundary.
  S05-10, S05-11 and S05-14 don't slip.
- **Optional:** S05-15, S05-16 and S05-17. Any not `Done` when the rest is
  moves to the next release; nothing depends on them.
- **Carried from v0.4.0:** S04-50 (optional), if it hasn't shipped in
  v0.4.0, ships with v0.5.0 if it is `Done` by then.
- **Manual criteria** (S05-4 AC10, S05-10 AC11, S05-15 AC3) are recorded
  when the owner or QA sends them, as in Sprint 4; they don't hold a
  story's other criteria.
- The main session bumps the app version to 0.5.0 in `app/pubspec.yaml`,
  writes `docs/releases/v0.5.0.md`, merges `sprint-05` to `main` and runs
  the release (CLAUDE.md). The release notes tell the owner that every
  year's map starts as today's map, and that moves are recorded from
  v0.5.0 on (design 8, "Things to know").
