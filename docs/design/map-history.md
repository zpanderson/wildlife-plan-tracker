# Map history design: changes to the map by year

Written by the architect on 2026-12-04, at `sprint-04` commit `1e1ff3a`.
**Revised on 2026-12-05, at `sprint-04` commit `7ebf2bd`** (schema v4;
v0.3.1 released, v0.4.0's last story, S04-35, being built), for the
owner's answers of that day (O49, O50) and for the code v0.4.0 has added
to the map since. **Revised again on 2026-12-05, at `sprint-04` commit
`d829025`** (S04-35 merged), for what the analyst found while drafting
`docs/backlog/sprint-05.md` ([section 13](#13-answers-to-the-sprint-5-drafts-questions-2026-12-05)).
QA round 31 was merged while this was written (`d83d44e`): S04-50 is
`Done`, and S04-35 failed on D04-19, a minor defect. `app/lib` is the
same at `d83d44e` as at `d829025`.

**Corrected on 2026-12-07, at `sprint-05` commit `70cda13`,** in three
places, for QA's observations 52 and 53 of Sprint 5: when "Fix position"
is offered (6.1 and 6.3), and the lines for an answer that isn't offered
(6.11). Each carries a note with that date. They bring the text in line
with what S05-25, S05-10 AC12 and S05-5 AC10 built; no code, story or
stored value changes
([map-overlays-small-screens.md](map-overlays-small-screens.md), section
7).

Line numbers are commit `d829025`'s, checked again one by one after
S04-35 merged. S04-35 formatted 41 files and moved `document_files.dart`
and the location service's provider into `core/data/`; this design
quotes no line of either. 38 references moved, by 1 to 30 lines, and no
symbol was renamed. Every reference names what to search for, and
section 13 (finding 9) lists the ones that moved. D04-19's fix, when it
is made, is in the Log work form, so the two references into
`entry_form_screen.dart` and the two into `form_guards.dart` may move
again.

The owner asked: "How can we handle changes to the map by year? I've had to
move things around in different years for sure." This designs how the app
keeps where things were, so that a feeder moved in 2024 shows in its old
place on the 2023 map, a 2023 entry for it still points to where it stood
then, and the 2023 report shows the 2023 map. It builds on the
[map design](map.md), the [foundations review](foundations-review.md) and
[D1 to D39](decisions.md).

**What this revision changes:**

- **A past year's map can be changed** (O50; 6.1, 5.1, S05-10, S05-11).
  The first version said a past year was only for looking.
- **Section 8's questions are marked answered,** and three new ones are
  listed, each with a recommendation in use until the owner answers.
- **D35 to D38 are checked against the new flow.** They hold as accepted.
  One new decision, D40, is proposed (section 7).
- **A correction to the first version:** an entry's "Location on map" must
  show the map on the entry's date, not the entry's year (H9, 6.4,
  S05-12).
- **What v0.4.0's code asks of the new screens** (6.10), and every file
  and line reference checked again.
- **The stories are updated,** four are added (S05-9 to S05-12), and
  section 11, "Sprint 5 at a glance", is new.

**What the second revision of 2026-12-05 changes** (each change carries a
note with that date; section 13 lists them against the analyst's
questions and findings):

- **What an entry's link opens is one rule, in one story** (6.1 "On a
  date", S05-12), including a feature that wasn't there on the entry's
  date. It also corrects a slip: the link is compared with the view the
  map would show, which is a year's map when a year is chosen, not
  always today's.
- **"It's back" has its own box in every view** (6.1, 6.3). It is not one
  of the answers under "Change the 2023 map?", because it rarely changes
  the year shown.
- **"Where it's been" is spelled out** (6.1): what each kind of row
  offers, and that "Fix position" from the list always asks that one
  question.
- **"Delete" keeps today's "Delete Feeder 4?" dialog** behind the new
  "Remove" box (6.1).
- **The texts the earlier versions left out are written** (6.11), and a
  refused write shows the tool's existing message, not a new one (6.10).
- **The filter's new key is named** (`onlyWithWork`), and the criterion
  on older builds is one a test can check (6.3, S05-2).
- **Section 11** uses the backlog's story numbers (S05-13 and S05-14 are
  the analyst's splits), lists every dependency, and says where S04-50
  stands, what form S05-15's sign takes, and what the report and CSV
  design pass must decide.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [What is sound and should stay](#3-what-is-sound-and-should-stay)
4. [Findings, ranked by the cost of fixing them later](#4-findings-ranked-by-the-cost-of-fixing-them-later)
5. [Options](#5-options)
6. [The design](#6-the-design)
7. [Architecture decisions](#7-architecture-decisions)
8. [For the owner](#8-for-the-owner)
9. [Proposed requirement text](#9-proposed-requirement-text)
10. [Proposed stories](#10-proposed-stories)
11. [Sprint 5 at a glance](#11-sprint-5-at-a-glance)
12. [Left for later, and not recommended](#12-left-for-later-and-not-recommended)
13. [Answers to the Sprint 5 draft's questions (2026-12-05)](#13-answers-to-the-sprint-5-drafts-questions-2026-12-05)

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

**The owner's answer on past years (O50) needs no change to that storage.**
Fixing a past year's map is a new set of questions asked on the screen,
answered by the same rows. D35 to D38 hold as accepted. What O50 does add
is a rule that must be the same everywhere, so it is proposed as a
decision (D40): a change made on the map starts from the place the map is
showing, the confirmation names the dates it changes, and the write is
refused if those dates are no longer what is stored.

Four things would be expensive to get wrong:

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
4. **What a change made on a past year's map reaches** (new, O50). After
   the upgrade every feature has one place, "from the beginning until
   today". Dragging it on the 2023 map could mean "the pin was always
   wrong" or "it stood here then, and moved later". The first changes
   today's map; the second must not. If the app guessed, a fix made while
   looking at 2023 would silently move a feeder in every other year, and
   after sync on every phone.

It belongs in **v0.5.0**, as that sprint's one schema change (schema v5),
ahead of the sync design pass and of any report story that draws a map
(accepted, O49).

## 2. What was checked

- Read: `CLAUDE.md`, `docs/requirements.md` (MAP-1 to MAP-13, LOG-8, LOG-14,
  PLN-7 to PLN-9, PHO-1, PHO-2, PHO-8, CEN-3, RPT-1 to RPT-6, SYN-4, SYN-10,
  SYN-12, USR-4, NFR-15, the data model, "Mid-year changes"), `docs/design/`
  (D1 to D39, O1 to O52, map design M1 to M11 and its section 7), and
  `docs/backlog/sprint-04.md` (S04-31, S04-33 to S04-35, S04-38, S04-43,
  S04-47, D04-13, D04-14, D04-17, the out of scope table, "Planned so
  far").
- The schema at v4 (`core/data/tables/`, `core/data/database.dart`,
  `write/table_registry.dart`) and everything that reads a feature's shape
  or the boundary, found by searching `lib/` for the repositories' and the
  rules' callers: the map (`features/map/map_data.dart`, `map_screen.dart`,
  `feature_sheet.dart`, `feature_form_screen.dart`, `move_point.dart`,
  `filters_sheet.dart`, `boundary_sheet.dart`), the filter and the scene
  (`core/domain/map/map_filter.dart`, `core/map/map_scene.dart`), entries
  (`features/log/entry_providers.dart`, `entry_screen.dart`,
  `entry_form_screen.dart`, `map_location_picker.dart`,
  `logged_site_line.dart`), photos (`core/domain/photos/photo_location.dart`,
  `core/data/photo_providers.dart`, `features/photos/photo_viewer_screen.dart`),
  the property's point (`core/domain/map/inner_point.dart`,
  `core/domain/map/overview.dart`, `features/map/overview_data.dart`,
  `features/properties/map_point_row.dart`, `place_on_map_screen.dart`),
  saved imagery, and the backup (`core/domain/backup.dart`,
  `core/data/backup_service.dart`).
- **For this revision:** the map's code as v0.4.0 leaves it, read whole:
  `map_screen.dart` (1,856 lines), `feature_sheet.dart`,
  `boundary_sheet.dart`, `map_data.dart`, `filters_sheet.dart`,
  `feature_form_screen.dart`'s save, `core/app/form_guards.dart`,
  `core/app/notifications.dart`, `core/domain/write_refusal.dart`,
  `core/widgets/sheet_messenger.dart`, `saving_notice.dart` and
  `discard_guard.dart`. 6.10 lists what the new screens must follow.
- **A throwaway check of the rules of 6.3,** outside the repository: a
  short Dart script made 137,317 random histories of 1 to 5 places and a
  random past year, and applied each change of 6.1 to the place that
  year's map shows. Every time, only the dates the confirmation would
  name changed (checked day by day), and the year's map showed the
  result. It also confirmed that the place a year's map shows either
  runs past the end of that year or is followed by "not there". It
  covered one phone's histories (no two places with one date).
- **For the second revision of 2026-12-05:**
  - `docs/backlog/sprint-05.md` whole (the draft at `d829025`), with its
    "Texts and labels" table and Q201 to Q212, and the two "Texts and
    labels" tables of `sprint-04.md` for the app's wording.
  - Every file and line reference in this document, against `d829025`,
    by searching each file for the symbol named. Every file the draft's
    stories name exists at that commit.
  - The code the findings turn on: the delete dialog (`_delete`,
    `feature_sheet.dart:365`; `deleteFeatureMessage`,
    `feature_details.dart:216`; `deletedWithText`,
    `core/domain/photos/photo_messages.dart:157`), what a route's feature
    opens (`_focusOnce`, `map_screen.dart:347`), the filter's stored text
    (`MapFilter.fromJson` and `toJson`, `map_filter.dart:30`, `:77`;
    `MapFilterStore`, `core/data/map_filter_store.dart`), the status
    cards' column (`_CardsColumn` and `_Scrolling`,
    `features/map/map_overlays.dart:302`, `:411`), and the messages a
    failed write shows today.
  - **A throwaway measurement for S05-15's sign,** outside the
    repository: a test that built the app's two themes (`lightTheme`,
    `darkTheme`, `app.dart:65`) and worked out contrast ratios for a
    scrollbar's thumb and for a small "More" chip. Section 11 has the
    numbers.
  - Still design only: no app code, test or backlog file was changed,
    and `flutter analyze` and the app's tests were not run.
- **Not checked, and how to check it:**
  - *How drift's `make-migrations` step reads for two new tables with a row
    copy.* `_from2To3` and `_ownersAndAccountsFromLists`
    (`database.dart:320`, `:408`) already do both, so it is the same
    pattern; the developer's schema tests prove it.
  - *How the two answers in "Move Feeder 4 here?" feel in gloves, and how
    the past-year box reads on a small phone at large text.* Manual
    checks in S05-4 and S05-10.
  - *Whether the owner's past moves are few enough to enter one by one.*
    Answered: yes (O49, question 8).
  - *The labels of the new answers* ("It moved later", "It wasn't there
    yet"). They are proposals; the analyst and the owner settle the
    words, and nothing stored depends on them.
  - No app code was changed and `flutter test` was not run; this is
    design only.

## 3. What is sound and should stay

- **An entry's link to a feature has no place of its own**
  (`tables/entry_features.dart`, D19). The place comes from the feature, so
  "where it stood on the entry's date" needs nothing stored on the link,
  and no link is ever re-pointed.
- **A shape is one merge field in one written form** (D15). History rows
  keep that.
- **The scene builder takes features and draws them** (`buildMapScene`,
  `core/map/map_scene.dart:549`; D21). It doesn't need to know about time:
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
- **v0.4.0's habits for a map tool** (new in this revision; 6.10): a
  write's answer is used only while the same property and tool are still
  current (`_isCurrent`, `map_screen.dart:576`), a refused write says so
  and the tool goes on (`isWriteRefusal`, `core/domain/write_refusal.dart:10`),
  a sheet's failure shows over the sheet (`SheetMessenger`), and an edit
  with a change is known to the form registry (D31). The new questions
  are asked inside those habits, not beside them.

## 4. Findings, ranked by the cost of fixing them later

| # | Finding | Cost of changing it later |
| --- | --- | --- |
| H1 | A feature has one shape, and a move replaces it for every year | After sync: a permanent translation between app versions (D6). And every month before it adds real moves saved as overwrites, to be put back by hand |
| H2 | "Delete" is the only way to take a feature off the map, and it takes it off every year | Features deleted because they were taken down can't be told from mistakes afterward |
| H3 | "Logged on site" is judged against today's boundary, and the boundary has one shape | As H1 for `properties.boundary`; and evidence in a rebuilt report changes when land is sold |
| H8 | *(New, O50.)* A change made on a past year's map has no rule for which dates it reaches | After sync, a fix made on one phone while looking at 2023 changes every phone's map of other years, with nothing to show which ones. Cheap now: one pure rule and one check in the write (D40) |
| H9 | *(New; a flaw in this design's first version.)* It opened an entry's "Location on map" on the entry's year, which shows where a feature last stood that year, not where it stood on the entry's date | Low if fixed before S05-7 is built: one more kind of view (a date). After, the entry screen and the map disagree for every feature moved within a year |
| H4 | The year filter chooses which features show, never where they are drawn | Low: pure functions over nothing stored, once H1 is fixed |
| H5 | A photo with no position of its own takes its feature's shape as it is today | Low: the same |
| H10 | *(New.)* The map's tools take "the feature" and "today" for granted in about a dozen places, each with its own guard from v0.4.0 | Low if the new questions are built inside those guards (6.10). Each one missed is a defect of the kind D04-13, D04-14 and D04-17 were |
| H11 | *(New.)* The map's "Year" list offers the years the plan covers, so a year before the plan starts can't be shown | Low, and no change is recommended: "Where it's been" takes any date |
| H6 | The only earlier shapes are in `changes`, dated by when they were typed | None, as long as nothing is built to read history from there |
| H7 | A property's acres, owners and accounts have one value for every year | Not part of this design; for the report design pass |

**H1.** `map_features.geometry` (`tables/map_features.dart:27`) is the
shape. "Move" and "Edit shape" write it through `setGeometry`
(`repositories/map_feature_repository.dart:192`; called by `_confirmMove`
at `features/map/map_screen.dart:911` and by `_saveEdit` at `:771`). The
map (`mapFeaturesProvider`, `map_data.dart:19`), the entry form's picker
(`entry_providers.dart:76`), an entry's linked features and the photo
rules all read that one column, so all of them show today's place for
every date.

**H2.** `FeatureService.softDelete` (`core/data/feature_service.dart:26`)
is what "Delete" calls, with the message "It will be removed from the map."
(`core/domain/map/feature_details.dart:217`). The map reads live rows only
(`map_feature_repository.dart:221` to `236`), and an entry then names it
"Feeder 4 (deleted)".

**H3.** `LoggedSiteStatus` is "worked out from today's boundary each time
it is shown" (`core/domain/map/logged_site.dart:9`; Q75), and so is a
photo's fallback (`photo_location.dart:86`). The boundary is one column
(`tables/properties.dart:64`), replaced by `setBoundary`
(`property_repository.dart:490`). If a pasture is sold and the boundary
redrawn, every earlier entry logged in that pasture turns from "Logged on
site" to outside.

**H8.** O50 lets "Move", "Edit shape" and "Add" act while an earlier
year's map shows. A year's map shows, for each feature, one place: the
last it had that year (6.3). That place usually covers more than the
year: after the upgrade it covers every year (6.7). So "save the drag"
has no single meaning. 5.1 weighs the answers; 6.1 is the flow.

**H9.** The first version's 6.4 said the entry's link "carries the
entry's start date" and then "the Map tab shows that year for this
visit". For a feeder moved on Jun 14, an entry of Feb 3 would open the
year's map and show the feeder at its June place, against D37 ("an
entry's place" is the place on its date). The pure rule for a date
already exists; the screen needs a view for a date (6.1, S05-12).

**H4.** `MapFilter.hidesByYear` and `visibleFeatures`
(`core/domain/map/map_filter.dart:174`, `:227`) keep or drop a feature by
the years of its entries. The scene then draws `feature.geometry`
(`map_scene.dart:568`).

**H5.** `photoLocation` reads `feature.geometry`
(`photo_location.dart:128`), fed by `watchFeature`
(`core/data/photo_providers.dart:73`), in the entry's photos and in the
photo viewer (`features/photos/photo_viewer_screen.dart:126`).

**H10.** See 6.10 for the list.

**H11.** The filter sheet's year chips come from `selectableYearsProvider`
(`core/app/year_providers.dart:81`; `selectableYears`,
`core/domain/plan_rules.dart:166`): the current year back to the plan's
first year, and only the current year with no plan. Entries and reports
use the same years (the entry form's date picker starts at Jan 1 of the
oldest one, `entry_form_screen.dart:582`), so no entry or report can
need an earlier map. A place from before the plan (a feeder put in years
earlier) is entered in "Where it's been", which takes any date. Offering
earlier years on the map would add a list to design for no reader.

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

**E is recommended,** and accepted (D35, O49). Its one real cost, the
column's change of role, is free before sync and expensive after (H1).
The rest of this document is E.

### 5.1 What a "Move" on a past year's map changes

New in this revision (H8). The place the 2023 map shows for Feeder 4 is
one row, with a first day and a last day that are usually outside 2023.

| | Option | For | Against |
| --- | --- | --- | --- |
| P1 | **Always fix that row's shape.** The confirmation names its dates. | One rule; one write; a row is one physical spot | After the upgrade every row runs "from the beginning until today", so the box would nearly always read "this changes every year, today's map included". The owner's case (it stood by the creek in 2023 and is by the barn now) would dead-end: cancel, and find "Where it's been" |
| P2 | **Change 2023 only:** a new row from Jan 1, 2023 and another from Jan 1, 2024 that puts the old shape back. | It can never reach another year | It invents two moves nobody stated. The 2022 map still shows the barn, so the user drags again on each earlier year, and the history fills with a row per year: option C by the back door. A feeder moved in June 2023 has no clean "2023 only" |
| P3 | **Two answers, each naming its dates:** "Fix position" (the row's shape, P1), and, when the row runs past the year shown, "It moved later" (it stood here until a date the user gives; from that date nothing changes). | Each answer is one true fact. The second is the back-fill the owner asked about, and it is the same write as "Add an earlier place". It mirrors today's "It moved" or "Fix position", which the owner accepted (O49). Nothing is invented, and nothing outside the named dates changes | One more button than P1 on a past year's box |

**P3 is recommended** (question 11). "Remove" and "Add" follow the same
idea in 6.1: each answer says one fact, and the box names the dates.

## 6. The design

### 6.1 What the user does

Kept to what one landowner does in the field. Nothing new is asked unless a
place or shape is being changed.

**One rule runs through all of it: a change made on the map acts on the
place the map is showing, and the box that confirms it names the dates it
changes.**

The map has three views:

- **Today:** "Filters" with "Any year". The current year chosen in
  "Filters" counts as today for every change; it also shows what was
  taken down earlier this year.
- **A past year:** a year before this one, chosen in "Filters" and
  remembered for the property (MAP-9).
- **A date:** opened from an entry's "Location on map", or from "Show" in
  "Where it's been". It lasts for the visit and is never saved.

#### On today's map

Answered as recommended (O49).

| What happened | What the user does | What is stored |
| --- | --- | --- |
| A feeder was moved | "Move", drag it or "Use my location", as today. The dialog "Move Feeder 4 here?" now has two answers in place of "Move": **"It moved"** and **"Fix position"**. Under "It moved": "From today. Earlier dates keep the old place.", with "Change date" (a day after its current place began, up to today) | A new placement from that date |
| The pin was never in the right place | The same, then **"Fix position"**: "It was always here." | The shape of the placement shown changes; its earlier text stays in `changes`, as today |
| A food plot was made bigger | "Edit shape", then Save asks the same: **"It changed"** (from today, or another date) or **"Fix the outline"** | As above |
| A feeder was taken down | The sheet's "Delete" becomes "Remove", with two answers: **"No longer there"** (from today, or another date; "It stays on earlier years' maps with its entries and photos") and **"Delete"** ("It was a mistake. It goes from every year."), which then asks today's "Delete Feeder 4?" | A "gone" placement from that date; or the soft delete of today |
| A feeder that was taken down is up again | Its sheet says "Removed Jun 2, 2025" and offers **"It's back"**, in a box of its own: "Put Feeder 4 back on the map?", from today or another date after it was removed | A new placement from that date, with the shape it last had |
| A new feeder was put in | "Add", as today. The feature's form has an optional "On the property since". Blank means it has always been there | The first placement's date, or none |
| It was somewhere else before | Show that year's map and move it there (below). Or the sheet's **"Where it's been"**, then "Add an earlier place": the day it moved from there, then place it on the map. The second way takes any date, including one before the plan | A new placement with the old shape, which takes the date of the place it comes before (usually none: from the beginning); that place gets the day of the move |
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
- **Names, types, activities and notes are not kept by date.** Renaming
  "Feeder 4" renames it in every year. That is what a correction should
  do, and nobody asked for more (section 12).
- **"Delete" still asks twice** *(added 2026-12-05; the draft's Q210)*.
  "Delete" in the "Remove" box closes the box and opens today's dialog,
  "Delete Feeder 4?", with its sentences and buttons as they are
  (`_delete`, `feature_sheet.dart:365`; `deleteFeatureMessage`,
  `feature_details.dart:216`). The same holds for "Delete" in a past
  year's box and on a date.
  - *Why not delete from the box:* nothing in the app restores a deleted
    feature yet (section 11), and the box puts "Delete" next to "No
    longer there", the answer used far more often. A tap on the wrong
    one would take the feature, its places and its photos off every year
    with no way back on the phone. A wrong tap between "It moved" and
    "Fix position" can be put right in "Where it's been".
  - *What it costs:* one more tap on the path D38 keeps for mistakes.
    "No longer there" stays two taps.
  - *What it saves:* the dialog already says what happens to the
    feature's entries and photos, so the box needn't, and S03-10 AC6's,
    S03-17 AC5's and S04-36 AC3's tests keep their dialog.
- **"It's back" is its own box in every view** *(added 2026-12-05; the
  draft's Q208)*. It is offered by 6.3's rule, wherever a feature's sheet
  can be opened with its tools on: the place shown is followed by "not
  there" and nothing else. The sheet then reads "Removed Jun 2, 2025",
  so the button always sits beside that line. The user reaches such a
  sheet with the current year chosen in "Filters", on an earlier year's
  map, or from an entry.
  - The box is titled "Put Feeder 4 back on the map?", never "Change the
    2023 map?". "It's back" is a new fact from a date, not a correction
    of the year shown: taken down in 2025 and put back today, it changes
    the 2026 map and today's and leaves the 2025 map as it was. The box
    lists the maps that change (6.11), which is how it shows a past year
    when one is among them (O50).
  - The feature goes back at the place it last had. If it went up
    somewhere else, "Move" puts it there; on the day it is put back that
    is saved as a fix with nothing asked (the plain case, above).

#### On a past year's map

This replaces the first version's "a past year is for looking" (O50:
"Allow fixes on the map but make sure there's a confirmation showing
it's a past year").

While a past year shows, a card over the map reads **"Showing the 2023
map"** with **"Show today"**, and it stays while a tool runs. Every
change asks first, in a box whose title names the year ("Change the 2023
map?") and whose answers each name the dates they change.

| What the user is correcting | On the 2023 map | The answer, and what its line says | What is stored |
| --- | --- | --- | --- |
| It stood somewhere else in 2023, and moved later to where later maps show it | "Move", drag it there | **"It moved later"**: "It was here until it moved on Jan 1, 2024." with "Change date". "This changes where Feeder 4 was up to Dec 31, 2023. From Jan 1, 2024 nothing changes." | A new placement with the dragged shape, which takes the date of the placement shown; the placement shown gets the day of the move. Today's map is untouched |
| The pin was in the wrong spot for that stretch | The same | **"Fix position"**: "This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024." When the stretch reaches today: "… until today. Today's map changes too." When it is the only place: "… in every year, today's map included." | The shape of the placement shown |
| A food plot had another outline then | "Edit shape", Save | **"It changed later"** or **"Fix the outline"**, with the same lines | As the two rows above |
| Something stood only then (a feeder that is gone now) | "Add", as today. The form ends with **"When was it there?"**: "On the property since" is filled with Jan 1, 2023; "Still there today" is on. Turning it off shows "Taken down on", filled with Jan 1, 2024 | Save asks **"Add to the 2023 map?"**: "Feeder 9 will be on the map from Jan 1, 2023 to Dec 31, 2023: the 2023 map only." Or, still there: "… from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's." | The feature, its first placement with that date, and a "not there" placement when it was taken down, in one write |
| It wasn't there yet in 2023 (it was put in later) | The sheet's "Remove" | **"It wasn't there yet"**: "It was put in on Jan 1, 2024." with "Change date". "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes." | The date of its first placement |
| It had already been taken down | "Remove" | **"No longer there"**: "It was taken down on Jan 1, 2023." with "Change date". "It comes off the 2023 map and every later one, today's included. Earlier maps keep it." | A "not there" placement from that date |
| It should never have been on the map | "Remove" | **"Delete"**: "It was a mistake. It goes from every year.", then today's "Delete Feeder 4?" (as on today's map) | The soft delete |

Which answers are offered is worked out, never guessed. Let "the place
shown" be the placement the 2023 map draws for the feature:

- **"Fix position"** (or "Fix the outline") is offered for every place a
  view draws, which is a place with a shape this version can read.
  *(Corrected 2026-12-07, observation 52; was "is always offered". Since
  S05-25 a "not there" row and a shape this version can't read (D16)
  have nothing to fix and are offered none, as "Where it's been" below
  already gives those rows no "Fix position"; the write refuses one
  too.)*
- **"It moved later"** (or "It changed later") is offered when the place
  shown runs past Dec 31 of the year shown. Its date is from Jan 1 of the
  next year up to the place's last day, or today. A move inside the year
  shown isn't entered here, because the year's map would then show the
  later place and the drag would seem lost; it is entered on the year
  before, or in "Where it's been".
- **"It wasn't there yet"** is offered when the place shown is the
  feature's first and runs past the year shown. Its date has the same
  limits.
- **"No longer there"** is offered when nothing comes after the place
  shown. Its date starts at Jan 1 of the year shown (or the day after the
  place began, if that is later) and ends today. A date inside the year
  keeps the feature on that year's map, marked "Removed Jun 2, 2023".
- **When an answer isn't offered, one line says why** and points to
  "Where it's been": for example "Feeder 4 moved on Mar 3, 2024, so it was
  still there after 2023."
- **"Delete" stays for mistakes only,** last in the list, in every view
  (D38).
- **"It's back" is not in this table.** It isn't a correction of the year
  shown; it is offered on the sheet, with its own box ("On today's map",
  above), on a past year's map too *(added 2026-12-05)*.
- **The lines for each answer that isn't offered** are in 6.11, with
  every other text *(added 2026-12-05)*.

Three cases worth spelling out:

- **A feature that moved within 2023.** The 2023 map shows where it last
  stood that year (O49, question 3), so "Move" changes that later place,
  and the box says "from Jun 14, 2023 …". The place it had from January
  to June is fixed from "Where it's been", which shows it on the map for
  that.
- **A place that spans several years.** "Fix position" changes all of
  them and says so, with the years' maps it changes. "It moved later"
  changes only the part before the date the user gives.
- **A year the user didn't mean to be in.** The year is remembered, so
  the Map tab can open on 2023 in the field. The card, the title "Change
  the 2023 map?" and the form's filled-in dates are what stop a change
  made today from landing in 2023. If one does, a new feature added with
  "Still there today" left on is on today's map too, where it is seen.

Also on a past year's map:

- **The sheet shows the place's dates** before anything is changed: "Here
  from Jun 14, 2022 to Mar 2, 2024", or "Here since Jun 14, 2022", or
  "Removed Jun 2, 2023". *(Added 2026-12-05:)* 6.11 gives the line for
  every case. "Removed …" shows whenever the place shown is followed by
  "not there", whatever year is in view, with "It's back" beside it when
  nothing comes after.
- **"Edit" says what isn't kept by date:** the form opened from a past
  year has one line, "Name, type, activity and notes are the same in
  every year."
- **"Log work here" is as today:** the entry's date starts at today and
  can be changed in the form.
- **The property boundary** follows the same rule once S05-8 is built
  (6.5). Until then its tools are off while a past year or a date shows,
  with "Show today".

#### On a date

"Showing the map on Feb 3, 2023", with a button that leaves the visit:
"Show today", or "Show 2024" when a year is chosen in "Filters". Every
feature is drawn where it stood that day.

- "Move" and "Edit shape" are offered as **"Fix position"** and **"Fix
  the outline"** only, naming the dates of the place shown. This is how
  "Where it's been" fixes a place no year's map shows (the first of two
  places in one year). *(Added 2026-12-05:)* the box keeps the tool's own
  title, "Move Feeder 4 here?" or "Save the new shape of Food plot 2?",
  with the one answer, its dated sentence and the maps that change
  (6.11). It isn't titled "Change the 2023 map?": a visit has no year,
  and the dates in the sentence are what show it is the past (D40).
- "Remove" offers what today's map would, under the same title, "Remove
  Feeder 4?": "No longer there" when nothing comes after the place shown,
  and "Delete". "It's back" follows its own rule (above).
- "Add" isn't offered. The visit is for one feature; the card's button
  leaves it.

**What an entry's link opens** *(added 2026-12-05; the draft's finding 2
and Q209)*. One rule, built in one story (S05-12), for a Map route that
names a feature and a date. Let **the saved view** be what the Map tab
would show with no visit: today's map, or the map of the year chosen in
"Filters".

| On the entry's date, the feature was | The link opens |
| --- | --- |
| There, at the place the saved view already has it (the same placement) | The map as it opens today (S03-10 AC9): no visit and no card. If the filters hide the feature, its sheet says so with "Show", as today (S04-31) |
| There, at another place; or the saved view doesn't have the feature | A visit to that date: every feature and the boundary as they stood that day, the camera on the feature, its sheet open |
| Not there (it was put in later, or had been taken down) | The feature where it is now, or where it last stood: its latest place with a shape. That opens as today when the saved view has the feature at that place, and otherwise as a visit to that place's last day (today, for a place that holds until today). Its sheet adds "It wasn't on the map on Mar 3, 2021." |
| Deleted, or another property's | Nothing, as today (`_focusOnce`, `map_screen.dart:347`) |

- **The comparison is with the saved view, not always with today's map.**
  The revision of earlier today wrote "isn't the one today's map shows".
  With 2023 chosen in "Filters" and a feeder moved in 2024, a 2026 entry
  would then have opened the 2023 map and shown the feeder at its old
  place, against D37.
- **A feature's sheet only ever opens over a view that has the feature.**
  So the sheet needs no state for "not in this view". When the feature
  isn't on today's map either, the visit shows it where it last stood,
  saves nothing, and the card's button leaves; no "Show" is needed, and
  the saved filter's year never changes because an old entry was opened.
- **It is the visit "Show" opens in "Where it's been"** for the same
  place (below), so there is one way to look at a place that today's map
  doesn't show.
- **S05-7 adds only the date to the link, and the advice.** What opens is
  S05-12's, whole, so the two stories can't disagree.

#### "Where it's been"

*(Added 2026-12-05; the draft's finding 4 and Q211.)* A list opened from
the feature's sheet: one row per placement, newest first, and "Add an
earlier place" under them.

| Row | It reads | Its buttons |
| --- | --- | --- |
| A place: a row with a shape | "Since Jun 14, 2024" (it holds until today), "Jun 14, 2022 to Jun 13, 2024", "Until Jun 13, 2022" (from the beginning), or "In every year" (the only place, with no date) | "Show"; "Fix position" (a point) or "Fix the outline" (a line or an area); "Change date"; "Remove this change", when another row has a shape |
| "Not there" | "Removed Jun 2, 2025" | "Change date"; "Remove this change" |
| A place whose shape this version can't read (D16) | Its dates, and the existing "Shape can't be shown in this version" | "Change date"; "Remove this change", when another row has a shape |
| A row replaced by another with the same date (6.3) | "Replaced: another place has the same date." | "Remove this change" |

- **"Show" shows that place.** The list and the sheet close, the camera
  goes to the place, and the feature's sheet opens over it: the same step
  as an entry's link, with the place named. If the view on screen already
  has the feature at that place, nothing else changes; for the current
  place that is today's map, with no visit and no card. Otherwise the Map
  tab visits the place's last day.
- **"Fix position" (or "Fix the outline") shows the place the same way
  and starts "Move" (or "Edit shape") for a fix.** Whatever the view, the
  box then offers that one answer, with the row's dates and the maps that
  change (6.11). On the current place that is today's map with "Fix
  position" alone, and not "It moved": the button said fix, and a move is
  recorded with "Move" on the sheet, where it always was. So a tool asks
  for a fix only in two cases: on a visit to a date, and when it was
  started from this list.
- **A "Removed" row has no shape,** so it has nothing to show or fix.
  "Remove this change" on it says the feature was never taken down: it is
  on the map again from that date, at the place before. ("It's back", on
  the sheet, says it was taken down and went up again later.)
- **The only row with a shape has no "Remove this change".** 6.3's
  validation still guards the write.
- **"Change date" is free here** (any day up to today), unlike the
  boxes' limits; a date that passes or equals another row's shows the
  advice of 6.3 and saves.

#### What the map shows afterward, and "Show today"

- **The view doesn't change.** After any of the changes above the map
  stays on the year (or date) it showed, and the camera doesn't move, as
  today. The feature is drawn where that view now puts it.
- **A message says what happened, with its dates:** "Feeder 4 was here
  until Dec 31, 2023.", "Feeder 9 added to the 2023 map.", "Feeder 4 is
  on the map from Jan 1, 2024.", "Feeder 4 is back from Dec 5, 2026."
  (6.11 has each one.)
- **A change that isn't saved says so in the tool's existing words**
  ("The point couldn't be moved.", "The shape couldn't be saved.", "The
  change couldn't be saved."), and the tool goes on (6.10, 6.11).
  *(Added 2026-12-05.)*
- **A feature that left the view closes its sheet,** as a deleted one
  does today.
- **A new feature the view hides** says so with "Show", as today
  ("Feeder 9 added. Your filters hide it."). On a past year this is the
  usual case with "Only features with work logged" on, since a new
  feature has no entries. "Show" then makes the smallest change that
  shows it (6.3): it turns that switch off and keeps the year.
- **"Show today"** on a past year sets "Year" to "Any year" and saves the
  filter; the other filters stay. On a date it ends the visit and saves
  nothing. A filter that can't be saved says so and the map stays as it
  was (S04-34 AC6).

### 6.2 The data model

Two new shared tables of one shape, and two columns that change role.
**O50 changes nothing here.**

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
  first boundary make one row. Every later row is a UUID v4, including
  the "not there" row a past year's "Add" writes with its feature.
- **`map_features.geometry` and `properties.boundary` keep their names
  (D6) and become derived (D7):** a copy of the latest placement that has
  a shape, and of the latest boundary row's shape, written by one function
  after any change to the rows, through `RowWriter.setDerived`
  (`write/row_writer.dart:219`), as `properties.owners` is kept from
  `property_owners` today (`property_owner_repository.dart:222`).
  `map_features.geometry` is NOT NULL, so it has to hold something;
  keeping it true means a plain reader of the table (a backup check, the
  readable map file for Drive) still sees where a feature is or last was.

**The registry** (`write/table_registry.dart`; `map_features` at `:501`,
`properties.boundary` at `:259`):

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
callers pass the date, the year and today.

**Reading:**

- **Order.** A feature's live placements in date order, "from the
  beginning" first. Two with the same date: the one created later counts
  (then the higher id), and the other is listed as replaced. The same rows
  give the same order on every phone.
- **A place's dates.** A placement that counts holds from its date to the
  day before the next one's date. The last one holds "until today"; no
  end date is stored (D7).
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
  `versionForYear`: the year reads as it stood at its end. A year after
  today's reads as today's map.
- **The place shown.** Each of the three resolvers returns, with every
  feature, the placement it drew from: its id, its first and last day,
  whether it is the feature's first and whether anything comes after it.
  The screens' questions are asked about that row (D40).
- **An entry's place.** The feature's shape on the entry's start date
  (PLN-9 uses the start date the same way). Worked out when shown, never
  stored (D7, D18).
- **A shape this version can't read** (D16) is still a placement: the
  feature was there, and it is listed and not drawn.

**What a change may do** (new; one function per question, given the
feature's placements, the place shown, the view and today):

| Question | Offered when | Its date | What it changes |
| --- | --- | --- | --- |
| "It moved" / "It changed" | The view is today's and nothing comes after the place shown | After the place's own date, up to today; today by default | From that date on |
| "Fix position" / "Fix the outline" | The place shown has a shape this version can read, in any view. Every place a view draws has one; a "not there" row and a shape it can't read (D16) don't *(corrected 2026-12-07, observation 52; was "Always", before S05-25)* | None | The place's first day to its last |
| "It moved later" / "It changed later" | The view is a past year and the place shown runs past Dec 31 of it | Jan 1 of the next year to the place's last day or today; Jan 1 of the next year by default | The place's first day to the day before the date |
| "It wasn't there yet" | The view is a past year, the place shown is the first and runs past Dec 31 of it | As the row above | Everything before the date |
| "No longer there" | Nothing comes after the place shown | After the place's own date, up to today. By default today; on a past year, Jan 1 of that year or the first day allowed, if later | From that date on |
| "It's back" | The place shown is followed by "not there" and nothing else, in any view (its own box, 6.1) | After the "not there" date, up to today; today by default | From that date on |
| A past year's "Add" | The view is a past year | "On the property since": Jan 1 of the year by default, any day up to today, or blank. "Taken down on": after "since", up to today; Jan 1 of the next year by default | The new feature's own dates |

- **The plain case.** On today's view, when the place shown began today
  or the feature was added today, a change of place is a fix and nothing
  is asked. The caller passes the day the feature was added as a local
  date (D2).
- **The dates a change will alter** are worked out by one function from
  the answer and its date: the first and last day, whether today's map is
  among them, and which years' maps change (the years for which the
  year's map rule would draw the changed place). The box shows exactly
  that, and the message after the save repeats it.
- **"Show"** (extending S04-31 and S04-38's `MapFilter.showing`,
  `map_filter.dart:156`): the feature's activity and type are shown again,
  and then the smallest change that shows it:

  | The filter's year | The feature | "Show" |
  | --- | --- | --- |
  | Any year | On today's map | Nothing more, as today |
  | Any year | Not on today's map (taken down) | The year becomes the last year it was there |
  | A year | There that year, with work logged in it | The year stays (S04-38, O38) |
  | A year | There that year, no work logged in it | "Only features with work logged" goes off; the year stays |
  | A year | Not there that year, on today's map | The year becomes "Any year" |
  | A year | Not there that year, not on today's map | The year becomes the last year it was there |

  Where the year changes to the last year the feature was there, the
  switch also goes off when it has no work logged in that year. The
  fourth row changes what S04-31 and S04-38 built ("Any year"),
  because the switch is now what hides the feature, not the year. O38's
  words still hold: "Show" keeps the year unless the year is what hides
  the feature. Their tests change with a dated note. `showing` takes
  plain values (was it there that year, is it there today, its last
  year), so `map_filter.dart` learns nothing about placements.

  *(Added 2026-12-05.)* Which rows the screens reach: the first, third
  and fourth from the sheet's "Your filters hide this feature." and from
  the snackbar after "Add"; the fifth and sixth only from a past year's
  "Add" whose dates keep the new feature off the year shown. No Sprint 5
  screen reaches the second, because a sheet only opens over a view that
  has its feature (6.1, "What an entry's link opens"). It stays in the
  function so that the function answers for every input.
- **The filter's new key** *(added 2026-12-05; the draft's finding 8)*.
  "Only features with work logged" is stored in the filter's text as
  `onlyWithWork`, a JSON boolean, written every time, after the four
  keys `toJson` writes today (`map_filter.dart:77`). Only `false` reads
  as off; a missing key or any other value reads as on, and reading
  never throws (S03-6 AC12). The four existing keys keep their names,
  value types and meaning (D6). The name is permanent from v0.5.0.
  - *Why "an older build ignores it" isn't a criterion.* No test can run
    v0.4.0's code once S05-2 has changed `fromJson`, and no supported
    path hands v0.4.0 a v0.5.0 filter: the filter is kept per phone in
    `local_settings` and never synced (`core/data/map_filter_store.dart`),
    and v0.4.0 refuses a backup with a newer schema
    (`backup_service.dart:315`).
  - *What is checked instead* is the thing that would break an older
    reader, with v0.4.0's text written out in the test as a literal:
    that text reads as the same filter with the switch on, and the new
    text for the same filter, with `onlyWithWork` taken out, has the
    same four keys and values. v0.4.0's `fromJson`
    (`map_filter.dart:30` at `d829025`) reads those four keys by name
    and no other, so that is all "an older build reads the rest" comes
    to.

**Validations, which block (NFR-15, D11),** called by the forms and by the
repositories:

- a date is a real date and not in the future, as an entry's date;
- a shape passes the rules it passes today (S03-6 AC3 and AC4, the point
  limit) and has the feature's kind;
- "No longer there" and "Taken down on" need a date, and "Taken down on"
  is after "On the property since" (an end before its start);
- each question's date is inside the limits in the table above. The
  pickers offer only those days. They are limits on the value being
  typed, like an end before its start: outside them the sentence in the
  box would be false;
- the last placement with a shape can't be removed (the feature is
  deleted instead).

*(Added 2026-12-05.)* 6.11 gives each validation's message. A screen
rarely shows one: the pickers offer only the days allowed, so the
messages are for the feature form's two date fields and for the
`ArgumentError` a repository throws.

**Advice, which never blocks (O18):**

- an entry dated when a feature it names wasn't there ("Feeder 4 wasn't
  on the map on Mar 3, 2021. The entry keeps it.");
- a "No longer there" or "It wasn't there yet" date with entries on the
  other side of it ("3 entries before Jan 1, 2024 name Feeder 4. They
  keep it.");
- under "It moved", "It moved later" and "Fix position", how many entries
  in the dates that change will show the feature at the new place;
- in "Where it's been", a "Change date" that passes another place's date
  or equals it: the order of places follows the dates, the list shows
  the result, and nothing is refused, because a merge can make the same
  thing (6.6);
- on a past year's "Add", dates that keep the feature off the year shown
  ("With these dates it won't be on the 2023 map.").

**`MapFeatureInfo`** (`core/domain/map/map_feature.dart:133`) gains the
feature's placements, with a default of one placement from the beginning
holding `geometry`, so the many places that build one today don't change.
`geometry` stays "the shape on today's map, or where it last stood".

### 6.4 What reads a place, and for when

Every reader says for when it is asking: today, a date, or a year.

| Reader | Today's code | With this design |
| --- | --- | --- |
| The property map, "Any year" | `mapViewProvider` (`features/map/map_data.dart:171`) from `mapFeaturesProvider` (`:19`) | Today's map: features that are there now. One call resolves the list before the filter and the scene see it. The provider's key gains the view |
| The property map with a year (MAP-9, S04-31, S04-38) | `MapFilter.year` (`map_filter.dart:65`), `hidesByYear` (`:174`), `visibleFeatures` (`:227`) | That year's map first, then the filter as built. A new switch under "Year", "Only features with work logged", is on by default, which is MAP-9 as it works today; off, the map shows everything that was there that year. `hidesByYear` is false when it is off |
| The map on a date | Not built | The map as it stood that day, for a visit (S05-12). The year in "Filters" doesn't apply; the other filters do |
| "Show" on a hidden feature | `MapFilter.showing` (`map_filter.dart:156`), `showHiddenFeature` (`map_data.dart:45`), `MapFilterStore.showFeature` | 6.3's table |
| The scene, the legend, the counts | `buildMapScene` (`map_scene.dart:549`), `MapLegend.of`, `FeatureCounts.of` (`map_filter.dart:379`) | Unchanged. They are given resolved features; "of 12" counts what was there in the view |
| The camera's start and the empty card | `mapStart` (`map_filter.dart:340`), `MapView.isEmpty` (`map_data.dart:109`), from `mapHasNothingToShow` (`map_filter.dart:362`; S04-35 AC6) | When the view shows nothing, the camera goes where it would on today's map, and "Put your property on the map" shows only for a property with nothing in any year |
| "Move", "Edit shape" and the feature's sheet | `_openFeature` (`map_screen.dart:375`), `_confirmMove` (`:883`), `_saveEdit` (`:747`), the sheet's read of `mapFeaturesProvider` (`feature_sheet.dart:435`) | They take the feature as the view shows it, with the place shown (6.3). A view that changed while the sheet was open starts nothing |
| An entry's "Location on map" | `AppRoutes.mapFeature` (`core/app/app_routes.dart:29`), called at `features/log/entry_screen.dart:496` and `:513` | The link carries the entry's start date. When the feature's place on that date isn't the one the saved view already shows (today's map, or the year chosen in "Filters"), the Map tab shows the map on that date for the visit (H9). 6.1's "What an entry's link opens" has every case, changed on 2026-12-05. The saved filter isn't changed |
| The entry form's feature picker | `propertyMapFeaturesProvider` (`features/log/entry_providers.dart:76`), `map_location_picker.dart:97`, `pickerGroups` (`feature_details.dart:192`) | Features there on the entry's date first; the others under "Not there on that date", still choosable, with the advice above. A feature the entry already names always shows |
| A photo with no position of its own (S03-14 AC11) | `photoLocation` (`photo_location.dart:107`, `:128`), `photo_providers.dart:58`, `:73`, `photo_viewer_screen.dart:126` | Its feature's shape on the photo's date: when it was taken, else its entry's start date, else the day it was added |
| "Logged on site" (LOG-14) | `loggedSiteStatus` (`logged_site.dart:39`), `watchLoggedSite` (`features/log/logged_site_line.dart:16`), `photo_location.dart:86`, the entry form's `boundary:` argument (`entry_form_screen.dart:1081`) | The boundary on the entry's start date (6.5) |
| The feature's form | `feature_form_screen.dart` | "On the property since"; from a past year, "When was it there?" and the box at Save |
| The overview's property point (D22) | `propertyMapPoint` (`core/domain/map/inner_point.dart:153`), `overview_data.dart:23`, `overview.dart:194`, `map_point_row.dart:105` | Unchanged: the overview is today, and `properties.boundary` is today's boundary |
| "Place on map", saved imagery | `place_on_map_screen.dart:26`, `:83`, `:135`; `core/map/saved_imagery_section.dart:313` | Unchanged: today's features and boundary |
| "Add"'s boundary row | `_openAddSheet` (`map_screen.dart:1027`) reads `widget.property.boundary` (`:1029`) | Whether the view has a boundary, once S05-8 is built |
| The boundary's acreage (MAP-6) | `boundary_sheet.dart:94`, `:281` | Today's boundary; in a year's view, that year's (6.5) |
| The year-end report (RPT-2 sections 4 and 6, RPT-6) | Not built | The year's features and the year's boundary into the same scene (D21); each entry's "Logged on site" by its own date |
| Backups (SYN-10) | The database file (`core/domain/backup.dart`) | The new tables travel in it; a schema 4 backup is upgraded as it is restored (`backup_service.dart:77`) |

Two things keep this from spreading:

- **One place resolves.** `mapViewProvider` and the entry and photo
  providers call the rules of 6.3 and pass on plain `MapFeatureInfo`s.
  Nothing below them learns about dates.
- **The table is the whole list.** It was made by searching `lib/` for
  every caller of the repositories and rules that hand out a shape or the
  boundary (section 2), and made again at `7ebf2bd` and at `d829025`: v0.4.0 added the
  overview's readers and the photo viewer, and all of them read today's
  values, which stay true. Each reader that needs a date has a criterion
  in section 10, and the two derived columns can only be written by the
  one function that keeps them (a source scan, as the write-path scan of
  D03-50). A reader added later follows D37: it says for when.

### 6.5 The boundary

**The boundary changes by year too, and gets the same history, in its own
table** (accepted, O49). Land is bought and sold, and O17 already has
tracts across county lines. It matters for three things:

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

For the user it is the same question in the same place, from the same
pure functions (6.3 takes rows with a date and a shape, whichever table
they come from):

| View | The boundary's tool | The answers |
| --- | --- | --- |
| Today | "Edit shape", Save | **"The property changed"** (from today, or another date) or **"Fix the outline"** |
| Today | "Delete boundary" | "No boundary from" a date, or "Remove it from every year" |
| A past year | "Edit shape", Save | **"It changed later"** (when the outline shown runs past the year) or **"Fix the outline"**, each with its dates, under "Change the 2023 map?" |
| A past year | "Delete boundary" | "No boundary yet" (the first outline, put in later), "No boundary from", or "Remove it from every year" |
| A past year with no boundary | "Draw boundary" | Save asks "Add to the 2023 map?" and names the dates: every year when the property has no boundary at all; up to the day before the first outline when one begins later; from Jan 1 of the year when it was removed before |
| A date | — | Off, with the card's button |

"Use the boundary's acreage?" (S03-12 AC3) is offered only when today's
boundary changed, since total acres is one number. The overview and the
property's map point (D22) stay on today's boundary.

### 6.6 Soft deletes, sync and backups

- **Delete means it never should have been there** (D3). A deleted feature
  is gone from every year, and its placements get its `deleted_at`, as its
  photos do (`feature_service.dart:26` to `35`), so a restore brings all
  of them back. "No longer there" is not a delete. Photos saved after
  their feature is deleted already go with it (S04-36,
  `FeatureService.addPhotos`, `:48`); a change of place for a deleted
  feature is refused, as `setGeometry` refuses today.
- **A removed placement** ("Remove this change") is a soft delete of that
  row alone.
- **Merging two phones' changes (SYN-4).** Each row is one fact, so most
  pairs of changes don't touch the same field:

  | Before they sync | After |
  | --- | --- |
  | A saves "It moved"; B saves "Fix position" | Both. A's new row, and B's fix to the old row's shape |
  | A and B each save "It moved", on different days | Two rows. The history has both moves in date order |
  | A and B each save "It moved" with the same date | Two rows with one date. The one created later counts; the other shows in "Where it's been" as replaced, for the user to remove |
  | A adds an earlier place, or saves "It moved later"; B fixes today's place | Both. A wrote a new row and the old row's date; B wrote the old row's shape, and that row still stands for the later stretch |
  | A and B each save "It moved later" on the same place | Two new rows with one date (the later counts, the other shows as replaced), and the place's date is the later save's |
  | A saves "It wasn't there yet"; B saves "It moved later" on the same place | The place's date is the later save's. B's earlier row stays, so the feature shows there before that date until the user removes it in "Where it's been". Nothing is lost |
  | A deletes the feature; B moves it | The feature is deleted. B's row stays live under it, is ignored, and counts again if the feature is restored |
  | A marks it "No longer there"; B logs work on it for a later date | Both kept; the entry shows the advice |
  | A adds a feature to a past year's map | Its rows arrive whole: the feature, its first placement (the derived id) and the "not there" row |
  | A and B each draw the property's first boundary | One row (its id is derived); the later shape wins, the earlier is in its history |

  After any merge the two derived columns are worked out again (D7).
  Changes from another phone skip the validations and D40's check (D11);
  the reading rules take any rows.
- **Backups.** The format doesn't change: a backup is the database file and
  the stored files. A backup from schema 4 restores into v0.5.0 through the
  same upgrade step. A v0.5.0 backup isn't restored by v0.4.0, which
  refuses a newer schema as it does today (`backup_service.dart:315`).
- **`changes`.** Rows already recorded for `map_features.geometry` and
  `properties.boundary` stay as they are. From schema 5 the history of a
  shape is recorded against the new tables' rows.

### 6.7 The migration from schema v4

One `make-migrations` step, `from4To5`, in the upgrade's one transaction
(D9, O15; `_upgrade`, `database.dart:229`):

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
  before. Nothing moves until the user says something moved. It is also
  why "It wasn't there yet" and "It moved later" matter (6.1): they are
  how the owner turns "always there" into what happened.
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
| Drive sync (SYN-4) | The registry rows of 6.2; the derived columns rerun after a merge; a repair rule for a feature that arrives with no live placement; D40's check applies to this phone's own writes only | D35, D36, D40 |
| Members and roles (USR-4) | The role check per table: placements go with features, boundary rows with the boundary | Two tables (6.5) |
| Restoring deleted things (LOG-10's pattern) | A feature's placements share its `deleted_at` | D3, D38 |
| KML, KMZ and GeoJSON import (MAP-7) | An imported feature gets one placement from the beginning. Importing a boundary over an existing one asks the same "changed or fix" question, and names its dates | 6.1, 6.5, D40 |
| The report (RPT-2, RPT-6) | The year's features and boundary, from the rules of 6.3, into the scene it already shares with the screen | D37 |
| Spotlight routes (CEN-3, CEN-4) | A run reads its route's shape on the run's date, so earlier runs keep the old route's length when the route changes | D37 |
| Photo points (PHO-8) | Moving a photo point breaks its year-by-year series. Advice on "It moved" for a photo point with photos, when PHO-8 is built | — |
| The readable map file in Drive (SYN-8) | Today's map from the derived columns; each feature can also carry its dates | D36 |
| Plan versions (PLN-*) | Nothing. Features aren't tied to versions (M2); both resolve by date | — |
| A property's acres, owners and accounts by year | Not covered (H7). The report design pass decides whether a year's report freezes them | — |
| The Play Store (NFR-*) | Nothing | — |

### 6.9 Which release

**v0.5.0, as Sprint 5's one schema change (schema v5).** Accepted by the
owner on 2026-12-05 (O49).

- *Not v0.4.0.* Sprint 4 made its schema change (v4), and v0.4.0's
  plan says "Nothing in it needs a network, a schema change or a new
  package". Nothing v0.4.0 built gets in the way; 6.10 lists what its
  code asks of the new screens.
- *Not later than the sync design pass.* That pass (O6) fixes how shapes
  merge. It should start from D35, D36 and, if accepted, D40.
- *Before any report story draws a map,* so the report is built on the
  year's map from the start.
- *Meanwhile,* a move saved in v0.4.0 replaces the shape, as today. The
  earlier shape is in `changes`, and once v0.5.0 is installed the year's
  map or "Add an earlier place" puts it back.

### 6.10 What v0.4.0's code asks of the new screens

New in this revision (H10). v0.4.0 changed the map's tools after this
design was first written. Each row is a habit the new questions must be
built inside; section 10 gives each a criterion.

| v0.4.0 | What it does today | What this design must do |
| --- | --- | --- |
| "Only while current" (S04-5 AC4, D04-13, D04-14, D04-17) | A write's result is used only while the same property is current (`_isCurrent`, `map_screen.dart:576`; `_saveEdit` `:764` to `:780`; `_saveBoundary` `:560` to `:567`; `_openBoundary` `:610` to `:622`), and "Move"'s answer only while the same point is still being moved (`_confirmMove`, `:898`). A sheet pops only while its route is current (`feature_sheet.dart:234`, `:415`; `boundary_sheet.dart:250`, `:274`) | Every new box and date picker is another wait between the user's intent and the write. After each, go on only while the same property, the same view and the same tool are current, and for a sheet only while its route is. The place shown (its id and dates) is kept from before the first wait and is what the write names (D40). *(Added 2026-12-05:)* it is taken from the view each time a box opens, never kept from an earlier box, so the box after a refused write shows the dates as stored now |
| A refused write says so (S04-34; `isWriteRefusal`, `writeSucceeded`, `core/domain/write_refusal.dart:10`, `:15`; `_written`, `map_screen.dart:797`; `saveOrSay`, `core/widgets/failed_write.dart`) | An `Exception`, `ArgumentError` or `StateError` from a write shows "couldn't be saved" and the tool goes on | The new writes throw the same three: `ArgumentError` for a validation, `StateError` for a feature that is gone or a place whose dates changed (D40). Each caller shows its message and keeps the tool, the box's answer dropped. No new error type here: the out of scope table leaves that to the sync design pass. *(Added 2026-12-05:)* so a caller can't tell why a write was refused, and shows the one message its tool has today (6.11's list), for D40's refusal too. No message says "the dates changed": on one phone nothing the user can reach changes a place under an open box (the box is modal, and what closes it from outside closes it with no answer: `closeRootPopups`, `core/app/notifications.dart:227`), so until sync the refusal is seen only in a test that writes the rows directly. When sync makes it possible, the sync design pass gives the refusal its type and its words. The draft's "Feeder 4's dates changed meanwhile. Nothing was saved." is dropped |
| `SheetMessenger` (S04-34 AC7; `core/widgets/sheet_messenger.dart:13`; the sheets' `_failures`, `feature_sheet.dart:209`, `boundary_sheet.dart:204`) | A failure from an open sheet shows over the sheet | "Remove"'s answers, "It's back" and everything in "Where it's been" report failures the same way |
| The shape edit's "Discard?" (S04-33; `_shapeGuard`, `map_screen.dart:251`; `_shapeChanged` `:688`; `_askDiscardShape` `:693`; `_checkShapeGuard` `:721`; `_savingShape` `:238`) | While its points differ and Save isn't writing, the edit is in the form registry, so Back, "Cancel" and a tapped reminder ask "Discard changes to this shape?" once | Save's new question comes after the full shape check and before the write. While it shows, the edit still counts as changed: "Cancel" on the box goes back to the edit with its moves, and a reminder's "Discard" ends the edit and closes the box with nothing written (`closeRootPopups`, `core/app/notifications.dart:227`). `_savingShape` is true only for the write |
| The busy guard (S04-47, S04-34 AC10; `FormGuard.busy`, `core/app/form_guards.dart:28`; `refusesPush` `:70`; the feature form's `_saving`, `feature_form_screen.dart:269`, `:390`, `:537`) | While a form's Save runs, Back says "Saving…" and a tapped reminder is dropped | The feature form's "Add to the 2023 map?" is asked after the fields are checked and **before** the form is busy. If it were asked inside `_save` as built, the form would say "Saving…" and drop reminders for as long as the box stayed open. One box at a time, as `_askingShape` shares one |
| "Discard changes?" on the feature form (D31, S04-22; `_inputs`, `feature_form_screen.dart:450`) | The form compares its inputs with a snapshot taken when it opened | "On the property since", "Still there today" and "Taken down on" join `_inputs`. The dates a past year fills in are part of the snapshot, so an untouched form still closes without a question |
| The year filter's "Show" (S04-31, S04-38, O38; `showing`, `map_filter.dart:156`; `_announceAdded`, `map_screen.dart:1154`; the sheet's line, `feature_sheet.dart:464` to `:476`) | "Show" brings back a hidden feature, and sets "Any year" only when the year hides it | 6.3's table. One outcome of S04-38 changes (the switch goes off, the year stays); its tests change with a dated note |
| A failed filter save (S04-34 AC6; `saveMapFilter`, `map_data.dart:61`; `_saveFilter`, `map_screen.dart:1183`; the filter sheet's `_set`, `filters_sheet.dart:147`) | The map stays as it was and a message says so | "Show today" and the new switch save through the same functions |
| The status cards (`statusCards:`, `map_screen.dart:1579` to `:1588`; the out of scope row on cards that are cut with nothing to show it) | "Showing 8 of 12 features", "Finding your position…" and the offline banner share about 212 dp on a small phone while a tool runs | The year's card and the count are one card, not two. S05-3 is "the next pass on the map's overlays" that row waits for, so the sign that the cards scroll is a candidate to build with it (S05-15; section 11 gives its form, a "More" chip inside the cards' column) |
| The surface scan (S04-43 AC5, S04-35 AC12; `test/support/surface_scan.dart`) | Every dialog, sheet and screen must be on the guard list that keeps controls above Android's navigation bar | Each new box, sheet and screen is added to the list in its own story |
| The new-feature route (S04-30; `AppRoutes.newMapFeature`, `app_routes.dart:42`) | A hand-made link's bad `accuracy` reads as none | The route carries the year in view. A value that isn't a past year the app offers reads as today's "Add" |
| The overview (D28; `mapOverviewProvider`, `map_screen.dart:115` to `:131`) | A Map route that names a feature ends the overview | Unchanged, with a date on the route too. Leaving for the overview, or another property becoming current, ends a visit to a date (D25) |

### 6.11 The texts

*(Added 2026-12-05; the draft's finding 7 and Q206.)* The exact words for
what 6.1 to 6.5 left as "as above", "for example" or unsaid. They follow
the app's existing texts (`sprint-04.md`'s two "Texts and labels"
tables): short sentences and plain words, a period after a sentence, none
after a label or a field's error. Dates read "Jun 14, 2022"
(`formatDate`). Names, years and counts are examples. Nothing stored
depends on any text, so any of them can change later. Texts that 6.1
gives exactly aren't repeated here.

**The boxes: titles, answers and the lines under them.**

| Box | Title | Answers and lines |
| --- | --- | --- |
| "Edit shape", Save, on today's map (S05-4) | "Save the new shape of Food plot 2?" | "It changed": "From today. Earlier dates keep the old shape.", with "Change date". "Fix the outline": "It was always this shape." |
| "Remove" on today's map and on a date (S05-5, S05-14) | "Remove Feeder 4?" | "No longer there": "From today. It stays on earlier years' maps with its entries and photos.", with "Change date". "Delete": "It was a mistake. It goes from every year." |
| "It's back", in every view (S05-5, S05-14) | "Put Feeder 4 back on the map?" | One line, "From today. Earlier dates don't change.", with "Change date"; then the maps that change; buttons "Put it back" and "Cancel" |
| "Move" or "Edit shape" for a fix: on a date, or started from "Where it's been" (S05-10, S05-6) | The tool's own: "Move Feeder 4 here?" or "Save the new shape of Food plot 2?". On a past year, "Change the 2023 map?" | One answer, "Fix position" or "Fix the outline", with the sentence that names its dates and the maps that change |
| The boundary's "Edit shape", Save, on today's map (S05-8) | "Save the new property boundary?" | "The property changed": "From today. Earlier dates keep the old boundary.", with "Change date". "Fix the outline": "It was always this shape." |
| "Delete boundary" on today's map (S05-8) | "Delete the property boundary?" (today's title) | "No boundary from": "From today. Earlier dates keep the boundary.", with "Change date". "Remove it from every year": "It was a mistake. It goes from every year." Under them, today's "Total acres stays as it is." |

After "Change date", "today" reads as the date chosen: "From Nov 20, 2026.
Earlier dates keep the old place."

**The sentence that names the dates,** on a past year, on a date and for
a fix from "Where it's been". One function builds it: "This changes
⟨what⟩ ⟨when⟩."

| ⟨what⟩ | |
| --- | --- |
| A point | "where Feeder 4 was" |
| A line or an area | "the shape of Food plot 2" |
| The boundary | "the property boundary" |

| The dates that change | ⟨when⟩ |
| --- | --- |
| A first and a last day | "from Jun 14, 2022 to Mar 2, 2024" |
| A first day, until today | "from Jun 14, 2022 until today", and the sentence is followed by "Today's map changes too." |
| From the beginning, to a last day | "up to Mar 2, 2024" |
| From the beginning until today (the only place) | "in every year, today's map included" |

So: "This changes the shape of Food plot 2 from Jun 14, 2022 until today.
Today's map changes too."

**The answers that set a date on a past year.** Each has a first line
with "Change date", then what changes:

| Answer | First line | Then |
| --- | --- | --- |
| "It changed later" (a line or an area) | "It had this shape until it changed on Jan 1, 2024." | "This changes the shape of Food plot 2 up to Dec 31, 2023. From Jan 1, 2024 nothing changes." |
| "It changed later" (the boundary) | "The property had this boundary until it changed on Jan 1, 2024." | "This changes the property boundary up to Dec 31, 2023. From Jan 1, 2024 nothing changes." |
| "No boundary yet" | "The property had no boundary until Jan 1, 2024." | "It comes off the 2023 map and earlier ones. From Jan 1, 2024 nothing changes." |
| "No boundary from" | "The property had no boundary from Jan 1, 2023." | "It comes off the 2023 map and every later one, today's included. Earlier maps keep it." |
| "Add to the 2023 map?" for a boundary | — | "The boundary will be on the map in every year, today's included." Or "… up to Dec 31, 2023: the maps of 2023 and earlier." Or "… from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's." |

"It moved later", "It wasn't there yet" and "No longer there" are in
6.1's table. Where the place shown has a first day, "up to Dec 31, 2023"
reads "from Jun 14, 2022 to Dec 31, 2023", by the table above.

**The maps that change.** One line under each answer on a past year, on a
date, for a fix from "Where it's been" and in "It's back"; not on today's
plain "Move" and "Edit shape" boxes, which stay as short as they are.

| The years whose maps change | Line |
| --- | --- |
| One | "Maps that change: 2023." |
| Several | "Maps that change: 2022 to 2023." |
| Every year up to one | "Maps that change: 2023 and earlier." |
| Any of these, when today's map changes too | It ends ", and today's.": "Maps that change: 2024 to 2026, and today's." |
| Every year | "Maps that change: every year, and today's." |
| None | "No year's map changes." |

- The years are those whose map draws the changed place (6.3), which
  isn't every year its dates touch. A place held from Jun 14, 2022 to Mar
  2, 2024, when the feature moved, is drawn by the 2022 and 2023 maps
  only: the 2024 map shows where it stood after the move. So the box
  reads "… from Jun 14, 2022 to Mar 2, 2024." and "Maps that change: 2022
  to 2023." (The draft's example, "2022 to 2024", would be wrong for
  those dates.)
- They are always a run with no gap: the year the place began, to the
  year before the one it ended in, and that last year too when no later
  place with a shape began in it.
- "None" is the first of two places in one year, fixed from "Where it's
  been". Entries and photos from those dates still follow the fix, and
  the advice line under it counts them.

**When an answer isn't offered,** one line says why. One closing line
follows them, once: "To change that, use "Where it's been"." For a line
or an area, "moved" reads "changed". A reason that holds for several
answers shows its line once.

| Not offered | Because | Line |
| --- | --- | --- |
| "It moved later", "It changed later" | The place shown doesn't run past Dec 31 of the year shown, because the feature was removed: in that year, or on Jan 1 after it | "Feeder 4 was removed on Jun 2, 2023, so it didn't move after that." |
| "It wasn't there yet" | The place shown isn't the feature's first | "Feeder 4 was somewhere else before Jun 14, 2022, so it was already on the map." |
| "It wasn't there yet" | It is the first, and the feature was removed in the year shown, or on Jan 1 after it | "Feeder 4 was removed on Jun 2, 2023, so it was put in before that." |
| "No longer there" | The feature moved after the place shown, later than Jan 1 after the year shown | "Feeder 4 moved on Mar 3, 2024, so it was still there after 2023." |
| "No longer there" | The feature is already marked removed | "Feeder 4 is already marked removed from Jun 2, 2025." |
| "It moved later", "It wasn't there yet" and "No longer there" (S05-10 AC12, S05-14 AC1) | The place shown ends on Dec 31 of the year shown, because the feature moved on Jan 1 after it | "Feeder 4 moved on Jan 1, 2024, so 2023 was its last year here."; for a line or an area, "Food plot 2 changed on Jan 1, 2024, so 2023 was its last year with this shape." |
| "No longer there", on today's map (S05-5 AC10) | The place shown began today, so no later day is left to choose | "Feeder 4 has been here since today, so "No longer there" can be chosen from tomorrow."; for a line or an area, "Food plot 2 has had this shape since today, …" |

*(Corrected 2026-12-07, observation 53.)* What changed in this table:

- The first row said the place shown ends in the year shown "only …
  when the feature was removed that year". "Only" was too strong. A
  place the year's map draws can stop short of the next year in three
  ways: the feature was removed in the year; it was removed on Jan 1
  after it, which keeps the removal's lines (the first and third rows
  now say so); or it moved on Jan 1 after it, which had no line.
- The sixth row is that third case, with the line S05-10 AC12 gave it
  (QA observation 24). The fourth row's "because" now leaves that case
  to it.
- The seventh row is S05-5 AC10's, which this table also lacked.
- The words of both lines are those of `docs/backlog/sprint-05.md`'s
  "Texts and labels" (2026-12-06 and 2026-12-07), which also holds the
  boundary's forms of every line here (S05-8 AC11); they aren't repeated.

**The sheet, the list and the filters.**

| Where | Text |
| --- | --- |
| The sheet's line for the place shown, when the place is followed by "not there" | "Removed Jun 2, 2025" (the day it was taken down) |
| Otherwise, by the place's dates | "Here from Jun 14, 2022 to Mar 2, 2024"; "Here since Jun 14, 2022"; "Here until Mar 2, 2024" (from the beginning); "Here in every year" (the only place) |
| On today's map | The line shows only as "Here since …" or "Removed …"; a feature with one place and no date has no line, as today |
| "Where it's been", a row's dates | "Since Jun 14, 2024"; "Jun 14, 2022 to Jun 13, 2024"; "Until Jun 13, 2022"; "In every year"; "Removed Jun 2, 2025" |
| A row replaced by another with the same date | "Replaced: another place has the same date." |
| A row whose shape can't be read | Today's "Shape can't be shown in this version" |
| Advice on "Change date", or on "On the property since", that passes another place's date | "That is before the place from Jun 14, 2022, so the order of places changes." |
| The same, for a date equal to another place's | "Another place has the same date. One of the two will show as replaced." |
| Under "Year" in "Filters", replacing "Shows only features with work logged that year." | "Shows where things were that year." |
| The switch under it | "Only features with work logged". With "Any year" chosen it is shown switched as saved but disabled, since there is no year for it to narrow |
| Under "On the property since" on today's form | "Leave blank if it has always been there." |
| Under the dates of "When was it there?" | The box's sentence, without the name: "It will be on the map from Jan 1, 2023 until today: the maps of 2023 to 2026, and today's." |
| While a tool is off on a past year or a date, before its story is built (S05-3, S05-12) | "This map can't be changed yet." It shows on the feature's sheet above its buttons; the card's "Show today" is the way out |
| The boundary's tools on a date, and on a past year until S05-8 is built | "The boundary can be changed on today's map." |
| S05-15's sign that the status cards scroll | "More", with a down arrow; for a screen reader, "More messages" |

**Advice under an answer** (6.3; the draft's proposals, confirmed): "1
entry from these dates will show Feeder 4 here." or "3 entries from these
dates will show Feeder 4 here."; for a line or an area, "… will show Food
plot 2 with this shape."; with no entry, no line.

**Messages after a change.** On today's map, "Move" and "Edit shape" say
nothing more than today. Elsewhere:

| Change | Message |
| --- | --- |
| "It moved later" / "It changed later" | "Feeder 4 was here until Dec 31, 2023." / "Food plot 2 had this shape until Dec 31, 2023." |
| "Fix position" / "Fix the outline" on a past year, on a date or from "Where it's been" | "Fixed ⟨what⟩ ⟨when⟩.": "Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024." |
| "It wasn't there yet" | "Feeder 4 is on the map from Jan 1, 2024." |
| "No longer there", in any view | "Feeder 4 is off the map from Jan 1, 2023." |
| "It's back" | "Feeder 4 is back from Dec 5, 2026." |
| A past year's "Add" | "Feeder 9 added to the 2023 map."; hidden by the view, "Feeder 9 added. Your filters hide it." with "Show", as today |
| "Change date", "Remove this change" | None: the list shows the result |

**A change that isn't saved.** No new text. A refused write (a
validation, a feature that is gone, or D40's check) and a failed one show
the same message, the one each tool has today, and the tool goes on
(6.10):

| Where | Message (all existing) |
| --- | --- |
| "Move"'s boxes, in any view; "Add an earlier place" | "The point couldn't be moved." (`MoveTexts.saveFailed`) |
| "Edit shape"'s boxes for a feature, in any view | "The shape couldn't be saved." (`DrawingTexts.saveFailed`) |
| The boundary's boxes | "The boundary couldn't be saved.", and for its two delete answers "The boundary couldn't be deleted." (`BoundaryTexts`) |
| "Delete" | "The feature couldn't be deleted." (`FeatureSheetTexts.deleteFailed`) |
| The feature form: "On the property since", a past year's "Add" | "The feature couldn't be saved." (`FeatureFormTexts.saveFailed`) |
| "No longer there", "It wasn't there yet", "It's back", and "Change date" and "Remove this change" in "Where it's been" | "The change couldn't be saved." (the words of `photoChangeFailedMessage`), over the sheet (S04-34 AC7) |

**The validations' messages** (6.3). Field errors have no period, as the
entry form's; the last is two sentences and has them:

| Validation | Message |
| --- | --- |
| A date in the future | "Date can't be in the future" (the entry form's `futureDateMessage`, reused) |
| Not a real date | "Choose a date" |
| "No longer there" or "Taken down on" with no date | "Choose the date it was taken down" |
| "Taken down on" not after "On the property since" | "Choose a date after the day it was put in" |
| A date outside its answer's limits | "Choose a date from Jan 1, 2024 to Mar 2, 2024" (both ends always named; the last is today's date when the limit is today) |
| A shape that fails today's rules | Today's messages, unchanged (S03-6 AC3 and AC4, the point limit) |
| A shape of another kind than its feature's | "The shape doesn't match the feature" (no screen can cause it; it is the repository's `ArgumentError`) |
| Removing the last place with a shape | "The only place can't be removed. Delete the feature instead." (the list doesn't offer it; it is the repository's `ArgumentError`) |

## 7. Architecture decisions

**D35 to D38 were accepted by the owner on 2026-12-05 (O49)** and are
recorded in `docs/design/decisions.md`; that file holds their text. D36
changes the role of two columns and replaces no decision: D15's "a shape
is one merge field" now describes a placement's shape, and D7 gains two
derived values. D37 amends Q75's "from today's boundary" for "Logged on
site".

**Do they still hold with O50? Yes, each as written. No amendment is
proposed.**

| # | What it says, in short | Checked against the new flow |
| --- | --- | --- |
| D35 | Places are rows: "from this date, this shape" or "not there". A move adds a row, a correction changes a row's shape, taking down adds a "not there" row. Date and shape merge apart | "It moved later" adds a row and changes one row's date. "It wasn't there yet" changes one row's date. A past year's "Add" writes a feature with one or two rows. "Fix position" changes one row's shape. All are writes D35 already describes, and 6.6's new merge cases come out whole |
| D36 | The boundary the same way, in its own table; the two old columns become derived copies | 6.5's past-year answers are the same writes on the other table |
| D37 | Every reader says for when: today, a date or a year, each one pure function with no clock | The map on a date (S05-12) is the "date" reader used by a screen. The functions that say what a change may do take today as a value |
| D38 | "Delete" is for mistakes and takes the placements with it; "No longer there" is a placement; placement dates are validations; a mismatch with entries is advice | "Delete" is unchanged in every view. The new dates are placement dates and block when in the future or outside their question's limits; entries on the wrong side of a date are advice |

**One new decision is proposed,** to follow D39. O50 asks for "a
confirmation showing it's a past year"; D40 says what that confirmation
must be true to, for every screen that changes the map's past now or
later (the boundary, an import over an existing shape):

| # | Decision | Consequences |
| --- | --- | --- |
| D40 | *Accepted by the owner on 2026-12-05 (O54).* A change to where something was starts from the placement the map shows for its view (today, a year or a date), and alters only the dates the user's answer and date say. One pure function works out those dates and the years' maps among them, and they are shown before saving: in the confirmation, with the year in view when it isn't today's. (On today's map, a place or a feature made that day is corrected without the question, O49.) The write names the placement by id with the dates the user was shown, and is refused, writing nothing, when the stored dates no longer match. The app never adds a placement the user didn't state: a year is never fenced off with rows at its ends. Changes that arrive from another phone are not checked this way (D11). (H8, O50) | A fix made while looking at 2023 can't silently change another year, on one phone or once changes can arrive under an open box. The boundary and a later import follow the same rule, and the report can trust that a year's map is what someone confirmed. |

## 8. For the owner

### Answered on 2026-12-05

| # | Question | Answer |
| --- | --- | --- |
| 1 | When you move something and save, should the app ask whether it really moved or you're fixing where the pin was? | **Yes, as recommended (O49):** "It moved" or "Fix position" on the box that is already there, and "It changed" or "Fix the outline" for an area. Not asked on the day you add something |
| 2 | How exact should "when" be: a date, or just a year? | **A date, today by default (O49)** |
| 3 | When something moved partway through a year, where does that year's map show it? | **Where it last stood that year (O49).** Each entry still points to where it stood on the entry's date |
| 4 | When you pick a year, everything that was there, or only features with work logged? | **Today's behavior stays the default, with an "Only features with work logged" switch (O49)** |
| 5 | Taking something down: "No longer there" or "Delete"? | **Both under "Remove", "No longer there" first (O49)** |
| 6 | Should a new feature ask when it was put in? | **An optional "On the property since" (O49)** |
| 7 | Does the property boundary change by year too? | **Yes, it keeps its history too (O49)** |
| 8 | Is entering earlier moves one feature at a time acceptable? | **Yes (O49).** The year's map is now a second way to do it (O50) |
| 9 | While you're looking at an earlier year, should moving and adding be switched off? | **No (O50): "Allow fixes on the map but make sure there's a confirmation showing it's a past year."** The recommendation was not taken. 6.1 is redesigned for it: "Move" and "Edit shape" fix where the feature stood then, "Add" can add something that stood only then, and each asks first in a box that names the year and the dates |
| 10 | When should this be built? | **In v0.5.0, before Drive sync (O49).** D35 to D38 are accepted |

### New questions

Three, from the redesign for O50. Each recommendation is the assumption
the stories use until the owner answers, and each can change afterward
with no change to stored data. The analyst gives them their Q numbers.

| # | Question | Recommendation |
| --- | --- | --- |
| 11 | **You drag a feeder on the 2023 map. If the place you're correcting carries on into later years, should the box offer "It moved later" as well as "Fix position"?** "It moved later" means: it stood here until a date you give, and from then on it is where the later maps already show it. "Fix position" means the pin was wrong for the whole stretch, which usually includes today. | **Yes, both, each with the dates it changes.** After the update the app thinks every feature has been in its place forever. With only "Fix position", fixing 2023 would move the feeder on today's map as well, and you would have to cancel and go to "Where it's been". Where the place ended before the next year began, only "Fix position" shows. |
| 12 | **On a past year's map, should "Remove" offer "It wasn't there yet"?** It sets the date the feature was put in, so it comes off that year's map and earlier ones, and stays on later ones and today's. | **Yes, first in the list,** above "No longer there" and "Delete". It is likely to be the most common fix of a past year: the 2023 map will show everything you have today until you say what came later. Without it, the only choices would take the feature off today's map or delete it. |
| 13 | **When you add something on a past year's map, what should the form assume?** | **"On the property since" Jan 1 of that year, and "Still there today" switched on.** One switch says it was taken down, with Jan 1 of the next year filled in. The box at Save says which maps it will be on. If "still there" is wrong, you see it on today's map and fix it there; a wrong "gone" would hide it. |

*(Added 2026-12-05.)* **What is left to answer for Sprint 5,** after the
analyst's draft and this revision. Each takes one word; section 13 has
the detail.

| Draft's # | Question | Recommendation |
| --- | --- | --- |
| Q201 to Q203 | The three questions above (11, 12 and 13) | **Yes** to all three |
| Q204 | Accept D40 (section 7)? | **Accept** |
| Q205 | Add section 9's requirement text at the next re-export? | **Yes** |
| Q206 | Use the texts of 6.1 and 6.11 as written? Any one can change later; nothing stored depends on them | **Yes** |
| Q212 | Run the report and CSV design pass beside Sprint 5 (section 11)? | **Yes** |

Five of the draft's questions are settled in this design and need no
answer. Each is a screen choice with no stored data behind it, so say so
if you'd rather have it another way:

- **"Delete" still asks "Delete Feeder 4?"** after you choose it under
  "Remove" (Q210). A deleted feature can't be brought back in the app
  yet, and "Delete" sits next to "No longer there".
- **"It's back" has its own box,** "Put Feeder 4 back on the map?",
  wherever a removed feature's sheet shows (Q208).
- **An old entry's "Location on map" always shows the feature
  somewhere:** where it stood that day, or, if it wasn't there that day,
  where it is now or last stood, with a line saying so (Q209).
- **"Fix position" in "Where it's been" only ever fixes** (Q211). To
  record a move, use "Move" on the feature, as before.
- **When the map's messages are cut off, a small "More" button shows**
  at their bottom edge (Q207, an optional story).

Things to know, with no decision needed unless you disagree:

- **Nothing you've drawn so far changes.** After the update every year's
  map is the map you have today, until you record a move or say something
  wasn't there yet.
- **A past year always asks first.** Its box names the year and the dates
  that change, and a card over the map says "Showing the 2023 map" with
  "Show today". The year you last chose is remembered, so check the card
  before changing things in the field.
- **Log entries and photos need nothing redone.** An entry that names
  "Feeder 4" keeps naming it, and the app works out where Feeder 4 stood
  on that entry's date. Opening an entry's "Location on map" shows the
  map as it was that day.
- **Renaming a feature, or changing its type or activity, changes it in
  every year.** Only places and shapes are kept by date. The form says so
  when you open it from a past year.
- **Dates can't be in the future,** and each box only offers the days for
  which its sentence is true. In "Where it's been" a date can be changed
  freely; if that reorders the places, the app says so and saves it.
- **The map's "Year" list starts at your plan's first year.** For a place
  from before that, use "Where it's been".
- **The boundary works the same way.** If its story has to wait a
  release, the boundary's tools are switched off while a past year
  shows, and nothing is lost.
- **A report for an earlier year will draw that year's map,** once reports
  are built.
- **Until v0.5.0,** moving something replaces its place for every year, as
  it does today. The earlier place isn't lost: the app keeps it in its
  history, and you can put it back afterward.

## 9. Proposed requirement text

For the owner's requirements doc, at the next re-export. New IDs continue
the MAP series after MAP-14 (the overview, O17). MAP-15 and MAP-17 are
reworded in this revision for O50.

| ID | Requirement | Release |
| --- | --- | --- |
| MAP-15 | The map keeps where each feature was over time. Saving a move or a change of shape asks whether it changed from a date (earlier dates keep the old place or shape) or was a correction. The date defaults to today and can't be in the future. | MVP |
| MAP-16 | A feature can be marked "no longer there" from a date without deleting it: it stays on earlier years' maps with its entries and photos. A feature can have a date it was put in. Deleting a feature is for mistakes and removes it from every year. | MVP |
| MAP-17 | Choosing a year shows the map of that year: each feature where it last stood that year, without features that weren't there. A past year's map can be corrected: a feature can be moved or reshaped, added, or marked as not there yet or no longer there. Each such change asks first, naming the year and the dates it changes, and changes no other date. A log entry's location on the map, and a photo with no position of its own, use the feature's place on the entry's or photo's date. Each feature lists where it has been, and an earlier place can be added, re-dated or removed. | MVP |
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
  future or outside the dates its question allows"; to its list of
  advice: "work logged on a feature for a date it wasn't on the map".
- **Data model:** MapFeature's "geometry" becomes "its places over time";
  add "FeaturePlacement: from date, geometry (or not there); belongs to a
  MapFeature" and "PropertyBoundary: from date, boundary (or none);
  belongs to a Property".

## 10. Proposed stories

For the analyst, for Sprint 5 (v0.5.0). Numbers are suggestions; S05-1 to
S05-8 keep the numbers of this design's first version, and S05-9 to
S05-12 are new. Section 11 gives the order and what can run side by
side.

Every story that adds a box, a sheet or a screen also adds it to S04-43's
guard list (6.10), keeps every button at least 48 dp (NFR-5), and uses
American spelling (O34).

*(Added 2026-12-05.)* `docs/backlog/sprint-05.md` now holds the stories
themselves. It split two of the stories below: "what a change may do",
the validations and the advice (criteria 6 to 8, the boundary's half of
10, 11 and 12 of S05-2 here) are its **S05-13**, and a past year's
"Remove" (criteria 7, 8, 11 and the second half of 10 of S05-11 here) is
its **S05-14**. Its S05-15 to S05-17 are the three small map items of
section 11. This section keeps its own criterion numbers; where a
criterion changed on 2026-12-05 it says so, and section 13 gives the
backlog's number and the edit to make there.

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
   transaction, the placement's id derived. It can carry the first
   placement's date and a "not there" row with its date (S05-5, S05-11),
   all in the same transaction. Every write to a placement or a boundary
   row goes through the write path, and afterward the derived column
   equals the latest row's shape: for a feature, the latest with a shape;
   for the boundary, the latest row's, null included. `[unit]`
5. A source scan fails when `map_features.geometry` or
   `properties.boundary` is written anywhere but through `setDerived`.
   `[unit]`
6. Deleting a feature gives its placements its `deleted_at`. `[unit]`
7. Drawing a property's first boundary writes the row with the derived
   id, and restores that row when it was deleted. `[unit]`
8. Reading never throws on a row: an unreadable shape, a date that isn't
   a date, or a row with no date and no shape (D16). The repositories
   hand out each feature with its live placements, and each property with
   its boundary rows. `[unit]`
9. Until the screen stories change their callers, `setGeometry`
   (`map_feature_repository.dart:192`), `setBoundary` and `clearBoundary`
   (`property_repository.dart:490`, `:516`) keep their behavior: the
   first two change the latest row's shape (or write the boundary's first
   row), and `clearBoundary` soft-deletes every boundary row. So the
   existing map, entry and photo tests pass
   unchanged, except those that pin a `changes` row for
   `map_features.geometry` or `properties.boundary` (S03-7 AC17; for
   example `test/core/data/map_history_round7_qa_test.dart` and the
   registry tests), which now expect it on the new tables' rows, each
   with a dated note. `[unit]` `[widget]`

### S05-2 Places over time: the rules

Traces to MAP-15 to MAP-18, D2, D37, D38, D40 (proposed), NFR-15, O50.
Pure Dart; no screen. It doesn't need S05-1.

Criteria must pin:

1. The order of placements, with the same-date tie, and each place's
   first and last day. `[unit]`
2. The place on a date: before the first dated placement, on a move's own
   day, between moves, after "gone", after being put back. `[unit]`
3. Today's map: the latest placement; a "gone" feature isn't on it.
   `[unit]`
4. A year's map: moved in June (the new place); taken down in June (on
   that year's map, off the next); put in during the year; not there at
   all that year; a year before the first dated placement; the current
   year; a year after today's. `[unit]`
5. Each resolver returns the place shown with every feature: its id, its
   dates, whether it is the first, and whether anything comes after it.
   `[unit]`
6. What a change may do (6.3's table): for today, a past year, the
   current year and a date; for a place that ends inside the year, runs
   past it, runs until today, is the only one, is the first, and is
   followed by "not there". Each answer's default date and limits, with
   today passed in. `[unit]`
7. The dates a change will alter, and the years' maps among them, for
   every answer. Applying the answer to the rows changes the place on
   exactly those days and no other; a test checks it day by day over
   generated histories. `[unit]`
8. The plain case for today's view (6.3). `[unit]`
9. "Show" (6.3's table), every row, as a function beside today's
   `showing`, so no screen changes until S05-3 moves the callers to it.
   `MapFilter` gains "only features with work logged": it is written to
   the filter's text as `onlyWithWork`, a JSON boolean, after the four
   existing keys; only `false` reads as off, and a missing key or any
   other value reads as on. The four existing keys keep their names,
   value types and meaning (D6), pinned by two cases: v0.4.0's text for a
   filter, written in the test as a literal, reads as the same filter
   with the switch on; and the new text for that filter, with
   `onlyWithWork` taken out, has the same four keys and values as the
   literal. Equality and the default filter take the switch into
   account. Tests that pin the filter's exact text change, with a dated
   note. `[unit]` *(Changed 2026-12-05: "an older build ignores it"
   couldn't be tested; 6.3 says why this is the same promise.)*
10. The boundary on a date and in a year, and what a change to it may do,
    by the same functions. `[unit]`
11. The validations of 6.3, each with its message, as functions the forms
    and repositories both call. `[unit]`
12. The advice of 6.3, as `Advice`, with its counts. `[unit]`
13. `core/domain/` stays pure, and no rule reads a clock. `[unit]`

### S05-3 The year's map

Traces to MAP-9, MAP-17, S04-31, S04-38, D37, O49 (questions 3 and 4).

Criteria must pin:

1. With a year chosen, each feature is drawn where it last stood that
   year, and features that weren't there aren't drawn. With "Any year",
   today's map. With the current year, today's map and what was taken
   down this year. `[widget]`
2. "Only features with work logged" is on by default and behaves as MAP-9
   does today; off, everything that was there shows. It is saved with the
   filter, and a filter saved before it reads as on. A save that fails
   says so and the map stays (S04-34 AC6). The helper under "Year"
   reads "Shows where things were that year.", and the switch is
   disabled, with its value kept, while "Any year" is chosen (6.11).
   `[unit]` `[widget]`
3. The legend and "Showing 8 of 12 features" follow the view's features.
   When the view shows nothing, the camera starts where today's map
   would, and the empty card shows only for a property with nothing in
   any year (S04-4 AC5, S04-35 AC6). Changing the year doesn't move the
   camera. `[widget]`
4. The boundary drawn is that year's. `[widget]`
5. While a past year shows, one card reads "Showing the 2023 map" with
   "Show today", and holds the count and "Clear" too when the filters
   hide something. It stays while a tool runs. It doesn't show for "Any
   year" or the current year. "Show today" saves the filter with "Any
   year" and keeps the other filters; a failed save says so. `[widget]`
6. The feature's sheet shows the feature as the view draws it: its
   measurement, and "Here since …", "Here from … to …" or "Removed …".
   "Move" and "Edit shape" start from that shape. If the view changed
   while the sheet was open, nothing starts. `[widget]`
7. Until S05-10 and S05-11 are built (and S05-8 for the boundary),
   "Add", "Move", "Edit shape", "Remove" and the boundary's tools are off
   while a past year shows, with one line (6.11: "This map can't be
   changed yet."; for the boundary, "The boundary can be changed on
   today's map.") and "Show today". This is the
   starting state those stories replace, so no commit lets a past year be
   changed without its box. `[widget]`
8. "Show" on a hidden feature, from the snackbar and from the sheet's
   line, follows 6.3's table. S04-31's and S04-38's tests for a feature
   with no work in the chosen year change, with a dated note. `[widget]`
9. An unreadable shape in the year's placement lists the feature and
   doesn't draw it, as today (D16). `[widget]`

### S05-4 "It moved" or "Fix position"

Traces to MAP-15, D35, D40 (proposed), NFR-5, O49 (questions 1 and 2).
Today's map only; S05-10 does a past year.

Criteria must pin:

1. "Move Feeder 4 here?" offers "It moved" and "Fix position", each at
   least 48 dp, with the lines of 6.1. "It moved" adds a placement from
   today; "Fix position" changes the shown placement's shape. `[widget]`
2. "Change date" under "It moved" takes a date after the current place
   began, up to today; other days aren't offered. The advice line shows
   how many entries in the dates that change will show the feature at
   the new place (6.3, 6.11). `[widget]`
3. "Edit shape" on a line or an area asks "It changed" or "Fix the
   outline" on Save, after the full shape check and only when the shape
   changed. `[widget]`
4. On the day a feature was added, and on the day of its latest move, the
   dialog is today's and the save is a fix. `[widget]`
5. After "It moved", today's map shows the new place, last year's map the
   old one, and the map on a date before the move (S05-12's route, with
   that date) shows the old place. `[widget]` *(Changed 2026-12-05: the
   entry's own link gets its date in S05-7, which is built beside this
   story. So S05-4 needs S05-12, and the entry's tap is proved in S05-7's
   criterion 1.)*
6. The answer is used only while the same property is current and the
   same point is being moved or the same edit is running (6.10). A
   refused write shows "The point couldn't be moved." or the shape's
   message, and the tool goes on with the drag kept. `[widget]`
7. While Save's question shows, "Cancel" returns to the edit with its
   moves; a tapped reminder asks "Discard changes to this shape?", and
   "Discard" ends the edit, closes the question and writes nothing; Save
   is disabled only while the write runs (S04-33 AC3 and AC4). `[widget]`
8. With the current year chosen in "Filters", a feature on today's map
   gets the same two answers. One taken down earlier this year, which
   that map still shows, gets "Fix position" alone, with the dates of
   the place shown. `[widget]`
9. On the phone: move a point with "Use my location" and choose "It
   moved" with gloves on. `[manual]`

### S05-5 "No longer there", and "On the property since"

Traces to MAP-16, D38, O49 (questions 5 and 6). Today's map only; S05-11
does a past year.

Criteria must pin:

1. The sheet's button reads "Remove" and opens "Remove Feeder 4?", which
   offers "No longer there", with a date after the current place began
   and up to today, and "Delete", each with its line (6.11). `[widget]`
2. "No longer there" keeps the feature, its entries and its photos; it is
   off today's map and on the maps of the years it was there. `[widget]`
3. "Delete" closes the box and opens today's "Delete Feeder 4?" dialog,
   with its sentences and buttons unchanged; from there it behaves as
   today (S03-10 AC6, S03-17 AC5, S04-36 AC3), and "Cancel" returns to
   the sheet. `[widget]` *(Changed 2026-12-05; 6.1 says why the dialog
   stays.)*
4. The feature's form has "On the property since", optional. With a date,
   the feature isn't on earlier years' maps. It counts for "Discard
   changes?" (D31). On an existing feature it changes the first place's
   date, with 6.3's advice when it passes a later place's date.
   `[widget]`
5. A removed feature's sheet says "Removed Jun 2, 2026" and offers "It's
   back". Its box, "Put Feeder 4 back on the map?", has "From today.
   Earlier dates don't change.", "Change date" (after the "not there"
   date, up to today), the maps that change, "Put it back" and "Cancel".
   "Put it back" adds a placement from that date with the shape the
   feature last had, and "Feeder 4 is back from Dec 5, 2026." shows.
   This story builds it where its own scope shows a removed feature: with
   the current year chosen in "Filters". `[widget]` *(Changed 2026-12-05:
   "reached from an entry or an earlier year" named sheets whose tools
   are off until the past-year stories. Those turn the same button and
   box on there: S05-11's criterion 10.)*
6. A failed or refused write shows over the sheet, which stays open
   (S04-34 AC7); the sheet closes only while its route is current
   (D04-17). `[widget]`

### S05-6 "Where it's been"

Traces to MAP-17, D35, D40 (proposed), O49 (question 8).

Criteria must pin:

1. A feature's sheet lists its places, newest first, each with its dates
   ("Since Jun 14, 2024", "Jun 14, 2022 to Jun 13, 2024", "Until Jun 13,
   2022", "In every year", "Removed Jun 2, 2025"), and "Show" on each
   row with a shape this version can read. "Show" shows that place: on
   the view already on screen when it has the feature at that place (for
   the current place, today's map, with no visit), and otherwise on the
   map on that place's last day (S05-12). `[widget]` *(Changed
   2026-12-05, with criteria 4, 5 and 7; 6.1's "Where it's been".)*
2. "Add an earlier place": the day it moved from there (up to today, and
   before the next move), then the place (a point is placed; a line or
   area starts from the earliest shape). It is the same write as "It
   moved later" (S05-9): the new placement takes the earliest
   placement's date, or none, and the placement that was earliest gets
   the day of the move, in one transaction. `[widget]`
3. "Change date" takes any day up to today. A date that passes or equals
   another place's shows 6.3's advice and saves. "Remove this change";
   the only placement with a shape can't be removed. `[widget]`
4. "Fix position" (or "Fix the outline") on a row shows that place as
   "Show" does, with "Move" (or "Edit shape") started for a fix. Whatever
   the view, the box offers that one answer with the row's dates and the
   maps that change (S05-10's criterion 8), and saving changes that
   row's shape only. On the current place that is today's map with "Fix
   position" alone, not "It moved". `[widget]`
5. Two placements with one date show the one that doesn't count as
   "Replaced: another place has the same date.", with "Remove this
   change" only. `[widget]`
6. Failures show over the sheet (S04-34 AC7). `[widget]`
7. A "Removed" row, and a row whose shape this version can't read, have
   no "Show" and no "Fix position"; they have "Change date" and "Remove
   this change". After "Remove this change" on a "Removed" row the
   feature is on the map again from that date, at the place before. A
   row with a shape has "Remove this change" only when another row has
   a shape. `[widget]`

### S05-7 Entries and photos use the place on their date

Traces to MAP-5, MAP-17, PHO-2, D37, O18.

Criteria must pin:

1. An entry's "Location on map" carries the entry's start date
   (`entry_screen.dart:496`, `:513`). The feature opens where it stood
   that day (S05-12). `[widget]`
2. The entry form's picker lists the features there on the entry's date
   first and the others under "Not there on that date". Changing the
   entry's date regroups them. `[widget]`
3. An entry that names a feature for a date it wasn't there shows the
   advice and saves. Its "Location on map" opens as S05-12's criterion 2
   says for a feature that wasn't there on the date: where it is now, or
   where it last stood, with "It wasn't on the map on Mar 3, 2021." on
   its sheet. `[widget]` *(Changed 2026-12-05: what opens is S05-12's
   alone.)*
4. A photo with no position of its own shows its feature's place on the
   photo's date (taken, else the entry's start date, else the day it was
   added), in the entry and in the photo viewer. `[unit]` `[widget]`
5. The links themselves don't change: `entry_features` rows are as
   before. `[unit]`

### S05-8 The boundary by date

Traces to MAP-6, MAP-18, LOG-14, D36, D37, D40 (proposed), O49
(question 7). It can slip one release with no schema change: S05-3's
criterion 7 then stays in force for the boundary, so its tools are off
while a past year shows.

Criteria must pin:

1. Saving an edited boundary asks "The property changed" (a date up to
   today) or "Fix the outline"; not on the day it was first drawn.
   `[widget]`
2. "Delete boundary" asks "No boundary from" a date, or "Remove it from
   every year". `[widget]`
3. "Logged on site" for an entry uses the boundary on its start date: an
   entry logged in a pasture later sold still reads "Logged on site", on
   the Entry screen, in the entry form and for a photo's fallback.
   `[unit]` `[widget]`
4. The boundary sheet shows the acreage of the boundary in view. "Use the
   boundary's acreage?" and "Use as total acres" are offered only when
   today's boundary is the one changed or shown. `[widget]`
5. On a past year's map (6.5's table): "Edit shape" asks "It changed
   later" or "Fix the outline" under "Change the 2023 map?"; "Delete
   boundary" offers "No boundary yet", "No boundary from" and "Remove it
   from every year"; "Draw boundary" on a year with none asks "Add to
   the 2023 map?" with its dates. Each names the dates it changes.
   `[widget]`
6. The overview's point, "Place on map" and saved imagery use today's
   boundary, unchanged. `[unit]`
7. The "only while current" checks of D04-13 and D04-14 hold with the new
   boxes: with another property made current while a box or the sheet is
   open, nothing is written to either property and no offer shows.
   `[widget]`

### S05-9 Changing a place: the writes (new)

Traces to D5, D11, D35, D36, D38, D40 (proposed), S04-34. Plumbing: every
screen story calls these, so they are built once.

Criteria must pin:

1. One function per change, each in one transaction, for a feature's
   placements and for boundary rows: fix a place's shape; "it moved" (a
   new row from a date); "it moved later" and "add an earlier place" (a
   new row that takes a place's date, and that place takes the move's
   date); set a place's date ("It wasn't there yet", "On the property
   since", "Change date"); "not there from" a date; "it's back"; remove a
   row. `[unit]`
2. Each names the placement by id and the dates the user was shown (its
   own date and the next place's). When the stored rows no longer match,
   it throws a `StateError` and writes nothing (D40). So does a change to
   a feature that is deleted or gone. `[unit]`
3. Each runs 6.3's validations before writing and throws an
   `ArgumentError` when one fails (D11). `isWriteRefusal` is true for
   every refusal here. `[unit]`
4. After each, the derived column is right, the row is stamped, and
   `changes` holds one row per field changed, with the earlier shape
   (M10). `[unit]`
5. Applied to stored rows, each changes the place on exactly the days
   S05-2's function names. `[unit]`

### S05-10 Fixing a past year's map: "Move" and "Edit shape" (new)

Traces to MAP-15, MAP-17, D35, D40 (proposed), O50, NFR-5.

Criteria must pin:

1. While a past year shows, "Move" on a point ends in "Change the 2023
   map?", which says the year is being changed and offers "Fix position"
   with the dates of the place shown, in 6.1's words for each case: both
   dates; until today, with "Today's map changes too."; the only place.
   It lists the years' maps that change. `[widget]`
2. "It moved later" is offered when the place shown runs past the year,
   with "Change date" from Jan 1 of the next year to the place's last day
   or today, and its line names the dates that change and says later
   dates don't. Where the place ended inside the year it isn't offered,
   and one line says why. `[widget]`
3. After "It moved later": the year's map and earlier ones in the named
   dates show the new place; the next year's map, today's map and the
   derived column are unchanged; the map on a date before the move
   (S05-12's route) shows the new place and on a date after it the old.
   `[widget]` *(Changed 2026-12-05, as S05-4's criterion 5.)*
4. After "Fix position": every date the box named shows the new place and
   no other date does. `[widget]`
5. A feature that moved within the year: "Move" changes the later place,
   and the box names its dates. `[widget]`
6. "Edit shape" on a line or an area asks "It changed later" or "Fix the
   outline" the same way, on Save. `[widget]`
7. The map stays on the year, the camera doesn't move, and a message
   repeats the dates. `[widget]`
8. The map on a date offers "Fix position" and "Fix the outline" only,
   with the dates of the place shown and the maps that change, under the
   tool's own title (6.11). So does a tool started for a fix from "Where
   it's been", in any view (S05-6). `[widget]`
9. S05-4's criteria 6 and 7 hold for these boxes. With the place's dates
   changed while the box was open (rows written directly in the test),
   the write is refused, the tool's own message shows ("The point
   couldn't be moved."), nothing changes, the tool goes on with the drag
   kept, and the next box names the dates as stored now (D40). `[widget]`
   *(Changed 2026-12-05: no new message; 6.10.)*
10. On the phone: the box at the largest text size on a small screen;
    every answer and "Cancel" can be reached. `[manual]`

### S05-11 A past year's map: "Add" and "Remove" (new)

Traces to MAP-16, MAP-17, D35, D38, D40 (proposed), O50, D31, S04-47.

Criteria must pin:

1. "Add" while a past year shows opens the form with "When was it
   there?": "On the property since" filled with Jan 1 of that year (it
   can be cleared), "Still there today" on, and with it off "Taken down
   on" filled with Jan 1 of the next year. A line under them says which
   maps the feature will be on, and shows the advice when the dates keep
   it off the year shown. `[widget]`
2. The dates block when in the future or when "Taken down on" isn't after
   "On the property since". `[widget]`
3. Save, with the fields valid, asks "Add to the 2023 map?" with the
   dates and the maps. "Add" writes the feature and its rows in one
   write; "Cancel" returns to the form. While the box shows the form
   isn't busy: Back closes the box, nothing says "Saving…", and a tapped
   reminder isn't dropped (S04-47, 6.10). A second box can't open.
   `[widget]`
4. The filled-in dates are part of the form's snapshot: an untouched form
   closes with no "Discard changes?", and a changed date asks (D31).
   `[widget]`
5. After saving, the map stays on the year. A feature the view hides
   says so with "Show", which follows 6.3's table (the switch goes off
   and the year stays). `[widget]`
6. The route's year: one that isn't a past year the app offers opens
   today's form (S04-30's rule for `accuracy`). `[unit]`
7. "Remove" while a past year shows offers "It wasn't there yet", "No
   longer there" and "Delete", in that order, each with its line, date
   and limits (6.1), under a title that names the year. An answer that
   doesn't apply isn't offered, and one line says why (6.11). "Delete"
   opens "Delete Feeder 4?", as on today's map. `[widget]`
8. After "It wasn't there yet": the feature is off that year's map and
   earlier ones and unchanged from the date on; entries before the date
   show the advice. After "No longer there" from Jan 1 of the year: off
   that year's map and later ones, today's included; from a date inside
   the year: still on that year's map, marked "Removed …". `[widget]`
9. The form opened from a past year by "Edit" says "Name, type, activity
   and notes are the same in every year." `[widget]`
10. On the map on a date, "Add" isn't offered, and "Remove" offers what
    today's map would. On a past year and on a date, a sheet that says
    "Removed …" offers "It's back" with S05-5's box, unchanged: its own
    title, not "Change the 2023 map?", and the maps that change.
    `[widget]` *(Changed 2026-12-05; the draft's Q208.)*
11. S05-5's criterion 6 holds for these answers. `[widget]`

### S05-12 The map on a date (new)

Traces to MAP-5, MAP-17, D25, D28, D37; H9.

Criteria must pin:

1. The Map route can carry a date with its feature
   (`AppRoutes.mapFeature`, `app_routes.dart:29`). A date that isn't a
   real date, or is in the future, reads as none. `[unit]`
2. What a route with a feature and a date opens follows 6.1's "What an
   entry's link opens", every row: the same placement as the saved view
   (today's map, or the year chosen in "Filters") opens as today (S03-10
   AC9); another place, or a feature the saved view doesn't have, opens
   a visit to that date, with every feature and the boundary as they
   stood that day, the camera on the feature and its sheet open; a
   feature that wasn't there that day opens where it is now or last
   stood, as today or as a visit to that place's last day, with "It
   wasn't on the map on Mar 3, 2021." on its sheet; a deleted feature
   opens nothing. For a feature moved in June, a February date opens on
   the old place and a July date on the new. With 2023 chosen in
   "Filters" and a feature moved in 2024, a 2026 date opens a visit, not
   the 2023 map. `[widget]` *(Changed 2026-12-05; the draft's finding 2
   and Q209.)*
3. A card reads "Showing the map on Feb 3, 2023" with one button: "Show
   today", or "Show 2024" when a year is chosen in "Filters". The year
   in "Filters" doesn't apply during the visit; the other filters do.
   Nothing is saved. `[widget]`
4. The visit ends with its button, when another property becomes current
   (D25), and when the overview opens (D28). A Map route that names a
   feature still ends the overview. `[widget]`
5. Until S05-10 and S05-11 (S05-14 in the backlog), "Move", "Edit
   shape" and "Remove" are off during a visit, as S05-3's criterion 7.
   "Add" and the boundary's tools are never offered during one.
   `[widget]`

### Also for the analyst

- **Open questions:** section 8's questions 11 to 13, with the
  recommendations as the assumptions in use. All three are screen choices
  and can change with no data change. If the owner turns 11 down, S05-10
  loses criteria 2 and 3 and nothing else moves. If the owner turns 12
  down, S05-11's criterion 7 loses its first answer.
- **D40 is proposed, not accepted.** `decisions.md` says no story follows
  a decision until it is accepted (Q181). The boxes and the dates they
  name rest on O49 and O50, which are accepted. What rests on D40 alone
  is the write's check against the dates the user was shown (S05-9's
  criterion 2, and the second sentence of S05-10's criterion 9). If D40
  isn't accepted when S05-9 starts, the main session asks the owner;
  nothing else waits for it.
- **The sync design pass (O6)** should take D35 to D38 as given, and D40
  once accepted.
- **Texts** to pin, from 6.1: "It moved", "Fix position", "It changed",
  "Fix the outline", "It moved later", "It changed later", "The property
  changed", "No longer there", "It wasn't there yet", "Remove", "It's
  back", "Where it's been", "Add an earlier place", "On the property
  since", "When was it there?", "Still there today", "Taken down on",
  "Only features with work logged", "Show today", "Showing the 2023 map",
  "Change the 2023 map?", "Add to the 2023 map?", and the lines under
  them. The four new answers' words are proposals. *(Added 2026-12-05:)*
  6.11 has every text 6.1 doesn't give exactly.
- **Tests that change:** S04-31's and S04-38's "Show" for a feature with
  no work in the chosen year (S05-3); the tests that pin `changes` rows
  for the two columns that become derived (S05-1); the tests that pin
  the saved filter's exact text (S05-2).

## 11. Sprint 5 at a glance

For the analyst. Recommendations only; the analyst and the owner decide.

**The order, with two developers at most.** Each column is built top to
bottom. Stories on one line can run at the same time. *(Changed
2026-12-05:)* the table and the list under it use the backlog's story
numbers, with its two splits (S05-13 from S05-2, S05-14 from S05-11) and
the three optional map items (S05-15 to S05-17).

| Step | Developer 1 | Developer 2 | Why this order |
| --- | --- | --- | --- |
| 1 | S05-1 Schema v5 | S05-2 Reading the map for a date or a year; then S05-13 What a change may do | S05-2 and S05-13 are pure Dart and need no table. S05-1 is alone in `database.dart`, the registry and the repositories |
| 2 | S05-9 The writes | S05-3 The year's map, with S05-15 (optional) | Both need step 1 merged. S05-9 stays in `core/data/`; S05-3 is the first to change `map_screen.dart`, `map_data.dart`, `core/data/map_filter_store.dart`, `filters_sheet.dart`, `feature_sheet.dart` and `map_overlays.dart` |
| 3 | (S05-9, if still open) | S05-12 The map on a date, with S05-17 (optional) | S05-12 changes `map_screen.dart`, `app.dart` and `app_routes.dart`, and gives the feature's sheet its "It wasn't on the map on …" line, so it follows S05-3 in the same column |
| 4 | S05-4 "It moved" or "Fix position"; then S05-16 (optional) | S05-7 Entries and photos | From here Developer 1 has `map_screen.dart` and `move_point.dart`. S05-7 is in `features/log/`, `core/data/photo_providers.dart` and the photo viewer; it no longer decides what a link opens |
| 5 | S05-10 A past year's "Move" and "Edit shape" | S05-5 "No longer there" and "On the property since" | S05-10 builds on S05-4's dialog. S05-5 is in `feature_sheet.dart`, `feature_form_screen.dart` and `feature_details.dart` |
| 6 | S05-8 The boundary by date | S05-11 A past year's "Add"; then S05-14 A past year's "Remove" | S05-8 reuses S05-10's boxes and changes `boundary_sheet.dart`, `_saveEdit`, `_saveBoundary` and the "Logged on site" readers S05-7 has finished with. S05-11 waits for S05-10 to merge. Its small change in `map_screen.dart` (the route's year in `_pushForm`, the message in `_announceAdded`) is in other functions than S05-8's; the second to merge takes the first. S05-14 is in `feature_sheet.dart` after S05-5 and S05-11 |
| 7 | S05-6 "Where it's been" (whoever is free) | — | It changes `feature_sheet.dart` after S05-5, S05-11 and S05-14, and `map_screen.dart` after S05-8 |

- **What depends on what** *(completed 2026-12-05; the draft's findings 1
  and 6)*:
  - S05-13 needs S05-2.
  - S05-9 needs S05-1 and S05-13.
  - S05-3 needs S05-1 and S05-2.
  - S05-12 needs S05-3.
  - S05-7 needs S05-12.
  - S05-4 needs S05-3, S05-9 and S05-12: its criterion 5 opens the map
    on a date, and it follows S05-12 in `map_screen.dart`.
  - S05-10 needs S05-4 and S05-12: its criterion 3 opens the map on a
    date, and its criterion 8 is the date view's box.
  - S05-5 needs S05-3 and S05-9.
  - S05-11 needs S05-5 and S05-10, and S05-12 for "Add" not being
    offered on a date.
  - S05-14 needs S05-5, S05-10 and S05-12 (its date view, and "It's
    back" there).
  - S05-8 needs S05-9 and S05-10.
  - S05-6 needs S05-9, S05-10 and S05-12.
  - S05-15 goes with S05-3, S05-16 after S05-4, S05-17 with S05-12.
- **Every commit is safe.** S05-3 and S05-12 land with the tools off on a
  past year and on a date; S05-10, S05-11, S05-14 and S05-8 turn them
  on, each with its box. If one of those slips, the past year is for
  looking in that respect, and nothing changes silently.
- **What can slip without a schema change:** S05-8 (the boundary's
  tools stay off on a past year), then S05-6 (the year's map already
  covers most back-filling), in that order. S05-10, S05-11 and S05-14
  are what O50 asked for and shouldn't slip.
- **S04-50** *(added 2026-12-05)* **doesn't carry over:** QA round 31
  passed it, so it goes out with v0.4.0. Had it failed, it would have gone
  first, at step 1 or 2, under its own number: its fix lay in
  `features/map/overview_map.dart` or the surface's start
  (`core/map/surface/flutter_map_surface.dart`), which no Sprint 5 story
  changes except S05-17 (optional, step 3: the fit's padding).
- **D04-19, if its fix is put off to v0.5.0** *(added 2026-12-05)*: it is
  in the Log work form (`features/log/entry_form_screen.dart`), so it
  goes in before S05-7 (step 4), the first Sprint 5 story in that file,
  and needs none of them.

**The schema v5 migration's place.** It is S05-1, first, and Sprint 5's
only schema change (D9: one per sprint).

- The steps, as S04-2 did for v4: add the two tables to
  `core/data/tables/` and the database, raise `schemaVersion`
  (`database.dart:66`) to 5, run `dart run drift_dev make-migrations`
  (it writes `drift_schemas/app_database/drift_schema_v5.json` and
  regenerates `database.steps.dart` and `test/drift/app_database/generated/`),
  write `_from4To5` and add it to `stepByStep` (`database.dart:232`),
  then the registry and
  `dart run build_runner build --delete-conflicting-outputs`.
- Tests: the generated schema check for 4 to 5 and a data test as S05-1's
  criterion 2 (beside `migration_v3_to_v4_test.dart`). O15 asks for no
  more before v1.0: no copy of the file first, and no tests that stop
  the upgrade at every statement.
- **Anything else in Sprint 5 that needs a table or a column must join
  `from4To5`, and be designed before S05-1 starts.** None is recommended
  (below).

**What else is a candidate for Sprint 5.**

| Candidate | From | Recommendation |
| --- | --- | --- |
| A sign that the map's status cards scroll when they're cut | `sprint-04.md`'s out of scope table ("the next pass on the map's overlays") | **With S05-3** (the backlog's S05-15). S05-3 adds the year's card to those cards, so this is that pass (6.10). Its form is below |
| "Go to my location"'s failure messages after the Map tab is left (`_goToMyLocation`, `map_screen.dart:987`, checks `mounted`, not `_showing`) | The same table ("the next change to the property map's location requests") | **A small story in Developer 1's column,** after S05-4, which is in the same file |
| A feature opened from an entry centered above its sheet | The same table ("the map's next pass on the camera") | **With S05-12,** which changes `_focusOnce` (`map_screen.dart:347`) |
| Restoring a deleted map feature, with LOG-10 (restore deleted entries for 30 days; Next) | `sprint-03.md`'s out of scope table; the out of scope row on how a restore numbers photo rows | **Not Sprint 5 unless the owner asks.** It fits (placements share their feature's `deleted_at`, no schema), and it would soften "Delete is for mistakes". But it is a Next item with an open point of its own (observation 39) |
| The annual report (RPT-1 to RPT-5, RPT-9 to RPT-11; MVP) | Requirements; `sprint-03.md` ("Reports sprint") | **Design it during Sprint 5, build it in Sprint 6.** It is the largest MVP piece not started, it needs a table (RPT-5, RPT-10: a second schema change, so not this sprint), and CLAUDE.md asks for an architect pass on reports first. That pass can start once S05-2's rules are merged, and settles H7 |
| CSV export (RPT-4; MVP) | Requirements | **With the report design,** so the CSV, the report and the later Activity Log Sheet (SYN-8) share one list of columns |
| Census basics (CEN-1, CEN-3, CEN-4, CEN-6 to CEN-8; MVP) | Requirements; `sprint-03.md` ("With census (later)") | **Not Sprint 5.** It needs tables and a data model pass. A spotlight run reads its route on the run's date (D37), so it builds on Sprint 5 |
| Sign-in and Drive sync (USR-3, SYN-2 to SYN-7, SYN-11; MVP) | `sprint-04.md`'s out of scope table and "Planned so far" | **Not Sprint 5.** It waits for the owner's Google Cloud setup (Q96), the spike (S03-27) and the sync design pass. O49 puts the map's history before it |
| Importing a boundary or features (MAP-7; Next) | Requirements | **After v0.5.0.** It should write placements from the start (6.8). GeoJSON needs no new package; KML needs an XML parser, which the package policy sends to the owner first |
| Entry search and filters (LOG-11), version history (PLN-10), one-tap logging from a reminder (LOG-4); all Next | Requirements | **Not yet.** None needs a schema change, but MVP's gate (a full year logged and reported) is still short of reports, census and sync |
| "Ready for v1.0" migration safety (O15, D9) | `sprint-03.md`'s out of scope table | **Not yet:** the sprint of the release before v1.0 |

So the recommended Sprint 5 is the twelve stories above (fourteen in the
backlog, with its two splits), the three small map items that share
their files, and, beside the build, the architect's design pass for
reports.

**The form of S05-15's sign** *(added 2026-12-05; the draft's Q207)*. **A
small "More" chip at the bottom edge of the status cards, shown only
while more of them lies below.**

- *What it is.* A pill with a down arrow and "More", in the theme's
  `inverseSurface` and `onInverseSurface` (the colors a snackbar has),
  centered on the bottom edge of the cards' column, drawn once by
  `MapOverlays` over the column's scroll view (`_CardsColumn` and
  `_Scrolling`, `features/map/map_overlays.dart:302`, `:411`). The pill
  is 32 dp high inside a touch target 48 dp high and at least 48 dp
  wide (NFR-5). A tap scrolls the cards on by what shows, less 48 dp,
  or to the end if that is nearer. It shows only while the column can
  scroll further down, so it is gone when everything fits and gone at
  the end, where it would cover the last lines.
- *What it leaves alone.* It sits inside the cards' column, over cards.
  So the 48 dp square kept clear at the map's center (D03-140) and the
  bottom edge the overview's fit measures (`MapStatusCardsMeasure`,
  `map_overlays.dart:38`; S04-46, S04-50) don't change, and no more of
  the map is covered than before. The cards still scroll by dragging.
- *Measured* with the app's own themes (section 2), by WCAG's contrast
  formula:

  | Sign | Light theme | Dark theme |
  | --- | --- | --- |
  | "More" on its pill | 11.6 to 1 | 10.2 to 1 |
  | The pill against a card under it | 11.8 to 1 | 13.3 to 1 |
  | The pill against the offline banner under it | 10.2 to 1 | 7.2 to 1 |
  | A scrollbar's thumb (the draft's assumption) against a card | 1.7 to 1 | 10.6 to 1 |
  | The thumb against the offline banner | 1.5 to 1 | 5.8 to 1 |
  | The thumb against bare ground in the imagery (white) | 1.9 to 1 | 1.6 to 1 |

  Text needs 4.5 to 1 and a sign that isn't text 3 to 1. The chip passes
  everywhere because it brings its own background.
- *Why not the thumb.* The widget library's thumb on Android is 4 dp
  wide in a fixed gray (`#BCBCBC` light, `#CCCCCC` dark). It is drawn at
  the scroll view's edge, which is the 4 dp margin outside the cards,
  so what is behind it is the imagery, whatever that is. It fails in
  the light theme against a card and the banner too, and a 4 dp gray
  line is easy to miss on a phone in daylight (NFR-5).
- *Why not a fade with a chevron.* The cards are opaque and the map is
  behind them. Fading a card's last lines lets the imagery show through
  the text, and a chevron drawn on the fade has the same unknown
  background as the thumb.
- The owner needn't choose: it is one widget, nothing stored depends on
  it, and S05-15's phone check (its criterion 3) shows it on a real
  screen.

**The report and CSV design pass, beside Sprint 5** *(added 2026-12-05;
the draft's Q212)*. **Confirmed.** It is a design document,
`docs/design/reports.md`, written by the architect while the developers
build Sprint 5. It can start once S05-2 is merged, since the year's map
and the year's boundary are what the report reads (D37), and it must be
accepted before the analyst writes any report or CSV story for Sprint 6.
It changes no code and adds nothing to schema v5. It counts as one of
the two or three agents CLAUDE.md allows at once.

Before any report story is written, it must decide:

1. **What a report is in the database** (RPT-5, RPT-10): the table or
   tables that hold a year's written answers and the record of each PDF
   built (date, plan version, app version); their ids, merge fields and
   registry roles (D1, D5, D8); and how one year's answers start from
   the last. This is Sprint 6's one schema change (v6), so everything
   the report and the CSV need stored has to be in it.
2. **Live or frozen** (H7): whether a year's report is worked out from
   today's rows each time, or keeps the property's acres, owners and
   account numbers as they were when it was built. Places, the boundary
   and plan versions already answer for a year.
3. **How TPWD's form gets into the PDF** (RPT-2, RPT-9). Whether the
   current PWD-888 has fillable fields is still unchecked (the
   requirements' note of 2026-11-29). The choices are filling the
   official file, drawing answers over its pages, or laying the form out
   afresh. Which of the approved packages can do each (`pdf`,
   `printing`, `pdfrx`) is for the pass to check, by a small spike,
   before it chooses. With it: whether the form ships as a data file
   with its terms and revision (D13, D39), and which fields the app
   fills and which it leaves. It probably ends in one question for the
   owner: must the first pages be TPWD's own?
4. **One model between the data and the page:** a pure function in
   `core/domain/` that builds a year's report from rows, with the year
   and today passed in (D2, D37), read by the review screen (RPT-9),
   the PDF and the tests alike. The PDF writer sits behind an interface
   (D10). With it, how a section with nothing behind it yet reads
   (census, section 5; expenses, RPT-7), so that adding census later
   changes no stored report.
5. **One list of columns** for the CSV (RPT-4), the report's tables and
   the later Activity Log Sheet (SYN-8): names, order, units and date
   format, permanent once people keep the files (D6). With it, the CSV's
   encoding and quoting, cells that begin with `=`, `+`, `-` or `@`, and
   what RPT-4's "census counts and harvest records" means before census
   exists.
6. **The map page** (section 6; RPT-6 is Next). Whether the MVP report
   has it, and how a `MapScene` (D21) is drawn with no screen: from the
   tile store (D20), and what shows when the property's imagery was
   never saved and there is no signal.
7. **Photos and documents in the PDF** (sections 4, 7 and 8): which
   photos go in ("Include in report"), a file this phone doesn't hold
   (D12), attached PDFs and Word files, the PDF's size for email, and
   building it off the main thread with a way to stop.
8. **Where a built report lives before Drive** (RPT-3): on the phone, in
   backups or not, and out through the share sheet; and whether an old
   report is kept as built or built again.
9. **What blocks and what advises** (NFR-15): the report is built when
   3 of 7 isn't met, with advice; and where RPT-11's sentence goes, in
   the PDF and in About.

## 12. Left for later, and not recommended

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
- **Years before the plan on the map's "Year" list** (H11).
- **A gap in the middle of a feature's history** (taken down for a while
  between two recorded places). "No longer there" is offered only when
  nothing comes after the place shown; a gap can be made by removing and
  adding again. If the owner meets the case, it is one more row in "Where
  it's been".
- **"Add", and "It moved later", on the map on a date.** The visit is for
  one feature.
- **"Log work here" starting on a date in the year shown.** It starts at
  today, as built.
- **Undo for a past year's change.** "Where it's been" lists every place
  and can re-date or remove it.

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
- **Changing only the year shown, with rows at the year's ends** (option
  P2): it stores moves nobody stated, and is one shape per year again.
- **Saving a past year's drag as a fix without saying which dates it
  reaches** (H8).
- **Storing an entry's place on its link, or a resolved shape anywhere**
  (D7, D18): it would go stale the first time a date is corrected.
- **A CHECK tying a placement's date to its shape.** It would make them
  one merge group (D8) and lose the clean merge of 6.6.
- **Building this after sync.** See H1.

## 13. Answers to the Sprint 5 draft's questions (2026-12-05)

For the analyst. `docs/backlog/sprint-05.md` was drafted from this
design's first revision of 2026-12-05 and found gaps in it. Each is
resolved above, where it belongs; this section lists them with what the
owner still has to answer and the edit to make in the backlog. "AC"
numbers are the draft's, at `d829025`. This design doesn't edit the
backlog.

### What is left for the owner

Five answers of one word each, down from twelve questions. They are in
section 8's table: **Q201 to Q203** (yes to all three), **Q204** (accept
D40), **Q205** (yes, at the next re-export), **Q206** (yes to the texts
as written) and **Q212** (yes). Q207 to Q211 are settled in the design;
section 8 tells the owner what was chosen, in case they'd rather have it
otherwise. None of the twelve changes what is stored.

### The questions

| # | Resolution | Still needs the owner? | Edit in `sprint-05.md` |
| --- | --- | --- | --- |
| Q201 | Unchanged: offer "It moved later" beside "Fix position" (section 8, question 11) | **Yes.** Recommended: yes | None |
| Q202 | Unchanged: "It wasn't there yet", first under a past year's "Remove" (question 12) | **Yes.** Recommended: yes | None |
| Q203 | Unchanged: "On the property since" Jan 1 of the year, "Still there today" on (question 13) | **Yes.** Recommended: yes | None |
| Q204 | D40 stands as proposed (section 7). What its refusal shows changed: the tool's own message, not a new one (6.10) | **Yes.** Recommended: accept | S05-10 AC10, under finding 7 below. The "Waits for D40" marks stay |
| Q205 | Unchanged: nothing in this revision alters section 9's text | **Yes,** at the re-export. Recommended: yes | None |
| Q206 | Every text now has exact words, in 6.1 or 6.11. Of the draft's twelve "Proposal" rows, seven are confirmed as written and five change (the line under "It's back", the line while a tool is off, the maps line, the refused write's message, the validations' messages); finding 7 lists them | **Yes,** as one answer. Recommended: yes | Reword Q206 to "Use the texts of design 6.1 and 6.11 as written? Any one can change later." In "Texts and labels", the Source of every "Proposal" row becomes "Design 6.11", after finding 7's changes |
| Q207 | A "More" chip at the bottom edge of the cards' column, 48 dp to touch, in the snackbar's colors (section 11 has the measurements). Not the scrollbar's thumb: 1.7 to 1 against a card in the light theme | No | S05-15 AC1: replace "(Q207's assumption: the scrollbar's thumb stays visible while the column overflows)" with "a "More" chip at the column's bottom edge (design 11): a down arrow and "More" in `inverseSurface` and `onInverseSurface`, in a touch target at least 48 dp high and wide; it doesn't show when everything fits or the column is at its end". Add an AC: "Given the chip, when it is tapped, then the cards scroll on by what shows, less 48 dp, or to the end; they still scroll by dragging; a screen reader reads "More messages". [widget]". To AC2 add: "the square kept clear at the center and the bottom edge `MapStatusCardsMeasure` reports are as before (S04-46's and S04-50's tests pass unchanged)". Drop Q207 from the traces; mark its row "Answered by the design" |
| Q208 | "It's back" is offered by 6.3's rule in every view, always in its own box, "Put Feeder 4 back on the map?" (6.1). It is not an answer under "Change the 2023 map?" | No | Finding 3 below |
| Q209 | The link opens the feature where it is now or last stood, as today or as a visit to that place's last day, with the line. No "Show" (6.1, "What an entry's link opens") | No | Finding 2 below |
| Q210 | "Delete" in the "Remove" box opens today's "Delete Feeder 4?" dialog, unchanged (6.1). This reverses the draft's assumption | No. The owner can say "one box" to have the draft's way | Finding 5 below |
| Q211 | The current place opens no visit; "Show" shows today's map. "Fix position" from the list asks that one question in every view, so today's "It moved" isn't offered there (6.1, "Where it's been") | No | Finding 4 below |
| Q212 | Confirmed: `docs/design/reports.md`, beside Sprint 5, from S05-2's merge, accepted before any report or CSV story is written. Section 11 lists the nine things it must decide | **Yes.** Recommended: yes | To Q212's assumption add: "It must be accepted before any report or CSV story is written; design 11 lists what it decides." |

### The findings

**1. S05-4 AC5 and the entry's date.** Confirmed as the analyst wrote it:
the criterion opens S05-12's route with a date, and the entry's own tap
is proved in S05-7 AC1. It makes S05-4 depend on S05-12, which the build
order already respects. The same wording is right in S05-10 AC3. *Owner:
no. Edit:* in "What depends on what", "S05-4 needs S05-3 and S05-9."
becomes "S05-4 needs S05-3, S05-9 and S05-12."

**2. What opens when the feature wasn't there on the entry's date
(Q209).** One rule, in S05-12 alone (6.1, "What an entry's link opens").
S05-7 only adds the date to the link, and the advice. The rule also
compares with the saved view, which is a year's map when a year is
chosen, not always today's. *Owner: no. Edits:*

- S05-12 AC2 becomes: "Given a route with a feature and a date, then
  what opens follows design 6.1's "What an entry's link opens", where
  the saved view is what the Map tab would show with no visit (today's
  map, or the year chosen in "Filters"). (a) The feature was there on
  the date and the saved view has it at that same placement: the map
  opens as today (S03-10 AC9, S04-31), with no card. (b) It was there at
  another place, or the saved view doesn't have it: the Map tab shows
  every feature and the boundary as they stood that day, centers on the
  feature and opens its sheet. (c) It wasn't there on the date: it opens
  at its latest place with a shape, as today when the saved view has it
  at that place and otherwise as a visit to that place's last day, and
  its sheet shows "It wasn't on the map on Mar 3, 2021." (d) A deleted
  feature opens nothing. For a feature moved in June, a February date
  opens on the old place and a July date on the new one; with 2023
  chosen in "Filters" and a feature moved in 2024, a 2026 date opens a
  visit, not the 2023 map. [widget]"
- S05-12's notes: delete the bullet that begins "A feature that wasn't
  there on the route's date isn't drawn"; add `features/map/feature_sheet.dart`
  (the line) to its files.
- S05-7 AC3's last sentence (from "Its "Location on map" opens") becomes:
  "Its "Location on map" opens as S05-12 AC2 (c) says, with "It wasn't
  on the map on Mar 3, 2021." on the sheet. [widget]" Drop Q209 from its
  traces.
- "Texts and labels": the row for "It wasn't on the map on Mar 3, 2021."
  names S05-12 and S05-7.
- Q209's row: "Answered by the design (6.1)."

**3. "It's back" outside today's map (Q208).** By 6.3's rule in every
view, in a box of its own (6.1). 6.1's past-year table leaves it out on
purpose: it isn't a correction of the year shown. The first revision's
S05-5 criterion 5 named sheets whose tools were off; corrected in
section 10. *Owner: no. Edits:*

- S05-5 AC5 becomes: "Given a feature taken down earlier this year, shown
  with the current year chosen in "Filters", then its sheet says
  "Removed Jun 2, 2026" and offers "It's back". Its box, "Put Feeder 4
  back on the map?", shows "From today. Earlier dates don't change.",
  "Change date" (after the "not there" date, up to today), the maps that
  change, "Put it back" and "Cancel". "Put it back" adds a placement
  from that date with the shape the feature last had, and "Feeder 4 is
  back from Dec 5, 2026." shows. [widget]" AC7's guard list gains this
  box.
- S05-14 AC5 becomes: "Given a feature whose place shown is followed by
  "not there" and nothing else, on a past year or a date, then its sheet
  says "Removed …" and offers "It's back" with S05-5 AC5's box,
  unchanged: its own title, not "Change the 2023 map?", and the maps
  that change. Afterward the view stays. [widget]"
- "Texts and labels": "It's back" is "Design"; under it, "From today.
  Earlier dates don't change." replaces "From today. Earlier dates keep
  it off the map."; add the box's title, its buttons and the message
  (6.11).
- Drop Q208 from both stories' traces; its row: "Answered by the design
  (6.1)."

**4. "Where it's been" on the current place, and a "Removed" row
(Q211).** 6.1's new "Where it's been" says what each kind of row offers.
"Show" shows the place on the view already on screen when it has the
feature there, so the current place opens no visit. "Fix position" from
the list always asks that one question, on today's map too. A "Removed"
row has "Change date" and "Remove this change" only, as the draft's note
already had it. *Owner: no. Edits:*

- S05-6 AC1: after the dates, add "In every year" for the only place;
  replace from "and "Show" on each place" to the end with: "and "Show"
  on each row with a shape this version can read. "Show" shows that
  place: on the view already on screen when it has the feature at that
  place (for the current place, today's map, with no visit), otherwise
  on the map on that place's last day (S05-12). [widget]"
- S05-6 AC4 becomes: "Given "Fix position" (or "Fix the outline") on a
  row, then that place shows as in AC1 with "Move" (or "Edit shape")
  started for a fix: whatever the view, the box offers that one answer
  with the row's dates and the maps that change (S05-10 AC8), and saving
  changes that row's shape only. On the current place that is today's
  map with "Fix position" alone, not "It moved". [widget]"
- S05-6, a new AC from its last note: "Given a "Removed" row, or a row
  whose shape this version can't read, then it has no "Show" and no
  "Fix position"; it has "Change date" and "Remove this change". After
  "Remove this change" on a "Removed" row, the feature is on the map
  again from that date, at the place before. A row with a shape has
  "Remove this change" only when another row has a shape. [widget]"
- S05-10 AC8: add "and the maps that change, under the tool's own title;
  the same box shows when "Move" or "Edit shape" was started from "Where
  it's been", in any view (S05-6 AC4)".
- Drop Q211 from S05-6's traces; its row: "Answered by the design
  (6.1)."

**5. "Delete" inside "Remove" (Q210).** Today's "Delete Feeder 4?" dialog
stays, unchanged, behind the box's "Delete" (6.1 gives the reasons). The
box's line under "Delete" is then only "It was a mistake. It goes from
every year."; the dialog says the rest. *Owner: no. Edits:*

- S05-5 AC1: replace "(Q210's assumption: one box, no second "Delete
  Feeder 4?" dialog)" with "("Delete" then opens today's dialog, AC3)".
- S05-5 AC3 becomes: "Given "Delete" chosen, then the box closes and
  today's "Delete Feeder 4?" dialog shows, its sentences and buttons
  unchanged (S03-10 AC6, S03-17 AC5, S04-36 AC3). "Delete" there is a
  soft delete with its photos and placements, the sheet closes, and
  entries name it "Feeder 4 (deleted)"; "Cancel" returns to the sheet.
  [widget]"
- S05-14 AC1: add ""Delete" opens "Delete Feeder 4?", as S05-5 AC3."
- "Texts and labels", the row for "Remove"'s answers: "No longer there"
  reads "From today. It stays on earlier years' maps with its entries
  and photos."; drop "(followed by today's "Its 3 log entries are kept."
  when it has entries)".
- Drop Q210 from S05-5's traces; its row: "Answered by the design (6.1):
  the dialog stays."

**6. Dependencies.** Section 11's list is complete now. *Owner: no.
Edit:* in "What depends on what", besides finding 1's change, "S05-11
needs S05-5 and S05-10." becomes "S05-11 needs S05-5 and S05-10, and
S05-12 for AC8." (S05-10 and S05-14 already name S05-12.)

**7. The missing texts.** All in 6.11. *Owner: only Q206's one answer.
Edits to "Texts and labels":*

| The draft's row | Change |
| --- | --- |
| The "Year" helper | Confirmed: "Shows where things were that year." Add to S05-3 AC2: the switch is disabled, with its value kept, while "Any year" is chosen |
| "Edit shape"'s box: title and lines | Confirmed |
| An area's or line's answers on a past year | Replace the parenthesis with 6.11's sentences: "It had this shape until it changed on Jan 1, 2024." and "This changes the shape of Food plot 2 …" |
| "Fix position" on a past year or a date | Add the fourth case, from the beginning to a last day: "This changes where Feeder 4 was up to Mar 2, 2024." |
| The maps a change reaches | Six forms (6.11). Correct the example: for dates Jun 14, 2022 to Mar 2, 2024 the line is "Maps that change: 2022 to 2023." Add "…, and today's.", "… 2023 and earlier." and "No year's map changes." |
| A write refused because the dates changed | Delete the row. S05-10 AC10 becomes: "**Waits for D40 (Q204).** Given the place's dates changed while the box was open (rows written directly in the test), when an answer is tapped, then the write is refused, "The point couldn't be moved." shows (or the shape's message), nothing changes, the tool goes on with the drag kept, and the next box names the dates as stored now. [widget]" |
| Validation messages | "Date can't be in the future"; "Choose a date"; "Choose the date it was taken down"; "Choose a date after the day it was put in"; "Choose a date from Jan 1, 2024 to Mar 2, 2024"; "The shape doesn't match the feature"; "The only place can't be removed. Delete the feature instead." |
| The line while a tool is off | "This map can't be changed yet." for features; the boundary's line is confirmed |
| A replaced row | Confirmed: "Replaced: another place has the same date." |
| The advice under "It moved" | Confirmed; add, for a line or an area, "3 entries from these dates will show Food plot 2 with this shape." |
| "Remove Feeder 4?", "Leave blank if it has always been there." | Confirmed |
| The sheet's line for the place shown | Add "Here until Mar 2, 2024" and "Here in every year" |
| "Where it's been", its rows' dates | Add "In every year" |
| One line when an answer isn't offered | The five lines of 6.11 and the closing line |
| Messages after a change | Add "Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.", "Feeder 4 is off the map from Jan 1, 2023." and "Feeder 4 is back from Dec 5, 2026." |
| The boundary's answers | Add 6.11's titles and lines |
| New rows | A failed or refused change: the six existing messages of 6.11, by tool. The advice on a date that passes or equals another place's. The line under "When was it there?". S05-15's "More" |

**8. S05-2 AC9, "an older build ignores it".** The analyst's rewording is
right in substance: what can be promised and tested is that no existing
key changes. One correction: "the same parse v0.4.0 uses" won't exist
once S05-2 has changed `fromJson`, so the test pins v0.4.0's text as a
literal instead (6.3). The key is named here, since a stored name is
permanent: `onlyWithWork`. *Owner: no. Edit:* in S05-2 AC9, from "written
to the filter's text as a new key" to "reads the rest (…)" becomes:
"written to the filter's text as `onlyWithWork`, a JSON boolean, after
the four existing keys; only `false` reads as off, and a missing key or
any other value reads as on; the four existing keys keep their names,
value types and meaning (D6): v0.4.0's text for a filter, written in the
test as a literal
(`{"hiddenActivities":["census"],"hideNoActivity":true,"hiddenTypes":["gate"],"year":2026}`),
reads as the same filter with the switch on, and the new text for that
filter, with `onlyWithWork` taken out, has the same four keys and
values".

**9. Line numbers.** Rechecked at `d829025`: 38 references moved and are
corrected above; the rest stand. The draft quotes no line numbers, and
every file its stories name exists at `d829025`. *Owner: no. Edits:* the
draft's "at `sprint-04` commit `6b1d1db`" can stay, with "file names
checked at `d829025`"; S05-16's note may add that tests override
`locationServiceProvider` from `core/data/location_service_provider.dart`,
where S04-35 moved it.

**Also: S04-50 and D04-19.** S04-50 is `Done` (QA round 31, merged in
`d83d44e`), so nothing of it carries into Sprint 5. S04-35 failed that
round on D04-19, a minor defect in the Log work form. *Owner: no. Edits:*
in "What this plan covers", the S04-50 row becomes "`Done` in v0.4.0 (QA
round 31); nothing carries over", and "Release conditions" drops its
"Carried from v0.4.0" line. If D04-19's fix is put off to v0.5.0, it
goes into the build order before S05-7 (step 4), the first Sprint 5
story to change `features/log/entry_form_screen.dart` (section 11).

The references that moved, with what to search for:

| File | Search for | `7ebf2bd` | `d829025` |
| --- | --- | --- | --- |
| `features/map/map_screen.dart` | `_savingShape` | 236 | 238 |
| | `_shapeGuard` | 249 | 251 |
| | `void _focusOnce` | 345 | 347 |
| | `_openFeature(String` | 373 | 375 |
| | `_saveBoundary(`, its `propertyId` to its `_isCurrent` | 558 to 565 | 560 to 567 |
| | `bool _isCurrent` | 574 | 576 |
| | `_openBoundary()`, its `propertyId` to its `_isCurrent` | 608 to 620 | 610 to 622 |
| | `get _shapeChanged` | 686 | 688 |
| | `_askDiscardShape()` | 691 | 693 |
| | `void _checkShapeGuard` | 719 | 721 |
| | `Future<void> _saveEdit` | 745 | 747 |
| | In it: its `propertyId` to its `_isCurrent` | 762 to 778 | 764 to 780 |
| | In it: `.setGeometry(id,` | 769 | 771 |
| | `_written(Future<Object>` | 794 | 797 |
| | `Future<void> _confirmMove` | 890 | 883 |
| | In it: the first `if (!mounted`, after the dialog | 905 | 898 |
| | In it: `.setGeometry(feature.id,` | 918 | 911 |
| | `Future<void> _goToMyLocation` | 994 | 987 |
| | `Future<void> _openAddSheet` | 1034 | 1027 |
| | `widget.property.boundary != null` | 1036 | 1029 |
| | `void _announceAdded` | 1161 | 1154 |
| | `void _saveFilter` | 1190 | 1183 |
| | `statusCards: [` | 1583 to 1592 | 1579 to 1588 |
| | `mapOverviewProvider`, to its `.end()` | 118 to 130 | 115 to 131 |
| `features/map/feature_sheet.dart` | `void _close`, its `isCurrent` | 232 | 234 |
| | `Future<void> _delete`, its `isCurrent` | 417 | 415 |
| | `ref.watch(mapFeaturesProvider` | 437 | 435 |
| | `final hidden =`, to `_HiddenByFilters(` | 462 to 467 | 464 to 476 |
| `features/map/filters_sheet.dart` | `void _set(` | 117 | 147 |
| `features/map/map_data.dart` | `final bool isEmpty` | 107 | 109 |
| | `final mapViewProvider` | 168 | 171 |
| `core/domain/map/map_filter.dart` | `factory FeatureCounts.of` | 365 | 379 |
| `core/domain/map/logged_site.dart` | `from today's boundary` | 8 | 9 |
| `core/domain/map/overview.dart` | `propertyMapPoint(` | 195 | 194 |
| `core/app/form_guards.dart` | `busy;` | 27 | 28 |
| | `bool refusesPush` | 69 | 70 |
| `features/log/entry_form_screen.dart` | `selectableYears(` | 581 | 582 |
| | `boundary: ref` | 1085 | 1081 |

`map_screen.dart` is 1,856 lines, from 1,860. New at `d829025` and now
named: `mapHasNothingToShow` (`map_filter.dart:362`), which S04-35 AC6
wrote out for `MapView.isEmpty`.
