# Sprint 02 backlog

Written by the analyst on 2026-11-29 from `docs/requirements.md` (export of
2026-11-28), `CLAUDE.md`, `docs/backlog/sprint-01.md` and
`docs/qa/sprint-01-report.md`.

Status values: `Todo` → `In progress` → `Ready for QA` → `Done` or `Failed QA`.
Name tests after the story and criterion, e.g. `S02-4 AC2: ...`.

Sprint 2 builds on Sprint 1 as specified in `sprint-01.md`, including S01-7 to
S01-11, which were still in progress when this was written. Where a Sprint 2
story changes a Sprint 1 criterion, it says so. Those are S01-5 AC7 (S02-7),
S01-6 AC1's `schemaVersion` (S02-1), S01-8 AC3's draft card (S02-3) and S01-11
AC12's rows that can't be tapped (S02-2). Update the affected Sprint 1 tests in
the same story.

## 1. Sprint goal

The plan keeps the landowner on schedule, and mistakes can be fixed. An agenda,
Home's schedule sections and reminders scheduled on the phone show what is due.
Entries can be edited and deleted, and a saved plan can be edited in place or
as a new version. Choosing a county fills in its appraisal district. Everything
still works offline on one phone, with no Google services.

### Shared labels and formats

These add to Sprint 1's table, which still applies. They are exact: widget tests
and QA check them as written.

| Thing | Values and format |
| --- | --- |
| Time of day | `DateFormat('h:mm a', 'en_US')`: "7:00 AM", "6:30 PM". Don't use `DateFormat.jm`, because intl puts a narrow no-break space (U+202F) before AM/PM. |
| Date and time | `<date> at <time>`, e.g. "Mar 14, 2026 at 3:42 PM", in local time |
| Month and day | `DateFormat('MMM d', 'en_US')`: "Mar 31", "Feb 29" |
| Month and year | `DateFormat('MMMM y', 'en_US')`: "December 2026". Month name alone: "December". |
| Weekdays | ISO numbers 1 (Monday) to 7 (Sunday). Full names "Monday" … "Sunday"; chip labels "Mon" … "Sun". |
| Ordinal day | "1st", "2nd", "3rd", "4th" … "11th", "12th", "13th" … "21st", "22nd", "23rd" … "28th" |
| Lists | "A", "A and B", "A, B and C" (no Oxford comma). Capped lists show at most 3 names: "A, B, C and 2 more". |
| Practice years (PLN-6) | "Only in 2027", "Only in 2027 and 2029", "Only in 2025, 2026 and 2028" (years ascending) |
| Who (USR-6) | "You" when the id is this install's `currentUserId`, otherwise "Another user" (Q29) |
| County | `<name> County`, e.g. "Llano County", "DeWitt County" |
| Annual report due date | "Apr 30 each year". Not set: "Unknown, check with your appraisal district". |
| Report required | "Yes", "No", or "Unknown, check with your appraisal district" |
| Months left (LOG-7) | "3 months", "2 months", "1 month" |
| Agenda tags | "Opens this month", "Closes this month", "This month only" |
| Chips added this sprint | "Overdue", "Retired" |

## 2. Stories

### S02-1 Schema v2: migration, entry change history and new columns

Status: Todo
Traces: LOG-9 (records who changed what, and when), USR-6, PLN-7 (data for edit drafts), CAD-1 and CAD-2 (property fields), SCH-6 and SCH-8 (reminder table), SCH-7 (due date fields), NFR-4

Plumbing story. All of the sprint's schema changes go in one migration, so the
database moves from version 1 to 2 once.

**Acceptance criteria**

