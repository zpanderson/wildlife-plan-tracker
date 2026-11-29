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
     - field `amount`, `old_value` `12.5`, `new_value` `15`;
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
      SCH-8; Q36);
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

1. Given the Entries tab or Home's "Recent entries" (S02-8), when an entry row
   is tapped, then a screen titled "Entry" opens at `/log/<id>`. It shows:
   - the date or range;
   - the practice description, or the "What was done" text for unplanned work;
   - the activity label;
   - the chips "Unplanned", "Late" and "Retired" (S02-6) when they apply;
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
  page (probably `.../property-tax/county-directory/`, unverified) lists each
  county's appraisal district. Put the exact page URL in `source.url`. If each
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
- Opening a web link needs `url_launcher`, which isn't in CLAUDE.md (Q23).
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
   calendar" for the owner (Q37). Practices TPWD describes that the catalog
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
- Put the review's summary in the handoff, together with the Q37 list for the
  analyst.

---

<!-- continue -->
