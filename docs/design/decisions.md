# Architecture and design decisions

The decisions every story follows. Each was accepted on the date given; to
change one, the architect proposes a replacement and the owner agrees, and the
old entry is marked "Replaced by Dn" rather than edited.

## Architecture decisions

Accepted on 2026-11-30, from the foundations review
([foundations-review.md](foundations-review.md), section 7). Each entry names
the finding that gives its context.

| # | Decision | Consequences |
| --- | --- | --- |
| D1 | Row ids are UUID v4 made on the phone. A row that is fully named by other ids gets a UUID v5 made from them. Ids are never reused. (F13, F8) | Two phones never clash; the same logical row is the same row everywhere. |
| D2 | Instants are UTC, ISO-8601 text, to the millisecond. Work dates are `YYYY-MM-DD` with no time. A time of day is minutes after midnight beside a date. "Today" is the phone's local date, from one provider. Domain code never reads the clock or the time zone. (F11) | Nothing shifts between phones or zones; every rule is testable. |
| D3 | Shared rows are never hard-deleted. A delete that takes other rows with it gives them all the same `deleted_at`. Restoring clears it on the rows that share it. Files go later, by a sweep. | LOG-10 and sync deletes work the same way. |
| D4 | `created_by` and `updated_by` hold an actor id that never changes and is never rewritten. A member has one or more actor ids. The device id is separate, is not backed up, and is renewed when a database arrives from another phone. (F2) | Sign-in and a second phone need no data rewrite. |
| D5 | Every write to a shared table goes through one write path, which stamps, compares, validates and reports the change. A registry says, per table and column, what is shared, local, derived or set once, and which columns change together. (F1, F5, F9) | Sync, roles and history each attach in one place. |
| D6 | The names of shared tables, columns and enum values are a wire format. They are never renamed or given a new meaning. (F5) | Phones on different versions can exchange changes. |
| D7 | Derived values are worked out by one function each, rerun after anything that affects them. They are not merged and not shown as a user's edit. Today: an entry's plan version; a version's number, status and `effective_to`. (F4) | A merge can't leave them wrong for long. |
| D8 | CHECK constraints state only what is true whoever writes the row and whenever. A constraint over several columns makes those columns one merge group. Shared tables have no UNIQUE constraints. (F5) | The database stays a backstop without blocking a merge. |
| D9 | Migrations: `make-migrations`; one schema change per sprint; one transaction with the foreign key check; a copy of the file first; steps use only versioned schema objects and SQL, do no file or network work, and derive the ids of rows they create. Each version pair gets the interruption tests. (F8) | An upgrade on real data is undoable and the same on every phone. |
| D10 | Layers: `core/domain` is pure Dart. Repositories own tables and return rows. Services own writes across repositories. Screens read rows and write through `…Fields` objects. A feature imports `core/` and itself. Platform plugins sit behind interfaces in `core/platform`. (F10) | New features slot in without touching old ones. |
| D11 | NFR-15: advice is a domain function that returns `Advice` and is only shown. A validation is a domain function called by the form *and* by the repository. Changes from other phones skip validations and rely on D8. (F9) | "Validations block" holds for every writer. |
| D12 | A file's identity is its row id and content hash. Its path is built from checked ids, never read from a row. What a phone holds of a file is local state. Its Drive name is worked out and may change. (F3, F7) | Files survive sync, restore and renames. |
| D13 | Data files have `format` (which parser reads it) and `version` (the data's revision, only going up). Keys are permanent. A downloaded file passes the same parser as the bundled one, which stays the fallback. (F12) | CAD-4 needs no app release and can't break an old app. |
| D14 | Every shared row can name its property directly or through one parent. New shared tables carry `property_id`. (F1) | Each property syncs, and is shared, on its own (USR-5). |

## Owner's decisions

| # | Question | Decision (2026-11-30) | Consequences |
| --- | --- | --- | --- |
| O1 | The app's final application id (F6) | Keep `com.wildlifeplantracker.app`. It never changes. | No reinstall for the id. |
| O2 | When to move from the public debug key to a private release key (F6) | Now, from v0.2.0. The owner creates the key and keeps it only in GitHub Actions secrets. | CI builds a signed release APK for tags. Installing v0.2.0 over v0.1.0 needs one fresh install, so v0.1.0's data is re-entered (export doesn't exist in v0.1.0). Debug builds keep the committed debug key. |
| O3 | Bring "Export a backup" and "Restore" (SYN-10) forward to Sprint 3 (F6) | Yes. `archive` (the zip) and `share_plus` (the share sheet) are approved, provided each is still actively maintained when added. | S03-26 in Sprint 3. Every later key change or upgrade has a way to carry the data. |
| O4 | Keep Android's own backup (F2) | Keep it, limited to the database file. | Backup rules leave out the device id file, documents and photos; a restored database gets a new device id (S03-22). Revisit once the app's own backup and sync exist. |
| O5 | Are repeating chores (SCH-6) shared with the person's other phones? | Shared, per person. Which notifications a phone shows stays a per-phone setting (Q33). | Reminder rows are shared rows; notification settings are local. |
| O6 | When to run the Drive sharing spike (requirements, phase 0) | During Sprint 3. | The sync design pass follows it, before Sprint 4 is planned. It needs two Google accounts, the owner's phone, and an OAuth client the owner creates (never in the repository). |
| O7 | Do entries moved to a new plan version read "Last changed by You" (F4)? | No. Only a person's own edits show as changes. | `reassignEntryVersions` changes neither `updated_at` nor `updated_by` and writes no `changes` rows (D7). |
| Q34 | The starter catalog's default windows where TPWD's guidelines differ (S02-3) | Adopt TPWD where it is clear: warm-season food plots become Apr–May (TPWD: most plantings after April 15). Prescribed burning, game-camera surveys and spotlight counts keep their windows (TPWD gives none, or it varies by ecoregion). | A `practices.json` data revision. The plan's own window always overrides the default. |