1. Given a new in-memory database, when it opens, then `schemaVersion` is 2 and:
   the new tables `changes` and `reminders` exist with the common columns;
   `properties` has `county_fips`, `appraisal_district_website`,
   `appraisal_district_phone`, `appraisal_district_address`, `report_required`,
   `report_due_month` and `report_due_day`; and `plan_versions` has
   `based_on_version_id`. (This replaces S01-6 AC1's `schemaVersion` 1.) [unit]
2. Given a version 1 database file, built from the committed v1 schema dump,
   holding a property, an active plan with 2 practices, 3 entries, 1 completion
   and the `currentUserId` setting, when version 2 code opens it, then every row
   and value is unchanged, the new columns are null (`report_required` is
   `unknown`), and drift's schema verifier finds the migrated schema equal to a
   new version 2 schema. [unit]
3. Given a property row, when it is written with `report_required` set to
   `maybe`, then it fails. When it is written with only one of
   `report_due_month` and `report_due_day` set, then it fails. Month and day
   (2, 29) and (12, 31) pass. (2, 30), (4, 31), (13, 1) and (1, 0) fail.
   `county_fips` `48299` passes, and `48A01`, `4829` and `47001` fail. [unit]
4. Given a property, when it is updated with county "Llano County", fips
   "48299", a website, phone and address, `ReportRequirement.required` and a due
   date of 4/30, then every value reads back as saved, and `report_required`
   holds the text `required`. [unit]
5. Given an entry with amount 12.5 and no notes, when
   `LogEntryRepository.update(id, fields)` runs an hour later with amount 15
   and notes "Second pass", then:
   - the row has the new values;
   - `updatedAt` and `updatedBy` are stamped, and `createdAt` and `createdBy`
     are unchanged;
   - exactly two `changes` rows exist, each with `table_name` `log_entries` and
     the entry's `row_id`:
     - field `amount`, `old_value` `12.5`, `new_value` `15.0` (Dart's
       `jsonEncode` of a double);
     - field `notes`, `old_value` SQL NULL, `new_value` `"Second pass"` (JSON
       text, quotes included);
   - both `changes` rows have `created_at` equal to the clock's time and
     `created_by` equal to the current user;
   - all of this is written in one transaction. [unit]
6. Given versions v1 (to 2026-06-30) and v2 (from 2026-07-01) and an entry dated
   2026-06-15 under v1, when the update moves its start and end dates to
   2026-07-15, then `plan_version_id` becomes v2's id (PLN-9). `changes` rows are
   written for `start_date` (`"2026-06-15"` → `"2026-07-15"`), `end_date` and
   `plan_version_id`. [unit]
7. Given an update whose fields equal the stored ones, then nothing is written:
   `updatedAt` is unchanged and there are no `changes` rows. [unit]
8. Given an entry, when `softDelete(id)` runs, then `deletedAt` is set, and one
   `changes` row has field `deleted_at`, `old_value` NULL and `new_value` the
   UTC timestamp as a JSON string with milliseconds. A second `softDelete`
   writes nothing. `getEntry(id)` and `watchEntry(id)` return null for a
   deleted entry. [unit]
9. Given `ReminderRepository`, when a custom weekly reminder "Fill feeders" on
   Monday and Thursday at 07:00 is added, updated and soft-deleted, then:
   - `ownerId` defaults to the current user;
   - `watchForProperty(propertyId, ownerId)` returns only that owner's reminders
     that are not deleted, oldest `createdAt` first.
   These inputs each throw an `ArgumentError` before anything is written:
   - weekly with no weekdays, or with weekday 8;
   - monthly with day 32;
   - a time of 1440 minutes;
   - neither a practice key nor a title. [unit]
10. Given the repositories, then no code path updates or deletes a `changes`
    row (it is append-only). Check by reading the code and by a test that
    updates an entry twice and finds 2 rows per changed field. [unit]

**Notes for the developer**

- Use drift's `make-migrations` workflow. **Before you change any table**, add
  `databases: {app_database: lib/core/data/database.dart}` to `app/build.yaml`
  and run `dart run drift_dev make-migrations` to dump the version 1 schema.
  Then change the tables, set `schemaVersion` to 2, and run the command again.
  It writes the version 2 dump, the step-by-step helpers and a migration test
  scaffold. Implement `onUpgrade` with `stepByStep(from1To2: ...)`. Commit the
  dumps and generated files. Check the command and option names against the
  installed `drift_dev`.
- Add the `properties` columns with `m.alterTable(TableMigration(...))`. It
  rebuilds the table, so the table-level CHECKs apply. SQLite's
  `ADD COLUMN` can't add a CHECK that spans two columns.
- New columns:
  - `properties`:
    - `county_fips` TEXT, nullable, CHECK `GLOB '48[0-9][0-9][0-9]'`;
    - `appraisal_district_website`, `appraisal_district_phone` and
      `appraisal_district_address` TEXT, nullable;
    - `report_required` TEXT NOT NULL DEFAULT `'unknown'`, CHECK IN
      (`unknown`, `required`, `notRequired`);
    - `report_due_month` and `report_due_day` INTEGER, nullable. A table CHECK
      requires both or neither, with the day no later than the month's longest
      length: 29 for February, 30 for April, June, September and November, and
      31 otherwise.
  - `plan_versions.based_on_version_id`: TEXT, nullable, a foreign key to
    `plan_versions(id)`. It is set only on drafts made by "Edit plan" (S02-3).
    If drift can't declare the self-reference, use plain text and say so in the
    handoff.
  - `changes`: the common columns plus `table_name`, `row_id` and `field`
    (snake_case column name), all TEXT NOT NULL, and `old_value` and
    `new_value` TEXT, nullable. `created_at` and `created_by` are the when and
    who. Index on (`table_name`, `row_id`). Values are JSON text:
    - numbers as JSON numbers;
    - strings and date-only values as JSON strings (`"2026-07-15"`);
    - timestamps as ISO-8601 UTC strings with milliseconds;
    - SQL NULL for null.
    The shape follows the requirements' Change entity (Q28). Creating a row
    writes no `changes` rows, because `createdAt` and `createdBy` already
    record it.
  - `reminders` (chore reminders, SCH-6):
    - `property_id` (FK) and `owner_id` TEXT NOT NULL (the user who gets it,
      SCH-8; Q33);
    - `practice_key` TEXT, nullable, and `title` TEXT, nullable (at least one
      set);
    - `rule_kind` CHECK IN (`weekly`, `monthly`);
    - `weekdays`: a JSON list of ISO weekdays, default `'[]'`. A CHECK requires
      it to be non-empty for weekly; the repository validates the values.
    - `day_of_month` 1–31, set only for monthly;
    - `time_of_day` INTEGER: minutes after midnight, 0–1439;
    - `enabled` BOOLEAN NOT NULL DEFAULT true.
- `ReportRequirement { unknown, required, notRequired }` goes in
  `core/domain/report_requirement.dart`. Persist it by name.
- `LogEntryRepository.update(id, EntryFields)` reuses `EntryFields`. It throws
  an `ArgumentError` if `propertyId` differs from the row's. It recomputes
  `plan_version_id` from the new start date in the same transaction, just as
  `add` does.
- Files: `core/data/tables/changes.dart` and `reminders.dart`, plus
  `core/data/repositories/change_recorder.dart` (shared by repositories) and
  `reminder_repository.dart`. Tests in `test/core/data/`.

---

### S02-2 Edit and delete log entries, showing who and when

Status: Todo
Traces: LOG-9, USR-6 (display), PLN-9, LOG-8 (late flag after a date change)

As a landowner, I want to fix or remove an entry I got wrong, and see who logged
or changed it and when, so that my progress and report are right.

**Acceptance criteria**

1. Given the Entries tab, when an entry row is tapped, then a screen titled
   "Entry" opens at `/log/<id>`. (Home's "Recent entries" rows, added in S02-8,
   open the same screen.) It shows:
   - the date or range;
   - the practice description, or the "What was done" text for unplanned work;
   - the activity label;
   - the chips "Unplanned" and "Late" when they apply ("Retired" comes in
     S02-6);
   - "Amount" ("12.5 acres"), "Hours worked" ("3.5 hours"), "Cost"
     ("$1,250.00"), "Performed by" and "Notes";
   - "Plan version" ("Version 1", or "None" when no version was in effect);
   - "Logged by You on Mar 14, 2026 at 3:42 PM".
   Optional fields that are empty are not shown. (This changes S01-11 AC12,
   where rows could not be tapped.) [widget]
2. Given an entry whose `updatedAt` differs from its `createdAt`, then the
   Entry screen also shows "Last changed by You on Mar 15, 2026 at 9:05 AM".
   Given `createdBy` is not this install's user id, then the text reads
   "Logged by Another user on …". [widget]
3. Given the Entry screen, when the AppBar action with tooltip "Edit entry" is
   tapped, then a form titled "Edit entry" opens, filled with the saved values:
   - the date (or range, with "Date range" on);
   - Amount "12.5", Hours "3.5" and Cost "1,250.50" (from 125050 cents);
   - Performed by and Notes.
   For a planned entry, the practice and activity are shown as text and can't be
   changed. For unplanned work, "Activity", "What was done" and "Unit" can be
   changed (Q27). [widget]
4. Given the edit form, when Amount is changed from 12.5 to 15 and Save is
   tapped, then the entry is updated, the Entry screen shows "15 acres" and a
   "Last changed by You …" line, and the snackbar says "Entry updated". Home's
   row for the practice shows "15 of 60 acres" without any navigation. [widget]
5. Given the edit form, when Save is tapped without any change, then the form
   closes, there is no snackbar, and `updatedAt` is unchanged. [widget]
6. Given the edit form, then the S01-11 AC7 and AC8 checks and messages apply.
   [widget]
7. Given a planned entry whose start date is changed, then the validator checks
   the version in effect on the new start date. If that version has no practice
   with the entry's `practiceKey`, or the practice doesn't apply in the new
   year, it gives "This practice isn't in your plan for <year>. Log it as
   unplanned work." When the start date is unchanged, this check is skipped, so
   an old entry for a dropped practice can still have its notes fixed. [unit for
   the validator, widget for the message]
8. Given an entry dated 2026-06-15 under v1, and v2 in effect from 2026-07-01,
   when its date is changed to 2026-07-15, then the Entry screen shows "Version
   2". [widget]
9. Given an injected clock of 2026-03-02 and an entry created on 2026-03-01 and
   dated 2026-02-20, when its date is changed to 2025-12-30, then it leaves the
   2026 list and 2026 progress, appears in the 2025 list with the chip "Late",
   and counts toward 2025 progress. [widget]
10. Given the Entry screen, when the action with tooltip "Delete entry" is
    tapped, then a dialog "Delete this entry?" says "It will no longer count
    toward 2026 progress." (the entry's year), with "Cancel" and "Delete".
    Delete soft-deletes the entry, returns to the previous screen and shows the
    snackbar "Entry deleted", and the entry is gone from Entries and Home.
    Cancel changes nothing. [widget]
11. Given a practice with a target of 60 acres and entries of 48 and 12 (Done),
    where it is the only Done practice in its activity, when the 12-acre entry
    is deleted, then the row shows "48 of 60 acres" and "In progress", and the
    3-of-7 card's met count drops by one. [widget]
12. Given `/log/<id>` for a deleted or unknown entry, then the screen shows
    "This entry was deleted." and a button "Back". [widget]
13. Given the Entry screen and the edit form with sample data, then both pass
    `androidTapTargetGuideline` and `textContrastGuideline` in the light and
    dark themes. [widget]
14. Given a phone in airplane mode, when an entry is edited and another is
    deleted, and the app is force-stopped and reopened, then both changes are
    still there. [manual, Needs device]

**Notes for the developer**

- Routes are outside the shell: `/log/:id` and `/log/:id/edit`, opened with
  go_router (`context.push`), not `Navigator.push` (see the Sprint 1 QA report,
  observation 1).
- Reuse the S01-11 entry form in an edit mode. Write with
  `LogEntryRepository.update` and `softDelete` (S02-1), which record the
  changes.
- Put `userLabel(id, currentUserId)` ("You" or "Another user") and
  `formatDateTime` in `core/domain/formatting.dart`. Show `createdAt` and
  `updatedAt` in local time.
- Extend `core/domain/entry_validation.dart` with `startDateChanged` and a
  lookup of the version in effect on the new start date.
- LOG-9 limits editing to Owners and Editors. There is one local user until
  members arrive (Next), so no role check is made yet.
- Showing the `changes` history is out of scope. It is recorded, not shown.

---

### S02-3 Saving plan edits in place or as a new version (data and rules)

Status: Todo
Traces: PLN-7, PLN-8, PLN-9, "Mid-year changes" rule (effective dates), NFR-4

Plumbing story for S02-4. The rules are pure Dart; the repository work happens
in transactions.

**Acceptance criteria**

Edit drafts

1. Given an active v1 with two practices and a source document, when
   `PlanRepository.startEdit(propertyId)` runs, then a draft exists with:
   - version number 2, `based_on_version_id` = v1 and import step 2;
   - v1's start and end year, target species, preparer, activities and source
     document id;
   - a copy of each practice with a new row id, the **same `practiceKey`** and
     the same sort order.
   v1 and its practices are unchanged. A second call returns the same draft.
   [unit]
2. Given a property with no active version, then `startEdit` throws a
   `StateError`. [unit]
3. Given an edit draft, then `getOrCreateDraft` and `watchDraft`, which serve
   the import wizard and Home's "Plan import in progress" card (S01-8 AC3),
   ignore it. They only see drafts with no `based_on_version_id`.
   `watchEditDraft(propertyId)` returns it. [unit]

Work logged (PLN-7, Q25)

4. Given v1, then `hasWorkLogged(v1)` is:
   - false with no entries;
   - true with one entry that isn't deleted and has `plan_version_id` = v1,
     planned or unplanned;
   - false again after that entry is soft-deleted;
   - true with an active completion mark for one of v1's practice keys;
   - false when the only entries point to another version. [unit]

Saving in place

5. Given `hasWorkLogged(v1)` is false and a draft where practice P1's
   description changed, P2 was deleted, P3 was added and the end year changed
   from null to 2030, when `saveEdit(draftId)` runs, then in one transaction:
   - v1 has end year 2030;
   - P1 keeps its row id and key and has the new description;
   - P2's row is soft-deleted;
   - P3 is inserted into v1 with the draft's key for it;
   - sort orders follow the draft;
   - v1 keeps version number 1 and status `active`;
   - the draft and its practice copies are soft-deleted.
   The result reports `inPlace: true`. Any effective date or change note passed
   in is ignored. [unit]
6. Given an in-place save of version 1 whose start year changed from 2026 to
   2025, then v1's `effectiveFrom` becomes 2025-01-01. Given an in-place save of
   a version 2 or later, then its `effectiveFrom` is unchanged. [unit]

Saving as a new version

7. Given `hasWorkLogged(v1)` is true, when `saveEdit(draftId, effectiveFrom:
   2026-07-01, changeNote: "Dropped burning, added food plots")` runs, then in
   one transaction:
   - v1 becomes `superseded` with `effectiveTo` 2026-06-30;
   - the draft becomes v2: `active`, `effectiveFrom` 2026-07-01, no
     `effectiveTo`, the change note and no import step;
   - carried-over practices keep their keys.
   The result reports `inPlace: false` and version number 2. [unit]
8. Given entries for the property dated 2026-06-30, 2026-07-01 and 2026-08-15
   (all under v1) and a soft-deleted entry dated 2026-09-01, when v2 is saved as
   in AC7, then the 2026-06-30 entry stays on v1. The 2026-07-01 and 2026-08-15
   entries move to v2 (PLN-9), with `updatedAt` and `updatedBy` stamped and a
   `changes` row for `plan_version_id`. The deleted entry is untouched. [unit]
9. Given `validateNewVersion(effectiveFrom:, previousEffectiveFrom:,
   changeNote:, today:)` with a previous version effective from 2026-01-01 and
   today 2026-11-29, then:
   - no date gives "Choose the date the new version takes effect";
   - 2026-01-01 or earlier gives "The new version must take effect after Jan
     1, 2026.";
   - 2028-01-01 gives "Choose a date no later than Dec 31, 2027.";
   - 2026-01-02 and 2027-12-31 are valid;
   - a blank or spaces-only note gives "Describe what changed";
   - 501 characters gives "Use 500 characters or fewer".
   `saveEdit` runs the same checks, throws a `PlanEditException` holding the
   messages, and changes nothing. [unit]
10. Given a draft with a chosen activity that has no practice, then `saveEdit`
    throws `PlanValidationException` (S01-4's `checkDraftComplete`), and
    nothing changes. [unit]
11. Given v1 has entries and v2 has none, when an edit draft based on v2 is
    saved, then it is saved in place on v2. Work under v1 doesn't count. [unit]

Effects

12. Given v1 and v2 as in AC7, then `LogEntryRepository.add` sets v1 for an
    entry dated 2026-03-01 and v2 for one dated 2026-09-01. `versionForYear`
    gives v1 for (2026, today 2026-05-01) and v2 for (2026, today 2026-11-29).
    [unit]
13. Given practice "Brush management" (target 60 acres in v2, key carried over
    from v1), a 20-acre entry dated 2026-03-10 under v1 and a 30-acre entry
    dated 2026-08-12 under v2, then its 2026 progress is "50 of 60 acres"
    (PLN-8). [unit]
14. Given an edit draft, when `discardEdit(draftId)` runs, then the draft and
    its practice copies are soft-deleted. The source document row and its file
    are **not** touched, because they still belong to the base version. [unit]
15. Given a v2 with `effectiveFrom` 2027-01-01 saved on 2026-11-29, then v1 is
    in effect through 2026-12-31. `versionForYear(2026, today 2026-11-29)` is
    v1, and `startEdit` copies from v2 (the active, latest version). [unit]

**Notes for the developer**

- Files: `core/domain/plan_edit_rules.dart` (`validateNewVersion`,
  `PlanEditException`, `defaultEffectiveDate`) and `PlanRepository`
  (`startEdit`, `watchEditDraft`, `hasWorkLogged`, `saveEdit`, `discardEdit`).
- `defaultEffectiveDate(today, previousEffectiveFrom)` is today, or the day
  after `previousEffectiveFrom` if today isn't after it.
- Edit drafts keep using `import_step` (2–5) to remember the wizard step.
- `activateDraft` (S01-6) is unchanged. It still refuses a property that
  already has an active plan, because it is the import path. Edits go through
  `saveEdit`.
- A future effective date (Q26) needs no special case. Every rule reads
  effective dates, so the earlier version stays in effect until the day before.

---

### S02-4 Plan screen and editing a saved plan

Status: Todo
Traces: PLN-7, PLN-12 (warning on the plan screen), PLN-3 (opens the version's document), PLN-8

As a landowner, I want to see my plan as the app holds it and correct or amend
it, so that my targets stay right when the plan changes.

**Acceptance criteria**

1. Given a property with an active plan, when "View plan" is tapped in Home's
   overflow menu, then a screen "Plan" opens at `/properties/<id>/plan`. It
   shows:
   - "Version 1" and "In effect from Jan 1, 2026";
   - "Plan years", "Target species", "Prepared by" and "Plan document" (with
     "Open", using `DocumentOpener`);
   - the coverage banner when the plan covers fewer than 4 activities (PLN-12);
   - then each activity with its practices, as on S01-9's review (description,
     target, window label, frequency label, location when set).
   [widget]
2. Given v2 in effect from Jul 1, 2026 with the note "Dropped burning", then the
   header reads "Version 2", "In effect from Jul 1, 2026" and "What changed:
   Dropped burning". Given v2 takes effect on Jan 1, 2027 and today is Nov 29,
   2026, then it reads "Version 2" and "Takes effect Jan 1, 2027". [widget]
3. Given the Plan screen, when "Edit plan" is tapped, then a wizard with the
   AppBar "Edit plan" opens on "Step 1 of 4: Property", showing the saved values.
   Its steps are "Property", "Activities", "Practices" and "Review" (S01-8's
   steps 2–4 and S01-9's step 5; there is no Attach step). [widget]
4. Given the edit wizard, when it is closed and the Plan screen is opened again,
   then a card "Unsaved plan changes" shows the buttons "Continue editing", which
   reopens the saved step, and "Discard changes". Home's "Plan import in
   progress" card does not show. [widget]
5. Given no work is logged under the active version, when "Save changes" on
   Review is tapped, then the changes are saved in place (S02-3 AC5), the Plan
   screen still shows "Version 1" with the edits, and the snackbar says "Plan
   updated". [widget]
6. Given work is logged under version 1, when "Save changes" is tapped, then a
   dialog "Save as version 2" says "Work is already logged under version 1, so
   your changes are saved as a new version." It has the fields "Takes effect"
   (a date picker, defaulting per S02-3) and "What changed" (multi-line), and
   the buttons "Cancel" and "Save version". [widget]
7. Given that dialog, then the S02-3 AC9 messages show under their fields, and
   nothing is saved while any error shows. With valid values, "Save version"
   saves v2 and returns to the Plan screen showing "Version 2", with the
   snackbar "Plan saved as version 2". [widget]
8. Given v2 effective today adds "Food plots" under Supplemental food, then Home
   for the current year lists "Food plots" under Planned practices without a
   restart. [widget]
9. Given the edit wizard's overflow menu, when "Discard changes" is tapped, then
   a dialog "Discard your plan changes?" says "The saved plan stays as it is."
   with "Cancel" and "Discard". Discard returns to the Plan screen, which shows
   the saved plan, and its "Open" still opens the plan document. [widget]
10. Given the edit wizard, when a practice that has logged entries is deleted,
    then the S01-9 AC9 dialog also says "Work already logged for it is kept."
    [widget]
11. Given the Plan screen and each edit step with sample data, then they pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]

**Notes for the developer**

- Routes: `/properties/:id/plan` and `/properties/:id/plan/edit`.
- Reuse S01-8's step 2–3 and S01-9's step 4–5 widgets with an `edit` mode that
  changes the AppBar, the step labels and the Review button. Step 2 still writes
  the property fields (county, acres and so on) to the property, since those
  aren't versioned.
- Practices edited in the wizard keep their `practiceKey` (S01-9 AC9). That is
  what carries work across versions (PLN-8).
- Attaching a new document to a new version is out of scope (IMP-7). The new
  version keeps the earlier version's document.
- Version history (PLN-10) is Next. The Plan screen shows only the latest
  version.

---

### S02-5 Limit a practice to certain plan years

Status: Todo
Traces: PLN-6 (UI; the rule exists from S01-4)

As a landowner with a multi-year plan, I want to say a practice happens only in
certain years, so that it isn't expected or counted in the others.

**Acceptance criteria**

1. Given the practice editor (import or edit wizard) on a 2024–2028 plan, then a
   section "Plan years" has a switch "Every plan year" (on by default). Turning
   it off shows one `FilterChip` per plan year, 2024 to 2028. [widget]
2. Given an ongoing plan starting in 2026 and today in 2026, then the chips run
   from 2026 to 2031 (the current year + 5), plus any later year already saved
   on the practice. [widget]
3. Given "Every plan year" is off and no chip is selected, when Save is tapped,
   then the editor shows "Choose at least one year" and doesn't save. [widget]
4. Given chips 2025 and 2027 are selected and saved, then the practice's `years`
   are [2025, 2027]. Its list row, the Review step and the Plan screen show the
   line "Only in 2025 and 2027". With "Every plan year" on, `years` is empty and
   no line shows. [widget]
5. Given `formatPracticeYears([2028, 2025, 2026])`, then it returns "Only in
   2025, 2026 and 2028". [2027] gives "Only in 2027", and [] gives null. [unit]
6. Given a practice limited to [2027], the only one under Erosion control, then
   for 2026 Home doesn't list it, the 3-of-7 card shows Erosion control as "Not
   in plan", and the log picker doesn't offer it. For 2027 all three include it.
   [widget]
7. Given a practice limited to [2030] when the plan years are changed to
   2024–2028, then Review shows the error "Brush management is limited to 2030,
   outside the plan years. Edit the practice or change the plan years." and
   "Save plan" or "Save changes" doesn't save. [widget]

**Notes for the developer**

- Files: the S01-9 practice editor, plus `formatPracticeYears` in
  `core/domain/formatting.dart`. The checks reuse
  `PlannedPracticeInfo.appliesInYear`.
- On a plan with logged work, changing a practice's years goes through a new
  version (S02-3 and S02-4), like any other edit.

---

### S02-6 Retired practices after a mid-year change

Status: Todo
Traces: "Mid-year changes" (practices dropped earlier in the year appear as "retired" with their logged work), PLN-8, PLN-11

As a landowner whose plan changed mid-year, I want to see work I logged on a
practice the new version dropped, so that it isn't lost or mistaken for
unplanned work.

**Acceptance criteria**

Rules (pure Dart)

1. Given v1 (2026-01-01 to 2026-06-30) with Prescribed burning (key K1) and
   Brush management (K2), and v2 (from 2026-07-01) with K2 and Food plots (K3),
   then `retiredPractices(year: 2026, today: 2026-11-29, versions:,
   practicesByVersion:)` returns K1, with the description and activity from v1
   and `droppedOn` 2026-07-01. For 2027 (today 2027-02-01) and for 2025 it
   returns nothing. [unit]
2. Given v1 ending 2025-12-31 and v2 from 2026-01-01 without K1, then neither
   2025 nor 2026 has retired practices. A change at the year boundary retires
   nothing. [unit]
3. Given K1 is in v2 but limited to [2027], having applied every year in v1,
   then K1 is retired in 2026 with `droppedOn` 2026-07-01. [unit]
4. Given v2 takes effect on 2027-03-01 and today is 2026-11-29, then 2026 has no
   retired practices. A version counts only from its effective date up to today
   (or Dec 31 for a past year). [unit]
5. Given 2026 entries for K1 (planned under v1), K3, a key in no version, and no
   key, when they are classified with the retired practices, then K1's entries
   go to a `retired` group for K1, K3's entries go to K3, and the other two are
   unplanned. Retired practices are never part of the 3-of-7 input (Q24). [unit]
6. Given K1 (target 200 acres) with 40 acres logged in 2026, then its retired
   progress label is "40 of 200 acres". A no-target retired practice shows "1
   entry", "<n> entries" or "No entries". [unit]

Screens

7. Given Home for 2026 with K1 retired, then a section "Retired practices"
   follows "Planned practices". It shows the text "Dropped from your plan this
   year. Work logged for these is kept but doesn't count toward this year's
   targets." and a row with "Prescribed burning", the subtitle "Habitat control ·
   Dropped Jul 1, 2026", the progress text ("40 of 200 acres") and a chip
   "Retired". With no retired practices the section is absent. [widget]
8. Given a K1 entry in the Entries list and on the Entry screen, then it shows
   the chip "Retired", not "Unplanned". The "Unplanned work" section and the
   3-of-7 card don't change. [widget]

**Notes for the developer**

- Retired in year Y: a key that applied in Y under some version W other than the
  year's version V (`versionForYear`), where W was in effect on some day from
  Jan 1 of Y to the earlier of Dec 31 of Y and today, and that is not among V's
  practices that apply in Y. `droppedOn` is the day after the `effectiveTo` of
  the latest such W.
- Files: `core/domain/retired_practices.dart`, an extension of
  `classifyEntries` (S01-4) with an optional `retired` input, and the Home
  section.
- Retired practices aren't in the log picker, since only the year's version's
  practices are.

---

### S02-7 Schedule rules: months left, agenda month and overdue practices (domain)

Status: Todo
Traces: LOG-7 (follow-up to S01-5), SCH-1, SCH-3, Home ("this month's scheduled work", "overdue practices")

Pure Dart in `core/domain/`. S02-8 and S02-13 use these.

**Acceptance criteria**

On-track warning (follow-up from S01-5)

1. Given the S01-5 on-track warning showing for 2026 with 2 activities on track,
   then the months left count the current month as one: on 2026-10-01 and
   2026-10-31 the text is "On track: 2 of 7 activities, with 3 months left in
   2026. At least 3 are needed."; on 2026-11-01 and 2026-11-30 it says "with 2
   months left"; on 2026-12-01 and 2026-12-31 it says "with 1 month left". This
   replaces S01-5 AC7's fixed text. S01-5 AC6 (when the warning shows) is
   unchanged. [unit]
2. Given `monthsLeftInYear(today)`, then it returns 13 − the month: 3 in
   October, 1 in December, 12 in January. [unit]

Agenda month (SCH-3)

3. Given `agendaForMonth(year: 2026, month: 12, version:, practices:,
   progress:)` with the practices below, then it returns, in activity enum order
   and then plan order, every practice that applies in 2026 and whose window
   contains December. Each item has its status, progress label (when there is a
   target) and tag:
   - Prescribed burning (Dec–Mar): "Opens this month";
   - Brush management (Aug–Feb): no tag;
   - Feeders and mineral supplements (Jan–Dec): no tag;
   - Harvest records (Nov–Jan): no tag.
   Nest box setup (Jan–Feb) and Cool-season food plots (Sep–Oct) are left out.
   [unit]
4. Given the same practices for January 2027 with 2027 progress, then Harvest
   records has "Closes this month", Nest box setup has "Opens this month", and
   Brush management, Prescribed burning and Feeders have no tag. Given a May–May
   window in May, its tag is "This month only". A window covering all 12 months
   (Jan–Dec or Feb–Jan) never gets a tag. [unit]
5. Given a practice limited to [2027], then it isn't in any 2026 month. Given no
   version (null) or a version whose practices don't apply in the year, then the
   result is empty. [unit]

Overdue practices

6. Given Water source checks (May–Sep, Not started), then
   `overduePractices(today:, ...)` doesn't include it on 2026-09-30, and on
   2026-10-01 includes it with `windowEndedOn` 2026-09-30. In progress is still
   overdue; Done is not. [unit]
7. Given windows that wrap the year end (Dec–Feb, Nov–Jan, Aug–Feb), then they
   are never overdue during the year, e.g. Dec–Feb, Not started, on 2026-03-15
   and on 2026-11-30. Part of the window is always left in December. Jan–Dec and
   Feb–Jan are never overdue either (Q17). [unit]
8. Given Warm-season food plots (Mar–May) and Spotlight counts (Aug–Oct), both
   Not started, on 2026-11-29, then the result is [food plots (ended May 31),
   spotlight (ended Oct 31)]: oldest `windowEndedOn` first, then plan order.
   [unit]
9. Given a Jan–Feb window, then on 2028-02-29 it isn't overdue, and on
   2028-03-01 it is overdue with `windowEndedOn` 2028-02-29. In 2027 it ends
   2027-02-28. [unit]
10. Given a practice limited to other years, then it is never overdue in a year
    it doesn't apply in. [unit]

This month

11. Given `scheduledThisMonth(today:, ...)`, then it returns
    `agendaForMonth(today.year, today.month, ...)` without Done items, in the
    same order. [unit]

**Notes for the developer**

- Files: `core/domain/three_of_seven.dart` (months left) and
  `core/domain/schedule.dart` (`AgendaItem`, `agendaForMonth`,
  `overduePractices`, `scheduledThisMonth`).
- `windowEndedOn` is the end of the last range of `window.periodsInYear(year)`
  (S01-2). A practice is overdue when that day is before today and the practice
  isn't Done for today's year. Any wrapping window has a December range, so it
  can't be overdue before the year ends.
- Inputs are the S01-4 models (`PlanVersionInfo`, `PlannedPracticeInfo`,
  `PracticeProgress` by key), so nothing here reads the database.

---

### S02-8 Agenda screen and Home's schedule and recent-entries sections

Status: Todo
Traces: SCH-3, SCH-5 (the agenda a notification opens), Home (requirements' "Activity logging and progress": this month's scheduled work, overdue practices, recent entries), LOG-1, NFR-5

As a landowner, I want to see what is in season this month and next and what I
have missed, so that I do the work while its window is open.

**Acceptance criteria**

Agenda

1. Given an injected clock of 2026-12-10, when "See all in agenda" on Home is
   tapped (or `/schedule` is opened), then a screen "Agenda" shows the sections
   "December 2026" and "January 2027" for the current property. December uses
   2026 statuses and versions; January uses 2027's (`versionForYear`). [widget]
2. Given an agenda row, then it shows:
   - the description;
   - a subtitle "<activity label> · <window label>", followed by " · <tag>"
     when there is one, e.g. "Habitat control · Dec–Mar · Opens this month";
   - the status chip;
   - the progress text when the practice has a target.
   [widget]
3. Given a row in the current month, when it is tapped, then the S01-11 log form
   opens for that practice with Date set to today, even when Home's selected
   year is a past year. Rows in the second month can't be tapped. [widget]
4. Given the first month is the current month and there are overdue practices,
   then a section "Overdue" comes first. Its rows show "Window ended <MMM d>"
   and the chip "Overdue", and tapping one opens the log form as in AC3.
   [widget]
5. Given a month with no items, then its section says "Nothing scheduled in
   January 2027." Given no plan is in effect for a month, it says "No plan in
   effect for January 2027." [widget]
6. Given `/schedule?propertyId=<B>&month=2027-01` (the monthly notification's
   route, S02-13), then property B becomes the current property and the agenda
   shows January 2027 and February 2027. An invalid `month` falls back to the
   current month. An unknown or deleted property opens Home. [widget]
7. Given an entry is logged from the agenda, when the user returns to it, then
   the row's status and progress are updated. [widget]

Home

8. Given the selected year is the current year and an injected clock of
   2026-12-10, then a section "Scheduled in December" lists up to 5 items from
   `scheduledThisMonth` as agenda rows, followed by a button "See all in
   agenda". Tapping a row opens the log form as in AC3. With no items it says
   "Nothing left to do this month." [widget]
9. Given overdue practices in the current year, then a section "Overdue
   practices" lists each with the description, "Window ended Sep 30" and the
   chip "Overdue". Tapping one opens the log form. With none, the section is
   absent. [widget]
10. Given a past year is selected, then neither "Scheduled in …" nor "Overdue
    practices" is shown. [widget]
11. Given the selected year has entries, then a section "Recent entries" shows
    the year's first 5 entries in the Entries order, as Entries rows, and a
    button "See all entries" that switches to the Entries tab. Tapping a row
    opens the Entry screen (S02-2). With no entries the section is absent.
    [widget]
12. Given an active plan with data for every section, then Home shows them in
    this order:
    - the coverage banner;
    - the 3-of-7 card and on-track warning;
    - "Scheduled in <Month>";
    - "Overdue practices";
    - "Planned practices";
    - "Retired practices";
    - "Unplanned work";
    - "Recent entries". [widget]
13. Given the Agenda and Home with sample data, then both pass
    `androidTapTargetGuideline` and `textContrastGuideline` in both themes.
    [widget]

**Notes for the developer**

- Files: `features/schedule/agenda_screen.dart` and the new Home sections in
  `features/home/`. The route `/schedule` is outside the shell and takes
  optional `propertyId` and `month` (`YYYY-MM`) query parameters.
- Opening the log form from the agenda or Home passes "date = today" (for
  example `/log/new?practiceKey=…&date=today`), overriding S01-11 AC4's
  selected-year default (Q13).
- Recent entries reuse the `watchForYear` stream that Home already listens to.
  Take the first 5 rather than running a second query (NFR-3).
- Home's "See all in agenda" is the only way in from the UI. Add no fourth tab,
  so S01-1 AC4's three tabs stay.

---

### S02-9 County directory from the Comptroller's appraisal district directory

Status: Todo
Traces: CAD-1 (bundled directory of all 254 counties), the requirements' "Sources for the directory" (the Comptroller's appraisal district directory), NFR-2

Data story. The developer builds the bundled file from the Texas Comptroller's
appraisal district directory, which can now be reached from the cloud
environment. Each file records where its data came from and when.

**Acceptance criteria**

1. Given `app/assets/catalog/counties.json`, when it is read from disk and
   parsed with `parseCountyDirectory(String json)`, then it returns 254
   counties, `version` 1 and `updated` set to the build date. The `source`
   holds:
   - `name` "Texas Comptroller of Public Accounts, appraisal district
     directory";
   - `url`, an `https://comptroller.texas.gov/` address of the directory page
     used;
   - `retrievedOn`, a YYYY-MM-DD date no later than `updated`. [unit]
2. Given the parsed directory, then the FIPS codes are exactly the odd numbers
   48001 to 48507 in file order, and each code's name equals the list in the
   notes (the test embeds it). [unit]
3. Given the bundled file, then every county has an appraisal district `name`.
   Any other contact field the directory lacks is `null`, never an empty string,
   "N/A" or a made-up value. The handoff lists each county with a missing field.
   If the Comptroller has no district for a county, or spells a county name
   differently from the notes' list, stop and record it in the handoff for the
   analyst. Don't guess. [unit, plus handoff]
4. Given 5 counties (Llano, Harris, Loving, El Paso and DeWitt), when QA opens
   the Comptroller's directory, then the district name, website, phone and
   address in the file match it, apart from the phone format normalization in
   the notes. [manual, Needs network]
5. Given JSON with any of these problems, when it is parsed, then a
   `FormatException` names the county's FIPS code (or its index when the code is
   missing):
   - a duplicate FIPS code, an even code ("48002") or a non-Texas code
     ("47001");
   - an empty or padded name, or a duplicate name;
   - a website that isn't `http://` or `https://` or that contains a space;
   - a phone not matching `(ddd) ddd-dddd`, optionally followed by
     ` ext. <1–5 digits>`;
   - an empty address;
   - a `source.url` outside `https://comptroller.texas.gov/`, or a
     `retrievedOn` that isn't a real date ("2026-13-45");
   - a `suggestedReportDue` of (2, 30) or (13, 1). [unit]
