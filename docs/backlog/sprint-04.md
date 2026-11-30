# Sprint 04 backlog

Started by the analyst on 2026-11-30 from the owner's decision O17
(`docs/design/decisions.md`). **Not planned yet:** this file only collects
what is already decided for Sprint 4. Full stories, a sprint goal, the out of
scope list and the open questions come when the sprint is planned, after the
architect's sync design pass (O6). Sprint 4 builds on Sprint 3
(`sprint-03.md`).

## Planned so far

1. **MAP-14: an overview map of all properties** (O17, the answer to Q109;
   MVP). "An overview map shows all of the user's properties, each at its map
   point." MAP-14 reaches `docs/requirements.md` at the next re-export
   (`sprint-03.md`, section 5).

### MAP-14: what it needs

It builds on three things Sprint 3 makes. The map points come from S03-29:
`propertyMapPoint(boundary:, mapPoint:)` gives each property a point inside
its boundary when it has a readable one, or the point the user placed, or
none, worked out when shown and never stored (S03-7's notes, D18), so the
overview reads each property's stored boundary and `map_point` and needs no
schema change. The map is S03-8's: the same `MapSurface` and pure `MapScene`
(D21), the base layer from `base_layer.json` and imagery from the tile store
first (D20), so it works offline over imagery already cached; a view wide
enough to hold properties far apart is at a low zoom, which S03-28's saved
imagery (zoom 10 and deeper) doesn't cover. And the property switcher (USR-2,
`core/widgets/property_switcher_sheet.dart` with `selectCurrentProperty`
since S03-24): choosing a property on the overview should make it the
current property the same way the switcher does, with `lastPropertyId`.
Still to decide when the sprint is planned: where the overview lives (for
example the Properties tab, or the Map tab's AppBar), what a marker shows
(the name; the source, boundary or placed), how properties with no map point
are listed and reach S03-29's "Place on map", and how the view fits all the
points, including one property alone.
