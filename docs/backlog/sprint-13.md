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
| S13-1 A place counts once a year | B1 | L | §4.2, 4.3; D91 | Dev 1 | Todo |
| S13-2 Form lines from the map; bat houses and raptor poles as map types | B2 | M | §4.4 | Dev 1, after S13-1 | Todo |
| S13-3 The map page | B3 | L | §4.6; D93 | Dev 2 | Ready for QA |
| S13-4 The key and close-up pages | B4 | M | §4.6 | Dev 2, after S13-3 | Todo |
| S13-5 Entries not tied to the map | B5 | S | §4.1 | Dev 1 | Todo |

**The two checks that matter most.** A database with no picked places gives
v0.8.2's numbers on every screen, in 3 of 7 and on the form. And Home, the
schedule, reminders and the form agree once places are picked (one function;
a source scan pins it).

## Out of scope

Target species and waterer kinds from the map, and box-by-box checks (schema
v9; Q275 to Q281); links inside the PDF; drawing from Log work.

## Handoffs

**S13-3** (2026-12-23). `YearReport.map` holds the year's places by number, `layoutMapPage` places the page, `pdf_map_figure.dart` draws it; `MapPageImagery` fetches missing tiles beside the photo copies, 60 s at most, "Stop" ends it.
**Measured:** 36 tiles of 722 KB make a page of 732 KB (2.7 KB plain); JPEG tiles go in byte for byte. The tiles were made at 20 KB each; real ones weren't measured.
**Chosen:** with only the tiles under the property on the phone (what "Save imagery" keeps), the map ends where they do, instead of a plain ground. Numbers run in rows from the north. Material's glyphs are drawn from `glyph_paths.dart`, since `pdf` can't embed their font. The icons' authors are credited under the list. The size estimate adds 600 KB, so "The package" reads higher.
**Changed tests:** the section lists, sizes and picture scan now have the map; the " ft" scan allows `scaleBarLabel`, a length; the map icons scan skips `required this.symbolChoices` (`ReportInputs` and `YearReport` require it).
**Left for S13-4:** places on top of each other hide a disc, never a number. **Verify:** tests named `S13-3`; by hand, the owner's property with and without saved imagery.

## Open questions

None.
