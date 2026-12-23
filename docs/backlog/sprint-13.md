# Sprint 13: a place counts once, and the map in the report (v0.9.0)

Source: O91, O92; the design is `docs/design/map-work.md` ("§" is its
section; D91, D93). No schema change.

**How a story is done.** As in Sprint 11: its acceptance in the design's
section 6 has a passing test named after the story here (T1); read only the
sections cited; the handoff is at most 8 lines; focused tests only (UTC, plus
Chicago and Sydney for anything that reads or prints a date). CI runs the full
suite.

| Story | Design | Size | Reads | Who | Status |
| --- | --- | --- | --- | --- | --- |
| S13-1 A place counts once a year | B1 | L | §4.2, 4.3; D91 | Dev 4 | Done |
| S13-2 Form lines from the map; bat houses and raptor poles as map types | B2 | M | §4.4 | Dev 4, after S13-1 | Ready for QA |
| S13-3 The map page | B3 | L | §4.6; D93 | Dev 3 | Done |
| S13-4 The key and close-up pages | B4 | M | §4.6 | Dev 3 | Done |
| S13-5 Entries not tied to the map | B5 | S | §4.1 | Dev 3 | Done |

**The two checks that matter most.** A database with no picked places gives
v0.8.2's numbers on every screen, in 3 of 7 and on the form. And Home, the
schedule, reminders and the form agree once places are picked (one function;
a source scan pins it).

## Out of scope

Target species and waterer kinds from the map, and box-by-box checks (schema
v9; Q275 to Q281); links inside the PDF; drawing from Log work.

## Handoffs

**S13-1** (2026-12-23). `countedOnce` (`core/domain/map/counted_once.dart`) gives each entry what it adds (`EntryInfo.yearAmount`); its own line keeps `amount`. `LogEntryRepository.watchYearWork` reads entries, marks and places together; Home and Entries share that stream. `counted_once_scan_test.dart` holds every caller to it.
**For the pick list:** `countedYearProvider(...).workAt(practiceKey, placeId)` gives the entries and dates that count a place.
**Differs from §4.3, to confirm:** a place counts at the largest it was on a day it was worked, not "as it last was in the year": growing later adds nothing nobody worked, shrinking takes nothing back.
**Chosen:** a deleted or unreadable place counts as what its entry logged beyond its other places, once. On the form each item counts its own entries. "· 2 entries" shows only when a place was worked again.
**As designed, worth knowing:** a corrected shape changes the year's amount at once, before "Update amount".
**Changed tests:** `reminder_sync_trigger_test.dart`: writes to the map, links and details now reschedule reminders.
**Not done here:** the pick list's "counts once this year". No schema change, no packages.
**Verify:** tests named `S13-1`; by hand, clean the same boxes twice, then fix a plot's shape and open its entry.

