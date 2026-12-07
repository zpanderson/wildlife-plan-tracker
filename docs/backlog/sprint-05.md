# Sprint 05 backlog

**Approved by the owner on 2026-12-05** ("Go ahead with all suggestions"):
every open question below is answered as recommended (O54 to O58 in
`docs/design/decisions.md`), D40 to D46 are accepted, and S05-18 to S05-23
are no longer proposals. Step 0 runs first (O57). First written as a draft,
dated 2026-12-05. Written by the analyst while the owner is asleep, at
`sprint-04` commit `6b1d1db` (v0.4.0's last stories still in QA); file
names checked at `d829025`. Revised the same day at `4430292` with the
architect's answers to this draft's findings and questions (design
section 13). Sprint 5 builds on Sprint 4 (`sprint-04.md`) and ends with
v0.5.0.

**Revised again on 2026-12-05 at `2e90acb`** (every v0.4.0 story `Done`,
no defect open) with two more sources:

- the architect's review of v0.4.0, `docs/design/review-v0.4.0.md`
  (quoted as "review R2", "review L3" and so on). Its findings R1 to R7,
  its proposed decisions D41 to D46 and its proposed stories become
  **S05-18 to S05-23**, marked "Proposed": each waits for the owner's
  answers to Q213 to Q216 ("Open questions"), and the build order gains a
  "step 0" that is itself conditional on Q215. None of D41 to D46 is
  accepted, so no story follows one until it is (`decisions.md`, Q181);
- the triage of v0.4.0's last QA observations, 115 to 139
  (`sprint-04.md`, "Observations triaged during v0.4.0"). Those assigned
  to v0.5.0 join S05-5 (120), S05-19 (134 to 136, 138), S05-21 (130) and
  S05-22 (133), and two make a new optional story, **S05-24** (137,
  139).

Sources:

- the architect's map history design, `docs/design/map-history.md`, as
  revised on 2026-12-05 for O49 and O50 and again for this draft (quoted
  as "design 6.1" and so on). Its section 10 proposes S05-1 to S05-12 and
  what their criteria must pin; its section 11 gives the build order, the
  full dependency list and the other candidates; its section 6.11 gives
  every text; its section 13 answers this draft's nine findings and
  Q207 to Q211;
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

**What is left for the owner** is five one-word answers (Q201 to Q203,
Q204, Q205, Q206, Q212; "Open questions"), and the architect's review
adds four (Q213 to Q216). Q207 to Q211 are settled in the design, and the
stories follow its answers.

Story numbers: S05-1 to S05-12 keep the design's numbers. Two of the
design's longer stories are split, and the second halves are S05-13 (from
S05-2) and S05-14 (from S05-11). S05-15 to S05-17 are the optional small
map items from Sprint 4's out of scope table that the design recommends.
S05-18 to S05-23 keep the review's numbers (review section 6), and
S05-24 comes from v0.4.0 observation 137.

File references name a file and a search term (a function, field or
text), never a line number; design section 13 lists the ones that moved,
with what to search for.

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
these files (optional), and the owner's "Show property" button (O59,
optional), which brings a property's map back to the property. Everything
works with no signal; there is one schema change (v5) and no new package.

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
| Q207 to Q211, settled in the design (6.1, 11, 13) | Q207: S05-15 AC1 and AC2; Q208: S05-5 AC5, S05-14 AC5; Q209: S05-12 AC2, S05-7 AC3; Q210: S05-5 AC1 and AC3, S05-14 AC1; Q211: S05-6 AC1, AC4 and AC5 |
| The texts (design 6.11) | "Texts and labels", below; S05-13 AC3, AC6 and AC8 build them |
| Design findings H1 to H11 | H1, H2, H3: S05-1; H4: S05-3; H5: S05-7; H8: S05-13, S05-10; H9: S05-12, S05-7; H10: the "only while current" criteria of S05-4, S05-8, S05-10, S05-14; H11: no change (S05-3's notes) |
| Sprint 4 out of scope: a sign that the map's status cards scroll | S05-15 (optional), with S05-3 |
| Sprint 4 out of scope: "Go to my location"'s failure messages after the Map tab is left | S05-16 (optional), after S05-4 |
| Sprint 4 out of scope: a feature opened from an entry centered above its sheet | S05-17 (optional), with S05-12 |
| Sprint 4 out of scope: changes to the map by year | This sprint |
| S04-50 (optional in v0.4.0) | `Done` in v0.4.0 (QA round 31); nothing carries over |
| The annual report and CSV export (RPT-1 to RPT-5, RPT-9 to RPT-11; MVP) | Not a story: the architect's design pass, beside this sprint (Q212) |
| Review R1: a Save compares with the stored row, not with what the form opened with (D41, proposed, for the sync design pass to confirm) | Not this sprint: review L1, before sync's first story ("Out of scope") |
| Review R2: a form's life is split between the guard and the form (D42, proposed) | S05-19 (Q214, Q215), step 0 |
| Review R3: the map's tools and a change of property (D43, proposed) | S05-20 (Q213, Q214, Q215), before S05-10 |
| Review R4: "only while current" has seven spellings (D44, proposed) | S05-18 (Q214, Q215), step 0 |
| Review R5: a refused write has no type of its own (D45, proposed) | S05-21 (Q214, Q215), before S05-9; the existing throws later (review L2, "Out of scope") |
| Review R6: the test suite's time, shape and growth | S05-22 and S05-23 (Q216); the rules T1 to T4 for CLAUDE.md (Q216; "Build order") |
| Review R7: the overview's camera (D46, proposed, the rule for the next camera story) | No story now: review L3 with S05-17 if it is built, otherwise later ("Out of scope"); L4 with the reports design |
| v0.4.0 observations 115 to 139 (`sprint-04.md`, "Observations triaged during v0.4.0") | 120: S05-5 AC8. 130: S05-21 AC3. 133: S05-22 AC7. 134, 135, 136 and 138: S05-19 (AC3, AC10). 137 and 139: S05-24 (optional). 123, 126, 128 and 132: later, with review L3. The rest: no change |
| D04-19 (QA round 31) | Fixed in v0.4.0 (QA round 32); nothing carries over. S05-19 replaces what its fix added (review R2) |
| v0.5.0 QA observations 1 to 36 (rounds 1 to 5) and the developers' readings left for the analyst (added on 2026-12-06) | "Observations triaged during v0.5.0": 5 and the change of view: S05-20 AC9 and AC10. 22: S05-5 AC9. 24: S05-10 AC12. 29: S05-14 AC8. 30: S05-7 AC6. 35: S05-8 AC9. 32, 33 and S05-3's `showFeature`: S05-25 (new). 14, 15, 26, 31 and 34: later, the sync design pass. The rest: no change |
| O59 (owner, 2026-12-07): on a property's map, a button that brings the map back to the property (added on 2026-12-06) | S05-26 (optional) |
| v0.5.0 QA observations 37 to 52 (rounds 6 to 10; the second triage, added on 2026-12-06) | "Observations triaged during v0.5.0": 40 and 47: S05-27 (new). 42: S05-11 AC10. 41 and 46: S05-28 (new, optional), with "Dates in tests" under "Build order". 50: S05-29 (new, optional). 51: a note in S05-25. 37 and 52: the architect ("Open questions"). 43 and 45: later, with review L2. The rest: no change |
| v0.5.0 QA observations 63 to 70, 80 and 81, D05-15 and D05-16, and the readings of rounds 14 to 16 (the fourth triage, added on 2026-12-07) | "Observations triaged during v0.5.0": 66 and 67: S05-28 AC2 (optional). 64 and 68: "Texts and labels" and S05-6 AC7, as built; S05-6's reading 1: S05-6 AC1, as built. 69 and 81: phone checks ("Release conditions"); 69 and 70: later ("Out of scope"). 37, 52, 53, 54, 63, 80, D05-15 and D05-16: the architect (`docs/design/map-overlays-small-screens.md`, to come). 65: no change |
| The architect's design for the map's overlays on small screens (`docs/design/map-overlays-small-screens.md`, 2026-12-07): D47 and D48 (accepted on 2026-12-07, O60), D05-15, D05-16 and observations 37, 52 to 54, 63 and 80 (added on 2026-12-07) | S05-30 (D05-15, D05-16) and S05-31 (80, with v0.4.0's 21), both for v0.5.0 (D47, accepted on 2026-12-07, O60). 63: no change. 37: no change for v0.5.0 (Q218). 52 and 53: corrected in the design. 54: later, with D48 (accepted, O60). Sideways use: none planned (Q219, O60). "Observations triaged during v0.5.0" has a row for each |

## Build order

At most two developers. Each column is built top to bottom; stories on one
line run at the same time. The pairing follows design 11: from step 4 on,
every story that changes `features/map/map_screen.dart` is in Developer
1's column, except S05-11's small change (step 6), which is in other
functions. Stories that touch the same files never run at the same time.

**Added on 2026-12-05 from the architect's review (review section 6),
conditional on Q215 (and on Q214 for each story's decision):** a "step 0"
before S05-1, with S05-18 and S05-19 side by side; S05-21 beside step 1,
before S05-9; and S05-20 before S05-10. S05-22 and S05-23 (Q216) touch no
file under `app/lib/` and no file of the steps beside them, so they go
wherever a developer is free first; the table puts them at the end of
step 0, since a faster CI saves the most the sooner it lands (review R6).
The fallback orders, if the owner says no or "yes, but time is short",
are under the table. The rows marked "(Q215)" are the review's additions;
without them, the table is the order written before the review.

| Step | Developer 1 | Developer 2 | Why the pair can run side by side |
| --- | --- | --- | --- |
| 0 (Q215) | S05-18 Late answers on the map: one check; then S05-22 CI and the test shards (Q216) | S05-19 One owner for a form's save and leave; then S05-24 A refused property Save turns the suggestions back on (optional); then S05-23 No test imports a test (Q216) | No file in common (review section 6). S05-18 is in `features/map/map_screen.dart`, `feature_sheet.dart`, `boundary_sheet.dart` and the Map tab's other sheets, with a new helper in `core/widgets/` and a new scan in `test/support/`. S05-19 is in `core/widgets/discard_guard.dart`, `saving_notice.dart`, `photo_list.dart`, `document_list.dart`, `core/app/form_guards.dart`, `notifications.dart` and the five guarded forms (`entry_form_screen.dart`, `feature_form_screen.dart`, `property_form_screen.dart`, `chore_editor.dart`, `practice_editor_screen.dart`); the feature form is a routed form, outside S05-18's scan. S05-24 follows S05-19 in `property_form_screen.dart`. S05-22 is `.github/workflows/ci.yml`, a script in `app/tool/`, `test/release_signing_qa_test.dart` and the format check; S05-23 a new test beside `test/support/` |
| 1 | S05-1 Schema v5 | S05-2 Reading the map for a date or a year; then S05-13 What a change may do; then S05-21 Write refusals: the type, and one rule in every screen (Q215) | S05-2 and S05-13 are pure Dart in `core/domain/map/` (and `map_filter.dart`) and need no table. S05-1 is alone in `database.dart`, the tables, the registry and the repositories. The one shared type, `MapFeatureInfo`, gains its placements in S05-1 with a default; S05-2 uses a plain placement value of its own, so neither waits. S05-21 is in `core/domain/write_refusal.dart`, the photo and document limits' throws, `map_icons_screen.dart`, `place_on_map_screen.dart`, `map_point_row.dart`, `property_documents_section.dart` and `feature_sheet.dart`'s `onPrepared` (after S05-18, step 0); S05-1 changes none of them |
| 2 | S05-9 The writes | S05-3 The year's map, with S05-15 (optional, one batch) | Both need step 1 merged. S05-9 stays in `core/data/` (repositories, services) and calls S05-13's rules; S05-3 is the first to change `map_screen.dart`, `map_data.dart`, `core/data/map_filter_store.dart`, `filters_sheet.dart`, `feature_sheet.dart` and `map_overlays.dart` |
| 3 | (S05-9, if still open) | S05-12 The map on a date, with S05-17 (optional, one batch) | S05-12 changes `map_screen.dart` (`void _focusOnce`), `app.dart` and `app_routes.dart`, and gives the feature's sheet (`feature_sheet.dart`) its "It wasn't on the map on …" line, so it follows S05-3 in the same column; S05-9 touches none of them |
| 4 | S05-4 "It moved" or "Fix position", then S05-16 (optional, one batch) | S05-7 Entries and photos; then S05-25 The writes refuse what no screen offers (added on 2026-12-06) | From here Developer 1 has `map_screen.dart` and `move_point.dart`. S05-7 is in `features/log/`, `core/data/photo_providers.dart`, `core/domain/photos/photo_location.dart` and the photo viewer; it doesn't decide what a link opens (S05-12 does). S05-25 is in `core/data/place_writes.dart`, `core/data/map_filter_store.dart` and `core/domain/map/placement_changes.dart` and their tests, which neither S05-4 nor S05-7 changes; it lands before S05-8 and S05-6, which call the writes it changes |
| 5 | S05-20 Map tools and a change of property (Q213, Q215); then S05-10 A past year's "Move" and "Edit shape" | S05-5 "No longer there" and "On the property since" | S05-20 is in `core/app/form_guards.dart`, `core/app/current_property.dart`, `notifications.dart` and the map's three tools in `map_screen.dart`, after S05-18 and S05-19, and (AC9, added on 2026-12-06) `features/map/filters_sheet.dart`, whose year asks first; S05-5 changes none of them. S05-10 builds on S05-4's dialog in `map_screen.dart` and `move_point.dart`, and (with S05-20) on its question. S05-5 is in `feature_sheet.dart`, `feature_form_screen.dart` and `feature_details.dart` |
| 6 | S05-8 The boundary by date; then S05-27 What a Map link opens (added on 2026-12-06); then S05-26 "Show property" (optional, added on 2026-12-06) | S05-11 A past year's "Add"; then S05-14 A past year's "Remove" | S05-8 reuses S05-10's boxes and changes `boundary_sheet.dart`, `_saveEdit`, `_saveBoundary` and the "Logged on site" readers S05-7 has finished with. S05-11 waits for S05-10 to merge; its change in `map_screen.dart` (the route's year in `_pushForm`, the message in `_announceAdded`) is in other functions than S05-8's, and the second to merge takes the first. S05-14 is in `feature_sheet.dart` after S05-5 and S05-11. *(Added on 2026-12-06, the second triage and O59.)* S05-27 follows S05-8 in Developer 1's column: it changes `core/domain/map/map_links.dart` and `map_screen.dart`'s `void _focusOnce` and `_openLink`, and needs S05-11 merged (its AC10 moves two S05-3 tests off the route with no date). S05-26 (optional) changes `map_screen.dart`'s buttons (`buttons: MapButtons(` in `_MapBody`) and a new `_showProperty`, `map_data.dart`'s `MapView`, and a new `core/domain/map/show_property.dart`; if S05-11 isn't merged when S05-8 ends, S05-26 goes before S05-27. Neither changes S05-11's or S05-14's functions |
| 7 | S05-6 "Where it's been" (whoever is free) | S05-28 Date tests that pass in any time zone (optional); then S05-29 `MapFilter.showing` goes (optional); both added on 2026-12-06, for the other developer | It needs S05-9, S05-10 and S05-12, and changes `feature_sheet.dart` after S05-5, S05-11 and S05-14, and `map_screen.dart` after S05-8 and S05-27 (and S05-26 when it is built first). S05-28 changes only test files: a helper in `test/support/` and eight files of S05-1's, S05-4's, S05-5's and S05-14's, S05-7's, S05-9's, S05-12's and S03-16's units (eight since 2026-12-07, QA observations 66 and 67), after S05-10, S05-8, S05-14 and S05-6 have merged their changes to them. S05-29 changes `core/domain/map/map_filter.dart` and four test files of `MapFilter`. S05-6 changes none of them |
| 8 (added on 2026-12-07; Q217) | S05-30 A tool's bar keeps its buttons whole; then S05-31 The map's buttons and the "More" chip are whole or absent (one batch, in this order) | (S05-28 and S05-29, optional, if still open) | Every story whose layout they change is `Done`. S05-30 changes `map_screen.dart` (`_MapBody`), `crosshair.dart` and `drawing/drawing_bar.dart`; S05-31 changes `map_buttons.dart` and `map_overlays.dart`. They share only tests (the checker in `test/support/` and the grid in `map_overlays_layout_test.dart`), so S05-31 follows S05-30 in one column (design section 9 of `docs/design/map-overlays-small-screens.md`). S05-28's eight test files and S05-29's `map_filter.dart` and its tests are none of theirs. Then the release ("Release conditions") |

**What depends on what** (design 11, complete):

- S05-13 needs S05-2.
- S05-9 needs S05-1 and S05-13.
- S05-3 needs S05-1 and S05-2.
- S05-12 needs S05-3.
- S05-7 needs S05-12.
- S05-4 needs S05-3, S05-9 and S05-12 (its AC5 opens the map on a date,
  and it follows S05-12 in `map_screen.dart`).
- S05-10 needs S05-4 and S05-12 (its AC3 opens the map on a date; its
  AC8 is the date view's box).
- S05-5 needs S05-3 and S05-9.
- S05-11 needs S05-5 and S05-10, and S05-12 for AC8.
- S05-14 needs S05-5, S05-10 and S05-12 (its date view, and "It's back"
  there).
- S05-8 needs S05-9 and S05-10.
- S05-6 needs S05-9, S05-10 and S05-12.
- S05-15 goes with S05-3, S05-16 after S05-4, S05-17 with S05-12.
- *(Added on 2026-12-06.)* S05-25 needs S05-9 `Done` (QA's retest of
  D05-2 and D05-3) and S05-3 (`showHiddenFeature`). S05-8 needs S05-25
  (`addToYear`'s order, its AC4), and S05-6 needs it (AC2 and AC3).
  S05-20 AC9 needs S05-12 (a visit), which the order already has.
- *(Added on 2026-12-06, the second triage and O59.)* S05-27 needs
  S05-20 `Done` (D05-5 and D05-6 fixed) and S05-11 (its AC10), and
  S05-6 follows it in `map_screen.dart`. S05-26 needs nothing new
  (S04-4's `propertyMapPoint` and S05-3's `mapShownBoundaryProvider` are
  merged); it follows S05-8 in Developer 1's column only for
  `map_screen.dart`. S05-28 follows S05-10 and S05-8 (their test files).
  S05-29 needs nothing.
- *(Added on 2026-12-07, the architect's design for the map's overlays
  on small screens.)* S05-30 needs nothing new: the stories whose layout
  it changes (S03-32, S04-32, S05-11, S05-15, S05-26) are `Done`. S05-31
  needs S05-30 (its checker and grid, and the bars' heights the grid
  measures). Both waited for Q217 (D47), answered yes on 2026-12-07
  (O60).

The review's stories, while Q215 is yes (added on 2026-12-05):

- S05-18 needs nothing. S05-3, the first story to change
  `map_screen.dart` after it, needs S05-18 (at the latest S05-4 does).
- S05-19 needed QA's retest of D04-19 (done, QA round 32). S05-5 and
  S05-7 need S05-19, and S05-11 uses its question phase (S05-19 AC7).
- S05-24 follows S05-19 when S05-19 is built (both change
  `property_form_screen.dart`); otherwise it needs nothing.
- S05-21 needs S05-18 (both change `feature_sheet.dart`; S05-21 only in
  `onPrepared`). S05-9 needs S05-21.
- S05-20 needs S05-18, S05-19 and Q213. S05-10 needs S05-20.
- S05-22 and S05-23 need nothing.

**If the owner answers Q215 "yes, but time is short"** (the review's own
fallback): keep step 0 (S05-18 and S05-19) and S05-21, and move S05-20
behind S05-10, to the start of Developer 1's step 6, before S05-8. S05-10
AC9's question on a tapped reminder is then built on today's behavior and
changes with S05-20, with a dated note.

**If the owner answers Q215 "no":** there is no step 0, and steps 1 to 7
are as written before the review (the rows without "(Q215)"). The review's
stories whose decisions Q214 accepts come after step 7 or in the next
sprint, as the owner says; S05-9's criteria are then built with
`ArgumentError` and `StateError` (their text without the Q214 branch),
and S05-21, if built later, converts S05-9's throws too. Each map story
meets "only while current" by hand, as its criteria say. S05-24
(optional) still runs, at any free step in Developer 2's column: no other
story in that case changes `property_form_screen.dart`. S05-22 and S05-23
depend on Q216 only: they go first in whichever column is free, since
they share no file with steps 1 to 7.

**If Q213 is "no",** S05-20 isn't built and step 5 is S05-10 alone. **If
Q216 is "no",** S05-22 and S05-23 aren't built, and T1 to T4 (below) stay
suggestions.

**D04-19** was fixed in v0.4.0 (QA round 32), with observation 129;
nothing carries over. Its fix (`onKept`, the lists' `keptAfterDiscard`,
the guard's one-frame wait) is what S05-19 AC3 replaces, if Q214 accepts
D42 as proposed.

**Test rules proposed by the review (T1 to T4; Q216).** For CLAUDE.md's
"Team workflow" and the agents' definitions; the owner's or the main
session's edit, not this backlog's, and only if the owner agrees (Q216).
Until then they are suggestions and no story or QA round is held to them.

| # | Rule |
| --- | --- |
| T1 | A test is filed by what it tests. QA's tests for a unit go in that unit's one QA file (`<unit>_qa_test.dart`) or as a `group('QA …')` in its test file. No file is named for a round; the round goes in the test's name. Existing files move only under R6's merge on touch. |
| T2 | No test file imports another test file. Shared helpers live in `test/support/`. A scan pins it with an allow-list of today's imports that can only shrink (S05-23). |
| T3 | An "(as built)" test names its observation or defect. When the observation is closed "No change", the name loses "(as built)". When the behavior is fixed, the fixing story deletes it. Each QA report lists those that remain, with why. |
| T4 | A full local run is the committed file shards (S05-22), each named in the handoff with its count, never folder groups made up for the run. |

**Merge on touch** (review R6, step 4; proposed with T1, so it waits for
Q216 too, except where S05-19 AC2 names it): when a story rewrites a
unit, its developer merges that unit's round files into the unit's test
file and removes a test only when another in the merged file has the same
arrangement and asserts at least as much; QA confirms with a mutation
probe that breaking the rule still fails a test. S05-19 (the guard's
files) and S05-18 (the map's current checks) are the first two chances;
their notes say so. Nothing is deleted in bulk (review section 8).

**Dates in tests** (added on 2026-12-06 from QA observations 41 and 46).
Thirteen tests fail when run with `TZ=Australia/Sydney`, though the app
is right in each: each expects a calendar date written for CI's two
zones (UTC and US Central), where its clock, set in UTC, is already the
next day east of UTC. From now on, a Sprint 5 test that expects a
calendar date derives it from its clock in the local zone, as the app
reads today (`calendarDate(now.toLocal())`, or S05-28's helper once it
lands), or builds its clock as a local time; and the developer runs the
story's changed date tests once in Sydney and names that run in the
handoff. Existing fixtures move under merge on touch (above), and S05-28
(optional) fixes the known ones (thirteen, and sixteen more since QA
observations 66 and 67, 2026-12-07). This is a note for this
sprint's stories, not a test rule: T1 to T4 and CI's two zones are the
owner's (O58).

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
a reason to reorder. The scan doesn't see `showDatePicker`,
`showTimePicker`, `showMenu` or `showSearch` (v0.4.0 observation 131).
Sprint 5's "Change date" uses Flutter's date picker, which keeps its
dialog in a `SafeArea` (QA round 14), so it needs no row; a story that
first uses `showMenu` or `showSearch` adds it to the scan.

## Texts and labels

New texts used by these stories; the stories quote them exactly. Every
text now has the design's exact words: "Design 6.1" or "Design 6.11"
names the section that gives them (6.3 for advice it states). The
draft's "Proposal" rows were each confirmed or replaced by design 6.11
(design 13, finding 7). The whole table is one answer for the owner
(Q206); nothing stored depends on any text, so any one can change later.
Dates are shown as "Jun 14, 2022" (`formatDate`); names, years and
counts are examples. A sentence ends with a period; a label or a field's
error doesn't.

**Today's map: "Move", "Edit shape", "Remove", "It's back" and the
form**

| Where | Text | Source |
| --- | --- | --- |
| "Move Feeder 4 here?" (existing title), its two answers on today's map (S05-4) | "It moved", "Fix position" | Design 6.1 |
| Under "It moved", with a "Change date" button (S05-4) | "From today. Earlier dates keep the old place." After "Change date", "today" reads as the date chosen: "From Nov 20, 2026. Earlier dates keep the old place." | Design 6.1, 6.11 |
| Under "Fix position" on today's map (S05-4) | "It was always here." | Design 6.1 |
| The date picker's helper, in every "Change date" (S05-4, S05-5, S05-6, S05-8, S05-10, S05-14) | "Not sure of the day? Use Jan 1 of that year." | Design 6.1 |
| "Edit shape"'s Save box, its title (S05-4; S05-10 AC8 and S05-6 AC4 for a fix) | "Save the new shape of Food plot 2?" | Design 6.11 |
| Its answers and lines on today's map (S05-4) | "It changed": "From today. Earlier dates keep the old shape.", with "Change date". "Fix the outline": "It was always this shape." | Design 6.11 |
| The advice under "It moved", "It changed", "It moved later", "It changed later", "Fix position" and "Fix the outline" (S05-13 AC7) | "1 entry from these dates will show Feeder 4 here." / "3 entries from these dates will show Feeder 4 here."; for a line or an area "3 entries from these dates will show Food plot 2 with this shape."; with no entry, no line | Design 6.11 |
| The feature sheet's button, replacing "Delete" (S05-5) | "Remove" | Design 6.1 |
| "Remove"'s box on today's map and on a date, its title (S05-5, S05-14 AC4) | "Remove Feeder 4?" | Design 6.11 |
| Its answers and lines (S05-5, S05-14 AC4) | "No longer there": "From today. It stays on earlier years' maps with its entries and photos.", with "Change date". "Delete": "It was a mistake. It goes from every year." "Delete" then opens today's "Delete Feeder 4?" dialog, its sentences and buttons unchanged | Design 6.1, 6.11 |
| A removed feature's sheet: its line and its button, in every view (S05-3, S05-5, S05-14) | "Removed Jun 2, 2025" (the day it was taken down); "It's back" | Design 6.1, 6.11 |
| "It's back"'s box, in every view (S05-5, S05-14) | Title "Put Feeder 4 back on the map?"; one line, "From today. Earlier dates don't change.", with "Change date"; then the maps that change; buttons "Put it back" and "Cancel" | Design 6.11 |
| The feature form's optional date (S05-5, S05-11) | "On the property since" | Design 6.1 |
| Under it on today's form (S05-5) | "Leave blank if it has always been there." | Design 6.11 |

**The year's map, the map on a date, and the filters**

| Where | Text | Source |
| --- | --- | --- |
| The sheet's line for the place shown, on a year's map or a date (S05-3) | "Here from Jun 14, 2022 to Mar 2, 2024"; "Here since Jun 14, 2022"; "Here until Mar 2, 2024" (from the beginning); "Here in every year" (the only place); "Removed Jun 2, 2025" when the place is followed by "not there" | Design 6.11 |
| The same line on today's map (S05-3, S05-5) | Only "Here since …" or "Removed …"; a feature with one place and no date has no line, as today | Design 6.11 |
| The filter sheet's switch under "Year" (S05-2, S05-3) | "Only features with work logged". With "Any year" chosen it shows its saved value, disabled | Design 6.1, 6.11 |
| The "Year" helper, replacing "Shows only features with work logged that year." (S05-3 AC2) | "Shows where things were that year." | Design 6.11 |
| The past year's card, with its button (S05-3) | "Showing the 2023 map", "Show today" | Design 6.1 |
| The map on a date, its card and button (S05-12) | "Showing the map on Feb 3, 2023", "Show today" or "Show 2024" | Design 6.1 |
| The boundary's tools on a date (S05-12 AC5; on a past year until S05-8 turned them on, S05-3 AC7) | "The boundary can be changed on today's map." *(Updated on 2026-12-07 from observation 68: the features' row, "This map can't be changed yet.", went. No sheet shows it since S05-14 turned on the last tools it stood for, and its code and constant are deleted.)* | Design 6.11 |
| The sheet of a feature an entry's link opens where it wasn't on the entry's date (S05-12 AC2, S05-7 AC3) | "It wasn't on the map on Mar 3, 2021." | Design 6.1 |

**A past year's boxes, and the fixes on a date or from "Where it's
been"**

| Where | Text | Source |
| --- | --- | --- |
| A past year's box, its title (S05-10, S05-14, S05-8) | "Change the 2023 map?" | Design 6.1 |
| A fix on a date, or started from "Where it's been" (S05-10 AC8, S05-6 AC4) | The tool's own title, "Move Feeder 4 here?" or "Save the new shape of Food plot 2?" ("Change the 2023 map?" on a past year), with one answer, "Fix position" or "Fix the outline", its sentence and the maps that change | Design 6.1, 6.11 |
| "It moved later" and its lines, with "Change date" (S05-10); the same answer alone, with no "Change date", under the tool's own title, for "Add an earlier place" (S05-6 AC2) *(Updated on 2026-12-07 from observation 68)* | "It moved later": "It was here until it moved on Jan 1, 2024." "This changes where Feeder 4 was up to Dec 31, 2023. From Jan 1, 2024 nothing changes." Where the place shown has a first day, "up to Dec 31, 2023" reads "from Jun 14, 2022 to Dec 31, 2023" | Design 6.1, 6.11 |
| "It changed later" for a line or an area, with "Change date" (S05-10); alone for "Add an earlier place", as above (S05-6 AC2) *(Updated on 2026-12-07 from observation 68)* | "It had this shape until it changed on Jan 1, 2024." "This changes the shape of Food plot 2 up to Dec 31, 2023. From Jan 1, 2024 nothing changes." (with a first day, as above) | Design 6.11 |
| The sentence that names the dates: "This changes ⟨what⟩ ⟨when⟩." (S05-10, S05-6, S05-8; S05-13 AC8) | ⟨what⟩: "where Feeder 4 was" (a point), "the shape of Food plot 2" (a line or an area), "the property boundary". ⟨when⟩: "from Jun 14, 2022 to Mar 2, 2024"; "from Jun 14, 2022 until today", followed by "Today's map changes too."; "up to Mar 2, 2024" (from the beginning); "in every year, today's map included" (the only place). So: "This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024." | Design 6.1, 6.11 |
| The maps that change: one line under each answer on a past year, on a date, for a fix from "Where it's been" and in "It's back"; not on today's plain "Move" and "Edit shape" boxes (S05-5, S05-6, S05-8, S05-10, S05-11, S05-14; S05-13 AC5) | "Maps that change: 2023." / "Maps that change: 2022 to 2023." / "Maps that change: 2023 and earlier." / ending ", and today's." when today's map changes too: "Maps that change: 2024 to 2026, and today's." / "Maps that change: every year, and today's." / "No year's map changes." The years are those whose map draws the changed place: a place from Jun 14, 2022 to Mar 2, 2024 gives "Maps that change: 2022 to 2023." | Design 6.11 |
| One line when an answer isn't offered (S05-10, S05-14; S05-13 AC3); for a line or an area "moved" reads "changed" | "Feeder 4 was removed on Jun 2, 2023, so it didn't move after that." ("It moved later"); "Feeder 4 was somewhere else before Jun 14, 2022, so it was already on the map." and "Feeder 4 was removed on Jun 2, 2023, so it was put in before that." ("It wasn't there yet"); "Feeder 4 moved on Mar 3, 2024, so it was still there after 2023." and "Feeder 4 is already marked removed from Jun 2, 2025." ("No longer there"). Then once: "To change that, use "Where it's been"." | Design 6.11 |
| "It wasn't there yet" and its lines (S05-14) | "It wasn't there yet": "It was put in on Jan 1, 2024." "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes." | Design 6.1 |
| "No longer there" on a past year, its lines (S05-14) | "It was taken down on Jan 1, 2023." "It comes off the 2023 map and every later one, today's included. Earlier maps keep it." | Design 6.1 |
| The form opened from a past year, its section (S05-11) | "When was it there?", "On the property since", "Still there today", "Taken down on" | Design 6.1 |
| The line under "When was it there?"'s dates (S05-11 AC1) | The box's sentence without the name: "It will be on the map from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's." | Design 6.11 |
| A past year's "Add" box, its title, lines and buttons (S05-11) | "Add to the 2023 map?"; "Feeder 9 will be on the map from Jan 1, 2023 to Dec 31, 2023: the 2023 map only." or "Feeder 9 will be on the map from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's."; "Add", "Cancel" | Design 6.1 (buttons: design 10) |
| Advice on a past year's "Add" (S05-11, S05-13): under the form's dates, and in "Add to the 2023 map?" under its line *(Updated on 2026-12-07 from observation 64)* | "With these dates it won't be on the 2023 map." | Design 6.1, 6.3 |
| "Edit" opened from a past year, one line on the form (S05-11) | "Name, type, activity and notes are the same in every year." | Design 6.1 |

**After a change**

| Where | Text | Source |
| --- | --- | --- |
| On today's map, "Move" and "Edit shape" (S05-4) | No message beyond today's | Design 6.11 |
| "It moved later" / "It changed later" (S05-10), and "Add an earlier place" (S05-6) *(Updated on 2026-12-07 from observation 68)* | "Feeder 4 was here until Dec 31, 2023." / "Food plot 2 had this shape until Dec 31, 2023." | Design 6.11 |
| "Fix position" / "Fix the outline" on a past year, on a date or from "Where it's been" (S05-10, S05-6): "Fixed ⟨what⟩ ⟨when⟩." | "Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024." | Design 6.11 |
| "It wasn't there yet" (S05-14) | "Feeder 4 is on the map from Jan 1, 2024." | Design 6.11 |
| "No longer there", in any view (S05-5, S05-14) | "Feeder 4 is off the map from Jan 1, 2023." | Design 6.11 |
| "It's back" (S05-5, S05-14) | "Feeder 4 is back from Dec 5, 2026." | Design 6.11 |
| A past year's "Add" (S05-11) | "Feeder 9 added to the 2023 map."; when the view hides it, "Feeder 9 added. Your filters hide it." with "Show", as today | Design 6.11 |
| "Change date", "Remove this change" in "Where it's been" (S05-6) | None: the list shows the result | Design 6.11 |
| A failed or refused change, by tool. No new text: a validation, a feature that is gone and D40's check all show the tool's existing message, and the tool goes on (S05-4, S05-5, S05-6, S05-8, S05-10, S05-11, S05-14) | "Move"'s boxes in any view, and "Add an earlier place" for a point: "The point couldn't be moved." (`MoveTexts.saveFailed`). "Edit shape"'s boxes for a feature in any view, and "Add an earlier place" for a line or an area: "The shape couldn't be saved." (`DrawingTexts.saveFailed`). The boundary's boxes: "The boundary couldn't be saved.", and for its delete answers (two on today's map, three on a past year's) "The boundary couldn't be deleted." (`BoundaryTexts`). "Delete": "The feature couldn't be deleted." (`FeatureSheetTexts.deleteFailed`). The feature form ("On the property since", a past year's "Add"): "The feature couldn't be saved." (`FeatureFormTexts.saveFailed`). "No longer there", "It wasn't there yet" and "It's back": "The change couldn't be saved." (the words of `photoChangeFailedMessage`), over the sheet; "Change date" and "Remove this change" in "Where it's been": the same, over the list. "Add an earlier place" and the fixes started from "Where it's been" write from the map's tool after the list and the sheet have closed, so their messages above show in the Map tab and the tool goes on *(Updated on 2026-12-07 from observation 68)* | Design 6.11 |

**Entries, "Where it's been" and the boundary**

| Where | Text | Source |
| --- | --- | --- |
| The entry form's picker, the group of features not there on the entry's date (S05-7) | "Not there on that date" | Design 10 |
| Advice on an entry that names a feature for a date it wasn't there (S05-7, S05-13) | "Feeder 4 wasn't on the map on Mar 3, 2021. The entry keeps it." | Design 6.3 |
| Advice on a date with entries on the other side of it (S05-13, S05-14, S05-5) | "3 entries before Jan 1, 2024 name Feeder 4. They keep it." (and "after" for "No longer there") | Design 6.3 |
| The feature sheet's row that opens the list of places, and the list's title (S05-6) | "Where it's been" | Design 6.1 |
| Its rows' dates (S05-6) | "Since Jun 14, 2024" (until today); "Jun 14, 2022 to Jun 13, 2024"; "Until Jun 13, 2022" (from the beginning); "In every year" (the only place, with no date); "Removed Jun 2, 2025" | Design 6.1, 6.11 |
| Its rows' buttons, and the list's button (S05-6) | "Show", "Fix position" (or "Fix the outline"), "Change date", "Remove this change"; "Add an earlier place" | Design 6.1 |
| A row whose shape this version can't read (S05-6) | Its dates, and today's "Shape can't be shown in this version" | Design 6.1, 6.11 |
| A row replaced by another with the same date (S05-6) | "Replaced: another place has the same date." | Design 6.11 |
| Advice on "Change date", or on "On the property since", that passes another place's date (S05-5, S05-6; S05-13 AC7) | "That is before the place from Jun 14, 2022, so the order of places changes." | Design 6.11 |
| The same, for a date equal to another place's | "Another place has the same date. One of the two will show as replaced." | Design 6.11 |
| The boundary's "Edit shape", Save, on today's map (S05-8) | Title "Save the new property boundary?". "The property changed": "From today. Earlier dates keep the old boundary.", with "Change date". "Fix the outline": "It was always this shape." | Design 6.11 |
| "Delete boundary" on today's map (S05-8) | Title "Delete the property boundary?" (today's). "No boundary from": "From today. Earlier dates keep the boundary.", with "Change date". "Remove it from every year": "It was a mistake. It goes from every year." Under them, today's "Total acres stays as it is." | Design 6.11 |
| The boundary's "It changed later" on a past year, with "Change date" (S05-8) | "The property had this boundary until it changed on Jan 1, 2024." "This changes the property boundary up to Dec 31, 2023. From Jan 1, 2024 nothing changes." | Design 6.11 |
| "No boundary yet" on a past year (S05-8) | "The property had no boundary until Jan 1, 2024." "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes." | Design 6.11 |
| "No boundary from" on a past year (S05-8) | "The property had no boundary from Jan 1, 2023." "It comes off the 2023 map and every later one, today's included. Earlier maps keep it." | Design 6.11 |
| "Add to the 2023 map?" for a boundary (S05-8) | "The boundary will be on the map in every year, today's included." or "The boundary will be on the map up to Dec 31, 2023: the maps of 2023 and earlier." or "The boundary will be on the map from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's." | Design 6.11 |

**Validations and S05-15**

| Where | Text | Source |
| --- | --- | --- |
| A date in the future (S05-13 AC6) | "Date can't be in the future" (the entry form's `futureDateMessage`, reused) | Design 6.11 |
| Not a real date | "Choose a date" | Design 6.11 |
| "No longer there" or "Taken down on" with no date | "Choose the date it was taken down" | Design 6.11 |
| "Taken down on" not after "On the property since" | "Choose a date after the day it was put in" | Design 6.11 |
| A date outside its answer's limits (both ends always named; the last is today's date when the limit is today) | "Choose a date from Jan 1, 2024 to Mar 2, 2024" | Design 6.11 |
| A shape that fails today's rules | Today's messages, unchanged (S03-6 AC3 and AC4, the point limit) | Design 6.11 |
| A shape of another kind than its feature's (the repository's refusal: `ArgumentError`, or `WriteRefused` with the reason `invalid` if Q214 accepts D45; no screen can cause it) | "The shape doesn't match the feature" | Design 6.11 |
| Removing the last place with a shape (the repository's refusal, as above; the list doesn't offer it) | "The only place can't be removed. Delete the feature instead." | Design 6.11 |
| S05-15's sign that the status cards scroll | "More", with a down arrow; for a screen reader, "More messages" | Design 6.11, 11 |

**The review's stories (S05-20; added on 2026-12-05)**

Only S05-20 adds texts; S05-18, S05-19, S05-21 and S05-24 add none, and
S05-19 keeps every message the forms show today. The review leaves the
words to the analyst, so these are the analyst's proposal, part of the
answer to Q213; nothing stored depends on them.

| Where | Text | Source |
| --- | --- | --- |
| Before another property becomes current while a map tool holds unsaved work (S05-20 AC1), and before the view shown changes then (S05-20 AC9, added on 2026-12-06): the title, by tool | A drawing: "Discard your drawing on Home Ranch?". "Move": "Discard the move of Feeder 4 on Home Ranch?". A feature's "Edit shape": "Discard changes to the shape of Food plot 2 on Home Ranch?". The boundary's: "Discard changes to the property boundary on Home Ranch?" | Analyst's proposal (Q213) |
| Its text and buttons | "What you changed here won't be saved." (the forms' own sentence, `askDiscardChanges`); "Keep editing", "Discard" | S04-19, S04-33 ("Texts and labels" in `sprint-04.md`) |

**Texts that fill gaps in the design (added on 2026-12-06)**

From "Observations triaged during v0.5.0" (QA observations 21 to 24 and
29). The owner approved the design's texts as written (Q206, O54); these
cover cases those texts don't, follow their patterns, and are the
analyst's. Nothing stored depends on them, so any one can change later.
The first four are built (S05-13), and QA agreed with each. The rows
dated 2026-12-07 are the third triage's (QA observations 56 and 59,
S05-5's readings 3 and 4) and the fourth's (QA observations 64 and 68),
each built before its row was written and agreed by QA.

| Where | Text | Source |
| --- | --- | --- |
| The maps line when only today's map changes: a "No longer there" or "No boundary from" dated after Jan 1 of this year, which keeps the feature on this year's map marked "Removed", in a past year's box or a date's (S05-8 AC5, S05-14; S05-13 AC8). Today's "Remove Feeder 4?" and "Delete the property boundary?" have no maps line (design 6.11; S05-5's reading 2, 2026-12-07) | "Maps that change: today's." | Fills a gap: 6.11 has six forms (S05-13's reading 2, QA observation 21), 2026-12-06 |
| The advice on "On the property since" or "Change date" that moves a place later, past another (S05-5, S05-6; S05-13 AC7) | "That is after the place from Mar 3, 2024, so the order of places changes." The place named is the one the new date now follows: the last one passed when moving later, the first when moving earlier ("before") | Fills a gap: 6.11 gives only "before" (S05-13's reading 4, QA observation 22), 2026-12-06 |
| The same advice past a "not there" row (S05-5 AC9, S05-6) | "That is after the removal on Jun 2, 2025, so the order of places changes." ("before" when moving earlier) | Fills a gap (QA observation 22's note), 2026-12-06 |
| The advice on a date with one entry on the other side of it (S05-5, S05-14; S05-13 AC7) | "1 entry after Jan 1, 2025 names Feeder 4. The entry keeps it." ("before" for "It wasn't there yet") | Fills a gap: 6.3 gives only the plural (S05-13's reading 5, QA observation 23), 2026-12-06 |
| One line when "It moved later", "It wasn't there yet" or "No longer there" isn't offered because the place shown ended on Dec 31 of the year shown, with a move on Jan 1 after it (S05-10 AC12, S05-14 AC1) | "Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here."; for a line or an area, "Food plot 2 changed on Jan 1, 2024, so 2023 was its last year with this shape." Then once: "To change that, use "Where it's been"." | Fills a gap: 6.11 has no line for it (S05-13's reading 3, QA observation 24), 2026-12-06 |
| "No longer there" on a past year, its second line, by date (S05-14 AC8; "No boundary from", S05-8 AC5) | The year is the first whose map changes: "It comes off the 2024 map and every later one, today's included. Earlier maps keep it." for Jun 2, 2023 on the 2023 map. When no year's map changes: "It comes off today's map. Earlier maps keep it." | Design 6.1's line, its year read from the dates; the second form fills a gap (QA observation 29), 2026-12-06 |
| One line when an answer in a boundary box isn't offered, from S05-13's reasons (S05-8 AC11). No closing line follows: the boundary has no "Where it's been" | "It changed later": "The property had no boundary from Jun 2, 2023, so this boundary didn't change after that." "No boundary yet": "This boundary began on Jun 14, 2022, so it wasn't the property's first." or "The property had no boundary from Jun 2, 2023, so it had this boundary before that." "No boundary from": "The boundary changed on Mar 3, 2024, so the property still had one after 2023." or "The property already has no boundary from Jun 2, 2025." Any of the three, when the outline shown ended on Dec 31 with a change on Jan 1 after it: "The boundary changed on Jan 1, 2024, so 2023 was its last year with this outline." "No boundary from" on today's map on the day the outline shown began: "The property has had this boundary since today, so "No boundary from" can be chosen from tomorrow." | Fills a gap: 6.11 gives these lines for features only (QA observations 56 and 59, S05-8's reading 5), 2026-12-07 |
| One line when "No longer there" isn't offered because the place shown began today (S05-5 AC10; the same in S05-14's boxes when it applies) | "Feeder 4 has been here since today, so "No longer there" can be chosen from tomorrow."; for a line or an area, "Food plot 2 has had this shape since today, so "No longer there" can be chosen from tomorrow." Then once: "To change that, use "Where it's been"." | Fills a gap: 6.11 has no line for it (S05-5's reading 3), 2026-12-07 |
| The clear button on "On the property since": its tooltip, for a screen reader (S05-5 AC4) | "Clear date" | Follows "Clear county" (`county_field.dart`); S05-5's reading 4, 2026-12-07 |
| "It wasn't there yet" on a past year, its second line, by date (S05-14 AC1; S05-8's "No boundary yet" uses the same function) | The year is the last whose map loses it: "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes." for Jan 1, 2024 on the 2023 map; "It comes off the 2024 map and earlier ones. From Mar 3, 2025 nothing changes." for Mar 3, 2025, since the 2024 map loses it too | Design 6.1's line, its year read from the dates as "No longer there"'s is (S05-14's reading 2, QA observation 68), 2026-12-07 |
| A past year's "Add" box, and the line under "When was it there?", for dates whose line 6.11 gives only for the boundary (S05-11 AC1, AC3) | With "On the property since" cleared: "Feeder 9 will be on the map in every year, today's included." (still there) or "Feeder 9 will be on the map up to Dec 31, 2023: the maps of 2023 and earlier." (taken down on Jan 1, 2024). From a day of this year: "Feeder 9 will be on the map from Mar 1, 2026 until today: the 2026 map, and today's." The form's line reads "It will be …" | The boundary's "Add to the 2023 map?" forms, word for word (S05-11's reading 3, QA observation 64), 2026-12-07 |

**"Show property" (S05-26; added on 2026-12-06)**

| Where | Text | Source |
| --- | --- | --- |
| The property map's button under "Go to my location": its tooltip and its screen-reader label (S05-26 AC2) | "Show property" | O59, the owner's words. It reads like the overview's "Show all properties", so it needs no question |

## Stories

In build order. S05-18 to S05-23 are the architect's proposals (review
section 6), placed where the review's order puts them; while Q213 to
Q216 are open they are "Proposed", not `Todo`, and none is started. If
the owner answers Q215 "no", the fallback order under "Build order"
applies.

### S05-18 Late answers on the map: one check

Status: Done (QA Sprint 5 round 1)
Traces: MAP-1, MAP-3, D44 (proposed, Q214), D25, D21, D04-13, D04-14, D04-17, S04-5, S04-30; review R4, section 6; design H10

Plumbing; nothing a user sees changes. After a wait, the Map tab goes on
only while what it waited for is still what the user is looking at. Today
that rule has seven spellings in three files (review R4's table); this
story makes it one token and a scan that fails when a wait has no check,
before Sprint 5 adds a box and a date picker to every tool.

**Acceptance criteria**

1. Given the new helper, when a State takes a token before its first
   wait, then the token is still current only while the State is mounted,
   the same property is current and the same view shows; a tool's token
   is current only while that run of the tool goes on (a run begins when
   the tool starts and ends when it ends); a sheet's token is current only
   while its route is current. Given a point added to a drawing, or a
   drag, while a token is held, then the tool's run goes on and the token
   stays current. [unit, widget]
2. Given the Map tab's State classes and its sheets
   (`map_screen.dart`, `feature_sheet.dart`, `boundary_sheet.dart` and the
   others under `features/map/` that wait), then every wait is followed
   by the check in that one spelling, and `_isCurrent` and the other six
   spellings in review R4's table are gone. [unit]
3. Given the scan (with the `analyzer` package, as
   `test/support/surface_scan.dart` uses it), then it passes on the code as
   built; and given each of four mutations, the check removed after the
   write in `_saveEdit`, after the dialog in `_confirmMove`, after the read
   in `_openBoundary` and after the write in the feature sheet's
   `_delete`, then it fails. A wait that ends its method, or whose line
   carries a comment saying why no check is needed, is exempt; the test
   lists each exemption with its reason. [unit]
4. Given D04-13's, D04-14's and D04-17's tests, and S04-5 AC4's and
   S04-30's, then they pass unchanged. [widget]
5. Given "Move" confirmed and its write in flight, when another property
   becomes current and a move of another point begins before the write
   lands, then the new move goes on untouched (today `_confirmMove` ends
   with `if (mounted) _cancelMove()`, whatever is being moved by then).
   [widget]
6. Given the token, then the view is part of it from the start, with one
   value (today), so S05-3 and S05-12 add a year and a date in one place;
   S05-4 AC6, S05-10 AC9, S05-14 AC6 and S05-8 AC7 then name the helper.
   [unit]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart`, `feature_sheet.dart`,
  `boundary_sheet.dart`, the Map tab's other sheets that wait; a new
  helper in `core/widgets/` (the name is the developer's; one getter
  answers, for example `asked.still`); a new scan in `test/support/` with
  its test.
- The exact syntax rule of the scan is the developer's; AC3 pins what it
  must catch. Routed forms (the feature form, "Place on map") are out of
  the scan: their life is S05-19's session.
- `_goToMyLocation` checks only `mounted` today; S05-16 (optional) covers
  its messages, and with this story its check is the token.
- **Merge on touch** (review R6; "Build order"): this story rewrites the
  map's current checks, so the round files that test them (D04-13's,
  D04-14's, D04-17's) are merged into their unit's test file by that
  rule, if Q216 is yes; AC4's tests must still pass after the merge.
- Two loose ends from review R4 close here: `_confirmMove`'s last line
  (AC5) and `_goToMyLocation`'s bare `mounted`.

**Handoff (developer)**

Built on 2026-12-05, on `2dbe6c6`. AC1 to AC6 have tests. Nothing a user
sees changes, except in the races listed under "Readings". No package,
text, table or generated file changes.

*What changed*

- **The helper** (`app/lib/core/widgets/asked.dart`): `Asked`, the token,
  with one getter, `still`; `ToolRun`, one run of a map tool (`going`,
  `end()`); and two mixins that take a token with `ask()`:
  `MapAsking` (the property map and the overview: `shownPropertyId`,
  `shownView`, `isOnScreen`; `ask({ToolRun? run, bool onScreen})`) and
  `SheetAsking` (a sheet: its `ModalRoute`). A map's token is still
  current while the State is mounted, the same property is current and
  the same view shows; with a run, while that run goes on; taken
  `onScreen`, while the map is what the user sees (S04-30's `_showing`,
  now the property map's `isOnScreen`). A sheet's token is current while
  its route is (no route: never). `asked.withoutRun()` keeps the property
  and the view for what follows a tool's end (the boundary's acreage
  offer after its save). `asked.propertyId` is the property a write after
  the wait names (D04-13).
- **The view** (AC6; `app/lib/core/domain/map/map_shown.dart`, pure):
  `MapShown`, an `abstract base class` with one value,
  `MapShown.today` (`TodaysMap`). S05-3 and S05-12 add a year and a date
  as subclasses with their own `==`, and the property map's `shownView`
  returns the one shown; nothing else changes. For the analyst (AC6):
  S05-4 AC6, S05-10 AC9, S05-14 AC6 and S05-8 AC7 can name
  "`asked.still` (`core/widgets/asked.dart`), with the tool's
  `ToolRun`".
- **The Map tab** (`map_screen.dart`): every wait takes its token first
  and checks `if (!asked.still) …` after. `_isCurrent` is gone, and so
  are `identical(_drawing, drawing)`, `identical(_edit?.original, …)`,
  `_moving?.id != feature.id`, `!_showing || …` and the bare `mounted`
  after a wait. Three runs: `_drawingRun` (from `_startDrawing` to
  `_endDrawing`), `_editRun` (`_startEdit` to `_endEdit`) and `_moveRun`
  (the sheet's "Move" to the new `_endMove`, which `_cancelMove` and
  `didUpdateWidget` use). Points added, a tool changed and drags don't
  touch a run. The writes in `_saveBoundary`, `_saveEdit` and
  `_confirmMove` check the token first and say a failed write in both
  branches, so a failure is still said after another property became
  current, as before. `_confirmMove` no longer ends whatever move runs
  after its write (AC5), and `_goToMyLocation` checks the token (review
  R4's two loose ends). `_saveBoundary` no longer takes the drawing; the
  offer goes through `_useBoundaryAcres`, so the use of `context` after
  the read sits behind the check (the analyzer's
  `use_build_context_synchronously` can't see `asked.still`);
  `_openPropertySheet` reads `GoRouter.of(context)` before its wait for
  the same reason.
- **The sheets**: `feature_sheet.dart` (`_delete`; `_close` and the close
  for a feature deleted elsewhere), `boundary_sheet.dart` (`_delete`, the
  close for a boundary deleted elsewhere, and `useBoundaryAcres`, which
  now takes the caller's `asked` and checks it after its question),
  `filters_sheet.dart` (`_set`) and `map_layers_sheet.dart` (`_set`) take
  `SheetAsking`. `ModalRoute.of(context)?.isCurrent == true` is gone from
  them; the two deletes read the navigator before their first wait.
- **The overview** (`overview_map.dart`): `MapAsking` with no property;
  `_openMarker` checks its token after the sheet.
- **`network_watch.dart`**: its two waits are marked `// No check:`.
- **The scan** (`app/test/support/late_answer_scan.dart`, `analyzer` as
  `surface_scan.dart` uses it): for each `await` in a file, the
  statements that can run first after it (the next in its block, or
  after the block: an `if`'s branch, a `case`, a `try`'s body; an `if`'s
  branches when the wait is in its condition; each `catch` for a wait in
  a `try`; a `finally` is cleanup and skipped; a closure is its own
  function) must each be an `if` whose condition reads `….still`, or end
  the function (`return`, `throw`, `rethrow`, its end). A wait in a loop
  or a switch's head reads as unchecked. A `// No check: <reason>`
  comment on the wait's line or directly above its statement exempts it.
  `withoutCheckAfter` makes AC3's mutations from the real source.

*Files*

- New: `app/lib/core/widgets/asked.dart`,
  `app/lib/core/domain/map/map_shown.dart`,
  `app/test/support/late_answer_scan.dart`,
  `app/test/core/widgets/asked_test.dart`,
  `app/test/features/map/late_answers_test.dart`,
  `app/test/features/map/late_answer_scan_test.dart`,
  `app/test/features/map/late_answers_qa_test.dart` (the merge, below).
- Changed: `app/lib/features/map/map_screen.dart`, `feature_sheet.dart`,
  `boundary_sheet.dart`, `filters_sheet.dart`, `map_layers_sheet.dart`,
  `overview_map.dart`, `network_watch.dart`.
- Deleted (merged): `app/test/features/map/d04_14_retest_round27_qa_test.dart`,
  `app/test/features/map/d04_17_retest_round29_qa_test.dart`.
- None of S05-19's files (`form_guards.dart`, `discard_guard.dart`,
  `notifications.dart`, the forms) is touched.

*Tests* (33 new, and 11 moved)

- `asked_test.dart` (12; AC1, AC6): a map's token by property, unmount,
  run, `withoutRun`, `onScreen` and the overview's; the view (a test-only
  `_Year` view makes a token stale on the same property); a sheet's
  token while a route is over it, once popped but still mounted for its
  exit animation, and with no route.
- `late_answers_test.dart` (5; AC1, AC5; imports only `test/support/`,
  T2): a point tapped into a drawing while "Add my position" waits (the
  fix is added after it); a drag of the point while "Use my location"
  waits (the dialog still comes); a fix for a canceled move dropped when
  a new move of the same point has begun (the run, not the point); "Go to
  my location" answered after another property became current (no dot,
  no camera move); and AC5.
- `late_answer_scan_test.dart` (16; AC2, AC3): the scan passes on
  `features/map/` (59 waits, 10 exempt), with a minimum per file; the 10
  exemptions listed with their reasons; R4's spellings gone; AC3's four
  mutations, plus an exemption comment taken away; and the rule on small
  sources (each form of the check, waits that end their method, the
  comment on the line or above, an `if`'s condition, `finally` and
  `catch`, closures, `case`s and blocks, loops).
- **Not scanned**, listed in the test with the reason: `feature_form_screen.dart`
  (a routed form, S05-19's) and `map_icons_screen.dart` ("Change icons":
  a routed screen for the property in its route, over the shell, with no
  current property or view to follow).
- **The exemptions** (each is a `// No check:` comment): the phone's
  address lookup and the network check (2), the same for any property;
  the map's `_showHidden` and `_saveFilter`, the feature sheet's
  `_showHidden` and `useBoundaryAcres`'s write, which only say a failure,
  in a messenger read before the wait; the feature sheet's "Entry saved"
  and "Photo deleted" (S04-32 AC1: said in the Map tab whatever shows);
  and the feature's photos being stored (`onPrepared`, the flow outlives
  the sheet).
- **Existing tests (AC4):** none changed. D04-13's
  (`boundary_offer_d04_13_test.dart`, and QA's groups in
  `shape_edit_round24_qa_test.dart` and `s04_34_map_round25_qa_test.dart`),
  D04-14's and D04-17's, S04-5 AC4's (`property_picker_test.dart`,
  `property_picker_qa_test.dart`, `property_marker_sheet_round24_qa_test.dart`)
  and S04-30's (`map_position*_test.dart`, `draw_shapes_test.dart`,
  `shown_accuracy_test.dart`) pass as they are.
- **Merge on touch** (T1, O58): QA's two round files that are wholly about
  these checks are one file, `late_answers_qa_test.dart`, with every
  test as it was (11: round 27's 5, round 29's 6; the round stays in the
  groups' names) and one `_HeldDelete` for both (round 27's; round 29's
  tests set its `deleteGate` as they did their own). Its imports of other
  test files are the two files' (5, where they had 9 between them); T2's
  allow-list (S05-23) will find them there. Not moved:
  `boundary_offer_d04_13_test.dart` (not a round file) and the D04-13 and
  D04-14 groups in `shape_edit_round24_qa_test.dart` and
  `s04_34_map_round25_qa_test.dart` (round files of the shape edit and of
  S04-34, whose other tests and exported helpers stay with them; they
  merge when those units are rewritten). The QA report and `sprint-04.md`
  still name the two old paths, as history.
- **Probes** (each broken alone, the named test failed, then restored):
  `_confirmMove` ending the move after a stale write (AC5's test); a drag
  starting a new run (the drag test); a point added starting a new run
  (the drawing test); `_endMove` not ending the run (the canceled-move
  test); `_goToMyLocation` back to `mounted` (its test); the token
  without the property (3 of `asked_test.dart`); without the view (AC6's
  test); a sheet's token without its route (2 of `asked_test.dart`, and 5
  of D04-14's and D04-17's in the QA file). The scan's four mutations are
  AC3's tests.

*Runs*

- `flutter analyze`: no issues. `dart format`: no file changes (the
  format check passes). `build_runner`: the tree stays clean.
- `flutter test`, in full, in eight folder groups (T4: S05-22's shards
  don't exist yet), at most two at a time, on 2026-12-05 (UTC):
  **8,363 passed, 12 skipped, 0 failed**, from 14:07 to 14:53 (about 46
  minutes on the clock, 69:30 of group time). `test/core/data` and
  `test/drift`: 1,403 passed, 1 skipped (5:05). `test/core/domain` and
  `test/core/map`: 2,472 (3:16). `test/core`'s `app`, `catalog`,
  `platform`, `widgets` and its top-level files: 608, 7 skipped (3:43).
  `test/features/map`'s first 46 files (sorted): 719 (7:41); its other 47
  and `drawing/`: 939, 1 skipped (13:29). `forms`, `home`, `import`,
  `links`, `log` and the files directly in `test/features`: 812, 1
  skipped (18:02). `plan`, `properties`, `schedule` and `settings`: 988
  (14:22). The files directly in `test/`: 422, 2 skipped (3:52).
  `tile_store_round5_qa_test.dart`'s "(race, as built)" passed in its
  group: no flake.
- `test/core/app_version_test.dart` fails at `2dbe6c6` (the v0.4.0 bump
  missed `app_version.dart`); the run above used the coordinator's fix
  from `45216a8`, present in this worktree but not part of this story.

*Readings*

- **One check, three kinds of token.** The getter is one; what it names
  is chosen where it is taken (`ask()`, `ask(run: …)`,
  `ask(onScreen: true)`, a sheet's `ask()`). `onScreen` keeps S04-30's
  rule for the three position fixes only; the other waits of the map
  don't need the map to be on screen (a write ending after the user
  switched tabs still ends its tool, as before).
- **A token names a property, not a change of it.** Hilltop, then Creek,
  then Hilltop again while one wait runs: the property token is current
  again (as `_isCurrent` was). A tool's token isn't, since the change of
  property ended the run.
- **Behavior changes, only in races** (each a local write or a modal box
  that the user would have to beat):
  - "Cancel" or Back during a shape's Save, or a drawing's discard during
    the boundary's write: the run ended, so the camera isn't fitted and
    the acreage isn't offered (before: the tool was ended again and the
    offer shown). The shape or the boundary is saved either way.
  - A move canceled while "Use my location" waits, then a new move begun
    before the fix: the fix is dropped (before: it was offered to the new
    move). Tested.
  - The feature sheet's "Delete" confirmed after the Map tab had popped
    the sheet (its route isn't current): nothing is deleted (before:
    `mounted` alone, during the exit animation). The boundary sheet's the
    same.
  - The filter sheet's save ending while the sheet closes: a refusal is
    said in the Map tab (before: over the closing sheet, where it can't be
    read). The county-lines switch's likewise drops a refusal over a
    closing sheet.
  - "Go to my location" answered after another property became current:
    dropped (review R4). Tested.
  - The point form (`_openForm`) and a drawn feature's form: a save after
    another property became current isn't announced on its map. No route
    reaches it today (a reminder over a saving form is refused).
- **Failures are still said** after a property change, in all five
  writes that check (as before); that is why those sites check in two
  branches rather than being exempt.

*For QA*

- The scan's rule reads names, not types: any `….still` in an `if`'s
  condition passes. A mutation that keeps a `.still` of another token
  would pass the scan; the widget tests are the net for which token.
- The 10 exemptions: are their reasons right, and should any be a check?
- `asked.dart`'s place: `core/widgets/` (it needs `State` and
  `ModalRoute`); `MapShown` is in `core/domain/map/` so S05-3's
  `mapViewProvider` key can use it without a widget import.
- `app/lib/core/app_version.dart` is modified in this worktree only to
  bring in the coordinator's fix from `45216a8` (it isn't part of this
  story).

**QA (round 1, 2026-12-05, on `9cdf400`)**

Done. All six criteria pass (`docs/qa/sprint-05-report.md`, "Round 1:
S05-18 and S05-19"). The token's "current" is right for a property, the
view, a tool's run (begun and ended exactly where the three tools are;
points, tool changes and drags keep it) and a sheet's route; the scan
passes on `features/map/` (59 waits, 10 exempt, each reason checked and
right), and AC3's four mutations, the exemption taken away and QA's five
more mutations fail it. D04-13's, D04-14's, D04-17's, S04-5 AC4's and
S04-30's tests are unchanged and pass; the 11 merged tests in
`late_answers_qa_test.dart` are identical to the two deleted files'. The
handoff's race changes were each checked to lose nothing the user saved
(QA's five new tests, two of them failing on `2dbe6c6` as predicted); one
more, unlisted, is observation 3 (the acreage offer's "Use" after a
property change now writes nothing). The `use_build_context_synchronously`
workarounds are safe. Observations 1 (what the name-based scan lets
through; none of it is in the code), 2 (the feature form already passes
the scan) and 5 (S05-3 and S05-12: a view change should end the tools).
QA added 15 tests: 5 in `late_answers_qa_test.dart` and 10 in
`late_answer_scan_qa_test.dart`.

### S05-19 One owner for a form's save and leave

Status: Done (QA Sprint 5 round 2)
Traces: NFR-15, D31, D42 (proposed, Q214), D3, D25, S04-19, S04-22, S04-25, S04-33, S04-34, S04-35 AC13, S04-47, D04-19; v0.4.0 observations 77, 103, 111, 134, 135, 136, 138; review R2, section 6, section 8 ("The registry's order")

Plumbing; nothing a user can reach changes. A form's life (editing,
asking, checking, writing, discarding, closed) is one state owned by one
session object that the form holds and the guard and the registry read
(D42). Today that state is split between the guard and each of the five
forms, with two flags and six callbacks between them (review R2).

**Acceptance criteria**

1. Given the five guarded forms (Log work and Edit entry, the feature
   form, Add and Edit property, the chore editor and the practice
   editor), then each holds one session; `DiscardGuard` takes the session,
   and its `busy`, `leaving`, `onBusy` and `onKept` parameters are gone;
   no form has a `_saving`, `_closing` or `_discarding` field or builds a
   `SavingNotice`; the entry form's own "Saving…" notice
   (`_savingNoticeShown`, `void _savingNotice()`) is gone and its words
   stay. [unit]
2. Given every existing widget test of the five forms and of the shape
   edit, then it passes unchanged, except those AC3 replaces. The tests
   that build a `DiscardGuard` or call `refusesPush` directly
   (`discard_guard_test.dart`, `discard_throws_test.dart`,
   `discard_guard_round20_qa_test.dart`, `discard_guard_on_kept_test.dart`,
   `discard_guard_on_kept_round32_qa_test.dart`,
   `form_guards_busy_test.dart`,
   `s04_47_add_property_round27_qa_test.dart`) change with dated notes,
   and are merged into their unit's test file by R6's rule ("Build
   order", merge on touch). [unit, widget]
3. Given a tapped Home reminder over several changed forms, every one
   answered "Discard", when one form's `discard` throws, then the other
   forms' discards still run, the navigation goes on, and the error is
   reported once. Given Back's own "Discard" on a form whose `discard`
   throws (v0.4.0 observation 136), then the form still closes and the
   error is reported once. A form is never "kept" after its discard ran:
   S04-35 AC13's tests and D04-19's (`*kept_after_discard*`,
   `discard_guard_on_kept_test.dart`, QA's round 31 file
   `s04_35_discard_throws_round31_qa_test.dart`, and QA's round 32 files
   `discard_guard_on_kept_round32_qa_test.dart`,
   `form_lists_kept_round32_qa_test.dart` and
   `entry_form_kept_round32_qa_test.dart`) are replaced by this
   criterion's, with a dated note in S04-35 (`sprint-04.md`);
   `keptAfterDiscard` (`core/widgets/photo_list.dart`,
   `document_list.dart`) and the property form's `onKept:
   _resumeLookups` are removed. `AddressSuggester.reopen()` and its own
   tests (`address_suggester_reopen_test.dart`,
   `address_suggester_reopen_round32_qa_test.dart`) stay, for S05-24.
   With it, v0.4.0 observations 135 and 138 can't happen, and QA's "(as
   built)" tests for them are deleted. **If the owner keeps S04-35 AC13
   (Q214),** this criterion becomes: D04-19's tests pass unchanged; the
   session tells the form it was kept; each form asked is told it was
   kept even if another form's "kept" throws (observation 135; QA's "(as
   built)" test for it changes to expect that); the two
   `keptAfterDiscard` stay; Back's own discard that throws still closes
   the form (observation 136). The rest of the story is the same.
   [unit, widget]
4. Given a form whose Save is writing, when the registry is asked whether
   a Save runs, then nothing shows, however often it is asked; when a
   navigation is dropped for it, then the busy form shows its "Saving…"
   message once; a busy form's question is never called. (This is the
   pure query v0.4.0 observation 111 asked for; `sprint-04.md`'s out of
   scope row for it is done here.) [widget]
5. Given a form whose input changes with no rebuild (a controller's text
   set in code), then it is registered; the guard's `build` makes no
   registry call. Given two changed forms, one pushed over the other, when
   the lower one changes after the upper (photos arriving for Log work
   under a pushed "Log work"), then a tapped reminder asks the top form
   first (review section 8). [widget]
6. Given a text controller given to the session, then it is both in the
   form's snapshot and listened to, so an edit to it makes the form
   changed with nothing else to list; an input left out of the session is
   the only way to forget one. [unit]
7. Given a generic test form with a question between its check and its
   write, while the question's box shows, then the form isn't busy: Back
   and a Home reminder ask "Discard changes?", a pushed reminder isn't
   dropped, and after "Discard" nothing is written. S05-11 uses it.
   [widget]
8. Given S04-25's tests (the entry form locked while Save waits for the
   position or photos), then they pass unchanged. [widget]
9. Given a form that saved and then goes Home after a wait (Add property,
   and an entry saved for another property; v0.4.0 observation 103), when
   a screen was pushed meanwhile, then that screen isn't replaced with no
   question. [widget]
10. Given a Back that shared a tapped reminder's "Discard changes?" and
    the navigation was dropped (a lower form's "Keep editing"), when a
    second Back comes before the first has gone on (v0.4.0 observation
    134), then the second asks nothing, and the first closes the form
    once. QA's "(as built)" test for observation 134 is replaced by this
    one. [widget]

**Notes for the developer**

- **Files:** `core/widgets/discard_guard.dart`, `saving_notice.dart`,
  `photo_list.dart`, `document_list.dart`, `core/app/form_guards.dart`,
  `core/app/notifications.dart` (`openNotificationRoute`), and the five
  forms' save and guard wiring (search for `Future<void> _save()` in
  `chore_editor.dart`, `feature_form_screen.dart`,
  `property_form_screen.dart`, `practice_editor_screen.dart`; and
  `entry_form_screen.dart`). The session's name (`FormSession` in the
  review) and file are the developer's.
- **The session** (review R2): it takes the form's inputs once, its
  question and its discard; `save` runs the form's save as phases
  (checking, an optional question, writing), and only writing, and the
  entry form's wait for photos and the position, is busy; it catches
  refusals by the one rule (`isWriteRefusal`) and shows "Saving…" itself;
  registration follows the session's notifications, not `build`.
- The registry's API stays (`register`, `mayReplaceStack`, `hasChanges`,
  `count`), so its uses in tests stand. `busy` becomes a pure query, and
  saying why a navigation was dropped is a separate call (AC4).
- **D42 reverses S04-35 AC13**: a form's discard is cleanup; it never
  stops a navigation, its error is reported, and what it leaves is
  swept (D3). The user had answered "Discard" for every form. No form's
  discard can throw today, so nothing a user can reach changes either
  way. AC3 says what to do if the owner keeps AC13 instead (Q214).
- With AC3, observation 134 needs no frame wait at all: the session is
  discarding from the first Back's answer. AC10 pins the result either
  way.
- If S05-19 isn't built (Q214 or Q215), observations 134, 135, 136 and
  138 stay "No change" (`sprint-04.md`'s triage says why each is
  harmless or unreachable).
- `map_screen.dart`'s shape edit has a second "share one question"
  (`_askingShape`, `_askDiscardShape`, `_checkShapeGuard`); this story
  leaves it to S05-18's file owner and S05-20, and AC2 keeps its tests
  passing.

**Handoff (developer)**

Built on 2026-12-05, on `2dbe6c6`. Every criterion has a test; each key
rule was probed (broken, a test failed, restored). D42 as accepted (O56),
so AC3's main branch, not its "if the owner keeps S04-35 AC13" one.

*What changed*

- **The session** (`app/lib/core/widgets/form_session.dart`, new):
  `FormSession` (a `ChangeNotifier`), `FormPhase` (`editing`, `asking`,
  `checking`, `writing`, `discarding`, `closed`) and `FormInput`. A form
  gives it, once, `inputs` (a list in which a `TextEditingController` or
  another `ValueListenable` stands for its value and is listened to, and a
  `FormInput(value, listenables: …)` adds what to listen to for any other
  value, such as the photo list or the owner cards), `ask`, `discard` and
  `savingText`. `save(check:, confirm:, write:, refused:, onRefused:,
  done:)` runs the phases: `check` busy (it brings the first error into
  view, a wait Save starts), `confirm` optional and not busy (phase
  `asking`), `write` busy (with the entry form's waits for photos and the
  position), `done` busy until the form calls `leave()` just before it pops
  or goes. Refusals are caught by `isWriteRefusal` around `write` only and
  show `refused`; "Saving…" is shown by the session (`SavingNotice`) and
  hidden when the save ends. `back()` is Back's logic (shared question,
  D04-12), `canSave` disables Save buttons, `discardStarted` replaces the
  entry form's `_discarding` reads. A discard runs once; an error in it is
  reported (`reportFormError`, `FlutterError.reportError`) and goes no
  further.
- **The guard** (`core/widgets/discard_guard.dart`): `DiscardGuard(session:,
  close:, child:)`. It attaches the session (snapshot, registration) in
  `initState`, detaches it in `dispose`, calls `session.refresh()` in
  `didUpdateWidget` (values set with `setState`, and listenables that came
  with a rebuild, such as an added owner card) and builds a `PopScope`
  from `session.mayPop`. Its `build` makes no registry call. It re-exports
  `form_session.dart`; `askDiscardChanges` stays in this file (S04-43's
  surface list names it here).
- **The registry** (`core/app/form_guards.dart`): the API stays
  (`register`, `unregister`, `isRegistered`, `mayReplaceStack`,
  `hasChanges`, `count`). `FormGuard` gains `closing`, `tellBusy` and
  `holds`; `busy` is now pure. A session registers for its whole life
  (open order, so the top form is asked first, AC5) and the registry reads
  its state live through `holds` (a change, a Save running, or a question
  or "Discard" under way). New: `isSaving` and `mayPush` (pure queries)
  and `tellSaving()` (the top busy form says "Saving…"); `refusesPush()`
  is gone. `mayReplaceStack` refuses with `tellSaving` before asking
  anyone while a Save runs; after every "Discard" each discard runs in its
  own `try` (error reported) and the navigation goes on; each form's
  `kept` is in its own `try` too (observation 135). `kept` itself stays:
  it is D04-12's "navigation dropped" signal, never sent after a discard.
- **notifications.dart**: a pushed reminder is dropped when
  `!guards.mayPush`, then `guards.tellSaving()`.
- **D04-19's fix removed**: `keptAfterDiscard` in `photo_list.dart` and
  `document_list.dart` (both files are back to their state before
  D04-19), `onKept`, and the property form's `_resumeLookups`.
  `AddressSuggester.reopen()` and its tests stay for S05-24 (its doc
  comment now says so).
- **The five forms**: each has one `late final _session = FormSession(…)`
  and `DiscardGuard(session: _session, …)`; `_saving`, `_closing`,
  `_discarding`, `SavingNotice`, the `listenable`s and the try/finally
  wrappers are gone. Each `_save` is `_session.save(…)` with its write in
  `_write()`. The entry form's own notice (`_savingNoticeShown`,
  `_savingNotice()`) is gone; its words stay as the session's
  `savingText: EntryTexts.savingWait`. Its lock is now
  `phase == writing || closed`, its Save button `_session.canSave`, and its
  scaffold sits in a `ListenableBuilder` on the session (the feature form's
  and practice editor's Save buttons too). "Delete" in the chore and
  practice editors calls `_session.leave()`.
- **AC9**: Log work saved for another property and opened on its own
  (`go`, so it can't pop) now stays busy while `selectCurrentProperty`
  runs and leaves just before `router.go(home)`, as Add property already
  did (`_close(…, leaving:)`).
- Docs: S04-35 AC13 has a dated "Reversed by S05-19 AC3" note, and the
  out of scope row for observation 111 is marked done (`sprint-04.md`).

Files (lib): `core/app/form_guards.dart`, `core/app/notifications.dart`,
`core/domain/form_changes.dart` (a comment), `core/widgets/form_session.dart`
(new), `core/widgets/discard_guard.dart`, `saving_notice.dart` (a comment),
`photo_list.dart`, `document_list.dart`,
`features/log/entry_form_screen.dart`, `features/map/feature_form_screen.dart`,
`features/properties/property_form_screen.dart`,
`features/properties/address_suggestions.dart` (comments only),
`features/schedule/chore_editor.dart`,
`features/import/practice_editor_screen.dart`. **None of S05-18's files**
(`map_screen.dart`, `feature_sheet.dart`, `boundary_sheet.dart`): the
shape edit's registration is unchanged, since `FormGuard(ask:, discard:)`
still works as before.

*Tests*

- New: `test/core/widgets/form_session_test.dart` (22 tests, a generic
  form of its own under go_router with the app's
  `openNotificationRoute`): AC1 (source checks of the five forms and the
  guard), AC3 (three forms with the middle discard throwing; Back's own
  discard throwing, observation 136; a shared Back with a throwing
  discard; no "kept" after discards), AC4, AC5 (a counting registry; the
  top form asked first), AC6 (unit), AC7 (an in-form question box: Back,
  pushed and Home reminders, "Not now"), AC10, and D04-12 with a discard.
  In `test/core/app/form_guards_test.dart`: AC3 and AC4 at the registry,
  observation 135.
- AC9: `save_busy_test.dart`, group "S05-19 AC9" (Log work for another
  property); Add property's case is S04-47 AC2's existing test there.
- AC2 and AC8: the five forms' widget tests, the shape edit's and S04-25's
  pass unchanged, except as listed below.
- **Merged on touch** (R6): `form_guards_busy_test.dart` and QA's
  `form_guards_round20_qa_test.dart` into `form_guards_test.dart`; QA's
  `s04_47_add_property_round27_qa_test.dart` into `save_busy_test.dart`
  (group "QA S04-47 AC2 (round 27)"); `shape_edit_discard_throws_test.dart`
  into `shape_edit_discard_test.dart` (rewritten for AC3).
- **Changed, each with a dated note**: `discard_guard_test.dart` (the
  sample form holds a session; the two tests that counted `onBusy` now
  expect "Saving…" once); the busy tests merged into `form_guards_test.dart`
  (`refusesPush()` to `mayPush`/`tellSaving()`); round 27's "when making
  the new property current throws" (`refusesPush()` to `mayPush`);
  `shape_edit_round24_qa_test.dart`'s two observation 77 tests (the
  navigation goes on, the error is reported, no `kept`, and the edit
  registered under a throwing form now ends too; the first loses "(as
  built)", T3).
- **Deleted** (replaced by AC3's, AC10's or AC4's tests):
  `test/core/widgets/discard_guard_on_kept_test.dart`,
  `discard_guard_on_kept_round32_qa_test.dart` (with observation 134's and
  135's "(as built)" tests), `discard_throws_test.dart`,
  `discard_guard_round20_qa_test.dart`,
  `form_lists_kept_after_discard_test.dart`,
  `form_lists_kept_round32_qa_test.dart`;
  `test/features/forms/kept_after_discard_forms_test.dart`;
  `test/features/log/entry_form_kept_after_discard_test.dart`,
  `entry_form_kept_round32_qa_test.dart` (with observation 138's "(as
  built)" test), `s04_35_discard_throws_round31_qa_test.dart`;
  `test/features/properties/property_form_kept_after_discard_test.dart`;
  `test/features/map/shape_edit_discard_throws_test.dart` (merged, above);
  `test/core/app/form_guards_busy_test.dart`,
  `form_guards_round20_qa_test.dart`,
  `test/features/forms/s04_47_add_property_round27_qa_test.dart` (merged).
  The third test of QA's round 20 registry file (observation 77, S04-35
  AC13) is the one test from the merged files that was dropped, replaced
  by AC3's.
- **One more "(as built)" test deleted (T3)**: QA's "QA S04-25 AC6
  (observation 85, as built): a Home tap that comes after the Save tap but
  before the next frame finds the unchanged form not yet registered, so it
  replaces the form and the entry is never saved"
  (`entry_form_save_waits_round22_qa_test.dart`). Registration now follows
  the session, which is busy from the tap, so the tap is dropped with the
  message and the entry is saved; `entry_form_save_waits_test.dart` pins
  that ("S04-25 AC6, S05-19 AC5 (observation 85)"). This is the only
  behavior change outside AC3, a side effect of AC5; nothing a person can
  do within one frame.
- Probes (all failed a test, then restored): the registry's per-discard
  `try`; the session's catch of Back's discard error; `isSaving` showing
  "Saving…"; no busy check before asking; re-registering on a change
  (AC5's count and order); controllers not listened to (AC6); Save's
  question counted as busy (AC7); the entry form and Add property leaving
  before `selectCurrentProperty` (AC9); "kept" clearing "discarding" under
  a waiting Back (AC10); `closing` off (QA round 27's "reading 1"); the
  per-form `try` around `kept` (observation 135).

*Readings*

1. "Checking" is busy: S04-34 AC10's test has Back during the reveal
   scroll show "Saving…", and AC2 keeps it, so I read the reveal as "a
   wait Save itself starts". Only Save's own question (`confirm`) is not
   busy.
2. A form closing itself after Back's "Discard" still drops a pushed
   reminder silently, as the entry form did through `busy: _discarding`
   (QA round 27's "reading 1 (as built)" test, unchanged); a Home reminder
   then goes on, as before. Hence `FormGuard.closing` beside `busy`.
3. While a Save runs, `mayReplaceStack` asks no form at all (before, forms
   above a busy one were asked first, then dropped). No screen can put a
   changed form above a busy one, so no test saw it.
4. The registry still has `kept`: it is the "navigation dropped" signal
   for a Back that shared the question (D04-12), not D04-19's undo.
5. Errors from a discard are reported with `FlutterError.reportError`
   (once each). Today no discard can throw.

*For QA*

- The entry form's scaffold rebuilds on each session change (a
  `ListenableBuilder`); look at the lock and Save's label while waiting.
- `test/core/app_version_test.dart` fails at the base `2dbe6c6` (the
  v0.4.0 bump missed `app/lib/core/app_version.dart`; fixed on
  `origin/sprint-05` at `45216a8`); I left it alone.

*Runs* (folder groups, T4, as S05-22 isn't built; on the final tree)

- `flutter analyze`: no issues. `build_runner` leaves the tree unchanged.
- `test/core/{data,domain,catalog,platform}`, the five scan and version
  files in `test/core/` and `test/drift`: 3,749 passed, 6 skipped, 1
  failed (`app_version_test.dart`, above); 6 min 12 s.
- `test/core/{app,map,widgets}` and `test/*.dart`: 1,141 passed, 4
  skipped; 5 min 7 s.
- `test/features/map`, first 46 files sorted: 727 passed; 12 min 45 s.
- `test/features/map`, the other 45: 910 passed, 1 skipped; 12 min 48 s.
- `test/features/{log,forms,schedule,import}`: 814 passed, 1 skipped;
  14 min 50 s.
- `test/features/{properties,plan,home,links,settings}` and
  `test/features/*.dart`: 973 passed; 15 min 9 s.
- In total, 8,314 passed, 12 skipped, 1 failed (8,327 tests), in about 35
  minutes of wall time, run two groups at a time.

**QA (round 1, 2026-12-05, on `9cdf400`)**

Failed QA on one minor defect, D05-1 (`docs/qa/sprint-05-report.md`,
"Round 1: S05-18 and S05-19"). AC1 to AC8 and AC10 pass. **AC9 fails:**
Log work pushed over another screen, saved after a wait, calls
`_session.leave()` and then waits a frame before `router.pop(result)`;
from `leave()` the session is closed, so the registry's `mayPush` is true
and a reminder whose route is pushed in that frame is popped in the
form's place, with no question: the saved form stays (Back then closes
it) and the reminder's property has become current. On `2dbe6c6` the
form stayed busy through that frame and the tap was dropped (S04-47 AC1),
so this is a regression, in a window of about 16 ms; nothing saved is
lost. The same sequence after Back's "Discard" (`FormSession._leaving`
ends `closing` before its frame wait) is older: it fails on `2dbe6c6`
too, and has the same fix. QA's two expected tests are skipped with the
ID in `app/test/features/log/entry_form_screen_qa_test.dart`, with their
"(as built)" twins. The phases, the pure queries, the discards as
cleanup, the merged and deleted tests and the developer's readings 1 to 4
are confirmed (reading 3's `closing` with D05-1's note). Observations 4
(Save's own question on an unchanged form: a Home reminder replaces it
and Back closes it with no question, and the save writes nothing; for
S05-11) and 6 (`FormSession` is never disposed). QA added 9 tests: 5 in
`app/test/core/widgets/form_session_qa_test.dart` and 4 (2 skipped for
D05-1) in `entry_form_screen_qa_test.dart`.

**Handoff (developer, D05-1, 2026-12-05)**

D05-1: fixed, on `55e9ded`. The status line is left for QA's retest.

- **The rule:** a form counts as busy, or as closing itself, until the
  call that removes its route (its pop, or the `go` that replaces it);
  it is never left before a wait. `FormSession.leave()` is now called
  only in the same step as that pop or `go`; a form that pops after a
  frame calls `FormSession.leaveAfterFrame(go)` instead. That leaves the
  form (closed: not counted, not saving, Back pops at once), and until
  `go` has run the session's registration answers `closing`, so the
  registry's `mayPush` is false and a pushed reminder is dropped with no
  message (S04-47 AC1, AC4). Once `go` has run (the route is popped and
  animates out) `closing` ends and a push goes on, as before. A
  replacement (a Home reminder) still goes on in that frame; `go` then
  doesn't run, since the form's route is no longer active (before, the
  pop ran anyway on the replaced stack: without the check, the generic
  form's test fails with a navigator assertion, `!_debugLocked`).
- **Where:** the entry form's `_closeSaved` (the Save case) and the
  session's `_leaving` after Back's "Discard" (the Back case, every
  guarded form) both use `leaveAfterFrame`. The other forms' saves and
  "Delete"s call `leave()` with their pop or `go` in the same step, so
  had no gap; a source check pins that no form waits for a frame itself
  and none awaits after `leave()`.
- **The registry:** `FormGuards.mayPush` reads `closing` for every
  registered form, not only those that count (`holds`), since a form that
  has left no longer counts. `FormGuard.closing`'s doc says so.
- **Observation 6** (fixed, no behavior risk): each of the five forms
  calls `_session.dispose()` first in its `dispose`; the guard (a child)
  has detached the session by then. `FormSession.dispose` marks it closed
  and drops its listeners. A test closes a form while its Save writes and
  lets the write land afterwards: nothing throws.
- **Files:** `app/lib/core/widgets/form_session.dart`,
  `app/lib/core/app/form_guards.dart`,
  `app/lib/features/log/entry_form_screen.dart`, and `dispose` in
  `feature_form_screen.dart`, `property_form_screen.dart`,
  `chore_editor.dart`, `practice_editor_screen.dart`.
- **Tests:** QA's two D05-1 tests in
  `app/test/features/log/entry_form_screen_qa_test.dart` are unskipped
  and their two "(as built)" twins deleted (T3), with a dated note.
  `app/test/core/widgets/form_session_test.dart`, group "D05-1" (5: Save
  then a pushed reminder in the frame; a push once the pop has run; a
  Home reminder in the frame; Back's "Discard" then a pushed reminder; the
  source check) and group "Observation 6" (2).
  `app/test/core/app/form_guards_test.dart`, group "D05-1" (1: a form
  that no longer counts but closes itself refuses a push).
- **Probes** (each broke a test, then restored): `closing` without the
  leaving flag (QA's two tests and the two generic ones fail);
  `mayPush` reading only counted forms (the generic Save and Back tests,
  and the registry test); no route check before `go` (the Home reminder
  test); the flag kept through the pop's animation (the "once the pop has
  run" test); the entry form's old `leave()`, frame, `pop` (QA's Save
  test and the source check); one form's `dispose` without
  `_session.dispose()` (the observation 6 source check).

**QA (round 2, 2026-12-05, on `2146642`)**

Done. D05-1 is fixed: QA's two round 1 tests run unskipped and pass, and
AC9 passes (`docs/qa/sprint-05-report.md`, "Round 2"). A form closes
itself from `leaveAfterFrame` until its `go` has run; a Home reminder in
that frame goes on and the pop is skipped; `mayPush` reads `closing` for
every registered form; `_routeGoing` ends in a `finally`, and a gone form
unregisters, so no registration stays "closing" for good. Observation 6
is closed (each form disposes its session). QA added 6 tests: 3 in
`app/test/features/log/entry_form_screen_qa_test.dart` (the real form:
a Home reminder in the frame after Save and after Back's "Discard"; a
pushed reminder once the pop has run) and 3 in
`app/test/core/widgets/form_session_qa_test.dart` (`leaveAfterFrame`
called twice, a `go` that throws, the stack replaced). Observations 8
(the source check is narrow) and 9 (Back's "Discard" on a form opened on
its own: a Home reminder during `selectCurrentProperty`; trivial, older
than the fix).

### S05-24 A refused property Save turns the address suggestions back on (optional)

Status: Done (QA Sprint 5 round 2)
Traces: PLN-1, NFR-15, S04-3 AC6, S04-27, S04-34 AC9, S04-44, D23; v0.4.0 observations 137, 139 (and 99)

Optional; small. Added on 2026-12-05 from v0.4.0 observation 137. If it
isn't `Done` when the rest is, it moves to the next release.

As a landowner whose property Save was refused (for example a full
phone), I want the address suggestions to keep working on the form, so
that fixing the address doesn't need the form closed and opened again.

**Acceptance criteria**

1. Given Add property or Edit property with an address typed, when Save's
   write is refused (S04-34 AC9: "The property couldn't be saved." shows
   and the form stays with its values), then the next edit of the
   physical address, or of an owner card's mailing address that doesn't
   follow the property's, asks for suggestions again after the pause, as
   before Save, and the list shows; an owner card whose box "Mailing
   address is the property's address" is checked asks nothing (S04-44).
   QA's "(as built)" test for observation 137
   (`property_form_suggestions_round32_qa_test.dart`) changes to expect
   this, with a dated note. [widget]
2. Given a Save whose write succeeds, then nothing is asked after Save,
   and an answer arriving afterwards changes nothing (S04-3 AC6, as
   today). [widget]
3. Given a lookup still running when Save closes the suggesters, when the
   write is refused and the suggesters reopen, then that query is asked
   at most once more, its answer shows, and nothing more is asked after a
   return to the field or a pause (v0.4.0 observation 139: no loop).
   [widget]
4. Given S04-3's, S04-27's and S04-44's suggestion tests, then they pass
   unchanged. [widget]

**Notes for the developer**

- **Files:** `features/properties/property_form_screen.dart`: in
  `_validateAndSave`'s refusal branch (`if (!isWriteRefusal(error))
  rethrow;`), do what `_resumeLookups` does: reopen each suggester before
  giving it the lookup and `held`, since both setters return while closed.
  `features/properties/address_suggestions.dart` only if AC3 needs it.
- Observation 99 was closed "No change" in v0.4.0 because Save closes the
  suggesters for good; since D04-19's fix, `AddressSuggester.reopen()`
  exists, so the fix is one call. S05-19 AC3 keeps `reopen()` for this.
- Runs after S05-19 when S05-19 is built (both change
  `property_form_screen.dart`); with S05-19, the refusal is caught by the
  session, and the form's hook for it is where the suggesters reopen.
- No new text.

**Handoff (developer, 2026-12-05)**

Built on `55e9ded`, with D05-1's fix (S05-19's handoff). Every criterion
has a test; the hook was probed.

- **What changed:** `property_form_screen.dart` gives the session's
  refusal hook `save(onRefused: _resumeLookups)`. `_resumeLookups` (gone
  with S05-19, back for this) reopens the physical address's suggester and
  each owner card's, and only then gives each the lookup and, for a card,
  `held` from its box, since both setters do nothing while closed. It
  does nothing once the form has gone. A Save whose write succeeds
  doesn't call it, so its suggesters stay closed (AC2, S04-3 AC6).
  `address_suggestions.dart`: doc comments only (`close`, `reopen`); AC3
  needed no code: a request that ran when Save closed the suggester is
  answered to no one, and its query is asked once more when it returns
  after the reopen (or on the user's next pause if it returned while
  closed); after that the query is the last one asked, so a return to
  the field or a pause asks nothing (observation 139).
- **Tests:** `app/test/features/properties/property_form_screen_test.dart`
  (new, the form's unit file, T1; imports only `test/support/`, T2), 5
  widget tests: AC1 on Edit property (the physical address asks and its
  list shows; John's card, box checked, follows and asks nothing; Jane's
  card asks and its list shows); AC1 with S04-44 (a box checked after
  the refusal asks nothing, a box unchecked asks on the next edit); AC1
  on Add property; AC2 (a held lookup answered after a successful Save:
  asked once, nothing shows); AC3 (a held lookup through a refused Save:
  asked once more, its answer shows, then a return to the field, pauses
  and the same text typed again ask nothing). AC4: S04-3's, S04-27's and
  S04-44's tests pass unchanged in the full run.
- **QA's observation 137 test** (`property_form_suggestions_round32_qa_test.dart`)
  changes, as AC1 asks, with a dated note: it now expects the next edit
  to ask (2 requests, the second for the new street), and its name loses
  "(as built)" (T3). Its import of `property_form_discard_test.dart` is
  unchanged (S05-23's allow-list).
- **Probes:** without `onRefused: _resumeLookups`, the four refusal tests
  fail; without reopening the owner cards' suggesters, the two owner-card
  tests fail.
- **Not covered by a widget test:** `held` given again after the reopen
  only matters when the box changes while Save writes (the form isn't
  locked then); no test can hold a refused write in the middle today.
  QA's round 32 unit test pins the setters being ignored while closed and
  taking effect after `reopen()`.
- **Assumed:** AC3's "asked at most once more" includes the case where
  the answer came while the write ran: then nothing is asked by the
  reopen, and the user's next pause asks it once
  (`address_suggester_reopen_test.dart`'s D04-19 test pins that).

*Runs* (D05-1 and S05-24 together, on the final tree; folder groups, T4,
as S05-22's shards aren't in this base; two at a time, while S05-22's
developer ran in another worktree)

- `flutter analyze`: no issues. `dart format` leaves `lib` and `test`
  unchanged; `formatting_test.dart` passes. No Drift table changed.
- `test/features/map`, first 46 files sorted: 727 passed; 17:29.
- `test/features/map`, the other 46 and `drawing/`: 946 passed, 1
  skipped; 19:22.
- `test/features/{plan,properties,schedule,settings}`: 992 passed; 18:26.
- `test/features/{log,forms,home,import,links}` and `test/features/*.dart`:
  802 passed, 1 skipped; 16:32.
- `test/core/domain`: 1,981 passed; 1:37.
- `test/core/data`: 1,343 passed, 1 skipped; 4:04.
- `test/core/{app,catalog,platform,widgets,map}` and `test/core/*.dart`:
  1,110 passed, 7 skipped; 3:13.
- `test/*.dart` and `test/drift`: 482 passed, 2 skipped; 1:49.
- In total **8,383 passed, 12 skipped, 0 failed** (8,395 tests), from
  21:07 to 21:49 UTC (41:47 on the clock, 82:32 of group time). Against
  QA round 1's 8,370 passed and 14 skipped: QA's two D05-1 tests now run
  and their two "(as built)" twins are gone, and 13 tests are new (7 in
  `form_session_test.dart`, 1 in `form_guards_test.dart`, 5 in
  `property_form_screen_test.dart`). The 12 skipped are the test host's
  (11 need `TZ=America/Chicago`, one `SEED_MAP_BACKUP`).
- Logs: `dev-d05-1-s05-24-group-1.log` to `-8.log` and
  `dev-d05-1-s05-24-summary.txt` in the session's scratchpad.

**QA (round 2, 2026-12-05, on `2146642`)**

Done. AC1 to AC4 pass (`docs/qa/sprint-05-report.md`, "Round 2"): the
refusal hook reopens the physical address's suggester and each owner
card's before giving them the lookup and `held`; a successful Save never
calls it; a lookup cut short by Save is asked at most once more, with no
loop; S04-3's, S04-27's and S04-44's tests are unchanged, and the round
32 observation 137 test is changed (not deleted) with a dated note and
no "(as built)". QA added no test for this story; the developer's five
cover each criterion through the whole form.

### S05-22 CI and the test shards

Status: Done (QA Sprint 5 round 2; AC3's `main`, tag and button runs, a docs-only push and `-j 4` left to observe)
Traces: CLAUDE.md "Definition of done" and "Commands", `docs/releasing.md`; v0.4.0 observation 133; review R6, section 6

Plumbing; nothing in the app changes. It waits for Q216, not Q214 or
Q215: it follows no proposed decision and isn't part of the step 0 order
question. CI runs the whole suite twice in a row on every push (about 61
minutes), half of it loading files (review R6).

**Acceptance criteria**

1. Given a script in `app/tool/`, then it splits the sorted list of
   `test/**/*_test.dart` into N shards, every file in exactly one; a unit
   test proves the split for N from 1 to 8. CI and the agents use the same
   script. [unit]
2. Given `.github/workflows/ci.yml`, then it runs both time zones in full
   (UTC and `America/Chicago`), each as three shards, as parallel jobs;
   analyze, the generated-code check and the debug APK run beside them;
   `release-build` waits for all of them. The Release button and a pushed
   tag behave as before. `test/release_signing_qa_test.dart` and the
   spelling scans of `ci.yml` change to match, with dated notes. [unit,
   manual: the first CI run]
3. Given a newer push to a branch, then that branch's run in progress is
   canceled; a run on `main`, a tag's run and the Release button's run are
   never canceled. [unit: the workflow's text; manual: two pushes]
4. Given a push that changes only `docs/backlog/`, `docs/qa/` or
   `docs/design/*.md`, then no run starts. The story lists every file
   outside `app/` that a test reads (today under `docs/catalog/`,
   `docs/design/data/`, `docs/releases/`, `docs/release-signing.md` and
   `.github/`), and none of them is filtered. [unit]
5. Given a run, then it prints its 20 slowest test files and keeps the
   JSON report as an artifact. [manual: the first CI run]
6. Recorded once in the handoff: the run's time before and after, and
   whether `-j 4` on the runner helps. [manual]
7. Given the format check (`test/formatting_test.dart`, S04-35 AC10 and
   AC11), then it covers `app/tool/` too, so the new script and the two
   generators stay formatted (v0.4.0 observation 133). [unit]

**Notes for the developer**

- **Files:** `.github/workflows/ci.yml`, a new script in `app/tool/`,
  `test/release_signing_qa_test.dart`, `test/formatting_test.dart`, the
  spelling scans that read `ci.yml`.
- `flutter test --total-shards` doesn't help much: each shard still loads
  every file. Split the list of files (review R6).
- Tags are not recommended (review R6), and the Central-time run stays in
  full (review section 8).
- The other edges of observation 133 (a hand-written `*.g.dart`, a file
  the formatter can't parse) stay as they are: the analyzer reports a
  file that can't be parsed, and no file is hand-written under that name.
- `docs/releasing.md` changes only if the Release button's steps do (they
  shouldn't).

**Handoff (developer)**

Built on 2026-12-05, on `9cdf400`, after the owner's yes to Q216 (O58).
AC1, AC4 and AC7 have tests, and AC2 and AC3 have tests of the
workflow's text. AC2's and AC3's runs, AC5 and AC6 need the first CI run
(the checklist below). Nothing in `app/lib/` changes. No package, and no
action that the workflow didn't use before, other than
`actions/download-artifact@v4` (official, pinned major).

*What changed*

- **The script** (`app/tool/test_shards.dart`, plain Dart, run from
  `app/`): lists `test/**/*_test.dart` sorted, as `/`-separated paths,
  and gives file i (from 0) to shard (i mod N) + 1, so every file is in
  exactly one shard, each shard keeps the sorted order and the sizes
  differ by at most one. Round robin, not slices, so the slow folders
  (`features/map`) spread over every shard.
  - `dart run tool/test_shards.dart --shard 2 --of 3` prints shard 2's
    files, one per line (stdout), and `Shard 2 of 3: 221 of 662 files.`
    (stderr).
  - `dart run tool/test_shards.dart --shard 2 --of 3 --run [-- <args>]`
    runs `flutter test <args> <the files>` and exits with its code. An
    empty shard runs nothing (an empty list would make `flutter test`
    run every file).
  - `dart run tool/test_shards.dart --slowest 20 <report.json>...` prints
    a Markdown table of the slowest files in `flutter test`'s JSON
    reports (`--file-reporter json:<path>`): each file timed from its
    loading's start to its last test's end, with its test count. A
    missing report is skipped with a note.
  - A wrong argument prints the reason and the usage, exit 64.
- **The workflow** (`.github/workflows/ci.yml`):
  - `build` ("Analyze and build debug APK"; was "Analyze, test and build
    debug APK") keeps every step but the two test steps: the release
    version check (still first), Java, Flutter, packages, code
    generation, the generated-code check, analyze, the debug APK and its
    two checks, the upload.
  - `test` (new): a matrix of the two zones (`utc`, TZ=UTC; `central`,
    TZ=America/Chicago) by shards 1 to 3, six jobs at once, named "Test
    in UTC, shard 1 of 3" … "Test in Central time, shard 3 of 3",
    `fail-fast: false` so every failure shows. Each checks out, sets up
    the same Flutter (cache on), gets packages and runs `dart run
    tool/test_shards.dart --shard "$SHARD" --of 3 --run --
    --file-reporter "json:$REPORT"`. No Java and no code generation: the
    generated files are committed and the build job fails when they are
    stale. Then it uploads `test-report-<zone>-<shard>` (the JSON report)
    even when a test failed.
  - `test-timings` ("Slowest test files", new): after every shard, also
    when one failed but not in a canceled run (`if: success() ||
    failure()`; `!cancelled()` would need a spelling allow-list entry).
    Downloads the six reports and prints each zone's 20 slowest files to
    the log and to the run's summary page. Nothing waits for it.
  - `release-build` now `needs: [build, test]` (was `build`); `release`
    still needs `[build, release-build]`. The Release button's inputs,
    the version check, the signing, the tag and publishing are unchanged.
    With a bad version the build job still stops in under a minute and
    nothing is built or published; the shards run on to their end.
  - `concurrency` (AC3): one workflow-wide group. A push to a branch
    other than `main` joins `ci-<ref>` and cancels that branch's run in
    progress; anything else (a push to `main`, a tag, the Release button,
    a pull request) gets `ci-run-<run id>`, a group of its own, so
    nothing cancels it, not even while it waits (a shared group would
    cancel a waiting run).
  - `paths-ignore` on `push` only (AC4): `docs/backlog/**`, `docs/qa/**`
    and `docs/design/*.md` (`*` doesn't cross `/`, so `docs/design/data/`
    and `docs/design/map-symbol-library.json` still start a run). GitHub
    never applies path filters to a tag's push; the Release button and
    pull requests have none.
- **AC4's list**: every file outside `app/` that a test, a script in
  `app/tool/` or the workflow reads, none filtered:
  - `.github/` (all of it: the spelling scan), `.github/workflows/ci.yml`
    (`release_signing_qa_test.dart`, `ci_workflow_test.dart`,
    `american_spelling_qa_test.dart`);
  - `docs/catalog/practices-review.md` (the catalog tests);
  - `docs/design/data/texas-counties-census-500k.json`
    (`tool/generate_reference_lines.dart`, the reference-line tests),
    and `docs/design/data/texas-counties-natural-earth-10m.json` and
    `texas-outline-natural-earth-50m.json`, which S04-17 AC8's test
    checks are absent;
  - `docs/design/map-symbol-library.json`
    (`tool/generate_symbol_library.dart`, `symbol_library_test.dart`);
    not in the story's list, found by the scan;
  - `docs/release-signing.md` (`release_signing_qa_test.dart`);
  - `docs/releases/` (the release version check);
  - `tool/ecoregions/` at the repository's root
    (`ecoregion_data_qa_test.dart`); not in the story's list, found by
    the scan.
- **The format check** (AC7): `formattedSet` covers `lib/`, `test/` and
  `tool/`. The two generators were already formatted.

*Files*

- New: `app/tool/test_shards.dart`, `app/test/tool/test_shards_test.dart`,
  `app/test/ci_workflow_test.dart`.
- Changed: `.github/workflows/ci.yml`, `app/test/release_signing_qa_test.dart`
  (three tests, each with a note dated 2026-12-05),
  `app/test/formatting_test.dart` (a dated note).
- Not changed: the spelling scans (`american_spelling_test.dart`,
  `american_spelling_qa_test.dart`) pass on the new workflow as they
  are; the "labeled" texts they pin are in steps that didn't change.
  `docs/releasing.md`: the button's steps are the same.
  (Its "about 25 minutes" is for the main session to update once the
  first release run is timed.)

*Tests* (23 new; 3 changed)

- `test/tool/test_shards_test.dart` (12; AC1, AC5): the real list split
  for N from 1 to 8 (every file in exactly one shard, sorted, sizes
  within one, file i in shard i mod N); lists of 0 to 20 files for N from
  1 to 8, unsorted input and more shards than files; N and shard limits;
  the file list on a temporary package (nested files, helpers and other
  folders left out) and on the real one; the command line's parsing and
  its refusals; `dart run tool/test_shards.dart --shard 2 --of 3` run as
  a process (its output is shard 2's list; a bad shard exits 64); a JSON
  report's file times and test counts; the slowest files and their
  table.
- `test/ci_workflow_test.dart` (10; AC2 to AC5 on the workflow's text):
  the jobs; the matrix (both zones, three shards, `--of 3`, the script,
  `TZ` from the matrix, no `continue-on-error`, no job-level `if:`); no
  `flutter test` outside the script; the build job's steps and no
  `needs:` on it or the shards; `release-build` needs `[build, test]`;
  the new jobs read no secret, only read, paste no expression into a
  script; the report artifact and the slowest-files job; every action
  already used or official at a pinned major; the concurrency group's
  exact expression; the path filter's three patterns, under `push` only,
  checked against planning paths and paths that must run (a small
  matcher for GitHub's `*` and `**`); and a scan of every `'../…'` path
  in `test/`, `tool/` and the workflow, resolved outside `app/`, none
  filtered. A probe that changed the filter to `docs/design/**` and
  added `tool/**` failed both AC4 tests.
- `test/formatting_test.dart`: the main check now also names the three
  scripts in `tool/` (dated note), and a new probe: a badly formatted
  `tool/` script fails and is named, then passes once formatted.
- `test/release_signing_qa_test.dart` (dated notes, 2026-12-05):
  `release-build` needs `[build, test]`; the version check comes before
  Java, Flutter, code generation, analyze and the debug APK (was: before
  "Test"); S02-21 AC1 now checks the test job runs the suite with
  `TZ=America/Chicago` and in UTC, with no `continue-on-error`, and that
  the build job has no test step.

*Verified* (`flutter analyze`: no issues. YAML parsed with Python's
`yaml`.) The full suite, as the committed shards:

- Shard 1 of 3: 221 of 662 files, 2,545 passed, 2 skipped (29.4 min,
  beside shard 2).
- Shard 2 of 3: 221 of 662 files, 2,752 passed, 8 skipped (29.4 min,
  beside shard 1).
- Shard 3 of 3: 220 of 662 files, 3,074 passed, 2 skipped (12.2 min,
  alone).
- In all: 8,371 passed, 12 skipped, none failed, in UTC. The three JSON
  reports name 662 files, each once, the same set as a plain count of
  `test/**/*_test.dart` (662). Logs:
  `dev-s05-22-shard-{1,2,3}.log` in the session's scratchpad. The
  Central-time run was not repeated locally (CI runs it).

*A full local run (T4)*, from `app/`, at most two at a time:

```
dart run tool/test_shards.dart --shard 1 --of 3 --run
dart run tool/test_shards.dart --shard 2 --of 3 --run
dart run tool/test_shards.dart --shard 3 --of 3 --run
```

Add `TZ=America/Chicago` in front for the Central-time run; flutter
test's own options go after `--` (for example `-- -r expanded`). To see
a shard's files: `dart run tool/test_shards.dart --shard 2 --of 3`. The
handoff names each shard with its count, which `--run` prints first
(`Shard 2 of 3: 221 of 662 files.`).

*Checklist for the first CI run* (AC2, AC3, AC5, AC6)

1. The push starts one run with eight jobs: "Analyze and build debug
   APK", six "Test in …, shard k of 3", then "Slowest test files". The
   shards start at once, beside the build job.
2. In each shard's "Test" step, the first line says `Shard k of 3: n of
   662 files.`; the three counts of a zone add up to the file count, and
   the UTC and Central-time totals of passed and skipped tests add up to
   the old single run's (the Central-only tests in
   `central_time_check_test.dart` skip in UTC and run in Central time).
3. Each shard has an artifact `test-report-<zone>-<k>` with one JSON
   file (AC5).
4. "Slowest test files" prints two tables of 20 rows, UTC and Central
   time, in its log and on the run's summary page (AC5).
5. Time (AC6): the run's wall time against 61.5 minutes before (run of
   `8af46de`), and the slowest shard's "Test" step. Then, once, on a
   branch push, add `-j 4` after `--run --` in the "Test" step and
   compare the shards' times; keep it only if it helps.
6. AC3: push twice to a branch within a minute; the first run shows as
   canceled. A push to `main` while another `main` run goes on: both
   finish.
7. AC4: a push that changes only a file under `docs/backlog/` starts no
   run; one that changes `docs/design/data/` does.
8. The first release run (the button) after this: the version check,
   then release-build only after the build job and all six shards, then
   publishing, as before. A run with a wrong version fails the build job
   in under a minute and publishes nothing.
9. Watch the shards for sqlite3's download failure ("618 jwt:expired"):
   six fresh runners now run `flutter test` at once, where one ran it
   twice, and the "Test" step has no retry (the debug APK build has
   one). If it shows, a retry of the shard's setup is the next change.
10. Branch protection: if a required check was named "Analyze, test and
    build debug APK", it is now "Analyze and build debug APK" plus the
    six test jobs.

**QA (round 2, 2026-12-05, on `2146642`)**

Done, with three checks left to observe on GitHub (observation 11 in
`docs/qa/sprint-05-report.md`, "Round 2"). AC1, AC4, AC7 and the
workflow's text pass on tests; the CI runs show the rest:

- AC2: runs 47568628582 (`5bc44b9`) and 47573490012 (`2146642`) each have
  the build job and six shards side by side, then "Slowest test files";
  the zones add up (8,407 tests each at `5bc44b9`, `55e9ded`'s unsharded
  8,384 plus the 23 new; 8,429 each at `2146642`). The release jobs are
  unchanged but for `needs: [build, test]`; the first real release check
  is v0.5.0's.
- AC3: `17dabb8`'s run 47572890801 was canceled when `2146642` was pushed
  (21:50:58); `main`, tags and the button get a group of their own (read;
  no such run since: to observe).
- AC4: no docs-only push yet (to observe).
- AC5: both runs print two tables of 20 rows and keep six JSON reports.
- AC6, recorded: before, 61:32 (run 47506000132 on `8af46de`); after,
  13:51 and 14:06, the slowest "Test" step 12:46. `-j 4` wasn't tried (to
  observe).
- Checklist 9: no sqlite3 "jwt" failure in any shard; no retry needed
  yet. Checklist 10: `main` has no branch protection or rulesets.

QA added 3 tests in `app/test/tool/test_shards_qa_test.dart` (`--run` as
a process with a stand-in `flutter`: an empty shard runs nothing; the
arguments and exit code pass through; refused outside a package).
Observation 10: a bad release version now shows as failed only when the
shards end (about 13 minutes); nothing is built or published.

### S05-23 No test imports a test: the scan

Status: Done (QA Sprint 5 round 2)
Traces: T2 (proposed, Q216); review R6, section 6

Plumbing; test only. It pins T2 if the owner agrees to the test rules.

**Acceptance criteria**

1. Given a file under `test/` that imports another `_test.dart` file not
   on the allow-list, then the scan fails, naming both files. [unit]
2. Given the allow-list, then it holds today's imports between test files
   (391 at `bd3845c`, by the review's count; the story records the number
   at its own commit), and the scan fails when an entry is no longer
   needed, so the list only shrinks. No file moves in this story. [unit]

**Notes for the developer**

- **Files:** a new test beside `test/support/`, and the allow-list (a
  constant in the test or a data file next to it).
- Shared helpers belong in `test/support/` (T2); moving any is for merge
  on touch, not this story.

**Handoff (developer)**

Built on 2026-12-05, on `5bc44b9`. Test only: nothing in `app/lib/`
changes, no file moves, no package (the scan uses `analyzer` and `path`,
both already dev dependencies).

*What changed*

- **The scan** (`test/support/test_import_scan.dart`, the `analyzer`
  package's parser, as `late_answer_scan.dart` and `surface_scan.dart`
  do). It reads every Dart file under `test/` (`.g.dart` aside) and
  collects each `import`, `export` and `part`, with the URIs of a
  configured import (`if (dart.library.io) '…'`). Each URI is resolved to
  a path under `app/`: a relative one against the file's folder,
  `package:wildlife_plan_tracker/…` against `lib/` (so a
  `package:wildlife_plan_tracker/../test/…` path reaches `test/`; none
  exists today). `dart:` and other packages are never test files.
- **What counts.** An import is the pair `importer -> target` where the
  target's name ends `_test.dart`; two directives naming the same file
  (`show …` and `as …`, 3 files do it) are one entry, so a second
  directive to an already-listed file isn't a new entry.
  - **Support files** (`test/support/*.dart`) aren't test files, and
    importing one is fine.
  - **A `_test.dart` file in `test/support/`** (none exists) is a test
    file: `flutter test` and the shards run it, and importing it compiles
    its tests into the importer. Importing it fails like any other.
  - **Importers** are every Dart file under `test/`, support files too:
    a helper that imports a test file brings its tests along. One does
    today, `test/support/system_bar_checks.dart ->
    test/features/plan/plan_edit_qa_test.dart`, so it is on the list.
- **The allow-list** (`test/test_imports_allowed.txt`): a 6-line `#`
  header (what it is, the regenerate command), then one
  `importer -> target` per line, sorted by plain string order, each once.
  **383 entries** at `5bc44b9`, from 185 files (184 test files and the
  one support file) to 88 test files; 386 directives, because 3 files
  import one file twice. At `bd3845c` the same rule gives 395 entries
  from 189 files (399 directives); the review's 391 from 187 files was
  counted another way. From `bd3845c` to `5bc44b9`, 18 entries went
  (S05-18's merge of the two D04-14 and D04-17 retest round files, and
  S05-19's of `kept_after_discard_forms_test.dart`,
  `entry_form_kept_after_discard_test.dart`,
  `s04_35_discard_throws_round31_qa_test.dart` and
  `shape_edit_discard_throws_test.dart`) and 6 came: 5 from
  `late_answers_qa_test.dart` (the merged file) and 1 from QA's
  `property_form_suggestions_round32_qa_test.dart`.
- **The test** (`test/test_imports_test.dart`, at `test/`'s top, named for
  what it tests: the test tree's imports; 11 tests):
  - AC1: a source importing `../map/add_point_test.dart` not on the list
    gives one problem naming both files; the same pair on the list passes;
    a climbing relative path, `./`, `package:…/../test/`, a configured
    import, an export, a part and a second prefixed import are each found
    (the last once); support files, app code, `dart:` and packages aren't;
    a `_test.dart` in `test/support/` is; a support file importing a test
    file is held to the list; and every import in today's tree is on it.
  - AC2: an entry no longer imported fails, naming it ("no longer needed
    … the list only shrinks"); a list out of order or with an entry twice
    fails; the file's format round-trips; and the file is exactly today's
    imports (nothing missing, nothing stale, sorted, header as written).

*How to verify*

- Check, from `app/`: `flutter test test/test_imports_test.dart`.
- **Regenerate**, from `app/`: `dart run
  test/support/test_import_scan.dart --write` (rewrites the list from
  the tree, prints the count to stderr); without `--write` it prints
  today's imports, one per line. Regenerating can grow the list, so use it
  only to record imports another branch added before this scan landed
  (the D05-1 and S05-24 work running beside this story), and say so.
- **Probes** (each alone, then restored with `git checkout`): an
  `import 'features/map/add_point_test.dart';` added to
  `test/app_test.dart` failed AC1's tree test and AC2's file test with
  "test/app_test.dart imports the test file
  test/features/map/add_point_test.dart, which is not on the allow-list
  …"; deleting `central_time_check_test.dart`'s import of
  `features/log/log_work_test.dart` failed AC2's file test with "The
  allow-list entry "test/central_time_check_test.dart ->
  test/features/log/log_work_test.dart" is no longer needed …".
- `flutter analyze`: no issues. The full run (T4), as the three shards
  (`dart run tool/test_shards.dart --shard k --of 3 --run`), two at a
  time, all passed: shard 1, 222 files, 2,654 passed and 5 skipped,
  22.2 min; shard 2, 222 files, 2,630 passed and 7 skipped, 20.0 min
  (this story's test is in it); shard 3, 222 files, 3,120 passed and 2
  skipped, 16.8 min. 8,404 passed and 14 skipped in 666 files.

*Assumed or deferred*

- The list is pairs of files, not directives: a later directive naming a
  file already on the list passes. It adds no new test-to-test
  dependency, so the list still only shrinks in what it allows.
- The scan doesn't check that `test/support/` holds no `_test.dart`
  file; it only treats one as a test file when imported.

**QA (round 2, 2026-12-05, on `2146642`)**

Done. AC1 and AC2 pass (`docs/qa/sprint-05-report.md`, "Round 2"). The
scan run alone on a copy of `test/` at `2146642` finds 383 imports (185
importers, 88 targets), and `--write` writes a file identical to the
committed list, which hasn't changed since `17dabb8`: D05-1's and
S05-24's tests added no import of a test file. Imports, exports, parts
and configured imports are found; a `_test.dart` file in `test/support/`
counts as a test file; an entry no longer needed fails. QA added 3 tests
in `app/test/test_imports_qa_test.dart`: the scan on a tree on disk, the
scan script and `--write` run as a process, and a cap at the first 383
entries, so a regenerated list that grew fails (the number may only be
lowered).

### S05-1 Schema v5: where features and the boundary were

Status: Done (QA Sprint 5 round 3; upgrading v0.4.0's real database is a phone check for the release)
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

**Handoff (developer)**

Built on 2026-12-05, on `17dabb8`. No screen, no form and no package
changes; nothing a user sees changes.

*What changed*

- **Schema 5** (`core/data/database.dart`): the two tables, `schemaVersion`
  5 and `_from4To5` in `stepByStep`, inside the one upgrade transaction
  with the foreign key check before commit.
  - `core/data/tables/map_feature_placements.dart` and
    `property_boundaries.dart`: the common columns, `property_id` (and
    `map_feature_id`) TEXT NOT NULL with foreign keys, `effective_from` and
    the shape TEXT NULL with no converter; two CHECKs each (the date
    pattern `log_entries` uses; `json_valid`), none joining the two
    columns; indexes `map_feature_placements_property`,
    `map_feature_placements_feature`, `property_boundaries_property`; no
    UNIQUE.
  - `_from4To5` creates them, then inserts one placement per
    `map_features` row (deleted ones too) and one boundary row per
    `properties` row with a boundary (deleted ones too), with
    `firstPlacementId` / `firstBoundaryId`, the parent's stamps and
    `deleted_at` copied as stored, no date and the shape text copied
    unread. SQL only, no table rebuilt, no existing value changed.
  - Generated: `drift_schemas/app_database/drift_schema_v5.json`,
    `database.steps.dart` (`Schema5`, `from4To5`), `database.g.dart`,
    `test/drift/app_database/generated/schema.dart` and `schema_v5.dart`
    (`build_runner` and `dart run drift_dev make-migrations`; run again at
    the end, they change nothing).
- **Ids** (`core/domain/ids.dart`): `firstPlacementId(featureId)` and
  `firstBoundaryId(propertyId)`, the UUID v5 of the table name and the id.
- **The registry** (`write/table_registry.dart`): the two tables as design
  6.2's table (set once: `property_id`, `map_feature_id`; shared, no
  groups, history kept: `effective_from` and the shape);
  `map_features.geometry` and `properties.boundary` derived, and their
  `historyColumns` gone. `rules` hold design 6.2's three rules, the ids'
  rule, the placements' `deleted_at` rule and how each derived copy is
  worked out.
- **The domain value** (`core/domain/map/placement.dart`, pure):
  `Placement` (id, `effectiveFrom` as a date-only UTC day or null,
  `unreadableDate`, `shapeText` as stored, `geometry`, `unreadableReason`,
  `createdAt`; `hasShape`, `isNotThere`, `isFromTheBeginning`,
  `saysNothing`), `Placement.read` (never throws) and `readWorkDate`. One
  type for a placement and a boundary row, so S05-2's rules take either.
  `MapFeatureInfo` gains `placements` (an optional constructor argument;
  the default is one placement from the beginning holding `geometry`,
  with `firstPlacementId(id)`), so every existing caller compiles
  unchanged.
- **`MapFeatureRepository`**:
  - `addPlaced(propertyId, fields, {since, takenDown})` writes the feature,
    its first placement (derived id, from `since`) and, with `takenDown`,
    a "not there" row (UUID v4), in one transaction, then
    `deriveGeometry`. It refuses a date with a time of day, a date after
    today, and `takenDown` not after `since` (`ArgumentError`, today's
    error type; the words are placeholders for S05-13). `add(propertyId,
    fields)` keeps its signature and calls it with no dates: five test
    fakes override `add`, so a new named parameter would have broken them.
  - `deriveGeometry(featureId)`: the one function for
    `map_features.geometry`, through `setDerived`: the shape of the latest
    live placement that has one, in the order `effective_from` (NULL
    first), `created_at`, `id`; with none it writes nothing (NOT NULL: the
    last shape stays).
  - `update` / `setGeometry` (AC9) write a new shape to the latest live
    placement with a shape, then derive. A feature with no live placement
    (written before them, as many tests' raw rows are) first gets its
    first placement holding its stored shape (written, or restored), then
    the new one, so the earlier shape is still kept in `changes`.
  - `softDelete` (AC6) gives every live placement the feature's stamp, so
    the same `deleted_at`, in one transaction; `FeatureService.softDelete`
    calls it, as before.
  - Reads (AC8): `getFeature`, `watchFeature` and `watchForProperty` join
    the live placements (`livePlacementsJoin`, `livePlacementsOrder`,
    `storedFeatures`, public for other repositories) and hand each feature
    out with them in date order; a row with no date and no shape is left
    out. `StoredMapFeature` gains `placements`. The streams emit again when
    a placement changes. `EntryFeatureRepository.watchFeaturesForEntry`
    hands out its features the same way.
- **`PropertyRepository`**:
  - `setBoundary` (AC7, AC9) writes the outline to the latest live boundary
    row; with none, to the first row (`firstBoundaryId`): restored with the
    new outline when it was deleted (its date kept), else inserted from the
    beginning. A property whose `boundary` was written before its rows
    gets the first row holding that outline first, as for features.
  - `clearBoundary` soft-deletes every live boundary row with one stamp.
  - `deriveBoundary(propertyId)`: the one function for
    `properties.boundary`, through `setDerived`: the latest live row's
    outline, null included; null with no row; a row that says nothing is
    skipped.
  - `getBoundaryRows` / `watchBoundaryRows` hand out the live rows as
    `Placement`s, read tolerantly (an outline that isn't an area is listed
    with its reason, as `readBoundary` reads one).
- `mappers.dart`: `MapFeature.toInfo({placements})`,
  `MapFeaturePlacement.toPlacement()`, `PropertyBoundary.toPlacement()`.

*Files*

- New: `app/lib/core/data/tables/map_feature_placements.dart`,
  `app/lib/core/data/tables/property_boundaries.dart`,
  `app/lib/core/domain/map/placement.dart`,
  `app/drift_schemas/app_database/drift_schema_v5.json`,
  `app/test/drift/app_database/generated/schema_v5.dart`.
- Changed: `app/lib/core/data/database.dart`, `database.g.dart`,
  `database.steps.dart`, `mappers.dart`, `feature_service.dart` (its doc),
  `repositories/map_feature_repository.dart`,
  `repositories/property_repository.dart`,
  `repositories/entry_feature_repository.dart`,
  `write/table_registry.dart`, `app/lib/core/domain/ids.dart`,
  `app/lib/core/domain/map/map_feature.dart`,
  `app/test/drift/app_database/generated/schema.dart`.

*Tests* (60 new)

- `test/drift/app_database/migration_v4_to_v5_test.dart` (8): AC1 (a fresh
  and an upgraded file: columns, foreign keys, the two CHECKs and only
  those, indexes, no UNIQUE; what the CHECKs refuse and allow; the
  upgraded schema equals a fresh one), AC2 (the generated versions, the
  rows value by value with drift's verifier for 4 to 5, no existing row
  changed, two copies give the same rows), AC3 (a v0.4.0 backup restored:
  every old row as it was, and the repositories hand out the same
  features, shapes and boundary, each from the beginning).
- `test/core/data/write/table_registry_test.dart` (5, group "S05-1 AC1").
- `test/core/data/write/derived_shapes_scan_test.dart` (2): AC5, on the
  analyzer's resolved code, with a probe file of 11 ways to write the
  columns and 9 that don't.
- `test/core/data/map_feature_repository_test.dart` (20, group "S05-1:
  placements"): AC4, AC6, AC8, AC9.
- `test/core/data/feature_service_test.dart` (2, new file for
  `FeatureService`): AC6.
- `test/core/data/property_boundary_test.dart` (12, group "S05-1: boundary
  rows"): AC4, AC7, AC8, AC9.
- `test/core/domain/map/placement_test.dart` (11): AC8's reading and
  `MapFeatureInfo`'s default.

Existing tests changed, each with a note dated 2026-12-05:

- The version pins, 4 to 5 (and a "newer" backup from 5 to 6), as S04-2
  did: `migration_test`, `migration_qa_test`, `migration_recheck_qa_test`
  (its count of statements drift ignores goes from 9 to 10: one more
  `user_version` write), `migration_v3_to_v4_test` (its shape check
  takes the file's version: 4 when drift's verifier upgraded only to 4),
  `migration_v3_to_v4_qa_test` (the index and table lists gain version
  5's; the v4 dump is compared with today's schema apart from version 5's
  objects), `schema_v2_test`, `schema_v3_test`, `database_test` (19
  tables), `backup_restore_qa_test`, `backup_schema_v3_test`,
  `backup_hostile_zip_qa_test`, `backup_restore_recovery_test`,
  `backup_service_test`, `backup_map_icons_test`.
- The registry and wire names: `table_registry_test` (the derived list,
  `map_feature_id` set once, the history columns), `registry_v3_test`
  (geometry and boundary derived; their history on the new rows),
  `wire_names_test` (the new names), `row_writer_test` (16 tables, a row
  in each new one).
- AC9's exception, a `changes` row for the two columns, now on the new
  rows: `map_history_round7_qa_test` (2 tests), `map_feature_repository_test`
  (S03-7 AC17), `property_boundary_test` (S03-7 AC17),
  `entry_service_test` (S03-10 AC5), `features/map/draw_shapes_test`
  (S03-11 AC6), `features/map/draw_shapes_round12a_qa_test` (QA S03-11
  AC6), `features/map/feature_sheet_round11a_qa_test` (QA S03-10 AC5).

*Readings, for QA and the analyst*

1. **Stamps (beyond AC9's exception).** A shape change now stamps the
   placement or boundary row, not the feature or the property: their
   column is derived and `setDerived` never stamps (D7, D36). Three
   existing tests pinned the old stamp and were changed with the same
   dated note: `property_boundary_test` "S03-7 AC6 … updatedAt is
   stamped", and the two QA tests above that expected the feature's
   `updatedAt` to move after "Move" / "Edit shape". If the parent should
   be stamped too, that is a new rule for the write path, not this
   story's.
2. **The boundary's history.** Changing an outline writes one `changes`
   row on its boundary row, as before. Drawing the first outline (an
   insert) and clearing it (a soft delete) no longer write one: the row's
   `created_at` and `deleted_at` record them, and a cleared row keeps its
   text, so nothing is lost (M10). The registry keeps history for the
   date and the shape only, as design 6.2's table says; adding
   `deleted_at` to the two tables' `historyColumns` would record the
   deletions, if the owner wants them in the history.
3. **AC5's one other write.** `map_features.geometry` is NOT NULL, so
   `addPlaced`'s insert of the feature row gives it the first placement's
   shape, in the transaction that then runs `deriveGeometry`. The scan
   allows exactly that insert besides the two derive functions; any other
   write, including `setDerived` from another function, fails it.
4. **A live feature with no live placement** (only from raw rows: many
   widget tests' helpers insert `map_features` with SQL, and so could
   another phone) is handed out with an empty `placements` list, as AC8
   says. S05-2 and S05-3 should decide what such a feature shows; reading
   it as one placement from the beginning (the `MapFeatureInfo` default)
   keeps those tests' maps as they are. A move of it already works:
   `setGeometry` makes its first placement (above).
5. **For S05-2 (reading by date).** The order the derive functions use is
   `effective_from` text (NULL first), then `created_at`, then id. S05-2's
   order must be the same, or `map_features.geometry` and today's map can
   disagree; `Placement.createdAt` and `id` are there for it. A row whose
   date isn't a real date has `effectiveFrom` null and `unreadableDate`
   set (`isFromTheBeginning` is false); SQL sorts it by its text among the
   dated rows, and S05-2 decides how to read it.
6. **For S05-9 (the writes).** Nothing blocks it: the tables, the
   registry, `firstPlacementId`, `deriveGeometry` and `deriveBoundary`
   (public, to run after each write in its transaction) are in place.
   `addPlaced`'s date checks are minimal; S05-13's validations and words,
   and S05-21's `WriteRefused`, replace them.
7. Probed: each rule was broken on purpose and its tests failed, then the
   file was put back: a migration id made with `newId()` (3 tests in
   `migration_v4_to_v5_test`), `deriveGeometry` taking the first shape
   (6), `deriveBoundary` skipping a null row (1), a `boundary:` write in
   `clearMapPoint` (the scan), no placement cascade on delete (2), and the
   boundary's first row written again instead of restored (1).

*How to verify*

From `app/`: `flutter analyze` (no issues), then the shards (T4), at most
two at a time. On `17dabb8` plus this change:
`dart run tool/test_shards.dart --shard 1 --of 3 --run` (224 files: 3,097
passed, 2 skipped, 15 min 37 s), `--shard 2` (223 files: 2,773 passed, 8
skipped, 13 min 11 s), `--shard 3` (223 files: 2,598 passed, 4 skipped,
10 min 3 s): 8,468 passed, 14 skipped, none failed. No criterion is
`[manual]`. On a phone, a v0.4.0 install upgrades and its map, its
features' sheets and the boundary read as before.

**QA (round 3, 2026-12-05, on `fcbc308`)**

Done. AC1 to AC9 pass (`docs/qa/sprint-05-report.md`, "Round 3"); no
defects. QA added 17 tests: `app/test/drift/app_database/migration_v4_to_v5_qa_test.dart`
(odd version 4 data copied unread, ids checked against UUID v5s worked
out apart from `ids.dart`, an empty shape can't exist at schema 4, the
app's writes on an upgraded file, 2,000 features upgraded in under half a
second), and `group('QA S05-1 (round 3): …')` in
`map_feature_repository_test.dart`, `property_boundary_test.dart` and
`entry_feature_repository_test.dart`. Readings 1 and 2: nothing in `lib/`
reads a feature's or a property's `updated_at`, and nothing but tests
reads `changes`, so neither loses anything a user saw; neither needs the
owner (observations 12 and 13). Observations 14 to 20 are notes for
S05-2, S05-3, S05-9, S05-13 and the sync design pass, chiefly: S05-2 must
read a live feature's empty placement list itself (observation 16), and
order dates that aren't dates as the derive functions do (17).
Phone check for the release: upgrade v0.4.0's real database (the
report's steps).

### S05-2 Places over time: reading the map for a date or a year

Status: Done (QA Sprint 5 round 4)
Traces: MAP-9, MAP-17, MAP-18 (proposed, Q205), D2, D16, D37, O38, O49 (questions 3 and 4); design 6.3 ("Reading", "Show", "The filter's new key"), 6.4; H4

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
   default; written to the filter's text as `onlyWithWork`, a JSON
   boolean, every time, after the four existing keys; only `false` reads
   as off, and a missing key or any other value reads as on, and reading
   never throws (S03-6 AC12); the four existing keys keep their names,
   value types and meaning (D6): v0.4.0's text for a filter, written in
   the test as a literal
   (`{"hiddenActivities":["census"],"hideNoActivity":true,"hiddenTypes":["gate"],"year":2026}`),
   reads as the same filter with the switch on, and the new text for that
   filter, with `onlyWithWork` taken out, has the same four keys and
   values; equality and the default filter take it into account;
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
- `onlyWithWork` is a stored name, permanent from v0.5.0 (D6; design
  6.3, "The filter's new key"). The draft's "an older build ignores it"
  isn't a criterion: no test can run v0.4.0's `fromJson` once this story
  changes it, and the filter is kept per phone (`local_settings`), never
  synced, so AC9 checks v0.4.0's text as a literal instead (design 13,
  finding 8).
- The fourth row of 6.3's table (a year, there that year, no work logged
  in it: the switch goes off and the year stays) changes what S04-31 and
  S04-38 built for the screen; that change lands in S05-3, which moves the
  callers. O38's words still hold: "Show" keeps the year unless the year
  is what hides the feature.

**Handoff (developer, 2026-12-05)**

Built with S05-13, on `0b1678f`, then moved onto S05-1's pure value: its
`app/lib/core/domain/map/placement.dart` and `placement_test.dart` are
copied in from `fcbc308` unchanged (they are S05-1's; the test loads only
with S05-1's `map_feature.dart` and `ids.dart`, at merge). Pure Dart, no
screen; every criterion has a unit test.

- **What changed:**
  - `app/lib/core/domain/map/placements.dart` (new): `PlaceHistory` reads
    a feature's or the boundary's live `Placement`s (AC1, AC6, AC7):
    `rows` that count, `replaced`, `places`, `placeWithId`, and the three
    readers `today`, `onDate(date)`, `inYear(year)`, with
    `shownIn(MapShown)`. Each gives a `Place`, the place shown (AC5):
    `id`, `firstDay`, `lastDay` (null: until today), `isFirst`,
    `hasNext`, `next`, `followedByNotThere`, `removedOn`,
    `followedOnlyByNotThere`, `isDrawn` (false for a shape this version
    can't read), `dateUnreadable`. `placesShown(items, historyOf:, view:)`
    resolves a list (AC5). Also `comparePlacements`, `dateKey`,
    `placementDay`, `calendarDate`, `addDays`, `workDateText`.
  - **The order is S05-1's `livePlacementsOrder`:** the stored date as
    text, null first, then `createdAt` (none first), then the id; rows
    with one stored date: the last counts, the others are replaced. So
    today's place is always the row `map_features.geometry` is derived
    from.
  - **A stored date that isn't a real date** (`unreadableDate`) sorts by
    its text, as SQL does, and holds from the last real day whose text
    isn't after it (`2026-02-30` from Feb 28, 2026; `2026-13-01` from Dec
    31, 2026). A real date sorts before it exactly when it is before
    that day, so order and days agree; a real row on that same day sorts
    first and then holds no day (`holdsNoDay`; the year's map skips it).
    Text that isn't a date's shape (no CHECK lets it in) holds from the
    previous row's day. Never throws.
  - **No live placement:** `PlaceHistory(rows, whenEmpty: …)` reads an
    empty list (or only rows that say nothing) as the placement given.
    S05-3 passes the feature's default, one from the beginning holding
    its `geometry` (as `MapFeatureInfo.placements` builds it, with
    `firstPlacementId`), so a feature inserted without placements, as
    many widget tests do, stays on the map. The boundary passes none: no
    row is no boundary.
  - `app/lib/core/domain/map/map_shown.dart`: S05-18's `MapShown` gains
    `MapShown.year(int)` (`YearMap`) and `MapShown.on(DateTime)`
    (`MapOnDate`, keeping the calendar date), each with its own `==`, so
    every reader names its view (D37). `MapShown.today` is unchanged and
    the property map's `shownView` still returns it; S05-3 and S05-12
    show the year and the date.
  - `app/lib/core/domain/map/map_filter.dart`: `onlyWithWork` (AC9, on by
    default; `withOnlyWithWork`; written after the four keys; only
    `false` reads as off; in `==`, `hashCode` and `isDefault`;
    `hidesByYear` is false when it is off; every `with…` keeps it), and
    `showingOverTime(feature, thereInYear:, onTodaysMap:,
    lastYearThere:, workYears:)` beside `showing` (AC8; no screen calls
    it until S05-3).
- **Tests** (one file per unit, T1; only `test/support/` imported, T2):
  `test/core/domain/map/placements_test.dart` (new: AC1 to AC7, AC10,
  S05-1's order, the unreadable date, the empty list),
  `map_shown_test.dart` (new), `map_filter_test.dart` (AC8 and AC9
  groups added); shared rows in `test/support/placement_helpers.dart`.
- **Tests that pin the filter's text change** (AC9), each with a dated
  note: `test/core/domain/map/map_filter_test.dart` (S03-6 AC12's enum
  order), `map_filter_show_year_round10_qa_test.dart` (QA S04-38's JSON
  names), `test/core/data/map_filter_store_test.dart` (S04-31 AC4),
  `map_filter_store_show_year_test.dart` (two S04-38 AC3 tests) and
  `test/features/map/show_hidden_feature_round6_qa_test.dart` (QA
  S04-31 AC4): each expected text gains `,"onlyWithWork":true`.
- **Probes** (21 in all, S05-2's and S05-13's, each run against the six
  test files, then restored): the earlier-created row of one date
  counting, `createdAt` compared backward, the year's map taking the
  first place that held, a move holding from the day after, rows that
  say nothing kept, no default for an empty list, an unreadable day past
  a month's end read as the next month, `isFirst` counting "not there",
  the maps' last-year rule, "No longer there"'s first year and past-year
  limit, "It moved later"'s writes and limits, the plain case without
  the day added, `onlyWithWork` read as off when missing, `hidesByYear`,
  `==` without the switch, both "Show" switch rules, the equal-date
  advice and "Taken down on" equal to "since". Each made a test fail.
- **For QA:** `MapFilter.isDefault` now also needs the switch on, and
  the S04-38 tests that pin "Any year" for a year with no work still
  pass: `showing` is unchanged, as AC8 asks ("no screen calls it until
  S05-3").

*Runs* (S05-2 and S05-13 together, on the final tree, 2026-12-05 and 06;
the committed shards, two at a time, T4)

- `flutter analyze`: no issues in this batch's files. It reports 5
  errors, all in S05-1's `test/core/domain/map/placement_test.dart`,
  which uses S05-1's `MapFeatureInfo.placements` and `firstPlacementId`
  (`map_feature.dart`, `ids.dart`, not in this tree); they go at merge.
- `dart format`: no change. `build_runner`: no generated code touched.
- Shard 1 of 3 (225 files): 2,965 passed, 3 skipped, 26m19s.
- Shard 2 of 3 (225 files): 2,659 passed, 7 skipped, 21m26s.
- Shard 3 of 3 (225 files): 2,964 passed, 2 skipped, 1 failed, 14m03s.
  The failure is `placement_test.dart` not loading, as above.
- In all: 8,588 passed, 12 skipped. The formatting test and S05-23's
  test-import scan pass.

**QA (round 4, 2026-12-06, on `d49734d`)**

Done. AC1 to AC10 pass (`docs/qa/sprint-05-report.md`, "Round 4"); no
defects.

- **The order.** S05-2's order equals S05-1's SQL order. The derived
  copies agree with today's place for 60 seeded features and 40 sets of
  boundary rows, written as stored, with:
  - dates that aren't real dates (`2026-02-30`, `2025-13-01`,
    `9999-99-99`);
  - ties on the date, on `created_at` and on the id.
- **Two notes on the order.** Non-date text can't reach the reader: the
  CHECK refuses it. Only rows the app never writes order differently
  (observation 26).
- **The readers.** They match a literal reading of the rows on every day
  from 2019 to 2026 in 400 seeded histories, and a year's map is where
  the feature stood on its last day there (O49).
- **QA's tests.** QA added `placements_qa_test.dart` and groups in
  `map_filter_test.dart`, `map_shown_test.dart`, `asked_test.dart`,
  `map_feature_repository_test.dart` and `property_boundary_test.dart`.
- **For S05-3, S05-7 and S05-12** (observations 25, 28 and 30):
  - the default for a feature handed out with no rows, deleted ones
    included;
  - "Any year" with the switch off isn't `isDefault`;
  - "where it last stood" should come from `PlaceHistory`, not
    `geometry`.

### S05-13 What a change may do: the answers, their dates, validations and advice

Status: Done (QA Sprint 5 round 4)
Traces: MAP-15 to MAP-18 (proposed, Q205), NFR-15 (changed wording proposed), D11, D35, D38, D40 (proposed; the dates shown, Q204), O18, O49 (questions 1 and 2), O50; Q201, Q202, Q203; design 6.3 ("What a change may do", "Validations", "Advice"), 6.11; H8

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
   year or the first day allowed, if later); "It's back" (in any view, the
   place shown is followed by "not there" and nothing else; after the
   "not there" date, up to today, today by default); a past year's "Add" (Q203:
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
   line that says why, one of the five in "Texts and labels" (for example
   "Feeder 4 moved on Mar 3, 2024, so it was still there after 2023."),
   with "changed" for "moved" for a line or an area, and the closing line
   "To change that, use "Where it's been"." once after them. [unit]
4. Given today's view, when the place shown began today or the feature was
   added today (passed in as a local date, D2), then a change of place is
   a fix and no question is asked (the plain case, O49). [unit]
5. Given an answer and its date, then one function gives the dates it will
   change (first and last day), whether today's map is among them, and
   which years' maps change (the years for which the year's map rule
   would draw the changed place: for a place from Jun 14, 2022 to Mar 2,
   2024, 2022 and 2023, not 2024); and given an "apply" function that
   applies the answer to the rows, then over generated histories (1 to 5
   places, random past years, no two places with one date) the place
   changes on exactly the days named, checked day by day, and the year's
   map shows the result. [unit]
6. Given the validations of 6.3, then each is a function with its message
   ("Texts and labels", design 6.11), called by the forms and the
   repositories alike (D11): a date is a real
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
   at the new place; a "Change date" in "Where it's been", or an "On the
   property since", that passes or equals another place's date; a past
   year's "Add" whose dates keep the feature off the year shown. Each
   gives its text in "Texts and labels". [unit]
8. Given the box's sentences in "Texts and labels", then one function
   builds "This changes ⟨what⟩ ⟨when⟩." (and the message "Fixed ⟨what⟩
   ⟨when⟩.") from the answer, its dates and the feature's name, for a
   point, a line or an area, and the boundary, in each of 6.11's four
   cases (both dates; a first day until today, with "Today's map changes
   too."; from the beginning to a last day; the only place); and one
   function builds the maps-that-change line in its six forms. [unit]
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
- *Note added on 2026-12-06 by the triage of QA observation 33:* AC1's
  "Fix position / Fix the outline (always)" is for a place with a shape
  this version can read, as design 6.1's "Where it's been" has it ("A
  "Removed" row has no shape, so it has nothing to show or fix"); every
  place a view draws has one. S05-25 AC2 makes `offerFix` say so and the
  writes refuse the rest. AC1 and its tests are otherwise unchanged.

**Handoff (developer, 2026-12-05)**

Built with S05-2, on `0b1678f` plus S05-1's `placement.dart` (from
`fcbc308`). Pure Dart, no screen; every criterion has a unit test, and
the key rules were probed (S05-2's handoff, "Probes").

- **What changed:** three new files in `app/lib/core/domain/map/`:
  - `placement_changes.dart`: `PlaceAnswer` (`moved`, `fix`,
    `movedLater`, `notThereYet`, `noLongerThere`, `back`; the boundary's
    answers are the same values), `PlaceQuestion` (the place shown, the
    view as a `MapShown`, today, and the day the feature was added),
    one function per question (`offerMoved`, `offerFix`,
    `offerMovedLater`, `offerNotThereYet`, `offerNoLongerThere`,
    `offerBack`, and `offerFor`), giving `Offered` (default date and
    `DateLimits`) or `NotOffered` (with a `WhyNotOffered` when 6.11 has a
    line); `changeIsPlainFix` (AC4); a past year's "Add"
    (`offerPastYearAdd`, `PastYearAdd`) and the boundary's "Add to the
    2023 map?" (`offerYearAdd`, `YearAdd`); the dates a change alters
    (`changedDates`, `yearAddDates`, `addedDates`, giving `ChangedDates`
    with `MapYears`); and the rows it leaves (`applyAnswer`,
    `applyYearAdd`, `addedPlacements`), for S05-9's writes.
  - `placement_checks.dart`: the validations and their messages (AC6:
    `workDateProblem`, `futureDateProblem` with the entry form's
    `futureDateMessage`, `answerDateProblem`, `whenThereProblems`,
    `placementShapeProblem`, `removePlacementProblem`,
    `dateOutsideLimitsMessage`) and the advice (AC7:
    `entryNotThereAdvice`, `entriesOtherSideAdvice`,
    `entriesFollowAdvice`, `dateOrderAdvice`, `addOffYearAdvice`, with
    the counts from `entriesOtherSide` and `entriesInDates`). Each advice
    is an `Advice.note`.
  - `placement_texts.dart`: `changesSentence`, `fixedMessage`,
    `changeWhat`, `changeWhen` (AC8, with `FeatureSubject` and
    `BoundarySubject`), `mapsThatChangeLine` (AC8) and
    `whyNotOfferedLine`, `whyNotOfferedLines` (AC3, the closing line
    once).
- **Tests** (`app/test/core/domain/map/`, one file per unit, T1; they
  import only `test/support/`, T2): `placement_changes_test.dart` (AC1,
  AC2, AC4, AC5), `placement_checks_test.dart` (AC6, AC7, AC9),
  `placement_texts_test.dart` (AC3, AC8). AC5's property test is seeded
  (`20261205`): 500 histories of 1 to 5 places on distinct dates (Jan 1
  and Dec 31 often), four "todays" (Feb 29, 2024 among them), and on
  each of today's map, the current year, two past years and a date,
  every offered answer applied at both limits, its default and a random
  day: about 11,000 changes, every answer over 100 times, plus the
  boundary's "Add" on years with none and 500 past-year "Add"s. Each is
  checked day by day from 2010 to today (the place differs on exactly
  the days named, and is the answer's result on them), for today's map,
  and year by year (a year's map differs exactly in the years named);
  the year shown then shows the result. It runs in about 8 s. The
  design's other check is kept: the place a past year shows runs past
  the year or is followed by "not there" (or ends on Dec 31, below).
- **Readings, for the analyst and QA:**
  1. *"No longer there"'s limits on a past year* start at Jan 1 of the
     year (or the day after the place began, if later), as 6.1 says,
     not at "after the place's own date" (6.3's table): a 2021 date on
     the 2023 map would make "Earlier maps keep it" false.
  2. *Maps that change: today's map alone.* "No longer there" (or "No
     boundary from") dated after Jan 1 of this year keeps the feature on
     this year's map, so only today's map changes. 6.11's six forms have
     none for that; it reads "Maps that change: today's." (a seventh
     form, flagged). A year's map "changes" when it draws another
     placement or shape, or none; a mid-year "No longer there" leaves
     that year's map drawing the same place (its sheet then says
     "Removed").
  3. *A move on Jan 1 after the year shown.* The place shown then ends
     on Dec 31: it neither runs past the year nor is followed by "not
     there" (the design's check didn't generate it). Only "Fix position"
     is offered, and no line is given: "removed on …" and "still there
     after 2023" would both be false, and 6.11 has no line for it.
  4. *Passing another place's date later.* 6.11 gives only "That is
     before the place from …". A date moved later past another (S05-5's
     "On the property since" past a later move) reads "That is after the
     place from Mar 3, 2024, so the order of places changes."; the place
     named is the nearest one passed.
  5. *Singular advice.* 6.11 gives only plurals for "… name Feeder 4.
     They keep it."; one entry reads "1 entry after Jan 1, 2025 names
     Feeder 4. The entry keeps it."
  6. *"Delete" and "Remove it from every year"* are always offered and
     have no dates (D38), so no function gives them; S05-5 and S05-8 show
     them as they are.
  7. *Not-offered lines on a date or on today's map.* Only "already marked
     removed" is given there; "moved on …, so it was still there after
     2023" names a year, so it is given on a past year only.
  8. Each advice is `Advice.note` (the info icon and the text): the
     texts say what the app keeps, and no source applies.
- **Deferred:** the screens (S05-4 to S05-14) and the writes (S05-9).
- **Runs:** S05-2's handoff, "Runs" (one run for both stories).

**QA (round 4, 2026-12-06, on `d49734d`)**

Done. AC1 to AC9 pass (`docs/qa/sprint-05-report.md`, "Round 4"); no
defects.

- **AC5's property test** passes with five other seeds over 7,500
  histories.
- **QA's independent day-by-day and year-by-year check.** It reads the
  rows without `PlaceHistory`, over 300 more histories, with every offer
  compared to design 6.3's table. The days that change are exactly those
  `changedDates` names. Today's map changes exactly when it says so, and
  the maps line names exactly the years whose map changed.
- **QA's tests.** QA added `placement_changes_qa_test.dart`,
  `placement_checks_qa_test.dart` and `placement_texts_qa_test.dart`,
  with the texts checked word for word.
- **Readings 1, 3 and 6 to 8:** agreed.
- **Readings 2, 4 and 5** add texts the design doesn't give. They are
  observations 21 to 23 for the analyst, and QA agrees with each.
- **Reading 3's missing line** is observation 24.
- **For the analyst before S05-9 and S05-14** (observations 27 and 29):
  - with two rows on one date, "It wasn't there yet" lets the replaced
    row count again, which goes against D40;
  - S05-14's fixed "It comes off the 2023 map …" line is true only for
    Jan 1.

### S05-21 Write refusals: the type, and one rule in every screen

Status: Done (QA Sprint 5 round 8)
Traces: NFR-15, NFR-4, D45 (proposed, Q214), D11, S04-34; v0.4.0 observations 100, 130; review R5, section 6

Plumbing; no message changes. A refused write is one type,
`WriteRefused`, an `Exception` that carries a reason (D45), so a screen
never reads the reason from an error's class and `ArgumentError` and
`StateError` can go back to meaning a caller's mistake. This story brings
the type, the two limit refusals and the five places with a rule of their
own; S05-9's new writes throw it from the start; the existing throw sites
convert before sync (review L2, "Out of scope").

**Acceptance criteria**

1. Given `WriteRefused`, then it is an `Exception` with a reason from a
   list that can grow (`invalid`, `gone`, `changed`, `limit`), in
   `core/domain/write_refusal.dart`, and `isWriteRefusal` is unchanged, so
   nothing that shows a message today stops showing it. [unit]
2. Given the photo limit (`PhotoRepository.add`) and the document limit,
   when an add is over the limit, then `WriteRefused` with the reason
   `limit` is thrown, and the feature sheet's "Add photos" and the
   property's documents choose their over-limit message from the reason.
   Given a refusal that isn't the limit (a caption too long), then the
   message is the screen's "couldn't be added" message, not the limit's.
   [unit, widget]
3. Given `map_icons_screen.dart`'s `_save`, `place_on_map_screen.dart`'s
   `_save`, both writes in `map_point_row.dart` and
   `property_documents_section.dart`, then each uses the one rule: a
   refusal shows its message as today, and an `UnsupportedError` from the
   write surfaces, as S04-34 AC6 pins elsewhere.
   `property_documents_section.dart` then takes a `StateError` too (v0.4.0
   observation 130). [widget]
4. Given a scan of `features/` and `core/widgets/`, then no file tests an
   error's class to choose a message (for example `error is
   ArgumentError` in `feature_sheet.dart`'s `onPrepared`, as built); the
   scan, or a line in the write-path scan, fails when one does. [unit]

**Notes for the developer**

- **Files:** `core/domain/write_refusal.dart`, the photo and document
  limits' throws in `core/data/`, `features/map/map_icons_screen.dart`,
  `place_on_map_screen.dart`, `map_point_row.dart`,
  `features/properties/property_documents_section.dart`, and
  `feature_sheet.dart`'s `onPrepared` (after S05-18, which changes the same
  file; this story's change is only in `onPrepared`).
- It is thrown, never stored, so D6 doesn't apply.
- `isWriteRefusal` narrows to `Exception` only with review L2, before
  sync; until then a `StateError` inside a write still shows "couldn't be
  saved" (v0.4.0 observation 100 stays as triaged).
- With it, S05-9's AC2 to AC4 throw `WriteRefused` (their Q214 branch),
  and S05-10 AC10's behavior and message don't change. Each tool still
  shows its one message, whatever the reason (design 6.10).
- If S05-21 isn't built, observation 130 stays "No change": no
  `StateError` reaches `property_documents_section.dart` today (QA round
  31).

**Handoff (developer, 2026-12-06)**

Built on `d49734d`. D45 as accepted (O56). No message changes; every
criterion has a test, and each key rule was probed (below).

- **What changed (`app/lib/`):**
  - `core/domain/write_refusal.dart` (AC1): `WriteRefusalReason`
    (`invalid`, `gone`, `changed`, `limit`; an enum, so a reason is added
    by adding a value), `WriteRefused` (`implements Exception`; its
    `reason` and an optional `detail` for a developer, never shown), and
    `refusalReason(error)`, the reason of a `WriteRefused` or null for
    any other error. Screens read the reason through it, never through
    the class. `isWriteRefusal` and `writeSucceeded` are unchanged (doc
    comments only): a `WriteRefused` is an `Exception`, so it is a
    refusal everywhere one is shown today.
  - The limits (AC2): `PhotoRepository.addAll` (the AC's "add"; there is
    no `add`) and `DocumentRepository.addAttached` (the entry's 10 and
    the property's 100) throw `WriteRefused(WriteRefusalReason.limit)`,
    still before writing anything. Their other throws stay
    `ArgumentError`s (a caption too long, a wrong target, another
    property's file) until review L2.
  - `features/map/feature_sheet.dart`, only `onPrepared` (AC2): the
    over-limit message when `refusalReason(error) == limit`, else
    `photosNotAddedMessage` (S04-34 AC8's count rule unchanged).
  - `features/properties/property_documents_section.dart` (AC2, AC3):
    `isWriteRefusal` instead of its own `Exception`/`ArgumentError` rule
    (observation 130: a `StateError` now shows "The document couldn't be
    saved." and the files are discarded), and "A property can have up to
    100 documents." by the reason.
  - `features/map/map_icons_screen.dart` `_save`,
    `features/properties/place_on_map_screen.dart` `_save` and
    `features/properties/map_point_row.dart` (`_useMyLocation`'s write
    and `_remove`) (AC3): `on Object catch (error)` with `if
    (!isWriteRefusal(error)) rethrow;` first; the message, the state and
    the flow after a refusal are as before.
- **Tests** (filed by unit, T1; no new import of a test file, T2):
  - `test/core/domain/write_refusal_test.dart` (new, AC1): the type, the
    reasons, `refusalReason` for each error class, `isWriteRefusal` and
    `writeSucceeded` unchanged. QA's S04-34 tests stay in
    `write_refusal_round25_qa_test.dart` (the unit wasn't rewritten, so
    no merge on touch).
  - `test/core/data/photo_repository_test.dart`,
    `test/core/data/entry_documents_test.dart` (AC2, unit): over the
    limit is a `WriteRefused` with `limit` and writes nothing; a caption
    too long, or another property's document, is a refusal with no
    reason.
  - `test/features/map/failed_writes_map_test.dart` (AC2, widget): the
    repository's own limit (a service that fills the feature to 20
    meanwhile, then saves as the app does) shows the limit's message and
    stores nothing; a `WriteRefused` with `limit` does too; `invalid`
    and an `ArgumentError` (a caption too long) show "The photos
    couldn't be added. Try again.".
  - `test/features/properties/property_documents_test.dart` (AC2, AC3):
    the repository's own limit (the property filled to 100 meanwhile)
    and a `WriteRefused` with `limit` show the limit's message;
    `invalid`, an `ArgumentError`, a `StateError` and an `Exception`
    show "The document couldn't be saved."; each discards the file; an
    `UnsupportedError` surfaces with no message.
  - `test/features/map/map_icons_screen_test.dart` and
    `test/features/properties/map_point_test.dart` (AC3): each of the
    four other writes, refused with a `WriteRefused`, an `Exception` or
    an `ArgumentError` (and a `StateError` for the point), says its
    message as before and keeps what is stored; an `UnsupportedError`
    surfaces (caught with `runZonedGuarded`, as S04-34 AC6's QA test
    does) with no message. "Remove" of an address's point too.
  - `test/core/write_refusal_scan_test.dart` (new, AC4): the analyzer's
    parser over `lib/features/` and `lib/core/widgets/` (every `.dart`
    file but `.g.dart`) finds `is`, `is!` and `as` with an error's class,
    patterns (`StateError()`, `final FormatException e`,
    `UnsupportedError _`), a `catch` on an `Error` class and any
    `runtimeType` read. It reads names, not types: `Error`, `Exception`,
    or a name ending in `Error`, `Exception` or `Refused`, except
    Riverpod's `AsyncError`. A `catch` on an `Exception` class isn't
    flagged (a failed write, D45, or a type such as `PlanFileRefused` or
    `BackupException` whose throws convert with L2). Its tests put
    `feature_sheet.dart`'s `onPrepared` and
    `property_documents_section.dart` back as built, and a `catch` on
    `StateError` into `map_icons_screen.dart`, and see the scan fail.
  - `test/support/write_refusal_matchers.dart` (new): `refusedWith`
    and `throwsRefused(reason)`, for S05-9's tests too.
- **Existing tests changed** (each with a dated note naming S05-21 AC2):
  the limit's expectation goes from `ArgumentError` to
  `throwsRefused(WriteRefusalReason.limit)` in
  `photo_repository_test.dart` (S03-15 AC8, renamed from "throws an
  ArgumentError …" to "refuses … (S05-21 AC2: a WriteRefused, limit)"),
  `entry_documents_test.dart` (S03-18 AC4, AC10; it now also checks
  nothing was written), `feature_photos_preparing_test.dart` (S04-26
  AC5, the limit half only), `feature_photos_deleted_with_test.dart`
  (S04-36 AC5) and QA's `feature_photos_deleted_with_round9_qa_test.dart`
  (three S04-36 AC1 tests). QA's `s04_34_map_round25_qa_test.dart` "a
  pick of two refused by the limit" throws a `WriteRefused` with `limit`
  instead of an `ArgumentError`, and its name says so. The "no such
  target" and "another property" cases still expect `ArgumentError`.
- **Probes** (each broken, the tests run, then restored; logs
  `dev-s05-21-probe-*.log`): `onPrepared` back to `error is
  ArgumentError`: 6 failed (AC2's widget tests, QA's round 25 test, the
  scan). The documents' own rule back: 3 failed (the `StateError` test,
  the scan twice). The documents' reason check widened to any reason: 1.
  `isWriteRefusal`'s rethrow removed in each of the four other writes: 1
  each (its `UnsupportedError` test). The photo limit's reason changed to
  `invalid`: 4; the document limit back to an `ArgumentError`: 3.
  `isWriteRefusal` narrowed to `Exception`: 4 (AC1's and QA's round 25).
  `WriteRefused` not an `Exception`: 4.
- **Readings, for the analyst and QA:**
  1. *A sixth place with its own rule.* The import wizard's property
     step (`features/import/property_step.dart`, Next) catches
     everything (`catch (_)`) and shows "couldn't be saved", by S03-31
     AC13 ("Next never stops with no message"). It isn't one of AC3's
     places and tests no class, so it is unchanged; a bug in its write
     shows the message instead of surfacing. For the analyst, with L2.
  2. *A bug in the four writes leaves the screen busy.* When the write
     throws an error that isn't a refusal, it surfaces before
     `_saving`/`_locating` is reset, so the picker's tiles and "Place on
     map"'s Save stay off. That is the point of surfacing (a bug), and
     no test pins the busy state either way.
  3. The scan's name rule would also flag `error is WriteRefused` in a
     screen: use `refusalReason(error)`.
- **For S05-9:** throw `WriteRefused(WriteRefusalReason.invalid |
  gone | changed, 'detail')` (never stored), test with
  `throwsRefused(reason)` from `test/support/write_refusal_matchers.dart`,
  and let screens keep `isWriteRefusal`/`writeSucceeded` and one message
  per tool (design 6.10); the scan fails a screen that tests a class.
  `MapFeatureRepository.addPlaced`'s placeholder `ArgumentError`s (S05-1)
  are untouched, for S05-9 to convert.
- **Runs:** `flutter analyze`: no issues. The committed shards
  (`dart run tool/test_shards.dart --shard k --of 3 --run`, 227 files
  each, two at a time): shard 1, 3,019 passed, 3 skipped, 29 min 45 s;
  shard 2, 2,819 passed, 6 skipped, 27 min 14 s; shard 3, 2,878 passed,
  3 skipped, 14 min 50 s. In all, 8,716 passed, 12 skipped, none failed
  (681 files). `write_refusal_scan_test.dart` (shard 2) gained its
  `runtimeType` check while shard 2 ran; that version was run alone
  after it: 6 passed. The format check passes (`dart format
  --set-exit-if-changed lib test`).
- **Not this story's:** QA's `QA S05-1 AC8: an entry's features come
  with their live placements …` (`entry_feature_repository_test.dart`,
  round 3) is flaky: the two links are written with one stamp, and
  `watchFeaturesForEntry` orders by `createdAt` then the link's random
  id, so `seen.last` is `[2, 0]` or `[0, 2]`. Alone it failed 3 of 4
  runs here; nothing in this story touches it.

**QA (round 8, 2026-12-06, on `78791c1`)**

Done. AC1 to AC4 pass (`docs/qa/sprint-05-report.md`, "Round 8: S05-21,
S05-4, S05-16 and D05-4"). This story was merged without a QA round, so
it was verified in full.

- `isWriteRefusal`'s rule is unchanged (only its comment). The limits
  throw `WriteRefused(limit)` before writing, and the two screens read
  the reason. The four writes rethrow anything that isn't a refusal.
  `property_documents_section.dart` takes a `StateError` (observation
  130 closed).
- **Readings 1 to 3:** agreed. Reading 1 (`property_step.dart`'s
  `catch (_)`, which also wraps `onNext()`) is observation 45. Reading 2
  is observation 44: a bug leaves the screen busy, not stuck (Back or
  "Cancel" leaves, and the row resets when Property details opens
  again).
- **The scan** reads names. What it can't see (a `catch` on an
  `Exception` class, type arguments, the error's text, an alias) is
  observation 43, for the analyst with L2. None of it is in the scanned
  folders today but the three `Exception` catches the story leaves to
  L2.
- **QA's tests:** `group('QA S05-21 AC4 (round 8)')` in
  `write_refusal_scan_test.dart` (2) and `group('QA S05-21 (round 8)')`
  in `map_point_test.dart` (2).
- **"Not this story's":** that test was made order-proof in QA round 4
  (keyed by feature id), and it passes in the shards.

### S05-3 The year's map

Status: Done (QA Sprint 5 round 8; D05-4 fixed)
Traces: MAP-9, MAP-17 (proposed, Q205), MAP-18 (proposed), S04-31, S04-38, D37, O38, O49 (questions 3 and 4); design 6.1 ("The map has three views"), 6.4, 6.10, 6.11; H4, H11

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
   says so and the map stays as it was (S04-34 AC6). While "Any year" is
   chosen, the switch is disabled and shows its saved value, which is
   kept. The helper under "Year" reads "Shows where things were that
   year." [unit, widget]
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
   feature as the view draws it: its measurement from that shape, and the
   line for the place shown ("Here from … to …", "Here since …", "Here
   until …", "Here in every year" or "Removed …"; on today's map only
   "Here since …" or "Removed …", and no line for a feature with one
   place and no date, as today). "Move" and "Edit shape" start from that
   shape. Given the view changed while the sheet was open, then neither
   starts. [widget]
7. Given a past year, then until S05-10, S05-11 and S05-14 are built (and
   S05-8 for the boundary), "Add", "Move", "Edit shape", "Remove" and the
   boundary's tools are off: the feature's sheet shows "This map can't be
   changed yet." above its buttons, the boundary's sheet "The boundary
   can be changed on today's map.", and the card's "Show today" is the
   way out; "Log work here" works as today. This is the starting state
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

**Handoff (developer, 2026-12-06)**

Built with S05-15 in one batch, on `8273de7`. Every criterion has a test;
S05-3 has no `[manual]` criterion. Nothing in `core/data/` changed (S05-9
works there): see "For S05-9 and the analyst" below for the one change
left there.

- **What changed:**
  - `app/lib/core/domain/map/map_views.dart` (new, pure Dart): the view a
    filter shows (`mapShownBy`: "Any year" is today's map, any year a
    `YearMap`, the current year included), `isPastYear` (a year before
    today's; the current and later years aren't), QA round 4's
    `defaultPlacementFor(feature)` (observation 30: one place from the
    beginning, `firstPlacementId`, the stored shape) and `featureHistory`,
    `featureAt` and `featuresIn(view, features)` (each feature as the view
    draws it, with its `Place`; a place this version can't read is kept,
    with no shape and its reason, D16), `lastStood` and `lastYearThere`
    (observation 25: from the rows, not the stored shape),
    `showingInView` (design 6.3's "Show" through S05-2's
    `showingOverTime`, with the plain values read here), `placeLine` with
    `PlaceLineTexts` (AC6's lines), `boundaryIn` with
    `defaultBoundaryPlacement` (AC4), and `nothingInAnyYear` (AC3).
  - `app/lib/features/map/map_data.dart`: `mapShownProvider` (the view,
    from the saved filter), `mapBoundaryRowsProvider`,
    `mapShownFeaturesProvider` (**the one place that resolves**, design
    6.4: every live feature as stored, and those the view has, as it draws
    them) and `mapShownBoundaryProvider`. `mapViewProvider` hands the
    resolved features to `buildMapScene`, `visibleFeatures`, `MapLegend.of`
    and `FeatureCounts.of`, which don't change (D21); its camera start for
    a view that shows nothing is today's map's (AC3); `isEmpty` is
    `nothingInAnyYear`; `MapView` gains `shown`, `pastYear` and
    `pastYearShown`. `showHiddenFeature` now saves `showingInView` of the
    filter saved at the tap (AC8).
  - `app/lib/features/map/map_screen.dart`: `shownView` is the view, so a
    token taken before a wait is stale once the view changes (S05-18's
    `Asked`; AC6). **A view change ends every running tool** (the
    drawing, the shape edit, "Move", the crosshair), resetting
    `_savingShape` and the bars (QA round 1, observation 5). On a past year
    "Add" is hidden, a long-press opens nothing, the empty card's "Add a
    point" and "Draw boundary" are off, and `_openFeature` starts nothing
    (AC7). "Move" and "Edit shape" start from the shape the view draws.
    The status cards: on a past year one card, `_YearCard`, "Showing the
    2023 map" with "Show today", and the count with "Clear" under it when
    the filters hide something; otherwise the filter bar as before
    (`_CardLine` is the one line both use). "Show today" saves "Any year"
    and keeps the rest (AC5). The snack bar after "Add" checks the view.
    A route's feature is centered where the view draws it.
  - `app/lib/features/map/filters_sheet.dart`: the helper "Shows where
    things were that year.", and under it the row "Only features with work
    logged" with its switch (`_OnlyWithWork`): disabled with "Any year",
    showing the saved value, which is kept (AC2). The texts
    `showingYearMap` and `showToday`.
  - `app/lib/features/map/feature_sheet.dart`: the sheet reads
    `mapShownFeaturesProvider`: the feature as the view draws it (its
    measurement), the line for the place shown under the measurement
    (`feature-sheet-place-line`), "This map can't be changed yet." above
    the buttons on a past year with "Move", "Edit shape" and "Delete" off
    (AC6, AC7). A feature the view hasn't (opened from an entry) shows
    where it last stood, with no line, and "Your filters hide this
    feature." when a year is chosen; its "Show" follows the table.
  - `app/lib/features/map/boundary_sheet.dart`: `changeable` (false on a
    past year): "The boundary can be changed on today's map.", "Edit
    shape" and "Delete boundary" off, "Use as total acres" not offered.
    The sheet reads `mapShownBoundaryProvider`, so on a past year it
    measures that year's boundary and doesn't close for a boundary that is
    gone today.
- **Tests** (T1, T2: new files import only `test/support/`):
  - `app/test/core/domain/map/map_views_test.dart` (new, 22 unit tests:
    AC1, AC3, AC4, AC5, AC6, AC7, AC8's table row by row, AC9,
    observations 25 and 30);
  - `app/test/features/map/year_map_test.dart` (new, 26 widget tests: AC1
    and AC3 to AC9, a view change ending a drawing, the current year's
    tools on);
  - `app/test/features/map/map_filters_test.dart` (a group `S05-3 AC2`,
    5 widget tests: the helper, the switch on by default and disabled with
    "Any year", its saved value kept, a refused save, the guidelines);
  - `app/test/core/data/map_filter_store_test.dart` (a group `S05-3 AC2`,
    3 unit tests: saved with the filter, v0.4.0's text reads as on, kept
    under "Any year");
  - shared: `app/test/support/year_map_helpers.dart` (new: `YearRanch`, a
    ranch whose feeders moved, came and went, with an optional boundary
    that changed in 2024; `RefusingFilterStore`; finders) and
    `rawPlacement`/`rawBoundaryRow` in `app/test/support/feature_helpers.dart`.
- **Tests changed by AC8, each with a dated note** (a feature there in the
  year with no work logged now turns the switch off and keeps the year,
  where S04-31 and S04-38 set "Any year"):
  `show_hidden_feature_test.dart` (3), `show_hidden_feature_round6_qa_test.dart`
  (3), `show_keeps_year_test.dart` (3), `show_keeps_year_round10_qa_test.dart`
  (3) and `map_filters_round13a_qa_test.dart` (Q121's test). Two of them
  added a feeder under 2025, a past year, where "Add" is now off (AC7):
  they add it under 2026 instead, with the note. QA's Q122 test in
  `map_filters_round13a_qa_test.dart` reads its count from the year's card
  on 2024 (AC5's one card). `late_answer_scan_test.dart` lists one new
  exemption: `showHiddenFeature` reads the saved filter before saving it,
  as `MapFilterStore.showFeature` did inside one call.
- **Probes** (each made a test fail, then restored): views resolved as
  today's; no default for a feature with no rows; the current year as a
  past year; a line on today's map for the only place; the boundary always
  today's; "nothing in any year" ignoring boundary rows; "Show" never
  finding the feature in the year; a view change keeping the tools; the
  token ignoring the view (only AC6's test fails); the sheet's tools on in
  a past year; "Add" and the long-press on in a past year; "Show today"
  dropping the other filters; the year card's "Clear" going to today; two
  cards for a past year; the year's camera start; the empty card per view;
  the switch on with "Any year"; the sheet showing the stored shape; the
  boundary sheet reading today's boundary.
- **How to verify:** save a filter with a year (or choose one in
  "Filters"), and write placements and boundary rows directly, as
  `YearRanch` does; then `flutter test test/features/map/year_map_test.dart
  test/core/domain/map/map_views_test.dart`.
- **Readings and assumptions (for QA and the analyst):**
  1. **The current year is a year's map** (AC1), so its sheet's line
     follows the year's rules ("Here in every year" for the only place);
     only "Any year" gives today's lines. Its tools stay on (design 6.1).
  2. **"Clear" on a past year's card keeps the year** and shows everything
     there that year (`MapFilter(year: 2023, onlyWithWork: false)`): the
     year is the view, "Show today" is the way to today, and AC5 puts the
     count and "Clear" in the year's card. Elsewhere "Clear" is
     `MapFilter.none()`, as before.
  3. **A view change ends a running tool with no question**, a drawing
     with points and a changed shape included. It is reachable only by
     opening "Filters" while a tool runs and choosing another year (or
     "Any year" from the current year). The analyst may prefer "Filters"
     off while a tool runs, or the tool's "Discard?" first.
  4. **"Put your property on the map" uses "nothing in any year" in every
     view**, today's included (one rule): a property whose only features
     were taken down (S05-5) won't show it on today's map.
  5. **`mapViewProvider`'s key didn't gain the view:** the view comes from
     the saved filter inside it (`mapShownProvider`), so the camera never
     fits a today's map before a saved year loads. S05-12's visit is the
     first view that isn't saved and may add it to the key.
  6. **AC5's "it stays while a tool runs"** holds by construction: the
     status cards don't depend on a tool. No tool can run on a past year
     until S05-10, S05-11 and S05-14, so the test is a drawing begun on
     today's map, ended by choosing 2023, with the card then showing.
  7. **AC7 leaves "Edit" (name, notes) and photos on** on a past year: AC7
     doesn't list them, and S05-11 gives "Edit" from a past year its line.
     "Delete" is off, as "Remove" will be (S05-5).
  8. **"Show" on a sheet opened from an entry** for a feature the saved
     year hasn't now reaches design 6.3's fifth and sixth rows (the year
     becomes "Any year", or the last year it was there), until S05-12
     opens such links as a visit.
  9. **The boundary's sheet on a past year measures that year's boundary**
     (part of S05-8 AC4) and offers no "Use as total acres". A property
     with no boundary row reads its stored boundary as one from the
     beginning, as a feature with no placement does (observation 30); with
     rows, no row is no boundary.
  10. **The switch's row** is a 48 dp row of its own (not a
      `SwitchListTile`), 4 dp under the helper: S03-13 AC8's guideline test
      checks the sheet scrolled to its end, and Flutter's tap-target
      guideline flags a chip row cut at the sheet's top edge at some
      heights. At this height none is cut, as before.
  11. Observation 28: nothing uses `MapFilter.isDefault`; no "filters on"
      sign was added.
- **For S05-9 and the analyst (`core/data/`, not changed here):**
  `MapFilterStore.showFeature` (`core/data/map_filter_store.dart`) is no
  longer called by the app: `showHiddenFeature` loads, applies
  `showingInView` and saves through the store. It still applies S04-38's
  `showing`, and `map_filter_store_test.dart` (S04-31 AC4) and
  `map_filter_store_show_year_test.dart` (S04-38 AC3) still pin that rule
  through it. Once S05-9 is merged, it should either take the plain
  values (or `today`) and apply `showingInView`, or be removed with those
  tests moved to `showHiddenFeature`.

*Runs* (S05-3 and S05-15 together, on the final tree, 2026-12-06; the
committed shards, two at a time, T4)

- `flutter analyze`: no issues. `dart format`: no change.
  `build_runner`: no generated code touched.
- Shard 1 of 3 (230 files): 2,839 passed, 7 skipped, 13m06s.
- Shard 2 of 3 (229 files): 3,147 passed, 1 skipped, 14m13s.
- Shard 3 of 3 (229 files): 2,872 passed, 4 skipped, 12m17s.
- In all: 8,858 passed, 12 skipped, none failed. The format test, S05-18's
  late-answer scan, S05-21's refusal scan, S05-23's import scan and
  S04-43's guard are among them. No dialog, sheet or screen is new, so
  S04-43's surface list has no new row.

**QA (round 6, 2026-12-06, on `31cab8d`)**

Failed QA on one minor defect, D05-4 (`docs/qa/sprint-05-report.md`,
"Round 6: S05-3, S05-15 and S05-12"). AC1 to AC9 pass.

- **D05-4.** With the current year chosen and a filter hiding
  something, the filter bar's "Clear" saves "Any year". That is a view
  change, so a running drawing ends with its points, or a changed shape
  with its changes, and nothing is asked.
  - Before this story "Clear" never ended a tool. S03-11 AC4 and AC5
    and S04-33 AC3 ask before either is dropped.
  - Simplest fix: "Clear" keeps the year on any year's map, the current
    year included, as reading 2 does on a past year.
  - QA's "(as built, D05-4)" test in `year_map_test.dart` goes with the
    fix.
- **Reading 3's reach** is wider than the handoff says: "Clear" as well
  as "Filters". What a view change loses is observation 38, for the
  analyst with D43 and S05-20.
- **Readings 1, 2 and 4 to 11:** agreed. Observation 28 is closed with
  no change. Observations 5, 16, 25 and 30 are closed for the map.
- **`MapFilterStore.showFeature`** ("For S05-9 and the analyst") is
  observation 39: remove it or make it apply `showingInView`, after
  D05-2 and D05-3.
- **QA's tests.** QA added `group('QA S05-3 (round 6)')` in
  `year_map_test.dart` (6) and a group in `map_views_test.dart` (3):
  - a feature with no placement rows on every view;
  - the count against what is drawn (40 filters);
  - no camera move with features in both views;
  - what a view change loses ("Edit shape", "Move", the crosshair);
  - the year's end for `isPastYear` and `toolsOnIn`;
  - D05-4.
- The 13 tests AC8 changed carry dated notes. The two moved from 2025 to
  2026 still test what they did.

*D05-4: fixed (developer, 2026-12-06, in S05-4's batch; QA round 6 at
`4db0049`).* The filter bar's "Clear" never changes the view: on any
year's map, the current year included, it saves the year with everything
there shown (`MapFilter(year: …, onlyWithWork: false)`), as it already
did on a past year; elsewhere `MapFilter.none()` as before. One pure
function says so, `clearedFilter(view)` in `core/domain/map/map_views.dart`,
called from `map_screen.dart`'s `onClearFilters`. So a running drawing
or "Edit shape" goes on through "Clear". Tests: QA's "(as built, D05-4)"
test in `year_map_test.dart` is deleted (T3) and replaced by "D05-4: with
the current year chosen …" in a group of its own (the drawing goes on
with its points, the year kept; with "Any year" as before), and
`map_views_test.dart` has `clearedFilter`'s unit test. Probe: the current
year's case taken out, both fail (`dev-s05-4-16-probe-d05-4-clear.log`).
Observation 38 (a view change through "Filters" still ends a tool
unasked) is S05-20's and isn't changed. The status line waits for QA's
retest.

**QA (round 8, 2026-12-06, on `78791c1`): D05-4 fixed.** Done. AC1 to AC9
pass (`docs/qa/sprint-05-report.md`, "Round 8: S05-21, S05-4, S05-16 and
D05-4"). `clearedFilter(view)` keeps the year for any `YearMap`, so
"Clear" never changes the view. The developer's D05-4 test and
`clearedFilter`'s unit test pass. QA's "(as built, D05-4)" test is gone.
QA added `group('QA S05-3 (round 8): D05-4 retest')` in
`year_map_test.dart` (1): "Edit shape" goes on through "Clear" with its
moves, still guarded, and Save writes them. The merged
`year_map_test.dart` keeps S05-7's change (rows 5 and 6 through an
undated route) and D05-4's group intact.

### S05-12 The map on a date

Status: Done (QA Sprint 5 round 6)
Traces: MAP-5, MAP-17 (proposed, Q205), D25, D28, D37; design 6.1 ("On a date", "What an entry's link opens"), 6.4, 6.10, 6.11; H9

As a landowner opening an entry's place, I want to see the map as it was
on the entry's date, so that a feeder moved in June still shows where it
stood for February's entry.

**Acceptance criteria**

1. Given the Map route that names a feature (`AppRoutes.mapFeature`), then
   it can also carry a date; a date that isn't a real date, or is in the
   future, reads as none. [unit]
2. Given a route with a feature and a date, then what opens follows
   design 6.1's "What an entry's link opens", where the saved view is
   what the Map tab would show with no visit (today's map, or the year
   chosen in "Filters"). (a) The feature was there on the date and the
   saved view has it at that same placement: the map opens as today
   (S03-10 AC9, S04-31), with no card. (b) It was there at another place,
   or the saved view doesn't have it: the Map tab shows every feature and
   the boundary as they stood that day, centers on the feature and opens
   its sheet. (c) It wasn't there on the date: it opens at its latest
   place with a shape, as today when the saved view has it at that place
   and otherwise as a visit to that place's last day, and its sheet shows
   "It wasn't on the map on Mar 3, 2021." (d) A deleted feature opens
   nothing. For a feature moved in June, a February date opens on the old
   place and a July date on the new one; with 2023 chosen in "Filters"
   and a feature moved in 2024, a 2026 date opens a visit, not the 2023
   map. [widget]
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
  (`void _focusOnce`, `_openFeature(String`, the visit's state, which is
  never stored), `features/map/map_data.dart` (the view,
  `final mapViewProvider`), `features/map/map_overlays.dart` (the card),
  `features/map/feature_sheet.dart` (the line "It wasn't on the map on
  …").
- A date is kept for the visit only, in the screen's state, never in the
  saved filter or `local_settings`.
- Entry links start carrying the date in S05-7; this story's tests open
  the route directly. What a link opens is this story's alone; S05-7
  adds only the date and the advice (design 6.1).
- A feature's sheet only opens over a view that has the feature, so the
  sheet needs no state for "not in this view"; case (c) never changes the
  saved filter's year and needs no "Show".
- With S05-17 (optional) in the same batch: `_focusOnce` centers the
  feature above its sheet.

**Handoff (developer, 2026-12-06)**

Built alone, on `3ae5c55`: S05-17 wasn't built (its own note below says
why). Every criterion has a test; S05-12 has no `[manual]` criterion.
Nothing in `core/data/` changed (S05-9 is in QA there).

- **What changed:**
  - `app/lib/core/domain/map/map_links.dart` (new, pure Dart):
    `readMapLinkDate` (AC1: `YYYY-MM-DD` through `readWorkDate`; not a
    real date, or after today, reads as none) and `featureLinkOpens`
    (AC2: design 6.1's table as one function of the live feature, the
    date, the saved view and today), giving a `FeatureLinkOpening`: the
    place the camera goes to and the sheet shows, the visit (null for the
    saved view) and the date for "It wasn't on the map on …".
  - `app/lib/core/domain/map/map_views.dart`: `toolsOnIn(view, today)`
    (AC5: off on a past year and on a date), `filterIn(view, saved)`
    (AC3: a visit applies the saved filter without its year) and
    `showingOnDate(filter, feature)` ("Show" during a visit: its activity
    and type only, the year and the switch kept).
  - `app/lib/core/app/app_routes.dart`: `mapFeature(propertyId,
    featureId, {DateTime? on})` adds `date=YYYY-MM-DD` (`mapDateParam`);
    `app/lib/app.dart` passes it to `MapScreen.focusDate` as given, and
    the screen reads it with `todayProvider`.
  - `app/lib/features/map/map_data.dart`: **the providers' keys gain the
    visit** (S05-3's reading 5): `MapShownKey` (`propertyId`, `visit`)
    for `mapShownInProvider` (the visit, else the saved filter's view),
    `mapShownFeaturesProvider` and `mapShownBoundaryProvider`;
    `MapViewKey` gains `visit`. `mapViewProvider` applies `filterIn` to
    the scene, the visible list, the counts and the legend; `MapView`
    keeps the saved filter and gains `visit` and `changeable`.
    `mapShownProvider` is still the saved view. `showHiddenFeature` takes
    `onDate`.
  - `app/lib/features/map/map_screen.dart`: the visit is `_visit`, in the
    screen's state only, never stored. `shownView` is the visit, else
    the saved view, so S05-18's tokens go stale when a visit begins or
    ends. `_setVisit` ends any running tool when the view shown changes
    (as S05-3's view change does). `_focusOnce` waits for the saved view,
    reads the date, asks `featureLinkOpens`, sets or ends the visit,
    moves the camera to the place's shape and opens the sheet with the
    line's date. `_pastYear` became `_toolsOff` (a past year or a date):
    "Add", the long-press, the empty card's "Add a point" and "Draw
    boundary" are off, and the boundary's sheet opens with that day's
    boundary and `changeable: false`. Another property ends the visit in
    `didUpdateWidget` (D25); the overview replaces this state, so it ends
    there (D28). The card, `_VisitCard`, sits beside `_YearCard`.
  - `app/lib/features/map/feature_sheet.dart`: `visit` (the feature as
    the visit draws it, the tools off with "This map can't be changed
    yet.") and `notThereOn` (the line "It wasn't on the map on Mar 3,
    2021.", `feature-sheet-not-there`, under the place line); "hidden"
    uses `filterIn`. `app/lib/features/map/boundary_sheet.dart`: `visit`.
    `app/lib/features/map/filters_sheet.dart`: the texts `showingMapOn`
    and `showYear`.
- **Tests** (T1, T2: the new files import only `test/support/`):
  - `app/test/core/domain/map/map_links_test.dart` (new, 14 unit tests:
    AC1's route and reader, AC2 row by row, with the June move and the
    2023 filter's 2026 date);
  - `app/test/core/domain/map/map_views_test.dart` (a group `S05-12`, 3
    unit tests: `filterIn`, `showingOnDate`, `toolsOnIn`);
  - `app/test/features/map/map_on_date_test.dart` (new, 25 widget tests
    on S05-3's `YearRanch`: AC2 (a) to (d) with the boundary that day,
    the filters' hidden line and a bad or future date; AC3's card,
    buttons, count and "Show"; AC4's button, property, overview and a
    route ending the overview, and a tool ended by a visit; AC5's sheet,
    "Edit shape", "Add", long-press and the boundary's sheet).
- **Probes** (each made a test fail, then restored): a future date read;
  case (a) always a visit; case (c)'s visit to today instead of the
  place's last day; the year applied on a visit; `shownView` ignoring
  the visit (the tool test, "Add" and the boundary sheet fail); the
  visit kept across a property change; the tools on during a visit; no
  "It wasn't on the map" line; "Show" during a visit by the year's
  table; the boundary sheet without the visit; `_setVisit` not ending
  the tools; the visible list ignoring `filterIn`.
- **How to verify:** `flutter test
  test/features/map/map_on_date_test.dart
  test/core/domain/map/map_links_test.dart`; by hand, open a route
  `/map?propertyId=…&featureId=…&date=2023-02-03` (entry links carry the
  date from S05-7).
- **Readings and assumptions (for QA and the analyst):**
  1. **The card is in `map_screen.dart`**, beside S05-3's `_YearCard`,
     not in `map_overlays.dart` as the notes name: the status cards are
     built there since S05-3.
  2. **The visit card counts what the other filters hide, with no
     "Clear"**: "Showing 3 of 4 features" under its first line. AC3 gives
     the card one button, and "Clear" would change the saved filter that
     "Show 2024" goes back to. "Filters" stays reachable for that.
  3. **"Filters" during a visit** edits the saved filter; a new year
     changes the card's button ("Show 2025") and doesn't end the visit;
     the other filters apply at once.
  4. **"Show" on a sheet during a visit** shows the feature's activity
     and type and keeps the year and the switch (they don't apply there).
  5. **A route with no date, or one that reads as none, opens the saved
     view and ends any visit** ("what the Map tab would show with no
     visit"). The camera goes to the saved view's place, else where the
     feature last stood (observation 25), no longer the stored `geometry`
     (they agree except for rows that hold no day).
  6. **A visit begun while a tool runs ends the tool with no question**,
     as S05-3's reading 3 for a view change. It is reached only by a link
     from another tab while a drawing, a shape edit, "Move" or the
     crosshair runs on the Map tab. With D43 (S05-20) the analyst may
     want that to ask first; ending a visit can't meet a tool, since none
     runs during one.
  7. **Case (c) over the saved view**: when the saved view has the
     feature at its latest place, the sheet adds the line over that view
     (today's map or the chosen year's), with no card.
  8. **A feature with no place with a shape** (only "not there" rows, no
     screen makes one) opens in the saved view with the line and no
     camera move.
  9. **"Edit" (name, notes) and photos stay on** during a visit, as
     S05-3's reading 7.
  10. **S04-43's guard:** no dialog, sheet or screen is new (the card is
      a status card on the Map tab, and the sheets are the existing two),
      so its list has no new row; the scan passes.

*Runs* (on the final tree, 2026-12-06; the committed shards, two at a
time, T4)

- `flutter analyze`: no issues. `dart format`: no change.
  `build_runner`: no generated code touched.
- Shard 1 of 3 (231 files): 2,758 passed, 2 skipped, 19m19s.
- Shard 2 of 3 (230 files): 3,203 passed, 2 skipped, 19m26s.
- Shard 3 of 3 (230 files): 2,967 passed, 8 skipped, 13m22s.
- In all: 8,928 passed, 12 skipped, none failed (shards 1 and 2 ran
  together, then shard 3). The format test, S05-18's late-answer scan,
  S05-21's refusal scan, S05-23's import scan, the layers test and
  S04-43's guard and scan are among them.

**QA (round 6, 2026-12-06, on `31cab8d`)**

Done (`docs/qa/sprint-05-report.md`, "Round 6: S05-3, S05-15 and
S05-12"). AC1 to AC5 pass. No defect.

- **AC2, case by case.** `featureLinkOpens` matches design 6.1's table
  and Q209's rule (design 13, finding 2). The comparison is with the
  saved view. Case (c) goes to the latest place with a shape: in the
  saved view when that view has it there, otherwise on that place's last
  day.
- **The keys.** `MapShownKey` and `MapViewKey` carry the visit. QA's
  test runs visits A, B and A, ends the visit, then runs A again: no
  view is kept from an earlier visit.
- **S05-18's token** goes stale when a visit begins, changes or ends
  (QA's test through `MapAsking.ask()`).
- **Readings 1 to 10:** agreed.
  - Reading 6 (a visit ends a running tool) is part of observation 38,
    with S05-3's reading 3.
  - Reading 5 (an undated link) is observation 40, for S05-7: a sheet
    can open over a view that hasn't the feature.
- **QA's tests.** QA added `group('QA S05-12 (round 6)')` in
  `map_on_date_test.dart` (6) and in `map_links_test.dart` (6):
  - visits one after another;
  - the token;
  - "Filters" during a visit;
  - Dec 31 against Jan 1 for the boundary;
  - the current year saved;
  - the camera from the rows (observation 25);
  - `readMapLinkDate` with a local today, Jan 1, a leap day and years
    out of range;
  - `featureLinkOpens` with a move on Jan 1, a move inside the saved
    year, the day it was taken down, only "not there" rows and an
    unreadable last place.
- **S05-17** wasn't built. Its dated note is sound: it moves to the next
  release with L3.

### S05-9 Changing a place: the writes

Status: Done (QA Sprint 5 round 7; D05-3 fixed)
Traces: MAP-15 to MAP-18 (proposed, Q205), D5, D11, D35, D36, D38, D40 (proposed; AC2 waits for it, Q204), D45 (proposed, Q214; the refusal's type in AC2 to AC4, S05-21), S04-34, M10; design 6.3, 6.6, 6.10; review R5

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
   throws and writes nothing: **if Q214 accepts D45** (S05-21),
   `WriteRefused` with the reason `changed`; otherwise a `StateError`.
   [unit]
3. Given a feature that is deleted, or a place that is gone, when a change
   is asked for it, then it throws and writes nothing, as `setGeometry`
   refuses a deleted feature today: **if Q214 accepts D45** (S05-21),
   `WriteRefused` with the reason `gone`; otherwise a `StateError`. [unit]
4. Given each function, then it runs S05-13's validations before writing
   and throws when one fails (D11): **if Q214 accepts D45** (S05-21),
   `WriteRefused` with the reason `invalid`; otherwise an `ArgumentError`.
   `isWriteRefusal` is true for every refusal in AC2 to AC4. [unit]

*Changed on 2026-12-05 by the architect's review (review R5, section 6,
"With it, two edits to the Sprint 5 draft"), conditional on Q214:* AC2 to
AC4 name `WriteRefused` and its reasons where they named `ArgumentError`
and `StateError`, and the notes' "No new error type" holds only if D45
isn't accepted. If Q214 accepts D45 but S05-21 isn't built before this
story (Q215 "no"), this story is built with the "otherwise" branch, and
S05-21 converts its throws when it is built.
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
- **If Q214 accepts D45:** S05-21's `WriteRefused`, with `invalid` for a
  validation, `gone` for a feature or place that is gone and `changed`
  for AC2 (review R5, which revises design 6.10's "No new error type").
  **Otherwise,** no new error type: `ArgumentError` for a validation,
  `StateError` for a feature that is gone or (AC2) a place whose dates
  changed (design 6.10). Either way the caller shows its tool's existing
  message for every refusal, AC2's included ("Texts and labels", "A failed
  or refused change"; design 6.10, 6.11); with D45 the reason is there
  for sync's words later, not shown now.
- Changes from another phone skip the validations and AC2's check (D11).
- If D40 isn't accepted when this story starts, build AC1 and AC3 to AC6,
  leave AC2's parameters in the signatures, and the main session asks the
  owner.

**Handoff (developer, 2026-12-06)**

Built on `8273de7` (QA round 4 merged; the brief's `b5f681d` plus QA's
tests and docs only). D40 accepted (O54) and D45 accepted with S05-21
merged (O56), so AC2 to AC4 are the `WriteRefused` branch. `core/data/`
only, no screen; the one change to `core/domain/map/` is QA observation 27
(below), as asked.

- **What changed (`app/lib/`):**
  - `core/data/place_writes.dart` (new): `PlaceWrites`, one class for a
    feature's placements and the boundary's rows, so both take the same
    changes in the same way (AC1). One function per change, each one
    transaction, each returning the live rows after it:
    - `fix(parentId, ShownDates shown, Geometry shape)`: "Fix position" /
      "Fix the outline";
    - `moved(parentId, shown, {date, shape})`: "It moved" / "It changed" /
      "The property changed" (today's view);
    - `movedLater(parentId, shown, {date, shape, MapShown? view})`: with a
      past year's `view`, "It moved later" / "It changed later"; without,
      S05-6's "Add an earlier place" (after the place's first day, up to
      its last day or today);
    - `setDate(parentId, shown, DateTime? date, {MapShown? view})`: with a
      past year's `view`, "It wasn't there yet" / "No boundary yet";
      without, "On the property since" and "Change date" (any day up to
      today, or null for "from the beginning");
    - `notThereFrom(parentId, shown, {date, required MapShown view})`: "No
      longer there" / "No boundary from";
    - `back(parentId, shown, {date})`: "It's back";
    - `remove(parentId, shown)`: "Remove this change" (soft delete of that
      row alone);
    - `storeFromAnotherPhone(parentId, rows)`: changes from another phone
      (D11, design 6.6), the explicit path that skips the validations,
      D40's check and the parent's deletion; nothing calls it yet.
    - `ShownDates` (`id`, `from`, `next`; `ShownDates.of(Place)`,
      `ShownDates.inHistory(history, id)` for a replaced row too): the
      dates the user was shown (AC2, D40). Take it from the view when the
      box opens.
    - `checkedWorkDate(date, today:)` and `refuseIfInvalid(problem)`: the
      date check every write uses (S05-13's `workDateProblem`, by the
      date's own fields, D2) and the `WriteRefused(invalid)` throw.
    - Each change reads the live rows, refuses (gone, then changed, then
      invalid), works out the rows after it with S05-13's pure functions
      (`applyAnswer`, `applyDate`, `applyYearAdd`), writes only what differs
      through `RowWriter` (insert, update of the date or shape, soft
      delete) with one stamp, and runs the derive function last, all in the
      one transaction.
  - `MapFeatureRepository.places` (a `PlaceWrites` on
    `map_feature_placements`; the parent id is the feature's id). A
    feature with no live row reads as its default placement (S05-2's
    `whenEmpty`); asked about that place, the write first makes the row
    holding the stored shape (`_holdStoredShape`, now shared with
    `setGeometry`), so `changes` keeps it, and a refusal rolls it back.
  - `PropertyRepository.boundaryPlaces` (a `BoundaryPlaceWrites` on
    `property_boundaries`; the parent id is the property's id), with
    `addToYear(propertyId, YearAdd shown, {year, AreaGeometry shape})` for
    S05-8's "Add to the 2023 map?" (`offerYearAdd`; refused as `changed`
    when the rows no longer give the `YearAdd` shown).
  - `addPlaced`'s placeholder `ArgumentError`s for dates are now
    `WriteRefused(invalid)` by S05-13's validations (`whenThereProblems`,
    `workDateProblem` through `checkedWorkDate`). QA round 3's observation
    18, both gaps: a date is read by its own fields, so a local
    `DateTime` for today is today in Central time too; a year before 0 (or
    after 9999) is refused as invalid before the CHECK. A date with a time
    of day stays refused. Its shape and field checks stay `ArgumentError`
    (existing throws, review L2); "no property" stays a `StateError`.
- **The refusals** (D45; tests use `throwsRefused(reason)`):
  - `gone` (AC3): the feature or property is deleted or missing, or the
    row asked about isn't one of its live rows. A deleted feature is
    refused even when another phone left a live row under it.
  - `changed` (AC2): `ShownDates.inHistory` of the stored rows isn't the
    `ShownDates` given (the place's own date or the next place's differs).
  - `invalid` (AC4): the answer isn't offered for the place on the view
    (`offerFor`, the plain case included, with the feature's local
    added date), the place isn't the one the view shows, the date fails
    `answerDateProblem` (needed, not in the future, inside the limits) or
    `checkedWorkDate`, the shape fails `placementShapeProblem` (kind,
    S03-6 AC3 and AC4, the point limit), a removal fails
    `removePlacementProblem`, or an answer is asked about a replaced row
    (which takes only "Change date" and "Remove this change", S05-6 AC6).
- **QA observation 27: fixed in S05-9's batch (2026-12-06).** Two rows on
  one date: a write never lets a replaced row count again, so the place
  changes on exactly the dates the box names (D40).
  - `core/domain/map/placement_changes.dart`: new `applyDate(live, {id,
    date})`. When the row counts, the rows it replaced (same stored date,
    before it in the order) take the date with it and stay replaced; a
    replaced row moves alone; a row that says nothing is left. New
    `rowsReplacedBy(live, id)`. `applyAnswer`'s "It wasn't there yet" now
    uses `applyDate`; `_withDate` takes null ("from the beginning"). "It
    moved later" was already right (its new row takes the date and is
    created last) and is unchanged.
  - `core/domain/map/placement_checks.dart`: `removePlacementProblem`
    counts only rows that count after the removal (`PlaceHistory` of the
    rest): a replaced row is not "another place", and one that would count
    once the row is gone is.
  - S05-13's tests changed: `placement_changes_test.dart`, a second seeded
    property test (seed `20261206`, 500 histories, half with dates holding
    two or three rows): every answer still changes exactly the days
    `changedDates` names, no replaced row counts again after any answer,
    removing a replaced row changes no day, and each row's removal is
    refused exactly when no place with a shape counts without it (1,885
    removals, 112 refused); the first seeded test is unchanged
    (500 histories, no shared dates). Two new examples: "It wasn't there
    yet" on a place that replaced another (QA's case, now off 2023) and
    `applyDate`. `placement_checks_test.dart`: the removal case (QA's case,
    now refused). QA's two "(as built, observation 27)" tests are deleted
    (T3: the fixing story deletes them): `placement_changes_qa_test.dart`
    ("It wasn't there yet" … the replaced row counts again) and
    `placement_checks_qa_test.dart` (the last place … can be removed);
    their headers say so, and the latter's unused `placements.dart` import
    went with its test. No other S05-13 test changed.
- **Tests** (filed by unit, T1; no test imports a test, T2):
  - `test/core/data/place_writes_test.dart` (new, 25): AC1 (each change on
    a feature, "Add an earlier place", the boundary's changes and
    `addToYear`, one transaction with a sink that fails on the second
    write); AC2 (rows changed underneath: every function refused, nothing
    written; each date counts; the boundary and `addToYear`); AC3 (deleted
    feature, a row another phone left under it, removed rows, another
    feature's row, a deleted property); AC4 (20 refusals across the seven
    functions, each `invalid`, `isWriteRefusal` and `refusalReason` true,
    nothing written; the plain case; a bow tie and a point for the
    boundary; a replaced row); AC5 (after each change the derived column,
    the stamps of changed and unchanged rows, and one `changes` row per
    field changed with the earlier value; the boundary, null included; a
    feature with no rows); D11 (`storeFromAnotherPhone`); AC6 (below).
  - **AC6**, seeded, on stored rows: 150 feature histories (seed
    `20261206`) and 50 boundary histories (seed `20261207`) of 1 to 5
    places, a quarter of the dates holding a second row, four "todays"
    (Feb 29, 2024 among them). Each is stored in the database; on today's
    map, the current year, a past year and a date, each offered answer is
    written through its function on the stored rows (inside a
    transaction then undone, so each starts from the same rows), read
    back, and compared day by day from 2010 to today with
    `changedDates`: the place differs on exactly the days named and is the
    answer's result on them; today's map and each year's map differ
    exactly as named; no replaced row counts again; the derived column is
    the latest live shape (the latest row for the boundary). The boundary
    also runs `addToYear` on past years with none (`yearAddDates`).
  - `test/core/data/map_feature_repository_test.dart`: S05-1 AC4's date
    refusal test now expects `throwsRefused(invalid)` (dated note) and
    adds a year before 0 and 10000; a new test for observation 18 (a
    local today, a local "taken down" today, year 0).
- **Probes** (each broken alone, the tests run, restored; logs
  `dev-s05-9-probe-*.log`): `applyDate` moving the row alone: 5 failed
  (the two new S05-13 examples, the new S05-13 property test and both AC6
  tests); `removePlacementProblem` counting replaced rows: 2; D40's check
  off: 3 (AC2); a deleted feature not refused: 1 (the row another phone
  left); a missing row refused as `changed`: 2 (AC3); `checkAnswer`'s
  date check off: 2; `checkShape` off: 2; the view check off: 1; no derive
  after a change: 7; no transaction: 2; the boundary deriving a deleted
  property: 1; observation 18's instant comparison back: 1 with
  `TZ=America/Chicago`, none in UTC (CI runs both zones); `workDateProblem`
  replaced by the future check alone (a year before 0): 2.
- **Readings, for QA and the screen stories (S05-4, S05-5, S05-6, S05-8,
  S05-10, S05-11, S05-14):**
  1. *What to call.* Build `ShownDates.of(place)` from the place the view
     shows when the box opens (design 6.10); pass the view for the answers
     whose offer depends on it (`movedLater`, `setDate`'s "It wasn't there
     yet", `notThereFrom`); show the tool's one message on any refusal
     (`isWriteRefusal`/`writeSucceeded`; `refusalReason(error)` if a
     reason is ever needed, never `error is WriteRefused`). S05-10's
     radio of answers maps one to one onto the functions. S05-4 replaces
     `setGeometry` with `places.fix` / `places.moved`; a raw feature with
     no rows works (the default placement is made first).
  2. *The plain case for the boundary.* The write passes no added date for
     the boundary (S05-13 gives it none), so "The property changed" is
     offered on the day the boundary was first drawn if the screen asks
     it. S05-8 AC1 says the screen asks only "Fix the outline" that day;
     the write accepts either.
  3. *"Change date" and replaced rows.* Moving a place that counts takes
     the rows it replaced with it (observation 27); moving a replaced row
     moves it alone. "Remove this change" on the row that counts lets the
     row it replaced count again, as a merge reads it; S05-6's list shows
     that.
  4. *`removePlacementProblem` is about places that count.* A feature
     whose only shape is on a replaced row under a "not there" row can't
     lose its last counted shape; removing the "not there" row is allowed
     (the replaced row counts again).
  5. *`whenThereProblems` and local dates* (for S05-11, not changed here):
     it compares `calendarDate(takenDown)` with `since` as given, so a
     local `since` in a zone ahead of UTC would let "Taken down on" equal
     "since". `addPlaced` passes `calendarDate(since)`; the form should
     too (or the analyst may want the function to take the calendar date
     itself).
  6. *A clock behind another phone's.* A new row is created at this
     phone's stamp; a row with a later `created_at` from another phone's
     clock on the same date would still count over it. Only "It moved
     later" adds a row on an existing date. For the sync design pass.
  7. *`storeFromAnotherPhone`* inserts rows it hasn't, updates live rows
     that differ and soft-deletes live rows not given. A given row that is
     stored deleted (a restore by merge) isn't handled: that, and keeping
     the other phone's stamps, is the sync design pass's. On a deleted
     property it doesn't derive the boundary (observation 14: the copy
     keeps its outline); every other write refuses a deleted property.
  8. *`changes` for a removal or an insert.* As S05-1's reading 2 and
     observation 13: only the date and the shape keep history, so a new
     row and a soft delete write no `changes` row; their stamps record
     them.
- **Runs:** `flutter analyze`: no issues; `dart format
  --set-exit-if-changed lib test`: clean. The committed shards (T4;
  `dart run tool/test_shards.dart --shard k --of 3 --run`, 686 files, two
  at a time), in UTC: shard 1 (229 files), 2,706 passed, 8 skipped, 15 min
  16 s (`place_writes_test.dart` is in it); shard 2 (229 files), 3,050
  passed, 16 min 3 s, beside shard 1; shard 3 (228 files), 3,059 passed,
  4 skipped, 10 min 39 s. In all 8,815 passed, 12 skipped (the host's:
  `TZ=America/Chicago` and `SEED_MAP_BACKUP`), none failed. Also run with
  `TZ=America/Chicago`: `place_writes_test.dart`,
  `map_feature_repository_test.dart` and `test/core/domain/map/` (all
  pass). Logs `dev-s05-9-shard-1.log` to `-3.log` and the probes' in the
  session's scratchpad.

**QA (round 5, 2026-12-06, on `6ee1046`)**

Failed QA on one minor defect, D05-3 (`docs/qa/sprint-05-report.md`,
"Round 5: S05-9"). AC1 to AC3, AC5 and AC6 pass.

- **AC4 fails (D05-3).** `setDate(parentId, shown, null)` on a "not
  there" row is written, though S05-13 AC6 says "No longer there" needs a
  date. The row is stored with no date and no shape, so it says nothing
  and is ignored, and the feature is back on today's map.
  - If that row had replaced rows with a shape on its date, they move
    with it and count again, from the beginning. That is observation
    27's case in one corner.
  - Fix: refuse a null date for a row with no shape as `invalid`.
  - No screen sends it today.
- **D05-2**, found reviewing reading 5, is against S05-13's
  `whenThereProblems`, not S05-9. It reads "Taken down on" by its fields
  but compares it with "since" as an instant, so in a zone ahead of UTC a
  local "since" lets the two be equal. `addPlaced` passes
  `calendarDate(since)` and is right. The fix belongs in the function,
  before S05-11's form calls it.
- **Observation 27 (round 4): fixed**, except D05-3's corner.
  - The rows a place replaced move with it (`applyDate`), and a replaced
    row moves alone.
  - "It wasn't there yet" changes exactly the named dates.
  - `removePlacementProblem` counts only rows that count.
  - The two "(as built)" tests are deleted, and S05-13's new tests
    assert the opposite of each.
- **QA's checks.** QA added `test/core/data/place_writes_qa_test.dart`
  (17 tests):
  - every function forced to fail after its writes and its derive,
    with everything rolled back;
  - the refusal order (gone, changed, invalid);
  - 300 boxes with the rows changed underneath in nine ways. Each write
    was refused as `changed` exactly when the dates differ, nothing was
    written on any refusal, and no write changed a day the box didn't
    name;
  - an independent day-by-day check of 3,503 changes on stored rows,
    without `changedDates` or `PlaceHistory`: the derived column, the
    stamps and one `changes` row per field (AC5, AC6), with "Change
    date" and "Remove this change" on replaced rows included;
  - `storeFromAnotherPhone` skips only what D11 says.
- **The developer's seeded AC6 test** passes every property check with
  three other seeds. Its count floors fit only its own seed (observation
  36).
- **Readings 1, 3, 4 and 8:** agreed.
- **Reading 5** is D05-2.
- **Readings 2, 6 and 7** are observations 35 and 34.
- **Observations 31 to 33** are inputs no screen sends today:
  - D40's check can't see a row flip between counting and replaced
    (for the architect and sync);
  - `addToYear` refuses an invalid shape before stale dates;
  - the writes accept "Fix" on a "not there" row and "Change date" on
    a replaced row, which S05-6 doesn't offer.

**Handoff (developer, 2026-12-06: D05-3 and D05-2, observations 33 and 36)**

Built on `ead81dc` (QA round 5 merged). Status left for QA's retest.

- **D05-3: fixed (2026-12-06).** `setDate` without a view ("Change date",
  "On the property since") refuses no date for a row with no shape as
  `WriteRefused(invalid)` and writes nothing.
  - **Where:** both. The rule is S05-13's pure check
    `placementDateProblem(row, date, today:)` in
    `core/domain/map/placement_checks.dart` ("Choose the date it was taken
    down", `chooseTakenDownMessage`, as "No longer there"; else the future
    check), so S05-5's and S05-6's date boxes can show it before writing.
    `place_writes.dart`'s `setDate` calls it (D11), with the new
    `PlaceChange.row(id)`.
  - It covers a replaced "not there" row too, which would also say
    nothing. A place with a shape still takes "from the beginning".
  - Tests: `place_writes_test.dart` "S05-9 AC4 (D05-3): …" (QA's two
    cases, the plain one and the merge, plus a replaced "not there" row;
    nothing written; a date is taken, and a shaped place takes none);
    `placement_checks_test.dart` "S05-13 AC6 (D05-3): …". QA's two
    "(as built, D05-3)" tests are deleted (T3), noted in the file's header.
- **D05-2: fixed (2026-12-06).** `whenThereProblems` compares
  `calendarDate(takenDown)` with `calendarDate(since)`, so both are read
  by their own fields (D2). `addPlaced`'s own `calendarDate(since)` is now
  redundant and harmless. QA's test "QA S05-13 AC6 (round 5, D05-2): …"
  needed no change (it wasn't skipped); its comment now says it is fixed.
  `test/core/domain/map/` passes in `TZ=Australia/Sydney` (902),
  `TZ=America/Chicago` and UTC.
- **Observation 33 (2026-12-06):** one of three refused; two left for the
  analyst.
  - **Refused:** "It moved" and "No longer there" asked on today's map about
    a "not there" last row. The cause was the write's own check that the
    place is the one the view shows (S05-9's handoff lists it as a
    refusal; D40), which skipped today's map. It now runs on every view
    except for "It's back", which is asked in any view about a place not
    on today's map (`offerBack` checks its place). Today's map shows no
    "not there" row, so S05-13 offers nothing about it there. Test:
    "S05-9 AC4 (QA observation 33): …". QA's first "(as built,
    observation 33)" test keeps only its "Fix position" part.
  - **Left:** "Fix position" on a "not there" row. `offerFix` offers it
    always (S05-13 AC1, "Fix position … (always)"). Refusing it would add
    a rule that S05-13 doesn't have, and S05-6 AC5 keeps it off the screen.
    For the analyst.
  - **Left:** "Change date" on a replaced row. `offerFor` doesn't cover
    "Change date". S05-6's notes make "Change date" free because a merge
    can do the same, and QA's AC6 check exercises it (230 moves). So S05-6
    AC6 ("Remove this change" only) and those notes need the analyst's
    decision first. QA's second "(as built, observation 33)" test stays.
- **Observation 36 (2026-12-06):** floors robust. Measured over each
  test's own seed and seeds 1 to 12. Each floor is now about half the
  lowest count, and every answer must still be exercised.
  - `place_writes_test.dart`, features: each answer ≥ 25, "It's back"
    ≥ 10. The fewest were 48 and 18.
  - `place_writes_test.dart`, the boundary: each answer ≥ 6, "It's back"
    ≥ 2, year adds ≥ 4. Seed 7 gave "It's back" 3, which failed the old
    `> 5`.
  - `placement_changes_test.dart` (S05-13), the same-date test:
    `withReplaced` ≥ 65 (the fewest was 132, against the old floor 120),
    and answers on a replacing place ≥ 60, "It's back" ≥ 10 (the fewest
    were 129 and 21, against the old floors 100 and 20). Its other floors
    were already under half of the fewest and are unchanged. Dated comments
    in both files.
- **Probes** (each broken alone, run, restored; logs
  `dev-d05-2-3-probe-*.log`):
  - The D05-2 fix reverted: QA's D05-2 test fails in Sydney (1) and passes
    in UTC.
  - The write's `placementDateProblem` call removed: 1 failed (the D05-3
    write test).
  - `placementDateProblem` accepting no date: 2 failed.
  - The view check back to `view is! TodaysMap`: 1 failed (observation
    33's test).
  - "It's back" not exempted: 6 failed.
- **Runs:** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test`: clean. The committed shards (T4, two at
  a time, UTC; `dart run tool/test_shards.dart --shard k --of 3 --run`,
  690 files): shard 1 (230 files), 3,098 passed, 3 skipped, 20 min 42 s;
  shard 2 (230 files), 2,999 passed, 1 skipped, 19 min 48 s, beside shard
  1; shard 3 (230 files), 2,808 passed, 8 skipped, 9 min 58 s. In all
  8,905 passed, 12 skipped (the host's: `TZ=America/Chicago` and
  `SEED_MAP_BACKUP`), none failed. In `TZ=Australia/Sydney`,
  `place_writes_test.dart` and `map_feature_repository_test.dart` fail 4
  tests, with or without this change. Those tests fix the clock at Dec 5,
  15:00 UTC, which is already Dec 6 in Sydney, so they are built for CI's
  two zones. Logs `dev-d05-2-3-*.log` in the session's scratchpad.
- **Files:** `app/lib/core/domain/map/placement_checks.dart`,
  `app/lib/core/data/place_writes.dart`;
  `app/test/core/data/place_writes_test.dart`,
  `app/test/core/data/place_writes_qa_test.dart`,
  `app/test/core/domain/map/placement_checks_test.dart`,
  `app/test/core/domain/map/placement_checks_qa_test.dart`,
  `app/test/core/domain/map/placement_changes_test.dart`. No screen, no
  package.

**QA (round 7, 2026-12-06, on `5087479`)**

Done. Every criterion passes (`docs/qa/sprint-05-report.md`, "Round 7:
S05-9 retest and S05-7").

- **D05-3: fixed.** `setDate` with no date on a "not there" row, a
  replaced one included, is refused as `invalid` and writes nothing, for
  features and for the boundary. A place with a shape still takes "from
  the beginning". The refusal comes after `gone` and `changed`. QA's new
  tests fail on `ead81dc` and pass now. The two "(as built, D05-3)" tests
  are deleted.
- **D05-2: fixed.** QA's round 5 test passes in `TZ=Australia/Sydney`,
  `TZ=America/Chicago` and UTC, and still fails in Sydney on `ead81dc`.
- **Observation 33's refused answer:** the view check now runs on every
  view except "It's back". The developer's test fails on `ead81dc`. The
  two answers left are S05-25's.
- **Observation 36:** the four seeded tests pass with five other seeds
  each.
- **The four tests that fail in Sydney** fail the same way on `ead81dc`:
  their clock (Dec 5, 15:00 UTC) is Dec 6 there. Observation 41 asks
  whether date fixtures should be zone-proof.
- Observation 31's "It's back" test lost "(as built)" (T3).

### S05-4 "It moved" or "Fix position"

Status: Done (QA Sprint 5 round 8; AC10 is a phone check for the release)
Traces: MAP-3, MAP-15 (proposed, Q205), NFR-5, D35, D40 (proposed; the dates shown, Q204), O49 (questions 1 and 2); design 6.1 ("On today's map"), 6.10, 6.11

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
   same edit is running (6.10); otherwise nothing is written. A failed or
   refused write shows "The point couldn't be moved." or "The shape
   couldn't be saved.", and the tool goes on with the drag kept. [widget]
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

- **Files:** `features/map/map_screen.dart` (`Future<void> _confirmMove`
  and its `.setGeometry(feature.id,`; `Future<void> _saveEdit` and its
  `.setGeometry(id,`; `_askingShape`, `_savingShape`, `_shapeGuard`,
  `get _shapeChanged`, `_askDiscardShape()`, `void _checkShapeGuard`),
  `features/map/move_point.dart`, `core/domain/map/feature_details.dart`
  (texts), and S05-9's writes in place of `setGeometry`.
- Keep the place shown (its id and dates) from before the first wait; it
  is what the write names (D40, once accepted).
- One box at a time, as `_askingShape` shares one today. `_savingShape`
  is true only for the write.
- The entry link's date is S05-7's; AC5 opens S05-12's route with a
  date directly, and the entry's own tap is proved in S05-7 AC1 (design
  13, finding 1). So this story needs S05-12, which the build order
  already respects.
- On today's map the plain "Move" and "Edit shape" boxes have no
  maps-that-change line and no message after the save (6.11).
- **With the review's stories** (added on 2026-12-05): if S05-18 is
  built, AC6's "only while current" is S05-18's token, taken before the
  first wait, with the view in it (S05-18 AC6), and its scan covers the
  new waits. If S05-20 is built (Q213), it runs after this story and
  changes AC7 for a reminder: one for **another** property asks S05-20's
  question, and one for the **same** property asks nothing and keeps the
  edit (S05-20 AC4); AC7's tests then change with a dated note. "Cancel"
  back to the edit, and Save disabled only while the write runs, don't
  change.

**Handoff (developer, 2026-12-06)**

Built with S05-16 in one batch (and D05-4's fix, S05-3's notes), on
`f967f11` with QA round 6's test files from `4db0049`. Every `[unit]`
and `[widget]` criterion has a test; AC10 is `[manual]` and not done.

- **What changed:**
  - `core/domain/map/change_box.dart` (new, pure): `TodaysChangeBox`
    (`plain`, `movedOrFix`, `fixOnly`) and `todaysChangeBox(question)`,
    from S05-13's `changeIsPlainFix` and `offerMoved`; `ChangeBoxTexts`
    (the answers, their lines, "Change date", the picker's helper,
    "Cancel").
  - `core/domain/map/feature_details.dart`: `saveShapeTitle(name)`,
    beside `moveFeatureTitle`.
  - `core/domain/map/map_feature.dart`: `MapFeatureInfo.addedOn`, the
    local calendar date the feature was added (D2), set by
    `core/data/mappers.dart` from `created_at` as the write's
    `PlaceParent.addedOn` is, and kept by `featureAt`
    (`map_views.dart`). The screen needs it for the plain case (AC4).
  - `core/widgets/change_date.dart` (new): `pickChangeDate`, Flutter's
    date picker with the answer's limits and the helper as its
    `helpText`, for every later "Change date" (S05-5, S05-6, S05-8,
    S05-10, S05-14).
  - `features/map/place_change_box.dart` (new): `ChangeAnswer` (fix, or
    moved from a date), `ChangeAnswers` (the two answers with their
    lines, "Change date" and the advice of S05-13 AC7 under each, or
    "Fix position" alone with the sentence that names the place's dates
    and the maps that change), `ChangeBoxCancel`, and
    `ShapeChangeDialog`, "Save the new shape of Food plot 2?". Buttons
    are at least 48 dp; 24 dp separate the two answers.
  - `features/map/move_point.dart`: `MovePointDialog` takes the question
    and closes with a `ChangeAnswer`; the plain case (or no question)
    keeps today's "Cancel" and "Move", "Move" a fix.
  - `features/map/map_screen.dart`: `_confirmMove` and `_saveEdit` read
    the place shown from the view as the box opens (`_questionFor`), take
    the token before the first wait, and write with `places.fix` or
    `places.moved` (`_writePlace`, `ShownDates.of` the place the box
    asked about) in place of `setGeometry`. Save's question comes after
    the full shape check and before the write; `_savingShape` is set only
    for the write, so the edit stays changed (and in the form registry)
    while the box shows; `_askingSave` allows one box at a time. The
    boundary's Save is unchanged (S05-8).
- **Tests** (T1, T2):
  - `test/core/domain/map/change_box_test.dart` (new, 6): AC1, AC4, AC8's
    box by question; the texts of AC1 to AC3.
  - `test/features/map/place_change_box_test.dart` (new, 34): AC1 (the
    box, 48 dp, "It moved", "Fix position", "Cancel"), AC2 (the picker's
    limits, initial day and helper, the line and the advice after a date,
    the write from it; the picker canceled), AC3 (the Save box and both
    answers; unchanged shape; a crossing shape shows its message and no
    box), AC4 (added today; the day of its latest move; a shape added
    today), AC5 (today's map, 2025's map, the map on Jun 1, 2026), AC6
    (the property changed under the box, under the date picker and under
    Save's box: nothing written; a reminder closing the box and the
    picker; "It moved" and "It changed" refused with an `Exception`, a
    `StateError` and a `WriteRefused`: the tool's message, the drag or
    the moves kept; D40's dates changed under the open box), AC7
    ("Cancel" keeps the moves and the guard; a reminder's "Discard" and
    "Keep editing"; Save disabled only during a held write), AC8 (the
    current year: two answers; Feeder 9 taken down this year: "Fix
    position" alone with "This changes where Feeder 9 was from Mar 1, 2025
    to Mar 31, 2026." and "Maps that change: 2025 to 2026."), AC9 (the
    guard list's row; 48 dp).
  - `test/support/place_write_fakes.dart` (new): `GatedPlaceWrites` and
    `GatedPlacesFeatures`, place writes that wait for a gate or throw.
  - `test/support/system_bar_surfaces.dart`: S04-43's row for
    `dialog features/map/map_screen.dart _PropertyMapState._saveEdit`
    (`showDialogSafeArea`). The date picker needs none (QA round 14).
  - `test/features/map/late_answer_scan_test.dart`: `_saveEdit`'s write is
    now its second wait (index 1, dated note); two new probes: the check
    after Save's question, and after "Change date"'s picker.
  - Changed with dated notes, because "Move" and "Edit shape" now write
    through the place writes: `late_answers_test.dart` (`_HeldGeometry`),
    `shape_edit_round24_qa_test.dart` (`GatedFeatures`) and
    `failed_writes_map_test.dart` (`_RefusingFeatures`; S04-34 AC2's test
    name says "the Move write", not `setGeometry`) hold or refuse the
    place writes. And because a raw row (`created_at` in March) now asks:
    `draw_shapes_test.dart` (O12), `draw_shapes_round12a_qa_test.dart`
    (two D16 tests) and `feature_sheet_round11a_qa_test.dart` (D16) answer
    "Fix the outline" or "Fix position", the write they pin.
- **Probes** (each broken alone, the tests run, restored; logs
  `dev-s05-4-16-probe-*.log`): the plain case off: 4 failed (AC4's three
  and the unit); "It moved" written as a fix: 8; `_savingShape` set
  before the box: 2 (AC7's reminder tests); the check after Save's box
  removed: 7 (AC6's and S05-18's scan tests); the check after the
  Move box removed: 2 (AC6); the picker's first day a year early: 1 (AC2); the dates read
  again at the write instead of kept from before the box: 1 (D40).
- **How to verify:** `flutter test test/features/map/place_change_box_test.dart
  test/core/domain/map/change_box_test.dart`; on a phone, AC10 below.
- **AC10 (manual), not done.** On an Android phone, with gloves: a
  property with a feeder added on an earlier day (or a restore of one);
  open its sheet, "Move", "Use my location" outdoors, then "It moved";
  repeat with "Fix position" on another feeder. Record the phone, Android
  version, glove type, and whether either answer (or "Change date") was
  hit by mistake. Also open the box for a feature with a long name and
  at 2.0x text: the box scrolls, and both answers should still be
  reachable without a mis-tap.
- **Readings and assumptions:**
  1. *"From today."* also when "Change date" picks today itself; any
     other day reads as the date ("From Nov 20, 2026.").
  2. *The picker's first day* when the place is from the beginning is Jan
     1, 1900 (`changeDateEarliest`): the limits have none, and Flutter's
     picker needs one.
  3. *Today* in the box is `todayProvider`'s and in the write the
     repository's clock; both read the same clock.
  4. *A box of the last property stays open* when another property
     becomes current by a path that doesn't close root popups:
     `didUpdateWidget` pops only the tab's navigator, and `showDialog`
     uses the root one. On one phone nothing reaches that under a modal
     box but a reminder, which closes it (`closeRootPopups`), so the
     token (D44) is the net: its answer writes nothing (AC6's tests
     pin both). As built before this story for "Move"'s dialog.
  5. *The fix-only box* (AC8) shows the sentence and the maps that change
     as design 6.11's one-answer boxes do, no "It was always here.".
  6. *Advice* reads the entries' start dates (`featureEntriesProvider`),
     as S05-7 and the year filter do; none shows while they load.
- **For S05-10 (a past year):** `ChangeAnswers`/`ChangeAnswer`,
  `pickChangeDate`, `_questionFor` (which already takes the view the
  provider resolved for, a visit included) and `_writePlace` are the
  pieces to extend: add "It moved later" (`places.movedLater` with the
  view) to the answer and the switch, and its own box for a past year
  (title "Change the 2023 map?"). `todaysChangeBox` reads only today's
  view; on a past year or a date it gives `fixOnly` (no "It moved"), which
  S05-10 should replace with its own rule rather than rely on.
  `_toolsOff` still keeps both tools off there. Save's question already
  sits between the shape check and the write and keeps the edit changed,
  so S05-10 AC8 and AC9 can reuse that path.

*Runs* (S05-4, S05-16 and D05-4 together, on the final tree, 2026-12-06;
the committed shards, two at a time, T4; QA's round ran beside them, so
the times are long)

- `flutter analyze`: no issues. `dart format --set-exit-if-changed lib
  test`: no change. `build_runner`: no generated code touched.
- Shard 1 of 3 (232 files): 3,023 passed, 4 skipped, 31m32s. Its first
  run stopped making progress after 5 minutes (1,026 passed, none
  failed; a hung `flutter_tester` while QA's run shared the machine) and
  was killed after 36 minutes; the rerun above is the result
  (`dev-s05-4-16-shard1-hung.log` keeps the first).
- Shard 2 of 3 (231 files): 3,307 passed, 5 skipped, 17m38s.
- Shard 3 of 3 (231 files): 2,701 passed, 3 skipped, 30m06s.
- In all (694 files): 9,031 passed, 12 skipped, none failed. The format
  test, S05-18's late-answer scan, S05-21's refusal scan, S05-23's import
  scan and S04-43's guard (with the new row) are among them. Logs:
  `dev-s05-4-16-shard{1,2,3}.log` in the session's scratchpad.

**QA (round 8, 2026-12-06, on `78791c1`)**

Done, with AC10 a phone check for the release (its steps are in
`docs/qa/sprint-05-report.md`, "Round 8: S05-21, S05-4, S05-16 and
D05-4"). AC1 to AC9 pass.

- **The time zone of "added today".** `MapFeatureInfo.addedOn` is
  `created_at` on this phone's calendar, as the write's
  `PlaceParent.addedOn` is. A feature added at 23:30 local time is
  "added today" until local midnight, and not after.
- **Readings 1 to 6:** agreed. Reading 4 is confirmed: the token is the
  safeguard for a box left open on the root navigator. Reading 3's layout
  half is now a widget test (360 x 640 dp, 2.0x text, a 100-character
  name); gloves and mis-taps stay AC10's.
- **The changed tests** still pin what they did. The four raw-row tests
  answer with a fix, which is what `setGeometry` wrote.
- **QA's tests.** `group('QA S05-4 (round 8)')` in
  `place_change_box_test.dart` (6): added at 23:30 local time (plain) and
  at 23:50 the day before, moved at 00:10 (asks); AC8 for a food plot's
  Save box; a tap outside the box as "Cancel"; and the long name at 2.0x
  text for "It moved" and "Fix position".
- **Observation 46:** six of this story's tests expect Nov 28 where the
  test clock is Nov 29 in Sydney (with observation 41). The app is
  right.

### S05-7 Entries and photos use the place on their date

Status: Done (QA Sprint 5 round 7)
Traces: MAP-5, MAP-17 (proposed, Q205), PHO-2, D19, D37, O18; design 6.1 ("What an entry's link opens"), 6.3, 6.4; H5, H9

As a landowner reading an old entry, I want its "Location on map" and its
photos to show where the feeder stood that day, so that the record stays
true after a move.

**Acceptance criteria**

1. Given an entry that names a feature, when "Location on map" is tapped
   on the Entry screen, then the route carries the entry's start date, and
   the feature opens where it stood that day (S05-12 AC2). This is the
   proof of the entry's own tap that S05-4 AC5 and S05-10 AC3 rely on.
   [widget]
2. Given the entry form's feature picker, then the features there on the
   entry's date are listed first and the others under "Not there on that
   date", still choosable; a feature the entry already names always
   shows; changing the entry's date regroups them. [widget]
3. Given an entry that names a feature for a date it wasn't there, then the
   entry form and the Entry screen show "Feeder 4 wasn't on the map on Mar
   3, 2021. The entry keeps it." and the entry saves. Its "Location on
   map" opens as S05-12 AC2 (c) says, with "It wasn't on the map on Mar
   3, 2021." on the sheet. [widget]
4. Given a photo with no position of its own (S03-14 AC11), then its place
   is its feature's shape on the photo's date (when it was taken, else its
   entry's start date, else the day it was added), in the entry and in
   the photo viewer. [unit, widget]
5. Given entries linked to features, then the links don't change:
   `entry_features` rows are as before, and nothing resolved is stored
   (D7, D18). [unit]
6. Given an entry that names a deleted feature ("Feeder 4 (deleted)"), or
   a live feature with no placement rows (rows written directly), then
   AC2's groups, AC3's advice and AC4's fallback read it as one place
   from the beginning holding its stored shape (S05-3's
   `defaultPlacementFor`): it is never under "Not there on that date",
   and no "wasn't on the map" advice shows for it. *(Added on 2026-12-06
   from QA observations 16 and 30.)* [unit, widget]

**Notes for the developer**

- **Files:** `features/log/entry_screen.dart` (the two calls to
  `AppRoutes.mapFeature`), `features/log/entry_providers.dart`
  (`propertyMapFeaturesProvider`), `features/log/map_location_picker.dart`,
  `features/log/entry_form_screen.dart`, `core/domain/map/feature_details.dart`
  (`pickerGroups`), `core/domain/photos/photo_location.dart`,
  `core/data/photo_providers.dart`, `features/photos/photo_viewer_screen.dart`.
- An entry's place uses its start date, as PLN-9 does (design 6.3).
- This story adds only the date to the link, and the advice. What the
  link opens, and the sheet's line, are S05-12's (design 6.1).
- "Logged on site" is not this story: S05-8 AC3 changes its readers.
- D04-19's fix is in v0.4.0. If S05-19 is built (step 0), the entry
  form's save and leave are its session's, and this story's changes to
  `entry_form_screen.dart` (the picker's groups, the advice) build on it.

**Handoff (developer, 2026-12-06)**

Built on `4db0049`, beside S05-4 and D05-4 (another developer): nothing
in `map_screen.dart`, the feature or boundary sheets, `map_links.dart`,
`map_views.dart` or `place_writes.dart` changed. S05-7 needed no change
there. Every criterion has a test; S05-7 has no `[manual]` criterion. No
package, no generated code, no stored value.

- **What changed** (`app/lib/`):
  - `core/domain/map/feature_details.dart` (pure Dart):
    `linkedFeatureHistory(feature, deleted:)` (AC6: a deleted feature is
    S05-3's `defaultPlacementFor` alone, whatever rows it has; a live one
    is `featureHistory`, which already reads no rows as the default);
    `linkedFeatureThereOn`; `NamedFeature` and `entryFeaturesAdvice(named,
    date:)` (AC3: S05-13's `entryNotThereAdvice` per feature, by name
    ignoring case); `pickerGroups` takes `date` and gains `notThere`
    (AC2).
  - `core/domain/photos/photo_location.dart` (pure Dart): `PhotoFeature`
    (a name and a `PlaceHistory`; `on(date)` gives its shape that day;
    `PhotoFeature.always` for a feature with one place); `photoDate`
    (AC4: taken, else the entry's start date, else the day added);
    `PhotoPlace` gains `entryDate`; `photoLocationIn` takes `takenOn` and
    `addedOn`; `entryPhotoPlace` takes `PhotoFeature`s and `entryDate`;
    `entryPhotoFeature` is generic. `photoLocation` (the resolved rule)
    is unchanged.
  - `core/domain/photos/photo_item.dart`: `addedAt` (a saved photo's
    `created_at`; null on a form); `core/data/repositories/photo_repository.dart`
    (`photoItemOf`) fills it. Neither file is in the story's list; the
    day a photo was added had no reader before.
  - `core/data/photo_providers.dart`: `photoFeatureOf` gives a
    `PhotoFeature` from `linkedFeatureHistory`; `entryPhotoPlaceProvider`
    passes the entry's start date; `featurePhotoPlaceProvider` reads the
    feature on each photo's date.
  - `features/photos/photo_viewer_screen.dart`: the location line passes
    `item.takenAt?.toLocal()` and `item.addedAt?.toLocal()` (local dates,
    as its "Taken" line shows them; D2).
  - `features/log/entry_screen.dart`: `_LocationOnMap` takes the entry's
    start date; both calls to `AppRoutes.mapFeature` carry it (`on:`,
    AC1), the one line and "Places on the map"; under the line, the
    advice for each feature not there that day (`entry-location-advice`,
    AC3).
  - `features/log/entry_form_screen.dart` (on S05-19's session; Save and
    leaving untouched): the picker gets `_start`; under "Location on
    map", the advice for the chosen features on `_start`
    (`location-on-map-advice`), outside the field's tap target; the
    form's photos get `entryDate: _start`.
  - `features/log/map_location_picker.dart`: `date`; the group "Not
    there on that date" (`picker-group-not-there`,
    `LocationOnMapTexts.notThere`).
  - `features/log/entry_providers.dart`: `namedFeatureOf`.
- **Tests** (T1: each in its unit's file; T2: only `test/support/`
  imported, `year_map_helpers.dart` newly in `map_location_test.dart`):
  - `app/test/core/domain/map/feature_details_test.dart`, group `S05-7`
    (7 unit: AC2's groups and regrouping on the day of a move, a removal
    and a putting-in; AC3's advice; AC6 for a deleted feature with rows
    that say "not there", a live one with no rows, one with nothing
    stored, and one with a shape this version can't read). S03-10 AC8's
    test passes a date and checks `notThere` is empty.
  - `app/test/core/domain/photos/photo_location_test.dart`, group
    `S05-7 AC4` (7 unit).
  - `app/test/core/data/entry_service_test.dart`, group `S05-7 AC5` (4
    unit: `entry_features`' columns; the same link row whether the
    feature was there or not; an entry's date moved across a move and a
    removal leaves its link rows equal; reading the advice, the groups,
    the photo fallback and `featureLinkOpens` leaves every row of every
    table as it was).
  - `app/test/features/log/map_location_test.dart`, groups `S05-7 AC1`
    (4, one for observation 40: with 2023 saved, an entry naming a
    feature the 2023 map hasn't opens a visit, with no "Show"), `AC2`
    (2), `AC3` (5), `AC6` (2) (widget, on S05-3's `YearRanch`).
  - `app/test/features/log/entry_photos_test.dart`, group `S05-7 AC4`
    (6 widget: the entry's viewer, the form's viewer as its date
    changes, a date the feature wasn't there, and AC6 for a deleted
    feature and one with no rows).
  - `app/test/features/map/feature_photos_test.dart`, group `S05-7 AC4`
    (1 widget: taken, else the day added).
  - Changed to the new signatures, assertions kept: `photo_item_test.dart`
    (S03-16 AC11's features are `PhotoFeature.always`) and
    `map_icons_screen_test.dart` (the picker's `date`).
  - `app/test/features/map/year_map_test.dart`, S05-3 AC8's two tests of
    "Show" rows 5 and 6 (not there that year, on today's map or not):
    they reached a sheet over the saved year by the entry's undated
    link. Dated, that link now opens a visit to the entry's day (design
    6.1, case (b)) with no "Show", as AC1 wants, so both failed. Each now
    reaches the same sheet by the route without a date, with a dated
    note; the arrangement and every assertion are unchanged. Design 6.3
    leaves these rows to a past year's "Add" (S05-11), which may take
    them over (reading 9).
- **Probes** (each made at least one test fail, then restored): the
  link without its date (line and "Places on the map" separately); the
  picker with every feature "there"; a deleted feature read by its rows;
  no default for a live feature with no rows; no advice on the Entry
  screen; none on the form; the picker given the saved date instead of
  the form's; photos read with no date; the entry's date before the
  time taken; the form's photos and the saved entry's photos without
  the entry's date; the viewer without `addedOn`; an update that
  rewrites unchanged links; the link without its date for observation
  40's test.
- **How to verify:** `flutter test test/features/log/map_location_test.dart
  test/features/log/entry_photos_test.dart
  test/features/map/feature_photos_test.dart
  test/core/data/entry_service_test.dart
  test/core/domain/map/feature_details_test.dart
  test/core/domain/photos/photo_location_test.dart`. On a phone: move a
  feeder (or set "On the property since"), open an older entry naming it
  and tap "Location on map".
- **Readings and assumptions (for QA and the analyst):**
  1. **The picker's order:** the entry's activity, "Other features"
     (both there on the date), "Not there on that date", then "Deleted"
     last as in S03-10 AC8. A deleted feature counts as there (AC6) but
     stays under "Deleted". "Not there on that date" is one group by
     name, not split by activity.
  2. **"A feature the entry already names always shows":** every live
     feature is listed in some group, and a named deleted one under
     "Deleted", as before; a named feature that moves group as the date
     changes stays checked (tested).
  3. **A photo whose feature wasn't there on the photo's date** gets no
     place from it: the position logged on site, else "No location".
     That is AC4 read literally ("its feature's shape on the photo's
     date"). Where it last stood would also be possible, but would state
     a place the feature didn't have that day; the entry shows the
     advice. For the analyst if a fallback is wanted.
  4. **A photo with no date at all** reads the feature's place on
     today's map. No screen reaches it: an entry's photos always have
     the entry's start date, and a feature's photos are saved at once,
     so they have a `created_at`.
  5. **A feature with nothing stored** (no rows and no readable or
     unreadable shape; only a test or a broken row makes one) says
     nothing about the date, so it is listed as there with no advice
     (`linkedFeatureThereOn`). Its photos have no place from it, as
     before.
  6. **The advice** is the info note (`Advice.note`, `AdviceView`), one
     line per feature, never a block (O18). On the form it is under the
     field and follows the start date as it changes, for new and edited
     entries; "Logged on site" is untouched (S05-8).
  7. **Observation 40.** Every `AppRoutes.mapFeature` call in `lib/`
     (the two in `entry_screen.dart`) now carries the entry's start
     date, so an undated route is no longer made by the app. A dateless
     opening is still reachable when the entry's start date is after
     this phone's today (`readMapLinkDate` drops a future date): an
     entry restored or synced from a phone in a later time zone, or a
     phone whose clock moved back; and by a hand-made route. Those open
     the saved view as S05-12's reading 5 says. Not changed here: the
     rule is S05-12's (`featureLinkOpens`, `map_screen.dart`), and
     observation 40's proposal (case (c) without the line) is for the
     analyst.
  8. **"Entry updated" in one test:** after "Edit" and Save from an
     Entry screen pushed over the Map tab (`YearRanch`), `find.text`
     doesn't find the snackbar, though the tree has it; S03-10's test of
     the same path from Home finds it. The test checks the saved row
     instead. Not investigated further (no criterion of this story).
  9. **S05-3 AC8's rows 5 and 6 on a screen.** With entry links dated,
     no entry reaches a sheet over a view without its feature (design
     6.1). Until S05-11's "Add", those two rows of "Show" are reached
     only by an undated route (observation 40's path), which is how
     their widget tests now reach them. If the analyst closes
     observation 40 by opening an undated route as case (c), those two
     tests need S05-11's "Add" instead.

*Runs* (2026-12-06; the committed shards, two at a time, T4; logs
`dev-s05-7-*` in the session's scratchpad)

- `flutter analyze`: no issues. `dart format`: no change (1,080 files).
  `build_runner`: no generated code touched.
- Shard 1 of 3 (231 files): 3,033 passed, 7 skipped, 20m03s.
- Shard 2 of 3 (231 files): 2,860 passed, none skipped, 13m29s. Its
  first run failed S05-3 AC8's two tests above; after the change, run
  again with shard 3.
- Shard 3 of 3 (230 files): 3,123 passed, 5 skipped, 13m23s.
- In all: 9,016 passed, 12 skipped (the test host's, as before), none
  failed; 38 of them are this story's new tests. Shard 1 ran on the
  final code before a comment-only edit to `feature_details.dart`'s doc
  comment. The format test, S05-18's late-answer scan, S05-21's refusal
  scan, S05-23's import scan, the layers test and S04-43's guard and
  scan are among them.

**QA (round 7, 2026-12-06, on `5087479`)**

Done. AC1 to AC6 pass, with no defect (`docs/qa/sprint-05-report.md`,
"Round 7: S05-9 retest and S05-7").

- Both `AppRoutes.mapFeature` calls in `lib/` carry the entry's start
  date. QA checked the day before a move and the day of it.
- The picker's four groups are in order, a named feature always shows,
  and the groups regroup by the date. QA checked the year's ends, local
  dates and a leap-day move.
- The advice is a note on the form and the Entry screen, and Save never
  reads it.
- A photo's date is taken, else the entry's, else the day added. A
  feature that wasn't there gives no place: the position logged on site,
  else "No location" (reading 3, agreed). `photo_repository.dart`'s one
  line fills `addedAt` and writes nothing.
- AC5's reads store nothing. AC6 reads a deleted feature as
  `defaultPlacementFor`.
- **Observation 40: confirmed.** An entry dated after this phone's today,
  and a hand-made route, still open undated. QA pinned the first "(as
  built, observation 40)" for the analyst.
- **S05-3 AC8's two changed tests** still test AC8. Their undated route
  is observation 40's path, so they depend on its decision
  (observation 42).
- In `TZ=Australia/Sydney`, two of this story's tests fail because their
  fixtures assume CI's zones (observation 41). The app is right.

### S05-25 The writes refuse what no screen offers, and the filter store's old "Show" goes

Status: Done (QA Sprint 5 round 10)
Traces: MAP-9, MAP-17 (proposed, Q205), D11, D16, D40, D45, S04-31, S04-38; design 6.1 ("Where it's been"), 6.3; QA observations 31 to 33 (round 5); S05-3's handoff ("For S05-9 and the analyst")

Added on 2026-12-06 by "Observations triaged during v0.5.0". Plumbing in
`core/data/` and `core/domain/map/`, with no screen and no text: the
writes and the filter store come to say what design 6.1 and the screens'
criteria already say, before S05-8 and S05-6 call them.

**Acceptance criteria**

1. Given `MapFilterStore` (`core/data/map_filter_store.dart`), then
   `showFeature` is gone: nothing in `lib/` has called it since S05-3,
   whose `showHiddenFeature` applies design 6.3's "Show"
   (`showingInView`), while `showFeature` still applies S04-38's rule.
   The tests that call it (`map_filter_store_test.dart`'s S04-31 AC4,
   `map_filter_store_show_year_test.dart`'s S04-38 AC3, and one in
   `show_hidden_feature_round6_qa_test.dart`) go with it: each is removed
   only when a test of `showHiddenFeature` or `showingInView` has the same
   arrangement and asserts at least as much (merge on touch), and is
   otherwise rewritten against `showHiddenFeature`, with a dated note.
   S05-2 AC9's and S05-3 AC2's tests of the stored filter text stay.
   [unit]
2. Given a row with no shape this version can read (a "not there" row, or
   a shape it can't read, D16), then `offerFix` doesn't offer "Fix
   position" / "Fix the outline" for it, with no line (no screen shows
   such a row with its tools, S05-6 AC5), and `fix` on it, for a feature
   or the boundary, is refused as `WriteRefused` with the reason
   `invalid`, writing nothing. A place with a readable shape is offered a
   fix in every view, as S05-13 AC1. QA's "(as built, observation 33)"
   test of "Fix position" on a "not there" row is deleted and the refusal
   pinned (T3). [unit]
3. Given a replaced row (another row has its date and counts, S05-2 AC1),
   when `setDate` is called on it without a view ("Change date"), then it
   is refused as `WriteRefused` with the reason `invalid`, writing
   nothing: a replaced row takes "Remove this change" only (S05-6 AC6;
   design 6.1, "Where it's been"). This holds too when the row became
   replaced after its box opened (observation 31's "Change date" case).
   "Change date" on a row that counts still takes the rows it replaced
   with it (observation 27's fix), and `remove` on a replaced row is
   unchanged. QA's "(as built, observation 33)" test of "Change date" on
   a replaced row is deleted; the "Change date" half of QA's first "(as
   built, observation 31)" test becomes a test of the refusal, without
   "(as built)", and its "Remove this change" half keeps its name (T3).
   The tests that change a replaced row's date (QA's stored-row check in
   `place_writes_qa_test.dart`, and the developer's seeded AC6 test if it
   does) expect the refusal instead, with a dated note. [unit]
4. Given `addToYear` called with a `YearAdd` that no longer matches the
   rows and an invalid shape or year, then it is refused as `changed`, as
   every other write is (gone, then changed, then invalid: the library's
   order); the `offerYearAdd` comparison comes before the shape and year
   checks. QA's "(as built, observation 32)" test is deleted and the
   order pinned (T3). [unit]

**Notes for the developer**

- **Files:** `core/data/map_filter_store.dart`, `core/data/place_writes.dart`,
  `core/domain/map/placement_changes.dart` (`offerFix`, `offerFor`);
  tests in `test/core/data/` (`map_filter_store_test.dart`,
  `map_filter_store_show_year_test.dart`, `place_writes_test.dart`,
  `place_writes_qa_test.dart`), `test/core/domain/map/placement_changes_test.dart`
  and `test/features/map/show_hidden_feature_round6_qa_test.dart`.
- **Why refuse rather than allow** (QA observation 33). D40: a change
  starts from the place the map shows and never adds a place the user
  didn't state. Every place a view draws has a shape, so a "not there"
  row is never where a fix starts, and "fixing" it would put the feature
  back on days nobody was shown. A replaced row shows no dates of its own
  ("Replaced: another place has the same date."), so a date for it would
  make it count on days nobody was shown. Design 6.1's table gives those
  rows no such button, and S05-6 AC5 and AC6 follow it. S05-6's note that
  "Change date" is free is about the date chosen, not about which rows
  have the button (its notes, 2026-12-06).
- **The reason** is `invalid`, as S05-9 refuses an answer not offered and
  an answer asked about a replaced row (its handoff, "The refusals";
  D45). No screen sends these, so no message changes; S05-6 AC7 shows
  the tool's message for any refusal.
- `offerFix`'s refusal carries no `WhyNotOffered`: no screen shows it, so
  it has no line.
- `applyDate` keeps its rule for a replaced row (it moves alone) in the
  pure function; only the write refuses the call. S05-13 is `Done`; its
  notes record AC1's reading (2026-12-06).
- **Not here:** "Remove this change" on a replaced row whose replacing row
  went underneath (observation 31's first case) is the sync design
  pass's ("Out of scope for v0.5.0").
- Needs S05-9 `Done` (QA's retest of D05-2 and D05-3, `6de6ee4`) and
  S05-3 merged; before S05-8 (`addToYear`) and S05-6.

**Handoff (developer, 2026-12-06)**

Built on `87e4a00`. No screen, no text, no package, no schema. Every
criterion has a test, and each key rule was probed: broken, a test
failed, restored (below).

- **What changed (`app/lib/`):**
  - `core/data/map_filter_store.dart` (AC1): `showFeature` is gone, with
    its now unused import; a comment points to `showHiddenFeature`.
    `MapFilter.showing` (S04-38's rule, `map_filter.dart`) is left as it
    is: AC1 names only `showFeature` (see the reading below).
  - `core/domain/map/placement_changes.dart`:
    - `offerFix` (AC2): `Offered()` when the place shown has a shape
      this version can read (`Place.isDrawn`), else `NotOffered()` with
      no `WhyNotOffered`. That covers a "not there" row and a shape it
      can't read (D16) alike. `offerFor` follows.
    - `yearAddOn(history, year)` (AC4, new): `offerYearAdd`'s rows part,
      whatever year today is; `offerYearAdd` is now "a past year, then
      `yearAddOn`", unchanged in what it returns.
  - `core/data/place_writes.dart`:
    - `fix` (AC2) checks `offerFix` through a new
      `PlaceChange.offered(answer, view)` (the offer half of
      `checkAnswer`, which now calls it), with today's view: the offer
      is the same in every view, and `fix` has no view.
    - `setDate` with no view (AC3) refuses a replaced row
      (`c.shownPlace == null`) as `invalid` before its other checks. It
      runs inside `change()`, after gone and changed. A row that became
      replaced after its box opened still passes D40's check (the same
      dates, observation 31) and is refused here. `applyDate` is
      unchanged. With a view, a replaced row was already refused
      (`checkAnswer` reads `c.place`).
    - Doc comments: the library's list of `invalid` reasons,
      `setDate`, and `PlaceChange.place` (a replaced row takes "Remove
      this change" only).
  - `core/data/repositories/property_repository.dart` (AC4; not in the
    story's file list, but `addToYear` is `BoundaryPlaceWrites`' own):
    `addToYear` compares `yearAddOn(c.history, year)` with the add shown
    first (`changed`), then checks the shape and the year (`invalid`).
- **A reading on AC4 (for QA and the analyst).** The AC says "the
  `offerYearAdd` comparison comes before the shape and year checks".
  Comparing `offerYearAdd` itself first would make the year check dead
  code: `offerYearAdd` gives null for a year that isn't past, so every
  such call would be `changed`, and `invalid` for the year could never
  be reached. So the comparison uses `offerYearAdd`'s rows
  (`yearAddOn`), whatever year today is. A stale add is `changed`
  whatever its shape and year (the AC). With the add the rows give, a
  year that isn't past is still `invalid`, for example a property with
  no boundary asked for 2026. Nothing a screen sends changes: every box
  is on a past year, where the two functions agree (unit-tested).
- **Tests** (filed by unit, T1; no test file imports another, T2;
  shared helper in `test/support/`):
  - `test/core/domain/map/placement_changes_test.dart`: "S05-25 AC2"
    (two tests: a readable place is offered "Fix position" on today's
    map, 2023, 2026 and a date; a "not there" row and an unreadable
    shape aren't, in any view, with no line) and "S05-25 AC4"
    (`yearAddOn` and `offerYearAdd` agree on past years; `yearAddOn`
    answers for the current year too).
  - `test/core/data/place_writes_test.dart`, group "S05-25: the writes
    refuse what no screen offers":
    - AC2: `fix` on a "not there" row or an unreadable shape is
      `invalid` and writes nothing, for a feature and for the boundary;
      with stale dates it is `changed` (the library's order); a readable
      place off today's map, and today's, is fixed.
    - AC3: `setDate` with no view on a replaced row is `invalid` and
      writes nothing (2023, 2025 and no date; a feature and the
      boundary), also for a row that became replaced after its box
      opened. On the row that counts it takes the replaced row with it
      (observation 27). `remove` on a replaced row is unchanged.
    - AC4: a stale add is `changed` with a bow tie, a year that isn't
      past, both, or neither. A fresh add with a bow tie, or a year that
      isn't past (2026, 2027) on a property with no boundary, is
      `invalid`. A deleted property is `gone`. The fresh add is written.
      Nothing is written by any refusal.
  - `test/support/widget_ref_scope.dart` (new): `pumpRefScope`, a
    `ProviderScope` with a `WidgetRef` to call `showHiddenFeature` with.
- **Tests deleted, rewritten or changed** (each with a dated note):
  - AC1. No test of `showHiddenFeature` or `showingInView` had the
    arrangement of `showFeature`'s tests: the filter saved at the tap,
    another property's filter, the stored text, "No activity". So all
    seven were rewritten against `showHiddenFeature`, none removed
    unreplaced:
    - `map_filter_store_test.dart`'s S04-31 AC4 group (3) and
      `map_filter_store_show_year_test.dart`'s S04-38 AC3 group (3; the
      file is deleted, as it held only these) are now the group
      "S04-31 AC4, S04-38 AC3: showHiddenFeature saves the changed
      filter" in `test/features/map/show_hidden_feature_test.dart`.
      `showHiddenFeature` is a `features/map/` function (T1). Each test
      keeps its arrangement and assertions. Where the feeder is on the
      2026 map with no 2026 work, three tests now expect 2026 kept and
      "Only features with work logged" off (S05-3 AC8), where S04-38 set
      "Any year". The `watch` read runs in `tester.runAsync`: drift's
      stream doesn't emit in the test's fake time.
    - `show_hidden_feature_round6_qa_test.dart`'s "QA S04-31 AC4 (D6)"
      is rewritten in place (now a `testWidgets`), with the same
      expectation change.
    - S05-3 AC2's stored-text tests stay in `map_filter_store_test.dart`.
      S05-2 AC9's are in `map_filter_test.dart`, untouched.
  - AC2, AC3, AC4 in `place_writes_qa_test.dart` (T3; header updated):
    - Deleted: "(as built, observation 32)" and both "(as built,
      observation 33)" tests ("Fix position" on a "not there" row;
      "Change date" on a replaced row). Their group is gone. The
      refusals and the order are pinned by the S05-25 tests above.
    - Split: observation 31's first test. Its "Remove this change" half
      keeps its name ("(as built, observation 31)"), less the clause
      about "Change date". Its "Change date" half is now "QA S05-9 AC2,
      S05-25 AC3 (observation 31): …", without "(as built)", and expects
      the refusal with nothing written.
    - The AC5/AC6 stored-row check expects "Change date" on a replaced
      row to be refused (`setDate replaced refused`; features 230 and
      the boundary 69 over the seeds). Its floors now count that key and
      pin that `setDate replaced` never writes.
    - The AC1 rollback test: "setDate (a replaced row)" left its list of
      calls that write. It is pinned refused, through the failing writes
      too.
  - `place_writes_test.dart` (the developer's S05-9 tests):
    - "S05-9 AC4: a replaced row takes "Change date" and "Remove this
      change" only" is now "S05-9 AC4, S05-25 AC3: a replaced row takes
      "Remove this change" only (S05-6 AC6)", and expects the refusal.
    - "a line or an area that breaks today's rules …" asked
      `addToYear(YearAdd(null), year: 2026)` on a property whose 2026
      has a boundary. That is now `changed` (AC4), so its year case uses
      a property with no boundary and stays `invalid`.
    - The seeded AC6 test changes no replaced row's date, so it is
      unchanged.
  - "(as built)" count: three fewer (observation 32's one, observation
    33's two). Observation 31's "Remove this change" half and 34's stay
    until the sync design pass.
- **Probes** (each broke one rule, ran the tests, then restored it):
  - `offerFix` always offered: the domain AC2 test and the write AC2
    test fail.
  - `fix` without its offer check: the write AC2 test fails.
  - `setDate`'s replaced-row refusal off: six fail. They are the
    developer's AC3 and S05-9 AC4 tests, and QA's split observation 31
    test, rollback test and both stored-row checks.
  - `addToYear` checking the shape, or the year, before the comparison:
    the AC4 test fails (`invalid` where `changed` was expected).
  - `showHiddenFeature` applying S04-38's `MapFilter.showing` instead of
    `showingInView`: four of the seven rewritten AC1 tests fail. The
    other three expect the same under both rules.
- **How to verify:** from `app/`, `flutter analyze` (no issues), then
  `dart run tool/test_shards.dart --shard k --of 3 --run` for k = 1 to
  3. On this batch: shard 1 had 3,254 pass and 7 skipped (24:06),
  shard 2 had 2,861 pass and 1 skipped (21:26; 1 and 2 ran together),
  and shard 3 had 2,985 pass and 4 skipped (21:03). That is 9,100
  passing, every scan included, with no hang.
- **Readings for S05-8 and S05-6:**
  - S05-8: `addToYear` takes the `YearAdd` that `offerYearAdd` gave the
    box, on a past year. A stale one is `changed` before anything else,
    so a redrawn bad outline in a stale box says the dates changed.
    "Fix the outline" on a boundary row with no readable outline (D16,
    or a "No boundary from" row) is refused as `invalid`, so the screen
    shouldn't offer it there (`offerFix`).
  - S05-6: show "Fix position" where `offerFix(q).isOffered` (not on a
    "Removed" row or an unreadable one, AC5). Show "Change date" only on
    a row that counts: `history.placeWithId(id) != null`, so not on
    `history.replaced` (AC6). The write refuses both as `invalid`, and
    AC7's message covers it. "Change date" on a row that counts still
    takes the rows it replaced. "Remove this change" on a replaced row
    is unchanged.
- **For the analyst:** with `showFeature` gone, `MapFilter.showing`
  (S04-38's rule) has no caller in `lib/`. Its tests are
  `map_filter_show_year_test.dart` and
  `map_filter_show_year_round10_qa_test.dart`. That is the staleness
  observation 39 named, one level down. AC1 names only `showFeature`, so
  it stays. `map_data.dart` and `late_answer_scan_test.dart` still say
  "as `MapFilterStore.showFeature` did", in the past tense, which stays
  true. S05-13's "Fix position is always offered" test keeps its name:
  its place has a shape (the triage's reading 1).

**QA (round 10, 2026-12-06, on `de432e1`)**

Done. AC1 to AC4 pass, with no defect (`docs/qa/sprint-05-report.md`,
"Round 10: S05-25").

- `showFeature` is gone and nothing calls it. Its seven tests, rewritten
  against `showHiddenFeature`, keep their arrangements and assertions.
  The four on the 2026 map with no work now expect S05-3 AC8's rule.
  Nothing the deleted file pinned is lost.
- `fix` checks `offerFix` (`isDrawn`) through `PlaceChange.offered`,
  for a feature and the boundary. `setDate` with no view refuses a
  replaced row inside `change()`, a row that became replaced after its
  box opened included. `addToYear` compares `yearAddOn` first. Each
  refusal keeps the order gone, then changed, then invalid. QA checked
  this around every new refusal.
- `offerYearAdd` returns exactly what it did (checked against its old
  code over generated histories). No screen behaves differently.
- **The developer's reading on AC4: agreed** (observation 51 suggests
  the AC's wording).
- The three deleted "(as built)" tests each have a test of the
  opposite with the same arrangement. `pumpRefScope` is sound and
  nothing hung.
- QA added 6 tests: 4 in `place_writes_qa_test.dart` and 2 in
  `placement_changes_qa_test.dart`.
- **For the analyst:** observation 50 (`MapFilter.showing` has no
  caller in `lib/`; its tests are in four files) and 51. **For the
  architect:** observation 52 (design 6.3's "Always" for "Fix
  position").

*Analyst's note (2026-12-06, QA observation 51).* AC4 is read as built
and as QA agreed: the comparison that comes first is the rows' add,
`yearAddOn(history, year)`, which is `offerYearAdd` without its check
that the year is past. Comparing `offerYearAdd` itself would make the
year's check dead, since it gives nothing for a year that isn't past. On
every past year the two agree, and every box is on a past year, so no
screen sends anything different. No code change.

### S05-5 "No longer there", and "On the property since"

Status: Done (QA round 13, 2026-12-07)
Traces: MAP-3, MAP-4, MAP-16 (proposed, Q205), NFR-5, D3, D31, D38, O49 (questions 5 and 6), S04-34, D04-17, v0.4.0 observation 120 (AC8); design 6.1 ("On today's map": "Delete" still asks twice, "It's back" is its own box in every view), 6.3, 6.6, 6.11

Today's map and the current year only; S05-14 does a past year and a date.

As a landowner who took a feeder down, I want to mark it no longer there,
so that it stays on earlier years' maps with its entries and photos.

**Acceptance criteria**

1. Given a feature's sheet on today's map, then its button reads "Remove"
   and opens "Remove Feeder 4?", which offers "No longer there", with a
   date after the current place began and up to today (today by default),
   and "Delete", each with its line ("Texts and labels"), each at least
   48 dp ("Delete" then opens today's dialog, AC3). [widget]
2. Given "No longer there" saved, then the feature, its entries and its
   photos are kept; it is off today's map and on the maps of the years it
   was there; "Feeder 4 is off the map from …" shows with the date
   chosen; the advice shows when entries name it after the date.
   [widget]
3. Given "Delete" chosen, then the box closes and today's "Delete Feeder
   4?" dialog shows, its sentences and buttons unchanged (S03-10 AC6,
   S03-17 AC5, S04-36 AC3). "Delete" there is a soft delete with its
   photos and placements, the sheet closes, and entries name it "Feeder 4
   (deleted)"; "Cancel" returns to the sheet. [widget]
4. Given the feature form, then it has "On the property since", optional;
   with a date, the feature isn't on earlier years' maps; it counts for
   "Discard changes?" (D31). On an existing feature it changes the first
   place's date, and shows S05-13's advice when it passes a later place's
   date; cleared, the first place is "from the beginning" again. [widget]
5. Given a feature taken down earlier this year, shown with the current
   year chosen in "Filters", then its sheet says "Removed Jun 2, 2026"
   and offers "It's back". Its box, "Put Feeder 4 back on the map?",
   shows "From today. Earlier dates don't change.", "Change date" (after
   the "not there" date, up to today), the maps that change, "Put it
   back" and "Cancel". "Put it back" adds a placement from that date with
   the shape the feature last had, and "Feeder 4 is back from Dec 5,
   2026." shows. On a past year and on a date the button stays off until
   S05-14 turns it on (S05-3 AC7, S05-12 AC5). [widget]
6. Given a failed or refused write, then it shows over the sheet, which
   stays open (S04-34 AC7), with the tool's existing message: "The change
   couldn't be saved." for "No longer there" and "It's back", "The
   feature couldn't be deleted." for "Delete", "The feature couldn't be
   saved." for the form; the sheet closes only while its route is
   current (D04-17). [widget]
7. Given "Remove Feeder 4?" and "Put Feeder 4 back on the map?", then
   each is on S04-43's guard list with buttons at least 48 dp. [widget]
8. Given "Delete" confirmed in "Delete Feeder 4?" and its write running,
   when "Add photos" is tapped on the sheet before the write ends, then
   nothing opens, and when the write ends the sheet closes; no empty sheet
   is left open until Back. QA's "(as built)" test for v0.4.0 observation
   120 changes to expect this, with a dated note. *(Added on 2026-12-05
   from v0.4.0 observation 120.)* [widget]
9. Given "On the property since" moved past a "not there" row (S05-13
   AC7's advice), then the advice names that row as the removal: "That is
   after the removal on Jun 2, 2025, so the order of places changes."
   ("before" when it moves earlier); past a place it reads as built,
   "That is after the place from Mar 3, 2024, so the order of places
   changes." S05-6's "Change date" gets the same advice from the same
   function. QA's round 4 test that pins "the place from Jun 2, 2025" for
   a "not there" row changes with a dated note. *(Added on 2026-12-06
   from QA observation 22.)* [unit]
10. Given "Remove Feeder 4?" on today's map (or with the current year
    chosen in "Filters") on the day the place shown began (moved,
    changed or put back today, or added with "On the property since"
    today), then "No longer there" isn't offered, since no day after the
    place's own date is left (S05-13), and in its place the box shows
    "Feeder 4 has been here since today, so "No longer there" can be
    chosen from tomorrow." (for a line or an area, "Food plot 2 has had
    this shape since today, …"), then once "To change that, use "Where
    it's been"."; "Delete" is offered as before. The reason is the new
    `WhyNotOffered` kind that S05-8 AC11 adds to `offerNoLongerThere`.
    *(Added on 2026-12-07 from S05-5's reading 3; built in the batch
    that fixes D05-7 and D05-8, before QA's round on this story.)*
    [unit, widget]

**Notes for the developer**

- **Files:** `features/map/feature_sheet.dart` (`Future<void> _delete`
  and its `isCurrent`, `void _close`),
  `features/map/feature_form_screen.dart` (`_inputs` gains the date, D31),
  `core/domain/map/feature_details.dart` (texts; `deleteFeatureMessage`
  stays as it is, in today's dialog), `core/data/feature_service.dart`
  (through S05-9's writes).
- The box's line under "Delete" is only "It was a mistake. It goes from
  every year."; the dialog says what happens to the entries and photos
  (design 6.1, "Delete" still asks twice).
- "It's back" is always its own box, never an answer under "Change the
  2023 map?"; S05-14 turns the same button and box on for a past year
  and a date (design 6.1).
- If the "Remove" result needs a change in `map_screen.dart` (closing the
  sheet, the message), keep it small; Developer 1 holds that file in this
  step, and the second to merge takes the first.
- **AC8** (observation 120): today `_delete` sets `_closing` before the
  write, but "Add photos" isn't blocked by it; when the write ends with
  the "Add photos" sheet on top, the route isn't current, so it rightly
  doesn't pop, and the build, seeing `_closing`, schedules no close. The
  simpler of QA's two ways is chosen: "Add photos" does nothing while the
  sheet is closing (the other way, removing the route when it isn't
  current as the overview sheets' `closeSheet` does, is the developer's
  if the first turns out harder). The same holds for "No longer there"
  if its save closes the sheet. Pre-existing and trivial (the window is
  one local write); it joins this story because the story rewrites
  `_delete`'s flow.
- If S05-19 is built (step 0), the feature form's "On the property since"
  (AC4) is one more input given to its session.

**Handoff (developer, 2026-12-06)**

Built on `4bb56af`. Every criterion is `[unit]` or `[widget]` and has a
test; none is `[manual]`. No package, schema, stored name or stored
format change; `core/domain/` stays pure (only `formatting.dart` is newly
imported by `feature_details.dart`). `map_screen.dart` isn't touched.

- **What changed (`app/lib/`):**
  - `core/domain/map/placement_checks.dart` (AC9): `dateOrderAdvice`
    names a "not there" row passed as "the removal on Jun 2, 2025"
    ("after" or "before"); a place still reads "the place from …". The row
    named is the one the new date now sits next to (the last passed when
    later, the first when earlier); of two rows on one date, the one that
    counts is named. S05-6's "Change date" calls the same function.
  - `core/domain/map/feature_details.dart`: `RemoveTexts` ("Remove",
    "Remove Feeder 4?", "No longer there" and its line, "Delete" and its
    line, "It's back", "Put Feeder 4 back on the map?", its line, "Put it
    back", and the two messages). After "Change date" the lines read the
    date chosen in place of "today", as "It moved"'s does.
    `deleteFeatureTitle` and `deleteFeatureMessage` are unchanged.
  - `features/map/remove_box.dart` (new): `RemoveFeatureDialog` ("Remove
    Feeder 4?": "No longer there", its line, "Change date" with
    `offerNoLongerThere`'s limits, S05-13's `entriesOtherSideAdvice`; then
    "Delete" and its line; "Cancel") and `BackDialog` ("Put Feeder 4 back
    on the map?": its line, "Change date" with `offerBack`'s limits, the
    maps line from `changedDates(q, back)`, "Cancel", "Put it back"). Both
    use S05-4's `pickChangeDate`, `ChangeBoxCancel` and 48 dp buttons, and
    take the day picked only while the box is the route on top (D44).
    When "No longer there" isn't offered with a reason (already removed),
    the box shows S05-13's line and "To change that, use "Where it's
    been"." in its place, and offers "Delete" only.
  - `features/map/feature_sheet.dart`: the button reads "Remove"
    (`FeatureSheetTexts.remove`) and opens `_remove`, which asks about the
    place the view shows, taken as the box opens (D40). "Delete" then runs
    `_delete`, today's dialog, unchanged. `_noLongerThere` writes S05-9's
    `notThereFrom(…, view: question.view)`; `_back` writes `back`. Each
    marks the sheet closing during its write; on success the sheet closes
    (only while its route is current, D04-17) and the message shows in the
    Map tab; a failure or refusal says "The change couldn't be saved."
    over the sheet, which stays and works (AC6). "It's back" sits under the
    place line "Removed …" when `offerBack` offers it; it is off with
    "Remove" on a past year and on a date (`toolsOnIn`). AC8: `_addPhotos`
    does nothing while the sheet is closing.
  - `features/map/feature_form_screen.dart` (AC4): "On the property since",
    last on the form, after the location or size (read-only field, the
    picker with any day up to today, a clear button, "Leave blank if it has
    always been there." as its helper, and the advice under it). The
    picker's answer is used only while the form's route is current (D44:
    `SheetAsking`'s route token, so the wait passes S05-18's scan).
    A new feature saves through `addPlaced(since:)`. An edited feature's
    field shows its first place's date (the first place with a shape) and,
    only when it changed, saves through `FeatureService.update`. `_since`
    joins `_inputs` (D31). Its check is the write's: `whenThereProblems`
    for a new feature, `placementDateProblem` for an edited one.
  - `core/data/feature_service.dart`: `update(featureId, fields,
    {firstPlace, since})`: the fields and S05-9's `setDate` for the first
    place, named with the dates the form was shown (D40), in one
    transaction (drift nests the two writes' own), so a refused date
    writes nothing, the name included. Without `firstPlace` (the date
    unchanged) it is `MapFeatureRepository.update` alone, as before.
- **Tests** (T1, T2; no test imports another test file):
  - `test/features/map/feature_sheet_remove_test.dart` (new, 25): AC1,
    AC2, AC3, AC5, AC6 (failed and refused, both writes; "Delete" refused;
    the write ending after another property became current), AC7, AC8
    ("No longer there").
  - `test/features/map/feature_form_since_test.dart` (new, 10): AC4, AC6
    (the form), AC9 on the form.
  - `test/core/domain/map/placement_checks_test.dart`: AC9 (5).
    `test/core/domain/map/feature_details_test.dart`: the texts (3).
  - `test/support/system_bar_surfaces.dart` (AC7): rows for
    `_FeatureSheetState._remove` and `_FeatureSheetState._back`.
    `test/support/feature_helpers.dart`: `chooseDeleteInRemoveBox`.
  - Changed with dated notes: QA's observation 120 test
    (`late_answers_qa_test.dart`, AC8) now expects nothing to open and the
    sheet to close, and loses "(as built)"; QA's round 4 test that pinned
    "the place from Jun 2, 2025" for a "not there" row
    (`placement_checks_qa_test.dart`, AC9) now expects "the removal on".
    The tests that tapped the sheet's "Delete" now tap "Remove", then
    "Delete" in its box; the dialog and its assertions are unchanged
    (`feature_sheet_test.dart`, `feature_sheet_round11a_qa_test.dart`,
    `failed_writes_map_test.dart`, `s04_34_map_round25_qa_test.dart`,
    `late_answers_qa_test.dart`, `feature_photos_test.dart`,
    `feature_photos_round12b_qa_test.dart`, `feature_gallery_copy_test.dart`,
    `feature_photos_deleted_with_test.dart` and its round 9 and 11 QA
    files). `map_fixes_test.dart`, `map_on_date_test.dart` and
    `year_map_test.dart` check "Remove" off on a past year and a date.
    QA's `late_answer_scan_qa_test.dart` (observation 2) counts the
    feature form's three waits, not two (dated note). `save_busy_test.dart`'s
    held feature repository holds `addPlaced`, which the form now calls
    for a new feature (and `add` calls), instead of `add` (dated note).
- **Probes** (each broken, its tests seen failing, then restored): AC8's
  `_closing` check in `_addPhotos` (2 fail, QA's included); AC9's removal
  naming (7 fail); the D04-17 check after "No longer there"'s write (2
  fail); "It's back"'s failure shown in the Map tab instead of over the
  sheet (2 fail); "It's back" on with tools off (1 fails); `_since` left
  out of `_inputs` (1 fails); the form's write outside one transaction (2
  fail); the `_back` row taken off the guard list (the S04-43 scan fails).
- **Two findings of the first full run, fixed before the second:** the
  field first sat above the location, where QA's 2.0x text check (S03-9
  AC7, `add_point_round10b_qa_test.dart`) scrolled its helper half under
  the app bar and the contrast guideline read the app bar's color; it is
  now last on the form. And an edit that kept the date ran inside the new
  transaction, where `save_busy_test.dart`'s held `update` blocked the
  database and the test hung; such an edit no longer opens it.
- **How to verify:** `flutter analyze` (no issues); the shards below. On
  a phone: open a feeder's sheet, "Remove", "No longer there" (it leaves
  today's map; "Feeder 4 is off the map from …"); choose this year in
  "Filters" to see it "Removed …" with "It's back"; "Put it back".
- **Full run (T4, committed shards `--of 3`, 2026-12-06, after the two
  fixes below):** `flutter analyze` no issues. Shard 1: 233 files, 3,186
  passed, 9 skipped, 25:40. Shard 2: 233 files, 3,211 passed, 1 skipped,
  25:33 (1 and 2 together). Shard 3: 232 files, 2,894 passed, 2 skipped,
  12:20. 9,291 passed, 12 skipped, none failed.
- **Readings for QA and the analyst:**
  1. After a successful "No longer there" or "It's back" the sheet
     closes in every view, including the current year's, where the
     feature stays on the map. Success messages go to the Map tab
     (S04-32 AC1), which an open sheet covers; design 6.1 closes the
     sheet only for a feature that left the view, and is silent on the
     others.
  2. Today's "Remove" box shows no maps line: AC1 doesn't list one, and
     design 6.11 lists the maps line for a past year, a date, a fix from
     "Where it's been" and "It's back" only. The gap row "Maps that
     change: today's." names S05-5; if the analyst wants it under "No
     longer there" on today's map, it is one line from `changedDates`.
  3. Two cases have no line, by S05-13's offers: a place that began today
     (moved or put back today) can't take "No longer there" (no day after
     its date up to today), so the box offers "Delete" only; and a feature
     removed today can't take "It's back" (no day after the "not there"
     date), so the button doesn't show. "Where it's been" (S05-6) is the
     way to undo either.
  4. A new text with no row in "Texts and labels": the clear button's
     tooltip on "On the property since", "Clear date" (for a screen
     reader).
  5. A sheet opened for a feature the view hasn't (from an entry, with
     tools on) asks "Remove" about no place: the box offers "Delete" only.

**Handoff (developer, 2026-12-07): AC10**

Built with S05-8's AC10 and AC11 on `04ea35b` (S05-8's handoff of the
same day has the files, probes and runs). Status stays `Ready for QA`.
`[unit, widget]`, with tests; no package, schema or stored change.

- **What changed:** S05-8 AC11's new reason, `WhyNotOfferedKind
  .beganToday`, which `offerNoLongerThere` returns when the place shown
  began today on today's map or the current year
  (`core/domain/map/placement_changes.dart`), and its feature line in
  `whyNotOfferedLine` (`core/domain/map/placement_texts.dart`): "Feeder 4
  has been here since today, so "No longer there" can be chosen from
  tomorrow."; for a line or an area "Food plot 2 has had this shape since
  today, …". "Remove Feeder 4?" (`features/map/remove_box.dart`) already
  showed `whyNotOfferedLines` in place of "No longer there", so it now
  shows that line, then once "To change that, use "Where it's been".";
  "Delete" is offered as before. Only its doc changed.
- **Tests:** `test/features/map/feature_sheet_remove_test.dart`, group
  "S05-5 AC10" (4: Feeder 4 moved today, on today's map and with 2026
  chosen; an area added "On the property since" today; a place that began
  yesterday is offered with no line).
  `test/core/domain/map/placement_changes_test.dart`, group "S05-5 AC10,
  S05-8 AC11" (3: moved, put back and dated today, on today's map and the
  current year; a feature added today with no date is offered; the next
  day it is offered). `test/core/domain/map/placement_texts_test.dart` (1:
  the point, line and area texts and the closing line once).
- **Changed:** QA round 4's generated test in
  `placement_changes_qa_test.dart` expects the reason (dated note).
- **Probe:** `offerNoLongerThere` without the reason: the three Remove
  box tests of a place that began today fail, with the domain tests.
- **Reading:** S05-5's reading 3's second case (a feature removed today
  shows no "It's back") stays as the triage decided.
- **Runs:** S05-8's handoff of 2026-12-07: analyze clean, format clean,
  the three shards 9,400 passed, 12 skipped, none failed.

**QA (round 13, 2026-12-07, on `51eac7f`)**

Done. All ten criteria pass (`docs/qa/sprint-05-report.md`, "Round 13:
S05-5 and the S05-8 retest"); none is `[manual]`.

- **The form's one write.** `FeatureService.update` writes the fields and
  the first place's date in one transaction when the date changed, and
  the repository's update alone when it didn't. A refusal (`changed`,
  `gone`, a future date) or a field error writes neither. Nothing in the
  transaction waits on work outside it, so it can't hang on a phone;
  `save_busy_test.dart`'s hang was its own held write inside the
  transaction. "On the property since" is in the form's snapshot (D31,
  D42).
- **Observation 120's test** lost "(as built)" with a dated note and
  checks what AC8 asks.
- **Readings.** All five agreed (2 and 4 as the triage changed the
  texts; 3's first case is AC10, its second pinned by QA's test), and
  AC10's handoff reading agreed.
- **Observations** (not defects): 60, a 4 dp overflow of the Map tab's
  overlays while "… is off the map from …" shows for a 60-character name
  at 2.0x text on a 360 x 640 dp phone (`map_overlays.dart`, for the
  analyst); 61, the lines that name "Where it's been" while S05-6 may
  slip.
- **QA's tests** (13, T1, T2): `feature_service_test.dart`
  `group('QA S05-5 (round 13): …')` (6); `feature_form_since_test.dart`
  `group('QA S05-5 (round 13): …')` (2); `feature_sheet_remove_test.dart`
  `group('QA S05-5 (round 13)')` (5, one "(as built, observation 60)").
- **Runs:** see S05-8's QA note of the same round.

### S05-20 Map tools and a change of property

Status: Done (QA Sprint 5 round 11; D05-5 and D05-6 fixed)
Traces: MAP-3, USR-2, D25, D31, D43 (proposed, Q213, Q214), S04-5 AC3, S04-33 AC4, S05-4 AC7; review R3, section 6

What ends unsaved work asks first, at the place that ends it (D43).
Today a drawing in progress, or a "Move", is dropped with no question
when another property becomes current (from Home's picker, a reminder,
or an entry saved for another property), while a shape edit is asked
about even when going Home would have kept it (review R3's probes). The
Map tab is a branch the shell keeps, so leaving the tab loses nothing;
what ends a tool is another property becoming current.

As a landowner tracing a boundary point by point in the field, I want to
be asked before another property is opened, so that I don't lose the
drawing without a word.

**Acceptance criteria**

1. Given a drawing with at least one point, a "Move" whose point has
   moved, or a changed shape edit (a feature's or the boundary's), when
   another property is about to become current, whichever caller chose
   it (Home's picker, the Properties list, a reminder's Home route, an
   entry saved for another property, Add property's save), then one
   dialog asks first, naming the tool and the property ("Texts and
   labels", the review's stories). [widget]
2. Given "Keep editing", then the current property, the tool and the Map
   tab are as they were, and the tool has written nothing. [widget]
3. Given "Discard", then the tool ends, nothing is written, and the
   property changes as the caller asked. [widget]
4. Given a Home reminder for the **same** property, or the Map tab left
   for another tab, then nothing is asked about a tool, and on return all
   three tools are there as left. S04-33 AC4's tests, and S05-4 AC7's if
   S05-4 is built first, change for this, with dated notes. [widget]
5. Given a tool with nothing unsaved (a drawing with no point, a "Move"
   whose point hasn't moved, an unchanged shape edit), then nothing is
   asked and the property changes as today. [widget]
6. Given a tool running, then the Map tab's own title stays disabled
   (S04-5 AC3). [widget]
7. Given a changed form on the stack and a tool with unsaved work, when a
   Home reminder for another property is tapped, then the form is asked
   (D31) and then the tool, each once; "Keep editing" on either drops the
   navigation and leaves both as they were. [widget]
8. Given the new dialog, then it is on S04-43's guard list with buttons at
   least 48 dp. [widget]
9. Given a drawing with at least one point, a "Move" whose point has
   moved, or a changed shape edit, when the view shown is about to change
   (another year chosen in "Filters"; "Clear" on the filter bar while the
   current year is chosen; "Show" on a snack bar when it changes the
   year; a Map route that starts a visit to a date, such as an entry's
   "Location on map" tapped on another tab, or that ends one), then AC1's
   dialog asks first, with AC1's title for the tool. "Keep editing" leaves
   the view, the saved filter and the tool as they were, writes nothing,
   and drops the route (no visit begins and no sheet opens). "Discard"
   ends the tool, writing nothing, and then the view changes as asked. A
   tool with nothing unsaved (AC5) and the crosshair end with no
   question, as S05-3 and S05-12 built them. The tests that pin a view
   change ending a tool unasked (`year_map_test.dart`,
   `map_on_date_test.dart`) change with dated notes. *(Added on
   2026-12-06 from QA observation 5, S05-3's reading 3 and S05-12's
   readings 5 and 6; D43.)* [widget]
10. Given a tool with unsaved work, when a filter changes without changing
    the view shown (an activity or type chip, "Only features with work
    logged"), then nothing is asked, the tool goes on, and the filter is
    saved as today. *(Added on 2026-12-06, with AC9.)* [widget]

**Notes for the developer**

- **Files:** `core/app/form_guards.dart`, `core/app/current_property.dart`
  (`CurrentPropertySelector.select`, D25's one function: the question is
  asked there, so every caller is covered by one check),
  `core/app/notifications.dart`, `features/map/map_screen.dart` (the
  three tools register: `_drawing`, `_moving`, the shape edit's
  `_shapeGuard`; `didUpdateWidget`'s "every tool belonged to the last
  one").
- Needs S05-18 (the tool's run in the token) and S05-19 (registration by
  session, not `build`) merged, and Q213 answered "yes".
- **Assumption (analyst; part of Q213):** when the caller is a save that
  makes another property current (an entry saved for another property,
  Add property), what it saved stays saved whatever the answer; "Keep
  editing" drops only the change of property, and the form closes as
  after any save. AC7's order (forms first, then the tool) follows D31's
  stack order: the form is on top.
- D43 amends D25's "a change of property ends any tool in progress" to
  "…after asking, when the tool holds unsaved work". For the sync design
  pass: when the current property disappears, the fallback is selected
  through the same function (review section 8; "Out of scope").
- Not built if Q213 is "no": then step 5 is S05-10 alone, and Sprint 5's
  boxes are written on today's behavior.
- **A change of view (AC9 and AC10, added on 2026-12-06).** D43: what
  ends unsaved work asks first, at the place that ends it. The Map tab
  asks in one function that every change of the view shown goes through
  before it saves the filter or sets the visit, with AC1's question; the
  filter sheet gets it as a callback, so its year asks before the save.
  "Filters" stays on while a tool runs (unlike the title, S04-5 AC3),
  since its chips change no view; turning it off was weighed and not
  chosen, because a visit started by a link from another tab has to ask
  anyway. Until S05-10, no tool runs on a past year or a visit; S05-10
  AC9 extends AC9 to the year card's "Show today" and the visit card's
  button.

**Handoff (developer, 2026-12-06)**

Built on `78791c1`. Every criterion is `[widget]` and has tests (AC8's
guard-list row too); each key rule was probed (below). No package, schema,
stored name or stored format change. New texts: the four titles of "Texts
and labels" (the analyst's proposal, Q213); the text and buttons are the
forms' own (`DiscardTexts`).

- **What changed:**
  - `core/app/form_guards.dart`: `ToolGuard` (the tools' property, a pure
    `holds` query, and `ask`, whose "Discard" ends the tool writing
    nothing) and `ToolGuards` with `toolGuardsProvider`: `asksFor(id)`
    (pure) and `askBefore(id)`, which asks every tool on another property
    than `id` that holds unsaved work, or is null when there is nothing to
    ask. `FormGuards.mayReplaceStack({then})`: `then` is asked once every
    form has answered "Discard" and before any form's discard runs; its
    "Keep editing" tells each form asked it was kept and drops the
    navigation (AC7). The map's shape edit is no longer a `FormGuard`.
  - `core/app/current_property.dart`: `CurrentPropertySelector` takes the
    tools (`tools:`, optional, so tests' overrides ask nothing);
    `select(id)` asks `askBefore(id)` first and returns `Future<bool>`
    (false for "Keep editing": nothing written, the overview as it was);
    `askBefore(id)` is public for a navigation that asks other things
    first. `selectCurrentProperty` returns the same `bool`.
  - `core/app/notifications.dart`: `openNotificationRoute` takes
    `askBeforeProperty` (the selector's `askBefore`). Home's route for
    another property asks the tools as `mayReplaceStack`'s `then` (forms
    first, D31's stack order, AC7); a pushed route that names another
    property (a log form's, the Agenda's) asks before it is pushed.
    "Keep editing" drops the tap. `NotificationTaps` passes it.
  - `core/app/property_route.dart`: `OpensForProperty` takes a nullable
    `propertyId` (null does nothing) and follows a new one in
    `didUpdateWidget`; when `select` is kept it leaves the route
    (`leaveDroppedRoute`: pop, else Home). `lib/app.dart` now always wraps
    the Map route in it. **Why:** `/map` (bare) and `/map?propertyId=…`
    built different widget types at the page's root, so an entry's
    "Location on map" opened over a bare `/map` remounted the map state and
    dropped any tool unasked; AC9's link case couldn't be met without it.
  - `features/schedule/agenda_screen.dart`: the same leave when kept.
    `features/properties/properties_screen.dart`: the list stays when
    kept (no `go(home)`).
  - `core/domain/map/feature_details.dart` (pure): `ToolDiscardTexts`, the
    four titles.
  - `features/map/map_screen.dart`: the map registers one `ToolGuard` in
    `initState` and removes it in `dispose` (S05-19's rule: by State, not
    `build`; `_checkShapeGuard`, `_shapeGuard` and its two callbacks are
    gone). `_unsavedToolTitle` (null when nothing is unsaved: a drawing
    with no point, a "Move" not dragged, an unchanged edit, or a tool
    whose write runs: `_savingBoundary`, `_savingMove`, and the existing
    `_savingShape`). `_askToDiscardTool` asks and on "Discard" ends every
    tool itself (so it holds even when the Map tab, offstage, never sees
    the change: Riverpod pauses an invisible tab's listeners);
    `_askDiscardTool` is the new dialog. A question about the same work
    already showing ("Discard this drawing?", now shared through
    `_askingDrawing`, or "Discard changes to this shape?") answers for it,
    as D04-12 shares a form's; S05-4's boxes stay under the new question
    ("Keep editing" goes back to the box). **AC9:** `_askBeforeView(next)`
    is the one function: null when `next` is the view shown or nothing is
    unsaved. "Clear" and the year card's "Show today" go through
    `_saveFilterAsking`, the visit card's button through `_setVisitAsking`,
    a Map route's visit through `_openLink` (asked before the sheets close,
    the visit is set or the camera moves), the filter sheet through its new
    `askBefore` callback, and the snack bar's "Show" through
    `showHiddenFeature`'s new `askBefore`. `_viewChanged` stays as the net
    for what is left (a tool with nothing unsaved, the crosshair).
  - `features/map/filters_sheet.dart`: `askBefore`; `_set` asks, then
    `_apply` shows and saves (the old `_set`).
    `features/map/map_data.dart`: `showHiddenFeature(askBefore:)`; "Keep
    editing" saves nothing and is no failure (true).
- **Tests (new):** `test/features/map/tool_discard_test.dart` (AC1 by
  tool and by caller, the analyst's assumption with Add property's save,
  AC2 and AC3 by tool, AC4, AC5 incl. a write that runs, AC6, AC7, AC8,
  AC9 incl. a link from another tab and "Show", AC10);
  `test/core/app/form_guards_test.dart` (groups "S05-20: the map's tools"
  and "S05-20 AC7"); `test/core/app/current_property_selector_test.dart`
  (group "S05-20"); `test/support/discard_helpers.dart` gains
  `toolDiscardDialog`, `toolDiscardTitled`, `answerToolQuestion`,
  `toolGuardsOf`. AC8's row is in `test/support/system_bar_surfaces.dart`;
  the late-answer scan's table gains `map_data.dart showHiddenFeature #2`
  with its reason.
- **Tests changed, each with a dated note:** S04-33 AC4's group in
  `shape_edit_discard_test.dart` (and its header) and QA's two in
  `shape_edit_round24_qa_test.dart`; S05-4 AC6's reminder test and AC7's
  group in `place_change_box_test.dart` (AC7 split: another property asks
  S05-20's question, the same property asks nothing and keeps the edit);
  the view-change tests in `year_map_test.dart` (S05-3 AC5's drawing,
  QA's reading-3 "Edit shape") and `map_on_date_test.dart` (S05-12 AC4);
  S04-5 AC4's loop and its "Move Feeder 4 here?" test in
  `property_picker_test.dart`, QA's "Discard this drawing?" pair in
  `property_picker_qa_test.dart`; S04-19 AC6's "Move" and drawing tests in
  `notification_discard_test.dart`; QA's filter-sheet probe in
  `late_answer_scan_qa_test.dart` (the save moved to `_apply`; a probe for
  `_set`'s new wait added). None was weakened: each now pins D43.
- **Probes** (each broken, a test failed, restored): `select` not asking;
  the same-property rule; a drawing with no point counted; `then` ignored
  (AC7's "Keep editing"); the view function never asking (AC9) and asking
  for a view kept (AC10, "Clear"); "Discard" not ending the tool itself;
  the reminder's "Keep editing" not dropping the tap; the filter sheet not
  asking; the Map route's wrapper swap put back; the move's write counted.
- **How to verify:** `flutter analyze` (no issues); the shards below. On
  a phone: draw a line with a point, then pick another property on Home:
  the question names the drawing and the property.
- **Full run** (committed shards, `dart run tool/test_shards.dart --shard
  k --of 3 --run`, 1 and 2 together, then 3): shard 1 of 3, 3,013 passed
  and 4 skipped in 17:26; shard 2 of 3, 3,209 passed and 5 skipped in
  18:07; shard 3 of 3, 2,928 passed and 3 skipped in 19:13. 9,150 passed
  in all, every scan included; no shard hung. `flutter analyze`: no
  issues; `dart format`: no change.
- **Readings and assumptions:**
  1. The analyst's assumption is followed and tested with Add property's
     save: "Keep editing" keeps the new property saved and the form
     closed, and Home shows the property that was current. "An entry saved
     for another property" can't reach the question today: the log form
     for another property opens through `OpensForProperty`, which makes
     the property current (and so asks) when it opens; its save then
     selects the property already current. The save's `select` is the
     same function, so it would ask.
  2. AC9's "Clear" case can't change the view since D05-4 (`clearedFilter`
     keeps the year), so it asks nothing; it still goes through the one
     function, and a test pins that. "Show" can't change the year while a
     tool holds work today either (a new feature is on today's map and in
     the current year); its plumbing is tested directly.
  3. A box closed by a same-property reminder (D31's `closeRootPopups`)
     answers null, as "Cancel": Save's box goes back to the edit with its
     moves, but "Move Feeder 4 here?" puts the point back (S03-10 AC5's
     "Cancel"), so the "Move" is there on return without its drag. As
     built before S05-20; AC4 holds for the tool, not for that drag.
  4. A question already showing for the same work is shared (D04-12), so a
     reminder that comes while "Discard this drawing?" shows doesn't stack
     the titled question on it; that one dialog answers for both.
  5. A tool with nothing unsaved survives a change of property that the
     offstage Map tab never sees (A, then B, then A from Home): Riverpod
     pauses an invisible tab. As built before; a tool with unsaved work is
     always asked and ends itself on "Discard".
  6. `go` to a route outside the shell (`/schedule`, `/log/new`) replaces
     the shell and with it the Map tab's state, tools included, unasked.
     Pre-existing; only a cold start and tests use `go` there (reminders
     push), so it is left for the analyst.
  7. **For S05-10:** its tools register through the same `ToolGuard`
     (`_unsavedToolTitle` gains nothing new if they reuse `_moving` and
     `_edit`), and S05-20 AC9's function already covers the year card's
     "Show today" and the visit card's button (both go through it now; a
     test can't reach them until S05-10 turns tools on there). S05-10's
     boxes stack under S05-20's question as S05-4's do; its "Change date"
     picker too. `_savingMove` and `_savingShape` should also cover its
     writes ("It moved later", "Fix position").

**QA (round 9, 2026-12-06, on `ee9ba0d`)**

Failed QA on one major defect, D05-5, and one minor defect, D05-6
(`docs/qa/sprint-05-report.md`, "Round 9: S05-20"). AC1, AC2 and AC5 to
AC10 pass. AC3 and AC4 fail.

- **D05-5 (major; AC3, AC4).** Home's "Switch property" sheet calls
  `navigator.pop()` after `selectCurrentProperty` returns, without
  checking that it is still open (`property_switcher_sheet.dart:99`).
  - While S05-20's question, asked from that sheet, shows, a tapped
    Home reminder closes the sheet with the root popups (D31). That
    happens for the same property (the question closes as "Keep
    editing"), or for another property after "Discard" on the shared
    question.
  - The late pop then takes the app's last page off the stack. go_router
    asserts in debug. In a release build, going by go_router's code, the
    app is left with no screen.
  - Fix: pop only while the sheet is open, or close it before selecting.
    Then commit QA's two tests from `qa-s05-round9-d05-5-repro.dart.txt`
    in the session's scratchpad.
- **D05-6 (minor; AC4; the developer's reading 3).** A same-property
  Home reminder closes "Move Feeder 4 here?" as "Cancel", so on return
  "Move" is there without its drag, unasked.
  - Save's box over a shape edit keeps the moves in the same case.
  - Fix: keep the drag when the box is closed by the reminder, not by
    the user. Otherwise the analyst writes that exception into AC4.
  - QA's "(as built, D05-6)" test goes with the fix.
- The callers, the always-wrapped Map route and the changed tests were
  each checked; see the report. `ee9ba0d` keeps what round 8's test
  checked. QA added 11 tests to `tool_discard_test.dart` and renamed one
  "(as built)" test that S05-20 AC5 now asks for (T3). Observations 47
  to 49 are for the analyst; none needs the owner.

**Developer (2026-12-06): D05-5 and D05-6, in S05-10's batch** (on
`de432e1`; the status stays for QA's retest)

- **D05-5: fixed.** `core/widgets/property_switcher_sheet.dart`: a
  property's row takes the sheet's route before `selectCurrentProperty`
  and pops only while that route is still current (D44's check after the
  wait). A sheet closed meanwhile by a reminder's `closeRootPopups` pops
  nothing, so the app keeps its pages. The sheet's other rows don't wait.
  QA's two repro tests are committed, passing, in the switcher's own test
  file, `test/core/widgets/property_switcher_sheet_test.dart` (T1), on a
  fixture of their own (T2: `tool_discard_test.dart`'s `Ranch` can't be
  imported), with a third: with nothing asked, a choice still closes the
  sheet. Probe: the check removed, all three fail (the first two with
  go_router's "popped the last page" assertion).
- **D05-6: fixed.** "Move Feeder 4 here?" (`move_point.dart`) now closes
  with `MoveBoxClosed.canceled` for "Cancel", Back and a tap outside (a
  `PopScope` turns the last two into "Cancel"), and with null only when
  it is closed from outside (`closeRootPopups`). `_confirmMove` puts the
  point back only for "Cancel"; on null it keeps the drag, so after a
  same-property reminder "Move" is there as left, still unsaved, as
  Save's box keeps an edit's moves. QA's "(as built, D05-6)" test in
  `tool_discard_test.dart` is deleted (T3); two tests replace it: the
  reminder keeps the drag (and the box asks again on the next let-go),
  and "Cancel", Back and a tap outside still put the point back. Probe:
  the drag reset on null again, the first fails.

**QA (round 11, 2026-12-06, on `2956973`): Done.** D05-5 and D05-6 are
fixed (`docs/qa/sprint-05-report.md`, "Round 11: S05-10 and the S05-20
retest"). AC3 and AC4 now pass, and the other eight still do.

- **D05-5.** QA's two round 9 tests, now in
  `property_switcher_sheet_test.dart` on their own fixture (T2), fail on
  `de432e1` with go_router's "popped the last page" assertion and pass
  on `2956973`. QA added two: a reminder for a third property sharing the
  question ("Discard": no page popped, the reminder's property current),
  and "Keep editing" alone still closing the sheet once.
- **D05-6.** "Move Feeder 4 here?" and the past year's box keep the drag
  when a same-property reminder closes them, and put the point back for
  "Cancel", Back and a tap outside. The "(as built, D05-6)" test is gone,
  and its two replacements pass.
- Other pops after a wait, outside the Map tab, are observation 54.

### S05-10 Fixing a past year's map: "Move" and "Edit shape"

Status: Done (QA Sprint 5 round 11; AC11 is a phone check for the release)
Traces: MAP-3, MAP-15 and MAP-17 (proposed, Q205), NFR-5, D35, D40 (proposed; AC10 waits for it, Q204), O50, Q201; design 5.1 (P3), 6.1 ("On a past year's map", "On a date", "What the map shows afterward"), 6.10, 6.11; H8

As a landowner whose feeder stood by the creek in 2023 and is by the barn
now, I want to drag it to the creek on the 2023 map and say it moved
later, so that 2023 is right and today's map isn't touched.

**Acceptance criteria**

1. Given a past year, when "Move" on a point ends, then "Change the 2023
   map?" says the year is being changed and offers "Fix position" with the
   dates of the place shown, in 6.11's words for each of its four cases
   (both dates; a first day until today, with "Today's map changes
   too."; from the beginning to a last day; the only place), and the
   maps-that-change line. [widget]
2. Given the place shown runs past Dec 31 of the year (Q201's assumption),
   then "It moved later" is also offered, with "Change date" from Jan 1 of
   the next year to the place's last day or today, and its line names the
   dates that change and says later dates don't; given the place ended
   inside the year, then it isn't offered and the line "Feeder 4 was
   removed on Jun 2, 2023, so it didn't move after that." says why,
   followed by "To change that, use "Where it's been"." [widget]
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
   same way, with "the shape of Food plot 2" in each sentence. [widget]
7. Given any of these saved, then the map stays on the year, the camera
   doesn't move, and a message repeats the dates ("Feeder 4 was here
   until Dec 31, 2023.", "Food plot 2 had this shape until Dec 31,
   2023." or "Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2,
   2024."). [widget]
8. Given the map on a date (S05-12), then "Move" and "Edit shape" offer
   "Fix position" and "Fix the outline" only, with the dates of the place
   shown and the maps that change, under the tool's own title ("Move
   Feeder 4 here?" or "Save the new shape of Food plot 2?"); the same box
   shows when "Move" or "Edit shape" was started from "Where it's been",
   in any view (S05-6 AC4), titled "Change the 2023 map?" on a past year.
   [widget]
9. Given these boxes, then S05-4 AC6 and AC7 hold for them (only while
   current; "Cancel" back to the edit; a tapped reminder's "Discard"), and
   they are on S04-43's guard list with every button at least 48 dp.
   S05-20 AC9 holds for these tools too: while one holds unsaved work,
   the year card's "Show today" on a past year and the visit card's
   button on a date ask first *(added on 2026-12-06)*. [widget]
10. **Waits for D40 (Q204).** Given the place's dates changed while the box
    was open (rows written directly in the test), when an answer is
    tapped, then the write is refused, "The point couldn't be moved."
    shows (or the shape's message), nothing changes, the tool goes on
    with the drag kept, and the next box names the dates as stored now.
    [widget]
11. On the phone: the box at Android's largest text size on a small
    screen; every answer and "Cancel" can be reached. [manual]
12. Given a past year and a place shown that ends on Dec 31 of it because
    the feature moved on Jan 1 of the next year, then "Change the 2023
    map?" offers "Fix position" with the line "Feeder 4 moved on Jan 1,
    2024, so 2023 was its last year here." (for a line or an area, "Food
    plot 2 changed on Jan 1, 2024, so 2023 was its last year with this
    shape."), followed once by "To change that, use "Where it's been".".
    S05-13's offers give it as a reason of their own for "It moved
    later", "It wasn't there yet" and "No longer there", where they give
    no line today (S05-13's reading 3), so S05-14's "Remove" box shows it
    too, once. *(Added on 2026-12-06 from QA observation 24.)* [unit,
    widget]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart` (`Future<void> _confirmMove`,
  `Future<void> _saveEdit`), `features/map/move_point.dart`, and the box
  built for S05-4. S05-13 gives what is offered, the dates and the
  sentences; S05-9 the writes.
- The place shown (its id and dates) is taken from the view each time a
  box opens, before the first wait, never kept from an earlier box; it
  is what the write names (design 6.10).
- No message says "the dates changed": on one phone nothing the user can
  reach changes a place under an open box, so AC10's refusal is seen
  only in a test until sync, whose design pass gives it its type and
  words (design 6.10).
- If the owner answers Q201 "no", AC2 and AC3 go and nothing else moves.
- **With the review's stories** (added on 2026-12-05): AC9's "only while
  current" is S05-18's token, with the year or date in it, if S05-18 is
  built. S05-20 (Q213) runs just before this story, so AC9's tapped
  reminder follows S05-20: a reminder for another property asks its
  question, one for the same property asks nothing; under Q215's "time is
  short" fallback, S05-20 comes after this story and changes AC9's tests
  with a dated note.

**Handoff (developer, 2026-12-06)**

Built on `82f4ab1`, then rebased by hand on `de432e1` (QA round 9's test
and doc changes) with D05-5 and D05-6 fixed in the same batch (S05-20's
dated note above). Every `[unit]` and `[widget]` criterion has a test;
AC11 is `[manual]` and not done. D40 is accepted (O54), so AC10 is built.
No package, schema, stored name or stored format change; `core/domain/`
stays pure.

- **What changed (`app/lib/`):**
  - `core/domain/map/placement_changes.dart` (AC12, unit): a new reason,
    `WhyNotOfferedKind.lastYearBeforeMove` (the date of the move, the year
    shown). `offerMovedLater`, `offerNotThereYet` (when the place is the
    first) and `offerNoLongerThere` give it on a past year whose place
    shown ends on Dec 31 because the next place begins on Jan 1 after it
    (`_endsInTheYear`). A removal keeps its own lines; on a date there is
    still no line (S05-13's reading 7).
  - `core/domain/map/placement_texts.dart`: its line ("Feeder 4 moved on
    Jan 1, 2024, so 2023 was its last year here." / "Food plot 2 changed
    on Jan 1, 2024, so 2023 was its last year with this shape.");
    `laterUnchangedSentence` ("This changes … up to Dec 31, 2023. From Jan
    1, 2024 nothing changes.", for any subject, the boundary included);
    `changedLaterMessage` ("Feeder 4 was here until Dec 31, 2023.").
  - `core/domain/map/change_box.dart`: `ChangeBox` (`plain`, `movedOrFix`,
    `fixOnly`, `pastYear`) and `changeBoxFor(q, {fixOnly})`, the one rule
    for every view (past year: its own box; a date: "Fix position" alone;
    today: `todaysChangeBox`; a tool started for a fix: "Fix position"
    alone everywhere); `changeBoxTitle` ("Change the 2023 map?" on a past
    year, else the tool's own); `changeSavedMessage` (AC7: "It moved
    later"'s message, "Fixed …" off today's map or for a fix-only start;
    nothing on today's map); `ChangeBoxTexts.pastYearTitle`, `movedLater`,
    `movedLaterLine`.
  - `features/map/place_change_box.dart`: `ChangeAnswer.movedLater(date)`;
    `ChangeAnswers` lays out the box `changeBoxFor` gives. A past year:
    "It moved later" (when offered) with its line, the dated sentence,
    the maps that change, "Change date" (its limits from `offerFor`) and
    the advice; then "Fix position" with its sentence and maps; then, when
    "It moved later" isn't offered, the reason and "To change that, use
    "Where it's been"." once. `fixOnly` on `ChangeAnswers` and
    `ShapeChangeDialog`, whose title follows `changeBoxTitle`.
    `MoveBoxClosed` and `ChangeBoxCancel(result:)` are D05-6's.
  - `features/map/move_point.dart`: `MovePointDialog` takes `fixOnly`,
    titles itself by `changeBoxTitle`, and asks `changeBoxFor`; D05-6's
    `PopScope`.
  - `features/map/map_screen.dart`: "Move" and "Edit shape" start in every
    view (`_openFeature` no longer stops at `_toolsOff`). `_saveEdit` asks
    `changeBoxFor`. `_writePlace` writes "It moved later" through
    `places.movedLater(…, view: question.view)`. `_announceChange` shows
    the message after the write, with the dates the box named (D40); the
    view and the camera aren't touched. `_confirmMove` and `_saveEdit` are
    the same two waits as before (the late-answer scan's pins hold), with
    `_savingMove`/`_savingShape` set during the writes as S05-20 left
    them. D05-6's `_confirmMove` change.
  - `features/map/feature_sheet.dart`: "Move" and "Edit shape" are on in
    every view; "Delete" stays off on a past year and on a date (S05-14).
    "This map can't be changed yet." shows only for a feature that has
    neither "Move" nor "Edit shape" (reading 4).
  - Docs only: `toolsOnIn` (`map_views.dart`), `MapView.changeable`
    (`map_data.dart`) and `_toolsOff` now say they gate "Add", "Delete"
    and the boundary's tools.
- **Tests** (T1, T2):
  - `test/features/map/map_fixes_test.dart` (new, 45): AC1 (the box, its
    title, coordinates, sentence, maps and advice; the four cases), AC2
    ("It moved later" first, its lines; "Change date"'s limits, helper
    and the lines after a date; a place until today; a place removed in
    2023: no answer, its line and the closing line), AC3 (2022, 2023,
    2024, 2021, today's map, the derived column, the map on Dec 31, 2023
    and on Jan 1, 2024), AC4 (day by day from 2020 to today, and the
    years), AC5, AC6 (the box, "It changed later" written, an unchanged
    shape), AC7 (the four messages, the year card, the camera; today's map
    says nothing), AC8 (a visit's "Move" and "Edit shape", the visit
    kept; "Where it's been" starts in three views, at the dialog level),
    AC9 (the guard rows; 48 dp; another property under the box and under
    the picker; the view changed under the box; a reminder for Creek
    Place over each box; "Cancel" back to the edit, Save off only while
    the write runs; S05-20 AC5 during "It moved later"'s write; the year
    card's "Show today" for a dragged move ("Keep editing" and "Discard")
    and a changed edit; the visit card's button), AC10 ("It moved later"
    and "Fix the outline" refused when the dates changed under the box,
    the next box naming the stored dates; a date's "Fix position" refused
    with an `Exception` and a `WriteRefused`), AC12 (a point and an area),
    and the sheet in a past year (reading 4).
  - Unit (AC12, and the texts): `placement_changes_test.dart` (+5, group
    "S05-10 AC12"), `placement_texts_test.dart` (+3), `change_box_test.dart`
    (+6, group "S05-10").
  - `test/support/system_bar_surfaces.dart`: four rows (AC9), one for each
    new box, sharing the two `showDialog` keys they are shown by
    (`_confirmMove`, `_saveEdit`; reading 7).
  - **Changed, each with a dated note** (what S05-10 changes): S05-13's
    "no line" for a Jan 1 move, in `placement_texts_test.dart` and QA's
    `placement_changes_qa_test.dart` (now AC12's line, once); S05-3 AC7's
    two sheet tests in `year_map_test.dart` and S05-12 AC5's two in
    `map_on_date_test.dart` ("Move" and "Edit shape" on, "Delete" still
    off, no "can't be changed" line). None was weakened.
- **Probes** (each broken alone, its tests run, restored; logs
  `dev-s05-10-probe-*.log`, script `dev_s05_10_probe.py`): AC12's line
  dropped: 7 failed; a past year asking "Fix position" alone: 19; "It
  moved later" written as a fix: 6; the title not naming the year: 12;
  no "Fixed …" message: 4; the dates read again at the write (D40): 2;
  the check after the Move box removed: 3; "Move" off again on a past
  year: 27; the sheet's line always on a past year: 2; D05-5's check
  removed: 3; D05-6's drag reset on null: 1.
- **How to verify:** `flutter test test/features/map/map_fixes_test.dart
  test/core/domain/map/ test/core/widgets/property_switcher_sheet_test.dart`.
  On a phone: choose 2023 in "Filters", "Move" a feeder that moved in
  2024, then "It moved later"; the 2023 map shows the new place and
  today's map doesn't change.
- **AC11 (manual), not done.** On a small Android phone (about 360 x 640
  dp) at the largest text size in Android's display settings: a property
  with a feeder that moved on a later date and a food plot whose outline
  changed later. In "Filters" choose an earlier year; "Move" the feeder
  and let go; in "Change the 2023 map?" scroll to and tap each of "It
  moved later", "Change date", "Fix position" and "Cancel" (once each,
  reopening the box). Repeat with "Edit shape" on the food plot and
  Save, and with "Move" on the map on a date (an entry's "Location on
  map"). Record the phone, Android version and text size, and whether
  any button couldn't be reached or was cut off.
- **Readings and assumptions:**
  1. *"Says the year is being changed"* (AC1): the title, "Change the 2023
     map?", says it; no other line is added.
  2. *Order:* "It moved later" first, then "Fix position" (design 6.1's
     table), 24 dp apart; each answer's lines are under its button. A
     past year's lone "Fix position" keeps that order (button, then its
     sentence), while a date's keeps S05-4 AC8's (sentence, maps,
     button). The reasons come last, under the answers.
  3. *AC12's line* is given only when the next place begins exactly on
     Jan 1 after the year; a place that otherwise ends in the year without
     a removal (only stored dates that aren't real dates can make it, D16)
     still has no line.
  4. *The sheet on a past year or a date:* "This map can't be changed
     yet." would be untrue beside "Move", so it shows only for a feature
     with neither "Move" nor "Edit shape" (an area of several parts, a
     shape this version can't read). "Delete" is off there with no line
     until S05-14.
  5. *"Where it's been"* (AC8's second half) doesn't exist yet: the
     dialogs take `fixOnly` and `changeSavedMessage` takes `fixOnly`, and
     their tests pump the dialogs directly. S05-6 starts the tools for a
     fix and passes it to both, and to the message (`_announceChange`
     needs the flag then).
  6. *The message* comes after the write, while the same tool run and
     view are current; a write that ended under another property or view
     says nothing (a failure still says so, as before).
  7. *Guard rows:* the new boxes are the same two `showDialog` calls
     (`_confirmMove` with `MovePointDialog`, `_saveEdit` with
     `ShapeChangeDialog`), so the scan finds no new call site; four named
     rows share those keys, as the list allows.
  8. *"Change date"'s first day* on a past year is Jan 1 of the next year
     (`offerMovedLater`), and its initial day the answer's default.
- **For S05-11 and S05-14 (a past year's "Add" and "Remove"):**
  - `toolsOnIn` and `_toolsOff` now gate only "Add" (S05-11: `_openAddSheet`,
    `_onLongPress`, `MapView.changeable`'s "Add" button), "Delete" on the
    sheet (S05-14) and the boundary's tools (S05-8). When S05-14 turns
    "Remove" on, the sheet's `changeable` and `_CantBeChanged` can go.
  - `changeBoxTitle`/`ChangeBoxTexts.pastYearTitle` give "Change the 2023
    map?"; `whyNotOfferedLines` already gives S05-14 AC1's lines with
    AC12's reason once (it removes repeats), since "It wasn't there yet"
    and "No longer there" give it too.
  - `laterUnchangedSentence(BoundarySubject(), …)` is the boundary's "It
    changed later" sentence for S05-8.
  - D05-6's `MoveBoxClosed` is "Move"'s only; a new box that must tell a
    user's "Cancel" from a close by a reminder can do the same.
- **Runs** (the final tree, with D05-5 and D05-6; the committed shards,
  `dart run tool/test_shards.dart --shard k --of 3 --run`, T4; QA's round
  10 ran beside them, so the times are long): `flutter analyze`: no
  issues. `dart format --set-exit-if-changed lib test`: no change.
  `build_runner`: no generated code touched.
  - Shard 1 of 3 (232 files): 3,219 passed, 8 skipped, 28m35s.
  - Shard 2 of 3 (232 files): 3,106 passed, 2 skipped, 22m46s. Its first
    start never ran (the shell that was to start it hung before writing
    anything); it was stopped and started again on its own.
  - Shard 3 of 3 (232 files): 2,917 passed, 2 skipped, 13m50s.
  - In all (696 files): 9,242 passed, 12 skipped, none failed; every scan
    among them (the late-answer scan, the refusal scan, the import scan,
    S04-43's guard with the four new rows, the format test). Logs:
    `dev-s05-10-shard{1,2,3}.log` in the session's scratchpad.

**QA (round 11, 2026-12-06, on `2956973`): Done.** Every `[unit]` and
`[widget]` criterion passes (`docs/qa/sprint-05-report.md`, "Round 11:
S05-10 and the S05-20 retest"); AC11 is a phone check for the release,
with the developer's steps.

- **Checked:** "Move" and "Edit shape" are on on a past year and a date;
  "Delete" and "Add" stay off. The box's order: "It moved later", then
  "Fix position", then the lines that say why. Its dates and maps are
  `changedDates`' and `MapYears`' for the place the view shows, kept
  from before the box opens (D40). The writes go through
  `places.movedLater(…, view:)` or `places.fix`, and a refusal keeps the
  drag. The token is checked after each wait. `_savingMove` and
  `_savingShape` cover the writes. AC12's line shows only for a move on
  Jan 1 after the year. "Show today" and the visit card ask first. The
  four guard rows and the changed tests (each with its dated note) are
  sound. The developer's readings 1 to 8 are agreed.
- **QA's tests (10):** `map_fixes_test.dart`'s `group('QA S05-10 (round
  11)')` (8: the past year's boxes closed by "Cancel", Back, a tap
  outside and a reminder; the 2024 and 2021 maps' boxes and "It moved
  later" from Jan 1, 2025; "Change date" on the place's last day; the
  visit card during a "Move"; the box at 2.0x text on a 360 x 640 dp
  phone) and `placement_changes_qa_test.dart`'s `group('QA S05-10 (round
  11): AC12's line')` (2, over 400 generated histories).
- No defect. Observation 53 (design 6.11's "not offered" table) is for
  the architect.

### S05-11 A past year's map: "Add"

Status: Done (QA round 14, 2026-12-07)
Traces: MAP-16 and MAP-17 (proposed, Q205), NFR-5, D31, D35, D40 (proposed; the dates shown), O50, S04-30, S04-47, Q203; design 6.1 ("On a past year's map"), 6.10, 6.11

As a landowner, I want to add a feeder that stood only in 2023 to the 2023
map, so that the 2023 map and its entries read right.

**Acceptance criteria**

1. Given a past year, when "Add" opens the feature form, then it ends with
   "When was it there?": "On the property since" filled with Jan 1 of that
   year (it can be cleared), "Still there today" on, and, with it off,
   "Taken down on" filled with Jan 1 of the next year (Q203's assumption).
   A line under them says which maps the feature will be on (the box's
   sentence without the name: "It will be on the map from Jan 1, 2023
   until today: the maps of 2023 to 2026, and today's."), and shows
   "With these dates it won't be on the 2023 map." when the dates keep it
   off the year shown. [widget]
2. Given a date in the future, or "Taken down on" not after "On the
   property since", then Save is blocked with the field's message ("Date
   can't be in the future", "Choose a date after the day it was put
   in"). Given the write fails or is refused, then "The feature couldn't
   be saved." shows and the form stays. [widget]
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
8. Given the map on a date (S05-12), then "Add" isn't offered. [widget]
9. Given "Add to the 2023 map?", then it is on S04-43's guard list with
   buttons at least 48 dp. [widget]
10. Given a past year's "Add" whose dates keep the feature off the year
    shown (AC1's "With these dates it won't be on the 2023 map."), when
    the map says "Feeder 9 added. Your filters hide it." with "Show",
    then "Show" follows design 6.3's rows 5 and 6: a feature on today's
    map sets "Any year", and one not on today's map sets the last year
    it was there. S05-3 AC8's two tests of those rows in
    `year_map_test.dart` ("… not there that year and on today's map …"
    and "… nor on today's map …") move onto this path, each with a dated
    note and keeping its assertions on the saved filter; they no longer
    reach the sheet by a route with no date, which S05-27 changes.
    *(Added on 2026-12-06 from QA observation 42.)* [widget]

**Notes for the developer**

- **Files:** `features/map/feature_form_screen.dart` (the section, `_inputs`,
  and the box asked after the fields are checked and **before**
  `_saving`), `core/app/app_routes.dart` (`newMapFeature` gains the year),
  `app.dart`, `features/map/map_screen.dart` (`_pushForm`,
  `void _announceAdded`), `features/map/add_sheet.dart` (turning "Add" on
  for a past year). The busy guard: `busy;` and `bool refusesPush` in
  `core/app/form_guards.dart`.
- AC8 needs S05-12 merged (the date view); the build order has it.
- If the box were asked inside `_save` as built, the form would say
  "Saving…" and drop reminders for as long as the box stayed open (6.10).
- The feature's rows (its first placement with the derived id, and a "not
  there" row when taken down) are one write (S05-1 AC4).
- **If S05-19 is built** (step 0), the box is the session's question phase
  (S05-19 AC7), between the check and the write, not a hand-made step
  before `_saving`, and AC3's "isn't busy" holds by construction; the
  dates (AC4) are inputs given to the session.
- *(Added on 2026-12-06, S05-9's reading 5.)* Pass the pickers' dates as
  they are. Since D05-2's fix (`6de6ee4`, QA's retest pending),
  `whenThereProblems` reads "On the property since" and "Taken down on"
  by their own fields (D2), as `addPlaced` does, so the form needs no
  `calendarDate`, and AC2's "Choose a date after the day it was put in"
  holds in a zone ahead of UTC too. QA's D05-2 test in
  `placement_checks_qa_test.dart` pins the function.
- *(Added on 2026-12-07, QA observation 57.)* With "Add" on for a past
  year, "Property boundary" shows on a year whose map has no boundary
  while another year has one (`_openAddSheet`'s `hasBoundary` reads the
  view since S05-8), and its Save asks S05-8's "Add to the 2023 map?"
  with the line for its dates ("… up to Dec 31, 2023: the maps of 2023
  and earlier." or "… from Jan 1, 2023 until today: …"). Test both from
  "Add"; they replace QA's "(as built, observation 57)" test in
  `boundary_change_box_qa_test.dart` (T3).

**Handoff (developer, 2026-12-07)**

Built on `eb0fcf3` (S05-5 and S05-8 merged). Every criterion is `[unit]`
or `[widget]` and has a test; none is `[manual]`. No package, schema,
stored name or stored format change; `core/domain/` stays pure. S05-19 is
built, so the box is the session's question phase (`FormSession.save`'s
`confirm`), not a step before `_saving`.

- **What changed (`app/lib/`):**
  - `features/map/feature_form_screen.dart`: the route's year is read
    once as the form opens (`readFormYear`). A new feature's form on a
    past year ends with "When was it there?" (AC1): "On the property
    since" filled with Jan 1 of the year (clearable, no "Leave blank…"
    helper, which 6.11 puts on today's form), the "Still there today"
    switch, and with it off "Taken down on" (Jan 1 of the next year; its
    picker offers the days after "since" up to today, `PastYearAdd`), then
    the line "It will be on the map …" and the advice "With these dates it
    won't be on the 2023 map." (`addOffYearAdvice`). Both fields are
    checked by `whenThereProblems`, as `addPlaced` checks them (AC2); a
    new "since" re-checks "Taken down on" at once. Save's `confirm` is
    `_askYearAdd`, "Add to the 2023 map?" (`FeatureYearAddDialog`: the line
    with the name, the advice when the dates keep it off the year,
    "Cancel" and "Add", 48 dp), asked after the check and before the
    write, and the write passes `takenDown` to `addPlaced` (the feature,
    its first place and the "not there" row in one transaction, AC3).
    `_stillThere` and `_takenDownSaved` (the date only while the switch is
    off) join `_inputs`; the dates are filled in before the snapshot
    (AC4). `NewFeatureSaved` carries the year. "Edit" from a past year
    shows "Name, type, activity and notes are the same in every year."
    at the top of the form (AC7); its "On the property since" still
    changes the first place's date, as built by S05-5.
  - `core/app/app_routes.dart`, `app.dart` (AC6): `newMapFeature(…,
    year:)` and `editMapFeature(id, {year})` carry `year`
    (`formYearParam`); the routes pass the text to the form.
  - `core/domain/map/feature_form.dart` (AC6): `readFormYear(text,
    today:)`: four digits, 1000 to 9999 as a saved filter's year reads,
    before today's year; anything else is null (today's form).
  - `core/domain/map/placement_texts.dart` (AC1, AC3): `yearAddLine(who,
    dates)`, the box's sentence with the name and the form's with "It".
  - `core/domain/map/map_views.dart` (AC8): `addOnIn(view)`: "Add" is on
    in every view but a date. `toolsOnIn` is unchanged and now documents
    only the sheet's "Remove" and "It's back" (S05-14's).
  - `features/map/map_screen.dart`: `_toolsOff` became `_addOff`
    (`addOnIn`), used by `_openAddSheet` and `_onLongPress`; `_pushForm`
    passes the past year in view (`offerPastYearAdd`); `_announceAdded`
    says "Feeder 9 added to the 2023 map." for a past year's "Add" shown
    by the view, and otherwise "… added. Your filters hide it." with
    "Show", as built (6.3's table, `showingInView`). Two comments in
    `build` and `_MapBody` follow. `features/map/map_data.dart`:
    `MapView.changeable` is `addOnIn(shown)`.
  - `features/map/feature_sheet.dart` (AC7): `_edit` takes the view and
    names a past year in the route.
  - `add_sheet.dart`, named in the notes, needed no change: the gate is
    `_addOff` and `MapView.changeable`.
  - `features/map/map_overlays.dart` (found by the full run): with "Add"
    on, its button shows on a past year too, and QA's S05-10 AC11 test
    (`map_fixes_test.dart`: 360 x 640 dp, 2.0x text, a 60-character name
    in "It moved later"'s message) saw the overlays' column 4 dp too short
    for it under the tall snack bar ("A RenderFlex overflowed"). The same
    holds on today's map under any snack bar that tall. The action now
    steps aside while the snack bar leaves it less than its 56 dp and 8 dp
    margin (`_actionHeight`), and is back when the snack bar goes; with
    room, the layout is unchanged.
- **Tests** (T1, T2; no test imports another test file):
  - `test/features/map/feature_form_past_year_test.dart` (new, 27): AC1
    (5), AC2 (5: "since" and "Taken down on" in the future, "Taken down
    on" not after "since", the write failed and refused), AC3 (6: the box
    and one write still there and taken down, "Cancel", not busy with
    Save off and Back closing the box, a pushed reminder not dropped, a
    Home reminder's "Discard"), AC4 (2), AC6 (5 hand-made years), AC7
    (2), AC9 (2).
  - `test/features/map/year_map_test.dart`: AC5 (3, a line drawn on 2023
    included), AC8 (1); AC10, S05-3 AC8's two tests moved onto a past
    year's "Add" (dated notes, filter assertions kept); S05-3 AC7's "Add
    is off" test now expects "Add" on and the past year's form (dated
    note).
  - Unit: `test/core/domain/map/feature_form_test.dart` (AC6, 3),
    `test/core/app/app_routes_test.dart` (new; AC6, AC7, 2),
    `test/core/domain/map/placement_texts_test.dart` (AC1, AC3, 3),
    `test/core/domain/map/map_views_test.dart` (AC8, 1).
  - `test/support/past_year_add_helpers.dart` (new): the form's finders
    and steps, and `addOnPastYear`. `test/support/feature_helpers.dart`:
    `enterPickerDate`. `test/support/year_map_helpers.dart`:
    `YearRanch.open(features:)`. `test/support/system_bar_surfaces.dart`
    (AC9): the row `_FeatureFormState._askYearAdd`.
  - `test/features/map/map_overlays_test.dart`: the group "S05-11: the
    action under a tall snack bar" (2): the first failed before the
    `map_overlays.dart` fix ("overflowed by 4.0 pixels"), as QA's S05-10
    AC11 test did; `pumpOverlays` takes an `action` and a snack bar
    height.
  - Changed with a dated note: QA's `late_answer_scan_qa_test.dart`
    (observation 2) counts the feature form's five waits, not three.
    QA's "(as built, observation 37)" test in `map_overlays_test.dart`
    moves to QA's other measured case (today's filter bar at 2.0x, 320 x
    568 dp, offline): with "Add" on, the 2023 map shows its button, the
    cards' column ends above it (302 dp, was 366), and the 2023 card's
    "Clear" at 1.3x is cut below the column's end, so no longer whole
    under the chip (reading 7). Its name keeps "(as built, observation
    37)"; the observation is still open.
- **Probes** (each broken, its tests seen failing, then restored): the
  box asked inside the write instead of the question phase (3 fail: not
  busy, pushed reminder, Home reminder); `_stillThere` and
  `_takenDownSaved` out of `_inputs` (1); `takenDown` not passed to
  `addPlaced` (2, AC10's included); `readFormYear` taking the current
  year (3); `_announceAdded` without the year's message (2); `addOnIn`
  on a date (3, S05-12's included); `_edit` without the year (1); the
  guard-list row removed (the S04-43 scan fails and names it);
  `_pushForm` without the year (7); "the 2023 map only" lost from
  `yearAddLine` (3); the overlays' room check absent (before the fix:
  the new overlay test and QA's S05-10 AC11 test fail with the 4 dp
  overflow). One probe found nothing: removing `asked.still`
  after the box passes the scan, because the next statement is a
  `return` (QA S05-18 observation 1's case); the session's own
  `current()` check drops a late answer anyway.
- **Sydney:** the changed date tests (`feature_form_past_year_test.dart`,
  `year_map_test.dart`, `feature_form_test.dart`,
  `placement_texts_test.dart`, `map_views_test.dart`,
  `app_routes_test.dart`) pass with `TZ=Australia/Sydney` (129 tests);
  the form's tests read today from the clock in the local zone.
- **How to verify:** `flutter analyze` (no issues); the shards below. On
  a phone: choose 2023 in "Filters", long-press the map: the form ends
  with "When was it there?"; turn "Still there today" off, Save: "Add to
  the 2023 map?"; "Add": "Feeder 9 added to the 2023 map." (or "… Your
  filters hide it." with "Show").
- **Full run (T4, committed shards `--of 3`, 2026-12-07, after the two
  fixes below):** `flutter analyze` no issues; `dart format` unchanged.
  Shard 1: 234 files, 3,029 passed, 0 skipped, 21:58. Shard 2: 234
  files, 2,914 passed, 3 skipped, 21:53 (1 and 2 together, beside
  another worktree's run). Shard 3: 234 files, 3,463 passed, 9 skipped,
  14:45. 9,406 passed, 12 skipped, none failed.
- **Two findings of the first full run, fixed before the second:** QA's
  "(as built, observation 37)" test (shard 1), whose layout the "Add"
  button on a past year changes (moved, above); and QA's S05-10 AC11
  test (shard 3), the overlays' overflow under a tall snack bar
  (`map_overlays.dart`, above).
- **Readings for QA and the analyst:**
  1. AC6's "a past year the app offers" is read as a past year the Map
     tab can show: four digits, as a saved filter's year reads, before
     today's year. Not only the years "Filters" lists today: a year saved
     earlier that the list no longer offers still shows, with its chip,
     and "Add" on it must open its form.
  2. The box shows, under its line, the same advice the form shows when
     the dates keep the feature off the year ("With these dates it won't
     be on the 2023 map."): AC3 names the dates and the maps; the advice
     is 6.3's and adds no text.
  3. Texts the story doesn't give, all following the boundary's
     `boundaryYearAddLine`: with "On the property since" cleared, "… up
     to Dec 31, 2022: the maps of 2022 and earlier." and "… in every
     year, today's included."; a feature from a day of the current year,
     "… the 2026 map, and today's.". `yearAddLine` and
     `boundaryYearAddLine` now share a pattern; S05-8's function is left
     as it is while QA verifies it, and could call `yearAddLine("The
     boundary", …)` later.
  4. "Taken down on" has no clear button (it is needed while the switch
     is off). When no day is left after "since" (put in today), a tap
     shows "Choose a date after the day it was put in" instead of a
     picker with no day. The date keeps the day last chosen when the
     switch goes on and off again; while on, it is neither in the
     snapshot nor written.
  5. AC7's line is the form's first line, above Type. "Edit" from a date
     (S05-12) has no line: AC7 and design 6.1 name a past year.
  6. AC10's second test was `MapFilter(year: 2024)` (Feeder 2 had work in
     2024); a new feature has none, so "Show" also turns the switch off
     (6.3, under the table): `MapFilter(year: 2024, onlyWithWork:
     false)`.
  7. For observation 37 (the architect's): "Add" on a past year puts its
     button on the 2023 map, and the status cards' column ends above it,
     as on today's map. Of QA's two measured cases, the first (the 2023
     card's "Clear" at 1.3x) no longer has a whole "Clear" under the
     chip; the second (today's filter bar at 2.0x) is unchanged. Measured
     at 320 x 568 dp from 1.0x to 2.0x on the 2023 card, the chip now
     covers the center of a cut "Clear" at 1.15x (and at 360 x 640 dp,
     1.5x); a tap there scrolls, as S05-15 AC2 builds.
- **For S05-14:** `toolsOnIn` now governs only the sheet's "Remove" and
  "It's back" (`feature_sheet.dart`'s `changeable`); S05-14 turns them on.
  "Add" has its own `addOnIn`. The sheet's `_edit` takes the view
  (`resolved.view`). **For S05-27:** S05-3 AC8's two tests in
  `year_map_test.dart` no longer use `AppRoutes.mapFeature` with no date;
  they add through `addOnPastYear` (`test/support/past_year_add_helpers.dart`).

**QA (round 14, 2026-12-07, on `4350814`)**

Done. All ten criteria pass (`docs/qa/sprint-05-report.md`, "Round 14:
S05-11 and S05-27"); none is `[manual]`.

- **AC3:** "Add to the 2023 map?" is `FormSession.save`'s `confirm`, the
  question phase, so the form isn't busy while it shows (D42). **AC4:**
  the dates are set in `initState`, before the snapshot. **AC6:**
  `readFormYear` takes any year the Map tab can show. **AC10:** both
  moved tests still assert the saved filter.
- **`map_overlays.dart`:** with room, the layout is unchanged; it fixes
  observation 60. While "Add" steps aside, the map's buttons take its row
  (observation 63).
- **Observation 57:** closed by QA's two tests of "Property boundary"
  from "Add" on 2023 ("up to Dec 31, 2023" and "from Jan 1, 2023 until
  today").
- **Readings.** All seven agreed; 2 and 3 leave four texts for "Texts
  and labels" (observation 64).
- **QA's tests** (9, T1, T2): `boundary_change_box_qa_test.dart` (2),
  `feature_form_past_year_test.dart` (4), `map_overlays_test.dart` (1)
  and `feature_sheet_remove_test.dart` (2), each in a `group('QA S05-11
  (round 14) …')`.
- **Runs:** see S05-27's QA note of the same round.

### S05-14 A past year's map: "Remove", and "It's back"

Status: Done (QA round 15, 2026-12-07)
Traces: MAP-16 and MAP-17 (proposed, Q205), NFR-5, D3, D38, D40 (proposed; the dates shown), O50, S04-34, D04-17, Q202; design 6.1 ("On a past year's map", "On a date", "It's back" is its own box in every view), 6.3, 6.11

Split from the design's S05-11 (its criteria 7, 8, 10's second half and
11).

As a landowner whose 2023 map shows a feeder put in in 2024, I want to say
it wasn't there yet, so that it comes off 2023 and stays on today's map.

**Acceptance criteria**

1. Given a past year, when "Remove" is tapped on a feature's sheet, then a
   box titled "Change the 2023 map?" offers "It wasn't there yet", "No
   longer there" and "Delete", in that order (Q202's assumption), each with
   its line, date and limits (6.1) and the maps that change; an answer
   that doesn't apply isn't offered, and its line in "Texts and labels"
   says why, followed once by "To change that, use "Where it's been"."
   "Delete" opens "Delete Feeder 4?", as S05-5 AC3. A place shown that
   ended on Dec 31 of the year, with a move on Jan 1 after it, gets
   S05-10 AC12's line *(added on 2026-12-06 from QA observation 24)*.
   [widget]
2. Given "It wasn't there yet" saved, then the feature is off that year's
   map and earlier ones and unchanged from the date on; "Feeder 4 is on
   the map from Jan 1, 2024." shows (with the date chosen); entries
   before the date show the advice. [widget]
3. Given "No longer there" saved from Jan 1 of the year, then the feature
   is off that year's map and later ones, today's included, and "Feeder 4
   is off the map from Jan 1, 2023." shows; given a date inside the year,
   then it is still on that year's map, marked "Removed …". [widget]
4. Given the map on a date (S05-12), then "Remove" offers what today's map
   would, under the same title, "Remove Feeder 4?": "No longer there"
   when nothing comes after the place shown, and "Delete". [widget]
5. Given a feature whose place shown is followed by "not there" and
   nothing else, on a past year or a date, then its sheet says "Removed
   …" and offers "It's back" with S05-5 AC5's box, unchanged: its own
   title, not "Change the 2023 map?", and the maps that change. Afterward
   the view stays. [widget]
6. Given a failed or refused write, then S05-5 AC6 holds: it shows over the
   sheet with the tool's existing message, the sheet stays open, and it
   closes only while its route is current. [widget]
7. Given the new boxes, then they are on S04-43's guard list with buttons
   at least 48 dp. [widget]
8. Given "No longer there" on a past year, then its second line names the
   first year whose map changes, from S05-13 AC5's dates: for Jan 1, 2023
   on the 2023 map, "It comes off the 2023 map and every later one,
   today's included. Earlier maps keep it."; for Jun 2, 2023, which keeps
   the feature on the 2023 map marked "Removed Jun 2, 2023", "It comes off
   the 2024 map and every later one, today's included. Earlier maps keep
   it."; and when no year's map changes (a date after Jan 1 of this
   year), "It comes off today's map. Earlier maps keep it." One function
   in `core/domain/map/placement_texts.dart` builds it, and S05-8 AC5's
   "No boundary from" uses it too. *(Added on 2026-12-06 from QA
   observation 29.)* [unit, widget]

**Notes for the developer**

- **Files:** `features/map/feature_sheet.dart`, the box built for S05-5,
  `core/domain/map/feature_details.dart` (texts). S05-13 gives what is
  offered and the sentences; S05-9 the writes.
- If the owner answers Q202 "no", AC1 loses its first answer and AC2
  goes.
- "It's back" isn't one of "Change the 2023 map?"'s answers: it is a new
  fact from a date, not a correction of the year shown (design 6.1). Its
  maps-that-change line is how its box shows a past year when one is
  among them (O50).
- If S05-18 is built, AC6's "only while its route is current" is the
  sheet's token (S05-18 AC1).

**Handoff (developer, 2026-12-07)**

Built on `8bfe2ac`. Every criterion is `[unit]` or `[widget]` and has a
test; none is `[manual]`. No package, schema, stored name or stored
format change; `core/domain/` stays pure. `map_screen.dart` isn't
touched (no hunk). The owner's Q202 answer (O54, yes) holds, so AC1's
first answer and AC2 are built.

- **What changed (`app/lib/`):**
  - `features/map/remove_box.dart`: `RemoveFeatureDialog` lays out the box
    for every view from the question the sheet takes as it opens (D40). On
    today's map and the current year it is S05-5's box, unchanged. On a
    date (AC4) it is the same box, "Remove Feeder 4?", with the maps that
    change under "No longer there" (reading 1). On a past year (AC1, AC3,
    AC8) it is titled by `changeBoxTitle` ("Change the 2023 map?") and
    offers "It wasn't there yet" (when `offerNotThereYet` offers it: its
    two lines, the maps, "Change date" with its limits, the advice on
    entries before the date), "No longer there" ("It was taken down on
    Jan 1, 2023.", `noLongerThereSecondLine`, the maps, "Change date", the
    advice), then the lines for the answers not offered, each once, and
    "To change that, use "Where it's been"." once (`whyNotOfferedLines`
    over both offers, so S05-10 AC12's line shows once), then "Delete"
    with its line. Each dated answer keeps its own date (as the
    boundary's box, `_BoundaryAnswersState`). A new answer,
    `RemoveNotThereYet(date)`.
  - `features/map/feature_sheet.dart`: "Remove" and "It's back" are on in
    every view (AC4, AC5): the sheet's `changeable` and `_CantBeChanged`
    are gone, with `FeatureSheetTexts.cantBeChanged` ("This map can't be
    changed yet.", reading 5). `_remove` writes "It wasn't there yet"
    through the new `_notThereYet`: S05-9's `setDate(…, view:
    question.view)`, so the write checks `offerNotThereYet` on the year
    the box asked about and the dates it showed (D40). `_noLongerThere`,
    `_notThereYet` and `_back` share one helper, `_saveChange(write,
    message)`: the sheet is closing during the write (S05-5 AC8), the
    check after it (S05-18), the pop only while the route is current
    (D04-17), the message in the Map tab, and "The change couldn't be
    saved." over the sheet on a failure or a refusal (AC6, S05-21's
    `writeSucceeded`). The view isn't touched, so a past year or a visit
    stays (AC5's "Afterward the view stays").
  - `core/domain/map/feature_details.dart` (`RemoveTexts`): "It wasn't
    there yet", "It was put in on Jan 1, 2024.", "It was taken down on Jan
    1, 2023.", and the message "Feeder 4 is on the map from Jan 1, 2024."
  - `core/domain/map/placement_texts.dart`: `notThereYetSecondLine(year,
    from)` ("It comes off the 2023 map and earlier ones. From Jan 1, 2024
    nothing changes.", reading 2), beside S05-8's `noLongerThereSecondLine`,
    which AC8 uses as built (no second function). `boundary_changes.dart`'s
    `BoundaryBoxTexts.noBoundaryYetSecondLine`, word for word the same,
    now returns it, so one function builds that line too.
  - `core/domain/map/map_views.dart`: `toolsOnIn` is gone (it was true in
    every view once "Remove" and "It's back" are on); `isPastYear`'s doc
    says so.
- **Tests** (T1, T2; no test imports another test file):
  - `test/features/map/feature_sheet_remove_test.dart` (the sheet's
    "Remove" unit, 29 new): AC1 (9: the box, its order, lines, maps and
    "Change date"s; the advice; the limits and the lines after a date,
    AC8's three forms included; a feeder moved in 2024, one somewhere else
    before, one taken down in 2023, one moved on Jan 1, 2024 (S05-10
    AC12's line once); "Delete" to "Delete Feeder 1?" and its soft delete;
    "Cancel"), AC2 (2), AC3 (2), AC4 (2: a visit's box, written, the
    visit kept; a place followed by a move offers "Delete" alone), AC5 (2:
    a past year, a date), AC6 (9: failed and refused for each of the three
    writes on 2023; D40's refusal; D04-17 for "It wasn't there yet" stored
    after another property became current, and "It's back" refused then),
    AC7 (3: the guard rows, 48 dp, the box at 2.0x on 360 x 640 dp).
    `RemoveRanch.make(past: true)` adds five feeders from the beginning
    (moved in 2022, 2024, on Jan 1, 2024, taken down in 2023, or still
    there) and two entries naming Feeder 1.
  - Unit: `placement_texts_test.dart` (+6: AC8's line for a feature on
    2023, by date, and against the maps line; "It wasn't there yet"'s
    second line, the boundary's from the same function; the lines when an
    answer isn't offered), `feature_details_test.dart` (+2: the texts and
    the message), `placement_changes_test.dart` (+1: "No longer there" on
    a date, S05-5 AC10's reason on today's date, reading 8).
  - `test/support/system_bar_surfaces.dart` (AC7): three named rows on the
    keys of the two `showDialog` calls that show the new boxes
    (`_FeatureSheetState._remove`, `_FeatureSheetState._back`), as S05-10's
    rows do.
  - **Changed, each with a dated note** (S05-14 turns on what they pinned
    off): `feature_sheet_remove_test.dart`'s "S05-5 AC5: on a past year
    and on a date the button … stays off until S05-14" (now on), and QA
    round 13's "the year boundary" test ("It's back" on); `year_map_test
    .dart` S05-3 AC7's and `map_on_date_test.dart` S05-12 AC5's sheet
    tests ("Remove" on); `map_fixes_test.dart`'s S05-10 sheet test
    ("Remove" on, and no "This map can't be changed yet." for the area of
    two parts); `map_views_test.dart`'s S05-12 AC5 unit test of
    `toolsOnIn` (now what a change asks of each view, `isTodays`, and
    `isPastYear`) and QA round 6's year-end test (its two `toolsOnIn`
    lines went; its `isPastYear` lines stay). None is an "(as built)"
    test.
- **Probes** (each broken alone, its tests run, then restored; logs
  `dev-s05-14-probe-*.log`, script `dev-s05-14-probe.py` in the session's
  scratchpad):
  - a past year's box titled "Remove Feeder 1?" (not by
    `changeBoxTitle`): 6 fail;
  - "It wasn't there yet" never offered: 12 fail;
  - "It wasn't there yet" written with today's view instead of the box's
    (`setDate(view: MapShown.today)`): 3 fail (the write refuses it, as
    D40 asks);
  - AC8's line fixed to the year shown instead of
    `noLongerThereSecondLine`: 1 fails (the Jun 2, 2023 and Mar 1, 2026
    forms);
  - "It wasn't there yet"'s second line naming the year shown instead of
    the maps' last year: 1 fails;
  - "It's back" off again unless today's view: 8 fail;
  - "Remove" doing nothing on a past year and on a date (the button on):
    23 fail across the remove, year map, date and fixes files;
  - `_saveChange`'s route check dropped (a pop after another property
    became current): the D04-17 tests fail, and the first one's pop of the
    Map tab's last page breaks the binding, so 38 of the file fail;
  - the maps line left off the date's box: 1 fails;
  - the lines for an answer not offered read from "No longer there"
    alone: 2 fail;
  - a failure said in the Map tab instead of over the sheet: 12 fail;
  - the guard list's S05-14 AC1 row renamed: 1 fails (the scan itself
    keys on the call, which S05-5's row already names).
- **How to verify:** `flutter analyze`; `flutter test
  test/features/map/feature_sheet_remove_test.dart
  test/core/domain/map/placement_texts_test.dart`. On a phone: choose
  2023 in "Filters", open a feeder put in later, "Remove": "Change the
  2023 map?" with "It wasn't there yet"; save it ("Feeder 4 is on the map
  from Jan 1, 2024.", the 2023 map stays). Open a feeder taken down
  earlier: "Removed …" and "It's back".
- **Full run (T4, committed shards `--of 3`, 2026-12-07, the final
  tree):** `flutter analyze` no issues; `dart format
  --set-exit-if-changed lib test` unchanged; no generated code touched.
  Shard 1: 235 files, 3,074 passed, 0 skipped, 27:32. Shard 2: 234 files,
  3,002 passed, 2 skipped, 28:32 (1 and 2 together). Shard 3: 234 files,
  3,421 passed, 10 skipped, 20:05. 9,497 passed, 12 skipped, none failed;
  every scan among them (the late-answer scan, the refusal scan, the
  import scan, S04-43's guard with the three new rows). Logs:
  `dev-s05-14-shard{1,2,3}.log` in the session's scratchpad.
- **Readings for QA and the analyst:**
  1. *The maps line on a date.* "Remove Feeder 4?" on a date shows "Maps
     that change: …" under "No longer there": design 6.11 puts the line
     under each answer on a date, and "Texts and labels"' row for "Maps
     that change: today's." names "a date's" box. AC4's "offers what
     today's map would" is read as the answers and the title. Today's and
     the current year's box keep none (S05-5's reading 2).
  2. *"It wasn't there yet"'s second line names the last year whose map
     loses the feature*, read from the dates (`changedDates`' maps), as
     AC8 does for "No longer there" and as S05-8's "No boundary yet"
     already does: the year shown for the default, Jan 1 after it; a
     later date names a later year ("It comes off the 2024 map and earlier
     ones. From Mar 3, 2025 nothing changes."), since the 2024 map loses
     it too. "Texts and labels" gives only the default's form.
  3. *Where the lines for an answer not offered go:* in its place, above
     "Delete", as in S05-5's box and the boundary's delete box (not last,
     as in S05-10's "Move" box, which has no answer after them).
  4. *Layout:* each dated answer is a filled button with, under it, its
     first line, its second line, the maps, "Change date" and the advice,
     24 dp before the next (the boundary's past-year delete box). "Delete"
     is outlined and has no maps line: its line says "It goes from every
     year.", and the dialog after it says what goes with it.
  5. *"This map can't be changed yet."* no longer shows anywhere: S05-14
     turns on the last tools it stood for, so `cantBeChanged`,
     `_CantBeChanged` and `toolsOnIn` are deleted. Its row in "Texts and
     labels" is no longer used.
  6. *AC2's "entries before the date show the advice"* is read as the
     box's advice under "It wasn't there yet" (S05-13 AC7: "1 entry before
     Jan 1, 2024 names Feeder 1. The entry keeps it."), as S05-5 AC2 read
     its own; once saved, those entries' forms show S05-7's advice by
     themselves.
  7. *After a save the sheet closes in every view* (S05-5's reading 1);
     the year or the visit shown stays, and the camera doesn't move.
  8. *S05-5 AC10's line on a past year* can't arise: a past year's map
     never draws a place that began this year. On a date it holds as
     built (`offerNoLongerThere`), for a visit to today; a unit test pins
     it, as no link of this ranch visits today.
  9. *Time zones.* `feature_sheet_remove_test.dart` reads today from the
     clock in the local zone, and its ranch's clock is 15:00 UTC, so with
     `TZ=Australia/Sydney` today is Dec 6 and the tests that name today's
     date fail: 11 of S05-5's and QA's, whose ranch this is, and 4 of the
     new ones; the domain tests pass there. That is S05-28's kind of test (optional, not built).
- **For S05-6 ("Where it's been"):**
  - The sheet has no gate left: `toolsOnIn`, the sheet's `changeable`
    and `_CantBeChanged` are gone, so the "Where it's been" row needs none
    in any view.
  - `_FeatureSheetState._saveChange(write, message)` is the sheet's one
    path for a change of place written from it (closing during the write,
    the check after it, the pop only while the route is current, the
    failure over the sheet). "Change date" and "Remove this change" in the
    list show no message ("the list shows the result") and keep the list
    open, so they want their own path; their failure text is the same,
    `photoChangeFailedMessage`.
  - "It wasn't there yet" is `places.setDate(…, view: question.view)`;
    S05-6's "Change date" is the same write with no view (any day up to
    today, `placementDateProblem`), and its advice is S05-5 AC9's
    `dateOrderAdvice`.
  - Every "Remove" box line that says why an answer is missing ends with
    "To change that, use "Where it's been"." (`useWhereItsBeenLine`), now
    on a past year too (QA observation 61): S05-6 makes it true.
  - `RemoveAnswer` is sealed (`RemoveNoLongerThere`, `RemoveNotThereYet`,
    `RemoveDelete`); `_remove`'s switch names each.
  - `RemoveRanch.make(past: true)` (`feature_sheet_remove_test.dart`) has
    a feeder for each history S05-6's list must show: moved in 2022 and in
    2024, moved on Jan 1, 2024, taken down in 2023, and one place only. It
    lives in that test file (T2); a list test would copy it or move it to
    `test/support/`.

**QA (round 15, 2026-12-07, on `842b391`)**

Done. All eight criteria pass (`docs/qa/sprint-05-report.md`, "Round 15:
S05-14 and S05-6"); none is `[manual]`.

- **"It wasn't there yet"** is `setDate(…, view: question.view)`, checked
  against `offerNotThereYet` on that view. Its second line names the last
  year whose map loses the feature, which is true for every date.
- **The gate** (`toolsOnIn`, `changeable`, `_CantBeChanged`) is gone with
  no reader left. The features' "This map can't be changed yet." row in
  "Texts and labels" should go (observation 68).
- **AC6:** `_saveChange` serves the three answers: the failure over the
  sheet, the pop only while the route is current, the view kept.
- **Readings.** All nine agreed. Reading 9 is confirmed: in Sydney 15
  tests of `feature_sheet_remove_test.dart` fail, the 11 of observation
  66 and 4 of this story's, all for the fixture's UTC day. The four
  belong on S05-28's list (observation 67).
- **QA's tests** (3, T1, T2): `feature_sheet_remove_test.dart`,
  `group('QA S05-14 (round 15)')`: the year's end (Jan 1, 2027 on the
  2026 map), a place with a first day of its own, and an area's lines.
- **Runs:** see S05-6's QA note of the same round.

### S05-8 The boundary by date

Status: Done (QA round 13, 2026-12-07; D05-7 and D05-8 fixed)
Traces: MAP-6, MAP-18 (proposed, Q205), LOG-14 (changed wording proposed), D36, D37, D40 (proposed; the dates shown), O49 (question 7), O50; design 6.5, 6.10, 6.11; H3

It can slip one release with no schema change (design 11): S05-3 AC7 then
stays in force for the boundary, so its tools are off while a past year
shows.

As a landowner who sold a pasture, I want entries logged there before the
sale to keep "Logged on site", so that the evidence stays true.

**Acceptance criteria**

1. Given an edited boundary on today's map, when Save is tapped, then
   "Save the new property boundary?" asks "The property changed" (a date
   up to today, today by default) or "Fix the outline", with their lines
   in "Texts and labels"; not on the day the boundary was first drawn
   (the plain case). [widget]
2. Given "Delete boundary" on today's map, then today's "Delete the
   property boundary?" asks "No boundary from" a date, or "Remove it from
   every year", with their lines and, under them, today's "Total acres
   stays as it is." [widget]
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
   2023 map?"; each names the dates it changes and the maps that change,
   in the words of "Texts and labels". [widget]
6. Given the overview's point, "Place on map" and saved imagery, then they
   use today's boundary, unchanged. [unit]
7. Given another property made current while a box or the sheet is open,
   then nothing is written to either property and no offer shows (D04-13,
   D04-14). [widget]
8. Given the new boxes, then they are on S04-43's guard list with buttons
   at least 48 dp. [widget]
9. Given the boundary's rows, then its writes keep the plain case as the
   features' writes do (D11): the boundary's added date
   (`PlaceParent.addedOn`) is the local date (D2) of the day it was first
   drawn, its first row's `created_at`, so `boundaryPlaces.moved` ("The
   property changed") on that day, or on the day the outline shown
   began, is refused as `WriteRefused` with the reason `invalid`, writing
   nothing, and `fix` on that day is written. AC1's screen reads the same
   date from the same place, so it never asks what the write refuses.
   *(Added on 2026-12-06 from QA observation 35.)* [unit]
10. Given a property with no live boundary row (none drawn yet, or every
    row removed by "Remove it from every year"), when a boundary is
    drawn on today's map (`setBoundary`) or added on a past year's map
    ("Add to the 2023 map?", `BoundaryPlaceWrites.addToYear`), then the
    row written is the first row, `firstBoundaryId` (D36, S05-1 AC7),
    from the beginning: inserted when there is none, and otherwise
    restored with the new outline and its date cleared, writing no
    second row. So every year's map has the outline, and "Logged on
    site" judges entries of every date against it (D40: no answer stated
    the removed row's old date). The added date (AC9) is that row's
    `created_at`: a boundary first drawn through "Add to the 2023 map?"
    is the plain case on today's map that day (Save asks nothing and
    fixes the outline; "The property changed" is refused as `invalid`).
    A boundary drawn again after "Remove it from every year" keeps the
    day it was first drawn (observation 55), so an edit on today's map
    the day it is drawn again asks AC1's box. *(Added on 2026-12-07 from
    D05-7, D05-8 and QA observation 55.)* [unit, widget]
11. Given a boundary box ("Save the new property boundary?", "Delete the
    property boundary?", or "Change the 2023 map?" for "Edit shape" or
    "Delete boundary") in which an answer isn't offered and S05-13's
    function gives a reason (`WhyNotOffered`), then one line says why, in
    the boundary's words in "Texts and labels", each once, as the
    features' boxes show theirs (S05-10 AC12, S05-14 AC1), with no "Where
    it's been" line after them, since the boundary has no list. On
    today's map on the day the outline shown began (after "The property
    changed" today, or a boundary drawn after "No boundary from"),
    "Delete the property boundary?" shows "The property has had this
    boundary since today, so "No boundary from" can be chosen from
    tomorrow." in place of "No boundary from", above "Remove it from
    every year". An answer not offered with no reason shows no line, as
    today. *(Added on 2026-12-07 from QA observations 56 and 59 and
    S05-8's reading 5.)* [unit, widget]

**Notes for the developer**

- **Files:** `features/map/boundary_sheet.dart`, `features/map/map_screen.dart`
  (`Future<void> _saveEdit`, `_saveBoundary(`, `_openBoundary()`, each
  from its `propertyId` to its `_isCurrent`; `bool _isCurrent`;
  `widget.property.boundary != null` in `Future<void> _openAddSheet`),
  `core/domain/map/logged_site.dart` (`from today's boundary`),
  `features/log/logged_site_line.dart`,
  `features/log/entry_form_screen.dart` (its "Logged on site",
  `boundary: ref`),
  `core/domain/photos/photo_location.dart` (its fallback). `inner_point.dart`,
  `overview_data.dart`, `place_on_map_screen.dart` and
  `core/map/saved_imagery_section.dart` don't change (AC6).
- D37 amends Q75's "from today's boundary" for "Logged on site".
- `clearBoundary`'s interim behavior (S05-1 AC9) is replaced by AC2's
  answers.
- On a date, the boundary's tools stay off (6.5), with "The boundary can
  be changed on today's map."
- A failed or refused write shows the boundary's existing messages, "The
  boundary couldn't be saved." or, for its delete answers (two on
  today's map, three on a past year's; observation 59), "The boundary
  couldn't be deleted." (`BoundaryTexts`), as today.
- If S05-18 is built, AC7 is S05-18's token (`_isCurrent` is gone by
  then), with the year or date in it.
- **The boundary's added date (AC9; added on 2026-12-06).** Its first row
  is the one with the derived id (`firstBoundaryId`). On a property
  upgraded from v0.4.0, S05-1 AC2 copied the property's stamps to it, so
  its date is the day the property was added, never after the boundary
  was drawn: such a boundary's edits are asked about, as a feature's
  added long ago are. One function gives the date to the screen and the
  write. A property whose stored `boundary` has no row (raw rows or a
  merge; observations 15 and 35) is the sync design pass's ("Out of
  scope for v0.5.0").
- **"No boundary from" on a past year** (AC5; added on 2026-12-06, QA
  observation 29): its second line is built by S05-14 AC8's function
  (the first year whose map changes, or "It comes off today's map.
  Earlier maps keep it."). Whichever of S05-8 and S05-14 is built first
  adds it to `placement_texts.dart`.
- **The first row (AC10; added on 2026-12-07, D05-7 and D05-8).**
  `_writeFirstBoundary` clears `effective_from` when it restores the
  first row. `BoundaryPlaceWrites.addToYear`, on a property with no live
  row, writes `firstBoundaryId` (inserted, or restored from the
  beginning) in place of `applyYearAdd`'s `newId`; the D40 check before
  it is unchanged. `boundaryAddedOn` doesn't change (observation 55).
  S05-1's handoff's "restored with the new outline when it was deleted
  (its date kept)" no longer holds: QA round 3's "QA S05-1 AC7: a deleted
  first row with a date is restored with its date kept" changes with a
  dated note. QA's "(as built, D05-7)" test and two "(as built, D05-8)"
  tests in `place_writes_qa_test.dart` are deleted, replaced by AC10's
  tests (T3).
- **The lines (AC11; added on 2026-12-07, observations 56 and 59).** One
  function in `core/domain/map/boundary_changes.dart` gives the
  boundary's line for each `WhyNotOfferedKind`; the boxes are in
  `features/map/boundary_change_box.dart`. The new kind (for example
  `beganToday`) is what `offerNoLongerThere` returns when the place
  shown began today, so no day is left; `whyNotOfferedLine` gives its
  feature text (S05-5 AC10). S05-13's tests that expect a bare
  `NotOffered()` there change with a dated note. QA's "(as built,
  observation 56)" test in `place_writes_qa_test.dart` is replaced by a
  test that expects the reason, without "(as built)" (T3).
- **Dead code (added on 2026-12-07, observation 59).**
  `BoundaryTexts.deleteTitle` and `deleteMessage` go: nothing in `lib/`
  or `test/` reads them. `PropertyRepository.getBoundary` stays: it is
  today's tolerant read of the stored boundary (D37's "today"), and four
  test files use it.

**Handoff (developer, 2026-12-06)**

Built on `77f577b`. Every criterion is `[unit]` or `[widget]` and has a
test; none is `[manual]`. No package, schema, stored name or stored format
change; `core/domain/` stays pure (D2: the added date's local conversion
is in the repository). S05-18 is built, so AC7 is its token (`ask()`,
`asked.still`), whose view is the year or date shown.

- **What changed (`app/lib/`):**
  - `core/domain/map/boundary_changes.dart` (new): `BoundaryBoxTexts` (the
    boundary rows of "Texts and labels"), `boundaryYearAddLine` ("Add to
    the 2023 map?"'s line from `yearAddDates`), `changesTodaysBoundary`
    (AC4: whether an answer changes today's boundary).
  - `core/domain/map/placement_texts.dart`: `noLongerThereSecondLine`, S05-14
    AC8's function (observation 29), used here by "No boundary from" on a
    past year. S05-14 uses it for "No longer there".
  - `core/domain/map/logged_site.dart` (AC3, D37): `loggedSiteBoundary`, the
    boundary on the entry's start date, read as the map on that date reads
    it (`boundaryIn`); its docs no longer say "today's boundary".
    `core/domain/map/map_views.dart`: `boundaryHistory` (the rows, or the
    stored boundary as one row from the beginning), which `boundaryIn` now
    calls. `core/domain/photos/photo_location.dart`: docs only (its
    `boundary` is the one on the entry's date).
  - `core/data/repositories/property_repository.dart`:
    `boundaryAddedOn` (AC9), the one function the write and the screen read
    the added date from: the local date of the first row's `created_at`
    (`firstBoundaryId`, deleted or not); with no such row, the property's
    `created_at` (as S05-1 AC2's upgrade would date that row; see reading
    2). `BoundaryPlaceWrites` is now `class` with a public constructor (so
    tests can hold its writes); its `parent` carries `addedOn`, so `moved`
    on the plain day is refused as `invalid` (AC9); `beforeChange` makes a
    stored boundary with no row its first row before a change (as a
    feature's default placement, reading 3). `setBoundary`: when the latest
    live row is "no boundary" from a day before today, the outline drawn is
    a new row from today (reading 1).
  - `core/data/photo_providers.dart`: `propertyBoundaryRowsProvider` and
    `loggedSiteBoundaryProvider` (property and date; an error is an error,
    which the callers read as no boundary, as before). The Entry screen
    (`features/log/logged_site_line.dart`), the entry form's photo
    fallback (`features/log/entry_form_screen.dart`, the form's start date)
    and `entryPhotoPlaceProvider` read it.
  - `features/map/boundary_change_box.dart` (new): `BoundarySaveDialog`
    ("Save the new property boundary?" / "Change the 2023 map?"),
    `BoundaryDeleteDialog` ("Delete the property boundary?" / "Change the
    2023 map?"), `BoundaryYearAddDialog` ("Add to the 2023 map?", "Cancel",
    "Add"), and `BoundaryDeleteAnswer`. What each offers, its dates and
    limits are S05-13's functions, asked of the boundary's rows; each dated
    answer has "Change date" (`pickChangeDate`, its own token). Buttons are
    at least 48 dp.
  - `features/map/boundary_sheet.dart`: "Delete boundary" asks the box
    about the outline the view shows, taken as the box opens (D40), and
    writes `notThereFrom`, `setDate` (with the view) or `clearBoundary`;
    every failure is "The boundary couldn't be deleted." `changeable` is
    false on a date only; "Use as total acres" needs the outline shown to
    be today's (AC4). The sheet closes when the view draws no outline (the
    old "today's stored boundary is null" test closed a past year's sheet
    whose outline today hasn't). `confirmDeleteBoundary` is gone;
    `BoundaryTexts.deleteConfirm` is gone, `deleteTitle` and
    `deleteMessage` point at the new texts.
  - `features/map/map_data.dart`: `BoundaryInView` and
    `mapBoundaryInViewProvider` (the rows and the outline the view shows,
    the question, `showsTodays`); `MapView.boundaryChangeable` (not on a
    date).
  - `features/map/map_screen.dart`, **the boundary's paths only** (for the
    merge with S05-5): `_toolsOff`'s doc and the new `_boundaryToolsOff`
    and `_boundaryInView`; `_saveBoundary` (a past year's "Add to the 2023
    map?" before `addToYear`; the acreage offered only when today's map
    gets the outline); `_openBoundary` (`changeable: !_boundaryToolsOff`;
    "Edit shape" starts from the outline the view draws, with no read and
    so no wait); `_saveEdit` (the boundary goes to the new
    `_saveBoundaryEdit` and returns; the feature path lost its
    `id == boundaryId` branches only); `_saveBoundaryEdit` and
    `_writeBoundary` (new, after `_saveEdit`); `_openAddSheet`'s
    `hasBoundary` (the view's boundary, so on a past year with none
    "Property boundary" draws once S05-11 turns "Add" on); in
    `_MapBody`'s empty card, `onDrawBoundary` uses
    `view.boundaryChangeable`. Imports: `boundary_changes.dart`,
    `boundary_change_box.dart`.
- **How to verify:** `flutter analyze` (no issues); the full suite as the
  committed shards (`dart run tool/test_shards.dart --shard k --of 3
  --run`): see the counts below. On a phone: draw a boundary, and the next
  day "Edit shape", Save: the box asks; "Delete boundary": "No boundary
  from" or "Remove it from every year". With 2023 chosen in "Filters":
  "Edit shape" asks "Change the 2023 map?" with "It changed later".
- **Tests** (T1, T2; names start with the story and criterion):
  - `test/features/map/boundary_change_box_test.dart` (new, 32): AC1 (the
    box and its lines; "The property changed" from today and from a date
    chosen; "Fix the outline"; "Cancel"; the plain case for a boundary
    drawn today, drawn on the map today, and an outline that began today;
    a refused write), AC2 (the box, its order and lines; each answer
    written; "Change date"; "Cancel"; refusals over the sheet), AC4 (the
    acreage in view on a past year and today; the offer after "It changed
    later", "The property changed" and a past year's fix), AC5 (both
    boxes' answers, lines and maps; "It changed later", "No boundary
    from" on Jun 2, "No boundary yet" written; "Add to the 2023 map?" from
    the empty card, and its "Cancel"), AC7 (another property under the
    Save box, the delete box on today's map and a past year, and "Add to
    the 2023 map?"), AC8 (every box's buttons at least 48 dp).
  - `test/core/domain/map/boundary_changes_test.dart` (new, 12): the texts,
    "Add to the 2023 map?"'s four forms, `changesTodaysBoundary`, the plain
    case (AC1, AC2, AC4, AC5, AC9).
  - `test/core/data/place_writes_test.dart`: groups "S05-8 AC9" (5: the
    plain day refused and fixed; the outline's own first day; the added
    date's rules; `parent` and `boundaryAddedOn` agree; a stored boundary
    with no row is fixed) and "S05-8 AC6" (1: `properties.boundary`, the
    map point and `readBoundary` after each answer).
  - `test/core/domain/map/logged_site_test.dart` (3) and
    `test/features/log/logged_position_test.dart` (3): AC3 in the rule,
    the Entry screen, the entry viewer's fallback and the form's.
  - `test/features/map/late_answer_scan_test.dart`: the new waits' checks
    removed fail the scan (AC7).
  - `test/support/boundary_box_helpers.dart` (new): the ranch, the box
    finders, `GatedBoundaryPlaces` and `GatedBoundaryProperties`.
  - `test/support/system_bar_surfaces.dart` (AC8): rows for
    `_BoundarySheetState._delete`, `_PropertyMapState._saveBoundaryEdit`
    and `_PropertyMapState._saveBoundary`; `confirmDeleteBoundary`'s row
    is gone with it.
- **Existing tests changed, each with a dated note:** the box's "Delete"
  is "Remove it from every year" (`boundary_test.dart`,
  `boundary_round12a_qa_test.dart`, `failed_writes_map_test.dart`,
  `map_messages_test.dart`, `map_messages_round5_qa_test.dart`,
  `s04_34_map_round25_qa_test.dart` (observation 98's test now expects
  the box), `late_answers_qa_test.dart`); the boundary's shape Save holds
  and refuses through `boundaryPlaces` (`late_answers_qa_test.dart`'s
  `_HeldClear`, `shape_edit_round24_qa_test.dart`'s `GatedProperties`,
  `tool_discard_test.dart`'s `_HeldBoundary`, `s04_34_map_round25_qa_test
  .dart`'s `_HeldReads`); its refusal says "The boundary couldn't be
  saved." (`late_answers_qa_test.dart`; it said "The shape couldn't be
  saved."); `year_map_test.dart`'s S05-3 AC7 boundary test now expects
  the tools on (S05-8); `s04_34_map_round25_qa_test.dart`'s D04-14 test
  of "Edit shape" while the boundary is read (there is no read now);
  `late_answer_scan_test.dart` and `late_answer_scan_qa_test.dart` (the
  waits' new names and indexes); `property_boundary_test.dart`'s QA S05-1
  AC9 test (reading 1); the two seeded boundary property tests in
  `place_writes_test.dart` and `place_writes_qa_test.dart` add each
  property on Jan 1, 2009, as their features are, so no seeded today is
  its plain day.
- **Probes** (each rule broken, a test failed, then restored):
  `BoundaryPlaceWrites.parent` with no `addedOn` (2 AC9 tests); the Save
  reading no added date (2 AC1/AC9 widget tests); `loggedSiteBoundary`
  always today (5 AC3 tests); "Use as total acres" without `todays` (2
  AC4 tests); the check after the delete box, Save's box and "Add to the
  2023 map?" removed (4 AC7 tests); the acreage offer after any change (1
  AC4 test).
- **Readings, for QA and the analyst:**
  1. **Drawing a boundary on today's map after "No boundary from".** S05-1
     AC9's `setBoundary` wrote the outline into the latest row, so after
     "No boundary from Jun 1, 2026" a boundary drawn today would have held
     from Jun 1, changing days the user said had none (D40). It is now a
     new row from today; a "no boundary" row dated today takes it.
     QA's round 3 test pinned the old write and changes with a note.
  2. **The added date with no first row.** AC9's notes leave a stored
     boundary with no row to the sync design pass. It reads as the
     upgrade would have written its row: the property's `created_at`. So
     a raw or merged boundary on a property added today is the plain case
     today, as before S05-8, and older ones ask.
  3. **A stored boundary with no row can be changed.** The screen already
     drew it as one row from the beginning (`defaultBoundaryPlacement`);
     its writes now make that row first, as a feature's default placement
     does (`beforeChange`). Without it, every change of such a boundary
     was refused as `gone`. Many existing tests use one
     (`setStoredBoundary`).
  4. **The first row after "Remove it from every year".** Drawing again
     restores the first row with its `created_at` (S05-1 AC7), so the
     added date stays the day it was first drawn and an edit on the day
     it is drawn again asks, unless the outline began that day. That is
     AC9's "its first row's created_at"; noted as it may surprise.
  5. **No line when a boundary answer isn't offered.** "Texts and labels"
     gives the "why" lines for features only, so the boundary's boxes
     leave an answer out with no line (for example "It changed later" for
     an outline that ends on Dec 31, or "No boundary from" for an outline
     followed by another). Texts for the analyst if wanted.
  6. **No message after a boundary change.** "Messages after a change"
     lists features only; the boundary says nothing after any answer, as
     today's boundary edits did. "Fixed the property boundary from …" is
     what `fixedMessage` would give, if the analyst wants it.
  7. **"Total acres stays as it is."** shows under the delete box's
     answers on a past year too (AC2 names today's): it is true there,
     and "Remove it from every year" changes today's boundary from that
     box as well.
  8. **"No boundary yet"'s second line** names the last year whose map
     changes, read from the dates (2023 for Jan 1, 2024 on the 2023 map,
     as "Texts and labels" has it; 2024 for a later date), as
     observation 29 did for "No longer there".
  9. **The delete box's failures** all say "The boundary couldn't be
     deleted.", "No boundary yet" included.
  10. **Reaching "Draw boundary" on a past year** is by the empty card
      today (a property with nothing in any year); the "Add" button's
      "Property boundary" draws there once S05-11 turns "Add" on (its
      `hasBoundary` now reads the view).
  11. **No advice under the boundary's answers.** The entries a boundary
      change moves in or out of "Logged on site" have no advice text;
      none is shown.
- **Test runs (T4):** `flutter analyze`: no issues. The committed shards
  (`dart run tool/test_shards.dart --shard k --of 3 --run`), 1 and 2 side
  by side, then 3: shard 1, 2,907 passed and 3 skipped (17.7 min); shard
  2, 3,420 passed and 7 skipped (17.8 min); shard 3, 2,994 passed and 2
  skipped (16.0 min). 9,321 passed, 12 skipped, none failed.

**QA (round 12, 2026-12-07, on `991dfe6`)**

Failed QA on one major defect, D05-8, and one minor defect, D05-7
(`docs/qa/sprint-05-report.md`, "Round 12: S05-8"). AC3 to AC8 pass. AC1
and AC9 fail on D05-7's path only; AC2 fails on D05-8.

- **D05-7 (minor; AC1, AC9; D36).** A past year's "Add to the 2023
  map?" on a property with no boundary row writes the boundary's first
  row with a new id (`applyYearAdd`'s `newId`), not `firstBoundaryId`.
  `boundaryAddedOn` then finds no first row and reads the property's
  `created_at`. On the day the boundary was first drawn, "Edit shape" on
  today's map asks "Save the new property boundary?", and "The property
  changed" is written instead of refused.
  - Fix: write that row with `firstBoundaryId` (restored, as a fix of
    D05-8 would restore it, when it was deleted).
  - QA's "(as built, D05-7)" test in `place_writes_qa_test.dart` pins
    it; the fixing story deletes it (T3).
- **D05-8 (major; AC2, AC5; D40).** "Remove it from every year" doesn't
  remove the first row's date. "No boundary yet" or "It changed later"
  on a past year dates the first row (Jan 1, 2024 on the 2023 map). After
  "Remove it from every year", a boundary drawn again on today's map
  restores that row with its date (`_writeFirstBoundary`), so the new
  outline is off 2023 and earlier. "Logged on site" for entries before
  that date reads "no boundary". No answer stated that date, and the
  box said "It goes from every year."
  - Fix: restore the first row from the beginning when no live row is
    left. QA round 3's "QA S05-1 AC7: a deleted first row with a date is
    restored with its date kept" then changes with a dated note.
  - QA's two "(as built, D05-8)" tests pin it; the fixing story deletes
    them (T3).
- **Readings.** 1, 2, 3, 5 to 9 and 11 agreed. 4 is observation 55, a
  question for the analyst. 10 agreed for now; observation 57 asks
  S05-11's QA to retest it.
- **Observations 55 to 59** (not defects): 55, the added date after
  "Remove it from every year"; 56, today's delete box on the day an
  outline began offers only "Remove it from every year"; 57, "Draw
  boundary" on a past year when another year has a boundary is out of
  reach until S05-11; 58, this file's S05-27 heading, lost in S05-8's
  handoff edit, restored by QA; 59, texts the analyst may want (readings
  5, 6, 9 and 11).
- **QA's tests** (12, T1, T2): `place_writes_qa_test.dart`
  `group('QA S05-8 (round 12)')` (6); `boundary_changes_test.dart`
  `group('QA S05-8 (round 12)')` (2); `boundary_change_box_qa_test.dart`
  (new, 4).
- **Runs:** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test`: clean. Codegen up to date. The
  committed shards (T4, `dart run tool/test_shards.dart --shard k --of 3
  --run`, 1 and 2 side by side, then 3), with QA's tests: shard 1, 2,956
  passed and 2 skipped; shard 2, 3,354 passed and 8 skipped; shard 3,
  3,023 passed and 2 skipped. 9,333 passed, 12 skipped, none failed.

**Handoff (developer, 2026-12-07): D05-7 and D05-8 fixed, AC10 and AC11**

Built on `04ea35b` (QA round 12 and the third triage). Both criteria are
`[unit, widget]` and have tests; none is `[manual]`. No package, schema,
stored name or stored format change; `core/domain/` stays pure.
`map_screen.dart` isn't touched (S05-11's functions included), and no
new wait, write or surface was added, so the late-answer scan, the
write-refusal scan and S04-43's guard list are unchanged and pass.

- **What changed (`app/lib/`):**
  - `core/data/repositories/property_repository.dart` (AC10):
    - `_putFirstBoundary` (new): the first row (`firstBoundaryId`) from
      a date (null: the beginning) with an outline, inserted when there
      is none, else restored (`deleted_at` cleared) with that date and
      outline, keeping its `created_at`. `_holdStoredBoundary` is now
      that call.
    - D05-8: `setBoundary` → `_writeFirstBoundary` restores the deleted
      first row from the beginning (its old date cleared), so a boundary
      drawn again after "Remove it from every year" is on every year's
      map. Other deleted rows stay deleted.
    - D05-7: `BoundaryPlaceWrites.addToYear` writes `firstBoundaryId`
      when the property has no live row (`c.before.isEmpty`), and a new
      UUID otherwise, as before. The D40 check before it is unchanged.
      `BoundaryPlaceWrites.insertRow` restores the first row when it is
      stored already (deleted, or live and saying nothing), so the add
      after "Remove it from every year" writes no second row either.
    - `boundaryAddedOn` doesn't change (observation 55): after a restore
      the added date is still the day the boundary was first drawn.
  - `core/domain/map/placement_changes.dart` (AC11, S05-5 AC10): the new
    `WhyNotOfferedKind.beganToday`. `offerNoLongerThere` returns it, with
    today's date, when the place shown began today, in any view but a
    past year (on a past year the place shown can't begin today).
  - `core/domain/map/placement_texts.dart`: `whyNotOfferedLine` gives the
    features' line for it (S05-5 AC10).
  - `core/domain/map/boundary_changes.dart` (AC11):
    `boundaryWhyNotOfferedLine` (one line for each `WhyNotOfferedKind`,
    in the words of "Texts and labels"' row dated 2026-12-07) and
    `boundaryWhyNotOfferedLines` (each once, no closing line).
  - `features/map/boundary_change_box.dart` (AC11): the Save box shows
    the lines for "The property changed" and "It changed later" after its
    answers (as a feature's past-year box shows them). The delete box
    shows the lines for "No boundary yet" and "No boundary from" above
    "Remove it from every year". Keys `boundary-why-not-0`, `-1`.
  - `features/map/boundary_sheet.dart`: the dead `BoundaryTexts
    .deleteTitle` and `deleteMessage` are gone, with the import that only
    they used. `saveFailed` and `deleteFailed` have a doc that follows
    "Texts and labels"' failed-change row ("its delete answers (two on
    today's map, three on a past year's)"). `getBoundary` stays.
  - `features/map/remove_box.dart`: doc only (the new reason shows
    through `whyNotOfferedLines`, unchanged).
- **Tests** (T1, T2; no test imports a test file):
  - `test/core/data/place_writes_test.dart`, group "S05-8 AC10" (5): "Add
    to the 2023 map?" on a property that never had a boundary writes the
    first row from the beginning, created today, so "The property
    changed" is refused and "Fix the outline" written that day (D05-7);
    with a live row the add is still a new UUID; after "No boundary yet"
    or "It changed later" dated the first row, "Remove it from every
    year" and `setBoundary` restore it from the beginning, no second row,
    the other row stays deleted (D05-8); observation 55 (the added date
    kept, "The property changed" that day written); after a removal,
    "Add to the 2023 map?" restores the first row with its `created_at`.
  - `test/features/map/boundary_change_box_test.dart`: "S05-8 AC10" (2:
    D05-7's steps through the screen, the plain case on today's map; D05-8's
    steps, the outline on 2023's map and an edit the same day asks AC1's
    box) and "S05-8 AC11" (7: today's delete box on the day the outline
    began, the line above "Remove it from every year", no "Where it's
    been" line, 48 dp buttons; the next day, no line; a past year's Save
    box and delete box for an outline followed by "no boundary" in the
    year; an outline that wasn't the first and changed later; an outline
    that ended on Dec 31, its line once in each box; today's Save box has
    no line).
  - `test/core/domain/map/boundary_changes_test.dart`, "S05-8 AC11" (5):
    each kind's text; the lines for each box on a past year; the Dec 31
    line once; the began-today line on today's map and the current year;
    no line without a reason.
  - `test/core/domain/map/placement_changes_test.dart`, "S05-5 AC10,
    S05-8 AC11" (3), and `placement_texts_test.dart` (1): see S05-5's
    handoff.
- **Tests deleted or changed (T3, each with a dated note):**
  - Deleted: QA's "(as built, D05-7)" test and both "(as built, D05-8)"
    tests in `place_writes_qa_test.dart`, replaced by the AC10 tests
    above (the file's header says so).
  - Changed: QA's "(as built, observation 56)" test in
    `place_writes_qa_test.dart` is now "QA S05-8 AC11 (round 12,
    observation 56)", without "(as built)": the reason is `beganToday`,
    its line is the boundary's, the write refuses "No boundary from"
    today, and the next day it is offered.
  - Changed: QA round 3's "QA S05-1 AC7: a deleted first row with a date
    is restored with its date kept" (`property_boundary_test.dart`) is now
    "QA S05-1 AC7, S05-8 AC10: … restored from the beginning" and expects
    no date.
  - Changed: QA round 4's generated test in
    `placement_changes_qa_test.dart` (its `_expectedOffer`) expects
    `beganToday` where it expected a bare `NotOffered()`. No developer
    S05-13 test expected a bare `NotOffered()` there.
- **Probes** (each rule broken, its tests seen failing, then restored):
  `addToYear` always writing a new id (3 fail: the two D05-7 unit tests
  and the D05-7 widget test); `_writeFirstBoundary` restoring with the
  old date (4 fail: two AC10 unit tests, QA round 3's changed test, the
  D05-8 widget test); `offerNoLongerThere` without `beganToday` (8 fail,
  across the domain, the writes' QA file, the boundary box and the Remove
  box); the delete box without its lines (4 AC11 widget tests fail); the
  Save box without its lines (2 fail).
- **How to verify:** `flutter analyze` (no issues); `dart format
  --set-exit-if-changed lib test` (clean); the shards below. On a phone:
  on a property with nothing on its map, choose 2023, "Draw boundary",
  Save, "Add"; "Show today", "Edit shape", Save: nothing is asked. Then
  D05-8's steps (QA's report): after the redraw, 2023's map has the
  outline. After "The property changed" today, "Delete boundary" shows
  "The property has had this boundary since today, …".
- **Readings, for QA and the analyst:**
  1. `insertRow` restores the first row whenever it is stored already,
     so `storeFromAnotherPhone` (nothing calls it until sync) now
     restores a deleted first row the other phone sends live, where it
     would have failed on the row's key. The sync design pass owns that
     merge; noted as it is a change there too.
  2. The delete box's lines sit together above "Remove it from every
     year", after any dated answer that is offered. On a past year the
     two dated answers can't both be missing for different reasons with
     one offered between them, except "No boundary yet" missing (not the
     first outline) with "No boundary from" offered: the line then
     follows "No boundary from".
  3. `beganToday` is given in any view but a past year, a date of today
     included (`MapShown.on(today)`); no screen shows it there, as a
     date's tools are off.
  4. "The property already has no boundary from Jun 2, 2023." reads in
     the present on a past year's box too, as the row gives it.
- **Test runs (T4):** `flutter analyze`: no issues. `dart format
  --output=none --set-exit-if-changed lib test`: 1,098 files, 0 changed.
  No codegen change. The committed shards (`dart run tool/test_shards.dart
  --shard k --of 3 --run`, from `app/`; 1 and 2 side by side, then 3
  beside the end of 2), 701 files: shard 1, 234 files, 2,932 passed and 3
  skipped (29:19); shard 2, 234 files, 3,476 passed and 7 skipped
  (30:40); shard 3, 233 files, 2,992 passed and 2 skipped (21:46).
  9,400 passed, 12 skipped, none failed. Logs:
  `dev-fix-s05-8-shard1.log` to `dev-fix-s05-8-shard3.log` in the
  session's scratchpad.

**QA (round 13, 2026-12-07, on `51eac7f`)**

Done. All eleven criteria pass (`docs/qa/sprint-05-report.md`, "Round 13:
S05-5 and the S05-8 retest"); none is `[manual]`.

- **D05-7: fixed.** Round 12's steps, rerun: "Add to the 2023 map?" on a
  property with no boundary row writes `firstBoundaryId` from the
  beginning; that day "The property changed" is refused and "Fix the
  outline" written.
- **D05-8: fixed.** Round 12's steps, both ways ("No boundary yet" and
  "It changed later"): after "Remove it from every year", a boundary
  drawn again is the first row from the beginning, on 2023's map and
  earlier, with no second row.
- **AC10 and AC11 pass**; AC1, AC2, AC5 and AC9 pass on retest. The
  tests the fix changed (QA rounds 3, 4 and 12) are still right.
- **Readings.** 1 is safe for v0.5.0 (nothing calls
  `storeFromAnotherPhone` until sync) and a question for the sync design
  pass (observation 62, beside observation 34). 2, 3 and 4 agreed.
- **QA's tests** (5, T1, T2): `place_writes_qa_test.dart`
  `group('QA S05-8 (round 13): D05-7 and D05-8 retest, AC10')`, one of
  them naming observation 34 "(as built)".
- **Runs:** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test`: clean. Codegen up to date. The
  committed shards (T4, `dart run tool/test_shards.dart --shard k --of 3
  --run`, 1 and 2 side by side, then 3), with QA's 18 tests of this
  round: shard 1, 2,943 passed and 3 skipped; shard 2, 3,476 passed and
  7 skipped; shard 3, 2,999 passed and 2 skipped. 9,418 passed, 12
  skipped, none failed.

### S05-27 What a Map link opens: with no date, and while a tool runs

Status: Done (QA round 14, 2026-12-07)
Traces: MAP-5, MAP-17 (proposed, Q205), S03-10 AC9, S05-12 AC1 and AC2, S05-20 AC1 and AC9, D43, D44; design 6.1 ("What an entry's link opens"); QA observations 40 (round 6), 42 (round 7, with S05-11 AC10) and 47 (round 9)

Added on 2026-12-06 by the second triage ("Observations triaged during
v0.5.0", decisions 7 to 9). Two gaps in what an entry's "Location on
map" opens, left by S05-12 and S05-20: a link with no date can open a
sheet over a view without its feature, and a link opened while a tool
runs moves the camera and opens no sheet.

As a landowner tapping an entry's "Location on map", I want the feature's
sheet to open over a map that shows the feature, and to be asked before
my drawing goes, so that the link always does what it says.

**Acceptance criteria**

1. Given `featureLinkOpens` (`core/domain/map/map_links.dart`) with no
   date (none, not a real date, or after this phone's today: S05-12 AC1,
   unchanged), then a live feature that the saved view has opens in the
   saved view, as today (S05-12 AC2's (a), no card); one the saved view
   hasn't (taken down, or not there in the saved year) opens as S05-12
   AC2's case (c), at its latest place with a shape, in the saved view
   when that view has it there and otherwise as a visit to that place's
   last day, with no "It wasn't on the map on …" line, since there is no
   date to name. A deleted feature opens nothing (d), and a feature with
   no place with a shape opens in the saved view with no camera move
   (S05-12's reading 8). [unit]
2. Given an entry dated after this phone's today that names a feature
   taken down earlier, when "Location on map" is tapped, then the map
   opens a visit to the last day of the feature's last place, with the
   visit card and the feature's sheet and no "It wasn't on the map" line;
   the same entry naming a feature on today's map opens today's map, as
   today; and a hand-made route with no date, or a bad one, opens as AC1
   says. QA's "(as built, observation 40)" test in
   `test/features/log/map_location_test.dart` is replaced by a test of
   this with the same arrangement (T3). [widget]
3. Given a tool holding unsaved work (S05-20 AC1: a drawing with a point,
   a "Move" whose point has moved, a changed shape edit), when a Map link
   opens a feature in the view shown (no date, or a date for which the
   view shown already has the feature at that place: case (a)), then
   S05-20's question asks first, with the tool's title, before the camera
   moves. "Keep editing" drops the link: the camera stays, no sheet opens,
   the tool goes on, and nothing is written. "Discard" ends the tool,
   writing nothing, and then the camera moves and the sheet opens as with
   no tool (S03-10 AC9). A tool with nothing unsaved and the crosshair end
   with no question, and the sheet opens. QA's "(as built, observation
   47)" test in `test/features/map/tool_discard_test.dart` is replaced by
   a test of this with the same arrangement (T3). [widget]
4. Given AC3's question, then the link's token (D44) is taken before it
   and checked after it: another property made current, or the view
   changed, while it shows opens nothing; the late-answer scan passes,
   with a probe for the wait if it is a new one. [widget, unit]

**Notes for the developer**

- **Files:** `core/domain/map/map_links.dart` (`featureLinkOpens`);
  `features/map/map_screen.dart` (`void _focusOnce`, `_openLink`, and
  `_openFeature(String` only if needed); tests in
  `test/core/domain/map/map_links_test.dart`,
  `test/features/map/map_on_date_test.dart`,
  `test/features/log/map_location_test.dart` and
  `test/features/map/tool_discard_test.dart`. `feature_sheet.dart`
  shouldn't change: with no date its `notThereOn` is null, so the line
  doesn't show. No new dialog (the question is S05-20's), so S04-43's
  list gains no row.
- **Why case (c) for a link with no date** (observation 40). Design 6.1
  says a sheet only ever opens over a view that has its feature, and
  S05-12's notes build on it ("the sheet needs no state for 'not in this
  view'"). Since S05-7 every entry link carries a date, so a link with no
  date comes only from an entry dated after this phone's today (a
  restore, a sync from a phone ahead in time, a clock set back) or a
  hand-made route; one rule for every link costs one branch in a pure
  function. A date after today still reads as none (S05-12 AC1): the
  map of a day that hasn't come isn't known.
- **Why the question** (observation 47). `_openFeature` opens no sheet
  while a tool runs (taps belong to the tool), so a link can only open
  its sheet by ending the tool, and D43 says what ends unsaved work asks
  first. "Keep editing" leaves the camera where it was, as S05-20 AC9
  does for a link that starts a visit: one rule for every link. Before
  S05-20 the map's remount dropped the tool unasked and opened the sheet.
- **Order.** Needs S05-20 `Done` (D05-5 and D05-6) and S05-11, whose
  AC10 moves S05-3 AC8's rows 5 and 6 onto "Add", so no test needs a
  route with no date to reach them. S05-6 follows it in `map_screen.dart`.
- **T3, while `tool_discard_test.dart` is open** (QA round 9, trivial):
  "S05-20 AC9 (S05-3, S05-12 as built)" quotes AC9's words, not an
  observation; it can read "S05-20 AC9 (S05-3, S05-12)".

**Handoff (developer, 2026-12-07)**

Built on `42bc40a` (S05-5, S05-8 and S05-11 merged), with `9572213`'s
deletion of QA's "(as built, observation 57)" test applied, as the
branch has it. Every criterion has tests; none is `[manual]`. No
package, schema, stored name or stored format change; `core/domain/`
stays pure. `feature_sheet.dart` is unchanged (with no date its
`notThereOn` is null), and no dialog, sheet or screen is new, so S04-43's
list gains no row.

- **What changed (`app/lib/`):**
  - `core/domain/map/map_links.dart` (AC1): `featureLinkOpens` with no
    date returns case (a) when the saved view has the feature (the place
    it has there); otherwise it goes on as case (c): the latest place
    with a shape (`lastStood`), in the saved view when the view has it
    there, else a visit to that place's last day (today for one that
    holds until today), with `notThereOn` null, so no line. A feature
    with no place with a shape opens in the saved view at no place
    (reading 8 of S05-12). A date that reads as none (S05-12 AC1,
    unchanged) is the same as none.
  - `features/map/map_screen.dart`, two hunks:
    1. `_focusOnce`: its doc comment only (what opens with no date).
    2. `_openLink` (AC3, AC4): it asks whenever a tool holds unsaved work
       (`_unsavedToolTitle != null`), whatever view the link opens,
       through `_askToDiscardTool` (S05-20's question with the tool's
       title), taking the token (`ask()`) before it and checking
       `asked.still` (and `discard`, `mounted`) after it. It was
       `_askBeforeView(opening.visit ?? _savedView)`, which asked only
       when the view shown changed. Then `setState(_endTools)` ends what
       is left with no question (a tool with nothing unsaved, the
       crosshair), so `_openFeature` opens the sheet. `_openFeature`,
       `_askBeforeView` and `_askToDiscardTool` are unchanged.
- **Tests** (T1, T2: each in its unit's file, importing only
  `test/support/`):
  - `test/core/domain/map/map_links_test.dart`: group "S05-27 AC1: a link
    with no date" (6): (a) in today's map and in years, at an earlier
    place, a feature with no row; (c) taken down; not there in the saved
    year (a visit to today); a bad or future date read as none; no place
    with a shape; a last place this version can't read (D16).
  - `test/features/map/map_on_date_test.dart`: group "S05-27 AC1, AC2: a
    route with no date" (4): a hand-made route to Feeder 2 (taken down):
    a visit to Feb 29, 2024, card, sheet, camera, no line, nothing saved;
    with 2023 saved, Feeder 3 (put in later): a visit to today with "Show
    2023"; Feeder 1 and Feeder 2 in the saved view (today's map, 2023);
    a deleted feature opens nothing.
  - `test/features/log/map_location_test.dart`: group "S05-27 AC2: an
    entry dated after this phone's today" (2). The first replaces QA's
    "QA S05-7 AC1 (round 7, as built, observation 40)" (T3), with the same
    arrangement (Nov 30, then Nov 28): now a visit to Feb 29, 2024 with
    the card, the sheet, the camera on Feeder 2, no line and no "Show";
    the Nov 28 half is unchanged. The second: the same entry naming
    Feeder 1, on today's map, opens today's map.
  - `test/features/map/tool_discard_test.dart`: group "S05-27 AC3: a link
    that keeps the view, while a tool runs" (10) and "S05-27 AC4: the
    link's token, taken before the question" (2). The first AC3 test
    replaces QA's "QA S05-20 (round 9, as built, observation 47)" (T3),
    with the same arrangement (a drawing with a point, the Entries tab, a
    link with no date): the question first, the camera unmoved; "Keep
    editing" keeps the drawing, no sheet, the camera where it was,
    nothing written; "Discard" ends it, nothing written, the camera on
    Feeder 4 and its sheet. Then for each of the four tools with unsaved
    work (a dated link, case (a)): the tool's title, "Keep editing" and
    "Discard"; for each with nothing unsaved, and the crosshair: no
    question, the tool ended, the sheet open. AC4: another property made
    current, and 2023 saved in "Filters", while the question shows:
    "Discard" opens nothing (no sheet, no camera move, nothing written).
  - `test/features/map/late_answer_scan_test.dart`: "S05-27 AC4: the
    check removed after S05-20's question in `_openLink`" (the wait's
    probe; the scan's table has no new exemption).
- **Tests changed, each with a dated note:**
  - `map_links_test.dart`'s "S05-12 AC2: with no date, the saved view;
    where it last stood …" now expects the visit for Feeder x (taken
    down): `MapShown.on(Jun 1, 2025)`, was none; its place and its
    missing line are kept. Renamed with "S05-27 AC1".
  - `map_on_date_test.dart`'s "S05-12 AC1, AC2: a route's date in the
    future, or one that isn't a real date, reads as none …" now expects
    the visit card for Feeder 2 (Feb 29, 2024) and Feeder 2 drawn; was no
    card. The sheet's name and the missing line are kept. Its future
    date is now the day after today in the local zone (it was
    `2026-11-29`, which is today east of UTC+9; "Dates in tests").
  - `tool_discard_test.dart`'s "S05-20 AC9 (S05-3, S05-12 as built)"
    loses "as built" (the notes' T3 item); the test is unchanged.
  - Comments only: `show_hidden_feature_test.dart` and
    `show_hidden_feature_round6_qa_test.dart` said a past year's map
    "can't be added to until S05-11"; each gains a dated line (S05-11's
    handoff): the tests still add under 2026, which checks what they did.
- **Probes** (each made a test fail, then restored):
  1. The old rule (no date: the saved view, else where it last stood,
     no visit): 9 fail (5 unit, 3 in `map_on_date_test.dart`, the
     replaced observation 40 test).
  2. The line with no date (`notThereOn: day ?? today`): the same 9.
  3. No date always as (c) (the (a) branch removed): 3 fail.
  4. `_openLink` asking only on a change of view (S05-20's code): the
     replaced observation 47 test, the four tools' AC3 tests and both AC4
     tests fail (and the scan probe, whose wait is gone).
  5. `setState(_endTools)` removed: the four "nothing unsaved" tests and
     the crosshair's fail.
  6. "Keep editing" not dropping the link: 5 AC3 tests and S05-20 AC9's
     link test fail.
  7. The token's check replaced by `mounted`: both AC4 tests fail, and the
     late-answer scan's own tests fail.
- **Sydney** (`TZ=Australia/Sydney`; the five files above): 184 passed,
  2 failed, both fixtures written for CI's zones that this story doesn't
  touch: `map_location_test.dart`'s "S05-7 AC3: the entry form shows the
  advice …" (one of S05-28's thirteen) and `map_on_date_test.dart`'s
  "S05-12 AC2 (c): it wasn't there yet and 2023 is chosen: a visit to
  today …" (expects "Nov 28, 2026", which is Nov 29 there; not on
  S05-28's list, for its AC3). The S05-27 tests pass in Sydney, UTC and
  Chicago.
- **How to verify:** `flutter analyze` (no issues); `dart format
  --set-exit-if-changed lib test` (no change); the shards below. On a
  phone: start a line, tap a point, go to Entries, open an entry naming a
  feature and tap "Location on map": "Discard your drawing on …?" asks
  first; "Keep editing" stays on the drawing.
- **Full run (T4, committed shards `--of 3`, 2026-12-07; 1 and 2
  together, then 3, beside QA's runs):** `flutter analyze` no issues;
  `dart format` no change. Shard 1: 235 files, 3,068 passed, 0 skipped,
  19:33. Shard 2: 234 files, 2,999 passed, 2 skipped, 19:08. Shard 3:
  234 files, 3,397 passed, 10 skipped, 13:21. 9,464 passed, 12 skipped,
  none failed; the late-answer, refusal, import and layers scans and
  S04-43's guard among them.
- **Readings for QA and the analyst:**
  1. **"Asks whatever view the link opens"** (decision 9): `_openLink`
     asks whenever a tool holds unsaved work, so a link that changes the
     view (S05-20 AC9) and one that keeps it (AC3) ask in one place;
     `_askBeforeView` is no longer called by it. Its doc still calls
     itself "the one function every change of the view shown goes
     through"; the link asks a superset of what it would. Left unchanged
     here (outside `_focusOnce` and `_openLink`); S05-6 may reword it.
  2. **A tool whose write runs** (`_savingBoundary`, `_savingMove`,
     `_savingShape`) holds nothing unsaved (S05-20 AC5), so a link then
     asks nothing and ends it, as a view change already does
     (`_setVisit`); the write finishes, and its run's token drops what
     follows. Not reachable by a test without a held write; noted only.
  3. **AC4's "another property made current"** is tested by writing
     `lastPropertyId` directly while the question shows, as a sync or a
     later selector would: D25's selector would share this very question
     (S05-20's `_askingTool`) and its answer, so it can't make the
     property current before the link's check runs.
  4. **AC1's "the saved view has it"** with no date is `shownIn(saved)`,
     the same reading as case (a) with a date; for a past year that is
     the year's last place (S05-2 AC4), so a feature moved inside the
     saved year opens at its later place there, with no visit.
  5. **No text is new.** The visit card, the sheet and the question are
     S05-12's and S05-20's.
- **For S05-26:** none of `MapButtons`, `_MapBody` or `MapView` changed.
  `_openLink` now ends every tool before the camera moves; "Show
  property" moving the camera is unrelated to it.
- **For S05-6:** "Where it's been"'s "Show" opens the visit design 6.1
  names; if it goes through `_openLink`/`featureLinkOpens`, a tool with
  unsaved work asks first there too (a sheet is open, so no tool runs,
  unless it is opened some other way). `_askBeforeView`'s doc (reading 1)
  is in its path.

**QA (round 14, 2026-12-07, on `4350814`)**

Done. All four criteria pass (`docs/qa/sprint-05-report.md`, "Round 14:
S05-11 and S05-27"); none is `[manual]`.

- **`_openLink`** asks whenever a tool holds unsaved work, whatever view
  the link opens (decision 9), takes its token before the question and
  checks it after; "Discard" ending the tool doesn't stale it (the token
  names the property and the view). The scan's probe fails without the
  check.
- **The replaced tests.** Observation 40's and observation 47's "(as
  built)" tests are replaced with the same arrangements and the opposite
  outcomes, each with a dated note (T3).
- **Readings.** All five agreed. Reading 1 leaves two doc comments in
  `map_screen.dart` inexact, for S05-6 (observation 65).
- **Time zones.** In Sydney, both tests the handoff named fail on their
  fixtures. The second (`map_on_date_test.dart`'s "S05-12 AC2 (c) …")
  should join S05-28's list, with eleven in `feature_sheet_remove_test.dart`
  that fail the same way (observation 66).
- **QA's tests** (6, T1, T2): `map_links_test.dart`
  `group('QA S05-27 (round 14)')` (4: the year's end, the current year, a
  feature removed and back) and `tool_discard_test.dart`
  `group('QA S05-27 (round 14)')` (2: case (c) during a drawing asks once;
  a deleted feature asks nothing).
- **Runs:** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test`: clean. Codegen up to date. The
  committed shards (T4, `dart run tool/test_shards.dart --shard k --of 3
  --run`, 1 and 2 side by side, then 3), with QA's 15 tests of this
  round: shard 1, 3,079 passed and 0 skipped; shard 2, 3,008 passed and 2
  skipped; shard 3, 3,410 passed and 10 skipped. 9,497 passed, 12
  skipped, none failed. Targeted runs of the 13 changed test files:
  Chicago, 371 passed; Sydney, 358 passed and 13 failed, all fixtures
  that assume CI's zones.

### S05-26 "Show property" (optional)

Status: Done (QA Sprint 5 round 16; D05-15 and D05-16, found here, are pre-existing and not this story's)
Traces: O59 (owner, 2026-12-07), MAP-1, MAP-6, NFR-2, NFR-5, S03-9 AC3 ("Go to my location"), S04-4 (`mapStart`; `propertyMapPoint`'s order), S04-46 AC6 (640 x 360 dp at 2.0x), D03-111, D16, D21, D37, D46, S05-3, S05-12

Added on 2026-12-06 for the owner's decision O59. Optional: if it isn't
`Done` when the rest is, it moves to the next release; nothing depends on
it. No schema, stored name, route or package change, and nothing needs
the network. It moves the map only: it is not directions in a maps app.

As a landowner who has panned and zoomed away on a property's map, I
want one tap to bring the map back to the property, so that I don't have
to find it again by hand.

**Acceptance criteria**

1. Given `showPropertyTarget` (pure Dart in `core/domain/map/`), with the
   boundary the view draws, today's boundary and the property's map point
   (`propertyMapPoint`), then the target is the first that applies: the
   view's boundary, readable, fit to its bounds (`MapStartFit`, as
   `mapStart` fits a boundary); otherwise today's boundary, readable, fit
   the same way; otherwise a placed point, centered at `propertyZoom`
   (`MapStartPropertyPoint`); otherwise the address's point, the same
   way; otherwise none. A boundary this version can't read falls through
   (D16); an unreadable placed point gives none, never the address's
   point (`propertyMapPoint`'s rule). Features never count. Cases
   include: on today's map, a property whose start is its boundary or its
   point gets the same target as `mapStart`'s start; a property with
   features and a placed point but no boundary gets the point, not the
   features' fit; a past year whose boundary differs from today's gets
   that year's; a past year with no boundary gets today's. [unit]
2. Given a property's map whose property has a boundary, a placed point
   or an address's point, then a button sits right under "Go to my
   location" among the map's buttons, styled like it (`mapButtonStyle`,
   48 dp each way), with the tooltip and screen-reader label "Show
   property". When it is tapped after the camera was panned and zoomed
   elsewhere, the camera makes one move to AC1's target through
   `startMove`: the boundary's fit, or the point at zoom 15 with the
   marker there. Each of the three is tested on the fake surface, and the
   tap-target and labeled-tap-target guidelines pass. [widget]
3. Given a property with none of the three, with or without features,
   then the button isn't shown, and "Go to my location" and the other
   buttons are as today. When a boundary is drawn or a point placed, the
   button shows; when the last of them is removed, it goes. [widget]
4. Given a past year (S05-3) or the map on a date (S05-12), when the
   button is tapped, then the camera goes to the boundary that view
   draws, else to the property's place as AC1 says; the view, its card,
   the saved filter and the visit don't change, and nothing is saved.
   [widget]
5. Given a tool running (a drawing with points, the boundary's drawing,
   a "Move" whose point has moved, a changed shape edit, "Point at the
   center of the map"), when the button is tapped, then only the camera
   moves: the tool goes on with its work and its bar, nothing is asked
   (S05-20's question doesn't show) and nothing is written. While a
   position is being found (the map's `busy`), the button is off, as "Go
   to my location" is, so the two camera moves never race. [widget]
6. Given a 640 x 360 dp phone at 2.0x text, offline (the banner showing),
   on a property with a boundary, with no tool and again with the
   crosshair's bar, then every map button is whole on screen and at least
   48 dp each way; none overlaps another button, the status cards, the
   credit, "Add" or (with the crosshair) the 48 dp square kept clear at
   the map's center; nothing overflows; and the buttons wrap into another
   column as D03-111 lays them out. The layout tests in
   `test/features/map/map_overlays_layout_test.dart` that list the map's
   buttons (320 x 568 and 360 x 740 dp, 1.0x to 2.0x, both themes) list
   "Show property" too, each with a dated note, and pass. [widget]
   *Notes (2026-12-07):* S05-30 (D05-15 fixed): the crosshair half no
   longer accepts the bar's own overflow; its two tests lost "(as built,
   D05-15: …)" and expect none. S05-31 (D47, observation 80): a map
   button may step aside while a message shows, where the map has no room
   for it whole (the list's order is the order they are kept); with no
   message all four show, where they did before.
7. Given the rest of the map, then S04-46's, S04-50's and S05-15's tests
   pass unchanged, QA's "(as built, observation 37)" test included; the
   overview's buttons don't change; no dialog, sheet or screen is new, so
   S04-43's guard list gains no row and its guard and scan pass; and
   S05-18's late-answer scan passes with no new exemption (the tap waits
   for nothing). [widget]

**Notes for the developer**

- **Files:** a new `core/domain/map/show_property.dart`
  (`showPropertyTarget`; the names are suggestions), built from
  `map_filter.dart`'s `MapStart` and `cameraTarget` and
  `inner_point.dart`'s `PropertyMapPoint`; `features/map/map_data.dart`
  (`MapView` gains the target, worked out in `final mapViewProvider` from
  `area`, `todaysArea` and `mapPoint`; `withScene` must copy it, or the
  button goes while a tool runs); `features/map/map_screen.dart` (in
  `_MapBody`, `buttons: MapButtons(` gains the button in `more:`, as the
  overview passes "Map layers", and `_MapBody` an `onShowProperty`;
  `_showProperty` beside `Future<void> _goToMyLocation`); the text as a
  constant beside the map's other texts. `map_buttons.dart` changes only
  its doc comment, which names the new button. Tests:
  `test/core/domain/map/show_property_test.dart` (AC1),
  `test/features/map/show_property_test.dart` (AC2 to AC5, on the fake
  surface, with S05-3's `YearRanch` from `test/support/year_map_helpers.dart`
  for AC4) and `map_overlays_layout_test.dart` (AC6). The map screen is
  busy: S05-8 and S05-27 change other functions of it first ("Build
  order", step 6), and the second to merge takes the first.
- **The move.** `_controller.move(startMove(target))` on the tap, as
  `_goToMyLocation` moves on its answer: a boundary fits as the map's
  start fits it (the start's padding), and a point centers at
  `propertyZoom` (15). `_fitOnce` doesn't change: the map still moves on
  its own only when S04-4 AC6 says.
- **D46.** Accepted as the rule for the next camera story; its seam work
  (review L3) moved to the next release with S05-17. This button already
  does what D46 asks of a screen: it says what to show (bounds or a
  point) through `startMove`, moves on a tap and never from a post-frame
  callback, and infers nothing about who moved the camera. When L3 lands,
  its insets (what covers the map) reach this move with the start's;
  until then the fit is the start's, which on the property map doesn't
  count the status cards either.
- **Which view** (the second triage's decision 10). On a past year or a
  date, the view's boundary when it draws one: the camera goes to what
  the screen shows (D37). With no boundary in the view, the property's
  place as today's map has it, in O59's order: a placed point and an
  address have no history to read by year, and today's boundary is where
  the property is now. The camera may then fit an outline the view
  doesn't draw (a year before the boundary was drawn); that is still the
  property.
- **Hidden, not disabled.** With none of the three there is nothing to
  show and nothing on the map's buttons makes it work; a disabled button
  wouldn't say why. When the property has nothing at all, the empty card
  ("Put your property on the map") offers "Draw boundary" and "Place on
  map".
- **The button.** `IconButton.filled`, as "Go to my location". Its icon
  is the developer's choice (for example a house, like the property
  marker), different from `Icons.my_location`, and named in the handoff.
- **If AC6 can't hold** at some size (a fourth button wrapping into a
  column that reaches the crosshair's square), the handoff names the size
  and the button stays; the analyst decides then (for example, the button
  stepping aside while a tool's bar shows). A column holds one button per
  56 dp of height, so a fourth button adds a column only where the map is
  short.
- **Not this story:** directions in a maps app (O59); the features'
  extent as a fallback (O59 names the boundary and the two points); the
  overview, whose "Show all properties" is its own; "Place on map".

**Handoff (developer, 2026-12-07)**

Built on `e14ba5b` (S05-11, S05-27, S05-5 and S05-8 `Done`; S05-14
merged, waiting for QA). Every criterion has tests; none is `[manual]`.
AC6 holds for the map's buttons at every size it names; readings 1 and
2 are two layout cases for the analyst, each pinned "(as built)".
No package, schema, stored name, stored format or route change;
`core/domain/` stays pure Dart. No dialog, sheet or screen is new, so
S04-43's guard list gains no row; `_showProperty` waits for nothing, so
S05-18's scan gains no exemption; nothing is written, so S05-21's
refusals don't apply. flutter_map types stay in `core/map/surface/`
(D21): the button says what to show through `startMove`.

- **What changed (`app/lib/`):**
  - `core/domain/map/show_property.dart` (new, AC1):
    `showPropertyTarget({viewBoundary, todaysBoundary, mapPoint})`
    returns a `MapStart?`: the view's boundary, else today's, each fit by
    calling `mapStart` with the boundary alone (so the two can't
    disagree); else `mapPoint`'s placed or address's point as
    `MapStartPropertyPoint`; else null. `mapPoint` is `propertyMapPoint`'s
    reading, so an unreadable placed point gives none, never the
    address's point, and features never count (the function doesn't
    take them).
  - `features/map/map_data.dart`: `MapView.propertyTarget` (new field),
    worked out in `mapViewProvider` from `area`, `todaysArea` and
    `mapPoint`; `withScene` copies it (AC5).
  - `features/map/map_screen.dart`, six hunks:
    1. Texts at the top: `const showPropertyLabel = 'Show property';`
       after `drawBoundaryLabel`.
    2. `void _showProperty(MapStart target)`, right after
       `Future<void> _goToMyLocation`: returns while `_busy`, else
       `_controller.move(startMove(target))` on the tap (no post-frame
       callback, D46). `_fitOnce` and `_fitTo` are unchanged.
    3. `build`, in the `_MapBody(` call: `onShowProperty: _showProperty,`
       after `onGoToMyLocation:`.
    4. `_MapBody`'s constructor: `this.onShowProperty,`.
    5. `_MapBody`'s field `final ValueChanged<MapStart>? onShowProperty;`.
    6. `_MapBody.build`, `buttons: MapButtons(` gains `more: [...]`:
       `IconButton.filled` (key `map-show-property`, `mapButtonStyle()`,
       tooltip `showPropertyLabel`, `onPressed: busy ? null : …`, icon
       `Icons.home`, the property marker's house), only when
       `view.propertyTarget` isn't null (AC3).
  - `features/map/map_buttons.dart`: its doc comment only, naming the
    button.
- **Tests** (T1, T2: the new files import only `test/support/`):
  - `test/core/domain/map/show_property_test.dart` (new, 16, AC1): the
    view's boundary first; a past year's differing boundary; a past year
    with none gets today's (before either point); the placed point; the
    address's point; placed over address (`propertyMapPoint`); none; an
    unreadable boundary falls through (D16), the view's to today's too;
    an unreadable placed point gives none, never the address's; an
    unreadable address's point gives none; a boundary's inner point comes
    with today's boundary; on today's map the same as `mapStart` for a
    boundary, a placed and an address's point (3); features and a placed
    point get the point, not the features' fit.
  - `test/features/map/show_property_test.dart` (new, 24, AC2 to AC5,
    fake surface): AC2 (8): under "Go to my location", 8 dp below, same
    left, 48 x 48 (target and filled shape), the same fill color, not
    `my_location`'s icon, in light and dark; "Show property" read by a
    screen reader, with `androidTapTargetGuideline` and
    `labeledTapTargetGuideline`; after a pan and zoom one move each to
    the boundary's `FitToBounds`, the placed point's and the address's
    `CenterOn(…, 15)` with the marker there; one move per tap and none
    after; the move made on the tap itself, before any frame (D46). AC3
    (5): none of the three, with and without features: no button, the
    three others as today; a point placed then removed; a boundary set,
    then the boundary, the placed point and the address's point removed
    one by one (the target following); a boundary drawn on the map with
    "Draw boundary". AC4 (4, `YearRanch`): 2023 with its own boundary
    (the year's fit; card, drawn features, saved filter and every stored
    row unchanged); 2023 before the boundary was drawn (today's fit);
    2023 with no boundary in any year (the placed point); a visit to Feb
    3, 2023 (that day's boundary; card, Feeder 1's old place, filter and
    rows unchanged). AC5 (7): the five tools (a line with a point, the
    boundary's drawing with a point, "Move" dragged, a shape edit with a
    vertex moved, "Point at the center of the map"): one move to the
    placed point, the bar and the work kept, no S05-20 question or any
    dialog, no row written; the crosshair's point is then placed;
    "Go to my location" and "Point at my location" waiting: the button
    off, a tap moves nothing, on again after.
  - `test/features/map/map_overlays_layout_test.dart` (AC6), each change
    with a dated note: `pumpMap` gains `place` (default false, so the other
    files that import it are as before): with it, the property has a
    placed point in every mode but the card and "Finding your position…"
    (`Mode.showsProperty`), so "Show property" shows. The tests that list
    the map's buttons (the S03-8/S03-9 matrix, the drawing tools' matrix,
    S03-13's drawing with the legend, S03-32 AC6's snack bar and its
    crosshair check) pass `place: true` and take their lists from
    `mapButtonTips`, with "Show property" where it shows; the matrix
    checks it is absent without a place. New (5): reading 2's "(as
    built)" test, and four at 640 x 360 dp, 2.0x, offline, a property
    with a boundary, light and dark, with no tool and with the
    crosshair's bar: every button whole,
    on the map, at least 48 dp (target and shape), none over another,
    the banner, the credit, "Add" or the crosshair's 48 dp square, in
    D03-111's columns (no tool: map 224 dp, 2 columns of 2; crosshair:
    map 134.4 dp, 4 columns of 1, from x 416 to 632, the square at 296 to
    344). The two with the crosshair's bar are "(as built)" for the bar's
    own overflow (reading 1).
- **Probes** (each broke one rule, saw tests fail, then was restored):
  1. Today's boundary before the view's: 3 fail (1 AC1, the year and the
     date of AC4).
  2. The address's point dropped: 4 fail (2 AC1, AC2's address, AC3's
     last of them).
  3. The start (`mapStart`, which counts features) in place of the
     target: 9 fail (AC2, AC3 with features, AC4, AC5).
  4. `withScene` not copying the target: 4 fail (AC5's four tools that
     redraw the scene).
  5. The view's boundary not passed (today's only): 2 fail (AC4's year
     and date).
  6. The button on while busy, with no guard: 2 fail (AC5's busy tests).
  7. `IconButton.filledTonal`: 2 fail (AC2, light and dark).
  8. The button shown with nothing to show: 4 fail (AC3).
  9. The move through `_fitTo` (a post-frame callback): 1 fails (AC2's
     D46 test).
  10. A 40 dp button: AC2's style test and AC6's four 640 x 360 tests
      fail (S03-32 AC6's matrix too).
  The first full run had `pumpMap`'s placed point on by default: 9 tests
  of S04-32 AC2 in `map_messages_test.dart` (4) and
  `map_messages_round5_qa_test.dart` (5), which call it, failed on the
  overflow of reading 2. They are unchanged and pass again with `place`
  off by default; reading 2's test keeps the case in view.
- **How to verify:** `flutter analyze` (no issues); `dart format
  --set-exit-if-changed lib test` (no change); the shards below. On a
  phone: open a property with a boundary on the Map tab, pan and zoom
  away, tap the house under "Go to my location": the map fits the
  boundary. On a property with only a placed point (or an address's
  point) it centers on the marker; on a new property there is no house.
- **Full run (T4, committed shards `--of 3`, 2026-12-07; 1 and 2
  together, then 3):** `flutter analyze` no issues; `dart format
  --set-exit-if-changed lib test` no change; no generated code changed.
  Shard 1: 235 files, 3,347 passed, 7 skipped, 27:43. Shard 2: 235
  files, 3,121 passed, 2 skipped, 27:14. Shard 3: 235 files, 3,112
  passed, 3 skipped, 12:30. 9,580 passed, 12 skipped, none failed; the
  late-answer, refusal, import (T2) and layers scans and S04-43's guard
  among them (the two new files move the shards' split, so the skips
  fall 7, 2 and 3).
- **Readings for QA and the analyst:**
  1. **AC6 with the crosshair's bar, at 640 x 360 dp and 2.0x text:**
     the map's four buttons hold (whole, 48 dp, in four columns clear of
     the square), but the crosshair bar of "Point at the center of the
     map" overflows its own height by 2.4 dp ("A RenderFlex overflowed by
     2.4 pixels on the bottom", the bar's column in `crosshair.dart`).
     The body is 224 dp, so the bar's cap is `_MapBody.maxBarHeight` =
     40% of it, 89.6 dp, and the bar's fixed part is 92 dp (12 + 12
     padding, the 12 dp gap and 56 dp buttons). It is the same at
     `e14ba5b` with the button taken out (checked), so it isn't S05-26's,
     and no earlier test ran the property map at this size. The buttons
     paint into the bar's bottom padding (9.6 dp left of 12), so they
     stay whole; in debug builds the overflow stripe shows. Fixing it is
     D03-140's cap or the bar's padding, outside this story's files, so
     it is left as built: the AC6 crosshair tests take the one overflow,
     assert it is exactly the bar's 2.4 dp, and are named "(as built:
     S05-26's reading 1 …)" (T3). For the analyst (AC6 says "nothing
     overflows"): a fix story deletes the "(as built)" half. The
     story's notes say the button stays and the analyst decides.
  2. **S04-32 AC2's cramped case with the button** (320 x 568 dp, 2.0x
     text, drawing or editing with S03-9 AC3's longest message showing;
     QA round 5's case, about 4 s at a time, longer with TalkBack): the
     map is 146.4 dp tall, too short for one button per column, so the
     four buttons take one row of four columns (x 96 to 312). Then (a)
     "Zoom in" and "Zoom out" cover part of the crosshair's square (only
     "Zoom in" did with three buttons, QA round 5's "as built" test), and
     (b) the status cards keep 80 dp, too narrow for S05-15's "More" chip
     at 2.0x, which overflows by 31 dp ("A RenderFlex overflowed by 31
     pixels on the right", the chip's row). When the message goes,
     nothing covers the crosshair and nothing overflows. This is the
     story's "if AC6 can't hold at some size": the button stays and the
     analyst decides (for example, the button stepping aside while a
     drawing or editing bar is lifted over a message, as "Add" steps
     aside under a tall message, S05-11; or the chip shrinking to fit).
     It is pinned by "S05-26 AC6 (as built: S05-26's reading 2) …" in
     `map_overlays_layout_test.dart` (T3), which a fix deletes. AC6's
     listed sizes hold (reading 1 aside).
  3. **A boundary whose points are all one point** (readable, bounds of
     zero size) gives what `mapStart` gives, `MapStartFeaturePoint` (zoom
     17), not `MapStartFit`, since the target is `mapStart`'s own fit of
     the boundary ("as `mapStart` fits a boundary"). Not reachable from
     the app's own drawing, which refuses an area with no size.
  4. **A point from the boundary** (`MapPointSource.boundary`) comes
     only with today's boundary, read from the same column, which
     applies first; were the two ever to disagree it gives none.
  5. **The fit's padding** is the start's (`fitPadding`), so the status
     cards may cover the top of the boundary at large text, as at the
     start; D46's insets (review L3) would reach both.
  6. **"Point at the center of the map"** goes on after the move, so its
     point lands where the property is: the tool's work is the camera's
     center, which the user asked to move.
  7. **Layout fixtures:** with `place`, the layout tests draw a property
     marker in the feature, crosshair, "Move" and legend modes, and the
     legend has a "Property location" row; all pass unchanged otherwise.
     Other files' lists of
     the three buttons (`map_messages_test.dart`, `map_followups_test.
     dart` and four QA files) run on properties with no place, so they are
     as before; AC6 names only `map_overlays_layout_test.dart`.
  8. **The icon** is `Icons.home`, the property marker's house; the Home
     tab's is `Icons.home_outlined`, in the navigation bar, so the two
     don't sit together.
  9. **Time zones:** none of these tests reads the clock beyond
     `YearRanch`'s fixed today. The two new files pass in Sydney (40) and
     Chicago (24, the widget file).

**QA (round 16, 2026-12-07, on `842b391`)**

Done. All seven criteria pass (`docs/qa/sprint-05-report.md`, "Round 16:
S05-26"); none is `[manual]`.

- **The button.** One move on the tap through `startMove` (D46): the
  view's boundary, else today's, fit as the start fits it; else the
  placed point, else the address's, at zoom 15. Features never count; an
  unreadable placed point gives no button (QA's screen test too). On a
  past year, a date and with each tool, only the camera moves and nothing
  is asked or written; off while `busy`.
- **Reading 1** is confirmed on an export of `e14ba5b` with no button,
  and it is wider: every text size, "Move"'s bar too, every 360 dp tall
  landscape phone (2.4 dp) and 18.4 dp at 320 dp tall. It is D05-15
  (minor), a pre-existing defect of D03-140's cap, not this story's. The
  two crosshair tests accept exactly that overflow; they now say "(as
  built, D05-15 …)" (T3).
- **Reading 2** is confirmed, and wider: "Location is off for …", the
  longest of S03-9 AC3's messages, reaches it at 320 x 568 dp from 1.3x,
  and 320 x 711 and 340 x 640 dp at 2.0x; shape editing too. With three
  buttons nothing overflows. It is the case the notes foresaw: the
  button stays and the analyst decides (observation 80, with fixes). The
  test now says "(as built, observation 80 …)".
- **D05-16** (minor, pre-existing, S04-32 AC2): with that longer message
  at 320 x 568 dp and 2.0x, the drawing bar overflows by 20 dp and
  "Cancel" and "Finish" run 10.4 dp under the message, with or without
  this button.
- **Readings 3 to 9** agreed; QA pins 3 and 4 in unit tests.
  Observation 81: a property whose boundary ended has no button on
  today's map (as AC1 says).
- **QA's tests** (13, T1, T2): `core/domain/map/show_property_test.dart`
  `group('QA S05-26 (round 16): showPropertyTarget')` (4);
  `features/map/show_property_test.dart` `group('QA S05-26 (round 16)')`
  (5: a boundary that ended, the year of a change, D16 for both shapes,
  a change of property and the overview);
  `map_overlays_layout_test.dart` `group('QA S05-26 (round 16)')` (4:
  three for D05-15 without the button, one for observation 80 with and
  without it).
- **Runs:** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test`: clean. Codegen up to date. The
  committed shards (T4, `--of 3`, 1 and 2 side by side, then 3), with
  QA's tests: shard 1, 2,878 passed, 0 skipped and 1 timing failure
  (`map_performance_seed_round9a_qa_test.dart`, 618 ms against 500 ms
  under load; it passed alone); shard 2, 3,298 passed and 9 skipped;
  shard 3, 3,480 passed and 3 skipped. 9,656 passed, 12 skipped. The
  three changed files pass in Sydney and Chicago.

### S05-6 "Where it's been"

Status: Done (QA round 15, 2026-12-07)
Traces: MAP-17 (proposed, Q205), D35, D38, D40 (proposed; the dates shown), O49 (question 8); design 6.1 ("Where it's been"), 6.3 ("Advice"), 6.10, 6.11

As a landowner, I want to see every place a feature has had and add the
ones from before, so that I can back-fill its history one feature at a
time.

**Acceptance criteria**

1. Given a feature's sheet, when "Where it's been" is opened, then it lists
   the feature's places, newest first, each with its dates ("Since Jun 14,
   2024", "Jun 14, 2022 to Jun 13, 2024", "Until Jun 13, 2022", "In every
   year" for the only place, "Removed Jun 2, 2025"), and "Show" on each
   row with a shape this version can read. "Show" shows that place: on
   the view already on screen when it has the feature at that place;
   otherwise on the saved view when that has it (so the current place,
   shown during a visit, ends the visit: today's map, with no visit);
   otherwise as a visit to that place's last day (S05-12), which is
   today for a place that holds until today. The saved filter never
   changes. *(Updated on 2026-12-07 from S05-6's reading 1, agreed in QA
   round 15.)* [widget]
2. Given "Add an earlier place", then the user gives the day it moved from
   there (up to today, and before the next move), then the place (a point
   is placed; a line or an area starts from the earliest shape); it is the
   same write as "It moved later": the new placement takes the earliest
   placement's date, or none, and the placement that was earliest gets
   the day of the move, in one transaction. [widget]
3. Given "Change date" on a row, then any day up to today is taken; a date
   that passes or equals another place's shows S05-13's advice ("That is
   before the place from Jun 14, 2022, so the order of places changes."
   or "Another place has the same date. One of the two will show as
   replaced.") and saves, and the list shows the new order. Given "Remove
   this change", then the row is soft-deleted; the only placement with a
   shape can't be removed. Neither shows a message after it: the list
   shows the result. [widget]
4. Given "Fix position" (or "Fix the outline") on a row, then that place
   shows as in AC1 with "Move" (or "Edit shape") started for a fix:
   whatever the view, the box offers that one answer with the row's dates
   and the maps that change (S05-10 AC8), and saving changes that row's
   shape only, with "Fixed where Feeder 4 was …". On the current place
   that is today's map with "Fix position" alone, not "It moved".
   [widget]
5. Given a "Removed" row, or a row whose shape this version can't read
   (its dates and today's "Shape can't be shown in this version"), then
   it has no "Show" and no "Fix position"; it has "Change date" and
   "Remove this change". After "Remove this change" on a "Removed" row,
   the feature is on the map again from that date, at the place before.
   A row with a shape has "Remove this change" only when another row has
   a shape. [widget]
6. Given two placements with one date, then the one that doesn't count is
   shown as "Replaced: another place has the same date.", with "Remove
   this change" only. [widget]
7. Given a failed or refused write, then it shows with the tool's
   existing message: "Change date" and "Remove this change" show "The
   change couldn't be saved." over the list (S04-34 AC7), which stays;
   "Add an earlier place" and AC4's fixes write from the map's tool
   after the list and the sheet have closed, so their message ("The
   point couldn't be moved.", or "The shape couldn't be saved." for a
   line or an area) shows in the Map tab and the tool goes on (design
   6.11). *(Updated on 2026-12-07 from observation 68: as built and
   tested, S05-6's reading 6.)* [widget]
8. Given the list and its boxes, then they are on S04-43's guard list with
   buttons at least 48 dp. [widget]

**Notes for the developer**

- **Files:** `features/map/feature_sheet.dart` (the row), a new
  `features/map/places_sheet.dart` (the name is a suggestion),
  `features/map/map_screen.dart` (`_openFeature(String`; starting "Move"
  or "Edit shape" for a fix, on a date visit or on the view on screen).
- "Show" is the same step as an entry's link (S05-12), with the place
  named: the list and the sheet close, the camera goes to the place, and
  the feature's sheet opens over it.
- A tool asks for a fix only in two cases: on a visit to a date, and when
  started from this list (design 6.1). A move is recorded with "Move" on
  the sheet.
- "Change date" in this list is free (any day up to today), unlike the
  boxes' limits: the order follows the dates and nothing is refused,
  because a merge can make the same thing (6.6).
- *(Added on 2026-12-06, QA observation 33.)* "Free" is about the date
  chosen, not about which rows have the button. A replaced row has
  "Remove this change" only (AC6), and a "Removed" row, or one whose
  shape this version can't read, has no "Fix position" (AC5), as design
  6.1's table gives them. The writes refuse the rest as `invalid`
  (S05-25 AC2 and AC3), so AC5 and AC6 stand. This story needs S05-25.
- "Remove this change" on a "Removed" row says the feature was never
  taken down; "It's back" on the sheet says it went up again later.

**Handoff (developer, 2026-12-07)**

Built on `b13db86` (S05-14 merged; S05-11 and S05-27 in QA). Every
criterion is `[widget]` or `[unit]` and has tests; none is `[manual]`. No
package, schema, stored name or stored format change; `core/domain/` stays
pure. S05-25's refusals are what the list offers against, and nothing in
`core/data/` changed: every write is S05-9's (`setDate` and `remove`
without a view, `fix`, `movedLater` without a view).

- **What changed (`app/lib/`):**
  - `core/domain/map/place_list.dart` (new, pure): `PlaceListTexts` (the
    list's texts), `placeRows(history)` (every live row that says
    something, newest first by `comparePlacements`, each with its line and
    which of "Show", "Fix position" / "Fix the outline", "Change date" and
    "Remove this change" it has), `placeDatesLine(place)`, and
    `offerEarlierPlace(history, today)` ("Add an earlier place": the
    earliest place and the limits of the day it moved from there).
    - "Show" and "Fix": a place that counts, with a shape this version can
      read (S05-25 AC2's `offerFix`); "Fix" also needs a shape the map can
      move (a point, or `canEditShape`).
    - "Change date": a row that counts (S05-25 AC3).
    - "Remove this change": where `removePlacementProblem` allows it, the
      write's own rule (AC5).
    - A replaced row reads "Replaced: another place has the same date." with
      "Remove this change" only (AC6); a "not there" row reads "Removed Jun
      2, 2025"; a shape this version can't read adds "Shape can't be shown
      in this version" (`unreadableShapeLabel`).
  - `core/domain/map/map_links.dart`: `placeShowOpens(place, onScreen:,
    saved:, today:)` (AC1): the view on screen when it has the feature at
    that place (a visit kept), else the saved view (a visit ended), else a
    visit to the place's last day (today for a place that holds until
    today). Returns S05-12's `FeatureLinkOpening`.
  - `features/map/places_sheet.dart` (new): `showPlacesSheet` and
    `PlacesSheet`, a modal sheet over the feature's sheet (in the Map tab's
    navigator, `useSafeArea`), following the feature's rows
    (`mapFeaturesProvider`), so after a change the list shows the result.
    - "Change date" (AC3): Flutter's date picker through S05-4's
      `pickChangeDate` (any day from Jan 1, 1900 to today, the helper "Not
      sure of the day? Use Jan 1 of that year."), then `places.setDate`
      named with the row's `ShownDates` taken as the picker opens (D40).
      Saved, S05-5 AC9's `dateOrderAdvice` (computed on the rows before the
      save) shows under the title until the next change.
    - "Remove this change" (AC3, AC5, AC6): `places.remove`, at once.
    - Neither shows a message; a failure or refusal says "The change
      couldn't be saved." (`photoChangeFailedMessage`) over the list, which
      stays (AC7, S04-34 AC7, `writeSucceeded`).
    - Each wait is followed by the list's route token (`SheetAsking`,
      D44): a day picked after the list has gone is dropped.
    - "Show", "Fix position" / "Fix the outline" and "Add an earlier place"
      (after its date picker) close the list with a `PlaceListAction`
      (`PlaceListShow`, `PlaceListFix`, `PlaceListAddEarlier`).
  - `features/map/feature_sheet.dart`: "Where it's been", an outlined
    button (icon `Icons.timeline`) after "Remove" in the sheet's buttons,
    in every view (S05-14 left no gate). `_openPlaces` opens the list and,
    with its action, closes the sheet with it (only while the sheet's route
    is current, D04-17). `FeatureSheetResult` is now a sealed class:
    `FeatureSheetResult.move` and `.editShape` are kept as constants
    (`FeatureSheetMove`, `FeatureSheetEditShape`), and
    `FeatureSheetPlaces(action)` is new.
  - `features/map/place_change_box.dart`, `features/map/move_point.dart`:
    `earlierOn` on `ChangeAnswers`, `MovePointDialog` and
    `ShapeChangeDialog` ("Add an earlier place", AC2): "It moved later" (or
    "It changed later") alone, on the day chosen, with S05-10's line, the
    sentence that names the dates the new place holds, the maps that change
    and S05-13's advice; no "Change date"; the tool's own title in every
    view; asked even in today's plain case. `fixOnly` (built by S05-10 for
    this story) is now passed by the map.
  - `features/map/map_screen.dart`: the hunks below.
- **`map_screen.dart` hunks** (S05-26's `MapButtons` and `_showProperty`
  are untouched):
  1. Imports: `places_sheet.dart`.
  2. State fields: `_moveFrom` (after `_moveRun`) and `_editFrom` (after
     `_editFeature`), each a `_FromPlaces?`.
  3. `_askBeforeView`'s doc comment reworded (S05-27's reading 1): the
     filter's and the cards' question; a link asks in `_openLink`.
  4. `_openLink`: its tail (end the tools, close a sheet, set the visit,
     move the camera) moved, unchanged, into a new `_showOpening(opening)`;
     `_openLink` asks as before and then calls it. New `_fromPlaces(id,
     action)` after it: reads the row's place as stored now, works out
     `placeShowOpens` with the view on screen and the saved view, and then
     for "Show" calls `_openLink` (so a tool with unsaved work would ask
     first, though none runs while a sheet is open), and for "Fix" and "Add
     an earlier place" calls `_showOpening` and starts "Move" (a point) or
     "Edit shape" from the place's shape, marked `_FromPlaces.fix()` or
     `_FromPlaces.earlier(date)`.
  5. `_openFeature`: a `FeatureSheetPlaces` result goes to `_fromPlaces`;
     the switch is on the sealed types; the move's start is the new
     `_startMove(feature, {from})`.
  6. `_startEdit` takes `from`; `_endEdit` and `_endMove` clear it.
  7. `_saveEdit` and `_confirmMove`: with `from`, the box always asks (the
     plain case included) and gets `fixOnly` / `earlierOn`; the write gets
     `from`; the message gets `fixOnly`.
  8. `_announceChange` takes `fixOnly` (to `changeSavedMessage`, so
     today's fix from the list says "Fixed where Feeder 2 was …");
     `_writePlace` takes `from`: "Add an earlier place" is `movedLater`
     with no view (S05-9's "Add an earlier place").
  9. A private `_FromPlaces` class before `_MapBody`.
- **Tests** (T1, T2: each in its unit's file; no test imports a test file):
  - `test/core/domain/map/place_list_test.dart` (new, 18): AC1's lines and
    buttons ("Since …", "… to …", "Until …", "In every year", "Removed
    …", "Fix the outline", an area of two parts); AC5 (a "Removed" row, an
    unreadable shape, the only shape, and "Remove this change" exactly
    where `removePlacementProblem` allows it over every history of up to
    four rows); AC6; AC2's offer and limits.
  - `test/core/domain/map/map_links_test.dart`: group "S05-6 AC1" (7):
    `placeShowOpens` in each case, Q211's current place, a past year saved,
    the first of two places in one year.
  - `test/features/map/places_sheet_test.dart` (new, 34): AC1 (5), AC2 (7:
    a visit, the 2023 map, today's map, an area, a point added today,
    "Cancel"s), AC3 (4), AC4 (4: today's map, a visit, 2023, an area added
    today), AC3/AC5 for observation 61 (2: a removal made today, a move
    made today), AC5 (2), AC6 (1), AC7 (8: failed and refused for "Change
    date" and "Remove this change", "Add an earlier place" refused, "Fix
    position" and "Fix the outline" failed, D44 for the picker), AC8 (2).
  - `test/support/remove_ranch.dart` (new): S05-14's `RemoveRanch`, its
    feeders' places and `point`, moved unchanged from
    `feature_sheet_remove_test.dart` (T2), which now imports it (dated
    note in its header; its unused imports went).
  - `test/support/system_bar_surfaces.dart` (AC8): a row that opens the
    list (with a move and a replaced row, scrolled to its end), and four
    named rows for the boxes a tool from the list shows (the `_confirmMove`
    and `_saveEdit` keys).
  - No existing test changed its expectation; no "(as built)" test pins
    what this story changes.
- **Probes** (each broken alone, its tests run, then restored; logs
  `dev-s05-6-probe-*.log`, script `dev-s05-6-probe.py`):
  - a replaced row given "Change date": 2 fail;
  - a "Removed" row given "Show"/"Fix": 6 fail;
  - "Remove this change" on every row: 6 fail;
  - `placeShowOpens` ignoring the view on screen: 1 fails (the visit
    kept); ignoring the saved view: 1 fails (the visit ended);
  - "Add an earlier place" up to today instead of the earliest place's last
    day: 4 fail;
  - "Fix" started without `fixOnly`: 6 fail;
  - "Add an earlier place" written with the view (`movedLater(view:)`): 4
    fail (the write refuses it on a visit or today's map);
  - `_saveEdit` without the box in the plain case: 2 fail; `MovePointDialog`
    likewise: 1 fails;
  - the list's check after its write removed: the late-answer scan fails;
    after its picker: 2 fail (the scan and the D44 test);
  - the list's failure said in the Map tab instead: 4 fail;
  - no advice after "Change date": 2 fail;
  - no "Fixed …" message for a fix from the list on today's map: 2 fail;
  - the guard row's key renamed: 19 fail (the scan, and the guard).
- **Runs:** `flutter analyze`: no issues. `dart format
  --set-exit-if-changed lib test`: no change. No generated code touched.
  The committed shards (T4; `dart run tool/test_shards.dart --shard k
  --of 3 --run`, 705 files; 1 and 2 together, then 3, beside QA's runs),
  in UTC: shard 1 (235 files), 3,343 passed, 7 skipped, 25:45; shard 2
  (235 files), 3,093 passed, 2 skipped, 25:10; shard 3 (235 files), 3,148
  passed, 3 skipped, 15:34. In all 9,584 passed, 12 skipped (the host's),
  none failed; the late-answer, refusal, import and layers scans and
  S04-43's guard (with the new rows) among them. Logs
  `dev-s05-6-shard-{1,2,3}.log` in the session's scratchpad.
  The changed date tests (`places_sheet_test.dart`, `place_list_test.dart`,
  `map_links_test.dart`, 85) pass with `TZ=Australia/Sydney` and
  `TZ=America/Chicago`: `places_sheet_test.dart` reads today from the
  clock in the local zone where it names it.
- **How to verify:** on a phone, open a feeder that moved ("Where it's
  been" on its sheet): its places newest first; "Show" on an older one
  visits its last day; "Fix position" there drags and asks "Fix position"
  alone; "Change date" past another place shows the advice; "Remove this
  change" on a "Removed" row puts it back; "Add an earlier place" asks a
  day, then the point is dragged and "It moved later" asked.
- **Readings for QA and the analyst:**
  1. *"Show" and the view* (AC1, design 6.1). The view on screen when it
     has the feature at that place; else the saved view (so a visit ends
     for the current place on today's map, Q211's "today's map, with no
     visit"); else a visit to the place's last day. With a past year saved,
     the current place, which that year's map doesn't have, opens as a
     visit to today with "Show 2023", as S05-27 reads a link's case (c):
     the saved filter is never changed.
  2. *"Add an earlier place"* (AC2). The day is asked first, in the list,
     with the limits of S05-9's `movedLater` without a view; the picker
     opens on the last day allowed. Then the earliest place shows as for
     "Show" and "Move" (or "Edit shape") starts from it. No text is new:
     the box after the drag or the Save is the tool's own title with "It
     moved later" ("It changed later") alone, S05-10's line ("It was here
     until it moved on Jun 14, 2022."), sentence ("This changes where
     Feeder 2 was up to Jun 13, 2022. From Jun 14, 2022 nothing
     changes.") and maps line, so the box names the dates it changes
     (D40). It has no "Change date" (the day was just chosen), and keeps
     the tool's own title on a past year too, since the year shown may not
     be among the maps that change. Saved, S05-10's message shows ("Feeder
     2 was here until Jun 13, 2022."); 6.11 gives none for this answer.
     The button is hidden when the map has nothing to start from (a "not
     there" row first, an unreadable shape, an area of several parts) or
     no day is left (the earliest place began today).
  3. *The advice after "Change date"* (AC3) shows in the list, under its
     title, after the save, until the next change: there is no box between
     the picker and the save, and the list shows the result.
  4. *"Remove this change" asks nothing*: no text was given for a
     question, and "Change date" or another "Add" puts a row back.
  5. *"Remove this change" on a row with a shape* (AC5) follows the write
     (`removePlacementProblem`): "another row has a shape" counts rows that
     count, so a shaped row replaced under a "not there" row doesn't let
     the last place go (S05-9's reading 4).
  6. *AC7's "over the sheet"*: "Change date" and "Remove this change" say
     it over the list. "Fix" and "Add an earlier place" write from the
     map's tool, after the list and the sheet have closed, so their
     message shows in the Map tab and the tool goes on, as the tools do.
  7. *"Fix the outline" on an area of several parts* isn't offered, as the
     sheet offers no "Edit shape" for one (S03-11 AC6); its row has "Show".
  8. *The list's subtitle* is the feature's name, under "Where it's been".
  9. *Observation 61*: the closing line "To change that, use "Where it's
     been"." now names a list that exists. A removal made today is undone
     with "Remove this change" on its "Removed" row, and a move made today
     with "Remove this change" on its row (two tests).

**QA (round 15, 2026-12-07, on `842b391`)**

Done. All eight criteria pass (`docs/qa/sprint-05-report.md`, "Round 15:
S05-14 and S05-6"); none is `[manual]`.

- **"Show"** opens the view on screen, else the saved view, else a visit
  to the place's last day; the saved filter never changes (QA's tests:
  a past year saved, a visit kept and ended, the year boundary).
- **"Add an earlier place"** writes `movedLater` with no view, inside the
  earliest place's limits. Its box's words are S05-10's "It moved later",
  which design 6.1 calls the same write, and each is true here; the
  tool's own title is right on a past year too.
- **Readings.** All nine agreed. Reading 4 leaves observation 69 for the
  phone check: a shape removed with "Remove this change" can't be brought
  back exactly. Readings 2 and 6 leave words for "Texts and labels" and
  AC7 (observation 68).
- **Observation 61** is closed. **Observation 65** is half closed:
  `_askBeforeView`'s doc is right, and `_setVisit`'s goes with
  observation 70.
- **The merge** lost nothing from either side in `map_links_test.dart`
  or `feature_sheet_remove_test.dart`.
- **QA's tests** (8, T1, T2): `places_sheet_test.dart`,
  `group('QA S05-6 (round 15)')`.
- **Runs** (with QA's 11 tests): `flutter analyze` no issues; `dart
  format` unchanged; the committed shards (T4, `--of 3`) in UTC: shard 1,
  236 files, 2,882 passed; shard 2, 236 files, 3,293 passed, 9 skipped;
  shard 3, 235 files, 3,480 passed, 3 skipped. 9,655 passed, 12 skipped,
  none failed. Logs `qa-r15-*` in the session's scratchpad.

### S05-28 Date tests that pass in any time zone (optional)

Status: Done (QA Sprint 5 round 17)
Traces: D2 (dates read by their fields), O58 (CI's two zones, unchanged), T1, T2, T4; QA observations 41 (round 7), 46 (round 8), 66 (round 14) and 67 (round 15)

Added on 2026-12-06 by the second triage. Test files only: no code under
`app/lib/` and no change to CI. Optional: if it isn't `Done` when the
rest is, it moves to the next release; nothing depends on it.

**Acceptance criteria**

1. Given a helper in `test/support/` (for example `test_dates.dart`: the
   clock's calendar date in the zone the test runs in, read by its fields
   as the app reads today, `calendarDate(clock.toLocal())`, and a day
   before or after it), then its own tests pass in UTC,
   `TZ=America/Chicago` and `TZ=Australia/Sydney` (targeted runs, named
   in the handoff), and it imports only `lib/` and packages (T2). [unit]
2. Given the twenty-nine tests QA found failing in Sydney, then each derives
   its expected dates from its clock through the helper, or builds its
   clock as a local time, keeps every assertion and what it tests, and
   carries a dated note. They are, for observation 41:
   `test/core/data/map_feature_repository_test.dart`'s "S05-1 AC4, S05-9
   AC4: a date after today, a date with a time of day, …";
   `test/core/data/place_writes_test.dart`'s "S05-9 AC4: each change
   refuses what S05-13 refuses …" and its two seeded AC6 tests;
   `test/features/map/feature_photos_test.dart`'s "S05-7 AC4: when it was
   taken, else the day it was added";
   `test/features/log/map_location_test.dart`'s "S05-7 AC3: the entry
   form shows the advice under 'Location on map' …"; and
   `test/features/log/entry_photos_test.dart`'s "S03-16 AC14: each
   thumbnail's semantics label". For observation 46, six in
   `test/features/map/place_change_box_test.dart`: AC1's "It moved",
   AC2's two, AC3's "It changed", AC4's "day of its latest move" and
   AC8's two answers. *(Added on 2026-12-07 from QA observations 66 and
   67.)* For observation 66, `test/features/map/map_on_date_test.dart`'s
   "S05-12 AC2 (c): it wasn't there yet and 2023 is chosen: a visit to
   today, its place holding until today", and eleven in
   `test/features/map/feature_sheet_remove_test.dart`: "S05-5 AC1:
   'Change date' offers the days after the current place began up to
   today, …"; S05-5 AC10's three ("Feeder 4 moved today: 'No longer
   there' isn't offered; …", "Feeder 4 moved today, with the current
   year chosen: …" and "an area added with 'On the property since'
   today reads …"); "S05-5 AC2: saved with today: the feature, its
   entries and its photos are kept; …"; S05-5 AC5's two ("with the
   current year chosen, a feature taken down earlier this year: …" and
   "'Change date' offers the days after the 'not there' date up to
   today; …"); "S05-5 AC6 (D04-17): 'No longer there' ending after
   another property became current: …"; "S05-5 AC8: 'Add photos' tapped
   while 'No longer there' writes: …"; and QA round 13's two, "QA S05-5
   (round 13, reading 3's second case): removed today with the current
   year chosen: …" and "QA S05-5 AC2 (round 13, observation 60): on a
   360 x 640 dp phone at 2.0x text, …". For observation 67, four more in
   that file: "S05-14 AC1, AC8: 'Change date' under each answer offers
   its limits; …", "S05-14 AC4: on the map on May 1, 2023, 'Remove'
   opens 'Remove Feeder 5?' …", and S05-14 AC5's two ("on the 2023 map,
   Feeder 6 'Removed Jun 2, 2023' offers 'It's back' …" and "on the map
   on Mar 1, 2023, Feeder 6 shows 'Removed Jun 2, 2023' …"). The eight
   files pass in UTC, Chicago, Sydney,
   `Pacific/Kiritimati` (UTC+14) and `Pacific/Pago_Pago` (UTC−11)
   (targeted runs, named in the handoff with their counts). [unit, widget]
3. Given one full run of the committed shards (T4) with
   `TZ=Australia/Sydney`, then the handoff lists every failure by file
   and test. Fixtures that assume CI's zones, in files a Sprint 5 story
   changed, are fixed as in AC2; the others are listed for merge on touch
   ("Dates in tests", under "Build order"); and a failure that shows the
   app wrong is reported to the analyst as such, not changed in the test.
   [manual: the run's logs, named in the handoff]
4. Given `.github/workflows/ci.yml` and `app/tool/test_shards.dart`, then
   neither changes: CI still runs UTC and US Central in full (O58).
   [manual: read in review]

**Notes for the developer**

- **Files:** a new `test/support/test_dates.dart` (the name is a
  suggestion) and its test, and the eight test files above. Start after
  S05-10 and S05-8 have merged (`place_change_box_test.dart`,
  `place_writes_test.dart`); both have, and so have S05-14 and S05-6,
  the last stories to change `feature_sheet_remove_test.dart`.
- *(Added on 2026-12-07 from QA observations 66 and 67.)* The fifteen in
  `feature_sheet_remove_test.dart` share one fixture, `RemoveRanch`
  (`test/support/remove_ranch.dart`), whose clock is Dec 5, 2026 at
  15:00 UTC, already Dec 6 east of UTC+9. `places_sheet_test.dart` uses
  it too and passes in Sydney and Chicago, since it reads today in the
  local zone; a change to the fixture keeps that file passing in all
  five zones. QA's own tests in `feature_sheet_remove_test.dart` (rounds
  14 and 15) read today in the local zone already (`localToday`, local
  to their group); the helper can replace that copy when the file is
  touched.
- A clock built as a local time (`DateTime(2026, 11, 28, 15)`) is the
  same date in every zone; one built in UTC isn't, and no UTC time is,
  since the zones span 26 hours. A test about what is stored in UTC keeps
  its UTC clock and derives the local date it expects.
- **Why not a third zone in CI, or a test rule:** the owner set CI's two
  zones ("Both time zones still run in full") and T1 to T4 (O58). A third
  zone would add a shard run's time to every push. Nothing here asks for
  either; if the owner wants the note under "Build order" for every
  sprint, the main session can propose it as T5.
- The app was right in all twenty-nine (QA rounds 7, 8, 14 and 15): the
  fixtures were written for
  Texas and UTC. Sydney is the zone QA used, east of UTC, where D05-2
  showed.

**Handoff (developer, 2026-12-07)**

Built on `6ac5baf`. Test files only: nothing under `app/lib/`, and
`.github/workflows/ci.yml` and `app/tool/test_shards.dart` are unchanged
(AC4). No package. Every assertion is kept; only how a test's clock or its
expected dates are built changed, and each changed test has a dated note
("Changed on 2026-12-07 by S05-28 ..."). None of them is "(as built)".

- **The helper (AC1):** `test/support/test_dates.dart` (new). It imports
  only `lib/` (`core/domain/formatting.dart`, `core/domain/map/placements.dart`),
  so T2 holds and `test_imports_test.dart` passes with the allow-list
  unchanged.
  - `localDate(moment)` is `calendarDate(moment.toLocal())`, the clock's
    date in the zone the test runs in, read as the app reads today.
  - `localDateAfter(moment, days)` is a day before or after it.
  - `localDateText(moment)` is the same date as the app writes it.
  - `localMoment(y, m, d, [hour = 15, minute])` is a clock built as a local
    time, returned in UTC as a test clock is. It is the same date in every
    zone, and in UTC it is exactly `DateTime.utc(y, m, d, 15)`.
  - Its tests are in `test/test_dates_test.dart` (8 tests, beside
    `test_imports_test.dart`, which tests the other support scan). They
    check `localDate` against the app's own `localToday`, and the zone's
    answer against its offset. Probe: `localDate` without `toLocal()`
    fails 4 of 8 in Sydney.
- **The twenty-nine (AC2), by file:**
  - `map_feature_repository_test.dart`: "a date after today" is
    `localDateAfter(clock, 1)`.
  - `place_writes_test.dart`: `_now` is `localMoment(2026, 12, 5)`. The
    seeded AC6 clock is `localMoment` of each seeded today, where it was
    today + 15 h UTC.
  - `feature_photos_test.dart`, `entry_photos_test.dart`: `takenAt` is a
    local 18:00.
  - `map_location_test.dart`, `map_on_date_test.dart`: the expected
    "today" text is `localDateText(ranch.map.app.now)`.
  - `place_change_box_test.dart`: its `Ranch`'s two clocks are local 15:00
    (May 1 and Nov 28, 2026).
  - `feature_sheet_remove_test.dart`: `RemoveRanch`'s today clock (in
    `test/support/remove_ranch.dart`) is `localMoment(2026, 12, 5)`. The
    May 1 clock stays UTC, because `places_sheet_test.dart`'s raw rows
    are stamped relative to it. Round 14's group-local `localToday` now
    calls the helper. Round 15's `todayOf` returns a local `DateTime` for
    the picker, so it stays as it was.
- **AC3, the Sydney run found 13 more in Sprint 5 files, fixed the same
  way:**
  - `place_writes_test.dart`'s S05-8 AC9 (3) and AC10 (3). The fix is
    `_now` as above, plus the added date expected as
    `localDate(DateTime.utc(2025, 3, 3, 15))` or `localDate` of the 2009
    clock. In each of these the UTC clock and the `createdAt` assertion
    are kept.
  - `place_writes_qa_test.dart` (5): `_now` is local. The next day's
    clock is `localMoment(2026, 12, 6)`, and the added date is derived.
  - `boundary_change_box_test.dart` (4): `ranch()`'s clock is
    `localMoment(2026, 11, 28)`. The "first drawn today" test (S05-8 AC1,
    AC9) passes the clock's moment as its `drawnOn`. In UTC that is the
    same text as before.
  - `feature_form_since_test.dart` (S05-5 AC4, picker), `feature_sheet_test.dart`
    (S03-10 AC7, form date and `startDate`) and `map_fixes_test.dart`
    (S05-10 AC2, picker): today is derived with `localDate`.
  - `feature_service_test.dart` (QA S05-5 AC6, round 13): the future date
    is `localDateAfter(clock, 1)`.
- **Zone runs (AC1, AC2), counts after the change:**
  - The helper's test, the eight files, `places_sheet_test.dart` and
    `test_imports_test.dart`: 361 passed in each of UTC, Chicago, Sydney,
    Kiritimati and Pago Pago, none failed. Logs: `dev-s05-28-after-*`.
    Chicago's is `dev-s05-28-after2-America-Chicago.log`: the first
    Chicago run was killed by another session's `pkill -f flutter_tester`
    and was rerun.
  - Before the change the nine files had 342 tests. In Sydney and in
    Kiritimati 307 passed and 35 failed: the 29 and the 6 S05-8 tests.
    In Pago Pago all 342 passed. Logs: `dev-s05-28-sydney-before.log` and
    `dev-s05-28-before-*`.
  - The six AC3 files (place_writes_qa, boundary_change_box,
    feature_form_since, feature_sheet, map_fixes, feature_service): 172
    passed in each of Sydney, Kiritimati, Chicago and Pago Pago. UTC is
    the shards below. Logs: `dev-s05-28-ac3files-*`.
  - All logs are in the session's scratchpad.
- **Sydney full run (AC3), the committed shards with
  `TZ=Australia/Sydney`, taken after AC2's changes and before AC3's:**
  - Shard 1: 236 files, 2,880 passed, 15 failed.
  - Shard 2: 236 files, 3,275 passed, 10 skipped, 21 failed.
  - Shard 3: 236 files, 3,476 passed, 4 skipped, 7 failed.
  - In all: 43 failed. 13 are in files a Sprint 5 story changed, fixed
    above. The other 30 are listed below for merge on touch.
  - Logs: `dev-s05-28-shard-Australia-Sydney-{1,2,3}.log`. The failure
    list is `dev-s05-28-sydney-failures-all.txt`.
  - None of the 43 shows the app wrong. In each, the app reads today, or a
    stored moment's date, as the clock's local date (D2), and the fixture
    expected the UTC date of a 15:00 or 18:00 UTC clock, which east of
    UTC+9 (or UTC+6 for 18:00) is the next day. So nothing goes to the
    analyst as an app defect.
- **For merge on touch** (files no Sprint 5 story changed; each expects the
  UTC date of its clock):
  - `core/app/notification_taps_test.dart`: S03-5 AC8, a practice chore's
    route.
  - `core/app/notification_taps_qa_round8_test.dart`: QA S03-5 AC8, the
    cold-start payload.
  - `core/app/today_qa_test.dart`: QA S03-24 AC4, B's form with
    date=today.
  - `features/end_to_end_qa_test.dart`: QA S01-11 AC15.
  - `features/home/schedule_sections_test.dart`: S02-18 AC8 and AC9.
  - `features/import/practice_years_qa_test.dart`: QA S02-15 AC4, S02-16
    AC3.
  - `features/log/entry_documents_test.dart`: S03-18 AC1. The receipt name
    uses the local time, as built.
  - `features/log/entry_screen_qa_test.dart`: QA S02-14 AC6, the picker
    ends today.
  - `features/log/log_form_today_qa_test.dart`: QA S03-24 AC4, D03-41.
  - `features/log/log_work_qa_test.dart`: QA S01-11 AC11, AC12.
  - `features/log/log_work_test.dart`: S01-11 AC4, AC5 and AC6.
  - `features/plan/edit_plan_test.dart`: S02-13 AC8 and AC11.
  - `features/plan/plan_edit_followups_test.dart`: S03-30 AC6, and AC8's
    four.
  - `features/plan/plan_edit_followups_qa_round10a_test.dart`: QA S03-30
    AC6/AC7, and AC6.
  - `features/plan/plan_edit_qa_test.dart`: QA S02-13 AC2 AC7 AC8 AC9, and
    AC8.
  - `features/schedule/added_after_window_test.dart`: S02-23 AC9's two.
  - `features/schedule/agenda_screen_test.dart`: S02-18 AC3 and AC4.
  - `features/settings/backup_screen_test.dart`: S03-26 AC3, the zip named
    for the local date.
- **Definition of done:** `flutter analyze` found no issues, and
  `dart format --set-exit-if-changed lib test` changed 0 files. The full
  suite in UTC, as the committed shards:
  - Shard 1: 236 files, 2,895 passed.
  - Shard 2: 236 files, 3,297 passed, 9 skipped.
  - Shard 3: 236 files, 3,484 passed, 3 skipped.
  - In all: 9,676 passed, 12 skipped, none failed. Logs:
    `dev-s05-28-shard-UTC-{1,2,3}.log`.
  - Both full runs count 9,688 tests. Sydney skips two more than UTC (14
    against 12).
- **Readings for QA:**
  1. AC2 allows either fix, so I chose per fixture. A shared or file-wide
     clock (`_now`, `Ranch`, `RemoveRanch`, `ranch()`) is built as a
     local time, so its hard-coded dates hold in every zone. A test whose
     point is a stored UTC moment's local date (S05-8 AC9's "the added date
     is the local date of the first row's created_at") keeps its UTC clock
     and derives the date it expects. In UTC, each changed clock is the
     same moment as before.
  2. With `place_writes_test.dart`'s `_now`, `place_writes_qa_test.dart`'s
     `_now`, `place_change_box_test.dart`'s `Ranch`, `ranch()` in
     `boundary_change_box_test.dart` and `RemoveRanch` now local, every
     test using them runs on the local clock. Only the listed tests carry
     a per-test note; each fixture carries its own note.
  3. The eight files and the six AC3 files also pass in Kiritimati
     (UTC+14) and Pago Pago (UTC-11), which no earlier run covered.

**QA (round 17, 2026-12-07, on `baa7ddb`)**

Done. All four criteria pass (`docs/qa/sprint-05-report.md`, "Round 17:
S05-28"); AC3's and AC4's manual checks were made from the logs and by
reading.

- **The helper** imports only `lib/` (T2). Its tests catch a helper that
  reads UTC in every zone but UTC, and one that builds its clock in UTC
  (QA's probes). QA added 2 tests that pick a moment whose UTC and local
  dates differ in the zone they run in.
- **Every changed test** keeps its tests and assertions (the same counts
  per file as at `6ac5baf`), and only how its clock or expected date is
  built changed, with a dated note. The 17 files pass in UTC, Chicago,
  Sydney, Kiritimati and Pago Pago (537 each, QA's 4 included).
- **The local fixtures** are no weaker: at 15:00, UTC or local, no test
  told a UTC read of an added date from a local one in CI's zones, before
  or after. QA added 2 tests in `place_writes_qa_test.dart` that do, in
  Chicago too (observation 85).
- **AC3:** 43 failures in Sydney, 13 fixed and 30 listed; QA's Sydney run
  of six of the 18 listed files found the same 12, each the app rightly
  showing the local date.
- **Observations 82 to 85** (no defect): S05-29's heading, which the
  handoff swallowed and QA restored (next); the "13 more" heading that
  lists 19, and the list of 30 kept only in this handoff; `RemoveRanch`'s
  May 1 clock, which passes local too; and choosing a moment near
  midnight to test a stored moment's local date.

### S05-29 `MapFilter.showing` goes (optional)

Status: Todo (moved to the next release on 2026-12-07, O61: not `Done` when the rest was)
Traces: MAP-9, S03-13 AC5, S04-31, S04-38, D21; design 6.3; QA observations 39 (round 6) and 50 (round 10); S05-25 AC1

Added on 2026-12-06 by the second triage. Plumbing in
`core/domain/map/` and its tests, with no screen and no text: S05-25 AC1
one level down. Optional: if it isn't `Done` when the rest is, it moves
to the next release; nothing depends on it.

**Acceptance criteria**

1. Given `core/domain/map/map_filter.dart`, then `MapFilter.showing`
   (S04-38's "Show") is gone: nothing in `lib/` has called it since
   S05-25 removed `MapFilterStore.showFeature`, and design 6.3's "Show"
   is `showingInView` (through `MapFilter.showingOverTime`;
   `showingOnDate` on a date). `hidesByYear` stays (`visibleFeatures`
   uses it), and so does `MapFilterTexts.showing`, the count's text,
   which is another function. [unit]
2. Given `MapFilter.showing`'s tests, in
   `test/core/domain/map/map_filter_show_test.dart` (S03-13 AC5, S04-31),
   `map_legend_test.dart`, `map_filter_show_year_test.dart` and
   `map_filter_show_year_round10_qa_test.dart`, then each is removed only
   when a test of `showingInView`, `showingOverTime` or `showingOnDate`
   has the same arrangement and asserts at least as much (merge on
   touch), and is otherwise rewritten against `showingInView`, with a
   dated note. A test whose feature is there in the chosen year with no
   work logged expects design 6.3's rule (the switch goes off and the
   year stays), as S05-25 AC1's did. A file left with no test is deleted
   (T1). The handoff lists each old test with its twin or its rewrite, as
   QA round 10 did for S05-25 AC1. [unit]
3. Given the rewritten tests, when `showingInView` is broken to leave the
   feature's activity hidden (a probe), then a test fails; the handoff
   names the probe. [unit]

**Notes for the developer**

- **Files:** `core/domain/map/map_filter.dart`, and the four test files
  in `test/core/domain/map/`. What `map_legend_test.dart` uses `showing`
  for is the first thing to read: a fixture that only needs a filter
  with the feature shown can build that filter directly.
- **Why now** (observation 50): dead code that still applies S04-38's
  rule invites the next caller to use the wrong "Show"; S05-25 removed
  its one caller for the same reason. It shares no file with S05-6,
  S05-26 or S05-28.

### S05-30 A tool's bar keeps its buttons whole

Status: Done (QA Sprint 5 round 18; AC7 is a phone check for the release)
Traces: D05-15 and D05-16 (fixes both); MAP-3, MAP-6, NFR-5, NFR-10; S03-9 (AC3's three location messages), S03-10, S03-11, S03-32 AC6, S04-32 AC2, S05-26 AC6; D03-111, D03-140; D47 (accepted, O60); `docs/design/map-overlays-small-screens.md` 5.1 and 6

Added on 2026-12-07 from the architect's design for the map's overlays on
small screens (`docs/design/map-overlays-small-screens.md`, "the overlays
design" in this story and S05-31; its section 9.1). Required for v0.5.0
("Release conditions"). Built first, in one batch with S05-31, which uses
its checker. It rests on D47, accepted by the owner on 2026-12-07 (Q217,
O60). No schema, stored name, text, route or package change, and
nothing needs the network (the overlays design, section 3: nothing here
is stored).

As a landowner using a map tool on a phone turned sideways, or at large
text while a location message shows, I want the tool's "Cancel" and
"Finish" whole and above the message, so that I can always finish or
cancel what I'm doing.

**Acceptance criteria**

1. Given a 640 x 360 and a 568 x 320 dp phone (turned sideways), at 1.0x
   and 2.0x text, with no message, when "Point at the center of the
   map", "Move", drawing an area or editing a shape runs, then nothing
   overflows or throws; "Cancel" and the bar's main button are whole, at
   least 56 dp high and inside the bar; and the bar starts at the map's
   bottom edge and ends above the navigation bar (D05-15). [widget]
2. Given S04-32 AC2 with the longest of S03-9 AC3's three location
   messages, chosen by the test from the three texts by length and not
   by name (today `locationDeniedMessage`, "Location is off for …"), at
   360 x 640 dp and 1.0x and at 320 x 568 dp and 2.0x, when the message
   shows during each drawing mode and the shape edit, then "Cancel" and
   "Finish" (or "Save") are whole, end above the message and a tap on
   each reaches it; nothing overflows; and when the message goes, the
   bar, its buttons and the map are back where they were (D05-16).
   [widget]
3. Given the state the body can't hold (568 x 320 dp, 2.0x text, drawing
   an area, the longest message), when the message shows, then nothing
   overflows or throws and the bar's buttons keep their full height (the
   message may cover the bar for its seconds, the overlays design 5.1);
   when the message goes, every box (the map, the bar, its buttons) and
   the camera's center are what they were before it. [widget]
4. Given each bar alone at 320 dp wide and 2.0x text with bold text, in
   a box as tall as the body allows, then its buttons are whole, and the
   crosshair's "Place point" and "Use my location" are whole on their
   two lines (about 80 dp high): a bar's height comes from its layout.
   [widget] No constant for a bar's height is added to `lib/`. [manual:
   read in review]
5. Given a bar that had room before (its cap at or above its buttons'
   part), then nothing moves: S03-32 AC6's, D03-111's and D03-140's
   matrices and S04-32 AC2's other tests pass unchanged, except the
   tests the notes name (T3). [widget]
6. Given the checker of the overlays design's section 6, then it exists
   in `test/support/` with its seven checks and imports only `lib/` and
   packages (T2); and in the grid in `map_overlays_layout_test.dart`, the
   rows for the four bars with no message, and for the two lifting bars
   (drawing, shape editing) with the longest message, pass its bar
   checks (5 and 6) with no overflow in a bar's own column. Its other
   checks over the whole grid are S05-31 AC6. [widget]
7. On a phone turned sideways: "Point at the center of the map" and a
   drawing show their buttons whole. At the largest text on the smallest
   phone at hand, with location off, draw an area and tap "Add my
   position": "Cancel" and "Finish" stay above the message. [manual]

**Notes for the developer**

- **Files:** `features/map/map_screen.dart` (`_MapBody`: `maxBarHeight`,
  `minMapHeight`, `tool-bar-lift`), `features/map/crosshair.dart`
  (`CrosshairBar`), `features/map/drawing/drawing_bar.dart` (`_Bar`); a
  new checker in `test/support/` (for example `map_body_checks.dart`;
  the name is a suggestion); `test/features/map/map_overlays_layout_test.dart`
  (the grid, T1: the layout's file), `map_messages_test.dart` and
  `map_messages_round5_qa_test.dart` (comments only).
- **The rule (the overlays design 5.1):** a bar's cap is a cap on its
  text, not on its buttons.
  - The bar is bounded by the body, not by the cap. Its column keeps
    `Flexible` text over a gap and the button row, as now, so the layout
    gives the buttons their height first.
  - A small widget around each bar's scrolling part takes the height it
    is given and gives its child that much less, by "the body less the
    cap", never under zero. `_MapBody` passes the amount down (an
    inherited widget, for example), with the cap worked out as today
    (`maxBarHeight`, on the body less the lift). No number for a bar's
    height is written anywhere, so a wrapped or translated label counts.
  - The lift is flexible: the spacer under a lifting bar asks for the
    message's height and takes what the body leaves after the bar.
  - `minMapHeight` becomes what the map keeps where the body allows, not
    a promise; its comment and `maxBarHeight`'s say so.
- **What follows** (the overlays design 5.1, measured on a throwaway
  build): at 640 x 360 dp the crosshair's bar is 92 dp and the map 132
  dp; at 320 x 568 dp and 2.0x, drawing, with "Location is off for …",
  the bar is 88 dp with "Cancel" and "Finish" whole above the message and
  the map 76 dp for the message's four seconds; where the cap was already
  above the bar's buttons, every box is where it is today.
- **The checker** is the design's sweep `check`, made to fail instead of
  list, given the tester and whether a tool's bar shows; its seven checks
  are the overlays design's section 6 table. `overflowingFlexes` moves
  into it from `map_overlays_layout_test.dart` (no other file uses it).
  It keeps its own small rect helpers rather than importing the layout
  file's, so T2's allow-list gains no line (moving `pumpMap`,
  `useLargeText` and the modes to `test/support/` is merge on touch, not
  this story: the overlays design, section 11).
- **The grid** (the overlays design, section 6): 320 x 568, 360 x 740, 360
  x 640, 640 x 360 and 568 x 320 dp; 1.0x, 1.3x and 2.0x; no tool, "Point
  at the center of the map", "Move", drawing an area, editing a shape,
  each on a property with a placed point (`pumpMap(place: true)`, so
  "Show property" shows); offline; three moments (before the message,
  while it shows, after it goes, when the map's box is what it was); the
  light theme, and both themes at 320 x 568 and 568 x 320 dp at 2.0x;
  one more row with a past year and a filter at 320 x 568 dp. This story
  adds the checker and the grid and runs the rows AC6 names with the bar
  checks; S05-31 runs all seven checks on every row. Until S05-31 lands,
  some of these rows still fail the button and chip checks (observation
  80; the chip cut to about 27 dp sideways), which is why AC6 runs only
  the bar checks.
- **Tests that change (T3):**
  - Deleted: QA's three "QA S05-26 AC6 (round 16, as built, D05-15): …"
    in `map_overlays_layout_test.dart` ("Point at the center of the map"
    and "Move" at 640 x 360 dp, the first at 568 x 320 dp). The grid's
    landscape rows replace them.
  - Renamed and changed, with a dated note: the two crosshair halves
    (light and dark) of "S05-26 AC6: offline on a 640 x 360 dp phone at
    text scale 2.0 …" lose "nothing overflows but the crosshair bar's own
    buttons (as built, D05-15: …)" and the one overflow they accept, and
    expect none.
  - Changed, with a dated note: `map_messages_test.dart`'s "S04-32 AC2:
    …" matrix uses the longest message, chosen by length, and its map
    height expectation becomes the least of 240 dp, 60% of what the
    message leaves, and what the message and the bar's buttons leave.
  - The "S03-9 AC3's longest message" comments in `map_messages_test.dart`,
    `map_overlays_layout_test.dart` and `map_messages_round5_qa_test.dart`
    are corrected: the timeout message is the shortest of the three.
- **Story notes with the handoff** (the overlays design 9.1): S05-26 AC6,
  here, gains a dated note that its crosshair half no longer accepts an
  overflow; S04-32 AC2 in `sprint-04.md` gains a dated note that "any
  other" message includes the longest.
- **Observation 70:** this is the next story to change `map_screen.dart`,
  so it rewords `_setVisit`'s doc comment ("Out of scope for v0.5.0",
  "Three doc comments"), with no criterion; QA's round checks it.
- **Evidence, not a patch:** the architect's throwaway build,
  `arch/prototype3.patch` in the session's scratchpad, with the probes
  and logs beside it (the overlays design, section 2), shows the rule
  removes every failure measured. It has no tests, no docs and prototype
  names: build from the design's text, not by applying it. The
  scratchpad is temporary and may be gone.
- **Not this story:** a fixed floor for the cap (D05-15's suggestion; not
  recommended, the bars' buttons differ and grow with wrapped labels);
  the crosshair's and "Move"'s bars lifting over a message (a small story
  for a later release, S03-32 AC6 and S04-32 AC2 pin today's behavior); a
  body shorter than a bar's buttons, a split-screen window under about
  250 dp tall, which still overflows (the rule's floor); a sideways
  layout (Q219). All are in the overlays design's section 11.
- No dialog, sheet or screen is new, so S04-43's guard list gains no row;
  nothing new waits, so S05-18's late-answer scan gains no exemption.

**Handoff (developer, 2026-12-07)**

Built with S05-31 in one batch, on `baa7ddb`. AC1 to AC6 have widget
tests; AC7 is `[manual]` and **not done** (phone steps below). No schema,
stored name, text, route or package change; nothing new needs the
network. Fixes D05-15 and D05-16.

- **What changed** (D47; the overlays design 5.1):
  - `app/lib/features/map/map_screen.dart`, `_MapBody`: the bar is
    bounded by the body, not by its cap. A new `ToolBarCap` around it
    tells the bar how much of the body lies over its cap
    (`maxBarHeight`, worked out as before on the body less the lift), and
    the lift under a lifting bar is `Flexible`: it asks for the message's
    height and takes what the body leaves after the bar. The comments of
    `minMapHeight` and `maxBarHeight` say the 240 dp is what the map keeps
    where the body allows, not a promise, and that the cap limits the
    bar's text, never its buttons.
  - `app/lib/features/map/crosshair.dart`: `ToolBarCap` (an inherited
    widget) and `ToolBarText`, which gives the bar's scrolling text the
    height its column leaves less `ToolBarCap.overCap`, never under 0.
    `CrosshairBar` (the crosshair's and "Move"'s bar) wraps its prompt in
    it.
  - `app/lib/features/map/drawing/drawing_bar.dart`: `_Bar` (the drawing
    and shape-editing bars) wraps its scrolling part in `ToolBarText`.
  - No number for a bar's height is written in `lib/` (AC4): the bar's
    padding, gap and buttons are measured by the layout, so "Place point"
    and "Use my location" on two lines (80 dp) count.
  - Observation 70: `_setVisit`'s doc comment no longer says "Its callers
    ask first ([_askBeforeView])"; it says how each caller has ended a
    tool with unsaved work first (`_setVisitAsking` asks;
    `_showOpening` ends every tool, after `_openLink`'s question or for
    "Where it's been").
- **The checker** (AC6): `app/test/support/map_body_checks.dart`, new. It
  imports only `lib/` and packages (T2). `expectMapBodyWhole` /
  `mapBodyProblems` run the overlays design's seven checks
  (`MapBodyCheck`, numbered as section 6) and fail with every problem
  listed by moment; `overflowingFlexes` moved here from the layout test
  file (no other file used it); `longestLocationMessage` picks the
  longest of S03-9 AC3's three texts by length; `barButtons` finds a
  bar's two last-row buttons (those outside its scrolling text).
- **Tests** (`app/test/features/map/map_overlays_layout_test.dart`, the
  layout's file, T1):
  - The D47 grid, 97 tests (`… (D47 grid): …`): 320 x 568, 360 x 740,
    360 x 640, 640 x 360 and 568 x 320 dp; 1.0x, 1.3x, 2.0x; no tool,
    "Point at the center of the map", "Move", drawing an area, editing a
    shape; offline, with a placed point; the light theme, and the dark
    one at 320 x 568 and 568 x 320 dp at 2.0x; plus the 2023 map with its
    count and "Clear" at 320 x 568 dp (`YearRanch` on the real surface;
    no shape edit, the ranch has no shape). Each runs all seven checks
    before the longest message, while it shows and after it goes, and
    the map and its buttons are where they were afterward. The rows for
    the four bars sideways at 1.0x and 2.0x carry "S05-30 AC1".
  - AC2: `map_messages_test.dart`'s "S04-32 AC2: …" matrix (360 x 640 dp
    1.0x, 320 x 568 dp 2.0x; the three drawing modes and the shape edit)
    uses `longestLocationMessage`; "Cancel" and "Finish"/"Save" are whole,
    above it and hit-testable, nothing throws, and everything is back
    after.
  - AC3: "S05-30 AC3: drawing an area on a 568 x 320 dp phone at 2.0x …":
    nothing overflows or throws, "Cancel" and "Finish" keep 56 dp in the
    bar, and the map, the bar, its buttons and the camera's center are
    what they were after.
  - AC4: "S05-30 AC4: …" (9): each of the four bars alone, 320 dp wide at
    2.0x bold text in a 432 dp box, with no cap and with a cap that
    leaves its text nothing (`ToolBarCap`): its two buttons whole and at
    least 56 dp, the text 0 dp and the bar exactly its padding, gap and
    buttons; "Place point" and "Use my location" on two lines, 80 dp. And
    on the Map tab at 320 x 568 dp, 2.0x bold, the same two whole on two
    lines. The `lib/` half is read in review: `git diff` adds no height
    for a bar.
  - AC5: S03-32 AC6's, D03-111's and D03-140's matrices and S04-32 AC2's
    other tests pass unchanged, but for the T3 changes below.
- **T3 ("as built") and other test changes:**
  - Deleted (D05-15 fixed): QA's three "QA S05-26 AC6 (round 16, as
    built, D05-15): …" (the crosshair bar and "Move"'s bar at 640 x 360
    dp, the crosshair bar at 568 x 320 dp). The grid's landscape rows
    replace them. With observation 80's test (S05-31), the group "QA
    S05-26 (round 16)" is gone.
  - Renamed and changed, with a dated note (D05-15 fixed): the two
    crosshair halves (light, dark) of "S05-26 AC6: offline on a 640 x 360
    dp phone at text scale 2.0 …" lost "; nothing overflows but the
    crosshair bar's own buttons (as built, D05-15: S05-26's reading 1, …)"
    and the overflow they accepted; both halves now end "…, and nothing
    overflows" and expect none.
  - Changed, with a dated note (D05-16): `map_messages_test.dart`'s
    "S04-32 AC2: …" matrix uses the longest message, and its map height
    bound is the least of 240 dp, 60% of what the message leaves, and
    what the message and the bar's buttons leave (the bar less its
    scrolling text, as laid out).
  - Comments corrected (the timeout message is the shortest of the
    three): in `map_messages_test.dart`, `map_overlays_layout_test.dart`
    (S03-32 AC6's matrix) and `map_messages_round5_qa_test.dart` (its
    header and `showLongMessage`'s doc; its test names still say "the
    longest message", which the header now explains; the notes asked for
    comments only).
- **Story notes:** S04-32 AC2 (`sprint-04.md`) and S05-26 AC6 (here) gain
  dated notes.
- **Probes** (each made the named tests fail, then was restored; logs
  `dev-s05-30-probe*.log` in the session's scratchpad):
  1. The cap on the whole bar again (`maxHeight: cap` around `bar`): 27
     fail: every "S05-30 AC1" grid row, both crosshair halves of S05-26
     AC6, S05-30 AC3, and S04-32 AC2's four 320 x 568 dp 2.0x rows (D05-16).
  2. The lift fixed (not `Flexible`): S05-30 AC3 and the grid's drawing
     and editing rows at 568 x 320 dp 2.0x fail (overflow).
  3. `ToolBarText` ignoring the cap: D03-140's matrix at 2.0x (the map
     under 240 dp) and the four capped S05-30 AC4 bars fail.
- **AC7, on the phone (not done):** turn the phone sideways and start
  "Point at the center of the map" (Add, "Point at the center of the
  map"), then a drawing (Add, "Area", tap a few points): "Cancel" and
  "Place point" / "Finish" are whole. Then on the smallest phone at hand,
  at Android's largest font size, with location permission off for the
  app (Settings, Apps, Wildlife Plan Tracker, Permissions, Location,
  Don't allow), draw an area and tap "Add my position": while "Location
  is off for Wildlife Plan Tracker. …" shows, "Cancel" and "Finish" stay
  above it and can be tapped.
- **Readings for QA:**
  1. Sideways at 2.0x with the longest message (S05-30 AC3), the map is 0
     dp and the message (92 to 240 dp) covers the drawing bar (56 to 144
     dp) and its buttons (76 to 132 dp) for its seconds: whole, but under
     the message. The overlays design 5.1 accepts it ("no layout can show
     both; the message is the one that leaves by itself").
  2. At 320 x 568 dp, 2.0x, drawing, with the longest message, the map is
     76 dp (the design's figure), the bar 88 dp, "Cancel" and "Finish"
     above the message.
  3. The rule's floor (a body shorter than a bar's buttons, a split-screen
     window under about 250 dp) still overflows, as the design says; no
     test reaches it.
- **Runs** (UTC; `flutter analyze` no issues; `dart format
  --set-exit-if-changed lib test` clean): with S05-31's, below.

**QA (round 18, 2026-12-07, on `50f1b90`)**

Done. AC1 to AC6 pass; AC7 is the owner's phone check, with the steps
above, which QA read and found right (`docs/qa/sprint-05-report.md`,
"Round 18: S05-30 and S05-31").

- **D05-15 and D05-16 are fixed.** On the four bars sideways, at 1.0x and
  2.0x, nothing overflows and "Cancel" and the main button are whole in
  the bar; with the longest message (chosen by length) at 320 x 568 dp
  and 2.0x, "Cancel" and "Finish" are whole above it and can be tapped.
  The same checker, run by QA on `c70cae0` (before the fix), finds both
  defects in every state they were reported in.
- **No height for a bar is in `lib/`** (AC4, read in the diff): a bar is
  its padding, gap and buttons as laid out (116 dp for the crosshair's
  bar with "Place point" on two lines, 88 dp for the drawing bars).
- **Nothing moved where a bar had room** (AC5): QA's box probe of 300
  states found every box on 320 x 568, 360 x 740 and 360 x 640 dp, 1.0x
  to 2.0x, every mode, the same as at `c70cae0`; sideways, only the bars
  (now whole), the map beside them and the chip (S05-31) changed.
- **The checker** runs the design's seven checks. QA tightened check 5 to
  "starts at the map's bottom edge" (it checked only "not over the
  map"), and check 1 now leaves an exception for the test when it isn't
  run (observation 86; test code only).
- **Readings agreed:** the message covers the drawing bar sideways at
  2.0x for its seconds (design 5.1); the floor is unreachable on a phone
  (QA's probe: no overflow in windows down to 250 dp tall at 2.0x and
  240 dp at 1.0x; shorter, "Add" steps aside before a tool can start).
  Observation 70's `_setVisit` doc comment is reworded and right.

### S05-31 The map's buttons and the "More" chip are whole or absent

Status: Done (QA Sprint 5 round 18; AC9 is a phone check for the release)
Traces: observation 80 (settles it), v0.4.0's observation 21, observation 37 (T3 only; Q218); MAP-1, MAP-14, NFR-5; S03-8 AC14, S05-11, S05-15 AC1 to AC3, S05-26 AC6; D03-111, D03-140; D47 (accepted, O60); `docs/design/map-overlays-small-screens.md` 5.2, 5.3 and 6

Added on 2026-12-07 from the overlays design (section 9.2). Required for
v0.5.0 ("Release conditions"). Built after S05-30 in the same batch: it
uses S05-30's checker and grid and shares no file under `app/lib/` with
it. It rests on D47, accepted by the owner on 2026-12-07 (Q217, O60). No schema,
stored name, text, route or package change, and nothing needs the
network.

As a landowner on a small phone at large text, I want the map's buttons
and its "More" chip either whole or out of the way while a message
shows, so that none covers the crosshair or is too small to tap.

**Acceptance criteria**

1. Given the pure function, then it says how many of a count of 48 dp
   buttons, 8 dp apart, fit whole in a width and a height, in columns
   filled top to bottom; none when the width or the height is under 48
   dp; all of them with no width limit. Cases include heights of 47, 48,
   103, 104 and 160 dp and widths of 48, 103, 104, 120 and 216 dp.
   [unit]
2. Given `MapOverlays` with stand-in cards at 320, 360 and 568 dp wide,
   then the buttons get at most, while the center is kept clear, the
   width that keeps them right of the 48 dp square at the map's center
   with 8 dp to spare, and otherwise the width that leaves the status
   cards' column 120 dp. `MapButtons` shows the first buttons of its
   list that fit whole, in the list's order, and builds no other. [widget]
3. Given a 320 x 568 dp phone at 2.0x text with no tool, offline, on a
   property with a placed point, when "Location is off for …" shows,
   then "Zoom in", "Zoom out" and "Go to my location" show whole in a
   row, "Show property" doesn't, and nothing overflows; when the message
   goes, all four are where they were. [widget]
4. Given drawing an area on the same phone at 1.3x and at 2.0x, and on a
   360 x 640 dp phone at 2.0x, while that message shows, then no button
   and no status card overlaps the 48 dp square at the map's center;
   each button that shows is 48 dp; nothing overflows. [widget]
5. Given the "More" chip, then it shows only in a column at least 48 dp
   high, and wholly inside it; in a column narrower than its pill (for
   example 60 dp) its label shrinks, nothing overflows and its target is
   still 48 dp each way. On a 640 x 360 dp phone with a tool's bar,
   offline, no chip shows and the cards still scroll by dragging.
   [widget]
6. Given the grid of the overlays design's section 6 (S05-30), then
   every row passes all seven of the checker's checks at all three
   moments, in the light theme and in both themes at its two extremes
   (320 x 568 and 568 x 320 dp at 2.0x). [widget]
7. Given the rest of the map, then the overview's tests (S04-46, S04-50,
   its buttons) and S05-15 AC1 to AC3's pass unchanged. [widget]
8. Given no message, then on every size of the grid all four buttons
   show, and on the sizes of today's matrices they are where they are
   today. [widget]
9. On the smallest phone at hand, at the largest text, with location
   off: tap "Go to my location", then draw an area and tap "Add my
   position". Nothing is cut or stacked while the message shows, the
   crosshair is clear, and the buttons are back when it goes. [manual]

**Notes for the developer**

- **Files:** `features/map/map_buttons.dart` (`MapButtons` and the pure
  function; its name is the developer's), `features/map/map_overlays.dart`
  (`_laidOut`, `_StatusScrolling`, `_MoreChip`), their tests
  (`map_buttons`' unit test file, `map_overlays_test.dart` for AC2 and
  AC5), the grid in `map_overlays_layout_test.dart`, and the three test
  files below.
- **The buttons (the overlays design 5.2):**
  - `MapOverlays` limits the buttons' width in `_laidOut`. With the
    center kept clear (a tool's bar, and the overview): half the map's
    width, less half the square (24 dp) and two margins (16 dp), which is
    two columns at 320 and 360 dp and four at 568 dp. Otherwise: what
    leaves the cards' column 120 dp (the pill's 111.5 dp at 2.0x, rounded
    up), three columns at 320 dp and four at 360 dp.
  - `MapButtons` asks the pure function how many fit (rows of 48 dp with
    8 dp between, columns the same) and builds the first that many in
    today's `Wrap`, so where all fit nothing moves. The list's order is
    the order they are kept: "Zoom in", "Zoom out", "Go to my location",
    then the rest ("Show property"; on the overview, "Map layers").
    Under 48 dp of height none shows.
  - "Add" keeps its place before the buttons, as built: with room for
    "Add" and not for a button beside it, "Add" shows. Observation 63 is
    that rule at work (no change); QA's test of it ("QA S05-11 (round
    14, observation 60): with room, …" in `map_overlays_test.dart`)
    stays as it is.
  - The overview gets the same limit, since its center is always kept
    clear; its tests pass unchanged (AC7).
  - A button steps aside only while a message shows, in the sizes swept,
    and comes back when it goes.
- **The chip (the overlays design 5.3):** shown only in a column at
  least 48 dp high (in a shorter one the cards still scroll by
  dragging); its label shrinks to fit a narrower column inside a target
  at least 48 dp each way. With the buttons' limit the column is at
  least 120 dp on any phone, so the second is a guard for a narrower
  window. Its place, colors, texts and what a tap does don't change
  (design 11, S05-15 AC1 to AC3).
- **Tests that change (T3):**
  - Deleted, each replaced by a test of the opposite with the same
    arrangement and the longest message, chosen by length: the
    developer's "S05-26 AC6 (as built, observation 80: S05-26's reading
    2): …" and QA's "QA S05-26 AC6 (round 16, as built, observation 80):
    …", both in `map_overlays_layout_test.dart`.
  - Rewritten, with a dated note: "QA S04-32 AC2 (cramped case, today):
    at 320 x 568 and 2.0x text, … "Zoom in" covers part of the crosshair
    …" in `map_messages_round5_qa_test.dart` now expects no button over
    the crosshair. This story rewrites its unit's test, so by T1 it moves
    to `map_overlays_layout_test.dart`. Its twin at 360 x 640 dp and
    1.0x (the drawing bar's tools a scroll away) isn't this story's and
    stays.
  - In `map_messages_test.dart`'s "S04-32 AC2: …" matrix, the check of
    the buttons against the crosshair loses its `if (mapRect.height >=
    240)`.
  - Observation 37 (no change for v0.5.0, Q218): QA's "QA S05-15 AC3
    (round 6, as built, observation 37): …" in `map_overlays_test.dart`
    loses "(as built, observation 37)" and stays, with its dated note of
    2026-12-07: it pins what a tap on the chip does. If the owner picks
    the strip (Q218), the test keeps its name until the strip's story
    deletes it.
- **Story notes with the handoff** (the overlays design 9.2): S05-15 AC1
  and S05-26 AC6, here, each gain a dated note (the chip's two guards; a
  button may step aside under a message).
- **v0.4.0's observation 21** ("Zoom in" over the crosshair's arm under a
  long message, "No change" then) has the same cause and is settled here.
- **Evidence, not a patch:** as in S05-30's notes, the architect's
  `arch/prototype3.patch` is evidence that the rule works, not code to
  apply.
- **Not this story:** "Show property" hidden while a bar is lifted
  (observation 80's first suggestion; not recommended: it misses the case
  with no tool and leaves two buttons over the crosshair); the chip in a
  strip of its own (Q218); a sideways layout (Q219); the credit over the
  crosshair on a map under about 180 dp at large text (the credit must
  stay, S03-8 AC2). All are in the overlays design's section 11.
- No dialog, sheet or screen is new, so S04-43's guard list gains no row;
  nothing new waits, so S05-18's late-answer scan gains no exemption.

**Handoff (developer, 2026-12-07)**

Built after S05-30 in one batch, on `baa7ddb`, on its checker and grid.
AC1 has unit tests, AC2 to AC8 widget tests; AC9 is `[manual]` and **not
done** (phone steps below). No schema, stored name, text, route or
package change. Settles observation 80 and v0.4.0's observation 21.

- **What changed** (D47; the overlays design 5.2 and 5.3):
  - `app/lib/features/map/map_buttons.dart`: `mapButtonsThatFit(count,
    width:, height:)`, a pure function (no Flutter type; it stays in the
    file the notes name rather than `core/domain/`, since it is layout,
    not a domain rule): how many 48 dp buttons, 8 dp apart, fit whole in
    a box, in columns filled top to bottom; none under 48 dp either way;
    all with no limit. `MapButtons` asks it in a `LayoutBuilder` and
    builds the first that many of its list in today's `Wrap`, so where
    all fit nothing moves. `mapButtonSize` (48) and `mapButtonGap` (8)
    name the numbers `mapButtonStyle` and the `Wrap` already used.
  - `app/lib/features/map/map_overlays.dart`: `_laidOut` limits the
    buttons' width: with `keepCenterClear` (a tool's bar, and the
    overview), half the map less half the center square and two margins;
    otherwise what leaves the cards' column `_minCardsWidth` (120 dp).
    `_StatusScrolling` shows the "More" chip only in a column at least
    48 dp high and wide; `_MoreChip`'s pill sits in a `FittedBox`
    (`scaleDown`) inside its 48 dp target, so in a column narrower than
    the pill the pill and its label shrink. Place, colors, texts and taps
    as before.
  - No file of S05-30's under `app/lib/` changed for this story.
- **Tests:**
  - AC1: `app/test/features/map/map_buttons_test.dart` (new, the unit's
    file): heights 47, 48, 103, 104, 160 and widths 48, 103, 104, 120,
    216 dp; columns times rows; none under 48 dp either way; all with no
    limit (4 tests). Also AC2's `MapButtons` half: in seven boxes, the
    first `mapButtonsThatFit` of five show, 48 dp, inside the box, down
    a column then to the next, and no other `IconButton` is built (7).
  - AC2: `map_overlays_test.dart`, "S05-31 AC2: …" (6): `MapOverlays` with
    a stand-in card and eight stand-in buttons on a 120 dp tall screen,
    320, 360 and 568 dp wide: with the center kept clear 2, 2 and 4
    columns, every button right of the center square with 8 dp to spare;
    otherwise 3, 4 and 7, the cards at least 120 dp; the first of the
    list in order, and only they are built.
  - AC3: `map_overlays_layout_test.dart`, "S05-31 AC3: …": no tool, 320 x
    568 dp, 2.0x, offline, a placed point, the longest message: "Zoom
    in", "Zoom out" and "Go to my location" in one row, 48 dp, 56 dp
    apart; "Show property" not built; the checker passes; all four where
    they were after.
  - AC4: "S05-31 AC4: …" (6): drawing an area at 320 x 568 dp 1.3x and
    2.0x and 360 x 640 dp 2.0x, with and without "Show property": no
    button and no status card over the center square, each button that
    shows 48 dp, the checker passes, nothing overflows; all back after.
  - AC5: `map_overlays_test.dart`, "S05-31 AC5: …" (4): a 45 dp column
    (cut) shows no chip and scrolls by dragging; a 48 dp one shows it
    wholly inside; a 60 dp wide column at 1.0x and 2.0x shrinks the pill
    and label inside a 48 dp target with no overflow, and a tap still
    scrolls on. In the layout file (it needs `pumpMap`, T2), "S05-31
    AC5: "Point at the center of the map" on a 640 x 360 dp phone …"
    (1.0x, 2.0x): the cards' column is under 48 dp, no chip, and a drag
    scrolls them.
  - AC6: S05-30's D47 grid runs all seven checks on every row, at all
    three moments, light, and both themes at 320 x 568 and 568 x 320 dp
    at 2.0x (97 tests).
  - AC7: the overview's tests (S04-46, S04-50, `overview_map_test.dart`'s
    buttons) and S05-15 AC1 to AC3's pass unchanged (in the shards).
  - AC8: in the grid, with no message, all four buttons show on every
    size, laid out as D03-111's columns (`expectD03111Columns`). A probe
    found every box (the map, the four buttons, the bars, "Add") on
    today's matrices' sizes (320 x 568 and 360 x 740 dp, 1.0x to 2.0x,
    the six `Mode`s and the four `DrawMode`s, no message: 60 states)
    identical to `baa7ddb`'s (`dev-s05-31-ac8-*.txt` in the session's
    scratchpad).
- **T3 ("as built") and other test changes:**
  - Deleted (observation 80 settled), each replaced by a test of the
    opposite with the same arrangement and the longest message, chosen
    by length (AC4's six): the developer's "S05-26 AC6 (as built,
    observation 80: S05-26's reading 2): …" and QA's "QA S05-26 AC6
    (round 16, as built, observation 80): …", both in
    `map_overlays_layout_test.dart`.
  - Rewritten and moved, with a dated note (v0.4.0's observation 21 and
    observation 80): "QA S04-32 AC2 (cramped case, today): at 320 x 568
    and 2.0x text, … "Zoom in" covers part of the crosshair …" left
    `map_messages_round5_qa_test.dart` for `map_overlays_layout_test.dart`
    (T1) as "QA S04-32 AC2 (cramped case): …, no map button covers the
    crosshair; …". Same arrangement (QA round 5's timeout message, three
    buttons). Its twin at 360 x 640 dp stays.
  - `map_messages_test.dart`'s "S04-32 AC2: …" matrix: the buttons'
    check against the crosshair lost `if (mapRect.height >= 240)`; it
    checks each button that shows (dated note).
  - Un-tagged (observation 37 closed "No change" for v0.5.0, Q218, O60):
    "QA S05-15 AC3 (round 6, as built, observation 37): …" in
    `map_overlays_test.dart` is now "QA S05-15 AC3 (round 6, observation
    37): …", with a dated note; its 2026-12-07 note stays.
- **Story notes:** S05-15 AC1 and S05-26 AC6 gain dated notes (the
  chip's two guards; a button may step aside under a message).
- **Probes** (each made the named tests fail, then was restored; logs
  `dev-s05-31-probe5-*.log` to `probe9-*.log`, in this order):
  4. No width limit for the buttons: S05-31 AC2 (6), AC3, AC4, the
     cramped case, the grid's five 320 x 568 dp 2.0x rows and an S04-32
     AC2 row fail.
  5. `mapButtonsThatFit` returning the whole count: AC1 (2), four AC4
     tests and three grid rows fail.
  6. The chip in a column of any height: AC5's 45 dp test, both 640 x
     360 dp AC5 tests and the grid's sideways rows with a bar fail (the
     chip cut to the column).
  7. No shrink (`BoxFit.none`): AC5's two 60 dp tests fail.
  8. The buttons' `Wrap` aligned to the top: 15 grid rows fail
     `expectD03111Columns` (AC8).
- **AC9, on the phone (not done):** on the smallest phone at hand, at
  Android's largest font size, with location permission off for the app:
  on a property with a placed point or a boundary (so the house button
  shows), tap "Go to my location": while "Location is off for Wildlife
  Plan Tracker. …" shows, nothing is cut or stacked, and a button may be
  missing; it is back when the message goes. Then draw an area and tap
  "Add my position": the crosshair is clear of every button, nothing is
  cut, and the buttons are back when the message goes. Also look at the
  "More" chip (S05-15 AC4, Q218).
- **Readings for QA:**
  1. While the longest message shows, drawing at 320 x 568 dp: at 1.3x
     the map is 180 dp and only "Zoom in" and "Zoom out" show; at 2.0x it
     is 76 dp and none shows; at 360 x 640 dp and 2.0x it is 141.6 dp
     with "Zoom in" and "Zoom out". All come back when it goes.
  2. The chip also steps aside in a column under 48 dp wide (its target
     couldn't be whole there); AC5 names height only. With the buttons'
     limit no phone reaches it.
  3. In AC5's 60 dp test the screen is 84 dp wide, so the stand-in
     buttons' limit is 0 dp; the real `MapButtons` would show none there.
  4. The credit can still cover part of the crosshair on a map under
     about 180 dp at large text while a message shows (the overlays
     design, section 11; S03-8 AC2 keeps the credit).
  5. On the overview the limit applies too; its tests pass unchanged.
- **Runs** (from `app/`, `TZ=UTC`, the committed shards): `flutter
  analyze` no issues; `dart format --set-exit-if-changed lib test`
  clean; shard 1 of 3 (237 files): 3,169 passed; shard 2 (236 files):
  3,223 passed, 8 skipped; shard 3 (236 files): 3,416 passed, 4
  skipped. In all 9,808 passed, 12 skipped, none failed. The S04-43
  guard and scan, the late-answer scan, `layers_test.dart` and
  `test_imports_test.dart` pass in them; no allow-list line was added
  (the two new test files import only `lib/`, packages and
  `test/support/`).
- **Files:** `app/lib/features/map/map_buttons.dart`,
  `app/lib/features/map/map_overlays.dart`;
  `app/test/features/map/map_buttons_test.dart` (new),
  `map_overlays_test.dart`, `map_overlays_layout_test.dart`,
  `map_messages_test.dart`, `map_messages_round5_qa_test.dart`;
  `docs/backlog/sprint-05.md`. With S05-30's: `map_screen.dart`,
  `crosshair.dart`, `drawing/drawing_bar.dart`,
  `test/support/map_body_checks.dart` (new), `docs/backlog/sprint-04.md`.

**QA (round 18, 2026-12-07, on `50f1b90`)**

Done. AC1 to AC8 pass; AC9 is the owner's phone check, with the steps
above, which QA read and found right (`docs/qa/sprint-05-report.md`,
"Round 18: S05-30 and S05-31").

- **Observation 80 and v0.4.0's observation 21 are settled.** While the
  longest message shows, the map's buttons that fit whole show, in the
  list's order, right of the center square while it is kept clear, and
  the rest step aside until it goes: drawing at 320 x 568 dp, "Zoom in"
  and "Zoom out" at 1.3x and none at 2.0x; with no tool, three in a row.
- **With no message nothing moved** (AC8): every box on today's
  matrices' sizes is the same as at `c70cae0` (QA's probe of 180 upright
  states), and QA's test pins where the buttons end (8 dp from the right
  edge, 8 dp above "Add" or the credit's band), which D03-111's column
  check doesn't.
- **The chip** shows only in a column at least 48 dp high and wide, and
  its pill shrinks in a narrower one. Sideways with no tool (the empty
  map's card, the legend) it no longer shows either: before, it hung
  above its column (observation 87). QA's tests pin both, the width
  boundary (47 and 48 dp) and the chip's return when a message goes.
- **The overview** gets the same limit; QA's test finds all its buttons
  whole and right of its center square on every size and text size of
  the grid, with no message.
- **QA added 57 tests**, including the grid's other no-tool screens (the
  empty map's card, the legend: 30). Observations 86 to 89, no defect.
  Observation 37's test is un-tagged and stays (Q218).

### S05-15 The map's status cards show they scroll (optional)

Status: Done (QA Sprint 5 round 6; AC4 is a phone check for the release)
Traces: MAP-1, MAP-14 (pending re-export), NFR-5, Sprint 4's out of scope row (QA round 21, v0.4.0 observation 79), D03-140, S04-16, S04-46, S04-50; design 11 ("The form of S05-15's sign"), 6.11

Optional; built with S05-3, which adds the year's card to the same column.
If it isn't `Done` when the rest is, it moves to the next release.

**Acceptance criteria**

1. Given the property map's status cards or the overview's, on a 360 x 640
   dp phone with the center kept clear and the offline banner showing,
   when the cards' column is taller than its space, then a sign shows that
   it scrolls: a "More" chip at the column's bottom edge (design 11): a
   down arrow and "More" in `inverseSurface` and `onInverseSurface`, in a
   touch target at least 48 dp high and wide; it doesn't show when
   everything fits or the column is at its end. [widget]
   *Note (2026-12-07, S05-31, D47):* the chip gained two guards. It shows
   only in a column at least 48 dp high (and wide), so its target is never
   cut (on a phone turned sideways with a tool's bar the column is under
   48 dp, and the cards scroll by dragging); and in a column narrower than
   its pill, the pill and its label shrink inside a target still 48 dp
   each way. Its place, colors, texts and what a tap does are unchanged.
2. Given the chip, when it is tapped, then the cards scroll on by what
   shows, less 48 dp, or to the end; they still scroll by dragging; a
   screen reader reads "More messages". [widget]
3. Given the sign, then it is drawn once, by `MapOverlays`, for both maps;
   the cards' taps and their order don't change; the square kept clear at
   the center and the bottom edge `MapStatusCardsMeasure` reports are as
   before (S04-46's and S04-50's tests pass unchanged). [widget]
4. On the phone, at Android's largest text size, offline, with a past year
   shown: the sign is seen and the end of the offline banner is reached by
   scrolling. [manual]

**Notes for the developer**

- **Files:** `features/map/map_overlays.dart` (`_CardsColumn`,
  `_Scrolling`, `MapStatusCardsMeasure`) and its tests; the property map
  (`statusCards: [` in `map_screen.dart`) and the overview pick it up
  from there.
- The pill is 32 dp high inside its 48 dp target, centered on the
  column's bottom edge, over the cards, inside the column, so no more of
  the map is covered than before.
- Not the scrollbar's thumb (the draft's assumption): design 11 measured
  it at 1.7 to 1 against a card in the light theme, under the 3 to 1 a
  sign needs; the chip passes in both themes.

**Handoff (developer, 2026-12-06)**

Built with S05-3 in one batch, on `8273de7`. AC1 to AC3 have widget
tests; AC4 is `[manual]` and **not done** (phone steps below).

- **What changed:** `app/lib/features/map/map_overlays.dart` only. The
  status cards' column (`_CardsColumn`) scrolls in `_StatusScrolling` (it
  replaces `_Scrolling` there; the bottom card keeps `_Scrolling`): a
  `Stack` with the column's own constraints (`StackFit.passthrough`), so
  its size, which `MapStatusCardsMeasure` reports, is the scroll view's,
  and the chip, `_MoreChip`, centered on its bottom edge over the cards.
  The chip shows while more than 8 dp (the overlays' margin, so no more
  than the last card's own margin) lies below; it follows the scroll
  view's metrics (`ScrollMetricsNotification`, scroll updates, and a check
  after each layout). The pill is 32 dp high, `inverseSurface` with a
  down arrow and "More" in `onInverseSurface`, inside a target at least
  48 dp each way; a tap scrolls on by the viewport less 48 dp (at least
  half the viewport), or to the end; with animations off it jumps. A
  screen reader reads one button, "More messages". Texts in
  `MapOverlayTexts`. Both maps get it from `MapOverlays`; neither screen
  changed for it.
- **Tests:** `app/test/features/map/map_overlays_test.dart` (new, the
  unit's test file, T1; 14 tests): AC1 (the chip when cut, its place,
  colors in both themes and target; none when everything fits or at the
  end; with the center kept clear; the property map offline at 360 x 640
  dp with the count and "Point at the center of the map" running), AC2
  (the step and the end, dragging, "More messages", the tap-target and
  contrast guidelines), AC3 (the cards' taps and order, the measured
  bottom edge, the overview offline at 2.0x showing the chip from
  `MapOverlays`, and a source check that the chip is built in
  `map_overlays.dart` alone). S04-46's and S04-50's tests pass unchanged
  (in the shards below).
- **Probes** (each made a test fail, then restored): the chip always
  shown; a step of the whole viewport; "More" as the screen reader's
  label; the end at 0.5 dp (S03-13 AC2's test at 2.0x on 320 x 568 dp
  then fails: a 2 dp cut put the chip over the filter bar's "Clear").
- **Reading:** the 8 dp end (the last card's margin) is why "Clear" stays
  tappable in that case. When more is cut, the chip covers the bottom of
  the last card that shows, as design 11 places it; a tap on it scrolls
  that part into view.
- **AC4, on the phone (not done):** set Android's largest text size
  (Settings, Display, Font size, the largest step) and turn on airplane
  mode. Open a property with features, then "Filters", choose a past year
  (for example 2025) and close the sheet. Check that one card reads
  "Showing the 2025 map" with "Show today", the offline banner is under
  it, and a "More" chip with a down arrow sits on the cards' bottom edge.
  Tap "More" until it goes, and check that the end of the offline banner
  ("…Your map features and GPS still work.") is reached; drag the cards
  back up and check the chip returns. In both light and dark themes, the
  chip is readable against the card under it.
- *Runs:* with S05-3's, above (8,858 passed, 12 skipped, none failed).
  No surface is new for S04-43's list: the chip is part of `MapOverlays`.

**QA (round 6, 2026-12-06, on `31cab8d`)**

Done, with AC4 left as a phone check (`docs/qa/sprint-05-report.md`,
"Round 6: S05-3, S05-15 and S05-12", with the phone steps). AC1 to AC3
pass. No defect.

- **The 8 dp end.** It holds exactly: no chip at 0, 4 or 8 dp left, and
  a chip at 8.5, 9 or 48 dp.
- **The property map offline on the 2023 map.** At 320 x 568 and 360 x
  640 dp, at 1.0x, 1.3x and 2.0x, the chip shows exactly while more
  than 8 dp is cut, at the top, the middle and the end of the scroll. It
  sits on the column's bottom edge with a target of at least 48 dp.
- **Contrast.** In the app's own light and dark themes, "More" on its
  pill is above 4.5 to 1, and the pill against a card or the offline
  banner is above 3 to 1. The tap-target and contrast guidelines pass.
- **Observation 37.** The chip sits over the cards, as design 11 places
  it, so it can lie over the middle of a whole "Clear". Two cases were
  measured: 320 x 568 dp at 1.3x on a past year's card, and at 2.0x on
  today's filter bar offline. The first tap there scrolls instead of
  clearing. S03-13's own test passes. This is for the architect, with
  two suggested fixes, and QA's "(as built, observation 37)" test pins
  it.
- **QA's tests.** QA added `group('QA S05-15 (round 6)')` in
  `map_overlays_test.dart` (10).

### S05-16 "Go to my location"'s messages after the Map tab is left (optional)

Status: Done (QA Sprint 5 round 8)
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

- **Files:** `features/map/map_screen.dart` (`Future<void>
  _goToMyLocation`), its tests. Tests override `locationServiceProvider`
  from `core/data/location_service_provider.dart`, where S04-35 moved it.

**Handoff (developer, 2026-12-06)**

Built with S05-4 in one batch, on the same tree.

- **What changed:** `features/map/map_screen.dart`, `_goToMyLocation`:
  besides its token (`ask()`, which drops the answer when another
  property or view is current), it takes a second, `ask(onScreen:
  true)`, current only while the map is what the user sees (S04-30's
  `isOnScreen`, what the three requests that show "Finding your
  position…" check; the old `_showing` is gone since S05-18). A failure
  shows its message only while that token is still current. A position
  found moves the camera and shows the dot as today, even when the tab
  was left (AC2 says "as today"; nothing asks otherwise).
- **Tests:** `test/features/map/map_position_test.dart` (the unit's file
  for position requests while the map isn't showing, S04-30), a new
  group of 10: AC1 for each failure (denied, denied for good, off, timed
  out): no message after leaving the tab, there or back on the Map tab,
  and the button asks again; leaving and coming back before the answer
  shows it; AC2 for each failure with the tab showing, and a position
  found moving the camera with the dot.
- **Probe:** the new check removed: AC1's four tests fail
  (`dev-s05-4-16-probe-s05-16-showing.log`).
- **How to verify:** `flutter test test/features/map/map_position_test.dart`.
- **Reading:** `isOnScreen` is also false while a sheet, a dialog or a
  pushed screen covers the map, so a failure that comes while the
  feature sheet is open says nothing either, as for the three other
  requests (S04-30 AC1).
- **Runs:** with S05-4's (above).

**QA (round 8, 2026-12-06, on `78791c1`)**

Done. AC1 and AC2 pass (`docs/qa/sprint-05-report.md`, "Round 8:
S05-21, S05-4, S05-16 and D05-4").

- `_goToMyLocation` takes a second token, `ask(onScreen: true)`, before
  its wait, and a failure shows only while it is still current.
- QA added `group('QA S05-16 (round 8)')` in `map_position_test.dart`
  (3): a position found after the tab is left still moves the camera and
  shows the dot, with no message; and the reading (agreed): a failure
  while a feature's sheet covers the map says nothing, nor once the
  sheet closes, and the button asks again.

### S05-17 A feature opened from an entry is centered above its sheet (optional)

Status: Todo (moved to the next release on 2026-12-07, O61: not `Done` when the rest was)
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

- **Files:** `features/map/map_screen.dart` (`void _focusOnce`), the map
  surface's move (`CenterOn`, `FitToBounds` padding, as S04-46 pads the
  overview's fit), their tests.
- **The review's rule for the next camera story** (added on 2026-12-05;
  review R7, D46, L3; Q214): this is the second screen that fits around
  an overlay, so if Q214 accepts D46, it is built the D46 way: the screen
  says what the camera should show and the insets of what covers the map
  (here, the sheet), and the seam decides when. Then L3's criteria join
  this story ("Out of scope", L3, with v0.4.0 observations 123, 126, 128
  and 132), and it is no longer a few hours' work: if that is too much
  for an optional story, it moves to the next release with L3. Without
  D46 it is built as written above.

**Developer note (2026-12-06): not built with S05-12.** D46 is accepted
(O56), so L3 joins this story, and that is far larger than AC1 and AC2:
`FitToBounds.topPadding` becomes insets on `CenterOn` and `FitToBounds`;
the controller must know who moved the camera (flutter_map's gesture
flag, dropped today in `core/map/surface/flutter_map_surface.dart`) and
make the last asked move again when the insets change; the overview's
camera logic (`overview_map.dart`: `_LastFit`, `_noteCamera`,
`_fitsWaiting` and its post-frame moves, about 80 tests, with S04-46's
and S04-50's to pass unchanged) is rewritten on it; the fake surface
starts where the real one does, which every screen test reading
`camera.moves` sees; and the fit for a size becomes one function. That
is a refactor of the seam and the overview, not an optional story's
work, so as the notes allow it moves to the next release with L3 (or to
its own story before the report's map). Nothing of it was started; the
status stays `Todo`. S05-12's `_focusOnce` moves the camera through
`_controller.move` as before, so the insets slot in there.

## Observations triaged during v0.5.0

By the analyst on 2026-12-06, at `sprint-05` commit `21831e3`, from
`docs/qa/sprint-05-report.md` rounds 1 to 5 (observations 1 to 36,
numbered as in the report) and the developers' readings left for the
analyst in S05-3's, S05-12's and S05-9's handoffs. QA round 6 (S05-3,
S05-15, S05-12) is running; its observations, from 37 on, wait for the
next triage. The owner is away, so the rule is Sprint 4's: decide only
what follows accepted decisions (here D40, D43, D45 and design 6.1, 6.3
and 6.11), with no schema, stored name or package change. Only `Todo`
stories take criteria, each marked "Added on 2026-12-06 from QA
observation N"; a `Done` story gains a dated note at most (S05-13), and
S05-9, waiting for the retest of D05-2 and D05-3, is left as it is.

- **v0.5.0, 8:** 5 (S05-20 AC9 and AC10, with the readings on a change
  of view), 22 (S05-5 AC9), 24 (S05-10 AC12; S05-14 AC1), 29 (S05-14 AC8;
  S05-8's "No boundary from"), 30 (S05-7 AC6), 32 and 33 (**S05-25**,
  new, with S05-3's reading on `showFeature`) and 35 (S05-8 AC9).
- **Later, 5:** 14, 15, 26, 31 and 34, in one row of "Out of scope for
  v0.5.0" for the sync design pass, with 35's second half. 31's "Change
  date" case is closed in v0.5.0 by S05-25 AC3.
- **Owner question, 0.** No decision changes what the owner agreed, so
  Q217 is unused. The new texts fill gaps in the design's texts, which
  the owner approved as written (Q206); "Texts and labels" marks them.
- **No change, 23:** 1, 2, 3, 4, 6 to 13, 16 to 21, 23, 25, 27, 28 and 36.
  With them, 21 and 23 (and 22's "after") add rows to "Texts and labels",
  and 11 a line to "Release conditions".
- **Defects:** D05-2 (S05-13's `whenThereProblems`) and D05-3 (S05-9 AC4)
  are fixed in `6de6ee4` and wait for QA's retest; no story.
- **T3, in QA's next round that touches each file:** the "(as built)"
  tests of observations closed "No change" lose "(as built)": 1's four,
  4's two, 25's one, and 31's "It's back" test (31 is later, but that
  part is no change, by D41). S05-25 deletes 32's and 33's and splits
  31's first test (AC3). 14's, 15's, 26's, 31's "Remove this change" half
  and 34's stay until the sync design pass. 7's older tests get their
  observation's name when their files next move (T1).

**The decisions the next stories rest on:**

1. **"Fix position" on a "not there" row (observation 33).** Not offered,
   and the writes refuse it as `invalid` (S05-25 AC2). S05-13 AC1's
   "(always)" is read as design 6.1 gives it: for a place with a readable
   shape, which every place a view draws has; a "Removed" row has nothing
   to fix (6.1, "Where it's been"), and D40 starts a change from the
   place the map shows. S05-6 AC5 stands; S05-13's notes record the
   reading.
2. **"Change date" on a replaced row (observation 33).** Not offered, and
   the writes refuse it as `invalid` (S05-25 AC3). S05-6 AC6 stands
   ("Remove this change" only), as design 6.1's table has it: the row
   shows no dates of its own, so a date for it would put a place on days
   nobody was shown (D40). S05-6's "free" means any date for the rows
   that have the button; its notes say so.
3. **A change of view while a tool holds unsaved work** (observation 5;
   S05-3's reading 3; S05-12's readings 5 and 6). It asks S05-20's
   question first (S05-20 AC9), as D43 says: what ends unsaved work asks
   first, at the place that ends it. A filter change that keeps the view
   asks nothing (AC10). "Filters" off while a tool runs was weighed and
   not chosen: it would also block the activity and type chips, which
   end nothing, and it can't cover a visit started by an entry's link on
   another tab, which has to ask anyway.
4. **The boundary's plain case (observation 35).** The write enforces it,
   as for features (S05-8 AC9, D11): the boundary's added date is the day
   it was first drawn, and the screen reads the same date.
5. **`MapFilterStore.showFeature` (S05-3's reading 1).** Removed, its
   tests merged into or rewritten against `showHiddenFeature` (S05-25
   AC1): one "Show" rule.
6. **S05-11 and `calendarDate(since)` (S05-9's reading 5).** No criterion:
   D05-2's fix reads both dates by their own fields inside
   `whenThereProblems`; S05-11's notes say so.

S05-3's and S05-12's other readings are QA round 6's to verify; any QA
disagrees with comes back as an observation.

**The second triage: observations 37 to 52.** By the analyst on
2026-12-06, at `sprint-05` commit `316949c`, from
`docs/qa/sprint-05-report.md` rounds 6 to 10 (observations 37 to 52,
numbered as in the report), with the developers' readings they name. The
rule is the first triage's: decide only what follows accepted decisions
(here D16, D43, D44, D45, D46 and design 6.1 and 6.3), with no schema,
stored name or package change; only `Todo` stories take criteria (S05-11
AC10); a `Done` story gains a dated note at most (S05-25). D05-5 and
D05-6 (round 9) are being fixed in S05-10's batch, so they get no story.
With it, the owner's O59 ("Show property") becomes S05-26. The rows are
at the end of the table below.

- **v0.5.0, 3:** 40 and 47 (**S05-27**, new: what a Map link opens with
  no date, and while a tool runs) and 42 (S05-11 AC10).
- **v0.5.0, optional, 3:** 41 and 46 (**S05-28**, new: date tests that
  pass in any time zone, with "Dates in tests" under "Build order") and
  50 (**S05-29**, new: `MapFilter.showing` goes).
- **For the architect, 2:** 37 (design 11's "More" chip over a "Clear")
  and 52 (design 6.3's "Always"), in "Open questions", "For the
  architect". 37 also has a row in "Out of scope for v0.5.0".
- **Later, 2:** 43 and 45, with review L2 (its row in "Out of scope for
  v0.5.0").
- **No change, 6:** 38, 39, 44, 48, 49 and 51 (51 with a dated note in
  S05-25).
- **Owner question, 0.** Q217 stays unused: nothing here changes what the
  owner decided. CI's two zones and T1 to T4 (O58) stay as they are.
- **T3, in QA's next round that touches each file:** observation 44's
  two "(as built)" tests lose "(as built)". S05-27 replaces 40's and 47's
  with tests of the opposite. 37's stays until the architect answers,
  43's until L2, and D05-6's goes with its fix.

**The decisions the next stories rest on (second triage):**

7. **A Map link with no date** (observation 40; S05-12's reading 5). A
   feature the saved view hasn't opens as S05-12 AC2's case (c), with no
   "It wasn't on the map" line, since there is no date to name (S05-27
   AC1). Design 6.1 says a sheet only ever opens over a view that has its
   feature, and S05-12's notes build on it. Since S05-7 every entry link
   has a date, so only an entry dated after this phone's today (a
   restore, a sync, a clock set back) or a hand-made route meets this.
   Leaving the two paths as they are was weighed: it keeps a sheet state
   ("Your filters hide this feature." over a view without the feature)
   that design 6.3 means to be reached only from a past year's "Add".
8. **Design 6.3's rows 5 and 6** (observation 42). They are reached on
   screen by a past year's "Add" whose dates keep the feature off the
   year (S05-11 AC10), as design 6.3 says, so S05-3 AC8's two tests move
   there before S05-27 closes the route they use today.
9. **A link while a tool runs** (observation 47). It asks S05-20's
   question first, whatever view it opens (S05-27 AC3): its sheet can
   open only if the tool ends, since `_openFeature` opens nothing while a
   tool runs, and D43 says what ends unsaved work asks first. "Keep
   editing" drops the link and the camera stays, as S05-20 AC9 does for a
   link that starts a visit. Leaving the camera where it was with no
   question was the other choice; the user's tap would then do nothing
   they can see.
10. **"Show property" on a past year or a date** (O59; S05-26 AC4). The
    view's boundary when the view draws one; otherwise the property's
    place as today's map has it, in O59's order. The camera goes to what
    the screen shows (D37, D46), and a placed point or an address has no
    history to read by year. The button is hidden, not disabled, when
    the property has none of the three.
11. **The "More" chip** (observation 37). Not with S05-26: the chip is in
    the status cards' column (`map_overlays.dart`, `_StatusScrolling`),
    not the buttons' column, and each of QA's two fixes changes where
    design 11 puts the chip or its 48 dp target, which is the
    architect's. Until then it stays as built, and S05-26 AC7 keeps
    S05-15's tests passing unchanged.
12. **Tests that assume CI's zones** (observations 41 and 46). A note for
    this sprint's stories ("Dates in tests", under "Build order") and an
    optional story (S05-28), not a test rule or a third CI zone, which
    are the owner's (O58). The app was right in all thirteen.
13. **`MapFilter.showing`** (observation 50). Removed, with its tests
    moved onto `showingInView` (S05-29), as S05-25 AC1 did one level up:
    dead code that still applies S04-38's rule invites a caller to use
    the wrong "Show".

**The third triage: observations 55 to 59, D05-7 and D05-8, and S05-5's
and S05-8's readings.** By the analyst on 2026-12-07, at `sprint-05`
commit `76c19d8`, from `docs/qa/sprint-05-report.md` round 12 and the
readings left for the analyst in S05-5's and S05-8's handoffs. The rule
is the first triage's: decide only what follows accepted decisions (here
D36, D38, D40 and design 6.1, 6.3, 6.5 and 6.11), with no schema, stored
name or package change. S05-8 (Failed QA) takes AC10 and AC11 with the
fixes of D05-7 and D05-8; S05-5 (built, not yet verified by QA) takes
AC10, built in the same batch before QA's round on it; S05-11 gains a
note. The rows are at the end of the table below.

- **v0.5.0:** D05-7 and D05-8 (S05-8 AC10), 56 and 59's lines
  (S05-8 AC11), and S05-5's reading 3's first case (S05-5 AC10).
- **No change:** 55 (pinned by S05-8 AC10), 57 (a note in S05-11), 58,
  and 59's message, advice and `getBoundary`; S05-5's readings 1, 2, 3's
  second case, 4 and 5; S05-8's readings 6, 9 and 11. With them, 59
  ("its delete answers") and S05-5's readings 2 and 4 change rows of
  "Texts and labels", and 59's two dead aliases go (S05-8's notes).
- **Later, 1:** a list of the boundary's outlines, to end or remove one
  change (from 56), in "Out of scope for v0.5.0".
- **Owner question, 0.** Q217 stays unused: each decision follows D36,
  D40 and design 6, and the new lines fill gaps in the texts the owner
  approved (Q206), as the first triage's did.
- **D05-7 and D05-8:** QA's expected results match the design (decision
  14).
- **T3:** QA's "(as built)" tests for D05-7, D05-8 (two) and observation
  56 go with S05-8 AC10 and AC11, each replaced by a test of the fixed
  behavior; observation 57's is replaced by S05-11's test.

**The decisions the next stories rest on (third triage):**

14. **The boundary's first row** (D05-7, D05-8, observation 55). With no
    live boundary row, any drawing, on today's map or through a past
    year's "Add to the 2023 map?", writes or restores the row with the
    derived id (D36, S05-1 AC7) from the beginning (S05-8 AC10). "Remove
    it from every year" says the boundary goes from every year, so the
    old row's date is one no answer stated (D40), and a boundary drawn
    again is drawn as a first one. QA's expected results say exactly
    this. Its added date stays that row's `created_at` (AC9 as written):
    no stored field says when it was restored, and the cost is one
    question, with both answers offered, on a rare day.
15. **Why a boundary answer is missing** (observations 56 and 59, S05-8's
    reading 5, S05-5's reading 3). The boundary's boxes show S05-13's
    reasons in the boundary's words, with no "Where it's been" line
    (S05-8 AC11): design 6.1 gives a line to every answer a box leaves
    out, and 6.5 asks the boundary the same questions from the same
    functions. One new reason, "the place shown began today", serves
    the boundary's and the features' boxes on today's map (S05-5 AC10).
    Offering "No boundary from" today on that day was weighed and not
    chosen: 6.3's limits (after the outline's own date) are validations
    the features share, and the write would leave two rows on one date,
    a replaced row the boundary has no list to show or remove, or turn
    the outline's row into "no boundary", which no answer states (D40).
16. **No message and no advice after a boundary change** (observation 59,
    S05-8's readings 6 and 11). 6.11's lists, approved as written (Q206),
    give the boundary none. Its boxes name the dates before the save
    (D40), and the map draws the result. Either can come later if the
    phone check misses it.

**The fourth triage: observations 63 to 70, 80 and 81, D05-15 and
D05-16, and the readings of rounds 14 to 16.** By the analyst on
2026-12-07, at `sprint-05` commit `70cda13`, from
`docs/qa/sprint-05-report.md` rounds 14 to 16, with every required story
`Done`. The rule is the first triage's: decide only what follows accepted
decisions (here D2, D3, D37, D40, D41, O50, O59 and design 6.1, 6.10 and
6.11), with no schema, stored name or package change. A `Done` story keeps
its status: a change to its text records what was built and QA agreed,
marked "Updated on 2026-12-07"; S05-28 (`Todo`, optional) takes the new
tests. The rows are at the end of the table below.

- **With the architect, 8:** 37, 63 and 80, D05-15 and D05-16 (the map's
  overlays and bars on small screens), and 52, 53 and 54, for
  `docs/design/map-overlays-small-screens.md` (to come). Not decided
  here; stories follow its answers.
- **v0.5.0, optional, 2:** 66 and 67 (S05-28 AC2's list: 29 tests in
  eight files).
- **"Texts and labels" and criteria as built, 3:** 64 (two rows), 68
  (four rows and S05-6 AC7), and S05-6's reading 1 (S05-6 AC1).
- **Later, 2:** 69, only if the owner's phone check finds it easy to hit,
  and 70, with the next story in each file; both in "Out of scope for
  v0.5.0".
- **No change, 2:** 65 (its first half closed by S05-6, its second half
  is 70's) and 81. 69 and 81 are phone checks ("Release conditions").
- **Owner question, 0.** Q217 stays unused: each decision follows design
  6.1 and 6.11, D3, D37 and O59, or records what was built and QA agreed,
  and the new rows fill gaps in texts the owner approved (Q206), as the
  earlier triages' did. A way back from 69's tap is the owner's call at
  the phone check, not a question now.
- **T3:** this triage changes no "(as built)" test. D05-15's five and
  observation 80's two stay until the fixes the architect's design leads
  to, and 37's until the architect answers.
- **Not in this triage:** 60 and 61 (closed by S05-11 and S05-6, QA
  rounds 14 and 15) and 62 (the sync design pass, beside 34; S05-8's QA
  note).

**The architect's answer on the eight (added on 2026-12-07).**
`docs/design/map-overlays-small-screens.md`, written at `70cda13`,
answers the eight items this triage left with the architect. It proposes
D47 (the Map tab's body is shared in a fixed order and nothing on it is
squeezed) and D48 (D44 for every screen and sheet), and two stories for
v0.5.0. Each item's decision is a row of its own, under the row that
sent it to the architect.

- **v0.5.0, 2 stories:** D05-15 and D05-16 (**S05-30**, new); 80, with
  v0.4.0's 21 and the "More" chip's two new guards (**S05-31**, new).
  Both waited for Q217 (D47), answered yes on 2026-12-07 (O60).
- **No change, 2:** 63; and 37 for v0.5.0 (Q218).
- **Corrected in the design, 2:** 52 and 53 (`map-history.md`, with
  notes dated 2026-12-07); no code or story changes.
- **Later, 1:** 54, with D48: one story in the sprint that starts sync
  ("Out of scope for v0.5.0").
- **Owner questions, 3:** Q217 (D47 and D48), Q218 (the chip over
  "Clear") and Q219 (sideways use), all answered by the owner on
  2026-12-07 as recommended (O60).
- **T3:** S05-30 deletes QA's three D05-15 tests and renames the
  developer's two; S05-31 deletes observation 80's two, each replaced by
  a test of the opposite, rewrites v0.4.0's "cramped case, today" test,
  and drops "(as built, observation 37)" from QA's test unless the owner
  picks the strip (Q218).

| # | What it is | Disposition | Reason |
| --- | --- | --- | --- |
| 1 | S05-18 AC3's late-answer scan reads names: a wrong token, a check that ends nothing, an answer used in a `return` or in the wait's own statement, and waits that aren't `await` pass it (low) | No change | None is in the code as built (QA's reading). The scan's target is honest mistakes, as v0.4.0 observation 73's scans; a stricter rule can come with the first miss it would have caught. |
| 2 | The feature form passes the late-answer scan already and could be scanned (trivial) | No change | It is a routed form whose life is S05-19's session, as the stories' notes leave it; QA finds that fine too, and scanning it would add nothing its session's tests don't cover. |
| 3 | The acreage offer's "Use" after a property change now writes nothing, and the handoff didn't list it (trivial) | No change | It follows D44 and loses no saved data; QA's test pins it. |
| 4 | While Save's own question shows, an unchanged form isn't counted: a Home reminder replaces it and Back closes it with no question, and the save begun writes nothing (low; for S05-11) | No change | D31 asks before discarding changes, and an unchanged form holds nothing typed; the user hasn't confirmed the box either. S05-11's box is the session's question phase (S05-19 AC7), and S05-11 AC3 and AC4 hold as written: Back closes the box, and a changed date or name makes the form changed and asked. |
| 5 | A token goes stale while its tool goes on; a view change should end the tools or reset their state (note for S05-3 and S05-12) | **v0.5.0: S05-20 AC9 and AC10** | S05-3 and S05-12 end every tool on a change of view and reset `_savingShape` and the bars, so the tokens and the state agree. What they don't do is ask first; see the row for S05-3's reading 3 below. |
| 6 | `FormSession` is never disposed (trivial) | No change | Fixed in round 2 (QA closed it). |
| 7 | Seven older "(as built)" tests name no observation (T3; trivial) | No change | T3 applies to them; their files move only when their unit is rewritten (T1), and each is named then. |
| 8 | The source check "no form waits after `leave()`" is narrow (low) | No change | As built, every `leave()` is followed in the same step by its pop or `go` (QA's reading), and the developer's five and QA's six widget tests are the net. |
| 9 | Back's "Discard" on a Log work form opened on its own: a Home reminder tapped during `selectCurrentProperty`'s write is replaced by the form's `go(home)` (trivial) | No change | Home shows either way, nothing is lost, and the window is one settings write. If it ever matters, `_close` checks `mounted` and the route after the wait. |
| 10 | A release with a bad version shows as failed only when the shards end; "Print the 20 slowest test files" has no `pipefail` (trivial) | No change | Nothing is built or published (`docs/releasing.md`); the timing in that doc is the main session's to update after v0.5.0's release (S05-22's handoff); the slow-files step only informs. |
| 11 | S05-22 AC3, AC4 and AC6 are still to observe on GitHub | No change (a line in "Release conditions") | They need real runs; the v0.5.0 merge and release are the next chance, and "Release conditions" now lists them. |
| 12 | A shape change stamps the placement or boundary row, not the feature or the property (trivial) | No change | As D7 and D36 require: nothing in `lib/` reads either parent's `updated_at`, and sync works on the row that changed. S05-1 is `Done`; this row records that its three changed stamp pins follow from those decisions. |
| 13 | Drawing the first boundary and clearing it write no `changes` row (low) | No change | Design 6.2 keeps history for the date and the shape only, as for features' deletes, the stamps record the rows, and the map's past is never read from `changes` (D35). If a history view ever lists clears, `deleted_at` joins the two tables' `historyColumns` then. |
| 14 | `deriveBoundary` on a deleted property writes NULL (low) | Later: the sync design pass (out of scope table) | S05-9's writes refuse a deleted property, and `storeFromAnotherPhone` doesn't derive one (QA round 5 closed it for the writes). What a merge that re-derives a deleted parent's copy keeps is the merge's rule. QA's test stays "(as built)". |
| 15 | `clearBoundary` on a boundary written before its rows keeps the outline nowhere (low) | Later: the sync design pass, with 35's second half (out of scope table) | Only raw rows make that state: every v0.4.0 boundary gets its row in the upgrade (S05-1 AC2), and S05-8 replaces `clearBoundary`'s interim behavior with its answers. A merge is the only other way, so the sync design pass decides whether a stored boundary always has a row. QA's test stays "(as built)" while `clearBoundary` does. |
| 16 | A live feature with no live placement has an empty list (for S05-2 and S05-3) | No change | Done: S05-2 reads `[]` through `whenEmpty`, and S05-3 builds the default (`defaultPlacementFor`). S05-7's part is 30's row. |
| 17 | A date that isn't a date sorts by its text (for S05-2) | No change | Done: S05-2 orders as SQL does (QA round 4, AC1). |
| 18 | `addPlaced`'s placeholder date checks: a local date in a zone behind UTC, a year before 0 | No change | Fixed in S05-9: a date is read by its own fields, and a year before 0 is refused as `invalid` (QA round 5). |
| 19 | The derived-shapes scan reads literal map keys only (trivial) | No change | Honest mistakes are the target, as observation 73's scans; raw SQL is caught by S03-21's write path scan. |
| 20 | `FeatureService.softDelete` is tested in two files (T1; trivial) | No change | Merge on touch: the older file joins `feature_service_test.dart` when a story next rewrites `FeatureService`. |
| 21 | "Maps that change: today's." for a change that alters today's map and no year's (S05-13's reading 2) | No change (the text is added to "Texts and labels") | It follows 6.11's ", and today's." pattern and is true; the developer built it and QA agreed. It fills a gap in the texts the owner approved (Q206), so it is marked so and needs no question. |
| 22 | "That is after the place from …" (S05-13's reading 4); a passed "not there" row is also called "the place from …" (trivial) | **v0.5.0: S05-5 AC9**, for the removal; the "after" text is added to "Texts and labels" | The mirror of 6.11's "before", naming the place the new date now sits next to, is true. A "not there" row isn't a place: "Where it's been" shows it as "Removed Jun 2, 2025", so the advice names it "the removal on Jun 2, 2025". S05-5's "On the property since" is the first screen to show the advice. |
| 23 | The singular advice, "1 entry … names Feeder 4. The entry keeps it." (S05-13's reading 5); an entry on the date itself counts as "after" | No change (the text is added to "Texts and labels") | It matches the entry advice's "The entry keeps it.". The feature is off the map on its "No longer there" day, so counting an entry on that day is right, and "after" reads well enough. |
| 24 | No line says why the answers are missing when the place shown ends on Dec 31 before a move on Jan 1 after the year shown (design gap, low) | **v0.5.0: S05-10 AC12** (and S05-14 AC1) | A box that drops answers without a word leaves the user guessing. QA's line is true for each answer missing there, and the closing line points to "Where it's been", where the move's date can change. S05-10 shows the first box with such lines; S05-14's "Remove" box shows the same line. |
| 25 | The derived copy keeps a replaced row's shape when the last row that counts is "not there" (low; for S05-3 and S05-12) | No change | The app reads where a feature last stood from the rows (S05-3's `lastStood`, S05-12's reading 5), so the screens and the copy can't disagree on screen. The copy is D36's rule for plain readers, and only two rows on one date make the difference. |
| 26 | Rows the app never writes can order differently in SQL and in Dart (low) | Later: the sync design pass (out of scope table) | Every stamp the app writes has milliseconds and every id is an ASCII UUID; only rows from another client can differ, so sync normalizes them on the way in or orders by the stored text. QA's test stays "(as built)". |
| 27 | "It wasn't there yet" with two rows on one date let a replaced row count again (medium) | No change | Fixed in S05-9's batch (QA round 5), and its last corner, D05-3, in `6de6ee4` (QA's retest pending). |
| 28 | "Any year" with the switch off isn't `isDefault` (trivial) | No change | Nothing calls `isDefault`, and S05-3 added no "filters on" sign (its reading 11). A story that first uses it counts the switch only with a year. |
| 29 | S05-14's fixed "No longer there" line on a past year is true only for Jan 1 (low) | **v0.5.0: S05-14 AC8** (and S05-8's "No boundary from") | A date inside the year keeps the feature on that year's map, so "It comes off the 2023 map" would be false in the box that confirms the change (D40). The line reads its year from the dates the change alters, as the maps line does, and a date after Jan 1 of this year gets a form of its own. |
| 30 | No function builds the default for a feature with no rows (for S05-3 and S05-7) | **v0.5.0: S05-7 AC6** | S05-3 added the helper (`defaultPlacementFor`). S05-7 must use it, or every entry naming "Feeder 4 (deleted)" says it wasn't on the map, which is untrue and common. |
| 31 | D40's check compares dates, not whether the row counts; "It's back" puts back the stored shape (low) | Later: the sync design pass (out of scope table). Its "Change date" case: **v0.5.0, S05-25 AC3**. "It's back": no change | On one phone nothing changes a row under an open box (design 6.10). S05-25 refuses "Change date" on a replaced row, which closes the second case. "Remove this change" on a row that flipped is the sync design pass's (QA's suggestion: `ShownDates` says whether the row counted, and a change of that is `changed`). Putting back the shape as stored is what D41 asks: a write names only its own field. |
| 32 | `addToYear` checks its shape and year before the dates shown (trivial) | **v0.5.0: S05-25 AC4** | The library's order (gone, changed, invalid) holds everywhere else, and S05-8 is the first caller; one comparison moves, and nothing shows differently. |
| 33 | The writes accept answers no screen offers: "Fix position" on a "not there" row; "It moved" and "No longer there" on today's map about a "not there" last row; "Change date" on a replaced row (low) | **v0.5.0: S05-25 AC2 and AC3** | The second was refused in `6de6ee4`. The other two are refused too, following design 6.1's "Where it's been" (a "Removed" row has nothing to fix; a replaced row has "Remove this change" only) and D40 (decisions 1 and 2 above). S05-6 AC5 and AC6 stand. |
| 34 | `storeFromAnotherPhone` is a first cut | Later: the sync design pass (out of scope table) | Nothing calls it, and D11 and design 6.6 leave its rules to sync. QA's test stays "(as built)". |
| 35 | The boundary's plain case is enforced only by the screen; a boundary written before its rows has no place to ask about (low) | **v0.5.0: S05-8 AC9**; the second half later, with 15 | D11: a write runs the rules its screen does, and the features' writes already refuse the plain case, so the two parents should agree. The boundary's added date is the day it was first drawn (its first row's), read by the screen and the write alike. The second half is 15's state. |
| 36 | AC6's count floors fit one seed (trivial) | No change | Fixed in `6de6ee4`: each floor is about half the lowest count over 13 seeds. |
| S05-3, reading 1 | `MapFilterStore.showFeature` has no caller and still applies S04-38's rule; three test files pin it | **v0.5.0: S05-25 AC1** | Dead code that pins a rule S05-3 replaced (design 6.3's table). Removing it leaves one "Show" rule, `showingInView` through `showHiddenFeature`; updating it would keep a second copy with no caller. |
| S05-3, reading 3; S05-12, readings 5 and 6 | A change of view (another year in "Filters", "Show today" or "Clear", a visit starting or ending) ends a running tool with no question, a drawing with points and a changed shape included | **v0.5.0: S05-20 AC9 and AC10** (S05-10 AC9 for its tools) | D43 (decision 3 above). S05-20 builds the dialog and the tools' registration, so the change of view joins it; S05-10 extends it to the year card and the visit card, once tools run there. |
| S05-9, reading 5 | S05-11's form should pass `calendarDate(since)` | No change (a note in S05-11) | D05-2 fixed `whenThereProblems` itself in `6de6ee4`: both dates are read by their own fields (D2), so the form passes the pickers' dates as they are. |
| 37 | The "More" chip can lie over the middle of a whole "Clear" at 320 x 568 dp (1.3x on a past year's card; 2.0x on today's filter bar offline), so the first tap there scrolls (S05-15 AC3, as built; low) | For the architect (design 11); later. "Open questions", "For the architect"; "Out of scope for v0.5.0" | Nothing is lost, and the second tap clears. QA's two fixes (the scroll's end padded by 48 dp while the chip shows; the chip's target on its pill only, with the 48 dp target kept by the column's margin) each change design 11's placement or its target, which is the architect's. Not with S05-26, which adds a button to the other column (decision 11). QA's "(as built, observation 37)" test stays (T3). |
| 38 | What a view change loses: a drawing, "Edit shape", "Move" before it is let go, the crosshair (S05-3's reading 3, S05-12's reading 6) | No change | Done by S05-20 AC9 and AC10 (QA round 9, PASS): every way QA listed asks first, "Clear" can't change the view since D05-4, and the crosshair holds nothing and ends unasked. |
| 39 | `MapFilterStore.showFeature` is stale (S05-3's handoff) | No change | Done by S05-25 AC1 (QA round 10). The level below it is 50. |
| 40 | A link with no date, or one that reads as none, opens a sheet over a view without its feature (S05-12's reading 5; confirmed in round 7: an entry dated after this phone's today, a hand-made route; low) | **v0.5.0: S05-27 AC1 and AC2** | Decision 7. QA's "(as built, observation 40)" test is replaced (T3). |
| 41 | Tests that assume CI's two zones fail in `TZ=Australia/Sydney`: seven, in five files (low) | **v0.5.0, optional: S05-28**, and "Dates in tests" under "Build order" | Decision 12. The app is right in each, and a zone east of UTC is what showed D05-2. |
| 42 | S05-3 AC8's rows 5 and 6 have no screen path of their own until S05-11 (low) | **v0.5.0: S05-11 AC10** | Decision 8. |
| 43 | What the refusal scan can't see: a `catch` on an `Exception` class, a type argument, the error's text, an alias or a class not named for an error (S05-21 AC4; low) | Later, with review L2 ("Out of scope for v0.5.0") | Only the first is in the scanned folders, in three screens that catch their own exception classes until L2 converts the throws; then the scan can flag a `catch` on any class but `Object` and `Exception`, and a type argument that names an error's class. QA's "(as built, observation 43)" test stays until then (T3). |
| 44 | A bug in the four writes leaves the screen busy, not stuck (S05-21 AC3, the developer's reading 2; trivial) | No change | Only a bug reaches it, and D45 wants a bug to surface; Back and "Cancel" still leave, and nothing stored changes. A `finally` that resets the flag is the fix if it ever matters. QA's two "(as built, observation 44)" tests lose "(as built)" (T3). |
| 45 | The import wizard's property step catches everything (`property_step.dart`'s `_next`; S05-21's reading 1; low) | Later, with review L2 ("Out of scope for v0.5.0") | D45 lets a screen show a message only for a refusal or a failed write; the fix is `isWriteRefusal` with a rethrow, and `widget.onNext()` after the `try`, with S03-31 AC13 still holding. It belongs with L2, which converts the import's throws; the wizard is in none of Sprint 5's files. |
| 46 | S05-4's own tests assume CI's zones: six in `place_change_box_test.dart` (trivial) | **v0.5.0, optional: S05-28** | With 41 (decision 12). |
| 47 | A link that changes no view, opened while a tool runs, moves the camera and opens no sheet (S05-20's change 4; low) | **v0.5.0: S05-27 AC3** | Decision 9. QA's "(as built, observation 47)" test is replaced (T3). |
| 48 | `go` to a route outside the shell isn't reachable with a tool running (S05-20's reading 6) | No change | QA's reading: every such `go` runs only when the screen was itself opened with `go`, and then there is no shell and no tool. |
| 49 | "Keep editing" on a link for another property lands on Home, not on the tab tapped (S05-20 AC2; trivial) | No change | AC2 holds: the property, the tool and the Map tab are as they were. Going back to the tab tapped would need the shell to remember it for `leaveDroppedRoute`, more than the case is worth; later if the owner meets it. |
| 50 | `MapFilter.showing` has no caller in `lib/`; its tests are in four files (S05-25's note; low) | **v0.5.0, optional: S05-29** | Decision 13. |
| 51 | S05-25 AC4's words name `offerYearAdd`, but the comparison is its rows (trivial) | No change (a dated note in S05-25) | The developer's reading, which QA agreed, is the only one that keeps the year's check alive, and no screen sends anything different. S05-25 is `Done`, so it gains a note, not a criterion. |
| 52 | "Fix position: always" in design 6.3's table and in one test's name (S05-25 AC2; trivial) | No change in the code; the design's text is the architect's ("Open questions", "For the architect") | Since S05-25, "Fix position" is offered for a place with a shape this version can read, which every place a view draws has (the first triage's decision 1). Design 6.3's "Always" should say so. `placement_changes_test.dart`'s "S05-13 AC1: "Fix position" is always offered, with no date" gains "for a place with a shape" when a story next touches that file (T1). |
| D05-5, D05-6 | Home's "Switch property" sheet pops the app's last page; a same-property reminder loses a "Move"'s drag (S05-20, round 9) | No story | Being fixed in S05-10's batch; QA retests them with S05-20. |
| D05-7, D05-8 | A past year's "Add to the 2023 map?" writes the boundary's first row with a new id; "Remove it from every year", then a boundary drawn again, brings back the first row's old date (S05-8, round 12) | **v0.5.0: S05-8 AC10** | Decision 14. QA's expected results match D36, D40, S05-1 AC7 and S05-8 AC9: a first drawing on a past year is the first row with the derived id, and a boundary drawn again after "Remove it from every year" holds from the beginning, as a first drawing does. Only S05-1's handoff note "(its date kept)" changes, with QA round 3's test. D05-7's plain day holds for a first drawing; after a removal the restored row keeps its `created_at` (55). |
| 55 | After "Remove it from every year", a boundary drawn again keeps the first row's `created_at` as its added date, so an edit that day asks (S05-8's reading 4; AC9) | No change (pinned by **S05-8 AC10**) | Decision 14. D36 makes the boundary drawn again the same first row, and its `created_at` is the day the boundary was first drawn; no stored field says when it was restored. `updated_at` moves with every later fix, so reading it would make a later day the plain day and refuse an answer the box had offered; the map's past is never read from `changes` (D35); a column is a schema change. Asking is safe: both answers are offered and "Fix the outline" saves what the plain case would, as for a boundary upgraded from v0.4.0. A feature differs because its "Delete" is final and one added again is a new feature. |
| 56 | Today's delete box on the day an outline began offers only "Remove it from every year", with no line, and that answer takes earlier outlines too (low) | **v0.5.0: S05-8 AC11** (the line); the list later ("Out of scope for v0.5.0") | Decision 15. Meanwhile "Fix the outline" on today's map redraws that day's outline with nothing asked (AC9's plain case), and "Remove it from every year" keeps its line, "It goes from every year." QA's "(as built, observation 56)" test is replaced by AC11's (T3). |
| 57 | "Draw boundary" on a past year with none, while another year has one, can't be reached until S05-11 turns "Add" on (S05-8's reading 10) | No change (a dated note in S05-11) | `_openAddSheet`'s `hasBoundary` reads the view, so S05-11's "Add" reaches it. S05-11's note asks for a test of "Property boundary" from "Add" on such a year, which replaces QA's "(as built, observation 57)" test (T3). |
| 58 | S05-8's handoff took the place of S05-27's heading (trivial) | No change | QA restored the heading. |
| 59 | Texts and dead code (S05-8's readings 5, 6, 9 and 11) | The lines: **v0.5.0, S05-8 AC11**. "Texts and labels": "its delete answers". The two dead aliases go (S05-8's notes). A message after a change, advice and `getBoundary`: no change | The lines: decision 15. The message and advice: decision 16; advice never blocks (NFR-15), and working out which entries a change moves in or out of "Logged on site" is new logic with no text in the design. The failed-change row: a past year's box has three delete answers, all "The boundary couldn't be deleted." `BoundaryTexts.deleteTitle` and `deleteMessage` have no reader in `lib/` or `test/`. `PropertyRepository.getBoundary` is today's tolerant read of the stored boundary (D37's "today"), and four test files use it, so it stays. Design 6.11's "two delete answers" is the architect's to update when next touching it. |
| S05-5, reading 1 | After "No longer there" or "It's back", the sheet closes in every view, the current year's included | No change | The message shows in the Map tab (S04-32 AC1), which an open sheet covers, and one rule serves both answers. Design 6.1 closes the sheet when the feature leaves the view and is silent on the rest; the map's view and camera stay (6.1), and the sheet opens again with a tap. |
| S05-5, reading 2 | Today's "Remove" box has no "Maps that change: today's." line | No change (the gap row in "Texts and labels" clarified) | Design 6.11 puts the maps line under a past year's, a date's and a "Where it's been" fix's answers and in "It's back", and keeps today's boxes short; today's "Delete the property boundary?" has none either. "No longer there"'s first line already names the date chosen. The gap row named S05-5 by mistake. |
| S05-5, reading 3 | Two cases offer nothing and say nothing: "No longer there" for a place that began today; "It's back" for a feature removed today | The first: **v0.5.0, S05-5 AC10** (with S05-8 AC11's reason). The second: no change | Decision 15: the box drops its first answer and leaves "Delete", so a line says why and points to "Where it's been", where the move or the date can change. The second is a sheet, not a box: its "Removed Dec 7, 2026" line shows the day, "Where it's been"'s "Remove this change" undoes a removal made today (S05-6 AC5), and 6.11 gives no line for a button that isn't shown. |
| S05-5, reading 4 | The tooltip "Clear date" on "On the property since" has no row in "Texts and labels" | No change in the code (a row added) | It reads as the app's "Clear county" does, and is for a screen reader only. |
| S05-5, reading 5 | A sheet opened for a feature the view doesn't have offers only "Delete" under "Remove" | No change | Only a link with no date opens such a sheet, and S05-27 AC1 closes that route (decision 7; design 6.1: a sheet only opens over a view that has its feature). With no place shown to ask about (D40), "Delete" alone is the safe answer meanwhile. |
| S05-8, readings 4, 5, 6, 9 and 11 | The readings QA left for the analyst | 4: row 55. 5: rows 56 and 59 (S05-8 AC11). 6, 9 and 11: row 59 | As in those rows. QA agreed readings 1 to 3, 7, 8 and 10 (10 with observation 57). |
| 37, 63, 80, D05-15, D05-16; 52, 53, 54 | The map's overlays and bars on small screens: "Add" stepping aside moves the map's buttons into its row (63); "Show property" crowds the buttons under a long location message on a 320 dp wide phone (80, S05-26's reading 2); the crosshair's and "Move"'s bars overflow on any phone turned sideways (D05-15, S05-26's reading 1); the drawing bars under "Location is off for …" (D05-16); 37's "More" chip; and 52 (design 6.3's "Always"), 53 (design 6.11's "not offered" table) and 54 (two pops outside the Map tab, D44) | **With the architect:** `docs/design/map-overlays-small-screens.md`. *(Decided on 2026-12-07: one row for each item, below.)* | Not decided here. Each fix changes where design 11 and D03-140 put a button, a bar or the chip, or a design text, which is the architect's (decision 11); stories follow the design. Meanwhile as built, each "(as built)" test staying (T3). D05-15 and D05-16 are minor and pre-existing, neither S05-26's. |
| D05-15 | The crosshair's and "Move"'s bars overflow their cap on any phone turned sideways (2.4 dp at 360 dp tall, 18.4 dp at 320 dp), and the drawing and editing bars do too there (the overlays design, F2; minor, pre-existing) | **v0.5.0: S05-30** (AC1, AC6, AC7); D47 accepted (O60) | The overlays design 5.1: a bar's cap limits its text, never its buttons, which the layout measures. A fixed floor (D05-15's suggestion) isn't the fix: the bars' buttons differ and grow with wrapped or translated labels. D05-15's five "(as built)" tests: QA's three deleted, the developer's two renamed and expecting no overflow (T3). |
| D05-16 | With "Location is off for …" at 320 x 568 dp and 2.0x, the drawing and editing bars overflow and "Cancel" and "Finish" run under the message; S04-32's tests used the timeout message, the shortest, as "the longest" (minor, pre-existing) | **v0.5.0: S05-30** (AC2, AC3, AC7); D47 accepted (O60) | The overlays design 5.1: the lift is flexible, so the bar's buttons stay whole and above the message whenever the body holds both, and the message covers the bar for its seconds where no layout can show both. S04-32 AC2's tests use the longest message, chosen by length. |
| 80; v0.4.0's 21 | "Show property" crowds the map's buttons under a long location message on a 320 dp wide phone: "Zoom in" and "Zoom out" over the crosshair, the "More" pill overflowing; also with no tool, and buttons over the crosshair on 360 dp wide phones (the overlays design, F1). New: the "More" chip cut to about 27 dp in a short column sideways (F3) | **v0.5.0: S05-31**; D47 accepted (O60) | The overlays design 5.2 and 5.3: the map's buttons show as many, in their order, as fit whole clear of the center square or leaving the cards 120 dp; the chip shows only in a column at least 48 dp high, and its label shrinks before it overflows. v0.4.0's 21 ("No change" then) has the same cause and is settled with it. Observation 80's two "(as built)" tests are deleted, each replaced by a test of the opposite, and v0.4.0's "cramped case, today" test is rewritten (T3). |
| 63 | While "Add" steps aside, the map's buttons take its row | No change | The overlays design, section 4: the rule at work. "Add" steps aside exactly when less than its 64 dp is left above the message, and the buttons moving into that row is what keeps them whole. QA's test of it isn't "(as built)" and stays. |
| 37 | The "More" chip can lie over the middle of a whole "Clear" or "Show today" | No change for v0.5.0 (Q218) | The overlays design, section 4: a strip of its own is the only fix that removes the overlap, and it costs 48 dp of the cards where they have least room (a small phone, a tool running, offline, a past year shown). The owner judges it at S05-15 AC4's phone check (Q218). S05-31 drops "(as built, observation 37)" from QA's test, which stays and pins what a tap does, unless the owner picks the strip, then a small later story ("Out of scope for v0.5.0"). |
| 52 | "Fix position: always" in design 6.3 and 6.1 | Corrected in the design; no code or story changes | `map-history.md` 6.3's table and 6.1, with notes dated 2026-12-07: offered for every place a view draws. `placement_changes_test.dart`'s "S05-13 AC1: "Fix position" is always offered, with no date" still gains "for a place with a shape" when a story next touches that file (row 52 above). |
| 53 | Design 6.11's "not offered" table misses S05-10 AC12's row | Corrected in the design; no code or story changes | `map-history.md` 6.11, with a note dated 2026-12-07: "Only" gone from the first row, a row for a move on Jan 1 after the year (S05-10 AC12's line), a row for S05-5 AC10's line, and a sentence that a reason shared by several answers shows its line once. The words are those of "Texts and labels", which stays the list the developers build from. |
| 54 | Two screens outside the Map tab pop after a local write with only a `mounted` check: the entry's "Delete" (`entry_screen.dart`, `_delete`) and the plan wizard's close (`import_wizard_screen.dart`, `_closeEdit`) | Later: D48 (accepted, O60), one story in the sprint that starts sync ("Out of scope for v0.5.0") | The overlays design, section 7: D44's rule already holds there; only its scan stops at the Map tab. Nobody can reach it today (local writes of a few milliseconds), the scan needs narrower words outside the Map tab (a throwaway run flags 109 places, most right as they are), and sync brings the route changes and visible waits that make it reachable. Nothing for v0.5.0. |
| 64 | Four texts of a past year's "Add" have no row: `yearAddLine`'s forms with "On the property since" cleared and from a day of this year, and the advice under the box's line (S05-11's readings 2 and 3) | No change in the code; "Texts and labels": a gap row, and the advice row names the box | Each follows a row already there word for word: the boundary's "Add to the 2023 map?" (6.11) and 6.3's advice, which adds no text and never blocks (NFR-15). QA agreed both readings. Nothing stored depends on them, so no question (Q206). |
| 65 | Two doc comments S05-27 left inexact: `_askBeforeView`'s and `_setVisit`'s (S05-27's reading 1) | No change | The first was reworded by S05-6 (QA round 15); the second is part of 70. |
| 66, 67 | Sixteen more tests assume CI's zones: `map_on_date_test.dart`'s "S05-12 AC2 (c) … 2023 is chosen …" (66), and fifteen in `feature_sheet_remove_test.dart`: eleven of S05-5's and QA round 13's (66) and four of S05-14's (67, S05-14's reading 9) | **v0.5.0, optional: S05-28 AC2** (the list, now 29 tests in eight files) | Decision 12. The app is right in each (D2), and one list keeps AC3's full run from finding them again. The fifteen share `RemoveRanch`'s clock, which S05-28's notes now name with the file that shares it. |
| 68 | "Texts and labels" after S05-14 and S05-6 (S05-14's readings 2 and 5, S05-6's readings 2 and 6) | **As built:** the features' "This map can't be changed yet." row goes (the boundary's line stays, for a date); a gap row gives "It wasn't there yet"'s second line by date; the "It moved later" and "It changed later" rows and their message name S05-6's "Add an earlier place"; S05-6 AC7 and the failed-change row say where each failure shows | What was built and QA agreed. "Add an earlier place" is "the same write as" "It moved later" (design 6.1), so its box and message are S05-10's words, under the tool's own title, with no "Change date" (the day was just chosen). 6.11's failure row ends "and the tool goes on": a fix and "Add an earlier place" write from the map's tool after the list and the sheet have closed, so no sheet is open to show their message over; "Change date" and "Remove this change" show theirs over the list. |
| 69 | "Remove this change" on a row with a shape is one tap and can't bring back the exact point or outline (S05-6's reading 4) | No change for v0.5.0; a phone check ("Release conditions"); later only if the owner finds it easy to hit ("Out of scope for v0.5.0") | Design 6.1 and 6.11 give it no question and no message ("the list shows the result"), the owner approved those texts (Q206), and QA agreed it for v0.5.0. Nothing is lost from the database (D3), and the write names only its row (D41). A "Removed" row or a date removed by mistake is put back with "No longer there" or "Change date"; a move is recorded again, an outline redrawn. A question before it (the analyst's words) or an "Undo" (a restore, D3: the architect first) would be a small story with no stored change. |
| 70 | Doc comments after S05-6: `showFeatureSheet`'s doesn't name `FeatureSheetPlaces`; `_setVisit`'s "Its callers ask first ([_askBeforeView])" (65's second half); a 118-character doc line in `ShapeChangeDialog` (`place_change_box.dart`) | Later: the next story that changes each file ("Out of scope for v0.5.0") | The code is right in each. No v0.5.0 story left touches these files: S05-28 changes only tests, S05-29 only `map_filter.dart` and its tests. A story for three comments would cost a QA round; the next story in `map_screen.dart`, `feature_sheet.dart` or `place_change_box.dart` (perhaps one from the architect's layout design) rewords each, and its QA round checks it. |
| 81 | A property whose boundary ended ("No boundary from"), with no point, has no "Show property" on today's map but has one on a past year's (S05-26 AC1, AC3) | No change; a phone check ("Release conditions") | As AC1 and O59 say: the button goes to the property's boundary, else its points, and today's map has no boundary (D37: today's map reads today). The ended outline isn't where the property is now; a past year's map draws its own, so its button fits that (decision 10). Placing a point ("Place on map" in Property details) gives today's map the button. QA's test pins it. |
| S05-6, reading 1 | "Show" opens the view on screen when it has the feature at that place, else the saved view when that has it, else a visit to the place's last day (today for a place that holds until today); the saved filter never changes | No change in the code; S05-6 AC1 records it (updated) | Agreed in QA round 15, with QA's tests. The saved view in the middle is an entry's link's rule (S05-12, S05-27), and gives Q211's "today's map, with no visit" when "Show" is tapped on the current place during a visit, a case AC1's two branches left between them. |
| Rounds 14 to 16, the other readings | S05-11's 1 to 7 and S05-27's 1 to 5 (round 14); S05-14's 1 to 9 and S05-6's 1 to 9 (round 15); S05-26's 3 to 9 (round 16) | Agreed as built; no change beyond the rows above | QA agreed each. Those that change a story or "Texts and labels" are in rows 64 (S05-11's 2 and 3), 65 (S05-27's 1), 66 and 67 (S05-14's 9), 68 (S05-14's 2 and 5, S05-6's 2 and 6), 69 (S05-6's 4) and S05-6's reading 1; S05-6's 9 closed observation 61, and S05-26's 1 and 2 are D05-15 and 80 (the architect's). The rest read their criteria as written: S05-14's 1 (the maps line under "No longer there" on a date) is 6.11's line under each answer on a date, already in "Texts and labels"; S05-26's 3 (a boundary of one point gets `mapStart`'s own target) is AC1's "as `mapStart` fits a boundary". |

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
| A list of the boundary's outlines, to change one's date or remove one change, as "Where it's been" does for a feature (v0.5.0 observation 56; added on 2026-12-07) | MAP-18 (proposed) | Later, if the owner meets it, with the architect first: design 6.5 gives the boundary no list. Meanwhile, on the day an outline began, "Fix the outline" on today's map redraws it with nothing asked, and S05-8 AC11's line says why "No boundary from" waits a day |
| A message saying a place's dates changed under an open box, and a refusal type of its own | MAP-17, D40 (proposed) | The sync design pass: on one phone it can't happen outside a test, so every refusal shows its tool's existing message meanwhile (design 6.10, 6.11). *(2026-12-05: if Q214 accepts D45, the type comes now, in S05-21, with a `changed` reason (S05-9 AC2); the message still waits for the sync design pass.)* |
| Advice on "It moved" for a photo point with photos | PHO-8 (Next) | When PHO-8 is built (design 6.8) |
| A Save names what it started from: an edit form gives the write path the values it opened with beside the values now, a field is written only when they differ, and a list (owners, accounts, an entry's features) is saved as what was added, changed and removed (D41, proposed; review R1, L1) | SYN-4, SYN-5, D5 | Before sync's first story; the sync design pass confirms D41 first (Q214). Its criteria (review L1): for each of the 5 record updates and 3 list writes, a field changed underneath an open form survives a Save of another field, with one `changes` row for the form's field only; an item added underneath survives a Save that didn't remove it. Sprint 5 adds no edit form of that kind (the feature form's dates are placements, under D40) |
| The write path throws `WriteRefused` everywhere, table by table, and `isWriteRefusal` narrows to `Exception` (D45, proposed; review L2) | SYN-4, NFR-4 | Before sync, if Q214 accepts D45. Then a `StateError` thrown inside a write surfaces in a widget test, and v0.4.0 observation 100's "(as built)" test is deleted. S05-21 does the type and the screens now. *(Added on 2026-12-06, v0.5.0 observations 43 and 45.)* With it, the refusal scan (S05-21 AC4) also flags a `catch` on any class but `Object` and `Exception`, and a type argument that names an error's class (`onError<…>`, `whereType<…>`), once `attach_step.dart`, `review_step.dart` and `backup_screen.dart` choose by reason rather than by their own exception classes; QA's "(as built, observation 43)" test then pins the wider scan (43). And the import wizard's `property_step.dart` `_next` shows its message only for a refusal or a failed write (`isWriteRefusal`, a rethrow otherwise), with `widget.onNext()` after the `try` and S03-31 AC13 still holding (45) |
| Camera insets, and who moved the camera: `FitToBounds.topPadding` becomes insets on both kinds of move; the controller makes the last asked move again when the insets change and the user hasn't moved; the overview loses `_LastFit`, `_noteCamera`, `_fitsWaiting` and its post-frame moves; the fake surface starts where the real one does (D46, proposed; review R7, L3). With it, v0.4.0 observations 123 (the fake doesn't model the start), 126 (`_fitsWaiting`), 128 (the 0 dp fallback's tiles and start) and 132 (the round 30 "(fake vs real, as built)" test's name) | MAP-14, MAP-5, D21 | With S05-17 if it is built (its notes), otherwise before the report's map. S04-46's and S04-50's tests pass unchanged. The surface's text scale for the counties' names, read twice today (review section 8), is given with the scene then |
| The fit as a pure function: a fit for a size gives the same center and zoom as flutter_map's, to a stated tolerance (review L4) | RPT-6 | The reports design decides (`docs/design/reports.md`, Q212) |
| Upgrading flutter_map from 8.3.2 to 8.4.0 | MAP-1 | Later, only as its own story, with the real-surface tests (`test/core/map/flutter_map_surface_start_test.dart`, `test/features/map/map_start_tiles_test.dart`): two workarounds depend on its internals (review section 8) |
| When the current property disappears (sync, a removed member), selecting the fallback through D25's function, so D43's question and D28's end of the overview apply | USR-7, SYN-4, D25 | The sync design pass (review section 8). Today `pickCurrentProperty` falls back to the first by name with no event |
| Rows a merge or another phone brings, for the placement and boundary writes (v0.5.0 QA observations 14, 15, 26, 31, 34 and 35's second half; added on 2026-12-06): what a deleted feature's or property's derived copy holds when a merge re-derives it (14); a property whose stored `boundary` has no row, which `clearBoundary` and S05-9's boundary writes can't keep or change while the map reads it as one boundary from the beginning (15, 35); stamps stored without milliseconds and ids beyond ASCII, which order differently in SQL and in Dart (26: normalize stamps and require UUID ids on the way in, or order by the stored text); D40's check not seeing a row flip between counting and replaced, for "Remove this change" (31; QA suggests `ShownDates` carries whether the row counted, refused as `changed`); `storeFromAnotherPhone`'s gaps: a given row stored deleted (a restore by merge) fails on its id, the other phone's stamps aren't kept, a stored row that says nothing is never soft-deleted, and a clock behind another phone's lets an older row count over "It moved later"'s new one (34) | SYN-4, SYN-5, D7, D11, D36, D40 | The sync design pass, which takes D35 to D38 and D40 (the sign-in and sync row above). On one phone only raw rows make these states, and nothing calls `storeFromAnotherPhone` yet. S05-25 AC3 closes 31's "Change date" case now. QA's "(as built)" tests for 14, 15, 26, 31 ("Remove this change") and 34 stay until then (T3) |
| The "More" chip in a strip of its own, under the cards' viewport, so it never covers a "Clear" or "Show today" (v0.5.0 observation 37; added on 2026-12-06, updated on 2026-12-07 with the architect's answer) | MAP-1, NFR-5 | Later, only if the owner picks it (Q218): a small story in `map_overlays.dart`, which costs 48 dp of the cards whenever they are cut (`docs/design/map-overlays-small-screens.md`, section 4). Meanwhile as built: the first tap there scrolls and the second clears; S05-31 drops "(as built, observation 37)" from QA's test unless the owner picks the strip (T3) |
| Navigation after a wait checks its route, app-wide: the entry's "Delete" and the plan wizard's close, and any pop, `go`, push, dialog, sheet or message after a wait in `lib/features/` (outside `map/`) and `core/widgets/`, with one helper and a scan beside `late_answer_scan.dart` (v0.5.0 observation 54; added on 2026-12-07) | D44, D48 (accepted, O60) | One story in the sprint that starts sync (Q217 answered yes, O60; the overlays design 9.3). Nobody can reach it today: both waits are local writes of a few milliseconds. Sync brings routes that change with no tap and waits a person can see |
| A layout for a phone turned sideways: the navigation at the side, the status cards and messages beside the center square (added on 2026-12-07) | MAP-1 | Later, only if the owner wants sideways use made good (Q219): a larger story across the app's shell, not the Map tab alone (the overlays design, section 11). Meanwhile S05-30 and S05-31 keep everything whole sideways. Locking the app upright is not recommended: it hides D05-15's cause rather than fixing it |
| Directions to the property in a maps app (O59; added on 2026-12-06) | — | Not planned: the owner chose a button that moves the map only (S05-26) |
| A way back from "Remove this change" on a row with a shape: a question before it, or "Undo" on the list (v0.5.0 observation 69; added on 2026-12-07) | MAP-17 (proposed) | Later, only if the owner's phone check finds it easy to hit by mistake: a small story then, with no stored change (the words are the analyst's; an "Undo" that clears the row's `deleted_at` is a restore, D3, so the architect first). Meanwhile as design 6.1 and 6.11 give it: one tap, no question, no message; the row stays in the database (D3) |
| Three doc comments (v0.5.0 observation 70, with observation 65's second half; added on 2026-12-07): `showFeatureSheet`'s (`feature_sheet.dart`) doesn't name `FeatureSheetPlaces`; `_setVisit`'s (`map_screen.dart`) says "Its callers ask first ([_askBeforeView])", though `_showOpening` calls it after `_openLink`'s question or with no tool running; `ShapeChangeDialog`'s (`place_change_box.dart`) has a 118-character line | — | The next story that changes each file, in v0.5.0 or later, with no criterion of its own; QA's round on that story checks it. The code is right in each |
| A third time zone in CI, or a test rule for dates in CLAUDE.md (v0.5.0 observations 41 and 46; added on 2026-12-06) | — | Not proposed: the owner set CI's two zones and T1 to T4 (O58). "Dates in tests" (under "Build order") and S05-28 meanwhile; if the owner wants more, the main session can propose a T5 |
| Not recommended (review section 8): deleting duplicated tests in bulk; tagging tests; dropping the Central-time run or cutting it to a tagged subset; a draft store for forms (D31); moving the overview's camera logic now; restructuring `map_screen.dart`'s tools into classes before Sprint 5 (if merges start to conflict, split the file by moving code) | — | — |
| Not recommended (design 12): reading the map's past from `changes`; a new feature row per move; one shape per year; today's shape as the truth with past rows beside it; a copy of the whole map per year; fencing a year with rows at its ends; saving a past year's drag without naming the dates; storing an entry's place or any resolved shape; a CHECK tying a placement's date to its shape; building this after sync | — | — |
| Everything in Sprint 4's out of scope table not named above, including the "Later" map rows (the empty start fitting `texasBounds`, saved imagery's small items, the lobe split's bound) | see `sprint-04.md` | As that table says |

## Open questions

Each has the assumption the developer uses until the owner answers.
Numbers start at Q201. None of them changes what is stored; each is
reversible with no data change.

### For the owner: five one-word answers

The architect's recommendation is the assumption in use meanwhile
(design 8, "What is left to answer for Sprint 5"; design 13).

| # | Question | Recommended | Assumption meanwhile, and what changes otherwise |
| --- | --- | --- | --- |
| Q201 to Q203 | The design's questions 11 to 13 (design 8), on a past year's map: **Q201**, when you correct a place that carries on into later years, offer "It moved later" beside "Fix position"? **Q202**, offer "It wasn't there yet" first under "Remove"? **Q203**, when you add something there, assume "On the property since" Jan 1 of that year and "Still there today" on? | **Yes** to all three | As recommended: S05-10 AC2 and AC3 (Q201), S05-14 AC1 and AC2 (Q202), S05-11 AC1 (Q203). If Q201 is no, S05-10 loses AC2 and AC3 and nothing else moves; if Q202 is no, S05-14 AC1 loses its first answer and AC2 goes; if Q203 is answered otherwise, only the form's filled-in values change. **Answered by the owner on 2026-12-05 (O54): yes, as recommended.** |
| Q204 | Accept D40 (design section 7)? A change to where something was starts from the place the map shows, alters only the dates its answer and date say, shows them before saving, never adds a place the user didn't state, and is refused, writing nothing, when the stored dates no longer match the ones shown. | **Accept** | **Not accepted yet; nothing is built on it alone** (`decisions.md`, Q181). S05-9 AC2 and S05-10 AC10 wait for it ("Waits for D40"); everything else, including the boxes and the dates they name (O49, O50), is built meanwhile. If D40 isn't accepted when S05-9 starts, the main session asks the owner. A refusal shows its tool's existing message, not a new one (design 6.10). **Answered by the owner on 2026-12-05 (O54): yes, as recommended.** |
| Q205 | Add the design's requirement text (section 9) at the next re-export: new MAP-15 to MAP-18 (MVP), and the changes to MAP-9, LOG-14, RPT-6, NFR-15 and the data model? | **Yes** | The stories trace to the design's text as proposed ("For the next requirements re-export", below). Wording changes don't change the stories unless they change what is built. **Answered by the owner on 2026-12-05 (O54): yes, as recommended.** |
| Q206 | Use the texts of design 6.1 and 6.11 as written? Any one can change later. | **Yes** | The words in "Texts and labels". Each is one text in the code and its tests; nothing stored depends on any of them. **Answered by the owner on 2026-12-05 (O54): yes, as recommended.** |
| Q212 | Run the architect's design pass for the annual report and CSV export beside Sprint 5, for Sprint 6; census, sync and MAP-7 not in Sprint 5; restoring a deleted feature not in Sprint 5 unless asked? | **Yes** | As the design recommends (section 11). The main session starts the report design pass (`docs/design/reports.md`) once S05-2 is merged. It must be accepted before any report or CSV story is written; design 11 lists what it decides. **Answered by the owner on 2026-12-05 (O54): yes, as recommended.** |

### For the owner: the architect's review of v0.4.0

Added on 2026-12-05 from `docs/design/review-v0.4.0.md` (section 7). The
recommendation is the architect's. None of the four changes what is
stored. Until each is answered, the assumption is what is built today:
no story follows a proposed decision until it is accepted (`decisions.md`,
Q181), so S05-18 to S05-23 aren't started.

| # | Question | Recommended | Assumption meanwhile, and what changes otherwise |
| --- | --- | --- | --- |
| Q213 | Today a drawing in progress, or a "Move", is dropped with no question when another property becomes current (from Home's picker, a reminder, or an entry saved for another property), while a shape edit is asked about even when nothing would be lost. Should every map tool with unsaved work ask before another property becomes current, and none ask when only the tab is left (D43)? | **Yes.** One rule for all tools, and a traced boundary is the most work the app can lose unasked. The other choice is to leave it as built and write Sprint 5's boxes on it | **As built:** S05-20 isn't built; S05-4 AC7 and S05-10 AC9 keep today's behavior (a reminder asks about a shape edit, and a drawing or a "Move" is dropped). If yes, S05-20 runs before S05-10, with the dialog's words in "Texts and labels" (the analyst's proposal, which the owner may change) **Answered by the owner on 2026-12-05 (O55): yes, as recommended.** |
| Q214 | Accept D42, D44 and D45 (a form's one state, the one check after a wait, the refusal type) for v0.5.0, D43 with Q213, D41 as the rule the sync design must confirm, and D46 as the rule for the next camera story? | **Accept.** D42, D44 and D45 change nothing a user sees. D42 also reverses S04-35 AC13: a form's discard that throws would no longer stop the navigation; no form's discard can throw today, so no user can reach that case | **Not accepted:** S05-18 (D44), S05-19 (D42), S05-20 (D43) and S05-21 (D45) aren't built; S05-9 AC2 to AC4 use their "otherwise" branch; S05-17 is built as written. If the owner accepts D42 but keeps S04-35 AC13, S05-19 AC3's alternative applies. D41 and D46 build nothing in this sprint (review L1, L3) **Answered by the owner on 2026-12-05 (O56): yes, as recommended.** |
| Q215 | Build S05-18 to S05-21 before the map-by-year stories that touch the same files? Four small stories, two of them as a "step 0" before S05-1 starts. | **Yes.** Each is cheaper before Sprint 5 adds its boxes than after. If time is short, keep S05-18 and S05-19 and move S05-20 behind S05-10 | **No step 0:** the order before the review. "Build order" gives both fallbacks ("time is short", and "no") **Answered by the owner on 2026-12-05 (O57): yes, as recommended.** |
| Q216 | Change how the tests run (S05-22: parallel jobs, superseded runs canceled, no run for planning-only pushes) and add T1 to T4 to CLAUDE.md? Both time zones still run in full. | **Yes.** A push is checked in about 12 minutes instead of 61, and nothing is deleted | **CI as today**, and T1 to T4 are suggestions only ("Build order"); S05-22 and S05-23 aren't built. If yes, the main session adds T1 to T4 to CLAUDE.md and the agents' definitions; this backlog doesn't edit CLAUDE.md **Answered by the owner on 2026-12-05 (O58): yes, as recommended.** |

### For the owner: the map's overlays on small screens (added on 2026-12-07)

From `docs/design/map-overlays-small-screens.md` (section 10, "For the
owner"); the recommendation is the architect's. None changes what is
stored (its section 3), so each is reversible with no data change. The
main session is asking the owner; all three are open.

| # | Question | Recommended | Assumption meanwhile, and what changes otherwise |
| --- | --- | --- | --- |
| Q217 | Accept D47 and D48 (the design's section 8)? **D47:** the Map tab's body is shared in a fixed order and nothing on it is squeezed: a message takes its height, then a tool bar's buttons (measured by the layout, never by a number), then the bar's text, which scrolls, then the map, whose credit and center square are never covered; what lies over the map is whole or absent. **D48:** D44 holds on every screen and sheet: outside the Map tab, a pop, `go`, push, dialog, sheet or message after a wait checks that its route is still the current one, with a scan, built before the first sync story. | **Yes to both.** D47 is the rule S05-30 and S05-31 build; D48 widens D44 to the whole app before sync | **Answered by the owner on 2026-12-07 (O60): yes to both, as recommended.** D47 and D48 are in `decisions.md`. S05-30 and S05-31 can start. *(Before the answer:)* S05-30 and S05-31 were written to D47 as proposed and waited for this answer before they started (Q181). If D47 is declined, the main session asks the owner how D05-15 and D05-16 are to be fixed and whether v0.5.0 waits, and the analyst rewrites the two stories to that answer. D48 builds nothing in v0.5.0 either way: if accepted, the design's 9.3 becomes one story for the sprint that starts sync ("Out of scope for v0.5.0"); if not, observation 54 stays as built. |
| Q218 | When the map's messages are cut off, the "More" button can sit on top of "Clear" or "Show today", and the first tap then scrolls instead (observation 37). Keep it, or give "More" a strip of its own, which hides 48 dp more of the messages whenever they are cut? | **Keep it for v0.5.0,** and look at it in the phone check of the chip (S05-15 AC4: largest text, offline, a past year shown). The strip is a small later story if it annoys | **Answered by the owner on 2026-12-07 (O60): keep it for v0.5.0, as recommended,** and judge it at the chip's phone check (S05-15 AC4). As built, and S05-31 drops "(as built, observation 37)" from QA's test, which stays. If the owner picks the strip, the test keeps its name until a small story in `map_overlays.dart` builds the strip and deletes it (T3; "Out of scope for v0.5.0"); S05-31 is otherwise unchanged. |
| Q219 | Turning the phone sideways: after S05-30 and S05-31 nothing is cut or overflows sideways, but the map is small there: the bottom navigation bar takes 80 dp of a 360 dp tall screen, so with a tool the map is about 130 dp high, and it is hidden while a long message shows. Do you want sideways use made good (a later story: the navigation at the side, the messages beside the crosshair), or is upright enough? | **Leave it as it is after the fixes,** and plan a sideways layout only if you use the map that way (a truck mount, a tablet) | **Answered by the owner on 2026-12-07 (O60): leave it, as recommended.** No sideways layout ("Out of scope for v0.5.0"). S05-30 and S05-31 keep everything whole sideways either way. A "yes" is a larger story across the app's shell for a later release, not v0.5.0. |

### For the architect (added on 2026-12-06)

From the second triage ("Observations triaged during v0.5.0"). Neither
needs the owner: each is a screen detail or a design text, with nothing
stored behind it.

| Item | Question | Assumption meanwhile |
| --- | --- | --- |
| Observation 37 | Design 11 puts S05-15's "More" chip over the cards, so it can lie over the middle of a whole "Clear" (QA measured two cases at 320 x 568 dp). Which fix: the scroll view's end padded by 48 dp while the chip shows; the chip's target on its 32 dp pill only, with the 48 dp target kept by the column's margin; or another, such as the cards' viewport ending above the chip? | As built: the first tap there scrolls and the second clears. QA's "(as built, observation 37)" test stays. A small story follows the answer. *(Answered by the architect on 2026-12-07, `docs/design/map-overlays-small-screens.md` section 4: no change for v0.5.0. The owner chooses between keeping it and a strip of its own (Q218); S05-31 drops "(as built, observation 37)" unless the owner picks the strip.)* |
| Observation 52 | Design 6.3's table ("What a change may do") offers "Fix position" "Always". Since S05-25 it is offered for a place with a shape this version can read, which every place a view draws has (6.1's "Where it's been" already gives no "Fix position" to a "Removed" row or an unreadable one). Should 6.3 say so? | The code and the stories follow S05-25 AC2; only the design's word differs. *(Answered by the architect on 2026-12-07, `docs/design/map-overlays-small-screens.md` section 7: `map-history.md` 6.3 and 6.1 are corrected, with dated notes; no code or story changes.)* |

### Settled in the design

No answer is needed; each is a screen choice with no stored data behind
it, and design 8 tells the owner what was chosen in case they'd rather
have it another way.

| # | Question | Answer |
| --- | --- | --- |
| Q207 | S05-15 (optional): what shows that the map's status cards scroll when they're cut? | Answered by the design (11, "The form of S05-15's sign"): a "More" chip at the cards' column's bottom edge, not the scrollbar's thumb (S05-15 AC1 to AC3). |
| Q208 | Where is "It's back" offered outside today's map? | Answered by the design (6.1): by 6.3's rule in every view, always in its own box, "Put Feeder 4 back on the map?", never under "Change the 2023 map?" (S05-5 AC5, S05-14 AC5). |
| Q209 | What does an entry's "Location on map" open when the feature wasn't there on the entry's date? | Answered by the design (6.1, "What an entry's link opens"): its latest place with a shape, as today or as a visit to that place's last day, with the line; no "Show". One rule, in S05-12 AC2; S05-7 AC3 points to it. |
| Q210 | Does "Remove"'s "Delete" still lead to today's "Delete Feeder 4?" dialog? | Answered by the design (6.1): the dialog stays (S05-5 AC1 and AC3, S05-14 AC1). This reverses the draft's assumption; the owner can say "one box" to have the draft's way. |
| Q211 | Does the current place's row in "Where it's been" open a date visit? | Answered by the design (6.1, "Where it's been"): no visit; "Show" shows today's map, and "Fix position" from the list asks that one question in every view, so "It moved" isn't offered there (S05-6 AC1, AC4 and AC5). |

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
- Added on 2026-12-05 from QA rounds 28 to 32 (`sprint-04.md`, "Build
  order"): S04-45 AC12 with QA's steps for a wide system font, the first
  switch-on frame and the sideways layout (v0.4.0 observations 115 to
  117); S04-50 and D04-18 in airplane mode, with the owner's view on the
  camera moving by itself, also with a marker's sheet open (observation
  124); S04-35 AC7, the notification channels created at start;
  optionally, S04-48 on a phone whose plan has ended.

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

v0.5.0 ships when S05-1 to S05-14, S05-25 (added on 2026-12-06) and
S05-27 (added on 2026-12-06 by the second triage) are `Done`, with D40
accepted (Q204) or the owner's decision on S05-9 AC2 and S05-10 AC10
recorded. *(Added on 2026-12-07.)* S05-30 and S05-31, from the
architect's design for the map's overlays on small screens, are `Done`
too: the owner accepted D47 on 2026-12-07 (Q217, O60).
*(Added on 2026-12-07.)* The owner approved the release "when ready" on
2026-12-07 (O61): once S05-30 and S05-31 are `Done` with no defect open;
an optional story not `Done` by then moves to the next release.

- **May slip, only by the owner's decision** (design 11): S05-8, then
  S05-6. With S05-8 out, S05-3 AC7 stays in force for the boundary.
  S05-10, S05-11 and S05-14 don't slip.
- **Optional:** S05-15, S05-16, S05-17 and S05-24, and (added on
  2026-12-06) S05-26 ("Show property", O59), S05-28 and S05-29. Any not
  `Done` when the rest is moves to the next release; nothing depends on
  them.
- **The review's stories** (added on 2026-12-05): S05-18, S05-19, S05-20
  and S05-21 join the release conditions only once the owner accepts
  their decisions (Q214) and the order (Q215), and S05-20 also Q213;
  each then ships with the stories built after it. S05-22 and S05-23
  (Q216) change no app code; if accepted, they are `Done` before the
  release like any story.
- **Manual criteria** (S05-4 AC10, S05-10 AC11, S05-15 AC4, and S05-30
  AC7 and S05-31 AC9, added on 2026-12-07) are recorded
  when the owner or QA sends them, as in Sprint 4; they don't hold a
  story's other criteria.
- **Phone checks from the fourth triage** (added on 2026-12-07; QA
  observations 69 and 81): in "Where it's been", how easy "Remove this
  change" is to tap by mistake beside "Change date"; and a property whose
  boundary ended ("No boundary from"), with no point: no "Show property"
  on today's map, and the old outline's on a past year. Neither is a
  criterion and neither holds the release; what the owner finds becomes
  a story for the next release, or nothing ("Out of scope for v0.5.0").
  The layout checks QA named (observation 80, D05-15, D05-16) are S05-30
  AC7 and S05-31 AC9 (updated on 2026-12-07); observation 63 needs none
  (no change). S05-15 AC4's check is also where the owner judges the
  "More" chip over "Clear" (Q218).
- **S05-22's checks on GitHub** (QA observation 11; added on 2026-12-06):
  at the v0.5.0 merge and release the main session records that a push
  to `main` while another `main` run goes on lets both finish, that a
  tag's and the button's runs are never canceled and build the release
  after all six shards, that a docs-only push starts no run while one
  under `docs/design/data/` does, and the test step's `-j 4` (S05-22 AC3,
  AC4, AC6).
- The main session bumps the app version to 0.5.0 in `app/pubspec.yaml`,
  writes `docs/releases/v0.5.0.md`, merges `sprint-05` to `main` and runs
  the release (CLAUDE.md). The release notes tell the owner that every
  year's map starts as today's map, and that moves are recorded from
  v0.5.0 on (design 8, "Things to know").
