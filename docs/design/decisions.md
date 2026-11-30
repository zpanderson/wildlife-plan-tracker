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

### From the map design

Accepted on 2026-11-30, from [map.md](map.md), section 4.

| # | Decision | Consequences |
| --- | --- | --- |
| D15 | A shape is one GeoJSON geometry in one text column: WGS84, longitude then latitude, 6 decimal places, in one written form. A shape is one merge field. A feature's kind (point, line or area) never changes. (M4, M2) | Shapes merge whole, compare as text, and are readable in a change file and in Drive. |
| D16 | Shapes are written strictly and read tolerantly. Forms and imports validate (D11). Reading never throws on a row: a shape or a type this version doesn't know is listed, not drawn, and never rewritten. (M3) | A newer app's or an imported shape can't blank the map. |
| D17 | A list that will grow is stored as text with no CHECK and read with a fallback (feature types). A list that can't grow keeps its CHECK (the 7 activities). (M2) | New types need no migration and aren't refused by older apps. |
| D18 | Lengths and areas are measured on the WGS84 ellipsoid by pure functions in `core/domain/map/`, worked out when shown and never stored. (M6, D7) | One number everywhere, and it matches a survey. |
| D19 | A link between two rows that can be many-to-many is a row of its own, with a UUID v5 id from the two ids. (M1, D1) | Entries can name several features, and unlinking and relinking is one row. |
| D20 | Imagery is a local cache in one tile store, shown from the store first. It is never in the database, a backup, an export or sync. Everything except imagery works without it. The base layer is a data file (D13). (M7, M8) | The map works in the field, and the report and a downloader share the store. |
| D21 | Map-package types stay inside `core/map/surface/`. Screens draw a pure `MapScene` through `MapSurface`, and the report draws the same scene. (M9) | The package, or the renderer, can change without touching screens. |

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
| O8 | Check the USGS imagery on the owner's phone before the map screens are built (map.md) | Skipped. | The developer checks the tile URL, deepest zoom, labels, credit text and headers from the service itself when building S03-8, and the imagery's sharpness is judged in the first release with the map. If it isn't sharp enough, another source is the owner's decision; only the base layer file changes. |
| O9 | Can one log entry name several map features? | Yes, and Sprint 3's picker lets the user choose several. | Links are rows (`entry_features`, D19). |
| O10 | Must a gate, road or fence belong to an activity (Q52)? | No. "No activity" is allowed, shown in grey with its own filter chip. | `map_features.activity` is nullable. |
| O11 | One tract or several? | One tract. | Storage and the "Logged on site" rule handle several parts (M5); "Add another tract" waits until asked for. |
| O12 | An area whose edges cross | Blocked in the drawing tools, as a data validation. Never blocked when read from an import or another phone; shown with a note. | M11, D16. |
| O13 | Imagery kept on the phone up to 500 MB, and imagery requests tell USGS roughly where the property is | Accepted. The About screen says the second. | D20. |
| O14 | Bring MAP-11 (save a property's imagery for use with no signal) forward | Yes, into Sprint 3 (28 stories), after checking USGS's guidance on bulk requests. | A story on the tile store; if USGS discourages bulk requests, the story stops at that check and the owner decides. |
| O15 | How much care do upgrades need before v1.0? (owner, 2026-11-30) | Little: nobody else has the app yet. Before v1.0 a release only has to upgrade the previous release's database, with drift's `make-migrations` steps and generated schema tests; the extra safety work (a copy before each upgrade, a start-up screen for a database that won't open, stop-at-every-statement tests for each upgrade path) is not needed yet. From v1.0, every release is backwards compatible: it opens and upgrades any earlier v1.x database, backup and data file without losing data, and the architecture must keep that possible from now on. | D9's safety extras become a "Ready for v1.0" story before the v1.0 release. D1, D6, D8, D13 and D16 (stable ids and wire names, tolerant reading, format and version fields) keep applying now, because they are what makes v1.0's compatibility cheap. |
| O16 | Property and owner details for TPWD's forms (owner, 2026-11-30). PWD-885 asks for the owner's mailing address and phone, the tract name, majority and additional counties, the legal description, the location (distance and direction from the nearest town, road numbers) and high fence; PWD-888 asks for the owner details, tract name, counties and account number. Neither asks for a street address. | Add to the property: location (free text; a 911 or gate address can go there), legal description (free text), additional counties, and high fence (Yes, No or Partial, with a note). Owners store a mailing address (street, city, state, ZIP) and phone. Built in Sprint 3, with schema v3 (S03-7). | New shared columns follow D5, D6 and D14; the PDF report fills the forms' Part I and II from them. PLN-1 and the data model are updated at the next requirements re-export. **Added the same day:** each property also gets an optional physical address (street, city, state, ZIP) and an optional map point (latitude and longitude) for a future overview map of all properties. The point comes from the boundary when there is one, otherwise from a pin or the phone's position; the address is never geocoded (offline first). The overview map itself is a later requirement. |
| O17 | Account numbers on a tract that crosses county lines (Q108), and an overview map of all properties (Q109) (owner, 2026-11-30) | Each appraisal account number names its county, from schema v3. Report settings and reminders stay with the majority county for now. An overview map of all properties, placed by each property's map point, is a new MVP requirement (MAP-14), built in the sprint after Sprint 3. | S03-7 and S03-29 change for accounts per county. MAP-14 goes into the requirements doc at the next re-export and into Sprint 4's backlog. |
