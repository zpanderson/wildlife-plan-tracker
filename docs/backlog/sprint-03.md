# Sprint 03 backlog: Reminders and the satellite map

Written by the analyst on 2026-11-29 from `docs/requirements.md`, `CLAUDE.md`
and `docs/backlog/sprint-02.md`. **Provisional:** Sprint 3 isn't planned yet,
and more stories may be added when it is.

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
  field and row (S03-10);
- S02-7's validation table gets the rows in section 1 below (NFR-14).

## 1. Sprint goal

Reminders and the monthly plan notification, and the annual report fields;
more stories will be added when Sprint 3 is planned. The owner has since added
a satellite map of the property, on which the landowner shows where activities
happen, filters them by activity and places points such as bird houses.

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

The map stories (S03-6 to S03-13) follow, in build order. The map provider
isn't chosen yet (Q49), so the stories are provider-neutral: the map sits behind
a `MapSurface` interface, and the rules are pure Dart. Until the owner answers,
the assumption is flutter_map with USGS National Map imagery. That package needs
the owner's approval, so S03-8's real map waits for it, while everything else
can be built and tested with fakes. Everything works offline except loading
imagery that isn't cached (NFR-2).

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
Traces: MAP-2 (feature types), MAP-3 (lines and areas by tapping points), MAP-4 (name, notes, linked practice), MAP-6 (computed acreage), MAP-9 (filters by type and year; moved to MVP by the owner, Q53); the owner's requests of 2026-11-29 (an activity on each feature, rectangle and circle tools, filtering by activity; Q50 to Q53)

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

**Notes for the developer**

- Files: `core/domain/map/geo_point.dart`, `geojson.dart`, `geometry.dart`
  (validation, area, rectangle, circle), `map_feature.dart` (`MapFeatureType`,
  `MapFeatureInfo`, default names, field checks), `map_filter.dart` and
  `activity_colors.dart` (S03-8).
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

### S03-7 Schema v3: map features, entry locations and the property boundary

Status: Todo
Traces: MAP-2, MAP-4, MAP-5 (an entry points to a feature), MAP-6 and PLN-1 (the boundary), MAP-9 (filters remembered per property), NFR-4

Plumbing story. One migration moves the database from version 2 to 3.

**Acceptance criteria**

1. Given a new in-memory database, then `schemaVersion` is 3 and:
   - a table `map_features` exists with the common columns plus `property_id`,
     `type`, `geometry`, `name`, `notes`, `activity` and `practice_key`;
   - `log_entries` has `map_feature_id`;
   - `properties` has `boundary`. [unit]
2. Given a version 2 database built from the committed v2 schema dump, holding
   a property, an active plan, entries, a reminder and settings, when version 3
   code opens it, then every row and value is unchanged, the new columns are
   null, and drift's schema verifier finds the migrated schema equal to a new
   version 3 schema. [unit]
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
- Feature edits aren't written to `changes`, which covers entries (LOG-9). The
  common columns record who and when.
- Deleting a feature leaves its entries' `map_feature_id` as it is (Q57).
- `MapFilterStore` keeps filters in `local_settings` under
  `map.filters.<propertyId>`. They are device-local and never synced, so each
  person's phone keeps its own view.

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
     adds "Edit shape" for lines and areas. [widget]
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
   has "Cancel" and "Delete", and Delete soft-deletes the feature. [widget]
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

## 3. Out of scope for Sprint 3

Provisional, like the sprint: this covers the stories above.

| Item | Requirement IDs | When |
| --- | --- | --- |
| Importing a boundary or features from KML, KMZ or GeoJSON | MAP-7 | Next |
| Exporting features as KML or GeoJSON for use in other mapping apps | MAP-8 | Next |
| Downloading imagery for use with no signal (only recently viewed imagery is cached) | MAP-11 | Later |
| Importing a boundary from a shapefile | MAP-12 | Later |
| Photos on map features | MAP-4 (photos), PHO-1 | With photos (later) |
| Spotlight route length and visible acres; recording a route by walking it with GPS | CEN-3, NFR-8 (route recording) | With census (later) |
| A live position dot that follows the phone | NFR-8 | Not planned (Q55) |
| Adding or removing single points on a saved shape (they can be moved); snapping; measuring distances | MAP-3 (extension) | Only if the owner asks |
| Several practices on one feature, or one feature under several activities | MAP-4 ("linked practices") | Only if the owner asks (Q52, Q54) |
| Restoring deleted map features | — | With LOG-10 (Next) |
| The map page in the annual report | RPT-6 | Next |
| A map file kept up to date in Drive | SYN-8 | Next |
| GPS position on a log entry (an entry can point to a map feature instead) | LOG-1 (GPS), LOG-2 (pin or drawn area on the entry) | Later |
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
| Q49 | Which map provider? The owner said on 2026-11-29 that it doesn't need to be Google, and an easier one is welcome. The candidates are flutter_map with public-domain USGS National Map imagery (no API key or billing), and Google Maps (`google_maps_flutter`, already approved, but it needs an API key with billing turned on). | **Owner to decide.** Assume flutter_map with USGS imagery. flutter_map isn't in CLAUDE.md and isn't published by the Flutter or Dart teams, so the owner must approve it first, along with any package it needs directly (for example `latlong2`, its coordinate type) and, if its own tile caching isn't enough for MAP-10, a caching tile provider. Until then the developer builds S03-6, S03-7 and the provider-neutral parts of S03-8 to S03-13, and adds no package. If Google Maps is chosen, the API key is the owner's prerequisite before Sprint 3's map work starts: it is created in the owner's Google Cloud project, restricted to the Android app, and kept out of the repository (in a git-ignored local file, and a GitHub Actions secret for CI), and a build without it must still work. |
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
