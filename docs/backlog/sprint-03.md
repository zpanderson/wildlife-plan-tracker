# Sprint 03 backlog: Reminders, the satellite map and photos

Written by the analyst on 2026-11-29 from `docs/requirements.md`, `CLAUDE.md`
and `docs/backlog/sprint-02.md`. **Provisional:** Sprint 3 isn't planned yet,
and more stories may be added when it is. Updated the same day: the owner
decided that photos on log entries come in this sprint, with the map. They are
S03-14 to S03-18, and the tables they need are folded into S03-7's schema.
Updated again after the owner's decisions on LOG-14, PHO-10 and RPT-11, which
add S03-19 and S03-20.

Updated on 2026-11-30 from the architect's foundations review
(`docs/design/foundations-review.md`) and the decisions the owner accepted on
it (`docs/design/decisions.md`: D1 to D14, O1 to O7). It adds a foundation
batch, S03-21 to S03-26, built **first**, before the schema story S03-7, and
the Drive sharing spike, S03-27 (O6). It changes S03-7's schema (F1, F3, F7,
F8), the photo and document stories that use it (S03-15, S03-18), and the
reminder stories for chores shared per person (O5). With 27 stories the
sprint is large; Q98 proposed a split, and the owner kept all 27.

Updated again on 2026-11-30 from the architect's map design
(`docs/design/map.md`: M1 to M11 in section 3, the backlog changes in section
6), the architecture decisions it added (D15 to D21) and the owner's answers
O8 to O14 (`docs/design/decisions.md`). Every map change is to a story not yet
started. It changes S03-6 to S03-13 (geometry with parts and holes, measuring
on the WGS84 ellipsoid, the tile store, the base layer as a data file, several
features per entry, "No activity"), S03-7's schema (`entry_features` link rows
in place of `log_entries.map_feature_id`, `map_features.activity` nullable, no
list CHECK on `type`), S03-14 AC11, S03-16 AC11, S03-19 and S03-20. It adds
S03-28, saving a property's imagery for use with no signal (MAP-11, O14),
built after the map stories. The sprint now has 28 stories. New questions are
Q99 to Q104.

Updated again on 2026-11-30 from the owner's decision O15 (upgrades before
v1.0 need little care; from v1.0 every release is backwards compatible). It
removes S03-7's migration safety extras (AC14 to AC16, and the 1→3 data check
in AC2) and keeps them for a "Ready for v1.0" item (section 3.1). See the note
at the start of section 2.

Updated again on 2026-11-30 from the owner's decision O16 (property and owner
details for TPWD's forms PWD-885 and PWD-888), with the owner's addition of the
same day (a physical address and a map point on each property), and from the
owner's answers to Q106 and Q107 (`sprint-02.md`, now in PLN-7). It changes
S03-7's schema (AC18 to AC20: new property columns, and owners as rows of their
own) and adds two stories: S03-29, property and owner details for TPWD's forms,
built right after S03-7 (its map point part after S03-12), and S03-30, plan
editing follow-ups, built after the reminders. It also amends S03-21 AC3 (QA
observation 21). The sprint now has 30 stories. New questions are Q108 and
Q109.

Updated again on 2026-11-30 from the owner's decision O17 (the answers to
Q108 and Q109). Each appraisal account number now names its county, in schema
v3: S03-7 gains AC21 to AC23 (a new shared table, `appraisal_accounts`), and
S03-29 gains AC23 to AC27 (the rules, the repository, the form and Property
details), built in its first batch. Report settings and reminders stay with
the majority county. The overview map of all properties is a new MVP
requirement, MAP-14, planned for Sprint 4 (`sprint-04.md`); nothing in Sprint
3 changes for it. The notes for the next requirements re-export are at the
end of this file (section 5). No new questions.

Updated again on 2026-11-30 from the owner's decision O18: a mismatch between
related records is advice that highlights it, never a block; blocks stay for a
value's own shape and range (`docs/design/decisions.md`, NFR-15 in CLAUDE.md).
An appraisal account whose county isn't one of the property's counties now
saves, keeps its county, and is highlighted with caution advice in the form
and on Property details: section 1's O17 rows, S03-29 AC4, AC23 to AC27 and
its notes, and S03-7 AC21's wording. O18 also applies to other stories not yet
built: a feature's stored practice that isn't in this year's plan under its
activity is advice (section 1's Practice row, S03-6 AC10, S03-9 AC5, S03-10
AC4), as is a chore's practice that left the plan (S03-4 AC10); and a write
that names a deleted row is no longer refused: a feature link (S03-7 AC5),
photos (S03-15 AC8), a receipt or document (S03-18 AC11), an owner or an
account (S03-29 AC4, AC24). Writes that cross into another property's rows
are still refused. Built stories (S03-21 to S03-25) and S03-26 don't change.
Each change is marked "(O18, 2026-11-30)". Section 5 gains NFR-15's rule, and
Q110 records the two cases O18 doesn't name.

Updated again on 2026-11-30 from the owner's answer to Q110. (a) A missing
county never blocks: a new appraisal account also saves without one, and is
highlighted with caution advice until a county is picked. This changes
section 1's account rows and S03-29 AC23, AC26 and its notes; `setAccounts`
still refuses only the account's own values, and how repeats are counted
among accounts with no county is Q111 (an assumption to confirm). (b) Links
to deleted records are kept and shown with "(deleted)", and writes into
another property stay refused: S03-7 AC5, S03-15 AC8, S03-18 AC11 and S03-29
AC4 and AC24 already say so and are now confirmed. A new story, S03-31, fixes
the two places in built code that don't follow O18 yet (a plan file linked to
a deleted document, and the wizard's Property step stopping with no message
on a stored value it doesn't show). It is built right after S03-26. It
changes S03-21 AC4's meaning for updates, described in S03-31's notes;
S03-21's text isn't edited while it is in re-check. Each change is marked
"(Q110, 2026-11-30)". The sprint now has 31 stories.

Updated on 2026-12-01 from the analyst's triage of what QA and the developer
left open for the analyst (`docs/qa/sprint-03-report.md`: observations 83,
120, 121, 125, 160, 161, 170, 172, 181 to 188, 190 to 195 and 197 to 200;
Q113 to Q115; S03-29 batch 1's assumption 6). A new story, S03-32, "Sprint 3
follow-ups", fixes what a user would meet before v0.3.0: a chore flagged
"Not in the current plan" while it still gets reminders (observation 120),
notes meant for the team shown on About (observation 172), and four points
about placing a point on the map (observations 181 to 184). It is built
last. Where the built behaviour is right and a criterion's text was wrong or
silent, the text is corrected in place and marked "Changed on 2026-12-01":
S03-5 AC5, S03-9 AC5, S03-14 AC1, AC9 and AC11 (Q115), S03-15 AC15, AC16
and AC18 (Q113, Q114), S03-21 AC4 (observation 83, now that S03-21 is Done)
and S03-31 AC10 and AC11; S03-4 AC10 points to S03-32. Q113 to Q115 are
answered in section 4. Low items that no user meets on one phone today go
to Sprint 4 (`sprint-04.md`, "Carried over from Sprint 3"; section 3 lists
them); observation 196 went to the developer. Nothing here needs the owner.
The sprint now has 32 stories.

Updated again on 2026-12-01 from the analyst's second triage
(`docs/qa/sprint-03-report.md`: observations 80, 82, 84, 86, 87, 102, 126,
127, 129 points 4 to 6, 142, 144 and 146 to 152). S03-32 gains two
criteria a user meets in normal use: a chore practice's preset no longer
replaces days already chosen (AC9, observation 126), and the Map tab's
"You're offline" banner no longer stays up while imagery loads on a weak
signal (AC10, observation 148); its device check moves to AC11. Text
corrected in place, marked "Changed on 2026-12-01": S03-2 AC1 (a 12-month
window is "Year-round" in reminders, observation 86), S03-4 AC7 (points to
S03-32 AC9), S03-5 AC8 (the route is pushed, "Entry saved" on Home, and the
notification's property stays current, observations 80 and 129) and S03-19
AC2 (a fix without an accuracy counts as no position, observation 102).
Observations 82, 84, 142, 144 and 146 go to Sprint 4 ("Carried over from
Sprint 3"; section 3). The rest needed nothing: each was settled by a
criterion, a decision or a later round (observation 87 by Q16 and S03-2
AC6, 150 by O8 and S03-8 AC11). One question is for the owner: Q116,
whether reminders may stop when the app isn't opened for 90 days (Q30,
observation 129 point 6). The sprint still has 32 stories.

Updated on 2026-12-03 from the analyst's third triage (section 4: Q117 to
Q119, Q121, Q122, Q131, Q132, Q140 to Q142, Q150 and Q160 answered, and the
table "Observations triaged by the analyst (2026-12-03)"). One change comes
before v0.3.0: a new story, S03-33, makes the entry form's discard dialog
say photos are in the gallery only when their copies were saved there
(observation 233). Text corrected in place to match the build, marked
"Reworded on 2026-12-03": S03-12 AC3 (Q117) and S03-18 AC11 (observation
239). The rest goes to Sprint 4 (`sprint-04.md`, "Carried over from Sprint
3", items 14 to 28; section 3) or needs nothing. Nothing here needs the
owner. The sprint now has 33 stories.

Status values: `Todo` → `In progress` → `Ready for QA` → `Done` or `Failed QA`.
Name tests after the story and criterion, e.g. `S03-4 AC2: ...`.

Sprint 3 builds on Sprint 2 (`sprint-02.md`). Where a story here names S02-1 to
S02-18, for example S02-4's `openLink` or S02-5's `reminders` table, that is
Sprint 2's story. Where a Sprint 3 story changes an earlier criterion, it says
so. Update the affected tests in the same story. The changed criteria are:

- S01-1 AC4 and AC5: the `NavigationBar` gets a fourth destination, "Map"
  (S03-8, Q56). The Agenda is still reached only from Home, as S02-18's notes
  say;
- S02-5's schema moves to version 3 (S03-7);
- S01-11's entry form and S02-14 AC1 and AC3: an optional "Location on map"
  field and row (S03-10), then the sections "Photos" (S03-16) and "Receipts
  and documents" (S03-18);
- S02-14 AC10: the "Delete this entry?" dialog adds a line for the entry's
  photos and files, which are deleted with it (S03-16 AC13, S03-18 AC7);
- S01-11's entry form asks for one position when a new entry's form opens, and
  S02-14 AC1's Entry screen gets the "Logged on site" chip and line (S03-19).
  S03-9's `LocationService` gets an option not to prompt;
- S01-7's Properties tab gets an AppBar overflow menu, and Home's overflow
  menu an item, "About" (S03-20);
- S03-1 AC4: the Property details screen gets the sections "Photos on this
  phone" (S03-15 AC11), "Documents" (S03-18 AC9) and "Saved imagery" (S03-8
  AC13, with S03-28's "Save imagery for offline use"). S03-1 is copied
  verbatim from Sprint 2, so those stories state the additions;
- S03-10 AC1 and AC6: the feature sheet gets a "Photos" section, and the
  delete dialog a line for the feature's photos (S03-17);
- S02-7's validation table gets the rows in section 1 below (NFR-14);
- S02-5's repositories and S02-12's write methods: every write to a shared
  table goes through one write path, and the `…Fields` classes validate below
  the forms (S03-21). Their tests pass with their assertions unchanged,
  except where S03-21 AC4's refusals change the outcome (S03-21 AC3, amended
  on 2026-11-30);
- S02-10 and S02-11: plan files are stored through one `FileStore`, and
  `documents.local_path` is no longer read (S03-23);
- S01-7's Properties tab gets an AppBar overflow menu with "Backup and
  restore" (S03-26); S03-20 adds "About" to the same menu;
- (Removed on 2026-11-30 by O15: S01-1's app start no longer changes in this
  sprint. The start-up gate, S03-7's former AC15, waits for "Ready for v1.0",
  section 3.1.)
- S03-4 AC1's footer, since chores are shared per person and only the settings
  are per phone (O5). The other reminder criteria are unchanged; the notes of
  S03-3 to S03-5 say how O5 applies.
- (Added on 2026-11-30, O16.) S01-7 AC2 and AC4's "Owners" list of text rows
  becomes a list of owner cards, each with a name, a mailing address and a
  phone, and the property form gets "Additional counties", a physical
  address, "Location", "Legal description" and "High fence" (S03-29). S01-6's
  `owners` list and S02-7's owner rows are kept: `properties.owners` becomes
  the derived list of the owners' names (S03-29 AC4), and the owner rules
  move to each owner card;
- (Added on 2026-11-30, O16.) S03-1 AC4: the Property details screen gets
  S03-29's fields, an "Owners" section and "Place on map" (S03-29 AC13 and
  AC19);
- (Added on 2026-11-30, O17.) S01-7's "Appraisal account numbers" rows each
  name a county, picked from the property's counties when it has more than
  one (S03-29 AC26). S02-7's repeat rule for account numbers applies within
  one county (section 1). `properties.account_numbers` becomes the derived
  list of the accounts' numbers (S03-29 AC24), and `PropertyFields` loses
  `accountNumbers`, as it loses `owners`. (O18, 2026-11-30: an account whose
  county isn't one of the property's counties is highlighted with advice and
  never blocks Save, S03-29 AC26 and AC27. Q110, 2026-11-30: nor does an
  account with no county, new or stored);
- (Added on 2026-11-30, Q110.) S02-10's and S02-11's file lists, S01-9 AC13's
  and S02-13 AC1's "Plan document" row and S02-12's edit draft keep a link to a
  deleted document, shown as "<name> (deleted)" (S03-31 AC1 to AC7). S01-8's
  Property step shows stored values it doesn't show as fields as advice, and
  never stops on them (S03-31 AC10 to AC13). S03-21 AC4's repository
  `update` checks only the fields it changes (S03-31 AC8 and AC9);
- (Added on 2026-11-30, Q106 and Q107.) S02-13 AC6: closing "Edit plan" with
  no change to the plan first offers to discard the draft (S03-30). S02-13
  AC8's "Save as version" dialog gets advice under "Takes effect" (S03-30).

## 1. Sprint goal

Reminders, the satellite map and photos. The landowner gets reminders and the
monthly plan notification, and records whether an annual report is due and
when. A satellite map of the property shows where activities happen, filtered
by activity, with points such as bird houses. Log entries and map features
carry photos as evidence, each marked as taken in the app or imported, and
entries and the property keep receipts and other documents. Each entry
records where it was logged, and shows "Logged on site" when that was inside
the property boundary. An About screen says what the app can't promise.
Everything works offline on one phone; only map imagery that isn't cached
needs a connection (NFR-2), and a property's imagery can be saved ahead for
use with no signal (MAP-11, S03-28). The property also keeps the details
TPWD's forms ask for, with each owner's mailing address and phone, and its
place on the map (S03-29, O16). Editing a plan gets the owner's two
follow-ups from Sprint 2 (S03-30, Q106 and Q107).

First, the foundations are made ready for sync while that is still cheap
(foundations review, sections 4 and 9): one write path and a table registry
(S03-21), a device id kept apart from the person (S03-22), one file store with
checked paths (S03-23), shared state moved out of the feature folders (S03-24),
done marks that keep one row (S03-25), and a backup the owner can export and
restore (S03-26, O3). They change no screen except the new Backup and restore
screen. Alongside, the owner and the developer run the Drive sharing spike
(S03-27, O6), a throwaway prototype outside the app whose results go to the
architect's sync design pass.

The first five stories moved from Sprint 2 (Q46, answered by the owner on
2026-11-29). They are copied verbatim, with their ids renumbered:

| Sprint 3 | Was | Story |
| --- | --- | --- |
| S03-1 | S02-19 | Annual report fields and Property details screen |
| S03-2 | S02-20 | Window and report reminder rules (domain) |
| S03-3 | S02-21 | Monthly plan notification and chore reminder rules (domain) |
| S03-4 | S02-22 | Reminder settings and repeating chores screens |
| S03-5 | S02-23 | Scheduling reminders on the phone |

Their schema (the `reminders` table, `ReminderRepository` and the report
columns) is built in Sprint 2's S02-5, so they add no migration.

The map stories (S03-6 to S03-13) follow, in build order. The owner chose
flutter_map with USGS National Map imagery on 2026-11-29 and approved
`flutter_map` and `latlong2` (Q49). The map still sits behind a `MapSurface`
interface and the rules are pure Dart, so the stories can be built and tested
with fakes. Everything works offline except loading
imagery that isn't cached (NFR-2).

Since 2026-11-30 the map stories follow the architect's map design
(`docs/design/map.md`) and D15 to D21: a shape is one GeoJSON geometry in one
written form, read tolerantly (D15, D16); feature types are an open list
(D17); lengths and areas are measured on the WGS84 ellipsoid (D18); entries
and features are joined by link rows (D19); imagery is shown from the app's
own tile store first, and the base layer is a data file (D20); and map-package
types stay in `core/map/surface/` (D21). S03-28 (MAP-11, O14) saves a
property's imagery into the same tile store and follows the map stories. The
owner skipped the imagery check on a phone (O8): the developer reads the
service's values while building S03-8 (AC15), and how sharp the imagery is
gets judged in the first release with the map (Q49).

The photo stories (S03-14 to S03-18) follow the map stories, in build order.
(Since 2026-11-30 they come after S03-19 and S03-20; see "Build order" at the
start of section 2.)
The owner decided on 2026-11-29 that photos on log entries come in this sprint,
together with the map, so photos on map features (MAP-4) move in from the
out-of-scope list too. The rules come first, in pure Dart (S03-14). Then come
taking, picking and storing photos (S03-15), photos on entries with the
full-screen viewer (S03-16), photos on map features (S03-17), and receipts and
other documents on entries and the property (S03-18: LOG-2's receipt and
PHO-5). Their tables are in S03-7's schema version 3, so the schema changes
once. Originals stay on the phone, unchanged and queued for upload, until Drive
sync comes in a later sprint (PHO-3, PHO-6). Photos taken with the app's camera
are also saved to the phone's gallery, so they survive an uninstall (the
owner, Q69). The owner approved `image_picker`, `flutter_image_compress` for
the display copy, `exif` for date, GPS and orientation (Q65), and `gal` for the
gallery copy (Q72). `crypto` is added for the content hash if its publisher is
`dart.dev`.

Last come two stories from the owner's decisions of 2026-11-29, made after a
review of competing apps and now in `docs/requirements.md`:
- S03-19: where each entry was logged, and "Logged on site" (LOG-14);
- S03-20: an About screen with the disclaimer, the version and the data
  sources (RPT-11, the app part).

PHO-10 (where each photo came from) is folded into S03-7 and S03-14 to S03-17.
The inside-the-boundary rule is pure Dart in S03-6. The re-export also
renumbered the report's sections and added RPT-9 to RPT-11. The report stories
wait for the reports sprint (section 3).

### Shared labels and formats

Sprint 1's and Sprint 2's tables still apply. These rows moved from Sprint 2's
table with S03-1 to S03-5, and the map rows are new. They are exact: widget
tests and QA check them as written.

| Thing | Values and format |
| --- | --- |
| Weekdays | ISO numbers 1 (Monday) to 7 (Sunday). Full names "Monday" … "Sunday"; chip labels "Mon" … "Sun". |
| Ordinal day | "1st", "2nd", "3rd", "4th" … "11th", "12th", "13th" … "21st", "22nd", "23rd" … "28th" |
| Annual report due date | "Apr 30 each year". Not set: "Unknown, check with your appraisal district". |
| Report required | "Yes", "No", or "Unknown, check with your appraisal district" |
| Feature kinds | "Point", "Line", "Area" |
| Area (MAP-6) | Acres with one decimal and the number format: "264.3 acres", "1,262.4 acres", "0.3 acres". Under 0.05 acres: "<0.1 acres". (Changed on 2026-11-30 from "264.6 acres", M6.) |
| Length (S03-6 AC16, M6) | Under 1,000 ft: whole feet with the number format, from metres × 3.28084: "850 ft". From 1,000 ft: miles with two decimals, from metres ÷ 1,609.344: "3.18 miles", "0.19 miles" |
| An area that can't be measured (M11, O12) | Acreage: "Can't be measured", with S03-6 AC4's message below it as advice |
| A shape this version can't read (D16) | "Shape can't be shown in this version" |
| Feature activity (O10) | One of the 7 activity labels, or "No activity" |
| Linked features (S03-10, O9) | One: "Feeder 4". Two: "Feeder 1 and Feeder 2". Three or more: the first two, then "and N more": "Feeder 1, Feeder 2 and 4 more". Sorted by name, ignoring case; a deleted one adds " (deleted)" |
| Saved imagery (S03-8 AC13) | "Saved imagery: 38.2 MB", sizes as in S01-8 ("<0.1 MB"; from 1,000 MB, "1.2 GB") |
| Position accuracy | Whole feet, from metres × 3.28084: "Accurate to about 26 ft" |
| Coordinates | Latitude, then longitude, 5 decimal places: "30.75102, -98.67541" |
| Filter summary | "Showing 8 of 12 features" |
| Photo count | "1 photo", "3 photos" |
| Viewer title | "2 of 5" |
| Date taken (S03-14) | "Taken Mar 14, 2026 at 3:42 PM", in local time (Sprint 2's date and time). No date: "Date taken unknown" |
| Photo location (S03-14) | The coordinates, " · ", then where they came from: "30.75102, -98.67541 · From the photo", "… · From the phone's GPS, accurate to about 26 ft" or "… · From Feeder 4, since the photo has no location". None: "No location" |
| Upload state (PHO-6) | "Not uploaded yet" (the only state this sprint) |
| Photo storage | "34 photos · 182.4 MB". Sizes as in S01-8 ("2.4 MB", "<0.1 MB"); from 1,000 MB, GB with one decimal ("1.2 GB") |
| Photo types | "JPEG, PNG or HEIC" |
| Document kinds (Q70) | `receipt` "Receipt", `letter` "Letter or correspondence", `other` "Other" |
| Document row (S03-18) | Title: the file name. Subtitle: "<kind> · <size>", e.g. "Receipt · 1.2 MB" |
| Photo origin (PHO-10) | "Taken in app" (`Icons.photo_camera`), "Imported from gallery" (`Icons.photo_library`) |
| Logged on site (LOG-14, S03-19) | Chip: "Logged on site". Lines: "Logged at 30.75102, -98.67541, accurate to about 26 ft" (on site); "Logged at …, accurate to about 650 ft. That's too rough to show it was on site." (too rough); "Logged outside the property boundary, at …" (outside); "Logged at …. Draw the property boundary on the map to show whether entries were logged on site." (no boundary); "Where it was logged wasn't recorded" (not recorded) |
| App version (S03-20) | "Version 0.1.0 (build 1)" from `0.1.0+1`; "Version 0.3.0" with no build number |
| Account number with its county (S03-29 AC27, O17) | "R12345 · Llano County". A county the directory doesn't have: "R12345 · County 48999". An account with no county: "R12345" (with AC27's advice when the property has counties; Q110, 2026-11-30) |

Feature types (MAP-2, and the owner's additions of 2026-11-29). "Suggested
activity" presets the form's Activity, which the user can change (Q52). "None"
presets "No activity" (O10, Q100). `otherLine` was added on 2026-11-30 (M2),
so each kind has an "other" type; reading maps a type name this version
doesn't know to its kind's "other" type (D17, S03-6 AC8).

| Type (enum) | Kind | Label | Default name | Suggested activity |
| --- | --- | --- | --- | --- |
| `feeder` | Point | Feeder | Feeder | Supplemental food |
| `waterSource` | Point | Water source | Water source | Supplemental water |
| `nestBox` | Point | Nest box or bird house | Nest box | Supplemental shelter |
| `blindOrStand` | Point | Blind or stand | Stand | Census counts |
| `gameCamera` | Point | Game camera | Camera | Census counts |
| `photoPoint` | Point | Photo point | Photo point | None |
| `gate` | Point | Gate | Gate | None |
| `otherPoint` | Point | Other point | Point | None |
| `spotlightRoute` | Line | Spotlight route | Spotlight route | Census counts |
| `fence` | Line | Fence | Fence | None |
| `road` | Line | Road | Road | None |
| `otherLine` | Line | Other line | Line | None |
| `foodPlot` | Area | Food plot | Food plot | Supplemental food |
| `brushTreatment` | Area | Brush treatment | Brush treatment | Habitat control |
| `burnUnit` | Area | Burn unit | Burn unit | Habitat control |
| `pasture` | Area | Pasture | Pasture | Habitat control |
| `otherArea` | Area | Other area | Area | None |

Activity colours (Q51). The app has no activity colours yet, so S03-8 defines
them in one place. Areas, lines and the discs behind point icons use them. Point
icons are black, which has at least 4.5:1 contrast on every colour here.

| Activity | Colour |
| --- | --- |
| Habitat control | `#76FF03` (light green) |
| Erosion control | `#FF9100` (orange) |
| Predator control | `#FF1744` (red) |
| Supplemental water | `#2979FF` (blue) |
| Supplemental food | `#FFEA00` (yellow) |
| Supplemental shelter | `#D500F9` (purple) |
| Census counts | `#00E5FF` (cyan) |
| No activity (O10; not an activity) | `#9E9E9E` (grey; black on it is about 7.8:1) (Q100) |
| Property boundary (not an activity) | `#FFFFFF` (white), dashed, no fill |

### Validation rules added this sprint

These extend S02-7's table, which stays the one rule set (NFR-14). Errors show
under the field as the user types, as in S02-7.

| Screen | Field | Rule | Message |
| --- | --- | --- | --- |
| Property form | Due date | A month needs a day, and a day needs a month (S03-1) | "Choose a day"; "Choose a month" |
| Chore editor | Days (Weekly) | At least one (S03-4) | "Choose at least one day" |
| Chore editor | Name ("Something else") | Required; at most 100 characters (S03-4) | "Enter a name"; "Use 100 characters or fewer" |
| Feature form | Type | Required | "Choose a type" |
| Feature form | Name | Required; at most 100 characters | "Enter a name"; "Use 100 characters or fewer" |
| Feature form | Activity | One of the 7, or "No activity" (O10, changed on 2026-11-30 from "Required", Q52). The form always has one selected, so it shows no error | — |
| Feature form | Practice | Optional; picked from the practices under the chosen activity that S03-9 AC5 lists (the version in effect today, applying this year), so the form can't make a mismatch. A stored practice that isn't among them (a later version dropped it, moved it to another activity or limited its years, or, later, another phone changed the plan) is kept and highlighted: advice (caution, Recommendation, no link), never a block, and Save keeps it until the user picks another (O18, 2026-11-30; was a blocking "Choose a practice under <activity label>, or none.") | "Prescribed burning isn't in this year's plan under Habitat control. The feature keeps it until you choose another practice, or none." (the practice's description from the latest version that has it, S03-10 AC3, and the activity's label) |
| Feature form | Practice | None when the activity is "No activity" (a practice needs an activity, M2) | "A practice needs an activity. Choose one, or no practice." |
| Feature form | Notes | At most 2,000 characters | "Use 2,000 characters or fewer" |
| Drawing | Line | At least 2 points | "A line needs at least 2 points." |
| Drawing | Area, boundary | At least 3 points | "An area needs at least 3 points." |
| Drawing | Area, boundary | Not all in a line (at least 1 m²) | "An area's points can't all be in a line." |
| Drawing | Area, boundary | Edges don't cross or touch. Blocks in the drawing tools only; a stored shape that fails it is shown, with the message as advice (O12, M11) | "The area's edges cross. Move a point so they don't." |
| Drawing | Line, area, boundary | At most 2,000 points (`maxShapePoints`, M4) | "A shape can have up to 2,000 points. This one has 2,431." |
| Drawing | Rectangle | Two opposite corners | "Tap two opposite corners of the rectangle." |
| Drawing | Circle | Edge point at least 1 m from the centre | "Tap a point on the circle's edge, away from its centre." |
| Point at my location | Accuracy | Worse than 100 ft: a warning, never a block | S03-9 AC2 |
| Caption dialog | Caption | Optional; at most 200 characters (Q61) | "Use 200 characters or fewer" |
| Adding photos | Type, size, repeats, count | JPEG, PNG or HEIC by content; at most 50 MB each; not already on the entry or feature; at most 20 there (Q61) | S03-14 AC9 |
| Receipts and documents | Type, size, count | S02-10 AC1's types; at most 50 MB each; at most 10 on an entry and 100 on a property (Q61) | S03-18 AC4 and AC10 |

Added on 2026-11-30 (O16, S03-29; Q107, S03-30). Every S03-29 field is
optional: a property with none of them saves as before. Lengths count
characters as the user sees them, after trimming, as in S02-7.

| Screen | Field | Rule | Message |
| --- | --- | --- | --- |
| Property form | Additional counties | Picked from the county list (S02-6), so the form can't hold an invalid value; the list leaves out the County and counties already added. Below the form, the repository refuses a value that isn't `48` and 3 digits, a repeat, or the County's FIPS code (S03-29 AC3) | — |
| Property form | Physical address: Street | Optional; at most 200 characters | "Use 200 characters or fewer" |
| Property form | Physical address: City | Optional; at most 100 characters | "Use 100 characters or fewer" |
| Property form, owner card | State | Optional; a 2-letter US postal code (the 50 states, DC, AS, GU, MP, PR, VI, AA, AE, AP), any case, saved in capitals. Prefilled "TX"; saved only when the street, city or ZIP has a value (S03-29 AC2) | "Use a 2-letter state code, such as TX" |
| Property form, owner card | ZIP | Optional; 5 digits, or ZIP+4 as 9 digits with or without the hyphen, saved as "78643" or "78643-1234" | "Enter a 5-digit ZIP code, or ZIP+4 such as 78643-1234" |
| Property form | Location | Optional; at most 500 characters | "Use 500 characters or fewer" |
| Property form | Legal description | Optional; at most 10,000 characters | "Use 10,000 characters or fewer" |
| Property form | High fence | Yes, No, Partial or none chosen; can't hold an invalid value | — |
| Property form | High fence note | Optional; at most 500 characters | "Use 500 characters or fewer" |
| Property form | High fence note | "Partial" with no note: advice (info, Recommendation), never a block (S03-29 AC7) | S03-29 AC7's text |
| Owner card | Name | Required when any other field of the owner has a value; a card with every field blank is dropped. At most 100 characters; not the same as an earlier owner, ignoring case (S02-7's rows, unchanged) | "Enter the owner's name"; "Use 100 characters or fewer"; "This owner is already listed" |
| Owner card | Mailing address: Street or PO box | Optional; at most 200 characters | "Use 200 characters or fewer" |
| Owner card | Mailing address: City | Optional; at most 100 characters | "Use 100 characters or fewer" |
| Owner card | Phone | Optional; at most 30 characters. No format rule: extensions and numbers outside the US are allowed | "Use 30 characters or fewer" |
| New version dialog (S02-13) | Takes effect | In a year before the new version's plan years start: advice (caution, Recommendation), never a block (S03-30 AC5, Q107) | S03-30 AC5's text |

Added on 2026-11-30 (O17, S03-29 AC23 to AC27): each account number names its
county. "The property's counties" are the County (when picked from the
directory, so it has a FIPS code) followed by the additional counties, in
order. S02-7's rows for account numbers (blank rows dropped, 30 characters,
the allowed characters) are unchanged; Q90 keeps them blocking.

Changed on 2026-11-30 by O18: an account whose county isn't one of the
property's counties, or a stored account with no county when the property has
counties, is a mismatch between related records (the account and the
property). It is advice that highlights the account wherever it shows, and
never blocks a save, in the form or below it. What stays blocking is about the
account's own values: the number (S02-7), a repeat within its county, and a
county code that isn't `48` and 3 digits. An account with no county, new or
stored, is advice too, never a block (Q110, answered by the owner on
2026-11-30; a new row's "Choose a county" blocked before). Accounts with no
county count as one county for repeats (Q111). The import and edit wizards'
Property step and Review don't show accounts, so nothing there changes.

The advice texts below use Burnet County as the account's county. For a code
the directory doesn't have, the name is "County 48999" and the last choice is
left out, since that county can't be added: "… Choose another county, or
remove the account." and "… Edit the property to choose another county, or
remove the account."

| Screen | Field | Rule | Message |
| --- | --- | --- | --- |
| Property form | Each account number | Not the same as an earlier row **in the same county**, ignoring case and spaces. Changes S02-7's row, which compared every row: each appraisal district numbers its own accounts, so two counties may use the same number. Rows with no county count as one county of their own, whether or not the property has counties: two of them with the same number are a repeat, and a row with no county never repeats a row in a county (Q111; Q110, 2026-11-30). Blocks (Q90) | "This account number is already listed" (unchanged) |
| Property form | Account number: County | Shown on every row when the property has two or more counties, and on any row whose county isn't one of them (next rows). Its choices are the property's counties; a row whose county isn't one of them also lists that county last, as "Burnet County (not on this property)", selected, until the user picks another. A row with no county, new or stored, is preset to the County when there is one. Where it is hidden, a row with no county takes the property's one county on Save, or keeps no county when there is none; a row's county is never changed without the user | — |
| Property form | Account number: County | A row with no county, **new or stored**, when the property has no County and two or more additional counties (so the row isn't preset): the row is highlighted and shows the advice under its County field: advice (caution, Recommendation, no link), never a block, and no error. Save stores it with no county until the user picks one; picking a county or removing the row clears it (Q110, 2026-11-30: the owner's answer; a new row's "Choose a county" blocked before, as a required field, and a stored row already got this advice) | "This account has no county. Each account should name one of this property's counties, for its appraisal district's forms. Choose one." |
| Property form | Account number: County | One of the property's counties. An account stored with a county that isn't one of them (removed from Additional counties, the County before the County changed, or, later, a change from another phone) keeps that county. The row is highlighted and shows the advice under its County field: advice (caution, Recommendation, no link), never a block. Save works and stores the account with its county unchanged, unless the user picks another. Choosing one of the property's counties, removing the account, or adding the county back clears it. Removing a county is never blocked (O18, 2026-11-30; was a block) | "Burnet County isn't one of this property's counties. Each account should name one of them, for its appraisal district's forms. Choose another county, remove the account, or add Burnet County back under Additional counties." |
| Property details | Each account number | An account stored with a county that isn't one of the property's counties, or with no county when the property has any (the edit or import wizard's Property step changed the County, a form saved with the mismatch, or, later, a change from another phone): the same highlight and advice as the form (caution, Recommendation, no link), never a block (S03-29 AC27; changed from info on 2026-11-30, O18, to match the form) | "Burnet County isn't one of this property's counties. Each account should name one of them, for its appraisal district's forms. Edit the property to choose another county, remove the account, or add Burnet County back."; with no county: "This account has no county. Each account should name one of this property's counties, for its appraisal district's forms. Edit the property to choose one." |
| (below the form) | Account numbers | `AppraisalAccountRepository.setAccounts` refuses only what is about the account's own values: S02-7's number rules, a repeat within its county (accounts with no county counting as one county, Q111), and a county code that isn't `48` and 3 digits (as S03-7 AC21's CHECK). A missing county is never refused (Q110, 2026-11-30). It doesn't read the property's counties: an account whose county isn't one of them, or with no county when the property has some, is stored as given (S03-29 AC24, D11; changed on 2026-11-30 by O18, which removed the refusal of both) | — |

## 2. Stories

### Build order

**What O15 changed (2026-11-30).** The owner decided that upgrades before
v1.0 need little care, because nobody else has the app yet; from v1.0 every
release must open and upgrade any earlier v1.x database, backup and data file
without losing data (`docs/design/decisions.md`, O15). Until v1.0, a release
only has to upgrade the previous release's database, with drift's
`make-migrations` steps and their generated schema tests. In this sprint:

- **Removed from S03-7:** AC14 (the `VACUUM INTO` copy before the upgrade),
  AC15 (the start-up gate screen for a database that won't open), AC16 (the
  stop-at-every-statement and crash-copy tests for 2→3 and 1→3), and AC2's
  1→3 check with data (v0.1.0's database can't reach v0.3.0: installing
  v0.2.0 needed a fresh install, O2). Their numbers are kept, marked
  "Removed", so AC17 keeps its number.
- **Deferred:** that work, plus a compatibility policy test, is the "Ready for
  v1.0" item in section 3.1 (O15, D9, F8), built in the release before v1.0.
- **Kept in S03-7:** `make-migrations` with the generated schema tests for
  each step, the 2→3 upgrade test with data (AC2), steps that derive the ids
  of rows they create (D1, D9), one transaction with the foreign key check,
  the date-format CHECKs (AC10, D8), and every new table and column.
- **Kept elsewhere, because v1.0's compatibility needs them:** S03-26
  refusing a backup from a newer version (AC5) and upgrading an older one
  (AC6), D6's permanent wire names, D13's `format` and `version`, and D16's
  tolerant reading. S03-21 to S03-23 are built and don't change (S03-22 AC3
  still leaves out a `.v2.bak` that will now not exist, which is harmless).
- Nothing else in the sprint changes; the build order below is the same.

Changed on 2026-11-30. The ids keep their numbers; build in this order:

1. The foundation batch, S03-21 to S03-26, in that order. It comes first
   because S03-7's schema and every later repository build on it (foundations
   review, section 9). Then S03-31, O18's follow-ups in built code (Q110;
   added on 2026-11-30), so that every later repository follows its
   compare-with-stored rule for `update` (S03-31 AC8, AC9).
2. Reminders and the annual report: S03-1 to S03-5. Then S03-30, the plan
   editing follow-ups (Q106, Q107; added on 2026-11-30). It needs only Sprint
   2's edit wizard and the foundation batch, so it may also be built at any
   point after S03-26.
3. The map: S03-6, S03-7 (schema v3), then S03-29's first batch (AC1 to AC15,
   property and owner details, added on 2026-11-30, O16; and AC23 to AC27,
   account numbers per county, added the same day, O17), then S03-8 to
   S03-13, then S03-29's second batch (AC16 to AC22, the map point, which
   needs S03-8's map, S03-9's `LocationService` and S03-12's boundary), then
   S03-28 (saving a property's imagery, MAP-11, O14). S03-28 needs S03-8's tile store
   and S03-12's boundary, so it comes last in the map block. Its AC1, the
   check of USGS's guidance on bulk requests, can be done while S03-8 is
   built, since S03-8 AC15 reads the same service; if the guidance
   discourages bulk requests, the owner hears early and the rest of S03-28
   isn't built (O14). (Updated on 2026-11-30 from the map design. Section 6
   of `docs/design/map.md` reorders nothing else.)
4. S03-19 and S03-20. They need only the map (S03-19) or nothing (S03-20), and
   S03-14 AC11 uses S03-19's logged position, so they come before the photos.
   S03-19 AC8 (photos without GPS showing the logged position) needs photos on
   entries, so it is built and checked with S03-16, and S03-19 can be Done
   without it.
5. Photos, receipts and documents: S03-14 to S03-18. (The owner kept
   them in Sprint 3, Q98.)
6. S03-32, Sprint 3's follow-ups (added on 2026-12-01 from QA's
   observations), last of all. Its map criteria build on D03-140's fix to
   S03-9 (S03-8's overlays) and come after S03-11, which reuses the
   crosshair; its chore criteria change S03-4, its About criteria S03-20
   and the practice catalog, and its banner criterion S03-8's banner.
7. S03-33, the discard dialog's gallery sentence (added on 2026-12-03 from
   QA's observation 233), before v0.3.0. It needs only S03-15 to S03-18 and
   may be built alongside the re-checks still open.

S03-27, the Drive sharing spike, runs alongside once the owner's setup (Q96) is
done and S02-20's release key exists. It changes nothing in `app/`, so it
neither waits for nor blocks the other stories.

From S03-21 on, every repository that a later story adds or changes writes to
shared tables through S03-21's `RowWriter`, with a registry entry for each new
table and column. Every stored file goes through S03-23's `FileStore`, and
app-wide providers and platform adapters go in `core/app/` and
`core/platform/` (S03-24). The stories below don't repeat this.

The foundation batch (S03-21 to S03-26), from the foundations review (F1 to
F13), added on 2026-11-30.

### S03-21 One write path for shared tables, and the table registry

Status: Done
Traces: F1, F5, F9; D5 (one write path and a registry), D6 (names are a wire format), D7 (derived values), D8, D11 (validations below the forms), D14 (every row names its property); LOG-9, USR-6, NFR-14, NFR-15; prepares SYN-3 and SYN-4

Plumbing story, with no change a user can see. Today seven repositories write
to shared tables with about 35 hand-built statements, and only log entry edits
are recorded (F1). After this story every write passes one place, which
stamps, compares, validates and reports it. Sync, roles and history then
attach there.

**Acceptance criteria**

1. Given `core/data/write/`, then a `TableRegistry` lists every table as shared
   or local, with how to find a row's property (its own `property_id`, or one
   parent's), each column as shared, local, derived or set once, whether the
   table has history on, and the column groups in F5. A test fails when a table
   or column in the Drift schema is missing from it. [unit]
2. Given a repository write to a shared table, then it goes through
   `RowWriter.insert`, `update` or `softDelete`, which stamps the common columns
   with `stampTime`, writes nothing when no shared column differs, and passes
   the change (table, row id, property id, fields before and after, stamp) to a
   `ChangeSink` in the same transaction. A test scans `lib/` and fails on any
   other `insert`, `update` or `write` to a shared table. [unit]
3. Given the default sink, then `changes` rows are written exactly as S02-5 AC5
   to AC8 describe, for tables whose registry entry has history on (log
   entries), and never for derived columns. All existing tests pass with their
   assertions unchanged, except where AC4's refusals change the outcome; such
   a test keeps its old assertion on `RowWriter`. (Amended on 2026-11-30, QA
   observation 21: the year-end range test now expects the repository's
   `ArgumentError`, and keeps the old `SqliteException` on `RowWriter`.)
   [unit]
4. Given each `…Fields` class, then `validate()` runs the blocking rules of
   S02-7's table for those fields (the rows marked "Blocks") and throws an
   `ArgumentError` naming the first failure, and the repository's `add` and
   `update` call it before writing. A future date or a negative amount passed
   straight to `LogEntryRepository.add` is refused. Advice is never checked
   here (D11). Since S03-31, `add` and `create` run every rule, and `update`
   runs only the rules that read a field whose value differs from the stored
   row, so a stored value never refuses a change to another field (S03-31
   AC8 and AC9). (Changed on 2026-12-01 (observation 83): the text still said
   that `update` runs every rule.) [unit]
5. Given a write with a column set to its current value, then `updated_at` does
   not change. (This extends S02-5 AC7 to every table.) This includes an
   in-place plan save (S02-12 AC5) that changes nothing: the version row keeps
   its `updated_at` and `updated_by`. (Added by Sprint 2's triage of
   2026-11-30, QA observation 64.) [unit]
6. Given a write of derived columns only, `RowWriter.setDerived`, as S02-12's
   `reassignEntryVersions` and `planTimeline` do, then `updated_at` and
   `updated_by` are unchanged and the sink gets nothing (D7, O7). Given an
   update that would change a set-once column (`id`, `created_at`,
   `created_by`, `property_id`), then it throws a `StateError` and writes
   nothing. [unit]
7. Given a committed list of the shared tables' names, their columns' names and
   the stored enum values (activities, statuses, frequency kinds, report
   requirement and the rest), then a test fails when one of them is missing
   from the schema or the enums, so a rename can't pass unnoticed (D6). New
   names are added to the list. [unit]

**Notes for the developer**

- Files: `core/data/write/table_registry.dart`, `row_writer.dart` and
  `change_sink.dart`, and every repository under `core/data/repositories/`.
  `ChangeRecorder` becomes the default sink.
- Registry content from today's schema:
  - local: `local_settings`. `changes` is written only by the default sink and
    stays append-only (S02-5 AC10);
  - derived: `log_entries.plan_version_id`; `plan_versions.version_number`,
    `status` and `effective_to`; `documents.local_path` (F3, S03-23); the
    property's appraisal district columns (F12; designed with CAD-4, nothing
    to build now);
  - set once: `id`, `created_at` and `created_by` everywhere, and
    `property_id` wherever a table has it. S03-7 adds its own (`origin` and
    the logged position);
  - column groups (F5): `log_entries` start and end date; `properties` report
    due month and day, county with FIPS and the four district columns,
    ecoregion name and key, total and wildlife acres; `plan_versions` preparer
    and `prepared_by_owner`, start and end year; `planned_practices` frequency
    kind and count, window start and end month, target amount and unit;
    `reminders` rule kind, weekdays and day of month;
  - history on: `log_entries` only (Q28, Q71).
- Migration steps in `database.dart` are exempt from AC2's scan: they use the
  versioned schema objects and raw SQL (D9).
- Applying changes from another phone will skip `validate()` and rely on the
  CHECKs and column groups (D11). Nothing to build for that now.
- The sink is an interface so the sync pass can add its own. No wire format is
  decided here.
- The story touches every repository. It may be built and checked in two
  batches, as S02-19 was: AC1 to AC3 and AC5 to AC7 (the path and the
  registry), then AC4 (`validate()`). The id stays S03-21.
- From Sprint 2's triage (2026-11-30):
  - QA observation 6a-2: `checkDraftComplete` (`plan_rules.dart`, used by
    `activateDraft`) and `checkPlanYears` (`plan_edit_rules.dart`, used by
    `saveEdit`) now make the same check. With AC4, keep one of them and have
    both writers call it (D11). QA's test that they agree becomes a test of
    the one function.
  - QA observation 64: `_applyTimeline` (S02-12) reads `effectiveFrom!` on
    every saved version, so a saved row without `effective_from` would make
    every plan save throw. The app never writes one, but a restore (S03-26)
    or another phone could bring one. Record `effective_from` as required
    for saved versions in the registry, and name the case in the handoff, so
    the sync design pass gives it a repair rule. Don't invent one here.

**Handoff (developer, 2026-11-30)**

Built in one batch (AC1 to AC7). No schema change, no new package, no screen
change.

- **The write path** (`app/lib/core/data/write/`):
  - `table_registry.dart`: `TableRegistry`, `TableSpec`, `ColumnRole`
    (shared, local, derived, set once), `PropertyPath` (the row is the
    property, its own `property_id`, or one parent's), column groups,
    `history`, `appendOnly`, and `RowRule`. `tableRegistry` holds today's
    schema as the notes list it.
  - `row_writer.dart`: `RowWriter.insert`, `update`, `softDelete` and
    `setDerived`.
    - It stamps the common columns with `stampTime` and compares stored
      values (after type converters).
    - It writes nothing when nothing differs, and doesn't stamp when only
      derived or local columns differ.
    - It throws a `StateError` before changing a set-once column, and an
      `ArgumentError` when a caller sets `updated_*`.
    - It calls the sink inside the write's transaction, so a failing sink
      rolls the write back.
  - `change_sink.dart`: `ChangeSink` and `RowChange` (table, kind, row id,
    property id, the changed shared fields before and after, stamp).
    Derived, local and set-once columns never reach a sink.
  - `stamp.dart`: `Clock`, `CurrentUserId`, `newId`, `stampTime` and `Stamp`,
    moved from `stamped_repository.dart`, which re-exports them.
- **Repositories** (`app/lib/core/data/repositories/`):
  - `StampedRepository` now has a `writer`, an optional `changeSink:`
    (default `ChangeRecorder`; every repository constructor passes it on,
    and `PlanRepository` hands it to its inner repositories) and `today()`.
  - `ChangeRecorder` implements `ChangeSink`. It records only tables with
    history on (log entries), and never an insert, so S02-5 AC5 to AC8's
    rows are unchanged.
  - Every write to a shared table in all seven repositories now goes
    through the writer. Bulk soft deletes (a draft's practices, a version's
    links, an activity's practices, done marks) became one `softDelete` per
    row with one stamp, so the rows share `deleted_at` (D3). `_applyTimeline`
    and `reassignEntryVersions` use `setDerived`. `local_settings` stays a
    direct write (local table).
- **Validation below the forms (AC4, D11):**
  - `validate()` is added to `EntryFields` (it takes `today`), `PropertyFields`
    and `PracticeFields`. `ReminderFields.check()` is renamed `validate()`.
  - Each one runs the same domain validators as its form. Stored numbers go
    through the new `numberText` (`number_input.dart`) and `costText`
    (`entry_validation.dart`). It throws an `ArgumentError` whose `name` is
    the field and whose `message` is the form's message.
  - These call it before writing: `LogEntryRepository.add` and `update`
    (today is the clock's local date), `PropertyRepository.create` and
    `update`, and `PlanRepository.addPractice` and `updatePractice`.
  - Observation 6a-2: `checkDraftComplete` is removed. `activateDraft` and
    `saveEdit` both call `checkPlanYears`.
- **Behaviour a user can't see, but QA should know:**
  - A write that changes nothing no longer stamps the row. This applies to a
    property, a reminder, a practice, a draft, and an in-place plan save
    (AC5, observation 64).
  - The district columns are derived (F12), so a change to them alone
    wouldn't stamp a property. Today's screens can't make one.
- **Registry decisions, for the sync design pass:**
  - `changes` is shared, append-only, with every column set once. It finds
    its property through the changed row until S03-7 adds `property_id`.
    Whether `changes` itself syncs or is an outbox is for that pass.
  - The district columns are both derived (the notes) and in the county
    group (F5). I read a derived member of a group as worked out again after
    a merge, not merged.
  - Only `id`, `created_*` and `property_id` are set once, as the notes say.
    `planned_practices.plan_version_id` and `practice_key`, and the two ids
    of a `plan_documents` link, never change either. They could be marked
    set once later.
  - **Observation 64, the case to repair:** a saved version (`active` or
    `superseded`) with no `effective_from` makes `_applyTimeline` throw on
    every plan save for that property. The app never writes one, but a
    restore (S03-26) or another phone could bring one. It is recorded as a
    `RowRule` on `plan_versions`. I invented no repair rule.
- **Seams left open:** a sink takes the device id when it is made (S03-22,
  then S03-7's `changes.device_id`, `seq` and `property_id`). `RowChange`
  already carries the property id. `StampedRepository.today()` reads the
  clock, so S03-24's `todayProvider` can replace it.
- **Gap (for the analyst):** plan version fields have no `…Fields` class.
  `updateDraft` takes a companion, so the property step's start and end
  year ranges, target species and "Prepared by" limits aren't checked
  below the wizard. Saving does check the plan years (`checkPlanYears`) and
  the new-version date and note (`validateNewVersion`). A `PlanFields` class,
  or checks in `updateDraft`, would close it.
- **Edge:** a stored property that already breaks a rule (only possible
  from outside the app) can't be saved from the wizard's property step. The
  repository checks the whole `PropertyFields`, including fields that step
  doesn't show. Every v0.2.0 property went through forms with the same
  rules.
- **AC3, a question for QA:** no `expect` line of an existing test changed,
  but AC4 refuses inputs that 56 existing tests used as fixtures. I changed
  their setup only:
  - **Entries dated after the fixed test clock (2026-03-14):** the clock
    moves later in `setUp` or in the test, or the entry is dated earlier
    when no assertion reads its date. Files: `entry_history_test`,
    `entry_history_qa_test`, `entry_restore_test`, `entry_restore_qa_test`,
    `soft_delete_test`, `log_entry_repository_test`, `log_work_data_test`,
    `plan_edit_qa_test`, `plan_repository_qa_test`, `database_test`,
    `database_qa_test` and `repositories_qa_test`.
  - **Unplanned entries with no "What was done":** a description is added
    (the same files, and `plan_edit_test`).
  - **Seeded "Sprint 1" data that breaks a later rule** (wildlife acres with
    no total, a 101-character name, invalid account numbers, a
    235-character location): it is stored with the new `TestApp.seedProperty`
    and `seedPractice` (`test/support/test_app.dart`) or `TestData.writer`,
    which write below the repository's checks. `TestApp.addProperty` uses
    `seedProperty`. Files: `acreage_test`, `acreage_limit_qa_test`,
    `properties_test`, `validation_qa_test` and `practices_review_qa_test`.
  - **Eight tests whose subject is now refused by the repository** keep
    their assertions, but write one layer down, through `RowWriter`, which
    now does the comparing and recording:
    - `database_test` "an entry range must end on or after its start";
    - `database_qa_test` "a CHECK failure later in a transaction";
    - `entry_history_qa_test`: the range across the year end (it also now
      expects the repository's `ArgumentError`), the two JSON-encoding tests
      (zero hours, zero and negative amounts), and "an update equal to the
      stored row";
    - `repositories_qa_test`: the 10,000-character name, and the list values
      with commas and quotes.
    If QA reads "assertions unchanged" as also "same write path", then AC3
    and AC4 conflict for these eight, and the analyst decides.
  - `checkDraftComplete` becomes `checkPlanYears` in `plan_rules_test`,
    `plan_rules_qa_test` and `rules_advise_qa_test`, as the notes ask.
- **Tests** (`app/test/core/data/write/`):
  - `table_registry_test.dart`: AC1, including a registry with a table or
    column missing.
  - `row_writer_test.dart`: AC2, AC3, AC5 and AC6, with a recording sink.
    It covers every repository's writes and every shared table written back
    unchanged.
  - `write_path_scan_test.dart`: AC2's scan of `lib/`, and a check that the
    scan catches each kind of bypass.
  - `wire_names_test.dart`: AC7's committed list of shared table, column
    and enum names, read against the schema, the enums, the schema dump's
    enum columns and the CHECK lists.
  - `fields_validate_test.dart`: AC4, every blocking rule per `…Fields`
    class, the repositories refusing before writing, and both plan writers
    using `checkPlanYears`.
- **How to verify:** from `app/`, run `flutter analyze`, then `flutter test`
  in UTC and with `TZ=America/Chicago`. Here: no analyzer issues; 1,902
  passed and 2 skipped in UTC, and 1,904 passed in Central time (55 new
  tests).

**QA (2026-11-30, round 2a)**

- **Failed QA** at `83b1925` (S03-21 merged on top of S03-22, S03-23 and
  the D03-1/D03-2 fixes). AC1 and AC3 to AC7 pass; AC2 fails on D03-10
  only. Details are in `docs/qa/sprint-03-report.md`, "Round 2a: S03-21".
- **D03-10 (minor):** the scan of `lib/` misses SQL written in lower case,
  drift's receiverless `into(…)`/`update(…)` (a DAO or the database class)
  and a database reached through an expression. In a scratch copy,
  `db.customSelect('update practice_completions … returning id')` in a
  repository wrote the row, unstamped and unreported, and the scan passed.
  Nothing in `lib/` bypasses `RowWriter` today. The fix is in the test
  only; QA's failing test is skipped with the ID.
- **The developer's AC3 question, decided.** No assertion lost its point.
  - Six of the eight tests moved to `RowWriter` test what now lives there:
    the CHECKs, converters, JSON encoding and the equal-update comparison.
  - The S02-5 QA test of "every editable field" no longer passed through
    the repository, so QA added a test of the same rows through
    `LogEntryRepository.update`.
  - One assertion changed: the year-end range now expects the repository's
    `ArgumentError`, and the old `SqliteException` is kept on `RowWriter`.
    That is a real AC3/AC4 conflict, and QA accepts the change. For the
    analyst: amend AC3 to allow it.
- QA checked the merge with S03-23. `release` soft-deletes through
  `RowWriter` and returns the row read before the delete. Each of the two
  `local_path` scans admits exactly the registry's line and the writer's
  companion line. Both are right.
- The advice-only cases save through the repositories: a plan with no
  activities, a ticked activity with no practice, an entry outside the
  plan's years, and a practice outside its years or over the total acres.
  Every `validate()` matches S02-7's "Blocks" rows.
- QA added 16 tests (15 run, 1 skipped for D03-10):
  `test/core/data/write/row_writer_qa_test.dart` and
  `write_path_scan_qa_test.dart`.
- Analyze: no issues. Tests: 2,041 passed and 3 skipped in UTC; 2,043
  passed and 1 skipped with `TZ=America/Chicago`.
- Observations 20 to 28 are for the analyst and the sync design pass. They
  cover D3 across `discardEdit`/`saveEdit` (one user action, three
  `deleted_at` values), the missing `PlanFields` validation, and the
  property step stopping silently on out-of-rule stored data.

**Fix (developer, 2026-11-30): D03-10**

- **What changed (test only):** `app/test/core/data/write/write_path_scan_test.dart`.
  The SQL pattern is case-insensitive and takes names quoted with `""`,
  `[]` or backquotes. A receiver that ends in `)` counts as the database,
  and a table argument may be a chain with calls in it
  (`ref.read(databaseProvider).logEntries`). A new pattern catches drift's
  receiverless `into(…)`, `update(…)` and `delete(…)` (a DAO or the
  database class) when the argument names a shared table; a repository's
  own `update(id, fields)` and local tables stay allowed.
- QA's D03-10 test in `write_path_scan_qa_test.dart` is un-skipped and
  passes (it failed before). The developer's scan test gained eight forms
  it must catch and four it must allow. The scan of `lib/` still finds no
  bypass, S03-26's new code included.
- **How to verify:** `flutter test test/core/data/write/`. Full suite with
  S03-26: see S03-26's handoff.

**QA (2026-12-01, round 4)**

- **Failed QA** at `666600d`. **D03-10 is fixed**: QA's round 2a test
  passes un-skipped, and `customStatement`, a batch, `db.delete(…)` and a
  call spread over lines are caught too. AC1 and AC3 to AC7 still pass.
  Details are in `docs/qa/sprint-03-report.md`, "Round 4: S03-26 and
  D03-10".
- **D03-50 (minor):** in a scratch copy, QA wrote `log_entries` 14 ways
  from a repository in `lib/`. Each compiled and wrote the table with no
  stamp and no change row. The scan missed nine of them. Five are forms a
  generic helper would use, as D03-10's were:
  - a table held in a variable or passed as a parameter, written with
    drift's table extensions (`t.deleteAll()`, `table.deleteAll()`);
  - SQL that names the table through interpolation
    (`${db.logEntries.actualTableName}`) or with a schema prefix
    (`main.log_entries`, `"main"."log_entries"`).

  The fix is in the test only. QA's failing test is skipped with the ID.
  The other four (type arguments, a tear-off, a comment inside the call,
  SQL split over two string literals) are observation 50, which suggests
  an analyzer-based check instead of more regexes.
- Nothing in `lib/` bypasses `RowWriter` today, S03-26's code included.
- QA added 2 tests to `app/test/core/data/write/write_path_scan_qa_test.dart`
  (1 runs, 1 is skipped for D03-50). For the analyze and test results, see
  S03-26's QA note.

**Handoff (developer, 2026-12-01, follow-up: D03-50)**

- **Choice: both.** QA's D03-50 test calls the text scan on snippets,
  which can't be resolved, so `bypassingWrites` is extended: drift's
  table-extension writes on any receiver that isn't a known table
  (`insertOne`, `insertReturning`, `insertReturningOrNull`,
  `insertOnConflictUpdate`, `deleteAll`, `deleteWhere`, `deleteOne`,
  `replaceOne`), SQL with a schema prefix (quoted or not), and a write
  keyword followed by `$`. QA's test runs un-skipped.
- **Analyzer-based scan (observation 50):**
  `test/core/data/write/write_path_analyzer_test.dart`. It resolves
  `lib/` with `package:analyzer` and finds every reference to a drift
  write API by the element it resolves to, calls and tear-offs alike:
  `into`/`update`/`delete` (table from the argument's static type), the
  `TableStatements` extension (table from the receiver's type), table
  managers, `batch`, `custom*` writes, the executor's `run*`, `Batch` and
  `Migrator` members, and `customSelect` unless its SQL is one literal
  that writes nothing; a call on `dynamic` is judged by its name. The
  rules are the text scan's: shared tables only in `row_writer.dart`,
  `changes` only in the change sink, raw writes only in `database.dart`.
  A probe file, given as an analyzer overlay (nothing is written to
  `lib/`), holds 19 ways to write `log_entries` (QA's five, observation
  50's four, a cascade, `insertAll`, `replaceOne`, `dynamic`, SQL in a
  variable, a batch, the executor, a provider) and 3 that don't; each
  write is caught and nothing else. The real `lib/` is clean. A
  reflective call (`Function.apply`) would still get past it.
- **Package.** `analyzer` ^14.7.0 as a dev dependency (`flutter pub
  add dev:analyzer`; publisher `tools.dart.dev`, so allowed). It was
  already in the lock (drift_dev's); only its kind changed. CLAUDE.md's
  table should list it (main session).
- **Cost.** The resolved scan takes about 30 s, in parallel with other
  test files.
- **Files.** `test/core/data/write/write_path_scan_test.dart` (regexes,
  one new test), `write_path_scan_qa_test.dart` (skip removed), the new
  `write_path_analyzer_test.dart` (2 tests), `pubspec.yaml`,
  `pubspec.lock`.

**QA (2026-12-01, round 6a)**

- **Failed QA** at `93b47b5`. **D03-50 is fixed**: QA's round 4 test runs
  un-skipped and passes, and the analyzer-based scan catches the
  developer's 19 probe forms and finds nothing in the real `lib/`.
  `analyzer` 14.7.0 is `direct dev` in `pubspec.lock` (publisher
  `tools.dart.dev`, the latest version, so allowed; CLAUDE.md's table
  should list it). AC1 and AC3 to AC7 still pass, with S03-31's
  `changedColumns` change to `RowWriter`. Details are in
  `docs/qa/sprint-03-report.md`, "Round 6a: S03-26 and S03-21 re-check".
- **D03-70 (minor, test only):** in a scratch copy, QA wrote
  `log_entries` 10 more ways from `lib/`. Each compiled and wrote the
  table with no stamp and no change row, and **both scans passed** with
  all 10 there. Three groups are forms a developer could write while
  meaning well:
  - drift's statement classes built directly
    (`DeleteStatement(db, db.logEntries).go()`, `InsertStatement`,
    `UpdateStatement`);
  - `customSelect` SQL with `UPDATE OR REPLACE`/`OR IGNORE`, a comment
    between the keyword and the table, or the table name in single
    quotes (the analyzer scan judges the literal with the text scan's
    regex);
  - a query in a `.drift` file included by a `@DriftAccessor`: neither
    scan reads `.drift` or `.g.dart` files.

  The other two (a property read on `dynamic`, then called; a
  `NativeDatabase` `setup` calling `package:sqlite3`) are deliberate
  evasions, observation 73. QA's failing test for the SQL forms is skipped
  with the ID. The fix is in the tests only: allow reads in `customSelect`
  rather than list writes; flag the statement classes; fail on `.drift`
  files or DAOs outside `database.dart`.
- Nothing in `lib/` bypasses `RowWriter` today.
- QA added 1 test to `app/test/core/data/write/write_path_scan_qa_test.dart`
  (skipped for D03-70). For the analyze and test results, see S03-26's QA
  note.

**Handoff (developer, 2026-12-01, follow-up: D03-70)**

- **Tests only; no production code changed.**
- **`customSelect` SQL is judged by allowing reads** (`customSelectWrites`
  and `sqlOnlyReads` in `write_path_scan_test.dart`, used by both scans).
  The SQL is split into tokens with comments left out and quoted names
  and strings kept apart. It passes when it starts with `SELECT` or
  `WITH`, and holds no `INSERT`, `UPDATE`, `DELETE`, `RETURNING` or
  `REPLACE` (the `replace(…)` function aside) outside a quoted name or
  string, and nothing after a `;`.
  - Anything else must be one `INSERT`/`REPLACE`/`UPDATE`/`DELETE`
    (conflict clause, schema and any quoting allowed) of a table the file
    may write: a local table anywhere, any table in `RowWriter`. So the
    existing "`update local_settings` stays allowed" cases still pass;
    `WITH … DELETE`, `VALUES` or a second statement are flagged.
  - The text scan now reads each `customSelect` call's literal (adjacent
    literals joined, Dart escapes read) the same way. Its keyword regex
    also takes `UPDATE OR …` and single-quoted names.
  - `database.dart` (the migration steps) stays exempt, as for all raw
    SQL.
- **The analyzer scan flags drift's statement classes** built directly:
  `InsertStatement`, `UpdateStatement` and `DeleteStatement`, with the
  table from the constructor's second argument. A tear-off
  (`DeleteStatement.new`) counts as an unknown table. Only `RowWriter`
  may.
- **No `.drift` files, DAOs or declared queries.** A new test fails on
  any `.drift` file in `lib/`, and `declaredQueries` flags
  `@DriftAccessor`, `DatabaseAccessor` or `@DriftDatabase` outside
  `core/data/database.dart`, and `queries:` or `include:` in a
  `@DriftDatabase` or `@DriftAccessor` anywhere. Their writes are
  generated code, which neither scan reads.
- **Scope.** Both scan files' header comments say these scans guard
  against honest mistakes, not deliberate evasion: observation 73's forms
  (`dynamic` read as a property then called, `Function.apply`,
  `package:sqlite3`'s `execute` in a `setup` callback) are out of scope.
- **Tests** (each fails before the fix):
  - `write_path_scan_test.dart`: `S03-21 AC2 D03-70` tests for the real
    `lib/` (no `.drift` file, DAO or declared queries), the
    `declaredQueries` probes, and `customSelect` forms (flagged:
    `REPLACE INTO`, `WITH … DELETE`, `SELECT 1; DELETE …`, a local
    `UPDATE` followed by a shared `DELETE`, `UPDATE OR ROLLBACK
    [main].[log_entries]`, comments split across adjacent literals,
    `customSelectQuery` with `INSERT /* c */ INTO "reminders"`, a raw
    string, `VALUES`; allowed: column names like `updated_at`, the
    `replace()` function, write words inside strings, comments or quoted
    names, `WITH … SELECT`, `UPDATE OR REPLACE local_settings`).
  - `write_path_analyzer_test.dart`: 12 more probe functions (9 writes,
    3 that aren't) and a `S03-21 AC2 D03-70` test naming each finding.
    The probe count check goes from 22 to 34.
  - QA's `QA S03-21 AC2 D03-70` test in `write_path_scan_qa_test.dart` is
    un-skipped and passes.
- **Real tree:** both scans still find nothing in `lib/`.
- **Files:** `app/test/core/data/write/write_path_scan_test.dart`,
  `app/test/core/data/write/write_path_analyzer_test.dart`,
  `app/test/core/data/write/write_path_scan_qa_test.dart` (skip
  removed).
- **Verify:** `flutter test test/core/data/write/`.

**QA (2026-12-01, round 7)**

- **Done** at `63914c3`. **D03-70 is fixed.** QA's `QA S03-21 AC2
  D03-70` test runs un-skipped and passes, and both scans pass on the
  real `lib/` with schema v3. Details are in
  `docs/qa/sprint-03-report.md`, "Round 7".
- **S03-21's criteria on the v3 tables.** In a scratch copy of `app/`,
  QA wrote the five new shared tables 18 honest ways from `lib/`:
  - drift's `into`, `update`, `delete`, `insertOnConflictUpdate`,
    `deleteAll`, `insertOne` and `DeleteStatement`;
  - `customSelect` writes (quoted, lower case, `REPLACE INTO`, the SQL in
    a `const`) and `customWriteReturning`;
  - a write inside a `transaction`, `changes` outside the sink, and a
    loop over `allTables`.

  The analyzer scan named all 18 and the text scan the 17 it reads. A
  `DatabaseAccessor` and a `.drift` file were refused, and `file_states`
  writes and reads passed. Observation 73's deliberate evasions stay out
  of scope.
- AC1 and AC3 to AC7 pass with the v3 registry, history settings and
  wire names (S03-7).
- For the analyze and test results, see S03-7's QA note.

### S03-22 Device identity, and Android backup limited to the database

Status: Done
Traces: F2, D4 (actor id and device id kept apart), O4 (Android backup keeps only the database file); prepares SYN-3 (one stream per device) and SYN-10 (restore); NFR-4

Plumbing story. `created_by` and `updated_by` hold the actor id, today's
`local:<uuid>` (`currentUserId`, Q8), which never changes (D4). The phone gets
its own device id, which isn't backed up and is renewed whenever the database
arrives from another phone or an older backup, so two phones never write the
same change stream.

**Acceptance criteria**

1. Given a first start, then a device id (UUID v4) is created, stored in a file
   in the app's folder (through a `DeviceIdStore` interface) and in
   `local_settings` as `deviceId`. [unit, with a fake store]
2. Given a start where the file is missing or differs from `local_settings`
   (a restored database), then a new device id is created and stored in both,
   and `currentUserId` is unchanged. Given both match, then the id is kept.
   [unit]
3. Given the Android manifest, then its backup rules (`fullBackupContent` for
   Android 11 and earlier, `dataExtractionRules` for 12 and later, cloud backup
   and phone-to-phone transfer alike) include only the database file. The
   device id file, `documents/`, the photo folders and S03-7's pre-upgrade copy
   are left out. A unit test reads both XML files and checks that they include
   only the database file. [unit]
4. Given a phone with Google backup on: restore onto a second phone or after a
   reinstall, and check that the entries are there, the device id is new, and
   attached files show as missing in the way the app already handles
   (`DocumentOpenResult.fileNotFound`). [manual, device checklist]

**Notes for the developer**

- Files: `core/platform/device_id_store.dart` (or under `core/data/` until
  S03-24 moves the adapters), the start-up code that reads it,
  `app/android/app/src/main/res/xml/backup_rules.xml` and
  `data_extraction_rules.xml`, and the manifest's two attributes.
- Expose the id through a `deviceIdProvider`, read once at start. S03-7 writes
  it into `changes.device_id`, and S03-26 renews it after a restore.
- Keep the setting's name `currentUserId`: it is the actor id (D4), and
  renaming a key gains nothing.
- The database is in the folder `getApplicationDocumentsDirectory()` gives
  (drift_flutter's default), `app_flutter/` under the app's data folder on
  Android, so the rule's domain is `root`. Check the real path on the phone.
  If the database uses a journal or WAL file, include it with the database so a
  restored copy is consistent, and say so in the handoff.
- QA can force a backup and restore with `adb shell bmgr backupnow
  com.wildlifeplantracker.app` and `adb shell bmgr restore …`, with a backup
  transport set up on the phone. Record what was done.
- Android's backup is the owner's choice for now (O4). Revisit it once the
  app's own backup (S03-26) and sync exist.

**Handoff (developer, 2026-11-30)**

- **What changed.** The phone gets a device id (UUID v4), kept apart from the
  actor id. `DeviceIdentity.ensure()` reads the device id file and
  `local_settings.deviceId`. It keeps the id when both hold the same UUID.
  Otherwise (first start, file missing, setting missing or removed, the two
  differing, or a value that isn't a UUID) it makes a new one with `renew()`
  and stores it in the setting, then in the file. `currentUserId` is never
  touched, and the key keeps its name (D4). `renew()` is public for S03-26.
  `deviceIdProvider` (a `FutureProvider`) works it out once. The new
  `AppStartUp` widget in `main.dart` reads it right after the first frame,
  so start-up isn't delayed. Nothing uses the id yet; S03-7 writes it into
  `changes.device_id`.
- **Backup rules.** `backup_rules.xml` (`fullBackupContent`, Android 11 and
  earlier) and `data_extraction_rules.xml` (12 and later, `<cloud-backup>`
  and `<device-transfer>`) include only `root`
  `app_flutter/wildlife_plan_tracker.sqlite` and its rollback journal
  `…sqlite-journal`. Once an include is listed, nothing else is backed up,
  so the device id file (`app_flutter/device_id`), `documents/`, `photos/`
  and `wildlife_plan_tracker.v2.bak` are left out. No `<exclude>` is
  listed, because Android lint (`FullBackupContent`) fails a release build
  on an exclude outside an include. The manifest sets
  `android:allowBackup="true"`, both attributes, and `tools:targetApi="31"`.
  - **Journal.** drift_flutter doesn't turn on WAL and the app sets no
    `journal_mode`, so SQLite uses its default rollback journal. That file
    exists only during a write, or after a crash in one. It is included so
    a copy taken then restores consistent. There are no `-wal` or `-shm`
    files.
- **Files.** New: `lib/core/data/device_id_store.dart` (`DeviceIdStore`,
  `FileDeviceIdStore`), `lib/core/data/device_identity.dart`,
  `lib/start_up.dart`, `android/app/src/main/res/xml/backup_rules.xml` and
  `data_extraction_rules.xml`. Changed: `lib/main.dart`,
  `lib/core/data/providers.dart` (`deviceIdStoreProvider`,
  `deviceIdProvider`), `android/app/src/main/AndroidManifest.xml`,
  `test/support/test_app.dart` (`FakeDeviceIdStore`, overridden in
  `TestApp`). Repository touched: `local_settings_repository.dart`, which
  only gets the constant `SettingKeys.deviceId` (no write code changed).
  The adapters are under `core/data/`, next to today's. S03-24 should move
  `device_id_store.dart` to `core/platform/` along with the others.
- **Tests** (20): `test/core/data/device_identity_test.dart` (AC1, AC2,
  including the provider and the real file), `test/android_backup_rules_test.dart`
  (AC3: reads both XML files and the manifest; the only includes are the
  database and its journal, in every section; none covers the device id
  file, `documents/`, `photos/` or the `.v2.bak`; any exclude must lie
  inside an include), and `test/start_up_test.dart` (the start-up tasks
  run after the first frame; a device id failure doesn't stop the sweep).
- **Not checkable here.** No Android SDK, so the XML hasn't been through
  aapt or lint. CI's APK build is the first check, and lint's
  `FullBackupContent` check runs in the release build.
- **Device checklist (AC4, and the checks only a phone can make).** Use a
  debug build for `run-as`:
  1. Install, add a property with a plan, attach a PDF and log two entries.
     Run `adb shell run-as com.wildlifeplantracker.app ls -la app_flutter`
     and check that the database is `app_flutter/wildlife_plan_tracker.sqlite`
     (the rules' path), with `device_id` and `documents/` beside it and no
     `-wal` or `-shm` file. Note the id from
     `run-as … cat app_flutter/device_id`.
  2. Run `adb shell bmgr enable true` and `adb shell bmgr list transports`,
     then pick a transport (`bmgr transport …`, e.g. the local transport)
     and run `adb shell bmgr backupnow com.wildlifeplantracker.app`. The
     backup should succeed and be small (`adb shell dumpsys backup` shows
     its size). Then attach a file over 25 MB and back up again: it should
     still succeed, because the file isn't included.
  3. Restore after a reinstall (`adb uninstall`, then install with the
     transport kept, or `adb shell bmgr restore <token>
     com.wildlifeplantracker.app`), or set up a second phone from the
     Google backup (cloud), or use phone-to-phone transfer on Android 12+.
  4. After the restore: the property, plan and entries are there, and
     entries still read "You" (`currentUserId` unchanged).
     `app_flutter/device_id` holds a new id, different from step 1's, and
     `documents/` is empty or missing. Opening the plan file shows "This file
     is no longer on this phone." (`DocumentOpenResult.fileNotFound`).
  5. Restart the app: the device id stays the same as step 4's.
- **Assumed.** The device id file sits in the app documents folder
  (`app_flutter/`), next to the database. Any folder works, since only the
  database is included.

**QA (2026-11-30, round 1)**

- **Done** at commit `38b34a2`. AC1 to AC3 pass; AC4 is `Needs device`
  (a backup transport, a reinstall or a second phone), with the owner's
  checklist in `docs/qa/sprint-03-report.md`. CI run 46478853438 built the
  debug APK with both rule files.
- QA read `drift_flutter` 0.3.1 and `path_provider_android` 2.3.1 in the
  pub cache: the database is `<data>/app_flutter/wildlife_plan_tracker.sqlite`
  (`getDir('flutter')`), so `root` + `app_flutter/…` is right, and there is
  no WAL. QA's 15 tests on a real database file cover two starts in a row,
  a restore onto a second phone (with and without its own `device_id`), a
  reinstall, seven non-UUID `deviceId` values, and the actor id row, which
  is never rewritten.
- **D03-2 (minor, non-blocking):** a `FileSystemException` in the device id
  step is retried by Riverpod 3 for minutes, and the start-up sweep waits
  on it. Suggested fix: `retry: (_, _) => null` on `deviceIdProvider`.
- The device checklist must use the debug id
  `com.wildlifeplantracker.app.debug` for `run-as` and `bmgr`
  (observation 7).

### S03-23 One file store with checked paths

Status: Done
Traces: F7, F3, D12 (a file's path is built from checked ids, never read from a row); PLN-3, NFR-4; prepares SYN-7 and SYN-10

Plumbing story, before S03-7 and S03-15. Today `LocalDocumentStore` joins the
app folder with whatever `local_path` it is given, so a value such as
`../shared_prefs/x.xml` or `wildlife_plan_tracker.sqlite` would reach outside
`documents/` or the database itself (F7). Once rows arrive from a backup or
another phone, that value is untrusted input.

**Acceptance criteria**

1. Given `FileStore`, then `save`, `open`, `exists` and `delete` take a kind
   (plan file, document, photo original, photo display copy), a property id, a
   row id and an extension. Ids that aren't UUIDs, and extensions outside the
   kind's list, throw an `ArgumentError`. No method takes a path. [unit]
2. Given S02-10's and S02-11's stories, then they pass unchanged on
   `FileStore`, and `documents.local_path` is still written but never read.
   For every plan file saved before this story, the path `FileStore` builds
   equals the row's stored `local_path`, so no file moves. [unit, widget]
3. Given a start-up sweep, then a file under the store's folders that no row
   names (deleted or not), older than a day, is deleted, and nothing else is.
   A plan file whose `documents` row is deleted and linked by no version is
   deleted too (catching a copy that S02-5's after-commit delete missed).
   (Changed from the review's "no live row", because deleted photos, receipts
   and documents keep their files for 30 days (Q63); S03-15 and S03-18 add
   that rule to this sweep.) [unit]
4. Given a `documents` row whose `local_path` is `../shared_prefs/x.xml`,
   `wildlife_plan_tracker.sqlite` or an absolute path, then opening, deleting
   or releasing that document touches nothing outside its own `documents/`
   path. [unit]

**Notes for the developer**

- Files: `core/data/file_store.dart` (or `core/platform/` after S03-24),
  replacing `DocumentStore` and `LocalDocumentStore`, and their callers
  (`PlanImportService`, the wizard's file steps and the document opener).
- Paths: plan files and documents keep `documents/<propertyId>/<rowId>.<ext>`
  (S01-8). Photos will use `photos/<propertyId>/<rowId>.<ext>` and
  `photos/<propertyId>/display/<rowId>.jpg` (S03-15).
- The extension has to come from the row (its MIME type or file name), the
  same way S01-8 and S02-10 chose it at save. Check how they did it, and make
  AC2's comparison a test over a fixture of existing rows.
- The sweep runs after the first frame and never delays start-up (NFR-3).
- Later readers of file contents (reports, text extraction, KML and zip
  import, S03-26's restore) treat every file as untrusted: a size limit, and a
  failure caught per file (F7).

**Handoff (developer, 2026-11-30)**

- **What changed.**
  - `FileStore` and `LocalFileStore` replace `DocumentStore` and
    `LocalDocumentStore`, which are deleted. `save`, `open`, `exists` and
    `delete` each take a `FileKey`: a kind (`planFile`, `document`,
    `photoOriginal`, `photoDisplay`), a property id, a row id and an
    extension. The key's constructor throws an `ArgumentError` for ids that
    aren't UUIDs (any version, either case) and for extensions outside the
    kind's list. `FileKey.relativePath` builds the path.
  - Plan files and documents keep `documents/<propertyId>/<rowId>.<ext>`.
    Photos get `photos/<propertyId>/<rowId>.<ext>` and
    `photos/<propertyId>/display/<rowId>.jpg`.
  - Extension lists: plan files and documents take S02-10 AC1's 13. S03-18
    may give documents their own list. Photo originals take jpg, jpeg, png,
    heic and heif; display copies take jpg. S03-15 can adjust these.
  - `sweep(removes)` is the store's fifth method. It takes a predicate, not
    a path. It lists only regular files under `documents/` and `photos/`:
    links are neither followed nor deleted. Files are collected first, then
    deleted one by one, and a failure is caught per file.
  - The domain rules are in `core/domain/stored_files.dart`: `isUuid`,
    `FileKind`, `FileKey`, `storedDocumentExtension` and `FileSweepRule`.
    They are pure Dart.
- **A row's path (AC2).** `Document.fileKey` (in `mappers.dart`) is a plan
  file for a `planSource` row, and a document otherwise. Its extension
  comes from the row the way S01-8 and S02-10 chose it at save: the
  lowercase extension of the stored file name, or else the first extension
  of its MIME type. It is null when the ids aren't UUIDs or the type is
  unknown. `PlanImportService` still writes `local_path`, now as
  `key.relativePath`, which is the same value as before. Nothing in `lib/`
  reads it any more, and a test scans `lib/` for `.localPath` and
  `local_path`.
  - Releasing returns rows, not paths. `PlanDocumentRepository.release(id)`
    returns the released `Document` (it was `releaseIfUnlinked`, which
    returned `local_path`). `PlanEditResult.releasedFiles` holds the rows,
    and `releasedPaths` is now a getter that builds the paths.
    `PlanRepository.discardEdit` returns the rows. The service deletes each
    copy at the path built from `fileKey`.
  - Opening goes through `documentFile(store, document)`
    (`core/data/document_files.dart`). A row with no `fileKey` gets the
    existing "This file is no longer on this phone." and the opener isn't
    called.
- **Sweep (AC3).** `FileSweep` (`core/data/file_sweep.dart`) reads every
  `documents` row, deleted or not, and the ids that live versions link
  (`DocumentRepository.allIncludingDeleted`,
  `PlanDocumentRepository.linkedDocumentIds`, both new read methods). From
  them it builds `FileSweepRule`:
  - a `planSource` row that is deleted and linked by no live version is
    released: its file is deleted whatever its age;
  - every other row's path is named and kept, whatever its age (Q63);
  - a file no row names is deleted when it is more than one day older than
    the clock (exactly one day is kept).

  So a file that a deleted receipt, letter or other document names is kept,
  ready for the 30-day rule that S03-15 and S03-18 add. The sweep runs from
  `AppStartUp` after the first frame (shared with S03-22, NFR-3), and its
  failures are caught.
- **AC4.** Since no path is read from a row, a `local_path` of
  `../shared_prefs/x.xml`, `wildlife_plan_tracker.sqlite` or an absolute
  path is ignored. Opening, deleting and releasing reach only
  `documents/<propertyId>/<rowId>.pdf`. A row whose own ids are path tricks
  names no file.
- **Files.**
  - New in `lib/`: `core/domain/stored_files.dart`,
    `core/data/file_store.dart`, `core/data/document_files.dart` and
    `core/data/file_sweep.dart`.
  - Changed in `lib/`: `core/data/plan_import_service.dart`,
    `core/data/providers.dart` (`fileStoreProvider` replaces
    `documentStoreProvider`; `fileSweepProvider`),
    `core/data/mappers.dart` and `features/plan/plan_files.dart`.
  - Deleted: `core/data/document_store.dart`.
  - **Repositories touched** (kept small, for S03-21):
    - `plan_document_repository.dart`: `releaseIfUnlinked` renamed to
      `release`, returning the row. Its soft-delete write is unchanged.
      Added `linkedDocumentIds()`, a read.
    - `plan_repository.dart`: `PlanEditResult.releasedFiles`, and
      `discardEdit`'s return type. The release loops call `release`.
    - `document_repository.dart`: added `allIncludingDeleted()`, a read.
  - S03-24 should move `file_store.dart` and `document_files.dart` to
    `core/platform/` with the other adapters.
- **Tests** (63 new): `test/core/data/file_store_test.dart`, which replaces
  `document_store_test.dart` (S01-8 AC7 and AC10 now on `FileKey`, with
  UUIDs), `test/core/domain/stored_files_test.dart`,
  `test/core/data/file_sweep_test.dart` (real files, set modification
  times, links), `test/core/data/stored_paths_test.dart` (AC2's fixture of
  18 rows as v0.1.0 and v0.2.0 wrote them, the scan of `lib/`, and AC4 on
  real files) and `test/features/import/stored_paths_widget_test.dart`
  (AC2 and AC4 in the wizard).
- **Existing tests.** No assertion of S02-10's or S02-11's tests changed,
  except one QA fixture (below). Only the test harness moved to the new
  API:
  - `FakeDocumentStore` became `FakeFileStore`, with the same `files`,
    `deleted` and `root`, plus `modified` for the sweep. `TestApp` overrides
    `fileStoreProvider`.
  - Three subclass fakes now override `save(FileKey, PickedFile)`.
  - `plan_import_service_qa_test`'s `copyOf` opens `fileKey`.
  - S02-5 AC11's tests call `releaseIfUnlinked` through a test extension in
    `data_test_helpers.dart`. It returns `release(id)?.localPath`, so their
    assertions are unchanged; `migration_qa_test.dart` imports it.
- **For QA and the analyst.**
  1. `plan_files_qa_test.dart`, "QA S02-10 AC7 S02-11 AC8 …", used two made-up
     "Sprint 1" rows whose `local_path` the app never wrote (`legacy.pdf`
     for a row whose copy S01-8 would have named `<id>.pdf`, and `notes.bin`
     for a type v0.1.0 refused). The `Plan` row now has the path S01-8
     would have written, and its assertion is unchanged. The `Notes` row
     (`application/octet-stream`) can't be opened without reading its stored
     path, so it now shows "This file is no longer on this phone." where it
     used to say "No app on this phone can open this file". The test's name
     says so. The app never stores such a row, so users see no change. With
     this, `noAppToOpenMessage(null)` ("this file") can't be reached from
     opening a file any more.
  2. S02-5 AC11 says `releaseIfUnlinked` "returns its local path, so the
     caller can delete". That conflicts with this story's "never read" and
     D12, so the app's method now returns the row. The analyst may want to
     reword S02-5 AC11 to say so.
  3. The sweep runs only at start-up. If the app isn't restarted, a file
     whose after-commit delete failed stays until the next start.

**QA (2026-11-30, round 1)**

- **Failed QA** at commit `38b34a2`: AC1, AC2 and AC4 pass; AC3 fails on
  D03-1.
- **D03-1 (major):** when `documents/` or `photos/` is itself a link, the
  sweep lists the folder through it (`followLinks: false` applies only
  inside); with `photos` linked to the app folder it deleted the database
  and `device_id`. Skip a top folder that isn't a real directory, and check
  each file stays inside it. The test `QA S03-23 AC3 D03-1: …` is skipped
  with the ID.
- **D03-2 (minor):** see S03-22; the sweep waits on a retried device id.
- AC2 holds for every row v0.1.0 and v0.2.0 could write: QA copied both
  versions' naming code from the tags and compared it with
  `Document.fileKey` over 51 chosen and 3,000 random names (case, no
  extension, two dots, HEIC/HEIF, TIFF/TIF, folders, long names). A
  database as those versions left it, every file a year old, loses only the
  released plan file and an old stray.
- The two decisions for the analyst are judged in the report: reword S02-5
  AC11 with a dated note (`release` returns the row; D12 wins), and accept
  the "Notes" row's new message (no release could write that row).

**Follow-up: D03-1 and D03-2 fixed (developer, 2026-11-30)**

- **D03-1.** `LocalFileStore.sweep` resolves the app folder, skips a
  `documents/` or `photos/` that isn't a real directory (a link is
  skipped whole, nothing logged), and deletes a file only when its
  resolved path is the listed path, inside the real store folder.
- **D03-2.** `deviceIdProvider` has `retry: (_, _) => null` (the Riverpod
  3.5 API, checked in its source), and `runStartUpTasks` waits at most
  10 seconds (`deviceIdWait`) for the device id before it sweeps.
- **Files.** `app/lib/core/data/file_store.dart`,
  `app/lib/core/data/providers.dart` (only `deviceIdProvider`),
  `app/lib/start_up.dart`; tests in `app/test/core/data/file_store_test.dart`
  (3 new), `app/test/start_up_test.dart` (2 new), and QA's two tests
  un-skipped in `stored_files_qa_test.dart` and
  `device_identity_qa_test.dart`. No repository was touched.
- **Verify.** `flutter test --plain-name D03 test/core/data/file_store_test.dart test/core/data/stored_files_qa_test.dart test/start_up_test.dart test/core/data/device_identity_qa_test.dart`.
  Full suite: 1,971 passed, 2 skipped (the Central-time guards) in UTC;
  1,973 passed with `TZ=America/Chicago`. `flutter analyze`: no issues.
- **QA's observations.** Observation 3 (photos, S03-15) is unchanged: a
  real `photos/` folder is still swept, and S03-15 must still name photo
  rows in `FileSweep` before it stores one. Observation 4 (receipts'
  extensions, S03-18) is unchanged: naming is still `Document.fileKey`'s,
  and QA's guard test passes as before. The fix only removes candidates
  (linked folders, files that resolve elsewhere); it never adds one.

**QA (2026-11-30, round 2b)**

- **Done** at commit `83b1925` (the fixes `b470874`, merged with S03-21).
  AC1 to AC4 pass on the merged tree. D03-1 and D03-2 are fixed; no new
  defect.
- **D03-1.** QA's 36 new tests (`app/test/core/data/file_sweep_links_qa_test.dart`)
  run the real sweep over a database, with the database, its journal,
  `device_id`, shared prefs, a kept receipt and files in the parent and
  elsewhere all a year old. `documents/` or `photos/` as a link to the app
  folder, its parent (absolute and relative), elsewhere, a dangling target,
  a chain, or the other store folder; either as a plain file or a named
  pipe; links inside to the database, `device_id` and the kept file; a hard
  link to the database; four swaps made between the listing and the delete
  (the top folder to the app folder, a property folder to `..`, a property
  folder to another property's folder holding a kept file of the same name,
  a file to a link to the database) and a folder swapped for a file; the
  app folder through an absolute link (as `/data/user/0`), a relative link,
  two links, `..` and `.` in its path; names such as `..pdf`, `...`, `..x/`
  and backslashes. Nothing it must keep was ever deleted, and real strays
  were still swept. 18 of the 36 fail on the code before the fix.
- **D03-2.** Read in riverpod 3.5.0: the provider's `retry` wins over the
  container's and the default (`element.dart:818`), and null ends in
  `AsyncError(retrying: false)`. QA's 7 tests (`app/test/start_up_qa_test.dart`)
  show no retry even under a container that retries every millisecond,
  the sweep held exactly 10 s by a device id that never comes (not at
  9.999 s), run at 3 s when the id comes at 3 s, and a normal start done
  well within a second.
- **Observation 9 (for S03-26):** a process swapping a folder for a link
  continuously can still win the tiny window between the resolve check and
  the delete (18 of 2,964 sweeps in a 20-second probe). Nothing in the app
  makes links, so it isn't a defect, but S03-26's restore must refuse link
  entries in a zip and must not unpack while the sweep runs.
- `flutter analyze`: no issues. `flutter test`: 2,069 passed, 2 skipped
  in UTC; 2,071 passed with `TZ=America/Chicago`.

### S03-24 Shared state and adapters move to `core/`, and one "today"

Status: Done
Traces: F10, F11, D2 ("today" is the phone's local date, from one provider), D10 (a feature imports `core/` and itself); LOG-8, LOG-7, SCH-5 (notifications open the right property)

Plumbing story: one mechanical change, so the map, photos, schedule, census,
reports and settings don't import two unrelated feature folders each. Nothing
a user sees changes, except that "today" now moves on at midnight and on
resume (AC2) and outside routes name their property (AC4).

**Acceptance criteria**

1. Given the moves listed in F10, then every test passes unchanged, and a new
   test fails if a file under `features/<a>/` imports `features/<b>/`.
   [unit]
2. Given `todayProvider`, then it gives the phone's local date, and updates
   when the app resumes and at local midnight; the dashboard, the plan
   providers and the selected year follow it. [unit, with a fake clock]
3. Given the domain import test, then it also fails on `package:drift`, an
   import from outside `core/domain/`, `toLocal()` and `DateTime.now()`.
   `entry_list.dart` takes the local creation time as a parameter. [unit]
4. Given a route that can be opened from outside the app (today a notification;
   later a shared link), then it names its property, and opening it makes that
   property current first. `/log/new?propertyId=B&practiceKey=K` opened while
   A is current makes B current and opens B's log form for K. Without
   `propertyId`, the route keeps today's behaviour (the current property). An
   unknown or deleted property id opens Home for the current property and no
   form. [widget]

**Notes for the developer**

- Moves (F10): `core/app/` for the current property, `todayProvider`, the
  selected year, and the plan and dashboard providers (from
  `features/plan/year_providers.dart` and
  `features/properties/current_property.dart`); `core/widgets/` for widgets
  several features use (`notice_banner.dart`, `advice_view.dart` and the
  like); `core/platform/` for the adapters now in `core/data/`
  (`link_opener.dart`, `plan_file_picker.dart`, `document_opener.dart`,
  `network_check.dart`). Sprint 3's location, camera, gallery and notification
  services go there too.
- When the selected year is the current year and the date passes New Year, it
  follows to the new year. A past year the user picked stays picked.
- S03-5 AC8 relies on AC4 for its log form route.
- Do it as one commit with only moves and import fixes, then the provider, so
  the review is easy.
- In a separate commit after the moves, delete `StepError` from
  `features/import/wizard_layout.dart`. It has had no caller since S02-19
  AC10, and its comment still quotes "Tick at least one activity to
  continue." (Sprint 2's triage, QA observation 6a-1.)

**Handoff (developer, 2026-11-30)**

- **Moves (old → new, all under `app/lib/`, with `git mv`).** For other
  branches' imports, replace each old path with the new one, in
  `package:wildlife_plan_tracker/…` imports and relative ones alike.
  - `core/app/` (app-wide state):
    - `app_routes.dart` → `core/app/app_routes.dart` (`app.dart` still
      exports it, so `import 'package:wildlife_plan_tracker/app.dart'` keeps
      giving `AppRoutes`)
    - `features/properties/current_property.dart` → `core/app/current_property.dart`
    - `features/plan/year_providers.dart` → `core/app/year_providers.dart`
    - `features/notices/screen_notice.dart` → `core/app/screen_notice.dart`
    - `features/import/import_steps.dart` → `core/app/import_steps.dart`
      (`WizardMode`, which `app_routes.dart` needs)
  - `core/widgets/` (widgets used by more than one feature):
    - `features/forms/form_validation.dart` → `core/widgets/form_validation.dart`
    - `features/links/learn_more.dart` → `core/widgets/learn_more.dart`
    - `features/links/open_link.dart` → `core/widgets/open_link.dart`
    - `features/plan/advice_view.dart` → `core/widgets/advice_view.dart`
    - `features/plan/coverage_banner.dart` → `core/widgets/coverage_banner.dart`
    - `features/plan/notice_banner.dart` → `core/widgets/notice_banner.dart`
    - `features/plan/status_pill.dart` → `core/widgets/status_pill.dart`
    - `features/plan/year_button.dart` → `core/widgets/year_button.dart`
    - `features/plan/discard_edit.dart` → `core/widgets/discard_edit.dart`
    - `features/plan/plan_files.dart` → `core/widgets/plan_files.dart`
    - `features/plan/plan_summary.dart` → `core/widgets/plan_summary.dart`
    - `features/properties/acreage_notice.dart` → `core/widgets/acreage_notice.dart`
    - `features/properties/add_property_prompt.dart` → `core/widgets/add_property_prompt.dart`
    - `features/properties/county_field.dart` → `core/widgets/county_field.dart`
    - `features/properties/county_picker_screen.dart` → `core/widgets/county_picker_screen.dart`
    - `features/properties/district_section.dart` → `core/widgets/district_section.dart`
    - `features/properties/ecoregion_field.dart` → `core/widgets/ecoregion_field.dart`
    - `features/properties/property_switcher_sheet.dart` → `core/widgets/property_switcher_sheet.dart`
    - `features/log/log_work_fab.dart` → `core/widgets/log_work_fab.dart`
    - `features/log/entry_texts.dart` → `core/widgets/entry_texts.dart`
    - `features/schedule/schedule_widgets.dart` → `core/widgets/schedule_widgets.dart`
  - Within the features: `features/plan/new_version_dialog.dart` →
    `features/import/new_version_dialog.dart` (only the wizard's review step
    uses it).
  - `core/platform/` (adapters):
    - `core/data/link_opener.dart` → `core/platform/link_opener.dart`
    - `core/data/plan_file_picker.dart` → `core/platform/plan_file_picker.dart`
    - `core/data/document_opener.dart` → `core/platform/document_opener.dart`
    - `core/data/network_check.dart` → `core/platform/network_check.dart`
    - `core/data/device_id_store.dart` → `core/platform/device_id_store.dart`
    - `core/data/file_store.dart` → `core/platform/file_store.dart`
    - `core/data/document_files.dart` → `core/platform/document_files.dart`
  - Code moved between files (not a whole file):
    - `EntryTile` (from `features/log/entries_screen.dart`) and `openEntry`
      (from `features/log/entry_screen.dart`) → new
      `core/widgets/entry_tile.dart`: Home's "Recent entries" uses both.
    - `localToday` (from `year_providers.dart`) → new `core/app/today.dart`.
    - The ecoregion model (`EcoregionSource`, `MinimumAcresRange`,
      `Ecoregion`, `CountyEcoregions`, `EcoregionData`) →
      `core/domain/ecoregion.dart`, and `supportedDataFormat` →
      `core/domain/data_format.dart`, because `property_input.dart` (domain)
      imported `core/catalog/ecoregion_data.dart` (AC3). The parser stays in
      `ecoregion_data.dart`, which re-exports the model, and
      `data_file_checks.dart` re-exports the constant, so every import of
      them (tests, `tool/`) still works; both stay pure Dart with relative
      imports (`pure_dart_parsers_test` passes).
  - The `features/forms/`, `features/links/` and `features/notices/`
    folders are gone (their files were shared).
- **AC1.** `test/core/layers_test.dart` with helpers in
  `test/support/import_rules.dart`: no file under `lib/features/<a>/`
  imports anything but `core/`, its own folder, `dart:` and packages (so
  another feature, or `app.dart`, fails it), and nothing under `lib/core/`
  imports outside `core/`. Further tests feed the check a cross-feature
  import (relative, `package:`, `export`, a nested folder) and show it fails.
  Nothing was left unmoved.
- **AC2.** `core/app/today.dart`: `todayProvider` (a `Notifier` of the
  local date as a date-only UTC value, read from `clockProvider`) with
  `refresh()`, which tells listeners only when the date changed; and
  `TodayUpdater`, around `MaterialApp.router` in `app.dart`, which refreshes
  it at each local midnight (a timer to `untilLocalMidnight`, rescheduled
  after each run) and when the app resumes (`AppLifecycleListener`). The
  timer lives in the widget, so it is cancelled when the tree goes and tests
  that pump a screen alone have no timer. `selectableYearsProvider`,
  `yearDashboardProvider`, `yearPlanProvider` and `entryRowsProvider` watch
  it; `SelectedYear` listens to it and follows into the new year only while
  it shows the year that just ended. Every other "today" in `lib/` (Home's
  dashboard, the Plan screen, the Agenda and its providers, the log form,
  the Entry screen, the wizard's review, property and practice steps) reads
  `todayProvider`; `clockProvider` is now only read for stamps and by
  `todayProvider`. The log form refreshes `todayProvider` when Save is
  tapped and when its date picker opens, so its future-date check agrees
  with the repository's, which reads the clock at the write (S01-11 AC7's
  and QA S02-7's existing tests move the clock while the form is open, and
  failed without this). Tests: `test/core/app/today_test.dart` (fake clocks:
  the local date, refresh, New Year for the selected year, a past year
  staying picked, the dashboard's 3-of-7 year state and the year list
  following, the plan and entry row providers rebuilding, the midnight
  timer, resume, and Home's year button moving from 2026 to 2027 at
  midnight).
- **AC3.** `test/core/domain/no_flutter_imports_test.dart` keeps S01-2
  AC13's test and adds `S03-24 AC3` tests: the domain imports no Flutter,
  no `package:drift`, nothing outside `core/domain/`, and its code (comments
  stripped) has no `toLocal()` or `DateTime.now()`; more tests show the
  check fails on each. `entryRows` takes `localTime` (required, like
  `entryDetail`'s), and the app passes `(t) => t.toLocal()`.
- **AC4.** `AppRoutes.logPractice(key, propertyId: …)` adds `propertyId`.
  `/log/new` with `propertyId`: the router's guard (`propertyExists`, now
  shared with the Agenda as `_guardProperty`) sends an unknown or deleted
  id to Home; otherwise the form is built for that property
  (`EntryFormScreen.propertyId`) inside `OpensForProperty`
  (`core/app/property_route.dart`), which makes it current and goes Home if
  it is deleted while open. Without `propertyId`, nothing changes. S03-5's
  `/home?propertyId=B` can use the same wrapper. Tests:
  `test/core/app/property_route_test.dart`. The Agenda keeps its own
  make-current code (S02-18 AC6), unchanged.
- **`StepError`** is deleted from `features/import/wizard_layout.dart`
  (observation 6a-1). I can't commit, so the "moves first, then the
  provider, then `StepError`" commits are for the main session to split if
  it wants; the moves and import fixes touch only import lines, apart from
  the `EntryTile`/`openEntry` and ecoregion extractions above.
- **Existing tests changed beyond imports.**
  - `test/core/data/file_store_test.dart` (`S03-23 AC1: no method of
    FileStore takes a path`): the path it reads is now
    `lib/core/platform/file_store.dart`. QA's S03-23 tests may name the old
    path the same way.
  - 14 `entryRows(…)` calls in `entry_list_test.dart`,
    `entry_validation_qa_test.dart`, `outside_plan_years_test.dart`,
    `retired_practices_test.dart`, `retired_practices_qa_test.dart` and
    `rules_advise_qa_test.dart` gain `localTime: (t) => t.toLocal()`, the
    conversion the function made itself before, so each expects what it did.
  - Test files were not moved to mirror the new folders, to keep the merge
    with QA's work simple; they can follow later.
- **CLAUDE.md:** the layout block lists `core/app/`, `core/widgets/`,
  `core/platform/` and `core/map/`, and the domain and feature rules.
- **How to verify.** From `app/`: `flutter analyze`; `flutter test`; and
  `TZ=America/Chicago flutter test`. On 2026-11-30: no analyzer issues;
  2,053 tests pass in UTC with 2 skipped (the Central-time guards), and
  2,055 pass with `TZ=America/Chicago`. 27 tests are new.

**QA (2026-11-30, round 3)**

- **Failed QA** at `db41107`. AC1 and AC3 pass; AC2 fails on D03-40 and
  AC4 on D03-41. Details are in `docs/qa/sprint-03-report.md`, "Round 3:
  S03-24 and S03-25".
- **D03-40 (minor):** a "Log work" form open at New Year is replaced, and
  what was typed is lost. The form watches the shown year (or `today`'s
  year with `date=today`), which now moves at midnight. For a practice
  that isn't in the 2027 plan (say, a plan ending 2026), the form at
  midnight on Dec 31, or on a resume after it, becomes "This practice
  isn't in your plan for 2027." Before S03-24, the same steps save the
  Dec 31 entry. The fix: the form takes its year once, when it opens.
- **D03-41 (minor; fix before S03-5 AC8):** the log form opened with `go`,
  as a notification opens it, saves the entry. Then `router.pop` throws
  "There is nothing to pop", and the form stays open, so a second Save
  stores the entry twice. The fix: go Home when the router can't pop.
  QA's failing tests are skipped with the IDs.
- **Checked as asked.**
  - The layer test caught a feature importing another feature and `core/`
    importing a feature, `app.dart` or `test/`, in a scratch copy (7 of 8
    forms). A conditional import's second URI isn't read (observation 40).
  - The domain test caught `package:drift`, outside imports, `toLocal()`
    and `DateTime.now()` (observation 41 lists forms it misses that AC3
    doesn't name).
  - The midnight timer, resume, a resume five days later across New Year,
    a past year staying picked, and Central time (two tests that run only
    there) all work.
  - The log form's refresh is right. Without it, exactly the 3 tests the
    handoff names fail. With it, the form and the repository run the same
    check on the same clock, and the repository's date is never earlier.
  - Outside routes name their property, and an unknown or deleted id goes
    Home.
  - Main screens, recorded before (`3210c0b`) and after, show the same
    texts, icons and tooltips.
  - The handoff's changed tests are exactly the file-store path and 14
    `entryRows` calls. Every other changed test file changed only its
    imports.
- `flutter analyze`: no issues. `flutter test`: 2,147 passed and 8 skipped
  in UTC; 2,151 passed and 4 skipped (the defects' tests) with `TZ=America/Chicago`.

**Handoff, follow-up (developer, 2026-11-30): D03-40 and D03-41**

- **D03-40.** `EntryFormScreen` (`app/lib/features/log/entry_form_screen.dart`)
  is stateful and keeps its year from the first build that shows the form;
  until then (while the plan loads) it follows the shown year, or `today`'s
  year with `date=today`, as before. Midnight and a resume no longer
  rebuild it for the new year, so the typing stays and Save stores the
  Dec 31 entry. The refresh of `today` on Save and when the date picker
  opens is unchanged.
- **Observation 42 (same kind, one word).** `entryViewProvider`
  (`app/lib/features/log/entry_providers.dart`) watches `todayProvider`
  instead of reading it, so an open Entry screen follows New Year. It is
  not a form, so nothing typed can be lost.
- **D03-41.** After a save, the form (and "Edit entry") pops with its result
  when the router can pop; otherwise it makes the form's property current
  and goes to Home (Home still opens if that settings write fails, since
  the entry is already saved). Closing is outside the save's `try`, so a
  saved entry never shows "The entry couldn't be saved." Save is disabled
  from the first tap and stays disabled
  once the entry is saved; a failed save enables it again. S03-5 AC8's
  practice-chore route works opened with `push` or `go`. Opened with `go`,
  no "Entry saved" snackbar shows (that is the pushing screen's job);
  S03-5 can add one if wanted.
- **Tests.** QA's 3 defect tests in `app/test/core/app/today_qa_test.dart`
  are un-skipped. New: `app/test/features/log/log_form_today_test.dart`, 6
  tests. 5 fail before the fix (D03-40 on resume; B's form opened with
  `go` over midnight; a second Save on a form opened with `go`; "Edit
  entry" opened with `go` for another property; observation 42). The
  sixth, Save tapped twice at once, passed before too and guards the new
  disable-on-first-tap.
- **How to verify.** From `app/`: `flutter analyze` (no issues);
  `flutter test`: 2,156 passed, 5 skipped in UTC (the 2 Central-time
  guards, QA's 2 Central-time tests and D03-10's test);
  `TZ=America/Chicago flutter test`: 2,160 passed, 1 skipped (D03-10's test).

**QA (2026-12-01, round 5)**

- **Failed QA** at `99c0e3a` (the fixes merged with S03-26). **D03-40 and
  D03-41 are Fixed.** AC1, AC2 and AC3 pass. AC4 fails on a new defect,
  D03-60. Details are in `docs/qa/sprint-03-report.md`, "Round 5: S03-24
  re-check (D03-40, D03-41)".
- **D03-40 (Fixed).** QA tried a planned practice, a practice the plan
  doesn't have in 2027 (a plan ending 2026, and a version 2 that drops it
  from Jan 1, 2027), a `date=today` form, unplanned work and "Edit
  entry". Each crossed New Year at midnight and on a resume on Jan 3, in
  UTC and in Central time (plus one test at fixed UTC instants that runs
  only in Central). Each keeps what was typed and stores the Dec 31, 2026
  entry. Form and repository agree: after a resume, the date picker ends
  at the new today, and a clock set back makes both refuse the same
  future date.
- **Observation 42 (fixed).** An open Entry screen shows "Retired" when a
  version takes effect at midnight, with no loading frame and the same
  scroll position.
- **D03-41 (Fixed).** Double and triple taps (also during a slow save), a
  failed save then a retry, and "Edit entry" opened with `go` (changed
  and unchanged) each write once. S03-5 AC8's route
  (`/log/new?propertyId=B&practiceKey=K&date=today`) saves one entry for
  B and lands on B's Home, whether it is opened with `push` or `go`.
- **D03-60 (minor; fix before S03-5 AC8 pushes the route):** a form under
  a pushed outside route switches to that route's property. With A's
  "Log work" form open, pushing B's route makes B current, and A's form
  (which follows the current property) is rebuilt for B. Unplanned work
  typed for A is then saved for **B**. A planned practice's form becomes
  "This practice isn't in your plan for 2026.", and the typing is lost.
  The fix: the form keeps its property from when it opened, as it now
  keeps its year. QA's 2 failing tests are skipped with the ID. The
  analyst may move this to S03-5.
- **For the analyst (S03-5), observations 60 and 61.** After a `go`,
  there is no "Entry saved" snackbar (the developer left this to S03-5).
  A form opened with `go` has no back button, and the system Back closes
  the app, so Save is the only way to Home.
- `flutter analyze`: no issues. `flutter test`: 2,239 passed and 7
  skipped in UTC; 2,244 passed and 2 skipped (D03-60's tests) with
  `TZ=America/Chicago`. QA added
  `app/test/features/log/log_form_today_qa_test.dart` (25 tests).

**Handoff, follow-up (developer, 2026-12-01): D03-60**

- **What changed.** The "Log work" form keeps the property it opened with,
  as it keeps its year (D03-40). `_EntryFormScreenState`
  (`app/lib/features/log/entry_form_screen.dart`) sets `_propertyId`
  with `_year` in the build that first shows the form; until then
  (while the plan loads) it follows the route's property or the current
  one, as before. Afterwards a property made current by another route
  no longer rebuilds the form: its plan, the saved entry's property and
  `_close` (which, when it can't pop, makes the form's own property
  current and goes Home, D03-41) all use the kept property. "Edit
  entry" already uses the saved entry's property; unchanged.
- **Not changed.** Observations 60 and 61 (no "Entry saved" and no back
  button after a `go`) are left to the analyst and S03-5; the forms
  close exactly as before.
- **Tests.** QA's 2 D03-60 tests in
  `app/test/features/log/log_form_today_qa_test.dart` are un-skipped,
  bodies unchanged. New in `app/test/features/log/log_form_today_test.dart`:
  A's unplanned form opened with `go`, under B's pushed route, saves for
  A and lands on A's Home (fails before the fix, as do QA's 2), and an
  "Edit entry" guard (passes before and after).
- **How to verify.** From `app/`: `flutter analyze` (no issues);
  `flutter test`: 2,287 passed, 8 skipped in UTC;
  `TZ=America/Chicago flutter test`: 2,292 passed, 3 skipped.

**QA (2026-12-01, round 6b)**

- **Done** at `93b47b5`. **D03-60 is Fixed.** All 4 criteria pass, and no
  defect is open. Details are in `docs/qa/sprint-03-report.md`, "Round 6b:
  S03-24 re-check (D03-60)".
- **Checked as asked.** Each case keeps A's form for A:
  - A's unplanned and planned forms under B's pushed route (round 5's 2
    tests, un-skipped with their bodies unchanged);
  - A's planned form under B's route, which is saved first, with A's
    form then saved and closed to Home (one entry each for A and B,
    under A's version);
  - A's form opened with `go` under B's pushed route;
  - B's route opened with `go` over A's form (which replaces it);
  - "Edit entry" for A's entry under B's route.
- **The form still loading when B becomes current.** Once A's plan
  loads, the form is B's (observation 81; 2 skipped QA tests show it).
  This is the gap D03-60's fix idea accepted, and the handoff says so.
  Nothing has been typed in that moment, and the window is one database
  read. S03-5 can close it by taking the property in `initState`.
- **For the analyst (S03-5), observation 80:** after A's form saves
  under B's route, it pops to Home, which shows B (B's route made it
  current).
- `flutter analyze`: no issues. `flutter test`: 2,534 passed and 7 skipped in UTC;
  2,539 passed and 2 skipped with `TZ=America/Chicago`. QA added
  `app/test/features/log/log_form_property_qa_test.dart` (4 tests, 2 of
  them skipped).

### S03-25 Done marks keep one row

Status: Done
Traces: F13, D1 (a row fully named by other ids gets a UUID v5 made from them); Q5 and Q25 (marks count as work logged); prepares SYN-4

Plumbing story. A done mark is "this practice, this property, this year", so
two phones marking the same practice should make the same row.

**Acceptance criteria**

1. Given a done mark, then its id is the UUID v5 of the property id, practice
   key and year. Marking, undoing and marking again leaves one row with
   `deleted_at` null. [unit]
2. Given marks made before this story, with random ids, then they still count,
   undoing them works as before, and marking again after an undo uses the new
   id. No migration is needed. [unit]

**Notes for the developer**

- Put the namespace and the helper in `core/domain/ids.dart`: one fixed app
  namespace UUID, written once and never changed, and
  `derivedId(List<String> parts)` with an unambiguous join of the parts. The
  `uuid` package (approved) makes v5 ids. Migration steps that create rows use
  the same helper (D9).
- Marking again clears `deleted_at` on the same row, through S03-21's write
  path, rather than inserting a new one.
- `plan_documents` keeps random ids: only an Owner edits a plan (F13). New link
  tables follow D1.

**Handoff (developer, 2026-11-30)**

No schema change, no migration, no new package (`uuid` was already in), no
screen change.

- **Derived ids (D1 wire format; never change any of this).**
  - Namespace: `derivedIdNamespace = 315ef2f6-080b-4f13-b4c1-d0149114919b`
    (a random v4, generated once for this story).
  - Name format: the parts as netstrings, joined. Each part is encoded as
    UTF-8 and written `<byte length in decimal>:<bytes>,`, so `['ab', 'c']`
    is `2:ab,1:c,`. It is unambiguous whatever the parts hold.
  - `derivedId(parts)` is the RFC 4122 UUID v5 (SHA-1) of that name in the
    namespace. An empty list throws an `ArgumentError`.
  - By rule the first part is the table's wire name, so rows of two tables
    named by the same ids never share an id. A done mark is
    `practiceCompletionId(propertyId, practiceKey, year)` =
    `derivedId(['practice_completions', propertyId, practiceKey, '<year>'])`,
    the year in decimal (`2026`). AC1's "UUID v5 of the property id, practice
    key and year" is read as these parts behind the table tag; QA, flag it
    if the tag should go (it can't change once marks are written).
  - The tests pin vectors worked out with Python's `uuid.uuid5`, an
    independent implementation; e.g. `practiceCompletionId('p', 'k', 2026)`
    is `30aec393-34a1-57eb-bbd5-c7379d462a3d`.
- **`markDone`** (still in one transaction, through `RowWriter`): a live mark
  for the property, practice and year (any id, so a pre-S03-25 random-id mark
  too) is returned as it is. Otherwise the derived row is restored with
  `writer.update(..., deletedAt: null)` (stamped, reported to the sink as an
  `update`), or inserted with the derived id when it doesn't exist.
  `undoDone` is unchanged: it soft-deletes every live mark for the practice
  and year, legacy or derived.
- **Reads unchanged.** `watchCompletions`, S02-12's `hasWorkLogged` and Q92's
  "count under the version that sets the year's targets" all filter by
  property, practice key, year and `deleted_at`, never by id; a test checks
  `hasWorkLogged` with a legacy mark, its undo and a new mark.
- **Files.** New `app/lib/core/domain/ids.dart` and
  `app/test/core/domain/ids_test.dart`; changed
  `app/lib/core/data/repositories/completion_repository.dart`,
  `app/test/core/data/completion_repository_test.dart` and
  `app/test/features/home/dashboard_qa_test.dart` (one assertion).
- **Changed tests.** Two tests asserted the behaviour AC1 reverses:
  - Sprint 1's "marking done again after undo makes a new mark"
    (`completion_repository_test.dart`) is replaced by AC1's "leaves one
    row" test; its new-id case lives on for legacy marks (AC2, "marking
    again after undoing a legacy mark uses the new id").
  - `app/test/features/home/dashboard_qa_test.dart`, "QA S01-10 AC8: marks
    in 2025 and 2026 are separate...": after Undo and Mark done again in
    2026 it expected a third row. It now expects two rows, with 2026's the
    same id as before; the rest of the test is unchanged.
- **Verify.** `flutter test test/core/domain/ids_test.dart
  test/core/data/completion_repository_test.dart` (tests named
  `S03-25 ACn: ...`).
- **Not done here.** `plan_documents` keeps random ids (F13), and
  `_from1To2`'s `plan_documents` rows keep `newId()`. New link tables (D19)
  and migration steps that create named rows (D9) should call `derivedId`
  with their table name first.

**QA (2026-11-30, round 3)**

- **Done** at `db41107`. AC1 and AC2 pass, with no defect. Details are in
  `docs/qa/sprint-03-report.md`, "Round 3: S03-24 and S03-25".
- **The fixed values, checked independently.** Python's `uuid.uuid5`, over
  the UTF-8 netstring name in namespace
  `315ef2f6-080b-4f13-b4c1-d0149114919b`, gives all 5 of the developer's
  vectors. A SHA-1 worked by hand gives one of them too. QA's 11 tests
  (`app/test/core/data/completion_qa_test.dart`) add Python vectors for
  odd practice keys (`:` and `,`, emoji, quotes, backslash, empty, 300
  characters) and other years. Through the repository they cover: mark,
  undo and mark again; two years and two practices; two properties; a
  double tap; another phone's row restored; a legacy mark beside a deleted
  derived row; two legacy marks undone; and Q92's `hasWorkLogged`.
- **The table name in the id (the developer's question): keep it.** It
  adds no naming part, so the row is still named by its property, practice
  key and year (D1). It keeps ids unique across tables ("ids are never
  reused"), and the table name is already a fixed wire name (D6). For the
  analyst: reword AC1 to state the exact format, since it can't change once
  marks exist. Record the same rule for D19's link tables, with a fixed
  order of the two ids (sorted, for a link between two rows of the same
  table).
- `flutter analyze`: no issues. `flutter test`: 2,147 passed and 8 skipped
  in UTC; 2,151 passed and 4 skipped (the defects' tests) with `TZ=America/Chicago`.

### S03-26 Export a backup and restore it

Status: Done
Traces: SYN-10 (the export and restore part, brought forward by the owner, O3), F6, F7 (the zip is untrusted input), D4 (a restore gets a new device id), D9; NFR-2, NFR-4

As a landowner, I want to save everything in the app to one file and bring it
back on another phone, so that a new phone, a reinstall or a failed upgrade
never costs me my records.

Writing a zip and opening the share sheet use `archive` and `share_plus`,
approved by the owner on 2026-11-30 (O3), provided each is still actively
maintained when added. The SHA-256 of each file uses `crypto` (publisher
`dart.dev`, so it may be added without asking; record it, as CLAUDE.md's
package policy says).

**Acceptance criteria**

1. Given `app/pubspec.yaml`, then `archive`, `share_plus` and `crypto` are added
   with `flutter pub add` and pinned in `pubspec.lock`. Before adding `archive`
   and `share_plus`, the developer checks on pub.dev that each is actively
   maintained and supports the project's Flutter version and Android's minSdk
   24, and records each one's version, latest release date, SDK constraint and
   platforms in the handoff. If one fails the check, it isn't added: the
   handoff says why, the question goes back to the owner, and the story is
   built against its adapter's fake. Each sits behind an interface
   (`BackupArchive`, `ShareSheet`) that tests fake. [manual]
2. Given the Properties tab's AppBar, then an overflow menu has "Backup and
   restore", and so does Home's overflow menu. Both open a screen "Backup and
   restore" at `/settings/backup`, outside the shell, which also works with no
   property. It has:
   - a button "Export a backup", with the text "Saves everything in the app on
     this phone, every property with its plans, entries, photos and files, in
     one zip file, and opens the share sheet so you can keep it somewhere
     safe, such as your computer or cloud storage.";
   - a button "Restore from a backup", with the text "Replaces everything in
     the app on this phone with a backup you exported before."
   [widget]
3. Given "Export a backup" is tapped, then a zip named
   `wildlife-plan-tracker-backup-<yyyy-MM-dd>.zip` (local date) is written to
   the app's cache folder and handed to the share sheet. It holds
   `manifest.json`, a copy of the database made with `VACUUM INTO`, and every
   file under `FileStore`'s folders. While it runs, the button shows "Preparing
   the backup…" and is disabled. If it fails, a snackbar says "The backup
   couldn't be made. Check that the phone has free space, then try again." and
   the partial zip is deleted. If the data is over Q97's size limit, a snackbar
   says "Your data is larger than 4 GB, so it can't be saved in one backup
   yet." and nothing is written. [widget, with fakes; manual for the share
   sheet]
4. Given a backup, then `manifest.json` has `format` 1, `createdAt` (UTC),
   `schemaVersion`, and for each file its path in the zip, size and SHA-256.
   Exporting a fixture and restoring it into an empty app folder gives the
   same rows, value for value, and the same files, byte for byte. [unit]
5. Given "Restore from a backup" and a picked zip, then each of these is refused
   with its message, and nothing on the phone changes:
   - not a zip, or no manifest or database: "This file isn't a Wildlife Plan
     Tracker backup.";
   - an entry whose name is absolute, contains `..` or a backslash, or isn't
     a path `FileStore` would build (S03-23); a file whose size or SHA-256
     differs from the manifest; a database that fails `PRAGMA
     integrity_check`: "This backup is damaged or unsafe, so it can't be
     restored.";
   - a database from a newer schema version: "This backup was made by a newer
     version of the app. Update the app, then restore it.";
   - a zip, or its unpacked contents, over the size limit (Q97): "This backup
     is larger than 4 GB, so it can't be restored.";
   - less free space than the unpacked contents need: "There isn't enough free
     space on this phone to restore this backup."
   [unit for the checks, widget for one message]
6. Given a valid backup, then a dialog "Replace everything on this phone?"
   says "The backup from Mar 14, 2026 at 3:42 PM replaces all properties,
   plans, entries, photos and files now in the app. This can't be undone.
   Export a backup first if you might need what's here now." with "Cancel" and
   "Replace". Cancel changes nothing. Replace:
   - copies the current database with `VACUUM INTO` to
     `wildlife_plan_tracker.before-restore.bak`, keeping only the newest;
   - replaces the database and the files with the backup's;
   - opens it through the normal start-up path, which upgrades an older
     backup (S02-5, and S03-7 once it exists);
   - makes a new device id (S03-22), whatever the backup holds;
   - returns to the Properties tab with the snackbar "Backup restored".
   [unit, widget]
7. Given the restore is stopped at any step (an error injected before each
   file move and before the database swap), then the next start finds either
   the data from before the restore or the restored data, complete, never a
   mix, and a leftover staging folder is cleaned up. [unit]
8. Given two phones (or one, with an uninstall between), in airplane mode on
   the second: export on the first, share the zip to Files or the computer,
   restore it on the second. The entries, plans and their files are there, a
   plan file and a photo open, and the device id differs from the first
   phone's. A zip with a renamed `../` entry, made by QA, is refused. [manual,
   Needs device]

**Notes for the developer**

- Files: `features/settings/backup_screen.dart`, a `BackupService` in
  `core/data/` (or `core/services/`), the adapters in `core/platform/`, and the
  menu items in `features/properties/` and `features/home/`. S03-20 later adds
  "About" to the same Properties menu.
- Write and read the zip as streams (one entry at a time), so a backup with
  photos doesn't have to fit in memory. Unpack into a staging folder beside the
  app's data, check everything there, and only then swap, by renames, with a
  marker file that tells the next start whether to finish or discard (AC7).
- Close the database before the swap and reopen it through
  `databaseProvider`, so screens restart on the new data.
- Local state comes along in the database (`local_settings`, and S03-7's
  `file_states`). After a restore, `deviceId` is renewed (AC6) and
  `reminders.permissionAsked` is cleared, since they describe a phone; the
  reminder settings and map filters are kept (Q97). S03-15's housekeeping
  rebuilds `file_states` from the files actually present.
- The share sheet's targets may need a connection (Drive, e-mail). Writing the
  zip doesn't, and saving to Files works offline.
- The zip is read as untrusted input (F7): check names before anything is
  written, and never follow a symbolic link.
- Delete earlier export zips from the cache folder at the next export or
  start.
- The story is larger than most. It may be built and checked in two batches,
  export (AC1 to AC4) then restore (AC5 to AC8). The id stays S03-26.
- O15 (2026-11-30) changes nothing here. Refusing a backup from a newer
  version (AC5), upgrading an older one through the normal start-up path
  (AC6) and the manifest's `format` and `schemaVersion` (AC4, D13) are what
  v1.0's compatibility rests on, so they stay. The `before-restore.bak` copy
  (AC6) and the all-or-nothing swap (AC7) protect the phone's data from the
  restore itself, not from an upgrade, so they stay too. Before v1.0 the
  only promise is that the next release restores this release's backup
  (O15; v0.3.0 is the first with export), and AC6's upgrade needs no test
  beyond S03-7's. The "Ready for v1.0" policy test (section 3.1) later
  covers a backup from every earlier v1.x release.

**Handoff (developer, 2026-11-30)**

- **Packages (AC1).** Checked on pub.dev on 2026-11-30, added with
  `flutter pub add`, pinned in `pubspec.lock`. The project's Flutter is
  3.50.1 and Android's minSdk 24.
  - `archive` 4.7.1, released 2026-11-13. SDK `>=3.0.0 <4.0.0`, pure Dart.
    Platforms: Android, iOS, Linux, macOS, web and Windows. Publisher
    `taosengine.com`; 150 of 160 pub points. It brings in `posix` 6.5.4
    (publisher `onepub.dev`), which `archive` itself depends on.
  - `share_plus` 13.3.1, released 2026-10-01. SDK `>=3.10.0 <4.0.0`,
    Flutter `>=3.38.1`, Android minSdk 21. Platforms: Android, iOS, Linux,
    macOS, web and Windows. Flutter Favorite, publisher
    `fluttercommunity.dev`. It brings in `share_plus_platform_interface`
    7.2.0.
  - `crypto` 3.0.8 (publisher `dart.dev`, SDK `^3.4.0`). It was already in
    the lock as a transitive dependency and is now direct. CLAUDE.md asks
    for `dart.dev` packages to be recorded in its stack table. Agents don't
    edit CLAUDE.md, so the main session should add `crypto` (SHA-256 of
    backup files).
  - Each sits behind an interface: `BackupArchive` (`ZipBackupArchive`) and
    `ShareSheet` (`SystemShareSheet`) in `core/platform/`.
- **What's in the zip (AC3, AC4).** `manifest.json` comes first, then
  `wildlife_plan_tracker.sqlite` (a `VACUUM INTO` copy), then every regular
  file under `documents/` and `photos/` whose path `FileKey` would build.
  A link, or a file whose path the store wouldn't build, is left out,
  because a restore would refuse it. The manifest holds `format` 1,
  `createdAt` (UTC, D2), `schemaVersion` and `files`. Each entry in `files`
  has `path`, `size` and `sha256`, the database first. Unknown keys are
  ignored when read (D13).
  - The file is `wildlife-plan-tracker-backup-<yyyy-MM-dd>.zip` (from
    `todayProvider`), written in the cache folder (`getTemporaryDirectory`).
    It is handed to the share sheet as `application/zip`.
  - Earlier exports, and a leftover work folder, are deleted at the next
    export and at start.
  - The size is checked before anything is written: the database's pages
    plus the files, against 4 GB (`backupSizeLimit`, Q97). It is checked
    again on the copy.
  - The zip is written and read one entry at a time, in a background
    isolate. SHA-256 is worked out 1 MB at a time, in an isolate too.
- **Restore steps (AC5 to AC7).** `BackupService.prepareRestore` changes
  nothing outside a fresh staging folder:
  1. A zip over the limit is too large.
  2. It lists the central directory. A file that isn't a zip, or a zip
     with no manifest or no database, is "not a backup".
  3. It checks every entry's name (`isBackupEntryName`): no absolute path,
     no `..`, `.` or empty part, no backslash or `:`, and only the
     manifest, the database or a `FileKey.tryParse` path. Each entry must
     be a plain file: a symbolic link, a folder or a device is refused.
     A name listed twice is refused. Sizes are checked per entry and in
     total.
  4. It reads the manifest (at most 16 MB). A `format` above 1, or a
     schema version above the app's, is "newer version". A malformed
     manifest is damaged. The manifest and the zip must list the same
     files with the same sizes.
  5. It checks free space: the unpacked size plus the current database
     (for the `.bak` copy), through `DiskSpace`.
  6. It unpacks into `restore-staging-XXXX`, made fresh by
     `Directory.createTemp` beside the data. Each target path is built
     from the checked name, and each file is created exclusively, so
     nothing is written through a link. No entry is written beyond the
     size its header claims. "No space left on device" (errno 28) gives
     the free-space message.
  7. It checks each file's size and SHA-256 against the manifest.
  8. It attaches the staged database to the open one for a moment. It
     must pass `PRAGMA integrity_check`, and its `user_version` must not
     be newer than the app's and must equal the manifest's.
  9. It creates empty `documents/` and `photos/` in the staging folder if
     the backup has none, so none of the phone's files survive beside the
     backup's.

  Then the dialog. Cancel calls `discard`, which deletes the staging
  folder. Replace calls `restore`:
  1. `VACUUM INTO` to `wildlife_plan_tracker.before-restore.bak.part`,
     then renamed over the old `.bak` (the newest only).
  2. It closes the database.
  3. `RestoreSwap.commit` writes `restore-pending.json` (written to
     `.part`, then renamed) naming the staging folder. That is the commit
     point.
  4. By renames: `documents/`, then `photos/`, then the database. What
     each replaces moves to `<staging>/replaced/`. The `device_id` file
     and any stale `-journal`, `-wal` or `-shm` are removed.
  5. It removes the marker, reopens through `databaseProvider` (the normal
     path, which upgrades), and runs `afterRestore`. That renews the
     device id (S03-22 `renew()`) and removes
     `SettingKeys.clearedByRestore`.
  6. It deletes the staging folder with the replaced files (Q97: only the
     database is kept).
- **Stopped part way (AC7).** `main()` calls `finishPendingRestore` before
  `runApp`, so before the database opens. With a marker, the swap carries
  on: each step can be run again, and a database created in between is
  dropped. With no marker, the next start's `cleanUp` (after the sweep, in
  `runStartUpTasks`) deletes any staging folder that isn't in use.
  - A failure before the marker reopens the old database and changes
    nothing: `restoreFailed`.
  - A failure after the marker is retried at once. If the retry fails too,
    the message is `restoreIncomplete` and the next start finishes it.
  - Removing `device_id` in the swap means a crash before `afterRestore`
    still gives a new id at the next start, even for a backup made on
    this same phone.
- **The sweep (QA's observation 9).** `StoreLock` (`storeLockProvider`)
  is held by `FileSweep.run` for the whole sweep, by the export, by the
  unpacking and by the swap. A restore never unpacks while the sweep runs.
- **Screen (AC2).** "Backup and restore" at `/settings/backup`, outside
  the shell. It opens from a new overflow menu on the Properties tab and
  from Home's menu. Home's menu also shows with no property, since a new
  phone starts there.
  - While an export runs, the button reads "Preparing the backup…" and
    both buttons are disabled. While a restore is checked, it reads
    "Checking the backup…", and while it restores, "Restoring the
    backup…".
  - Back is blocked while either runs.
  - A finished restore goes to the Properties tab and shows "Backup
    restored" in the app's messenger.
- **Free space on Android.** `ChannelDiskSpace` calls a small channel in
  `MainActivity.kt` (`StatFs.availableBytes`). Anywhere else, or on error,
  the space is unknown, and the errno 28 handling covers it. This adds
  Kotlin, which only CI's APK build compiles.
- **Files.**
  - New: `lib/core/domain/backup.dart`, `lib/core/data/backup_service.dart`,
    `restore_swap.dart`, `store_lock.dart`, `lib/core/app/backup.dart`
    (providers), `lib/core/platform/backup_archive.dart`,
    `share_sheet.dart`, `backup_file_picker.dart`, `disk_space.dart` and
    `lib/features/settings/backup_screen.dart`.
  - Changed: `stored_files.dart` (`FileKey.tryParse`), `database.dart`
    (`sizeInBytes`, `vacuumInto`, `inspectFile`; raw SQL stays in this
    file, as the write-path scan requires), `file_sweep.dart` and
    `providers.dart` (the lock), `local_settings_repository.dart`
    (`clearedByRestore`), `main.dart`, `start_up.dart`, `app.dart`,
    `app_routes.dart`, `home_screen.dart`, `properties_screen.dart`,
    `MainActivity.kt`, `pubspec.yaml` and `pubspec.lock`.
  - Tests: `test/core/domain/backup_test.dart` (13),
    `test/core/data/backup_service_test.dart` (29),
    `restore_swap_test.dart` (6), `test/features/settings/backup_screen_test.dart`
    (10) and `test/backup_packages_test.dart` (2). Support:
    `test/core/data/backup_support.dart` and `test/support/backup_fakes.dart`.
  - `TestApp` now overrides the backup service, share sheet and picker
    with fakes, so no test reaches the phone. `TestData` takes an optional
    database.
- **How to verify.** From `app/`, run `flutter analyze` (no issues), then
  `flutter test`: 2,186 passed and 2 skipped in UTC, and 2,188 passed with
  `TZ=America/Chicago`. AC7's test stops the swap before each of its 9
  steps and checks the next start every time.
- **Assumptions (for QA and the analyst).**
  - AC5 gives no message for an unknown `format`. Above 1, it gets the
    "newer version" message; anything else, the "damaged" one.
  - Folder entries in the zip are refused. The export never writes them.
  - Zip has no hard-link type. A Unix mode other than a plain file,
    folder or link is refused as "other", and exclusive creation stops
    writing through any link.
  - Two messages the story doesn't give:
    - "The backup couldn't be restored. Nothing on this phone was
      changed." (before the commit point)
    - "The restore couldn't finish. Close the app and open it again to
      complete it." (after it)
  - A failed share after a good export shows the export-failed message.
  - `reminders.permissionAsked` and `file_states` don't exist yet.
    `SettingKeys.clearedByRestore` is empty, and S03-5 adds the key there.
    S03-7 and S03-15 rebuild `file_states`.
  - Between closing the database and reopening it, screens under the
    Backup screen may briefly fail a query. They rebuild on reopen.
- **Not done (no criterion asks).**
  - QA's observation 20 (passing one `Stamp` down through `discardEdit`).
  - Observation 23 (a message on the property step for restored
    out-of-rule data).
- **Checks only a phone can make (AC8, and the platform parts).**
  1. Export on phone A. The share sheet opens with the zip; save it to
     Files in airplane mode, and to a computer.
  2. Install on phone B (or uninstall and reinstall on A). In airplane
     mode, restore. Entries, plans and files are there, a plan file and a
     photo open, and the device id differs from phone A's.
  3. QA's zip with a renamed `../` entry is refused with "damaged or
     unsafe", and nothing changes.
  4. The picker offers `.zip` files from Files and Drive.
  5. On a nearly full phone, the free-space message shows: StatFs, through
     the channel.
  6. Kill the app during "Restoring the backup…". The next start shows
     either the old data or the restored data, never a mix.
  7. A backup with many photos exports and restores without running out
     of memory.
  8. CI's release APK builds with the `MainActivity.kt` change.

**QA (2026-12-01, round 4)**

- **Failed QA** at `666600d`. AC1 to AC4 and AC7 pass (AC3's share sheet
  needs a phone). AC5 fails on D03-51 and AC6 on D03-52. AC8 needs a
  phone. Details, and the owner's device checklist, are in
  `docs/qa/sprint-03-report.md`, "Round 4: S03-26 and D03-10".
- **D03-51 (major):** a data descriptor lifts the unpacking limit. An
  entry whose central directory (and manifest) says 0 bytes, but whose
  data descriptor claims 8 MB, is unpacked in full, because
  `package:archive` takes the descriptor's size when the central one is 0.
  Three of them, about 8 KB of zip each, wrote 24 MB into the staging
  folder against a 1 MB limit before the size check refused the backup.
  The 4 GB limit and the free-space check don't hold, and a small zip can
  fill the phone. The fix: `extract` gets each target's expected size and
  never writes past it, or refuses an entry whose local size differs from
  the central one.
- **D03-52 (major):** a backup whose database passes `integrity_check`
  but can't be opened or upgraded replaces everything. Example: a schema 1
  database with an entry whose property doesn't exist. After Replace, the
  upgrade's foreign key check throws, the screen says "The backup couldn't
  be restored. Nothing on this phone was changed.", and the app's
  database fails the same upgrade at every start. The old data is only in
  `before-restore.bak`. A schema 2 database with no tables passes too. The
  fix: open (and so upgrade) the staged database through the app's own
  open path, and check its schema, before the commit point. Map any
  failure after the commit to a true message.
  QA's failing tests are skipped with the IDs.
- **Checked as asked.**
  - Hostile zips, each refused with nothing on the phone changed (rows,
    stored files, every other file in the test folder, no staging folder,
    no `.bak`):
    - 32 unsafe names (`..`, absolute paths, backslashes, drive letters,
      the database's sidecars, the marker);
    - a Unicode Path field that renames an entry;
    - symbolic links (refused before anything is read), devices, FIFOs,
      sockets and folders;
    - duplicate manifests, databases and files;
    - an entry that inflates past its declared size (cut off there);
    - a bomb over the limit, and totals over the limit;
    - a manifest over 16 MB;
    - a missing or extra file, wrong sizes and SHA-256s;
    - unknown formats (above 1 is a newer version, else damaged), and a
      newer schema in the manifest or the file;
    - databases cut short, empty or scrambled;
    - non-zips, an empty zip, an encrypted entry.

    Zip has no hard-link type, and a second entry of the same name is
    refused.
  - Names that differ only in case are two files, neither able to
    overwrite the other (observation 52). A link made on macOS is
    unpacked as a plain file (observation 53).
  - AC7:
    - The developer's 9 steps are confirmed.
    - QA froze `restore` itself before each step, as a kill leaves it,
      including after `documents/` moved in but before `photos/`.
    - Each next start found all of the old data (stopped before the
      marker) or all of the restored data, with no staging folder.
    - `before-restore.bak` held the old rows every time.
    - Stale `-journal` and `-wal` files never reach the restored database.
    - A second failure (finishing fails at the next start too) leaves the
      app on a mix (observation 54).
  - The round trip:
    - Every table, value for value, and every file with its manifest's
      SHA-256 come back, also through the app's own providers.
    - The device id is new, in the file and the database, and differs from
      both phones'.
    - `currentUserId` (the person) is the backup's, on a fresh and on a
      used phone.
    - `lastPropertyId` and the reminders come along.
    - `clearedByRestore` is empty until S03-5.
  - A schema 1 backup restores and upgrades. S03-7 should add a 2→3
    restore test.
  - The store lock: a sweep (with its clock 30 days ahead) and a restore
    started together, 10 times in both orders; the start's clean-up
    racing a check; and an export during a restore. Each time the restored
    files all stayed.
  - Packages:
    - `pubspec.lock` has `archive` 4.7.1, `share_plus` 13.3.1, `crypto`
      3.0.8, `posix` 6.5.4 and `share_plus_platform_interface` 7.2.0.
    - Each is its latest version, released 2026-07-23 to 2026-11-13, and
      none is discontinued.
    - `posix` (`onepub.dev`) comes with `archive` (observation 51).
    - `crypto` still needs CLAUDE.md's table (main session).
  - `MainActivity.kt` uses the path only for `StatFs`, a read, and every
    failure is an error reply (observation 55). CI run 46541661179 built
    the debug APK at `666600d`.
  - The two new messages fit the story's style. The first is false in
    D03-52's case. For the second, "finish restoring" would read better
    than "complete it".
- QA added 47 tests (44 run, 3 skipped for D03-50 to D03-52).
  - `flutter analyze`: no issues.
  - `flutter test`: 2,252 passed and 10 skipped in UTC; 2,256 passed and
    6 skipped (the defects' tests) with `TZ=America/Chicago`.

**Handoff (developer, 2026-12-01, follow-up: D03-51, D03-52, observation 54)**

- **D03-51 (sizes).** `BackupArchive.extract` takes each target's
  declared size (`ExtractTarget`, the manifest's). An entry whose central
  directory, local header (zip64 included) and data descriptor (signed or
  not) don't all give the same sizes is refused as damaged before any of
  it is written, and each entry goes through `DeclaredSizeOutput`, a
  counting sink that refuses it before any byte past the declared size is
  written, whatever the zip or `package:archive` claims, and checks it
  ends at exactly that size. The manifest's `read` does the same. So the
  4 GB limit and the free-space check, made on the declared sizes, hold
  against any zip.
- **D03-52 (a backup the app can't open).** Before the commit point,
  `prepareRestore` opens the staged database through the app's own open
  path (`openAppDatabase(path:)` in `providers.dart`: drift_flutter's
  connection and `AppDatabase`'s migration, as at start-up), so an older
  backup is upgraded in the staging folder, and the upgraded file is what
  the swap moves in. It must then be at the current schema version, have
  exactly a fresh database's schema (`AppDatabase.schemaShape`: tables,
  columns with type, NOT NULL, default and key, indexes, foreign keys, no
  views or triggers of its own) and no row breaking a foreign key.
  Otherwise, or if the open or upgrade fails, it is "damaged or unsafe"
  and nothing changes. "Database or disk is full" during the upgrade is
  the free-space message.
- **After the commit point (D03-52, observation 54).** `restore` throws
  only `BackupException`s:
  - the restored database is opened before the marker is removed; if
    the swap or that open fails, it is finished once more, else undone;
  - undone: the phone's data is exactly as before, the database is open
    again, and "Nothing on this phone was changed." is true;
  - neither: `restoreIncomplete`, and the database stays closed. The
    Backup screen keeps "The restore couldn't finish. Close the app and
    open it again to finish restoring." (QA's wording) in place of its
    buttons, with Back blocked. Anything else thrown is treated the same,
    never as "nothing changed".
- **Observation 54: the design.** One rule: the app opens its data only
  when no restore marker is left. `main` runs `startApp`, which calls
  `finishPendingRestore` before the database opens:
  1. no marker: the app starts;
  2. finish the swap and open the restored database (`openAppDatabase`,
     used once and closed), then remove the marker: the app starts;
  3. if that fails, undo it. The marker now records which of
     `documents/`, `photos/`, `device_id` and the database were there
     when the swap began, and each step moves what it replaces to
     `replaced/` (the device id file too, now set aside rather than
     deleted, so undoing brings it back). Undoing first checks that every
     old item can be found (the database may come from
     `before-restore.bak` instead), then moves each back and the
     backup's items back into staging, then removes the marker. The
     start shows "The backup wasn't restored" ("…the data on this phone
     was put back as it was before the restore…") with Continue;
  4. if undoing fails too, the marker stays and the app never opens its
     data. The start shows "The restore couldn't finish" with the error,
     "Try again" (runs this again) and "Share database file" (shares
     `before-restore.bak`, the phone's data from before the restore, or
     the database without one).

  Every step can be run again from wherever a kill left it, and a
  partly undone swap can still be finished. The swap's step names and
  order are unchanged (AC7's tests list the same 9 steps).
- **Files.** `lib/core/platform/backup_archive.dart`,
  `lib/core/data/backup_service.dart`, `restore_swap.dart`,
  `database.dart` (`schemaShape`, `foreignKeyProblems`,
  `storedSchemaVersion`; reads only), `providers.dart`
  (`openAppDatabase`), `lib/core/app/backup.dart`, `lib/main.dart`,
  `lib/start_up.dart` (comment), `lib/features/settings/backup_screen.dart`
  and the new `restore_recovery_screen.dart`.
- **Tests.** New: `test/core/platform/backup_archive_sizes_test.dart` (7;
  6 fail on the old code), `test/core/data/backup_restore_recovery_test.dart`
  (13) and `test/features/settings/restore_recovery_screen_test.dart` (5).
  QA's D03-51 and D03-52 tests run un-skipped. QA's tests that recorded
  the defects as they were now check the fixes: D03-51's 24 MB, the two
  "D03-52, as it is now" tests, and the two observation 54 tests (renamed
  "fixed"); the restore-incomplete text is QA's new wording. Support:
  `backup_support.dart` (`openDatabase`, `beforeReopen`),
  `backup_fakes.dart` (`restoreThrows`), and the archive fakes take
  `ExtractTarget`s.
- **How to verify.** From `app/`: `flutter analyze` (no issues);
  `flutter test`: 2,292 passed and 4 skipped (the Central-time tests) in
  UTC, and 2,296 passed, none skipped, with `TZ=America/Chicago`. Nothing
  is skipped for a defect any more. On a phone (owner's checklist step
  5), killing the app mid-restore still ends on all old or all restored
  data.
- **Assumptions.** A failed restore that was undone shows "Nothing on
  this phone was changed.": the rows, files and device id are as they
  were; only `before-restore.bak` is newer. The recovery screen's texts
  are new and not in the story; QA may want to check their wording.

**QA (2026-12-01, round 6a)**

- **Failed QA** at `93b47b5`, on one minor defect. **D03-51, D03-52 and
  observation 54 are fixed.** AC1 to AC4, AC6 and AC7 pass (AC3's share
  sheet needs a phone); AC5 fails on D03-71; AC8 needs a phone. Details
  are in `docs/qa/sprint-03-report.md`, "Round 6a: S03-26 and S03-21
  re-check".
- **D03-51.** Hostile zips were written byte by byte, each size field set
  on its own, and the staging folder was measured every millisecond while
  the archive unpacked. These were each refused as damaged by the check
  meant, with 0 bytes of the entry written and nothing on the phone
  changed:
  - zip64 entries (sizes of 0 against a zip64 descriptor or zip64 local
    sizes of 32 MB);
  - a local zip64 field too short for both sizes, so `package:archive`
    and the check read the descriptor differently (the library's own
    sizes catch it);
  - 32-bit descriptors with and without their signature;
  - stored entries whose headers say 0 or 10 bytes for 8 MB;
  - a deflated entry declared 0 bytes holding 32 MB;
  - manifests whose own size is 10 bytes short, 10 over, 0 with a
    descriptor, or 1 KB for 32 MB.

  Honest zip64, descriptor and stored entries restore.
- **D03-52.** Refused before anything changed:
  - `user_version` lies: schema 2 saying 1, schema 1 saying 2, 0, -1,
    and 2³¹-1 (a newer version);
  - a table, column, index, view or trigger added on a raw connection;
  - through the app's own providers (drift_flutter on the staged copy),
    a v1 backup whose upgrade fails and a schema 2 backup with a trigger.

  After the commit point, `restore` gives "Nothing on this phone was
  changed." only when that is true.
- **D03-71 (minor):** a trigger named `sqlite_…`, written into the
  backup's database with `PRAGMA writable_schema`, passes every check,
  because `schemaShape` leaves out every name starting with `sqlite_`. It
  is restored, then runs on the app's writes: in QA's test, editing an
  entry deletes every done mark. Only a crafted backup can hold one. The
  fix is to leave out only SQLite's own objects by type and name, or to
  refuse any trigger or view. QA's failing test is skipped with the ID.
  Observation 71: a `CHECK` constraint added to a table passes too, but
  fails loudly.
- **Observation 54.** QA froze the process at every step of the swap, of
  the undo inside `restore`, halfway through each undo step, and inside
  the start's own finish or undo (between opening the restored database
  and removing the marker included). After each kill, the next start ran
  once with an open that works and once with one that fails, on a copy of
  the frozen state. Every one ended finished, undone (rows, files and the
  device id file back) or stuck, never on a mix.
  `main.dart`'s `startApp`, run with drift_flutter, shows the stuck screen
  without building the app or touching the disk, and shows the undone
  screen with the old data back. The recovery screen's texts fit the
  story's style. Observation 72 notes the raw error shown on the stuck
  screen, "whoever helps you" naming no one, and the dead
  `RestoreSwap.finishPending`.
- **Observation 70:** if only removing the marker fails, the app runs
  with the marker still there. A later start whose open fails then undoes
  the restore, and work saved since is lost. This needs two failures.
- QA added 30 tests in 5 new files and 1 in an existing file (29 run, 2
  skipped for D03-70 and D03-71).
  - `flutter analyze`: no issues.
  - `flutter test`: 2,521 passed and 7 skipped in UTC; 2,526 passed
    and 2 skipped (the defects' tests) with `TZ=America/Chicago`.

**Handoff (developer, 2026-12-01, follow-up: D03-71, observation 71, QA round 6b's observation 90)**

- **D03-71.** `AppDatabase.schemaShape` now lists every `sqlite_master`
  row, whatever its name, except SQLite's own objects, matched by type
  and exact name (`_isSqliteInternal`):
  - tables `sqlite_sequence` and `sqlite_stat1` to `sqlite_stat4`
    (`ANALYZE` or `PRAGMA optimize` may leave the statistics tables in a
    real backup, so they still pass);
  - indexes named `sqlite_autoindex_…` with no SQL: the only `sqlite_`
    objects a fresh database at schema 2 holds (checked). They stay
    compared by origin with their table's indexes, as before.

  So a trigger or view named `sqlite_…` (or named after one of SQLite's
  own objects of another type) is an extra line, and the backup is
  refused as damaged before anything changes. A fresh database has no
  trigger or view, so any trigger or view at all is refused. Only
  `schemaShape` changed in `lib/`; its callers and the tables are as they
  were.
- **Observation 71 (a `CHECK` added to a table): not done, and why.**
  Comparing each table's `CREATE` SQL with a fresh database's isn't
  reliable, even normalised for whitespace. A probe (since removed)
  upgraded a schema 1 database through the app's migration and compared
  `sqlite_master.sql` with a fresh database's: **all 10 tables
  differed**. drift spells the same table differently in each path:
  `REFERENCES properties(id)` against `REFERENCES properties (id)`,
  `CHECK (activity IN …)` against `CHECK("activity" IN …)`,
  `PRIMARY KEY(id)` against `PRIMARY KEY ("id")`. This holds for tables
  untouched since v1, for tables the 1→2 step created from the
  `database.steps.dart` snapshot, and for the two rebuilt with
  `alterTable`. Any drift upgrade that changes its formatting would also
  make every older backup "damaged". Telling these apart from a real
  added `CHECK` would need an SQL parser, which isn't simple. QA's
  observation 71 test still passes unchanged (it records the behaviour);
  the failure it shows is loud.
- **Observation 90.** `restore_recovery_screen_test.dart`'s Share test
  no longer waits a fixed 100 ms of real time. The tap makes the screen
  busy (its buttons disabled) until the share has finished or failed, so
  the test now waits for the button to be enabled again: real time in
  small steps with a pump after each, up to 30 seconds. It no longer
  depends on how loaded the machine is.
- **Tests:**
  - `backup_restore_recovery_test.dart`, 3 new `S03-26 AC5 D03-71`
    tests. 5 crafted backups are refused as damaged with nothing changed:
    a `sqlite_dev` trigger, triggers named `sqlite_stat1` and
    `sqlite_autoindex_qa_1`, a `sqlite_dev_view` view, and a view named
    `sqlite_sequence`. `schemaShape` lists every object of a fresh
    database except its autoindexes, and lists a `sqlite_` trigger. A
    backup after `ANALYZE` (with `sqlite_stat1`) still passes. The first
    two fail before the fix (checked by putting the old prefix rule
    back).
  - QA's `(D03-71)` test is un-skipped and passes. QA's "(D03-71, as it
    is now)" test, which recorded the restored trigger deleting the done
    marks, is now "(D03-71, fixed)": the same backup is refused (the
    reason names `trigger sqlite_qa on log_entries`), the phone is
    unchanged, no trigger is in its database, and editing an entry keeps
    every done mark.
- **Files:** `app/lib/core/data/database.dart` (`schemaShape`,
  `_isSqliteInternal`), `app/test/core/data/backup_restore_recovery_test.dart`,
  `app/test/core/data/backup_database_round6a_qa_test.dart`,
  `app/test/features/settings/restore_recovery_screen_test.dart`.
- **Verify:** `flutter test test/core/data/backup_restore_recovery_test.dart
  test/core/data/backup_database_round6a_qa_test.dart
  test/features/settings/restore_recovery_screen_test.dart`.
- **Checks (D03-70 and D03-71 together, on `6522bcd` plus these
  changes):** `flutter analyze`: no issues. `flutter test` (JSON
  reporter): 2,664 passed and 5 skipped (the Central-time tests) in UTC;
  2,669 passed and 0 skipped with `TZ=America/Chicago`. No test is
  skipped for a defect any more.

**QA (2026-12-01, round 7)**

- **Done** at `63914c3`. **D03-71 is fixed.** Any trigger or view is
  refused, whatever its name:
  - the developer's `S03-26 AC5 D03-71` tests pass;
  - QA's round 6a tests pass, brought up to schema 3. Both `sqlite_qa`
    tests now reach the schema check and name the trigger;
  - QA's round 7 probes are refused with nothing on the phone changed:
    - `sqlite_master` rows whose `type` and name the fix leaves out
      (`table` `sqlite_stat1`, `sqlite_sequence`, `sqlite_stat4`) but
      whose SQL makes a trigger or a view: SQLite itself refuses them as
      a malformed schema;
    - an `index` row named `sqlite_autoindex_…` with SQL;
    - ordinary triggers on the new v3 tables, and a view.
- **Observation 71 (not done): QA agrees.** Upgraded table SQL differs
  from a fresh database's in 16 of 28 objects. After normalising quotes,
  spaces and case it matches today, but such a check would refuse good
  backups whenever drift's formatting or a step's column order differs.
  QA records another way for v1.0, copying rows into a fresh schema
  (observation 107).
- **Observation 90 is fixed.** The Share test waits until the button is
  enabled again, which happens only after the share ends. It passed 5
  of 5 runs under load.
- **QA round 6a's backup tests at schema 3.** 7 failed at `63914c3`, and
  one more passed for the wrong reason. All now use the app's current
  schema version and reach their checks again; see the report's table.
- AC3's share sheet and AC8 still need a phone (the report's device
  checklist). The v3 round trip and a v2 backup upgraded on restore pass
  (S03-7).

---

O18's follow-ups in built code (Q110, answered by the owner on 2026-11-30),
built right after S03-26.

### S03-31 O18 follow-ups in built code

Status: Done
Traces: O18 (a mismatch between related records is advice that highlights it; blocks stay for a value's own shape and range), Q110 (answered by the owner on 2026-11-30: links to deleted records are kept and shown as "(deleted)", writes into another property stay refused, and the two built spots are fixed in a small Sprint 3 story); NFR-14, NFR-15; D3, D11, D12, F5 (column groups); IMP-1, PLN-3 (a plan version's files); S01-8 AC14 to AC16 (the wizard's Property step), S01-9 AC13, S02-10, S02-11, S02-12, S02-13 AC1, S03-21 AC4 (changed for updates, see the notes), S03-23 AC3; QA round 2a, observation 23

As a landowner, I want a plan file that was deleted elsewhere, or a property
value the app's rules no longer accept, to show me what happened, so that the
app never stops me without a reason and never loses a file a plan still uses.

Two places in code built before Q110 was answered don't follow O18 yet:

- `PlanDocumentRepository.link` refuses a deleted document
  (`app/lib/core/data/repositories/plan_document_repository.dart`, lines 76
  to 83). Since "Edit plan" copies the saved version's links with `link`
  (S02-12), a saved version that links a deleted document can't be edited at
  all, and the file lists leave such a file out without a word.
- The wizard's Property step saves the whole `PropertyFields`, and
  `PropertyRepository.update` checks every field (S03-21 AC4). A stored value
  that breaks a rule, in a field the step doesn't show (a 101-character
  name, an account number with `#`), makes Next stop with no message (QA
  observation 23).

On one phone, both arise only from outside the app's forms: a restore
(S03-26), an earlier version's data or, later, another phone. Nothing here
changes the schema or adds a package.

**Acceptance criteria**

A plan file whose document was deleted (Q110 (b))

1. Given `PlanDocumentRepository.link(versionId, documentIds)` and a document
   of the version's property whose row is soft-deleted, then it is linked
   like a live one, at the end of the list in the order given, and the
   document row isn't written (its `deleted_at`, `updated_at` and
   `updated_by` stay as they were). Each of these is still refused with an
   `ArgumentError`, with nothing written: an id with no `documents` row,
   another property's document (deleted or not), a document already linked
   to the version, or one listed twice. `replaceLinks` behaves the same, since
   it calls `link`. [unit]
2. Given a version with live links to A.pdf (live) and B.pdf (its document
   deleted), in that order, then `documentsFor` and `watchDocumentsFor` return
   both, in link order, B.pdf with its `deletedAt` set. A deleted link is
   still left out, whatever its document. `linksFor` is unchanged. [unit]
3. Given AC2's version is the property's saved plan, then:
   - "Edit plan" starts (S02-12): the draft links A.pdf and B.pdf in that
     order (today `startEdit` throws an `ArgumentError`);
   - saving the edit in place leaves the version linking both; "Save as
     version" gives the new version both, in order;
   - discarding the edit leaves the version's links and both documents as
     they were, deletes no copy, and the "Discard your plan changes?" dialog
     counts no file as attached during the edit (S02-13 AC12).
   [unit]
4. Given B.pdf's copy is on the phone, then S03-23's start-up sweep keeps it
   while a version or draft that isn't deleted links it, though its document
   row is deleted. After the last such link is removed (AC7), the next sweep
   deletes it (S03-23 AC3). Showing, tapping or moving B.pdf never deletes
   its copy. [unit]
5. Given step 1 of the import or edit wizard, or the "Plan files" sheet
   (steps 2 to 5, and the Plan screen's "View files"), then B.pdf's row is in
   its place in the list, titled "B.pdf (deleted)", with its usual icon and
   subtitle ("Document · 2.4 MB"). Tapping it shows the snackbar "This file
   was deleted, so it's no longer available." and doesn't call the opener,
   even though its copy is on the phone. A.pdf opens as before. [widget, with
   a fake opener]
6. Given B.pdf is the version's only file, then:
   - Review's "Plan document" (S01-9 AC13) and the Plan screen's "Plan
     document" row (S02-13 AC1) read "B.pdf (deleted)";
   - "View plan document" in the wizard's AppBar, and the Plan screen's
     "Open", show AC5's snackbar.
   With A.pdf and B.pdf, the label counts both ("2 documents"), and "View
   files" lists both, as in AC5. [widget, with a fake opener]
7. Given B.pdf's "File options" on step 1, then "Move up", "Move down",
   "Replace" and "Remove" work as for any file (S02-10 AC6, S02-11 AC3), and:
   - "Remove" (or "Remove all") unlinks it; its document row stays as it was,
     not stamped again, and its copy isn't deleted at once, since `release`
     returns null for a document that is already deleted. AC4's sweep deletes
     the copy once nothing that isn't deleted links it;
   - "Replace" puts the new file in its place and removes B.pdf as above;
   - S02-10 AC5's limits count B.pdf as one of the version's files, with its
     size, since it stays in the list and on the phone.
   [unit, widget]

Values the wizard's Property step doesn't show (QA observation 23)

8. Given `PropertyRepository.update(id, fields)`, then it reads the stored row
   in its transaction, compares each field of `fields` with it, and runs only
   the blocking rules that read a field whose value differs. A rule whose
   fields are all unchanged isn't run, so a stored value that breaks it never
   refuses the write; a changed field with a value that breaks a rule is
   refused with S03-21 AC4's `ArgumentError`, and nothing is written. In
   detail:
   - the name's rules run when the name differs;
   - the acreage rules (total acres required with wildlife acres, the number
     rules, wildlife acres not over total acres) run when total or wildlife
     acres differ, as one group (F5);
   - for account numbers and owners, each item that isn't in the stored list
     is checked, including the repeat rule against every other item, before
     or after it; items that are in the stored list aren't checked again,
     and two of them aren't compared with each other;
   - `create` runs every rule, as before.
   For example, with a stored 101-character name and the stored account
   number "R#1": an update that changes only total acres from 100 to 120
   saves, keeping the name and "R#1"; one that changes the name to another
   101-character name is refused with "Use 100 characters or fewer"; one that
   adds "R2" saves; one that adds "R#2" is refused with "Use only letters,
   numbers, spaces, hyphens, periods and slashes". [unit]
9. Given `LogEntryRepository.update`, `PlanRepository.updatePractice` and
   `ReminderRepository.update`, then they follow AC8's rule: only the rules
   that read a changed field run, with the entry's start and end date as one
   group. For example:
   - an entry stored with a start date after today (the phone's date was
     changed back) saves a change to its notes; changing its start date to
     another date after today is refused with "Date can't be in the future";
   - a practice stored with a 201-character description saves a change to
     its target amount; changing its description to another 201-character
     one is refused.
   `add`, `addPractice` and `ReminderRepository.add` run every rule, as
   before. [unit]
10. Given `PropertyFields.problems()`, then it returns each field whose value
    breaks a blocking rule, once, with the first failure's message, in the
    property form's order, with the form's labels ("Name", "Additional
    counties", "Total acres", "Wildlife acres", "Street address", "City",
    "State", "ZIP", "Location", "Legal description", "High fence note"), and
    an empty list for a valid property. `validate()` throws for the first of
    them, as before. Given `storedValueAdvice(label, message)` in
    `core/domain/property_input.dart`, then it gives a caution
    Recommendation with no link: "<label>: <message> This step keeps it as
    it is. Fix it in Edit property." For example: "Name: Use 100 characters
    or fewer. This step keeps it as it is. Fix it in Edit property."
    (Changed on 2026-12-01 (observation 160): S03-29 AC3 took account
    numbers and owners out of `PropertyFields` and added its own fields, so
    the list of labels follows; it named "Appraisal account numbers" and
    "Owners".) [unit]
11. Given the import or edit wizard's Property step for a property stored
    with a 101-character name and a 501-character Location, then under the
    property's name the step shows AC10's advice for "Name" and for
    "Location", in that order, with S02-19's `AdviceView`, and no error.
    Next saves the step (county, acres, ecoregion and the plan fields) and
    goes on to step 3, and the property keeps its stored name and Location.
    A property whose stored values pass every rule shows no such advice.
    Owners and account numbers are rows the step neither shows nor saves
    (S03-29 AC3, AC4 and AC24), so a stored owner or account number that
    breaks a rule shows no advice here and never stops the step; Edit
    property shows its error under its field on Save. (Changed on
    2026-12-01 (observation 160; S03-29 batch 1's assumption 6): the example
    was a 101-character name and the account number "R#1", with advice for
    "Appraisal account numbers".) [widget]
12. Given the Property step, then it validates and blocks only the fields it
    shows, as today: with stored wildlife acres over total acres (both shown),
    Next shows "Wildlife acres can't be more than total acres" under Wildlife
    acres and does nothing; once total acres is raised, Next saves. AC10's
    advice is never shown for a field the step shows. [widget]
13. Given `savePropertyStep` fails anyway (a fake service throws), then the
    step stays as it was, Next can be tapped again, and a snackbar says "This
    step couldn't be saved. Try again." Next never stops with no message.
    [widget]
14. Given step 1 with A.pdf and B.pdf (AC5), and the Property step with
    AC11's two pieces of advice, then both pass `androidTapTargetGuideline`
    and `textContrastGuideline` in both themes. [widget]

**Notes for the developer**

- Files: `core/data/repositories/plan_document_repository.dart` (`link`,
  `_documents`), `core/widgets/plan_files.dart` (`PlanFileTile`,
  `openPlanDocument`), `core/domain/plan_document.dart` (the label and the
  snackbar's text), `features/import/attach_step.dart`, `review_step.dart`
  and `property_step.dart`, `features/plan/plan_screen.dart`;
  `core/data/repositories/property_repository.dart` (`update`, `problems()`),
  `log_entry_repository.dart`, `plan_repository.dart` and
  `reminder_repository.dart` (their `update`), `core/domain/property_input.dart`
  (`storedValueAdvice`).
- **What "deleted" means for a plan file.** Only the `documents` row is
  deleted; the link and the copy stay. On one phone, before sync, this
  arises only from a restore or a mistake in the app, since `release` deletes
  a document only when no link that isn't deleted remains. The copy is kept
  (AC4) and S03-26's backup already holds every file under `FileStore`'s
  folders, so a later restore of the document (LOG-10's restore, or sync)
  has its file. Bringing the document back is not this story.
- **Unchanged:** a write into a version that is deleted, or that isn't a
  draft through `PlanImportService`, is still refused (a `StateError`).
  Files are added only through a live draft's step 1, and a discarded draft
  never comes back, unlike a deleted entry (S03-15 AC8). A link to another
  property's document stays refused (Q110 (b)).
- `openPlanDocument` checks `document.deletedAt` before asking the file
  store, so a deleted document's copy is never opened. The label and title
  follow section 1's "(deleted)" form for linked features: the name, then
  " (deleted)". `planDocumentLabel` takes a deleted flag in
  `PlanFileSummary`.
- `PlanImportService._sizes` reads `documentsFor`, so AC7's limit count
  follows AC2 with no other change. `attachedDuringEdit` (the discard
  dialog) reads `documentsFor` for both the draft and the base, so a deleted
  file copied from the base isn't counted as attached during the edit.
- **AC8 and AC9, the compare-with-stored rule.** D11 says a validation is
  called by the form and by the repository, and that changes from other
  phones skip it and rely on D8's CHECKs. Comparing with the stored row keeps
  that: every value a write in the app brings in is still checked, and a
  value already stored was either checked when written or came from outside,
  where D8 applies. It never lets a new bad value in.
  - Compare as S03-21's `RowWriter` does when it decides whether to write
    and stamp: the companion's values after cleaning and type converters
    against the stored row. Reuse that comparison (for example a
    `changedColumns` on `RowWriter`) rather than writing a second one, so
    "changed" means the same thing for validating and for stamping.
  - A rule that reads several fields runs when any of them differs. Give
    each `…Fields.validate()` an optional `stored:` (the same class, from the
    stored row) and run each rule only when its fields differ; with no
    `stored:`, every rule runs.
  - `RowWriter` itself still validates nothing (D11); set-once columns and
    the CHECKs are unchanged.
- **This changes S03-21 AC4 for updates.** AC4 reads: "the repository's
  `add` and `update` call it before writing". From S03-31, `add` and
  `create` still run every rule, and `update` runs only the rules whose
  fields differ from the stored row (AC8, AC9). S03-21's existing update
  tests pass a changed value that breaks a rule, so they still pass. S03-21
  is in re-check, so its text isn't edited; once it is Done the analyst
  amends AC4 to point here. S03-21's handoff edge ("a stored property that
  already breaks a rule can't be saved from the wizard's property step") is
  what AC8 and AC11 close.
- The Property step shows County (with the district), Total acres, Wildlife
  acres, Ecoregion and the plan's fields. Of `PropertyFields`, it doesn't
  show the name (only as the heading), the account numbers or the owners, so
  AC10's advice covers those. S03-29 later adds fields the step doesn't show
  either, and moves account numbers and owners out of `PropertyFields`
  (S03-29 AC3); `problems()` then covers the new fields with their form
  labels, and owners and accounts follow AC8's rule in `setOwners` and
  `setAccounts` (S03-29 AC4, AC24).
- The advice says "Edit property" because that is where every one of these
  fields is edited today (Home's overflow menu, S01-7). S03-1's Property
  details screen, built later, also leads there, and its texts use the same
  words ("Add them in Edit property.").
- The plan fields' own gap (no `PlanFields` validation below the wizard,
  QA observation 22) is not this story.
- Tests: name them `S03-31 ACn: …`. Existing tests whose subject is "a
  stored bad value is refused on update" (if any) change to "a changed bad
  value is refused"; name them in the handoff.

**Handoff (developer, 2026-12-01)**

Built in one batch (AC1 to AC14), AC9 included for entries, practices and
reminders. No schema change, no new package.

- **Deleted plan files (AC1 to AC7).**
  - `PlanDocumentRepository.link` reads the document whether or not it is
    deleted, so a deleted document of the version's property links like a
    live one and its row isn't written. A missing row, another property's
    document (deleted or not), one already linked and one listed twice are
    still refused. `replaceLinks` follows, as it calls `link`.
  - `_documents` (`documentsFor`, `watchDocumentsFor`) no longer filters on
    `documents.deleted_at`; a deleted link is still left out. `linksFor`
    and `release` are unchanged, so `startEdit`, `saveEdit`, `discardEdit`,
    the discard dialog's count, `_sizes` (the limits) and the sweep follow
    with no other change.
  - `core/domain/plan_document.dart`: `planFileTitle(fileName, deleted:)`
    ("B.pdf (deleted)") and `deletedPlanFileMessage`. `Document.title`
    (`mappers.dart`) uses it, and `Document.summary` passes the title as
    `PlanFileSummary.fileName`, so `planDocumentLabel` reads "B.pdf
    (deleted)" for a lone deleted document. I didn't add a deleted flag to
    the `PlanFileSummary` record, as the notes suggested: a new required
    record field would have changed S02-10/S02-11's QA tests, which build
    the record themselves; the result is the same.
  - `core/widgets/plan_files.dart`: `PlanFileTile` shows `document.title`;
    `openPlanDocument` shows the snackbar for a deleted document before
    asking the file store, so its copy is never opened. Step 1, the "Plan
    files" sheet, Review, the Plan screen and the wizard's AppBar all go
    through these two, so their screens didn't change.
- **Compare with the stored row (AC8, AC9).**
  - `RowWriter.changedColumns(table, id, values)`: the columns whose value
    differs from the stored row, by the same comparison `update` uses (both
    call one private `_differing`). Null for a missing row; writes nothing.
  - `PropertyFields.validate({stored, changed})`, `EntryFields.validate(
    {today, changed})`, `PracticeFields.validate({changed})` and
    `ReminderFields.validate({changed})`: with no `changed`, every rule
    runs (`create`, `add`, `addPractice`). With it, a rule runs only when
    one of its columns changed. Groups: total and wildlife acres; start and
    end date; "What was done" and the unplanned unit also read
    `practice_key`; a reminder's practice key and title, its time, and its
    kind with weekdays and day of month. Account numbers and owners check
    only the items not in the stored list (matched one for one, so a stored
    item listed twice counts as new), each against every other item.
  - The column names are `PropertyColumns`, `EntryFields.ruleColumns`,
    `PracticeFields.ruleColumns` and `ReminderFields.ruleColumns`; a test
    checks each is a real column.
  - `PropertyRepository.update`, `LogEntryRepository.update`,
    `PlanRepository.updatePractice` and `ReminderRepository.update` read the
    row, then `changedColumns`, then validate, then write, in one
    transaction. Order change: a missing row (or a non-draft practice, or
    another property's entry or reminder) now throws before validation,
    where an invalid value used to throw first. Nothing is written either
    way.
- **Property step (AC10 to AC13).** `PropertyFields.problems()` returns
  `PropertyProblem`s (field, form label, message, value) in the form's
  order; `validate()` throws for the first. `storedValueAdvice(label,
  message)` is in `core/domain/property_input.dart`. The step shows the
  advice for `name`, `accountNumbers` and `owners` (`propertyStepHiddenFields`)
  as banners under the name, keyed `stored-value-<field>`, and catches a
  failed save with the snackbar "This step couldn't be saved. Try again."
- **Files changed:** `app/lib/core/data/write/row_writer.dart`,
  `app/lib/core/data/repositories/plan_document_repository.dart`,
  `property_repository.dart`, `log_entry_repository.dart`,
  `plan_repository.dart`, `reminder_repository.dart`,
  `app/lib/core/data/mappers.dart`, `app/lib/core/domain/plan_document.dart`,
  `app/lib/core/domain/property_input.dart`,
  `app/lib/core/widgets/plan_files.dart`,
  `app/lib/features/import/property_step.dart`. Shared with the other work
  in progress: `reminder_repository.dart` (reminder rules) only in
  `ReminderFields.validate` and `update`; none of S03-26's files.
- **New tests:** `test/core/data/deleted_plan_files_test.dart` (AC1 to AC4,
  AC7), `test/core/data/write/update_changed_fields_test.dart` (AC8 to
  AC10), `test/features/import/deleted_plan_files_widget_test.dart` (AC5
  to AC7, AC14 for step 1) and
  `test/features/import/property_step_stored_values_test.dart` (AC11 to
  AC14).
- **Existing tests changed** (each required by AC1 or AC2, which reverse
  what they asserted; renamed to name S03-31):
  - `plan_document_repository_test.dart`: "S02-5 AC11: unlink closes the
    gap; deleted links and documents are left out" now expects the deleted
    document listed, with `deletedAt` set (AC2).
  - `plan_document_repository_qa_test.dart`: "QA S02-5 AC11: link refuses a
    deleted version and a deleted document" now links the deleted document
    and still refuses the deleted version (AC1); "QA S02-5 AC11:
    watchDocumentsFor leaves out a file once its document is deleted…" now
    expects it kept (AC2).
  - `test/drift/app_database/migration_recheck_qa_test.dart`: "QA S02-5
    AC2: soft-deleted rows in every table…" expected `documentsFor` of a
    live version whose document is deleted to be empty; it now expects the
    document, marked deleted (AC2).
  - No S03-21, S02-10 or S02-11 test changed. S03-21's update tests pass a
    changed bad value, so they pass as they were.
- **How to verify:** from `app/`, `flutter analyze`; `flutter test` in UTC
  and with `TZ=America/Chicago`. By hand: restore a backup whose plan file's
  document row is deleted (or delete it with SQL), open the Plan screen,
  "View files", "Edit plan" and step 1; and give a property a 101-character
  name with SQL, then open "Edit plan" and go past step 2.
- **Results:** `flutter analyze`: no issues. `flutter test`: 2,341 passed
  and 8 skipped in UTC; 2,346 passed and 3 skipped with
  `TZ=America/Chicago` (the skips are existing time-zone and defect tests,
  none of this story's). 54 tests are new: 18 and 20 in the two data
  files, 8 and 8 in the two widget files.

**QA (2026-12-01, round 6b)**

- **Done** at `93b47b5`. All 14 criteria pass, with no defect. Details are
  in `docs/qa/sprint-03-report.md`, "Round 6b".
- **Deleted plan files.** QA ran the developer's tests and added three
  more:
  - the discard dialog's text counts only a file attached during the
    edit, and Discard deletes only that copy;
  - removing B.pdf (deleted) and then discarding counts no file and keeps
    every copy;
  - B.pdf linked by version 1 and version 2 keeps its copy through the
    sweep after version 2 drops it, and loses it once nothing links it.

  `openPlanDocument` is the only path to the opener, and it shows the
  snackbar before asking the file store.
- **Compare with the stored row.** QA added 11 tests on properties,
  entries, practices and reminders:
  - a stored bad value never blocks a change to another field;
  - a changed bad value still blocks and writes nothing;
  - the acreage, date and reminder-rule groups run as one;
  - list items are checked only when new;
  - `add` and `addPractice` check everything;
  - an update that brings back every stored value writes nothing and
    doesn't stamp.
- **S03-21's write path.** `_differing` is the old per-column test, in
  the same order. A QA test shows that `changedColumns` names exactly the
  columns `update` reports and stamps for. Stamping is unchanged, and
  S03-21's tests pass unchanged.
- **The Property step.** QA added two tests:
  - three pieces of advice (name, account numbers, owners) appear in the
    form's order, and Next keeps all three values;
  - a 100-emoji name is valid.
- **The four changed tests.** Each change is required by AC1 (one) or
  AC2 (three); nothing else in them changed.
- **For the analyst:** observations 82 to 84 ("Remove B.pdf?" has no
  "(deleted)"; S03-21 AC4's text; the wizard with its property deleted).
- `flutter analyze`: no issues. `flutter test`: 2,534 passed and 7 skipped in UTC;
  2,539 passed and 2 skipped with `TZ=America/Chicago`. QA added 16 tests in
  `app/test/core/data/write/update_changed_fields_qa_test.dart`,
  `app/test/features/import/property_step_stored_values_qa_test.dart` and
  `app/test/features/import/deleted_plan_files_qa_test.dart`.

---

The Drive sharing spike (O6), run alongside the other stories.


**Note from QA round 2b (main session, 2026-11-30), for the developer.** QA's
observation 9 on S03-23's sweep: a tiny race remains between the sweep's
resolve check and its delete, which only another writer inside the app's
folder could use. So the restore must refuse any zip entry that is a link
(symbolic or hard), never unpack while the start-up sweep runs, and unpack
into a fresh folder before the swap (AC7). See `docs/qa/sprint-03-report.md`,
round 2b.

### S03-27 Drive sharing spike: two accounts, one folder, `drive.file`

Status: In progress (2026-12-12: the prototype and its workflow built; AC5 to AC7 wait for the owner's run)
Carried to Sprint 7 as S07-18 (`docs/backlog/sprint-07.md`, 2026-12-12).
Traces: Release phases (Phase 0 spike: "Drive sharing between two accounts under drive.file"), Risks ("A spouse's app can't read a shared folder under the narrow drive.file permission"), SYN-2, SYN-3, SYN-7, SYN-9, USR-4, USR-7, NFR-6; O6 (the spike runs during Sprint 3)

**The owner's setup is done (Q96; main session, 2026-12-12).** The owner
created a Google Cloud project with the Google Drive API on, a consent screen
in Testing with the `drive.file` scope and both accounts as test users, and
three OAuth clients: Android for `com.wildlifeplantracker.app` with the
release key's SHA-1; Android for `com.wildlifeplantracker.drivespike` with
**the committed debug key's** SHA-1 (`app/android/keystores/debug.keystore`),
not the release key's, so the spike is built and signed without the owner's
secrets; and a Web application client, whose id is the repository secret
`WPT_GOOGLE_WEB_CLIENT_ID`, passed only at build time. This replaces the notes'
"signed with S02-20's release key secrets" and Q96's step 5 for the spike. The
spike is built in Sprint 7, alongside census.

Spike story. A throwaway prototype, kept out of the app, answers the
requirements' biggest open risk before any sync code is written: can a
second Google account's app read, and write into, a folder the owner shares,
including files added later, under the narrow `drive.file` scope? Its output is
`docs/design/drive-spike.md`, the input to the architect's sync design pass.

It needs an OAuth client that the owner creates in their own Google Cloud
project, tied to the release key's SHA-1 (S02-20), and two Google accounts and a
phone (Q96). The client id, any token, the SHA-1 and the accounts' addresses
never go in the repository.

**Acceptance criteria**

1. Given the repository, then the prototype is its own Flutter project in
   `spikes/drive_sharing/`, with its own `pubspec.yaml`, an application id of
   its own (`com.wildlifeplantracker.drivespike`, so it installs beside the
   app) and a README saying how to build and run it. Nothing under `app/`
   changes, `app/pubspec.yaml` gains no package, and the build job in CI
   doesn't build or test the spike. [manual: the diff]
2. Given the spike's `pubspec.yaml`, then it uses `google_sign_in` and
   `googleapis` (approved, CLAUDE.md's "Later sprints" row), added with
   `flutter pub add`. Their versions and release dates are recorded in
   `drive-spike.md`. [manual]
3. Given the repository, then it holds no OAuth client id or secret, no token,
   no key fingerprint and no account address. If the installed
   `google_sign_in` needs a web client id at run time, it is passed at build
   time with `--dart-define`, from the owner's machine or a CI secret. A
   search for `apps.googleusercontent.com` finds nothing. [manual]
4. Given the prototype, then it asks only for
   `https://www.googleapis.com/auth/drive.file`. It has one button per check in
   AC5, and shows each call's result, or its full error, on screen and in a log
   that can be copied. [manual]
5. Given account A (the owner) and account B (a second account), on one or two
   phones, then each of these is run and recorded as passed or failed, with
   the exact error where it failed:
   1. A's app creates a folder "WPT spike <date>" and a file `a1.json` in it;
   2. A's app shares the folder with B as a writer through the Drive API; a
      second folder is shared from Drive's web page instead;
   3. B's app finds each shared folder, both by listing what is shared with B
      and by the folder's id pasted in;
   4. B's app reads `a1.json`;
   5. A's app adds `a2.json` after sharing, and B's app reads it, with nothing
      done in Drive's own apps;
   6. B's app creates `b1.json` and `b2.json` in the folder (SYN-3's
      append-only files, one writer each), and A's app lists and reads both;
   7. B's app replaces `b1.json`'s content, and A's app reads the new content;
   8. A's app finds B's new file without listing everything again, through the
      Drive changes feed or by `modifiedTime`, and the time it took is noted;
   9. A removes B's access, and B's next read fails (USR-7); the error is noted.
   10. (Added 2026-12-01, O20.) After check 9, A shares the folder with B
       again and offers B ownership of the folder through the Drive API;
       B accepts (in the app if the API allows it under `drive.file`,
       otherwise in Drive's own app, noted). Then B's app adds `b3.json`,
       and A's app still lists and reads every file. Note what each app saw
       and any error.
   [manual, Needs device and two Google accounts]
6. Given a check that fails under `drive.file`, then the spike notes what would
   make it pass (for example Google's file picker opening the folder in B's
   app, or the broader `drive` scope, which would need Google's verification
   for the Play Store) and may try that in the prototype if it needs no new
   package. It never changes the app's scope. [manual]
7. Given `docs/design/drive-spike.md`, then it records: the date; the phones and
   Android versions; the package versions; the consent screen's status
   (Testing or In production) and what each account saw when signing in; a
   table of AC5's checks with their results; the timings; and a conclusion,
   with the evidence, on whether SYN-2, SYN-3, SYN-7 and SYN-9 can work under
   `drive.file`, and what the architect's sync pass must decide. It names no
   account and holds no id. [manual; the architect reads it]
8. Given the spike is done, then the prototype stays out of `app/`, and it can
   be deleted once the architect's sync pass no longer needs it. [manual]

**Notes for the developer**

- Building the APK: the cloud environment has no Android SDK. Add a workflow
  that runs only when started by hand (`workflow_dispatch`), builds
  `spikes/drive_sharing/` with `flutter build apk --release` signed with
  S02-20's release key secrets, and uploads the APK as an artifact kept for 7
  days. The owner may build it on their own machine instead. The OAuth client
  is tied to the spike's application id and the release key's SHA-1 (Q96).
- The owner runs AC5 with the two accounts and sends the copied logs. The
  developer turns them into `drive-spike.md`, without addresses or ids.
- Check `google_sign_in`'s current API for asking for a scope (it has changed
  between major versions) and use `googleapis`' `DriveApi` with the access
  token it gives.
- Keep the code short and plain. It is evidence, not a base for the sync
  code, which waits for the architect's design pass.

**Handoff (developer, 2026-12-12)**

- Built: `spikes/drive_sharing/`, its own Flutter project
  (`com.wildlifeplantracker.drivespike`, "WPT Drive spike"), asking only for
  `drive.file`, with one or more buttons per AC5 check and a copyable log
  that shows accounts as A and B, shortens ids to 6 characters and never
  holds an address, token or client id (`lib/redact.dart`, 8 tests in
  `test/redact_test.dart`). README: how to build, and the owner's steps with
  two accounts. `.github/workflows/drive-spike.yml` (by hand, or a push
  changing the spike) builds the release APK signed with the committed debug
  key, with `WPT_GOOGLE_WEB_CLIENT_ID` passed by `--dart-define`, fails
  if that secret is empty, and uploads `drive-spike-apk` for 7 days.
  `ci.yml` is unchanged and doesn't build the spike. `docs/design/drive-spike.md`
  is a skeleton with AC7's sections, AC5's table and the package versions.
- AC2 departs from the story: `googleapis` needs `_discoveryapis_commons`
  (google.dev), outside the package policy, so the spike calls Drive's REST
  API with `http` (dart.dev). Recorded in `drive-spike.md`, for the owner.
- `google_sign_in` 7.2.0 needs the web client id as `serverClientId` on
  Android (no `google-services.json`).
- Verified here: `flutter pub get`, `flutter analyze` and `flutter test` in
  the spike; `flutter analyze` and the workflow-scanning tests in `app/`.
  Not built here (no Android SDK): the first build is the workflow's run.
  Nothing under `app/` changed. AC5 to AC7 wait for the owner's run and logs.

---

Reminders and the annual report, moved from Sprint 2 (S03-1 to S03-5).

### S03-1 Annual report fields and Property details screen

Status: Done
Moved from: S02-19 (Q46)
Traces: CAD-2, SCH-7 (the due date field, and its suggestion when the directory has one), PLN-1 and CAD-1 (showing the district)

As a landowner, I want to record whether a report is required and when it is
due, and see my appraisal district's details in one place, so that I know where
and when to file.

**Acceptance criteria**

1. Given the property form, then a section "Annual report" has:
   - "Report required", a `SegmentedButton` with "Unknown", "Yes" and "No"
     (default "Unknown");
   - "Due date", with a month dropdown (Jan–Dec), a day dropdown (1 to the
     month's length, up to 29 for February) and a "Clear" button. It is hidden
     when "No" is chosen.
   [widget]
2. Given "Due date", then a month without a day gives "Choose a day", and a day
   without a month gives "Choose a month". Changing Mar 31 to April clears the
   day and shows "Choose a day". Feb 29 is accepted. [widget]
3. Given the directory entry has `suggestedReportDue` (a test fixture, since the
   bundled file has none, Q21), then under "Due date" a line reads "Suggested by
   the county list: Apr 30", with a button "Use" that fills it in. Without a
   suggestion the line is absent. [widget]
4. Given "Property details" in Home's overflow menu, then a screen opens at
   `/properties/<id>` titled with the property's name. It shows:
   - the property fields;
   - a section "Appraisal district" with name, website, phone and address,
     each "Not set" when empty, and S02-6 AC2's provenance line when the
     county was picked from the directory;
   - a section "Annual report" with "Report required" ("Yes", "No" or "Unknown,
     check with your appraisal district") and "Due date" ("Apr 30 each year" or
     "Unknown, check with your appraisal district"; hidden when No).
   [widget]
5. Given "Report required" or "Due date" is Unknown and a website is set, then
   the Annual report section shows a link "Visit <website>", which opens through
   S02-4's `openLink`, so its offline message applies. Without a website there
   is no link (CAD-2). [widget, with a fake opener]
6. Given the Property details screen, when "Edit" is tapped, then the property
   form opens. After Save, the details show the new values. [widget]

**Notes for the developer**

- Files: `features/properties/property_details_screen.dart` and the report
  section of the property form. Links use S02-4's `LinkOpener` and `openLink`.
- The report fields write `report_required`, `report_due_month` and
  `report_due_day` (S02-5).

**Handoff (developer, 2026-12-01)**

Built with S03-29's first batch, since both change the property form and
Property details (S03-1 AC4 names S03-29's additions). No schema change, no
new package.

- **The form's "Annual report" section** (`features/properties/
  annual_report_fields.dart`, AC1 to AC3), between Additional counties and
  Total acres: "Report required" (`SegmentedButton`, Unknown by default);
  "Due date" with "Month" (Jan to Dec), "Day" (1 to the month's longest
  length, 29 for February) and "Clear", hidden when "No" is chosen. The two
  dropdowns validate always, so "Choose a day" / "Choose a month" show as
  soon as one half is set, and Save does nothing while they show. Changing
  the month keeps the day only when the month has it (Mar 31 → April clears
  it). With the County's directory entry holding `suggestedReportDue`, the
  line "Suggested by the county list: Apr 30" and "Use" show under it.
  Rules and labels are pure Dart in `core/domain/annual_report.dart`
  (`reportDueErrors`, `dayForMonth`, `daysOfMonth`, `reportDueLabel`,
  `reportRequiredText`, `showsDistrictVisitLink`, …).
- **Property details** (`features/properties/property_details_screen.dart`,
  AC4 to AC6) at `/properties/<id>` (`AppRoutes.propertyDetails`), opened by
  a new "Property details" item in Home's overflow menu, above "Edit
  property". Title: the property's name; "Edit" in the AppBar. It shows
  County, S03-29's fields, Total and Wildlife acres, Ecoregion, Appraisal
  account numbers, "Appraisal district" (Name, Website, Phone, Address, each
  "Not set" when empty, and S02-6 AC2's line when the county was picked),
  "Annual report" and "Owners". "Visit <website>" opens through `openLink`.
- **Edit returns to where it was opened** (AC6): after Save, Edit property
  now pops back (Home or Property details) instead of `go(home)`; opened on
  its own, it still goes Home. Add property is unchanged.
- **Assumptions:**
  1. "Due date is Unknown" for AC5 means it shows as Unknown: with "No"
     the due date is hidden, so No with no due date shows no link.
  2. Choosing "No" hides the due date but keeps it (reminders already skip
     a report that isn't required, S03-2 AC15); a half-filled due date that
     is hidden is not saved.
  3. The details screen is one scroll view built whole (not a lazy list),
     so every section is there at once and it scrolls on a small screen.
- **Shared files changed:** `lib/app.dart` (the route, after
  `/properties/new`), `lib/core/app/app_routes.dart`
  (`propertyDetails`), `lib/core/app/property_labels.dart` (new: the two
  menu labels), `lib/features/home/home_screen.dart` (the menu item).
- **Tests:** `test/core/domain/annual_report_test.dart` (AC1, AC2, AC4,
  AC5 rules), `test/features/properties/annual_report_test.dart` (AC1 to
  AC3, with a directory fixture whose Llano entry suggests Apr 30, since the
  bundled file has none), `test/features/properties/property_details_test.dart`
  (AC4 to AC6, with a fake opener; also S03-29 AC13, AC14 and AC27). Helpers
  in `test/support/property_helpers.dart`.
- **How to verify:** from `app/`, `flutter analyze`, `flutter test` (UTC and
  `TZ=America/Chicago`). By hand: Home's menu → Property details; Edit →
  change the report fields → Save returns to the details.
- **Results** (with S03-29's batch 1): `flutter analyze`: no issues.
  `flutter test`: 3,003 passed and 7 skipped in UTC; 3,008 passed and 2
  skipped with `TZ=America/Chicago` (the skips are the existing time-zone
  and observation tests). 118 tests are new across both stories.

**QA (2026-12-01, round 9b)**

Done. All 6 criteria pass, with no defect (`docs/qa/sprint-03-report.md`,
round 9b). QA added 13 tests in
`test/features/properties/s03_1_qa_round9b_test.dart`: February's edge
(Feb 29 kept and shown as "Feb 29 each year"; Feb 30 never offered; a day
of 30 or 31 cleared by a change to February, with "Choose a day"); "No"
hiding the due date but keeping both month and day; the county list's
suggestion with the fixture ("Use" replaces a chosen date; none for a
Sprint 1 County typed as text); "Visit <website>" through `openLink`, also
with the real opener offline; Edit returning to Property details or Home,
and going Home when opened on its own. A report reminder planned by
`ReminderSync` and tapped opens that property's Property details over
Home, and Back returns; a route to a property that no longer exists shows
"This property no longer exists.". QA agrees with the 3 assumptions
(observation 166 notes one case of assumption 2). Device checklist items
20 to 22 need a phone; none blocks Done.

---

### S03-2 Window and report reminder rules (domain)

Status: Done
Moved from: S02-20 (Q46)
Traces: SCH-4, SCH-7, SCH-1 (windows that wrap the year), PLN-6, PLN-9 (the version in effect on the reminder's date)

Pure Dart in `core/domain/reminders/`. This works out which notifications to
schedule, when and with what text. Scheduling them on the phone is S03-5.

Fixture for the examples: property "Hilltop Ranch" (id `P1`), default settings
(everything on, reminder time 8:00 AM, monthly notification on the 1st at 8:00
AM), and v1 active from 2026-01-01, ongoing. "Now" is a local wall-clock time.

**Acceptance criteria**

Seasons and key dates

1. Given `seasonOf(window, startYear)`, then:
   - Mar–May from 2027 runs 2027-03-01 to 2027-05-31;
   - Dec–Feb from 2026 runs 2026-12-01 to 2027-02-28;
   - Dec–Feb from 2027 runs 2027-12-01 to 2028-02-29;
   - Jan–Dec and Feb–Jan from 2027 both run 2027-01-01 to 2027-12-31. A window
     covering all 12 months is treated as the calendar year (Q18), and the
     reminder texts name it "Year-round" whichever month it starts in
     ("Hilltop Ranch · Year-round, until Dec 31"). Screens keep S01-2 AC8's
     label, so a Feb–Jan window reads "Feb–Jan" on the Plan screen and the
     Agenda. (Changed on 2026-12-01 (observations 85 and 86): the text didn't
     name a 12-month window in reminders; this is the developer's assumption
     2, as built, with QA's agreement.) [unit]
2. Given `keyDates(season)`, then "opens" is the first day, "midpoint" is the
   first day + ⌊days ÷ 2⌋ (days counted inclusively), and "closing" is the last
   day − 14 days:

   | Window, season start | Opens | Midpoint | Closing |
   | --- | --- | --- | --- |
   | Mar–May, 2027 | 2027-03-01 | 2027-04-16 | 2027-05-17 |
   | Dec–Feb, 2026 | 2026-12-01 | 2027-01-15 | 2027-02-14 |
   | Dec–Feb, 2027 | 2027-12-01 | 2028-01-15 | 2028-02-15 |
   | Dec–Mar, 2026 | 2026-12-01 | 2027-01-30 | 2027-03-17 |
   | Nov–Jan, 2026 | 2026-11-01 | 2026-12-17 | 2027-01-17 |
   | May–May, 2027 | 2027-05-01 | 2027-05-16 | 2027-05-17 |
   | Jan–Dec, 2027 | 2027-01-01 | 2027-07-02 | 2027-12-17 |
   | Jan–Dec, 2028 | 2028-01-01 | 2028-07-02 | 2028-12-17 |
   | Feb–Feb, 2027 | 2027-02-01 | none | 2027-02-14 |
   | Feb–Feb, 2028 | 2028-02-01 | none | 2028-02-15 |

   A midpoint on or after the closing date is dropped (the Feb–Feb rows). [unit]

Window reminders (SCH-4)

3. Given now 2026-11-29 10:00 and Prescribed burning (Dec–Mar, target 200 acres,
   Not started in 2026 and 2027), then `planWindowReminders` returns:
   - 2026-12-01 08:00, kind `windowOpens`, title "Now in season: Prescribed
     burning", body "Hilltop Ranch · Dec–Mar, until Mar 31";
   - 2027-01-30 08:00, kind `windowMidpoint`, title "Not started yet:
     Prescribed burning", body "Hilltop Ranch · Halfway through Dec–Mar, until
     Mar 31".
   The closing reminder (2027-03-17) is past the 90-day horizon (through
   2027-02-27), so it is left out. [unit]
4. Given now 2026-11-29 10:00 and Harvest records (Nov–Jan, no target), then the
   midpoint 2026-12-17 checks the 2026 status and the closing date 2027-01-17
   checks the 2027 status (Q16):
   - 2026 In progress and 2027 Not started gives no midpoint, and a closing
     reminder with title "2 weeks left: Harvest records" and body "Hilltop Ranch
     · Not started · Window ends Jan 31";
   - 2026 Not started gives the midpoint reminder. [unit]
5. Given now 2027-02-01 09:00 and Brush management (Aug–Feb, target 60 acres,
   2027 In progress with 40 acres), then the closing reminder on 2027-02-14
   08:00 has the body "Hilltop Ranch · In progress, 40 of 60 acres · Window ends
   Feb 28". [unit]
6. Given a practice that is Done for the year of the reminder's date, then it
   gets no "opens", "midpoint" or "closing" reminder (Q18). Given In progress,
   it gets "opens" and "closing" but no "midpoint". [unit]
7. Given two practices whose windows open on 2026-12-01, Prescribed burning and
   a custom "Winter brush piles" (Dec–Jan), then they become one notification:
   title "Now in season: 2 practices", body "Hilltop Ranch · Prescribed burning
   and Winter brush piles". With five, the body is "Hilltop Ranch · A, B, C and
   2 more" (activity enum order, then plan order). The plural forms are:
   - midpoint: title "Not started yet: <n> practices", body "<property> ·
     Halfway through their windows: <list>";
   - closing: title "2 weeks left: <n> practices", body "<property> · Windows
     end soon: <list>". [unit]
8. Given a Dec–Feb practice limited to [2027], then there is no "opens" reminder
   on 2026-12-01 (it doesn't apply in 2026), and the 2027-01-15 midpoint is
   scheduled when it is Not started in 2027. [unit]
9. Given v2 takes effect on 2027-01-01 without Prescribed burning, then the
   2026-12-01 "opens" reminder is still scheduled, but the 2027-01-30 midpoint
   is not. The version in effect on each reminder's date decides. [unit]
10. Given now 2026-12-01 10:00, then the 2026-12-01 08:00 reminder is left out
    (only times after now are kept). With now 2026-12-01 07:59 it is kept. Only
    dates up to today + 90 days are included. [unit]
11. Given `windowOpens`, `windowMidpoint` or `windowClosing` is off, then that
    kind is left out. Given `onlyMonthly` is on, then no window reminders are
    returned. [unit]
12. Given a version whose practice list is empty, a property with no saved
    version, or a version that doesn't apply in the year, then no window
    reminders are returned and nothing throws. [unit]

Report reminders (SCH-7)

13. Given `nextReportDue(today, month, day)`, then:
    - (2026-11-29, 4, 30) gives 2027-04-30;
    - (2027-04-30, 4, 30) gives 2027-04-30;
    - (2027-05-01, 4, 30) gives 2028-04-30;
    - (2026-11-29, 2, 29) gives 2027-02-28 (Feb 29 falls back to Feb 28 when
      the year has none);
    - (2027-03-01, 2, 29) gives 2028-02-29. [unit]
14. Given now 2026-11-29 10:00 and a due date of Jan 15, then
    `planReportReminders` returns:
    - 2026-12-16 08:00, title "Annual report due in 30 days", body "Hilltop
      Ranch · Due Jan 15, 2027 to your appraisal district";
    - 2027-01-08 08:00, title "Annual report due in 7 days", same body.
    With the district name "Llano Appraisal District" stored, the body
    ends "to Llano Appraisal District". A due date of Feb 29 gives
    2027-01-29 and 2027-02-21 (due Feb 28, 2027). A due date of Dec 20 gives
    only 2026-12-13, since the 30-day date (Nov 20) has passed. A due date of Mar
    15 gives only 2027-02-13, since the 7-day date (Mar 8) is past the horizon.
    [unit]
15. Given "Report required" is No, or no due date is set, then there are no
    report reminders. Given Unknown with a due date, they are scheduled. Given
    `reportDue` is off or `onlyMonthly` is on, there are none. [unit]

Output

16. Given any result, then each notification has a key, kind, property id,
    wall-clock `fireAt`, title, body and route, and the list is sorted by
    `fireAt` and then key. The keys are:
    - window reminders: `<propertyId>|<kind>|<yyyy-mm-dd>`;
    - report reminders: `<propertyId>|reportDue30|<due date>` and
      `<propertyId>|reportDue7|<due date>`.
    The routes are:
    - window reminders: `/schedule?propertyId=<id>&month=<yyyy-mm>`, the month
      of `fireAt`;
    - report reminders: `/properties/<id>`.
    The same inputs always give the same output. [unit]

**Notes for the developer**

- Inputs, all plain Dart:
  - `ReminderSettings` (defaults as in S03-4);
  - one `PropertyScheduleInput` per property: id, name, versions
    (`PlanVersionInfo`), practices by version id, `PracticeProgress` by key for
    each year in the horizon, report requirement, due month and day, and
    district name;
  - `now`;
  - `horizonDays` (default 90).
- `fireAt` and `now` are wall-clock values: the local date and time held in a
  `DateTime.utc(y, m, d, h, min)`'s fields. They are never converted, so tests
  don't depend on the host's time zone. S03-5 turns them into instants. Build
  dates from calendar fields (`DateTime.utc(y, m, d + n)`), never by adding a
  `Duration` to an instant, so DST can't shift them.
- Algorithm: for each day D from today to today + 90:
  1. Take the version in effect on D, and its practices that apply in D's year.
  2. For each practice, check whether D is the opens, midpoint or closing day of
     its season that starts in D's year − 1 or D's year.
  3. Apply that practice's status in D's year.
  4. Group by (property, kind, D).
- Files: `core/domain/reminders/seasons.dart`, `window_reminders.dart`,
  `report_reminders.dart` and `planned_notification.dart`.

**Handoff (developer, 2026-12-01)**

Pure Dart in `app/lib/core/domain/reminders/`; no schema change, no package,
no screen. Nothing reads the clock or the time zone (D2): `now` is read by
its own fields, so a local and a UTC `DateTime` with the same fields give the
same result (tested), and every date is built from calendar fields.

- **API.**
  - `seasonOf(window, startYear)` returns a `Season` (start, end, days), and
    `keyDates(season)` returns `(opens, midpoint?, closing)`.
  - `planWindowReminders`, `planReportReminders` and `nextReportDue(today,
    month, day)` (plus `reportDueIn(year, MonthDay)`). The planners take
    `now:`, `settings:`, `properties:` and `horizonDays:` (default
    `defaultHorizonDays` = 90; a negative value throws a `RangeError`).
  - Output: `PlannedNotification` (key, `ReminderKind` kind, propertyId,
    wall-clock `fireAt`, title, body, route; value equality) and
    `sortNotifications` (by `fireAt`, then key).
- **Inputs.**
  - `PropertyScheduleInput` (`schedule_input.dart`): id, name, `plans` (the
    existing `PropertyPlans`: saved versions and practices by version id),
    `progressByYear` (`Map<int, Iterable<PracticeProgress>>`; a missing year
    or practice is Not started), report requirement, `reportDue`
    (`MonthDay?`), district name and chores (S03-3).
  - `planOn(day)` gives the version in effect on the day (`versionInEffectOn`)
    and its practices that apply in the day's year (`practicesForYear`).
    Drafts and versions that end before they begin are never in effect.
  - `ReminderSettings` (`reminder_settings.dart`, S03-4's file) holds the
    model and S03-4's defaults, with range checks (monthly day 1–28, times
    0–1439 minutes) that throw a `RangeError`. S03-4 adds load and save in
    `core/data/`. `onlyMonthly` turns every other kind off (`windowOpensOn`,
    `reportDueOn`, `choresOn` and the like).
- **Reuse.**
  - `schedule.dart`'s private `_progressFor` is now the public
    `practiceProgressIn` (same behaviour); its three callers are unchanged
    otherwise.
  - Routes come from `agendaMonthParam` and `monthOf` (agenda.dart). The
    texts use `cappedList`, `formatMonthDay` and `formatDate`.
- **Assumptions (QA and analyst, please confirm).**
  1. The closing body shows the progress label whenever the practice has a
     target, so a Not started practice reads "Not started, 0 of 200 acres ·
     Window ends Mar 31". AC5 only shows In progress.
  2. Any window covering all 12 months is named "Year-round" in the texts
     (Feb–Jan included, since Q18 treats it as Jan 1 to Dec 31). So a lone
     year-round practice opens with "Hilltop Ranch · Year-round, until Dec 31".
  3. Report reminders walk each due date until its 30-day date passes the
     horizon, so a horizon over a year also gets the next year's pair.
- **Edge cases tested.**
  - Windows that wrap: Dec–Feb, Dec–Mar and Nov–Jan, with a per-year status
    (Q16).
  - Feb 29: Dec–Feb 2027's season ends Feb 29, and report due dates fall
    back to Feb 28.
  - Jan 1 and Dec 31 due dates, and year-round windows grouped on Jan 1.
  - The horizon's last day kept and the day after dropped; 07:59 against
    08:00.
  - A practice limited to certain years, a retired practice (S02-16), and a
    practice added after its window (S02-23 AC9), which gets nothing.
  - Drafts, a version whose plan years don't include the date, an empty
    version, no properties.
  - 08:00 kept across the March and November DST changes.
- **Files.**
  - New in `app/lib/core/domain/reminders/`: `planned_notification.dart`,
    `reminder_settings.dart`, `seasons.dart`, `schedule_input.dart`,
    `window_reminders.dart` and `report_reminders.dart`.
  - Changed: `app/lib/core/domain/schedule.dart` (the rename) and
    `app/lib/core/domain/formatting.dart` (`formatTimeOfDay`, for S03-3).
  - Tests in `app/test/core/domain/reminders/`: `seasons_test.dart`,
    `window_reminders_test.dart`, `report_reminders_test.dart` and the shared
    `reminder_fixtures.dart`. `plan_reminders_test.dart` checks that the
    routes equal `AppRoutes.agenda` and `AppRoutes.logPractice`.
- **Verify.** From `app/`: `flutter test test/core/domain/reminders
  --plain-name "S03-2"` (74 tests), in UTC and with `TZ=America/Chicago`.
- **Left for S03-5.** A reminder time in the hour that DST skips (2:30 AM
  on 2027-03-14) is a valid wall-clock value here. Converting it to an
  instant is S03-5's job.

**QA (2026-12-01, round 6b)**

- **Done** at `93b47b5`. All 16 criteria pass, with no defect. Details are
  in `docs/qa/sprint-03-report.md`, "Round 6b".
- **Rechecked with QA's own workings.**
  - The seasons and key dates of all 144 windows from 2026 to 2029,
    walked one day at a time, which covers every row of AC2's table. QA
    also worked the table by hand.
  - `nextReportDue` for every day of 2026 to 2028, against a day walk, for
    Jan 1, Feb 28, Feb 29, Apr 30 and Dec 31.
  - AC3's horizon (Nov 29 + 90 = Feb 27).
- **Edge cases, all passing:**
  - a year-round practice across New Year ("Year-round, until Dec 31" on
    Jan 1), and single-month Jan and Dec windows;
  - Feb 29 due dates in 2027 and 2028;
  - Jan 1 and Dec 31 due dates, the due date itself, and 07:59 against
    08:00 on the 30-day date;
  - the horizon's last day kept and the next dropped;
  - a practice limited to [2026] in a Dec–Feb window;
  - a version ending Dec 31 with no successor, a plan ending 2026, a
    draft, an empty plan, and a version that starts after the horizon;
  - daylight saving, with `now` as a local time in Central time.
- **The developer's assumptions:** QA agrees with all three (report,
  observation 85). Two notes for the analyst:
  - A Feb–Jan window is "Year-round" in notifications but "Feb–Jan" on
    screen (observation 86).
  - By AC6 and Q16, a Dec–Feb practice Done in 2026 gets no "Now in
    season" on Dec 1, 2026, although its next season starts then
    (observation 87).
- **For S03-5:** a reminder time in an hour that daylight saving skips or
  repeats (observation 89).
- `flutter analyze`: no issues. `flutter test`: 2,534 passed and 7 skipped in UTC;
  2,539 passed and 2 skipped with `TZ=America/Chicago`. QA added
  `app/test/core/domain/reminders/reminders_qa_test.dart` (24 tests,
  shared with S03-3).

---

### S03-3 Monthly plan notification and chore reminder rules (domain)

Status: Done
Moved from: S02-21 (Q46)
Traces: SCH-5, SCH-6, LOG-7 (3-of-7 status in the notification), SCH-7 (report deadline line)

Pure Dart, alongside S03-2. Same fixture. In addition, v1's practices are, in
plan order:
- Prescribed burning (Dec–Mar, Habitat control);
- Brush management (Aug–Feb, Habitat control);
- Water source checks (May–Sep, Monthly, Supplemental water);
- Feeders and mineral supplements (Jan–Dec, Weekly, Supplemental food);
- Harvest records (Nov–Jan, Census counts);
- Spotlight counts (Aug–Oct, Census counts).

**Acceptance criteria**

Chore reminders (SCH-6)

1. Given `choreRuleLabel`, then: weekly [1] at 07:00 gives "Every Monday at 7:00
   AM"; [4, 1] gives "Every Monday and Thursday at 7:00 AM" (Monday first); all
   seven days give "Every day at 7:00 AM"; monthly day 15 at 18:30 gives
   "Monthly on day 15 at 6:30 PM". [unit]
2. Given now 2026-11-29 10:00 (a Sunday) and the custom chore "Fill feeders"
   (weekly, Monday and Thursday, 07:00), then `planChoreReminders` returns 26
   notifications. The first is 2026-11-30 07:00 and the last is 2027-02-25
   07:00. Each has the title "Fill feeders", the body "Hilltop Ranch · Every
   Monday and Thursday at 7:00 AM", the route `/home?propertyId=P1` and the key
   `<choreId>|<yyyy-mm-dd>`. [unit]
3. Given a monthly chore on day 31 at 18:00, then from now 2027-01-15 09:00 it
   fires on 2027-01-31, 2027-02-28 and 2027-03-31. From now 2028-01-15 09:00 it
   fires on 2028-01-31, 2028-02-29 and 2028-03-31. Day 30 from 2027-01-15 gives
   2027-01-30, 2027-02-28 and 2027-03-30. [unit]
4. Given a chore linked to Water source checks (weekly, Monday, 06:00) and now
   2027-04-20 08:00, then there is none in April. The first is 2027-05-03 06:00,
   and every one falls between May 1 and Sep 30. The title is the practice's
   description, and the route is
   `/log/new?propertyId=P1&practiceKey=<key>&date=today`. If v2 drops the
   practice from 2027-06-01, then none fall on or after that date. A practice
   limited to other years gives none. [unit]
5. Given a weekly chore for Mondays at 08:00, then from now 2027-03-01 06:00 the
   reminders on 2027-03-01, 03-08, 03-15 and 03-22 are all at wall-clock 08:00
   (DST starts 2027-03-14). From now 2027-10-25 06:00, the ones on 10-25, 11-01
   and 11-08 are at 08:00 (DST ends 2027-11-07). [unit]
6. Given a disabled chore, `chores` turned off or `onlyMonthly` turned on, then
   no chore reminders are returned. [unit]

Monthly plan notification (SCH-5)

7. Given now 2026-11-29 10:00 and day 1 at 08:00, then
   `planMonthlyNotifications` fires on 2026-12-01, 2027-01-01 and 2027-02-01 at
   08:00. Day 15 gives 2026-12-15, 2027-01-15 and 2027-02-15. From now
   2026-12-01 09:00 with day 1, it gives 2027-01-01, 2027-02-01 and 2027-03-01
   (December's has passed). [unit]
8. Given these statuses for 2026:
   - Prescribed burning: Not started;
   - Brush management: In progress;
   - Water source checks: Not started;
   - Feeders: In progress;
   - Harvest records and Spotlight counts: Done.
   Also given an enabled custom chore "Check game cameras" and a report due Jan
   15. Then the 2026-12-01 notification has the title "December plan: Hilltop
   Ranch" and exactly this body (lines joined with `\n`):

   ```
   In season: Prescribed burning, Brush management and Feeders and mineral supplements
   Overdue: Water source checks
   Chores: Feeders and mineral supplements and Check game cameras
   3-of-7: 1 of 7 met. Not met yet, 2 more needed.
   Annual report due Jan 15, 2027
   ```

   [unit]
9. Given the same fixture with no 2027 entries or marks, then the 2027-01-01
   notification has the title "January plan: Hilltop Ranch" and the body below.
   Its statuses come from 2027, so Harvest records is back in season and not
   Done. The `Overdue` line is absent because no window has ended yet in 2027.

   ```
   In season: Prescribed burning, Brush management, Feeders and mineral supplements and 1 more
   Chores: Feeders and mineral supplements and Check game cameras
   3-of-7: 0 of 7 met. Not met yet, 3 more needed.
   Annual report due Jan 15, 2027
   ```

   The 2027-02-01 notification has no report line, because the next due date
   (2028-01-15) is not in February or March. [unit]
10. Given Feeders is Not started in AC8 (2 activities on track), then the
    December body has this line after the 3-of-7 line: "On track: 2 of 7
    activities, with 1 month left in 2026. At least 3 are needed." [unit]
11. Given any monthly notification, then its kind is `monthlyPlan`, its key is
    `<propertyId>|monthlyPlan|<yyyy-mm>` and its route is
    `/schedule?propertyId=<id>&month=<yyyy-mm>`. [unit]
12. Given two properties, then each month has one notification per property.
    Given `monthly` is off, there are none. Given `onlyMonthly` is on, monthly
    notifications are still returned. [unit]
13. Given a property with no version in effect, or no practice that applies in
    the month's year (including a version with no practices), then no monthly
    notification is returned, unless a report line applies. In that case the body
    is only that line, e.g. "Annual report due Jan 15, 2027". [unit]

Combined

14. Given `planReminders(now:, settings:, properties:, horizonDays:)`, then it
    returns the S03-2 and S03-3 results merged and sorted by `fireAt` and then
    key. With `onlyMonthly` on, only `monthlyPlan` notifications remain.
    [unit]

**Notes for the developer**

- Line rules for the monthly body, in this order. A line is left out when it is
  empty.
  - `In season:` practices that apply in the month's year, whose window contains
    the month and which aren't Done that year.
  - `Overdue:` `overduePractices` (S02-17) on the fire date.
  - `Chores:` practices with Weekly or Monthly frequency whose window contains
    the month (any status), then the property's enabled custom chores (no
    practice key).
  - `3-of-7:` `<met> of 7 met. <statusLine>.`, using S01-5 with today = the
    fire date, followed by the on-track warning when it shows.
  - `Annual report due <date>`: when "Report required" isn't No, a due date is
    set, and `nextReportDue` from the fire date falls in the fire month or the
    next month. This line ignores the `reportDue` setting, so a user who keeps
    only the monthly notification still sees the deadline.
  - Names use capped lists (at most 3, then "and <n> more"). The title uses the
    full month name.
- The notification lists the month's practices with the statuses known when it
  is scheduled. S03-5 reschedules after every change, so the content stays
  current while the app is used (Q30).
- `ChoreInfo` holds the S02-5 `reminders` row's fields. The data layer passes
  only the current person's chores (SCH-8): today, the rows whose `owner_id`
  is this install's actor id (`currentUserId`, D4); once members exist, any of
  the member's actor ids. Chores are shared per person (O5), so the same chore
  can be scheduled on each of that person's phones; whether a phone shows
  them is its own setting (Q33).
- Files: `core/domain/reminders/chore_reminders.dart`, `monthly_plan.dart` and
  `plan_reminders.dart`.

**Handoff (developer, 2026-12-01)**

Pure Dart beside S03-2, using the same inputs (`PropertyScheduleInput`,
`ReminderSettings`) and output (`PlannedNotification`). No schema change,
no package, no screen.

- **API.**
  - `ChoreRule.weekly(weekdays, timeOfDay:)` and `ChoreRule.monthly(day,
    timeOfDay:)`, with `firesOn(day)`: a day past the month's end comes on
    its last day. An empty or out-of-range rule throws.
  - `choreRuleLabel(rule)`.
  - `ChoreInfo` holds the `reminders` row's id, rule, practice key, title
    and enabled. It needs a practice key or a title, as the table's check
    does. The data layer passes only the current person's live chores (O5,
    D4).
  - `planChoreReminders`, `planMonthlyNotifications`,
    `monthlyPlanBody(property, day)` and
    `planReminders(now:, settings:, properties:, horizonDays:)`.
  - `formatTimeOfDay(minutes)` in `formatting.dart` ("7:00 AM", with a plain
    space), for S03-4's rows too.
- **Reuse.**
  - Monthly body: "In season" is S02-17's `agendaForMonth` without Done
    items; "Overdue" is `overduePractices` on the fire date; "3-of-7" is
    `evaluateThreeOfSeven` with today = the fire date (`statusLine`,
    `onTrackWarning`).
  - The report line uses S03-2's `nextReportDue`.
  - Every part reads the version in effect on the fire date
    (`PropertyScheduleInput.planOn`), as in S03-2.
- **Assumptions (QA and analyst, please confirm).**
  1. `onlyMonthly` on gives monthly notifications even when `monthly` is off,
     matching S03-4 AC2 ("turns on").
  2. The "Chores:" line lists the enabled custom chores whatever the `chores`
     setting, in the order the data layer gives them. The notes list them
     with no condition, as the report line ignores `reportDue`.
  3. A practice chore keeps firing while its practice is Done. AC4 limits it
     only by the version, the plan years and the window.
  4. A practice chore whose practice isn't in effect on a day is skipped on
     that day, never blocked or flagged here (O18; S03-4 AC10 shows the
     advice).
- **Edge cases tested.**
  - Day 31 in 30-day months and in February, both leap and not.
  - Day 1 across Jan 1, and day 28 in February for the monthly
    notification.
  - DST on 2027-03-14 and 2027-11-07.
  - A practice limited to other years, a retired practice (S02-16), and a
    practice added after its window (listed as Overdue, S02-23 AC10).
  - No version in effect, an empty version, or one not covering the year,
    with and without a report line.
  - A Feb 29 report date in the report line, two properties, and the same
    output for properties given in reverse order.
- **Files.**
  - New in `app/lib/core/domain/reminders/`: `chore_reminders.dart`,
    `monthly_plan.dart` and `plan_reminders.dart`.
  - Tests in `app/test/core/domain/reminders/`: `chore_reminders_test.dart`,
    `monthly_plan_test.dart` and `plan_reminders_test.dart`, with the shared
    `reminder_fixtures.dart` (S03-3's six practices, with keys `burn`,
    `brush`, `water`, `feeders`, `harvest` and `spotlight`).
- **Verify.** From `app/`: `flutter test test/core/domain/reminders
  --plain-name "S03-3"` (48 tests), in UTC and with `TZ=America/Chicago`.

**QA (2026-12-01, round 6b)**

- **Done** at `93b47b5`. All 14 criteria pass, with no defect. Details are
  in `docs/qa/sprint-03-report.md`, "Round 6b".
- **Rechecked with QA's own workings.**
  - AC2's 26: 12 weeks of Mondays and Thursdays to Feb 21, then Feb 22
    and Feb 25.
  - The chore dates of weekly and monthly rules (day 1, 29, 30 and 31),
    walked day by day for a year from four starts. This covers day 31 in
    short months and Feb 29.
  - AC8's December body, worked out by hand with AC10's on-track line,
    on Dec 1 and on Dec 15.
- **Edge cases, all passing:**
  - a chore for a Done practice, and one for a practice that is in no
    version or has no version in effect;
  - a Nov–Jan practice's chore across New Year, and v2 retiring it on
    Jan 1;
  - daylight saving with `now` as a local time on both change days;
  - the report line's months, with Feb 29;
  - the monthly notification on day 28;
  - `planReminders`' order and unique keys.
- **The developer's assumptions:** QA agrees with all four (report,
  observation 88). Assumption 2 (the "Chores:" line ignores the `chores`
  setting) could be stated in AC8's notes.
- `flutter analyze`: no issues. `flutter test`: 2,534 passed and 7 skipped in UTC;
  2,539 passed and 2 skipped with `TZ=America/Chicago`. QA added
  `app/test/core/domain/reminders/reminders_qa_test.dart` (24 tests,
  shared with S03-2).

---

### S03-4 Reminder settings and repeating chores screens

Status: Done
Moved from: S02-22 (Q46)
Traces: SCH-4 (user chooses which reminders), SCH-5 (adjustable day and time; keep only this one), SCH-6, SCH-7 (report reminder switch), SCH-8 (set per phone); O5 (chores shared per person, settings per phone)

As a landowner, I want to choose which reminders I get, and when, and to set up
reminders for chores such as filling feeders, so that the app nudges me without
nagging.

**Acceptance criteria**

1. Given "Reminders" in Home's overflow menu, then a screen "Reminders" opens at
   `/settings/reminders`. It shows these defaults:
   - "Only the monthly plan notification", off;
   - "Monthly plan notification", on, with "Day of the month" "1st" and "Time"
     "8:00 AM";
   - under "Practice windows": "When a window opens", "Halfway through, if not
     started" and "2 weeks before it closes, if not done", all on;
   - "Reminder time", "8:00 AM";
   - "Annual report: 30 and 7 days before it's due", on;
   - "Chore reminders", on, and a row "Repeating chores".
   A footer reads "These settings are for this phone, and reminders work
   without signal. Everyone who uses the app sets their own." (Changed on
   2026-11-30 for O5: chores belong to the person, not the phone, so the
   footer speaks of the settings.) [widget]
2. Given "Only the monthly plan notification" is turned on, then "Monthly plan
   notification" turns on, and the window, annual report and chore switches are
   disabled while keeping their saved values. Turning it off enables them again
   with those values. [widget]
3. Given "Day of the month", then it offers "1st" to "28th" (Q19). Given a time
   row, then it opens a time picker, and the row shows the result, e.g. "6:30
   PM". [widget]
4. Given any change, then it is saved at once to `local_settings`. Pumping the
   app again on the same database shows the saved values. [widget]
5. Given `ReminderSettings.load(settingsRepository)`, then missing keys give the
   defaults, and invalid stored values fall back to their defaults (e.g.
   monthly day "31" gives 1, time "25:00" gives 08:00, "maybe" gives the
   switch's default). `save` writes the keys listed in the notes. [unit]
6. Given "Repeating chores", then a screen "Repeating chores" opens for the
   current property at `/properties/<id>/chores`. With none, it says "No chores
   yet. Add one to get a reminder on set days." It has a FAB "Add chore".
   [widget]
7. Given "Add chore", then an editor has:
   - "For", a dropdown of the active version's practices in plan order, plus
     "Something else", which shows a "Name" field;
   - "Repeats", "Weekly" or "Monthly";
   - for Weekly, the day chips "Mon" … "Sun";
   - for Monthly, "Day of the month" (1–31), with the helper "In shorter months
     it comes on the last day.";
   - "Time" (default 8:00 AM).
   Picking a Weekly practice preselects Weekly and Monday. Picking a Monthly
   practice preselects Monthly and day 1. A preset applies only while no day
   is chosen; once the user has chosen one, picking a practice changes only
   "For". (Changed on 2026-12-01 (observation 126): as built, a preset
   replaces days already chosen, so Wed and Fri become Mon. S03-32 AC9 makes
   the change.) [widget]
8. Given the editor, when Save is tapped, then:
   - Weekly with no day gives "Choose at least one day";
   - "Something else" with an empty name gives "Enter a name";
   - a name over 100 characters gives "Use 100 characters or fewer".
   These follow S02-7's behaviour: errors show under their field as the user
   types. [widget]
9. Given a saved chore, then its row shows the title, the S03-3 rule label
   (e.g. "Every Monday and Thursday at 7:00 AM") and a switch. The switch turns
   the chore on or off. Tapping the row reopens the editor. "Delete chore" asks
   "Delete this chore?" with "Cancel" and "Delete", and Delete soft-deletes it.
   [widget]
10. Given a chore linked to a practice that isn't in the current version, then
    its row also shows "Not in the current plan". It gets no reminders
    (S03-3 AC4). (Added on 2026-11-30, O18.) When the row is tapped, the
    editor's "For" shows that practice's description from the latest version
    that has it, listed last and selected, with "Not in the current plan"
    under it as caution advice (Recommendation, no link). Save works and keeps
    the chore's practice unless the user picks another; the mismatch never
    blocks. (Changed on 2026-12-01 (observation 120): "the current version"
    is the version in effect today, and the practice must apply in today's
    year, as S03-3 AC4's reminders read it, so the row says what the
    reminders do. As built, the flag read the active version whatever the
    date it takes effect. S03-32 AC1 and AC2 make the change.) [widget]
11. Given both screens with sample data, then they pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]

**Notes for the developer**

- `local_settings` keys:
  - `reminders.onlyMonthly`;
  - `reminders.monthly`, `reminders.monthlyDay` and `reminders.monthlyTime`
    (`HH:mm`);
  - `reminders.windowOpens`, `reminders.windowMidpoint` and
    `reminders.windowClosing`;
  - `reminders.time`;
  - `reminders.reportDue`;
  - `reminders.chores`.
  They are device-local and never synced, so each person's phone has its own
  (SCH-8, Q33).
- Settings apply to every property on the phone. Chores belong to one property
  and to the current user (`owner_id`).
- Owner's decision O5 (2026-11-30): repeating chores are shared per person.
  A chore is a shared row (`reminders`, through S03-21's write path), and its
  `owner_id` is the person's actor id (D4), set when it is made and never
  changed. Once sync exists it appears on that person's other phones, and not
  for anyone else. Which notifications a phone shows stays per phone: the
  `local_settings` keys above. A chore's own switch (AC9) is part of the chore,
  so it applies on all of the person's phones (Q95).
- Files: `features/settings/reminders_screen.dart`,
  `features/schedule/chores_screen.dart` and `chore_editor.dart`, and
  `core/domain/reminders/reminder_settings.dart` (the model and defaults; the
  load and save live in `core/data/`).

**Handoff (developer, 2026-12-01)**

No schema change and no package. The settings are local (`local_settings`,
O5, Q33); chores are shared `reminders` rows written through
`ReminderRepository` (S03-21's write path), owned by this install's actor
id (D4).

- **Settings (AC1 to AC5).**
  - `ReminderSettings` gains `ReminderSettingKeys` (the notes' ten keys),
    `fromStored`, `toStored`, `copyWith`, `withOnlyMonthly`, and
    `ReminderSettings.load(store)` and `save(store)`. Switches are stored
    as "true" or "false", the day as a number, times as `HH:mm`. Any
    missing or invalid value gives its own default; the others are kept.
  - `load` and `save` take a `SettingsStore` (new, `core/domain/
    settings_store.dart`: `getValue` and `setValues`), which
    `LocalSettingsRepository` implements. So AC5's
    `ReminderSettings.load(settingsRepository)` works as written while
    the domain stays free of Drift. The reads and writes happen in
    `core/data/`, as the notes ask. Dart has no static extension methods,
    so this is the only way to get that call shape.
  - `LocalSettingsRepository.setValues` writes several keys in one
    transaction; `setValue` now calls it (same behaviour).
  - `reminderSettingsProvider` (`core/app/reminder_settings.dart`) applies
    each change to the latest value and saves all ten keys at once, in
    the order of the changes. Quick taps in a row each keep the ones
    before (a test caught this).
  - Reminders screen (`/settings/reminders`) is in Home's menu, with and
    without a property. With no property, "Repeating chores" is disabled,
    with "Add a property to set up chores." under it.
- **Chores (AC6 to AC10).**
  - `/properties/<id>/chores`, `/new` and `/<choreId>`. `choresProvider`
    lists the current person's live chores for the property.
  - Domain rules are in `core/domain/reminders/chore_form.dart`:
    `choreNameError`, `choreWeekdaysError`, `presetForFrequency`,
    `currentPlanPractices` (the active version, plan order),
    `choreSubject` (title and the not-in-plan flag; the description comes
    from `PropertyPlans.latestPractice`), `notInCurrentPlanAdvice` and
    `choreRuleOf`. `choreRuleOf` reads a row tolerantly and gives null
    for an invalid row.
  - D11: `ReminderFields.validate` now also refuses a title over 100
    characters. Under S03-31 it runs only when the title changes, so a
    long name from another phone doesn't stop the switch.
- **Assumptions (QA and analyst, please confirm).**
  1. When "Only the monthly plan notification" is turned on, it also
     stores `reminders.monthly` = true. While it is on, the "Monthly plan
     notification" switch is shown on and disabled, so the two can't
     contradict each other. When it is turned off, monthly stays on.
  2. The day and time rows stay enabled whatever the switches say. AC2
     disables only the switches.
  3. A new chore starts as "Something else", Weekly with no day chosen, at
     8:00 AM. A preset replaces the days with Monday, or sets day 1, and
     a practice of any other frequency leaves the editor as it is.
  4. A practice chore stores no title. Its title is the practice's
     description: from the active version, else from the latest version
     that has it. A chore whose practice is in no saved version shows its
     stored title, or "A practice no longer in any plan".
  5. "Not in the current plan" means the key isn't among the active
     version's practices, whatever the year. With no active version, every
     practice chore shows it. In the editor, the retired practice is the
     last item, after "Something else", and stays there if the user picks
     another.
  6. "Delete chore" is a button at the bottom of the editor, only for
     saved chores. The row shows "Not in the current plan" with a warning
     icon in the muted text colour; the editor uses `AdviceView`
     (Recommendation, caution, no link).
  7. Files are where the notes put them: chores in `features/schedule/`,
     Reminders in `features/settings/`. They link only through routes
     (layer test passes).
- **Files.**
  - New: `app/lib/core/domain/settings_store.dart`,
    `app/lib/core/domain/reminders/chore_form.dart`,
    `app/lib/core/app/reminder_settings.dart`,
    `app/lib/core/widgets/time_of_day_tile.dart`,
    `app/lib/features/settings/reminders_screen.dart`,
    `app/lib/features/schedule/chores_screen.dart` and
    `app/lib/features/schedule/chore_editor.dart`.
  - Changed: `app/lib/core/domain/reminders/reminder_settings.dart`,
    `app/lib/core/data/repositories/reminder_repository.dart` and
    `local_settings_repository.dart`. Shared files changed:
    `app/lib/core/app/app_routes.dart` (four routes), `app/lib/app.dart`
    (routes) and `app/lib/features/home/home_screen.dart` (menu item).
  - Tests: `app/test/core/domain/reminders/reminder_settings_test.dart`
    and `chore_form_test.dart`,
    `app/test/core/data/reminder_settings_store_test.dart`,
    `app/test/features/settings/reminders_screen_test.dart`,
    `app/test/features/schedule/chores_screen_test.dart`, and the helpers
    in `app/test/support/reminder_helpers.dart`.
- **Verify.** From `app/`, run `flutter test --plain-name "S03-4"`, in UTC
  and with `TZ=America/Chicago`. The widget tests use the time picker's
  text input mode to pick a time.
- **Left for S03-5.** Scheduling, and rescheduling after a change. S03-5
  can watch `reminderSettingsProvider` and the `reminders` rows.

**QA (2026-12-01, round 8)**

- **Done** at `30055e7`. All 11 criteria pass, with no defect. Details
  are in `docs/qa/sprint-03-report.md`, "Round 8".
- **Per phone and per person.** The ten settings are only in
  `local_settings`. Chores are shared rows owned by this install's actor
  id. `choresProvider` lists only the current person's live chores, and
  another person's chore opened by its route shows "This chore no longer
  exists."
- **Probes, with QA's tests.**
  - For each of the ten keys, every bad value QA tried gives that key's
    default and leaves the other nine as stored.
  - Quick taps keep the last value of each switch.
  - "Only the monthly plan notification" survives a restart, with the
    other switches disabled and their values kept. With it on, the sync
    plans only monthly notifications.
  - A chore whose practice left the plan, or that came from another
    phone with an unknown practice and no title, is kept and flagged and
    never blocks: its switch, Save and Delete work.
  - A stored 101-character name doesn't stop the row's switch. The
    editor asks for a shorter name on Save.
  - At 2x text on a 320 dp screen, light and dark, both screens and the
    editor lay out without overflow and pass both guidelines.
- **The 7 assumptions** (observation 127): QA agrees with 1 to 4, 6 and
  7. On 5, QA disagrees in one case (observation 120): when a version
  without the practice takes effect later (say 2027-01-01, saved in
  November 2026), the row says "Not in the current plan" at once, yet
  the chore keeps firing through December 2026, where the version in
  effect has the practice. AC10's "It gets no reminders" holds only from
  2027. QA suggests the flag read the version in effect today, or AC10
  say "once the version without it takes effect". On 3, a preset
  replaces days the user already chose (observation 126). On 2, greying
  out the day and time rows while the monthly notification is off is the
  owner's choice.
- **QA's tests:** `app/test/features/settings/reminders_chores_qa_round8_test.dart`
  (18), and S03-4's settings and chores through the sync in
  `app/test/core/data/reminder_sync_qa_round8_test.dart`.

---

### S03-5 Scheduling reminders on the phone

Status: Done
Moved from: S02-23 (Q46)
Traces: SCH-8, SCH-4, SCH-5 (tapping opens that month's agenda), SCH-6, SCH-7, NFR-2, NFR-4 (reminders come back after a restart); O5, F10 (routes name their property)

Plumbing story that connects S03-2 to S03-4 to Android notifications through
`flutter_local_notifications` and `timezone` (both in CLAUDE.md).

**Acceptance criteria**

1. Given `app/pubspec.yaml` and the Android project, then:
   - `flutter_local_notifications` and `timezone` are dependencies, pinned in
     `pubspec.lock`;
   - the manifest declares `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`,
     plus the plugin's receivers as its Android setup says;
   - `build.gradle.kts` enables core library desugaring if the plugin version
     needs it;
   - no exact-alarm permission is declared (Q30).
   CI builds the debug APK. [manual; the CI run is checked by the main session]
2. Given `notificationId(key)`, then it is the 32-bit FNV-1a hash of the key's
   UTF-8 bytes, masked to 31 bits (0 to 2,147,483,647). A test pins the id of
   one fixed key so it can't change between releases, and the fixture's keys
   don't collide. [unit]
3. Given `diffNotifications(pending:, planned:)`, then:
   - a pending id that isn't planned is cancelled;
   - a planned one that isn't pending is scheduled;
   - one whose title, body or payload changed is cancelled and scheduled again;
   - an identical one is left alone.
   The payload is JSON `{"route": "...", "fireAt": "2026-12-01T08:00"}`, so a
   time-of-day change is caught. [unit]
4. Given more than 400 planned notifications, then only the earliest 400 (by
   `fireAt`, then key) are scheduled. [unit]
5. Given `ReminderSync.run()` with a fake `NotificationScheduler` on a fixture
   database, the S03-2 AC4 Harvest records fixture (Not started in 2026) and
   now 2026-11-29 10:00, then the 2026-12-17 midpoint is scheduled. After a
   harvest record entry dated 2026-11-29 is added and `run()` is called again,
   that notification's id is cancelled, and, with S03-2's default settings,
   December's monthly plan notification (2026-12-01) is cancelled and
   scheduled again with its new on-track count; nothing else changes. A third
   `run()` with no changes makes no scheduler calls. (Changed on 2026-12-01
   (observation 125): the entry also changes the monthly notification's body,
   so rescheduling it is right; the text said nothing else changed.) [unit]
6. Given the app is running, then `ReminderSync` runs at start-up, when the app
   resumes, and once, within 2 seconds, after any burst of writes to
   `log_entries`, `practice_completions`, `plan_versions`, `planned_practices`,
   `properties`, `reminders` or `local_settings` (debounced). [unit, with fake
   async]
7. Given the wall-clock to instant converter, which builds the local
   `DateTime(y, m, d, h, min)` and passes `.toUtc()` to `zonedSchedule` as a
   `TZDateTime` in UTC, then with the host time zone set to America/Chicago:
   - 2027-03-08 08:00 gives 14:00Z;
   - 2027-03-15 08:00 gives 13:00Z;
   - 2027-11-01 08:00 gives 13:00Z;
   - 2027-11-08 08:00 gives 14:00Z.
   The test is skipped unless the host zone is Central. QA runs it with
   `TZ=America/Chicago flutter test --plain-name "S03-5 AC7"`. [unit, run with
   TZ=America/Chicago]
8. Given a notification response (tap) or launch details carrying the route
   `/schedule?propertyId=B&month=2026-12`, then the app opens the Agenda for
   property B and December 2026 (S02-18 AC6). A practice chore's route opens the
   log form for that practice with today's date. A custom chore's route
   `/home?propertyId=B` makes B the current property and shows Home. Every
   other route is pushed over the open screen, so the Agenda or log form it
   opens has a back button, and Back returns to the screen under it (Home
   after a cold start). When a form a notification opened saves and closes to
   Home, Home shows "Entry saved". B stays the current property after its
   form is saved, also when another property's form was open under it, which
   then saves for its own property and closes to B's Home. (Changed on
   2026-12-01 (observations 60, 61, 80 and 129): the text didn't say the
   route is pushed or which property is current after Save; this is how it
   was built and verified.) [widget, with a fake scheduler]
9. Given Home first shows an active plan and `reminders.permissionAsked` isn't
   set, then the notification permission is requested once and the key is set.
   Given notifications are off for the app, then the Reminders screen shows
   "Notifications are off for Wildlife Plan Tracker. Turn them on in Android
   Settings, under Apps." with a button "Try again" that asks again. [widget,
   with a fake scheduler]
10. Given a phone in airplane mode (Needs device; set times a few minutes ahead,
    or move the phone's date):
    - a window that opens today, with the reminder time two minutes ahead, gives
      a notification with the S03-2 text;
    - the monthly notification set for today, two minutes ahead, arrives, and
      tapping it opens that month's agenda, from which an entry can be logged;
    - after the phone restarts, pending reminders still arrive;
    - with "Only the monthly plan notification" on, only the monthly one
      arrives;
    - a chore reminder arrives, and tapping it opens the log form;
    - on Android 13 or later, the permission prompt appears once;
    - with the phone's date at 2027-03-13, a Monday 08:00 chore arrives at 08:00
      local on 2027-03-15. [manual, Needs device]
11. Given `app/lib/`, when it is searched, then the reminder code uses no
    network API and no Google service. [manual]

**Notes for the developer**

- Files: `core/notifications/notification_scheduler.dart` (the interface, the
  `flutter_local_notifications` implementation and a fake for tests),
  `reminder_sync.dart` (builds the S03-2 inputs from the database for every
  property, using only the current user's chores, then diffs and applies), and
  `notification_ids.dart`.
- "The current user's chores" means the current person's (O5, D4): today the
  rows whose `owner_id` is this install's actor id, and once members exist any
  of the member's actor ids. A chore's notification key (`<choreId>|<date>`)
  is the same on each of the person's phones, and each phone schedules its own
  copy, following its own settings (Q33, Q95).
- Notification routes name their property (S03-24 AC4), including the
  practice chore's log form route.
- Use `AndroidScheduleMode.inexactAllowWhileIdle`, so no exact-alarm permission
  is needed. A reminder may arrive a few minutes late (Q30). Use two channels:
  "Reminders" (window, report and chore reminders) and "Monthly plan".
- Don't call `cancelAll`, because it also clears notifications already shown.
  Cancel only the ids that `diffNotifications` returns, after reading
  `pendingNotificationRequests()`.
- Scheduling wall-clock times converted to UTC instants avoids looking up the
  phone's IANA time zone (which would need a package outside CLAUDE.md). Each
  occurrence is scheduled on its own, never as a repeating notification, so DST
  is handled by the local conversion of each date. If the phone's time zone
  changes, the next start or resume reschedules.
- Reminders cover the next 90 days and are rebuilt whenever the app is used.
  Rescheduling in the background without opening the app (workmanager) is out
  of scope.

**Handoff (developer, 2026-12-01)**

No schema change. Two approved packages, added with `flutter pub add`:
`flutter_local_notifications` 23.0.4 and `timezone` 0.11.2 (both pinned in
`pubspec.lock`; `timezone` brings `http` in as a transitive dependency,
which no app code uses). The plugin sits behind `NotificationScheduler`
in `core/platform/` (D10); tests use `FakeNotificationScheduler`.

- **Ids, payloads, diff and cap (AC2 to AC4).** Pure, in
  `core/domain/reminders/`:
  - `notificationId(key)` (`notification_ids.dart`): 32-bit FNV-1a of the
    UTF-8 bytes, masked to 31 bits. Pinned: `P1|windowOpens|2026-12-01`
    is 479714355.
  - `notification_requests.dart`: `NotificationRequest.of(planned)` (id,
    channel, wall-clock `fireAt`, payload), `notificationPayload` (JSON
    `{"route": …, "fireAt": "2026-12-01T08:00"}`), `routeOfPayload` (read
    tolerantly: only an app path), `notificationRequests(planned)` (the
    earliest 400 by `fireAt`, then key; a key whose id an earlier key has
    is left out) and `diffNotifications(pending:, planned:)`.
  - Two channels: "Reminders" (`reminders`: window, report and chore
    reminders) and "Monthly plan" (`monthly_plan`).
- **ReminderSync (AC5).** `core/data/reminder_sync.dart`. For every live
  property it reads the saved versions and practices, each horizon year's
  entries and done marks, the report fields and the current person's live
  chores (`owner_id` = this install's actor id, O5, D4), builds the
  `PropertyScheduleInput`s and calls `planReminders` with the phone's
  `local_settings`. It reads `pendingNotificationRequests()` and cancels or
  schedules only the ids the diff names; never `cancelAll`. It remembers
  what its last complete run left on the phone: a run that plans the same
  list makes no scheduler call at all (AC5's third run). A request the
  phone refuses is tried again on the next run.
  - Progress: `scheduleProgress` (`schedule_progress.dart`) measures each
    practice of the year's plan as Home's dashboard does; a key only in
    another saved version is measured against its newest version.
  - "Now" is `clockProvider`'s UTC time read in local time, as
    `todayProvider` reads it (D2); the rules get it as a wall-clock value.
- **When it runs (AC6).** `ReminderSyncTrigger` (`core/app/notifications.dart`):
  at start-up (after the first frame, from `AppStartUp`), on every resume,
  and once after a burst of writes to the seven tables (drift's
  `tableUpdates`), when they have been quiet for 1 second. One run at a
  time; a request during a run makes one more run. After a restore the new
  database's trigger starts and runs.
- **Wall clock to instant (AC7), and observation 89.** The scheduler
  passes `zonedSchedule` a `TZDateTime` in UTC (`tz.UTC`, whose name is
  `Etc/UTC`) for `wallClockToUtc(fireAt)`: the local `DateTime(y, m, d, h,
  min).toUtc()`, with daylight saving settled by a pure rule
  (`instantOfWallClock`, tested in any host zone with Central's offsets):
  - **a time in the hour the clocks skip moves forward by the gap**: 2:30
    AM on 2027-03-14 fires at 3:30 AM CDT;
  - **a time in the hour that comes twice fires once, at its first
    occurrence**: 1:30 AM on 2027-11-07 fires at 1:30 AM CDT.
  On every other time it equals `DateTime(…).toUtc()` (tested for every
  hour of 2027 in Central time). `AndroidScheduleMode.inexactAllowWhileIdle`;
  each occurrence is its own notification.
- **Taps (AC8).** `NotificationTaps` (in `app.dart`, around the router)
  opens the payload's route for a tap while the app runs, and for the
  notification that started the app once its first frame is built (given
  once). `/home?propertyId=B`: Home's route has a redirect that makes B
  current if it exists and leaves the route as `/home`, so the same
  notification makes B current again after the user switched away; an
  unknown or deleted B shows Home for the current property. Any other
  route is **pushed** over the open screen.
- **Observations 60 and 61** (decided here; AC8 doesn't name them):
  because a notification's route is pushed, the Agenda and the log form it
  opens have a back button, and the phone's Back returns to the screen
  under it (Home after a cold start) instead of closing the app. When a
  form a notification opened saves and closes to Home, Home shows "Entry
  saved" (Home's notice). Over another screen, the form returns there
  without a snackbar. A form opened with `go` from elsewhere behaves as
  before (no caller does that now).
- **Observation 80**: left as is. After a notification's form for B is
  saved, B stays current, since the user acted on B's reminder.
- **Observation 81, fixed.** The log form takes its property in
  `initState`: the route's, else the current one at open. QA's two
  skipped tests in `log_form_property_qa_test.dart` are un-skipped (only
  the `skip:` lines and the comment above them changed); both fail without
  the fix and pass with it.
- **Permission (AC9).** Home asks once, the first time it shows an active
  plan, then sets `reminders.permissionAsked` = "true" whatever the answer
  (`NotificationPermission.askOnce`). The key is in
  `SettingKeys.clearedByRestore` (Q97), so a restored phone asks again. The
  Reminders screen shows the AC9 text with "Try again" (asks again, then
  checks) while Android reports notifications off, checks again on
  resume, and shows nothing when on or unknown.
- **Android (AC1).**
  - Manifest: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, and the
    plugin's `ScheduledNotificationReceiver` and
    `ScheduledNotificationBootReceiver` (boot, package replaced, quickboot),
    as its README says. No exact-alarm permission (Q30).
  - `build.gradle.kts`: core library desugaring on, with
    `desugar_jdk_libs:2.1.4` (the plugin's version), and `compileSdk =
    maxOf(flutter.compileSdkVersion, 37)`: plugin 23 needs compileSdk 37
    and Flutter's default is 36. AGP is already 9.3.1 (the plugin needs
    9.1.1+). CI must be able to fetch platform 37 (AGP downloads it when
    the SDK licences are accepted); **the APK build is unverified here**.
  - A white bell small icon, `res/drawable/ic_stat_notification.xml`
    (Material icon, Apache 2.0), kept in release builds by
    `res/raw/keep.xml` (the plugin names it by string).
- **AC11.** No reminder file imports `dart:io`, `http`, Google packages,
  `url_launcher` or the network check (a test reads them).

**Files**
- New: `app/lib/core/domain/reminders/notification_ids.dart`,
  `notification_requests.dart`, `schedule_progress.dart`,
  `wall_clock_instant.dart`; `app/lib/core/platform/notification_scheduler.dart`;
  `app/lib/core/data/reminder_sync.dart`; `app/lib/core/app/notifications.dart`;
  `app/android/app/src/main/res/drawable/ic_stat_notification.xml`,
  `app/android/app/src/main/res/raw/keep.xml`.
- Changed: `app/lib/core/data/repositories/completion_repository.dart`
  (`getCompletions`), `reminder_repository.dart` (`getForProperty`),
  `local_settings_repository.dart` (the key, `clearedByRestore`);
  `app/lib/features/log/entry_form_screen.dart` (observation 81);
  `app/lib/features/settings/reminders_screen.dart` (AC9 message).
- **Shared files changed:** `app/lib/app.dart` (Home's redirect,
  `NotificationTaps`), `app/lib/start_up.dart` (the trigger),
  `app/lib/features/home/home_screen.dart` (the permission),
  `app/pubspec.yaml`, `app/pubspec.lock`, `app/android/app/build.gradle.kts`,
  `app/android/app/src/main/AndroidManifest.xml`,
  `app/test/support/test_app.dart` (the fake in `TestApp.overrides`),
  `app/test/core/data/backup_restore_qa_test.dart` (one assertion: it
  pinned `clearedByRestore` as empty "until S03-5"; it now pins
  `[reminders.permissionAsked]`), and
  `app/test/features/log/log_form_property_qa_test.dart` (un-skipped).
- Tests (new): `app/test/core/domain/reminders/notification_requests_test.dart`
  (AC2 to AC4), `wall_clock_instant_test.dart` (AC7, observation 89),
  `schedule_progress_test.dart`; `app/test/core/platform/notification_scheduler_test.dart`
  (AC7 in Central time, and the adapter against a mocked plugin channel:
  UTC instant, inexact mode, channels, icon, payload, no cancel-all);
  `app/test/core/data/reminder_sync_test.dart` (AC5, O5's owner filter, a
  deleted property, a refused request); `app/test/core/app/reminder_sync_trigger_test.dart`
  (AC6); `app/test/core/app/notification_taps_test.dart` (AC8,
  observations 60, 61); `app/test/core/app/notification_permission_test.dart`
  (AC9, with the guidelines in both themes); `app/test/android_notifications_setup_test.dart`
  (AC1 and AC11 file checks); `app/test/support/notification_fakes.dart`.

**Verify.** From `app/`: `flutter test --plain-name "S03-5"` in UTC (59
passed, the 4 Central-only AC7 tests skipped), and
`TZ=America/Chicago flutter test --plain-name "S03-5 AC7"`.

**Results.** `flutter analyze`: no issues. `flutter test` in UTC: 2,917
passed, 9 skipped, 7 failed; with `TZ=America/Chicago`: 2,925 passed, 1
skipped (a UTC-only S03-5 check), 7 failed. The 7 are the round 6a backup
QA tests written for schema 2 (`backup_sizes_round6a_qa_test.dart`, 2, and
`backup_database_round6a_qa_test.dart`, 5), which QA is updating; nothing
else fails.

**For the analyst (the criteria don't cover these)**
1. **AC5's "nothing else changes"** holds only with the monthly
   notification off. With S03-2's default settings, the harvest entry also
   changes December's monthly body ("On track: 0 of 7" becomes "1 of 7"),
   so by AC3 that notification is cancelled and scheduled again. The test
   checks exactly that, and a second test with the monthly notification
   off checks AC5 as written (one cancel, nothing else).
2. **Observation 87** (a Dec–Feb practice Done in 2026 gets no "Now in
   season" on Dec 1, 2026): unchanged. It is S03-2 AC6 and Q16 as written;
   changing it is a rule change for S03-2.
3. **Report reminders' route `/properties/<id>`** is S03-1's Property
   details screen, which isn't built (S03-1 is Todo). Until it is, tapping
   a report reminder shows "Page not found" (pushed, so Back returns).
4. **Observations 60 and 61** as decided above: the analyst may want AC8
   to say the route is pushed and that a save from Home shows "Entry
   saved".
5. **Observation 80**: B stays current after B's notification form is
   saved.
6. Reminders are rebuilt only while the app is used (notes); a phone left
   unopened for 90 days runs out of scheduled reminders.

**Device checklist (AC10; Needs device, airplane mode)**
- Android 13+: the permission prompt appears once, the first time Home
  shows a plan; refusing it, then Reminders shows the "Notifications are
  off" message, and "Try again" either prompts or (after two refusals)
  does nothing until it is allowed in Settings; returning from Settings
  hides the message.
- A window opening today with the reminder time 2 minutes ahead gives a
  notification with S03-2's text, the bell icon and the "Reminders"
  channel (it may come a few minutes late: inexact).
- The monthly notification set for today, 2 minutes ahead, arrives on the
  "Monthly plan" channel with its several lines expanded; tapping it (app
  closed, and app in the background) opens that month's Agenda with a
  back button; an entry can be logged from it; Back returns to Home.
- A chore reminder arrives; tapping a practice chore's opens the log form
  for that practice dated today; Save returns to Home with "Entry saved";
  Back without saving returns to Home. A custom chore's opens Home for
  its property.
- After a restart, pending reminders still arrive (boot receiver).
- With "Only the monthly plan notification" on, only the monthly one
  arrives.
- With the phone's date at 2027-03-13, a Monday 08:00 chore arrives at
  08:00 local on 2027-03-15.
- A release build (signed) shows the icon (keep.xml) and the
  notifications.

**QA (2026-12-01, round 8)**

- **Failed QA** at `30055e7`, on one minor defect, D03-100. AC1 to AC9
  and AC11 pass, and AC10 needs a phone (the owner's checklist). CI's
  run for `30055e7` succeeded: it built the debug APK with compileSdk 37
  and the plugin, and its tests passed in UTC and Central time.
  Details are in `docs/qa/sprint-03-report.md`, "Round 8".
- **D03-100 (minor): a change of the phone's time zone never
  reschedules.** The notes say the next start or resume reschedules, and
  so does `LocalNotificationScheduler`'s comment. But what `ReminderSync`
  compares (the wall-clock time, title, body and payload) is the same in
  every zone, and a run that plans the same list returns early. So each
  pending reminder keeps the old zone's UTC instant: an 8:00 AM reminder
  comes at 7:00 AM after a move from Central to Mountain time.
  `ReminderSync.forget()` is never called. Fix idea: remember the instant
  each id was scheduled for (in memory, and in `local_settings` for a
  cold start), and treat a different instant as a change.
- **Checked as asked.**
  - `ReminderSync` cancels and schedules only the ids the diff names,
    never calls `cancelAll`, and makes no call when nothing changed,
    also after a restart (one `pending()` read).
  - The 400 cap keeps the earliest. Ids and payloads are stable.
  - In `TZ=America/Chicago`, 2:30 AM on 2027-03-14 fires at 3:30 AM CDT,
    and 1:30 AM on 2027-11-07 fires once, at the first 1:30.
  - Taps closed, in the background and in the foreground open the right
    route with a back button: over Home, another tab, a pushed screen,
    and two in a row. A chore opens the log form dated today, and Save
    shows "Entry saved" on Home.
  - The permission is asked once. A restore through the app's own wiring
    clears `reminders.permissionAsked` and keeps the backup's reminder
    settings.
  - Observation 81 is fixed: the form takes its property in `initState`.
  - Android: `POST_NOTIFICATIONS` and `RECEIVE_BOOT_COMPLETED`, no
    exact-alarm permission, the two receivers as the plugin's README
    gives them, desugaring with `desugar_jdk_libs` 2.1.4, and
    `compileSdk = maxOf(flutter.compileSdkVersion, 37)`.
- **For the analyst.**
  - AC5's wording (observation 125): with the default settings, the
    entry also changes December's monthly body, so that notification is
    rescheduled. The behaviour is right; AC5 should say so, or turn the
    monthly notification off in its fixture.
  - AC8 could say that a notification's route is pushed and that a save
    landing on Home shows "Entry saved" (observations 60 and 61).
  - A custom chore's notification replaces the stack and closes an open
    form without a prompt (observation 121, low).
- **Report reminders** open `/properties/<id>`, which S03-1 is building:
  until then, "Page not found" with a way back. Not a defect of S03-5.
- **QA's tests:** `reminder_sync_qa_round8_test.dart`,
  `wall_clock_dst_qa_round8_test.dart`,
  `notification_taps_qa_round8_test.dart` and
  `restore_reminders_qa_round8_test.dart`. The developer's device
  checklist is in the report's owner's checklist (items 10 to 19).

**Handoff (developer, 2026-12-01, D03-100)**

- **What changed.** A change of the phone's time zone now reschedules
  exactly the reminders whose instant moved, at the next run (start or
  resume).
  - `NotificationScheduler.instantOf(wallClock)`: the UTC instant
    `schedule` uses (`wallClockToUtc`, with `instantOfWallClock`'s
    daylight-saving rule unchanged). `LocalNotificationScheduler.schedule`
    passes that same instant to `zonedSchedule`.
  - `ReminderSync` remembers each id's scheduled instant in memory and in
    `local_settings` (`ReminderSync.scheduledAtKey`,
    `reminders.scheduledAt`, JSON id to UTC instant), written only when it
    changes. It returns early only when the requests *and* their instants
    are the same. Otherwise, besides the diff's cancels and schedules, it
    schedules again each held, unchanged request whose instant moved or
    isn't known (no cancel: scheduling an id replaces it). Never
    `cancelAll`; no scheduler call when nothing changed in the same zone.
  - `forget()` removed (dead code: a restore gets a new `ReminderSync`).
- **Files.** `app/lib/core/data/reminder_sync.dart`,
  `app/lib/core/platform/notification_scheduler.dart`,
  `app/test/support/notification_fakes.dart` (the fake's `instantOf`, an
  `offsetAt` zone a test can set, and `instants` per held id); new test
  `app/test/core/data/reminder_sync_zone_test.dart` (6 tests, 5 fail
  before the fix).
- **Verify.** From `app/`: `flutter test --plain-name "D03-100"`, in any
  host zone (the phone's zone is a `timezone` location). Device checklist
  item 19.
- **Assumptions and notes.**
  - A missing or unreadable `reminders.scheduledAt` (the first run after
    upgrading from `30055e7`, for example) schedules every pending
    reminder once more; nothing is cancelled.
  - `reminders.scheduledAt` describes this phone's alarms, but it isn't
    in `SettingKeys.clearedByRestore` (I kept to `ReminderSync`, the
    scheduler and their tests). After a restore it can at most leave a
    reminder at an old zone's instant if the phone changed zone and was
    restored before any run noticed. Adding it to `clearedByRestore`
    would close that; QA's backup test pins that list.
  - Writing the key is a `local_settings` write, so it triggers one more
    debounced run, which plans and returns early with no scheduler call
    (observation 123's cost).
  - On a phone, a new start always reads the new zone; whether a resume
    does depends on Dart reading the zone afresh in a running process.
    If not, the next start catches it.
  - Observation 124 (force stop) is unchanged.

**QA (2026-12-01, round 10a)**

- **Done.** D03-100 is fixed at `5ab1e44`. AC1 to AC9 and AC11 still
  pass (every `S03-5` test in UTC, and `S03-5 AC7` with
  `TZ=America/Chicago`), and AC10 needs a phone (checklist items 10 to
  19). Details: `docs/qa/sprint-03-report.md`, round 10a.
- **QA's tests** (`test/core/data/reminder_sync_zone_qa_round10a_test.dart`,
  8), with the phone's zone as a `timezone` location:
  - a zone change while the app runs, caught on resume through
    `AppStartUp`: every reminder moves an hour, each scheduled once,
    nothing cancelled; the `reminders.scheduledAt` write that follows
    triggers one more run, which makes no scheduler call;
  - a zone change while the app was closed, caught by a new start
    through the providers; a second start in the same zone reads the
    phone once and does nothing else;
  - Phoenix to Chicago across 2027-03-14 (days before it move an hour,
    after it two) and back; Phoenix to Denver across 2027-11-07 (only
    the days before it move) and back;
  - the same zone (Chicago) while time passes over both edges: nothing
    held is scheduled again, only the new days at the horizon;
  - a move and back before any run makes no call; a move, a run and back
    restores the first instants and the stored value exactly;
  - a zone change with a chore's time change in the same run (each id
    cancelled and scheduled once, never twice), and with the chore
    deleted (its ids cancelled, none scheduled, the stored instants
    emptied);
  - a reminder refused during a zone-change run is tried again alone on
    the next run.
  After every run the phone holds each planned request once, at the
  instant its wall-clock time has in the phone's zone, and
  `reminders.scheduledAt` matches.
- **Not on `5ab1e44`:** the map-fix developer's change that adds
  `reminders.scheduledAt` to `SettingKeys.clearedByRestore`
  (`clearedByRestore` is still `[reminders.permissionAsked]`). Skipped as
  asked; to verify when it merges (observation 171).
- **On a phone:** whether a resume (not only a new start) reads the new
  zone is device checklist item 19.

**QA (2026-12-01, round 10b)**

- **Observation 171 closed**; status stays Done. At `800cc86`,
  `SettingKeys.clearedByRestore` holds `reminders.permissionAsked` and
  `reminders.scheduledAt`. QA's
  `test/core/app/restore_scheduled_at_round10b_qa_test.dart`, through the
  app's providers on real files: after phone B restores phone A's backup
  (A's stored instants with a stale id; B's own reminders scheduled),
  the key is empty and `reminderSyncProvider` is a new instance; its
  first run cancels B's reminders, schedules A's once each and stores
  exactly the ids B holds at B's instants; the next run makes no call.
  Details: `docs/qa/sprint-03-report.md`, round 10b.

---

The satellite map (S03-6 to S03-13), requested by the owner on 2026-11-29. The
rules come first, then the schema, the map screen, and the ways to add, use and
filter features.

### S03-6 Map features, geometry and filters (domain)

Status: Done
Traces: MAP-2 (feature types), MAP-3 (lines and areas by tapping points), MAP-4 (name, notes, linked practice), MAP-5 (an entry linked to several features, O9), MAP-6 (computed acreage), MAP-9 (filters by type and year; moved to MVP by the owner, Q53), LOG-14 (the "Logged on site" rule, AC14 and AC15), CEN-3 (a line's length, AC16); the owner's requests of 2026-11-29 (an activity on each feature, rectangle and circle tools, filtering by activity; Q50 to Q53); map design M2 to M6 and M11; D15 to D18; O9 to O12

Pure Dart in `core/domain/map/`, with no Flutter or map-package imports, so the
rules are unit-tested and don't depend on the provider (Q49).

**Changed on 2026-11-30 by the map design** (`docs/design/map.md`, section 6),
before it was built: one geometry type, a point, a line or an area of one or
more parts with optional holes, which every rule takes (M3, M5); one written
GeoJSON form and a reader that never throws (M4, D15, D16); a 2,000-point limit
(M4); `areaProblem` as advice for stored areas (M11, O12); measuring on the
WGS84 ellipsoid, with new expected values and `lengthMetres` (M6, D18); an
open type list with `otherLine` (M2, D17); features with no activity (O10);
and entries linked to several features (M1, O9). AC1, AC2, AC3, AC4, AC5,
AC7, AC8, AC10, AC11, AC12, AC13, AC14 and AC15 changed; AC16 is new.

**Acceptance criteria**

Coordinates and GeoJSON

1. Given `GeoPoint(lat, lng)`, then latitudes from −90 to 90 and longitudes from
   −180 to 180 are valid, ends included. A latitude of 90.000001, a longitude of
   −180.000001, NaN and infinity throw an `ArgumentError`.
   `formatCoordinates(GeoPoint(30.751024, -98.675413))` gives "30.75102,
   -98.67541". `GeoPoint` rounds both values to 6 decimal places when it is
   made, so `GeoPoint(30.7510244, -98.6754136)` holds 30.751024 and
   −98.675414, and two points are equal exactly when their rounded values
   are. (Rounding added on 2026-11-30, M4.) [unit]
2. Given the geometry type, then it is a point, a line, or an area of one or
   more parts, each an outer ring with optional holes (M3). Given `toGeoJson`,
   then the text is in D15's written form: keys `type` then `coordinates`; no
   spaces; numbers written from whole millionths of a degree, with no exponent
   and no trailing zeros; rings closed (the first position repeated at the
   end); outer rings counter-clockwise and holes clockwise; no `bbox` and no
   third coordinate. An area of one part is a `Polygon` and of several a
   `MultiPolygon`. For example:
   - a point is `{"type":"Point","coordinates":[-98.675413,30.751024]}`,
     longitude first as GeoJSON requires;
   - AC5's rectangle is
     `{"type":"Polygon","coordinates":[[[-98,30],[-97.99,30],[-97.99,30.01],[-98,30.01],[-98,30]]]}`.
   Given `geometryFromGeoJson`, then it reads `Point`, `LineString`, `Polygon`
   (holes included) and `MultiPolygon`, either winding, with or without the
   closing position, and ignores a third coordinate, `bbox` and members it
   doesn't know. A point written latitude first, `[30.751024, -98.675413]`,
   gives a `FormatException`, since −98.675413 isn't a valid latitude; so do an
   unknown type, missing coordinates and a non-number. Writing what was read
   from canonical text gives the same text, and non-canonical text (9
   decimals, spaces, clockwise outer rings) comes back canonical. Given
   `readGeometry(text)`, then it never throws: it returns the geometry, or no
   geometry with a reason, for an unknown type (such as
   `GeometryCollection`), invalid JSON or a non-number (D16). (Replaced on
   2026-11-30, M3, M4.) [unit]

Lines and areas

3. Given `validateLine(points)`, then repeated consecutive points are dropped
   first, and fewer than 2 points left gives "A line needs at least 2 points." A
   line may cross itself, since a spotlight route can. More than 2,000 points
   (`maxShapePoints`, a named constant) gives "A shape can have up to 2,000
   points. This one has 2,431." (with the count). [unit]
4. Given `validateArea(points)`, the check of one ring as the drawing tools
   make it, then repeated consecutive points are dropped, and a last point
   equal to the first is dropped. Then:
   - more than 2,000 points gives AC3's message;
   - fewer than 3 points gives "An area needs at least 3 points.";
   - points in a line, or an area under 1 square metre, gives "An area's points
     can't all be in a line.";
   - edges that cross or touch, other than neighbouring edges at their shared
     point, give "The area's edges cross. Move a point so they don't." Examples:
     the bow-tie (30.00, −98.00), (30.01, −97.99), (30.01, −98.00), (30.00,
     −97.99), and a point lying on an edge that isn't its neighbour;
   - a square, a triangle and an L-shaped (concave) area are valid.
   Given `areaProblem(area)` for a stored area (any number of parts and
   holes), then it returns the same messages for each ring without throwing,
   or none, for use as advice (M11, O12): a stored area that crosses is shown
   and never blocked when read. [unit]
5. Given `areaAcres(area)`, then:
   - the rectangle (30.00, −98.00), (30.00, −97.99), (30.01, −97.99), (30.01,
     −98.00) is 264.284 acres;
   - the triangle (30.00, −98.00), (30.00, −97.99), (30.01, −98.00) is 132.149;
   - the same rectangle moved to 26°N (26.00 to 26.01, −98.00 to −97.99) is
     274.074, and moved to 36°N (36.00 to 36.01, −101.00 to −100.99) 247.201;
   - AC14's U-shaped area is 190.284;
   - each within 0.02%;
   - clockwise and counter-clockwise orders give the same positive value;
   - an area of several parts is their sum, and a hole is taken off: AC5's
     rectangle with a second part (30.00 to 30.01, −97.98 to −97.97) is
     528.568, and AC5's rectangle with a hole (30.004 to 30.006, −97.996 to
     −97.994) is 253.713, each within 0.02%;
   - an area that `areaProblem` faults gives no acreage (null), shown as
     "Can't be measured".
   One acre is 4,046.8564224 m², on the WGS84 ellipsoid (a = 6,378,137 m,
   f = 1/298.257223563). (Values replaced on 2026-11-30, M6, D18: the sphere
   read 0.11% high at 30°N.) [unit]

   **Note on AC4 and AC5 (2026-12-04, S04-28):** `areaProblem` no longer
   checks the point limit; `validateArea` does, as do `validateLine`, the
   drawing tools and the repositories' writes (`areaPointCountProblem`). A
   stored area over the limit, from a later version, is measured. Also,
   `areaAcres` gives null ("Can't be measured") when a part's holes leave
   it a net area of zero or less, and `partSquareMeters` sums the lobes of
   a part whose edges cross (S03-14 AC11's ranking only).
6. Given `rectangleFromCorners(a, b)`, then it returns 4 points: a, (a's
   latitude, b's longitude), b, (b's latitude, a's longitude). The sides run
   north–south and east–west. Two corners with the same latitude or the same
   longitude give "Tap two opposite corners of the rectangle." [unit]
7. Given `circleToPolygon(centre, edgePoint)`, then the radius is
   `lengthMetres` (AC16) from the centre to the edge point, and the result has
   64 points, the first due north of the centre, each within 0.5 m of the radius
   from it. A radius of 100 m gives 7.75 acres, within 0.1% (a 64-sided polygon
   is 0.16% smaller than the circle). A radius under 1 m gives "Tap a point on
   the circle's edge, away from its centre." [unit]

Features

8. Given `MapFeatureType`, then it has the 17 types in the shared table (the
   16 of 2026-11-29 and `otherLine`: "Other line", default name "Line", no
   suggested activity), each with its kind, label, default name and suggested
   activity. `MapFeatureType.fromName(name, kind)` gives the type, or the
   kind's "other" type (`otherPoint`, `otherLine`, `otherArea`) for a name it
   doesn't know (D17). A feature's kind is its geometry's. `validateFeature`
   throws an `ArgumentError` when a type's kind doesn't match its geometry, e.g.
   a feeder with a polygon. (Changed on 2026-11-30, M2.) [unit]
9. Given `defaultFeatureName(type, existingNames)`, then:
   - with no features, a feeder gets "Feeder 1";
   - with "Feeder 1" and "feeder 3", it gets "Feeder 4";
   - "Feeder 2b" and "Old feeder 7" don't count;
   - each type counts only its own default name, so "Stand 2" doesn't change
     "Camera 1". [unit]
10. Given `validateFeatureFields`, then it returns the section 1 messages for
    Type, Name, Practice and Notes, at these boundaries: names of 100 and 101
    characters (counted as in S02-7 AC2), notes of 2,000 and 2,001, and a
    practice with no activity ("A practice needs an activity. Choose one, or
    no practice."). No activity with no practice is valid (O10). (Changed on
    2026-11-30: no activity is no longer an error.) A practice under another
    activity is no longer an error (O18, 2026-11-30): given
    `featurePracticeAdvice(practiceKey:, activity:, choices:, description:,
    activityLabel:)`, where `choices` are the practice keys S03-9 AC5 lists
    for the activity, then it gives null with no practice or a practice in
    `choices`, and otherwise a caution Recommendation with no link, with
    section 1's text: "Prescribed burning isn't in this year's plan under
    Habitat control. The feature keeps it until you choose another practice,
    or none." It never blocks, and the repository's checks (S03-7 AC4) don't
    call it (D11). [unit]

Filters and camera

11. Given `visibleFeatures(features, filter, entryYearsByFeature)`, then:
    - a feature whose activity or type the filter hides isn't visible;
    - a feature with no activity isn't visible when the filter hides "No
      activity" (O10), and is visible otherwise;
    - with a year set, only features linked to at least one entry (not deleted)
      whose start date is in that year are visible. An entry linked to several
      features gives its year to each of them (O9);
    - a feature whose shape can't be read (AC2) isn't visible, since it can't
      be drawn; lists such as S03-10's picker still show it (D16);
    - with nothing hidden and no year, every other feature is visible.
    The property boundary isn't a feature and is never filtered. [unit]
12. Given `MapFilter.toJson` and `fromJson`, then a filter round-trips,
    including a hidden "No activity". Unknown activity or type names are
    ignored, and a year that isn't 4 digits gives "any year". Invalid JSON gives
    the default filter (nothing hidden, any year) and never throws. [unit]
13. Given `cameraTarget(boundary, visibleFeatures)`, then it returns the
    boundary's bounds (over all its parts) when there is a boundary, otherwise
    the bounds of the visible features, otherwise null. One point gives bounds of zero size, which
    S03-8 shows at a fixed zoom. [unit]

Points inside the boundary (LOG-14, added for S03-14 and S03-19)

14. Given `containsPoint(area, point)`, then:
    - for AC5's rectangle, (30.005, −97.995) is inside and (30.02, −97.995) is
      outside, and a point on an edge or at a corner counts as inside;
    - for the U-shaped area (30.000, −98.000), (30.000, −97.990), (30.010,
      −97.990), (30.010, −97.993), (30.003, −97.993), (30.003, −97.997),
      (30.010, −97.997), (30.010, −98.000), the point (30.006, −97.995) in its
      notch is outside and (30.006, −97.999) in its west arm is inside;
    - its centroid, about (30.0044, −97.9950), is outside (S03-14 AC11);
    - with a boundary of two parts, AC5's rectangle and the rectangle (30.00
      to 30.01, −97.98 to −97.97), the points (30.005, −97.995) and (30.005,
      −97.975) are inside, and (30.005, −97.985), between them, is outside
      (M5, O11);
    - with AC5's rectangle and a hole (30.004 to 30.006, −97.996 to −97.994),
      (30.005, −97.995) in the hole is outside, (30.002, −97.995) is inside,
      and a point on the hole's edge counts as inside.
    `containsPoint` takes an area of any number of parts and holes: inside any
    part and not inside one of its holes. (Parts and holes added on
    2026-11-30.) [unit]
15. Given `loggedSiteStatus(position, accuracyMetres, boundary)`, where the
    boundary is an area that may have several parts, then it gives:
    - `notRecorded` with no position;
    - `noBoundary` with a position and no boundary;
    - `onSite` when the position is inside the boundary (AC14) and accurate to
      30.48 m (100 ft) or better;
    - `tooRough` when it is inside but less accurate, or has no accuracy;
    - `outside` when it is outside, whatever its accuracy.
    With AC5's rectangle, (30.005, −97.995) gives `onSite` at 10 m and 30.48 m
    and `tooRough` at 30.49 m, and (30.02, −97.995) gives `outside` at 5 m
    (Q75). With AC14's two-part boundary, (30.005, −97.975) in the second part
    gives `onSite` at 10 m (O11). [unit]

Added on 2026-11-30 (map design)

16. Given `lengthMetres(line)`, then a line from (30.00, −98.00) to (30.01,
    −98.00) is 1,108.53 m; one to (30.00, −97.99) is 964.86 m; and the route
    (30.00, −98.00), (30.02, −98.00), (30.02, −97.97) is 5,111.06 m; each
    within 0.02%. `lengthLabel` gives section 1's Length format: 5,111.06 m is
    "3.18 miles", 259 m is "850 ft", and 304.8 m (1,000 ft) is "0.19 miles".
    (M6, CEN-3.) [unit]

**Notes for the developer**

- Files: `core/domain/map/geo_point.dart`, `geojson.dart` (the written form and
  the tolerant reader), `geometry.dart` (the sealed geometry type, validation,
  area, length, rectangle, circle, centroid and `containsPoint`),
  `map_feature.dart` (`MapFeatureType`, `MapFeatureInfo`, default names, field
  checks), `map_filter.dart`, `logged_site.dart` (AC15) and
  `activity_colors.dart` (S03-8).
- The geometry type (M3): a sealed class with a point, a line, and an area of
  one or more parts, each an outer ring with optional holes. Every rule takes
  it; none takes a bare list of points, except `validateLine` and
  `validateArea`, which check what the drawing tools make (one ring). The
  drawing tools make single rings only; parts and holes arrive later from
  imports (MAP-7) and other phones.
- Measuring (M6, D18), replacing the sphere and haversine of 2026-11-29: one
  local plane on the WGS84 ellipsoid for area, length, the crossing check,
  `containsPoint` and the centroid. x = N·cos φ₀·Δλ and y = M·Δφ, where M and N
  are the ellipsoid's meridian and prime-vertical radii of curvature at φ₀,
  the middle of the shape's latitudes (or of a segment's, for its length),
  with a = 6,378,137 m and f = 1/298.257223563. Area is the shoelace sum.
  Results are worked out when shown and never stored (D7).
- `containsPoint` uses that plane (ray casting), with points within 10 cm of
  an edge counted as on it.
- The written form (D15): build numbers from whole millionths (an `int`), so
  −98 is written `-98` and 30.01 `30.01`, never `30.010000` or `3.001e1`.
  `GeoPoint` rounds on creation, so what is measured is what is stored.
- `maxShapePoints` (2,000) is a named constant with no database CHECK, so
  raising it needs no migration (M4). At 2,000 points the crossing check takes
  about 32 ms on the architect's host, perhaps 3 to 5 times that on a phone,
  so it runs on Finish and Save, not per frame (S03-11).
- Features don't cross the 180° meridian or reach the poles (Texas), so the
  checks needn't handle that.

**Handoff (developer, 2026-12-01)**

- **What changed.** New pure-Dart folder `app/lib/core/domain/map/`, no
  Flutter, Drift or clock reads (S01-2 AC13 and S03-24 AC3's checks pass on
  it):
  - `geo_point.dart`: `GeoPoint` holds whole millionths (`latitudeE6`,
    `longitudeE6`), so rounding happens once, when it is made, and equality
    is exact (AC1); `formatDegrees` (the written number) and
    `formatCoordinates`.
  - `geometry.dart`: the sealed `Geometry` (`PointGeometry`,
    `LineGeometry`, `AreaGeometry` of `AreaPart`s, each an open outer ring
    and holes), `GeometryKind`; `maxShapePoints`, `validateLine`,
    `validateArea`, `areaProblem`, `cleanLinePoints`/`cleanRingPoints`;
    `areaAcres`, `lengthMetres`, `acresLabel`, `lengthLabel`;
    `rectangleFromCorners` and `circleToPolygon` (both return a
    `ShapeToolResult`: points or the message); `centroid`, `GeoBounds`,
    `boundsOf`, `containsPoint`. All measuring is M6's one local plane on
    WGS84.
  - `geojson.dart`: `toGeoJson` (D15's written form), `geometryFromGeoJson`
    (throws only `FormatException`) and `readGeometry` (never throws; a
    `GeometryReading` with the geometry or a reason).
  - `map_feature.dart`: `MapFeatureType` (17 types), `MapFeatureInfo` (what
    S03-7's mapper fills: `geometry` null with `unreadableReason` for a shape
    this version can't read), `validateFeature`, `defaultFeatureName`,
    `validateFeatureFields` (returns `MapFeatureFieldErrors`) and
    `featurePracticeAdvice`.
  - `map_filter.dart`: `MapFilter` (with `toJson`/`fromJson`, `isDefault`),
    `visibleFeatures`, `cameraTarget`. `logged_site.dart`:
    `LoggedSiteStatus`, `onSiteAccuracyMetres` and `loggedSiteStatus`.
  - `activity_colors.dart` is left to S03-8, which defines the colours.
- **Reference values.** Checked against pyproj 3.8.0
  (`Geod(ellps='WGS84')`, which wraps Karney's GeographicLib), installed in
  a scratch venv. The geodesic values are recorded in `geometry_test.dart`
  (`Reference`), and each AC5 and AC16 test checks both the criterion's
  value and the reference within 0.02%. The plane gives, against the
  reference: rectangle at 30°N 264.28444 (264.28444), triangle 132.14222
  (132.14884, −0.005%), 26°N 274.07394 (274.07394), 36°N 247.20050
  (247.20050), U shape 190.28480 (190.28442), two parts 528.56888
  (528.56888), with the hole 253.71306 (253.71306); lengths 1,108.5253 m
  (1,108.5253), 964.8628 m (964.8628) and 5,111.0600 m (5,111.0600). The
  100 m circle's 64 points give 7.750756 acres here and 7.750756 in pyproj,
  and pyproj puts every point 99.94 to 100.06 m from the centre.
- **Choices worth checking.**
  - *Bow-tie order (AC4).* The bow-tie's signed area is zero (its halves
    cancel), so the "in a line" check runs first on the convex hull of the
    points (under 1 m² is "in a line"), then the crossing check, then the
    ring's own area. The bow-tie gives the crossing message as AC4 says, and
    points in a line still give "in a line".
  - *Touching.* A vertex within 1 cm of a non-neighbouring edge counts as
    touching (distinct 6-decimal points are at least about 9.6 cm apart);
    neighbouring edges that fold back over each other count too.
    `containsPoint` uses 10 cm, as the notes say.
  - *`areaProblem` and the point limit.* It counts every ring of the stored
    shape toward `maxShapePoints` (M4 says 2,000 points per shape), then
    checks each ring as `validateArea` does. So a stored shape over 2,000
    points is "Can't be measured" until edited; if the analyst wants the
    limit left out of the advice (so such a shape is still measured), it is
    one line.
  - *Tolerant reading.* The reader rejects (as unreadable, with a reason) a
    `LineString` of fewer than 2 positions and a ring of fewer than 3 once
    closed, as RFC 7946 does; anything else structurally valid is read and
    left to `areaProblem`. A ring is kept open in the model (its closing
    position dropped once), and the writer closes it. Reversing a ring's
    winding keeps its first point, so canonical text reads back unchanged.
  - *`fromName`.* A known name of another kind (a "feeder" with a polygon)
    also gives the kind's "other" type, so a feature's type always matches
    its geometry and reading never throws. With no readable shape, S03-7
    can use `MapFeatureType.values.asNameMap()` for the type.
  - *`featurePracticeAdvice`.* `activityLabel` is optional and defaults to
    the activity's label; with no activity it returns null, since the field
    check's "A practice needs an activity" covers that case.
  - *`centroid`* is the area-weighted centroid of the whole area, holes
    taken off; S03-14 picks the largest part itself (as an
    `AreaGeometry` of that part).
  - *Speed.* `validateArea` on a 2,000-point ring takes about 11 ms on this
    host.
- **Tests.** `app/test/core/domain/map/`: `geo_point_test.dart`,
  `geojson_test.dart`, `geometry_test.dart`, `map_feature_test.dart`,
  `map_filter_test.dart`, `logged_site_test.dart`; 134 tests, all named
  `S03-6 ACn: …`.
- **How to verify.** From `app/`: `flutter analyze` (no issues);
  `flutter test test/core/domain/map` (134 pass); `flutter test`: 2,541
  passed, 8 skipped in UTC; `TZ=America/Chicago flutter test`: 2,546
  passed, 3 skipped.
- No package added; no other story's files touched.

**QA (2026-12-01, round 9a)**

- **Done** at `4d6580c`: all 16 criteria pass. D03-110 (minor,
  non-blocking) is open. Details are in `docs/qa/sprint-03-report.md`,
  "Round 9a".
- With QA's tests: `flutter analyze` no issues; `flutter test` 3,261
  passed, 19 skipped in UTC and 3,270 passed, 10 skipped in
  `TZ=America/Chicago`, none failed (8 skips are this round's defects).
- **Wire format (D15, D16).** QA's 300 random areas with parts and holes,
  written from either winding, are canonical (no spaces or exponents, at
  most 6 decimals, closed rings, outer rings counter-clockwise, holes
  clockwise) and text-stable through a read; 100 non-canonical inputs are
  canonical after one write. `readGeometry` gave a reason and never threw
  for 31 hostile inputs, including arrays nested 5,000 (and, in a scratch
  run, 1,000,000) deep. 2,000 points pass and 2,001 don't.
- **Measurements.** QA's own pyproj 3.8.0 and GeographicLib 2.1 run
  agrees with every AC5 and AC16 value (264.284438 acres for AC5's
  rectangle), and with an irregular area (−0.0015%), a drawn circle and a
  diagonal line.
- **D03-110 (minor, non-blocking): `circleToPolygon` throws past 180° or
  a pole.** A circle at (30, 179.9995) with a 96 m radius throws
  `ArgumentError` (longitude 180.00006) instead of returning a result or
  a message. Every other rule returns normally near 180° and the poles.
  It can't happen in Texas and the notes exempt such shapes, but S03-11
  will call it from a tap anywhere on the map. Fix idea: return an error
  result when a point falls out of range.
- **The developer's choices** (observations 140 to 145): the bow-tie
  order and the 1 cm touch tolerance, agreed; `fromName` giving the
  kind's "other" type, agreed, but S03-10 shouldn't write that type back
  over the stored one (D16). The point limit in `areaProblem`: QA would
  leave it out, so a shape a later version allows (M4 says the limit can
  rise with no migration) is still measured on an older phone. And
  holes and parts aren't checked against each other: a hole outside its
  ring gives a negative acreage shown as "<0.1 acres", which only an
  import can make (before MAP-7).

**D03-110 fixed (developer, 2026-12-01).** Status stays Done.
`circleToPolygon` now returns `ShapeToolResult.error(circleOutOfRangeMessage)`
("The circle can't reach past 180° longitude or a pole. Draw a smaller
circle.") when any of its points would fall outside the latitude or
longitude ranges, instead of throwing (`geometry.dart`: `_Plane.tryUnproject`).
QA's test runs unskipped; the new `geometry_test.dart` test "D03-110: …"
failed before the fix. Circles inside the ranges are unchanged.

**QA (2026-12-01, round 10b)**

- **D03-110 closed**; status stays Done. QA's
  `test/core/domain/map/circle_range_round10b_qa_test.dart` (6): circles
  crossing +180° and −180°, centred on 180°, with the edge tapped across
  180°, crossing or centred on either pole, and at 89.9999°N all give the
  out-of-range message; circles just inside 180° and the poles give 64
  points in range that the other rules read without throwing; under 1 m
  keeps its own message; 20,000 random circles over the globe never
  throw; the rectangle tool at the range ends never throws. Details:
  `docs/qa/sprint-03-report.md`, round 10b.

---

### S03-7 Schema v3: map features, entry locations, the property boundary and photos

Status: Done
Traces: MAP-2, MAP-4, MAP-5 (an entry points to one or more features, through `entry_features`, O9), MAP-6 and PLN-1 (the boundary, which may have several parts), MAP-9 (filters remembered per property), NFR-4; map design M1, M2, M4, M5 and M10, D15 to D17 and D19, O10 and O11; PHO-1 to PHO-4, PHO-6 and PHO-10 (the `photos` table, with the queued-for-upload state and each photo's origin), LOG-2 and PHO-5 (documents on an entry: `documents.log_entry_id` becomes a foreign key), LOG-14 (where each entry was logged); F1, F3, F7, F8, D9, D12 (foundations review); O15 (D9's safety extras deferred to v1.0); SYN-3 and SYN-6 (prepared: a device and an order on every change); PLN-1, RPT-9 and O16 (property and owner details for TPWD's forms, with the owner's addition of 2026-11-30: a physical address and a map point; AC18 to AC20), D5, D6, D7, D14, D15; O17 (each appraisal account number names its county; AC21 to AC23), D1, D8, D9

Plumbing story. One migration moves the database from version 2 to 3. It also
carries the tables the photo stories need (S03-14 to S03-18), so the schema
changes once this sprint. Their repositories come with those stories.

**Changed on 2026-11-30 by the foundations review** (section 9; F1, F3, F7,
F8; D9, D12), before it was built. It is built after the foundation batch
(S03-21 to S03-26):

- `changes` gains `device_id`, `seq` and `property_id` (F1, AC11);
- `photos` keeps only what is true on every phone. Its per-phone columns
  (`upload_state`, `gallery_copy`, `original_path`, `display_path` and
  `display_size_bytes`) move to a new local table, `file_states` (F3, AC9,
  AC12);
- `documents` gets `content_hash` instead of `gallery_copy` (F3, F7, AC1,
  AC13);
- `log_entries`' two dates get a format CHECK (F8, AC10);
- ~~the database is copied before the upgrade, a database that can't be
  opened gets one screen, and the interruption tests run for 2→3 and 1→3
  (F8, AC14 to AC16).~~ Withdrawn later the same day by O15; see below.

**Changed again on 2026-11-30 by the map design** (`docs/design/map.md`,
sections 3.1 and 6; D15 to D17, D19; O9 to O11), before it was built:

- a new shared table `entry_features` links entries and features, one row per
  link, so an entry can name several features (M1, D19, O9).
  `log_entries.map_feature_id` is **not** added (AC1, AC5, AC8);
- `map_features.type` is plain text with no list CHECK (M2, D17), and
  `activity` is nullable, since a gate, a road or a fence may have none (O10).
  A `practice_key` needs an activity (AC3);
- the repositories write D15's canonical text and read tolerantly: a row with
  an unknown type or an unreadable shape is still returned, and never
  rewritten (D16, AC4);
- `setBoundary` takes an area of one or more parts (M5, O11, AC6);
- history is on for shapes, the boundary and links (M10, AC17).

**Changed again on 2026-11-30 by the owner's decision O15**, before it was
built. Before v1.0 an upgrade only has to carry the previous release's
database (v0.2.0, schema 2), with `make-migrations` and its generated schema
tests:

- AC14 (the `VACUUM INTO` copy before the upgrade), AC15 (the start-up gate)
  and AC16 (the interruption tests for 2→3 and 1→3) are **removed**. Their
  numbers stay, marked "Removed", so AC17 keeps its number. They move to the
  "Ready for v1.0" item (section 3.1);
- AC2 keeps the 2→3 upgrade with data and drops the 1→3 upgrade with data.
  The generated schema tests still check every version pair's schema;
- unchanged: the steps derive the ids of rows they create (D1, D9), one
  transaction with the foreign key check, the date-format CHECKs (AC10, D8),
  and every new table and column.

**Changed again on 2026-11-30 by the owner's decision O16** (property and
owner details for TPWD's forms), with the owner's addition of the same day (a
physical address and a map point on each property), before it was built:

- `properties` gains `location_description`, `legal_description`,
  `additional_counties`, `high_fence`, `high_fence_note`, a physical address
  (`address_street`, `address_city`, `address_state`, `address_zip`) and
  `map_point` (AC18);
- owners become rows of a new shared table, `property_owners`, each with a
  mailing address and a phone (AC18). The step makes one row per name in
  `properties.owners` (AC19). `properties.owners` stays, and S03-29 makes it
  derived: the owners' names in order (D6, D7). Why rows, and why one map
  point column, are in the notes ("Owners: rows of their own" and "The map
  point");
- the registry gets the new table and columns (AC20).
S03-29 builds the repository, the rules and the screens.

**Changed again on 2026-11-30 by the owner's decision O17** (Q108: each
appraisal account number names its county, from schema v3), before it was
built:

- account numbers become rows of a new shared table, `appraisal_accounts`,
  each with its number and its county's FIPS code (AC21);
- the step makes one row per number in `properties.account_numbers`, in the
  property's county (AC22). `properties.account_numbers` stays, and S03-29
  makes it derived: the accounts' numbers in order (D6, D7). Why rows, and
  not a new column, is in the notes ("Account numbers per county");
- the registry gets the new table (AC23).
Report settings and reminders stay with the majority county (O17), so
nothing else in the schema changes.

**Acceptance criteria**

1. Given a new in-memory database, then `schemaVersion` is 3 and:
   - a table `map_features` exists with the common columns plus `property_id`,
     `type`, `geometry`, `name`, `notes`, `activity` and `practice_key`;
   - a table `entry_features` exists with the common columns plus
     `property_id`, `log_entry_id` and `map_feature_id` (added on 2026-11-30,
     M1);
   - `log_entries` has `logged_latitude`, `logged_longitude` and
     `logged_accuracy_m`, and no `map_feature_id` (changed on 2026-11-30);
   - `properties` has `boundary`;
   - a table `photos` exists with the common columns plus the columns in the
     notes, and none of `upload_state`, `gallery_copy`, `original_path`,
     `display_path` and `display_size_bytes`;
   - a local table `file_states` exists with the columns in the notes;
   - `changes` has `device_id`, `seq` and `property_id`;
   - `documents.log_entry_id` is a foreign key to `log_entries`, and
     `documents` has `content_hash` and no `gallery_copy`.
   (Changed on 2026-11-30.) [unit]
2. Given a version 2 database built from the committed v2 schema dump, holding
   a property, an active plan with two plan files, entries, entry changes, a
   reminder and settings, when version 3 code opens it, then every row and
   value is unchanged (the rebuilt `documents` and `log_entries` tables
   included), the new columns are null (old `changes` rows have no device,
   `seq` or property), `photos`, `file_states`, `map_features` and
   `entry_features` are empty, and drift's
   schema verifier finds the migrated schema equal to a new version 3 schema.
   Given the tests `make-migrations` generates, then each version pair's
   schema check passes (1→2, 1→3 and 2→3), and the existing 1→2 tests keep
   passing (change one only where it assumed version 2 is the latest, and say
   so in the handoff). (Changed on 2026-11-30 by O15: the 1→3 upgrade of S02-5
   AC2's version 1 file with data is no longer required; only the previous
   release's database, version 2, is upgraded with data.) [unit]
3. Given a `map_features` row with an `activity` outside the 7, an empty or
   spaces-only `name` or `type`, a `practice_key` with no activity, or a
   `geometry` that isn't JSON, then writing it fails. A row with a `type` the
   app doesn't know, or with no activity, is stored. (Replaced on 2026-11-30,
   M2, D17, O10.) [unit]
4. Given `MapFeatureRepository`, then:
   - `add`, `update` and `softDelete` stamp the common columns;
   - `add` and `update` write the canonical text (S03-6 AC2), and throw an
     `ArgumentError` before writing when the geometry can't be read (S03-6
     AC2), its kind doesn't match the type (S03-6 AC8), or a line or area
     fails S03-6 AC3 or AC4. `update` also throws when the kind would change;
   - `watchForProperty(propertyId)` returns the property's features that
     aren't deleted, oldest `createdAt` first;
   - `getFeature(id)` also returns a deleted feature, with its `deletedAt`, so
     an entry can still name it (S03-10);
   - given rows written by SQL with an unknown type, a `GeometryCollection`,
     or text that isn't GeoJSON, then `watchForProperty` still returns every
     row: the first as the "other" type of its kind, the others with no shape
     and a reason (D16). Updating another field of such a row leaves its
     `geometry` text as it was. (Added on 2026-11-30.) [unit]
5. Given `EntryFeatureRepository.setFeatures(entryId, featureIds)`, then the
   entry's live links are exactly those features: missing ones are added, or
   restored by clearing `deleted_at` on the same row, and others are
   soft-deleted. Each link's id is the UUID v5 of the entry id and the feature
   id (D1, D19), so linking, unlinking and linking again uses one row. (With
   S03-25's helper, table name first: `derivedId(['entry_features', entryId,
   featureId])`; clarified on 2026-11-30.) A
   feature of another property throws an `ArgumentError` before anything is
   written. A deleted feature is linked like a live one, whether or not it was
   linked already, and screens show it with " (deleted)" (section 1, S03-10
   AC8 and AC9). (O18, 2026-11-30: a deleted feature that wasn't already
   linked was refused; a link to something removed is shown, not refused.
   Confirmed by the owner's answer to Q110 on 2026-11-30.)
   Each link, unlink and relink leaves a
   `changes` row for the link's `row_id` (history on, AC17), and the entry's
   `updated_at` doesn't change. An empty list unlinks everything. `setFeatures`
   runs inside the caller's transaction when there is one, so the entry form
   saves the entry and its links together (S03-10 AC8). (Replaced on
   2026-11-30: was `LogEntryRepository.update` changing `mapFeatureId`; M1,
   O9.) [unit]
6. Given `PropertyRepository.setBoundary(propertyId, area)`, then the boundary
   is stored as a GeoJSON `Polygon` (one part) or `MultiPolygon` (several), in
   the canonical text, and reads back as the same area, and `updatedAt` is
   stamped. An area with a part that fails S03-6 AC4 throws an
   `ArgumentError`. `clearBoundary` sets it to null. A stored boundary that
   can't be read gives no boundary and a reason, without throwing (D16).
   (Changed on 2026-11-30: an area with parts, M5, O11.) [unit]
7. Given `MapFilterStore`, then a filter saved for a property reads back for
   that property only, and a missing or invalid value gives the default filter.
   [unit]
8. Given `watchEntryYearsByFeature(propertyId)`, then it reads through
   `entry_features` and returns, for each feature, the years of the entries
   linked to it (by start date), leaving out deleted links and deleted
   entries. An entry linked to two features gives its year to both. It updates
   when an entry is added, its date or its links change, or it is deleted.
   (Changed on 2026-11-30, M1.) [unit]
9. Given a `photos` row, then writing it fails when:
   - both or neither of `log_entry_id` and `map_feature_id` are set;
   - `position` is 0, `orientation` is 0 or 9, or `size_bytes` is 0;
   - `mime_type` is `image/gif` or `origin` is `scanner`;
   - only one of `latitude` and `longitude` is set, or the latitude is 90.5 or
     the longitude −180.5;
   - `location_source` is set without coordinates or left out with them, or
     `location_accuracy_m` is set when the source is `exif`;
   - only one of `taken_at` and `taken_at_source` is set;
   - `content_hash` isn't 64 characters;
   - `origin` is missing.
   A `documents` row whose `log_entry_id` names no entry, or whose
   `content_hash` is set but isn't 64 characters, fails; one with no
   `content_hash` passes. (Changed on 2026-11-30: the cases for
   `upload_state`, `gallery_copy` and the display copy moved to AC12.) [unit]
10. Given a `log_entries` row, then writing it fails when only one of
    `logged_latitude` and `logged_longitude` is set, the latitude is 90.5 or the
    longitude −180.5, or `logged_accuracy_m` is negative or set without
    coordinates. An entry with all three null, or all three set, passes. Its
    `start_date` and `end_date` must each match
    `GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'`: `2026-07-15` passes,
    and `2026-7-15`, `2026-07-15T00:00` and an empty string fail, written as
    raw SQL. (Date CHECK added on 2026-11-30, F8.) [unit]

Added on 2026-11-30 (foundations review)

11. Given a change recorded after the upgrade, then its `changes` row has
    `device_id` (S03-22's device id), `property_id` (the changed row's
    property, found through S03-21's registry) and `seq`: a counter per phone,
    kept in `local_settings`, read and raised in the same transaction, so it
    only goes up and never repeats. Two changes in the same millisecond get
    consecutive numbers, and `changesFor` returns them in the order they were
    made: by `created_at`, then `seq` where set, then id. An index on
    (`device_id`, `seq`) exists. Old rows keep nulls. [unit]
12. Given a `file_states` row, then:
    - it is local to the phone in S03-21's registry, and never written through
      the shared write path's sink;
    - a second row for the same `file_id` fails (`file_id` is UNIQUE, which is
      allowed because the table is local);
    - `kind` outside (`photo`, `document`), `upload_state` `sent`,
      `gallery_copy` `maybe`, a `display_size_bytes` without `has_display`, or
      `has_display` without a `display_size_bytes` above 0, fails;
    - a row written without `upload_state` has none (null), since a phone that
      doesn't hold the original has nothing to upload.
    [unit]
13. Given a plan file or document saved after the upgrade, then its
    `content_hash` is the file's SHA-256 in lowercase hex. Given documents
    saved before it, then a pass that runs after the database opens, not in
    the migration, fills each live document's missing hash from its file,
    skips a missing file without stopping, and never delays the first screen.
    [unit]
14. **Removed on 2026-11-30 (O15). Don't build.** Was: copy the database with
    `VACUUM INTO` to `wildlife_plan_tracker.v2.bak` before the upgrade.
    Deferred to "Ready for v1.0" (section 3.1, item 1).
15. **Removed on 2026-11-30 (O15). Don't build.** Was: a start-up gate, one
    screen shown when the database fails to open, with "Share database file".
    The app keeps opening the database as it does today. Deferred to "Ready
    for v1.0" (section 3.1, item 2, which keeps the screen's texts).
16. **Removed on 2026-11-30 (O15). Don't build.** Was: QA's
    stop-at-every-statement and crash-copy checks turned into a helper and
    run for 2→3 and 1→3. The existing 1→2 checks
    (`test/drift/app_database/migration_recheck_qa_test.dart`) stay and keep
    passing, as AC2 says; they aren't extended. Deferred to "Ready for v1.0" (section 3.1, item 3).
17. Given S03-21's registry, then it has `map_features`, `entry_features` and
    `photos` as shared tables with their own `property_id`, `file_states` as
    local, and `logged_latitude`, `logged_longitude`, `logged_accuracy_m` and
    `origin` as set once. AC1 of S03-21 fails without them. Added on
    2026-11-30 (M10):
    - merge fields and groups: `map_features.geometry` is one field;
      `activity` with `practice_key` is one group (D8); `type`, `name` and
      `notes` each stand alone; `properties.boundary` is one field; the three
      `logged_…` columns are one set-once group;
    - set once: `map_features.property_id`, and `entry_features`'
      `property_id`, `log_entry_id` and `map_feature_id`, so only
      `deleted_at` changes on a link;
    - history on for `map_features.geometry`, `properties.boundary` and
      `entry_features`, so an update that changes a shape or the boundary
      writes one `changes` row with the earlier text, and one that changes
      only a feature's name writes none. One save of a drawing is one change.
    [unit]

Added on 2026-11-30 (O16)

18. Given a new in-memory database, then:
    - `properties` has `location_description`, `legal_description`,
      `high_fence`, `high_fence_note`, `address_street`, `address_city`,
      `address_state`, `address_zip` and `map_point`, all nullable, and
      `additional_counties`, NOT NULL with the default `[]`;
    - a table `property_owners` exists with the common columns plus
      `property_id`, `position`, `name`, `mailing_street`, `mailing_city`,
      `mailing_state`, `mailing_zip` and `phone`, and an index on
      `property_id`;
    - writing fails when `high_fence` is outside (`yes`, `no`, `partial`), or
      a `property_owners` row has an empty or spaces-only `name`, a
      `position` of 0, or a `property_id` that names no property;
    - writing succeeds for a property with `high_fence_note` and no
      `high_fence`, and for an owner with `mailing_state` "ZZ" and
      `mailing_zip` "1": formats are the forms' and repositories' rules, not
      CHECKs (D8).
    [unit]
19. Given AC2's version 2 database with a property whose `owners` is
    `["Jane Doe", "John Doe"]`, one whose `owners` is `[]`, and one whose
    `owners` is `["", "Ann Lee"]`, when version 3 code opens it, then:
    - the first property has two `property_owners` rows, at positions 1 and 2,
      named "Jane Doe" and "John Doe", with no address or phone. Each id is
      the UUID v5 of the property id and the position (S03-25's helper, table
      name first: `derivedId(['property_owners', propertyId, '1'])`, the
      position in decimal; clarified on 2026-11-30), so
      it is the same on every phone. Their `created_at` and `created_by` are
      the property's, and their `updated_at` and `updated_by` are the
      property's too;
    - the second property has none; the third has one, "Ann Lee", at
      position 1 (a blank name is skipped);
    - every property's `owners` is unchanged, `additional_counties` is `[]`,
      and the other new columns are null;
    - an `owners` value written by SQL that isn't a JSON list of strings gives
      no rows for that property, and the upgrade still succeeds.
    (Added to AC2's upgrade test; the generated schema checks cover the new
    table and columns.) [unit]
20. Given S03-21's registry, then:
    - `property_owners` is a shared table with its own `property_id` (set
      once, D14), history off, and these merge fields: `mailing_street`,
      `mailing_city`, `mailing_state` and `mailing_zip` are one group, so two
      phones can't mix two addresses; `name`, `phone` and `position` each
      stand alone;
    - on `properties`: `address_street`, `address_city`, `address_state` and
      `address_zip` are one group; `high_fence` and `high_fence_note` are one
      group; `location_description`, `legal_description`,
      `additional_counties` and `map_point` each stand alone; all are shared,
      with history off;
    - AC7's committed list of wire names (S03-21) has the new table, its
      columns, the new property columns and the values `yes`, `no` and
      `partial`.
    S03-21 AC1 fails without them. `properties.owners` stays shared here;
    S03-29 AC6 makes it derived, together with the code that writes it.
    [unit]

Added on 2026-11-30 (O17)

21. Given a new in-memory database, then:
    - a table `appraisal_accounts` exists with the common columns plus
      `property_id`, `position`, `account_number` and `county_fips`, and an
      index on `property_id`;
    - writing fails when `account_number` is empty or spaces only,
      `position` is 0, `property_id` names no property, or `county_fips` is
      set and isn't `48` and 3 digits ("4829", "12345" and "48ABC" fail);
    - writing succeeds with `county_fips` null, with "48999" (a code the
      county directory doesn't have), with `account_number` "R#1" or 31
      characters long, and for two rows of one property with the same number
      and county: the format, length and repeat rules are the form's and the
      repository's, not CHECKs (D8). Whether the county is one of the
      property's counties is S03-29's advice, never a refusal (O18,
      2026-11-30; it was listed here as a rule).
    [unit]
22. Given AC2's version 2 database with these properties, when version 3
    code opens it, then:
    - one with `county_fips` "48299" and `account_numbers`
      `["R12345", "0012-0004-0010-00"]` has two `appraisal_accounts` rows, at
      positions 1 and 2, with those numbers as stored and `county_fips`
      "48299". Each id is `derivedId(['appraisal_accounts', propertyId,
      '<position>'])` (S03-25's helper, table name first, the position in
      decimal), so it is the same on every phone. Their `created_at`,
      `created_by`, `updated_at` and `updated_by` are the property's, as for
      AC19's owners;
    - one with no `county_fips` (Sprint 1's free-text county, or none) and
      `["R1"]` has one row with `county_fips` null;
    - one with `[]` has none; one with `["", "  ", "R9"]` has one, "R9", at
      position 1 (blank numbers are skipped);
    - an `account_numbers` value written by SQL that isn't a JSON list of
      strings gives no rows for that property, and the upgrade still
      succeeds;
    - every property's `account_numbers` is unchanged.
    (Added to AC2's upgrade test, beside AC19's owners; the generated schema
    checks cover the new table.) [unit]
23. Given S03-21's registry, then:
    - `appraisal_accounts` is a shared table with its own `property_id` (set
      once, D14), history off, and these merge fields: `account_number` and
      `county_fips` are one group, since an account is a number in one
      county's district and two phones mustn't pair one's number with the
      other's county; `position` stands alone;
    - AC7's committed list of wire names (S03-21) has the new table and its
      columns.
    S03-21 AC1 fails without them. `properties.account_numbers` stays shared
    here; S03-29 AC24 makes it derived, together with the code that writes
    it. [unit]

**Notes for the developer**

- Use S02-5's `make-migrations` workflow: dump, change the tables, set
  `schemaVersion` to 3, dump again, and implement `stepByStep(from2To3: ...)`.
  Commit the dumps and generated files.
- `map_features` columns (changed on 2026-11-30, M2, M10, D17):
  - `property_id` TEXT NOT NULL, FK to `properties`;
  - `type` TEXT NOT NULL, CHECK `length(trim(type)) > 0` and **no list
    CHECK**, as plain text in Drift (not `textEnum`), so a type added later
    isn't refused by this version (D17). The mapper reads an unknown name as
    its kind's "other" type (S03-6 AC8);
  - `geometry` TEXT NOT NULL, GeoJSON in D15's written form, as plain text in
    Drift with no type converter, so one unreadable row can't break the list
    (D16, F8). Add a `json_valid(geometry)` CHECK if the SQLite builds on the
    host and on Android both have JSON support; otherwise rely on the
    repository and say so in the handoff. No size CHECK (`maxShapePoints` is
    the form's and repository's rule);
  - `name` TEXT NOT NULL, CHECK `length(trim(name)) > 0`;
  - `notes` TEXT, nullable;
  - `activity` TEXT, nullable, CHECK IN the 7 activities or NULL (O10; the 7
    are fixed, so this list keeps its CHECK, D17);
  - `practice_key` TEXT, nullable (Q54), with CHECK
    `(practice_key IS NULL OR activity IS NOT NULL)`, which makes the two one
    merge group (D8);
  - an index on `property_id`.
  - No `kind` column: the geometry says it, and it never changes (D15).
- `entry_features` (new on 2026-11-30, a shared table; M1, D19): the common
  columns, `property_id` TEXT NOT NULL (FK to `properties`, D14),
  `log_entry_id` TEXT NOT NULL (FK to `log_entries`) and `map_feature_id` TEXT
  NOT NULL (FK to `map_features`); indexes on `log_entry_id` and
  `map_feature_id`; **no UNIQUE** (D8): the UUID v5 id (S03-25's helper, from
  the entry id then the feature id) makes a second row for the same pair
  impossible from this app. That both rows belong to the link's property is
  the repository's rule, since a CHECK can't look at other tables.
- **Don't add `log_entries.map_feature_id`** (changed on 2026-11-30). Under D6
  a column, once synced, can never be removed, and an entry often names
  several feeders or nest boxes (M1, O9).
- `properties.boundary`: TEXT, nullable, a GeoJSON `Polygon` or, with several
  parts, a `MultiPolygon` (M5). One merge field; deleting the boundary sets it
  to null.
- `log_entries.logged_latitude`, `logged_longitude` and `logged_accuracy_m`
  (REAL, nullable): the phone's position when the entry was first saved
  (S03-19, LOG-14). They are set all together or not at all, with the same
  range CHECKs as `photos`, and an accuracy of 0 or more. When the entry was
  logged is its `created_at` (Q74), so no column is added for it. Migrated
  entries have none. The position is stored as the phone reports it (WGS84),
  never rounded and never converted (map design, section 6; S03-19).
- History (replaced on 2026-11-30, M10): in the registry (S03-21), history is
  on for `map_features.geometry`, `properties.boundary` and `entry_features`,
  and off for a feature's other columns, `photos` and `documents`. A shape
  takes minutes to draw and one slip in "Edit shape" replaces it, so the
  earlier text is kept (at most about 46 KB per save), which also makes
  "put the earlier shape back" possible later (section 3). This makes S03-21's
  history setting per column for these two tables; a table-wide setting stays
  the default for the others. The repository is called once per Save, so one
  save of a drawing is one change, never one per drag.
- Deleting a feature leaves its `entry_features` links as they are, so an
  entry still shows "Feeder 4 (deleted)" (Q57), and a restore later brings
  everything back. Its photos get the same `deleted_at` (D3, S03-17 AC5).
- `MapFilterStore` keeps filters in `local_settings` under
  `map.filters.<propertyId>`. They are device-local and never synced, so each
  person's phone keeps its own view.
- `photos` columns (S03-14 to S03-17), after the common ones:
  - `property_id` TEXT NOT NULL, FK to `properties`;
  - `log_entry_id` (FK to `log_entries`) and `map_feature_id` (FK to
    `map_features`), TEXT, nullable, with a CHECK that exactly one is set. A
    photo belongs to one thing, so this stays a column, unlike an entry's
    features (M1). Census surveys and harvest records add their own columns
    when they come (out of scope);
  - `position` INTEGER NOT NULL, CHECK ≥ 1: the photo's place among its entry's
    or feature's photos. No UNIQUE, as in `plan_documents`; the repository
    keeps 1 to n;
  - `origin` TEXT NOT NULL, CHECK IN (`camera`, `gallery`): whether the photo
    was taken with the app's camera or imported from the gallery (PHO-10). It
    is set once, when the photo is added, and never changes;
  - `file_name` TEXT NOT NULL: the name the picker gave;
  - `mime_type` TEXT NOT NULL, CHECK IN (`image/jpeg`, `image/png`,
    `image/heic`, `image/heif`);
  - `size_bytes` INTEGER NOT NULL, CHECK > 0: the original's size, unmodified
    (PHO-3). No path is stored: `FileStore` builds it from the kind, property
    id, row id and extension (S03-23, D12);
  - `width` and `height` INTEGER, nullable: the original's pixels as stored,
    before orientation;
  - `orientation` INTEGER NOT NULL DEFAULT 1, CHECK BETWEEN 1 AND 8 (EXIF);
  - whether this phone has the 2,048-px display copy, and its size, are in
    `file_states` (below), not here;
  - `content_hash` TEXT NOT NULL, CHECK `length(content_hash) = 64`: the
    original's SHA-256 in lowercase hex. If `crypto` can't be added (Q65),
    make it nullable and say so in the handoff;
  - `taken_at` (UTC timestamp) and `taken_at_source` (CHECK IN `exif`,
    `device`), nullable, both or neither;
  - `latitude` and `longitude` REAL, nullable, both or neither, CHECK BETWEEN
    −90 AND 90 and −180 AND 180; `location_source` (CHECK IN `exif`,
    `device`), set exactly when they are; `location_accuracy_m` REAL,
    nullable, only with `device`;
  - `caption` TEXT, nullable;
  - `include_in_report` BOOLEAN NOT NULL. Its default depends on what the photo
    is on (Q68), so the repository always sets it;
  - `drive_file_id` TEXT, nullable: the same for every account that can see
    the file, so it belongs in the shared row. Nothing sets it this sprint;
  - indexes on (`log_entry_id`, `position`), (`map_feature_id`, `position`)
    and `property_id`.
  - (Removed on 2026-11-30, F3: `upload_state`, `gallery_copy`,
    `original_path`, `display_path` and `display_size_bytes`. Each describes
    one phone, so after sync it would be wrong on every other phone.)
- `file_states` (new, local like `local_settings`, never synced; F3): one row
  per file this phone holds something of. No row means this phone has nothing
  for that file yet.
  - the common columns, as `local_settings` has them;
  - `file_id` TEXT NOT NULL UNIQUE: the photo's or document's id. No foreign
    key, since it can name either table;
  - `kind` TEXT NOT NULL, CHECK IN (`photo`, `document`);
  - `has_original` and `has_display` BOOLEAN NOT NULL DEFAULT false;
  - `display_size_bytes` INTEGER, set (and > 0) exactly when `has_display`;
  - `upload_state` TEXT, nullable, CHECK IN (`queued`, `uploaded`). Only
    `queued` is used this sprint (PHO-6); the sync sprint may add states;
  - `gallery_copy` TEXT, nullable, CHECK IN (`saved`, `failed`): whether a
    photo taken with the app's camera, or a camera receipt photo, was also
    saved to this phone's gallery (S03-15 AC15, S03-18 AC2, Q69, Q73). That it
    is set for camera photos and null for gallery ones is the photo
    repository's rule, since a CHECK can't look at `photos.origin`.
- A photo stores a location only when it has its own: from EXIF, or the phone's
  GPS when taken in the app. The fallback to the entry's or feature's location
  is worked out when shown (S03-14 AC11, Q67), so it follows the feature.
- `documents.log_entry_id` becomes a foreign key to `log_entries` (S03-18).
  Sprint 1 left it plain because of a cycle through
  `plan_versions.source_document_id`, which S02-5 dropped. Rebuild the table
  with `TableMigration`; its rows don't change. The rebuild also adds
  `content_hash` (TEXT, nullable, CHECK `length(content_hash) = 64` when set),
  filled as AC13 says (F7). (Changed on 2026-11-30: it no longer adds
  `gallery_copy`, which is in `file_states`.) `documents.local_path` stays, is
  still written, and is marked derived in the registry; nothing reads it
  (S03-23).
- Photo and document edits aren't written to `changes`, like a feature's
  name, notes, type and activity (Q71). The common columns record who and
  when.
- `changes` (F1): `device_id` TEXT, `seq` INTEGER and `property_id` TEXT, all
  nullable for old rows; new rows always set them. The counter's key is
  `changes.seq` in `local_settings`. `log_entries` is rebuilt for its new
  columns anyway, so the date CHECKs (AC10) come with that rebuild;
  `plan_versions`' dates get the same when that table is next rebuilt.
- Migration rules (D9, as O15 leaves them): one transaction with the foreign
  key check, as S02-5's `_upgrade` does; steps use only the versioned schema
  objects and SQL; a step that creates rows derives their ids from the rows it
  reads (UUID v5, S03-25's helper), and never does file or network work. Slow
  backfills such as AC13's run after the database opens. These stay because
  they cost little now and are what lets v1.0 upgrade every earlier v1.x
  database the same way on every phone.
- (Removed on 2026-11-30 by O15: the notes on AC14's copy and AC15's start-up
  gate. Don't add a pre-upgrade copy or open the database before the first
  screen in this story. S03-22's backup rules still leave out a `.v2.bak`;
  nothing needs to change there, since the file simply won't exist.)
- AC13's backfill stays: it isn't upgrade safety, it gives documents saved in
  v0.2.0 the content hash that D12 makes part of a file's identity.
- `crypto` (publisher `dart.dev`) is added here for AC13 if S03-26 hasn't
  already added it.

Added on 2026-11-30 (O16, AC18 to AC20):

- **Owners: rows of their own (`property_owners`), not a column.** Today
  `properties.owners` is a JSON list of names (S01-6), and each owner now
  needs a mailing address and a phone. Three designs were weighed:
  1. *Turn `owners` into a list of records.* Refused by D6: a shared column
     is never given a new meaning, and a phone on an older version would
     read records as names.
  2. *A second JSON column of addresses beside `owners`.* The smallest
     schema, but two lists that must stay in step by position. They would
     merge as one group (D8), so two phones editing two different owners
     lose one edit (SYN-4 keeps the later), and a record inside JSON can't be
     checked or merged field by field.
  3. *Rows* (chosen). One table with its own `property_id` (D14), one
     registry entry (D5), and only new names (D6). Each owner merges field by
     field; an address merges as one group. It is what the map design chose
     for an entry's features (M1, D19) for the same reason. The cost is one
     table, one repository method and a save of the property and its owners
     in one transaction (S03-29).
  `properties.owners` is kept, not dropped or renamed (D6). S03-29 makes it
  derived (D7): the live owners' names in order, rewritten by one function
  after every owner write, and after a restore or a merge. So the three
  screens that read owners' names (PLN-13's "Prepared by" on the property
  step, Review and the Plan screen) and the backup stay as they are, and the
  names stay readable in a copy of the data.
- `property_owners` columns, after the common ones: `property_id` TEXT NOT
  NULL (FK to `properties`); `position` INTEGER NOT NULL, CHECK ≥ 1, with no
  UNIQUE (D8; the repository keeps 1 to n, and a reader orders by `position`,
  then `created_at`, then id, so two phones' additions both show); `name`
  TEXT NOT NULL, CHECK `length(trim(name)) > 0`; `mailing_street`,
  `mailing_city`, `mailing_state`, `mailing_zip` and `phone`, TEXT, nullable,
  with no format CHECKs (D8: the state and ZIP rules are validations, S03-29,
  and a format rule may be relaxed later without a table rebuild). New owner
  rows made by the app get UUID v4 ids (D1: an owner isn't fully named by
  other ids); only the step's rows are derived.
- `properties` columns: `location_description`, `legal_description` and
  `high_fence_note` TEXT; `high_fence` TEXT, CHECK IN (`yes`, `no`,
  `partial`) or NULL (a list that can't grow keeps its CHECK, D17), stored by
  name with `textEnum<HighFence>`; `additional_counties` TEXT NOT NULL DEFAULT
  `'[]'`, a JSON list of county FIPS codes such as `["48053"]` (the county
  directory's permanent keys, D13), with no CHECK on the list (as
  `account_numbers`); `address_street`, `address_city`, `address_state` and
  `address_zip` TEXT; `map_point` TEXT, below. Add them with `addColumn`, or
  rebuild the table with `TableMigration` if a column's CHECK needs it; either
  way every existing value is unchanged (AC2).
- **The map point: one column, for the point the user places; the point from
  the boundary is worked out when shown, not stored.** The owner asked for a
  point on each property for a future overview map, taken from the boundary
  when there is one, and placed by the user otherwise.
  - One column for both can't be right: the registry marks a column, not a
    value, as shared or derived. A point worked out from the boundary would
    overwrite the user's point (lost for good if the boundary is later
    deleted), or be merged as a user's edit.
  - Two columns, one shared and one derived, would work, but the derived one
    must be rerun after every boundary write, restore and merge to stay right
    (D7), for a value that takes milliseconds to work out from the boundary.
    D18 already settles the same case for areas and lengths: worked out when
    shown, never stored.
  - So `map_point` holds only the placed point, and is shared. S03-29's
    `propertyMapPoint` gives a point inside the boundary when there is a
    readable one, and the placed point otherwise. The placed point is kept
    while a boundary exists, so deleting the boundary brings it back.
    `setBoundary` and `clearBoundary` never touch it.
  - It is a GeoJSON `Point` in D15's written form (WGS84, longitude first, 6
    decimal places), like a feature's point, so S03-6's writer and tolerant
    reader serve it, it merges as one field, and it reads the same in a copy
    of the data. Add a `json_valid(map_point)` CHECK on the same terms as
    `map_features.geometry`.
- No form fills these columns yet; S03-29 does. The step writes nothing to the
  new property columns. A v0.2.0 backup restored by S03-26 goes through the
  same step, so it gets owner rows too.

Added on 2026-11-30 (O17, AC21 to AC23):

- **Account numbers per county: rows of their own (`appraisal_accounts`).**
  Today `properties.account_numbers` is a JSON list of strings (S01-6),
  shared, one merge field, written by `PropertyFields` and checked by S02-7's
  `accountNumberError`. Each number must now name its county. Four designs
  were weighed:
  1. *Turn `account_numbers` into a list of records* (`{"number": …,
     "county": …}`). Refused by D6: a shared column is never given a new
     meaning, and a phone on an older version would read records as numbers.
  2. *A second column beside it*, a list of counties by position or a map
     from number to county. No column changes meaning, but two values must
     stay in step: an edit to one number on one phone and a county on
     another can pair the wrong ones, and a map keyed by the number's text
     makes the "same number" rule (case and spaces) part of the wire format.
  3. *A new JSON column of records* (`accounts`), with `account_numbers`
     derived from it. The smallest schema, and D5, D6 and D14 accept it
     (one registry column, only new names, on the property row). Not chosen,
     for three reasons: the whole list is one merge field, so two phones
     editing different accounts lose one edit (SYN-4 keeps the later); a
     record inside JSON gets no CHECK (D8); and a field added to the records
     later (an account's acres, say) would be dropped by an older version
     that rewrites the list, which v1.0's compatibility (O15) can't allow.
     Rows gain a field as a new column, which an older version never
     touches.
  4. *Rows* (chosen). One table with its own `property_id` (D14), one
     registry entry (D5) and only new names (D6). Each account merges on its
     own, with its number and county as one group (AC23). It is the design
     Q108 recommended and the owner accepted, and the same as owners
     (`property_owners`, above), so S03-29 reuses that pattern: a
     repository with `setAccounts`, the save of the property and its
     accounts in one transaction (`PropertyService`), and a derived names
     column. The extra cost over option 3 is one table and one repository.
  `properties.account_numbers` is kept, not dropped or renamed (D6). S03-29
  makes it derived (D7): the live accounts' numbers in order, rewritten by
  one function after every account write. The backup, and any reader of the
  old list, stay as they are.
- `appraisal_accounts` columns, after the common ones: `property_id` TEXT
  NOT NULL (FK to `properties`); `position` INTEGER NOT NULL, CHECK ≥ 1, with
  no UNIQUE (D8; the repository keeps 1 to n across the property, in the
  user's order, and a reader orders by `position`, then `created_at`, then
  id); `account_number` TEXT NOT NULL, CHECK `length(trim(account_number)) >
  0`; `county_fips` TEXT, nullable, CHECK `county_fips IS NULL OR county_fips
  GLOB '48[0-9][0-9][0-9]'` (the same CHECK as `properties.county_fips`; a
  Texas county's FIPS code is always that shape, D8). An index on
  `property_id`. New rows made by the app get UUID v4 ids (D1: an account
  isn't fully named by other ids, since its number can be edited); only the
  step's rows are derived, from the property id and the position.
- Why `county_fips` is nullable: a property whose County is Sprint 1's free
  text, or not set, has no FIPS code, and its accounts can't name a county
  until one is picked. "Is the county one of the property's counties" can't
  be a CHECK (it reads `properties`). Since O18 (2026-11-30) it is S03-29's
  advice, shown on the account, and nothing refuses it (it was S03-29's rule,
  D8, D11).
- The step (D9): inside the same transaction as AC19's owners, for each
  property, read `account_numbers` with the versioned schema, skip blank
  numbers, and insert the rest at positions 1 to n with the property's
  `county_fips` and stamps. The numbers are copied as stored, unchecked: the
  form already trimmed them, and a value that breaks today's rules still
  upgrades. No file or network work. A v0.2.0 backup restored by S03-26 goes
  through the same step, so it gets account rows too.
- The step doesn't read or write `additional_counties`, which is new in this
  version and empty in every upgraded row (AC19).

**Handoff (developer, 2026-12-01)**

Built on `edd4ce7` in one batch: AC1 to AC13 and AC17 to AC23. AC14 to AC16
are removed (O15) and not built. No new package (`crypto` was already
there), no screen change.

- **New tables and columns, with their registry role** (`table_registry.dart`,
  S03-21). Common columns as usual: `id`, `created_*` set once; on shared
  tables `updated_*` and `deleted_at` shared; on local ones all local.
  - `map_features` (shared, own `property_id`): `property_id` set once;
    `type`, `geometry`, `name`, `notes`, `activity`, `practice_key` shared.
    Group {`activity`, `practice_key`}. History on for `geometry` only.
  - `entry_features` (shared, own `property_id`): `property_id`,
    `log_entry_id`, `map_feature_id` set once, so only `deleted_at` changes.
    History on, inserts included. A `RowRule` records the "same property,
    derived id" rule.
  - `photos` (shared, own `property_id`): `property_id`, `origin` and
    `content_hash` set once; `log_entry_id`, `map_feature_id`, `position`,
    `file_name`, `mime_type`, `size_bytes`, `width`, `height`,
    `orientation`, `taken_at`, `taken_at_source`, `latitude`, `longitude`,
    `location_source`, `location_accuracy_m`, `caption`, `include_in_report`,
    `drive_file_id` shared. Groups (its multi-column CHECKs, D8):
    {`log_entry_id`, `map_feature_id`}, {`taken_at`, `taken_at_source`},
    {`latitude`, `longitude`, `location_source`, `location_accuracy_m`}.
    History off.
  - `file_states` (local, no property): `file_id` (UNIQUE), `kind`,
    `has_original`, `has_display`, `display_size_bytes`, `upload_state`,
    `gallery_copy`, all local. `RowWriter` refuses it, so no sink sees it.
  - `property_owners` (shared, own `property_id`): `property_id` set once;
    `position`, `name`, `mailing_street`, `mailing_city`, `mailing_state`,
    `mailing_zip`, `phone` shared. Group {the four `mailing_*`}. History off.
  - `appraisal_accounts` (shared, own `property_id`): `property_id` set once;
    `position`, `account_number`, `county_fips` shared. Group
    {`account_number`, `county_fips`}. History off.
  - `properties` (shared): `boundary` (history on), `location_description`,
    `legal_description`, `additional_counties`, `high_fence`,
    `high_fence_note`, `address_street`, `address_city`, `address_state`,
    `address_zip`, `map_point`, all shared. Groups {the four `address_*`},
    {`high_fence`, `high_fence_note`}. `owners` and `account_numbers` stay
    shared (S03-29 makes them derived).
  - `log_entries`: `logged_latitude`, `logged_longitude`, `logged_accuracy_m`,
    set once, one group.
  - `documents`: `content_hash` set once; `log_entry_id` is now a foreign key
    to `log_entries`.
  - `changes` (append-only): `device_id`, `seq`, `property_id`, set once like
    the rest of the row; index `changes_device_seq` (`device_id`, `seq`).
  - Wire names (S03-21 AC7, `wire_names_test.dart`): the five new shared
    tables and every new column; enums `HighFence` (`yes`, `no`, `partial`,
    new in `core/domain/high_fence.dart`) and `MapFeatureType` (the stored
    `map_features.type` names); and a new list of the plain-text CHECK values
    (`photos.origin`, `mime_type`, `taken_at_source`, `location_source`),
    checked against the CHECK SQL.
- **The upgrade, 2→3** (`database.dart` `_from2To3`, with drift's
  `make-migrations`: `drift_schemas/app_database/drift_schema_v3.json`,
  `database.steps.dart`, `test/drift/app_database/generated/schema_v3.dart`
  and `schema.dart`). It runs inside S02-5's one transaction with the
  foreign key check:
  1. create `map_features`, `entry_features`, `photos`, `file_states`,
     `property_owners`, `appraisal_accounts` and their indexes;
  2. rebuild `properties` (`TableMigration`, new columns;
     `additional_counties` takes its default `[]`), `log_entries` (logged
     position, date-format CHECKs) and `documents` (`content_hash`, the
     foreign key); every value is copied unchanged;
  3. `addColumn` `changes.device_id`, `seq`, `property_id`, and the index;
  4. for each property, one `property_owners` row per non-blank name in
     `owners` and one `appraisal_accounts` row per non-blank number in
     `account_numbers` (in the property's `county_fips`), positions 1 to n,
     ids `derivedId([table, propertyId, '<position>'])`, the property's
     stamps and `deleted_at`. A list that isn't a JSON list of strings gives
     no rows. SQL only, no file or network work (D9).
- **Repositories and the rest:**
  - `MapFeatureRepository` (`add`, `update`, `softDelete`, `watchForProperty`,
    `getFeature`; `MapFeatureFields`, `StoredMapFeature`) and the tolerant
    mapper `MapFeatureMapping.toInfo` in `mappers.dart`.
  - `EntryFeatureRepository` (`setFeatures`, `featureIdsFor`,
    `watchEntryYearsByFeature`, `linkId`).
  - `PropertyRepository.setBoundary`, `clearBoundary`, `getBoundary`,
    `watchBoundary`, with `readBoundary` in `core/domain/map/boundary.dart`.
  - `MapFilterStore` (`core/data/map_filter_store.dart`): `local_settings`
    key `map.filters.<propertyId>`.
  - `ChangeRecorder` writes `device_id` (the `deviceId` setting), `seq` (the
    `changes.seq` counter in `local_settings`, read and raised in the
    change's transaction) and `property_id` (from `RowChange.propertyId`);
    `changesFor` orders by `created_at`, `seq` (nulls first), id.
  - `TableSpec` gains `historyColumns` and `historyOnInsert`
    (`keepsHistoryOf`, `hasHistory`); `RowWriter` gains `fillSetOnce`.
  - AC13: `FileStore.sha256Of(key)` (lowercase hex, in an isolate);
    `PlanImportService` stores each copy's hash on the new document row;
    `ContentHashBackfill` fills live documents' missing hashes through
    `DocumentRepository.fillContentHash`, as step 4 of `runStartUpTasks`
    after the first frame, under the store lock.
  - Providers: `mapFeatureRepositoryProvider`, `entryFeatureRepositoryProvider`,
    `mapFilterStoreProvider`, `contentHashBackfillProvider`.
- **Decisions and questions for QA and the owner** (none changes a criterion):
  1. **`json_valid` CHECKs** on `map_features.geometry` and
     `properties.map_point` as the notes say, and also on
     `properties.boundary` (`boundary IS NULL OR json_valid(boundary)`),
     which the notes don't mention; it holds whoever writes (D8) and matches
     the other two shape columns. JSON support: the host's SQLite is 3.54.1
     with JSON; the app uses `package:sqlite3` 3.9.2, whose build hooks
     bundle the same SQLite on Android (JSON is built in since 3.38). Not yet
     run on a phone: QA's first APK install should open a v0.2.0 database.
  2. **The logged position** must be all three columns or none (the notes'
     "set all together or not at all"), so coordinates without an accuracy
     also fail. AC10 lists only the other cases.
  3. **Extra CHECKs that hold whoever writes:** a photo's `width` and
     `height` > 0 and `location_accuracy_m` ≥ 0. The NULL-tolerant CHECKs are
     written so NULL can't let a row through (`location_source IS 'device'`;
     `file_states` says `display_size_bytes IS NOT NULL`).
  4. **`content_hash` is set once** on `documents` and `photos` (D12: with
     the id, the file's identity). A document saved before v3 gets its hash
     once through `RowWriter.fillSetOnce`, which neither stamps nor reports
     to the sink (nobody edited it). The sync design pass should decide
     whether a backfilled hash travels to other phones.
  5. **A link's creation in `changes`:** an `entry_features` insert writes one
     row, field `deleted_at`, old and new value NULL (the link's only shared
     column). Unlink and relink are `deleted_at` changes as usual.
  6. **No device id yet:** a change recorded before the first start's device
     id step finished makes a new UUID v4 and keeps it in `deviceId`;
     `DeviceIdentity` renews it at the next start (the file doesn't match).
     Any new id names this phone alone.
  7. **Unknown type with an unreadable shape** reads as `otherPoint` (no kind
     is known); it is listed and not drawn. `MapFeatureRepository.update`
     keeps a stored unknown type while the chosen type is the one it reads
     as, keeps the stored shape when `geometry` is null, and runs only the
     checks of changed columns (S03-31 AC8's rule), so a stored shape that
     breaks a drawing rule never stops a rename.
  8. **Deferred:** a feature's photos taking its `deleted_at` (S03-17 AC5);
     the photo and file-state repositories (S03-15 to S03-18); the owners'
     and accounts' repositories and the derived `owners` and
     `account_numbers` (S03-29).
  9. A version 2 database whose entry dates break the new format CHECK (only
     another writer could store one) fails the upgrade, which rolls back and
     leaves version 2; tested.
- **Existing tests changed** (only where they assumed version 2 is the
  latest, or listed today's schema exactly):
  - `test/drift/app_database/migration_test.dart` (2 asserts: version 3
    after opening), `migration_qa_test.dart` (3 asserts), and
    `migration_recheck_qa_test.dart` (4 version asserts, and the
    stop-at-every-statement test now expects drift's ignorable statements
    of a 1→3 upgrade: two `user_version` writes and five
    `legacy_alter_table` switches, 7 instead of 3). Not extended (AC16).
  - S03-26's backup tests, where the schema version itself is written:
    `backup_service_test.dart` (newer version 4 instead of 3),
    `backup_restore_recovery_test.dart` (manifest default 3; upgraded
    versions 3), `backup_restore_qa_test.dart` (manifest 3; v1 upgraded to
    3; the empty-schema case at 3), `backup_hostile_zip_qa_test.dart`
    (manifest defaults 3; newer version 4).
  - Lists of today's schema: `database_test.dart` (16 tables, version 3),
    `database_qa_test.dart` (the new columns; `documents.log_entry_id`'s
    foreign key), `schema_v2_test.dart` (version 3, `changes`' new columns),
    `file_store_test.dart` (`sha256Of`), `row_writer_test.dart` (S03-21 AC5
    now fills and writes back all 13 shared tables), `table_registry_test.dart`
    (local tables, own-property tables, set-once columns, history, groups)
    and `wire_names_test.dart` (the new names).
  - Compile fix only: `stored_files_qa_test.dart`'s `_FailingDeletes` and
    `test/support/test_app.dart`'s `FakeFileStore` implement `sha256Of`.
- **Tests** (97 new, named `S03-7 ACn: …`): `test/core/data/schema_v3_test.dart`
  (AC1, AC3, AC9, AC10, AC12, AC18, AC21), `map_feature_repository_test.dart`
  (AC4, AC17), `entry_feature_repository_test.dart` (AC5, AC8, AC17),
  `property_boundary_test.dart` (AC6, AC17), `map_filter_store_test.dart`
  (AC7), `change_order_test.dart` (AC11), `content_hash_test.dart` (AC13),
  `backup_schema_v3_test.dart` (a v3 backup round trip with the new tables,
  and a v2 backup restored and upgraded with its owners and accounts),
  `write/registry_v3_test.dart` (AC11, AC12, AC13's `fillSetOnce`, AC17,
  AC20, AC23), `test/drift/app_database/migration_v2_to_v3_test.dart` (AC2,
  AC19, AC22, and the rollback), and the AC20 check in `wire_names_test.dart`.
  The generated schema tests (`migration_test.dart`) check 1→2, 1→3 and 2→3.
- **Verify** from `app/`: `dart run build_runner build
  --delete-conflicting-outputs`, `flutter analyze`, `flutter test`, and
  `TZ=America/Chicago flutter test`.

**QA (2026-12-01, round 7)**

- **Done** at `63914c3`: AC1 to AC13 and AC17 to AC23 pass. AC14 to AC16
  are removed by O15 and weren't built. QA found no defect. Details are
  in `docs/qa/sprint-03-report.md`, "Round 7".
- **Schema.** QA dumped `sqlite_master` and checked each table, column,
  CHECK and index against the notes:
  - no UNIQUE on any shared table; only `file_states(file_id)` and
    `local_settings(key)`, both local;
  - no list CHECK on `map_features.type` (D17);
  - every multi-column CHECK refuses a row with one side NULL (or NaN,
    which SQLite stores as NULL).
- **Registry, groups, property paths and history** are as the handoff
  lists them. QA checked what `changes` holds:
  - one drawing save that changes shape, name, notes and activity
    writes one row (the earlier shape);
  - setting the same boundary again writes none;
  - link, unlink and relink write three rows with consecutive `seq`.
- **The 2→3 upgrade with real-looking v2 data** (QA's
  `migration_v2_to_v3_qa_test.dart`):
  - owners and account lists that are odd JSON, a number, a BLOB or hold
    a `null` give no rows;
  - blanks (spaces, a tab, a no-break space) are skipped;
  - unicode, quotes, inner spaces, repeats, a 5,000-character name and
    60 owners are copied as stored;
  - two phones make identical rows (D1);
  - every value of every v2 table is unchanged by `quote()`, type
    included.

  Drift's generated 1→2, 1→3 and 2→3 tests pass. A v3 backup round
  trip, and a v2 backup with odd lists and a deleted property, restore
  correctly.
- **The developer's 9 points:** QA agrees with each.
  - For the analyst: observation 102 (S03-19: a position with no
    accuracy), 105 (the v1.0 start-up gate should list the v2 data that
    stops the upgrade: a bad entry date, and a document naming a missing
    entry), 108 and 109. Also make sure S03-17 puts a feature's photos'
    `deleted_at` into `softDelete` and restore (point 8).
  - For the architect: observations 103 (a backfilled hash bypasses the
    sink), 104 (a link's creation is a `deleted_at` change NULL→NULL;
    name creations in the change format before SYN-3), 106
    (`file_states` travels with the database, in backups and Android's
    own backup), 101 and 110.
- **Needs a phone (not a criterion):** the first APK installed over
  v0.2.0 with data should open it. That runs `json_valid` on the bundled
  SQLite (the report's device checklist, item 9).
- QA's round 6a backup tests were brought up to schema 3. QA added 22
  tests in 4 new files.
  - `flutter analyze`: no issues.
  - `flutter test`: 2,827 passed and 7 skipped in UTC (the 5
    Central-time tests and round 6b's 2 observation 81 tests); 2,832
    passed and 2 skipped with `TZ=America/Chicago`. None is skipped for
    a defect of this round.

---

### S03-8 Map tab: a satellite view of the current property

Status: Done
Traces: MAP-1 (satellite map with labels showing the boundary and features), MAP-10 (recently viewed imagery stays cached), MAP-13 (colours, including grey for no activity), NFR-2 (only uncached imagery needs a connection), NFR-3 (the Map tab loads only when opened), NFR-5, NFR-7 (only tile requests leave the phone, O13); Q49 (provider), Q51 (colours), Q56 (where the map lives); map design M3, M7, M8 and M9, D13, D20 and D21, O8, O10 and O13

As a landowner, I want a satellite view of my property with what I've marked
on it, so that I can see where the work happens.

**Changed on 2026-11-30 by the map design** (`docs/design/map.md`, sections
3.3, 3.4 and 6), before it was built: the map seam moves to `core/map/` (D21,
AC3); the scene orders areas largest first and names points by type (AC4);
the base layer becomes a data file, `assets/map/base_layer.json` (M8, D13,
AC7); imagery is shown from the app's own tile store first (M7, D20, AC12);
Property details shows and clears saved imagery (AC13); zoom buttons replace
pinch as the one-handed way to zoom, and rotation is off (AC11, AC14). The
owner skipped the imagery check on a phone (O8), so the developer reads the
service's values while building this story (AC15). AC3, AC4, AC5, AC7, AC11
changed; AC12 to AC16 are new.

**Acceptance criteria**

1. Given the app, then the `NavigationBar` has four destinations: "Home",
   "Entries", "Map" and "Properties". Each keeps its own navigation stack. (This
   changes S01-1 AC4's three destinations and extends AC5.) [widget]
2. Given the Map tab with no property, then it shows S01-7's "Add property"
   prompt. Given a current property, then the AppBar shows its name, and the map
   shows the satellite base layer with the layer's attribution visible on the
   map. [widget, with a fake tile provider]
3. Given the screen, then it draws only through `MapSurface`: the base layer,
   and the points, lines and polygons of a `MapScene`. It hears taps,
   long-presses, taps on a feature and drags through it too. The surface
   reports a vertex's position while it is dragged, not only at the end, and
   exposes the camera's centre, zoom and visible bounds (for S03-9's "Point at
   the centre of the map" and S03-11's crosshair). Rotation is off: north is
   always up. Screen tests use `FakeMapSurface`, which records the scene and
   lets a test send gestures at coordinates. The seam lives in `core/map/`
   (`map_surface.dart`, `map_scene.dart`), with the flutter_map
   implementation under `core/map/surface/`, so the entry form and the report
   can use it later (D10, D21). A unit test fails if `package:flutter_map` or
   `package:latlong2` is imported anywhere in `lib/` outside
   `core/map/surface/`. (Changed on 2026-11-30: was `features/map/surface/`
   and a manual check.) [widget, unit]
4. Given `buildMapScene(features, boundary, filter, selection)` (pure Dart),
   then:
   - an area is a polygon with a 3 dp outline in its activity's colour and a
     30% fill of it;
   - a line is 4 dp wide, in its activity's colour;
   - a point is a marker that names its type, never an icon, on a disc of its
     activity's colour; the surface draws the type's icon in black;
   - a feature with no activity uses the grey of section 1 (O10);
   - areas are ordered largest first, so a small area inside a large one (a
     food plot in a pasture) is on top and takes the tap;
   - the boundary is a white dashed outline with no fill, under everything else;
   - features the filter hides (S03-6 AC11), and features with no shape
     (S03-6 AC2), aren't in the scene;
   - the selected feature comes last, with a wider outline.
   Colours are ARGB numbers and widths are in dp, with no Flutter type, so the
   report can draw the same scene (D21). (Changed on 2026-11-30.) [unit]
5. Given `activityColor(activity)`, then it returns the shared table's colour
   for each of the 7 activities, and the grey for no activity (O10). The 8
   are distinct and none is the boundary's white, and black has at least
   4.5:1 contrast on each. Each of the 17 types has its own icon. (Changed on
   2026-11-30: grey and `otherLine`.) [unit]
6. Given the tab opens, or the current property changes, then the camera fits
   S03-6 AC13's target with 48 dp of padding. One point is shown at zoom 17.
   With no target, the map shows Texas (centre 31.0, −99.9, zoom 6) and a card
   "Put your property on the map" saying "Draw your boundary or add a point, and
   the map will show it here." (S03-9 adds the card's button "Add a point", and
   S03-12 adds "Draw boundary".) [widget]
7. Given `assets/map/base_layer.json`, then a strict parser (like the other
   data files, D13) reads `format`, `version`, and a list of layers, each with
   a permanent `id`, `name`, an `https` `tileUrl` template, `minZoom`,
   `maxNativeZoom` (the deepest zoom with real tiles), `tileSize`,
   `attribution`, `attributionUrl`, `source` and `retrieved`. The first layer
   is the default, and every map in the app uses it. A `tileUrl` that isn't
   `https`, or a missing field, fails the parse with a `FormatException`. The
   map's deepest zoom is `maxNativeZoom` plus 3, enlarging the deepest tiles
   so small shapes can still be drawn. Another imagery source needs a change
   to the file only (O8). Widget tests of the real surface override the tile
   provider (a provider in `core/map/`) with a fake that serves a blank tile
   and makes no network request. (Replaced on 2026-11-30: was
   `core/map/base_layer.dart`, M8.) [unit, widget]
8. Given the phone is offline (a fake `NetworkCheck`, S02-4), or the surface
   reports that tiles failed to load, then a banner says "You're offline.
   Imagery you viewed recently still shows, and other areas stay blank until
   you reconnect. Your map features and GPS still work." It goes away once
   tiles load again. [widget]
9. Given the button "Go to my location" over the map, then it asks
   `LocationService` (S03-9) for one position, centres the map there at zoom
   17 and shows a dot, which doesn't follow the phone afterwards (NFR-8, Q55).
   Errors show as in S03-9 AC3. [widget, with a fake location service]
10. Given the tab with sample features, then the AppBar, the card, the banner
    and the map's buttons pass `androidTapTargetGuideline` and
    `textContrastGuideline` in both themes. [widget]
11. Given a phone with the chosen provider set up:
    - the property's imagery shows with labels (roads and place names), and the
      attribution stays readable;
    - after the property is viewed online, airplane mode is turned on and the
      app is restarted, the imagery viewed shows again and the banner appears;
    - pan and the zoom buttons work one-handed (changed on 2026-11-30: was
      "pan, pinch zoom and rotate");
    - QA records how sharp the imagery is at the property at the deepest zoom:
      whether a bird house could be placed by eye and a one-acre plot
      outlined. The owner skipped checking this before the map was built
      (O8), so it is judged in the first release with the map; if it isn't
      sharp enough, another source is the owner's decision, and only
      `base_layer.json` changes.
    [manual, Needs device]

Added on 2026-11-30 (map design)

12. Given the tile store (MAP-10, M7, D20), when a tile is fetched once
    through a fake HTTP client and then asked for again with a client that
    throws, then it is shown: also with the clock 400 days on, and whatever
    the first response's headers were (`max-age=1`; `no-cache` with
    `Expires: -1`; `max-age` with no `Date`; none). A stored tile is always
    shown; its age only decides whether to fetch it again while online. A
    tile never fetched, offline, is blank and reports the failure (AC8).
    Files are `map_tiles/<layer id>/<z>/<x>/<y>` under the app support folder,
    written to a temporary name and then renamed, so a crash never leaves half
    a tile. With the store over its cap (`maxTileStoreBytes`, 500 MB, a named
    constant; the test uses a small one), start-up removes the least recently
    used tiles until it fits. Requests carry the application id as the user
    agent and nothing about the property, its features or the phone's
    position. [unit, with `http`'s `MockClient` and a temporary folder]
13. Given Property details (S03-1 AC4), then a section "Saved imagery" shows
    "Saved imagery: 38.2 MB" (section 1) and a button "Clear saved imagery".
    It opens a dialog "Clear saved imagery?" saying "Map imagery will load
    again when you're online. Your map features aren't affected." with
    "Cancel" and "Clear". Clear empties the store, and the line then reads
    "Saved imagery: <0.1 MB". The store is shared by every property, which the
    section says below the line: "Imagery for all properties on this phone."
    [widget, with a fake store]
14. Given the map, then a "+" and a "−" button (tooltips "Zoom in" and "Zoom
    out", 48 dp) zoom one level each, and each is disabled at its end of the
    zoom range (AC7's `minZoom`; `maxNativeZoom` plus 3). Pinch zoom still
    works. While drawing or editing, double-tap zoom is off (S03-11). [widget]
15. Given the USGS service, when S03-8 is built, then the handoff records,
    read from the service itself (its address with `?f=json`, its
    `tileInfo.lods` and `copyrightText`, and one tile's response):
    - the tile URL template, and the coordinate order in it (`z/y/x` or
      `z/x/y`);
    - the deepest zoom with real imagery over Texas, checked by requesting
      tiles at two rural places (for example near 30.75, −98.68 and near
      26.30, −98.16), which becomes `maxNativeZoom`;
    - whether labels (roads and place names) are in the same service (MAP-1);
    - the credit text as the service gives it, which becomes `attribution`;
    - one tile's response headers (status, `Cache-Control`, `Expires`,
      `Date`, `Content-Type`, size);
    - any usage guidance the service publishes, with its link;
    - the date checked, which becomes `retrieved`.
    `base_layer.json` holds these values. If the service can't be reached
    from where the story is built, AC15 is handed over blocked and the values
    are got another way (Q101). This replaces the half-day imagery check on a
    phone that the owner skipped (O8). [manual]
16. Given a profile or release build (not debug) and a seeded property of 300
    features, 20,000 points in all, and a 2,000-point boundary, then panning,
    zooming and dragging a vertex handle stay smooth. QA records the slowest
    frames from Flutter's performance overlay, on the owner's phone if
    possible. [manual, Needs device]

**Notes for the developer**

- `core/map/map_surface.dart` (moved on 2026-11-30 from
  `features/map/surface/`, D21): the `MapSurface` interface, a widget that
  takes a `MapScene`, a camera controller (fit bounds, move to a point, zoom
  in and out, and read the centre, zoom and visible bounds), and the
  callbacks `onTap(GeoPoint)`, `onLongPress(GeoPoint)`, `onFeatureTap(id)`,
  `onMarkerDrag(id, GeoPoint)` and `onMarkerDragEnd`, `onVertexDrag(featureId,
  index, GeoPoint)` and `onVertexDragEnd`, and tile load failed and recovered.
  The flutter_map implementation is under `core/map/surface/`.
  `FakeMapSurface` lives in `test/`.
- The architect's experiment 2 (map design, 3.4) showed everything needed:
  `MapOptions.onTap` and `onLongPress` give coordinates; a `hitNotifier` on
  the polygon and polyline layers names the feature tapped; a
  `GestureDetector` inside a 48 dp `Marker` drags a vertex without moving the
  map, converting through the camera's `screenOffsetToLatLng`. No drawing
  plugin (M9).
- The tile store and tile provider (M7, D20), in `core/map/`: about 150 lines
  of the app's own, with `http`, which flutter_map already brings in. Confirm
  on pub.dev that `http`'s publisher is `dart.dev` (or another Dart or
  Flutter team publisher), add it with `flutter pub add http`, and record it
  in CLAUDE.md's stack table and the handoff, as the package policy asks. If
  its publisher isn't one of those, stop and ask the owner. Don't use
  flutter_map's built-in cache: the architect found it shows a blank tile
  offline once a tile is older than the server allows, stores nothing at all
  with unusual headers, and keeps its files in a folder Android may clear
  (map design, 3.3). No caching package is needed (Q49).
- The tile store is local state: never in the database, Android's backup
  (S03-22 keeps only the database file, O4), S03-26's export (which holds
  only `FileStore`'s folders, and `map_tiles/` isn't one) or sync. Android's
  "Clear cache" doesn't reach it, so AC13's button is the way to empty it.
  The same store, read by layer, zoom, x and y, serves S03-28's saved imagery
  and, later, the report's map (RPT-6).
- `assets/map/base_layer.json` (M8): data, not code, so CAD-4's refresh can
  carry a corrected URL later with no app release. Its parser follows the
  other data files' (D13). Under Q49's answer the layer is USGS National Map
  imagery with labels, for example the "USGSImageryTopo" service on
  `basemap.nationalmap.gov`; AC15 decides. USGS imagery is public domain;
  show the credit as the service gives it.
- The tile provider comes from a Riverpod provider in `core/map/`, which
  widget tests override with one serving a blank image. No test touches the
  network.
- Performance (map design, 3.7): map rows to features once per change, not
  per frame; build the scene when features, filters or the selection change;
  don't load the Map tab until it is opened (NFR-3). Seed AC16's property with
  a test helper that writes a backup zip, which QA restores with S03-26, so
  no seeding code ships in the app.
- Route `/map`, a shell branch. Every map route names its property or a
  feature that implies it, and opening it switches the current property first
  (F10). Colours are ARGB ints in `core/domain/map/activity_colors.dart`, so
  the scene builder stays pure Dart. Icons map to types in
  `core/map/feature_icons.dart` (moved from `features/map/` so the surface can
  draw them, D10). Pick Material icons that exist in the installed version,
  e.g. `Icons.water_drop` for a water source and `Icons.videocam` for a game
  camera.
- flutter_map 8.3.2 still imports `package:flutter/material.dart`, which
  CLAUDE.md notes is deprecated since Flutter 3.47. It builds on 3.50.1.
  Record the installed version in the handoff (map design, 3.7).
- (Removed on 2026-11-30: the Google Maps note, since the owner chose
  flutter_map (Q49), and the note that flutter_map awaited approval, since
  the owner approved it.)

**Handoff (developer, 2026-12-01)**

Built on `b7456ac`. All of AC1 to AC10 and AC12 to AC15 have tests or the
record below; AC11 and AC16 are on the device checklist. **One finding for
the owner before QA judges AC11: USGS no longer serves imagery with labels**
(AC15, point 3 below).

- **AC15, read from the USGS service on 2026-12-01** (scratch copies only,
  none in the repository):
  1. *The service.* The design's example, `USGSImageryTopo`, is gone:
     `https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryTopo/MapServer?f=json`
     answers `{"error":{"code":404,"message":"Service USGSImageryTopo/MapServer not found "}}`.
     The folder `https://basemap.nationalmap.gov/arcgis/rest/services?f=json`
     (ArcGIS 11.3) lists only `USGSHydroCached`, `USGSImageryOnly`,
     `USGSShadedReliefOnly` and `USGSTopo` (and a `Utilities` folder of
     geometry tools). The layer is therefore **`USGSImageryOnly`**.
  2. *Tile URL:*
     `https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer/tile/{z}/{y}/{x}`,
     **z/y/x** (ArcGIS order): `tile/16/26880/14803` gives a JPEG and the
     swapped `tile/16/14803/26880` a 404. `tileInfo`: 256 × 256 px, 96 dpi,
     format `MIXED`, quality 85, Web Mercator (wkid 102100/3857); `lods`
     list levels 0 to 23, but the service's `maxScale` is 9,027.977411
     (level 16; its description says "visible to the 1:9,028 zoom scale")
     and its `minScale` 295,828,763.8 (level 1). Level 0 tiles are served
     too, so `minZoom` is 0.
  3. *Deepest zoom with real imagery: 16* (`maxNativeZoom`; the map goes to
     19). Near 30.75, −98.68: z15 and z16 give JPEGs (31,021 and 30,002
     bytes); z17, z18, z19 and z20 give 404. Near 26.30, −98.16: z15 and z16
     give JPEGs (28,996 and 24,653 bytes); z17 and z18 give 404. At z16 a
     pixel is about 2.05 m at 30°N, from NAIP imagery the service describes
     as 1 m ("2017-2021 for CONUS"). A bird house likely can't be placed by
     eye; a one-acre plot (about 64 m a side, about 31 px) can be outlined
     roughly. QA judges this on the phone (AC11).
  4. *Labels (MAP-1): none.* The z15 and z16 tiles viewed are plain
     orthoimagery with no road or place names, as the name says. No service
     on this host combines imagery and labels any more; `USGSTopo` has
     labels but is an opaque topographic map, not an overlay. **So AC11's
     "imagery shows with labels" will fail.** Options for the owner (Q49):
     accept imagery without labels; or a labels overlay from another
     service, which needs a `base_layer.json` format change (an overlay
     list) and that service's check; or another imagery source (O8). I
     didn't add a second service without that decision.
  5. *Credit text* (`copyrightText`, also the item info's
     `accessInformation`): "USDA, USGS The National Map: Orthoimagery. Data
     refreshed June, 2024.v1.2", used verbatim as `attribution`.
  6. *One tile's response* (`tile/16/26880/14803`): HTTP/2 200,
     `content-type: image/jpeg`, `content-length: 30002`, `date: Tue, 01 Dec
     2026 04:35:00 GMT`, `cache-control: max-age=86400`, `etag:
     "197d3793710"`, **no `Expires` and no `Last-Modified`**, served through
     CloudFront (`x-cache: Hit from cloudfront`, `age: 12`). A 404 tile is
     572 bytes of `text/html` with no `cache-control`.
  7. *Usage guidance:* none that the service publishes. The item info
     (`MapServer/info/iteminfo?f=json`) has `licenseInfo` "--ACCESS USE AND
     CONSTRAINTS:" with nothing after it. The service sets
     `exportTilesAllowed: true` and `maxExportTilesCount: 100000` (for
     S03-28 AC1). Its description links to `https://nationalmap.gov/ortho.html`
     for more; this environment's proxy refuses the host **`nationalmap.gov`**
     (CONNECT 403), so that page wasn't read, and I didn't try another way.
     USGS's public-domain statement wasn't read here either.
  8. *Date checked:* 2026-12-01 (`retrieved`).
- **What changed:**
  - `app/assets/map/base_layer.json` (the values above) and
    `core/map/base_layer.dart`: the strict parser (D13; `https` URLs with
    `{z}`, `{x}`, `{y}`, every field required, unknown fields refused),
    `BaseLayer.maxZoom` = `maxNativeZoom` + `overZoomLevels` (3).
  - `core/domain/map/activity_colors.dart`: `activityColor`,
    `noActivityColor`, `boundaryColor`, `withOpacity`, `contrastRatio`.
    `core/domain/map/saved_imagery.dart`: the labels and `formatStorageSize`
    ("1.2 GB" from 1,000 MB).
  - `core/map/map_scene.dart` (pure Dart): `MapScene`, `SceneArea`,
    `SceneLine`, `ScenePoint`, `SceneHandle` and `buildMapScene(features,
    boundary, filter, selection, {entryYearsByFeature})`.
  - `core/map/map_surface.dart`: `MapSurface` (the widget screens use),
    `MapSurfaceController` (fit, centre, zoom in and out; reads centre,
    zoom, visible bounds; a move asked for before the surface is on screen
    waits for it), `CameraMove` (`FitToBounds`, `CentreOn`),
    `MapCameraView`, `mapSurfaceBuilderProvider`. `core/map/feature_icons.dart`.
  - `core/map/surface/flutter_map_surface.dart`: the only files importing
    `flutter_map` and `latlong2`. Tile layer from the `TileSource`, boundary
    (dashed), areas and lines with hit notifiers, points as 48 dp targets,
    vertex handles (20 dp dot, 48 dp target), the "my location" dot, the
    attribution, rotation off, double-tap zoom switchable.
  - `core/map/tile_source.dart`, `core/map/tile_store.dart` (`TileStore`,
    `maxTileStoreBytes`, `tileRefreshAge`, `tileUserAgent`), and
    `core/map/map_providers.dart` (`baseLayersProvider`, `tileStoreProvider`,
    `tileSourceProvider`, `savedImageryProvider`).
  - `core/map/saved_imagery_section.dart` (AC13).
  - `core/platform/location_service.dart`: S03-9's `LocationService` and
    `LocationResult`s, as its notes describe, and `locationServiceProvider`.
  - `features/map/map_screen.dart` and `map_data.dart` (providers that map
    rows once per change and build the scene when features, boundary,
    filter, entry years or selection change).
- **Shared files changed:** `lib/app.dart` (the Map branch, third of four,
  and its destination), `lib/core/app/app_routes.dart` (`AppRoutes.map`,
  `mapOf`), `lib/start_up.dart` (step 5: `trimToCap`, not waited for, so
  start-up's other steps and their timing tests are unchanged),
  `pubspec.yaml` (packages, `assets/map/`) and `pubspec.lock`; tests
  `test/app_test.dart`
  (S01-1 AC4's labels and AC5's Properties index, as AC1 changes them) and
  `test/app_qa_test.dart` (the 48 dp check now includes "Map").
- **Packages:** `flutter_map` 8.3.2 (publisher fleaflet.dev) and `latlong2`
  0.10.1 (femtopedia.de), approved; `http` 1.6.0, **publisher `dart.dev`**
  (checked on pub.dev's API on 2026-12-01), for the tile store; the main
  session adds it to CLAUDE.md's table. Flutter 3.50.1. New in the lock file as transitive
  dependencies of flutter_map and latlong2: `dart_earcut`,
  `dart_polylabel2`, `mgrs_dart`, `proj4dart`, `simple_sparse_list`,
  `unicode` and `wkt_parser`. flutter_map 8.3.2 still imports
  `package:flutter/material.dart`; it builds.
- **Decisions to check (no criterion changed):**
  1. *Property details doesn't exist yet* (S03-1 is Todo). AC13 is the
     `SavedImagerySection` widget, tested on its own with a fake store;
     S03-1 places it on Property details.
  2. *"Go to my location" before S03-9.* No `geolocator` yet (not asked
     for): the default `UnavailableLocationService` finds no position, so
     the button shows S03-9 AC3's timeout message on a phone until S03-9
     replaces the provider's default.
  3. *Tile store.* A stored tile is shown at once; when older than
     `tileRefreshAge` (30 days, not from headers) it is fetched again in the
     background while online, and a failed refresh changes nothing. A 404 is
     a blank tile but not a failure (outside coverage, as above z16); a 200
     that isn't an image (a captive portal) is a failure and never stored.
     "Last used" is the file's access time, set by the store (at most hourly
     on reads, and on writes); "fetched" is its modified time. The cap is
     trimmed at start-up (step 5); leftover `.tmp` files go then too. Files
     are under the app support folder, which S03-22's backup rules and
     S03-26's export already leave out.
  4. *The banner.* The network check (S02-4) is asked once per opening, with
     the tile server's origin only (`https://basemap.nationalmap.gov/`). The
     banner goes when the surface reports a tile fetched; the surface
     reports failing and recovering once per change, not per tile, and
     reloads blank tiles on recovery.
  5. *Drags.* flutter_map's own horizontal and vertical drag recognizers
     accept at the touch slop, half a pan's slop, so a plain
     `GestureDetector` on a handle lost to the map. Handles and draggable
     points use a pan recognizer that accepts at the touch slop; being
     deeper, it sees each move first and wins (tested).
  6. *Camera.* It fits when the tab first shows a property and when the
     current property changes, never when features change. A one-point
     target is shown at zoom 17. `/map?propertyId=<id>` makes that property
     current first (F10, with the router's guard).
  7. *Attribution* is text over the map's bottom-left corner, white on a
     dark band; not a link yet.
- **AC16's seeded property:** `test/features/map/map_performance_seed_test.dart`
  writes it as a backup zip for S03-26's restore:
  `SEED_MAP_BACKUP=/path/map-performance.zip flutter test test/features/map/map_performance_seed_test.dart`
  (300 features: 100 points, 100 lines of 66 points, 100 areas of 133
  points, 20,000 points in all, and a 2,000-point boundary; 139 KB). Without
  the variable that test is skipped and a small version runs.
- **Device checklist (AC11, AC16; and the parts only a phone shows):**
  1. Imagery at the property at zoom 16 to 19: how sharp (a bird house
     placed by eye? a one-acre plot outlined?); labels (expected absent,
     point 4 above); the attribution readable over light and dark imagery.
  2. View the property online, turn on airplane mode, force-stop and
     reopen: the imagery viewed shows, the banner appears, features show
     over blank areas. Then back online: the banner goes once a new area
     loads.
  3. One-handed: pan, "+" and "−", "Go to my location" (after S03-9).
  4. Tiles stay after Android's "Clear cache"; "Clear saved imagery" (once
     S03-1 shows it) empties them.
  5. AC16: restore the seeded zip on a profile or release build; with the
     performance overlay, pan, zoom and drag a handle (after S03-11), and
     record the slowest frames.
  6. First install of this build over v0.2.0: the Map tab opens, and
     opening it doesn't slow start-up (NFR-3).
- **Tests** (named `S03-8 ACn: …`): `test/core/domain/map/activity_colors_test.dart`,
  `test/core/map/` (`base_layer_test.dart`, `map_scene_test.dart`,
  `map_imports_test.dart`, `feature_icons_test.dart`, `tile_store_test.dart`
  with `MockClient` and a temporary folder, `tile_store_start_up_test.dart`,
  `flutter_map_surface_test.dart` with a fake tile source,
  `saved_imagery_section_test.dart`),
  `test/features/map/map_screen_test.dart` (with `FakeMapSurface`, in
  `test/support/fake_map_surface.dart`) and `map_performance_seed_test.dart`.
  These files: 106 pass and 1 is skipped (the full-size zip). Whole suite:
  `flutter analyze` no issues; `flutter test` in UTC 2,962 passed, 8
  skipped, 7 failed; with `TZ=America/Chicago` 2,967 passed, 3 skipped, 7
  failed. The 7 failures are QA round 6a's backup tests written for schema
  2 (`backup_database_round6a_qa_test.dart` 5,
  `backup_sizes_round6a_qa_test.dart` 2), which fail at `b7456ac` too and
  which a QA agent is updating.
- **Verify** from `app/`: `flutter pub get`, `flutter analyze`,
  `flutter test test/core/map test/features/map test/core/domain/map`,
  then `flutter test` and `TZ=America/Chicago flutter test`.

**QA (2026-12-01, round 9a)**

- **Failed QA** at `4d6580c`, on two minor defects, D03-111 and D03-112.
  AC1, AC3 to AC10, AC12, AC14 and AC15 pass; AC11 and AC16 need a phone
  (the owner's checklist, items 30 to 36). AC11's "with labels" is waived
  (O19). Details are in `docs/qa/sprint-03-report.md`, "Round 9a".
- With QA's tests: `flutter analyze` no issues; `flutter test` 3,261
  passed, 19 skipped in UTC and 3,270 passed, 10 skipped in
  `TZ=America/Chicago`, none failed (8 skips are this round's defects).
- **D03-111 (minor): with larger text, overlays cover the credit and the
  banner** (AC2, AC8). On a 360 × 740 dp phone with Roboto: from 1.3x
  text the "Put your property on the map" card covers the imagery credit
  (10 dp at 1.3x, 68 of 102 dp at 2.0x); at 2.0x "Go to my location"
  overlaps the credit by 8 dp and the offline banner runs 16 dp under
  "Zoom in". The card and buttons sit at fixed offsets (`bottom: 32`,
  `bottom: 96`) while the credit and banner grow with the text. Fix idea:
  lay them out around the credit (a bottom column of card and credit,
  the buttons above it) and keep the banner clear of the buttons.
- **D03-112 (minor): Property details doesn't show "Saved imagery"**
  (AC13). S03-1 has now built Property details, and section 1 says the
  stories that add to it state their additions, so placing
  `SavedImagerySection` there is S03-8's. It is used nowhere in `lib/`.
- **Checked as asked.**
  - AC15: QA read the service again. `USGSImageryTopo` is gone;
    `USGSImageryOnly`'s URL is z/y/x (the swapped order is a 404),
    real tiles stop at z16 at both Texas places (z17 and z18 are 404),
    level 0 is served, the credit matches `copyrightText` exactly, and
    one tile's headers match the handoff. The tile has no labels.
  - The tile store: a portal's HTML page fails and is never stored (and
    doesn't replace a stored tile); 30 days refreshes, 29 days 23 hours
    doesn't; a 404 is blank with no failure; a hung request times out;
    the cap trims nothing at the cap and only the oldest one byte over;
    clearing twice is fine.
  - The seam: only `core/map/surface/` imports flutter_map or latlong2,
    and `map_imports_test.dart` enforces it. No test reaches the network.
  - The drags: slow 2 px steps, a diagonal fling from the edge of a 48 dp
    target, and a point drag all move the handle or point and never the
    map; a point that isn't draggable lets the map pan.
  - AC16's seeded zip restores with S03-26's service and reads back in
    full (300 features, 20,000 points, a 2,000-point boundary).
- **For the analyst:** observations 146 to 152 (a stored non-image tile,
  the credit's contrast measure, the banner after a late network check,
  the HEAD's user agent, sharpness, the seed comment, and QA's view of
  the seven decisions).

**Handoff (developer, 2026-12-01, D03-111 and D03-112)**

Built on `ec4b67d`, then merged with `98a5912` (S03-9). Details under each
defect in `docs/qa/sprint-03-report.md`, "Round 9a".

- **D03-111 (AC2, AC8).** The Map tab's overlays are laid out around the
  credit instead of at fixed offsets.
  - The credit is now `MapCredit` (`core/map/map_credit.dart`), the same
    look as before, still drawn by the real surface. Its
    `heightFor(context, text, mapWidth)` measures it as laid out (text
    style, scale, bold text), and the screen pads its overlays by that
    height plus 8 dp, so nothing covers the credit.
  - The buttons sit in a column at the bottom right; the banner (top)
    and the card (bottom) share the column to their left, so neither
    runs under a button. The card keeps its full height first (S03-9 and
    S03-12 add its buttons); the banner keeps at least 120 dp. Anything
    larger text makes too tall scrolls in place.
- **D03-112 (AC13).** Property details ends with `SavedImagerySection`,
  after "Owners" (section 1's order puts S03-15's and S03-18's sections
  above it). The section gained `inset` (0 there, since the screen pads
  its column) and a header-semantics heading.
- **Also: restore gap left by D03-100 (S03-5).** `reminders.scheduledAt`
  is now `SettingKeys.remindersScheduledAt` and in
  `SettingKeys.clearedByRestore`; `ReminderSync.scheduledAtKey` points to
  it (same text). QA's `backup_restore_qa_test.dart` pin of the list is
  updated, with a comment citing D03-100. S03-5's section isn't edited.
- **Merged with S03-9 (`98a5912`).** S03-9's "Add" button, crosshair bar,
  "Finding your position…" card and "Add a point" now fit the same
  layout:
  - **Where overlays go** (`_MapOverlays` in `map_screen.dart`, for
    S03-10 onwards). Over the map, above the credit: status messages
    top left (`statusCards`: "Finding your position…", then the offline
    banner, in one column that scrolls); the first-step card bottom left
    (`bottomCard`); the map's buttons bottom right (`_MapButtons`); the
    screen's main action in its own row along the bottom, at the end
    (`action`: "Add"). A bar that replaces the actions while a tool runs
    goes *under* the map, in `_MapBody`'s column, not over it.
  - **"Add"** moved from the Scaffold's floating action button slot into
    that bottom row. It is still a `FloatingActionButton.extended`, over
    the map, at the bottom right, just above the credit. A snackbar now
    covers it while shown, as it does the credit.
  - **The crosshair bar** sits under the map, not over it, while placing
    a point. The map ends above the bar, so its credit, buttons and
    banner stay above the bar, and the crosshair stays at the map's
    centre. The body keeps one widget shape throughout (a column of the
    map and, while placing, the bar), so the surface and its camera are
    never rebuilt (tested).
  - **The empty card** steps aside while a point is being placed or a
    position found (its "Add a point" is disabled then anyway). When it
    scrolls, it is anchored at its bottom, so "Add a point" stays in view
    and the title scrolls into view.
  - **The map's buttons** wrap into a second column to their left when
    the map is too short for one (at 2.0x on 320 × 568, while the bar
    shows), instead of scrolling out of view. The gap above "Go to my
    location" is now 8 dp like the others (it was 16).
  - **The credit's text** follows the phone's text size up to 1.3x
    (15.6 sp), then stays. At 2.0x on a 320 dp phone it would otherwise
    take about a third of the map and sit over the crosshair while the
    bar shows. This is my call; QA or the owner may prefer otherwise.
  - **Found in S03-9 and fixed:** "Add to the map" overflowed at 1.3x on
    320 × 568 and at 2.0x on 360 × 740 (its content is taller than a modal
    sheet may be). Its content now scrolls (`add_sheet.dart`, two lines),
    with 6 tests.
- **Files.**
  - Changed: `app/lib/features/map/map_screen.dart`,
    `app/lib/core/map/surface/flutter_map_surface.dart` (shared with
    S03-9: `_Attribution` replaced by `MapCredit`, nothing else),
    `app/lib/features/map/add_sheet.dart` (S03-9's: the content scrolls),
    `app/lib/core/map/saved_imagery_section.dart`,
    `app/lib/features/properties/property_details_screen.dart` (shared
    with S03-1: one import and one child),
    `app/lib/core/data/repositories/local_settings_repository.dart`,
    `app/lib/core/data/reminder_sync.dart` (the key's definition only).
  - New: `app/lib/core/map/map_credit.dart`.
  - Tests, new: `app/test/features/map/map_overlays_layout_test.dart`
    (57: 48 layout cases over two phones, three scales, both themes and
    four modes (the card, a feature, finding a position, the crosshair
    bar), the banner and card scrolling, the surface kept, and the sheet
    at six sizes; 50 fail on S03-9's layout as merged),
    `app/test/core/map/map_credit_test.dart` (18, with the 1.3x cap),
    `app/test/features/properties/property_details_saved_imagery_test.dart`
    (1; failed before), `app/test/core/app/restore_scheduled_at_test.dart`
    (1; failed before).
  - QA's tests unskipped: 6 in `map_screen_round9a_qa_test.dart`, 1 in
    `saved_imagery_on_details_round9a_qa_test.dart`; the list pin in
    `backup_restore_qa_test.dart` updated. No other test changed.
- **Verify.** From `app/`: `flutter test --plain-name "D03-111"`,
  `--plain-name "D03-112"` and `--plain-name "D03-100 follow-up"`. On a
  phone: checklist items 33 and 34.
- **Results** (after the merge with `98a5912`). `flutter analyze`: no
  issues. `flutter test`: 3,449 passed, 11 skipped in UTC; 3,458 passed,
  2 skipped in `TZ=America/Chicago`; none failed (the skips are the
  earlier ones; none is for D03-110 to D03-112).
- **Notes.** On a small phone at 2.0x, with the banner and the card both
  up, the banner shows its first lines and scrolls for the rest; I judged
  that better than covering the credit or the card. Observation 147 (the
  contrast guideline sampling the whole map) is unchanged. S03-9's own
  tests pass unchanged.

**QA (2026-12-01, round 10b)**

- **Done** at `800cc86`. D03-111 and D03-112 are fixed; AC1 to AC10 and
  AC12 to AC15 pass, and AC11 and AC16 need a phone (checklist items 30
  to 36). Details: `docs/qa/sprint-03-report.md`, round 10b.
- **D03-111, QA's tests** (`test/features/map/map_overlays_round10b_qa_test.dart`,
  53, the real surface, Roboto, offline): on 320 × 568 and 360 × 740 dp,
  at 1.0x, 1.3x and 2.0x, light and dark, in each mode (the card, a
  feature, finding a position, the crosshair bar), every control is at
  least 48 dp (the bar's 56 dp), whole, above the navigation bar, clear
  of the credit and each other, and reachable by a tap at its centre;
  the tap-target guideline passes; the credit is whole, never cut off,
  at 12 sp up to 1.3x. The camera's centre and zoom are kept while the
  bar comes and goes, and "Place point" takes the centre shown.
- **D03-112:** Property details ends with "Saved imagery"; QA's round 9a
  test passes unskipped.
- **The two decisions:** the credit's 1.3x cap (15.6 sp) is legible and
  meets the attribution need (verbatim, whole and uncovered in every
  mode; About gives it at full size): QA agrees (observation 180). "Add
  to the map" scrolling: QA agrees; both rows stay 56 dp and reachable
  at 2.0x.
- **Found with S03-9's crosshair:** offline, the banner covers the
  crosshair (D03-140, major), recorded under S03-9 AC4; its fix is in
  this story's `_MapOverlays`. A snackbar covers "Add", and at 2.0x the
  map's buttons, while it shows (observation 182).
- With QA's tests: `flutter analyze` no issues; `flutter test`
  3,644 passed, 20 skipped in UTC and 3,653 passed, 11 skipped in
  `TZ=America/Chicago`, none failed (9 skips are D03-140's).

**Handoff (developer, 2026-12-02): D03-160 fixed**

Status: Done (D03-160 fixed, for QA re-check). D03-160 (minor, round
12a): a double tap on an area, a line, a point or the boundary's outline
opened its sheet instead of zooming. It was started by another developer
(stopped by the usage limit) and finished here.

- **Cause.** S03-8's surface wrapped the area and line layers in
  `GestureDetector`s, and each point in a target with its own tap
  recognizer; S03-12's 48 dp outline band had one too. Each won the first
  tap from flutter_map, so its double-tap zoom never saw the second.
- **Fix** (`app/lib/core/map/surface/flutter_map_surface.dart` only, as
  QA's first idea). No layer takes taps any more. Feature and outline taps
  are heard through flutter_map's own `onTap`, which waits to see whether
  a second tap makes a double tap, so a double tap zooms wherever it
  lands. On a single tap, `_onMapTap` hit-tests the map again at the tap's
  position (`_hitAt`), which sets the layers' hit notifiers afresh, and
  the top-most thing under it takes the tap: a point (named through a
  `MetaData` tag on its target), then a line, then an area, then the
  outline band; otherwise it is a tap on the map, as before. Points keep
  their drag recognizer (S03-11's handles and S03-10's "Move" are
  unchanged) and a semantics `onTap`, so a screen reader's double tap
  still opens the point's sheet. While drawing, features take no taps (a
  tap on one adds a point), as before.
- **S03-11's remount workaround** for the flutter_map 8.3.2 bug is kept
  unchanged (the map is remounted when double-tap zoom turns on or off).
- **Behaviour to know:** a single tap on a feature or the outline now
  opens its sheet after flutter_map's double-tap wait (about 250 ms), as
  a tap on blank imagery already did; while drawing, taps are still
  heard at once.
- **Tests.** QA's `QA S03-8 S03-10 AC1 S03-12 AC6 (D03-160): …` in
  `app/test/core/map/flutter_map_surface_round12a_qa_test.dart` is
  unskipped (only `skip:` changed) and passes. New:
  `app/test/core/map/flutter_map_surface_double_tap_test.dart` (6, the
  real surface at zoom 15): a double tap on a point, a line, an area and
  the outline zooms one level and names nothing; a single tap on each
  names it after the wait and keeps the zoom; two quick taps far apart
  are two taps; a screen reader's tap on a point names it. All 4 that
  exercise taps (and QA's) fail on the surface as it was before the fix.
- **Verify.** From `app/`: `flutter test test/core/map/`. On a phone:
  checklist item 69 (double tap on a food plot, a fence and the
  boundary's outline: it zooms, and no sheet flashes), and item 67 (the
  outline still opens its sheet with a single tap).
- **Results:** see S03-32's handoff (one run for the three items).

**QA (2026-12-02, round 14a)**

- **Done** at `2a568b7`: D03-160 is fixed. AC1 to AC10 and AC12 to AC15
  pass as in round 10b; AC11's imagery and AC16 need a phone (items 30 to
  36, and item 110, which replaces item 69). Details:
  `docs/qa/sprint-03-report.md`, round 14a.
- On the real surface (QA's 12 tests in
  `test/core/map/flutter_map_surface_round14a_qa_test.dart`, with a feeder
  on a fence across a pasture that crosses the boundary's outline): a
  double tap on each of five spots zooms one level and names nothing; a
  single tap names the top-most (point, line, area, then outline; a
  selected area still loses to a line and a point) once, after the wait;
  S03-10's Move still drags, and a single and a double tap on the
  draggable point work; while drawing, taps on features add points within
  one frame and two quick taps are two points; a screen reader opens a
  point; the remount workaround holds twice with features on the map.
  QA's round 12a test passes unskipped (only `skip:` changed).
- QA agrees with the 250 ms wait on a single tap. Observations 291 (the
  "Go to my location" dot takes a tap on a point's centre) and 292 (while
  drawing, a point's label merges into the map's node) are low and were
  so before the fix.

---

### S03-9 Points: add at my location or by long-press, and the feature form

Status: Done
Traces: MAP-3 (a pin at the phone's GPS position or by long-pressing the map), MAP-2 (point types), MAP-4 (name, notes, linked practice), MAP-10 (points can be added by GPS without signal), NFR-8 (GPS only while adding), NFR-5 (a way to place a point without a long-press); the owner's request of 2026-11-29 (an activity on each feature, Q52); O10 ("No activity"); map design 3.4 and section 6, D10

**Changed on 2026-11-30** by the map design and O10: the add sheet gets "Point
at the centre of the map" (AC1, AC4), since a long-press is unreliable in
gloves and a finger hides the spot; the form's Activity offers "No activity"
(AC5); `LocationService` moves to `core/platform/` (D10).

As a landowner standing at a feeder, I want to drop a point where I am, or
where I press on the map, so that the map shows where each feeder, camera or
bird house is.

**Acceptance criteria**

1. Given the map's FAB "Add", then a sheet "Add to the map" lists "Point at my
   location", "Point at the centre of the map" and the tip "Or long-press the
   map to place a point there." S03-11
   adds "Line" and "Area" to it, and S03-12 adds "Property boundary" ("Edit
   property boundary" when there is one). S03-8 AC6's card gets the button "Add
   a point", which opens the same sheet. [widget]
2. Given "Point at my location", then `LocationService.currentPosition()` is
   asked once, with a 30-second timeout, while "Finding your position…" shows.
   The feature form then opens with the point at that position and "Accurate to
   about 26 ft". Given an accuracy worse than 100 ft (30.48 m), the warning
   "Your position is only accurate to about 160 ft. Long-press the map to place
   the point exactly, or save it here anyway." shows, and saving is still
   allowed. [widget, with a fake location service]
3. Given the location result is:
   - permission denied: "Location is off for Wildlife Plan Tracker. Allow it in
     Android Settings, or long-press the map to place the point.";
   - location turned off on the phone: "Turn on location in Android's quick
     settings, or long-press the map to place the point.";
   - a timeout: "Couldn't find your position. Try again in the open, or
     long-press the map."
   Each shows in a snackbar, and nothing is saved. The permission is asked the
   first time a position is needed, never at start-up. [widget, with a fake
   location service]
4. Given a long-press on the map, then the feature form opens for a point at
   that spot, with its coordinates and no accuracy line. Given "Point at the
   centre of the map", then the sheet closes, a crosshair marks the map's
   centre with the bar "Move the map to put the crosshair on the spot" and the
   buttons "Cancel" and "Place point" (56 dp), and "Place point" opens the
   form for a point at the camera's centre (S03-8 AC3), with no accuracy
   line. (Added on 2026-11-30.) [widget, with the fake surface]
5. Given the feature form, then it has:
   - "Type": the types of the feature's kind (for a point, the 8 point types);
   - "Name": once a type is chosen, its default name (S03-6 AC9). The name
     follows the type until the user edits it;
   - "Activity": "No activity" and the 7 activities, preset to the type's
     suggested activity, or to "No activity" when the type has none (O10,
     Q100). Like the name, it follows the type until the user changes it,
     and before a type is chosen it is "No activity". (Changed on 2026-12-01
     (observation 188): the developer's choice 1, which QA agreed with.) "No
     activity" shows a grey swatch (section 1);
   - "Practice": "None", then the practices of the version in effect today
     under the chosen activity that apply this year, in plan order. With "No
     activity", only "None". Changing Activity clears a practice under another
     activity. (O18, 2026-11-30.) A feature's stored practice that isn't in
     that list (S03-10 AC4) is listed last, with its description from the
     latest version that has it, and selected; the field is highlighted with
     S03-6 AC10's caution advice under it, and Save keeps the practice;
   - "Notes";
   - for a point, its coordinates, e.g. "30.75102, -98.67541", and, for a GPS
     point, its accuracy.
   The section 1 rules apply, checked as the user types (S02-7). [widget]
6. Given Save, then the feature is stored (S03-7), appears on the map with its
   icon on its activity's colour (grey with no activity), and the snackbar
   says "Feeder 4 added". [widget]
7. Given the form with sample data, then it and the "Add to the map" sheet pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
8. Given a phone in airplane mode outdoors, when "Point at my location" is used,
   then a position is found and the point is saved and shown, over cached or
   blank imagery. After the app is force-stopped and reopened, it is still
   there. [manual, Needs device]

**Notes for the developer**

- `core/platform/location_service.dart` (changed on 2026-11-30 from
  `core/location/`: platform plugins sit behind interfaces in
  `core/platform/`, D10): the `LocationService` interface,
  `Future<LocationResult> currentPosition({Duration timeout})`, with the
  results position (latitude, longitude, accuracy in metres), permission
  denied, permission denied for good, location off and timeout. The
  implementation uses `geolocator` (approved in CLAUDE.md); tests use a fake.
  Ask for one fix at a time and never open a position stream (NFR-8, Q55).
- Android: `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`, and no
  background location. Follow geolocator's Android setup for the installed
  version.
- Files: `features/map/add_sheet.dart` and `feature_form_screen.dart` (S03-11
  reuses it for lines and areas). The form writes through
  `MapFeatureRepository`.
- The crosshair (AC4) is a widget over the map at its centre, outside the
  surface; S03-11 reuses it for "Add point". The point is S03-8 AC3's camera
  centre, rounded by `GeoPoint` (S03-6 AC1).

**Handoff (developer, 2026-12-01)**

Built on `54373e5`. AC1 to AC7 have tests; AC8 is on the device checklist
below. No criterion changed.

- **Package:** `geolocator` 14.0.1 (publisher baseflow.com, approved in
  CLAUDE.md's "Later sprints" row), with `geolocator_android` 5.2.1 (the
  latest), `geolocator_apple` 2.4.4, `geolocator_platform_interface` 4.4.1,
  `geolocator_web` 4.1.4 and `geolocator_windows` 0.2.5 in the lock file.
  `flutter pub add` chose 14.0.1: 14.0.3 to 14.1.2 add `geolocator_linux`,
  which needs `dbus` below 0.8 and would move `dbus` back from 0.8.1, which
  `file_picker_linux` and `flutter_local_notifications_linux` use. The
  Android code is the same either way.
- **Android:** `AndroidManifest.xml` declares `ACCESS_FINE_LOCATION` and
  `ACCESS_COARSE_LOCATION` (the user may allow precise or approximate), and
  no `ACCESS_BACKGROUND_LOCATION` or `FOREGROUND_SERVICE_LOCATION` (NFR-8).
  geolocator_android 5.2.1 builds against `compileSdk` (the app's is 37) and
  brings `play-services-location` 21.2.0. Its own manifest declares a
  `GeolocatorLocationService` of type `location`, which the plugin binds to
  but only starts for position streams with a foreground notification; the
  app never opens a stream, so I left it as the plugin ships it rather than
  remove it with `tools:node="remove"` without a phone to check. No Android
  SDK here: CI's APK build is the first check of the manifest merge.
- **What changed:**
  - `core/platform/location_service.dart` (S03-8's file):
    `GeolocatorLocationService`, the default of `locationServiceProvider`.
    Each call: location off → `LocationOff`; check the permission and, only
    if it is `denied`, ask once (so the prompt comes the first time a
    position is needed, never at start-up); `denied` or `unableToDetermine`
    → `LocationPermissionDenied`, `deniedForever` →
    `LocationPermissionDeniedForever`; then one `getCurrentPosition` with
    `timeLimit` = the timeout (geolocator cancels the request when it runs
    out). Timeout, disabled-service and permission exceptions map to their
    results; anything else is a timeout, so it never throws. It takes
    geolocator's `GeolocatorPlatform`, so its unit tests use a fake. "Go to
    my location" (S03-8 AC9) now works through it.
  - `core/domain/map/feature_form.dart` (pure): `accuracyLabel` ("Accurate
    to about 26 ft", whole feet with the number format),
    `roughPositionWarning` (worse than `roughPositionMetres`, 30.48 m, the
    same constant as "Logged on site"), `featurePracticeChoices(plans,
    activity, today)` (the version in effect today, the practices that
    apply in today's year, under the activity, in plan order) and
    `unknownFeaturePracticeTitle`.
  - `features/map/add_sheet.dart`: `showAddToMapSheet` and `AddToMapChoice`
    (S03-11 and S03-12 add values); rows 56 dp high.
  - `features/map/crosshair.dart`: `MapCrosshair` (white on a black outline,
    no touches) and `CrosshairBar` (prompt, "Cancel", an action label; 56 dp
    buttons), for S03-11's "Add point" too.
  - `features/map/feature_form_screen.dart`: `FeatureFormScreen.add`
    (property, geometry, optional accuracy) and `FeatureFormScreen.edit`
    (feature id; S03-10 adds its route and "Edit" button). Fields as AC5
    says; checks from `validateFeatureFields` as the user types; advice from
    `featurePracticeAdvice`. Writes through `MapFeatureRepository` (its
    `RowWriter`), then closes with the name; Save stays disabled while the
    form closes, so a quick second tap can't add it twice.
  - `features/map/map_screen.dart` (S03-8's file): the FAB "Add", the
    card's "Add a point" (the card moved up to sit above the FAB),
    long-press, "Finding your position…", the crosshair mode (the map's
    buttons sit above the bar while it shows) and the "Feeder 4 added"
    snackbar. One position request at a time: "Add" and "Go to my location"
    wait while either runs.
- **Shared files changed:** `lib/app.dart` (the route),
  `lib/core/app/app_routes.dart` (`AppRoutes.newMapFeature`,
  `/map-features/new?propertyId=…&geometry=<GeoJSON>&accuracy=<m>`; guarded
  and made current first like `/log/new`, F10; a shape that can't be read
  shows "Page not found"), `lib/core/platform/location_service.dart`,
  `lib/features/map/map_screen.dart`, `android/app/src/main/AndroidManifest.xml`,
  `pubspec.yaml`, `pubspec.lock`. No test of another story changed;
  `test/support/` is unchanged (my fakes subclass `FakeLocationService`).
- **Choices worth checking (no criterion changed):**
  1. *Name and activity follow the type* until the user changes each one
     (AC5 says it for the name; I did the same for the activity, so a
     changed type doesn't overwrite a chosen activity). Before a type is
     chosen, the name is blank and Activity is "No activity".
  2. *The stored practice* (O18) is listed last while its activity is
     chosen; changing the activity clears it, and changing back lists it
     again, unselected. The field's outline is the theme's `tertiary`, the
     caution colour of S02-7's warnings, with the advice under it.
  3. *A fix with no accuracy* (geolocator's `hasAccuracy` false), or out
     of range, counts as no fix and shows the timeout message, since the
     100 ft warning and "Logged on site" need an accuracy. Android's fused
     provider always gives one; QA observation 102 (S03-19) is the same
     question for entries.
  4. *Titles:* "New point" ("New line", "New area" for S03-11) and "Edit
     feature"; the location section is headed "Location". The criteria
     don't name them.
  5. *Trimming:* the name and notes are saved trimmed, and blank notes as
     none, as S02-7's lengths count them.
- **Device checklist (AC8, and what only a phone shows):**
  1. CI's APK builds (the manifest merge with geolocator).
  2. Opening the app and the Map tab asks for nothing. The first "Point at
     my location" (or "Go to my location") shows Android's prompt, with
     precise and approximate.
  3. Refuse it: the AC3 message. Refuse again ("Don't ask again"): the same
     message, and no prompt next time; allow it in Android Settings and it
     works.
  4. Location off in quick settings: AC3's message.
  5. Outdoors, a real fix: "Finding your position…", then the form with
     coordinates and an accuracy of, typically, 10 to 50 ft; the point
     sits where you stand on the imagery. With "Approximate" only, the
     warning shows with a large distance and Save still works.
  6. Indoors with no fix: the timeout message after about 30 s, and the
     location icon in the status bar goes away (no stream left running).
  7. AC8: airplane mode outdoors, "Point at my location": a fix, the point
     saved and shown over cached or blank imagery; force-stop, reopen: it
     is still there.
  8. One-handed and in gloves: long-press, the crosshair (visible on light
     and dark imagery), "Cancel" and "Place point".
- **Tests** (53 new, named `S03-9 ACn: …`):
  `test/core/domain/map/feature_form_test.dart` (7),
  `test/core/platform/location_service_test.dart` (11, with a fake
  `GeolocatorPlatform`), `test/android_location_setup_test.dart` (3: the
  package, the permissions, no position stream in `lib/`) and
  `test/features/map/add_point_test.dart` (32, with `FakeMapSurface` and a
  fake location service; AC7 in both themes, including the stored-practice
  advice, the crosshair bar, the card and "Finding your position…").
  `flutter analyze`: no issues. `flutter test`: 3,268 passed and 11
  skipped in UTC; 3,277 passed and 2 skipped with `TZ=America/Chicago`
  (the skips are earlier stories' Central-time and observation tests).
- **Verify** from `app/`: `flutter pub get`, `flutter analyze`,
  `flutter test test/features/map test/core/platform test/core/domain/map
  test/android_location_setup_test.dart`, then `flutter test` and
  `TZ=America/Chicago flutter test`.

**QA (2026-12-01, round 10b)**

- **Failed QA** at `800cc86` on one major defect, D03-140. AC1, AC2, AC3,
  AC5, AC6 and AC7 pass; AC4 fails; AC8 needs a phone (checklist items
  42 to 49). Details: `docs/qa/sprint-03-report.md`, round 10b.
- **D03-140 (major): offline, the banner covers the crosshair** (AC4).
  With "Point at the centre of the map" and the offline banner showing,
  the map is shorter (the bar is under it) and the banner, drawn over
  the crosshair, reaches past the map's centre: covered on a 320 × 568
  dp phone at 1.0x, 1.3x and (in part) 2.0x, on a 360 × 740 phone from
  1.3x, and on a 412 × 915 phone at 2.0x. A drag at the crosshair there
  scrolls the banner instead of moving the map. Offline is the field's
  usual state (AC8 is airplane mode). Fix idea: keep the crosshair's
  area clear while placing (cap the status column above it, a one-line
  offline chip while the bar shows, or the status in the bar), and add
  the crosshair to `map_overlays_layout_test.dart`'s overlap checks.
  QA's 9 skipped tests in `add_point_round10b_qa_test.dart` should then
  pass.
- **QA's probes, passing** (`test/features/map/add_point_round10b_qa_test.dart`,
  12 more): every location result end to end through
  `GeolocatorLocationService` (refused and asked again, refused for good
  with no prompt, location off before any prompt, a fix); a slow fix
  ("Finding your position…" for 29 s, then the timeout message at 30 s,
  one request); a fix with no accuracy or out of range; a fix far from
  the view (saved and in the scene, off screen: observation 181); names
  of 100 and 101 family emoji, trimmed; notes of 2,001 characters
  blocking and blank notes saved as none; a 3,281 ft fix whose warning
  never blocks; the row's UUID v4, stamps and canonical GeoJSON
  (`[-98,30.123457]`); no position asked except by the two buttons, one
  fix each (NFR-8); the form at 2.0x on 320 dp in both themes; "Add to
  the map" at 2.0x.
- **For the analyst:** observations 181 to 188 (a point saved off
  screen, a snackbar over "Add" and the buttons, system Back and a
  long-press while the crosshair shows, a fix arriving on another tab,
  no "Discard?" on the form, the route's `accuracy`, and QA's view of
  the five choices: agreed).
- With QA's tests: `flutter analyze` no issues; `flutter test`
  3,644 passed, 20 skipped in UTC and 3,653 passed, 11 skipped in
  `TZ=America/Chicago`, none failed (9 skips are D03-140's).

**D03-140 fixed (developer, 2026-12-01, with S03-11 and S03-12)**

Built on `7b1cb1b` merged with `sprint-03` at `8f3cdaf` (QA rounds 10b and 11a).
No criterion changed.

- **The fix** (`features/map/map_screen.dart`, `_MapOverlays` and
  `_CardsColumn`): while any tool's bar shows (the crosshair while
  placing a point or drawing, S03-10's "Move", S03-11's shape editing),
  the status column ("Finding your
  position…", the offline banner) is capped at the space above the
  crosshair: half the map's height less 24 dp, the top margin and 8 dp
  to spare. Past that it scrolls within that space, so nothing is drawn
  over the crosshair and a drag at it pans the map.
- **Also needed for the map's buttons.** On a 320 × 568 phone at 2.0x the
  crosshair bar was 260 dp tall and left a 172 dp map, where the three
  map buttons could only lie side by side and "Zoom in" landed on the
  crosshair (QA's test checks the buttons too). Every bar under the map
  (the crosshair bar, "Move"'s, and S03-11's) now takes at most what
  leaves the map 240 dp (`_MapBody.minMapHeight`; at least 40% of the
  body on a body too short for that), and its text scrolls past that
  while its buttons stay whole. `CrosshairBar`'s prompt is now in a
  scroll view for that (`features/map/crosshair.dart`); at 1.0x nothing
  changes.
- **Tests.** QA's 9 tests in `add_point_round10b_qa_test.dart` now run
  (`skip: true` became `skip: false`, nothing else) and pass; they
  failed before the fix. `map_overlays_layout_test.dart` now checks the
  crosshair against the banner and the map's buttons, and a drag at it,
  in S03-11's and S03-12's drawing modes (2 phones, 3 text sizes, both
  themes).
- **QA's `map_overlays_round10b_qa_test.dart`:** its "Move" cases come
  with the main session's fix `1ce9a2b` (in `8f3cdaf`), and pass with this
  fix. S03-11's
  and S03-12's modes are a separate `DrawMode` list in
  `map_overlays_layout_test.dart`, so that test's modes are unchanged.
- **Not built:** observations 181 to 188. S03-11's drawing gives system
  Back and a long-press meanings while *drawing* (Back is Cancel; a
  long-press adds a point), but placing a point is unchanged.

Status: Ready for QA (re-check: D03-140), set at the top of this story.

**QA (2026-12-02, round 12a)**

- **Done** at `d4bdf2c`. **D03-140 is fixed:** round 10b's 9 tests now
  run and pass, and QA's 18 real-surface cases (offline, 320 × 568,
  360 × 740 and 412 × 915 dp, 1.0x, 1.3x and 2.0x text, light and dark)
  find nothing over a 48 dp square at the map's centre, a drag at the
  crosshair pans the map, the bar sits under the map with "Cancel" and
  "Place point" whole at 56 dp, and the prompt scrolls end to end. AC4
  passes; AC1 to AC3 and AC5 to AC7 passed in round 10b; AC8 needs a
  phone (items 42 to 49 and 68).
- Observations 218 and 219 (the banner a scroll away under "Finding your
  position…" on a 320 dp phone at large text; the prompt shows two lines
  at a time at 2.0x): low, the crosshair stays clear.
- Tests: `test/features/map/map_tools_round12a_qa_test.dart`. Details:
  `docs/qa/sprint-03-report.md`, round 12a.
- With QA's tests at `d4bdf2c`: `flutter analyze` no issues; `flutter
  test` 4,579 passed, 13 skipped in UTC and 4,588 passed, 4 skipped with
  `TZ=America/Chicago`, none failed.

---

### S03-10 Feature details, and log entries on the map

Status: Done
Traces: MAP-4 (each feature lists its log entries), MAP-5 (an entry can point to map features, e.g. "Filled feeder 3"; several, O9), LOG-2 (an entry's location), PLN-8 (the practice is linked by its stable key), LOG-9 (changes recorded), CEN-3 (a line's length); map design M1, M3, M6 and M11, D16, D18 and D19, O9, O10 and O12

As a landowner, I want to tap a feeder on the map and see when I last filled
it, and to say where I worked when I log an entry, so that the map and my log
tell the same story.

**Changed on 2026-11-30** by the map design and the owner's answers: an entry
can name several features (O9), saved as `entry_features` links through
`EntryFeatureRepository.setFeatures` (S03-7 AC5, D19), so the picker chooses
several (AC8) and the Entry screen lists them (AC9); the sheet shows a line's
length, "No activity", an area that can't be measured, and a feature whose
shape can't be shown (AC1). AC1, AC7, AC8 and AC9 changed.

**Acceptance criteria**

1. Given a feature is tapped on the map, then a sheet shows:
   - its name, and "<type label> · <activity label>" with the activity's
     colour, or "<type label> · No activity" in grey (O10);
   - its practice's description, or "No practice";
   - its notes, when set;
   - for an area, its acreage ("12.4 acres"), or, for a stored area that
     fails S03-6 AC4 (`areaProblem`), "Can't be measured" with that message
     below it as advice (O12, M11); for a line, its length ("3.18 miles",
     S03-6 AC16); for a point, its coordinates;
   - the buttons "Log work here", "Edit", "Move" (points) and "Delete". S03-11
     adds "Edit shape" for lines and areas, and S03-17 adds a "Photos"
     section.
   Given a feature whose shape can't be read (S03-6 AC2, D16), opened from an
   entry (AC9), then the sheet opens over the map without moving the camera,
   says "Shape can't be shown in this version" in place of the measurement,
   and has no "Move" and no "Edit shape". (Changed on 2026-11-30.) [widget]
2. Given the sheet, then a section "Log entries" lists the entries linked to the
   feature that aren't deleted, latest start date first, as Entries rows
   (S01-11). Tapping one opens the Entry screen (S02-14). With none, it says
   "No log entries yet." [widget]
3. Given a feature linked to practice key K, and the version in effect today
   has no practice with key K (for example, v2 dropped it), then the sheet shows
   K's description from the latest version that has it, followed by "Not in the
   current plan". [widget]
4. Given "Edit", then the feature form (S03-9 AC5) opens with the saved values.
   The type can change only to another type of the same kind. Save updates the
   feature and the map. (Added on 2026-11-30, O18.) Given AC3's feature,
   linked to K under Habitat control while the version in effect today has no
   K (or has it under another activity, or not for this year), then "Practice"
   shows K's description, selected, with S03-6 AC10's advice; renaming the
   feature and tapping Save works, and the feature keeps K. Choosing "None" or
   a listed practice clears the advice. [widget]
5. Given "Move" on a point, then its marker can be dragged. On release, a dialog
   "Move Feeder 4 here?" with "Cancel" and "Move" saves the new position. "Use
   my location" in the sheet moves it to a GPS fix, showing S03-9 AC2's
   accuracy line. [widget, with the fake surface and a fake location service]
6. Given "Delete", then a dialog "Delete Feeder 4?" says "It will be removed
   from the map." With linked entries it adds "Its 3 log entries are kept." It
   has "Cancel" and "Delete", and Delete soft-deletes the feature. (S03-17 adds
   a line for the feature's photos.) [widget]
7. Given "Log work here", then:
   - with a practice that is in the plan for today's year, the log form opens
     for that practice, dated today, with "Location on map" set to the feature;
   - otherwise "Pick a practice" (S01-11) opens, and the form it leads to has
     "Location on map" set to the feature.
   The user can add more features to it (AC8). [widget]
8. Given the entry form, logging or editing (S01-11, S02-14), then it has an
   optional field "Location on map", reading "None" or the linked features in
   section 1's "Linked features" format. Tapping it opens "Choose locations on
   the map" (O9, changed on 2026-11-30 from one feature):
   - first the property's features under the entry's activity, headed by the
     activity's label, then the rest under "Other features" (features with no
     activity included);
   - each group sorted by name, ignoring case, each row a checkbox with its
     type's icon and activity's colour (grey with no activity), checked when
     the feature is linked;
   - deleted features aren't listed, except one the entry is already linked
     to, which is listed last under "Deleted" as "Feeder 4 (deleted)",
     checked; unchecking it removes the link on Save;
   - "Clear all" unchecks everything, and "Done" returns the choice to the
     form.
   Save writes the entry and then `EntryFeatureRepository.setFeatures(entryId,
   featureIds)` (S03-7 AC5) in the same transaction. Linking and unlinking
   are recorded in `changes`, and an entry whose only change is its links
   keeps its `updated_at`. (This adds a field to S01-11's form and S02-14
   AC3.) [widget]
9. Given the Entry screen (S02-14 AC1) of an entry with one feature, then it
   shows "Location on map: Feeder 4". Tapping it opens the Map tab centred on
   the feature, with its sheet open. Given the feature was deleted, then it
   shows "Location on map: Feeder 4 (deleted)", which doesn't open the map.
   Given several features, then it shows "Location on map: Feeder 1, Feeder 2
   and 4 more" (section 1), and tapping it opens a sheet "Places on the map"
   listing each by name (deleted ones with "(deleted)", not tappable); tapping
   a live one opens the Map tab centred on it with its sheet open. (Several
   added on 2026-11-30, O9.) [widget]
10. Given the sheet and the location picker with sample data, then they pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]
11. Given a phone in airplane mode, when a feeder is added, "Filled feeder" is
    logged through "Log work here", and the app is force-stopped and reopened,
    then the entry shows in the feeder's sheet and the Entry screen names the
    feeder. [manual, Needs device]

**Notes for the developer**

- Files: `features/map/feature_sheet.dart`,
  `features/log/map_location_picker.dart`, and the entry form and Entry screen
  changes. Routes: `/map?propertyId=<id>&featureId=<id>` opens the tab
  centred on a feature with its sheet, switching the current property first
  (F10); the log form takes an optional `mapFeatureId` parameter, which
  preselects that one feature.
- The sheet's entries list reads S03-7's `entry_features` links. Entries keep
  counting toward their practice as before, once each, however many features
  they name; the features only say where.
- Two phones each linking a different feature to the same entry will leave
  both links once sync exists (M1). Screens already show every link they
  find.
- The form holds the chosen feature ids in memory and writes them only on
  Save, like its other fields.

**Handoff (developer, 2026-12-01)**

Built on `98a5912` and merged with `1eafa8c` (staged, not committed).
AC1 to AC10 have tests; AC11 is on the device
checklist below. No criterion changed, no package added, no schema change.

- **What changed:**
  - `core/domain/map/feature_details.dart` (pure): section 1's "Linked
    features" (`linkedFeaturesText`, `LinkedFeature`, sorted by name
    ignoring case, " (deleted)"); the sheet's lines (`featureKindLine`,
    `featureMeasure` with `areaProblem`'s message as a caution
    Recommendation, `featurePracticeLine`); `logWorkPracticeKey` (AC7);
    `pickerGroups` (AC8); the dialogs' texts (`deleteFeatureTitle`,
    `deleteFeatureMessage`, `moveFeatureTitle`).
  - Repositories: `MapFeatureRepository.watchForProperty(…,
    includeDeleted:)` and `setGeometry` (Move: every other column as
    stored, so an unknown type stays, D16);
    `EntryFeatureRepository.watchFeaturesForEntry` (live links, deleted
    features included) and `watchEntriesForFeature` (live links and
    entries, latest start date first).
  - `core/data/entry_service.dart`, `EntryService` (D10: a service owns a
    write across repositories) and `entryServiceProvider`: `add` and
    `update` write the entry and then `setFeatures` in one transaction;
    `update` reports `changed` when the entry was stamped or its links
    changed, so a links-only edit says "Entry updated" and keeps
    `updated_at` (the links' rows carry the history, S03-7 AC5).
  - `core/map/feature_badge.dart`: the type's icon in black on the
    activity's disc (grey with none), for the sheet and the picker.
    `core/map/map_scene.dart`: `MapScene.withMovingPoint`.
  - `features/map/feature_sheet.dart` (AC1 to AC4, AC6, AC7): the sheet,
    a `DraggableScrollableSheet` over the map; "Log entries" as
    `EntryTile` rows, each named and marked for its own year.
    `features/map/move_point.dart` (AC5): the bar's texts, the dragged
    point and "Move Feeder 4 here?".
  - `features/map/map_screen.dart` (S03-8's file): taps on a feature open
    the sheet and draw it selected; Move mode; and the route's feature.
    Merged with `1eafa8c` (D03-111's overlay layout): `_MapBody` gains
    `onFeatureTap`, `onMarkerDrag`, `onMarkerDragEnd` and `movingBar`;
    the move bar goes under the map in `_MapBody`'s column, where the
    crosshair bar goes (one or the other), "Add" (`action`) and the empty
    map card (`bottomCard`) step aside while it shows, and "Finding your
    position…" for "Use my location" is the existing status card. The
    sheet is a modal bottom sheet, not an overlay.
    `map_overlays_layout_test.dart` gains a fifth mode, "Move"'s bar (both
    phones, three text sizes, both themes), and a test that the bar coming
    and going keeps the map's surface.
  - `features/log/map_location_picker.dart` (AC8): "Choose locations on
    the map" and the shared texts; the entry form's "Location on map" and
    the Entry screen's line (AC9) with "Places on the map".
- **Shared files changed:** `lib/app.dart` (the Map route passes
  `featureId`; new `/map-features/:featureId/edit`; `/log/pick`,
  `/log/unplanned` and `/log/new` take `mapFeatureId`),
  `lib/core/app/app_routes.dart` (`mapFeature`, `editMapFeature`,
  `logPickAt`, `logUnplannedAt`, `mapFeatureId` on `logPractice` and
  `logUnplannedWork`), `lib/core/data/providers.dart`, both repositories
  above, `lib/core/map/map_scene.dart`, the entry form
  (`features/log/entry_form_screen.dart`: the field, last after Notes,
  and Save through `EntryService`; `EditEntryScreen` waits for the links),
  the Entry screen (`entry_screen.dart`: the line after "Plan version"),
  `entry_providers.dart`, `pick_practice_screen.dart`,
  `unplanned_activity_screen.dart`, `features/map/map_screen.dart`,
  `test/support/fake_map_surface.dart` (`dragMarker`, `endMarkerDrag`),
  and `test/features/map/map_overlays_layout_test.dart` (extended with
  the Move mode; no existing check weakened).
- **Choices worth checking (no criterion changed):**
  1. *"Use my location" in the sheet (AC5).* "Move" closes the sheet and
     shows a bar in its place, as the crosshair does: "Drag Feeder 4 to
     its new place, or use your location.", "Cancel" and "Use my
     location". Both a drag and a fix lead to "Move Feeder 4 here?",
     which shows the coordinates and, for a fix, S03-9 AC2's accuracy
     line and its 100 ft warning. "Cancel" in the dialog puts the point
     back and keeps moving; the bar's "Cancel" ends it.
  2. *"The current plan" (AC3)* is the version in effect today with the
     practices that apply this year, the same list the feature form
     offers (S03-9 AC5), so the sheet and the form's advice agree. A
     practice limited to other years also reads "Not in the current
     plan"; one no version has is "A practice no longer in any plan".
  3. *The sheet stays open* under "Edit" and "Log work here", and shows
     the saved changes and the new entry when they close; "Log work
     here" then says "Entry saved". "Delete" closes it. One entry is
     "Its 1 log entry is kept."
  4. *The route* `/map?propertyId=…&featureId=…`: once handled, the tab's
     location becomes `/map?propertyId=…`, so asking for the same feature
     again (from the entry, after closing the sheet) opens it again, and
     coming back to the tab doesn't. A deleted feature, or another
     property's, opens nothing. A feature with no readable shape opens
     its sheet without moving the camera; a point is centred at zoom 17
     and a line or area fitted.
  5. *The picker:* a deleted linked feature stays listed (unchecked)
     until "Done"; leaving without "Done" keeps the form's earlier
     choice. On Save, ids that aren't the form's property's features are
     dropped (a `mapFeatureId` from another property's route never
     reaches `setFeatures`, which refuses it anyway, Q110).
  6. *Unknown values (D16, QA observation 143):* the form's Save goes
     through `MapFeatureRepository.update`, which keeps a stored type
     while the chosen type is the one it reads as, and the stored shape
     when none is given. Tested through the sheet's "Edit" with a
     `feeder` on a polygon and a `windmill` with a `GeometryCollection`.
- **Device checklist (AC11, and what only a phone shows):**
  1. AC11: airplane mode; add a feeder; "Log work here", "Filled
     feeder", Save; force-stop and reopen: the entry is in the feeder's
     sheet and the Entry screen says "Location on map: Feeder 1".
  2. Tap a feeder, a line and an area on real imagery: the right sheet
     opens and the feature is drawn selected; a small plot inside a
     pasture takes the tap.
  3. "Move": drag the marker with a finger (and a glove); the dialog on
     release. "Use my location" outdoors.
  4. From an entry, "Location on map": the Map tab opens centred on the
     feature with its sheet; Back from there.
- **Tests** (85 new, named `S03-10 ACn: …`; 13 of them in
  `map_overlays_layout_test.dart`):
  `test/core/domain/map/feature_details_test.dart` (21),
  `test/core/data/entry_service_test.dart` (11),
  `test/features/map/feature_sheet_test.dart` (29, AC10 in both themes),
  `test/features/log/map_location_test.dart` (11, AC10 in both themes),
  with `test/support/feature_helpers.dart`. On the merge with `1eafa8c`:
  `flutter analyze` no issues; `flutter test` 3,625 passed and 11 skipped
  in UTC, and 3,634 passed and 2 skipped with `TZ=America/Chicago`
  (earlier stories' skips), none failed.
- **Verify** from `app/`: `flutter analyze`; `flutter test
  test/features/map test/features/log test/core/data/entry_service_test.dart
  test/core/domain/map`; then `flutter test` and
  `TZ=America/Chicago flutter test`.

**QA (2026-12-01, round 11a)**

- **Failed QA: D03-151 (minor); D03-140 (major, S03-9's) extended to
  "Move"'s bar.** AC1 to AC4 and AC6 to AC10 pass; AC5 fails; AC11 needs
  a phone (checklist items 50 to 54).
- **D03-151:** with a rough fix, "Move Feeder 4 here?" shows S03-9 AC2's
  warning, "…Long-press the map to place the point exactly, or save it
  here anyway.", but a long-press does nothing while moving and the
  button is "Move". It needs a Move-specific text (for example "Drag the
  point to place it exactly, or move it here anyway.").
- **D03-140, extended:** offline, the banner covers the point being moved
  in the same 6 of 9 phone and text-size cases as the crosshair (the
  point is at the map's centre when opened from an entry or fitted). The
  D03-140 fix should keep the centre clear while either bar shows; QA's
  9 skipped tests in `feature_sheet_round11a_qa_test.dart` check it.
- **Passed probes:** "Its 1 log entry is kept." (deleted entries not
  counted); a long-press while moving does nothing; 100 ft exactly gives
  no warning; an unknown `windmill` with an over-long stored name dragged
  and moved keeps every other column, with one `changes` row (D16,
  S03-31 AC8); another property's, a deleted or a made-up `featureId`
  opens nothing and resets the route; coming back to the tab doesn't
  reopen; `EntryService.add` rolls back on a refused link; D19's link
  rows are reused on relink and a links-only edit never stamps the
  entry; "Places on the map" at 2.0x on 320 dp in both themes; Move's
  bar passes round 10b's overlay checks (with the coordinator's
  `1ce9a2b`, applied in QA's worktree). **Observation 143 closed.**
- QA's tests: `test/features/map/feature_sheet_round11a_qa_test.dart` (23:
  13 pass, 10 skipped for D03-151 and D03-140). Details:
  `docs/qa/sprint-03-report.md`, round 11a.

**D03-140 (extended to "Move") and D03-151 fixed (developer, 2026-12-01, with S03-11 and S03-12)**

Built on `sprint-03` at `8f3cdaf`. No criterion changed.

- **D03-140, "Move"'s bar** (`features/map/map_screen.dart`). The map's
  centre now stays clear while *any* tool's bar shows, not only the
  crosshair's: the status column ends above a 48 dp square at the centre,
  where "Move" starts the point (and where S03-11's crosshair is), and
  scrolls within that space. The bar itself takes at most what leaves the
  map 240 dp (see the D03-140 note under S03-9), so the map's buttons stay
  at its right edge, clear of the centre. QA's 9 tests "QA S03-10 AC5
  (D03-140): … the banner leaves the point being moved uncovered" now run
  (`skip: true` became `skip: false`) and pass; 6 failed without the
  change.
- **D03-151** (`core/domain/map/feature_details.dart`,
  `features/map/move_point.dart`). "Move Feeder 4 here?" shows its own
  warning beyond 100 ft, `moveRoughPositionWarning`: "Your position is
  only accurate to about 160 ft. Drag the point to place it exactly, or
  move it here anyway." (QA's suggested wording; the analyst may want to
  word it). S03-9 AC2's `roughPositionWarning` is unchanged. QA's test
  "QA S03-10 AC5 (D03-151): …" now runs and passes; new
  `test/core/domain/map/move_warning_test.dart` (3), which failed before.
- **Verify:** `flutter test test/features/map/feature_sheet_round11a_qa_test.dart
  test/core/domain/map/move_warning_test.dart`. On a phone: checklist
  item 3 above, offline, with large text.

Status: Ready for QA (re-check: D03-140, D03-151), set at the top of this
story.

**QA (2026-12-02, round 12a)**

- **Done** at `d4bdf2c`. **D03-151 is fixed:** "Move Feeder 4 here?" with
  a rough fix says "…Drag the point to place it exactly, or move it here
  anyway."; QA's round 11a test and `move_warning_test.dart` pass.
  **D03-140 for "Move" is fixed:** round 11a's 9 tests now run and pass,
  and QA's 18 real-surface cases (3 phones, 3 text sizes, both themes,
  offline) find the point at the centre uncovered and drag it with a real
  gesture to "Move Feeder 4 here?". AC5 passes; the rest passed in round
  11a; AC11 needs a phone (items 50 to 54).
- Tests: `test/features/map/map_tools_round12a_qa_test.dart`. Details:
  `docs/qa/sprint-03-report.md`, round 12a.
- With QA's tests at `d4bdf2c`: `flutter analyze` no issues; `flutter
  test` 4,579 passed, 13 skipped in UTC and 4,588 passed, 4 skipped with
  `TZ=America/Chicago`, none failed.

---

### S03-11 Lines and areas: draw by tapping, rectangle and circle tools, and edit shapes

Status: Done
Traces: MAP-3 (draw lines and areas by tapping points), MAP-2 (line and area types), MAP-6 (acreage), MAP-10 and NFR-2 (a shape can be walked with GPS and no imagery), NFR-5 (one-handed, gloves), NFR-8 (one fix per press); the owner's requests of 2026-11-29 (undo, finish and cancel; rectangle and circle tools; moving points; Q50); map design M4, M9 and M11, O12

As a landowner, I want to outline a food plot or trace a fence on the imagery,
so that the map shows each treated area and its size.

**Changed on 2026-11-30** by the map design (3.4, section 6) and O12: a
crosshair with "Add point" and "Add my position" add points as well as taps
(AC1); double-tap zoom is off while drawing or editing (AC1); crossing edges
block in the drawing tools as a data validation (AC2, AC6, O12), checked for
the two moved edges while a handle is dragged and in full on Save (AC6); the
device check adds walking a shape with GPS and gloved use (AC9). AC1, AC2,
AC6 and AC9 changed.

**Acceptance criteria**

1. Given "Line" or "Area" in the add sheet, then drawing starts. A bar at the
   bottom says "Tap the map to add points" and has "Undo" (tooltip "Undo last
   point", disabled with no points), "Cancel" and "Finish". Each tap adds a
   point, shown as a handle and joined to the others by a preview: open for a
   line, closed for an area. For an area, the bar shows its acreage as it
   grows, and for a line its length (S03-6 AC16). Added on 2026-11-30:
   - a crosshair marks the map's centre (S03-9's), and "Add point" (56 dp)
     adds a point there, so a point can be placed exactly with one thumb;
   - "Add my position" adds a point from one GPS fix (`LocationService`,
     30-second timeout), with S03-9 AC2's accuracy line, and its warning
     beyond 100 ft, which never blocks; S03-9 AC3's messages show on failure;
   - taps on the map still add points;
   - double-tap zoom is off while drawing or editing, so a tap is a tap at
     once and a quick second tap elsewhere adds a point instead of zooming.
   [widget, with the fake surface and a fake location service]
2. Given "Finish", then it is enabled from 2 points for a line and 3 for an
   area, and runs S03-6 AC3 or AC4, including the 2,000-point limit. An error
   shows in the bar, e.g. "The area's edges cross. Move a point so they
   don't.", and drawing goes on: crossing edges block here as a data
   validation (O12). Otherwise the feature form (S03-9 AC5) opens with the 4
   line types (with "Other line") or the 5 area types and, for an area, its
   acreage. [widget]
3. Given "Undo", then the last point is removed, and repeated Undo removes them
   all. Tapping the same spot twice adds one point (S03-6 AC3). [widget]
4. Given "Cancel" with points, then a dialog "Discard this drawing?" has "Keep
   drawing" and "Discard". With no points, drawing ends at once. System back
   does the same as Cancel. [widget]
5. Given an area, then the bar has a `SegmentedButton` "Points", "Rectangle" and
   "Circle" (Q50). Switching with points drawn asks AC4's question first.
   - Rectangle: "Tap one corner, then the opposite corner." The second tap
     shows S03-6 AC6's rectangle, and Finish opens the form.
   - Circle: "Tap the centre, then a point on its edge." The second tap shows
     S03-6 AC7's 64-point polygon, and Finish opens the form.
   Their errors show in the bar. Both are saved as ordinary areas. [widget]
6. Given "Edit shape" on a line or area (S03-10 AC1), then a handle shows on
   each point and can be dragged. The shape and the acreage (or length)
   update as it moves. While a handle moves, only the two edges that meet at
   it are checked, and a crossing shows in the bar without ending the drag.
   "Undo" undoes the last move. "Save" runs the full S03-6 AC3 or AC4 and
   saves, once, as one change (S03-7 AC17). "Cancel" puts the shape back. A
   rectangle or circle area edits like any other area. A stored area that
   crosses (from another phone or an import, S03-10 AC1) can be fixed here,
   and saves once it passes. An area of several parts or with holes has no
   "Edit shape" this sprint (Q103). (Changed on 2026-11-30.) [widget, with
   the fake surface]
7. Given saved lines and areas, then they show in their activity's colour
   (S03-8 AC4), and tapping one opens its sheet (S03-10). [widget]
8. Given the drawing bar and the form with sample data, then they pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
9. Given a phone, when a fence is drawn as a line and a food plot as an area by
   tapping, a rectangle and a circle are drawn, and a point of the food plot is
   moved, then each saves and shows. A field of known size measures within
   about 2% of it. Drawing works one-handed. Added on 2026-11-30: in airplane
   mode over blank imagery, an area is drawn by walking its corners and
   pressing "Add my position" at each, and saves with a plausible acreage; a
   handle is moved with a gloved hand; "Add point" with the crosshair places a
   point where intended. [manual, Needs device]

**Notes for the developer**

- Files: `features/map/drawing/` (the drawing state as a small pure class, so
  Undo, Finish, the tools and each way of adding a point are one call each and
  unit-testable without the map, plus the bar widget) and the vertex editing
  mode.
- The map's gestures still pan and zoom while drawing. Only taps, "Add point"
  and "Add my position" add points. Rotation is off (S03-8 AC3).
- Handles are markers with a 20 dp dot in a 48 dp target on flutter_map's own
  layers, dragged through the surface's `onVertexDrag` (S03-8 AC3). No
  drawing plugin (M9): the candidates would move latlong2 back below 0.10 and
  need the owner's approval.
- The shape being edited is its own layer, redrawn as a handle moves; the
  layers under it don't rebuild (map design, 3.7). The one-vertex check takes
  well under a millisecond at 2,000 points; the full check (about 32 ms on
  the architect's host) runs on Finish and Save only.
- Each "Add my position" press is one fix, never a stream (NFR-8, Q55).
- Adding or removing single points on a saved shape isn't in this story: only
  moving them (section 3).

**Handoff (developer, 2026-12-01)**

Built on `7b1cb1b` (S03-10), merged with `sprint-03` at `8f3cdaf`, with
S03-12, D03-140 and D03-151 in the same batch. AC1 to AC8 have tests; AC9 is on the device
checklist below. No criterion changed, no package, no schema change.

- **What changed.**
  - `core/domain/map/drawing.dart` (pure): `Drawing` (target line, area
    or boundary; tool points, rectangle or circle; `add`, `undo`,
    `withTool`, `canUndo`, `canFinish`, `shape`, `acres`, `metres`,
    `finish`), `ShapeEdit` (`drag(index, to, start:)`, `undo`, `acres`,
    `metres`, `changed`, `save`), `canEditShape` and the prompts. Each way
    of adding a point (tap, long-press, "Add point", "Add my position") is
    one call to `add`.
  - `core/domain/map/geometry.dart`: `movedVertexCrosses(ring, index)` (the
    two edges at a moved point against the others, with S03-6's 1 cm touch
    tolerance, observation 141) and `unvalidatedAcres` (the same plane and
    shoelace as `areaAcres`, D18, without the full check, for the readout
    while a handle moves; `areaAcres` now calls it).
  - `core/map/map_scene.dart`: `SceneSketch`, `MapScene.sketch`,
    `withSketch`, `hiding`, `sketchId`, `boundaryId`; `withMyLocation`
    and `withSketch` share the other layers' lists.
  - `core/map/map_surface.dart` and `surface/flutter_map_surface.dart`:
    the sketch as its own layer; with no `onFeatureTap` (while drawing) a
    tap on a feature is a tap on the map; a handle with no `onVertexDrag`
    lets the map pan; the boundary's and features' layer widgets are kept
    while only the sketch or handles change (map design 3.7); S03-12's
    boundary tap band; and the flutter_map workaround below.
  - `features/map/drawing/drawing_bar.dart` (`DrawingBar`, `ShapeEditBar`,
    `DrawingTexts`) and `drawing_scene.dart` (sketch and handles).
  - `features/map/map_screen.dart`: drawing and editing modes, system Back
    as Cancel while either runs (`PopScope`), Finish to the feature form
    (`/map-features/new`, unchanged), Save of a shape through
    `MapFeatureRepository.setGeometry` (one write, so one `changes` row,
    S03-7 AC17).
  - `features/map/add_sheet.dart` ("Line", "Area", and S03-12's row),
    `feature_sheet.dart` ("Edit shape"), `feature_form_screen.dart` ("Size":
    an area's acreage, a line's length).
  - `core/map/map_crosshair.dart`: `MapCrosshair` moved from
    `features/map/crosshair.dart` (which re-exports it), so S03-29's
    "Place on map" in `features/properties/` can use it (D10).
- **A flutter_map 8.3.2 bug, worked around.** Switching double-tap zoom on
  a map already on screen leaves it deaf to taps: its tap detector
  restarts its stream only when a future completes, and that future
  completes when the map is disposed. AC1 turns double-tap zoom off while
  drawing, so on a phone no tap would have added a point. The fake
  surface can't show this. `FlutterMapSurface` now mounts a new
  `FlutterMap` with a new `MapController` at the same camera when the
  flag changes; the surface's state, the layers and the camera are kept.
  Test: `flutter_map_surface_drawing_test.dart` "taps still reach the map
  after double-tap zoom is switched…" (fails without the workaround).
  Worth re-checking whenever flutter_map is upgraded.
- **Choices worth checking (no criterion changed).**
  1. *Where the state lives.* The notes put the drawing state in
     `features/map/drawing/`; it is in `core/domain/map/drawing.dart` so the
     purity checks cover it, and only the bar and scene helpers are in
     `features/map/drawing/`.
  2. *The bar.* Prompt; the acreage or length so far ("264.3 acres",
     "Can't be measured" while the edges cross); the last GPS point's
     accuracy and S03-9 AC2's warning; the error; for areas the
     `SegmentedButton`; "Undo" (labelled, tooltip "Undo last point"), "Add
     my position" and "Add point" (56 dp); then "Cancel" and "Finish"
     (56 dp), which stay in view while the rest scrolls on a small phone.
     The bar takes at most what leaves the map 240 dp (D03-140).
  3. *A long-press while drawing adds a point*, as a tap does (no point
     form). S03-9 AC2's warning, reused as AC1 asks, says "Long-press the
     map to place the point exactly, or save it here anyway", which reads
     oddly while drawing: the analyst may want a drawing wording.
  4. *"Add my position"* centres the map on the new point at the current
     zoom, so a walked shape stays in view.
  5. *Rectangle and circle.* A second tap the tool refuses is left out,
     with its message; once the shape is made, a further tap replaces the
     second corner (or edge point).
  6. *Leaving the feature form unsaved* (Back) returns to the drawing with
     its points.
  7. *Editing.* "Undo" takes back one drag. A stored area that fails S03-6
     AC4 shows the message in the bar when editing starts. While a handle
     moves only its two edges are checked, so a crossing between other
     edges can leave the bar without a message until Save, whose full
     check catches it (tested). "Cancel" and Back put the shape back with
     no question (AC6 says only "puts the shape back"). Save with nothing
     moved writes nothing.
  8. *While drawing or editing*, features and the boundary don't open (a
     tap adds a point, or does nothing while editing), "Add" steps aside,
     and the crosshair shows only while drawing.
- **Shared files changed:** `features/map/map_screen.dart`,
  `core/map/map_surface.dart`, `core/map/surface/flutter_map_surface.dart`,
  `core/map/map_scene.dart`, `features/map/crosshair.dart`,
  `features/map/add_sheet.dart`, `features/map/feature_sheet.dart`,
  `features/map/feature_form_screen.dart`, `test/support/fake_map_surface.dart`
  (`dragVertex`, `tapBoundary`), `test/features/map/map_overlays_layout_test.dart`
  (drawing and editing modes added, nothing weakened). Not `app.dart` or
  `app_routes.dart`; no photo code.
- **Device checklist (AC9, and what only a phone shows):**
  1. Draw a fence as a line and a food plot as an area by tapping; draw a
     rectangle and a circle; move a point of the food plot. Each saves and
     shows in its activity's colour.
  2. A field of known size measures within about 2% of it.
  3. One-handed: tap points, "Add point" with the crosshair (it places the
     point where intended), Undo, Finish.
  4. Airplane mode over blank imagery: walk an area's corners pressing "Add
     my position" at each; it saves with a plausible acreage. One fix per
     press: the location icon goes after each.
  5. Move a handle with a gloved hand; the map doesn't pan with it.
  6. Taps add points straight away (no 250 ms wait) and a quick second tap
     elsewhere adds a point, not a zoom; after Cancel, double-tap zooms
     again (the workaround above).
  7. With the seeded 2,000-point boundary (S03-8 AC16): edit it and drag a
     handle; record the slowest frames.
- **Tests** (named `S03-11 ACn: …`): `test/core/domain/map/drawing_test.dart`
  (40, one of them S03-12's), `test/core/map/flutter_map_surface_drawing_test.dart`
  (11, three of them S03-12's), `test/features/map/draw_shapes_test.dart`
  (52), `test/features/map/drawing/drawing_scene_test.dart` (7, two of
  them S03-12's), and in `map_overlays_layout_test.dart` 48 layout cases
  over the drawing and editing modes (2 phones, 3 text sizes, both
  themes, with S03-12's boundary mode) and 4 "the surface is kept" tests.
- **Verify** from `app/`: `flutter analyze`; `flutter test
  test/core/domain/map test/core/map test/features/map`; then `flutter
  test` and `TZ=America/Chicago flutter test`.
- **Results** (the whole batch, S03-11, S03-12, D03-140 and D03-151, on
  `8f3cdaf`): `flutter analyze` no issues; `flutter test` 4,329 passed,
  15 skipped in UTC and 4,338 passed, 6 skipped with
  `TZ=America/Chicago`, none failed. The skips are earlier stories'
  (Central-time tests, and D03-150's 2 for S03-15); none is this batch's.

**QA (2026-12-02, round 12a)**

- **Done** at `d4bdf2c`. AC1 to AC8 pass; AC9 needs a phone (items 61 to
  65). Details: `docs/qa/sprint-03-report.md`, round 12a.
- **The flutter_map 8.3.2 workaround is needed and kept the camera:** in a
  scratch copy of `app/`, without the remount the developer's regression
  test and QA's fail (taps go deaf), and without the camera restore the
  map jumps to Texas. QA's end-to-end test on the Map tab with the real
  surface: real taps add points at once, a quick second tap adds a point
  rather than zooming, a tap on the crosshair adds one, and after Cancel
  the camera is where it was and a double tap on imagery zooms.
- **QA's probes, passing:** the one-vertex check agrees with Save's full
  check on 3,000 random moves; observation 141's 1 cm (a point exactly on
  an edge blocks, 11 cm off doesn't); a crossing between edges the drag
  doesn't touch is caught on Save, nothing written; exactly 2,000 points
  finish and save in D15's form, 2,001 are refused (domain and screen);
  D18's area and length within 0.01% of the WGS84 ellipsoid's own
  formulas (the sphere is 0.11 to 0.19% off in Texas); circles past 180°
  and the poles refused with D03-110's message, never throwing; Undo after
  a tool's refusal; Back over "Discard this drawing?"; "Edit shape" on an
  unknown `windmill` area (one `changes` row, everything else kept) and an
  unknown line, and never on a Point stored as an area, broken
  coordinates or an unknown geometry; a rectangle edited; the drawing and
  editing bars on 3 phones at 3 text sizes in both themes.
- **D03-160 (minor), found here, not against this story's criteria:** a
  double tap on an area, line, point or the boundary's outline opens its
  sheet instead of zooming (S03-8's feature-tap detectors). One skipped
  test, `flutter_map_surface_round12a_qa_test.dart`.
- **For the analyst:** observations 210 (Q119: a drawing wording), 211 to
  215 and 217 (a handle dropped on its neighbour; a rectangle across 180°;
  the acreage while a crossing elsewhere remains; snackbars over the bars;
  Edit's Cancel and Back don't ask; the form's "Size" check at each
  rebuild), 220 (QA's view of the eight choices: agree, except 7, see
  215) and 221.
- Tests: `test/core/domain/map/drawing_round12a_qa_test.dart` (14),
  `test/features/map/draw_shapes_round12a_qa_test.dart` (7),
  `test/core/map/flutter_map_surface_round12a_qa_test.dart` (3, 1 skipped
  for D03-160) and the drawing and editing cases of
  `test/features/map/map_tools_round12a_qa_test.dart`.
- With QA's tests at `d4bdf2c`: `flutter analyze` no issues; `flutter
  test` 4,579 passed, 13 skipped in UTC and 4,588 passed, 4 skipped with
  `TZ=America/Chicago`, none failed.

---

### S03-12 Property boundary and its acreage

Status: Done
Traces: MAP-6 (draw the property boundary; the app shows its computed acreage), PLN-1 (optional boundary; "one or more" appraisal accounts, so several tracts are possible), PLN-14 and S02-8 (wildlife acres can't exceed total acres), MAP-1; map design M5, M6 and M11, D18, O11 and O12

As a landowner, I want to outline my property and see its acreage, so that the
map frames my land and I can check the acres I entered.

**Changed on 2026-11-30** by the map design and the owner's answers: the
boundary is an area with parts throughout, and its acreage is the sum of the
parts less any holes (M5, D18). The owner's property is one tract (O11), so
the tool draws one part, and there is no "Add another tract" button (section
3); a boundary of several parts that arrives later is still stored, measured
and used for "Logged on site". A boundary that can't be measured offers no
acreage (AC6, O12). AC6 and AC8 changed.

**Acceptance criteria**

1. Given "Property boundary" in the add sheet, or "Draw boundary" on S03-8
   AC6's card, then drawing starts as for an area (S03-11 AC1 to AC5, with the Points, Rectangle and Circle tools). The
   bar says "Tap the map to outline your property". [widget, with the fake
   surface]
2. Given "Finish", then instead of the feature form, a sheet "Property boundary"
   shows "Measures 1,262.4 acres" with "Cancel" and "Save". Save stores it
   (S03-7 AC6), and the map shows it as a white dashed outline and fits the
   camera to it. [widget]
3. Given the boundary was just saved or reshaped, then:
   - with no total acres: a dialog "Use the boundary's acreage?" says "Set
     Hilltop Ranch's total acres to 1,262.4?" with "Not now" and "Use 1,262.4";
   - with total acres that differ by more than 0.05 acre: "Hilltop Ranch's
     total acres is 1,250. The boundary measures 1,262.4 acres." with "Keep
     1,250" and "Use 1,262.4";
   - with total acres within 0.05 acre (0.05 included): no dialog.
   Total acres changes only through "Use". (Reworded on 2026-12-03 to match
   the build, Q117: it said "0.1 acre or more", which left a difference
   between 0.05 and 0.1 acre to neither case.) [widget]
4. Given "Use" would leave wildlife acres above total acres (e.g. 1,300 wildlife
   acres and a 1,262.4-acre boundary), then the dialog instead says "Wildlife
   acres (1,300) would be more than the boundary's 1,262.4 acres. Check both in
   Edit property." with "OK", and nothing changes (PLN-14, S02-8). [widget]
5. Given "Use", then total acres is stored rounded to one decimal place, the
   property's `updatedAt` is stamped, and Edit property shows it. S02-8's
   minimum-acreage helper is worked out again. [widget]
6. Given the boundary is tapped, then a sheet "Property boundary" shows
   "Measures 1,262.4 acres", "Total acres: 1,250" (or "Total acres: Not set"),
   and the buttons "Edit shape" (S03-11 AC6, followed by AC3's offer when the
   acreage changes), "Use as total acres" (when AC3 would offer it) and "Delete
   boundary". Given a stored boundary that fails S03-6 AC4 (`areaProblem`),
   then it reads "Measures: Can't be measured" with the message as advice,
   offers no "Use as total acres", and "Edit shape" can fix it (O12). Given a
   boundary of several parts, then the acreage is their sum, and "Edit shape"
   isn't offered this sprint (Q103). (Changed on 2026-11-30.) [widget]
7. Given "Delete boundary", then a dialog "Delete the property boundary?" says
   "Total acres stays as it is." with "Cancel" and "Delete". Delete clears it,
   and the camera fits the features instead. [widget]
8. Given a boundary, then filters never hide it, it has no activity (and isn't
   shown with "No activity"'s grey), and it isn't offered in "Choose locations
   on the map" (S03-10 AC8). [widget]
9. Given a phone, when the boundary is drawn over the imagery, then its acreage
   is close to the appraisal district's acreage for the property, and drawing
   it in airplane mode over cached imagery works. [manual, Needs device]

**Notes for the developer**

- Reuse S03-11's drawing and shape editing with a boundary mode that saves
  through `PropertyRepository.setBoundary(propertyId, area)` (S03-7 AC6),
  passing an area of one part.
- Rounding: `areaAcres` rounded to one decimal place, as shown. The offer
  compares that rounded value with total acres. The area is measured on the
  WGS84 ellipsoid (S03-6 AC5, D18): the sphere of 2026-11-29 would have read
  about 2.4 acres high on 1,262.4 acres in south Texas, and told a surveyed
  boundary that its correct acreage looks wrong.
- "Delete boundary" sets `properties.boundary` to null, whatever its parts.
- Two tracts in one property are expected (PLN-1). If the owner later asks
  for "Add another tract" (O11), it draws one more part and adds "Delete this
  tract" on a tapped part, with no data change.

**Handoff (developer, 2026-12-01)**

Built with S03-11 in one batch. AC1 to AC8 have tests; AC9 is on the
device checklist below. No criterion changed, no package, no schema
change.

- **What changed.**
  - `core/domain/map/boundary.dart` (pure): `boundaryAcresOffer` (none,
    `UseBoundaryAcres`, or `WildlifeAcresTooHigh`), `roundAcres`,
    `boundaryAcresNumber` ("1,262.4").
  - `core/data/repositories/property_repository.dart`: `setTotalAcres`
    ("Use"): rounds to one decimal place and writes through `update`, so
    the property is stamped, every other field kept, and S02-8's rule
    (wildlife acres not above total acres) is checked below the screen too
    (D11).
  - `features/map/boundary_sheet.dart`: Finish's sheet "Property boundary"
    (AC2), the boundary's sheet (AC6, AC7), `useBoundaryAcres` (AC3 to AC5)
    and `confirmDeleteBoundary`.
  - `features/map/map_screen.dart`: drawing the boundary (S03-11's tools,
    `DrawingTarget.boundary`), Save through `PropertyRepository.setBoundary`
    and the camera fitted to it, the offer, "Edit shape" through S03-11's
    `ShapeEdit` with the offer after it when the rounded acreage changed,
    and, after "Delete boundary", the camera fitted to the features.
    The card's "Draw boundary"; the add sheet's "Property boundary", or
    "Edit property boundary" when there is one.
  - The real surface takes a tap within 24 dp of the boundary's outline
    (`MapSurface.onBoundaryTap`, a transparent 48 dp band); a feature on
    top takes the tap first.
- **Choices worth checking (no criterion changed).**
  1. *Tapping the boundary* means its outline, not anywhere inside it: the
     boundary covers the whole property, so a tap anywhere inside would
     open it for every tap on blank imagery. "Edit property boundary" in
     the add sheet opens the same sheet, so it can always be reached.
  2. *Between 0.05 and 0.1 acre apart* (AC3 names neither case), the offer
     is made: it is skipped only within 0.05 acre (0.05 included).
  3. *"Use as total acres"* on the sheet applies at once (the button is
     the choice), or shows AC4's dialog. Its dialogs, and AC3's second
     case, keep AC3's title "Use the boundary's acreage?".
  4. *After a reshape*, the offer comes only when the rounded acreage
     changed (AC6 "when the acreage changes"), still by AC3's rules.
  5. *A boundary under 0.05 acres* offers nothing: total acres must be
     more than 0 (S02-8).
  6. *"Cancel" on Finish's sheet* goes back to the drawing.
  7. *A stored boundary this version can't read* (D16) isn't drawn, so it
     can't be tapped; "Edit property boundary" opens its sheet, which says
     "Shape can't be shown in this version" and offers only "Delete
     boundary".
  8. *AC5's "S02-8's minimum-acreage helper is worked out again"*: it is
     worked out from the form's fields whenever Edit property opens,
     nothing is stored; the test opens Edit property and finds the new
     total and no limit error.
- **For S03-29 batch 2 (not built):** `setBoundary`, `clearBoundary` and
  `setTotalAcres` never touch `map_point` (tested); after "Delete boundary"
  the property reads as having no boundary, so `propertyMapPoint` will fall
  back to the placed point. `MapCrosshair` is in `core/map/` for "Place on
  map". Its start ("where S03-8's Map tab starts") needs the camera target,
  which `features/map/map_data.dart` works out; the pure parts
  (`cameraTarget`, `readBoundary`) are already in `core/domain/map/`.
- **Device checklist (AC9):**
  1. Draw the boundary over the imagery: its acreage is close to the
     appraisal district's for the property; "Use" fills total acres.
  2. The same in airplane mode over cached imagery.
  3. Tap the dashed outline (with a finger and a glove): the sheet opens;
     a tap inside, away from the outline, doesn't.
  4. "Edit shape" and "Delete boundary"; the camera fits the features
     after the delete.
- **Tests** (named `S03-12 ACn: …`): `test/features/map/boundary_test.dart`
  (33), `test/core/domain/map/boundary_offer_test.dart` (9),
  `test/core/data/property_total_acres_test.dart` (5), plus S03-12's
  cases in S03-11's files (`drawing_test.dart` 1,
  `flutter_map_surface_drawing_test.dart` 3, `drawing_scene_test.dart` 2,
  and `map_overlays_layout_test.dart`'s boundary mode and 6 "Draw
  boundary" card cases).

**QA (2026-12-02, round 12a)**

- **Done** at `d4bdf2c`. AC1 to AC8 pass; AC9 needs a phone (items 66 and
  67). Details: `docs/qa/sprint-03-report.md`, round 12a.
- **QA's probes, passing** (`test/features/map/boundary_round12a_qa_test.dart`,
  18): one tract stored as one `Polygon` and nothing offering another
  (O11); total acres 0.06 from the rounded acreage get the offer with both
  numbers, 0.05 get none (Q117); a boundary of about 0.03 acre reads "<0.1
  acres" and offers nothing, one of 0.1 acre offers "Use 0.1";
  wildlife and total acres above the boundary's: it saves, the dialog only
  advises, nothing changes, and `update` saves any total acres with a
  boundary stored (O18, NFR-15); "Use as total acres" on a property whose
  stored name is over the form's limit keeps every other column (S03-31
  AC8) and `setTotalAcres(…, 0.04)` is refused below the screen; the map
  point untouched by drawing, "Use", "Edit shape" and "Delete boundary";
  five boundaries this version can't read (a GeometryCollection, a
  LineString, a Point, text coordinates, a `Curve`) open a sheet with only
  "Delete boundary", are never rewritten, and delete; a crossing boundary
  fixed through "Edit shape" then offered; all the sheets and dialogs at
  1.3x and 2.0x on a 320 dp phone in both themes (48 dp, both
  guidelines).
- **D03-160 (minor)** also covers the outline band: a double tap on it
  opens the sheet instead of zooming. Not against this story's criteria.
- **For the analyst:** QA's view of Q117 to Q119 (observation 210: agree
  with Q117's offer and Q118's outline; Q119 wants a drawing wording),
  observation 216, and the eight choices (observation 220: agree).
- With QA's tests at `d4bdf2c`: `flutter analyze` no issues; `flutter
  test` 4,579 passed, 13 skipped in UTC and 4,588 passed, 4 skipped with
  `TZ=America/Chicago`, none failed.

---

### S03-13 Filters and the map legend

Status: Done
Traces: MAP-9 (filter by type and by year, e.g. brush treated in 2026; moved from Next to MVP by the owner, Q53), MAP-1, MAP-13 (colours and the legend); the owner's requests of 2026-11-29 (filter by activity, the main ask; colours by activity and a legend; Q51); O9 and O10; map design M1, D19

As a landowner, I want to show only one activity's features, or only what I
worked on this year, so that the map answers one question at a time.

**Changed on 2026-11-30**: a "No activity" chip and legend row, in grey (O10;
AC1, AC6, AC7), and the year filter reads `entry_features`, so an entry linked
to several features shows each of them (O9; AC3).

**Acceptance criteria**

1. Given the AppBar action "Filters", then a sheet "Filters" has:
   - "Activities": one `FilterChip` per activity, with its colour, then "No
     activity" in grey (O10), all selected by default;
   - "Feature types": chips under "Points", "Lines" (with "Other line") and
     "Areas", each with its icon, all selected;
   - "Year": "Any year" and the years from `selectableYears` (S01-4) for the
     active plan's start year, or only the current year with no plan, with the
     helper "Shows only features with work logged that year.";
   - a button "Show everything", which resets them.
   Changes apply to the map at once. [widget]
2. Given Supplemental food is deselected, then its food plots and feeders leave
   the map and the others stay. A bar over the map says "Showing 8 of 12
   features" with a "Clear" button. With nothing hidden, the bar is absent.
   [widget]
3. Given year 2026, then only features linked to an entry dated in 2026 show,
   so a feeder whose only entry is from 2025 is hidden. When work is logged on
   it for 2026 through "Log work here", it appears without reopening the tab.
   Given one 2026 entry linked to Feeder 1 and Feeder 2 (O9), then both show;
   after Feeder 2 is unlinked from it (S03-10 AC8), Feeder 2 is hidden. A
   gate with no activity shows when it has a 2026 entry and "No activity" is
   selected. [widget]
4. Given filters set on Hilltop Ranch, then another property shows its own
   filters (the default at first), and switching back, or restarting the app,
   restores Hilltop Ranch's (S03-7 AC7). [widget]
5. Given hidden features, then they can't be tapped, and the camera's target
   (S03-6 AC13) counts only the visible ones. Given a feature is saved while the
   filters hide it, then S03-9 AC6's snackbar reads "Feeder 4 added. Your
   filters hide it." with the action "Show", which shows its activity and type
   again. [widget]
6. Given the AppBar action "Legend", then a card over the map lists each
   activity that has a visible feature, with its colour, then "No activity" in
   grey when a visible feature has none (O10), then each point type on show,
   with its icon, then "Property boundary" with a dashed line when there is
   one. The card has a "Close legend" button. With nothing on show, it says
   "Nothing to show. Change your filters to see features." [widget]
7. Given the map, the filter chips and the legend, then every activity colour,
   and the grey for no activity, comes from `activityColor` (S03-8 AC5), and
   no other colour stands for an activity. [unit, widget]
8. Given the sheet and the legend with sample data, then they pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
9. Given a phone in sunlight, then each activity's colour can be told apart from
   the imagery and from the other colours, and the legend is readable.
   [manual, Needs device]

**Notes for the developer**

- The filter lives in a provider per property, loaded from and saved to
  `MapFilterStore` (S03-7) on each change. `visibleFeatures` (S03-6 AC11) and
  `watchEntryYearsByFeature` (S03-7 AC8, which reads `entry_features`) do the
  work.
- Files: `features/map/filters_sheet.dart` and `legend_card.dart`.

**Handoff (developer, 2026-12-02)**

Built on `d4bdf2c`. AC1 to AC8 have tests; AC9 is on the device checklist.
Two cases the criteria don't settle are Q121 and Q122.

- **What changed.**
  - `core/domain/map/map_filter.dart`: `MapFilter.showsActivity`,
    `showsType`, `withActivity`, `withType`, `withYear` and
    `showingActivityAndTypeOf` (AC1, AC5), and `FeatureCounts` (AC2:
    shown, and total of the features with a shape this version can read,
    since one it can't read is never drawn, D16).
  - New `core/domain/map/map_legend.dart`: `MapLegend.of(visibleFeatures,
    hasBoundary:)` (AC6), pure Dart.
  - New `features/map/filters_sheet.dart`: the "Filters" sheet
    (`MapFiltersSheet`), its texts (`MapFilterTexts`). Each tap saves the
    property's filter through `MapFilterStore` (S03-7 AC7) at once; the
    sheet keeps its own copy too, so quick taps build on each other.
    Activities are `FilterChip`s with a colour disc then the name, "No
    activity" last; types are grouped under "Points", "Lines" and "Areas"
    with their icons; "Year" is `ChoiceChip`s, "Any year" then
    `selectableYearsProvider`'s years (S01-4, the same list as the year
    button), plus the stored year if that list no longer has it.
  - New `features/map/legend_card.dart`: `MapLegendCard`, `ActivitySwatch`
    (the only widget that draws an activity's colour off the map, always
    from `activityColor`) and `BoundarySwatch` (the boundary's white dashed
    line, on a dark band so it shows on a light card).
  - `features/map/map_screen.dart` (shared with S03-9 to S03-12): AppBar
    actions "Filters" and "Legend" (icon buttons, tooltips as the AC names
    them; "Legend" toggles and is disabled while a tool's bar shows); the
    filter bar "Showing 8 of 12 features" with "Clear" as the first of
    `statusCards`; the legend in `bottomCard`'s place while open (it
    steps aside while a tool runs, as the card does); and AC5's snackbar.
    `_MapOverlays` gained one flag, `bottomCardYields`, set while the
    legend shows: then the status cards keep their full height first and
    the legend at least 96 dp (`_minYieldingCardHeight`: "Close legend"
    and a row), still anchored at its bottom, the reverse of the first-step
    card's priority (the legend is something the user opened and can
    close; the status messages are about the map). With the legend shut
    nothing changed, so D03-140's cap and the 240 dp rule hold. The filter
    bar puts "Clear" beside the count while it fits and on its own line
    with larger text (found at 2.0x on 320 dp, where it was squeezed out of
    view).
  - `features/map/map_data.dart`: `MapView` gains `filter`, `counts` and
    `legend`, worked out with the scene (one `visibleFeatures` pass), and
    `withScene`.
  - `features/map/feature_form_screen.dart` (S03-9's): a new feature's
    form returns `NewFeatureSaved` (the stored feature) instead of its
    name, so the map knows its activity and type (AC5); an edit still
    returns the name. Its two callers in `map_screen.dart` changed with it.
- **Decisions to check.**
  1. *Hidden features can't be tapped* because they aren't in the scene,
     and the surface reports taps only on what it draws. I first added a
     second check in the screen, but it broke S03-11's test that opens an
     unreadable feature through the fake surface, so I removed it; the
     scene is the one rule.
  2. *The bar* shows only when the filter hides a feature this property
     has, so a filter that hides nothing here (Predator control on a
     property without any) shows no bar (AC2's "With nothing hidden").
  3. *"Show"* shows the feature's activity (or "No activity") and type
     again and keeps the year (Q121).
  4. *Everything hidden, no boundary*: the camera target is null, so S03-8
     AC6's card "Put your property on the map" shows with the bar (Q122).
- **Layout** (`map_overlays_layout_test.dart`, as asked): a mode "the
  filter bar and the legend" in the main loop (2 phones, 3 text sizes,
  both themes: nothing covers the credit, the buttons, "Add" or each
  other; "Close legend" and "Clear" whole), and a loop drawing an area with
  the filter bar up and the legend open (the legend steps aside; the bar
  and the banner stay above the crosshair, D03-140). 24 new cases. One
  trade-off: offline, with the filter bar and the legend both up, on a
  320 × 568 dp phone at 1.3x and 2.0x text, the offline banner under the
  filter bar is a scroll away in the status column (the bar is whole; the
  test scrolls to the banner and checks it then shows clear of the credit
  and the legend). Closing the legend gives it the room back.
- **Tests** (named `S03-13 ACn: …`): `test/core/domain/map/map_legend_test.dart`
  (15: the filter changes, counts, "Show", the legend, and a scan that no
  file in `lib/` but `activity_colors.dart` writes an activity's colour or
  the grey as a number, AC7), `test/features/map/map_filters_test.dart`
  (22: AC1 to AC8, with guideline tests in both themes and 320 dp, 2.0x
  checks of the sheet, the legend and the bar), and the 24 layout cases.
- **Device checklist (AC9).** In sunlight: each activity's colour against
  the imagery and the others; the legend readable; the chips' colour discs
  readable in both themes.
- **Results** (S03-13 and S03-28 together): `flutter analyze` no issues;
  `flutter test` 4,574 passed, 12 skipped in UTC and 4,583 passed, 3
  skipped in `TZ=America/Chicago`, none failed. The skips are earlier
  ones; none is new.
- **Verify** from `app/`: `flutter test --plain-name "S03-13"`.

**QA (2026-12-02, round 13a)**

- **Done** at `1d1b522`. AC1 to AC8 pass; AC9 needs a phone (item 90).
  QA probed each filter dimension and their combinations (year,
  activity, type and "No activity" together; "Show everything" clears
  the year too), Dec 31 and Jan 1, a deleted entry, a stored year the
  list no longer offers, persistence through `MapFilterStore` with
  unknown names, "Showing 0 of 1 feature", an unknown point type (an
  "Other point" in the chips and the legend, its stored type kept) and
  an unreadable shape (not counted or listed) (D16, D17), the legend
  with a boundary only, while a tool runs and with all 8 point types at
  2.0x, and a wider AC7 scan. Hidden features aren't in the scene, so
  the surface can't report a tap on them; QA checked that on the real
  surface too, for a feature hidden by its activity, its type, "No
  activity" and the year.
- **Q121 and Q122, QA's view (for the analyst):** "Show" should also set
  "Any year", since a new feature has no entries and stays hidden
  otherwise (observation 250); the card "Put your property on the map"
  should show only for a property with no feature and no boundary
  (observation 251). QA's tests pin today's behaviour of both.
- **The layout trade-off is acceptable** (observation 252): offline with
  the filter bar and the legend on a 320 × 568 dp phone, 46 of the
  banner's 240 dp show at 1.3x and 18 of 552 dp at 2.0x; closing the
  legend gives it back. Observations 253, 254 and 256 are low.
- Tests: `test/features/map/map_filters_round13a_qa_test.dart`,
  `test/features/map/legend_layout_round13a_qa_test.dart`,
  `test/core/map/hidden_features_surface_round13a_qa_test.dart`. Details:
  `docs/qa/sprint-03-report.md`, round 13a.
- With QA's tests at `1d1b522`: `flutter analyze` no issues; `flutter
  test` 4,792 passed, 24 skipped in UTC and 4,801 passed, 15 skipped
  with `TZ=America/Chicago`, none failed (the one new skip is
  D03-180's).

---

Saving a property's imagery for use with no signal (MAP-11), brought into
Sprint 3 by the owner on 2026-11-30 (O14). It is built after S03-13, on S03-8's
tile store and S03-12's boundary (build order, section 2).

### S03-28 Save a property's imagery for use with no signal

Status: Done
Traces: MAP-11 (satellite imagery for a property can be downloaded for use with no signal; Later in the requirements, brought into Sprint 3 by the owner, O14, Q99), MAP-10 (cached tiles), NFR-2 (only uncached imagery needs a connection), NFR-7 (only tile requests leave the phone, O13); map design 3.3 (M7), D13 and D20; Q102

As a landowner, I want to save my property's imagery while I have Wi-Fi at
home, so that the map shows it in the pasture where there's no signal.

A small story on S03-8's tile store: work out the tiles over the boundary,
fetch the ones the store doesn't have, and store them the same way as viewed
ones. No package and no schema change. **It starts with a check of USGS's
published guidance (AC1). If that guidance discourages bulk or offline
requests, the story stops there and goes to the owner (O14).**

**Acceptance criteria**

1. Given USGS's published guidance for The National Map's basemap services
   (terms of use, usage or service policies, and the service's own
   description, read with S03-8 AC15), when it is checked before anything
   else in this story is built, then the handoff records each source's link,
   the date read, and the exact words on bulk, offline or pre-fetching tile
   requests and on request rates. Then:
   - if the guidance discourages or forbids fetching tiles in bulk or ahead
     of use, the developer builds nothing else in this story, leaves it `In
     progress` with the handoff "Stopped at AC1: USGS discourages bulk
     requests" and the quotes, and the main session takes it to the owner,
     who decides (O14);
   - if it sets a rate or a limit, AC3's constants follow it, and the handoff
     says how;
   - if it says nothing on the matter, the handoff says where it looked, and
     the story goes on with Q102's cautious defaults.
   [manual]
2. Given `imageryTiles(area, minZoom, maxZoom)` in `core/domain/map/` (pure
   Dart, Web Mercator tile numbering), then it returns each tile (z, x, y)
   that the bounds of any of the area's parts touch, once each, from
   `minZoom` to `maxZoom`. AC5's rectangle of S03-6, (30.00 to 30.01, −98.00
   to −97.99), at zoom 16 gives columns 14927 to 14929 and rows 27036 to
   27038: 9 tiles. Given `imageryPlan(area, layer)`, then it runs from
   `savedImageryMinZoom` (10) to the layer's `maxNativeZoom` (S03-8 AC7), and
   when that is more than `maxSavedTiles` (5,000) tiles, drops the deepest
   zoom levels until it fits, and says so (`deepestZoom` below
   `maxNativeZoom`). It never plans more than `maxSavedTiles`. Each limit is a
   named constant (Q102). [unit]
3. Given `ImageryDownloader.save(plan)`, with `http`'s `MockClient` and a
   temporary folder, then:
   - it fetches only the planned tiles the store doesn't already hold, and
     writes each through S03-8 AC12's store (same files, a temporary name
     then renamed, same user agent, nothing about the property sent);
   - at most `maxConcurrentTileRequests` (2) requests are open at once;
   - it reports progress (done and total) as it goes;
   - a failed tile is skipped and counted, and the rest go on;
   - "Stop" ends it before the next request and keeps what is stored;
   - running it again fetches only what is still missing.
   [unit]
4. Given Property details' "Saved imagery" section (S03-8 AC13), then it adds
   a button "Save imagery for offline use":
   - with no boundary, it is disabled, with the helper "Draw the property
     boundary on the map to save its imagery.";
   - offline (S02-4's `NetworkCheck`), tapping it shows the snackbar "You're
     offline. Connect to save imagery.";
   - otherwise a dialog "Save this property's imagery?" says "About 1,700 map
     tiles. Saving uses your connection, so Wi-Fi is best." (the plan's tile
     count), plus "This property is large, so the most detailed imagery won't
     be saved." when the plan dropped levels, with "Cancel" and "Save";
   - while it saves, the section shows "Saving imagery: 420 of 1,700" with a
     "Stop" button, and the saved size updates;
   - at the end, a snackbar says "Imagery saved for offline use", or "Imagery
     saved, except 12 tiles that couldn't be loaded. Try again later." The
     section then reads "Saved imagery: 38.2 MB" as before.
   S03-8 AC8's offline banner then reads "You're offline. Imagery you've
   viewed or saved still shows, and other areas stay blank until you
   reconnect. Your map features and GPS still work." [widget, with a fake
   downloader]
5. Given saving is under way and the user leaves Property details, then it
   carries on while the app is open (a provider that outlives the screen),
   and the section shows its progress again when reopened. If the app is
   closed, it stops; saving again fetches only what is missing (AC3). It never
   runs in the background (workmanager is later). [widget]
6. Given the section with sample data, then it passes
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
7. Given a phone on Wi-Fi with the property's boundary drawn, when "Save
   imagery for offline use" runs to the end, then airplane mode is turned on,
   the app restarted, and the map zoomed across the property: the imagery
   shows at every zoom down to the deepest saved, over the whole boundary.
   QA records the tile count, the size saved and the time it took. [manual,
   Needs device]

**Notes for the developer**

- Files: `core/domain/map/tile_math.dart` (AC2; the report's map, RPT-6, will
  reuse the same arithmetic, map design 3.6), `core/map/imagery_downloader.dart`
  beside S03-8's tile store, and the section in `features/properties/`.
- Tile numbering: x = ⌊(λ + 180) / 360 · 2^z⌋ and y = ⌊(1 − ln(tan φ + sec
  φ) / π) / 2 · 2^z⌋, the standard Web Mercator scheme. S03-8 AC15 records
  whether the service's URL puts `y` before `x`; the store keys tiles by z, x
  and y either way.
- Using the bounds of each part, not the exact outline, saves a margin of
  imagery around the property, which helps near its edges, and keeps the rule
  simple. Each zoom level has about 4 times the tiles of the one above: the
  architect estimated about 70 tiles down to zoom 16 and about 1,700 down to
  zoom 19 for 1,262 acres (tile sizes not verified).
- Saved tiles are ordinary tiles in the store, under its 500 MB cap
  (`maxTileStoreBytes`). Start-up removes the least recently used first, so
  tiles just saved go last. They are not pinned (Q102).
- Requests carry only what S03-8's store sends: a tile address and the
  application id as user agent (O13). The About screen's text covers saving
  as well as viewing (S03-20 AC2).
- If AC1 stops the story, nothing of AC2 to AC7 is built, and S03-8's "Saved
  imagery" section stays as S03-8 left it.

**Handoff (developer, 2026-12-02)**

Built on `d4bdf2c`, after S03-13. **AC1 was only partly possible from here:
USGS's policy pages are on hosts this environment's proxy refuses (Q120).**
What could be read says nothing against saving, so the story went on with
Q102's defaults; the main session should have the pages read before
release. AC2 to AC6 have tests; AC7 is on the device checklist.

- **AC1, read on 2026-12-02** (scratch copies only):
  1. *The service's own description*,
     `https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer?f=json`
     (and its HTML page without `?f=json`). Its `serviceDescription`,
     `description` and `documentInfo` describe the imagery and say nothing
     on bulk, offline or pre-fetched requests or on request rates. The only
     words on downloading: "The National Map download client allows free
     downloads of public domain, 1-meter resolution orthoimagery in JPEG
     2000 (jp2) format for the conterminous United States." The service
     sets `"exportTilesAllowed": true` and `"maxExportTilesCount": 100000`,
     and its supported operations include "EstimateExportTilesSize" and
     "ExportTiles", ArcGIS's operations for taking a service's tiles
     offline. No rate or quota is published.
  2. *The item info*,
     `https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer/info/iteminfo?f=json`:
     `"licenseInfo": "--ACCESS USE AND CONSTRAINTS:"`, with nothing after
     it; `accessInformation` is the credit.
  3. *The services directory*,
     `https://basemap.nationalmap.gov/arcgis/rest/services`: no usage
     terms; its footer links to "Policies and Notices"
     (`http://www.usgs.gov/laws/policies_notices.html`), "The National Map
     - Data Delivery" (`https://www.usgs.gov/the-national-map-data-delivery/`)
     and the contact `tnm_help@usgs.gov`.
  4. *Not read*: the proxy refuses (CONNECT 403) `www.usgs.gov`,
     `apps.nationalmap.gov`, `nationalmap.gov` and `www.doi.gov`, so these
     weren't read: `https://www.usgs.gov/information-policies-and-instructions`,
     `http://www.usgs.gov/laws/policies_notices.html`,
     `https://www.usgs.gov/the-national-map-data-delivery/`,
     `https://apps.nationalmap.gov/services/`,
     `https://apps.nationalmap.gov/help/` and
     `https://nationalmap.gov/ortho.html`. I didn't try another way round
     the proxy (Q120).
  5. *So*: nothing read discourages saving tiles ahead of use (the service
     enables offline export) and nothing sets a rate, so AC1's third case
     applies to what could be read: Q102's defaults, unchanged
     (`savedImageryMinZoom` 10, `maxSavedTiles` 5,000,
     `maxConcurrentTileRequests` 2), with the deepest zoom the layer's
     `maxNativeZoom` (16). A property of S03-6 AC5's size is 21 tiles; the
     architect's 1,262-acre example is far below 5,000 at zoom 16.
- **What changed.**
  - New `core/domain/map/tile_math.dart` (pure Dart): `TileId`,
    `tileColumn`, `tileRow`, `imageryTiles(area, minZoom, maxZoom)` (each
    part's bounds, once each, shallowest zoom first), `TilePlan`,
    `planTiles` (drops the deepest levels until it fits; empty when even
    zoom 10 wouldn't), and the three constants.
  - New `core/map/imagery_downloader.dart`: `ImageryPlan` and
    `imageryPlan(area, layer)` (AC2's signature; it needs the layer, so it
    sits beside the store, not in the domain), `ImageryProgress`,
    `ImagerySaveResult`, `StopSignal`, the `ImageryDownloader` interface
    and `TileStoreDownloader` (AC3: checks what the store holds, then 2
    workers take the missing tiles in turn, each checking "Stop" before its
    next request).
  - `core/map/tile_store.dart` (S03-8's): `holds` (a stat, no request, not
    marked used) and `fetchAndStore`, which goes through the same `_fetch`
    as a viewed tile: same file, temporary name then rename, same
    `User-Agent` and nothing else, one request per tile even if the map
    asks for it at the same moment. A 404 (no tile there) isn't a failure
    and isn't stored, as for viewing.
  - New `core/map/imagery_saver.dart`: `imageryDownloaderProvider` and
    `imagerySaverProvider`, a `Notifier` that is never auto-disposed, so a
    save outlives Property details; one save at a time for the app;
    disposing it (the app closing) stops the save before its next request
    (AC5).
  - `core/map/saved_imagery_section.dart` (S03-8's, extended rather than
    duplicated): with a `propertyId`, the button, its helper, the offline
    message, the dialog, "Saving imagery: 420 of 1,700" with "Stop" and a
    progress bar, the size growing by the bytes saved, and the end
    messages. "Clear saved imagery" is disabled while a save writes to the
    store. `features/properties/property_details_screen.dart` passes the
    property's id (one line).
  - `core/map/map_providers.dart`: `mapBoundaryProvider` moved here from
    `features/map/map_data.dart`, which re-exports it, so the section can
    read the boundary without importing a feature (D10).
  - `core/domain/map/saved_imagery.dart`: the texts.
  - `features/map/map_screen.dart`: `offlineBannerText` now reads "You're
    offline. Imagery you've viewed or saved still shows, …" (AC4). S03-8's
    pin of the old wording in `test/features/map/map_screen_test.dart`
    now pins the new one, with a comment; no other test changed.
- **Decisions to check.**
  1. *The end message* shows on Property details. If the user left it, it
     shows the next time the property's details open (the saver keeps the
     result until shown). After "Stop" there's no message.
  2. *Another property's details while a save runs*: no progress line (it
     isn't that property's save) and the button disabled, since the store
     is shared.
  3. *Tile count* in the dialog is the plan's, all of it, even tiles
     already stored, as the AC says ("the plan's tile count"); progress
     counts stored ones as done at once.
  4. *A plan with no tiles* (a boundary thousands of kilometres across)
     says "This property is too large to save its imagery." That can't
     happen with a real property; the text is mine.
  5. *About screen*: S03-20 AC2's paragraph "Showing or saving map imagery
     tells …" already covers saving, so it is unchanged. Its next one,
     "Map imagery you view is kept on this phone, up to 500 MB, …", is
     exact text in S03-20 AC2, so I left it; "view or save" would read
     better (for the analyst).
- **Tests** (named `S03-28 ACn: …`, none touch the network):
  `test/core/domain/map/tile_math_test.dart` (11: AC5's rectangle at zoom
  16, the zoom range, parts and duplicates, bounds not outline, the limits,
  dropped levels, never over the limit, the bundled layer),
  `test/core/map/imagery_downloader_test.dart` (8, `MockClient` and a
  temporary folder: only missing tiles, the same files and headers, at
  most 2 open, progress, a failed tile, a portal page, "Stop" then running
  again, a 404), `test/features/properties/save_imagery_test.dart` (17,
  with a fake downloader: each part of AC4, the banner's new text, AC5
  leaving and reopening, closing the app and a second property, AC6 in
  both themes idle and saving, and 320 dp at 2.0x idle and saving).
- **Device checklist (AC7).** On Wi-Fi with the boundary drawn: "Save
  imagery for offline use" to the end; airplane mode, force-stop, reopen,
  zoom across the property from 10 to 16 (and the overzoom to 19): the
  imagery shows over the whole boundary. Record the tile count, the size
  saved and the time taken. Also: "Stop" part-way, then save again (only
  the rest is fetched); leave Property details while saving and come back.
- **Results** (S03-13 and S03-28 together): `flutter analyze` no issues;
  `flutter test` 4,574 passed, 12 skipped in UTC and 4,583 passed, 3
  skipped in `TZ=America/Chicago`, none failed. The skips are earlier
  ones; none is new.
- **Verify** from `app/`: `flutter test --plain-name "S03-28"`.

**QA (2026-12-02, round 13a)**

- **Failed QA** at `1d1b522`: **D03-180 (major)**. A tile the store
  can't write (a full disk) is counted as saved: `TileStore._write`
  swallows the `FileSystemException`, so `fetchAndStore` reports the
  tile's bytes, the save ends with "Imagery saved for offline use" and
  the map is blank with no signal. QA's skipped test in
  `imagery_round13a_qa_test.dart` fails with `--run-skipped` today
  (`failed: 0, fetched: 13` where 9 of 13 weren't stored).
- AC1 passes: the owner answered Q120 on 2026-12-02 (O23), ship as
  built. AC2, AC4, AC5 and AC6 pass; AC3 fails (D03-180); AC7 needs a
  phone (items 91 and 92).
- Everything else QA probed holds: exactly 5,000 and one under, a
  1,262-acre and an 825,000-acre ranch and all of Texas; 2 workers;
  "Stop" before the first request; the connection dropping midway and
  saving again; 503, 429, 500, a portal page, an empty image, no content
  type and a request that never answers; a 400-day-old tile held; a
  zero-byte leftover fetched again; the same `GET`, host, file and only
  header (`User-Agent: com.wildlifeplantracker.app`) as a viewed tile,
  and one request when the map asks at the same moment; the cap's trim
  keeping saved tiles; one save at a time; a downloader that throws;
  "Clear saved imagery" disabled from another property's details; the
  end message only on its own property's details, once, and none after
  "Stop"; the banner's new text and the one S03-8 test changed for it;
  320 dp at 1.3x and 2.0x in both themes; no network in any test.
- Observation 255 (for the analyst): a save goes on to the end when the
  connection drops or hangs (up to 20 s a tile), and "Stop" shows no
  change until the open requests finish.
- Tests: `test/core/map/imagery_round13a_qa_test.dart`,
  `test/features/properties/save_imagery_round13a_qa_test.dart`. Details:
  `docs/qa/sprint-03-report.md`, round 13a.
- With QA's tests at `1d1b522`: `flutter analyze` no issues; `flutter
  test` 4,792 passed, 24 skipped in UTC and 4,801 passed, 15 skipped
  with `TZ=America/Chicago`, none failed (the one new skip is
  D03-180's).

**Handoff (developer, 2026-12-02, D03-180)**

Built on `649f9af`. A tile the store can't write (a full disk) is now a
failed tile for a save, and is never counted as held or saved; a viewed
tile still shows.

- **What changed** (`app/lib/core/map/tile_store.dart` only):
  - `_write` returns whether the tile is now in its file: false when
    making the folder, writing the temporary file or renaming it throws
    (the temporary file is removed, as before). Stamping the times after
    the rename is a separate step: if that alone fails, the tile is on
    disk, so it counts as stored (only its age and the least recently
    used order are off).
  - `_download` and `_fetch` carry that with the result (a private record
    `({TileResult result, bool stored})`), so the map and a save asking
    for the same tile at once still share one request.
  - `fetchAndStore` returns null (failed) when the server gave a tile but
    it wasn't written; a 404 still returns 0, and a failed request null,
    as before.
  - `TileSource`, `TileResult`, the downloader, the saver and the section
    are unchanged: the downloader already counts null as failed and adds
    no bytes, so progress, `bytesSaved`, the "Saved imagery" size while
    saving and the end message follow.
- **Saving (AC3, AC4).** QA's case ends `failed: 9, fetched: 4,
  bytesSaved: 400`, so the end message is AC4's "Imagery saved, except 9
  tiles that couldn't be loaded. Try again later." AC4 has no storage
  message, so none was added (Q150).
- **Viewing (S03-8 AC12).** A tile the store can't write still shows
  this time, reported as `TileFetch.succeeded` (the server was reached,
  so it isn't S03-8 AC8's offline case). It isn't held (`holds` false,
  `read` null), offline it is blank, and the next view asks for it
  again. This is what S03-8 already did; the tests now pin it.
- **The 500 MB cap and "held" (O13).** `holds`, `sizeBytes` and
  `trimToCap` read the disk, so they never counted a tile that isn't
  there; the only count that did was the save's `bytesSaved` (and with
  it the size line while saving), which is now fixed. The tests check
  that at every progress report `bytesSaved` is never more than the bytes
  on disk, and that at the end it equals `sizeBytes()`.
- **Disk full: not stopped early.** AC3 says "a failed tile is skipped
  and counted, and the rest go on", and no criterion supports stopping,
  so the save goes on to the end, fetching every remaining tile and
  failing each one. Recorded as Q150 (with QA's observation 255).
- **Tests.** QA's "QA S03-28 AC3: a tile the store can't write (a full
  disk) …" in `test/core/map/imagery_round13a_qa_test.dart` is unskipped
  (only `skip:` changed, to `false`) and passes. New, 8 tests:
  - `test/core/map/tile_store_test.dart`, group "D03-180: a tile the store
    can't write (a full disk)" (5): `fetchAndStore` returns null and the
    tile is neither held nor read; a failed rename (a folder in the
    tile's place) the same, with no temporary file; viewing still shows
    it, as fetched, isn't held, asks again next time and is blank
    offline; the map and a save at once (one request, the map shows it,
    the save fails it); `sizeBytes` and `trimToCap` count only tiles on
    disk.
  - `test/core/map/imagery_downloader_test.dart`, group "S03-28 AC3
    (D03-180): tiles the store can't write" (3): progress never counts a
    byte not on disk and ends equal to `sizeBytes()`; with room again,
    saving again fetches only the 9 that failed; the saver (a
    `ProviderContainer` with the real `TileStoreDownloader`) ends with 9
    failed and 400 bytes, and AC4's message for 9.
  - Against the unfixed store, 7 of the 8 fail (and QA's, as QA showed);
    the viewing test passes both ways, since viewing was already right.
- **Results** (with every test in the tree, QA's included): `flutter
  analyze` no issues; `TZ=UTC flutter test` 4,801 passed, 23 skipped, 0
  failed (33 min); `TZ=America/Chicago flutter test` 4,810 passed, 14
  skipped, 0 failed (35 min). Both count 4,824 tests (QA's round 13a
  4,816 plus these 8); one skip fewer than round 13a in each zone (QA's
  D03-180 test). No generated code changed.
- **Verify** from `app/`: `flutter test --plain-name "D03-180"` and
  `flutter test test/core/map/imagery_round13a_qa_test.dart`.

**QA (2026-12-03, round 14b)**

- **Done** at `4588c16`. D03-180 is fixed. AC1 to AC6 pass; AC7 needs a
  phone (items 91, 92 and 120). No defects.
- QA's round 13a test now runs and passes. QA checked each step of the
  write that can fail, injecting the failure at that exact call: the
  folder, the temporary file (half-written, `ENOSPC`) and the rename
  each make the tile a failed one, not held, not counted, with no
  temporary file left; a failure only in setting the file times counts
  the tile as stored. `bytesSaved` stays at or under the bytes on disk
  and `sizeBytes()` at every progress report, and equals `sizeBytes()`
  at the end. `holds` and the trim to a cap count only tiles on disk.
  Viewing shows such a tile once, doesn't hold it, and asks again next
  time; a stale tile whose refresh can't be written keeps its old bytes.
  The map and a save asking at once (both orders) share one request.
  Saving again with room fetches exactly the tiles that failed. The end
  message is AC4's, also on Property details with the real store, where
  the size line mid-save counts only tiles written (1.2 MB, 1.4 MB
  before the fix).
- On a real full disk (a 40 kB tmpfs): the fixed store ends `fetched 5,
  failed 8`, with bytes saved equal to the bytes on disk and AC4's
  message; the unfixed one said "Imagery saved for offline use" with 13
  counted. 13 of QA's 23 new tests fail against the unfixed store.
- **Q150, QA's view (for the analyst):** stop a save at the first tile
  it can't write, before its next request, with "Saving stopped: this
  phone is out of storage. Free some space and try again." The store
  would need to tell a write failure from a failed request. Not needed
  for v0.3.0 (observation 300, with 255). Observations 301 and 302 are
  trivial.
- Tests: `test/core/map/tile_store_round14b_qa_test.dart` (22) and
  `test/features/properties/save_imagery_round14b_qa_test.dart` (1).
  Details: `docs/qa/sprint-03-report.md`, round 14b.
- This worktree also has round 14a's fix to `map_point_test.dart`
  (observation 290), at the main session's request; without it,
  `flutter analyze` reports 1 error at `4588c16`. With it and QA's
  tests: `flutter analyze` no issues; `flutter test` 5,039 passed, 20 skipped
  in UTC and 5,048 passed, 11 skipped with `TZ=America/Chicago`, none
  failed (5,059 tests in each).

Photos, receipts and documents (S03-14 to S03-18), which the owner moved into
this sprint on 2026-11-29. The rules come first, then taking and storing
photos, then photos on entries, photos on map features, and receipts and
documents. Their tables are in S03-7.

### S03-14 Photo rules: types, EXIF values, display size, limits and labels (domain)

Status: Done
Traces: PHO-2 (date, time and GPS kept; a photo without GPS takes the entry's location), PHO-3 (the 2,048-px copy), PHO-4 (caption), PHO-1 (which photos can be added), LOG-2 and MAP-4 (photos on an entry or a feature), PHO-10 (the origin label), LOG-14 (the logged position as the last fallback), MAP-5 (an entry's features, O9); Q61, Q62, Q65, Q66, Q67; map design M3, M6, O9 (AC11, changed on 2026-11-30)

Pure Dart in `core/domain/photos/`, with no Flutter, `dart:io` or package
imports, so the photo stories build on rules that are unit-tested. The packages
the owner approved (Q65) sit behind thin adapters in S03-15: `exif` reads the
tags and `flutter_image_compress` writes the display copy. This story holds the
rules around them:
- which files are photos;
- how EXIF values become a date, a location, an orientation and a size;
- the copy's size and the limits;
- the fallback location and the labels.
Its tests use plain values, so none needs a photo file.

The fixture: `ExifValues` holding DateTimeOriginal "2026:03:14 15:42:07",
OffsetTimeOriginal "-05:00", GPSLatitudeRef "N", GPSLatitude (30/1, 45/1,
36864/10000), GPSLongitudeRef "W", GPSLongitude (98/1, 40/1, 314868/10000)
(S03-6 AC1's point, 30.751024, −98.675413) and Orientation 6.

**Acceptance criteria**

File types

1. Given `sniffPhotoType(bytes)`, which looks only at the first 32 bytes, then:
   - `FF D8 FF` gives JPEG (`image/jpeg`, extension `jpg`);
   - the PNG signature `89 50 4E 47 0D 0A 1A 0A` gives PNG (`image/png`,
     `png`);
   - a `ftyp` box at offset 4 whose major or compatible brands include `heic`,
     `heix`, `heim`, `heis`, `hevc` or `hevx` gives HEIC (`image/heic`,
     `heic`), whatever other brands it lists. One with `mif1` or `msf1`, no
     HEIC brand and neither `avif` nor `avis` gives HEIF (`image/heif`,
     `heif`);
   - TIFF (`II*\0`, `MM\0*`), GIF, WebP, BMP, PDF, a `ftyp` box with only
     `mp42` (a video), an AVIF (`avif` or `avis` with no HEIC brand, even
     with `mif1`; AVIF isn't one of the app's types), fewer than 12 bytes and
     no bytes give null.
   The type comes from the content, never the name, so `IMG_0001.jpg` holding a
   PNG is a PNG. (Changed on 2026-12-01 (Q115 (1), observation 190): "only
   `mif1` or `msf1`" didn't say what an AVIF, which also lists `mif1`,
   gives.) [unit]

EXIF

2. Given `photoMetadataFromExif(values)` on the fixture, then `takenAt` is the
   instant 2026-03-14 20:42:07Z, `location` is (30.751024, −98.675413) to 6
   decimal places, and `orientation` is 6. [unit]
3. Given the date and time values, then:
   - without OffsetTimeOriginal, `takenAt` is the wall-clock time 2026-03-14
     15:42:07, with no offset. S03-15 turns it into an instant with the
     phone's time zone;
   - an offset of "+00:00" gives 15:42:07Z, and "-05:00" gives 20:42:07Z. A
     malformed offset ("05:00", "-5") is ignored, leaving the wall-clock time;
   - DateTimeDigitized (with OffsetTimeDigitized) is used when
     DateTimeOriginal is missing. IFD0's DateTime, the time of the last edit,
     is never used;
   - "0000:00:00 00:00:00", blanks, "2026:02:30 10:00:00", "2026:03:14
     25:00:00" and "2026-03-14 15:42:07" give no date. [unit]
4. Given the GPS values, then:
   - degrees, minutes and seconds may use any denominators: (30/1,
     4506144/100000, 0/1) also gives 30.751024;
   - `S` and `W` give negative values, and the references are read ignoring
     case;
   - a missing reference or value, a value without exactly 3 parts, a zero
     denominator, a negative part, a latitude over 90 or a longitude over 180
     gives no location;
   - exactly (0, 0) gives no location, since that is how a removed location
     reads (Q66). [unit]
5. Given Orientation, then 1 to 8 are read as written, and 0, 9 or a missing
   tag give 1. [unit]
6. Given the EXIF pixel dimensions (ExifImageWidth and ExifImageLength), then
   two whole numbers from 1 to 100,000 give the stored size, e.g. 4032 × 3024,
   and anything else gives none. S03-15 uses it only when it can't read the
   size from the image itself. [unit]
7. Given empty values, which the adapter hands over when it can't read a file
   (an error, a format the package doesn't read, or no EXIF), then the result
   has no date, no location, orientation 1 and no size. [unit]
8. Given malformed values, then `photoMetadataFromExif` never throws: each bad
   field is treated as missing and the others are still read. Text values are
   trimmed of spaces and trailing NUL characters first, so "2026:03:14
   15:42:07\0" reads as AC2's date. [unit]

Adding photos

9. Given `screenPhotos(candidates, existing:, limit:, target:)`, where each
   candidate has a name, a size, a type (AC1) and a content hash, then the
   accepted photos keep the candidates' order and the skipped ones give one
   message:

   | Skipped | Message (on a feature, "this map feature" and "A map feature") |
   | --- | --- |
   | One that isn't JPEG, PNG or HEIC | "IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos." |
   | One larger than 50 MB | "IMG_0002.jpg wasn't added because it's larger than 50 MB." |
   | One with the hash of a photo already on the target, or earlier in the pick | "IMG_0003.jpg is already on this entry, so it wasn't added again." |
   | Some over the limit | "An entry can have up to 20 photos, so 3 weren't added." ("so 1 wasn't added") |
   | Several, all for one of the first three reasons | "3 photos weren't added. Choose JPEG, PNG or HEIC photos.", "3 photos weren't added because they're larger than 50 MB." or "3 photos are already on this entry, so they weren't added again." |
   | Several, for different reasons | "3 photos weren't added. Check that each is a JPEG, PNG or HEIC photo of up to 50 MB that isn't already on this entry." |

   With none skipped there is no message. 50,000,000 bytes is accepted and
   50,000,001 isn't. With 18 photos on the target and a pick of 3 good ones,
   the first 2 are accepted. The limit is applied after the other checks, and
   deleted photos don't count. When some are over the limit and others are
   skipped for another reason, the one message is the other reasons'
   sentence (rows 1 to 3, 5 or 6), then the limit's: "IMG_0001.gif wasn't
   added. Choose JPEG, PNG or HEIC photos. An entry can have up to 20
   photos, so 1 wasn't added." (Changed on 2026-12-01 (Q115 (2),
   observation 190): the table didn't cover that mix.) [unit]

Display copy

10. Given `displayCopySize(width, height, orientation)`, then the copy is
    upright, its long edge is at most 2,048 px, it is never enlarged, and its
    short edge is rounded to the nearest pixel, at least 1:

    | Original | Orientation | Copy |
    | --- | --- | --- |
    | 4032 × 3024 | 1 | 2048 × 1536 |
    | 4032 × 3024 | 6 | 1536 × 2048 |
    | 3024 × 4032 | 1 | 1536 × 2048 |
    | 4000 × 1800 | 1 | 2048 × 922 |
    | 8160 × 6120 | 8 | 1536 × 2048 |
    | 2048 × 1536 | 1 | 2048 × 1536 |
    | 1080 × 1920 | 3 | 1080 × 1920 |
    | 1080 × 1920 | 5 | 1920 × 1080 |
    | 10000 × 1 | 1 | 2048 × 1 |

    A width or height under 1 throws an `ArgumentError`. The long edge (2,048)
    and the JPEG quality (85) are named constants. [unit]

Location and labels

11. Given `photoLocation(photo, feature:, loggedPosition:)`, then the first
    that applies gives the location. The feature (its name and geometry,
    deleted or not) is the photo's own feature, or the entry's map feature
    when the entry is linked to exactly one (O9); an entry linked to several
    passes none, since the photo could be at any of them. The logged position is
    the entry's LOG-14 position with its S03-6 AC15 status. The feature's
    shape is S03-6's geometry type (M3).
    - A photo with its own location gives it, with "From the photo" (EXIF) or
      "From the phone's GPS, accurate to about 26 ft" (a fix, with section 1's
      position accuracy).
    - Otherwise a feature gives its location: a point its position, a line the
      point halfway along its length (by `lengthMetres`), and an area its
      centroid, or its first point when the centroid falls outside it (S03-6
      AC14's U-shaped area). An area of several parts uses its largest part's
      centroid, or that part's own first point when the centroid falls
      outside it (changed on 2026-12-01, Q115 (3), observation 190: "its
      first point" didn't say which part's). A feature whose shape can't be
      read gives none, and the next
      rule applies. The source reads "From Feeder 4, since the photo has no
      location".
    - Otherwise an entry logged on site (`onSite`) gives its logged position,
      with "From where the entry was logged on site, since the photo has no
      location". Any other status doesn't count (Q67).
    - With none of these, "No location".
    The rectangle (30.00, −98.00), (30.00, −97.99), (30.01, −97.99), (30.01,
    −98.00) gives (30.005, −97.995), and the line from (30.00, −98.00) to
    (30.00, −97.99) gives (30.00, −97.995), each within 1 m. That rectangle
    with a second, smaller part (30.00 to 30.002, −97.98 to −97.978) also
    gives (30.005, −97.995). An entry photo whose entry is linked to Feeder 1
    and Feeder 2 gets the logged position when the entry was logged on site,
    and otherwise "No location". (Several parts and features added on
    2026-11-30.) [unit]
12. Given the labels, then:
    - `photoCountLabel` gives "1 photo" and "3 photos";
    - `takenLabel` gives "Taken Mar 14, 2026 at 3:42 PM" for a local time, and
      "Date taken unknown" without one;
    - `photoOriginLabel` gives "Taken in app" for `camera` and "Imported from
      gallery" for `gallery` (PHO-10);
    - `validateCaption` accepts 200 characters (counted as in S02-7 AC2) and
      gives "Use 200 characters or fewer" for 201, and a caption of only spaces
      is saved as none. [unit]

**Notes for the developer**

- Files: `core/domain/photos/photo_type.dart`, `exif_values.dart` (the plain
  model the S03-15 adapter fills), `photo_metadata.dart` (the mapping),
  `display_copy.dart`, `photo_screening.dart`, `photo_location.dart` and
  `photo_labels.dart`. S01-2's `no_flutter_imports_test` covers them.
- `ExifValues` holds only what the rules need, as plain Dart: text for the
  dates, offsets and GPS references; rationals as (numerator, denominator)
  pairs for the GPS values; whole numbers for Orientation and the pixel
  dimensions. No `exif` type appears in `core/domain/`.
- The tags the adapter fills: Orientation (IFD0), DateTimeOriginal,
  OffsetTimeOriginal, DateTimeDigitized, OffsetTimeDigitized, ExifImageWidth
  and ExifImageLength (the Exif IFD), and GPSLatitudeRef, GPSLatitude,
  GPSLongitudeRef and GPSLongitude (the GPS IFD). Nothing else is needed this
  sprint.
- `takenAt` is either an instant (with an offset) or a wall-clock value, held
  in a `DateTime.utc`'s fields as in S03-2, with a flag saying which.
  `takenLabel` takes a local time, so its tests don't depend on the host's
  zone.
- The type sniffing stays ours although `exif` reads several formats, so a
  file's type never depends on whether it has EXIF.
- The centroid uses S03-6's local plane on the WGS84 ellipsoid (M6), and the
  inside test is S03-6 AC14's `containsPoint`, so the map's rules aren't
  repeated.

**Handoff (developer, 2026-12-01)**

- **What changed.** Pure Dart in `app/lib/core/domain/photos/`, as the notes
  list: `photo_type.dart` (`PhotoType`, `sniffPhotoType`), `exif_values.dart`
  (`ExifValues`, rationals as `(numerator, denominator)` records),
  `photo_metadata.dart` (`photoMetadataFromExif`, `PhotoTakenAt` with an
  `isInstant` flag over a `DateTime.utc`'s fields, `PhotoValueSource`),
  `display_copy.dart` (`displayCopySize`, `PixelSize`,
  `displayCopyLongEdge` 2048, `displayCopyJpegQuality` 85),
  `photo_screening.dart` (`screenPhotos`, `PhotoTarget`, `ExistingPhoto`,
  `maxPhotosPerTarget` 20, `maxPhotoBytes` 50,000,000),
  `photo_location.dart` (`photoLocation`, `featureLocation`,
  `entryPhotoFeature`) and `photo_labels.dart` (`photoCountLabel`,
  `takenLabel`, `PhotoOrigin` with `photoOriginLabel`, `validateCaption`,
  `cleanCaption`, `maxCaptionLength` 200). No Flutter, `dart:io`, Drift or
  EXIF package import; S01-2's and S03-24's import tests cover the folder.
- **One addition outside the folder:** `partSquareMetres(AreaPart)` in
  `core/domain/map/geometry.dart`, the size of one part on S03-6's plane
  without validating it, so AC11 can pick an area's largest part even when a
  stored part's edges cross. The centroid and the inside test are S03-6's
  `centroid` and `containsPoint`, run on that one part.
- **How to verify.** `flutter test test/core/domain/photos` (fixture in
  `photo_fixtures.dart`). Each criterion's tests are named `S03-14 ACn: …`.
- **Assumptions (for the analyst; see Q115).**
  1. AC1: a `ftyp` box whose brands include `avif` or `avis` (and no HEIC
     brand) gives null, though AVIF files also carry `mif1`. "Only `mif1` or
     `msf1`" is read as "a HEIF brand and no HEIC brand"; AVIF isn't one of
     the app's types (section 1's "JPEG, PNG or HEIC").
  2. AC9: when some photos are over the limit *and* others are skipped for
     another reason, the message is the other reasons' sentence (table rows 1
     to 3, 5 or 6) followed by the limit's sentence, in one message. The
     table doesn't cover that mix.
  3. AC11: "its first point when the centroid falls outside it" uses the
     first point of the part whose centroid was used (the largest part). For
     an area of one part, as AC11's example, that is the area's first point.
  4. AC3: an offset beyond ±14:00 or with minutes over 59 counts as
     malformed and is ignored.
  5. AC4: minutes and seconds of 60 or more aren't refused (AC4 doesn't ask
     it), so `(30/1, 4506144/100000, 0/1)` reads as written.

  **Note (2026-12-04, S04-26):** assumption 4 now checks the whole offset
  against −12:00 to +14:00, so "+14:01" and "−12:01" to "−14:00" are
  ignored too (S04-26 AC1). AC1's sniffer no longer reads a byte over
  `0x7F` through a mask, and reads a `ftyp` box of size 0 or 1 (S04-26
  AC2). In AC9, "earlier in the pick" means an earlier *accepted* photo:
  a copy of a photo left out by the limit is over the limit too (S04-26
  AC3).
- **Tests:** 102, in 6 files under `test/core/domain/photos/`.

**QA (2026-12-01, round 11a)**

- **Done.** Every criterion passes (the developer's 102 tests and QA's 54
  probes in `test/core/domain/photos/photo_rules_round11a_qa_test.dart`):
  a JPEG named `.png`, HEIC, HEIF and AVIF brands as phones and libavif
  write them, truncated headers; rational GPS with odd denominators,
  missing and wrong references, the 90° and 180° edges, signs, (0, 0);
  offsets across the year end and malformed ones; the 2,048-px edges;
  the limits and their messages; the location order with several
  parts, holes and crossing edges.
- **Q115 (for the analyst):** QA agrees with all three: AVIF gives null;
  both sentences in one message; the largest part's own first point.
  Assumption 5 agrees; assumption 4 is applied to the hours only, so
  "+14:30" reads as an instant (trivial, observation 191).
- Observations 192 to 194 (trivial or low): high-bit bytes in the
  sniffer, a repeat of a photo dropped by the limit called "already on
  this entry", and a symmetric bow-tie's near-zero size. Details:
  `docs/qa/sprint-03-report.md`, round 11a.

---

### S03-15 Taking, picking and storing photos

Status: Done
Traces: PHO-1 (taken in the app or picked from the gallery), PHO-2 (date, time and GPS kept, or recorded when taken in the app), PHO-3 (the original unmodified on the phone, plus the 2,048-px copy), PHO-6 (queued for upload), PHO-10 (each photo's origin stored), NFR-2, NFR-4, NFR-8 (GPS only while adding); the owner's decisions of 2026-11-29 (the packages, Q65; camera photos also saved to the gallery, Q69); Q61 to Q66, Q72, Q73; F3, F7, D12 (foundations review)

As a landowner in the field, I want to take a photo, or pick one I took
earlier, and know it is kept as it was taken, even if the app is uninstalled,
so that it holds up as evidence.

Mostly plumbing, plus the shared "Add photos" sheet. S03-16 and S03-17 put the
photos on entries and features. Each package sits behind a thin adapter that
tests fake: `PhotoSource` (image_picker), `ExifReader` (exif),
`DisplayCopyMaker` (flutter_image_compress) and `GallerySaver` (gal, Q72).

**Changed on 2026-11-30 by the foundations review (F3, F7, D12).** Files are
stored through S03-23's `FileStore`, which builds every path, so no path is
stored in a row. What this phone holds of a photo (the original, the display
copy and its size, the upload state and the gallery copy) is in its local
`file_states` row (S03-7), not in `photos`. AC5, AC8 to AC11, AC15 and AC16
and the notes say so. The behaviour a user sees is unchanged, except AC11's
last sentence.

**Acceptance criteria**

Packages and Android setup

1. Given `app/pubspec.yaml` and the Android project, then:
   - `image_picker`, `flutter_image_compress`, `exif` and `gal` are
     dependencies, approved by the owner (Q65, Q72). So is `crypto` if its
     publisher is `dart.dev`, recorded as CLAUDE.md's package policy asks.
     Each is added with `flutter pub add` and pinned in `pubspec.lock`;
   - before adding `flutter_image_compress`, `exif` and `gal`, the developer
     checks on pub.dev that each is actively maintained and works with the
     project's Flutter version and Android's minSdk 24. The handoff records
     each one's version, latest release date, SDK constraint and platforms. If
     one fails the check, it isn't added: the handoff says why, the question
     goes back to the owner, and the rest of the story is built against the
     adapter's fake;
   - no other package is added for photos, and there is no custom platform
     channel;
   - the manifest still removes `READ_EXTERNAL_STORAGE` and `READ_MEDIA_*`
     (S01-8), declares `CAMERA` only if image_picker's Android setup requires
     it, and has no `ACCESS_MEDIA_LOCATION` (Q66). It declares
     `WRITE_EXTERNAL_STORAGE` with `android:maxSdkVersion="28"` for the gallery
     copy on Android 7 to 9 (AC16), unless `gal`'s Android setup for the
     installed version says otherwise. Any other permission `gal` merges in is
     listed in the handoff.
   CI builds the debug APK. [manual; the CI run is checked by the main session]

Taking and picking

2. Given `PhotoSource`, the interface over image_picker (tests set a fake
   `ImagePickerPlatform`), then:
   - `takePhoto()` opens the camera for one photo and returns it, or null when
     the user backs out;
   - `pickPhotos(limit)` opens the gallery for up to `limit` photos and returns
     them in the order picked, or none;
   - image_picker's errors become results: `camera_access_denied` is camera
     denied, `photo_access_denied` is gallery denied, `no_available_camera` is
     no camera, and anything else is failed. [unit]
3. Given the "Add photos" sheet, shared by S03-16 to S03-18, then it lists
   "Take photo" (`Icons.photo_camera`) and "Choose from gallery"
   (`Icons.photo_library`). Its caller passes how many more fit and the text
   for when none do. With none, both rows are disabled and the sheet shows that
   text, e.g. "An entry can have up to 20 photos." [widget, with a fake source]
4. Given a `PhotoSource` result, then a snackbar says:
   - camera denied: "Camera access is off for Wildlife Plan Tracker. Allow it
     in Android Settings, or choose a photo from the gallery.";
   - gallery denied: "Photo access is off for Wildlife Plan Tracker. Allow it
     in Android Settings, or take a photo instead.";
   - no camera: "This phone has no camera app that Wildlife Plan Tracker can
     use. Choose a photo from the gallery instead.";
   - failed: "The photo couldn't be added. Try again.";
   - cancelled: nothing.
   No permission is asked at start-up, or before "Take photo" or "Choose from
   gallery" is tapped. [widget, with a fake source; manual check of start-up]

Preparing a photo

5. Given `PhotoIntake.prepare(picked, target)` with fake `ExifReader`,
   `ImageSizeReader`, `DisplayCopyMaker` and `GallerySaver` and a temporary
   folder, then each photo that S03-14 AC9 accepts is handled like this:
   - the original is copied through `FileStore` (kind photo original, S03-23),
     which puts it at `photos/<propertyId>/<photoId>.<extension>` (S03-14
     AC1's extension) under the app documents folder, and the copy's bytes and
     SHA-256 equal the picked file's;
   - `ExifReader` reads the copy's EXIF values, and S03-14 maps them. A
     wall-clock date becomes UTC with the phone's time zone: with the host zone
     America/Chicago, 2026-03-14 15:42:07 gives 20:42:07Z (skipped unless the
     zone is Central, run as S03-5 AC7);
   - the original's stored size comes from `ImageSizeReader`, or from S03-14
     AC6's EXIF size when that can't read it;
   - `DisplayCopyMaker` is asked for a JPEG of S03-14 AC10's size, at quality
     85 and upright, at the path `FileStore` gives for the display copy,
     `photos/<propertyId>/display/<photoId>.jpg`;
   - a camera photo is saved to the gallery (AC15);
   - the result is a `PreparedPhoto`, not yet in the database. It holds the
     photo's id, sizes (the original's, and the display copy's if made), MIME
     type, hash, orientation, date, location and their sources, and the
     gallery copy's state. It holds no path. It also holds its origin (PHO-10):
     `camera` for `takePhoto()` and `gallery` for `pickPhotos()`, whatever the
     file holds;
   - image_picker's own temporary file is deleted.
   Skipped photos give S03-14 AC9's message, and none of their files are kept.
   [unit]
6. Given the display copy can't be made, then the photo is still prepared, with
   no display copy, and the original is kept. That happens when the maker
   fails (for example, a HEIC the phone can't decode, Q62) or when neither
   `ImageSizeReader` nor EXIF gives the original's size. Given copying the
   original fails, then that photo is dropped with "IMG_0001.jpg couldn't be
   added." and its partial files are deleted. [unit]
7. Given a camera photo, then:
   - with EXIF GPS, no position is asked for (NFR-8);
   - without it, `LocationService.currentPosition` (S03-9) is asked once, with
     a 30-second timeout. A position becomes the photo's location, with source
     `device` and its accuracy;
   - permission denied or location off gives no location, and at most once
     while the form or sheet is open the snackbar "Location is off for
     Wildlife Plan Tracker, so photos you take use the entry's location." (on
     a feature, "the map feature's location"). A timeout gives no location
     and no message;
   - without an EXIF date, `takenAt` is the clock's time when the camera
     returned, with source `device`.
   A gallery photo never gets a position or date from the app: without EXIF
   values it has none (Q66). [unit, with a fake location service and clock;
   widget for the snackbar]

Storing

8. Given `PhotoRepository`, then:
   - `addAll(prepared, entryId:)` or `addAll(prepared, featureId:)` writes the
     rows after the target's last position, stamps the common columns, stores
     each photo's `origin` and `include_in_report` as Q68 says, and can share
     the caller's transaction. In the same transaction it writes each photo's
     `file_states` row: `has_original` true, `has_display` and
     `display_size_bytes` from the display copy, `upload_state` `queued`, and
     `gallery_copy` for a camera photo (null for a gallery one). No method
     changes `origin` afterwards;
   - it throws an `ArgumentError` before writing when the target belongs to
     another property, or would pass 20 photos. A deleted target doesn't stop
     the write: the photos are stored on it as given, aren't shown while it
     is deleted, and come back with it when it is restored (LOG-10). (O18,
     2026-11-30: a deleted target was refused. On one phone it arises only
     through a mistake in the app, and the user's photos shouldn't be lost to
     it. Confirmed by the owner's answer to Q110 on 2026-11-30.);
   - `watchForEntry(entryId)` and `watchForFeature(featureId)` return the
     photos that aren't deleted, by position;
   - `setCaption` (S03-14 AC12's rule) and `setIncludeInReport` stamp
     `updatedAt` and `updatedBy`;
   - `softDelete(ids)` sets `deletedAt` and renumbers the others 1 to n, in one
     transaction. `softDeleteForEntry(entryId, at)` and
     `softDeleteForFeature(featureId, at)` take the time, so the photos share
     their entry's or feature's `deletedAt` (Q63). [unit]
9. Given `watchPhotoStorage(propertyId)`, then for the photos that aren't
   deleted it returns:
   - how many there are, and the bytes of their originals and display copies
     on this phone (the originals' `size_bytes` where `has_original`, and
     `file_states.display_size_bytes`);
   - how many are queued for upload (`file_states.upload_state` `queued`);
   - how many camera photos have no gallery copy (`file_states.gallery_copy`
     `failed`).
   [unit]

Keeping files tidy

10. Given S03-23's start-up sweep, extended for photos, with a fake clock,
    then:
    - a file under `photos/` that no `photos` row names is deleted, e.g. a
      photo picked for an entry that was never saved;
    - the files of a photo deleted more than 30 days ago are deleted, and its
      row stays (Q63);
    - the files of a photo deleted 29 days ago, and of photos that aren't
      deleted, are kept;
    - each `file_states` row is brought in line with the files actually there
      (`has_original`, `has_display` and `display_size_bytes`), so a database
      restored from another phone or a backup (S03-22, S03-26) never claims a
      file this phone doesn't have;
    - it runs after the first frame and doesn't delay start-up (NFR-3).
    (Changed on 2026-11-30: one sweep for every kind of file, F7.) [unit]

Storage on the phone

11. Given the Property details screen (S03-1 AC4) of a property with photos,
    then a section "Photos on this phone" shows "34 photos · 182.4 MB" and
    this text:

    "Not uploaded yet. Until Google Drive sync is set up, photos are kept on
    this phone. Photos you take in the app are also saved to the phone's
    gallery, in the album "Wildlife Plan Tracker". Uninstalling the app or
    clearing its storage deletes everything else, including captions and which
    entry each photo belongs to. To keep everything, export a backup from
    "Backup and restore"."

    (The last sentence was added on 2026-11-30 for S03-26.)

    With camera photos that have no gallery copy, it adds "2 photos you took
    aren't in the gallery and are kept only in the app." ("1 photo you took
    isn't …"). With no photos the section isn't shown. [widget]

On a phone

12. Given a phone in airplane mode, with the debug APK so that
    `adb shell run-as` can read the app's files (on a phone that doesn't hold
    the owner's real data in the release app, until Q94 is answered):
    - "Take photo" opens the camera, and with the camera app's location
      tagging off, the photo gets the phone's GPS position;
    - a gallery photo keeps its EXIF date, and QA records whether its GPS
      survived the picker (Q66);
    - a gallery photo's stored original has the same SHA-256 as the file in
      the phone's DCIM folder;
    - a HEIC photo from the gallery is kept as HEIC. On Android 9 or later its
      display copy is an upright JPEG. QA records whether `exif` read its date,
      GPS and orientation, and, on an Android 7 or 8 phone or emulator if one
      is available, whether a copy was made (Q62);
    - a landscape photo's display copy has a long edge of 2,048 px, and a
      portrait photo's (orientation 6) is upright with a 2,048-px height. The
      short edges are within 1 px of S03-14 AC10's, and a photo smaller than
      2,048 px isn't enlarged;
    - QA records the phone, the Android version, each original's and display
      copy's size, and the time from picking to the thumbnail, including for a
      photo of 48 megapixels or more if the phone takes them.
    [manual, Needs device]
13. Given `app/lib/`, when it is searched, then the photo code uses no network
    API and no Google service. [manual]

Adapters

14. Given `ExifReader` with the real `exif` package, then:
    - on a small JPEG that the test builds, with an APP1 EXIF segment holding
      S03-14's fixture tags, it hands over S03-14's fixture values, so S03-14
      AC2's result follows;
    - on a PNG without EXIF, random bytes, a truncated copy of that JPEG and a
      missing file, it hands over empty values (S03-14 AC7) without throwing.
    If the package needs the phone to run, these checks move to AC12, and the
    handoff says so. [unit]

Saving camera photos to the gallery (Q69)

15. Given a camera photo is prepared, then `GallerySaver` saves a copy of the
    stored original, byte for byte, to the phone's gallery:
    - the album is "Wildlife Plan Tracker" (the folder
      `Pictures/Wildlife Plan Tracker`), through Android's MediaStore;
    - the name follows the photo's local time taken, e.g.
      `WPT_20260314_154207.jpg`, with S03-14 AC1's extension, and `_2`, `_3` …
      when the app has already used the name since it started (two camera
      photos in the same second). A name already in the gallery from earlier
      is made unique by gal on Android 7 to 10 (`WPT_20260314_1542071.jpg`)
      and by Android's MediaStore on 11 and later
      (`WPT_20260314_154207 (1).jpg`), since the app can't read the gallery's
      names without a read permission (Q73; changed on 2026-12-01, Q114,
      observation 198: it said "when the name is taken");
    - the photo's `file_states.gallery_copy` is `saved`.
    It is saved as soon as the camera returns, before the entry is saved, so
    it survives a discarded entry or a closed app. A photo picked from the
    gallery is never saved again: its `file_states.gallery_copy` is null. [unit, with a
    fake saver]
16. Given Android 11 or later, then saving asks for no permission. Given
    Android 7 to 10, then storage access (`WRITE_EXTERNAL_STORAGE`) is asked for
    when a camera photo is first saved, and again for later photos while it is
    refused, as far as Android allows. (Changed on 2026-12-01 (Q113,
    observations 197 and 198): gal writes album files by path up to Android
    10, so Android 10 needs the prompt too; it said "Android 10 or later" and
    "7 to 9". On those versions Android grants reading shared storage with
    it; the app reads nothing there.) If saving is refused or fails, the photo
    is still attached, its `file_states.gallery_copy` is `failed`, and a
    snackbar says, at
    most once while the form or sheet is open:
    - refused: "The photo was added, but it wasn't saved to the phone's gallery
      because storage access is off for Wildlife Plan Tracker. Allow it in
      Android Settings to keep a copy there.";
    - failed, e.g. the phone is full: "The photo was added, but it couldn't be
      saved to the phone's gallery. It's kept in the app."
    [unit, with a fake saver; widget for the messages]
17. Given a photo with a gallery copy, then deleting it in the app (S03-16 AC8,
    S03-17 AC3), deleting its entry or feature, and AC10's clean-up never
    touch the gallery copy. `GallerySaver` has no delete. The delete dialogs
    say "The copy in the phone's gallery stays." for one photo and "Copies in
    the phone's gallery stay." for several (S03-16, S03-17). [unit, widget for
    the text]
18. Given a phone with Android 11 or later and, if one is available, a phone or
    emulator with Android 7 to 10:
    - a camera photo appears in the gallery app's "Wildlife Plan Tracker"
      album, and its SHA-256 equals the stored original's;
    - there is no permission prompt on Android 11 or later, and one on 7 to
      10 (changed on 2026-12-01, Q113, observation 198: it said "Android 10
      or later" and "7 to 9").
      Refusing it still attaches the photo, with AC16's message;
    - deleting the photo in the app leaves the gallery copy;
    - after the app is uninstalled, the gallery copy is still there.
    [manual, Needs device]

**Notes for the developer**

- Files in `core/photos/`, each an interface with one implementation (fakes
  live in `test/`):
  - `photo_source.dart` (image_picker);
  - `exif_reader.dart` (exif);
  - `image_size_reader.dart` (`dart:ui`);
  - `display_copy_maker.dart` (flutter_image_compress);
  - `gallery_saver.dart` (gal, Q72).
  Also `photo_intake.dart`, the photo rules of S03-23's sweep (no separate
  `photo_store.dart`: copies, paths and deletes are `FileStore`'s),
  `core/data/repositories/photo_repository.dart` (with the `file_states`
  writes),
  `features/photos/add_photos_sheet.dart`, and the "Photos on this phone"
  section in `features/properties/`. No package type appears outside its
  adapter.
- `ExifReader`: read the copy with the `exif` package (check the installed
  version's API) and fill S03-14's `ExifValues` from the tags in S03-14's
  notes. Any exception gives empty values. Record in the handoff which formats
  the installed version reads, HEIC included (Q62). Run it with `Isolate.run`
  if the package is pure Dart.
- `ImageSizeReader`: `dart:ui`'s `ImmutableBuffer.fromFilePath` and
  `ImageDescriptor.encoded` read the width and height from the file's header
  without decoding the image, and need no package. When they fail (for
  example, a HEIC the engine can't read), S03-14 AC6's EXIF size is used.
- `DisplayCopyMaker`: flutter_image_compress's file-to-file call (check the
  installed API), with JPEG output, quality 85, the EXIF orientation applied
  (its auto-correction option) and no EXIF kept in the copy. S03-14 AC10 gives
  the size to ask for. Check these on the phone and record them in the
  handoff, because the library's own size rules decide the result:
  - its width and height parameters are minimums, so ask for the exact
    target, and check that the long edge, not the short one, comes out at
    2,048 px;
  - whether it applies them before or after rotating, so that a portrait photo
    (orientation 6) comes out 1536 × 2048;
  - that it never enlarges a smaller photo, and rotates exactly once;
  - HEIC input on Android 9 or later, and on 7 or 8 if possible (Q62);
  - the time and memory for a large photo (48 megapixels or more).
  If a rule can't be met with the library, say so in the handoff and ask the
  analyst. Don't work around it with another package.
- `GallerySaver` (Q72): a thin wrapper over the `gal` package, approved by the
  owner. Its one method, `save(path, displayName)`, returns saved, permission
  refused or failed, mapped from `gal`'s results and exceptions (check the
  installed API). It hands over the stored original, so the gallery gets the
  same bytes, never re-encoded. Check on the phone and record in the handoff:
  - that `gal` saves into the album "Wildlife Plan Tracker" (its album
    option), and where the album's folder ends up;
  - which name the gallery file gets. If `gal` doesn't keep the name given,
    pass a temporary copy with that name. If it can't name the file at all,
    record what it does (Q73);
  - how it asks for permission on Android 7 to 9 and 10 or later (its
    access-check and request calls), so AC16's behaviour holds;
  - that it adds a file to the gallery and never touches others.
  If `gal` can't meet AC15 to AC17, say so in the handoff and ask the analyst.
  Don't fall back to a custom channel without the owner. iOS waits for NFR-12.
- image_picker: call `pickImage(source: ImageSource.camera)` with the rear
  camera, and `pickMultiImage(limit:)`, with no `maxWidth`, `maxHeight` or
  `imageQuality`, so the original is untouched. Check the installed version's
  rules for `limit`; if it must be at least 2, use `pickImage` from the gallery
  when one photo fits. Follow its Android setup for the installed version.
- Read each picked file once for its hash (`crypto`'s chunked SHA-256) before
  S03-14 AC9's screening, then copy the accepted ones through `FileStore`
  (S03-23), which deletes partial copies on failure. Run metadata reading and
  hashing with `Isolate.run`, so the screen stays smooth.
- Storage until sync (PHO-3, PHO-6): originals and display copies live in the
  app's private documents folder, under `photos/<propertyId>/` and
  `photos/<propertyId>/display/`. Nothing is uploaded, so every photo stays
  `queued`. A display copy is a fraction of its original's size; QA records
  real sizes in AC12. Nothing this sprint deletes the original of a photo that
  isn't deleted. Photos taken in the app are also in the gallery (AC15), and
  gallery photos are already there, so an uninstall loses only the app's data
  about them. Android's Auto Backup is settled by S03-22 (owner's decision O4,
  2026-11-30): it keeps only the database, so photos are never in it. Don't
  change those rules here.
- Wall-clock to UTC: build the local `DateTime(y, m, d, h, min, s)` and call
  `toUtc()`, as S03-5 AC7 does.
- If Android closes the app while the camera is open, the photo is lost before
  it reaches the gallery (image_picker's lost-data API is out of scope). Say
  in the handoff whether it happened on the test phone.

**Handoff (developer, 2026-12-01)**

- **Status.** Everything but AC14 is built and tested. The approved `exif`
  package failed the maintenance check (below), so it isn't added: the EXIF
  reader is an interface whose only implementation, `NoExifReader`, gives
  empty values, and AC14 waits for the owner (Q112). AC5's EXIF mapping is
  tested through a fake reader. The story stays `In progress` until Q112 is
  answered; QA can check the rest now.
- **Packages (AC1), checked on pub.dev on 2026-12-01 with Flutter 3.50.1 /
  Dart 3.14.0:**

  | Package | Version | Latest release | SDK constraint | Publisher | Platforms | Points, likes | Result |
  | --- | --- | --- | --- | --- | --- | --- | --- |
  | `image_picker` | 1.2.4 | 2026-10-06 | Dart ^3.11.0, Flutter >=3.41.0 | flutter.dev | Android, iOS, web, desktop | 160/160, 7,778 | Added |
  | `flutter_image_compress` | 2.5.1 (common 1.1.1) | 2026-07-25 (2.5.0 on 2026-07-17, 2.4.0 on 2025-01-02) | Dart >=2.12 <4, Flutter >=2.0 | fluttercandies.com (verified) | Android (minSdk 21), iOS, macOS, web, OHOS | 150/160, 1,832 | Added |
  | `gal` | 3.0.1 | 2026-11-15 (3.0.0 on 2026-11-12) | Dart ^3.11.0, Flutter >=3.41.0 | midoridesign.studio (verified) | Android (minSdk 24), iOS, macOS, Windows | 160/160, 606 | Added |
  | `exif` | 3.3.0 | **2023-10-09**, about 38 months ago | Dart >=2.12 <4 | **none (unverified)** | pure Dart | 140/160, 131 | **Not added** (Q112) |
  | `crypto` | 3.0.8 | (already a dependency, S03-26) | | dart.dev | | | Already there |

  All added with `flutter pub add` and pinned in `pubspec.lock`.
  `image_picker_platform_interface` (flutter.dev) is added as a **dev**
  dependency so tests can set a fake `ImagePickerPlatform`, as AC2 asks;
  CLAUDE.md's table should list it. No other package is added for photos and
  there is no new platform channel (a test checks both; the app's one channel
  is still S01-8's disk space check).
- **Android setup (for the main session's CI check).** In
  `app/android/app/src/main/AndroidManifest.xml`:
  - added `WRITE_EXTERNAL_STORAGE` with `android:maxSdkVersion="29"` (not 28:
    gal 3.0.1's Android setup asks for 29, since it writes album files by
    path up to API 29), and `android:requestLegacyExternalStorage="true"` on
    `<application>`, also from gal's setup;
  - `READ_EXTERNAL_STORAGE` and `READ_MEDIA_*` are still removed; no
    `CAMERA` (image_picker uses the camera app through an intent and needs
    none unless the manifest declares it); no `ACCESS_MEDIA_LOCATION`.
  - The plugins merge in no permission: gal's and flutter_image_compress's
    manifests declare none; image_picker adds its `FileProvider` and the
    photo-picker backport service. flutter_image_compress's manifest has
    `tools:overrideLibrary="androidx.heifwriter"`. No Gradle change.
- **What changed, and where.** The notes' `core/photos/` and
  `features/photos/` would break D10, so:
  - adapters in `app/lib/core/platform/` (D10): `photo_source.dart`
    (image_picker), `exif_reader.dart` (the interface and `NoExifReader`),
    `image_size_reader.dart` (`dart:ui`), `display_copy_maker.dart`
    (flutter_image_compress) and `gallery_saver.dart` (gal). Each package is
    imported only by its adapter (a test checks);
  - `app/lib/core/data/photo_intake.dart` (`PhotoIntake.prepare`,
    `PhotoIntakeTarget`, `PhotoIntakeResult`),
    `app/lib/core/data/repositories/photo_repository.dart`
    (`PhotoRepository`, `PhotoFiles` keys, `PhotoFileStates` for the sweep),
    `app/lib/core/data/photo_providers.dart`, and
    `app/lib/core/data/file_sweep.dart` (photos and `file_states`);
  - domain additions: `core/domain/photos/prepared_photo.dart`,
    `gallery_name.dart` (`galleryFileName`, `galleryAlbum`) and
    `photo_messages.dart` (every text of AC3, AC4, AC7, AC11, AC16, AC17);
    `deletedFileRetention` (30 days) in `core/domain/stored_files.dart`;
  - the shared sheet in `app/lib/core/widgets/add_photos_sheet.dart`
    (`AddPhotosSheet`, `showAddPhotosSheet`, `addPhotos`, `PhotoNotices`), not
    `features/photos/`: S03-16 to S03-18 live in three features, which can't
    import one another (D10);
  - `app/lib/features/properties/photo_storage_section.dart`, placed in
    Property details before "Saved imagery".
- **How it works, briefly.**
  - `addPhotos(context, ref, target:, notices:)` opens the sheet (rows
    disabled with the caller's text when none fit), calls the camera or the
    gallery (with how many fit as the limit), passes what comes back to
    `PhotoIntake`, and shows one snackbar with what to say. A form keeps one
    `PhotoNotices` so AC7's and AC16's messages show at most once while it is
    open. It returns `PreparedPhoto`s; S03-16 and S03-17 store them with
    `PhotoRepository.addAll` when the form is saved.
  - `PhotoIntake.prepare` reads each picked file once off the main isolate
    (first 32 bytes, size, chunked SHA-256), screens with S03-14 AC9, copies
    each accepted one through `FileStore`, reads EXIF from the copy, asks for
    a position only for a camera photo without EXIF GPS (30 s, once), reads
    the size (header, else EXIF), asks for the display copy, saves a camera
    photo to the gallery, and deletes every picker temp file at the end.
  - `PhotoRepository.addAll` checks the target (exists, same property, at
    most 20 live photos) and writes the rows through `RowWriter` and each
    `file_states` row in the same transaction (local table, written
    directly). A deleted target is written to (Q110).
  - The sweep names every photo's two paths; a photo deleted more than 30
    days ago (exactly 30 is kept) has its files released; then every
    `file_states` row for a photo is brought in line with the files there.
    When the original is gone, `upload_state` `queued` becomes null (nothing
    to upload). A photo row with no `file_states` row isn't given one.
- **To check on the phone (AC12, AC18; for QA, with these findings from the
  installed sources):**
  - flutter_image_compress (common 1.1.1, `CompressFileHandler`,
    `calcScale`): its width and height are minimums checked against the
    stored, unrotated image, and swapped first when the EXIF rotation is 90
    or 270. It scales by the smaller ratio, never above 1, and rotates once
    after scaling. So asking for S03-14 AC10's upright size gives that size
    with the long edge at 2,048 for normal photos. Its `toInt()` truncates,
    so an edge may come out 1 px short (2,047); a very thin image (10000 × 1)
    isn't scaled at all, since its short ratio is 1. Orientations 2, 4, 5 and
    7 (mirrored) are rotated but not mirrored. It reads the whole file and
    decodes it at full size before scaling (no `inSampleSize`), so a 48 MP
    photo needs about 190 MB for the bitmap: check time and memory there.
    HEIC goes through Android's decoder (Android 9+ expected).
  - gal 3.0.1: saves to `Pictures/Wildlife Plan Tracker`. On Android 7 to 10
    it writes by path and needs storage access, asked by `Gal.putImage`
    itself the first time (and again while refused, until "Don't ask
    again"); on 11+ it uses MediaStore's relative path and asks nothing.
    **Android 10 therefore also gets the prompt** (Q113). It names the
    gallery file after the file it is given, so the saver passes a temporary
    copy named `WPT_yyyyMMdd_HHmmss.<ext>` (the stored original's bytes) and
    deletes it after. `_2`, `_3` are added for names this app run already
    used; a name already in the gallery from before is made unique by gal
    (`WPT_…1.jpg` on 7 to 10) or MediaStore (`WPT_… (1).jpg` on 11+) (Q114).
    gal only adds files; `GallerySaver` has no delete.
  - image_picker 1.2.4: the camera through `pickImage(source: camera,
    preferredCameraDevice: rear)`; the gallery through
    `pickMultiImage(limit:)`, which for a limit of 1 calls `pickImage` from
    the gallery itself. No `maxWidth`, `maxHeight` or `imageQuality`. On
    Android the gallery is the system photo picker (no permission).
    Whether a photo is lost when Android closes the app during the camera is
    for QA to record.
  - Without an EXIF reader (Q112): a camera photo gets the phone's GPS and
    the clock's time (AC7); a gallery photo has no date or location of its
    own ("Date taken unknown", and its entry's or feature's location); and a
    HEIC whose header `dart:ui` can't read gets no size, so no display copy
    ("Preview not available", S03-16 AC10). Q62's first and fourth checks
    can't be done until Q112 is answered.
- **Manual checks.** AC4's start-up: a widget test starts the app with fake
  camera, gallery, gal and location and checks none is asked; QA confirms on
  the phone. AC13: a test scans the photo files for network and Google APIs
  (none); QA's manual search stands. AC1's CI build is the main session's.
- **Not wired yet (S03-16 and S03-17).** Nothing in the app opens the sheet
  yet; deleting an entry or a feature doesn't yet call
  `softDeleteForEntry` or `softDeleteForFeature`.
- **Suite (S03-14 and S03-15 together, on a machine shared with other
  agents' runs, load about 16 on 4 cores).** `flutter analyze`: no issues.
  Full `flutter test` in UTC: 3,786 passed, 13 skipped. With
  `TZ=America/Chicago`: 3,794 passed, 4 skipped, 1 failed on a 30-second
  timeout: QA's "a sweep and a restore started at the same moment … 10
  times" (`backup_restore_qa_test.dart`). It passes alone in 7 s in Central
  time, passed in the UTC run, and the whole file passed on a rerun in
  Central time. A rerun in UTC timed out once on another of that file's
  tests, "frozen before each of the 9 steps", which doesn't use the sweep,
  and then passed 3 of 3. Both look like load, not this story: the sweep's
  new work (reading photo rows and fixing `file_states`) runs inside the
  same store lock, after the reads the sweep already made. QA may want to
  rerun that file on a quiet machine.
- **Tests:** 146. In UTC 144 run, 1 is skipped (Central time only) and 1
  is the placeholder for AC14 (skipped, Q112); with `TZ=America/Chicago` the
  Central test runs and its UTC twin is skipped. Files: `test/core/data/photo_intake_test.dart`,
  `photo_repository_test.dart`, `photo_sweep_test.dart`,
  `photo_test_helpers.dart`; `test/core/platform/photo_source_test.dart`,
  `gallery_saver_test.dart`, `photo_adapters_test.dart`;
  `test/core/widgets/add_photos_sheet_test.dart`;
  `test/features/properties/photo_storage_section_test.dart`;
  `test/android_photos_setup_test.dart`; fakes in
  `test/support/photo_fakes.dart`.

**QA (2026-12-01, round 11a)**

- **Status stays In progress.** QA checked everything but AC14 (the real
  EXIF reader, `native_exif`, O21, being added). AC1 to AC4, AC6 to AC11,
  AC13 and AC15 to AC17 pass; **AC5 fails on D03-150 (major)**; AC12 and
  AC18 need a phone (checklist items 55 to 60).
- **D03-150:** `EngineImageSizeReader` gives the upright size (the
  engine applies the EXIF orientation), not the stored size its contract
  promises. A 40 × 30 JPEG with Orientation 6 reads as 30 × 40. Today,
  with orientation always 1, the copy happens to be right; once AC14
  gives Orientation 6, a 4032 × 3024 portrait photo would get a
  2048 × 2730 copy and a landscape size in its row. Fix it with AC14
  (swap back when `orientationSwapsSides`). QA's 2 skipped tests check
  it.
- **Passed checks:** D10 (each package only in its adapter in
  `core/platform/`, fakes in `test/support/`); D2 (photo rows only
  through `RowWriter`, `file_states` local in the same transaction); D12
  (only `photos/<propertyId>/<id>.<ext>` and `display/<id>.jpg`, the
  original byte for byte next to its copy, picker files deleted); NFR-8
  (no position for gallery photos, camera photos with EXIF GPS or
  skipped ones); the gallery names (`_2`, `_3` in one second, the next
  second fresh, one `PhotoIntake` for the app); the sweep's 30 days
  across DST and `file_states` put right for every mix of files; nothing
  at start-up through the real adapters; the manifest
  (`WRITE_EXTERNAL_STORAGE` up to API 29 and
  `requestLegacyExternalStorage`, Q113; the plugins merge in no
  permission); "Photos on this phone" and the "Add photos" sheet at
  320 dp with 1.0x to 2.0x text, both themes, 48 dp rows.
- **Q113 and Q114 (for the analyst):** QA agrees with both; gal's source
  confirms Android 10 needs the prompt for an album, so AC16 and AC18
  should read "Android 11 or later" and "7 to 10". Observations 196
  (the sweep and an unknown photo type, for the architect) and 197
  (storage access on 7 to 10 includes reading).
- QA's tests: `test/core/data/photo_intake_round11a_qa_test.dart` (20, 2
  skipped for D03-150), `test/features/properties/photos_round11a_qa_test.dart`
  (20). **Observation 173 closed** (2-minute timeouts on QA's two slow
  restore tests). Details: `docs/qa/sprint-03-report.md`, round 11a.

**Follow-up: AC14 with `native_exif` (developer, 2026-12-01)**

The owner answered Q112 with `native_exif` (O21). The two bullets above
about the missing EXIF reader no longer apply.

- **Package.** `native_exif` 0.8.0 (released 2026-05-08, verified publisher
  cloudacy.com, Flutter >=3.41, Dart ^3.11), added with `flutter pub add`.
  Its Android part has **minSdk 24** (the app's), depends on
  `androidx.exifinterface:exifinterface:1.4.2` through its own Gradle file,
  and its manifest declares nothing. **No manifest or Gradle change in the
  app.** CLAUDE.md's table already lists it (the main session's commit).
- **What changed.** `app/lib/core/platform/exif_reader.dart`:
  `NativeExifReader` is the app's reader (`exifReaderProvider`); `NoExifReader`
  stays for platforms without the plugin, and tests keep their fake
  (`FakeExifReader`). It opens the file with `Exif.fromPath`, reads the 11
  tags of S03-14's notes by their `ExifInterface` names (`Orientation`,
  `DateTimeOriginal`, `OffsetTimeOriginal`, `DateTimeDigitized`,
  `OffsetTimeDigitized`, `PixelXDimension`, `PixelYDimension`,
  `GPSLatitudeRef`, `GPSLatitude`, `GPSLongitudeRef`, `GPSLongitude`), and
  closes it. `exifValuesOf` maps them: text tags as written; whole numbers
  from text; GPS as the plugin gives it, unsigned decimal degrees (from
  `ExifInterface.getLatLong`), handed over as degrees over 10⁹ with zero
  minutes and seconds, so S03-14's rules keep 6 decimal places and the
  references still set the sign. Any failure gives empty values; a tag
  that fails or has another type is missing.
- **Formats.** Whatever `androidx.exifinterface` 1.4.2 reads: JPEG, PNG,
  WebP, HEIF/HEIC (Android 9 and later) and raw formats. So Q62's first
  check is "yes, from Android 9", to confirm on the phone.
- **AC14's file checks move to the phone** (the plugin runs on Android, as
  AC14 allows). In unit tests the plugin's Dart side runs against a mocked
  method channel: S03-14's fixture tags give AC2's result; a photo with
  neither date nor GPS gives neither; a file the plugin can't open, and a
  tag that fails, give empty or missing values without throwing.
- **Device check for QA (adds to AC12).** On a phone with Android 9 or
  later, from the gallery:
  1. a JPEG with a date and GPS: the stored photo has its EXIF date
     (`taken_at_source` `exif`) and position (`location_source` `exif`),
     and the right orientation;
  2. a HEIC with a date and GPS: the same, and record whether the display
     copy is made and upright;
  3. a JPEG with neither (for example a screenshot): "Date taken unknown"
     and no position of its own.
  Record whether the photo picker removed the GPS (Q66); if it did, the
  position is missing in 1 and 2 although the file had one.
- **Tests:** 8 for AC14 in `test/core/platform/photo_adapters_test.dart`
  (replacing the skipped placeholder), and the package checks in
  `test/android_photos_setup_test.dart` now expect `native_exif`, imported
  only by its adapter.

**Follow-up: D03-150 and observation 196 (developer, 2026-12-01)**

- **D03-150 fixed.** `ImageSizeReader.read` keeps its contract, the size
  as stored: `EngineImageSizeReader.read` now takes it from the file's own
  header (a JPEG's frame header, SOF0 to SOF15, found by walking the
  segments past EXIF; a PNG's `IHDR`), not from the engine, which applies
  the EXIF orientation. Other formats (HEIC) give null there, and the EXIF
  size is used, as before. A second method, `readUpright`, is the engine's
  size. `PhotoIntake` asks for the display copy at S03-14 AC10's size of
  the upright size when the reader knows it, else of the stored size with
  the EXIF orientation; the row keeps the stored size. So a turned JPEG
  gets an upright copy whether or not its EXIF orientation was read
  (QA's third test in that group still passes). QA's two D03-150 tests in
  `test/core/data/photo_intake_round11a_qa_test.dart` are unskipped (only
  `skip:` changed) and pass; 5 more in `photo_adapters_test.dart` and
  `photo_intake_test.dart`. `FakeImageSizeReader` gains `upright` (null by
  default).
- **Observation 196 fixed.** The sweep names each photo row's original by
  its stem, `photos/<propertyId>/<rowId>`, whatever its extension
  (`FileSweepRule.namedStems` and `releasedStems`, `pathStem`,
  `photoOriginalStem` in `core/domain/stored_files.dart`), so an original
  of a type this version doesn't know is kept with its row; past the 30
  days it goes like any photo's. `file_states.has_original` now follows the
  files the sweep listed and kept (by stem), not `FileStore.exists` on a key
  that can't be built for an unknown type. A stray whose stem names no row
  is still swept after a day. 5 tests in `photo_sweep_test.dart` (a newer
  type is simulated by setting the CHECK aside, as a newer schema would
  allow it). Left for the architect: a restore's `FileKey.tryParse` still
  refuses an extension this version doesn't list, so a backup from a newer
  version would arrive without such a file (O15 makes that a v1.0 concern).

**QA (2026-12-02, round 12b)**

- **Done.** AC14, D03-150 and observation 196 pass; with round 11a's
  results every criterion passes except AC12 and AC18, which need a
  phone (checklist items 55 to 60, and 81 for AC14's reads of real
  files, which AC14 allows to move to AC12).
- **AC14:** `NativeExifReader` asks for exactly the 11 tags by
  `ExifInterface`'s names and closes the reader; GPS (unsigned degrees
  from `getLatLong`) over 10⁹ keeps the same 6 decimals S03-14 reads
  from the camera's rationals, with the references setting the sign; no
  plugin, a failed or empty `initPath`, a failing tag or close, bad or
  missing GPS and 0, 0 give empty or missing values, never a throw
  (QA's 10 channel probes, with `native_exif` 0.8.0's Kotlin read).
- **D03-150 closed:** `read` gives the stored 40 × 30 for orientations 1
  to 8, a progressive JPEG, a JPEG whose APP1 holds a thumbnail with its
  own frame header, a PNG and every truncation; the copy is asked for
  upright in each case, with or without EXIF's orientation; a HEIF uses
  EXIF's size (1536 × 2048 for 4032 × 3024 at Orientation 6). Round
  11a's two tests pass unskipped.
- **Observation 196 closed:** an unknown type's original is kept with
  its row, released after 30 days (exactly 30 kept), `has_original`
  follows; the same id elsewhere is a stray. The same gap for
  documents is observation 231 (for the architect); a HEIC with no
  EXIF size gets no copy even when the engine knows its size
  (observation 232, item 81).
- QA's tests: `test/core/platform/exif_size_round12b_qa_test.dart` (18),
  `test/core/data/photo_round12b_qa_test.dart` (10), fixtures in
  `test/core/platform/round12b_image_fixtures.dart`. Details:
  `docs/qa/sprint-03-report.md`, round 12b.

---

### S03-16 Photos on log entries: the entry form, the Entry screen and the photo viewer

Status: Done
Traces: PHO-1 (several photos attached to a log entry), LOG-2 (an entry's photos), PHO-2 (date, time and location shown), PHO-4 (caption and "include in report"), PHO-6 (shown as not uploaded yet), PHO-10 (origin shown on thumbnails and in the viewer), LOG-8 (photos on late and back-filled entries), LOG-9 (deleting an entry), NFR-3, NFR-5; Q63, Q67, Q68, Q71, Q77

As a landowner, I want to add photos of the work when I log it, and look
through them later, so that each entry carries its evidence for the report.

**Acceptance criteria**

The entry form

1. Given the entry form, logging or editing (S01-11, S02-14), then below
   "Location on map" (S03-10) a section "Photos" has the button "Add photos",
   which opens S03-15's sheet. With photos, it shows "3 photos" and a thumbnail
   of each, at least 96 dp square, in order, from the display copy. Each
   thumbnail has a small origin badge in a corner (PHO-10):
   `Icons.photo_camera` for a photo taken in the app and `Icons.photo_library`
   for one imported from the gallery. The badge is white on a dark scrim, so it
   reads over any photo. LOG-1's quick add is unchanged: S01-11 AC5's taps
   still save an entry, with no photos. [widget, with a fake source and store]
2. Given photos are added, then each appears at once after the others, as a
   thumbnail with a progress indicator until S03-15 has prepared it. Given Save
   while one is still being prepared (a GPS fix included, S03-15 AC7), then the
   button reads "Saving photos…" and the entry is saved when preparing ends. A
   photo that fails to prepare is dropped with S03-15 AC6's message, and the
   rest are saved. [widget]
3. Given Save, then the entry (S01-11, or `LogEntryRepository.update` when
   editing) and its photo rows are written in one transaction. If that fails,
   nothing is written, the form stays open with "The entry couldn't be saved."
   (S01-11), and the photos stay on the form. [unit for the transaction, widget
   for the message]
4. Given the edit form, when only photos change (added, deleted, a caption or
   "Include in report"), then the entry row keeps its `updatedAt` and gets no
   `changes` rows, the photo rows are stamped, and the snackbar says "Entry
   updated" (Q71). Adding photos to a 2025 entry in 2026 doesn't make it late,
   since "Late" uses the entry's `createdAt` (S01-11). With no change at all,
   S02-14 AC5 still holds. [widget]
5. Given new photos that aren't saved yet, when the form is left by back or
   close, then a dialog "Discard 3 new photos?" says "They haven't been saved
   with the entry." with "Keep editing" and "Discard". When any of them was
   taken with the camera, the text adds "Photos you took are still in the
   phone's gallery." (S03-15 AC15). Discard deletes the app's files and closes
   the form; gallery copies stay. With no new photos, the form closes as
   before. [widget]

The photo viewer

6. Given a thumbnail is tapped, on the form or the Entry screen, then a
   full-screen viewer opens at that photo, titled "2 of 5". Swiping left and
   right moves through the entry's photos in order, and the title follows. The
   photo fills the width from its display copy and can be pinch-zoomed. Under
   it are:
   - the caption, or "No caption";
   - S03-14 AC12's date line, e.g. "Taken Mar 14, 2026 at 3:42 PM";
   - S03-14 AC11's location line, e.g. "30.75102, -98.67541 · From Feeder 4,
     since the photo has no location";
   - a switch "Include in report", on by default for entry photos (Q68);
   - "Not uploaded yet" (PHO-6);
   - its origin (S03-14 AC12, PHO-10), with the badge's icon. A photo taken in
     the app reads "Taken in app · Also in the phone's gallery", or "Taken in
     app · Not in the phone's gallery" when saving it there failed (S03-15
     AC16). An imported one reads "Imported from gallery".
   [widget]
7. Given the AppBar action "Edit caption", then a dialog "Caption" has a text
   field, "Cancel" and "Save". S03-14 AC12's rule is checked as the user types.
   Save stores the trimmed caption, or none. [widget]
8. Given the AppBar action "Delete photo", then a dialog "Delete this photo?"
   says "It will be removed from this entry." with "Cancel" and "Delete". For a
   photo with a gallery copy, it adds "The copy in the phone's gallery stays."
   (S03-15 AC17). Delete removes it, and the viewer shows the next photo (the
   previous one when it was the last) or closes when none are left. The
   snackbar says "Photo deleted". [widget]
9. Given the viewer was opened from the form, then the caption, "Include in
   report" and Delete change only the form, and are saved with Save (AC3).
   Given it was opened from the Entry screen, then they are saved at once
   through `PhotoRepository` (S03-15 AC8). [widget]
10. Given a photo with no display copy, then the viewer and its thumbnail show
    the original, decoded at screen size. Given that can't be decoded either,
    or its file is missing, then they show `Icons.image_not_supported` and
    "Preview not available on this phone", and the details, caption and Delete
    still work. [widget]
11. Given an entry whose "Location on map" is Feeder 4 (S03-10), then a gallery
    photo without GPS shows Feeder 4's position. After the entry's location is
    changed to Food plot 2 and saved, it shows the food plot's centroid. After
    Feeder 4 is added beside Food plot 2 (two features, O9), or the location
    is set to None, it shows the entry's logged position if the entry was
    logged on site (S03-19), and otherwise "No location". A photo with its own
    GPS keeps it throughout (Q67). (Two features added on 2026-11-30.)
    [widget]

The Entry screen

12. Given the Entry screen (S02-14 AC1) of an entry with photos, then a section
    "Photos" shows "3 photos" and the thumbnails, which open the viewer. With
    no photos the section isn't shown. [widget]
13. Given "Delete entry" (S02-14 AC10) on an entry with photos, then the
    dialog's text adds "Its 3 photos are deleted with it." When any of them has
    a gallery copy, it also adds "Copies in the phone's gallery stay." (S03-15
    AC17). Delete soft-deletes the entry and its photos in one transaction,
    with the same `deletedAt`, and their files are kept (S03-15 AC10, Q63).
    S03-18 adds files to this line. [widget for the text, unit for the
    transaction]

Checks

14. Given the form's photo section, the viewer and the Entry screen with sample
    photos, then they pass `androidTapTargetGuideline` and
    `textContrastGuideline` in both themes. Each thumbnail's semantics label
    reads "Photo 2 of 5, taken in app, Mar 14, 2026" or "Photo 2 of 5,
    imported from gallery, Mar 14, 2026", without the date when it has none.
    The origin badge passes `textContrastGuideline` over a white and a black
    photo. [widget]
15. Given a phone in airplane mode, when an entry is logged with two camera
    photos and one gallery photo, a caption is set, "Include in report" is
    turned off on another photo, one photo is deleted from the Entry screen, and
    the app is force-stopped and reopened, then the entry has its two photos
    with their caption and setting. Both camera photos are in the gallery's
    "Wildlife Plan Tracker" album, including the one deleted in the app.
    Swiping and pinch zoom work one-handed, and saving with photos feels as
    quick as without (NFR-3). [manual, Needs device]

**Notes for the developer**

- Files: `features/photos/photo_section.dart` (the thumbnails and count, reused
  by S03-17), `photo_viewer_screen.dart` (one viewer with two modes: the form's
  state or the repository; S03-17 uses the second), `caption_dialog.dart`, and
  the entry form and Entry screen changes in `features/log/`.
- The form holds a list of photo items: saved ones (from `watchForEntry`) with
  pending edits, and prepared ones (S03-15). Save applies them through
  `PhotoRepository` inside the entry's transaction.
- The viewer is outside the shell, opened with `context.push` (S02-14's note),
  e.g. `/log/:id/photos/:photoId` for a saved entry. The form passes its
  in-memory list to the route.
- Thumbnails decode with `cacheWidth` for their size, so 20 of them don't decode
  20 full images. NFR-3's 300 ms covers the database write; photos are
  prepared before Save.
- AC11 uses S03-14 AC11 with the entry's linked feature when it has exactly
  one (`entry_features`, S03-7 AC5; changed on 2026-11-30 from
  `map_feature_id`), read through S03-7's `getFeature`, which also returns
  deleted features.

**Handoff (developer, 2026-12-01)**

- **Where things are.** The notes' `features/photos/photo_section.dart` and
  `caption_dialog.dart` would be shared by `features/log` and
  `features/map`, which can't import one another (D10), so:
  - `app/lib/core/widgets/photo_section.dart`: `PhotoSection` (heading,
    "3 photos", thumbnails, "Add photos"), `PhotoThumbnail` (96 dp, origin
    badge, AC14's semantics label), `OriginBadge` (white icon on a `#CC000000`
    scrim), `StoredPhotoImage` (display copy, else the original decoded at
    the shown size with `cacheWidth`, else `Icons.image_not_supported` and
    "Preview not available on this phone", AC10) and `PreviewNotAvailable`;
  - `app/lib/core/widgets/photo_list.dart`: `PhotoList` (what the viewer
    reads and changes) and `FormPhotoList`, the form's photos in memory
    (saved ones with pending edits, new prepared ones, placeholders while
    preparing) and its `PhotoChanges` for Save;
  - `app/lib/features/photos/photo_viewer_screen.dart` and
    `caption_dialog.dart`: the viewer is a feature of its own, reached only
    by route, so no feature imports it. Routes (outside the shell):
    `/log/:entryId/photos/:photoId` and `/map-features/:featureId/photos/:photoId`
    (saved mode), and `/photo-viewer?photoId=` with the form's
    `FormPhotoList` as `extra` (form mode).
  - `app/lib/core/domain/photos/photo_item.dart` (`PhotoItem`, the semantics
    label, "2 of 5", the origin line), texts in `photo_messages.dart`, and
    `entryPhotoPlace`/`photoLocationIn` in `photo_location.dart`.
- **Data.** `EntryService` (`core/data/entry_service.dart`) now takes the
  photos: `add`/`update` apply a `PhotoChanges` in the entry's transaction
  (AC3), a change of photos alone counts as a change but leaves the entry's
  `updated_at` and writes no `changes` rows (AC4), and `softDelete`/`restore`
  take the entry's photos with the same `deleted_at` (AC13, D3; "Undo" in
  `core/widgets/entry_tile.dart` restores them too). Its `photos` argument
  is optional (it defaults to a repository that stamps like `entries`), so
  QA's round 11a test that builds `EntryService` without it is unchanged.
  `PhotoRepository` gains `applyChanges`, `restoreDeletedWith`,
  `watchItemsForEntry`/`Feature`, and `addAll` takes captions and settings
  chosen before saving. Providers in `core/data/photo_providers.dart`
  (`entryPhotosProvider`, `entryPhotoPlaceProvider`, ...);
  `photoRepositoryProvider` moved to `core/data/providers.dart` (re-exported).
- **The form** (`features/log/entry_form_screen.dart`): "Photos" below
  "Location on map"; `addPhotos` gets the form's photos for S03-14 AC9's
  screening and shows placeholders through a new `onPicked` hook. Save while
  preparing reads "Saving photos…" and waits. Leaving with new photos asks
  (AC5) through `PopScope`; Save and Discard wait for the frame that lets
  the route pop. A refused photo write (an `ArgumentError`) now gets "The
  entry couldn't be saved." like a failed one. New photos deleted in the
  form's viewer lose their files at once; saved ones are deleted on Save.
- **The Entry screen**: "Photos" after "Location on map", shown only with
  photos; the delete dialog adds `deletedWithText` (AC13).
- **AC11**: the fallback is the entry's one linked feature (none with
  several, O9) and its logged position checked against the boundary now
  (S03-6 AC15); the form uses its current "Location on map", the viewer from
  the Entry screen follows the saved links as they change.
- **Assumptions.** "Discard 1 new photo?" / "It hasn't been saved with the
  entry." for one photo (AC5 gives the plural only). The thumbnails count
  ("3 photos") leaves out photos still being prepared. When the viewer
  deletes the last photo it closes and the screen under it says "Photo
  deleted".
- **Manual (AC15)**: for QA on a phone.
- **Tests**: `test/features/log/entry_photos_test.dart` (24 widget, AC1 to
  AC14, guidelines in both themes), `test/core/data/entry_photos_test.dart`
  (the service's transactions, shared with S03-17), and
  `test/core/domain/photos/photo_item_test.dart` (14). Harness:
  `test/support/photo_widget_helpers.dart` (`PhotoTestApp`,
  `ScriptedPhotoIntake`).

**QA (2026-12-02, round 12b)**

- **Failed QA.** AC1, AC3 and AC6 to AC14 pass; AC15 needs a phone
  (checklist item 82); AC2, AC4 and AC5 fail on four defects. Each has a
  skipped QA test in `test/features/log/entry_photos_round12b_qa_test.dart`
  that fails with `--run-skipped` and should pass once fixed.
- **D03-170 (major):** Back while Save waits ("Saving photos…"), then
  "Discard", still saves the entry, with the new photos (and receipts,
  S03-18 AC8) whose files Discard has just deleted. Save and Discard
  both wait on `_photos.idle`; Save resumes first and reads the changes.
  Either don't offer Discard while Save waits, or let Discard cancel the
  waiting save; only one of them should close the form.
- **D03-171 (minor):** a photo edit that changes nothing ("Include in
  report" off and on, or the same caption saved) still says "Entry
  updated" (S02-14 AC5), though nothing is written. The same for a
  receipt's kind set back.
- **D03-172 (minor, with S03-17):** photos being prepared aren't counted
  toward the 20: with 18 photos, two picks of 2 while the first is
  prepared leave 22 on the form, and Save fails until two are deleted.
- **D03-173 (minor):** Back while photos are still being prepared asks
  "Discard 0 new photos?".
- **Passed checks:** D10 (shared pieces in `core/`, the viewer reached
  only by route), D2 and D3 (one transaction each: QA's SQLite triggers
  refusing a receipt delete, a photo restore and a receipt insert leave
  nothing half-done; a refused photo write on an edit rolls back the
  entry's change and keeps the photo on the form), Undo from the
  Entries list (LOG-9) with photos and receipts, the viewer's routes,
  "Saving photos…" disabled, the 20 on the form, large text at 320 dp
  in both themes. Observations 233 and 235 (the gallery sentence when
  the copy failed; typing while Save waits) and 239 (the developer's
  choices: agreed). Details: `docs/qa/sprint-03-report.md`, round 12b.

**Handoff (developer, 2026-12-02, round 12b's defects)**

- **D03-170 (major): leaving isn't offered while Save runs.** Of QA's two
  fixes, refusing is the safer one: once Save has started (validation,
  waiting for photos or, since S03-19, for the position, and the write),
  back does nothing and no dialog opens; the button already reads
  "Saving photos…" (or "Finding your position…"), and the save finishes
  and closes the form within S03-15 AC7's 30 s at most. Cancelling
  instead would need a flag checked between `idle` and the write, but the
  wait can end and the write begin while the dialog is still open, so
  "Discard" could be chosen after the entry is already being written,
  and its file deletes would then race the transaction: the same defect
  in a narrower window. Refusing has no window at all, never deletes a
  file a saved row names, and keeps the user's earlier choice (Save); an
  unwanted entry can still be deleted, with Undo. The reverse case is
  closed too: once "Discard" is chosen (while photos are still being
  prepared), Save is disabled and refused, so only Discard closes the
  form. `PopScope.canPop` is false while saving or discarding, and
  `_confirmLeave` returns at once then
  (`app/lib/features/log/entry_form_screen.dart`).
- **D03-171: an edit that puts a value back is no change.**
  `FormPhotoList` keeps the saved photos as the form opened, and
  `setCaption` and `setIncludeInReport` drop a pending value equal to the
  saved one, so `PhotoChanges` is empty and S02-14 AC5 holds (no "Entry
  updated", nothing written). `FormDocumentList.setKind` does the same for
  a receipt's kind (`app/lib/core/widgets/photo_list.dart`,
  `document_list.dart`).
- **D03-172: photos being prepared count toward the 20.**
  `PhotoIntakeTarget` gains `reserved` (photos still being prepared from
  an earlier pick) and `remaining`; `addPhotos` offers `remaining`, and
  `screenPhotos` takes `reserved` off the room, so the second sheet says
  "An entry can have up to 20 photos." when the first pick fills it. The
  form passes `FormPhotoList.preparingCount`
  (`app/lib/core/domain/photos/photo_screening.dart`,
  `app/lib/core/data/photo_intake.dart`,
  `app/lib/core/widgets/add_photos_sheet.dart`). S03-17's part is under
  S03-17.
- **D03-173: the dialog counts photos being prepared.** "Discard 2 new
  photos?" while they are prepared; `onPicked` now also says where the
  photos came from, so the camera sentence shows for a camera photo still
  being prepared. Discard waits for them and deletes their files, as
  before.
- **Not changed:** a photo picked twice in two picks made while the first
  is still being prepared isn't screened as a repeat, since its hash is
  only known once prepared (QA's aside under D03-172; Q132).
- **Tests.** QA's five skipped tests in
  `app/test/features/log/entry_photos_round12b_qa_test.dart` are unskipped
  (only `skip:` changed) and pass. New:
  `app/test/features/log/entry_form_photo_fixes_test.dart` (9 widget: back
  while saving, Save refused after Discard, a caption set and cleared, a
  receipt's kind set back, the limit with photos being prepared on the
  form and a feature filled meanwhile, the camera sentence while
  preparing, the remove dialog at 320 dp with 2.0x text in both themes)
  and `app/test/core/domain/photos/photo_limit_reserved_test.dart` (4).
  Each fails without its fix.

**QA (2026-12-02, round 13b)**

- **Done.** AC1 to AC14 pass; AC15 needs a phone (checklist items 82 and
  102). D03-170 to D03-173 are closed: round 12b's five skipped tests
  pass unskipped, with only `skip:` changed.
- **D03-170:** QA agrees with refusing rather than cancelling. QA's
  probes in `app/test/features/log/entry_form_round13b_qa_test.dart`:
  Back and Discard, then a tap on the disabled Save and a second Back;
  "Keep editing" then Save; the photos finishing while the dialog is
  open; a refused write, then Back and Discard; Back while "Saving
  photos…" on the edit form, and while "Finding your position…" with a
  receipt. In every order nothing is saved without its files and no
  saved file is deleted. Back gives no feedback while Save runs
  (observation 272).
- **D03-171, D03-172, D03-173:** closed, with QA's probes (a caption
  with spaces around the saved one; a camera photo that fails to prepare
  frees its place; prepared, camera and gallery photos with a file).
- **"Saving photos…"** overflows the app bar at 2.0x text on 320 and 360
  dp (D03-193, S03-19's): 200% text is NFR-10 (Next) and the button is
  disabled meanwhile, so it doesn't hold this story; the fix for
  "Finding your position…" covers it. Details:
  `docs/qa/sprint-03-report.md`, round 13b.

---

### S03-17 Photos on map features

Status: Done
Traces: MAP-4 (each map feature has photos; moved in from the out-of-scope list), PHO-1 (photos attached to map features), PHO-2 (a photo without GPS takes the feature's location), PHO-4, PHO-6, PHO-10; Q63, Q67, Q68

As a landowner, I want to keep photos of a feeder, a blind or a burn unit on its
map feature, so that I can see what each place looks like.

**Acceptance criteria**

1. Given a feature's sheet (S03-10 AC1), then a section "Photos" below the notes
   shows "2 photos" and S03-16's thumbnails with their origin badges (S03-16
   AC1, PHO-10), and has the button "Add photos"
   (S03-15's sheet, which says "A map feature can have up to 20 photos." when
   it is full). With none, it says "No photos yet." above the button. [widget,
   with a fake source]
2. Given photos are taken or picked, then each shows with a progress indicator
   while S03-15 prepares it, and is saved to the feature, after the others, as
   soon as it is ready. The snackbar says "2 photos added" ("1 photo added"),
   and S03-14 AC9's messages say "this map feature". Closing the sheet while
   photos are being prepared still saves them. [widget]
3. Given a thumbnail is tapped, then S03-16's viewer opens in its saved mode,
   with "Edit caption", "Include in report" (off by default for feature photos,
   Q68) and "Delete photo". The delete dialog says "It will be removed from
   Feeder 4.", with S03-15 AC17's gallery line for a photo taken in the app.
   [widget]
4. Given a photo without GPS on Feeder 4, then its location line reads
   "30.75102, -98.67541 · From Feeder 4, since the photo has no location".
   After Feeder 4 is moved (S03-10 AC5), it shows the new position. A burn
   unit's photo without GPS shows the area's centroid (S03-14 AC11). [widget]
5. Given "Delete" on a feature with photos (S03-10 AC6), then the dialog adds
   "Its 2 photos are deleted with it.", and "Copies in the phone's gallery
   stay." when any has a gallery copy (S03-15 AC17). Delete soft-deletes the
   feature and its photos in one transaction, with the same `deletedAt`, and
   their files are kept (Q63). Entries linked to the feature keep their own
   photos. [widget for the text, unit for the transaction]
6. Given the map, then a feature with photos looks the same as one without:
   photos show only in the sheet. (Photo points with a bearing are PHO-8,
   Next.) [widget]
7. Given the sheet's photo section with sample photos, then it passes
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
8. Given a phone in airplane mode, when a photo is taken from a feeder's sheet
   with the camera app's location tagging off and the phone's location on,
   then it gets the phone's GPS position, and it is also in the gallery's
   "Wildlife Plan Tracker" album. A gallery photo without a location shows the
   feeder's position. After a force-stop and reopen, both are on the feeder.
   [manual, Needs device]

**Notes for the developer**

- Files: the photo section in `features/map/feature_sheet.dart`, reusing
  `features/photos/`. Saving goes through `PhotoIntake` and
  `PhotoRepository.addAll(featureId:)` (S03-15), run by a provider or service
  that outlives the sheet (AC2).
- The viewer's route for a feature's photos can be
  `/map/features/:id/photos/:photoId`, outside the shell.
- Photos aren't added on the feature form (S03-9) while the feature is new,
  only from its sheet once it is saved, so a feature never has unsaved photos.

**Handoff (developer, 2026-12-01)**

- **The sheet** (`features/map/feature_sheet.dart`): "Photos" (with "No
  photos yet." when empty) comes after S03-10's buttons, which is still
  below the notes: placed above them it pushed the buttons out of the
  sheet's first view. The sheet's list is lazy, so two of S03-10's "Edit"
  tests scrolled the details out of the tree; they now call a new
  `scrollSheetToTop` before their unchanged assertions
  (`test/features/map/feature_sheet_test.dart`, harness only).
- **Adding (AC2)**: `addPhotos` with `onPicked` (placeholders) and
  `onPrepared`, which saves through `FeatureService.addPhotos` (a provider
  that outlives the sheet), so closing the sheet while preparing still
  saves; the snackbar says "2 photos added" before any skipped-photo
  message.
- **Viewer (AC3, AC4)**: the saved mode at
  `/map-features/:featureId/photos/:photoId`; "It will be removed from
  Feeder 4." uses the feature's name, and the location follows the feature
  as it moves (`MapFeatureRepository.watchFeature`, a small read added).
- **Delete (AC5)**: `FeatureService.softDelete` (`core/data/feature_service.dart`)
  deletes the feature and its photos with one `deleted_at`; links and the
  entries' own photos stay.
- **Not done, as the notes say**: photos aren't added on the feature form,
  only from the saved feature's sheet. The coordinator's message mentioned
  the feature form; the criteria and notes keep it to the sheet.
- **AC6**: the map scene is the same with and without photos (a test
  compares the drawn points). `map_screen.dart` isn't touched.
- **Manual (AC8)**: for QA on a phone.
- **Tests**: `test/features/map/feature_photos_test.dart` (12 widget),
  plus the feature cases in `test/core/data/entry_photos_test.dart`.

**QA (2026-12-02, round 12b)**

- **Failed QA on one minor defect.** AC1 and AC3 to AC7 pass; AC8 needs
  a phone (checklist item 83); AC2 fails on D03-172.
- **D03-172 (minor, with S03-16):** photos being prepared aren't counted
  toward the 20. With 18 photos on a feature, a second pick of 2 while
  the first 2 are prepared is offered 2 more; the second batch's
  `addAll` throws an `ArgumentError`, which escapes the sheet's
  `on Exception`: no message, the photos vanish, their files wait for
  the sweep. QA's skipped test in
  `test/features/map/feature_photos_round12b_qa_test.dart` fails with
  `--run-skipped`. Count the photos being prepared, and catch the
  refusal with a message.
- **Passed checks:** the section after S03-10's buttons and below the
  notes; closing the sheet mid-preparation still saves; one transaction
  for the feature and its photos (QA's trigger refusing the photos'
  delete leaves the feature live; a second delete changes nothing);
  PHO-2 for a point, a moved point, an area and QA's fence line
  (halfway); NFR-8 (a position only for a camera photo without EXIF
  GPS, while adding); 320 dp at 2.0x in both themes. Details:
  `docs/qa/sprint-03-report.md`, round 12b.

**Handoff (developer, 2026-12-02, D03-172)**

- **The feature sheet counts its photos being prepared.** `_addPhotos`
  passes the sheet's placeholders as `PhotoIntakeTarget.reserved` (see
  S03-16's handoff), so a second pick near the limit is offered what is
  left, or none with "A map feature can have up to 20 photos.".
- **A refused save is caught.** `onPrepared` now catches
  `ArgumentError` and `StateError` as well as `Exception`. When the
  feature has filled meanwhile (another write, or a later sync), the
  prepared photos' files are deleted at once and the snackbar says S03-14
  AC9's "A map feature can have up to 20 photos, so 2 weren't added."
  (`overLimitMessage`, now public in `photo_screening.dart`); another
  failure deletes them too and keeps "The photo couldn't be added. Try
  again." (`app/lib/features/map/feature_sheet.dart`, the photo code
  only).
- **Tests.** QA's skipped test in
  `app/test/features/map/feature_photos_round12b_qa_test.dart` is
  unskipped and passes; `entry_form_photo_fixes_test.dart` adds "when the
  feature fills while its photos are being prepared".

**QA (2026-12-02, round 13b)**

- **Done.** AC1 to AC7 pass; AC8 needs a phone (checklist item 83).
  D03-172 is closed: round 12b's skipped test passes unskipped (only
  `skip:` changed), and a refusal is caught with S03-14 AC9's message.
- **Observation 271 (low):** a sheet closed while 2 photos are prepared
  and opened again doesn't count them, so near the limit it offers 2
  more; the feature never passes 20 and nothing is thrown, but the closed
  sheet's photos are refused with no message (its context is gone). QA's
  skipped test is in `app/test/features/log/entry_form_round13b_qa_test.dart`.
  Details: `docs/qa/sprint-03-report.md`, round 13b.

---

### S03-18 Receipts and other documents on entries and the property

Status: Done
Traces: LOG-2 (a receipt photo on an entry, kept apart from the evidence photos), PHO-5 (receipts, contracts, appraisal district letters and TPWD correspondence on the property or an entry), PHO-1 (taking the receipt photo in the app), NFR-2; Q61, Q63, Q64, Q70

As a landowner, I want to keep the receipt for a job with its entry, and my
contracts and letters with the property, so that I can show the costs and the
paperwork when I need them.

Receipts and documents are `documents` rows (the requirements' Document entity:
receipt, letter or other), not photos (Q70). They never appear among an
entry's photos, in the viewer or in photo counts, and they open in another app,
as plan files do (S02-10). A receipt can be a photo taken in the app, a photo
from the gallery, or a file such as a PDF.

**Acceptance criteria**

On an entry

1. Given the entry form, logging or editing, then below "Photos" (S03-16) a
   section "Receipts and documents" has the buttons "Add receipt photo"
   (S03-15's sheet) and "Attach files" (the file picker, several files,
   offering S02-10 AC1's document and image extensions). Each item is a row:
   the file name, a subtitle such as "Receipt · 1.2 MB" (section 1), a
   thumbnail for a JPEG or PNG or the file type's icon otherwise, and a "File
   options" menu. [widget, with fake pickers]
2. Given a file or photo is added, then:
   - it is kept as picked, with no resizing or conversion, through `FileStore`
     (kind document, S03-23), at `documents/<propertyId>/<documentId>.<extension>`
     (S01-8's path), with its `content_hash` (S03-7 AC13);
   - it gets a `documents` row of kind `receipt` with its MIME type (S02-10
     AC1, or S03-14 AC1 for a photo) and size, and `log_entry_id` is set when
     the entry is saved, in the entry's transaction (as in S03-16 AC3);
   - a camera photo is named after the local date and time, e.g. "Receipt
     2026-03-14 1542.jpg". Like every photo taken with the app's camera, it is
     also saved to the phone's gallery, in the "Wildlife Plan Tracker" album,
     under that name, as S03-15 AC15 to AC17 say (Q73). Its `file_states`
     row (kind `document`) records the result in `gallery_copy`, and S03-15
     AC16's messages apply (changed on 2026-11-30: the column moved from
     `documents` to `file_states`, F3);
   - no metadata is read and no position is asked for. [unit for the service,
     widget for the rows]
3. Given "File options", then it lists "Receipt", "Letter or correspondence"
   and "Other", with the current kind checked, and "Remove". Choosing a kind
   changes it. "Remove" asks "Remove Contract.pdf?" with "It will be removed
   from this entry.", "Cancel" and "Remove". For a receipt photo with a gallery
   copy, it adds "The copy in the phone's gallery stays." (S03-15 AC17). On the
   form, these apply with Save. [widget]
4. Given the limits (Q61), then:
   - a file over 50 MB gives "Contract.pdf is larger than 50 MB, so it can't be
     attached." (S02-10 AC5's message);
   - more than 10 on an entry gives "An entry can have up to 10 receipts and
     documents.", and nothing from that pick is attached;
   - a file S02-10 AC1 doesn't know gives "Invoice.xlsx can't be attached.
     Choose PDF, Word (DOC or DOCX), OpenDocument (ODT), RTF or text (TXT)
     files, or photos (JPG, PNG, HEIC or TIFF).";
   - receipts and documents don't count toward S02-10's plan limits, and the
     entry's photos don't count toward these (Q64). [unit for the checks,
     widget for one message]
5. Given the Entry screen (S02-14 AC1) of an entry with receipts or documents,
   then a section "Receipts and documents" lists the rows. Tapping one opens it
   in another app through `DocumentOpener`, with S02-10 AC7's message when no
   app can. With none the section isn't shown. [widget, with a fake opener]
6. Given an entry with 2 photos and a receipt photo, then its photo section says
   "2 photos", the viewer swipes through 2, and the receipt appears only under
   "Receipts and documents". [widget]
7. Given "Delete entry" on an entry with 3 photos and 2 files, then the
   dialog's line (S03-16 AC13) reads "Its 3 photos and 2 files are deleted
   with it." Without photos it reads "Its 1 file is deleted with it." S03-16
   AC13's gallery line also counts receipt photos with a gallery copy. The
   entry's documents are soft-deleted in the same transaction, with the same
   `deletedAt`, and their files are kept (Q63). [widget for the text, unit for
   the transaction]
8. Given new receipts or documents on the form that aren't saved, then S03-16
   AC5's dialog counts them too: "Discard 3 new photos and 1 file?", or
   "Discard 1 new file?" with no new photos. Its gallery sentence also covers
   receipt photos taken with the camera. Discard deletes the app's copies;
   gallery copies stay. [widget]

On the property

9. Given the Property details screen (S03-1 AC4), then a section "Documents"
   lists the property's documents that belong to no entry and aren't plan files
   (`planSource` files are on the Plan screen), oldest first. "Add document"
   opens a sheet with "Take photo", "Choose from gallery" and "Choose files". A
   new document's kind is "Letter or correspondence" (Q70). A photo taken
   there is also saved to the gallery, as in AC2. Rows, the menu and opening
   work as on an entry, but changes are saved at once, and "Remove"
   says "It will be removed from Hilltop Ranch." With none, the section says "No
   documents yet. Keep contracts, letters from your appraisal district or TPWD,
   and other papers here." [widget, with fake pickers and opener]
10. Given a property with 100 documents, then adding another gives "A property
    can have up to 100 documents." Each file is limited to 50 MB, as on an
    entry. [unit]

Data and tidying

11. Given `DocumentRepository`, then:
    - `watchForEntry(entryId)` and `watchPropertyDocuments(propertyId)` (no
      entry, no `planSource`) leave out deleted documents. `watchForProperty`
      keeps S01-6's meaning (every live document of the property, plan
      files and receipts included). (Reworded on 2026-12-03 to match the
      build, observation 239: it named `watchForProperty` for AC9's list.)
    - `setKind` and `softDelete` stamp the common columns;
    - adding to an entry throws an `ArgumentError` when the entry belongs to
      another property. A deleted entry doesn't stop it, as for photos
      (S03-15 AC8; O18, 2026-11-30: a deleted entry was refused; confirmed
      by the owner's answer to Q110 on 2026-11-30);
    - `releaseIfUnlinked` (S02-5) never touches a receipt or a property
      document. [unit]
12. Given S03-23's start-up sweep, with S03-15's photo rules, then it also
    deletes the files of receipts and property documents deleted more than 30
    days ago. Files under `documents/` that no row names are already S03-23's.
    Plan files keep S02-5's rules. (Changed on 2026-11-30: one sweep, F7.)
    It then brings each receipt's and document's `file_states` row in line
    with the files it keeps, as S03-15 AC10 does for photos: with no file
    kept, `has_original` is false and no upload is queued. (Added on
    2026-12-02 (observation 230).)
    [unit]

Checks

13. Given both sections with sample rows, then they pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]
14. Given a phone in airplane mode, when a receipt is photographed for an
    entry, a PDF receipt is attached from Downloads, a letter is added to the
    property, each is opened from its row, and the app is force-stopped and
    reopened, then all three are there with their kinds, and each opens in
    another app. The receipt photo is also in the gallery's "Wildlife Plan
    Tracker" album. [manual, Needs device]

**Notes for the developer**

- Files: `features/documents/` (the section, the rows and the kind menu, shared
  by the entry form, the Entry screen and Property details), an attachment
  service in `core/data/`, and the `DocumentRepository` additions.
- File picking: give S02-10's `PlanFilePicker` a sibling, or a parameter for the
  extensions to offer, without changing the plan flow.
- A receipt photo from the gallery or camera comes through `PhotoSource`
  (S03-15) but not `PhotoIntake`: it is copied as a document with
  `FileStore` (S03-23), so it has no display copy and isn't a photo row. A camera
  receipt photo then goes to `GallerySaver` (S03-15), like any photo taken in
  the app.
- `documents.log_entry_id` is a foreign key from S03-7.
- The report's "Supporting documents" section (section 8 in the requirements,
  RPT-2) will list receipts and documents later. Nothing reads them this
  sprint.

**Handoff (developer, 2026-12-01)**

- **Where things are.** The notes' `features/documents/` would be shared
  by `features/log` and `features/properties` (D10), so:
  - `app/lib/core/domain/attachments.dart`: kinds and labels, the
    subtitle, `receiptPhotoName`, `checkAttachments` (AC4, AC10: type,
    then 50 MB, then 10 on an entry or 100 on the property; a pick with a
    message attaches nothing, as S02-10 does), the texts, and `DocumentItem`
    (a row, with its `fileKey` built as `Document.fileKey` builds it);
  - `app/lib/core/data/attachment_service.dart`: `AttachmentService`
    (`attachFiles`, `attachPhoto`, `discard`), `PreparedDocument` and
    `DocumentChanges`; `app/lib/core/data/document_providers.dart`;
  - `app/lib/core/widgets/documents_section.dart`: `DocumentsSection`,
    `DocumentRow` (thumbnail for JPEG/PNG, else the type's icon; "File
    options" with the kinds checked and "Remove", which asks), and the
    flows `addReceiptPhoto`, `attachFiles` and `openDocumentItem`;
    `app/lib/core/widgets/document_list.dart`: `FormDocumentList`;
  - `app/lib/features/properties/property_documents_section.dart`, placed
    between "Photos on this phone" and "Saved imagery".
- **Files and photos (AC2).** Through `FileStore` (kind document) at
  `documents/<propertyId>/<documentId>.<ext>`, the extension worked out as
  `Document.fileKey` works it out (the name's, else the type's), with the
  copy's SHA-256 and its measured size. A receipt photo comes through
  `PhotoSource` but not `PhotoIntake`: its type from its first bytes, no
  metadata, no position, no display copy; a camera one is named "Receipt
  2026-03-14 1542.jpg" from the local time and saved to the gallery under
  that name (`GallerySaver`), its `file_states` row (kind `document`) keeps
  `gallery_copy`, and S03-15 AC16's messages show once per form. The file
  picker is S02-10's `PlanFilePicker` with every S02-10 AC1 extension, as
  it already takes them; the plan flow is unchanged.
- **Data (AC11).** `DocumentRepository` gains `addAttached` (checks the
  entry's property and the limits, writes the rows and their `file_states`
  rows, joins the caller's transaction; a deleted entry doesn't stop it),
  `watchForEntry`, `watchPropertyDocuments` and `watch…Items` (with the
  gallery copy), `setKind`, `applyChanges`, `softDeleteForEntry` and
  `restoreDeletedWith`. **Naming:** AC11 says `watchForProperty` should
  leave out entries' documents and plan files, but S01-6's tests use
  `watchForProperty` for plan files, so it keeps its meaning and the new
  list is `watchPropertyDocuments`. `PlanDocumentRepository.release` now
  returns null for anything but a plan file. `EntryService` writes the
  form's `DocumentChanges` in the entry's transaction and deletes and
  restores them with the entry (AC7, D3).
- **Screens.** The entry form: "Receipts and documents" below "Photos";
  kinds and removals apply with Save (a new one removed loses its copy at
  once); AC8's dialog counts photos and files. The Entry screen: the
  section when there is any; a tap opens the file (S02-10 AC7's messages in
  the screen's own messenger); a kind or a removal there is saved at once
  (the criteria don't say; Property details works the same way). The
  delete dialog counts files and receipt photos' gallery copies. Property
  details: "Documents", saved at once, new ones "Letter or
  correspondence".
- **Sweep (AC12).** A receipt's or property document's file is deleted 30
  days after its row (`isPastRetention`); plan files keep S02-5's rules.
  `file_states` rows of documents aren't reconciled with the files yet
  (S03-15 AC10 does it for photos only); say if that's wanted.
- **Assumptions.** One receipt photo per "Add receipt photo" (the gallery
  asks for one). A file that can't be read or copied gives "<name>
  couldn't be attached." The thumbnail decodes at 48 dp.
- **Manual (AC14)**: for QA on a phone.
- **For QA: three earlier QA tests conflict with S03-18 and are left as
  they are (failing), for QA to update.**
  1. `test/core/data/stored_files_qa_test.dart`, "QA S03-23 AC3: a
     database as v0.1.0 and v0.2.0 left it …": its deleted receipt,
     letter and other document (deleted 2025-07-01) "keep their files
     (Q63), whatever their age". AC12 (and Q63's 30 days, which S03-23
     AC3 says S03-18 adds) deletes those files; the sweep now also lists
     the three `.jpg` files.
  2. `test/core/data/file_sweep_links_qa_test.dart`, "QA S03-23 AC3:
     release() … keeps the linked plan file and the deleted receipt": the
     receipt is deleted at the data's March 2026 stamp and swept in late
     November, past 30 days, so its file goes too.
  3. `test/core/data/stored_files_qa_test.dart`, "QA S03-23 AC2: every
     mention of localPath or local_path in lib/ is one of the known
     writes": `DocumentRepository.addAttached` is a new **write** of the
     column (`localPath: Value(key?.relativePath ?? '')`, still never
     read), which its allowlist doesn't know.
  The developer's own S03-23 test (`file_sweep_test.dart`, "a file a row
  names is kept however old …") now deletes its documents 29 days before
  the sweep (the files stay old), and a new test covers 31 days.
- **Tests**: `test/core/domain/attachments_test.dart`,
  `test/core/data/attachment_service_test.dart` (real files),
  `test/core/data/entry_documents_test.dart` (repository, service,
  sweep, release), `test/features/log/entry_documents_test.dart` and
  `test/features/properties/property_documents_test.dart` (widget, with
  `test/support/document_fakes.dart`).

**QA (2026-12-02, round 12b)**

- **Failed QA.** AC1 to AC7 and AC9 to AC12 pass; AC14 needs a phone
  (checklist item 84); AC8 fails on D03-170 (S03-16's, through the same
  form) and AC13 on D03-174. Skipped QA tests in
  `test/features/log/entry_documents_round12b_qa_test.dart` fail with
  `--run-skipped` and should pass once fixed.
- **D03-170 (major, S03-16's):** with Save waiting for a photo, Back and
  "Discard" delete a new receipt's copy, and the receipt is saved with
  the entry anyway.
- **D03-174 (minor):** "Remove <file name>?" is a non-scrolling
  `AlertDialog`; at 320 dp it runs off the screen with a 25-character
  name at 2.0x text, or a 57-character one from 1.3x, so "Remove" can't
  be reached. Make it scrollable, or put the name in the content.
- **The coordinator's questions.** Receipts stay apart from photos
  (LOG-2; Q64 both ways); property documents (PHO-5) and the limits
  pass; `watchPropertyDocuments` with `watchForProperty` keeping S01-6's
  meaning: agreed, AC11's text should follow (observation 239);
  `release` never touches a receipt or property document, and `setKind`
  never makes or changes a plan file; kinds and removals on the Entry
  screen are saved at once, stamped, the entry untouched; AC12's sweep
  keeps a file at exactly 30 days and deletes only the path built from
  the ids, whatever an old row's `local_path` says (S03-23). The three
  QA tests updated at the merge still test what S03-23 needs (QA's
  hostile `local_path` probe covers what the old-database test used to
  guard; observation 238 is a naming nit). **`file_states`: yes, a
  criterion is missing** (observation 230): after the sweep deletes a
  receipt's file its row still says `has_original` and `queued`; QA's
  skipped test states the wanted behaviour, for S03-32 or Sprint 4.
- Other observations: 231 (documents of an unknown type swept after a
  day, for the architect), 234 (two camera receipts in one minute share
  a name), 236 (no message if a change on the Entry screen or Property
  details fails). QA's tests: `test/core/data/entry_files_round12b_qa_test.dart`
  (11, 1 skipped) and the file above (6, 3 skipped). Details:
  `docs/qa/sprint-03-report.md`, round 12b.

**Handoff (developer, 2026-12-02, round 12b's defects and observations)**

- **D03-170**: fixed with S03-16's (see its handoff): leaving isn't
  offered while Save runs, so a receipt's copy is never deleted for an
  entry that is then saved.
- **D03-171 for a receipt's kind**: setting it back to the saved kind on
  the edit form is no change (`FormDocumentList.setKind`).
- **D03-174**: the "Remove <file name>?" dialog is `scrollable`, so a long
  name with large text scrolls and "Cancel" and "Remove" stay on screen
  (`app/lib/core/widgets/documents_section.dart`); the entry form's
  discard dialog is scrollable too.
- **Observation 230 (AC12's note):** the sweep now brings each receipt's
  and document's `file_states` row in line with the files it keeps, as
  S03-15 AC10 does for photos: no original kept means `has_original`
  false and no queued upload (an upload already made stays recorded);
  documents have no display copy. The same holds for a restored database
  naming a file this phone doesn't have. `PhotoFileStates` gains
  `documentStates` (`app/lib/core/data/file_sweep.dart`,
  `app/lib/core/data/repositories/photo_repository.dart`).
- **Observation 231 (D16, O15):** each document row names
  `documents/<propertyId>/<rowId>` as its stem, whatever its type, as
  observation 196 did for photos (`documentStem` in
  `app/lib/core/domain/stored_files.dart`): a receipt, letter or plan file
  of a type this version doesn't know keeps its file while its row does,
  and its file goes by the row's own rule (30 days after a receipt's or
  document's delete; a plan file once released). The same id in another
  property's folder or under `photos/` is still a stray.
- **Tests.** QA's three skipped tests (D03-170, D03-174 twice) in
  `app/test/features/log/entry_documents_round12b_qa_test.dart` and the
  observation 230 test in `app/test/core/data/entry_files_round12b_qa_test.dart`
  are unskipped (only `skip:` changed) and pass. New:
  `app/test/core/data/file_sweep_documents_test.dart` (7: four for
  observation 231, three for observation 230), and the D03-171 and
  D03-174 tests in `entry_form_photo_fixes_test.dart`.

**QA (2026-12-02, round 13b)**

- **Done.** AC1 to AC13 pass; AC14 needs a phone (checklist item 84).
  D03-170 and D03-174 are closed, and D03-171 for a receipt's kind: round
  12b's four skipped tests pass unskipped (only `skip:` changed). QA's
  probes: a new receipt with Back and Discard while photos are prepared
  (its copy discarded, nothing saved) and with Back while Save runs
  (saved with its copy); the kind already checked chosen on the Entry
  screen writes nothing; "Remove <103-character name>?" on the Entry
  screen and the discard dialog at 320 dp with 2.0x text, both themes.
- **AC12's dated note (observation 230):** matches the build. QA: a
  receipt at exactly 30 days keeps its file and `file_states` row; at 30
  days and 1 s both follow; a property letter past 30 days the same, and
  a second sweep writes nothing.
- **Observation 231:** closed for the sweep (an unknown-type property
  letter keeps its file). Backups still leave out a file of a type this
  version doesn't know (observation 275, for the architect, before
  v1.0). QA's tests: `app/test/core/data/file_sweep_documents_round13b_qa_test.dart`
  and `app/test/features/log/entry_form_round13b_qa_test.dart`. Details:
  `docs/qa/sprint-03-report.md`, round 13b.

---

Two stories from the owner's decisions of 2026-11-29, after a review of
competing apps. They come last so the photo stories keep their ids. Each needs
only stories before it: S03-19 uses S03-9's `LocationService`, S03-12's
boundary and S03-6 AC14 and AC15, and S03-20 stands alone.

### S03-19 Where each entry was logged, and "Logged on site"

Status: Done
Traces: LOG-14 (the app part: the phone's GPS position and the time saved, and "Logged on site" for entries logged inside the boundary; the report part waits for the reports sprint), LOG-1 (quick add stays within 4 taps), NFR-8 (GPS only while adding an entry), NFR-3, NFR-2; Q67, Q74 to Q76; map design M5 and M10, O9 and O11 (AC6, AC8 and the notes, changed on 2026-11-30)

As a landowner, I want each entry to record where I was when I logged it, so
that entries logged on the property show that I was there.

This is evidence, separate from the work date the user enters and from the
entry's "Location on map" (S03-10). It records where the phone was when the
entry was first saved.

**Acceptance criteria**

Recording the position

1. Given a new entry's form opens, by any route (Home, Entries, the Agenda, a
   notification, or "Log work here"), and location permission is granted, then
   `LocationService.currentPosition` (S03-9) is asked once, with a 30-second
   timeout, while the user fills in the form. Editing an entry (S02-14) never
   asks. [widget, with a fake location service]
2. Given Save on a new entry, then:
   - with a position already found, the entry stores its latitude, longitude
     and accuracy in the same transaction as the entry (S03-7);
   - with the request still pending, the button reads "Finding your
     position…". Save waits at most 5 more seconds, then saves the entry with
     the position if it has come, or without it;
   - after permission refused, location off, a timeout or an error, the entry
     is saved without a position, and nothing extra is shown.
   A fix with no accuracy (geolocator's `hasAccuracy` false, or an accuracy
   that isn't a finite number of 0 or more), or with a latitude or longitude
   out of range, counts as no position: the entry is saved without one, and
   its Entry screen line reads "Where it was logged wasn't recorded". The
   three logged columns are stored all together or not at all (S03-7 AC10),
   and an accuracy is never made up. (Changed on 2026-12-01 (observation
   102): the text didn't say what an entry stores for a fix without an
   accuracy; this follows S03-9's choice 3 for the map, since "Logged on
   site" needs one.)
   The time it was logged is the entry's `created_at` (Q74). [widget, with fake
   async and a fake location service]
3. Given location permission has never been asked for, then the first new
   entry form asks for it once, through Android's prompt, and records
   `location.askedForEntries` in `local_settings`. Whatever the answer, the
   form works and saving is never blocked. After a refusal, entry forms don't
   ask again: they ask for a position only while permission is granted, so a
   permission given later (for example, through the map, S03-9) is used. If the
   map or the camera has already asked, the entry form doesn't ask. [widget,
   with a fake location service]
4. Given S01-11 AC5's taps, with permission already granted or already refused,
   then the entry is saved in those taps, with or without a position: LOG-1's
   4 taps still hold. The prompt in AC3 appears at most once per install, and
   isn't one of LOG-1's taps (Q76). [widget]
5. Given `LogEntryRepository`, then only `add` writes the logged position.
   `update` never changes it, and `EntryFields` (S02-5) can't set it, so
   editing the date, practice or feature leaves it as it was. Entries from
   before this sprint have none. [unit]

Showing it

6. Given the Entry screen (S02-14 AC1), then under "Logged by You on Mar 14,
   2026 at 3:42 PM" a line shows S03-6 AC15's status, using section 1's
   labels:
   - on site: the chip "Logged on site", beside the "Unplanned" and "Late"
     chips, and "Logged at 30.75102, -98.67541, accurate to about 26 ft";
   - too rough: "Logged at 30.75102, -98.67541, accurate to about 650 ft. That's
     too rough to show it was on site.";
   - outside: "Logged outside the property boundary, at 30.75102, -98.67541";
   - no boundary: "Logged at 30.75102, -98.67541. Draw the property boundary
     on the map to show whether entries were logged on site.";
   - not recorded: "Where it was logged wasn't recorded".
   "On site" is inside any part of the boundary (S03-6 AC14, AC15; M5). With
   a boundary of two parts, set through `PropertyRepository.setBoundary`, an
   entry logged in the second part shows "Logged on site" and one logged
   between the parts shows "Logged outside the property boundary". (Two-part
   case added on 2026-11-30; the owner's property is one tract, O11, but
   storage and this rule handle several.) [widget]
7. Given the boundary is drawn, changed or deleted (S03-12), then the Entry
   screen's line updates without reopening, since the status is worked out from
   the current boundary and never stored (Q75). [widget]
8. Given an entry logged on site with no "Location on map", or with several
   features (O9), then its photos without GPS show the logged position. With
   exactly one feature, they show the feature's location instead (S03-14
   AC11, S03-16 AC11). (Several added on 2026-11-30.) [widget]
9. Given the Entry screen with each status, then it passes
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]

On a phone

10. Given a phone with location on:
    - an entry logged standing inside the property's boundary shows "Logged
      on site", also in airplane mode, since GPS needs no signal;
    - one logged away from the property shows "Logged outside the property
      boundary";
    - with location permission refused, an entry still saves in the same taps
      and shows "Where it was logged wasn't recorded";
    - the first entry form asks for location once.
    QA records the time from Save to "Entry saved", with the form opened just
    before Save and with it open for 30 seconds. [manual, Needs device]
11. Given `app/lib/`, when it is searched, then entry forms ask for a position
    only for a new entry, and drop the request when the form closes (NFR-8).
    [manual]

**Notes for the developer**

- `LocationService` (S03-9) gets an option not to prompt, e.g.
  `currentPosition(timeout:, askForPermission: false)`, which returns
  "permission denied" without showing Android's prompt. Entry forms use it
  after AC3's one prompt. The map and the camera keep S03-9's behaviour.
- Start the request in the form's state when it opens, and keep the result in
  memory. Save reads it, or waits as AC2 says. If the form closes first, the
  result is ignored. One fix only: never a position stream.
- Files: the entry form in `features/log/`, `features/log/logged_site_line.dart`
  for the Entry screen's line, and `LogEntryRepository.add`'s new optional
  `loggedPosition`. The rule is S03-6 AC15's `loggedSiteStatus`.
- The Entries list and Home are unchanged. The report shows "Logged on site" in
  its "Work by activity" section later (RPT-1, LOG-14's report part).
- The position is stored as the phone reports it (WGS84), never rounded to
  `GeoPoint`'s 6 decimals and never converted (map design, section 6). The
  three `logged_…` columns are one set-once group in the registry (S03-7
  AC17, M10).

**Handoff (developer, 2026-12-02)**

- **Asking (AC1, AC3, NFR-8).** A new entry's form (`_EntryForm` with no
  saved entry, so every route: Home, Entries, the Agenda, a notification,
  "Log work here") asks `entryLocationProvider` once in `initState` and
  keeps the answer in memory; editing never asks. `PhoneEntryLocation`
  (`app/lib/core/data/entry_location.dart`) asks for one fix with S03-9's
  30-second timeout. It may show Android's prompt only when neither
  `location.askedForEntries` (recorded before asking, whatever the
  answer) nor `location.permissionAsked` is set; otherwise it asks for a
  position only while `LocationService.hasPermission()` says it is
  granted, so a permission given later through the map is used.
- **How "the map or the camera has already asked" is known.** Android
  can't tell "never asked" from "refused once", so
  `GeolocatorLocationService` now records `location.permissionAsked` in
  `local_settings` just before it calls `requestPermission`, whoever asks
  (the provider wires that; a failing record never stops the prompt).
- **Deviation from the notes.** The notes suggest
  `currentPosition(timeout:, askForPermission: false)`. Changing that
  signature would break two map test fakes that override
  `currentPosition` (in `add_point_test.dart` and `draw_shapes_test.dart`,
  another developer's area), so the interface instead gains
  `hasPermission()` (asks nothing, never prompts); the map and the camera
  are unchanged. The two shared fakes (`FakeLocationService`,
  `FakePhotoLocation`) gain `permitted` (default true).
- **Saving (AC2, AC5).** At Save the position gets at most
  `savePositionWait` (5 s) more, from the tap: photos still being
  prepared are waited for first ("Saving photos…"), then "Finding your
  position…" while the request is pending; the entry is then saved with
  the fix or without it. The 5 s timer is cancelled when the fix comes or
  the form closes. A fix with no accuracy, or an accuracy or position out
  of range, is no position (`LoggedFix.tryCreate`, the observation 102
  rule S03-9 uses), so the three columns are written together or not at
  all. `LogEntryRepository.addLogged(fields, loggedPosition)` writes them
  (`add(fields)` is `addLogged(fields, null)`, so QA's repository that
  overrides `add` still compiles); `update` and `EntryFields` can't, and
  `EntryService.add` takes `loggedPosition` in the entry's transaction.
  Values are stored as the phone reports them, never rounded.
- **Showing it (AC6, AC7).** `app/lib/features/log/logged_site_line.dart`
  works the status out from the boundary as it is now
  (`propertyBoundaryProvider`, S03-6 AC15's `loggedSiteStatus`, S03-12),
  so drawing, changing or deleting the boundary updates the line live.
  The Entry screen shows the chip "Logged on site" with "Unplanned" and
  "Late", and the line under "Logged by …"; the texts are
  `loggedSiteLine` in `app/lib/core/domain/map/logged_site.dart`. Until
  the boundary has loaded, a recorded position shows no line rather than
  a wrong one.
- **Photos (AC8).** Already worked out by S03-16 AC11's `entryPhotoPlace`
  from the stored position; on a new entry's form, a photo without GPS
  also falls back to the position found so far.
- **Assumptions.** A stored boundary this version can't read (D16) is
  treated as none, so the line says "Draw the property boundary on the
  map …" (Q131). The two new settings describe the phone, but aren't
  added to `SettingKeys.clearedByRestore`, whose list two QA tests pin
  (Q130).
- **AC11 (manual), checked:** in `app/lib/`, `entryLocationProvider` is
  read only in `_EntryForm.initState` when there is no saved entry;
  `currentPosition` is called only by the map (`map_screen.dart`, the
  user's own "my location" actions), the camera intake
  (`photo_intake.dart`, a camera photo with no EXIF position) and
  `PhoneEntryLocation`. There is no position stream. A request is a
  single future: when the form closes first, its answer is ignored and
  the 5 s timer is cancelled (geolocator's own `timeLimit` ends the
  phone's request).
- **AC10 (manual)**: for QA on a phone (the four checks and the timings).
- **Tests.** `app/test/core/domain/map/logged_fix_test.dart` (8),
  `app/test/core/data/logged_position_test.dart` (11: the repository,
  the registry group, the service's transaction, `PhoneEntryLocation`'s
  asking rules and the geolocator adapter's record and
  `hasPermission`), `app/test/features/log/logged_position_test.dart`
  (16 widget: AC1 to AC4 through S01-11 AC5's taps, the routes, the
  pending request with fake time, AC6 to AC9 in both themes). The test
  harness's `TestApp` overrides `entryLocationProvider` with
  `NoEntryLocation` unless a test sets `entryLocation`, so other tests
  never touch the phone or `local_settings`.

**QA (2026-12-02, round 13b)**

- **Failed QA on four minor defects.** AC1 and AC4 to AC9 pass, and AC11
  (QA's search of `lib/` agrees); AC10 needs a phone (checklist items 100
  and 101); AC2 fails on D03-190 and D03-193, AC3 on D03-191 and D03-192.
  Each has a skipped QA test that fails with `--run-skipped`.
- **D03-190:** a fix that comes while Save is still waiting for photos,
  more than 5 s after the tap, is thrown away although the entry is
  written after it came: the 5-second wait starts at the tap and ends
  with "none", which replaces `_position`. Fall back to `_position` after
  the wait, or start the 5 s once the photos are ready.
- **D03-191 (the developer's Q130):** a restore brings back the other
  phone's `location.askedForEntries` and `location.permissionAsked`, so
  the restored phone's entry forms never ask. Add both to
  `SettingKeys.clearedByRestore`; QA agrees that the two QA tests pinning
  that list change with it.
- **D03-192:** with the phone's location off at the first new form,
  `location.askedForEntries` is recorded but the adapter answers
  "location off" before the prompt, so the prompt is never shown, then
  or later. Count the ask only when the prompt was really asked for (the
  adapter's `location.permissionAsked` already records that).
- **D03-193:** "Finding your position…" overflows the app bar: 14 px at
  1.0x on 320 dp, from 1.15x on 360 dp and from 1.3x on 411 dp. ("Saving
  photos…" only at 2.0x on 320 and 360 dp, NFR-10.) Keep "Save" and show
  the wait another way, or let the label shrink.
- **Passed checks:** NFR-8 (one request per new form, none on Home, the
  Entries list or the Entry screen, a late fix after the form closed
  writes nothing), LOG-1's taps, the fix kept unrounded, observation
  102's fixes out of range or without accuracy, the time saved (Q74),
  the boundary's edge, a corner, 22 cm outside, 100 ft exactly, a hole,
  two parts, an unreadable boundary (Q131), late and back-filled entries
  with three chips, and 320 dp at 2.0x in both themes. Observations 270
  (the phone's request runs on up to 30 s after the form closes), 272,
  273 (Q131: QA prefers the position alone), 274, 276 to 278. QA's tests:
  `app/test/features/log/logged_position_round13b_qa_test.dart` (18, 6
  skipped) and `app/test/core/data/entry_location_round13b_qa_test.dart`
  (2, 1 skipped). Details: `docs/qa/sprint-03-report.md`, round 13b.

**Handoff (developer, 2026-12-02, round 13b's defects)**

- **D03-190 (a late fix while Save waits for photos).** Save still gives
  the position at most `savePositionWait` (5 s) from the tap, but once
  the waits are over the entry takes whatever fix has come by then
  (`_position`), not the wait's answer: a fix that came after the 5 s,
  while Save was still waiting for photos, is stored, since the entry is
  written after it. Unchanged: "Finding your position…" shows only while
  the 5 s still run; one request per new form; the timer is cancelled
  when the form closes, and a fix that comes after the entry is written,
  or after the form closed, is ignored (nothing is written later). File:
  `app/lib/features/log/entry_form_screen.dart` (`_validateAndSave`).
- **D03-191 (Q130, answered).** `SettingKeys.clearedByRestore` now holds
  `location.askedForEntries` and `location.permissionAsked` after the
  reminders' two keys, so the app's restore (`afterRestore` in
  `app/lib/core/app/backup.dart`, unchanged) clears them and a restored
  phone's first new entry form asks once. File:
  `app/lib/core/data/repositories/local_settings_repository.dart`. The
  two QA tests pinning the list
  (`app/test/core/app/restore_scheduled_at_round10b_qa_test.dart`,
  `app/test/core/data/backup_restore_qa_test.dart`) list the two keys,
  with a comment saying it follows D03-191. Android's own backup (O4,
  observation 274) is not touched.
- **D03-192 (the prompt spent unseen).** `PhoneEntryLocation.request`
  still records `location.askedForEntries` before asking (so the prompt
  shows at most once even if the app is closed while it is up), but when
  the answer is "location off", which the adapter gives before it reaches
  Android's prompt, it removes that record again, unless the adapter has
  recorded `location.permissionAsked` (the prompt was shown, then
  location was turned off while the fix was found). So forms opened with
  location off neither show nor spend the prompt, and the first form with
  location on shows it once. A refusal still spends it for good. File:
  `app/lib/core/data/entry_location.dart`.
- **D03-193 (the labels overflow the app bar).** Save's label (a new
  private `_SaveLabel` in `entry_form_screen.dart`) takes at most 40% of
  the screen's width and, when wider, shrinks to fit on one line
  (`FittedBox`, scale down only), for "Save", "Saving photos…" and
  "Finding your position…" alike. The text is unchanged, so screen
  readers read the whole label, and finders such as
  `find.widgetWithText(TextButton, 'Saving photos…')` still work. "Save"
  never needs to shrink (checked at 320, 360 and 411 dp with 1.0x, 1.3x
  and 2.0x text), and Back and part of the title stay beside it.
  Measured once with Roboto loaded (a one-off probe, not kept): "Finding
  your position…" shows at full size at 1.0x on 360 and 411 dp, and at
  89% on 320 dp; with larger text it shrinks to the size of about 0.9x
  text on 320 dp, 1.0x on 360 dp and 1.15x on 411 dp, so large text gains
  little while it shows. The title keeps 80 dp or more. The label is up
  for at most 5 s ("Finding…") or while photos are prepared ("Saving
  photos…"). Whether that is good enough for NFR-10 is Q160.
- **QA's skipped tests, unskipped (only `skip:` changed):** in
  `app/test/features/log/logged_position_round13b_qa_test.dart` D03-190,
  D03-191 and D03-193 (×4); in
  `app/test/core/data/entry_location_round13b_qa_test.dart` D03-192.
  Each passes.
- **New tests (each defect's tests fail before the fix, except the
  guards noted):** `app/test/features/log/logged_position_fixes_test.dart`
  (5 widget: D03-190's fix at 6 s with photos ready at 8 s; photos ready
  at 8 s with no fix, saved at once without one and nothing written when
  the fix comes after the form closed (a guard, passes before);
  D03-193's "Finding your position…" and "Saving photos…" at 320, 360 and
  411 dp with 1.0x, 1.3x and 2.0x text, inside the app bar beside Back
  and the title and in the semantics tree; "Save" never shrunk) and
  `app/test/core/data/entry_location_fixes_test.dart` (6: D03-192 through
  the real adapter: forms with location off spend nothing, then one
  prompt; a refusal stays spent when later forms find location off (a
  guard); the prompt shown and location turned off while the fix is
  found stays spent (a guard); location off, then the map asks: the
  entry form never asks; D03-191: the list holds both keys, and a phone
  restored through the app's own restore wiring from a phone that had
  asked has neither record and shows the prompt once).
- **How to verify.** From `app/`: `flutter test
  test/features/log/logged_position_fixes_test.dart
  test/core/data/entry_location_fixes_test.dart
  test/features/log/logged_position_round13b_qa_test.dart
  test/core/data/entry_location_round13b_qa_test.dart`. On a phone,
  checklist item 100's D03-192 step (a fresh install with location off,
  then on), and a look at the app bar while "Finding your position…"
  shows on a small phone.
- **Checks.** `flutter analyze`: no issues. `TZ=UTC flutter test`:
  4,904 passed, 15 skipped; `TZ=America/Chicago flutter test`: 4,913
  passed, 6 skipped (the zone twins and `SEED_MAP_BACKUP` account for the
  difference; QA's observation 271 test stays skipped). `dart format` on
  the changed files only.

**QA (2026-12-03, round 14c)**

- **Done.** D03-190 to D03-193 are closed and no new defect was found.
  AC1 to AC9 and AC11 pass. AC10 needs a phone (checklist items 100, 101,
  130 and 131). Round 13b's 7 unskipped tests pass, and only their
  `skip:` had changed. QA then replaced their stale defect comments.
- **D03-190:** the entry takes whatever fix has come once Save's waits are
  over, with no `await` before it is written. Checked:
  - one request per new form, also after a refused write and a second
    Save;
  - none on the edit form, which keeps its logged position;
  - "Finding your position…" only until 5 s from the tap;
  - nothing written by a fix that comes after the save, after the 5 s
    with no photos, or during or after Discard.
- **D03-191:** a restore through `backupServiceProvider` (the app's real
  restore step, which `BackupScreen` calls) clears all four phone records
  and keeps the other settings. The restored phone's first new form then
  shows the prompt once. The developer's edits to the two QA tests that
  pin `clearedByRestore` are right. A phone restoring its own backup can
  see the prompt a second time (observation 310, for the analyst).
- **D03-192:** checked through the app's providers over a fake platform:
  - the app closed with the prompt up never asks again;
  - a refusal (denied, or denied for good) stays spent;
  - the map or the camera asking first: refused, entry forms never ask;
    with location off, nothing is spent;
  - location turned off after the prompt, or while it is up, keeps it
    spent.
- **D03-193:** QA checked the three labels, and "Saving photos…" on the
  edit form too, at 320, 360 and 411 dp with 1.0x, 1.3x and 2.0x text in
  both themes:
  - nothing overflows;
  - the button is at least 48 by 48 dp, with Back (48 dp) and the title
    beside it;
  - the whole label reaches screen readers, with the button's enabled
    state;
  - "Save" is never scaled, and the form passes the tap target and
    contrast guidelines.
- **Q160 (QA's view):** shrinking is enough for v0.3.0, but not for
  NFR-10 (observation 311). For NFR-10, keep "Save" with a progress
  indicator and the label as its semantics, and show full-size text under
  the app bar.
- QA's tests: `app/test/features/log/logged_position_round14c_qa_test.dart`
  (14) and `app/test/core/data/entry_location_round14c_qa_test.dart` (9),
  all passing. As the coordinator asked, QA applied round 14a's
  `map_point_test.dart` fix (observation 290). Details are in
  `docs/qa/sprint-03-report.md`, round 14c.

---

### S03-20 About screen: disclaimer, version and data sources

Status: Done
Traces: RPT-11 (the About screen's part; the report's text waits for the reports sprint), RPT-5 (the app version, which reports will record), CAD-1 and S02-1 (the Comptroller's directory as a source), S02-2 and S02-3 (TPWD's sources), Risks ("Not tax or legal advice" notice), NFR-2, NFR-7 (what imagery requests tell USGS, O13); Q78; map design M8, D20, O13 (AC2 and AC3, changed on 2026-11-30)

As a landowner, I want to know who made the app, what it can't promise, and
where its data comes from, so that I rely on it the right way.

**Acceptance criteria**

1. Given the Properties tab's AppBar, then an overflow menu has "About". Home's
   overflow menu, beside "Property details" and "Reminders", has "About" too.
   Both open a screen "About" at `/about`, outside the shell, which also works
   with no property. [widget]
2. Given the About screen, then it shows "Wildlife Plan Tracker", the version
   (AC4), and a section "Important" with exactly these paragraphs:
   - "Wildlife Plan Tracker isn't affiliated with or endorsed by the Texas
     Parks and Wildlife Department (TPWD)."
   - "Using it doesn't guarantee that your appraisal district will approve your
     wildlife management plan, annual report or wildlife valuation."
   - "You are responsible for what you submit to your appraisal district. Check
     it against your plan, TPWD's guidelines and your district's
     requirements."
   - "The app doesn't give tax or legal advice."
   - "Showing or saving map imagery tells the imagery provider, the USGS
     National Map, roughly which area the map shows. Nothing else is sent."
   - "Map imagery you view or save is kept on this phone, up to 500 MB,
     until you clear it in Property details."
   The last two were added on 2026-11-30 (O13). "view" became "view or
   save" on 2026-12-04 (S04-29 AC3, observation 253). "500 MB" is formatted from
   `maxTileStoreBytes` (S03-8 AC12), so the text follows the constant.
   [widget]
3. Given a section "Data sources", then it lists each source that the bundled
   data records, with its name, "Retrieved Nov 30, 2026" (its date) and a link:
   - the Comptroller's appraisal district directory, from `counties.json`'s
     `source` (S02-1);
   - each source in `ecoregions.json`'s `sources` (S02-2);
   - the TPWD documents in `practices.json`'s `source`, as S02-3 records them;
   - the map imagery's credit and link, from `assets/map/base_layer.json`'s
     default layer: `attribution`, `attributionUrl`, `source` and `retrieved`
     (S03-8 AC7; changed on 2026-11-30 from `base_layer.dart`, M8). If the
     file can't be loaded, its row says "The map imagery source couldn't be
     loaded."
   Names, links and dates are read from the files, never typed again, so the
   screen follows the data. A link opens with S02-4's `openLink`, so its offline
   message applies. If a file can't be loaded, its row says "The county list
   couldn't be loaded.", "The ecoregion list couldn't be loaded." or "The
   practice catalog couldn't be loaded." [widget, with fixture data and a fake
   opener]
4. Given `appVersion` in `core/app_version.dart`, then a unit test reads
   `app/pubspec.yaml` and fails unless its `version:` equals the constant, so
   the two can't drift. `formatAppVersion('0.1.0+1')` gives "Version 0.1.0
   (build 1)", and `'0.3.0'` gives "Version 0.3.0" (Q78). [unit]
5. Given the screen with sample data, then it passes
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes, and
   it scrolls on a 320 × 568 screen. [widget]
6. Given a phone, then About opens from both menus and shows the installed
   APK's version. Each link opens in the browser, or shows the offline message
   in airplane mode. [manual, Needs device]

**Notes for the developer**

- Files: `features/settings/about_screen.dart`, `core/app_version.dart`, and the
  menu items in `features/properties/` and `features/home/`. The Properties
  tab's overflow menu already exists from S03-26 ("Backup and restore"); add
  "About" to it.
- No package: `package_info_plus` would need the owner's approval (Q78). Bump
  `appVersion` with `pubspec.yaml`; AC4's test catches a missed bump.
- The screen reads the catalog and directory providers (S02-1, S02-2, S02-3)
  that the app already loads, and S03-8's base layer provider.
- The imagery paragraphs (AC2) name USGS because the owner chose it (Q49).
  If the imagery source changes (O8), change them with `base_layer.json`.
  Only a tile's address and the application id go to the server (S03-8 AC12,
  S03-28); the Play Store's data safety form should say the same later
  (NFR-7, Q99).

**Handoff (developer, 2026-12-01)**

Built on `07550ae`. AC1 to AC5 have tests; AC6 is on the device checklist.
One point for the analyst on AC3's catalog row (below).

- **AC1** `AppRoutes.about` (`/about`) in `core/app/app_routes.dart`, a
  `GoRoute` outside the shell in `app.dart`, and "About" in the Properties
  tab's overflow menu (`features/properties/properties_screen.dart`) and in
  both of Home's menus (`features/home/home_screen.dart`: with a property,
  after "Backup and restore"; and the no-property menu, so it works on a new
  phone).
- **AC2** `features/settings/about_screen.dart`: name, `formatAppVersion(appVersion)`,
  "Important" with `importantParagraphs(maxImageryBytes: maxTileStoreBytes)`
  from `core/domain/about_texts.dart`. "500 MB" comes from
  `formatStorageLimit(maxTileStoreBytes)` (whole MB, MB = 1,000,000 bytes;
  `formatFileSize` would read "500.0 MB").
- **AC3** "Data sources" reads `countyDirectoryProvider`
  (`source.name`, `url`, `retrievedOn`), `ecoregionDataProvider`
  (each of `sources`), `catalogProvider` and `baseLayersProvider`'s
  `defaultLayer` (`attribution` as the name, `retrieved`, and links to
  `attributionUrl` and `source`). Each row: name, "Retrieved Nov 30, 2026",
  then one link button per address (labelled with the address, 48 dp,
  through `openLink`). A failed file shows its AC3 message in its row.
  **For the analyst:** `practices.json`'s `source` is one prose string
  (S02-3 AC4), not a list of documents with names, so the catalog row shows
  that text as it is recorded, its date from the text's "retrieved
  2026-11-30" (else `updated`) via `sourceRetrievedOn`, and a link for each
  address in it via `sourceLinks` (the TPWD guidelines page, the Edwards
  Plateau Appendix A page and form PWD-885). Splitting the prose into named
  documents would mean guessing names, and adding a `sources` list to the
  file would break the QA test that pins its top-level keys
  (`catalog_qa_test.dart`, "only the four top-level fields"). If the owner
  wants separate named rows, a later catalog revision can add a `sources`
  list like `ecoregions.json`'s.
- **AC4** `lib/core/app_version.dart`: `appVersion = '0.2.0+2'` (pubspec's
  current version) and `formatAppVersion`. **For the main session:** bump
  `appVersion` with `pubspec.yaml` at release (v0.3.0);
  `test/core/app_version_test.dart` fails until both match. No package
  added.
- **AC5** guidelines in both themes on fixture data, and a 320 × 568 run
  that scrolls to and taps the last link.
- **Tests:** `test/features/settings/about_screen_test.dart` (14: AC1 from
  the Properties tab, Home and Home with no property, with the route
  `/about` and no NavigationBar; AC2's exact paragraphs; AC3 on fixture data
  in order, a fake opener, the offline snackbar, each failure message, and
  the bundled files; AC5 ×4), `test/core/app_version_test.dart` (3),
  `test/core/domain/about_texts_test.dart` (6). The app-level tests read
  `base_layer.json` from disk (`diskBaseLayers`), as the map tests do.
- **Shared files touched:** `lib/app.dart` (route), `core/app/app_routes.dart`,
  `features/home/home_screen.dart` and `features/properties/properties_screen.dart`
  (one menu item each).
- **AC6 (manual, Needs device):** open About from both menus, check the
  installed APK's version, and each link in the browser and in airplane
  mode.
- **Checks** (with S03-30 in the same tree): `flutter analyze` no issues;
  `flutter test` 3,401 passed (19 skipped) with `TZ=UTC` and 3,410 passed
  (10 skipped) with `TZ=America/Chicago`.

**QA (2026-12-01, round 10a)**

- **Done.** AC1 to AC5 pass, with no defect; AC6 needs a phone (device
  checklist items 40 and 41). Details: `docs/qa/sprint-03-report.md`,
  round 10a.
- **QA's tests** (`test/features/settings/about_screen_qa_round10a_test.dart`,
  6):
  - On the bundled files (not fixtures): the screen shows every address
    the four files give (14: the Comptroller's directory, the 8 ecoregion
    sources, the catalog's 3 TPWD links, the imagery's credit and service),
    once each, in order, and each opens through `openLink` with its exact
    address; each row has its own file's date (Nov 29, Nov 30 nine times,
    Dec 1). A link no app can open shows `openLink`'s message.
  - 2.0x text on a 320 x 568 screen in light and dark, with the bundled
    data: no overflow; each of the 14 links scrolled to is at least 48 x
    48 dp and inside the screen, passes the tap-target and contrast
    guidelines there, and opens.
  - Home's no-property menu lists exactly Reminders, Backup and restore
    and About; About opens with "500 MB" and Back returns to Home.
  - "500 MB" follows the limit the paragraph is given (250 MB, 1,500 MB,
    2.5 MB), and the screen passes `maxTileStoreBytes` (500,000,000).
- **AC4 checked by hand:** with `pubspec.yaml`'s version set to
  `0.3.0+3` (and put back), `S03-20 AC4: appVersion equals the version in
  pubspec.yaml …` fails ("Expected: '0.3.0+3', Actual: '0.2.0+2'").
- **For the analyst (the developer's point; QA agrees):** the catalog's
  row shows `practices.json`'s whole prose `source` as its name (839
  characters), including notes meant for the team ("The review is
  docs/catalog/practices-review.md. Check again against TPWD yearly. …
  by the owner's decision of 2026-11-30."). QA didn't change the catalog
  (observation 172).

---

The two stories below were added on 2026-11-30. Their places in the build
order are at the start of section 2: S03-29 right after S03-7 (its map point,
AC16 to AC22, after S03-12), and S03-30 after S03-5.

### S03-29 Property and owner details for TPWD's forms

Status: Done
Traces: PLN-1 (the property's details and its owners), RPT-9 (the fields TPWD's PWD-888 asks for; filling the form waits for the reports sprint), O16 (owner's decision of 2026-11-30) and the owner's addition of the same day (a physical address and a map point); NFR-14 and NFR-15 (validations block, advice never does); D5, D7, D10, D11, D14, D15, D16, D18; MAP-6 (the boundary gives the map point); S02-6, S02-7, S03-1 AC4, S03-7 AC18 to AC20; O17 (each appraisal account number names its county; AC23 to AC27), S03-7 AC21 to AC23, CAD-1 (the counties' names from the directory); O18 (a mismatch between an account and the property's counties is advice, never a block; AC4, AC23 to AC27), S02-19 (advice); Q110 (answered by the owner on 2026-11-30: a missing county never blocks; links to deleted owners and accounts are kept), Q111 (repeats among accounts with no county), S03-31 AC8 (updates check only what changes)

As a landowner, I want to keep the property and owner details that TPWD's
wildlife management plan and annual report forms ask for, so that I don't
have to look them up every year and the report can fill them in later.

TPWD's PWD-885 (Parts I and II) and PWD-888 (Part I) ask for the owner's
name, mailing address and phone, the tract name, the majority and additional
counties, the account number, and, in PWD-885 Part II, the legal description,
the location, high fence, total acreage, ecoregion, and habitat types with
their acres. The owner chose what to add (O16); the rest already exists or
waits (section 3). S03-7 AC18 to AC20 build the columns and the
`property_owners` table, and say why owners are rows and why the map point is
one column.

Added on 2026-11-30 (O17): each appraisal account number names its county,
the County or one of the additional counties, so a district's form can list
its own accounts. S03-7 AC21 to AC23 build the `appraisal_accounts` table and
say why accounts are rows. AC23 to AC27 below add the rules, the repository,
the form's county per account and Property details. Report settings and
reminders stay with the County, the majority county (O17).

Changed on 2026-11-30 by O18, before it was built: an account whose county
isn't one of the property's counties (or a stored account with no county when
the property has counties) no longer blocks anything. Saving always works; the
account keeps its stored county until the user changes it, and the mismatch is
highlighted with caution advice wherever the account shows: the form and
Property details. `setAccounts` refuses only what is about the account's own
values, and no longer reads the property's counties. A save that names a
deleted owner or account brings it back rather than failing. AC4, AC23 to
AC27 and the notes changed.

Changed again on 2026-11-30 by the owner's answer to Q110, before it was
built: a missing county never blocks either. A new account the user adds
with no county saves, highlighted with the same no-county advice as a stored
one, until a county is picked; `accountCountyError` and its "Choose a county"
are gone. Accounts with no county count as one county for repeats (Q111).
Owners and accounts that a save doesn't change aren't checked again below
the form (S03-31 AC8's rule). AC3, AC4, AC23, AC24, AC26 and the notes
changed, each marked "(Q110, 2026-11-30)".

The story is built and checked in two batches with one id, as S03-21 was:
AC1 to AC15 (the details and owners) and AC23 to AC27 (account numbers per
county) right after S03-7, and AC16 to AC22 (the
map point) after S03-12, since they need S03-8's map, S03-9's
`LocationService` and S03-12's boundary. QA may verify the first batch when it
is built; the story is Done when both pass.

**Acceptance criteria**

Rules (pure Dart)

1. Given the validators in `core/domain/property_details_input.dart`, then
   each returns exactly the message in section 1's table "Added on
   2026-11-30" for a failing value, and null for a valid or empty one, at these
   boundaries: Location and High fence note at 500 and 501 characters; Legal
   description at 10,000 and 10,001; Street at 200 and 201; City at 100 and
   101; Phone at 30 and 31. Also:
   - State: "TX", "tx", "ok", "DC", "PR" and "AE" are valid; "Tex", "T", "ZZ"
     and "T1" fail;
   - ZIP: "78643", "78643-1234" and "786431234" are valid; "7864", "786430",
     "78643-12", "78643 1234" and "ABCDE" fail;
   - owner name: blank while any other field of that owner has a value gives
     "Enter the owner's name"; blank with every field blank gives null (the
     card is dropped). The 100-character and repeat rules are S02-7's
     `ownerError`, unchanged.
   [unit]
2. Given `cleanAddress(street:, city:, state:, zip:)`, then values are
   trimmed, the inner spaces of single-line fields are collapsed, blanks
   become null, the state is upper-cased ("tx" → "TX"), a 9-digit ZIP gets
   its hyphen ("786431234" → "78643-1234"), and the state is null when street,
   city and ZIP are all blank, so the prefilled "TX" alone is never saved. The
   same function cleans an owner's mailing address. Location, Legal
   description and High fence note are multi-line: trimmed only, blank → null.
   [unit]
3. Given `PropertyFields`, then:
   - it has `locationDescription`, `legalDescription`, `additionalCounties`
     (FIPS codes), `highFence` (`HighFence?`: `yes`, `no`, `partial`),
     `highFenceNote` and the physical address (`addressStreet`,
     `addressCity`, `addressState`, `addressZip`), and `copyWith` covers them;
   - `PropertyFields.of` copies them, so the import and edit wizards'
     Property step, which doesn't show them, saves them unchanged;
   - `validate()` runs AC1's rules on them, and refuses an additional county
     that isn't `48` and 3 digits, appears twice, or equals `countyFips`,
     throwing an `ArgumentError` that names the first failure (D11);
   - `owners` is no longer one of its fields: owners are written by AC4 only.
     Nor is `accountNumbers` (added on 2026-11-30, O17): accounts are
     written by AC24 only, and `validate()` no longer checks account numbers;
   - (Q110, 2026-11-30.) `PropertyRepository.update` checks the new fields
     only when they differ from the stored row (S03-31 AC8), so a stored
     value that breaks AC1's rules never stops the wizard's Property step.
     `PropertyFields.problems()` (S03-31 AC10) covers the new fields, with
     the form's labels in the form's order, so the step shows such a value
     as advice; it no longer lists account numbers or owners.
   [unit]
4. Given `PropertyOwnerRepository`, then:
   - `watchForProperty(propertyId)` and `getForProperty(propertyId)` return
     the live owners ordered by `position`, then `created_at`, then id;
   - `setOwners(propertyId, owners)`, given a list of `OwnerFields` (an `id`,
     null for a new owner; the name; the mailing address; the phone), makes
     the property's live owners exactly that list, in that order. It checks
     every owner (`OwnerFields.validate()`, AC1, with "This owner is already
     listed" against the owners before it) before writing anything. It updates
     an owner only when one of its fields differs, so an unchanged owner isn't
     stamped (S03-21 AC5); inserts new ones with UUID v4 ids; soft-deletes
     the live owners left out, with one `deleted_at` (D3); and sets positions
     1 to n;
   - an `id` that names another property's owner throws an `ArgumentError`
     before anything is written. An `id` that names a deleted owner of this
     property brings it back: its `deleted_at` is cleared and its fields are
     written, through `RowWriter`, so a form opened before the delete still
     saves (O18, 2026-11-30: it was refused; confirmed by the owner's answer
     to Q110 on 2026-11-30);
   - (Q110, 2026-11-30.) An owner whose fields all equal its stored row isn't
     checked again, as S03-31 AC8 does for the property's fields; a new or
     changed owner is checked, with the repeat rule against the other
     owners, before or after it (two stored, unchanged owners aren't
     compared). A stored owner that breaks a rule never stops a save of
     another owner below the form (the form itself shows the error under
     that owner's field);
   - it runs inside the caller's transaction when there is one;
   - afterwards, `properties.owners` holds the live owners' names in order,
     written by one function through `RowWriter.setDerived` (AC6). When only
     owners changed, the property's `updated_at` and `updated_by` are
     unchanged and no `changes` row is written (D7). `setOwners(id, [])`
     removes every owner and sets `owners` to `[]`.
   [unit]
5. Given `PropertyService.save` (`core/data/`, D10: a service owns a write
   across repositories), then creating or updating a property and setting its
   owners is one transaction: when an owner fails its check, nothing is
   written, the property included. Creating returns the new property, with
   its owners readable at once. (Its account numbers join the same
   transaction: AC25, added on 2026-11-30.) [unit]
6. Given S03-21's registry, then `properties.owners` is derived, worked out
   by AC4's function and written only through `setDerived`; S03-21 AC2's scan
   finds no other write to it. A test writes an owner row through `RowWriter`
   alone, runs the function, and `owners` follows; running it again changes
   nothing. S03-21 AC7's list keeps the name `owners`. [unit]
7. Given `highFenceAdvice(highFence, note)`, then "Partial" with a blank note
   gives an info Recommendation with no link: "TPWD's wildlife management plan
   form asks you to describe a partial high fence." Every other combination
   gives null. It never blocks a save (NFR-15). [unit]

The property form and Property details

8. Given the property form (Add property and Edit property), then it has:
   - under County's "Appraisal district" section, "Additional counties": each
     chosen county as a chip with a remove button, then "Add county", which
     opens S02-6's "Choose county" screen without the County above and the
     counties already chosen, and the helper "Other counties this property is
     in, besides the county above.";
   - after Ecoregion, a section "Where the property is" with "Street
     address", "City", "State" (prefilled "TX" when the property has no
     physical address) and "ZIP"; "Location" (multi-line) with the helper
     "Distance and direction from the nearest town, with highway or road
     numbers. A 911 or gate address can go here too."; and "Legal
     description" (multi-line) with the helper "As on your appraisal
     district's records or your deed.";
   - "High fence", a `SegmentedButton` with "Yes", "No" and "Partial", where
     none need be chosen and tapping the chosen one clears it, and "High
     fence note" under it;
   - "Owners" in place of S01-7's list: a card per owner with "Name",
     "Street or PO box", "City", "State" (prefilled "TX" on a new card),
     "ZIP" and "Phone"; on each card "Remove owner", and on every card but
     the first, "Move up"; below the cards, "Add owner", which adds an empty
     card.
   [widget]
9. Given the form, then each new field shows its message from section 1
   under it as the user types, and Save does nothing while any error shows.
   A property with every new field empty, or with only a name, saves as
   before. An owner with State "CO" and ZIP "80202-1234" saves. [widget]
10. Given the owner cards, then:
    - a card with every field blank is dropped on Save;
    - a card with only "City" filled shows "Enter the owner's name";
    - "Move up" on the second card puts it first, and after Save, Property
      details lists it first;
    - "Remove owner" then Save soft-deletes that owner, and the remaining
      owners keep their ids.
    [widget]
11. Given "Burnet County" in Additional counties, when County is changed to
    Burnet County, then Burnet County leaves Additional counties, since it is
    now the county above. When County is cleared, Additional counties stays as
    it is. [widget]
12. Given valid values, when Save is tapped and Edit property is opened again,
    then every field shows what was saved: "tx" shows as "TX" and "786431234"
    as "78643-1234". A physical address left with only the prefilled "TX" is
    stored as no address (AC2), and the form shows "TX" again. [widget]
13. Given the Property details screen (S03-1 AC4), then:
    - the property fields add "Additional counties" ("Burnet County, San Saba
      County" in the order chosen, or "None"), "Physical address" on one line
      ("1234 County Road 102, Llano, TX 78643", leaving out parts not set, or
      "Not set"), "Location" and "Legal description" (in full, or "Not set"),
      and "High fence" ("Yes", "No" or "Partial", with the note on the next
      line when there is one, or "Not set");
    - a section "Owners" lists each owner in order: the name; the mailing
      address on one line ("PO Box 12, Llano, TX 78643", leaving out parts not
      set), or "No mailing address"; and the phone, or "No phone". With no
      owners it reads "No owners listed. Add them in Edit property."
    [widget]
14. Given "Partial" with an empty note, then AC7's advice shows under "High
    fence note" in the form, and under "High fence" on Property details, and
    Save still works. [widget]
15. Given the form with three owners, two additional counties, three account
    numbers in two counties (added on 2026-11-30, O17), a fourth account in a
    county that isn't one of the property's, highlighted with its advice
    (added the same day, O18), and every field filled, and Property
    details with the same data, then both pass `androidTapTargetGuideline` and
    `textContrastGuideline` in both themes, and scroll on a 320 × 568 screen.
    [widget]

The map point (second batch, after S03-12)

16. Given `areaInnerPoint(area)` in `core/domain/map/`, then it returns a
    point that S03-6 AC14's `containsPoint` puts inside the area, rounded to 6
    decimal places (`GeoPoint`, D15), and the same area always gives the same
    point:
    - for S03-6 AC5's rectangle, its centroid;
    - for S03-6 AC14's U-shaped area, whose centroid is in the notch: the
      middle of the widest stretch inside the area along the east–west line
      through the centroid's latitude. Both arms are 0.003° wide there, and a
      tie goes to the western stretch, so the point is in the west arm, at
      about (30.0044, −97.9985);
    - for an area of several parts, a point in the largest part by
      `areaAcres`: S03-6 AC5's rectangle with a second, smaller part (30.00
      to 30.002, −97.98 to −97.978), as in S03-14 AC11, gives the rectangle's
      centroid, (30.005, −97.995);
    - for S03-6 AC14's rectangle with a hole round its centroid, a point
      outside the hole: by the same rule, the west stretch's middle, about
      (30.005, −97.998);
    - null when no point inside can be found, e.g. an area that fails S03-6
      AC4.
    [unit]
17. Given `propertyMapPoint(boundary:, mapPoint:)`, taking the stored texts,
    then:
    - a readable boundary with an inner point (AC16) gives that point and the
      source `boundary`, whether or not a point was placed;
    - otherwise a readable placed point gives it, with the source `placed`;
    - otherwise null. A boundary that can't be read (D16), or has no inner
      point, falls through to the placed point; a placed point that can't be
      read gives null and a reason, and is never rewritten.
    The point from the boundary is worked out when shown and never stored
    (S03-7's notes, D18). [unit]
18. Given `PropertyRepository.setMapPoint(propertyId, point)`, then
    `map_point` is written as a GeoJSON `Point` in S03-6 AC2's written form,
    and the property's `updatedAt` is stamped. A latitude outside −90 to 90 or
    a longitude outside −180 to 180 throws an `ArgumentError` before writing.
    `clearMapPoint` sets it to null. `setBoundary` and `clearBoundary` leave
    `map_point` as it is. [unit]
19. Given Property details, then a row "Place on map" shows:
    - with a boundary: the point's coordinates (section 1's format) and "From
      the property boundary", with no buttons;
    - with no boundary and a placed point: its coordinates and "Placed on the
      map", with the buttons "Place on map", "Use my current location" and
      "Remove";
    - with neither: "Not placed", with "Place on map" and "Use my current
      location".
    After the boundary is deleted (S03-12 AC7), the placed point shows again,
    if there is one. [widget]
20. Given "Place on map", then a screen "Place on map" opens at
    `/properties/<id>/place-on-map`, with S03-8's map, a cross fixed at the
    centre and the hint "Move the map to put the cross on your property". It
    starts at the placed point, or where S03-8's Map tab starts. "Save" stores
    the map's centre (AC18) and returns to Property details, which shows
    "Placed on the map"; closing the screen changes nothing. [widget, with the
    fake surface]
21. Given "Use my current location", then one fix is asked for through S03-9's
    `LocationService` (30-second timeout) and stored (AC18). A fix less
    accurate than 100 ft is still stored, and the row adds "Accurate to about
    650 ft" (section 1's position accuracy), as a warning that never blocks
    (S03-9 AC2). With location refused, turned off or timed out, the message
    "Couldn't get your location." shows and nothing changes. [widget, with a
    fake `LocationService`]
22. Given a phone in airplane mode, then "Use my current location" stores a
    point; "Place on map" works over cached imagery; drawing a boundary
    changes the row to "From the property boundary", with a point inside the
    boundary; and deleting the boundary brings back the placed point.
    [manual, Needs device]

Account numbers per county (first batch, with AC1 to AC15; added on
2026-11-30, O17)

23. Given the rules in `core/domain/property_input.dart`, then:
    - `accountCounties(countyFips:, additionalCounties:)` gives the
      property's counties: the County's FIPS code when set, then the
      additional counties in order, leaving out a repeat or one equal to the
      County's (S03-29's tolerant reading). `("48299", ["48053", "48411"])`
      gives `["48299", "48053", "48411"]`; `(null, ["48053"])` gives
      `["48053"]`; `(null, [])` gives `[]`;
    - (Removed on 2026-11-30 by the owner's answer to Q110:
      `accountCountyError`, which gave a new row with no county the blocking
      "Choose a county". No rule blocks an account for its county, missing
      or not one of the property's; `accountCountyAdvice` below covers both.
      Before that, O18 had already removed its blocking "isn't one of this
      property's counties".);
    - `accountCountyAdvice(countyFips, counties:, countyName:, inForm:)`
      (added on 2026-11-30, O18) gives null when the county is one of
      `counties`, or when both are empty (no county, no counties). Otherwise
      it gives a caution Recommendation with no link, with section 1's texts
      (the form's when `inForm`, otherwise Property details'):
      - a county not in `counties`, named by `countyName`: "Burnet County
        isn't one of this property's counties. Each account should name one
        of them, for its appraisal district's forms. Choose another county,
        remove the account, or add Burnet County back under Additional
        counties." With `inForm` false the last sentence is "Edit the
        property to choose another county, remove the account, or add Burnet
        County back.";
      - a code the directory doesn't have (`countyName` null): the same,
        naming "County 48999", with the last sentence "Choose another
        county, or remove the account." or "Edit the property to choose
        another county, or remove the account.";
      - no county while `counties` isn't empty, for a new row as for a stored
        one (Q110, 2026-11-30): "This account has no county.
        Each account should name one of this property's counties, for its
        appraisal district's forms. Choose one." or, with `inForm` false,
        "… Edit the property to choose one."
      It is advice only (NFR-15, D11): no save checks it;
    - the repeat rule is S02-7's `accountNumberError`, unchanged, given only
      the earlier rows in the same county: "R12345" in 48299 and "r 12345" in
      48053 are both valid; a second "r 12345" in 48299 gives "This account
      number is already listed". Rows with no county count as one county of
      their own, whether or not `counties` is empty (Q111; Q110,
      2026-11-30): two rows "R1" with no county give the message on the
      second, and "R1" with no county beside "R1" in 48299 are both valid.
    `countyName` is passed in, since `core/domain/` doesn't read the
    directory. [unit]
24. Given `AppraisalAccountRepository`, then:
    - `watchForProperty(propertyId)` and `getForProperty(propertyId)` return
      the live accounts ordered by `position`, then `created_at`, then id;
    - `setAccounts(propertyId, accounts)`, given a list of `AccountFields`
      (an `id`, null for a new account; the number; the county's FIPS code
      or null), makes the property's live accounts exactly that list, in
      that order. Before writing anything, it checks every new account, and
      every account whose number or county differs from its stored row:
      S02-7's number rules (blank, 30 characters, the allowed characters),
      the repeat rule within its county against the other accounts, before
      or after it (accounts with no county counting as one county, Q111;
      two stored, unchanged accounts aren't compared), and a county
      code that isn't `48` and 3 digits (S03-7 AC21's CHECK, refused here
      first so the caller gets an `ArgumentError`), throwing an
      `ArgumentError` that names the first failure. An account equal to its
      stored row isn't checked again (S03-31 AC8's rule; Q110, 2026-11-30),
      so a stored account that breaks a rule never stops a save of another.
      It doesn't read the property's counties: an account in 48053 on a
      property whose counties are 48299 alone, and an account with no county
      on a property with counties, new or stored, are both stored as given
      (O18, 2026-11-30: both were refused; Q110, 2026-11-30: a missing county
      is never refused). It updates an account only when its number or county
      differs, so an unchanged account isn't stamped (S03-21 AC5); inserts
      new ones with UUID v4 ids; soft-deletes the live accounts left out,
      with one `deleted_at` (D3); and sets positions 1 to n;
    - an `id` that names another property's account throws an
      `ArgumentError` before anything is written. An `id` that names a
      deleted account of this property brings it back, as for owners (AC4;
      O18, 2026-11-30: it was refused; confirmed by the owner's answer to
      Q110 on 2026-11-30);
    - it runs inside the caller's transaction when there is one;
    - afterwards, `properties.account_numbers` holds the live accounts'
      numbers in order, written by one function through
      `RowWriter.setDerived` (D7). When only accounts changed, the
      property's `updated_at` and `updated_by` are unchanged and no
      `changes` row is written. `setAccounts(id, [])` removes every account
      and sets `account_numbers` to `[]`;
    - S03-21's registry marks `properties.account_numbers` derived, and
      S03-21 AC2's scan finds no other write to it. A test writes an account
      row through `RowWriter` alone, runs the function, and
      `account_numbers` follows; running it again changes nothing. S03-21
      AC7's list keeps the name `account_numbers`.
    [unit]
25. Given `PropertyService.save` (AC5), then the property, its owners and
    its accounts are written in one transaction, the accounts after the
    property (a new property's row must exist first):
    - a new property with County 48299, additional county 48053 and an
      account in 48053 saves in one call;
    - saving with 48053 removed from the additional counties while an
      account still names it saves both: the property's counties without
      48053, and the account still in 48053 (O18, 2026-11-30: this threw and
      wrote nothing). AC23's `accountCountyAdvice` then gives its advice for
      that account;
    - an account that fails AC24's own checks (for example a second
      "R12345" in the same county) throws an `ArgumentError`, and nothing is
      written, the property included.
    Given the import or edit wizard's Property step
    (`PlanImportService.savePropertyStep`), when it saves a County that is
    among the property's additional counties, then that county leaves the
    additional counties, by the same pure function the form uses for AC11
    (`withoutCounty(additionalCounties, countyFips)`), so AC3's refusal
    doesn't stop the step. The step leaves the accounts as they are, even
    when one now names a county that isn't one of the property's, or has no
    county while the property now has one; Property details then shows
    AC27's advice for it.
    [unit]
26. Given the property form, then "Appraisal account numbers" has a row per
    account, each with "Account number" and "Remove account number", then
    "Add account number", as in S01-7, and:
    - with County Llano and Additional counties Burnet, each row has a
      "County" dropdown under the number listing "Llano County" and "Burnet
      County", in that order; a new row is preset to Llano County;
    - with only County Llano, no row has a dropdown, and Save stores every
      account in Llano. With no County and no additional counties, no row
      has a dropdown, and accounts are saved with no county;
    - "R12345" in Llano and "r 12345" in Burnet both save; changing the
      second to Llano shows "This account number is already listed" under
      it;
    - (Changed on 2026-11-30 by O18: the next three cases blocked Save.)
      Given accounts R1 in Llano and R2 in Burnet, when Burnet County is
      removed from Additional counties, then R1's dropdown goes; R2's stays,
      listing "Llano County", then "Burnet County (not on this property)",
      which is selected; R2's row is highlighted in the caution level's
      colour, and under its County field AC23's form advice shows: "Burnet
      County isn't one of this property's counties. Each account should name
      one of them, for its appraisal district's forms. Choose another county,
      remove the account, or add Burnet County back under Additional
      counties." No error shows. Save works: the property is stored without
      Burnet County, R2 stays in Burnet (48053), and Property details shows
      AC27's advice for it. Before saving, choosing Llano County, removing
      R2, or adding Burnet County back clears the highlight and the advice;
    - given a property with only County Llano and an account in Llano, when
      County is changed to Burnet County, then the account's dropdown shows,
      listing "Burnet County", then "Llano County (not on this property)",
      selected, with the highlight and the Llano advice. Save works and keeps
      the account in Llano. (A row's county never changes without the user,
      section 1.) Editing the property again shows the same highlight and
      advice, and choosing Burnet County then saving clears them;
    - given a property with no County, Additional counties Burnet and San
      Saba, and a stored account R3 with no county, then R3's dropdown shows
      with none chosen, the highlight and the no-county advice ("This account
      has no county. … Choose one."), and Save works, keeping R3 with no
      county. When "Add account number" adds R4 there and no county is
      chosen, R4 gets the same highlight and advice, with no error, and Save
      works, storing R4 with no county; Property details then shows AC27's
      no-county advice for R3 and R4. Choosing a county for R4 clears its
      highlight. A second row numbered "r3" with no county shows "This
      account number is already listed" (Q111). (Changed on 2026-11-30 by
      the owner's answer to Q110: R4 showed "Choose a county" and Save did
      nothing until one was chosen.);
    - after Save, Edit property shows each row's number and county as saved.
    [widget]
27. Given Property details (S03-1 AC4, AC13), then:
    - "Appraisal account numbers" lists each account in order, in section
      1's format ("R12345 · Llano County"; "R12345" with no county), or
      "None";
    - an account whose county isn't one of the property's counties, or that
      has no county while the property has counties, is highlighted as in
      the form (AC26) and shows, under it, AC23's caution advice for
      Property details (Recommendation, no link), e.g. "Burnet County isn't
      one of this property's counties. Each account should name one of them,
      for its appraisal district's forms. Edit the property to choose another
      county, remove the account, or add Burnet County back." It never blocks
      anything. (Changed on 2026-11-30 by O18 from info advice with a shorter
      text, so the form and Property details say the same thing.) For
      example:
      - after the edit wizard's Property step changes County from Llano to
        Burnet (AC25), a property with account R1 in Llano shows "R1 · Llano
        County" with "Llano County isn't one of this property's counties. …";
      - after the form saves with R2 left in a removed Burnet County (AC26),
        "R2 · Burnet County" shows with the Burnet advice;
      - after the wizard's Property step picks County Llano for a property
        whose County was Sprint 1's free text, an account with no county
        shows "R1" with "This account has no county. … Edit the property to
        choose one." Opening Edit property presets it to Llano, and Save
        stores it there (section 1).
    [widget]

**Notes for the developer**

- Files: `core/domain/property_details_input.dart` (AC1, AC2, AC7),
  `core/domain/high_fence.dart` (`HighFence` and its labels),
  `core/domain/map/inner_point.dart` (AC16, AC17);
  `core/data/repositories/property_owner_repository.dart` (`OwnerFields`,
  AC4), `property_repository.dart` (AC3, AC18), `core/data/property_service.dart`
  (AC5), `core/data/write/table_registry.dart` (AC6);
  `features/properties/property_form_screen.dart` (owner cards replace the
  owners' `_TextRows`; account rows with a county replace the account
  numbers' `_TextRows`, O17),
  `property_details_screen.dart` and `place_on_map_screen.dart`; the routes.
  For O17 also: `core/domain/property_input.dart` (AC23),
  `core/data/repositories/appraisal_account_repository.dart` (`AccountFields`,
  AC24), `core/data/property_service.dart` (AC25) and
  `core/data/plan_import_service.dart` (`savePropertyStep`, AC25).
- **Additional counties and the appraisal district.** Additional counties are
  a list of counties, stored as FIPS codes and named from the county
  directory (S02-1) when shown, e.g. "Burnet County". A code the directory
  doesn't have shows as "County 48999"; if the directory can't be loaded, S02-6
  AC10's message shows. The property's appraisal district, its annual report
  fields and its reminders stay those of the County above, the majority
  county, and no screen shows an additional county's district this sprint
  (O17, the answer to Q108). Account numbers name their county (AC23 to
  AC27).
- **Account numbers per county (O17).** An account is a number in one
  county's appraisal district. Its county is one of the property's counties
  (AC23's `accountCounties`): the County when it has a FIPS code, then the
  additional counties. Sprint 1's free-text County has no code, so it
  doesn't count; its accounts have no county until a County is picked, and
  then the form presets it.
  - The form keeps each row's county in its own state, apart from the
    dropdown. (Changed on 2026-11-30 by O18.) When the row's county isn't
    one of the property's, add it to the dropdown's items as the last item,
    labelled "<name> (not on this property)", and select it, so the value is
    always one of the items (Flutter's `DropdownButtonFormField` asserts
    that) and the user sees what is stored. Drop that item once the row's
    county is one of the property's. Show AC23's advice under the field with
    S02-19's `AdviceView`, never as the field's error, and highlight the row
    with the caution level's colours (S01-10's `NoticeBanner`), e.g. a
    caution-coloured border round the row; AC15's contrast check covers it.
    A row with no county and no preset (no County, two or more additional
    counties), new or stored, gets the no-county advice the same way. No
    account row ever shows an error for its county (Q110, 2026-11-30: a new
    row got `accountCountyError`'s blocking "Choose a county", now removed).
  - Rows are re-checked when the County or Additional counties change, and
    when another row's number or county changes (repeats are per county,
    and rows with no county are one county for this, Q111).
  - Numbers are saved trimmed with inner spaces collapsed
    (`cleanAccountNumber`, S02-7), as now. The form passes each row's id
    back, so an edited account keeps its row.
  - (O18, 2026-11-30.) "One of the property's counties" is advice
    everywhere: no save checks it, in the form, `setAccounts`, the service
    or the wizard. A property write that changes its counties (the form,
    the wizard's Property step, or later a change from another phone, D11)
    never checks or changes the accounts. What it leaves is highlighted
    with AC23's advice in the form and on Property details until the user
    picks a county, removes the account, or adds the county back. Removing a
    county is never blocked. Review and the wizard's Property step don't
    show accounts.
  - (O18, 2026-11-30.) Still refused, since they are about which rows a
    write may touch rather than a mismatch the user can see or fix: an
    owner or account id of another property (AC4, AC24). A deleted owner or
    account named by id is brought back instead (AC4, AC24): the form only
    holds ids it read as live, so this happens only with two writers, or
    later another phone.
  - `withoutCounty` is the one rule for "the County leaves Additional
    counties" (AC11, AC25); put it in `core/domain/property_details_input.dart`.
  - Existing tests that pass `accountNumbers:` to `PropertyFields` change
    their setup to `setAccounts` or a seeding helper that writes account
    rows, and keep their assertions (S03-21 AC3). S02-7's validator tests
    keep passing unchanged, since `accountNumberError` doesn't change. Name
    the changed tests in the handoff.
- Reading is tolerant (D16): an `additional_counties` value that isn't a JSON
  list of strings reads as none; a code equal to the County's (possible after
  a merge) is left out when shown. Neither is rewritten until the user saves
  the form.
- Owners: the form passes the owners' ids back, so an edited owner keeps its
  row. The repeat rule ("This owner is already listed") blocks, as S02-7
  built it (Q90, answered on 2026-11-30).
- A mailing address outside the US goes in "Street or PO box" and "City",
  with State and ZIP blank (clear the prefilled "TX"). Nothing blocks it.
- The physical address is separate from "Location" (the form's text) and from
  the owners' mailing addresses; it fills no form field. It is for the user.
  The app never looks it up online (section 3), so the overview map (MAP-14,
  Sprint 4, O17) places a property by its map point, not its address.
- The map point: "Place on map" reuses S03-8's map surface and scene; the
  cross is a widget over the map, not a feature. S03-14 AC11's photo fallback
  keeps its own rule for an area's point. Nothing else uses the map point this
  sprint. The overview map of all properties (MAP-14, O17) uses
  `propertyMapPoint` in Sprint 4 (`sprint-04.md`), so keep it a pure function
  that takes one property's stored texts.
- D3: properties can't be deleted yet. When they can, their owner rows take
  the property's `deleted_at`.
- Existing tests that pass `owners:` to `PropertyFields` (fixtures, and
  `TestApp.seedProperty` and `addProperty`) change their setup to
  `setOwners` or a seeding helper that writes owner rows, and keep their
  assertions (S03-21 AC3). Name them in the handoff.
- No new package: `geolocator` is already behind S03-9's `LocationService`.

**Which TPWD form fields each field fills** (for the reports sprint; the PDF
isn't designed here, RPT-9):

| Form, part: field | Filled from |
| --- | --- |
| PWD-885 Part I and PWD-888 Part I: owner's name | The owners' names, in order (`owners`) |
| Same: current mailing address; city, town or post office; state and ZIP | The first owner's mailing street, city, state and ZIP |
| Same: phone | The first owner's phone |
| Same: tract name | The property's name |
| Same: majority county | County (S02-6) |
| Same: additional counties | Additional counties |
| Same: account number | The appraisal accounts (`appraisal_accounts`), each with its number and county (O17). A form filed with one county's appraisal district can list only that county's accounts. Until per-county report settings come, the report is the County's (O17); whether its form lists only the County's accounts, or every account with its county, is for the reports sprint |
| PWD-885 Part II: legal description | Legal description |
| PWD-885 Part II: location of property | Location |
| PWD-885 Part II: high fence (Yes, No or Partial, with a description) | High fence and its note |
| PWD-885 Part II: total acreage | Total acres (S01-7) |
| PWD-885 Part II: ecoregion | Ecoregion (S02-6) |
| PWD-885 Part II: habitat types and their acres | Not stored (section 3) |

Which owner fills the single owner block when there are several, and whether
the others are listed, is for the reports sprint; "Move up" lets the user
choose the first.

**Handoff (developer, 2026-12-01, batch 1: AC1 to AC15 and AC23 to AC27)**

Batch 2 (AC16 to AC22, the map point) isn't built: it waits for S03-8's
map, S03-9's `LocationService` and S03-12's boundary. No schema change
(S03-7 built the columns and tables), no new package.

- **Rules (pure Dart).**
  - `core/domain/property_details_input.dart` (AC1, AC2, AC7, AC11):
    `streetError`, `cityError`, `phoneError`, `stateError`
    (`usStateCodes`: the 50 states, DC, AS, GU, MP, PR, VI, AA, AE, AP),
    `zipError`, `locationDescriptionError`, `legalDescriptionError`,
    `highFenceNoteError`, `ownerNameError` (then S02-7's `ownerError`
    unchanged); `cleanAddress` → `Address` (with `oneLine` for Property
    details), `cleanMultiline`, `cleanSingleLine`; `highFenceAdvice`;
    `withoutCounty`; `readAdditionalCounties` (tolerant, D16),
    `shownAdditionalCounties`, `additionalCountiesError`.
  - `core/domain/property_input.dart` (AC23): `accountCounties`,
    `accountCountyAdvice`, `accountRowError` (S02-7's `accountNumberError`
    given only the same county's earlier rows; no county is its own county,
    Q111), `accountLabel`, `accountRowCounty` (a row's own county, else the
    County, else the property's one county), `showsAccountCounty`.
- **Data.**
  - `PropertyFields` (AC3) gains the new fields, loses `owners` and
    `accountNumbers`; `of` copies the new fields, so the wizard's Property
    step saves them unchanged. `validate()` runs AC1's rules and refuses an
    additional county that isn't `48` + 3 digits, a repeat, or the County's
    code; on update only rules whose columns differ run (S03-31 AC8; the
    "not the County" rule reads `additional_counties` and `county_fips`).
    `problems()` covers the new fields with the form's labels in form order
    and no longer lists owners or account numbers. `update` doesn't write
    `additional_counties` when it reads the same as the stored text, so an
    unreadable stored value is never rewritten until changed (D16).
  - `PropertyOwnerRepository` (`OwnerFields`, AC4, AC6) and
    `AppraisalAccountRepository` (`AccountFields`, AC24):
    `watchForProperty`, `getForProperty`, `setOwners` / `setAccounts` as
    the criteria say (check new or changed items first; unchanged items
    aren't checked or stamped; deleted items of this property come back;
    another property's id, an unknown id or one listed twice throw
    `ArgumentError`; positions 1 to n; one `deleted_at` for those left out;
    inside the caller's transaction), then `deriveOwners` /
    `deriveAccountNumbers`, the one writer of `properties.owners` /
    `account_numbers`, through `RowWriter.setDerived`.
  - `table_registry.dart`: `properties.owners` and `account_numbers` are
    `derived` (AC6, AC24). `PropertyRepository` no longer writes them.
  - `core/data/property_service.dart` (`PropertyService.save`, AC5, AC25):
    property, then owners, then accounts, in one transaction.
  - `PlanImportService.savePropertyStep` (AC25): a new County that is among
    the additional counties leaves them (`withoutCounty`); the accounts
    aren't touched. With the County unchanged the stored list is kept as
    it is (D16).
  - Providers: `propertyOwnerRepositoryProvider`,
    `appraisalAccountRepositoryProvider`, `propertyServiceProvider`,
    `propertyOwnersProvider`, `appraisalAccountsProvider`.
- **The form** (`features/properties/property_form_screen.dart`, with
  `additional_counties_field.dart`, `owner_cards.dart`, `account_rows.dart`,
  `county_names.dart`, `property_texts.dart`): AC8 to AC12, AC14, AC26 as
  written. It saves through `PropertyService`. Account rows keep their own
  county apart from the dropdown; a stored row with no county is preset to
  the County when the form opens, a new row when it is added. A row whose
  county isn't the property's lists it last as "<name> (not on this
  property)", selected, and the row gets a caution-coloured border
  (`colorScheme.tertiary`) and AC23's advice (`AdviceView`) under its
  County field; never an error. Rows the user changed are checked again
  when another row, the County or Additional counties change.
- **Property details** (AC13, AC14, AC27): see S03-1's handoff.
- **Shared files changed** besides the property screens and repositories:
  `core/widgets/county_picker_screen.dart` (`exclude`, for "Add county"),
  `features/import/property_step.dart` (`propertyStepHiddenFields`),
  `core/data/plan_import_service.dart` (`savePropertyStep`),
  `core/data/providers.dart`, `core/data/watch_providers.dart`,
  `core/data/write/table_registry.dart`, `core/domain/property_input.dart`;
  and S03-1's route and Home menu item.
- **Assumptions and decisions (none changes a criterion):**
  1. **The owner card's "Name"** has the same label as the property's
     Name (AC8). Tests find the property's as the first "Name" field.
  2. **The prefilled "TX" alone** doesn't count as "another field with a
     value" for the owner name rule, so an untouched new card is dropped
     (AC2's rule applied to AC1 and AC10).
  3. **Below the form**, an owner with a blank name and an account with a
     blank number are refused ("Enter the owner's name", "Enter an account
     number"): the form drops blank cards and rows, and the tables' CHECKs
     need a value.
  4. **"Remove owner" and "Move up"** are text buttons on each card (S01-7's
     owner rows used an icon with the tooltip "Remove owner").
  5. **Additional counties when the directory fails:** "Add county" stays
     enabled (the picker shows its own message); the field shows S02-6
     AC10's message only when it has counties it can't name, since the
     County field above already shows it. Property details names an
     unknown code "County 48999".
  6. **S03-31 AC11 changes with AC3:** the wizard's Property step no longer
     shows advice for stored account numbers or owners (they are rows it
     neither shows nor saves); it shows it for S03-29's new fields
     (`propertyStepHiddenFields`).
- **Existing tests changed** (setup moved to `setOwners`, `setAccounts` or
  the seeding helpers, assertions kept, S03-21 AC3; or required by a
  criterion):
  - Helpers: `test/support/test_app.dart` (`seedProperty` and `addProperty`
    take `owners:` and `accountNumbers:` and write rows; `seedOwners`,
    `seedAccounts`; `owners`, `accounts`, `propertyService`),
    `test/core/data/data_test_helpers.dart` (the same, plus `propertyWith`
    and `derivedColumnWrites`), `test/support/plan_edit_helpers.dart`.
  - Setup only: `plan_import_service_test.dart`,
    `plan_import_service_qa_test.dart`, `property_repository_test.dart`
    ("S01-6 AC14: … lists round-trip"), `plan_screen_test.dart` ("S02-13
    AC1, S02-9 AC6"), `prepared_by_test.dart`, `prepared_by_qa_test.dart`
    (a blank name can't be a row, so the derived list keeps it, as S03-7's
    upgrade leaves it), `properties_qa_test.dart` ("QA S01-7 AC9": also
    checks the removed owner's row), `validation_qa_test.dart`
    (`openEditProperty`).
  - The owner field's label is "Name" (AC8): `validation_test.dart`,
    `validation_qa_test.dart`, `properties_test.dart`,
    `properties_qa_test.dart`, `prepared_by_qa_test.dart` ("Owner" at index
    k is now "Name" at k + 1; "Remove owner" is found by its text).
    `properties_test.dart` "S01-7 AC4 AC5" also settles the focused field
    before scrolling, as the form is taller.
  - Owners and account numbers move out of `PropertyFields` (AC3, AC4,
    AC24): `fields_validate_test.dart` (S03-21 AC4's account and owner
    cases now call `AccountFields` / `OwnerFields`, same messages),
    `update_changed_fields_test.dart` and `update_changed_fields_qa_test.dart`
    (S03-31 AC8's account and owner cases now go through `setAccounts` /
    `setOwners`; AC10's `problems()` case lists the new fields; the
    changed-columns cases use Location in place of `owners`, which is now
    derived), `property_step_stored_values_test.dart` and its QA file (a
    501-character Location, a long street and a long fence note take the
    place of "R#1" and the repeated owner, which now show no advice; named
    "(S03-29 AC3)").
  - `owners` and `account_numbers` are derived (AC6, AC24):
    `table_registry_test.dart` ("S03-21 AC1: derived columns …"),
    `registry_v3_test.dart` (S03-7 AC20 and AC23 said "stays shared"),
    `row_writer_test.dart` (an insert no longer reports `account_numbers`).
- **New tests** (118, named `S03-29 ACn: …`):
  `test/core/domain/property_details_input_test.dart` (AC1, AC2, AC7, AC11,
  AC3), `account_counties_test.dart` (AC23),
  `test/core/data/property_owner_repository_test.dart` (AC4, AC6),
  `appraisal_account_repository_test.dart` (AC24),
  `property_service_test.dart` (AC3, AC5, AC25),
  `test/features/properties/property_form_details_test.dart` (AC8 to AC12,
  AC14), `account_rows_test.dart` (AC26), `property_details_test.dart`
  (AC13, AC14, AC27, with S03-1's), `property_screens_a11y_test.dart`
  (AC15). The count includes S03-1's.
- **How to verify:** from `app/`, `flutter analyze`; `flutter test` in UTC
  and with `TZ=America/Chicago`. By hand: Edit property → add Burnet under
  Additional counties, two owners and accounts in both counties → Save →
  Property details; then remove Burnet with an account still in it.
- **Results:** `flutter analyze`: no issues. `flutter test`: 3,003 passed
  and 7 skipped in UTC; 3,008 passed and 2 skipped with
  `TZ=America/Chicago` (2,885 passed before).

**QA (2026-12-01, round 9b, batch 1)**

Batch 1 is Done: AC1 to AC15 and AC23 to AC27 all pass, with no defect
(`docs/qa/sprint-03-report.md`, round 9b). The story stays In progress
until batch 2 (AC16 to AC22) is built and checked. QA added 30 tests in 4
files:

- `test/core/data/property_details_qa_round9b_test.dart` (11): only a
  value's own shape blocks (an account whose county left the property, and
  new and stored accounts with no county, save as given; a county code
  that isn't `48` and 3 digits, a 31-character number, a bad State, ZIP or
  phone, a blank name are refused before anything is written); Q111 below
  the form; "Partial" with no note; stored owners and accounts that break
  rules are neither checked nor stamped when unchanged, and nothing is
  reported for them; a move alone stamps but checks nothing; deleted owners
  and accounts come back; another property's ids are refused with nothing
  written, the property included; each owner and account change is
  reported naming the property, and the derived columns never are; the
  wizard's step with a merged list (observation 162).
- `test/core/data/write/derived_owners_scan_qa_round9b_test.dart` (2): a
  scan of the analyzer's resolved code finds `owners` and
  `account_numbers` written only by `deriveOwners` and
  `deriveAccountNumbers`, with a 14-function probe (observation 165).
- `test/features/properties/property_screens_qa_round9b_test.dart` (13):
  both guidelines on every screenful at 320 dp with 2x text, light and
  dark, with an account highlighted and the high fence advice; 48 dp
  targets; Edit property saved with no change writes nothing; one owner's
  change stamps only that owner; a State-only card (observation 161); long
  names; Partial from the form; an account stored in a county that isn't
  the property's; a refusal below the form that the form doesn't catch
  (observation 164).
- `test/drift/app_database/upgraded_owners_ui_qa_round9b_test.dart` (4): a
  v0.2.0 database upgraded by S03-7, its owners and accounts shown on
  Property details and edited in Edit property (a save with no change
  writes nothing; a Sprint 1 County's account goes to Llano once County
  Llano is picked).

QA agrees with the 6 assumptions and decisions. **For the analyst
(assumption 6, observation 160):** S03-31 AC11's updated tests still prove
what AC11 needs (a stored bad value of a field the step doesn't show shows
as advice in the form's order, with no error, and Next keeps it), but
AC10's list of labels and AC11's example ("Appraisal account numbers",
"R#1") should be reworded, e.g. with a 501-character Location. Observations
161 (a State alone drops an owner card, for the analyst) and 162 to 165
(for the developer: the wizard's step and the form with a list another
writer stored; dead code; the scan) are low.

**Handoff (developer, 2026-12-02, batch 2: AC16 to AC22, the map point)**

Status: Ready for QA (batch 2). Started by another developer (stopped by
the usage limit) and finished here. No schema change (S03-7 built
`map_point`), no new package.

- **Rules (pure Dart), `app/lib/core/domain/map/inner_point.dart`.**
  - `areaInnerPoint(area)` (AC16): of several parts, the largest by
    `areaAcres` (a part that can't be measured is passed over); its
    centroid when `containsPoint` puts it inside; otherwise the middle of
    the widest stretch inside the part along the east–west line through
    the centroid's latitude (crossings of every ring, holes included,
    taken in pairs), the western one winning a tie (widths within 1e-8°
    count as equal). Rounded to 6 places through `GeoPoint`; null when the
    result isn't inside or nothing can be measured.
  - `propertyMapPoint(boundary:, mapPoint:)` (AC17) returns a
    `PropertyMapPoint` (`point`, `source`: `MapPointSource.boundary` or
    `placed`, and `reason` for a placed text it can't read). It never
    throws and rewrites nothing; it takes one property's texts, for
    MAP-14 in Sprint 4.
- **Data** (`property_repository.dart`, AC18): `setMapPoint` writes
  `toGeoJson(PointGeometry(point))` (S03-6 AC2's written form) through
  `RowWriter`, stamped; `clearMapPoint` sets null; both share
  `_writeColumn` with `setBoundary` / `clearBoundary`, which write only
  `boundary`. Writing the same point again changes nothing (the writer
  compares). A latitude outside −90 to 90 or a longitude outside −180
  to 180 can't be made into a `GeoPoint` (its constructor throws an
  `ArgumentError`), so nothing reaches the database.
- **Property details** (`features/properties/map_point_row.dart`, AC19,
  AC21): a row headed "Place on map", after "Legal description" and before
  "High fence", with the coordinates (section 1's format) and "From the
  property boundary" (no buttons), "Placed on the map" (with "Place on
  map", "Use my current location" and "Remove"), or "Not placed" (with
  the first two). A stored point this version can't read shows S03-6's
  "Shape can't be shown in this version" and is kept (D16); it can be
  replaced or removed. "Use my current location" asks S03-9's
  `LocationService` for one fix (its 30-second timeout); while it waits the
  button reads "Finding your position…" and the row's buttons are off. A
  fix worse than 100 ft is stored and the row adds S03-9's
  `FieldWarning` "Accurate to about 650 ft" (Q141). Refused, off or timed
  out: "Couldn't get your location." and nothing changes.
- **"Place on map"** (`features/properties/place_on_map_screen.dart`,
  AC20) at `/properties/<id>/place-on-map` (`AppRoutes.placeOnMap`;
  the route in `app.dart`): S03-8's `MapSurface` and base layer, the
  property's boundary and features (Q140), S03-9's `MapCrosshair` fixed at
  the centre, "+" and "−", and a bar with the hint, "Cancel" and "Save"
  (56 dp; the bar keeps at most half the screen and its hint scrolls).
  It starts at the placed point (zoom 17, S03-8's `pointZoom`), else
  where the Map tab starts (`cameraTarget`: the boundary, else the
  features, else Texas). "Save" stores the map's centre and pops back to
  Property details; "Cancel", the back arrow and system Back change
  nothing. Nothing from flutter_map outside `core/map/surface/` (D21).
- **Shared files:** `app/lib/app.dart` (one import, one route),
  `app/lib/core/app/app_routes.dart` (`placeOnMap`; `dart format` also
  rewrapped `formPhoto`, no change in behaviour),
  `property_details_screen.dart` (one import, one child),
  `property_texts.dart` (the texts),
  `core/domain/map/geometry.dart` (`GeoBounds.contains`, used by S03-32
  AC5).
- **Tests** (45 new, named `S03-29 ACn: …`):
  `app/test/core/domain/map/inner_point_test.dart` (AC16, AC17: S03-6's
  rectangle, the U shape at about (30.0044, −97.9985), the tie either way
  the ring is wound, several parts, the hole at about (30.005, −97.998),
  the same point every time, null for an area failing S03-6 AC4, a C shape;
  the boundary first, the placed point, neither, an unreadable boundary or
  one with no inner point, an unreadable point);
  `app/test/core/data/property_map_point_test.dart` (AC18);
  `app/test/features/properties/map_point_test.dart` (AC19 to AC21, with
  the fake surface and a fake `LocationService`; AC19's "after the
  boundary is deleted" uses S03-12's `clearBoundary`);
  `app/test/features/properties/map_point_a11y_test.dart` (NFR-5: both
  guidelines in both themes for the row with its warning and for "Place on
  map", at a tall size and at 320 × 568 with 2.0x text; every button whole
  and at least 48 dp at 320 × 568, 2.0x; the cross clear of "+", "−" and
  the bar).
- **AC22 (manual, needs a phone)** is for QA's device checklist: in
  airplane mode, "Use my current location" stores a point; "Place on
  map" over cached imagery; draw the boundary and the row reads "From the
  property boundary" with a point inside it; delete it and the placed
  point is back.
- **Verify.** From `app/`: `flutter test` on the four files above. By hand: Property details → "Use my current
  location", then "Place on map", move the map, "Save".
- **Results:** see S03-32's handoff (one run for the three items).

**QA (2026-12-02, round 14a, batch 2)**

- **Done** at `2a568b7`: batch 2 passes (AC16 to AC21; AC22 needs a
  phone, item 111), and batch 1 passed in round 9b. No defect. Details:
  `docs/qa/sprint-03-report.md`, round 14a.
- **Found at the merge (observation 290):** `map_point_test.dart`'s
  `RecordingLocationService` didn't implement `hasPermission`, which
  S03-19 added to `LocationService` in `938a514`, so at `2a568b7`
  `flutter analyze` reported an error and the file's 17 tests didn't
  load. QA added the method to the fake (test code only); they pass.
- QA added 33 tests in 2 files:
  `test/core/domain/map/inner_point_round14a_qa_test.dart` (23: an L shape
  and a chevron whose centroid line runs through two vertices; two parts
  with the larger a U shape; a larger part that can't be measured passed
  over; equal parts; the ring started at each vertex; an 11 m strip; seven
  unreadable placed texts with and without a boundary, never throwing;
  boundaries that are a point, a line, empty or `{}`) and
  `test/features/properties/map_point_round14a_qa_test.dart` (10: Q140
  with the Map tab hiding everything; a rough fix, then a U-shaped
  boundary drawn, edited and deleted, the stored point untouched; an
  unreadable boundary; 30.48 m and 30.49 m; 9 decimals; a physical address
  and no point reads "Not placed" and asks for nothing (O16); points in
  Oregon and Sydney saved with no block (O18); the boundary row and an
  unreadable row at 2.0x on 320 × 568 in both themes).
- Q140 and Q141: QA agrees with the developer (observation 296).

---

### S03-30 Plan editing follow-ups: discarding an unchanged edit, and advice on the new version's date

Status: Done
Traces: PLN-7 (leaving "Edit plan" with no changes offers to discard the draft, asking first; the new-version dialog warns, and never blocks, when the effective date falls in a year before the new version's plan years start), NFR-15; Q106 and Q107 (answered by the owner on 2026-11-30, `sprint-02.md`); Sprint 2 QA observations 84 and 102; S02-12 AC9, S02-13 AC6, AC8, AC9 and AC12, S02-19 (advice)

As a landowner, I want "Edit plan" to offer to tidy up when I changed nothing,
and to warn me when a new version's date would leave a year with no plan, so
that the Plan screen stays clear and my targets don't vanish by mistake.

Leaving an unchanged edit (Q106)

1. Given `editDraftUnchanged(base:, draft:)` in
   `core/domain/plan_edit_rules.dart`, taking each version with its
   practices and its files in order, then it is true for a draft just made by
   `startEdit`, and false after any one of these changes (one test each):
   - the start year, the end year or "Ongoing"; target species (names or
     order); the preparer, or "I prepared this plan myself";
   - an activity ticked or unticked;
   - a practice added or deleted, or any of its fields changed: activity,
     catalog entry, description, target amount, unit, area or location,
     years, window start or end, frequency kind or count, or its place in the
     order;
   - a file added, removed, replaced or moved.
   It is true again when a change is undone by hand (a target changed from 10
   to 12 and back to 10; an activity ticked and unticked again). It ignores
   row ids, stamps, version number, status, effective dates, change note,
   wizard step and `based_on_version_id`. Activities and a practice's years
   compare as sets. Practices are matched by `practiceKey`, so deleting a
   practice and adding the same catalog practice again is a change. [unit]
2. Given the edit wizard with no change to the plan (AC1), when it is closed
   with the close button, or with system back on step 1, then a dialog
   "Discard this edit?" says "You haven't changed the plan. Property details
   you changed, such as county and acres, are kept either way." with the
   buttons "Keep draft" and "Discard". A tap outside it does nothing; system
   back closes the dialog and leaves the wizard open. [widget]
3. Given that dialog, when "Discard" is tapped, then the draft is discarded as
   S02-13 AC12's "Discard" does it (`PlanImportService.discardEdit`), and the
   Plan screen shows the saved plan with no "Unsaved plan changes" card. When
   "Keep draft" is tapped instead, the wizard closes as before and the card
   shows (S02-13 AC6). [widget]
4. Given the edit wizard with a change to the plan, when it is closed, then
   no dialog shows, and it closes with the card, as before (S02-13 AC6).
   Given only property details were changed on the Property step, then AC2's
   dialog shows, and after "Discard" the property keeps its new values. "Discard
   changes" in the overflow menu and on the card keeps S02-13 AC12's dialog,
   and "Save changes" is unchanged. [widget]

Advice on the new version's date (Q107)

5. Given `effectiveDateAdvice(effectiveFrom:, startYear:, newVersionNumber:,
   previousVersionNumber:)` in `core/domain/plan_edit_rules.dart`, then:
   - effective Jul 1, 2026, plan years from 2027, versions 2 and 1: a caution
     Recommendation with no link: "Version 2's plan years start in 2027, so
     2026 will have no plan from Jul 1. To keep version 1 for the rest of
     2026, choose Jan 1, 2027.";
   - effective Jan 1, 2026, from 2027: "Version 2's plan years start in 2027,
     so 2026 will have no plan from Jan 1. To keep version 1 for the rest of
     2026, choose Jan 1, 2027.";
   - effective Jul 1, 2026, from 2028: "Version 2's plan years start in 2028,
     so 2026 and 2027 will have no plan from Jul 1, 2026. To keep version 1
     until then, choose Jan 1, 2028.";
   - effective Jul 1, 2025, from 2028: "Version 2's plan years start in 2028,
     so 2025 to 2027 will have no plan from Jul 1, 2025. To keep version 1
     until then, choose Jan 1, 2028.";
   - null when the effective date is in the start year or later (Jan 1, 2027
     with plan years from 2027; Jul 1, 2026 with plan years from 2025), or
     when there is no date or no start year.
   It is advice only: `validateNewVersion` and `saveEdit` don't call it, and
   `saveEdit` saves version 2 effective Jul 1, 2026 with plan years from 2027
   (S02-12 AC9, NFR-15). [unit]
6. Given the "Save as version 2" dialog (S02-13 AC8) for a draft whose plan
   years start in 2027, when "Takes effect" is Jul 1, 2026, then AC5's advice
   shows under the field, with a button "Use Jan 1, 2027". The advice follows
   the date when another is picked, and doesn't show while the field shows an
   error (S02-12 AC9's messages). [widget]
7. Given AC6's advice, when "Use Jan 1, 2027" is tapped, then "Takes effect"
   reads Jan 1, 2027 and the advice goes. When instead "Save version" is
   tapped with Jul 1, 2026, then version 2 is saved effective Jul 1, 2026,
   with the snackbar "Plan saved as version 2" (S02-13 AC9), and Home for 2026
   then says "No plan in effect for 2026." as specified (Sprint 2 QA
   observation 102). [widget]
8. Given AC2's dialog and AC6's dialog with the advice, then both pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes,
   and AC6's dialog scrolls at 2.0x text on a 320 × 568 screen. [widget]

**Notes for the developer**

- Files: `core/domain/plan_edit_rules.dart` (AC1, AC5),
  `core/domain/plan_labels.dart` (the texts),
  `features/import/import_wizard_screen.dart` (closing in edit mode),
  `features/plan/discard_edit.dart` and `features/plan/new_version_dialog.dart`.
- AC1's comparison is pure; the wizard reads the draft, the base and their
  practices and file links when it closes. Sprint 2's triage left Q106 for
  PLN-10 (version history with what changed, Next) because it needs this
  comparison; the owner brought it forward, and PLN-10 can build on it.
- Only the plan counts as a change. The Property step writes the property on
  Next (S02-13's notes), so property edits are never part of the draft, which
  AC2's text says.
- If the app is closed while the wizard is open, no dialog shows; the card
  shows next time, as now.
- AC5's previous version number is the latest saved version's, one less than
  the new version's (`nextSavedVersionNumber`). One year reads "2026", two
  "2026 and 2027", three or more "2025 to 2027". The date reads "Jul 1" when
  one year is affected and "Jul 1, 2026" when more are.
- Jan 1 of the start year is always a valid effective date when the advice
  shows: it is after the chosen date, so after the previous version's start,
  and the start year is at most next year (S02-7), within S02-12 AC9's limit.
  A draft written from outside the app with a later start year would show
  AC9's error after "Use", which is right.
- Saving with no change through "Save changes" is unchanged by this story.
- S03-21's QA notes record that one discard leaves several `deleted_at`
  values (D3). That is for S03-21's follow-up and the sync design pass; this
  story calls `discardEdit` as it is.

**Handoff (developer, 2026-12-01)**

Built on `07550ae`. Every criterion (AC1 to AC8) has tests; none is manual.

- **AC1** `core/domain/plan_edit_rules.dart`: `PlanEditContent` (the plan
  fields, activities, practices as `PlannedPracticeInfo` and file ids in
  order) and `editDraftUnchanged(base:, draft:)`. Activities and a
  practice's years compare as sets; practices are matched by `practiceKey`
  and compared field by field, including `sortOrder` (what `saveEdit`
  writes); files compare as the ordered list of document ids, so a replaced
  file (a new document) is a change. `PlanImportService.isEditUnchanged(draftId)`
  reads the draft, its base, their practices and links and calls it (false
  when either is gone).
- **AC2 to AC4** `features/import/import_wizard_screen.dart`: closing in
  edit mode (the close button, or system back on step 1) checks
  `isEditUnchanged`; when true it asks `askDiscardUnchangedEdit`
  (`core/widgets/discard_edit.dart`, `barrierDismissible: false`, system back
  returns "stay" and the wizard stays open). "Discard" calls
  `PlanImportService.discardEdit`, then leaves; "Keep draft" leaves as
  before. "Discard changes" (menu and card) and "Save changes" are untouched.
  Texts in `core/domain/plan_labels.dart`.
- **AC5** `effectiveDateAdvice(...)` and `suggestedEffectiveDate(startYear)`
  in `plan_edit_rules.dart`; the text is `noPlanBeforeStartYearMessage` in
  `plan_labels.dart`. Neither `validateNewVersion` nor `saveEdit` calls it.
- **AC6 to AC8** `features/import/new_version_dialog.dart` takes the draft's
  `startYear` (passed from `review_step.dart`). Under "Takes effect" it shows
  `AdviceView` (key `effective-date-advice`) and a `TextButton` "Use Jan 1,
  2027" while the date has no error; the previous version number is the new
  one minus 1 (the notes). "Use" sets the date and revalidates.
- **Tests:** `test/core/domain/plan_edit_unchanged_test.dart` (42: AC1 one per
  change, undo by hand, AC5's four texts and nulls, `validateNewVersion`
  accepting the date), `test/core/data/plan_edit_unchanged_test.dart` (10:
  `isEditUnchanged` after `startEdit`, real changes and undoes through the
  repository and service, and AC5's `saveEdit` of v2 from Jul 1, 2026 with
  years from 2027), `test/features/plan/plan_edit_followups_test.dart` (16
  widget tests: AC2 to AC4, AC6, AC7 including Home's "No plan in effect for
  2026.", AC8 guidelines in both themes at the default date and at Jul 1,
  2026, and 2.0x text at 320 × 568 with Roboto loaded; the Roboto tests are
  declared after the guideline tests, because the loaded font lasts for the
  rest of the file and its anti-aliased glyphs fail the contrast check).
- **Existing tests changed** (behaviour the owner changed, Q106): three
  tests closed an unchanged edit and expected the card at once. They now
  tap "Keep draft" first, which AC3 says closes as before:
  `test/features/plan/plan_screen_test.dart` (S02-13 AC6),
  `test/features/plan/plan_edit_qa_test.dart` (QA S02-13 AC6, twice) and
  `test/features/plan/plan_edit_accessibility_test.dart` (S02-13 AC14).
  Nothing else in them changed.
- **Shared files touched:** `core/data/plan_import_service.dart`
  (`isEditUnchanged`), `core/widgets/discard_edit.dart`.
- **Assumed:** the notes name `features/plan/discard_edit.dart` and
  `features/plan/new_version_dialog.dart`; they live in
  `core/widgets/discard_edit.dart` and `features/import/new_version_dialog.dart`
  since S03-24, and were changed there.
- **Checks** (with S03-20 in the same tree): `flutter analyze` no issues;
  `flutter test` 3,401 passed (19 skipped) with `TZ=UTC` and 3,410 passed
  (10 skipped) with `TZ=America/Chicago`.

**QA (2026-12-01, round 10a)**

- **Done.** All 8 criteria pass, with no defect
  (`docs/qa/sprint-03-report.md`, round 10a). QA agrees with the
  assumption about the files' places since S03-24.
- **QA's tests** (18, in `test/core/data/plan_edit_unchanged_qa_round10a_test.dart`
  and `test/features/plan/plan_edit_followups_qa_round10a_test.dart`):
  - "Unchanged": each plan field (start and end year, "Ongoing", a species
    name, their order, all removed, the preparer, "I prepared this plan
    myself", the activities) and each practice field (activity, catalog
    entry, custom, description, target, no target, a decimal target, unit,
    location, years, window start and end, year-round, frequency kind and
    count) changed is a change, and changed back by hand is none; all of
    them at once and back too. Activities stored in another order and a
    practice's years in another order are no change; one year fewer, or
    every plan year, is. Two practices' order swapped is a change, and
    swapped back is none; a practice added and deleted again is none. A
    file replaced by the same file again (a new document), or removed and
    attached again, is a change. A draft whose base was deleted, a
    first-import draft and an unknown id are not "unchanged".
  - Walking every step with Next and no change still asks, on a plan
    prepared by the owner with no file, and on one with a practice for
    2027 and 2026 only, a decimal target and no location.
  - The prompt: system back on steps 2 to 5 goes back a step with no
    dialog; the close button asks on every step, and system back then
    leaves the wizard on its step; taps at each corner and edge do
    nothing; "Keep draft" leaves the draft row, its practices and its
    file links exactly as they were (stamps included), and asks again
    next time; two quick taps on the close button ask once; a draft whose
    base was deleted closes with no dialog and no error.
  - The advice: plan years from 2028 give the two-year text on today's
    date, and "Use Jan 1, 2028" sets the date and revalidates it (today
    it is too late, so its error shows, the advice goes and Save stays
    blocked); version 3 names versions 3 and 2 and saves on an earlier
    date (NFR-15); no advice when the plan years start in the date's year.
- **The changed tests** (Q106): `plan_screen_test.dart` (S02-13 AC6),
  `plan_edit_qa_test.dart` (QA S02-13 AC6, twice) and
  `plan_edit_accessibility_test.dart` (S02-13 AC14) only add a tap on
  "Keep draft". Each still proves its story: the card, its step and
  "Continue editing" (AC6), the route opened on its own and Back on step
  1 (QA AC6), the guidelines on the Plan screen with the card (AC14).
  The tap also pins the new dialog, since it fails if none shows. Changed
  edits closing with no dialog are S03-30 AC4's own test.
- **For the developer (low, not a defect):** `_closeEdit` runs unawaited
  with no `catch`, so a database error in `isEditUnchanged` or
  `discardEdit` would leave the wizard open with no message
  (observation 170).

---

### S03-32 Sprint 3 follow-ups

Status: Done
Traces: QA observations 120 (round 8), 172 (round 10a) and 181 to 184 (round 10b), triaged by the analyst on 2026-12-01; observations 126 (round 8) and 148 (round 9a), added by the analyst's second triage the same day; SCH-6, S03-3 AC4, S03-4 AC7 and AC10, O18 (AC1, AC2, AC9); RPT-11, S03-20 AC3, S02-3 AC4, S02-22 AC4, D13 (AC3, AC4); MAP-3, NFR-5, S03-8 AC3 and AC6, S03-9 AC2 to AC4 and AC6, S03-11 AC4, D21 (AC5 to AC8, AC11); MAP-1, MAP-11, NFR-2, S02-4, S03-8 AC8, D21 (AC10, AC11)

As a landowner, I want the app to say what it does, and the map to behave
the way I expect when I place a point, so that I can trust what I see in
the field.

What QA found in Sprint 3's built stories that a user meets in normal use,
where the criteria didn't settle it or said something else. Each part is
small; none needs the owner. No schema change and no package. Build it last
(section 2's build order). (AC9 and AC10 added on 2026-12-01 by the
analyst's second triage, observations 126 and 148; the device check moved
from AC9 to AC11.)

**Acceptance criteria**

A chore's practice and the plan in effect today (observation 120)

1. Given `choreSubject` (S03-4's "Not in the current plan" flag), today from
   `todayProvider` (D2), and a property whose version 1 has Brush management
   and is in effect from 2026-01-01, and whose version 2, saved on
   2026-11-20 to take effect on 2027-01-01, drops Brush management and adds
   Water source checks, then:
   - with today 2026-11-29, a chore for Brush management isn't flagged, and
     one for Water source checks is;
   - with today 2027-01-01, Brush management's chore is flagged, and Water
     source checks' isn't;
   - a practice of the version in effect today that is limited to other
     years (S02-15) is flagged, and with no version in effect today every
     practice chore is.
   "In the current plan" means among the practices of the version in effect
   today that apply in today's year, read as S03-3 AC4's reminders read
   them, so a chore is flagged exactly when S03-3 AC4 gives it no reminder
   on today's date. A custom chore ("Something else") is never flagged.
   [unit]
2. Given "Repeating chores" for AC1's property with today 2026-11-29, then:
   - Brush management's chore row doesn't show "Not in the current plan",
     and its editor shows no advice;
   - Water source checks' chore row shows "Not in the current plan", and its
     editor shows the practice in its place in "For" (the active version's
     practices, S03-4 AC7, unchanged), selected, with S03-4 AC10's advice
     under it;
   - with today 2027-01-01, Brush management's row shows the flag, and its
     editor lists the practice last, selected, with the advice, as S03-4
     AC10 says.
   Save works and keeps the chore's practice in each case; the flag never
   blocks (O18). [widget]

The catalog's row on About (observation 172)

3. Given `app/assets/catalog/practices.json`, then `version` is 4, `updated`
   is the date of the change, and `source` is exactly the text in the notes:
   the TPWD documents with their addresses and "retrieved 2026-11-30", and
   nothing meant for the team (no file path, no "Check again", no decision
   notes). A test compares version 4 with version 3 field by field: only
   `version`, `updated` and `source` differ, `format` stays 1, and no
   top-level field is added or removed (`catalog_qa_test.dart`'s "only the
   four top-level fields" still passes). On the new text, `sourceRetrievedOn`
   gives 2026-11-30, and `sourceLinks` gives the same 3 addresses as before,
   in the same order, each without a trailing ")" or ".". [unit]
4. Given the About screen with the bundled files, then the catalog's row
   shows AC3's `source` as its name, "Retrieved Nov 30, 2026" and its 3
   links, which open through `openLink` as before; no other row changes, and
   S03-20 AC5 still passes (both guidelines in both themes, scrolling on a
   320 × 568 screen). [widget]

Placing a point on the map (observations 181 to 184)

5. Given "Point at my location" while the camera shows another part of the
   property, when the point is saved (S03-9 AC6) at a position outside the
   map's visible area, then the camera moves so that the point is at the
   centre, keeping the zoom, and "Feeder 2 added" shows. A point saved inside
   the visible area (a long-press, "Place point", or a fix in view) leaves
   the camera where it was. [widget, with the fake surface]
6. Given a snackbar on the Map tab (one of S03-9 AC3's messages, or "Feeder 4
   added"), then while it shows, "Add", "Zoom in", "Zoom out", "Go to my
   location" and, when it shows, S03-8 AC6's card sit above it, none of them
   covered, and they move back when it goes. This holds at 1.0x and 2.0x
   text on 320 × 568 and 360 × 740 screens, light and dark, and is checked
   by `map_overlays_layout_test.dart`'s overlap checks with a showing
   snackbar. After a location error, "Add" can be tapped while the message
   still shows. [widget]
7. Given the crosshair of "Point at the centre of the map" (S03-9 AC4), when
   system Back is pressed, then it does the same as "Cancel": the crosshair
   and its bar go, nothing is saved, the camera stays where it was, and the
   app stays open on the Map tab. With no crosshair, Back does what it did
   before. [widget]
8. Given the crosshair shows, when the map is long-pressed, then the
   crosshair mode ends and the feature form opens for the pressed spot, as
   S03-9 AC4's long-press does. After Save or Back from the form, the Map
   tab shows no crosshair. [widget, with the fake surface]

A chore's days and its practice's preset (observation 126)

9. Given the chore editor (S03-4 AC7), then a practice's preset (Weekly with
   Monday, or Monthly with day 1) applies only while the chore has no day
   chosen under the "Repeats" it shows: no weekday chip selected for Weekly,
   no day of the month for Monthly. Once a day is chosen, picking another
   entry in "For" changes only "For". For example:
   - a new chore with Wed and Fri chosen, then a Weekly practice picked:
     Weekly, Wed and Fri stay;
   - a saved chore "Every Saturday at 7:00 AM" for Feeders, opened and
     switched to a Monthly practice: still Weekly, Saturday, 7:00 AM;
   - a new chore with no day chosen, then a Weekly practice picked: Weekly and
     Monday, as before; a Monthly practice: Monthly and day 1, as before.
   The time is never changed by a preset. [widget]

The offline banner after a late network check (observation 148)

10. Given the Map tab online, with tiles loaded from the network since it
    opened, when the network check (S02-4) answers "offline" late (its request
    timed out on a weak signal while tiles got through), then the banner (S03-8
    AC8) doesn't stay up while tiles load: it goes no later than the next tile
    that loads from the network, with no failure needed in between. When no
    tile loads after it (really offline), the banner stays, as S03-8 AC8 says,
    and goes once tiles load again. [widget, with the fake surface and a fake
    network check that answers after a tile has loaded]
11. Given a phone, then:
    - with the crosshair showing, Android's Back removes it and the app stays
      open;
    - a long-press while the crosshair shows opens the form there, and after
      Save the crosshair is gone;
    - indoors with no fix, at the phone's largest font size, "Add" can be
      tapped again while the timeout message shows;
    - zoomed in on one corner of the property, "Point at my location" from
      another part of it shows the new point on screen;
    - where the signal is weak, panning to areas not viewed before: as their
      imagery loads, no "You're offline" banner stays up (record what was
      seen, and the signal bars).
    This replaces device checklist item 49 ("note what Android's Back does").
    [manual, Needs device]

**Notes for the developer**

- **Order.** Build after D03-140's fix (S03-9), which reworks S03-8's
  `_MapOverlays` (AC6), and after S03-11, which reuses the crosshair. AC7 and
  AC8 are about S03-9's "Point at the centre of the map" only: S03-11 AC4
  already makes Back act as Cancel while drawing, and its "Add point"
  crosshair is part of drawing.
- **AC1 and AC2** (observation 120): `core/domain/reminders/chore_form.dart`
  (`choreSubject`), `features/schedule/chores_screen.dart` and
  `chore_editor.dart`. Reuse the function S03-3's planner uses to find the
  version in effect on a date and the practices that apply in its year (for
  example `PropertyPlans.forYear` with the practice's years), so the flag and
  the reminders can't disagree; don't write a second one. "For" keeps
  `currentPlanPractices` (the active version), so a practice that a version
  taking effect later adds can still be picked for a chore. This changes
  S03-4's assumption 5 and AC10's "current version" (dated note there). Today
  comes from `todayProvider`; the domain never reads the clock (D2).
- **AC3** (observation 172): the new `source`, exactly:

  > Texas Parks and Wildlife Department: Comprehensive Wildlife Management
  > Planning Guidelines for each ecoregion
  > (https://tpwd.texas.gov/landwater/land/private/agricultural_land/),
  > Appendix A of the Edwards Plateau and Cross Timbers & Prairies edition
  > (https://tpwd.texas.gov/landwater/land/private/agricultural_land/epxt2010/)
  > and form PWD-885
  > (https://tpwd.texas.gov/publications/pwdforms/media/pwd_885_w7000_open_space_agric_valuation_wildlife_mgmt_plan.pdf),
  > retrieved 2026-11-30.

  as one line in the JSON, with single spaces where the quote breaks lines.
  - The sentences it drops (the starter catalog and its check date, "Each
    practice's tpwdRef and references give its section.", "The review is
    docs/catalog/practices-review.md.", "Check again against TPWD yearly." and
    the warm-season food plots window, Q34) go to
    `docs/catalog/practices-review.md`, under a heading such as "Notes kept
    out of practices.json", where they aren't there already.
  - It is a data revision only (D13): `format` stays 1, no key is added or
    removed, the parser doesn't change, and `version` goes up. S02-3 AC4's
    "says to check again yearly" and S02-22 AC4's sentence about the food
    plots window now live in the review, not in the file. Update the tests
    that pin those sentences, or that compare the bundled file with version
    2 or 3, and name each in the handoff.
  - A separate named row per TPWD document on About would need a `sources`
    list like `ecoregions.json`'s, which is a change to the catalog's shape;
    it isn't this story.
- **AC5** (observation 181): use the camera calls `MapSurface` already has
  (S03-8 AC3); "outside the visible area" is outside the surface's visible
  bounds when the form closes with a saved point. No flutter_map type
  outside `core/map/surface/` (D21).
- **AC6** (observation 182): lift the overlays by the snackbar's height
  while it shows, as the Scaffold does for a floating action button. Don't
  shorten S03-9 AC3's messages. The credit (S03-8 AC7) and the crosshair bar
  keep their places unless the layout test shows an overlap.
- **AC7** (observation 183): for example a `PopScope` with `canPop: false`
  while the crosshair shows, cancelling in `onPopInvokedWithResult`.
- **AC8** (observation 184): the long-press handler ends the crosshair mode
  before it opens the form.
- **AC9** (observation 126): `presetForFrequency` in
  `core/domain/reminders/chore_form.dart` and `chore_editor.dart`. This
  changes S03-4's assumption 3 and AC7's "preselects" (dated note there).
  Whether a day "is chosen" reads the editor's current state, so a day the
  user chose and then cleared again lets the preset apply.
- **AC10** (observation 148): QA's two ideas both meet it. Either the screen
  ignores an "offline" answer that arrives after a tile has loaded from the
  network since the tab opened, or the surface reports a tile fetched each
  time one loads while the banner shows (not only on a change), which also
  covers a check that answers before any tile. Keep the seam: no flutter_map
  type outside `core/map/surface/` (D21), and `FakeMapSurface` gains what
  the test needs. Don't change the network check (S02-4), which other
  screens use, or S03-8 AC8's text.
- **Tests:** name them `S03-32 ACn: …`. QA's tests that pin the old
  behaviour change with it (for example `QA S03-4 AC10 / S03-3 AC4
  (observation 120): …`, and round 10b's off-screen point and crosshair
  probes in `add_point_round10b_qa_test.dart`); name each in the handoff.
- **Not in this story** (Sprint 4, "Carried over from Sprint 3"): a fix that
  arrives after leaving the Map tab (observation 185), "Discard?" prompts on
  forms (186, 121), the route's `accuracy` (187), a stored tile that isn't
  an image (146), and the other low items listed there.

**Handoff (developer, 2026-12-02)**

Status: Ready for QA. Started by another developer (stopped by the usage
limit) and finished here: AC1 to AC10 were built; I found and fixed a gap
in AC6 (below), added the guideline tests at 320 dp and 2.0x, and wrote
this note. No schema change, no package.

- **AC1, AC2 (observation 120).** `PropertyPlans.planOn(day)`
  (`core/domain/dashboard.dart`) is now the one function for "the version
  in effect on a date and its practices that apply in that year";
  `PropertyScheduleInput.planOn` (S03-3's reminders) calls it, so the flag
  and the reminders can't disagree. `choreSubject` takes `today` and flags
  a practice chore exactly when that practice isn't in `planOn(today)`; a
  custom chore is never flagged. `chores_screen.dart` and
  `chore_editor.dart` read `todayProvider`. "For" still lists the active
  version (`currentPlanPractices`); the chore's own practice is added last
  when the active version doesn't have it (so on 2026-11-29 Brush
  management is listed last, selected, with no advice, since v1 is still
  in effect), and the advice shows whenever the chosen practice is out of
  the plan in effect today, including a new chore picking a practice that
  takes effect later. Never blocks (O18).
- **AC3, AC4 (observation 172).** `app/assets/catalog/practices.json`:
  `version` 4, `updated` 2026-12-02, `source` exactly the notes' text on
  one line; nothing else changes. The dropped sentences are in
  `docs/catalog/practices-review.md` under "Notes kept out of
  practices.json" (with "Changes in version 4"). Version 3 is kept as a
  fixture, `app/test/core/catalog/fixtures/practices_v3.json`, for the
  field-by-field comparison and S02-22 AC4's tests. About needed no code
  change: its catalog row already shows `source`, `sourceRetrievedOn` and
  `sourceLinks`.
- **AC5 (observation 181).** `_openForm` (`map_screen.dart`): when the form
  saves a point outside `MapSurfaceController.visibleBounds`
  (`GeoBounds.contains`, new in `core/domain/map/geometry.dart`), the
  camera moves with `CentreOn(point, zoom)` at the zoom it had; a point in
  view leaves the camera alone.
- **AC6 (observation 182).** The Map tab's Scaffold gets an empty
  floating action button whose `FloatingActionButtonLocation`
  (`_SnackBarProbe`) only reads the height of the snack bar the Scaffold
  lays out; `_MapOverlays` lifts its bottom padding to cover it (less a
  tool's bar under the map, which takes the snack bar's first part), as
  the Scaffold lifts a real button. The credit and the crosshair bar keep
  their places. `_CardsColumn` lets the empty map card shrink to 96 dp
  (its "Add a point" stays whole) when a snack bar leaves little room.
  **Fixed here:** the screen's messages ("Feeder 4 added", S03-9 AC3's)
  were shown with `ScaffoldMessenger.of(context)` from the map state's
  own context, which is above the Map tab's own `ScaffoldMessenger`, so
  they went to the app's messenger and showed in the app's Scaffold, where
  nothing lifted the overlays (the layout test passed because it showed
  its snack bar through the Map tab's messenger). `_showMessage` now uses
  the Map tab's messenger (a `GlobalKey`). Messages from the feature and
  boundary sheets ("Entry saved", a failed delete) still go to the app's
  messenger (Q142).
- **AC7 (observation 183).** The Map tab's `PopScope` can't pop while the
  crosshair shows; `_onBack` cancels it first.
- **AC8 (observation 184).** `_onLongPress` ends the crosshair mode, then
  opens the form.
- **AC9 (observation 126).** `presetApplies(kind:, weekdays:,
  dayOfMonthChosen:)` (`core/domain/reminders/chore_form.dart`); the editor
  keeps whether a day of the month was chosen (a stored monthly chore's,
  or one picked from the menu; a new chore's day 1 isn't). Clearing every
  weekday lets the preset apply again. The time never changes.
- **AC10 (observation 148).** The screen ignores an "offline" answer
  that arrives after a tile has loaded from the network since the tab
  opened (QA's first idea; `_tileLoaded`, set by the surface's existing
  "tiles recovered" report). The network check and S03-8 AC8's text are
  unchanged. `FakeNetworkCheck` (`test/support/test_app.dart`) gains
  `answerLater`, a completer for a check that answers late.
- **Existing tests changed** (S03-32's notes):
  - Catalog version 4: `catalog_test.dart` ("S01-3 AC1": version 4 and
    the new date), `catalog_qa_test.dart` (the same; the "only the four
    top-level fields" check is unchanged and passes),
    `catalog_tpwd_test.dart` ("S02-3 AC4": version 4; "check again yearly"
    is now looked for in the review), `data_file_format_test.dart`
    ("S02-22 AC4" group: reads version 3 from the new fixture),
    `catalog_version_qa_test.dart` and `warm_season_window_test.dart`
    (version 4, which keeps version 3's values).
  - AC1: `chore_form_test.dart` (S03-4 AC10's `choreSubject` cases pass a
    `today` when v2 is in effect; same expectations),
    `chores_screen_test.dart` (S03-4 AC10's tests set today to 2027-01-05,
    after v2 takes effect, so the flag reads as before).
  - AC9: `chores_screen_test.dart` "S03-4 AC7: … only while no day is
    chosen (S03-32 AC9)": day 15 chosen now keeps Monthly on day 15, and
    the last step expects ["Wed"] (Monday was never preset).
  - AC5: `add_point_round10b_qa_test.dart` "QA S03-9 AC2 AC6: a fix
    outside the map's view …": the camera now centres on the point at the
    same zoom (it stayed). QA's `QA S03-4 AC10 / S03-3 AC4 (observation
    120)` test checks only reminders, which don't change, so it stays.
- **New tests** (named `S03-32 ACn: …`):
  `app/test/core/domain/reminders/chore_followups_test.dart` (AC1, AC9),
  `app/test/features/schedule/chore_followups_test.dart` (AC2, AC9; both
  guidelines at 320 × 568, 2.0x, light and dark),
  `app/test/core/catalog/catalog_v4_test.dart` (AC3),
  `app/test/features/settings/about_catalog_source_test.dart` (AC4, with
  S03-20 AC5's guidelines and scrolling),
  `app/test/features/map/map_followups_test.dart` (AC5 to AC8, AC10;
  AC6's real flows: "Feeder 2 added" and a location error each show in
  the Map tab's Scaffold with "Add" and the buttons above them; at 320 ×
  568, 2.0x, with Roboto, light and dark, both guidelines pass and "Add"
  opens its sheet; these 3 fail without the messenger fix), and 24 cases
  in `app/test/features/map/map_overlays_layout_test.dart` (AC6: two
  phones, both themes, 1.0x and 2.0x, with the card, a feature or the
  crosshair; nothing lifted under the snack bar or another control, the
  credit and the crosshair bar where they were, everything back after).
- **AC11 (manual, needs a phone)** replaces checklist item 49: Back with
  the crosshair; a long-press with the crosshair, then Save; "Add" during
  the timeout message at the largest font; "Point at my location" from
  another corner; the banner on a weak signal (record what was seen and
  the signal bars). Worth adding: a message from the feature sheet
  ("Entry saved") on a small phone (Q142).
- **Shared files:** `app/lib/features/map/map_screen.dart` (AC5 to AC8,
  AC10, and the messenger), `app/lib/core/domain/dashboard.dart`
  (`planOn`), `app/lib/core/domain/reminders/schedule_input.dart`,
  `app/assets/catalog/practices.json`, `test/support/test_app.dart`.
  `flutter_map_surface.dart` is changed by D03-160 only.
- **Verify.** From `app/`: `flutter test --plain-name "S03-32"`.
- **Results** (D03-160, S03-29 batch 2 and S03-32 together):
  `flutter analyze`: no issues. `flutter test`: 4,863 passed, 22 skipped
  in UTC; 4,872 passed, 13 skipped with `TZ=America/Chicago`; none failed
  (the skips are earlier stories' Central-time twins and placeholders, and QA's skipped
  tests for D03-170 to D03-174; QA's D03-160 test is no longer skipped).
  New tests: D03-160 6 (plus QA's 1 unskipped), S03-29 batch 2 45,
  S03-32 69 (chore_followups 10 + 10, catalog_v4 5, about_catalog_source
  6, map_followups 14, the layout test's 24 snack bar cases). Changed
  files were formatted with `dart format`.

**QA (2026-12-02, round 14a)**

- **Done** at `2a568b7`: AC1 to AC10 pass; AC11 needs a phone (item 112,
  which replaces item 49). No defect. Details:
  `docs/qa/sprint-03-report.md`, round 14a.
- **AC1, AC2:** `PropertyPlans.planOn` is the one function the flag and
  S03-3 AC4's reminders read. QA's
  `test/core/domain/reminders/chore_followups_round14a_qa_test.dart` (2)
  checks every day from 2025-12-25 to 2029-01-10 over three versions with
  two mid-year changes, practices limited to some years and plan years
  that end: the flag is exactly "no reminder on that day", in UTC and
  Central time.
- **AC3, AC4:** QA's own diff: only `version`, `updated` and `source`
  change in `practices.json`, and the version 3 fixture is byte-identical
  to the file it replaced.
- **AC6 with real messages:** QA's
  `test/features/map/map_followups_round14a_qa_test.dart` (7) at 2.0x on
  320 × 568: each of S03-9 AC3's four results from "Go to my location",
  and "… Your filters hide it." with "Show", show in the Map tab's own
  Scaffold with "Add", the map's buttons and the empty map's card above
  them, and "Add" works. The `GlobalKey` messenger fix holds.
- **Q142 (observation 293):** QA's test confirms "Entry saved" from the
  feature sheet shows in the app's Scaffold and overlaps "Add" once the
  sheet closes. Outside AC6's list, so not a defect; QA suggests routing
  the sheets' messages through the Map tab's messenger in Sprint 4.
- **For the analyst:** observation 294 (a preset replaces days hidden
  under the other "Repeats", as AC9's wording allows) and 295 (AC1's
  "exactly when" holds for practices in season), both low.

---

### S03-33 The discard dialog only says photos are in the gallery when they are

Status: Done
Traces: QA observation 233 (round 12b), raised by the analyst's triage of 2026-12-03 and taken before v0.3.0 by the main session; PHO-1 (taking photos in the app), LOG-2 (an entry's photos and receipt photo), PHO-5 (receipts on an entry), PHO-3 (the original kept on the phone); Q69 and Q73 (camera photos also saved to the gallery); S03-15 AC15 to AC17, S03-16 AC5, S03-18 AC8

As a landowner, I want the app to tell me the truth about which photos are
safe in my phone's gallery before I discard them, so that I don't delete
the only copy of a photo I took.

S03-16 AC5 and S03-18 AC8 add "Photos you took are still in the phone's
gallery." to the entry form's discard dialog whenever a new photo or
receipt was taken with the camera. When saving its gallery copy was refused
or failed (S03-15 AC16: storage access off on Android 7 to 10, or a full
phone), that isn't true, and Discard then deletes the only copy. This story
changes only that sentence. No schema change and no package.

**Acceptance criteria**

1. Given the new items on the entry form that were taken with the camera
   (photos and receipt photos), each with its gallery copy `saved`, `failed`
   or not known yet (still being saved or prepared), then the discard
   dialog's gallery sentence is:
   - with every one `saved`: "Photos you took are still in the phone's
     gallery.", as before;
   - with any not `saved`: "2 photos you took aren't saved in the phone's
     gallery, so Discard deletes them.", counting only those not `saved`, or
     "1 photo you took isn't saved in the phone's gallery, so Discard
     deletes it." for one. A copy not known yet counts as not `saved`. With
     1 saved and 2 failed, the sentence is the one for 2, alone;
   - with none taken with the camera (only photos picked from the gallery,
     which never get a copy, and files): no gallery sentence, as before.
   Receipt photos count with photos, in one count. [unit]
2. Given the entry form with a fake camera and a fake gallery saver, when it
   is left with new items and the dialog shows, then:
   - one camera photo whose copy failed: "Discard 1 new photo?" with "It
     hasn't been saved with the entry. 1 photo you took isn't saved in the
     phone's gallery, so Discard deletes it.";
   - three camera photos, the first copy saved and the next two refused:
     "… 2 photos you took aren't saved in the phone's gallery, so Discard
     deletes them.";
   - a saved camera photo and a camera receipt whose copy failed: the
     sentence for 1;
   - a camera photo still being prepared, its copy not reported yet: counted
     as not saved;
   - every copy saved: "Photos you took are still in the phone's gallery.";
   - only gallery-picked photos and a file: no gallery sentence.
   "Keep editing" and Discard behave as before (S03-16 AC5, S03-18 AC8,
   D03-170, D03-173). [widget]
3. Given the other dialogs that say a copy is in the gallery (S03-15 AC17:
   the viewer's "Delete this photo?", a receipt's "Remove", and the entry and
   feature delete dialogs of S03-16 AC13, S03-17 AC5 and S03-18 AC7), then
   each says a gallery copy stays only when at least one item it names has
   a `saved` copy. A test pins each with only failed copies: no gallery
   sentence. (By the analyst's reading on 2026-12-03 they already use
   `hasGalleryCopy`, which is `saved` only, so tests are expected to be all
   this needs.) [widget]
4. Given the dialog with the longer sentence at 320 dp with 2.0x text in
   both themes, then nothing overflows, "Discard" can be reached, and it
   passes `androidTapTargetGuideline` and `textContrastGuideline`. [widget]
5. Given the existing tests that pin "Photos you took are still in the
   phone's gallery." (`test/core/domain/photos/photo_item_test.dart`,
   `test/features/log/entry_photos_test.dart`,
   `test/features/log/entry_documents_test.dart`,
   `test/features/log/entry_form_photo_fixes_test.dart` and QA's
   `test/features/log/entry_form_round13b_qa_test.dart`), then each one
   whose fake leaves a copy not `saved` is updated to AC1's sentence, with a
   comment naming S03-33; those whose copies are saved keep the old
   sentence; no other assertion changes. QA checks the diff. [manual]

**Notes for the developer**

- The texts: `photosYouTookStayText` in `core/domain/photos/photo_messages.dart`
  is the only text with "still in the phone's gallery". Replace it with a
  pure function of the counts, for example `discardGalleryText(saved:,
  notSaved:)`, returning AC1's sentence or an empty string, and use
  `photoCountLabel` for the count.
- The counts: `FormPhotoList.anyNewFromCamera` (`core/widgets/photo_list.dart`)
  counts camera photos and camera placeholders; `FormDocumentList`'s
  (`core/widgets/document_list.dart`) counts a document with any
  `galleryCopy`. Each needs the camera items' gallery states instead: a
  placeholder, or a `galleryCopy` that is null for a camera item, is not
  `saved`. The dialog is `_confirmLeave` in
  `features/log/entry_form_screen.dart`.
- Out of scope: retrying a failed copy (section 3), the delete dialogs'
  "Copies in the phone's gallery stay." when only some items have one (true
  as written), and Property details' "Photos on this phone" text, which
  already counts photos not in the gallery (S03-15 AC11).

**Handoff (developer, 2026-12-03)**

Status: Ready for QA. Only the discard dialog's gallery sentence changes.
No schema change, no package, no refactor around it.

- **AC1.** `discardGalleryText(Iterable<GalleryCopyState?> cameraCopies)`
  in `core/domain/photos/photo_messages.dart`, pure: it takes the gallery
  copies of the form's new camera items, photos and receipt photos in one
  list (null = not known yet, counted as not `saved`), and returns
  `photosYouTookStayText` (kept, unchanged) when every one is `saved`,
  AC1's sentence for 1 or for n (`photoCountLabel`) counting only those
  not `saved`, or `''` with none.
- **The counts.** `FormPhotoList.anyNewFromCamera` became
  `newCameraGalleryCopies` (`core/widgets/photo_list.dart`): each new
  camera photo's `galleryCopy`, plus null for each camera placeholder still
  being prepared (D03-173). `FormDocumentList.anyNewFromCamera` became
  `newCameraGalleryCopies` (`core/widgets/document_list.dart`): the
  `galleryCopy` of each new document that has one (only camera receipts
  do; the attachment service always sets `saved` or `failed` for them).
  `_confirmLeave` (`features/log/entry_form_screen.dart`) joins both lists
  and adds the sentence when it isn't empty. "Keep editing" and Discard
  are untouched.
- **AC3.** No fix needed: the viewer (`PhotoItem.hasGalleryCopy`), a
  receipt's "Remove" (`DocumentItem.hasGalleryCopy`, `== 'saved'` from the
  repository, `== GalleryCopyState.saved` on the form) and the entry and
  feature delete dialogs (`photos.any(hasGalleryCopy)`,
  `files.any(hasGalleryCopy)`) already say a copy stays only for `saved`.
  Tests only, as the analyst expected.
- **AC5.** Of the five files, two had a copy not `saved`, both a camera
  photo still being prepared (not known yet): the D03-173 test in
  `entry_form_photo_fixes_test.dart` and QA's D03-173 test in
  `entry_form_round13b_qa_test.dart`. Each now expects the sentence for 1,
  with a comment naming S03-33; nothing else in them changed. The other
  three keep the old sentence: `photo_item_test.dart` pins the constant
  itself, which stays; `entry_photos_test.dart` and
  `entry_documents_test.dart` use fakes whose camera copies are `saved`.

**Tests** (named `S03-33 ACn: …`)

- `test/core/domain/photos/discard_gallery_text_test.dart` (AC1, 7 unit
  tests): all saved, one failed, 1 saved and 2 failed gives the sentence
  for 2 alone, not known yet, receipts in one count, none, and a large
  count.
- `test/features/log/entry_form_discard_gallery_test.dart`: AC2's six
  cases (the "being prepared" case also checks that once the copy is
  saved the old sentence comes back; the first two also tap "Keep editing"
  and Discard); AC3 on the Entry screen and the entry form (the viewer's
  delete on each, a new camera receipt's "Remove" on the form, a saved
  one's on the Entry screen, and "Delete entry" with a failed camera photo
  and a failed camera receipt); AC4 at 320 dp with 2.0x text in both
  themes (no exception, "Discard" within the screen and tapped,
  `androidTapTargetGuideline` and `textContrastGuideline`). The fake camera
  gives the photos; the gallery saver's answer for each camera photo is
  scripted at the scripted intake, mapping `refused` and `failed` to a
  `failed` copy as the real intake does (S03-15 AC16's unit tests pin that
  mapping). Camera receipts use `FakeAttachmentService.cameraGalleryCopy`.
  The photos in AC4 are taken at the default size and the view is then set
  to 320 dp with 2.0x text before Back, since at that size a gallery
  message covers "Add photos" between two takes.
- `test/features/map/feature_gallery_copy_test.dart` (AC3 on a feature):
  the viewer's delete and the feature's delete dialog with a failed camera
  photo.
- Before the fix (the four `lib/` files put back to 6d504d5, tests
  unchanged), AC2's four not-saved cases and both AC4 tests fail; AC2's
  "all saved" and "none" cases and all AC3 tests pass, as expected.

**Checks.** `dart format` on the touched files; `flutter analyze`: no
issues. `flutter test`, one run at a time: UTC +5110 ~13, all passed;
`TZ=America/Chicago` +5119 ~4, all passed (5123 tests in each; the new
tests skip nothing, the zone-dependent skips are existing ones). Logs in
the shared scratchpad under `dev-s0333/`.

**How to verify.** On a phone with Android 7 to 10, turn storage access
off, take a photo on a new entry, press Back: "1 photo you took isn't
saved in the phone's gallery, so Discard deletes it." With access on,
"Photos you took are still in the phone's gallery.".

**Assumed** (Q170): a camera photo still being prepared is counted as not
saved, as AC1 says, so the dialog may say "Discard deletes it" for a photo
whose gallery copy is then saved while Discard waits for it; its gallery
copy stays. The text is worked out when the dialog opens and doesn't
change while it shows.

**QA (2026-12-03, round 14d)**

- **Done.** AC1 to AC5 pass and no defect was found
  (`docs/qa/sprint-03-report.md`, "Round 14d: S03-33"). Device checklist
  item 140 is for a phone with Android 7 to 10.
- **The real states.** QA's chain tests drive the real `PhotoIntake` and
  `AttachmentService` with a fake gallery saver answering `saved`,
  `refused` and `failed`, through `FormPhotoList` and `FormDocumentList`
  to the sentence. Gallery-picked photos, gallery receipt photos and files
  never count; a camera placeholder counts until its copy is known; items
  removed from the form and an edited entry's saved items don't count.
- **The developer's claim holds.** With the four `lib/` files put back in
  a scratch copy, AC2's four not-saved cases and both AC4 tests fail, and
  the "all saved", "none" and AC3 tests pass. Three mutations of the fix
  are each caught.
- **AC3.** QA's grep of `lib/` finds every "copy stays" text behind
  `hasGalleryCopy` (`saved` only); QA added Property details' "Remove"
  for a camera document photo, failed and saved.
- **AC4.** QA added the longest dialog ("Discard 3 new photos and 4
  files?" with the sentence for 3) at 320 dp with 2.0x text in both
  themes, with both buttons on screen and at least 48 dp.
- **AC5.** The two changed tests changed only the sentence, with a comment
  naming S03-33; the three unchanged files rightly keep the old one.
- **Q170.** QA agrees: acceptable. One correction: a camera photo can take
  up to 30 s to prepare, because its gallery copy waits for the position
  (observation 321). Observations 320 (a receipt still being attached
  isn't in the dialog) and 322 (wording) are for the analyst.
- **Tests.** QA added 21 tests in
  `app/test/core/widgets/discard_gallery_chain_round14d_qa_test.dart` and
  `app/test/features/log/entry_form_discard_gallery_round14d_qa_test.dart`.
  `flutter analyze`: no issues. `flutter test`: UTC 5,177 passed and 13
  skipped; `TZ=America/Chicago` 5,186 passed and 4 skipped; none failed
  (5,190 tests in each).

---

## 3. Out of scope for Sprint 3

Provisional, like the sprint: this covers the stories above.

| Item | Requirement IDs | When |
| --- | --- | --- |
| Importing a boundary or features from KML, KMZ or GeoJSON | MAP-7 | Next |
| Exporting map features (MAP-8) | MAP-8 | Removed by the owner on 2026-11-29 |
| Saving imagery beyond the property's boundary, choosing the zoom levels, pinning saved tiles against the cap, or saving in the background with the app closed. (Saving a property's imagery itself came into Sprint 3 on 2026-11-30 as S03-28, O14) | MAP-11 (extensions) | Only if the owner asks (Q102) |
| Importing a boundary from a shapefile | MAP-12 | Later |
| Visible acres for a spotlight route; recording a route by walking it with GPS (a line's length now shows, S03-10 AC1) | CEN-3, NFR-8 (route recording) | With census (later) |
| A live position dot that follows the phone | NFR-8 | Not planned (Q55) |
| Adding or removing single points on a saved shape (they can be moved); snapping; measuring distances between two points | MAP-3 (extension) | Only if the owner asks |
| A tool to draw a boundary of several tracts ("Add another tract", "Delete this tract"). A boundary of several parts is stored, measured and used for "Logged on site" (S03-6, S03-7, S03-19) | MAP-6, PLN-1 | When the owner asks (O11: one tract) |
| Editing the shape of an area with several parts or with holes (none can be drawn this sprint) | MAP-3 | With MAP-7's import (Q103) |
| Putting an earlier shape back from its history (the earlier text is kept in `changes`, S03-7 AC17) | MAP-3 (extension) | Later |
| A practice's places on Home or its own screen ("On the map: 3 places"), worked out from features with its `practice_key` | MAP-4, PLN-8 | A later screen story; no schema needed (map design, 3.5) |
| A "removed on" date so a retired feeder stays on past years' maps; a layer showing where entries were logged or photos taken | MAP-9 (extension), LOG-14 | Only if the owner asks (map design, section 7) |
| A second imagery source, if USGS imagery isn't sharp enough | MAP-1 | The owner's decision after the first release with the map (O8); only `base_layer.json` changes |
| Several practices on one feature, or one feature under several activities (a feature has one activity or none, O10) | MAP-4 ("linked practices") | Only if the owner asks (Q52, Q54) |
| Restoring deleted map features | — | With LOG-10 (Next) |
| The map page in the annual report | RPT-6 | Next |
| A map file kept up to date in Drive | SYN-8 | Next |
| A work location on an entry as a pin or a drawn area, defaulting to the phone's GPS. An entry can point to one or more map features instead (S03-10, O9), and S03-19 records where it was logged, which isn't the work location | LOG-1 (GPS default for the location), LOG-2 (pin or drawn area on the entry) | Later |
| The report as one submission package, TPWD's form PWD-888 filled in by the app, starting from last year's report, and the disclaimer in the report | RPT-2, RPT-9, RPT-10, RPT-11 (report text) | Reports sprint |
| Uploading photos, receipts and documents to Drive, the "upload only on Wi-Fi" option, Drive's readable `Photos/` and `Documents/` folders, and what the phone keeps after upload | PHO-3 (Drive part), PHO-6 (upload), SYN-7 | With Drive sync (later sprint). Photos stay "queued for upload" until then (S03-15, Q69) |
| Report copies of photos with a printed date and coordinates stamp | PHO-7 | Next |
| Photo points: a compass bearing, and last year's photo over the camera view (a `photoPoint` feature can have photos like any feature, S03-17) | PHO-8 | Next |
| Bulk import of game-camera photos from an SD card | PHO-9 | Later |
| Photos on census surveys and harvest records | PHO-1 (that part), CEN-6 (photo) | With census (later) |
| Photos, receipts and documents in the annual report: thumbnails and "Logged on site" in "Work by activity" (section 4), the photo appendix with each photo's origin (section 7), and supporting documents (section 8) | RPT-1, RPT-2, LOG-14 and PHO-10 (report parts) | Reports sprint. S03-16's "Include in report", S03-7's `origin` and S03-19's logged position are stored for them |
| Filtering entries by whether they have photos | LOG-11 | Next |
| Restoring deleted photos and documents (their files are kept for 30 days, Q63) | LOG-10 | Next |
| Viewing receipts and documents inside the app (they open in another app, as in S02-10) | PHO-5 (in-app part) | Later |
| Reordering, editing or cropping photos; videos | — | Only if the owner asks |
| Recovering a photo when Android closes the app while the camera is open (image_picker's lost-data API) | PHO-1 (extension) | If it happens on the test phones (S03-15's handoff) |
| Retrying a gallery copy that failed; removing a gallery copy when its photo is deleted in the app | — | Only if the owner asks (S03-15 AC16 and AC17) |
| Photos on iOS (the packages' iOS setup, such as photo library permissions, isn't done) | NFR-12 | Later |
| One-tap logging from a chore reminder that copies the last entry (a tap opens the log form) | LOG-4 | Next |
| Rescheduling reminders in the background without opening the app; exact-time alarms | SCH-8 (extension) | With workmanager (sync) |
| Practice windows and report deadline in Google Calendar | SCH-10 | Later |
| Assigning a practice's reminders to a member | SCH-9 | Next |
| iOS notification and location setup | NFR-12 | Later |
| Google sign-in, Drive sync, members and sharing | USR-3 (sign-in), USR-4, SYN-2 to SYN-6 | Later sprint; the app stays local-only. S03-27's spike is a prototype outside the app |
| The sync design: change-file format, comparing phones' clocks, snapshots, merge rules per registry entry, whether drafts sync, file transfer, sharing the database across isolates, members and roles. Also, from Sprint 2's triage: what happens when a property has two edit drafts (`watchEditDraft` uses the oldest, by `created_at` then id; QA observation 83), and the repair rule for a saved plan version with no `effective_from` (observation 64, S03-21's notes) | SYN-2 to SYN-6, SYN-9, SYN-12, USR-4 | The architect's sync design pass, after S03-27 and before Sprint 4 is planned (O6) |
| Automatic or scheduled backups, backups straight to Drive, restoring one property, or merging a backup with what is on the phone | SYN-10 (extensions) | Only if the owner asks. S03-26 replaces everything on the phone |
| Showing an appraisal district's details from the directory by FIPS instead of the property's stored copy | CAD-4, F12 | With CAD-4 (Next) |
| Checking roles in the write path | LOG-9 (role part), USR-4 | Next, with members; S03-21's write path is where it attaches |
| An overview map of all the user's properties, each at its map point (S03-29 stores and shows the point; nothing else shows it this sprint) | MAP-14 (new, MVP; O17, the answer to Q109; in `docs/requirements.md` at the next re-export, section 5) | Sprint 4, its first planned item (`sprint-04.md`) |
| Finding a property's map point from its physical address (address lookup, or geocoding). It needs an online service, against offline first, and rural addresses often geocode badly | — | A possible later extra, only if the owner asks (Q109) |
| An annual report setting, due date and reminders for each additional county's appraisal district, and showing that district's details. (Account numbers per county came into Sprint 3 on 2026-11-30: S03-7 AC21 to AC23, S03-29 AC23 to AC27, O17) | CAD-1, CAD-2, SCH-7, O17 | Kept with the majority county for now (O17); when the owner asks |
| PWD-885 Part II's habitat types and their acres (not among O16's additions) | RPT-9 | Left for the user on the form, unless the owner asks |
| Filling TPWD's forms from the property and owner details (S03-29's notes say which field fills which) | RPT-9 | Reports sprint |
| Calling an owner's phone, or opening a map app at the property, from Property details | — | Only if the owner asks |
| Saving a new plan version when nothing changed ("Save changes" with work logged and no change still makes one) | PLN-7 | Not changed by S03-30; only if the owner asks |
| "Ready for v1.0": a copy of the database before each upgrade, a start-up gate for a database that won't open, interruption tests on every upgrade path from the first v1.0 schema, and a policy test that every earlier v1.x database, backup and data file opens and upgrades without loss (section 3.1). Removed from S03-7 (AC14 to AC16) on 2026-11-30 | O15, D9, F8; NFR-4 | A story in the sprint of the release before v1.0 |
| Sprint 3's low QA observations, carried over on 2026-12-01: an error while closing "Edit plan" (170), a position found after leaving the Map tab (185), "Discard?" prompts on forms (186, 121), the new-feature route's `accuracy` (187), an owner card with only its State changed (161), S03-14's small rule gaps (191 to 194), and refusals behind `on Exception` (195). Added by the second triage the same day: "Remove B.pdf?" without "(deleted)" (82), the wizard once its property is deleted (84), the point limit in `areaProblem` (142), holes and parts checked against each other (144), and a stored tile that isn't an image (146). Added by the third triage on 2026-12-03 (items 14 to 28): "Add my position"'s warning while drawing (Q119), "Show" also setting "Any year" (Q121, 250), the empty map's card (Q122, 251), the logged line for an unreadable boundary (Q131, 273), the map's other messages lifting the overlays (Q142, 293, 214), saving imagery stopping when it can't go on (Q150, 255), a hidden feature opened from an entry (254), About's imagery sentence (253), photos prepared for a closed feature sheet (271), the entry form while Save waits (272, 235), Android's own backup and the "already asked" records (274), the location dot taking taps (291), a chore preset and hidden days (294), shape checks while editing and the form's size (213, 217), and housekeeping (256, 221, 237, 238, 276); items 3 and 7 also gained 215, 216 and 236 | PLN-7, MAP-3, PLN-1, PHO-1, PHO-2, MAP-5; PLN-3, IMP-1, SYN-4, MAP-7, MAP-1; MAP-6, MAP-9, MAP-11, LOG-1, LOG-14, SCH-6, RPT-11 | Sprint 4 (`sprint-04.md`, "Carried over from Sprint 3") |

### 3.1 Ready for v1.0 (deferred by O15)

Added on 2026-11-30 from the owner's decision O15, so the migration safety
work taken out of S03-7 isn't lost. It is written up as a story in the
sprint that makes the release before v1.0, and finished before v1.0 ships,
since from v1.0 every release must open and upgrade any earlier v1.x
database, backup and data file without losing data. Traces: O15, D9 (a copy
of the file first; interruption tests for each version pair), F8 (items 1, 3
and 4 of its recommendation); NFR-4. The drafts below keep what S03-7 had
worked out; the analyst updates them when the story is written.

1. **A copy before each upgrade** (was S03-7 AC14). Given an upgrade from any
   earlier version N, then before it starts the database is copied with
   `VACUUM INTO` to `wildlife_plan_tracker.vN.bak` in the same folder, outside
   the upgrade's transaction, and only the newest copy is kept. After a
   successful upgrade the copy exists and opens as version N with the same
   rows. If the copy can't be made, the upgrade doesn't start, and the
   database stays as it was. The copy isn't in Android's backup (S03-22 AC3
   already leaves it out) or in an exported backup (S03-26). [unit]
2. **A start-up gate** (was S03-7 AC15). Given the database fails to open (a
   newer version's file, a failed upgrade or a failed copy), then the app
   shows one screen before any other, titled "Wildlife Plan Tracker can't
   open its data", with:
   - for a newer version's file: "This data was saved by a newer version of
     the app. Update the app.";
   - otherwise: "Something went wrong while opening the data on this phone.
     It hasn't been changed. Share the database file with whoever helps you
     with the app, and keep a copy." and the error's text below it;
   - a button "Share database file", which hands the database file to the
     share sheet (S03-26's `ShareSheet`).
   The database is opened before the first screen (in `main.dart`, or a
   provider the first screen waits on), so no other screen shows its own
   error; the gate's screen needs no database and no property. [widget, with
   a fake database opener]
3. **Interruption tests on every upgrade path** (was S03-7 AC16). Given QA's
   stop-at-every-statement and crash-copy checks
   (`test/drift/app_database/migration_recheck_qa_test.dart`), then they
   become a helper that takes a version pair and a seeded file, and it runs
   with data for every path from the first v1.0 schema to the current one
   (each step, and each earlier v1.x version straight to the current one).
   Every stop before the commit leaves the old file exactly as it was, and
   the next start upgrades it. [unit]
4. **A compatibility policy test** (new, from O15). Given a fixture kept for
   each v1.x release (its database with data, an exported backup, and each
   bundled data file such as `practices.json`, `species.json` and
   `base_layer.json`), then the current app opens and upgrades the database,
   restores the backup and reads each data file, and every row, value and
   file is still there. Each v1.x release adds its fixtures before it ships,
   and they are never removed. [unit]

Until then, O15 keeps the rules that make this cheap: stable ids (D1),
permanent wire names (D6), CHECKs that hold for every writer (D8), one schema
change per sprint with `make-migrations` (D9), `format` and `version` on data
files (D13), and tolerant reading (D16).

## 4. Open questions

Each has the assumption the developer uses until it is answered.

### Copied from Sprint 2 (they apply to S03-1 to S03-5)

These are copied from `sprint-02.md`. Record an answer in both files.

| # | Question | Assumption |
| --- | --- | --- |
| Q2 | What is "on track", and when do "3 months left" start? | On track = Met or In progress. The warning shows from Oct 1 to Dec 31. **Changed:** the text counts the months left, including the current one: 3 in October, 2 in November, "1 month" in December (S02-17). |
| Q13 | What does a new entry's date default to? | Dec 31 of the selected past year, or today. **Added:** logging from the Agenda, Home's schedule sections or a notification always defaults to today. |
| Q16 | For a window that wraps the year end (Dec–Feb), which year's status decides the midpoint and closing reminders? | A season runs without a break from Dec 1 to the end of February. Each reminder uses the practice's status in the year of the reminder's date, since that is the year the work would count toward. A Dec–Feb burn done in December 2026 can still get a January 2027 "not started" reminder for 2027. |
| Q17 | When is a practice "overdue"? | When no part of its window is left in the current year and it isn't Done. Wrapping windows and year-round practices are never overdue before the year ends; the on-track warning covers them. |
| Q18 | Do year-round practices get window reminders, and should a practice that is already Done get an "opens" reminder? | Year-round windows (any window covering all 12 months) are treated as Jan 1 – Dec 31 and get all three reminders, grouped per day so Jan 1 brings one notification. No window reminders are sent for a practice already Done that year. |
| Q19 | Which days can the monthly notification use? | The 1st to the 28th, so it comes every month. |
| Q20 | Is the report due date a fixed day each year, and for which year's report? | A month and day that repeats every year. Feb 29 falls back to Feb 28 in other years. Reminders don't name a report year. |
| Q21 | SCH-7 says the due date is "suggested from the county lookup", but the Comptroller's directory has no due dates. Where do suggestions come from? | The file has an optional `suggestedReportDue`, `null` for every county. The UI shows a suggestion only when one exists (S03-1). Sourcing them is CAD-5/CAD-6 (Later). |
| Q30 | How far ahead are reminders scheduled, and how exact are they? | 90 days, at most 400 pending, rebuilt on start, resume and every change. Alarms are inexact, so a reminder may be a few minutes late, and no exact-alarm permission is needed. If the app isn't opened for 90 days, reminders stop until it is. |
| Q31 | Is there one monthly notification per property, and what goes in it? | One per property. "In season" leaves out Done practices. "Chores" lists Weekly and Monthly practices in season plus custom chores. Reminder settings are per phone and apply to every property. |
| Q32 | When is the notification permission requested? | Once, the first time Home shows an active plan. The Reminders screen shows "Try again" when notifications are off. |
| Q33 | The data model says a Reminder belongs to a Member, and SCH-8 says each member sets their own. How before members exist? | Chores carry `owner_id` (the current user). Reminder settings live in `local_settings` on each phone. **Answered by the owner on 2026-11-30 (O5):** repeating chores are shared per person. A chore is a shared row whose `owner_id` is the person's actor id (D4), so once sync exists it follows that person to their other phones, and nobody else gets it. Which notifications a phone shows stays a per-phone setting in `local_settings` (S03-3 to S03-5). A chore's own on/off switch is Q95. |

### New in Sprint 3 (the map)

| # | Question | Assumption |
| --- | --- | --- |
| Q49 | Which map provider? The owner said on 2026-11-29 that it doesn't need to be Google, and an easier one is welcome. The candidates are flutter_map with public-domain USGS National Map imagery (no API key or billing), and Google Maps (`google_maps_flutter`, already approved, but it needs an API key with billing turned on). | **Answered by the owner on 2026-11-29: flutter_map with USGS National Map imagery.** The owner approved `flutter_map` and `latlong2` (now listed in CLAUDE.md). Google Maps is not used. A caching tile provider beyond flutter_map's own caching is not approved yet: if MAP-10 needs one, list it in the handoff for the owner to approve before adding it. **Updated on 2026-11-30 (map design M7, M8; D20):** no caching package is needed. The app's own tile store (S03-8 AC12), built with `http` (a Dart team package, recorded in CLAUDE.md once its publisher is confirmed), shows stored imagery first, whatever its age, because flutter_map's built-in cache showed blank tiles offline in the architect's tests. The base layer is a data file, `assets/map/base_layer.json`. The owner skipped the imagery check on a phone (O8): the developer reads the tile URL, deepest zoom, labels, credit text and headers from the service while building S03-8 (AC15), and **the risk stays open that the imagery isn't sharp enough** to place a bird house or outline a one-acre plot. It is judged in the first release with the map (S03-8 AC11); if it falls short, another source is the owner's decision, and only `base_layer.json` changes. |
| Q50 | Are the rectangle and circle tools wanted? | Yes. Both are saved as ordinary areas (polygons): a rectangle with north–south and east–west sides, and a circle as 64 points (S03-6, S03-11). |
| Q51 | Which colours do features use? | The activity colours in section 1, defined once (S03-8) and used for areas, lines, point discs, filter chips and the legend. A point's type shows by its icon. The boundary is white and dashed. The app has had no activity colours before; other screens can adopt them later if the owner wants. **Added on 2026-11-30 (O10):** a feature with no activity is grey (Q100). |
| Q52 | Can a feature belong to more than one activity? | No: exactly one, and it is required, including for gates, roads and fences. The type suggests one where it is obvious (section 1). If the owner wants "No activity" for gates, roads and fences, it needs its own option, colour and filter chip. **Answered by the owner on 2026-11-30 (O10): "No activity" is allowed for any feature**, shown in grey with its own filter chip and legend row. A feature has one activity or none, never several. `map_features.activity` is nullable (S03-7), and a practice still needs an activity (S03-6 AC10). What the form presets is Q100. |
| Q53 | Several owner decisions of 2026-11-29 aren't in `docs/requirements.md`: MAP-9 moved from Next to MVP; filtering by activity; an activity on every feature; "bird house" with "nest box"; an "Other area" type; the rectangle and circle tools; and a map provider other than Google (the requirements' map section names Google Maps). Should the requirements be updated? | Yes, at the next re-export. Until then this file records them as the owner's decisions and traces them to the nearest requirement. |
| Q54 | MAP-4 says a feature has "linked practices". One or several? | At most one, linked by its `practiceKey` so it carries across plan versions (PLN-8). Several features can link the same practice. |
| Q55 | NFR-8 says GPS runs only while adding an entry or recording a route. How does the map use it? | Only single fixes: adding a point, moving one, and "Go to my location", each with a 30-second timeout. There is no live position dot. A fix less accurate than 100 ft gets a warning, never a block. |
| Q56 | Where does the map live in the app? | A fourth `NavigationBar` destination, "Map", between Entries and Properties, since it is used in the field. This changes S01-1 AC4. The alternative is an item in Home's overflow menu. |
| Q57 | What happens to log entries when their map feature is deleted? | They are kept and keep their link, and the Entry screen shows the name with "(deleted)". Restoring deleted features waits for LOG-10 (Next). **Updated on 2026-11-30 (M1, M10):** the link is an `entry_features` row, which deleting the feature leaves as it is, so a restore brings everything back. |
| Q58 | Should the boundary's acreage fill in total acres? | Only when the user taps "Use", rounded to one decimal place, never silently. It is refused when wildlife acres would then be more than total acres (PLN-14). The offer comes again after the boundary is reshaped. |
| Q59 | Which units does the map show? | Acres with one decimal place for areas, feet for position accuracy, and decimal degrees with 5 decimal places for coordinates. No metric option. |
| Q60 | What does the year filter count as "work logged that year"? | An entry that isn't deleted, linked to the feature, whose start date is in that year. Features with no such entry are hidden, and the boundary is always shown. **Updated on 2026-11-30 (O9):** an entry may be linked to several features, through `entry_features` links that aren't deleted, and counts for each of them (S03-7 AC8, S03-13 AC3). |

### New in Sprint 3 (photos and documents)

| # | Question | Assumption |
| --- | --- | --- |
| Q61 | What limits apply to photos, captions, receipts and documents? The requirements give none. | Photos: 20 per entry and 20 per map feature, 50 MB each (IMP-1's per-file limit), with no total. Captions: 200 characters, like a practice's description. Receipts and documents: 50 MB each, 10 per entry and 100 per property. MB is 1,000,000 bytes, as in S02-10. Each limit is a named constant (Q45), so the owner can change it in one place. |
| Q62 | How are HEIC photos handled? | **Re-checked after Q65's answer.** Accepted from the gallery, and as receipts, and kept unchanged, never converted (PHO-3). `exif` reads their date, time, GPS and orientation if the installed version reads HEIC. `flutter_image_compress` makes the JPEG display copy, through the phone's own decoder, so whether it works depends on the Android version and the phone. The developer verifies and records in S03-15's handoff: (1) whether `exif` reads HEIC; if not, a HEIC photo has no date and takes the entry's or feature's location (Q66, Q67), and the analyst is told; (2) that flutter_image_compress converts HEIC on Android 9 or later, as expected; (3) whether it converts on Android 7 and 8, which it may on some phones, on a phone or emulator if one is available, otherwise "not checked"; (4) where the original's size comes from for HEIC (the header through `dart:ui`, or EXIF, S03-15 AC5). Whenever no copy can be made, the original is kept and the app shows "Preview not available on this phone" (S03-16 AC10). Camera photos come from the phone's camera app, usually as JPEG. |
| Q63 | What happens to an entry's photos when the entry is deleted? | They are soft-deleted with it, in the same transaction and with the same `deletedAt`, and so are its receipts and documents. The delete dialog says so. Their files stay on the phone for 30 days, so that restoring the entry (LOG-10, Next) can bring them back, and are then deleted at start-up (S03-15 AC10). The same applies to a map feature's photos, and to a photo or document deleted on its own. |
| Q64 | Do photos count toward a plan version's 300 MB attachment limit (IMP-1)? | No. That limit covers only the plan's own files (S02-10 AC5). Photos, receipts and documents have their own limits (Q61). |
| Q65 | Which packages read EXIF, make the 2,048-px copy and compute the content hash? | **Answered by the owner on 2026-11-29: use established packages.** `flutter_image_compress` makes the display copy (it handles HEIC, Q62) and `exif` reads the date, GPS and orientation, instead of a custom EXIF reader and a platform channel. The owner added both to CLAUDE.md. They are approved on condition that the developer confirms on pub.dev, when adding each, that it is actively maintained and works with the project's Flutter version (S03-15 AC1). If either fails that check, it goes back to the owner. The pure rules stay in S03-14 (type sniffing, limits, labels, the fallback location, and mapping EXIF values into the app's model), behind thin adapters that tests fake (S03-15). The display copy's rules are unchanged: 2,048 px on the long edge, upright, never enlarged, JPEG quality 85. `crypto` (the data model's content hash, used to skip repeats) is added if the developer finds on pub.dev that its publisher is `dart.dev`. If it isn't, the hash is left out, repeats aren't detected, and the handoff says so. |
| Q66 | What do photos without a date or GPS get? | A camera photo without EXIF GPS gets one GPS fix from the phone when it returns (S03-15 AC7), and without an EXIF date, the time it was taken. A gallery photo gets nothing from the app: without EXIF values it shows "Date taken unknown" and the entry's or feature's location (Q67). The file's modified time isn't used, since the picker may hand over a fresh copy. GPS that reads exactly 0, 0 counts as missing. Android may remove the location from photos shared through its photo picker, and the app doesn't ask for `ACCESS_MEDIA_LOCATION`. QA records whether a gallery photo's GPS survives on the test phone (S03-15 AC12); if it doesn't, the owner decides whether that permission is worth asking for. |
| Q67 | PHO-2 says a gallery photo without GPS takes the entry's location. Which location is it? An entry has a "Location on map" feature (S03-10) and, with LOG-14, the position where it was logged (S03-19), but no work location pin yet (LOG-2's pin is later). | **Updated for LOG-14.** First the entry's "Location on map" feature, since it says where the work was: a point's position, a line's midpoint or an area's centroid (S03-14 AC11). Then the position where the entry was logged, but only when it was logged on site (S03-6 AC15), since a position logged at home or with a rough fix would put the photo in the wrong place. Otherwise "No location". A photo on a map feature takes the feature's. The fallback isn't stored on the photo but worked out when shown, so it follows the entry's feature and the boundary when they change, and the label says where it came from. When entries get a work location pin (LOG-2), it would come before the feature. **Updated on 2026-11-30 (O9, M3):** the entry's feature is used only when the entry is linked to exactly one; with several, the photo could be at any of them, so the logged-on-site position, or "No location", applies. An area of several parts gives its largest part's centroid (S03-14 AC11). |
| Q68 | What does "Include in report" default to? | On for entry photos, since they are evidence of the year's work. Off for map feature photos, which show a place rather than the year's work. Receipts and documents have no such setting. The re-exported requirements put them in the report's "Supporting documents" section (section 8, RPT-2), and the reports sprint decides which go there. |
| Q69 | Where are originals kept until Drive sync exists, and what if the app is uninstalled? | **Answered by the owner on 2026-11-29: also save camera photos to the gallery.** Originals stay in the app's private storage, unchanged and queued for upload (PHO-6), beside their display copies (S03-15). A photo taken with the app's camera is also saved to the phone's gallery, in an album named "Wildlife Plan Tracker", so it survives an uninstall. Gallery-picked photos are already in the gallery and aren't copied again. The copy is saved through Android's MediaStore. That needs no permission on Android 10 and later, and the storage permission on Android 7 to 9, asked when first needed. If saving fails, the photo is still attached and a message says so. Deleting a photo in the app doesn't delete the gallery copy (S03-15 AC15 to AC18). Property details says photos taken in the app are also in the gallery (S03-15 AC11). How the copy is saved is Q72, and what goes there is Q73. Unchanged from the original assumptions: nothing deletes the original of a photo that isn't deleted. The developer checks Android's Auto Backup, which is on unless the manifest turns it off and has a per-app size limit, records the finding in S03-15's handoff, and doesn't change backup settings without the owner. What the phone keeps after upload is decided with sync. **Updated on 2026-11-30:** the owner decided Android's backup (O4): it is kept, limited to the database file (S03-22), so photos and documents are never in it. Everything, files included, can be carried across in an exported backup (S03-26, O3). What this phone holds of each photo is in the local `file_states` table (S03-7). |
| Q70 | How are receipts and other documents kept? | As `documents` rows (the requirements' Document entity), not as photos: LOG-2's receipt photo and PHO-5's PDF receipt are the same thing, kept apart from the evidence photos and opened in another app. An entry can have several. The kinds stay the data model's receipt, letter and other, shown as "Receipt", "Letter or correspondence" and "Other"; a contract is "Other" unless the owner wants its own kind. A new item is a receipt on an entry and a letter on the property, and its kind can be changed. |
| Q71 | Are changes to an entry's photos and documents part of its change history (LOG-9)? | No. Each photo and document records who added or last changed it, and when, in its common columns. The `changes` table keeps entry fields only (Q28), as for map features (S03-7), and an entry's `updatedAt` doesn't change when only its photos do (S03-16 AC4). **Updated on 2026-11-30 (M10):** `changes` also keeps a feature's shape (`map_features.geometry`), the property boundary and an entry's feature links (`entry_features`), so an earlier shape can be put back later (S03-7 AC17). Photos, documents and a feature's other fields stay out. |
| Q72 | Saving to the gallery (Q69) needs Android's MediaStore, and no package from the Flutter or Dart teams does it. Should it use a package, or a small channel in the app? | **Answered by the owner on 2026-11-29: use the `gal` package** (approved, listed in CLAUDE.md), provided it is still actively maintained and supports the project's Flutter version and minSdk 24 when added; record version, release date and SDK constraint in the handoff, and if it fails that check, ask the owner. `GallerySaver` wraps `gal` so tests can fake it; no custom MethodChannel. |
| Q73 | What exactly goes to the gallery, and when? | **Answered by the owner on 2026-11-29: every photo taken with the app's camera goes to the album, receipts included.** The rest stands as assumed: the stored original byte for byte, named `WPT_<yyyyMMdd_HHmmss>.jpg` in `Pictures/Wildlife Plan Tracker`, saved as soon as the camera returns, no retry after a failure, and gallery copies are never deleted by the app. |

### New in Sprint 3 (owner's decisions after the review of competing apps)

| # | Question | Assumption |
| --- | --- | --- |
| Q74 | LOG-14: when is the position taken, and what is "the time saved"? | One fix, asked for when a new entry's form opens (30-second timeout), so it is usually ready by Save. Save waits at most 5 more seconds, then saves without it (S03-19 AC2). The time saved is the entry's `created_at`, which already records when it was first saved and which edits never change, so no separate column is added. Edits never take a new position. The position stays on the phone. Whether the report shows off-site coordinates, or only "Logged on site", is for the reports sprint. |
| Q75 | When does an entry count as "Logged on site"? | When its position is inside the property boundary, or on its edge, and accurate to 100 ft or better, the threshold S03-9 already warns at. A fix inside the boundary but less accurate shows as too rough, so a rough network fix from a house near the property can't claim "on site". The status is worked out from the current boundary each time it is shown, never stored. Drawing or changing the boundary later updates earlier entries too (S03-6 AC15, S03-19 AC7). |
| Q76 | How does the location prompt fit LOG-1's 4 taps? | Android's prompt appears at most once per install, the first time a new entry's form opens (unless the map or camera asked first), and isn't counted in LOG-1's taps. After that, quick add takes S01-11 AC5's taps whatever the answer. Refusing never blocks saving, and entry forms don't ask again (S03-19 AC3, AC4). |
| Q77 | PHO-10: what is the origin of a gallery photo that the app took earlier (it is in the "Wildlife Plan Tracker" album, Q69)? And do receipt photos show an origin? | "Imported from gallery": the origin says how the photo was added this time, and the photo's own EXIF is what it has. Matching it by content hash to a photo the app took, and copying that photo's origin, location and time, is left for later if the owner wants it. Receipt and document photos (S03-18) are documents and show no origin. PHO-10 covers photos, and S03-18's camera receipt photos already carry a `gallery_copy` (in `file_states` since 2026-11-30). |
| Q78 | How does the About screen get the app version without a new package? | A constant in `core/app_version.dart`, checked against `pubspec.yaml` by a unit test (S03-20 AC4). `package_info_plus` would read it at run time, but as far as the analyst knows it isn't published by the Flutter or Dart teams (the developer can confirm on pub.dev), so it would need the owner's approval. Reports (RPT-5) will use the same constant. |

### New from the foundations review (2026-11-30)

The questions in both sprint files share one sequence: Q91 to Q94 are in
`sprint-02.md`.

| # | Question | Assumption |
| --- | --- | --- |
| Q95 | With O5, a chore belongs to the person and follows them to their other phones once sync exists. Its own on/off switch (S03-4 AC9, the `reminders` row's `enabled`) is part of that shared row, so turning one chore off on one phone turns it off on all of that person's phones. Is that what the owner wants, or should a phone be able to mute a single chore? | Recommendation and assumption: the switch is per person, as the row is. A phone that shouldn't show chores at all turns off "Chore reminders" in its own settings (Q33). A per-phone mute for single chores would be a list in `local_settings`, added only if the owner asks. |
| Q96 | The Drive spike (S03-27) needs an OAuth client in the owner's own Google Cloud project. What does the owner set up, and when? | **For the owner**, once S02-20's release key exists. None of these values goes in the repository. (1) In the Google Cloud console, create a project for the app, or pick one; use the one the app will use for sign-in later, since Drive's `drive.file` access is granted to the project's app rather than to one build (the spike notes whether Google's documentation confirms this). (2) Enable the Google Drive API. (3) Set up the OAuth consent screen: external users, an app name such as "Wildlife Plan Tracker (spike)", the owner's support address, and the scope `https://www.googleapis.com/auth/drive.file`. Leave it in Testing and add both accounts as test users (sign-ins in Testing expire after 7 days, which is fine for a spike), or set it In production without verification, which shows a warning screen (requirements, Risks); the spike records which. (4) Read the release key's SHA-1 with keytool, as `docs/release-signing.md` shows. (5) Create an OAuth client id of type Android for the package `com.wildlifeplantracker.drivespike` with that SHA-1. If the developer finds that `google_sign_in` also needs a web client id, create a "Web application" client too and pass its id only at build time. (6) Have two Google accounts ready, the owner's and a second one (for example a spouse's or a spare), and one or two Android phones. Until this is done, the developer builds the prototype and its workflow, and AC5 to AC7 wait. |
| Q97 | S03-26's backup needs details SYN-10 doesn't give ("export a full backup (zip) and restore it on another phone"): a size limit, what a restore replaces, what happens to the replaced data, and which per-phone settings come along. | Recommendation and assumption: (1) at most 4 GB, for the zip and for its unpacked contents, the classic zip format's limit; a larger export is refused with S03-26 AC3's message, and the limit is a named constant. (2) A restore replaces everything in the app on the phone, every property, with no merge and no picking of one property (section 3). (3) Of the replaced data, only its database is kept, as `wildlife_plan_tracker.before-restore.bak` (newest only); its files are not kept. (4) Everything in the backup's database comes along, including the reminder settings and map filters, except what describes a phone: the device id is renewed, `reminders.permissionAsked` is cleared, and `file_states` is rebuilt from the files present. (5) The zip isn't encrypted. It holds names, account numbers and photos, and where it is shared to is the user's choice; the screen doesn't add a warning. If the owner wants a password on backups, that is a separate story and needs a package check. |
| Q98 | Sprint 3 now has 27 stories (S03-1 to S03-27), more than Sprint 2's 22. Should part of it move to Sprint 4? | **For the owner.** Proposal: move the photo, receipt and document stories, S03-14 to S03-18 (5 stories), to Sprint 4, leaving 22. They are built last already, so the move is a clean cut. S03-7 keeps their tables (`photos`, `file_states`, `documents.content_hash`) in schema v3, so Sprint 4 needs no migration for them, and S03-23's `FileStore` already knows the photo kinds. S03-19 stays, except its AC8, which moves with S03-16. The cost: photos as evidence on entries and features (PHO-1 to PHO-6, PHO-10, LOG-2's receipt, PHO-5) wait one more sprint, although the owner brought them into this sprint on 2026-11-29. The other cut, moving the map instead, would move 9 stories (S03-6, S03-8 to S03-13, S03-17, S03-19), and photos would lose S03-6's fallback location. Until the owner decides: nothing moves, and the stories are built in the order at the start of section 2. **Answered by the owner on 2026-11-30:** keep all 27 stories in Sprint 3; nothing moves. Build in the order at the start of section 2. **Later the same day (O14),** the owner added S03-28 (MAP-11), so the sprint has 28 stories. |

### New from the map design (2026-11-30)

From `docs/design/map.md` and the owner's answers O8 to O14
(`docs/design/decisions.md`). O8 to O14 themselves are answered there; these
are what they leave open. The sequence is shared with `sprint-02.md`.

| # | Question | Assumption |
| --- | --- | --- |
| Q99 | The owner's map decisions of 2026-11-30 differ from `docs/requirements.md` in places: MAP-4 says a feature has "the activity it belongs to", but "No activity" is allowed (O10); MAP-5 says an entry points to "a map feature", but it may name several (O9); MAP-11 is "Later", but it is in Sprint 3 (O14, S03-28); NFR-7 names plan documents as the only data that leaves the phone, but imagery requests tell USGS roughly which area the map shows (O13); NFR-15's list of blocking validations doesn't include shapes, but crossing edges block in the drawing tools (O12); and MAP-2's lines gain "Other line" (M2). Should the requirements be updated? | **For the owner.** Yes, at the next re-export, as for Q53. Until then this file records them as the owner's decisions, traced to the nearest requirement and to O9 to O14. The Play Store's data safety form, when it comes, declares the imagery requests (NFR-7, O13). **Answered by the owner on 2026-11-30:** yes. The requirements doc is updated now (after v0.2.0) for these and the other decisions of 2026-11-30, and `docs/requirements.md` is re-exported. |
| Q100 | With "No activity" allowed (O10), what does the feature form preset for a type with no suggested activity (gate, fence, road, photo point and the three "other" types), and which grey is used? | The form presets "No activity" for those types, and the type's suggested activity for the rest (section 1); the user can change it. Activity then never shows an error, and Practice offers only "None" with "No activity". The grey is `#9E9E9E`, distinct from the 7 colours and the boundary's white, with about 7.8:1 contrast for black icons. If the owner would rather the form make the user choose for "other" types, it is a form change with no data change. |
| Q101 | S03-8 AC15 (O8) needs the USGS service read from where the story is built, but the architect's cloud environment couldn't reach `basemap.nationalmap.gov` (its proxy refused it), and S03-28 AC1 needs USGS's guidance pages. How does the developer get the values? And what if the imagery service has no labels (MAP-1)? | **For the owner, if it happens.** The developer tries first. If the service can't be reached, AC15 is handed over blocked, the rest of S03-8 is built and tested with fakes, and the owner either allows `basemap.nationalmap.gov` and USGS's documentation pages in the environment's network settings, or opens two addresses in a browser and pastes what they show: the service's description (its address with `?f=json`) and one tile's response headers (the browser's developer tools show them). On labels: use a USGS service whose imagery already carries labels, such as "USGSImageryTopo". If none does, the map ships without labels, the handoff says so, and the owner decides whether a labels layer (a second layer in `base_layer.json`, drawn over the imagery) is worth a story. **Update (main session, 2026-11-30):** the owner allowed `basemap.nationalmap.gov` in this cloud environment, so the developer can read the service description and tiles from here. USGS documentation pages on other hosts are still blocked; if S03-8 or S03-28 needs one, ask the owner to allow that exact host. |
| Q102 | MAP-11 says only that a property's imagery "can be downloaded for use with no signal". S03-28 needs: which area and zoom levels, a limit, how fast to ask, whether saved tiles are protected from the 500 MB cap, and what to do if USGS's guidance is silent. | Recommendation and assumption: (1) the tiles over the bounds of each part of the boundary, so a property with no boundary can't save yet; (2) from zoom 10 (`savedImageryMinZoom`) to the layer's deepest real zoom (`maxNativeZoom`); (3) at most 5,000 tiles (`maxSavedTiles`), dropping the deepest levels until it fits, and saying so; (4) at most 2 requests at a time (`maxConcurrentTileRequests`), slower if USGS asks; (5) saved tiles are ordinary tiles under the same 500 MB cap, not pinned, since the least recently used go first and a property's saved imagery is likely far below the cap (the architect estimated tens of MB for 1,262 acres, sizes not verified); (6) only while the app is open, never in the background; no Wi-Fi check, but the dialog advises Wi-Fi; (7) if USGS's guidance is silent, go ahead with these defaults and say so in the handoff. If it discourages bulk requests, the story stops at AC1 and the owner decides (O14). Each limit is a named constant. |
| Q103 | A stored area can have several parts or holes (M3, M5), but Sprint 3's tools draw only one ring (O11). What can be done to such an area, which can come only from another phone or a later import? | It is drawn, measured (S03-6 AC5) and used for "Logged on site", and can be deleted (the boundary) or have its other fields edited (a feature), but it has no "Edit shape" this sprint, so its parts are never lost by an edit that understands only one ring. Editing parts and holes comes with MAP-7's import, or with "Add another tract" if the owner asks for it (O11). |
| Q104 | O9 lets one entry name several features. How many, and how do the screens show them? | No limit beyond the property's features. The entry form's picker is a checklist (S03-10 AC8); the form and the Entry screen show up to two names, then "and N more" (section 1); the Entry screen's row opens a list of them (S03-10 AC9). The Entries list and Home show no features, as before. "Log work here" preselects its feature, and more can be added. A photo without GPS takes a feature's location only when the entry has exactly one (S03-14 AC11, Q67). The entry counts once toward its practice whatever the number of features. |

### New from O16 (2026-11-30)

From the owner's decision O16 and the owner's addition of the same day (a
physical address and a map point). The sequence is shared with
`sprint-02.md`, where Q105 to Q107 are.

| # | Question | Assumption |
| --- | --- | --- |
| Q108 | O16 adds "additional counties" for a tract that crosses county lines. Each Texas county has its own appraisal district, and, as far as the analyst knows, the land in each county is appraised by that county's district under its own account number, with its own wildlife valuation application and, where the district requires one, its own annual report. TPWD's PWD-885 and PWD-888 ask for one majority county, the additional counties and "account number". Today a property has one district (the County's), one "Report required" and due date (S03-1), and one list of account numbers. (1) Should each account number name its county, so each district's form and report can list only its own accounts? (2) Should each additional county's district get its own "Report required", due date and reminders (CAD-2, SCH-7)? | **For the owner.** Recommendation: (1) yes. Each account number names one of the property's counties, the County above unless chosen otherwise. That would be rows of their own, as owners are (S03-7's notes), with `account_numbers` kept as a derived list (D6, D7). If answered before S03-7 is built, it joins schema v3; later, it is a schema change in a later sprint, which O15 keeps cheap before v1.0. (2) Not yet: one report setting and one set of reminders per property, for the County's district, until the owner has a tract that needs more; then each additional county's district would show its name and website from the directory (CAD-1) with its own report fields. Assumption until answered (S03-29): additional counties are a list of counties only (FIPS codes). The property's appraisal district, its annual report fields and its reminders are the County's (the majority county's). Account numbers stay one list, not tied to a county. No screen shows an additional county's district. **Answered by the owner on 2026-11-30:** yes, each account number names its county, in schema v3 (S03-7 and S03-29 to be updated). Report settings and reminders stay with the majority county for now. **Applied the same day (O17):** S03-7 AC21 to AC23 (`appraisal_accounts`, rows of their own) and S03-29 AC23 to AC27; the rules are in section 1's validation table. |
| Q109 | The owner added a map point to each property for a future overview map of all properties (S03-7, S03-29). No requirement covers that map. Should one be added? | **For the owner.** Recommendation: a new requirement, **MAP-14** (MAP-13 is taken: colours and legend), "An overview map shows all of the user's properties, each at its map point: a point inside its boundary, or one the user placed", released as **Next**. Finding the point from the physical address (geocoding) stays out: it needs an online service, against offline first, and rural addresses often geocode badly; it is a possible later extra, only if asked (section 3). Assumption until answered: the `map_point` column exists, Property details shows the point and lets the user place it (S03-29 AC19 to AC21), and nothing else shows it. PLN-1 and the data model gain the new property and owner fields at the next requirements re-export (O16). **Answered by the owner on 2026-11-30:** yes, in the MVP: a new requirement MAP-14, "Overview map of all properties, from each property's map point", built in the sprint after Sprint 3. **Applied the same day (O17):** MAP-14 is the first planned item in `sprint-04.md`, and section 3 points there. |

### New from O18 (2026-11-30)

From the owner's decision O18 (`docs/design/decisions.md`). The sequence is
shared with `sprint-02.md`.

| # | Question | Assumption |
| --- | --- | --- |
| Q110 | O18 names the removed-county case. Applying its general rule (a mismatch between related records is advice; blocks are for a value's own shape and range) left two cases where the analyst had to choose. (1) An account with no county on a property with no County and two or more additional counties: a required field (which NFR-15 keeps blocking) or a mismatch with the property's counties (which O18 makes advice)? (2) A write that names a row which has since been deleted (an owner or account id in the property form, a feature linked to an entry, photos or a document added to a deleted entry or feature): refuse it, or keep it? | **For the owner.** Assumption until answered: (1) both, split by whose data it is. A **new** row the user adds in this edit must have a county: "Choose a county" blocks, as a required field. A **stored** account with no county is advice ("This account has no county. …"), highlighted, and saves as it is, since the property's counties may have changed under it (S03-29 AC23, AC26, AC27). (2) Kept, never refused: a deleted owner or account named by the form is brought back with the form's values; a deleted feature is linked and shown with " (deleted)"; photos and documents are stored on a deleted entry or feature and come back with it (S03-7 AC5, S03-15 AC8, S03-18 AC11, S03-29 AC4 and AC24). A write that names another property's row is still refused, since it isn't a mismatch the user can see or fix. On one phone, before sync, (2) arises only through a mistake in the app. If the owner prefers, (1) can become advice for new rows too (they would save with no county), and (2) can go back to refusals; each is a small change to those criteria. **Answered by the owner on 2026-11-30:** (a) never block: a new account can also be saved without a county, and is highlighted with a warning until one is picked. (b) Keep links to deleted records and show them as "(deleted)"; writes into another property stay refused. Fix the two built spots (the plan-document link to a deleted document, and the wizard's Property step stopping silently on a field it doesn't show) in a small Sprint 3 story. **Applied the same day:** (a) section 1's account rows and S03-29 AC23, AC24, AC26 and the notes: a row with no county, new or stored, gets the caution advice and never blocks, and `accountCountyError` is removed; how repeats count among accounts with no county is Q111. (b) S03-7 AC5, S03-15 AC8, S03-18 AC11 and S03-29 AC4 and AC24 keep their wording, marked as confirmed. The two built spots are S03-31, built right after S03-26; it also makes a repository `update` check only the fields it changes, so a stored value that breaks a rule never traps a save of another field (S03-31 AC8, AC9). |
| Q111 | With Q110's answer, an account can have no county even on a property with counties (a new row left without one, or a stored one). S02-7's repeat rule now applies within one county (O17). How are accounts with no county compared? | **For the owner** (assumption set by the main session on 2026-11-30). Rows with no county count as one county of their own, whether or not the property has counties: two accounts with no county and the same number (ignoring case and spaces) are a repeat, which blocks in the form and in `setAccounts`, as within one county; an account with no county never repeats one in a county, so "R1" with no county and "R1" in Llano County both save. `setAccounts` still refuses only the account's own values: S02-7's number rules, a repeat within its county (or among the accounts with no county), and a FIPS code that isn't `48` and 3 digits. The cost: when the user later gives a no-county "R1" the county Llano, it then repeats Llano's "R1", and the form says so at that point. If the owner prefers, an account with no county could instead be compared with every account, since it may belong to any of the counties; that is a change to S03-29 AC23's rule and its tests, and section 1's repeat row. |

### New from S03-14 and S03-15 (developer, 2026-12-01)

| # | Question | Assumption |
| --- | --- | --- |
| Q112 | The owner approved `exif` (Q65) provided it is actively maintained when added. On pub.dev on 2026-12-01 its latest release, 3.3.0, is from **2023-10-09** (about 38 months; 3.2.0 and 3.2.1 were two weeks earlier), and it has **no verified publisher**. That fails the "no release in about 18 months" rule, so it wasn't added. Which EXIF reader should S03-15 use? | **For the owner.** Until answered, `ExifReader` is an interface with `NoExifReader`, which reads nothing: camera photos take the phone's GPS and the clock's time (S03-15 AC7), gallery photos have no date or location of their own (they show "Date taken unknown" and the entry's or feature's location, Q66, Q67), and a HEIC whose size `dart:ui` can't read gets no display copy. S03-15 AC14 waits. **Answered by the owner on 2026-12-01 (O21): use `native_exif`.** Built the same day: `NativeExifReader` in `core/platform/exif_reader.dart`, S03-15 AC14 done (see S03-15's AC14 follow-up). Alternatives found on pub.dev (none on CLAUDE.md's list, so each needs the owner's approval): (1) `exif_reader` 4.2.0, 2026-08-29, verified publisher mgenware.com, Dart ^3.4, pure Dart, "improved fork of exif" with the same tag model, so the adapter would barely change; small (11 likes, about 9,000 downloads a month); its `iso_base_media` dependency suggests HEIC support (not verified). (2) `native_exif` 0.8.0, 2026-05-08, verified publisher cloudacy.com, Flutter >=3.41, a plugin over Android's `ExifInterface`, which reads HEIC on the phone (about 54,000 downloads a month); its plugin channel is the package's, not the app's. (3) `image` 4.13.1, 2026-11-14, verified publisher taosengine.com, very widely used, reads JPEG EXIF but not HEIC, and is a large image library for a small need. (4) Accept `exif` 3.3.0 as it is: pure Dart, still Dart-3 compatible, 140/160 points. The developer's suggestion is (1), then (2). |
| Q113 | S03-15 AC16 and AC18 say saving the gallery copy asks for no permission on Android 10 or later. gal 3.0.1 (Q72's package) writes album files by path up to Android 10 (API 29), so on Android 10 it needs storage access too, and its setup asks for `maxSdkVersion="29"` and `requestLegacyExternalStorage`. | **For the analyst.** Built as gal requires: Android 7 to **10** get the storage prompt when the first camera photo is saved; 11 and later ask nothing. AC16's and AC18's "Android 10 or later" would read "Android 11 or later", and "7 to 9" would read "7 to 10". The alternative, saving without the album on Android 10 (no prompt, but not in "Wildlife Plan Tracker"), breaks AC15's album; a custom channel needs the owner. **Answered by the analyst on 2026-12-01 (QA agreed, observation 198: gal's `hasPermission` confirms Android 10 needs the prompt for an album):** as built. S03-15 AC16 and AC18 now read "Android 11 or later" and "7 to 10", and Q69's "no permission on Android 10 and later, and the storage permission on Android 7 to 9" reads the same way. On Android 7 to 10, Android grants reading shared storage with the write permission (observation 197); the app reads nothing there, and QA's device checklist item 60 records what Android Settings shows. |
| Q114 | S03-15 AC15 adds `_2`, `_3` "when the name is taken". The app can't see which names are already in the gallery without a read permission (the manifest removes them, S01-8), and gal picks its own unique name when one is taken. | **For the analyst.** The app adds `_2`, `_3` for names it has already used since it started (two camera photos in the same second). A name already in the gallery from earlier is made unique by gal on Android 7 to 10 (`WPT_20260314_1542071.jpg`, no separator) and by MediaStore on 11 and later (`WPT_20260314_154207 (1).jpg`). Since names follow the second a photo was taken, a clash needs two photos in the same second or a clock change. QA records what the phone does (S03-15 AC12, AC18). **Answered by the analyst on 2026-12-01 (QA agreed, observation 198: gal's source confirms its own suffix on 7 to 10):** as built. S03-15 AC15 now says so. |
| Q115 | Three cases S03-14's criteria don't settle. (1) AC1: a `ftyp` box with `mif1` and also `avif` (an AVIF image, which is a HEIF container). (2) AC9: photos over the limit together with photos skipped for another reason. (3) AC11: "its first point" for an area of several parts whose largest part's centroid falls outside it. | **For the analyst.** Built as: (1) AVIF (`avif` or `avis` brand, no HEIC brand) gives null, since the app's types are JPEG, PNG and HEIC; HEIF is a `mif1` or `msf1` brand with no HEIC brand. (2) One message: the other reasons' sentence from AC9's table, then the limit's sentence ("IMG_0001.gif wasn't added. Choose JPEG, PNG or HEIC photos. An entry can have up to 20 photos, so 1 wasn't added."). (3) The first point of the largest part, the part whose centroid was tried. **Answered by the analyst on 2026-12-01 (QA agreed with each, observation 190):** as built, all three: Android's cameras write JPEG or HEIC, and an AVIF from elsewhere gets AC9's clear "Choose JPEG, PNG or HEIC photos."; both sentences fit one snackbar; the largest part's own first point is on the part whose centroid was tried. S03-14 AC1, AC9 and AC11 now say so. |

### New from the analyst's second triage (2026-12-01)

| # | Question | Assumption |
| --- | --- | --- |
| Q116 | Q30's assumption (not yet confirmed by the owner) schedules reminders 90 days ahead and rebuilds them only when the app is opened (S03-5's notes; rescheduling in the background waits for workmanager, with sync). The developer and QA asked that the owner know this before v0.3.0 (QA observation 129, point 6). What the owner would notice on the phone: if the app isn't opened at all for about three months, window, report, chore and monthly reminders stop coming, with no warning, until the app is opened again; opening it, or tapping any of its notifications, schedules the next 90 days at once. With the monthly plan notification on (the default), tapping it once a month is enough to keep them coming. | **Answered by the owner on 2026-12-02 (O22): option (2).** v0.3.0 ships as built; Sprint 4 adds one last notification on the 90th day (`sprint-04.md`, carried-over item 13), until background rescheduling arrives with sync. The analyst's notes: The options: (1) as built; (2) as built, plus one last notification on the 90th day, "Open Wildlife Plan Tracker to keep your reminders coming", a small Sprint 4 story with no network and no new package; (3) rescheduling in the background without opening the app, which needs workmanager and is planned with sync. The analyst recommends (1) for v0.3.0 and (2) in Sprint 4, until (3) arrives with sync. A longer horizon only moves the date further out, and the 400-notification cap (S03-5 AC4) limits how far ahead a phone with many chores on several days a week can go, so the analyst doesn't recommend it. |

### New from building S03-11 and S03-12 (developer, 2026-12-01)

The sequence is shared with `sprint-02.md`. Each is built as its
assumption; changing it is a small change to the screen and its tests.

| # | Question | Assumption |
| --- | --- | --- |
| Q117 | S03-12 AC3 offers the boundary's acreage when total acres differ by "0.1 acre or more" and not "within 0.05 acre". Total acres can have two decimals, so a difference between 0.05 and 0.1 (1,262.47 against 1,262.4) is neither. Offer or not? | **Answered by the analyst on 2026-12-03:** as built (QA agreed, observation 210). Any difference of more than 0.05 acre gets the offer, since the two numbers then shown differ; S03-12 AC3's "0.1 acre or more" reads "more than 0.05 acre". The developer's notes: Offered: only a difference of 0.05 acre or less gets no dialog (`boundaryAcresTolerance`). The numbers then shown differ ("1,262.5" against "1,262.4"), so the offer makes sense. |
| Q118 | S03-12 AC6 says "Given the boundary is tapped". A boundary encloses the whole property, so if a tap anywhere inside it opened its sheet, every tap on blank imagery inside the property would. What counts as tapping it? | **Answered by the analyst on 2026-12-03:** as built (QA agreed, observation 210). Opening the sheet on any tap inside would open it on every tap on blank imagery, and "Edit property boundary" always reaches it. D03-160 made a double tap on the band zoom; device checklist item 110 checks the band on a phone. The developer's notes: A tap within 24 dp of its outline (a 48 dp band, NFR-5), where no feature takes the tap; a tap inside, away from the outline, does what a tap on the map does. "Edit property boundary" in the add sheet opens the same sheet, so it can always be reached. |
| Q119 | S03-11 AC1 reuses S03-9 AC2's warning beyond 100 ft for "Add my position". Its text ends "Long-press the map to place the point exactly, or save it here anyway.", which fits a single point. Keep it for drawing? | **Answered by the analyst on 2026-12-03, changed in Sprint 4:** a drawing wording (QA agreed, observation 210), since nothing is saved while drawing: "Your position is only accurate to about 160 ft. Tap the map or use "Add point" to place this point exactly, or keep it." ("point", not "corner", since a line has no corners.) v0.3.0 keeps S03-9 AC2's wording, whose advice still works. `sprint-04.md`, carried-over item 14. The developer's notes: Kept as written (AC1 asks for S03-9 AC2's warning). A long-press while drawing adds a point, as a tap does, so the advice still works. A drawing wording could be "Your position is only accurate to about 160 ft. Tap the map or use "Add point" to place this corner exactly, or keep it." |
| Q120 | S03-28 AC1 asks for USGS's published guidance on bulk or offline tile requests. From the developer's environment only `basemap.nationalmap.gov` answers; the proxy refuses `www.usgs.gov`, `apps.nationalmap.gov`, `nationalmap.gov` and `www.doi.gov`, so USGS's policies pages weren't read (S03-28's handoff lists them). | **Answered by the owner on 2026-12-02 (O23): ship S03-28 as built.** The main session confirmed the service's `exportTilesAllowed: true` and `maxExportTilesCount: 100000`; usgs.gov's policy pages refuse the cloud machine (a CloudFront 403), so the owner may read them later. The developer's notes: Assumption: what could be read (the service's description and item info) says nothing on bulk requests or rates, and the service enables ArcGIS's offline tile export (up to 100,000 tiles), so S03-28 is built with Q102's defaults. Before v0.3.0, someone with access reads `https://www.usgs.gov/information-policies-and-instructions` and `https://apps.nationalmap.gov/services/` (and the others listed). If they discourage bulk or offline requests, the owner decides (O14); the button can be removed with no data change. If they set a rate, the constants change. |
| Q121 | S03-13 AC5's "Show" "shows its activity and type again". With a year set, a new feature has no entries yet, so the year filter still hides it after "Show". Should "Show" also set "Any year"? | **Answered by the analyst on 2026-12-03, changed in Sprint 4:** yes, "Show" also sets "Any year" (QA agreed, observation 250): its purpose is to show the feature just added, which has no entries yet. v0.3.0 keeps it as built; the bar still counts the feature and its "Clear" shows it. `sprint-04.md`, carried-over item 15. The developer's notes: Built as written: "Show" changes only the activity (or "No activity") and the type, and keeps the year, so with a year set the feature stays hidden and the bar still counts it. Setting "Any year" too would be one line. |
| Q122 | S03-8 AC6 shows the card "Put your property on the map" whenever the camera has no target. With filters (S03-13), a property with features but no boundary has no target when the filters hide every feature, so the card invites the user to add what they already have. | **Answered by the analyst on 2026-12-03, changed in Sprint 4:** the card shows only when the property has no feature with a readable shape and no boundary (QA agreed, observation 251). When the filters hide every feature, the camera goes where it would with nothing hidden, and the bar's "Showing 0 of 12 features" with "Clear" (and the legend's "Nothing to show…") explain the empty map. v0.3.0 keeps it as built; the bar and "Clear" show above the card. `sprint-04.md`, carried-over item 16. The developer's notes: Built as S03-8 AC6 says: the card shows, with S03-13's bar "Showing 0 of 12 features" and its "Clear" above it, and the camera shows Texas. An alternative: show the card only when the property has no feature and no boundary at all, and otherwise leave the camera where it is. |
| Q130 | S03-19 AC3 records `location.askedForEntries` in `local_settings`, and the build adds `location.permissionAsked` (any prompt on this phone). Both describe the phone, like `reminders.permissionAsked`, which a restore clears (Q97). Should a restore clear them too? | **Answered on 2026-12-02 by QA round 13b's D03-191 (QA agreed): yes, a restore clears both.** `location.askedForEntries` and `location.permissionAsked` are now in `SettingKeys.clearedByRestore`, beside the reminders' two keys, so a restored phone's first new entry form asks once (S03-19 AC3, AC4). The two QA tests that pin the list (`restore_scheduled_at_round10b_qa_test.dart`, `backup_restore_qa_test.dart`) were updated with it, each with a comment naming D03-191. Android's own backup (O4) bringing the same records is observation 274, for the architect. *(Before: not cleared, since the list was pinned by those two tests.)* |
| Q131 | S03-19 AC6: an entry with a recorded position on a property whose stored boundary this version can't read (D16: listed, not drawn). Which line? | **Answered by the analyst on 2026-12-03, changed in Sprint 4:** "Logged at 30.75102, -98.67541" alone, with no status and no chip (QA agreed, observation 273). The map already lists the boundary as one this version can't read (D16), so asking the user to draw it is wrong. Only a newer version or another phone can store such a boundary, so no user meets it in v0.3.0. `sprint-04.md`, carried-over item 17. The developer's notes: Built as no boundary: "Logged at …. Draw the property boundary on the map to show whether entries were logged on site.", which is wrong when a boundary exists but can't be read. An alternative: "Logged at 30.75102, -98.67541" alone, with no status. |
| Q132 | D03-172's aside: two picks of the same photo, the second made while the first is still being prepared, both pass S03-14 AC9's repeat check, since a photo's hash is known only once it is prepared. | **Answered by the analyst on 2026-12-03:** as built (QA agreed, observation 277). The limit holds, a repeat needs the same photo picked twice within seconds, and a repeated photo loses nothing and can be deleted. The developer's notes: Not fixed. The limit holds (D03-172). Screening again when the second batch arrives would drop the repeat, with AC9's "is already on this entry" message; it is rare (a second pick within seconds, of the same photo). |
| Q160 | D03-193: Save's labels in the entry form's app bar now shrink to fit (at most 40% of the screen's width, one line). On a phone the longer labels then show at about 0.9x to 1.15x text size whatever the user's text size (measured with Roboto at 320, 360 and 411 dp; full size at 1.0x on 360 dp and wider). Is that enough for NFR-10 (200% text, Next), given the label shows for at most 5 s ("Finding your position…") or while photos are prepared ("Saving photos…")? | **Answered by the analyst on 2026-12-03:** as built, enough for v0.3.0 and the MVP. NFR-10's 200% text is Next; meanwhile nothing overflows, "Save" never shrinks, screen readers read the whole label, and the label shows only for seconds while the button is disabled. When NFR-10 is planned, its pass looks at this label again with the alternatives below. The developer's notes: Assumed enough: nothing overflows, the whole label reaches screen readers, and "Save" itself never shrinks. The alternatives QA named would need QA's tests, which find the label as text inside the Save button, to change: "Save" with a small progress indicator and the label as its tooltip and semantics, or the label in a line under the app bar. **QA's view (round 14c, observation 311):** enough for v0.3.0, but not for NFR-10. Nothing overflows at 320 to 411 dp with up to 2.0x text in both themes, the label is read in full, and it shows only briefly on a disabled button. But it is drawn at about 1x text whatever the user's size, and the title is cut shorter while it shows. When NFR-10 is taken up, QA prefers the progress indicator in "Save" with full-size text under the app bar. |

### New from building S03-29 batch 2 and S03-32 (developer, 2026-12-02)

Each is built as its assumption; changing it is a small change to the
screen and its tests.

| # | Question | Assumption |
| --- | --- | --- |
| Q140 | S03-29 AC20's "Place on map" shows "S03-8's map". Should it draw the property's features as the Map tab's filters (S03-13) show them, or all of them? | **Answered by the analyst on 2026-12-03:** as built (QA agreed, observation 296; QA's test shows a Map tab filter hiding everything changes nothing there). The developer's notes: All of them, with the boundary: the screen is for finding the property, and a filter set on the Map tab for other work shouldn't hide the landmarks the user steers by. The screen has no filter or legend controls. |
| Q141 | S03-29 AC21's "Accurate to about 650 ft" after "Use my current location". The point's accuracy isn't stored (`map_point` is a GeoJSON point), so how long does the warning show? | **Answered by the analyst on 2026-12-03:** as built (QA agreed, observation 296). The warning is advice about the fix just taken; a stored accuracy isn't worth a schema change for a point only the overview map (MAP-14) uses. Device checklist item 111 checks it on a phone. The developer's notes: While Property details stays open after the fix; once the user leaves and comes back, the row shows the point and "Placed on the map" with no warning. Keeping it would need a stored accuracy (a schema change). |
| Q142 | S03-32 AC6 lifts the Map tab's overlays over its messages. The feature and boundary sheets show theirs ("Entry saved" after logging from a feature, a failed boundary delete) through the app's messenger, as built in S03-10 and S03-12, so those don't lift the overlays and can cover "Add" for their 4 seconds once the sheet closes. | **Answered by the analyst on 2026-12-03, changed in Sprint 4:** yes, the sheets' messages go through the Map tab's messenger too, so they lift the overlays as S03-32 AC6's do (QA, observation 293), and the drawing and editing bars are checked the same way (observation 214). v0.3.0 keeps it as built: a message can cover "Add" for at most 4 seconds, and nothing is lost. `sprint-04.md`, carried-over item 18. The developer's notes: Left as built: AC6 names S03-9 AC3's messages and "Feeder 4 added", which now show in the Map tab's own Scaffold. Routing the sheets' messages there too is a small change if wanted. |

### New from fixing D03-180 (developer, 2026-12-02)

| # | Question | Assumption |
| --- | --- | --- |
| Q150 | S03-28 AC3 says a failed tile "is skipped and counted, and the rest go on". After D03-180's fix, a tile the store can't write (a full disk) is a failed tile, so on a full phone a save downloads every remaining tile and fails each one, and ends "Imagery saved, except 1,650 tiles that couldn't be loaded. Try again later.": the tiles were loaded, but couldn't be stored, and "Try again later" won't help until there is room. Should a save stop at the first tile it can't write, with a message about storage? | **Answered by the analyst on 2026-12-03, changed in Sprint 4:** yes. When a tile can't be written, the save stops before its next request and says "Saving stopped: imagery couldn't be stored on this phone. Free some space and try again." For QA's observation 255, after 20 failed requests in a row (a named constant) it stops and says "Saving stopped: the connection was lost. Try again later." In both cases what was stored stays, and saving again fetches only what is missing (AC3). The store tells a write failure from a request failure. Not needed before v0.3.0: since D03-180's fix nothing unstored is counted, the end message says tiles are missing, "Stop" ends it, and nothing is lost; the cost is downloads wasted on a full phone, which the dialog's Wi-Fi advice limits. `sprint-04.md`, carried-over item 19. QA's view comes with round 14b. The developer's notes: Built as AC3 says: no early stop, and AC4's message. A proposal: when a tile can't be written, stop the save before its next request and say "Saving stopped: this phone is out of storage. Free some space and try again." (what was stored stays, and saving again fetches only what is missing, as AC3 says). The store would need to tell a write failure from a request failure (today both are null from `fetchAndStore`). |

### New from S03-33 (developer, 2026-12-03)

| # | Question | Assumption |
| --- | --- | --- |
| Q170 | S03-33 AC1 counts a camera photo still being prepared as not saved, so the discard dialog can say "1 photo you took isn't saved in the phone's gallery, so Discard deletes it." for a photo whose gallery copy is then saved while Discard waits for it to be prepared (D03-173); the gallery copy stays. The dialog's text is worked out when it opens and doesn't change while it shows. Is this cautious wording acceptable, or should Discard (or the dialog) wait for the copy's result first? | As AC1 says: acceptable. The sentence errs on the safe side (it never claims a copy that doesn't exist), a photo is prepared within seconds, and waiting would delay the dialog. |

### Observations triaged by the analyst (2026-12-03)

QA's observations from rounds 13a, 13b and 14a (`docs/qa/sprint-03-report.md`)
with no decision yet, and earlier ones the handoffs still left "for the
analyst". Observations 231 and 275 (backups and files of a type this version
doesn't know) are the architect's and aren't triaged here. "Item" means
`sprint-04.md`, "Carried over from Sprint 3".

| Observation | Decision | Where it went |
| --- | --- | --- |
| 250 | Sprint 4: "Show" also sets "Any year" (Q121) | Item 15 |
| 251 | Sprint 4: the card only for a property with nothing on the map (Q122) | Item 16 |
| 252 | No action: acceptable, as QA judged; one tap closes the legend | Device checklist item 90 |
| 253 | Agreed with the developers' choices. About's "Map imagery you view is kept" reads "view or save" | Item 21 |
| 254 | Sprint 4: the sheet of a feature the filters hide says so, with "Show" | Item 20 |
| 255 | Sprint 4, with Q150: stop after 20 failed requests in a row, and show that "Stop" was taken | Item 19 |
| 256 | Sprint 4, housekeeping: the test's label names Q121 | Item 28 |
| 270 | No action: one fix per new form and never a stream, as NFR-8 asks; geolocator can't cancel a request, and a shorter limit than 30 s would lose fixes from a cold GPS. Revisit only if item 101 shows the indicator staying on | Device checklist item 101 |
| 271 | Sprint 4: photos still being prepared count per feature, whichever sheet started them | Item 22 |
| 272 | Sprint 4, with 235: say why Back waits while Save runs | Item 23 |
| 273 | Sprint 4: the line for an unreadable boundary (Q131) | Item 17 |
| 274 | Sprint 4, after the architect chooses how: Android's own backup brings the "already asked" records | Item 24 |
| 276 | Sprint 4, housekeeping: the location provider moves to `core/data` | Item 28 |
| 277 | No action: Q132 answered as built | — |
| 278 | No action: QA agrees with the developer's choices | — |
| 290 | No action for the analyst: fixed in a test. For the main session: run `flutter analyze` after each merge | — |
| 291 | Sprint 4: the "Go to my location" dot lets taps through | Item 25 |
| 292 | No action now: harmless. For the screen-reader pass when NFR-10 (Next) is planned | — |
| 293 | Sprint 4: the sheets' messages through the Map tab's messenger (Q142) | Item 18 |
| 294 | Sprint 4: a preset keeps days chosen under either "Repeats" kind | Item 26 |
| 295 | No action: wording only. S03-32 AC1's flag means "no reminder because the practice isn't in today's plan"; it rightly ignores the window and the chore's own day, as AC1's definition says | — |
| 296 | No action: Q140 and Q141 answered as built | — |
| 297 | No action: QA agrees with the developer's choices | — |
| 100 (round 7) | No action now: only another writer can store such a value. Trim tabs and line breaks in those CHECKs when a later schema change rebuilds the tables | — |
| 105 (round 7) | "Ready for v1.0": the start-up gate's story lists both cases (an entry date in another format, a document naming a missing entry) | Section 3.1, item 2, when its story is written |
| 108 (round 7) | No action: the hashes come at the next start | — |
| 109 (round 7) | No action: settled by S03-10 AC1 (changed on 2026-11-30) and S03-10's handling of unknown values (observation 143) | — |
| 211, 212 (round 12a) | No action: a drop on the same 6-decimal position, and a rectangle across 180°, which no Texas property meets | — |
| 213, 217 (round 12a) | Sprint 4: the full shape check once when a drag ends, and the form's size worked out once | Item 27 |
| 214 (round 12a) | Sprint 4, with Q142: messages over the drawing and editing bars | Item 18 |
| 215 (round 12a) | Sprint 4: "Edit shape" asks before Cancel or Back drops moves, under item 3's one rule for forms | Item 3 |
| 216 (round 12a), 236 (round 12b) | Sprint 4: failed writes that show nothing, with item 7 | Item 7 |
| 218, 219 (round 12a) | No action: QA accepted both (219 is device checklist item 68) | — |
| 220 (round 12a) | No action: QA agrees, except choice 7 (observation 215) | — |
| 221 (round 12a), 237, 238 (round 12b) | Sprint 4, housekeeping | Item 28 |
| 232 (round 12b) | No action unless device checklist item 81 shows it; then a Sprint 4 item | — |
| 233 (round 12b) | Fixed before v0.3.0 (the main session's decision): the discard dialog says a camera photo is in the gallery when its copy failed, just before deleting the only copy | S03-33 |
| 234 (round 12b) | No action: nothing is lost; item 84 records the names | — |
| 235 (round 12b) | Sprint 4, with 272: what is typed while Save waits is lost without a word | Item 23 |
| 239 (round 12b) | No action in code: agreed. S03-18 AC11's text follows `watchPropertyDocuments` at its next change | — |

## 5. For the next requirements re-export

Added on 2026-11-30. What `docs/requirements.md` needs from O16, O17 and O18
(`docs/design/decisions.md`); the main session updates the doc from this
list. The wording is a suggestion.

1. **PLN-1, the property's new fields (O16).** Today: "A property stores its
   name, county, appraisal district, total acres, acres under wildlife
   valuation, ecoregion, appraisal account numbers (one or more), owners and
   an optional boundary." Add: additional counties (a tract crossing county
   lines; the county above is the majority county); an optional physical
   address (street, city, state, ZIP), never looked up online; the location
   (free text: distance and direction from the nearest town, road numbers; a
   911 or gate address can go there); the legal description; high fence
   (Yes, No or Partial, with a note); an optional map point (from the
   boundary when there is one, otherwise placed on the map or taken from the
   phone's position). Owners each have a name, a mailing address (street or
   PO box, city, state, ZIP) and a phone. Release MVP, unchanged.
2. **Account numbers per county (O17).** In PLN-1, "appraisal account numbers
   (one or more)" becomes "appraisal account numbers (one or more), each
   naming its county: the majority county or one of the additional
   counties". CAD-2 (or a note under it) says the annual report requirement,
   its due date and its reminders (SCH-7) belong to the majority county's
   appraisal district for now (O17).
3. **MAP-14, new, MVP (O17).** In "Satellite map and pins", after MAP-13:
   "An overview map shows all of the user's properties, each at its map
   point (a point inside its boundary, or one the user placed)." Release
   MVP. The address is never geocoded (offline first; PLN-1 above).
4. **The data model's Property and Owner.**
   - Property: name, county (majority), additional counties, appraisal
     district, total acres, wildlife acres, ecoregion, physical address,
     location, legal description, high fence and its note, boundary, map
     point, report required, report due date. "Account numbers" moves to its
     own entity (below).
   - New, Owner: name, mailing address (street, city, state, ZIP), phone,
     order. Belongs to Property.
   - New, AppraisalAccount: account number, county. Belongs to Property.
   - Optionally, a note that the property row keeps the owners' names and
     the account numbers as lists worked out from those rows (S03-7, D7).
5. **NFR-15, mismatches between related records (O18, added on
   2026-11-30).** After its list of blocking validations, add: "A mismatch
   between related records, such as an appraisal account whose county is no
   longer one of the property's counties, or a map feature whose practice is
   no longer in the plan under its activity, is advice that highlights the
   mismatch where the record shows. It never blocks a save, since the
   mismatch may come from the app's own mistakes." Release MVP, unchanged.
   (Added on 2026-11-30 from the owner's answer to Q110.) Also: "A link to a
   record that has since been deleted is kept and shown with '(deleted)'. A
   value already stored never blocks a save of another field: a save checks
   only the values it changes." And in PLN-1's account numbers (item 2): "an
   account's county may be left empty; it is then highlighted until one is
   picked."

- **O20 (2026-12-01):** USR-4 and the roles table allow several Owners per
  property (co-owners), always at least one; the data model's Member notes
  that the app's Owner role is separate from the Drive folder's technical
  owner, whose ownership a co-owner can accept.
