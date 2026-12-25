# Choosing and drawing places while setting up a plan

Written by the architect on 2026-12-24, at `sprint-15`'s commit `e3cb45e`
(v0.11.0; schema v8; catalog version 9). Line numbers are that commit's.
It answers O99. **Accepted by the owner on 2026-12-25 (O101), with every
recommendation in 1.2, and all of it in v0.12.0.**

## 1. For the owner

### 1.1 Recommendation

Yes, build it. The Property step gets a boundary row, and every practice
gets "Places": tick places already on the map, or draw a new one without
leaving setup. Everything can be skipped, and Next never waits for a place.
I would change four things in the outline:

- **Places belong to the map, not to the filed plan.** "This plot is for
  warm-season food plots" is kept beside the place. So choosing a place
  never makes a new plan version, and you can do it at any time from the
  Plan screen: with your plan already saved, you would not go through Edit
  plan at all. A pond can serve a water and an erosion practice; one plot
  can serve the warm and the cool season. The price: places chosen during
  an edit you then discard stay chosen, as county and acres do today, and
  the screen says so (Q307).
- **No boundary from a file yet.** Reading KML or GeoJSON is MAP-7, marked
  "Next" and not built. The row offers "Draw boundary" and "Mark where it
  is" (Q309).
- **No sixth wizard step.** The database allows steps 1 to 5, so the
  boundary goes in step 2 and places in step 4.
- **A correction.** The plan reader does not fill "Area or location" today:
  it shows the plan's words beside the field and stores nothing (F5).

The typed "Area or location" stays, as the plan's own words (Q308). The map
offers its acres or count as the target only when the target is empty;
otherwise it shows the difference and changes nothing. One database change
(v9), so nest boxes become v10 and sync v11 (Q310). Size: 3 large, 5 medium
and 3 small stories. The riskiest part, drawing outside the Map tab, is
built first and can ship alone (section 6).

### 1.2 What you decide

| # | Question | Recommendation |
| --- | --- | --- |
| Q307 | Are a practice's places kept with the map (saved at once, changed any time, kept when an edit is discarded), or are they part of each plan version (discarded with an edit, but changing one after work is logged makes a new version with a date and a note)? | With the map. A discarded import still removes its ticks, because its practices are gone; places drawn stay on the map either way. |
| Q308 | Keep the typed text beside the places, as "In the plan's words", and never turn it into a place by itself? | Yes. When it is exactly a place's name, that place is offered with one tap. A place drawn from the practice starts with the text as its name. |
| Q309 | Leave boundary import from a file out of v0.12.0? | Yes. Draw it, walk it with "Add my position", or mark where the property is. MAP-7 adds files later, on the same row. |
| Q310 | Take schema v9 for this, moving nest boxes to v10 and sync to v11? And if it is too much for one sprint, ship drawing during setup first (P1 to P3, no database change) and places for practices next? | Yes to both. Neither v9 nor v10 is built, and nest boxes still wait on Q275 to Q281. |

## 2. The screens

At 320 dp or 2.0x text every row below stacks (label, value, buttons), each
target at least 48 dp high; at normal size they sit as drawn.

**Property step (import and Edit plan), new last row of the property part:**

```
Boundary on the map (optional)
Not drawn yet. Once it is, the map opens on your land.
[ Draw boundary ]   [ Mark where it is ]

Boundary on the map
Drawn · 212.4 acres. Change it on the Map tab.
Total acres says 215. The boundary measures 212.4.   [ Use 212.4 ]
```