**S13-2** (2026-12-23). `batHouse` and `raptorPole` (`map_feature.dart`), pictures `mdi:bat` and `mdi:owl` from the set the library already uses; `nest_boxes` picks all three types (`practices.json` version 9). Form version 4: `featureAny`, and `placesAmount` with `unit` (each place once across the item's practices) or `featureType` (how many the entries name).
**"Size:"** is never less than the larger season's acres, so a typed season beside a picked one isn't lost. The owner's plot, worked three times, prints 2.
**Chosen:** a box a person unticks has no number from the map; stands count one deleted since; "Number of stands" reads the places entries name ("Location on map"), since stand counts have no picked amount.
**To know:** a number copied from last year by an earlier version still wins over the map until "Use the app's value". The lines print from the map even in a year with no nest box work, as "Number of feeders" does.
**Older versions** read the types as "Other point" and keep the stored name.
**Changed tests:** the pinned lists of types, pictures, rules and file versions; `carry` for these lines; "nest boxes: a hint only" is gone, since the map fills them now.
No schema change, no packages.
**Verify:** tests named `S13-2`; by hand, add a bat house and a raptor pole, then read the form's nest box line.
**Copying last year (follow-up):** both buttons skip every line the app has a value for this year (`appFilledKeys`, `form_values.dart`), census figures too. "Additional Information" still copies: it is the person's own words. A line the app has nothing for copies as before.
**Pick list (follow-up):** "Worked Jan 3 · counts once this year" (`CountedYear.countsAlready`) only when ticking adds nothing: not for a plot that has grown, a place only a typed amount names, the edited entry's own places, or while the form's amount is typed.
**Changed tests (follow-up):** `item_editor_screen_qa_test.dart` (S11-1 AC4: the acres logged now stay, and a new test covers a copy made earlier), `places_field_test.dart` ("Worked Jan 14" has the new words).

**D13-1, fixed** (main session). `_givesWay` in `form_values.dart`: an answer still marked as copied yields to the app's value for the year, except "Additional Information". It covers lines copied by earlier versions too, with nothing rewritten. The census note about a copied answer that differs is left for "Additional Information" alone, since the other lines now print this year's. Changed tests: S07-14 AC5 (two), QA's "(as built)" test, and the S13-2 editor test on an earlier version's copy. The three wrong claims in the notes are corrected.

**S13-3** (2026-12-23). `YearReport.map` holds the year's places by number, `layoutMapPage` places the page, `pdf_map_figure.dart` draws it; `MapPageImagery` fetches missing tiles beside the photo copies, 60 s at most, "Stop" ends it.
**Measured:** 36 tiles of 722 KB make a page of 732 KB (2.7 KB plain); JPEG tiles go in byte for byte. The tiles were made at 20 KB each; real ones weren't measured.
**Chosen:** with only the tiles under the property on the phone (what "Save imagery" keeps), the map ends where they do, instead of a plain ground. Numbers run in rows from the north. Material's glyphs are drawn from `glyph_paths.dart`, since `pdf` can't embed their font. The icons' authors are credited under the list. The size estimate adds 600 KB, so "The package" reads higher.
**Changed tests:** the section lists, sizes and picture scan now have the map; the " ft" scan allows `scaleBarLabel`, a length; the map icons scan skips `required this.symbolChoices` (`ReportInputs` and `YearReport` require it).
**Left for S13-4:** places on top of each other hide a disc, never a number. **Verify:** tests named `S13-3`; by hand, the owner's property with and without saved imagery.

**S13-4** (2026-12-23). `marker_groups.dart` decides which markers share one, `report_map.dart` numbers them and picks the close-ups, `map_key.dart` words the key, `report_layout.dart` lays it out.
**Key:** the practice as the plan or entry words it, Log work's first answer in words (60 characters at most) in parentheses, then the dates. At most 3 kinds of work and 4 dates each, then "and 48 more" and "Work by activity lists every entry."
**Close-ups:** only for a group with a place worked in the year; the most worked places first, then the most places, four at most. One page can serve two such groups. Groups with no work, places at one spot, and groups past the four keep a shared marker ("5 to 9") listed in the key. Each map has imagery, or not, by its own tiles.
**Photos:** a place's photos moved from Photos to its row in the key; a place not on the map keeps its photos in Photos.
**Measured:** 500 long entries, five maps with imagery (40 made tiles of 20 KB): 244 pages, 2.4 MB, 4.6 s on this machine, not a phone. The size estimate adds 300 KB a close-up. Larger ranches took up to 102 tiles.
**Changed tests:** the S13-3 key rows (size and work added) and one section list (a place's photo alone no longer makes a Photos section). The icons' authors now print under the map, not under the list.
**Verify:** tests named `S13-4`; by hand, a property with places close together, with and without signal, printed in black and white.

**S13-5** (2026-12-23). `entries_off_map.dart` finds the year's entries with no place linked for practices the map measures; "Before you build" says how many, and "Choose places" opens the list (`entries_off_map_screen.dart`), each row opening Edit entry. A note, never a block.
**Left out from the data (D89):** a practice counted one by one whose places include "Other point" has no map type of its own (`PracticePlaces.isWorthAsking`): brush piles and snags today, held by a test on the bundled catalog. Census work and work outside the plan are left out too, since Log work offers them no places row.
**Included:** a practice in the plan's own words, counted in acres or miles. With no catalog there is no line.
**For S13-1:** the list has its own provider (`entries_off_map_provider.dart`); `form_values.dart` and `report_providers.dart` are unchanged.
**Not run:** the system bar tests, which have a new row for this page, and the repo scans.
**Verify:** tests named `S13-5`; by hand, open an entry from the list, choose a place, save, and see its row go.

## Open questions

None.
