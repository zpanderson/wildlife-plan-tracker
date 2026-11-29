# Sprint 03 backlog: Reminders, the satellite map and photos

Written by the analyst on 2026-11-29 from `docs/requirements.md`, `CLAUDE.md`
and `docs/backlog/sprint-02.md`. **Provisional:** Sprint 3 isn't planned yet,
and more stories may be added when it is. Updated the same day: the owner
decided that photos on log entries come in this sprint, with the map. They are
S03-14 to S03-18, and the tables they need are folded into S03-7's schema.
Updated again after the owner's decisions on LOG-14, PHO-10 and RPT-11, which
add S03-19 and S03-20.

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
  phone" (S03-15 AC11) and "Documents" (S03-18 AC9). S03-1 is copied verbatim
  from Sprint 2, so those stories state the additions;
- S03-10 AC1 and AC6: the feature sheet gets a "Photos" section, and the
  delete dialog a line for the feature's photos (S03-17);
- S02-7's validation table gets the rows in section 1 below (NFR-14).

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
needs a connection (NFR-2).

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

The photo stories (S03-14 to S03-18) follow the map stories, in build order.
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
| Area (MAP-6) | Acres with one decimal and the number format: "264.6 acres", "1,262.4 acres", "0.3 acres". Under 0.05 acres: "<0.1 acres". |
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