**Drawing (new screen; the Map tab's own bar). Finish opens the map's form
with the type and name filled in; Save returns with the place ticked:**

```
←  Draw a food plot
┌──────────────────────────────────────────────┐
│ the map, the boundary dashed, other places,  │
│ a cross at the center                        │
└──────────────────────────────────────────────┘
No signal. Walk it with "Add my position", or draw it later.   (until a point is drawn)
Tap the map to add points.                  1.8 acres
[ Points ] [ Rectangle ] [ Circle ]
[ Undo ] [ Add my position ] [ Add point ]
[ Cancel ]                                [ Finish ]
```

**Practices step:**

```
Places are optional. Add them now, or later from the Plan screen.

Supplemental food
Warm-season food plots
8 acres · Apr–Jun · Once
Places   North plot, Creek plot · 6.5 of the plan's 8 acres      ›
Feeders and mineral supplements
6 feeders · Year-round
Places   None chosen. 6 feeders are on the map.     [ Use all 6 ]
Supplemental shelter
Nest box setup and cleaning
12 boxes · Jan–Feb
Places   None on the map yet                                     ›
```

**Choose places (new; from the step, the editor and the Plan screen):**

```
←  Choose places
For Warm-season food plots                  [ All ] [ None ]
☑ North plot     Food plot · 4.5 acres
☑ Creek plot     Food plot · 2.0 acres
☐ South plot     Food plot · 1.5 acres
+ Draw a food plot     (boxes, feeders: + Place one on the map,
                        + Add one where I'm standing)
Other places  ⌄        (a pasture, a pond: anything on the map)
6.5 acres chosen. Your plan says 8 acres.
A place you draw or add here stays on the map.        [ Done ]
```

**Practice editor: "Area or location" becomes a section:**

```
Where
Places on the map      2 chosen · 6.5 acres                      ›
                       North plot, Creek plot
In the plan's words    [ North pasture                         ]
                       "North pasture" is on your map.  [ Choose it ]
Target amount [ 8 ] acres
Your plan says 8 acres. The places you chose measure 6.5 acres.
(with no target)       [ Use the map: 6.5 acres ]
```

**Review, the Plan screen, Home and Pick a practice** show one line under a
practice: the places' names ("North plot and 2 more"), else the plan's
words. On the Plan screen the line opens Choose places, with no Edit plan.

**Log work's list:**

```
Choose food plots                           [ All ] [ None ]
For this practice
☑ North plot      4.5 acres
☑ Creek plot      2.0 acres · worked Apr 12 · counts once this year
Other food plots  ⌄
+ Draw a food plot
```

**The Map tab's form: "Practice" (one) becomes "Used for" (several):**

```
Activity     Supplemental food       (its color on the map)
Used for     Warm-season food plots, Cool-season food plots      ›
```

**Leaving Edit plan.** "Discard your plan changes?" adds "Places you chose
are kept." With only places changed, "Discard this edit?" says the same.

## 3. Findings, ranked by the cost of fixing them later

| # | Finding | Recommended | Cost now | Cost later |
| --- | --- | --- | --- | --- |
| F1 | A place names one practice: `map_features.practice_key` (`map_features.dart:48`). "Where" for the warm and the cool season plot, or a pond under two activities, can't be said | A link row per place and practice (4.1), before anything new reads the column | One table, one upgrade, seven files that read the column | After sync the column is a wire format (D6): both shapes are read forever |
| F2 | If a practice's places were plan content, as its text is (`plan_edit_rules.dart:341`), adding a plot after work is logged would need a new version with a date and a note (PLN-7; `hasWorkLogged`, `plan_repository.dart:337`), and the Map tab's form would change a saved plan behind an open draft | Places are map data (4.1) | A decision | Moving rows between versions, and plan versions made for map edits |
| F3 | Drawing's rules are pure (`core/domain/map/drawing.dart`), but its screen code is inside `_PropertyMapState` (`map_screen.dart:855-1005`, a 3,012-line file). Import may not import it (D10; `layers_test.dart:379`) | A drawing screen in `features/map`, reached by route (4.4). No file moves | L | The same, or a risky move out of the Map screen |
| F4 | `plan_versions.import_step` has `CHECK` 1 to 5 (`plan_versions.dart:53-54`) | No new step: step 2 and step 4 | Nothing | A table rebuild for a sixth step |
| F5 | The brief says the reader fills `planned_practices.location`. Only the editor writes it (`practice_editor_screen.dart:307`); "Use these" adds a practice without one (`plan_reading_screen.dart:386-397`). The plan's words are shown and never stored (D95) | Keep it so. If the owner wants a "Location:" answer saved as the plan's words, it is one small reader story, under D96 | Nothing | Nothing |
| F6 | Step 2 holds Total acres in memory and saves it on Next (`property_step.dart:83-85`); the Map tab's boundary save offers to write total acres itself (`map_screen.dart:1007-1012`). Used from the step, Next would overwrite it | The drawing screen hands back the acres and writes none; the step shows the difference | In P3 | A lost number |

## 4. The design

### 4.1 Storage: one link row, kept with the map

A new shared table at schema v9, `feature_practices` (a permanent name,
D6): the common columns, `property_id`, `map_feature_id`, `practice_key`.
Its id is `derivedId(['feature_practices', featureId, practiceKey])`, as
`entry_features` does (D19; `entry_feature_repository.dart:23`). It has
indexes on property and feature, no UNIQUE, and no CHECK across columns
(D8). Unticking soft-deletes the row; ticking again restores it.

| Case | What happens |
| --- | --- |
| A place serving several practices | One row each, across activities too. The place keeps its own `activity` for its color (MAP-13). The rule "a practice needs an activity" (`map_features.dart:55`; `map_feature_repository.dart:520`) has nothing left to check |
| Plan versions | The key is the practice's stable key (PLN-8; `planned_practices.dart:19`), so one link serves every version that has the practice. Nothing is copied when a version is made (`startEdit`, `plan_repository.dart:247`) |
| A new practice | It has no key until its first Save (`addPractice`, `:735`). The editor holds the ticks; one service call writes the practice and its links in one transaction |
| Edit drafts | A draft has no links of its own. Ticks are written on the editor's Save, or on Done from the list, and are live for the saved plan at once. `editDraftUnchanged` doesn't read them, so places alone never make a version |
| A discarded edit | Kept: places drawn (D92), the boundary, and ticks on practices the saved plan has, as property details are (`plan_labels.dart:105-108`). Removed: links to a practice only the draft had |
| A discarded import, a practice deleted from a draft, an edit saved in place without a practice | One repository function soft-deletes the property's links whose key no live `planned_practices` row has. It runs inside those transactions (`discardDraft` `:885`, `discardEdit` `:599`, `_saveInPlace` `:498`, `deletePractice` `:800`). Places stay on the map |
| A practice dropped by a new version | The link stays; the older version still has the practice. The map shows it as not in this year's plan, as today (`feature_details.dart:153`) |
| Today's `practice_key` | The v9 upgrade writes one link for every feature that has one, deleted features included, with the derived id, as v5 made first placements (`database.dart:424`). After that the column is neither read nor written; its name and old values stay (D6). Readers to change: `map_feature.dart:160`, `picked_places.dart:128`, `feature_details.dart:153` and `:173`, `map_views.dart:73`, `feature_sheet.dart:346` and `:891`, `feature_form_screen.dart:419` and `:475`, `map_feature_repository.dart` |
| History by date | A link has no dates. Where a place was is its own timeline (D37); what was worked where is the entry's links (D90). "Plot A was for this practice in 2025 but not in 2026" is not kept: unticking it changes 2025's "used for", though 2025's entries still name the plot. I judge a dated link not worth its cost |
| Backup and restore | A backup is the whole database (`vacuumInto`), so the table is in it. A v8 backup restored into v9 goes through the same upgrade; an older app refuses a newer backup as today (`backup_service.dart:308`). The story tests both |
| Sync | The simplest kind of row: no order, no number, no rule across rows. Two phones that tick the same pair make one row. Drafts can collide in sync (`sync.md`, "of two live drafts"); links stay out of that. The clean-up above joins sync's repairs after a merge (its proposed D72) |

**Not recommended: links per plan version,** copied into each draft as
`plan_documents` is (`plan_documents.dart:18-27`). A discard would then undo
ticks exactly and each version would keep its own list, but a map change
would become a plan change (F2), the Map tab's form would have to write to
the saved version and to any open draft, and four places would need copy
code. Choose it only if Q307 is answered the other way.

**As built (QA round 1, D15-1 to D15-4).** What the places measure is always
`placesAmount`, the amount work at them logs, so "Use the map" is met by that
work: plots that read 4.5 and 2.0 acres may be 6.49 together. A place no longer
there today isn't named or counted for a practice, and stays chosen. The
practice's name is in Choose places' list, where it is never cut off.

**As built (S15-4).** v9 also rebuilds `map_features` without its CHECK "a
practice needs an activity": the retired column keeps its value, so an upgraded
place could never have taken "No activity". The clean-up also runs when an
activity is unticked in the wizard (`deletePracticesUnder`).

**Schema order.** v9 is this table; nest boxes' facts about a place
(`map-work.md` W3) become v10 and sync v11. Neither design needs its number.

### 4.2 The setup flow

- **Boundary, step 2.** Three states: none, drawn, and drawn with a
  difference from Total acres (F6: advice with "Use 212.4", never written
  unasked). "Mark where it is" is the screen that exists
  (`AppRoutes.placeOnMap`). A boundary is changed on the Map tab only.
- **Places, step 4.** Each practice has a "Places" row that opens Choose
  places directly; the editor need not be opened. Twenty practices with
  places already drawn take one or two taps each: "Use all 6" where the
  practice's first type has places and none is chosen, or the row, "All",
  "Done". Nothing is ever ticked unasked (D88).
- **What is offered.** The practice's catalog types first (D89; 46 of 51
  practices have them), then every other place under "Other places". The
  other five, and practices in the plan's own words, list every place.