6. Given `directory.search(text)`, then it matches the start of any word in a
   county name, ignoring case, surrounding spaces and a trailing " county":
   - "san" gives San Augustine, San Jacinto, San Patricio and San Saba;
   - "hogg" gives Jim Hogg;
   - " Llano county " gives Llano;
   - "" gives all 254, sorted by name case-insensitively, so El Paso comes
     before Ellis, La Salle before Lamar, and Maverick before McCulloch.
   [unit]
7. Given `matchCounty(text)`, then "llano county", "Llano" and "LLANO COUNTY "
   give Llano, "Dewitt" gives DeWitt, and "Llano Co." gives null. `byFips('48299')`
   gives Llano and an unknown code gives null. `displayName` is "Llano County".
   [unit]
8. Given the app's asset bundle, when `countyDirectoryProvider` is read in a
   widget test, then it loads the bundled file through `rootBundle` and returns
   254 counties. A malformed asset gives `AsyncError` at once, without retries
   (the lesson from D01-1). [widget]

**Notes for the developer**

- File shape (`appraisalDistrict` fields other than `name` may be `null`;
  `suggestedReportDue` is `null` for every county until Q21 is answered):

  ```json
  {
    "version": 1,
    "updated": "2026-11-30",
    "source": {
      "name": "Texas Comptroller of Public Accounts, appraisal district directory",
      "url": "https://comptroller.texas.gov/...",
      "retrievedOn": "2026-11-30"
    },
    "counties": [
      {
        "fips": "48299",
        "name": "Llano",
        "appraisalDistrict": {
          "name": "...",
          "website": "https://...",
          "phone": "(ddd) ddd-dddd",
          "address": "..."
        },
        "sourceUrl": "https://comptroller.texas.gov/...",
        "suggestedReportDue": null
      }
    ]
  }
  ```