Feature types (MAP-2, and the owner's additions of 2026-11-29). "Suggested
activity" presets the form's Activity, which the user can change (Q52).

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
| Feature form | Activity | Required (Q52) | "Choose an activity" |
| Feature form | Practice | Optional; one of the current version's practices under the chosen activity | "Choose a practice under <activity label>, or none." |
| Feature form | Notes | At most 2,000 characters | "Use 2,000 characters or fewer" |
| Drawing | Line | At least 2 points | "A line needs at least 2 points." |
| Drawing | Area, boundary | At least 3 points | "An area needs at least 3 points." |
| Drawing | Area, boundary | Not all in a line (at least 1 m²) | "An area's points can't all be in a line." |
| Drawing | Area, boundary | Edges don't cross or touch | "The area's edges cross. Move a point so they don't." |
| Drawing | Rectangle | Two opposite corners | "Tap two opposite corners of the rectangle." |
| Drawing | Circle | Edge point at least 1 m from the centre | "Tap a point on the circle's edge, away from its centre." |
| Point at my location | Accuracy | Worse than 100 ft: a warning, never a block | S03-9 AC2 |
| Caption dialog | Caption | Optional; at most 200 characters (Q61) | "Use 200 characters or fewer" |
| Adding photos | Type, size, repeats, count | JPEG, PNG or HEIC by content; at most 50 MB each; not already on the entry or feature; at most 20 there (Q61) | S03-14 AC9 |
| Receipts and documents | Type, size, count | S02-10 AC1's types; at most 50 MB each; at most 10 on an entry and 100 on a property (Q61) | S03-18 AC4 and AC10 |

## 2. Stories

Reminders and the annual report, moved from Sprint 2 (S03-1 to S03-5).

### S03-1 Annual report fields and Property details screen

Status: Todo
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

---

### S03-2 Window and report reminder rules (domain)

Status: Todo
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
     covering all 12 months is treated as the calendar year (Q18). [unit]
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
    With the district name "Llano Central Appraisal District" stored, the body
    ends "to Llano Central Appraisal District". A due date of Feb 29 gives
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

---

### S03-3 Monthly plan notification and chore reminder rules (domain)

Status: Todo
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
  only the current user's reminders (SCH-8).
- Files: `core/domain/reminders/chore_reminders.dart`, `monthly_plan.dart` and
  `plan_reminders.dart`.

---

### S03-4 Reminder settings and repeating chores screens

Status: Todo
Moved from: S02-22 (Q46)
Traces: SCH-4 (user chooses which reminders), SCH-5 (adjustable day and time; keep only this one), SCH-6, SCH-7 (report reminder switch), SCH-8 (set per phone)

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
   A footer reads "Reminders are set on this phone and work without signal.
   Everyone who uses the app sets their own." [widget]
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
   practice preselects Monthly and day 1. [widget]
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
    (S03-3 AC4). [widget]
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
- Files: `features/settings/reminders_screen.dart`,
  `features/schedule/chores_screen.dart` and `chore_editor.dart`, and
  `core/domain/reminders/reminder_settings.dart` (the model and defaults; the
  load and save live in `core/data/`).

---

### S03-5 Scheduling reminders on the phone

Status: Todo
Moved from: S02-23 (Q46)
Traces: SCH-8, SCH-4, SCH-5 (tapping opens that month's agenda), SCH-6, SCH-7, NFR-2, NFR-4 (reminders come back after a restart)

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
   that notification's id is cancelled and nothing else changes. A third
   `run()` with no changes makes no scheduler calls. [unit]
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
   `/home?propertyId=B` makes B the current property and shows Home. [widget,
   with a fake scheduler]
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

---

The satellite map (S03-6 to S03-13), requested by the owner on 2026-11-29. The
rules come first, then the schema, the map screen, and the ways to add, use and
filter features.

### S03-6 Map features, geometry and filters (domain)

Status: Todo
Traces: MAP-2 (feature types), MAP-3 (lines and areas by tapping points), MAP-4 (name, notes, linked practice), MAP-6 (computed acreage), MAP-9 (filters by type and year; moved to MVP by the owner, Q53), LOG-14 (the "Logged on site" rule, AC14 and AC15); the owner's requests of 2026-11-29 (an activity on each feature, rectangle and circle tools, filtering by activity; Q50 to Q53)

Pure Dart in `core/domain/map/`, with no Flutter or map-package imports, so the
rules are unit-tested and don't depend on the provider (Q49).

**Acceptance criteria**

Coordinates and GeoJSON

1. Given `GeoPoint(lat, lng)`, then latitudes from −90 to 90 and longitudes from
   −180 to 180 are valid, ends included. A latitude of 90.000001, a longitude of
   −180.000001, NaN and infinity throw an `ArgumentError`.
   `formatCoordinates(GeoPoint(30.751024, -98.675413))` gives "30.75102,
   -98.67541". [unit]
2. Given `toGeoJson` and `geometryFromGeoJson`, then:
   - a point is written `{"type":"Point","coordinates":[-98.675413,30.751024]}`,
     longitude first as GeoJSON requires, with at most 6 decimal places, and
     reads back as latitude 30.751024 and longitude −98.675413;
   - a point written latitude first, `[30.751024, -98.675413]`, gives a
     `FormatException`, since −98.675413 isn't a valid latitude;
   - a line is a `LineString`. An area is a `Polygon` with one ring, closed (its
     first position repeated at the end) and written counter-clockwise;
   - reading accepts either winding and drops the closing position;
   - an unknown type, a polygon with holes (more than one ring), missing
     coordinates or a non-number gives a `FormatException`. [unit]

Lines and areas

3. Given `validateLine(points)`, then repeated consecutive points are dropped
   first, and fewer than 2 points left gives "A line needs at least 2 points." A
   line may cross itself, since a spotlight route can. [unit]
4. Given `validateArea(points)`, then repeated consecutive points are dropped,
   and a last point equal to the first is dropped. Then:
   - fewer than 3 points gives "An area needs at least 3 points.";
   - points in a line, or an area under 1 square metre, gives "An area's points
     can't all be in a line.";
   - edges that cross or touch, other than neighbouring edges at their shared
     point, give "The area's edges cross. Move a point so they don't." Examples:
     the bow-tie (30.00, −98.00), (30.01, −97.99), (30.01, −98.00), (30.00,
     −97.99), and a point lying on an edge that isn't its neighbour;
   - a square, a triangle and an L-shaped (concave) area are valid. [unit]
5. Given `areaAcres(points)`, then:
   - the rectangle (30.00, −98.00), (30.00, −97.99), (30.01, −97.99), (30.01,
     −98.00) is 264.6 acres, within 0.1%;
   - the triangle (30.00, −98.00), (30.00, −97.99), (30.01, −98.00) is half of
     that, within 0.1%;
   - clockwise and counter-clockwise orders give the same positive value.
   One acre is 4,046.8564224 m², on a sphere of radius 6,371,009 m. [unit]
6. Given `rectangleFromCorners(a, b)`, then it returns 4 points: a, (a's
   latitude, b's longitude), b, (b's latitude, a's longitude). The sides run
   north–south and east–west. Two corners with the same latitude or the same
   longitude give "Tap two opposite corners of the rectangle." [unit]
7. Given `circleToPolygon(centre, edgePoint)`, then the radius is the
   great-circle distance from the centre to the edge point, and the result has
   64 points, the first due north of the centre, each within 0.5 m of the radius
   from it. A radius of 100 m gives 7.75 acres, within 0.1% (a 64-sided polygon
   is 0.16% smaller than the circle). A radius under 1 m gives "Tap a point on
   the circle's edge, away from its centre." [unit]

Features

8. Given `MapFeatureType`, then it has the 16 types in the shared table, each
   with its kind, label, default name and suggested activity. `validateFeature`
   throws an `ArgumentError` when a type's kind doesn't match its geometry, e.g.
   a feeder with a polygon. [unit]
9. Given `defaultFeatureName(type, existingNames)`, then:
   - with no features, a feeder gets "Feeder 1";
   - with "Feeder 1" and "feeder 3", it gets "Feeder 4";
   - "Feeder 2b" and "Old feeder 7" don't count;
   - each type counts only its own default name, so "Stand 2" doesn't change
     "Camera 1". [unit]
10. Given `validateFeatureFields`, then it returns the section 1 messages for
    Type, Name, Activity, Practice and Notes, at these boundaries: names of 100
    and 101 characters (counted as in S02-7 AC2), notes of 2,000 and 2,001, no
    activity, and a practice under another activity. [unit]

Filters and camera

11. Given `visibleFeatures(features, filter, entryYearsByFeature)`, then:
    - a feature whose activity or type the filter hides isn't visible;
    - with a year set, only features linked to at least one entry (not deleted)
      whose start date is in that year are visible;
    - with nothing hidden and no year, every feature is visible.
    The property boundary isn't a feature and is never filtered. [unit]
12. Given `MapFilter.toJson` and `fromJson`, then a filter round-trips. Unknown
    activity or type names are ignored, and a year that isn't 4 digits gives
    "any year". Invalid JSON gives the default filter (nothing hidden, any year)
    and never throws. [unit]
13. Given `cameraTarget(boundary, visibleFeatures)`, then it returns the
    boundary's bounds when there is a boundary, otherwise the bounds of the
    visible features, otherwise null. One point gives bounds of zero size, which
    S03-8 shows at a fixed zoom. [unit]

Points inside the boundary (LOG-14, added for S03-14 and S03-19)

14. Given `containsPoint(area, point)`, then:
    - for AC5's rectangle, (30.005, −97.995) is inside and (30.02, −97.995) is
      outside, and a point on an edge or at a corner counts as inside;
    - for the U-shaped area (30.000, −98.000), (30.000, −97.990), (30.010,
      −97.990), (30.010, −97.993), (30.003, −97.993), (30.003, −97.997),
      (30.010, −97.997), (30.010, −98.000), the point (30.006, −97.995) in its
      notch is outside and (30.006, −97.999) in its west arm is inside;
    - its centroid, about (30.0044, −97.9950), is outside (S03-14 AC11). [unit]
15. Given `loggedSiteStatus(position, accuracyMetres, boundary)`, then it
    gives:
    - `notRecorded` with no position;
    - `noBoundary` with a position and no boundary;
    - `onSite` when the position is inside the boundary (AC14) and accurate to
      30.48 m (100 ft) or better;
    - `tooRough` when it is inside but less accurate, or has no accuracy;
    - `outside` when it is outside, whatever its accuracy.
    With AC5's rectangle, (30.005, −97.995) gives `onSite` at 10 m and 30.48 m
    and `tooRough` at 30.49 m, and (30.02, −97.995) gives `outside` at 5 m
    (Q75). [unit]

**Notes for the developer**

- Files: `core/domain/map/geo_point.dart`, `geojson.dart`, `geometry.dart`
  (validation, area, rectangle, circle and `containsPoint`), `map_feature.dart`
  (`MapFeatureType`, `MapFeatureInfo`, default names, field checks),
  `map_filter.dart`, `logged_site.dart` (AC15) and `activity_colors.dart`
  (S03-8).
- `containsPoint` uses the local plane below (ray casting), with points within
  10 cm of an edge counted as on it.
- Area: the spherical polygon area formula used by common GIS libraries, or a
  local plane projection around the first point. At property scale they agree
  well within 0.1%. The crossing check can use the local plane (x = Δlongitude ×
  cos(latitude₀), y = Δlatitude). Circle distances use the haversine formula on
  the same sphere.
- Two points are equal when they match after rounding to 6 decimal places, the
  precision stored (about 10 cm).
- Features don't cross the 180° meridian or reach the poles (Texas), so the
  checks needn't handle that.

---

### S03-7 Schema v3: map features, entry locations, the property boundary and photos

Status: Todo
Traces: MAP-2, MAP-4, MAP-5 (an entry points to a feature), MAP-6 and PLN-1 (the boundary), MAP-9 (filters remembered per property), NFR-4; PHO-1 to PHO-4, PHO-6 and PHO-10 (the `photos` table, with the queued-for-upload state and each photo's origin), LOG-2 and PHO-5 (documents on an entry: `documents.log_entry_id` becomes a foreign key), LOG-14 (where each entry was logged)

Plumbing story. One migration moves the database from version 2 to 3. It also
carries the tables the photo stories need (S03-14 to S03-18), so the schema
changes once this sprint. Their repositories come with those stories.

**Acceptance criteria**

1. Given a new in-memory database, then `schemaVersion` is 3 and:
   - a table `map_features` exists with the common columns plus `property_id`,
     `type`, `geometry`, `name`, `notes`, `activity` and `practice_key`;
   - `log_entries` has `map_feature_id`, `logged_latitude`, `logged_longitude`
     and `logged_accuracy_m`;
   - `properties` has `boundary`;
   - a table `photos` exists with the common columns plus the columns in the
     notes;
   - `documents.log_entry_id` is a foreign key to `log_entries`, and
     `documents` has `gallery_copy`. [unit]
2. Given a version 2 database built from the committed v2 schema dump, holding
   a property, an active plan with two plan files, entries, a reminder and
   settings, when version 3 code opens it, then every row and value is
   unchanged (the rebuilt `documents` table included), the new columns are
   null, `photos` is empty, and drift's schema verifier finds the migrated
   schema equal to a new version 3 schema. [unit]
3. Given a `map_features` row with a `type` outside the 16, an `activity`
   outside the 7, an empty or spaces-only `name`, or a `geometry` that isn't
   JSON, then writing it fails. [unit]
4. Given `MapFeatureRepository`, then:
   - `add`, `update` and `softDelete` stamp the common columns;
   - `add` and `update` throw an `ArgumentError` before writing when the
     geometry can't be read (S03-6 AC2), its kind doesn't match the type (S03-6
     AC8), or a line or area fails S03-6 AC3 or AC4;
   - `watchForProperty(propertyId)` returns the property's features that
     aren't deleted, oldest `createdAt` first;
   - `getFeature(id)` also returns a deleted feature, with its `deletedAt`, so
     an entry can still name it (S03-10). [unit]
5. Given an entry, when `LogEntryRepository.update` changes `mapFeatureId`, then
   a `changes` row records `map_feature_id` (S02-5 AC5). Changing it to a
   feature of another property, or to a deleted feature, throws an
   `ArgumentError`. An entry that already points to a feature deleted since can
   still have its other fields updated. [unit]
6. Given `PropertyRepository.setBoundary(propertyId, points)`, then the boundary
   is stored as a GeoJSON `Polygon` and reads back as the same points, and
   `updatedAt` is stamped. An invalid area (S03-6 AC4) throws an
   `ArgumentError`. `clearBoundary` sets it to null. [unit]
7. Given `MapFilterStore`, then a filter saved for a property reads back for
   that property only, and a missing or invalid value gives the default filter.
   [unit]
8. Given `watchEntryYearsByFeature(propertyId)`, then it returns, for each
   feature, the years of the entries linked to it that aren't deleted (by start
   date). It updates when an entry is added, its date or feature changes, or it
   is deleted. [unit]
9. Given a `photos` row, then writing it fails when:
   - both or neither of `log_entry_id` and `map_feature_id` are set;
   - `position` is 0, `orientation` is 0 or 9, or `size_bytes` is 0;
   - `mime_type` is `image/gif`, `origin` is `scanner` or `upload_state` is
     `sent`;
   - only one of `latitude` and `longitude` is set, or the latitude is 90.5 or
     the longitude −180.5;
   - `location_source` is set without coordinates or left out with them, or
     `location_accuracy_m` is set when the source is `exif`;
   - only one of `taken_at` and `taken_at_source` is set, or only one of
     `display_path` and `display_size_bytes`;
   - `content_hash` isn't 64 characters;
   - `origin` is missing, `origin` is `camera` with no `gallery_copy` or
     `gallery` with one, or `gallery_copy` is `maybe`.
   A row written without `upload_state` gets `queued`. A `documents` row whose
   `log_entry_id` names no entry, or whose `gallery_copy` is `maybe`, fails.
   [unit]
10. Given a `log_entries` row, then writing it fails when only one of
    `logged_latitude` and `logged_longitude` is set, the latitude is 90.5 or the
    longitude −180.5, or `logged_accuracy_m` is negative or set without
    coordinates. An entry with all three null, or all three set, passes. [unit]

**Notes for the developer**

- Use S02-5's `make-migrations` workflow: dump, change the tables, set
  `schemaVersion` to 3, dump again, and implement `stepByStep(from2To3: ...)`.
  Commit the dumps and generated files.
- `map_features` columns:
  - `property_id` TEXT NOT NULL, FK to `properties`;
  - `type` TEXT NOT NULL, CHECK IN the 16 enum names;
  - `geometry` TEXT NOT NULL, GeoJSON. Add a `json_valid(geometry)` CHECK if
    the SQLite builds on the host and on Android both have JSON support;
    otherwise rely on the repository and say so in the handoff;
  - `name` TEXT NOT NULL, CHECK `length(trim(name)) > 0`;
  - `notes` TEXT, nullable;
  - `activity` TEXT NOT NULL, CHECK IN the 7 activities (Q52);
  - `practice_key` TEXT, nullable (Q54);
  - an index on `property_id`.
- `log_entries.map_feature_id`: TEXT, nullable, FK to `map_features`.
  `properties.boundary`: TEXT, nullable, a GeoJSON `Polygon`.
- `log_entries.logged_latitude`, `logged_longitude` and `logged_accuracy_m`
  (REAL, nullable): the phone's position when the entry was first saved
  (S03-19, LOG-14). They are set all together or not at all, with the same
  range CHECKs as `photos`, and an accuracy of 0 or more. When the entry was
  logged is its `created_at` (Q74), so no column is added for it. Migrated
  entries have none.
- Feature edits aren't written to `changes`, which covers entries (LOG-9). The
  common columns record who and when.
- Deleting a feature leaves its entries' `map_feature_id` as it is (Q57).
- `MapFilterStore` keeps filters in `local_settings` under
  `map.filters.<propertyId>`. They are device-local and never synced, so each
  person's phone keeps its own view.
- `photos` columns (S03-14 to S03-17), after the common ones:
  - `property_id` TEXT NOT NULL, FK to `properties`;
  - `log_entry_id` (FK to `log_entries`) and `map_feature_id` (FK to
    `map_features`), TEXT, nullable, with a CHECK that exactly one is set.
    Census surveys and harvest records add their own columns when they come
    (out of scope);
  - `position` INTEGER NOT NULL, CHECK ≥ 1: the photo's place among its entry's
    or feature's photos. No UNIQUE, as in `plan_documents`; the repository
    keeps 1 to n;
  - `origin` TEXT NOT NULL, CHECK IN (`camera`, `gallery`): whether the photo
    was taken with the app's camera or imported from the gallery (PHO-10). It
    is set once, when the photo is added, and never changes;
  - `file_name` TEXT NOT NULL: the name the picker gave;
  - `mime_type` TEXT NOT NULL, CHECK IN (`image/jpeg`, `image/png`,
    `image/heic`, `image/heif`);
  - `original_path` TEXT NOT NULL and `size_bytes` INTEGER NOT NULL, CHECK > 0:
    the original, unmodified (PHO-3);
  - `width` and `height` INTEGER, nullable: the original's pixels as stored,
    before orientation;
  - `orientation` INTEGER NOT NULL DEFAULT 1, CHECK BETWEEN 1 AND 8 (EXIF);
  - `display_path` TEXT and `display_size_bytes` INTEGER, nullable, both or
    neither: the 2,048-px copy (null when it couldn't be made, Q62);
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
  - `upload_state` TEXT NOT NULL DEFAULT `'queued'`, CHECK IN (`queued`,
    `uploaded`), and `drive_file_id` TEXT, nullable. Only `queued` is used this
    sprint (PHO-6); the sync sprint may add states;
  - `gallery_copy` TEXT, CHECK IN (`saved`, `failed`): whether a camera photo
    was also saved to the phone's gallery (S03-15 AC15, Q69). It is set for
    every `camera` photo and null for every `gallery` one;
  - indexes on (`log_entry_id`, `position`), (`map_feature_id`, `position`)
    and `property_id`.
- A photo stores a location only when it has its own: from EXIF, or the phone's
  GPS when taken in the app. The fallback to the entry's or feature's location
  is worked out when shown (S03-14 AC11, Q67), so it follows the feature.
- `documents.log_entry_id` becomes a foreign key to `log_entries` (S03-18).
  Sprint 1 left it plain because of a cycle through
  `plan_versions.source_document_id`, which S02-5 dropped. Rebuild the table
  with `TableMigration`; its rows don't change. The rebuild also adds
  `gallery_copy` (TEXT, nullable, CHECK IN `saved`, `failed`), set only for a
  receipt photo taken with the app's camera (S03-18 AC2, Q73).
- Photo and document edits aren't written to `changes`, like feature edits
  (Q71). The common columns record who and when.

---

### S03-8 Map tab: a satellite view of the current property

Status: Todo
Traces: MAP-1 (satellite map with labels showing the boundary and features), MAP-10 (recently viewed imagery stays cached), NFR-2 (only uncached imagery needs a connection), NFR-5; Q49 (provider), Q51 (colours), Q56 (where the map lives)

As a landowner, I want a satellite view of my property with what I've marked
on it, so that I can see where the work happens.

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
   long-presses, taps on a feature and drags through it too. Screen tests use
   `FakeMapSurface`, which records the scene and lets a test send gestures at
   coordinates. No map-package type appears outside `features/map/surface/`.
   [widget, plus a manual check of the imports]
4. Given `buildMapScene(features, boundary, filter, selection)` (pure Dart),
   then:
   - an area is a polygon with a 3 dp outline in its activity's colour and a
     30% fill of it;
   - a line is 4 dp wide, in its activity's colour;
   - a point is a marker with its type's icon in black on a disc of its
     activity's colour;
   - the boundary is a white dashed outline with no fill, under everything else;
   - features the filter hides (S03-6 AC11) aren't in the scene;
   - the selected feature comes last, with a wider outline.
   [unit]
5. Given `activityColor(activity)`, then it returns the shared table's colour
   for each of the 7 activities, the 7 are distinct, and black has at least
   4.5:1 contrast on each. Each of the 16 types has its own icon. [unit]
6. Given the tab opens, or the current property changes, then the camera fits
   S03-6 AC13's target with 48 dp of padding. One point is shown at zoom 17.
   With no target, the map shows Texas (centre 31.0, −99.9, zoom 6) and a card
   "Put your property on the map" saying "Draw your boundary or add a point, and
   the map will show it here." (S03-9 adds the card's button "Add a point", and
   S03-12 adds "Draw boundary".) [widget]
7. Given the base layer, then its settings (under Q49's assumption: tile URL
   template, attribution, maximum zoom and user agent) are in one place,
   `core/map/base_layer.dart`, and every map in the app uses them. Another
   imagery source needs a change there only. Widget tests of the real surface
   override it with a fake tile provider, which serves a blank tile and makes no
   network request. [unit, widget]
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
    - pan, pinch zoom and rotate work one-handed. [manual, Needs device]

**Notes for the developer**

- `features/map/surface/map_surface.dart`: the `MapSurface` interface, a widget
  that takes a `MapScene`, a camera controller (fit bounds, move to a point and
  zoom), and the callbacks `onTap(GeoPoint)`, `onLongPress(GeoPoint)`,
  `onFeatureTap(id)`, `onMarkerDragEnd(id, GeoPoint)`,
  `onVertexDragEnd(featureId, index, GeoPoint)`, and tile load failed and
  recovered. One implementation per provider sits beside it.
  `FakeMapSurface` lives in `test/`.
- Under Q49's assumption, the implementation uses flutter_map with a tile layer
  built from `base_layer.dart`, showing USGS National Map imagery with labels,
  for example the "USGSImageryTopo" service on `basemap.nationalmap.gov`. Check
  the current tile URL, zoom levels and usage guidance before using it. USGS
  imagery is public domain; show the credit USGS asks for. Set the user agent
  to the applicationId.
- flutter_map isn't in CLAUDE.md and isn't published by the Flutter or Dart
  teams, so don't add it until the owner approves it (Q49). Build the
  interface, the scene, the fake, the screen and its tests first. If S03-8 is
  otherwise done before an answer, hand it over with AC2, AC7's real-surface
  test and AC11 marked blocked.
- Check whether the installed flutter_map keeps tiles on disk between app
  starts (MAP-10). If it doesn't, a caching tile provider is needed, which may
  be one more package for the owner to approve (Q49).
- If the owner chooses Google Maps instead, only the surface implementation and
  `base_layer.dart` change: `google_maps_flutter` (already approved) with the
  hybrid map type, and an API key kept out of the repository (Q49).
- Route `/map`, a shell branch. Colours are ARGB ints in
  `core/domain/map/activity_colors.dart`, so the scene builder stays pure Dart.
  Icons map to types in `features/map/feature_icons.dart`. Pick Material icons
  that exist in the installed version, e.g. `Icons.water_drop` for a water
  source and `Icons.videocam` for a game camera.
- Point markers can be drawn as widgets (flutter_map) or rendered to bitmaps
  (Google Maps). Either way, the scene describes them as icon plus colour.

---

### S03-9 Points: add at my location or by long-press, and the feature form

Status: Todo
Traces: MAP-3 (a pin at the phone's GPS position or by long-pressing the map), MAP-2 (point types), MAP-4 (name, notes, linked practice), MAP-10 (points can be added by GPS without signal), NFR-8 (GPS only while adding); the owner's request of 2026-11-29 (an activity on each feature, Q52)

As a landowner standing at a feeder, I want to drop a point where I am, or
where I press on the map, so that the map shows where each feeder, camera or
bird house is.

**Acceptance criteria**

1. Given the map's FAB "Add", then a sheet "Add to the map" lists "Point at my
   location" and the tip "Or long-press the map to place a point there." S03-11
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
   that spot, with its coordinates and no accuracy line. [widget, with the fake
   surface]
5. Given the feature form, then it has:
   - "Type": the types of the feature's kind (for a point, the 8 point types);
   - "Name": once a type is chosen, its default name (S03-6 AC9). The name
     follows the type until the user edits it;
   - "Activity": the 7 activities, preset to the type's suggested activity, if
     any;
   - "Practice": "None", then the practices of the version in effect today
     under the chosen activity that apply this year, in plan order. Changing
     Activity clears a practice under another activity;
   - "Notes";
   - for a point, its coordinates, e.g. "30.75102, -98.67541", and, for a GPS
     point, its accuracy.
   The section 1 rules apply, checked as the user types (S02-7). [widget]
6. Given Save, then the feature is stored (S03-7), appears on the map with its
   icon on its activity's colour, and the snackbar says "Feeder 4 added".
   [widget]
7. Given the form with sample data, then it and the "Add to the map" sheet pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
8. Given a phone in airplane mode outdoors, when "Point at my location" is used,
   then a position is found and the point is saved and shown, over cached or
   blank imagery. After the app is force-stopped and reopened, it is still
   there. [manual, Needs device]

**Notes for the developer**

- `core/location/location_service.dart`: the `LocationService` interface,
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

---

### S03-10 Feature details, and log entries on the map

Status: Todo
Traces: MAP-4 (each feature lists its log entries), MAP-5 (an entry can point to a map feature, e.g. "Filled feeder 3"), LOG-2 (an entry's location), PLN-8 (the practice is linked by its stable key), LOG-9 (changes recorded)

As a landowner, I want to tap a feeder on the map and see when I last filled
it, and to say where I worked when I log an entry, so that the map and my log
tell the same story.

**Acceptance criteria**

1. Given a feature is tapped on the map, then a sheet shows:
   - its name, and "<type label> · <activity label>" with the activity's
     colour;
   - its practice's description, or "No practice";
   - its notes, when set;
   - for an area, its acreage ("12.4 acres"); for a point, its coordinates;
   - the buttons "Log work here", "Edit", "Move" (points) and "Delete". S03-11
     adds "Edit shape" for lines and areas, and S03-17 adds a "Photos"
     section. [widget]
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
   feature and the map. [widget]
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
     "Location on map" set to the feature. [widget]
8. Given the entry form, logging or editing (S01-11, S02-14), then it has an
   optional field "Location on map", reading "None" or the feature's name.
   Tapping it opens "Choose a location on the map":
   - first the property's features under the entry's activity, headed by the
     activity's label, then the rest under "Other features";
   - each group sorted by name, ignoring case, each row with its type's icon
     and activity's colour;
   - deleted features aren't listed, and "None" clears the field.
   Save stores `map_feature_id`. Editing it records a `changes` row (S03-7 AC5).
   (This adds a field to S01-11's form and S02-14 AC3.) [widget]
9. Given the Entry screen (S02-14 AC1) of an entry with a feature, then it shows
   "Location on map: Feeder 4". Tapping it opens the Map tab centred on the
   feature, with its sheet open. Given the feature was deleted, then it shows
   "Location on map: Feeder 4 (deleted)", which doesn't open the map. [widget]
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
  changes. Routes: `/map?featureId=<id>` opens the tab centred on a feature
  with its sheet; the log form takes an optional `mapFeatureId` parameter.
- The entries list reads S03-7's links. Entries keep counting toward their
  practice as before; the feature only says where.

---

### S03-11 Lines and areas: draw by tapping, rectangle and circle tools, and edit shapes

Status: Todo
Traces: MAP-3 (draw lines and areas by tapping points), MAP-2 (line and area types), MAP-6 (acreage); the owner's requests of 2026-11-29 (undo, finish and cancel; rectangle and circle tools; moving points; Q50)

As a landowner, I want to outline a food plot or trace a fence on the imagery,
so that the map shows each treated area and its size.

**Acceptance criteria**

1. Given "Line" or "Area" in the add sheet, then drawing starts. A bar at the
   bottom says "Tap the map to add points" and has "Undo" (tooltip "Undo last
   point", disabled with no points), "Cancel" and "Finish". Each tap adds a
   point, shown as a handle and joined to the others by a preview: open for a
   line, closed for an area. For an area, the bar shows its acreage as it grows.
   [widget, with the fake surface]
2. Given "Finish", then it is enabled from 2 points for a line and 3 for an
   area, and runs S03-6 AC3 or AC4. An error shows in the bar, e.g. "The area's
   edges cross. Move a point so they don't.", and drawing goes on. Otherwise the
   feature form (S03-9 AC5) opens with the 3 line types or the 5 area types and,
   for an area, its acreage. [widget]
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
   each point and can be dragged. The shape and the acreage update as it moves.
   "Undo" undoes the last move. "Save" runs S03-6 AC3 or AC4 and saves.
   "Cancel" puts the shape back. A rectangle or circle area edits like any
   other area. [widget, with the fake surface]
7. Given saved lines and areas, then they show in their activity's colour
   (S03-8 AC4), and tapping one opens its sheet (S03-10). [widget]
8. Given the drawing bar and the form with sample data, then they pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
9. Given a phone, when a fence is drawn as a line and a food plot as an area by
   tapping, a rectangle and a circle are drawn, and a point of the food plot is
   moved, then each saves and shows. A field of known size measures within
   about 2% of it. Drawing works one-handed. [manual, Needs device]

**Notes for the developer**

- Files: `features/map/drawing/` (the drawing state as a small pure class, so
  Undo, Finish and the tools are unit-testable without the map, plus the bar
  widget) and the vertex editing mode.
- The map's gestures still pan and zoom while drawing. Only taps add points.
- Adding or removing single points on a saved shape isn't in this story: only
  moving them (section 3).

---

### S03-12 Property boundary and its acreage

Status: Todo
Traces: MAP-6 (draw the property boundary; the app shows its computed acreage), PLN-1 (optional boundary), PLN-14 and S02-8 (wildlife acres can't exceed total acres), MAP-1

As a landowner, I want to outline my property and see its acreage, so that the
map frames my land and I can check the acres I entered.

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
   - with total acres that differ by 0.1 acre or more: "Hilltop Ranch's total
     acres is 1,250. The boundary measures 1,262.4 acres." with "Keep 1,250" and
     "Use 1,262.4";
   - with total acres within 0.05 acre: no dialog.
   Total acres changes only through "Use". [widget]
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
   boundary". [widget]
7. Given "Delete boundary", then a dialog "Delete the property boundary?" says
   "Total acres stays as it is." with "Cancel" and "Delete". Delete clears it,
   and the camera fits the features instead. [widget]
8. Given a boundary, then filters never hide it, it has no activity, and it
   isn't offered in "Choose a location on the map" (S03-10 AC8). [widget]
9. Given a phone, when the boundary is drawn over the imagery, then its acreage
   is close to the appraisal district's acreage for the property, and drawing
   it in airplane mode over cached imagery works. [manual, Needs device]

**Notes for the developer**

- Reuse S03-11's drawing and shape editing with a boundary mode that saves
  through `PropertyRepository.setBoundary` (S03-7).
- Rounding: `areaAcres` rounded to one decimal place, as shown. The offer
  compares that rounded value with total acres.

---

### S03-13 Filters and the map legend

Status: Todo
Traces: MAP-9 (filter by type and by year, e.g. brush treated in 2026; moved from Next to MVP by the owner, Q53), MAP-1; the owner's requests of 2026-11-29 (filter by activity, the main ask; colours by activity and a legend; Q51)

As a landowner, I want to show only one activity's features, or only what I
worked on this year, so that the map answers one question at a time.

**Acceptance criteria**

1. Given the AppBar action "Filters", then a sheet "Filters" has:
   - "Activities": one `FilterChip` per activity, with its colour, all
     selected by default;
   - "Feature types": chips under "Points", "Lines" and "Areas", each with its
     icon, all selected;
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
   [widget]
4. Given filters set on Hilltop Ranch, then another property shows its own
   filters (the default at first), and switching back, or restarting the app,
   restores Hilltop Ranch's (S03-7 AC7). [widget]
5. Given hidden features, then they can't be tapped, and the camera's target
   (S03-6 AC13) counts only the visible ones. Given a feature is saved while the
   filters hide it, then S03-9 AC6's snackbar reads "Feeder 4 added. Your
   filters hide it." with the action "Show", which shows its activity and type
   again. [widget]
6. Given the AppBar action "Legend", then a card over the map lists each
   activity that has a visible feature, with its colour, then each point type
   on show, with its icon, then "Property boundary" with a dashed line when
   there is one. The card has a "Close legend" button. With nothing on show, it
   says "Nothing to show. Change your filters to see features." [widget]
7. Given the map, the filter chips and the legend, then every activity colour
   comes from `activityColor` (S03-8 AC5), and no other colour stands for an
   activity. [unit, widget]
8. Given the sheet and the legend with sample data, then they pass
   `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
   [widget]
9. Given a phone in sunlight, then each activity's colour can be told apart from
   the imagery and from the other colours, and the legend is readable.
   [manual, Needs device]

**Notes for the developer**

- The filter lives in a provider per property, loaded from and saved to
  `MapFilterStore` (S03-7) on each change. `visibleFeatures` (S03-6 AC11) and
  `watchEntryYearsByFeature` (S03-7 AC8) do the work.
- Files: `features/map/filters_sheet.dart` and `legend_card.dart`.

---

Photos, receipts and documents (S03-14 to S03-18), which the owner moved into
this sprint on 2026-11-29. The rules come first, then taking and storing
photos, then photos on entries, photos on map features, and receipts and
documents. Their tables are in S03-7.

### S03-14 Photo rules: types, EXIF values, display size, limits and labels (domain)

Status: Todo
Traces: PHO-2 (date, time and GPS kept; a photo without GPS takes the entry's location), PHO-3 (the 2,048-px copy), PHO-4 (caption), PHO-1 (which photos can be added), LOG-2 and MAP-4 (photos on an entry or a feature), PHO-10 (the origin label), LOG-14 (the logged position as the last fallback); Q61, Q62, Q65, Q66, Q67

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
     `heic`). One with only `mif1` or `msf1` gives HEIF (`image/heif`, `heif`);
   - TIFF (`II*\0`, `MM\0*`), GIF, WebP, BMP, PDF, a `ftyp` box with only
     `mp42` (a video), fewer than 12 bytes and no bytes give null.
   The type comes from the content, never the name, so `IMG_0001.jpg` holding a
   PNG is a PNG. [unit]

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
   deleted photos don't count. [unit]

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
    that applies gives the location. The feature is the entry's map feature or
    the photo's own feature (its name and geometry, deleted or not). The
    logged position is the entry's LOG-14 position with its S03-6 AC15 status.
    - A photo with its own location gives it, with "From the photo" (EXIF) or
      "From the phone's GPS, accurate to about 26 ft" (a fix, with section 1's
      position accuracy).
    - Otherwise a feature gives its location: a point its position, a line the
      point halfway along its length, and an area its centroid, or its first
      point when the centroid falls outside it (S03-6 AC14's U-shaped area).
      The source reads "From Feeder 4, since the photo has no location".
    - Otherwise an entry logged on site (`onSite`) gives its logged position,
      with "From where the entry was logged on site, since the photo has no
      location". Any other status doesn't count (Q67).
    - With none of these, "No location".
    The rectangle (30.00, −98.00), (30.00, −97.99), (30.01, −97.99), (30.01,
    −98.00) gives (30.005, −97.995), and the line from (30.00, −98.00) to
    (30.00, −97.99) gives (30.00, −97.995), each within 1 m. [unit]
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
- The centroid uses S03-6's local plane, and the inside test is S03-6 AC14's
  `containsPoint`, so the map's rules aren't repeated.

---

### S03-15 Taking, picking and storing photos

Status: Todo
Traces: PHO-1 (taken in the app or picked from the gallery), PHO-2 (date, time and GPS kept, or recorded when taken in the app), PHO-3 (the original unmodified on the phone, plus the 2,048-px copy), PHO-6 (queued for upload), PHO-10 (each photo's origin stored), NFR-2, NFR-4, NFR-8 (GPS only while adding); the owner's decisions of 2026-11-29 (the packages, Q65; camera photos also saved to the gallery, Q69); Q61 to Q66, Q72, Q73

As a landowner in the field, I want to take a photo, or pick one I took
earlier, and know it is kept as it was taken, even if the app is uninstalled,
so that it holds up as evidence.

Mostly plumbing, plus the shared "Add photos" sheet. S03-16 and S03-17 put the
photos on entries and features. Each package sits behind a thin adapter that
tests fake: `PhotoSource` (image_picker), `ExifReader` (exif),
`DisplayCopyMaker` (flutter_image_compress) and `GallerySaver` (gal, Q72).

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
   - the original is copied to `photos/<propertyId>/<photoId>.<extension>`
     (S03-14 AC1's extension) under the app documents folder, and the copy's
     bytes and SHA-256 equal the picked file's;
   - `ExifReader` reads the copy's EXIF values, and S03-14 maps them. A
     wall-clock date becomes UTC with the phone's time zone: with the host zone
     America/Chicago, 2026-03-14 15:42:07 gives 20:42:07Z (skipped unless the
     zone is Central, run as S03-5 AC7);
   - the original's stored size comes from `ImageSizeReader`, or from S03-14
     AC6's EXIF size when that can't read it;
   - `DisplayCopyMaker` is asked for a JPEG of S03-14 AC10's size, at quality
     85 and upright, at `photos/<propertyId>/display/<photoId>.jpg`;
   - a camera photo is saved to the gallery (AC15);
   - the result is a `PreparedPhoto`, not yet in the database. It holds the
     paths, sizes, MIME type, hash, orientation, date, location and their
     sources, and the gallery copy's state. It also holds its origin (PHO-10):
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
     each photo's `origin`, sets `upload_state` to `queued` and
     `include_in_report` as Q68 says, and can share the caller's transaction.
     No method changes `origin` afterwards;
   - it throws an `ArgumentError` before writing when the target is deleted,
     belongs to another property, or would pass 20 photos;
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
   - how many there are, and the bytes of their originals and display copies;
   - how many are queued for upload;
   - how many camera photos have no gallery copy (`gallery_copy` `failed`).
   [unit]

Keeping files tidy

10. Given `PhotoHousekeeping.run()` at start-up, with a fake clock, then:
    - a file under `photos/` that no `photos` row names is deleted, e.g. a
      photo picked for an entry that was never saved;
    - the files of a photo deleted more than 30 days ago are deleted, and its
      row stays (Q63);
    - the files of a photo deleted 29 days ago, and of photos that aren't
      deleted, are kept;
    - it runs after the first frame and doesn't delay start-up (NFR-3). [unit]

Storage on the phone

11. Given the Property details screen (S03-1 AC4) of a property with photos,
    then a section "Photos on this phone" shows "34 photos · 182.4 MB" and
    this text:

    "Not uploaded yet. Until Google Drive sync is set up, photos are kept on
    this phone. Photos you take in the app are also saved to the phone's
    gallery, in the album "Wildlife Plan Tracker". Uninstalling the app or
    clearing its storage deletes everything else, including captions and which
    entry each photo belongs to."

    With camera photos that have no gallery copy, it adds "2 photos you took
    aren't in the gallery and are kept only in the app." ("1 photo you took
    isn't …"). With no photos the section isn't shown. [widget]

On a phone

12. Given a phone in airplane mode, with the debug APK so that
    `adb shell run-as` can read the app's files:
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
      when the name is taken (Q73);
    - the photo's `gallery_copy` is `saved`.
    It is saved as soon as the camera returns, before the entry is saved, so
    it survives a discarded entry or a closed app. A photo picked from the
    gallery is never saved again: its `gallery_copy` is null. [unit, with a
    fake saver]
16. Given Android 10 or later, then saving asks for no permission. Given
    Android 7 to 9, then storage access (`WRITE_EXTERNAL_STORAGE`) is asked for
    when a camera photo is first saved, and again for later photos while it is
    refused, as far as Android allows. If saving is refused or fails, the photo
    is still attached, its `gallery_copy` is `failed`, and a snackbar says, at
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
18. Given a phone with Android 10 or later and, if one is available, a phone or
    emulator with Android 7 to 9:
    - a camera photo appears in the gallery app's "Wildlife Plan Tracker"
      album, and its SHA-256 equals the stored original's;
    - there is no permission prompt on Android 10 or later, and one on 7 to 9.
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
  Also `photo_store.dart` (paths, copies and deletes), `photo_intake.dart`,
  `photo_housekeeping.dart`, `core/data/repositories/photo_repository.dart`,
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
  S03-14 AC9's screening, then copy the accepted ones as `LocalDocumentStore`
  does (S01-8), deleting partial copies on failure. Run metadata reading and
  hashing with `Isolate.run`, so the screen stays smooth.
- Storage until sync (PHO-3, PHO-6): originals and display copies live in the
  app's private documents folder, under `photos/<propertyId>/` and
  `photos/<propertyId>/display/`. Nothing is uploaded, so every photo stays
  `queued`. A display copy is a fraction of its original's size; QA records
  real sizes in AC12. Nothing this sprint deletes the original of a photo that
  isn't deleted. Photos taken in the app are also in the gallery (AC15), and
  gallery photos are already there, so an uninstall loses only the app's data
  about them. Q69 also asks you to check Android's Auto Backup: record what you
  find in the handoff, and don't change its settings.
- Wall-clock to UTC: build the local `DateTime(y, m, d, h, min, s)` and call
  `toUtc()`, as S03-5 AC7 does.
- If Android closes the app while the camera is open, the photo is lost before
  it reaches the gallery (image_picker's lost-data API is out of scope). Say
  in the handoff whether it happened on the test phone.

---

### S03-16 Photos on log entries: the entry form, the Entry screen and the photo viewer

Status: Todo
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
    it is set to None, it shows the entry's logged position if the entry was
    logged on site (S03-19), and otherwise "No location". A photo with its own
    GPS keeps it throughout (Q67). [widget]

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
- AC11 uses S03-14 AC11 with the entry's `map_feature_id`, through S03-7's
  `getFeature`, which also returns deleted features.

---

### S03-17 Photos on map features

Status: Todo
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

---

### S03-18 Receipts and other documents on entries and the property

Status: Todo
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
   - it is kept as picked, with no resizing or conversion, at
     `documents/<propertyId>/<documentId>.<extension>` (S01-8's path);
   - it gets a `documents` row of kind `receipt` with its MIME type (S02-10
     AC1, or S03-14 AC1 for a photo) and size, and `log_entry_id` is set when
     the entry is saved, in the entry's transaction (as in S03-16 AC3);
   - a camera photo is named after the local date and time, e.g. "Receipt
     2026-03-14 1542.jpg". Like every photo taken with the app's camera, it is
     also saved to the phone's gallery, in the "Wildlife Plan Tracker" album,
     under that name, as S03-15 AC15 to AC17 say (Q73). Its document's
     `gallery_copy` records the result, and S03-15 AC16's messages apply;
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
    - `watchForEntry(entryId)` and `watchForProperty(propertyId)` (no entry,
      no `planSource`) leave out deleted documents;
    - `setKind` and `softDelete` stamp the common columns;
    - adding to an entry throws an `ArgumentError` when the entry is deleted or
      belongs to another property;
    - `releaseIfUnlinked` (S02-5) never touches a receipt or a property
      document. [unit]
12. Given S03-15's housekeeping, then it also deletes files under `documents/`
    that no `documents` row names, and the files of receipts and property
    documents deleted more than 30 days ago. Plan files keep S02-5's rules.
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
  `DocumentStore`, so it has no display copy and isn't a photo row. A camera
  receipt photo then goes to `GallerySaver` (S03-15), like any photo taken in
  the app.
- `documents.log_entry_id` is a foreign key from S03-7.
- The report's "Supporting documents" section (section 8 in the requirements,
  RPT-2) will list receipts and documents later. Nothing reads them this
  sprint.

---

Two stories from the owner's decisions of 2026-11-29, after a review of
competing apps. They come last so the photo stories keep their ids. Each needs
only stories before it: S03-19 uses S03-9's `LocationService`, S03-12's
boundary and S03-6 AC14 and AC15, and S03-20 stands alone.

### S03-19 Where each entry was logged, and "Logged on site"

Status: Todo
Traces: LOG-14 (the app part: the phone's GPS position and the time saved, and "Logged on site" for entries logged inside the boundary; the report part waits for the reports sprint), LOG-1 (quick add stays within 4 taps), NFR-8 (GPS only while adding an entry), NFR-3, NFR-2; Q67, Q74 to Q76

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
   [widget]
7. Given the boundary is drawn, changed or deleted (S03-12), then the Entry
   screen's line updates without reopening, since the status is worked out from
   the current boundary and never stored (Q75). [widget]
8. Given an entry logged on site with no "Location on map", then its photos
   without GPS show the logged position (S03-14 AC11, S03-16 AC11). [widget]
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

---

### S03-20 About screen: disclaimer, version and data sources

Status: Todo
Traces: RPT-11 (the About screen's part; the report's text waits for the reports sprint), RPT-5 (the app version, which reports will record), CAD-1 and S02-1 (the Comptroller's directory as a source), S02-2 and S02-3 (TPWD's sources), Risks ("Not tax or legal advice" notice), NFR-2; Q78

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
   [widget]
3. Given a section "Data sources", then it lists each source that the bundled
   data records, with its name, "Retrieved Nov 30, 2026" (its date) and a link:
   - the Comptroller's appraisal district directory, from `counties.json`'s
     `source` (S02-1);
   - each source in `ecoregions.json`'s `sources` (S02-2);
   - the TPWD documents in `practices.json`'s `source`, as S02-3 records them;
   - the map imagery's credit and link, from `base_layer.dart` (S03-8).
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
  menu items in `features/properties/` and `features/home/`.
- No package: `package_info_plus` would need the owner's approval (Q78). Bump
  `appVersion` with `pubspec.yaml`; AC4's test catches a missed bump.
- The screen reads the catalog and directory providers (S02-1, S02-2, S02-3)
  that the app already loads.

---

## 3. Out of scope for Sprint 3

Provisional, like the sprint: this covers the stories above.

| Item | Requirement IDs | When |
| --- | --- | --- |
| Importing a boundary or features from KML, KMZ or GeoJSON | MAP-7 | Next |
| Exporting map features (MAP-8) | MAP-8 | Removed by the owner on 2026-11-29 |
| Downloading imagery for use with no signal (only recently viewed imagery is cached) | MAP-11 | Later |
| Importing a boundary from a shapefile | MAP-12 | Later |
| Spotlight route length and visible acres; recording a route by walking it with GPS | CEN-3, NFR-8 (route recording) | With census (later) |
| A live position dot that follows the phone | NFR-8 | Not planned (Q55) |
| Adding or removing single points on a saved shape (they can be moved); snapping; measuring distances | MAP-3 (extension) | Only if the owner asks |
| Several practices on one feature, or one feature under several activities | MAP-4 ("linked practices") | Only if the owner asks (Q52, Q54) |
| Restoring deleted map features | — | With LOG-10 (Next) |
| The map page in the annual report | RPT-6 | Next |
| A map file kept up to date in Drive | SYN-8 | Next |
| A work location on an entry as a pin or a drawn area, defaulting to the phone's GPS. An entry can point to a map feature instead (S03-10), and S03-19 records where it was logged, which isn't the work location | LOG-1 (GPS default for the location), LOG-2 (pin or drawn area on the entry) | Later |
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
| Google sign-in, Drive sync, members and sharing | USR-3 (sign-in), USR-4, SYN-2 to SYN-6 | Later sprint; the app stays local-only |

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
| Q33 | The data model says a Reminder belongs to a Member, and SCH-8 says each member sets their own. How before members exist? | Chores carry `owner_id` (the current user). Reminder settings live in `local_settings` on each phone. |

### New in Sprint 3 (the map)

| # | Question | Assumption |
| --- | --- | --- |
| Q49 | Which map provider? The owner said on 2026-11-29 that it doesn't need to be Google, and an easier one is welcome. The candidates are flutter_map with public-domain USGS National Map imagery (no API key or billing), and Google Maps (`google_maps_flutter`, already approved, but it needs an API key with billing turned on). | **Answered by the owner on 2026-11-29: flutter_map with USGS National Map imagery.** The owner approved `flutter_map` and `latlong2` (now listed in CLAUDE.md). Google Maps is not used. A caching tile provider beyond flutter_map's own caching is not approved yet: if MAP-10 needs one, list it in the handoff for the owner to approve before adding it. |
| Q50 | Are the rectangle and circle tools wanted? | Yes. Both are saved as ordinary areas (polygons): a rectangle with north–south and east–west sides, and a circle as 64 points (S03-6, S03-11). |
| Q51 | Which colours do features use? | The activity colours in section 1, defined once (S03-8) and used for areas, lines, point discs, filter chips and the legend. A point's type shows by its icon. The boundary is white and dashed. The app has had no activity colours before; other screens can adopt them later if the owner wants. |
| Q52 | Can a feature belong to more than one activity? | No: exactly one, and it is required, including for gates, roads and fences. The type suggests one where it is obvious (section 1). If the owner wants "No activity" for gates, roads and fences, it needs its own option, colour and filter chip. |
| Q53 | Several owner decisions of 2026-11-29 aren't in `docs/requirements.md`: MAP-9 moved from Next to MVP; filtering by activity; an activity on every feature; "bird house" with "nest box"; an "Other area" type; the rectangle and circle tools; and a map provider other than Google (the requirements' map section names Google Maps). Should the requirements be updated? | Yes, at the next re-export. Until then this file records them as the owner's decisions and traces them to the nearest requirement. |
| Q54 | MAP-4 says a feature has "linked practices". One or several? | At most one, linked by its `practiceKey` so it carries across plan versions (PLN-8). Several features can link the same practice. |
| Q55 | NFR-8 says GPS runs only while adding an entry or recording a route. How does the map use it? | Only single fixes: adding a point, moving one, and "Go to my location", each with a 30-second timeout. There is no live position dot. A fix less accurate than 100 ft gets a warning, never a block. |
| Q56 | Where does the map live in the app? | A fourth `NavigationBar` destination, "Map", between Entries and Properties, since it is used in the field. This changes S01-1 AC4. The alternative is an item in Home's overflow menu. |
| Q57 | What happens to log entries when their map feature is deleted? | They are kept and keep their link, and the Entry screen shows the name with "(deleted)". Restoring deleted features waits for LOG-10 (Next). |
| Q58 | Should the boundary's acreage fill in total acres? | Only when the user taps "Use", rounded to one decimal place, never silently. It is refused when wildlife acres would then be more than total acres (PLN-14). The offer comes again after the boundary is reshaped. |
| Q59 | Which units does the map show? | Acres with one decimal place for areas, feet for position accuracy, and decimal degrees with 5 decimal places for coordinates. No metric option. |
| Q60 | What does the year filter count as "work logged that year"? | An entry that isn't deleted, linked to the feature, whose start date is in that year. Features with no such entry are hidden, and the boundary is always shown. |

### New in Sprint 3 (photos and documents)

| # | Question | Assumption |
| --- | --- | --- |
| Q61 | What limits apply to photos, captions, receipts and documents? The requirements give none. | Photos: 20 per entry and 20 per map feature, 50 MB each (IMP-1's per-file limit), with no total. Captions: 200 characters, like a practice's description. Receipts and documents: 50 MB each, 10 per entry and 100 per property. MB is 1,000,000 bytes, as in S02-10. Each limit is a named constant (Q45), so the owner can change it in one place. |
| Q62 | How are HEIC photos handled? | **Re-checked after Q65's answer.** Accepted from the gallery, and as receipts, and kept unchanged, never converted (PHO-3). `exif` reads their date, time, GPS and orientation if the installed version reads HEIC. `flutter_image_compress` makes the JPEG display copy, through the phone's own decoder, so whether it works depends on the Android version and the phone. The developer verifies and records in S03-15's handoff: (1) whether `exif` reads HEIC; if not, a HEIC photo has no date and takes the entry's or feature's location (Q66, Q67), and the analyst is told; (2) that flutter_image_compress converts HEIC on Android 9 or later, as expected; (3) whether it converts on Android 7 and 8, which it may on some phones, on a phone or emulator if one is available, otherwise "not checked"; (4) where the original's size comes from for HEIC (the header through `dart:ui`, or EXIF, S03-15 AC5). Whenever no copy can be made, the original is kept and the app shows "Preview not available on this phone" (S03-16 AC10). Camera photos come from the phone's camera app, usually as JPEG. |
| Q63 | What happens to an entry's photos when the entry is deleted? | They are soft-deleted with it, in the same transaction and with the same `deletedAt`, and so are its receipts and documents. The delete dialog says so. Their files stay on the phone for 30 days, so that restoring the entry (LOG-10, Next) can bring them back, and are then deleted at start-up (S03-15 AC10). The same applies to a map feature's photos, and to a photo or document deleted on its own. |
| Q64 | Do photos count toward a plan version's 300 MB attachment limit (IMP-1)? | No. That limit covers only the plan's own files (S02-10 AC5). Photos, receipts and documents have their own limits (Q61). |
| Q65 | Which packages read EXIF, make the 2,048-px copy and compute the content hash? | **Answered by the owner on 2026-11-29: use established packages.** `flutter_image_compress` makes the display copy (it handles HEIC, Q62) and `exif` reads the date, GPS and orientation, instead of a custom EXIF reader and a platform channel. The owner added both to CLAUDE.md. They are approved on condition that the developer confirms on pub.dev, when adding each, that it is actively maintained and works with the project's Flutter version (S03-15 AC1). If either fails that check, it goes back to the owner. The pure rules stay in S03-14 (type sniffing, limits, labels, the fallback location, and mapping EXIF values into the app's model), behind thin adapters that tests fake (S03-15). The display copy's rules are unchanged: 2,048 px on the long edge, upright, never enlarged, JPEG quality 85. `crypto` (the data model's content hash, used to skip repeats) is added if the developer finds on pub.dev that its publisher is `dart.dev`. If it isn't, the hash is left out, repeats aren't detected, and the handoff says so. |
| Q66 | What do photos without a date or GPS get? | A camera photo without EXIF GPS gets one GPS fix from the phone when it returns (S03-15 AC7), and without an EXIF date, the time it was taken. A gallery photo gets nothing from the app: without EXIF values it shows "Date taken unknown" and the entry's or feature's location (Q67). The file's modified time isn't used, since the picker may hand over a fresh copy. GPS that reads exactly 0, 0 counts as missing. Android may remove the location from photos shared through its photo picker, and the app doesn't ask for `ACCESS_MEDIA_LOCATION`. QA records whether a gallery photo's GPS survives on the test phone (S03-15 AC12); if it doesn't, the owner decides whether that permission is worth asking for. |
| Q67 | PHO-2 says a gallery photo without GPS takes the entry's location. Which location is it? An entry has a "Location on map" feature (S03-10) and, with LOG-14, the position where it was logged (S03-19), but no work location pin yet (LOG-2's pin is later). | **Updated for LOG-14.** First the entry's "Location on map" feature, since it says where the work was: a point's position, a line's midpoint or an area's centroid (S03-14 AC11). Then the position where the entry was logged, but only when it was logged on site (S03-6 AC15), since a position logged at home or with a rough fix would put the photo in the wrong place. Otherwise "No location". A photo on a map feature takes the feature's. The fallback isn't stored on the photo but worked out when shown, so it follows the entry's feature and the boundary when they change, and the label says where it came from. When entries get a work location pin (LOG-2), it would come before the feature. |
| Q68 | What does "Include in report" default to? | On for entry photos, since they are evidence of the year's work. Off for map feature photos, which show a place rather than the year's work. Receipts and documents have no such setting. The re-exported requirements put them in the report's "Supporting documents" section (section 8, RPT-2), and the reports sprint decides which go there. |
| Q69 | Where are originals kept until Drive sync exists, and what if the app is uninstalled? | **Answered by the owner on 2026-11-29: also save camera photos to the gallery.** Originals stay in the app's private storage, unchanged and queued for upload (PHO-6), beside their display copies (S03-15). A photo taken with the app's camera is also saved to the phone's gallery, in an album named "Wildlife Plan Tracker", so it survives an uninstall. Gallery-picked photos are already in the gallery and aren't copied again. The copy is saved through Android's MediaStore. That needs no permission on Android 10 and later, and the storage permission on Android 7 to 9, asked when first needed. If saving fails, the photo is still attached and a message says so. Deleting a photo in the app doesn't delete the gallery copy (S03-15 AC15 to AC18). Property details says photos taken in the app are also in the gallery (S03-15 AC11). How the copy is saved is Q72, and what goes there is Q73. Unchanged from the original assumptions: nothing deletes the original of a photo that isn't deleted. The developer checks Android's Auto Backup, which is on unless the manifest turns it off and has a per-app size limit, records the finding in S03-15's handoff, and doesn't change backup settings without the owner. What the phone keeps after upload is decided with sync. |
| Q70 | How are receipts and other documents kept? | As `documents` rows (the requirements' Document entity), not as photos: LOG-2's receipt photo and PHO-5's PDF receipt are the same thing, kept apart from the evidence photos and opened in another app. An entry can have several. The kinds stay the data model's receipt, letter and other, shown as "Receipt", "Letter or correspondence" and "Other"; a contract is "Other" unless the owner wants its own kind. A new item is a receipt on an entry and a letter on the property, and its kind can be changed. |
| Q71 | Are changes to an entry's photos and documents part of its change history (LOG-9)? | No. Each photo and document records who added or last changed it, and when, in its common columns. The `changes` table keeps entry fields only (Q28), as for map features (S03-7), and an entry's `updatedAt` doesn't change when only its photos do (S03-16 AC4). |
| Q72 | Saving to the gallery (Q69) needs Android's MediaStore, and no package from the Flutter or Dart teams does it. Should it use a package, or a small channel in the app? | **Answered by the owner on 2026-11-29: use the `gal` package** (approved, listed in CLAUDE.md), provided it is still actively maintained and supports the project's Flutter version and minSdk 24 when added; record version, release date and SDK constraint in the handoff, and if it fails that check, ask the owner. `GallerySaver` wraps `gal` so tests can fake it; no custom MethodChannel. |
| Q73 | What exactly goes to the gallery, and when? | **Answered by the owner on 2026-11-29: every photo taken with the app's camera goes to the album, receipts included.** The rest stands as assumed: the stored original byte for byte, named `WPT_<yyyyMMdd_HHmmss>.jpg` in `Pictures/Wildlife Plan Tracker`, saved as soon as the camera returns, no retry after a failure, and gallery copies are never deleted by the app. |

### New in Sprint 3 (owner's decisions after the review of competing apps)

| # | Question | Assumption |
| --- | --- | --- |
| Q74 | LOG-14: when is the position taken, and what is "the time saved"? | One fix, asked for when a new entry's form opens (30-second timeout), so it is usually ready by Save. Save waits at most 5 more seconds, then saves without it (S03-19 AC2). The time saved is the entry's `created_at`, which already records when it was first saved and which edits never change, so no separate column is added. Edits never take a new position. The position stays on the phone. Whether the report shows off-site coordinates, or only "Logged on site", is for the reports sprint. |
| Q75 | When does an entry count as "Logged on site"? | When its position is inside the property boundary, or on its edge, and accurate to 100 ft or better, the threshold S03-9 already warns at. A fix inside the boundary but less accurate shows as too rough, so a rough network fix from a house near the property can't claim "on site". The status is worked out from the current boundary each time it is shown, never stored. Drawing or changing the boundary later updates earlier entries too (S03-6 AC15, S03-19 AC7). |
| Q76 | How does the location prompt fit LOG-1's 4 taps? | Android's prompt appears at most once per install, the first time a new entry's form opens (unless the map or camera asked first), and isn't counted in LOG-1's taps. After that, quick add takes S01-11 AC5's taps whatever the answer. Refusing never blocks saving, and entry forms don't ask again (S03-19 AC3, AC4). |
| Q77 | PHO-10: what is the origin of a gallery photo that the app took earlier (it is in the "Wildlife Plan Tracker" album, Q69)? And do receipt photos show an origin? | "Imported from gallery": the origin says how the photo was added this time, and the photo's own EXIF is what it has. Matching it by content hash to a photo the app took, and copying that photo's origin, location and time, is left for later if the owner wants it. Receipt and document photos (S03-18) are documents and show no origin. PHO-10 covers photos, and S03-18's camera receipt photos already carry a `gallery_copy`. |
| Q78 | How does the About screen get the app version without a new package? | A constant in `core/app_version.dart`, checked against `pubspec.yaml` by a unit test (S03-20 AC4). `package_info_plus` would read it at run time, but as far as the analyst knows it isn't published by the Flutter or Dart teams (the developer can confirm on pub.dev), so it would need the owner's approval. Reports (RPT-5) will use the same constant. |