- **Adding from the list.** Areas and lines: the drawing screen (4.4).
  Counted things: the routes that exist (`add_place_button.dart:81-97`).
- **No signal.** The map shows saved imagery or plain ground, with the
  mock-up's line. "Add my position" and choosing places need no signal.
- **No boundary.** Nothing depends on it. The map opens where the Map tab
  does: the places, else the property's point, else Texas
  (`property_crosshair.dart:41-45`); hence "Mark where it is" in step 2.
- **Skipping.** Next is never disabled by this, and a practice with no
  place is not advice in the wizard.

### 4.3 The typed text

`planned_practices.location` keeps its name, its meaning and its place in a
plan version (it is the plan's statement, so it is still compared at
`plan_edit_rules.dart:341`). Its label becomes "In the plan's words". It is
never parsed into places. Two helps, both asked for by a tap: when the text
equals a place's name (case and spaces aside), "Choose it"; and a place
drawn from this practice starts with the text as its name when it is 100
characters or less (`maxFeatureNameLength`). One pure function gives the
line shown under a practice everywhere: place names, else the text.

### 4.4 Where the drawing code lives

It stays where it is. `Drawing` and its rules are already in
`core/domain/map/drawing.dart`; `DrawingBar` and `drawing_scene.dart` stay
in `features/map/drawing/`. The new part is one screen in `features/map`,
reached by a route in `AppRoutes`, as `place_point_screen.dart` serves Log
work today (S12-3). It takes the property, what to draw (area, line or
boundary), a type and a name, and gives back what the feature form gives
(`NewFeatureSaved`), or the boundary's acres. Choose places is a second
such screen; it gives back the ticked ids and its caller writes them.
Import, plan and log reach both by route, so D10 holds with no exception,
and the Map tab's own drawing is not touched. The glue the new screen
repeats (about 150 lines: add, undo, tool, position, finish) goes in a
small controller in `features/map/drawing/`, which the Map screen adopts
only when a story rewrites that part.

