# Sprint 12: pick places on Log work (v0.8.2)

Source: O91, O92; the design is `docs/design/map-work.md` ("§" is its
section; D89, D90, D92, D93). No schema change. The map is offered first and
never required.

**How a story is done.** As in Sprint 11: its acceptance in the design's
section 6 has a passing test named after the story here (T1); read only the
sections cited; the handoff is at most 8 lines; focused tests only (UTC, plus
Chicago and Sydney for anything that reads or prints a date). CI runs the full
suite.

| Story | Design | Size | Reads | Who | Status |
| --- | --- | --- | --- | --- | --- |
| S12-1 The catalog says what a practice picks (`practices.json` version 8) | A1 | S | §3, 4.1; D89 | Dev 2 | Ready for QA |
| S12-2 Places beside the amount, on Log work and Edit entry | A2 | L | §4.1, 4.2; D90, D92 | Dev 1, after S12-1 | Ready for QA |
| S12-3 Add a point from the list | A3 | M | §4.1; D92 | Dev 1 | Ready for QA |
| S12-4 The report says what it leaves out, and prints who and hours | A4 | S | §4.7; D93 | Dev 2 | Ready for QA |

**With Sprint 11's screens.** The places row takes the amount field's place,
so the amount's help (S11-4) shows only once "Type a number instead" is
chosen. "Same as last time?" for answers (S11-2) and for places are two
offers from one rule for which entry is last time; neither fills the other's.

**Counting stays as it is.** Two entries at the same boxes still add up until
Sprint 13, so the list doesn't say "counts once this year" yet. The mark
`entry.amount_from` is written from this release on, so nothing has to be
opened again when it does.

## Out of scope

Drawing an area or a line from Log work; everything in Sprint 13.

## Handoffs

**S12-1** (2026-12-23). `practices.json` version 8 gives 46 practices `places`; the
five with "No type of their own" have none. Use `placesFor(entry, unit)` in
`core/catalog/catalog.dart`: `entry` is `catalog.byKey(key)`, or null for a
practice in the plan's own words, and `unit` is the plan's. It gives `types` in
the order to offer them and `measure` (`count`, `acres`, `miles`), null for "where
only" or another unit; or null when nothing is picked. "Any area" names every area
type, the practice's activity's first, then Other area. Spotlight counts have
`miles`, so they are "where only" in `each`. Tests: `practice_places_test.dart`.

**S12-4** (2026-12-23). "The package" has a line for the year's photos of map places
that are switched off (each place opens its photo, where "Include in report" is), one
for the property's own documents (check one to include it; nothing in the app could
before) and a sentence when the plan has files. Work by activity prints "Done by Pat
Smith · 3.5 hours" after the amount; census records say "Observers:" or "Hunter:".
Never the cost; the CSV is unchanged. Files: `package_section.dart`,
`report_screen.dart`, `report_review.dart`, `report_layout.dart`, `year_report.dart`,
`report_inputs.dart`, `report_service.dart`. Verify: tests named `S12-4`.

**S12-2** (2026-12-23). The row is `features/log/places_field.dart`, its list
`place_picker.dart`; the rules are pure: `picked_places.dart` (amount, groups, words)
and `amount_source.dart` (map's or typed). A saved entry opens unchanged; a typed
number stays when ticks change; a saved one returns with "Type a number instead".
Census forms keep "Location on map" and Route. "Other places" only say where. One
unmeasurable place gives no partial amount. Practices in the plan's own words in acres
or miles have the row too. Tests: `places_field_test.dart` and one file per rule.

**S12-3, and three changes to S12-2's row** (2026-12-23). The row is "Boxes on the
map"; with none there that day the amount's field shows at once; where-only rows go
below the amount, or leave it to "Location on map". "Add a box here"
(`features/log/add_place_button.dart`) is last in the list, and on the form while none
is on the map. It asks for one position, 10 seconds at most; without one, or outside
the boundary, `/map-features/place` opens (`place_point_screen.dart`). That page and
"Place on map" share `core/map/property_crosshair.dart`. `newMapFeature` takes a type
and name. Verify: `add_place_button_test.dart`, `place_point_screen_test.dart`.

## Open questions

None.