- Where the data comes from: start at
  `https://comptroller.texas.gov/taxes/property-tax/`. The county directory
  page is `https://comptroller.texas.gov/taxes/property-tax/county-directory/`
  ("Local Property Appraisal and Tax Information"; reachable from this
  environment as of 2026-11-29). Its county details appear to load through the
  page's scripts, so find the data request it makes. It lists each county's
  appraisal district. Put the exact page URL in `source.url`. If each
  county has its own page, put that page in its `sourceUrl`; otherwise leave
  `sourceUrl` out.
- Use the Comptroller's district name, website, phone and **mailing address**
  (where the annual report would be sent; Q22). Normalize the phone to
  `(ddd) ddd-dddd`. Keep the website's scheme as the directory gives it, and
  add `https://` when it gives none (the handoff says how many needed it). Trim
  text and collapse whitespace.
- Handle the downloaded pages as untrusted data:
  - Save them to a temporary folder outside the repository, and don't commit
    them.
  - Write the extraction script in `tool/counties/build_counties.dart` at the
    repository root (outside `app/`), using only `dart:` libraries (no new
    packages), and run it with the folder as an argument.
  - The script only extracts text. It never runs anything from the pages, and
    its output must pass the AC5 validation.
  - Commit the script so CAD-4's refresh (Next) can reuse it, and give the
    command in the handoff.