### 4.5 What changes elsewhere

| Where | Change |
| --- | --- |
| Log work | A practice with linked places lists them first as "For this practice"; "All" and "12 of 14" mean that group; the rest of its types follow under "Other food plots". A practice with no catalog types, or in the plan's own words, gets a where-only row once it has linked places. "Draw it on the Map tab" (`picked_places.dart:236`) becomes "Draw a food plot". Amounts and counting once are unchanged (D90, D91) |
| The Map tab's form and sheet | "Used for": this year's practices with checkboxes, those that pick this type first; others marked as today. "Log work here" opens the form when exactly one of them is in this year's plan, else Pick a practice |
| Home, Pick a practice, Plan screen, Review | The one line of 4.3. Targets, progress and Done are the plan's, unchanged. The difference between the map and the target shows in the wizard and on the Plan screen only |
| PWD-888 | No change. Its lines read the year's work and the year's map (`map-work.md` 4.4); none reads what a place is for |
| The report's map key | A place's row names what it is used for, so a place with no work reads "For warm-season food plots · no work logged in 2026" |

## 5. Decisions to record

| # | Decision | Consequences |
| --- | --- | --- |
| D102 | What a place is used for is a link row, `feature_practices`, from the place to a practice's stable key, with a derived id. It is map data: no plan version or draft owns it, and changing it never makes a version. `map_features.practice_key` is copied at v9 and retired. (F1, F2; D6, D8, D19, PLN-8) | A place serves several practices. Places are chosen at any time. A link has no history by date |
| D103 | Setup writes to the map at once. A drawn place or boundary outlives any discard (D92). Ticks are written on the practice's Save or the list's Done. Links whose practice no live plan row has are removed in the transaction that ended the practice. Every screen that can be discarded says what is kept | A discard never leaves a link to nothing, and never removes a place |
| D104 | The typed location is the plan's words: stored and versioned as today, shown as "In the plan's words", never turned into places unasked. (D88, D95, D96) | The plan's statement and the map never overwrite each other |
| D105 | The map suggests and the plan's number wins. One pure function measures a practice's places as D89 says. An empty target or Total acres gets a one-tap offer; a difference is advice; nothing blocks; progress is unchanged. (NFR-15, O18, D91) | No number changes without a tap |
| D106 | Map tools used outside the Map tab are screens in `features/map` reached by route, giving back a result. Setup has no step of its own for places. (F3, F4; D10) | No layer exception and no move out of the Map screen |
| D107 | Schema v9 is `feature_practices`; nest boxes' place facts are v10; sync is v11 | `nest-boxes.md`, `map-work.md` and `sync.md` read one number higher |

## 6. Stories

For v0.12.0's sprint, in this order. The analyst numbers them. Sizes: S, M, L.

| Story | Size | Acceptance, in outline |
| --- | --- | --- |
| P1 Draw outside the Map tab | L | [widget] At 320 by 568 dp and at 2.0x text: three taps, Finish, the form with type and name filled, Save, and the caller gets the place. Undo, tools, Cancel with "Discard this drawing?", and system back. [widget] No signal: the line shows and "Add my position" adds a point. [manual] On the owner's phone with airplane mode on |
| P2 Log work draws an area or a line | S | [widget] "Draw a food plot" from the list; back ticked; kept after a discarded entry, and the form says so |
| P3 The boundary in step 2 | M | [widget] The three states, in import and Edit plan; "Mark where it is". [unit] The drawing screen writes no total acres; "Use 212.4" fills the field and Next saves it. [widget] Next with no boundary |
| P4 `feature_practices` (schema v9) | L | [unit] The upgrade: one link per feature with a practice, deleted ones too; none otherwise; drift's schema test. [unit] Tick, untick, tick again is one row. [unit] The clean-up in its four transactions; a discarded edit keeps links of saved practices. [unit] A v8 backup restored. [unit] A scan: nothing in `lib/` reads `practice_key` of a feature |
| P5 "Used for" on the Map tab | M | [widget] Several practices, across activities; the sheet's line; "Log work here" with one, several and none |
| P6 Choose places | M | [widget] Types first, "Other places", "All", "None", add and draw, the difference line; at 320 dp and 2.0x text. It writes nothing itself |
| P7 Places in the wizard | L | [widget] The row in step 4, "Use all 6", the editor's section, a new practice's ticks saved with it, Review's line. [widget] Both discard dialogs' new words. [unit] An edit with only places changed is "unchanged" |
| P8 The map suggests the target | M | [unit] The pure function for count, acres and miles, a unit that isn't the measure's, and a place that can't be measured. [widget] The offer with no target; the advice with a difference; never a block |
| P9 Places from the Plan screen | S | [widget] The line opens Choose places with no draft; saved on Done |
| P10 Log work offers the practice's places first | M | [unit] `placeGroups` with links. [widget] "For this practice", "All", the own-words row. [unit] Amounts as v0.11.0 for a database with no link |
| P11 The line under a practice, and the report's key | S | [unit] The one function, on Home, Pick a practice and the summary; the key's "For" words |

**If it is too big for one sprint:** P1 to P3 ship alone as v0.12.0 with no
database change (the boundary during setup, and drawing from Log work), and
P4 to P11 follow. The other cut, places first and drawing later, gives
"Where" sooner but leaves the risk for last.

**The riskiest part is P1:** the first time the map's drawing runs outside
the Map screen, with gestures, a bar that must fit 320 dp, a position that
arrives late, and a result passed back through three screens. Prove it
first and alone, on the Log work list that already has tests for the same
chain with a point, and on the owner's phone with no signal. If it goes
badly, P4 to P11 still deliver choosing places already drawn.

## 7. What was checked, and what wasn't

- Read: `map-work.md`, the decisions in the brief, the tables, the plan
  repository and import service, `features/import/`, Log work's place
  files and the map's drawing. By script: the catalog's 46 of 51.
- Not run: `flutter analyze`, `flutter test`. No code changed.
- Believed, not proved: that `MapSurface` with a sketch behaves in a new
  screen as in the Map screen (P1 proves it); that a restored v8 backup
  runs the v9 upgrade (P4 tests it).
- Not designed here: editing a shape from setup, a boundary file (MAP-7),
  a small map inside Choose places, and dated links.