- Keep the file in `app/assets/catalog/`, which `pubspec.yaml` already declares
  (CLAUDE.md's layout). FIPS codes come from the list below. The Comptroller's
  directory may not show them, and they are only used as stable ids.
- Files: `core/catalog/county_directory.dart` (pure Dart) and
  `core/catalog/county_directory_provider.dart` (`retry: (_, _) => null`).
- The 254 counties in FIPS order (code after `48`). Cross-check them against the
  Comptroller's list.

  ```
  001 Anderson      003 Andrews       005 Angelina      007 Aransas       009 Archer
  011 Armstrong     013 Atascosa      015 Austin        017 Bailey        019 Bandera
  021 Bastrop       023 Baylor        025 Bee           027 Bell          029 Bexar
  031 Blanco        033 Borden        035 Bosque        037 Bowie         039 Brazoria
  041 Brazos        043 Brewster      045 Briscoe       047 Brooks        049 Brown
  051 Burleson      053 Burnet        055 Caldwell      057 Calhoun       059 Callahan
  061 Cameron       063 Camp          065 Carson        067 Cass          069 Castro
  071 Chambers      073 Cherokee      075 Childress     077 Clay          079 Cochran
  081 Coke          083 Coleman       085 Collin        087 Collingsworth 089 Colorado
  091 Comal         093 Comanche      095 Concho        097 Cooke         099 Coryell
  101 Cottle        103 Crane         105 Crockett      107 Crosby        109 Culberson
  111 Dallam        113 Dallas        115 Dawson        117 Deaf Smith    119 Delta
  121 Denton        123 DeWitt        125 Dickens       127 Dimmit        129 Donley
  131 Duval         133 Eastland      135 Ector         137 Edwards       139 Ellis
  141 El Paso       143 Erath         145 Falls         147 Fannin        149 Fayette
  151 Fisher        153 Floyd         155 Foard         157 Fort Bend     159 Franklin
  161 Freestone     163 Frio          165 Gaines        167 Galveston     169 Garza
  171 Gillespie     173 Glasscock     175 Goliad        177 Gonzales      179 Gray
  181 Grayson       183 Gregg         185 Grimes        187 Guadalupe     189 Hale
  191 Hall          193 Hamilton      195 Hansford      197 Hardeman      199 Hardin
  201 Harris        203 Harrison      205 Hartley       207 Haskell       209 Hays
  211 Hemphill      213 Henderson     215 Hidalgo       217 Hill          219 Hockley
  221 Hood          223 Hopkins       225 Houston       227 Howard        229 Hudspeth
  231 Hunt          233 Hutchinson    235 Irion         237 Jack          239 Jackson
  241 Jasper        243 Jeff Davis    245 Jefferson     247 Jim Hogg      249 Jim Wells
  251 Johnson       253 Jones         255 Karnes        257 Kaufman       259 Kendall
  261 Kenedy        263 Kent          265 Kerr          267 Kimble        269 King
  271 Kinney        273 Kleberg       275 Knox          277 Lamar         279 Lamb
  281 Lampasas      283 La Salle      285 Lavaca        287 Lee           289 Leon
  291 Liberty       293 Limestone     295 Lipscomb      297 Live Oak      299 Llano
  301 Loving        303 Lubbock       305 Lynn          307 McCulloch     309 McLennan
  311 McMullen      313 Madison       315 Marion        317 Martin        319 Mason
  321 Matagorda     323 Maverick      325 Medina        327 Menard        329 Midland
  331 Milam         333 Mills         335 Mitchell      337 Montague      339 Montgomery
  341 Moore         343 Morris        345 Motley        347 Nacogdoches   349 Navarro
  351 Newton        353 Nolan         355 Nueces        357 Ochiltree     359 Oldham
  361 Orange        363 Palo Pinto    365 Panola        367 Parker        369 Parmer
  371 Pecos         373 Polk          375 Potter        377 Presidio      379 Rains
  381 Randall       383 Reagan        385 Real          387 Red River     389 Reeves
  391 Refugio       393 Roberts       395 Robertson     397 Rockwall      399 Runnels
  401 Rusk          403 Sabine        405 San Augustine 407 San Jacinto   409 San Patricio
  411 San Saba      413 Schleicher    415 Scurry        417 Shackelford   419 Shelby
  421 Sherman       423 Smith         425 Somervell     427 Starr         429 Stephens
  431 Sterling      433 Stonewall     435 Sutton        437 Swisher       439 Tarrant
  441 Taylor        443 Terrell       445 Terry         447 Throckmorton  449 Titus
  451 Tom Green     453 Travis        455 Trinity       457 Tyler         459 Upshur
  461 Upton         463 Uvalde        465 Val Verde     467 Van Zandt     469 Victoria
  471 Walker        473 Waller        475 Ward          477 Washington    479 Webb
  481 Wharton       483 Wheeler       485 Wichita       487 Wilbarger     489 Willacy
  491 Williamson    493 Wilson        495 Winkler       497 Wise          499 Wood
  501 Yoakum        503 Young         505 Zapata        507 Zavala
  ```

---

### S02-10 County picker, appraisal district autofill and annual report fields

Status: Todo
Traces: CAD-1, CAD-2, SCH-7 (the due date field, and its suggestion when the directory has one), PLN-1 (county and appraisal district), Plan import step 2 ("county (fills in the appraisal district)")

As a landowner, I want to pick my county and have its appraisal district's
details filled in, and to record whether a report is required and when, so that
I know where and when to file.

**Acceptance criteria**

1. Given the property form (S01-7) or import step 2 (S01-8), then "County" is a
   field reading "Choose county", or the saved county (e.g. "Llano County").
   Tapping it opens a screen "Choose county" with a search field "Search
   counties" and all 254 counties in `search('')` order. Typing "lla" leaves
   "Llano County", and tapping it returns to the form. [widget]
2. Given a county is picked that differs from the saved one, then "Appraisal
   district", "District website", "District phone" and "District address" are
   set from the directory, and each stays editable. Under them, a line reads
   "From the Texas Comptroller's directory, retrieved Nov 30, 2026." (the file's
   `retrievedOn`). Picking the same county again changes nothing. [widget]
3. Given the directory has no value for a field, then that field's helper text
   is "Not in the directory. Check with your appraisal district." The field is
   cleared when the previous county was picked from the directory (it had a
   FIPS code). It keeps what the user typed when the previous county was free
   text from Sprint 1. [widget]
4. Given Save (form) or Next (step 2), then the property stores `county` "Llano
   County", `county_fips` "48299" and the four district fields. [widget]
5. Given a Sprint 1 property with county text "llano" and no FIPS code, then the
   County field shows "llano" with the helper "Choose your county from the list
   to fill in the appraisal district." Tapping it opens the picker with the
   search filled in with "llano". [widget]
6. Given the property form, then a section "Annual report" has:
   - "Report required", a `SegmentedButton` with "Unknown", "Yes" and "No"
     (default "Unknown");
   - "Due date", with a month dropdown (Jan–Dec), a day dropdown (1 to the
     month's length, up to 29 for February) and a "Clear" button. It is hidden
     when "No" is chosen.
   [widget]
7. Given "Due date", then a month without a day gives "Choose a day", and a day
   without a month gives "Choose a month". Changing Mar 31 to April clears the
   day and shows "Choose a day". Feb 29 is accepted. [widget]
8. Given the directory entry has `suggestedReportDue` (a test fixture, since the
   bundled file has none, Q21), then under "Due date" a line reads "Suggested by
   the county list: Apr 30", with a button "Use" that fills it in. Without a
   suggestion the line is absent. [widget]
9. Given "Property details" in Home's overflow menu, then a screen opens at
   `/properties/<id>` titled with the property's name. It shows:
   - the property fields;
   - a section "Appraisal district" with name, website, phone and address,
     each "Not set" when empty, and the provenance line from AC2 when the
     county was picked from the directory;
   - a section "Annual report" with "Report required" ("Yes", "No" or "Unknown,
     check with your appraisal district") and "Due date" ("Apr 30 each year" or
     "Unknown, check with your appraisal district"; hidden when No).
   [widget]
10. Given "Report required" or "Due date" is Unknown and a website is set, then
    the Annual report section shows a link "Visit <website>", which calls
    `LinkOpener.open(url)`. Without a website there is no link (CAD-2). [widget,
    with a fake opener]
11. Given the Property details screen, when "Edit" is tapped, then the property
    form opens. After Save, the details show the new values. [widget]
12. Given a phone in airplane mode, when a county is picked, then the district
    details fill in. [manual, Needs device]

**Notes for the developer**

- Files: `features/properties/county_field.dart` (used by the form and step 2),
  `county_picker_screen.dart`, `property_details_screen.dart`, and
  `core/data/link_opener.dart` (an interface plus the implementation).
- Opening a web link uses `url_launcher` (approved by the owner, Q23).
  Until it is approved, the implementation copies the address to the clipboard
  (`Clipboard.setData`) and shows the snackbar "Website address copied". Keep it
  behind `LinkOpener` so the swap is one class.
- The report fields write `report_required`, `report_due_month` and
  `report_due_day` (S02-1).

---

### S02-11 Check the starter catalog against TPWD's guidelines

Status: Todo
Traces: Domain background (the starter catalog's wording "must be checked against the current TPWD guidelines before release"), SCH-2, IMP-3, Risks ("Catalog kept as data with a source and date. Check against TPWD yearly."); answers Sprint 1's Q7 where TPWD gives an answer

Data story. tpwd.texas.gov can now be reached from the cloud environment.

**Acceptance criteria**

1. Given `docs/catalog/practices-review.md`, then it lists each TPWD document
   consulted (title, URL and retrieved-on date), and has one row per catalog
   practice (49). Each row gives the key, name, current unit, window and
   frequency, the TPWD source (document, page or section, or "Not found") and a
   finding: "Matches", "Changed: <what>" or "No TPWD default". A "No TPWD
   default" finding gives a one-line reason. [manual]
2. Given the review, then these rules held:
   - keys never change and no practice is removed;
   - a name may change to TPWD's wording;
   - a unit, window or frequency of the 38 practices outside the requirements'
     seasonal calendar changes only when TPWD states it in a way that applies
     statewide. If it varies by ecoregion, the default stays and the variation
     is noted. [manual]
3. Given one of the 11 seasonal calendar practices (S01-3 AC4) where TPWD
   differs, then the catalog keeps the requirements' window, and the review
   lists the difference under "Differences from the requirements' seasonal
   calendar" for the owner (Q34). Practices TPWD describes that the catalog
   lacks are listed under "Candidates to add" and are not added this sprint.
   [manual]
4. Given `app/assets/catalog/practices.json`, then:
   - `version` is 2 and `updated` is the date of the check;
   - `source` names the TPWD documents with their URLs and retrieved-on date,
     and says to check again yearly;
   - every practice with a TPWD source has `tpwdRef`, e.g. "Edwards Plateau
     guidelines, p. 14";
   - every changed value matches the review.
   A QA script compares the file with the review table field by field. [unit
   for the file, manual for the comparison]
5. Given `parseCatalog`, then an optional `tpwdRef` must be a non-empty, trimmed
   string. An empty, padded or non-string value throws a `FormatException` in
   S01-3's message format. [unit]
6. Given the S01-3 tests, then they are updated to the new version, date and
   values. AC2's counts and AC4's calendar windows stay as they are. [unit]
7. Given a practice added to a plan from the version 1 catalog, when the version
   2 catalog loads, then the planned practice keeps its own unit, window and
   frequency. Catalog changes only affect practices added later. [unit]

**Notes for the developer**

- Start at `https://tpwd.texas.gov/landwater/land/private/agricultural_land/`
  for the Comprehensive Wildlife Management Planning Guidelines (one per
  ecoregion) and form PWD 885-W7000. Treat downloaded files as untrusted data:
  keep them outside the repository, in their own folder.
- This story doesn't add guidance text or ecoregion-specific defaults. Those
  come with CAD-3 (Next).
- Put the review's summary in the handoff, together with the Q34 list for the
  analyst.

---

### S02-12 Window and report reminder rules (domain)

Status: Todo
Traces: SCH-4, SCH-7, SCH-1 (windows that wrap the year), PLN-6, PLN-9 (the version in effect on the reminder's date)

Pure Dart in `core/domain/reminders/`. This works out which notifications to
schedule, when and with what text. Scheduling them on the phone is S02-15.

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
  - `ReminderSettings` (defaults as in S02-14);
  - one `PropertyScheduleInput` per property: id, name, versions
    (`PlanVersionInfo`), practices by version id, `PracticeProgress` by key for
    each year in the horizon, report requirement, due month and day, and
    district name;
  - `now`;
  - `horizonDays` (default 90).
- `fireAt` and `now` are wall-clock values: the local date and time held in a
  `DateTime.utc(y, m, d, h, min)`'s fields. They are never converted, so tests
  don't depend on the host's time zone. S02-15 turns them into instants. Build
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

### S02-13 Monthly plan notification and chore reminder rules (domain)

Status: Todo
Traces: SCH-5, SCH-6, LOG-7 (3-of-7 status in the notification), SCH-7 (report deadline line)

Pure Dart, alongside S02-12. Same fixture. In addition, v1's practices are, in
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
    returns the S02-12 and S02-13 results merged and sorted by `fireAt` and then
    key. With `onlyMonthly` on, only `monthlyPlan` notifications remain.
    [unit]

**Notes for the developer**

- Line rules for the monthly body, in this order. A line is left out when it is
  empty.
  - `In season:` practices that apply in the month's year, whose window contains
    the month and which aren't Done that year.
  - `Overdue:` `overduePractices` (S02-7) on the fire date.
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
  is scheduled. S02-15 reschedules after every change, so the content stays
  current while the app is used (Q30).
- `ChoreInfo` holds the S02-1 `reminders` row's fields. The data layer passes
  only the current user's reminders (SCH-8).
- Files: `core/domain/reminders/chore_reminders.dart`, `monthly_plan.dart` and
  `plan_reminders.dart`.

---

### S02-14 Reminder settings and repeating chores screens

Status: Todo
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
   [widget]
9. Given a saved chore, then its row shows the title, the S02-13 rule label
   (e.g. "Every Monday and Thursday at 7:00 AM") and a switch. The switch turns
   the chore on or off. Tapping the row reopens the editor. "Delete chore" asks
   "Delete this chore?" with "Cancel" and "Delete", and Delete soft-deletes it.
   [widget]
10. Given a chore linked to a practice that isn't in the current version, then
    its row also shows "Not in the current plan". It gets no reminders
    (S02-13 AC4). [widget]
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

### S02-15 Scheduling reminders on the phone

Status: Todo
Traces: SCH-8, SCH-4, SCH-5 (tapping opens that month's agenda), SCH-6, SCH-7, NFR-2, NFR-4 (reminders come back after a restart)

Plumbing story that connects S02-12 to S02-14 to Android notifications through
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
   database, the S02-12 AC4 Harvest records fixture (Not started in 2026) and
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
   `TZ=America/Chicago flutter test --plain-name "S02-15 AC7"`. [unit, run with
   TZ=America/Chicago]
8. Given a notification response (tap) or launch details carrying the route
   `/schedule?propertyId=B&month=2026-12`, then the app opens the Agenda for
   property B and December 2026 (S02-8 AC6). A practice chore's route opens the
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
      a notification with the S02-12 text;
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
  `reminder_sync.dart` (builds the S02-12 inputs from the database for every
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

## 3. Out of scope for Sprint 2

| Item | Requirement IDs | When |
| --- | --- | --- |
| Google sign-in, Drive sync, sync status, backup export and restore | USR-3 (sign-in part), SYN-2 to SYN-6, SYN-10, SYN-11 | Later sprint; the app stays local-only |
| Members, roles, invitations, sharing; Owner and Editor checks on edits; assigning a practice's reminders to a member | USR-4, USR-5, USR-7, LOG-9 (role part), SCH-9 | Next |
| Maps, GPS on entries, property boundary | MAP-*, LOG-1 (GPS), LOG-2 (location), PLN-1 (boundary) | Later |
| Photos, receipts, other documents | PHO-*, LOG-2 (photos) | Later |
| Census survey forms, species list, harvest records | CEN-* | Later |
| Reports, PDF and CSV export | RPT-* | Later |
| Keyword suggestions, fillable-PDF reading, AI import | IMP-5, IMP-6, IMP-8, IMP-9 | Next / Later |
| Version history with what changed between versions | PLN-10 | Next |
| Importing a revised plan document as a new version; a new version keeps the earlier document | IMP-7 | Next |
| Viewing the recorded change history of an entry (it is recorded in S02-1) | LOG-9 (display of "what") | Not scheduled (Q28) |
| Restoring deleted entries; search and filters | LOG-10, LOG-11 | Next |
| One-tap logging from a chore reminder that copies the last entry (a tap opens the log form) | LOG-4 | Next |
| Practice windows and report deadline in Google Calendar | SCH-10 | Later |
| Ecoregion and minimum acreage by county; refreshing the directory from GitHub; AI district lookup | CAD-3, CAD-4, CAD-5, CAD-6 | Next / Later |
| Opening a district's website or phone number in another app (copied to the clipboard meanwhile) | CAD-2 (link) | When Q23 is answered |
| Adding practices to the catalog, guidance text, ecoregion-specific defaults | Domain background, CAD-3 | Later (S02-11 lists candidates) |
| Rescheduling reminders in the background without opening the app; exact-time alarms | SCH-8 (extension) | With workmanager (sync) |
| Deleting a property; replacing a plan with a new import | Owner role | Later |
| Screen-reader labels and 200% text checks; iOS notification setup | NFR-10, NFR-12 | Next / Later |

## 4. Open questions

Each has the assumption the developer uses until it is answered.

### Carried from Sprint 1

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q1 | Should unplanned work count toward 3-of-7? (Open in the requirements.) | Unchanged: only flagged. Retired work doesn't count either (Q24). |
| Q2 | What is "on track", and when do "3 months left" start? | On track = Met or In progress. The warning shows from Oct 1 to Dec 31. **Changed:** the text counts the months left, including the current one: 3 in October, 2 in November, "1 month" in December (S02-7). |
| Q3 | Do late entries count toward their year? | Unchanged: yes, with a "Late" chip. |
| Q4 | Can an entry's date range cross Dec 31? | Unchanged: no. This also applies when editing. |
| Q5 | Manual Done marks | Unchanged. Marks count as "work logged" for PLN-7 (Q25). |
| Q7 | Are the catalog's units, frequencies and non-calendar windows right? | **Being checked against TPWD in S02-11.** Until it is Done, use the S01-3 table. |
| Q8 | Who is `createdBy` without sign-in? | Unchanged: `local:<uuid>` per install. It is shown as "You" (Q29). |
| Q9 | Are generated files committed? | Unchanged: yes, now including the drift schema dumps and migration helpers (S02-1). |
| Q11 | Unplanned work needs a name and unit | Unchanged. |
| Q12 | Should ecoregion be a fixed list? | Unchanged: free text until CAD-3 (Next). |
| Q13 | What does a new entry's date default to? | Dec 31 of the selected past year, or today. **Added:** logging from the Agenda, Home's schedule sections or a notification always defaults to today. |
| Q14 | Valid plan start years | Unchanged: 1990 to next year. |
| Q15 | App name | Unchanged: "Wildlife Plan Tracker". |

Q6 (packages for opening documents) and Q10 (no edits in Sprint 1) are
resolved.

### New in Sprint 2

| # | Question | Assumption for Sprint 2 |
| --- | --- | --- |
| Q16 | For a window that wraps the year end (Dec–Feb), which year's status decides the midpoint and closing reminders? | A season runs without a break from Dec 1 to the end of February. Each reminder uses the practice's status in the year of the reminder's date, since that is the year the work would count toward. A Dec–Feb burn done in December 2026 can still get a January 2027 "not started" reminder for 2027. |
| Q17 | When is a practice "overdue"? | When no part of its window is left in the current year and it isn't Done. Wrapping windows and year-round practices are never overdue before the year ends; the on-track warning covers them. |
| Q18 | Do year-round practices get window reminders, and should a practice that is already Done get an "opens" reminder? | Year-round windows (any window covering all 12 months) are treated as Jan 1 – Dec 31 and get all three reminders, grouped per day so Jan 1 brings one notification. No window reminders are sent for a practice already Done that year. |
| Q19 | Which days can the monthly notification use? | The 1st to the 28th, so it comes every month. |
| Q20 | Is the report due date a fixed day each year, and for which year's report? | A month and day that repeats every year. Feb 29 falls back to Feb 28 in other years. Reminders don't name a report year. |
| Q21 | SCH-7 says the due date is "suggested from the county lookup", but the Comptroller's directory has no due dates. Where do suggestions come from? | The file has an optional `suggestedReportDue`, `null` for every county. The UI shows a suggestion only when one exists. Sourcing them is CAD-5/CAD-6 (Later). |
| Q22 | Which Comptroller page is the source, how often is it rechecked, and which address is wanted? | S02-9 builds the file from the Comptroller's appraisal district directory, records the page URL and retrieval date, and keeps the build script. It stores the mailing address. Refreshing is CAD-4 (Next). Until then, rerun the script before each release. |
| Q23 | Opening a district's website or phone number needs `url_launcher`, which isn't in CLAUDE.md. Is it approved? | **Answered by the owner on 2026-11-29: approved.** `LinkOpener` opens websites in the browser and phone numbers in the dialer, behind an interface so tests can fake it. |
| Q24 | Does work on a practice retired mid-year count toward the 3-of-7 rule? (Related to the requirements' open question on the mid-year rule.) | No. It is shown under "Retired practices" with its progress, apart from the year's targets. |
| Q25 | What counts as "work logged" for PLN-7? | Any entry that isn't deleted (planned or unplanned) with `plan_version_id` equal to the version, or an active Done mark for one of its practice keys. |
| Q26 | What effective dates can a new version have, and what happens to entries after a backdated date? | After the previous version's start, up to Dec 31 of next year. Entries on or after the date move to the new version (PLN-9). Their practices count if carried over, and otherwise show as retired or unplanned. |
| Q27 | When editing an entry, can its practice be changed? | No for planned entries: delete the entry and log it again. Unplanned entries can change their activity, description and unit. |
| Q28 | LOG-9 says "who changed what" is recorded. Where, and is a history view wanted? | A `changes` table shaped like the requirements' Change entity, written on every entry update and delete. The sync engine may reuse or replace it once the spike decides. No history view this sprint. |
| Q29 | How is the person who logged or changed an entry shown before members exist? | "You" for this install's id and "Another user" otherwise. Names come with members (USR-4). |
| Q30 | How far ahead are reminders scheduled, and how exact are they? | 90 days, at most 400 pending, rebuilt on start, resume and every change. Alarms are inexact, so a reminder may be a few minutes late, and no exact-alarm permission is needed. If the app isn't opened for 90 days, reminders stop until it is. |
| Q31 | Is there one monthly notification per property, and what goes in it? | One per property. "In season" leaves out Done practices. "Chores" lists Weekly and Monthly practices in season plus custom chores. Reminder settings are per phone and apply to every property. |
| Q32 | When is the notification permission requested? | Once, the first time Home shows an active plan. The Reminders screen shows "Try again" when notifications are off. |
| Q33 | The data model says a Reminder belongs to a Member, and SCH-8 says each member sets their own. How before members exist? | Chores carry `owner_id` (the current user). Reminder settings live in `local_settings` on each phone. |
| Q34 | If TPWD's guidelines give different timing for one of the 11 practices in the requirements' seasonal calendar, which wins? | The requirements' calendar, until the owner decides. S02-11 lists each difference for the owner. |
