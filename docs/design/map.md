# Map design (Sprint 3)

Written by the architect on 2026-11-30, at `sprint-02` commit `54210f6`.

It designs the map before S03-6 to S03-13 are built. It builds on the
[foundations review](foundations-review.md) and follows
[D1–D14 and O1–O7](decisions.md). No map code exists yet, so the findings are
about the stories as written. Line numbers for `docs/backlog/sprint-03.md` are
that commit's.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [Decisions, ranked by the cost of changing them later](#3-decisions-ranked-by-the-cost-of-changing-them-later)
4. [Architecture decisions to record](#4-architecture-decisions-to-record)
5. [Decisions for the owner](#5-decisions-for-the-owner)
6. [Proposed backlog changes](#6-proposed-backlog-changes)
7. [Not recommended, and left for later](#7-not-recommended-and-left-for-later)

## 1. Verdict

**The map stories have the right shape and should keep it: rules in pure Dart,
each shape as GeoJSON text in one column, a link to the plan by `practiceKey`,
a `MapSurface` seam, and flutter_map's own layers with no drawing plugin. Six
details of S03-6 to S03-8 would be expensive to change once shapes are drawn
and, later, synced. Each is an edit to a story that hasn't started. One thing
is unknown and could not be checked from here: how sharp the USGS imagery is
and how its tile server behaves.**

The six, most expensive first:

1. **An entry points to one feature, through a column.** Filling six feeders
   or cleaning twenty nest boxes is one entry. Link rows cost the same to build
   now. Converting later leaves a column that can never be removed (D6).
2. **Feature types are a closed list in the database, and every feature must
   have an activity.** The type list will grow, and a phone with the old list
   would refuse the new row. A gate has no activity.
3. **A shape the app can't draw makes the reader throw, and the boundary is
   one ring.** A property of two tracts can't be drawn, and "Logged on site"
   would be wrong on the second tract.
4. **The geometry text has no single written form.** The write path and the
   merge compare text (D5), so the same shape must always be the same text.
5. **Acreage is worked out on a sphere.** That reads 0.11% high at 30°N and
   0.19% high in south Texas, and the number is offered as the property's
   total acres.
6. **Offline imagery relies on flutter_map's built-in cache.** Tested here:
   it shows a blank tile offline once the tile is older than the server said
   it may be, and it stores nothing at all when the server's headers are
   unusual.

## 2. What was checked

- Read: `CLAUDE.md`, `docs/requirements.md`, `docs/design/`, the Sprint 3
  backlog (S03-6 to S03-13, S03-14 AC11, S03-17, S03-19, the open questions),
  and the tables, converters, routes and providers under `app/lib/`.
- Package sources, from a throwaway project outside the repo.
  `flutter pub add flutter_map latlong2 geolocator` gives flutter_map 8.3.2
  (released 2026-08-27, BSD-3), latlong2 0.10.1 and geolocator 14.1.2 on
  Flutter 3.50.1. Paths below are under flutter_map's `lib/src/`.
- Four throwaway experiments, none in the repo:
  1. **Tile cache offline.** flutter_map's `NetworkTileProvider` with a fake
     HTTP client and its built-in cache, six header cases (3.3).
  2. **Map surface in a widget test.** A `FlutterMap` with a fake tile
     provider, a polygon, and a 48 dp handle in a `MarkerLayer`. No network. A
     tap gave its coordinates and the polygon hit, a long-press gave its
     coordinates, dragging the handle moved the vertex and not the map, and
     dragging elsewhere moved the map.
  3. **Area and length.** A sphere, and a local plane on the WGS84 ellipsoid,
     against the geodesic reference library (geographiclib 2.1) (3.2).
  4. **Speed of the rules** on this host: parsing, the crossing check and the
     area at 100 to 5,000 points (3.7).
- **Not checked, and how to check it:**
  - *USGS's servers.* This environment's proxy refuses
    `basemap.nationalmap.gov`. The tile URL, the deepest zoom level with real
    imagery, the labels, the credit text, the response headers and any usage
    guidance are all unverified. S03-8's developer reads them from the
    service's own description (its address with `?f=json`: `tileInfo.lods`,
    `copyrightText`) and from one tile's response headers, and records them in
    the handoff. Decision O8 puts this on a phone first.
  - *Speed and touch on a phone.* Section 3.7 gives what to measure.
  - *SQLite's JSON functions on Android.* S03-7 already asks the developer to
    confirm them.

## 3. Decisions, ranked by the cost of changing them later

| # | Decision | Cost of changing it later |
| --- | --- | --- |
| M1 | Entries and features are joined by link rows | A migration, and a dead column forever, once phones sync |
| M2 | Feature types are an open list; activity may be empty; a feature's kind never changes | A table rebuild, and refused rows between app versions |
| M3 | One geometry type with parts and holes; readers never throw | Every rule and screen that took a list of points |
| M4 | GeoJSON text, WGS84, 6 decimals, one written form | A rewrite of every stored shape, sent through sync |
| M5 | The boundary is a field of the property and may have several parts | As M3, plus wrong "Logged on site" evidence meanwhile |
| M6 | Measure on the WGS84 ellipsoid | Stored total acres and test values that are slightly wrong |
| M7 | Imagery is shown from the phone's own tile store first | Blank maps in the field; a second cache for reports |
| M8 | The base layer is a data file; the map seam lives in `core/map/` | An app release to change a URL; moving files |
| M9 | Drawing uses flutter_map's own layers | None: it avoids a dependency |
| M10 | Merge groups, deletes and history for the map's tables | Earlier shapes that were never kept can't be brought back |
| M11 | Crossing shapes block in the drawing tools and never when read | Low: a pure rule over nothing stored |

### 3.1 Geometry storage

**M4. Format: a GeoJSON geometry as text.** Kept from S03-7. Coordinates are
WGS84, longitude then latitude, as the phone's GPS gives them and as GeoJSON
(RFC 7946) requires. flutter_map shows them in Web Mercator
(`map/options/options.dart:160`), which is only how they are drawn.

- *Precision:* 6 decimal places. One step is 0.11 m north–south and 0.10 m
  east–west at 30°N, finer than a screen pixel at zoom 19 (0.26 m) and than
  GPS. `GeoPoint` rounds when it is made, so equality is exact and what is
  measured is what is stored. Rounding after measuring would change a 20 m
  square's area by up to 0.9% (experiment 3).
- *One written form:* keys in the order `type`, `coordinates`; no spaces;
  numbers written from whole millionths of a degree, with no exponent and no
  trailing zeros; rings closed; outer rings counter-clockwise and holes
  clockwise; no `bbox` and no third coordinate. Reading then writing a stored
  shape gives the same text. Without this, D5's "write nothing when nothing
  differs" and the merge would see changes that aren't there.
- *Datum:* none is converted. USGS imagery is referenced to NAD83, which
  differs from WGS84 by about a metre or two in Texas (from memory, not
  verified). That is well inside the 100 ft the app already treats as a good
  fix.
- *Limit:* 2,000 points per shape, a blocking validation with a named constant
  and no database CHECK, so raising it needs no migration. At 2,000 points the
  text is 46 KB and the crossing check takes 32 ms here (3.7).

Alternatives that lost:

| Alternative | Why it lost |
| --- | --- |
| A table of vertex rows, or latitude and longitude columns | Vertices would merge one by one (SYN-4), so two phones' edits would interleave into a shape nobody drew. A shape must merge whole. |
| WKB (binary) | Unreadable in a change file and in the Drive folder, which must be "usable without the app". No gain at hundreds of features. |
| Columns for points and GeoJSON for the rest | Two code paths for one idea. |
| 7 decimals | No gain a finger or a GPS can use. |

**M3. One geometry type, and readers that never throw.** S03-6 AC2 makes
`geometryFromGeoJson` throw on a polygon with holes (line 769), and the rules
take lists of points (`areaAcres(points)`, `containsPoint(area, point)`,
`setBoundary(propertyId, points)`).

- The domain gets one sealed type: a point, a line, or an area. An area is
  one or more parts, each an outer ring with optional holes. Every rule takes
  that type.
- The reader accepts `Point`, `LineString`, `Polygon` with holes, and
  `MultiPolygon`, either winding, and ignores a third coordinate and members
  it doesn't know. The drawing tools still make only single rings.
- A row whose shape can't be read doesn't break the list. The column is plain
  text in Drift, with no converter. The mapper gives the feature with no
  shape and a reason, and it is listed "Shape can't be shown in this version"
  and not drawn. This avoids adding to F8's "one unreadable value breaks
  whole screens".

*Cost.* Now: the shape of a few function signatures in a story not started.
Later: KML import (MAP-7) brings holes and several parts, and every rule,
repository method and screen that took a list of points is reopened.

**M2. How a feature links to the plan, and what its columns allow.** Kept: a
feature belongs to the property, carries an optional `practice_key` (PLN-8)
and is not tied to a plan version, so it carries over like entries do (Q54).
Changed:

- **Type is an open list.** S03-7 gives `type` a CHECK of the 16 names (line
  966). MAP-2's list will grow (a pond, a brush pile, a trough). Once phones
  sync, a phone on the older version would refuse the row, and one refused
  row can stop a sync (F5). Store `type` as plain text with no list CHECK.
  Reading maps an unknown name to the "other" type of the shape's kind.
  Lines have no "other" today, so add `otherLine`.
- **Kind never changes.** Point, line or area is read from the geometry, and
  the type may change only within it (S03-10 AC4 already says so). `type` and
  `geometry` can then merge separately and still agree.
- **Activity may be empty in the schema.** Q52 requires an activity on every
  feature, gates, roads and fences included, and notes the owner may want
  otherwise. Making a NOT NULL column nullable later is a table rebuild and a
  change to every reader. Make it nullable now and let the form decide (O10).
- **`activity` and `practice_key` merge as one group**, because the practice
  must be under the activity (D8).

**M1. Entries and features: link rows, not a column.** S03-7 adds
`log_entries.map_feature_id` (line 896), from MAP-5's "Filled feeder 3". But
the common chores are done to several places at once: feeders, nest boxes,
water sources, cameras. With one link, such an entry names one feeder or
none, MAP-9's year filter hides the others, and the report's map (RPT-6)
can't mark them.

- A shared table `entry_features` (`property_id`, `log_entry_id`,
  `map_feature_id`), each row's id the UUID v5 of the entry and feature ids
  (D1). Unlinking soft-deletes the row and linking again restores it, as
  S03-25 does for done marks. `log_entries.map_feature_id` is not added.
- Sprint 3's picker may still choose one (O9). Choosing several is then a
  screen change with no migration.
- Two phones each linking a different feature leaves both links. Screens
  show all of an entry's features.

*Alternative that lost:* the column now and a link table when asked for. Under
D6 the column can never be removed, and once phones sync, an older app writes
the column while a newer one reads the links, so one side's edit is lost
unless the merge translates between them for good.

*Cost.* Now: one table in place of one column in S03-7, and S03-10 AC8 writes
through a repository method. Later: a migration, a retired column, and that
translation.

**M5. The boundary.** It stays a field of the property (PLN-1,
`properties.boundary`), as one merge field, stored as a `Polygon` or, with
several parts, a `MultiPolygon`. Its acreage is the sum of its parts less any
holes, and "Logged on site" means inside any part and not in a hole. PLN-1
gives a property "one or more" appraisal accounts, so several tracts are
expected. Sprint 3's tool draws one part unless the owner needs a second now
(O11).

*Alternative that lost:* boundary parts as `map_features` rows of a
`boundary` type. It gives several parts for free. But every list, filter,
picker and photo rule would then have to leave those rows out, and who may
edit the boundary would depend on a row's type, not its table.

**M10. Merge groups, deletes and history.** For the registry (D5):

| Table | One merge field or group | Set once |
| --- | --- | --- |
| `map_features` | `geometry`; `activity` with `practice_key`; `type`, `name` and `notes` each alone | `property_id`; the kind |
| `properties` | `boundary` | — |
| `entry_features` | `deleted_at` is all that changes | `property_id`, `log_entry_id`, `map_feature_id` |
| `log_entries` | `logged_latitude`, `logged_longitude`, `logged_accuracy_m` | all three |

- *Deletes.* A feature is soft-deleted, and its photos get the same
  `deleted_at` (D3, S03-17 AC5). Its links are left alone, so an entry still
  shows "Feeder 4 (deleted)" (Q57) and a restore brings everything back.
  Deleting the boundary sets the field to null.
- *History.* S03-7's notes leave feature edits out of `changes` (line 983).
  Turn history on in the registry for `map_features.geometry`,
  `properties.boundary` and `entry_features`. A shape takes minutes to draw
  and one slip in "Edit shape" replaces it. Keeping the earlier text costs at
  most 46 KB per save, is what SYN-4 will require anyway, and makes "put the
  earlier shape back" possible later. One save of an editing session is one
  change, never one per drag.
- *CHECKs (D8).* `json_valid(geometry)`, a name that isn't blank, and
  `activity` one of the 7 or null (the 7 are fixed by law). No list CHECK on
  `type` and no size CHECK.

### 3.2 Measurements

**M6. Measure on the WGS84 ellipsoid, in one local plane.** S03-6 AC5 fixes a
sphere of radius 6,371,009 m (line 793) and expects 264.6 acres for its test
rectangle. Experiment 3, against the geodesic reference:

| Shape | Reference | Sphere | Ellipsoid plane |
| --- | --- | --- | --- |
| AC5's rectangle at 30°N | 264.284 acres | 264.583 (+0.11%) | 264.284 |
| The same at 26°N | 274.074 | 274.597 (+0.19%) | 274.074 |
| The same at 36°N | 247.201 | 247.163 (−0.02%) | 247.201 |
| AC5's triangle | 132.149 | 132.292 | 132.142 |
| AC14's U-shaped area | 190.284 | 190.501 | 190.285 |
| A line 0.01° north at 30°N | 1,108.53 m | 1,111.95 (+0.31%) | 1,108.53 |
| A line 0.01° east at 30°N | 964.86 m | 962.98 (−0.20%) | 964.86 |

*Why it matters.* The error is a steady bias, not noise. S03-12 offers the
boundary's acreage as the property's total acres whenever they differ by 0.1
acre. On 1,262.4 acres in south Texas the sphere adds 2.4 acres, so a
surveyed boundary, once it can be imported (MAP-7), would be told its correct
acreage looks wrong. Total acres then feed PLN-14 and the PWD-888. Route
length feeds CEN-3 and CEN-4.

*The change.* One projection for area, length, the crossing check,
`containsPoint` and the centroid: x = N·cos φ₀·Δλ and y = M·Δφ, where M and N
are the ellipsoid's two radii of curvature at latitude φ₀ (the middle of the
shape's latitudes, or of a segment for its length), with a = 6,378,137 m and
f = 1/298.257223563. Area is the shoelace sum. Against the reference this
stayed within 0.002% at 124 acres, 0.007% at 2,000 acres and 0.02% at 12,000
acres. What remains is how an edge between two far corners is defined, not
the Earth's shape.

- Add `lengthMetres(line)`. A fence or a route should show its length, and
  CEN-3 needs it.
- Results are worked out when shown and never stored (D7). Total acres
  changes only when the user taps "Use" (S03-12).

*Cost.* Now: a formula and five expected values. Later: total acres already
accepted from the sphere, and tests that assert 264.6.

**M11. Crossing and degenerate shapes: block in the tool, tolerate on read.**
An area whose edges cross has no single area or inside, and the app would
show a wrong acreage and a wrong "Logged on site". That is a data validation
in NFR-15's sense, like an end before its start. So "Finish" and "Save" in
the drawing tools block it, with the message S03-6 AC4 already has. Fewer
than 3 points, points in a line, and more than 2,000 points block too.
Because NFR-15 doesn't list shapes, this goes to the owner as O12.

Reading never blocks. A shape that arrives invalid, from another phone (D11)
or an import, is drawn as it is, its acreage shows "Can't be measured" with
the same message as advice, and "Edit shape" lets the user fix it. A line may
cross itself, as a spotlight route does.

### 3.3 Tiles and offline

**What works with no signal.** Features, the boundary, GPS points, drawing,
measuring and filters need no imagery: they are separate layers over the tile
layer (experiment 2 ran with blank tiles). Only imagery never viewed is
missing (NFR-2).

**M7. Imagery is shown from the phone's own tile store first.** flutter_map
has had a built-in cache since 8.2.0, on by default. Experiment 1, a tile
fetched once and then asked for again with a client that fails:

| Case | Server's headers | Offline afterwards |
| --- | --- | --- |
| A | `max-age` one day, still fresh | Shown |
| B | `max-age` run out | **Blank** |
| C | As B, with `overrideFreshAge` ten years | Shown |
| D | `no-cache` and `Expires: -1`, with `overrideFreshAge` | **Never stored; blank** |
| E | `max-age` with no `Date` header, with `overrideFreshAge` | **Never stored; blank** |
| F | No caching headers | Shown, for 7 days |

The source agrees. A stale tile is only ever re-requested, and a failed
request ends in an error, not in the stored bytes
(`…/network/image_provider/image_provider.dart:213`, `:300`). Odd headers
throw before the tile is stored (`…/caching/tile_metadata.dart:59`, `:75`).
The default folder is the system cache folder, "which may be cleared by the
OS at any time" (`…/built_in/built_in_caching_provider.dart:47`). So whether
MAP-10 holds would depend on headers that could not be read from here, and
on the phone not being short of storage, which a phone full of photos is.

*The decision.* A small tile store and tile provider of the app's own, in
`core/map/`:

- A stored tile is always shown, whatever its age and whatever headers came
  with it. Age only decides whether to fetch it again while online.
- Files are `<app support>/map_tiles/<layer id>/<z>/<x>/<y>`, written to a
  temporary name and then renamed. A cap (500 MB, a named constant) removes
  the least recently used at start-up. Property details gets "Saved imagery:
  38.2 MB" and "Clear saved imagery", because Android's "Clear cache" won't
  reach this folder.
- It is local state: never in the database, Android's backup (O4), S03-26's
  export, or sync.
- It needs `http`, which flutter_map already brings in. Its publisher is the
  Dart team as far as I know; the developer confirms on pub.dev and records
  it in CLAUDE.md's table, as the package policy asks. No owner approval is
  needed.
- The same store, read by layer, zoom, x and y, serves the report's map
  (RPT-6) from any isolate and takes MAP-11's downloads.

Alternatives that lost:

| Alternative | Why it lost |
| --- | --- |
| flutter_map's built-in cache with `overrideFreshAge` | Fails cases D and E above, on headers we couldn't check. Its files are keyed by a hash of the URL in a format of its own, so the report and a downloader would depend on it. |
| `flutter_map_tile_caching` 10.1.1 | Its licence is GPL v3. It adds ObjectBox's native libraries. 10.1.1, the newest version that resolves here, is dated 2025-02-03 and needs latlong2 0.9.x, so adding it moves latlong2 back from 0.10.1. Needs owner approval. |
| `flutter_map_cache` 2.1.2 | Brings dio and four more packages, most needing approval, to do what about 150 lines do. |

**Pre-downloading (MAP-11, Later).** Not in Sprint 3. With the store it is a
small story and needs no package: fetch the tiles over the boundary and store
them. A 1,262-acre property is about 70 tiles down to zoom 16 and about 1,700
down to zoom 19, tens of MB at most (tile sizes not verified). Check USGS's
guidance on fetching tiles in bulk first. See O14.

**M8. The base layer is a data file.** S03-8 AC7 puts it in
`core/map/base_layer.dart`. Make it `assets/map/base_layer.json`, read by a
strict parser like the other data files (D13): `format`, `version`, and a
list of layers, each with a permanent `id`, a name, an `https` tile URL
template, the least and deepest zoom with real tiles, the tile size, the
credit text and link, and the `source` and `retrieved` date. The first layer
is the default. The About screen (S03-20 AC3) reads the credit from it.
CAD-4's refresh can later carry a corrected URL with no app release, which
is the requirements' own mitigation for "the USGS imagery service changes".

**What is not known about USGS** (see section 2): the URL, the deepest zoom
with real imagery, whether one service has both imagery and labels (MAP-1),
the credit wording and the headers. The zoom matters most. A pixel is about
2.1 m at zoom 16 and 0.26 m at zoom 19 at 30°N. If real tiles stop near zoom
16, a pasture can be outlined but a bird house can't be placed by eye. The
map may zoom 3 levels past the deepest real tiles, enlarging them, so small
shapes can still be drawn. Whether that is good enough is for the owner to
see on a phone (O8).

**Privacy.** Asking for tiles tells USGS's server roughly where the property
is. Nothing else leaves the phone: the user agent is the application id, and
no feature, name or position is sent. The About screen and, later, the Play
Store's data safety form should say so (O13, NFR-7).

**The test seam.** The tile provider comes from a Riverpod provider in
`core/map/`. Widget tests of the real surface override it with one that
returns a blank image, as experiment 2 did, and screen tests use
`FakeMapSurface`. The store's own tests use `http`'s `MockClient` and a
temporary folder. No test touches the network.

### 3.4 Drawing and editing

**M9. flutter_map's own layers are enough; no drawing plugin.** Experiment 2
covered everything S03-9 to S03-12 need: `MapOptions.onTap` and `onLongPress`
give coordinates, a `hitNotifier` on the polygon and polyline layers names
the feature tapped, and a `GestureDetector` inside a 48 dp `Marker` drags a
vertex without moving the map, converting through the camera's
`screenOffsetToLatLng`. That is about 200 lines of the app's own.

| Plugin | What it is | Why not |
| --- | --- | --- |
| `flutter_map_dragmarker` 8.0.3 | Draggable markers; 470 lines, BSD-3 | Needs latlong2 below 0.10, so it moves latlong2 back. It does what the experiment did. Needs owner approval. |
| `flutter_map_line_editor` 8.0.0 | Line and polygon editing on the above; 115 lines, MIT | The same, and it brings the first. |

**The model, at 48 dp, for large hands and gloves.** The drawing state stays
a small pure class (S03-11's notes), so each way of adding a point is one
call.

| Action | How | Why |
| --- | --- | --- |
| Add a point feature | "Point at my location" (one GPS fix), a long-press, or "Point at the centre of the map" | A long-press is unreliable in gloves, and a finger hides the spot |
| Add a vertex | Tap the map; or pan the map under a fixed crosshair and press "Add point" (56 dp); or "Add my position" (one GPS fix) | The crosshair is exact and one-thumbed. GPS vertices let a shape be walked with no imagery at all, which offline-first needs |
| Move a vertex | Drag its handle: a 20 dp dot in a 48 dp target. The shape and its acreage follow | S03-11 AC6 |
| Undo, Finish, Cancel | As S03-11 | — |
| Zoom | Pinch, and "+" and "−" buttons | A pinch needs two hands (NFR-5) |
| Rotation | Off: north is always up | Fewer accidents, and the rectangle tool's sides match the screen |

- While drawing or editing, turn off double-tap zoom. With it on, flutter_map
  waits 250 ms before calling a tap a tap
  (`gestures/map_interactive_viewer.dart:58`), and a quick second tap zooms.
- While a handle moves, check only the two edges that meet at it (0.07 ms at
  2,000 points). Run the full check on Finish and Save (32 ms).
- A GPS vertex shows its accuracy and warns beyond 100 ft, never blocking
  (S03-9 AC2). Each press is one fix, never a stream (NFR-8, Q55).
- Snapping, and adding or removing a point on a saved shape, stay out
  (backlog section 3). They change no stored data, so they are cheap later.

**The seam.** Keep `MapSurface` and the pure `MapScene` (S03-8 AC3, AC4).
Three changes:

- It lives in `core/map/`, not `features/map/surface/`. The entry form's
  location pin (LOG-2, Later) and the boundary will need a map from other
  features, and a feature may import only `core/` and itself (D10). A test
  allows `package:flutter_map` and `package:latlong2` under
  `core/map/surface/` only.
- It reports a vertex's position while it is dragged, not only at the end,
  and it exposes the camera's centre, zoom and visible bounds for the
  crosshair.
- The scene names each point by its type, never by an icon, and gives
  colours as numbers and widths in dp, so the report can draw the same scene
  (3.6). Areas are ordered largest first, so a food plot inside a pasture is
  on top and can be tapped.

### 3.5 Links to the rest of the app

| Link | Stored as | Notes |
| --- | --- | --- |
| Feature to plan | `practice_key`, optional, and `activity` | Carries across versions (PLN-8). A practice no longer in the plan shows "Not in the current plan" (S03-10 AC3). |
| Entry to features ("burned this area") | `entry_features` rows (M1) | The entry still counts toward its practice as before. |
| Where an entry was logged (S03-19) | `logged_latitude`, `logged_longitude`, `logged_accuracy_m`, set once | The status is derived from today's boundary (Q75, D7) and is never stored. |
| Photo to feature | `photos.map_feature_id` | A photo belongs to one thing. Its own position stays in its own columns. |
| A photo's fallback position (S03-14 AC11) | Derived | With M1: the entry's feature when it has exactly one, otherwise the on-site logged position. |
| Filter by activity and type | `local_settings`, per property and phone | Local, as S03-7 has it. |
| Filter by year | Derived from links and entry dates | A plan version filter adds nothing: features aren't tied to versions. |
| A practice on Home or its own screen | Derived: the features with that `practice_key` | "On the map: 3 places", opening `/map?propertyId=…&practiceKey=…`. A screen story for later. No schema. |

Every map route names its property or a feature that implies it, and opening
it switches the current property first (F10).

### 3.6 Later features

| Feature | What it needs from the map | Settled now by |
| --- | --- | --- |
| The report's map image (RPT-6, Next) | Drawn by the report builder itself: tiles read from the tile store and placed on the page, and the scene's shapes drawn as PDF vectors. No live map widget and no screenshot, which would need the screen, would wait on tile loads, and couldn't run off the main isolate. Offline, it uses what is stored and says when imagery is missing (RPT-1). The Web Mercator arithmetic it needs is about 40 lines of pure Dart, written then. | M7's store by zoom, x and y; a scene with no Flutter types |
| KML, KMZ and GeoJSON import (MAP-7, Next) | The tolerant reader, then the same validations as the form (D11), through the write path (D5), treating the file as untrusted (F7). A shape over 2,000 points is simplified, with advice. KML needs an XML parser: `xml` isn't on CLAUDE.md's approved row, so ask the owner when MAP-7 is scheduled. | M3, M4 |
| A readable map file in Drive (SYN-8, Next) | A GeoJSON file built from the rows by a pure function | M4 |
| Spotlight routes and stations (CEN-3, CEN-2) | A route is a `spotlightRoute` feature, and a survey points to it by id. Its length is derived. Visible acres is entered on the survey. New station types are new names in the open list. A route recorded by GPS is simplified before it is stored. | M2, `lengthMetres` |
| A pin or drawn area on an entry (LOG-2, Later) | A nullable `log_entries.location` in the same format, drawn with the same tools | M3, M4, the seam in `core/map/` |
| Photo points with a bearing (PHO-8, Next) | A nullable column on `map_features` | Additive |
| Sync and the Drive spike (O6) | The table in M10. The tile store, filters and camera never sync. The spike needs nothing from the map. | M1, M2, M4, M10 |
| Play Store (NFR-*) | Location only while the app is open; the tile requests declared (O13) | — |

### 3.7 Performance

Measured on this host, in the Dart VM. A mid-range phone is perhaps 3 to 5
times slower.

| Work | 500 points | 2,000 points | 5,000 points |
| --- | --- | --- | --- |
| Parse the GeoJSON | 0.3 ms | 0.6 ms | 0.6 ms |
| Full crossing check | 5 ms | 32 ms | 230 ms |
| Crossing check for one moved vertex | 0.03 ms | 0.07 ms | 0.2 ms |
| Area | under 0.01 ms | 0.01 ms | 0.03 ms |

Parsing 300 features of 30 points each took 1.7 ms, so parsed shapes need no
cache, and no spatial index is needed.

- **Parse and build once per change, not per frame.** A provider maps rows
  to features when the table changes, and `buildMapScene` runs when
  features, filters or the selection change.
- **The shape being edited is its own layer**, redrawn as the handle moves.
  The layers under it don't rebuild.
- **Let flutter_map do what it already does.** The polygon and line layers
  cull what is off screen and simplify per zoom, and the marker layer skips
  markers off screen (`layer/marker_layer/marker_layer.dart:126`).
- **Don't load the Map tab until it is opened**, so it adds nothing to cold
  start (NFR-3).
- **Measure on the owner's phone**, with a release build (O2) and a seeded
  property of 300 features, 20,000 points in all and a 2,000-point boundary:
  pan, zoom and drag a handle with Flutter's performance overlay on, and
  record the slowest frames. If points are the cost, draw them as painted
  discs when zoomed out. Don't build that before it is measured.

One watch item: flutter_map 8.3.2 still imports
`package:flutter/material.dart` (14 files), which CLAUDE.md notes is
deprecated since Flutter 3.47. It builds on 3.50.1. Check flutter_map before
any Flutter upgrade that removes that library.

## 4. Architecture decisions to record

Proposed for `docs/design/decisions.md`, after D14.

| # | Decision | Consequences |
| --- | --- | --- |
| D15 | A shape is one GeoJSON geometry in one text column: WGS84, longitude then latitude, 6 decimal places, in one written form. A shape is one merge field. A feature's kind (point, line or area) never changes. (M4, M2) | Shapes merge whole, compare as text, and are readable in a change file and in Drive. |
| D16 | Shapes are written strictly and read tolerantly. Forms and imports validate (D11). Reading never throws on a row: a shape or a type this version doesn't know is listed, not drawn, and never rewritten. (M3) | A newer app's or an imported shape can't blank the map. |
| D17 | A list that will grow is stored as text with no CHECK and read with a fallback (feature types). A list that can't grow keeps its CHECK (the 7 activities). (M2) | New types need no migration and aren't refused by older apps. |
| D18 | Lengths and areas are measured on the WGS84 ellipsoid by pure functions in `core/domain/map/`, worked out when shown and never stored. (M6, D7) | One number everywhere, and it matches a survey. |
| D19 | A link between two rows that can be many-to-many is a row of its own, with a UUID v5 id from the two ids. (M1, D1) | Entries can name several features, and unlinking and relinking is one row. |
| D20 | Imagery is a local cache in one tile store, shown from the store first. It is never in the database, a backup, an export or sync. Everything except imagery works without it. The base layer is a data file (D13). (M7, M8) | The map works in the field, and the report and a downloader share the store. |
| D21 | Map-package types stay inside `core/map/surface/`. Screens draw a pure `MapScene` through `MapSurface`, and the report draws the same scene. (M9) | The package, or the renderer, can change without touching screens. |

## 5. Decisions for the owner

| # | Decision | Recommendation |
| --- | --- | --- |
| O8 | Look at the USGS imagery on your phone, at your property, before the map screens (S03-8 to S03-13) are built? The requirements' phase 0 lists "satellite map with pins and areas on a phone", and it isn't recorded as done. It takes about half a day: a throwaway screen, the real tiles, a few seeded shapes. | Yes, now, alongside the Drive spike (O6). It answers what couldn't be checked here: whether the imagery is sharp enough to place a bird house or outline a one-acre plot, whether it has labels, how fast it loads, and whether it still shows in airplane mode. S03-6 and S03-7 don't wait for it. If it isn't sharp enough, a second imagery source is your decision, and the base layer file takes it without other changes. |
| O9 | Can one log entry name several map features ("Filled feeders 1 to 6")? | Yes. Store links so that it can (M1). Sprint 3 keeps all 27 stories (Q98), so its picker chooses one unless you want several now. Choosing several is then a later screen change with no data change. |
| O10 | Must a gate, a road or a fence belong to one of the 7 activities (Q52)? | No. Allow "No activity" for any feature, shown in grey with its own filter chip. Either way the column allows it, so your answer changes only the form. |
| O11 | Is your property one tract, or several that don't touch? | The storage and the "Logged on site" rule handle several from the start (M5). Tell us if yours has more than one, and Sprint 3 gets "Add another tract". Otherwise that button waits. |
| O12 | An area whose edges cross: block saving, or warn? NFR-15 doesn't list shapes. | Block it in the drawing tools, as a data validation: such a shape has no single acreage or inside. Never block when reading one that arrived from an import or another phone; show it with a note (M11). |
| O13 | Imagery viewed is kept on the phone until you clear it, up to 500 MB. Loading imagery tells USGS's server roughly where the property is. Nothing else is sent. | Accept both, and say the second on the About screen. |
| O14 | Bring "save a property's imagery for use with no signal" (MAP-11, Later) forward? | Yes, to the sprint after this one, as a small story on the tile store. It isn't one of Sprint 3's stories and adds nothing to it. Check USGS's guidance on bulk requests first. |

No new package needs approval for the Sprint 3 map. `flutter_map`, `latlong2`
and `geolocator` are approved, and `http` comes under the Dart team rule once
the developer confirms its publisher.

## 6. Proposed backlog changes

For the analyst. These assume the foundations review's changes to S03-7 are
applied. Every change is an edit to an existing story: none adds a story or
moves one out of Sprint 3 (Q98). Until O8 to O14 are answered, the
assumptions are the recommendations above, with a one-feature picker (O9),
Q52's required activity in the form (O10) and a one-part boundary tool (O11).

### S03-6 Map features, geometry and filters (domain)

1. **AC1, add.** "`GeoPoint` rounds both values to 6 decimal places when it
   is made. Two points are equal exactly when their rounded values are."
   Drop the note "Two points are equal when they match after rounding".
2. **AC2, replace.** "Given the geometry type, then it is a point, a line, or
   an area of one or more parts, each an outer ring with optional holes.
   Given `toGeoJson`, then the text is in D15's written form: keys `type`
   then `coordinates`, no spaces, numbers from whole millionths with no
   exponent and no trailing zeros, rings closed, outer rings
   counter-clockwise and holes clockwise. An area of one part is a `Polygon`
   and of several a `MultiPolygon`. Given `geometryFromGeoJson`, then it
   reads `Point`, `LineString`, `Polygon` (holes included) and
   `MultiPolygon`, either winding, with or without the closing position, and
   ignores a third coordinate, `bbox` and unknown members. Latitude first
   gives a `FormatException`, as now. Writing what was read from canonical
   text gives the same text, and non-canonical text (9 decimals, spaces,
   clockwise) comes back canonical. Given `readGeometry(text)`, then it never
   throws: it returns the geometry, or none with a reason, for an unknown
   type, invalid JSON or a non-number. [unit]"
3. **AC3 and AC4, add.** "More than 2,000 points in a shape gives 'A shape
   can have up to 2,000 points. This one has 2,431.'" Add the row to
   section 1's validation table. `maxShapePoints` is a named constant.
4. **AC4, add.** "`areaProblem(area)` returns the same messages for a stored
   area without throwing, for use as advice (M11)."
5. **AC5, replace the values and the last sentence.** "…the rectangle is
   264.284 acres; the triangle 132.149; the same rectangle moved to 26°N
   (26.00 to 26.01, −98.00 to −97.99) 274.074; moved to 36°N (36.00 to
   36.01, −101.00 to −100.99) 247.201; AC14's U-shaped area 190.284; each
   within 0.02%. An area of several parts is their sum, and a hole is taken
   off. An area that fails AC4 gives no acreage. One acre is 4,046.8564224
   m², on the WGS84 ellipsoid (a = 6,378,137 m, f = 1/298.257223563)."
   Section 1's label example becomes "264.3 acres".
6. **New AC.** "Given `lengthMetres(line)`, then a line from (30.00, −98.00)
   to (30.01, −98.00) is 1,108.53 m; to (30.00, −97.99) is 964.86 m; and the
   route (30.00, −98.00), (30.02, −98.00), (30.02, −97.97) is 5,111.06 m
   (3.18 miles); each within 0.02%. [unit]" Add a "Length" row to the shared
   labels: whole feet under 1,000 ft ("850 ft"), otherwise miles with two
   decimals ("3.18 miles").
7. **AC7.** The radius is `lengthMetres` from the centre to the edge point,
   in place of "great-circle distance". The 7.75 acres stand.
8. **AC8, replace.** "`MapFeatureType` has 17 types: the shared table's 16
   and `otherLine` ('Other line', default name 'Line', no suggested
   activity). `MapFeatureType.fromName(name, kind)` gives the type, or the
   kind's 'other' type for a name it doesn't know. A feature's kind is its
   geometry's. `validateFeature` throws an `ArgumentError` when a type's
   kind doesn't match the geometry. [unit]"
9. **AC10 and AC11.** The rules take an activity that may be absent. With
   O10's recommendation, "no activity" is one more thing a filter can hide.
   `visibleFeatures` takes the years of each feature's linked entries, and
   an entry may be linked to several features.
10. **AC13 to AC15.** They take the boundary as an area with parts. Add to
    AC14: "With a boundary of two rectangles, a point in either is inside,
    and a point between them is outside. A point in a hole is outside."
11. **Notes.** Replace the sphere and haversine with M6's plane on the
    ellipsoid, used for area, length, the crossing check, `containsPoint`
    and the centroid.

### S03-7 Schema v3

1. **`map_features`.** `type` TEXT NOT NULL with CHECK
   `length(trim(type)) > 0` and no list, as plain text in Drift (not
   `textEnum`). `geometry` TEXT NOT NULL as plain text, with the
   `json_valid` CHECK when available. `activity` TEXT, nullable, CHECK one
   of the 7 or null. Add CHECK
   `(practice_key IS NULL OR activity IS NOT NULL)`. The rest as written.
2. **New shared table `entry_features`.** The common columns, `property_id`
   (FK, D14), `log_entry_id` (FK) and `map_feature_id` (FK), with indexes on
   the last two and no UNIQUE (D8). The id is the UUID v5 of the entry id
   and the feature id. **Don't add `log_entries.map_feature_id`.**
3. **AC3, replace.** "Given a `map_features` row with an `activity` outside
   the 7, an empty or spaces-only `name` or `type`, a `practice_key` with no
   activity, or a `geometry` that isn't JSON, then writing it fails. A row
   with a `type` the app doesn't know, or with no activity, is stored."
4. **AC4, add.** "`add` and `update` write the canonical text (S03-6 AC2).
   `update` throws an `ArgumentError` when the kind would change. Given rows
   written by SQL with an unknown type, a `GeometryCollection`, or text that
   isn't GeoJSON, then `watchForProperty` still returns every row: the first
   as the 'other' type of its kind, the others with no shape and a reason.
   Updating another field of such a row leaves its `geometry` text as it
   was."
5. **AC5, replace.** "Given `EntryFeatureRepository.setFeatures(entryId,
   featureIds)`, then the entry's live links are exactly those features:
   missing ones are added, or restored by clearing `deleted_at` on the same
   row, and others are soft-deleted. A feature of another property, or a
   deleted feature that isn't already linked, throws an `ArgumentError`. A
   link to a feature deleted since is kept. Linking and unlinking are
   recorded (the registry turns history on), and the entry's `updated_at`
   doesn't change. [unit]"
6. **AC6.** `setBoundary(propertyId, area)` takes an area and stores a
   `Polygon` or a `MultiPolygon`. The rest as written.
7. **AC8.** `watchEntryYearsByFeature` reads through `entry_features`, and
   leaves out deleted links and deleted entries.
8. **Notes, replace** "Feature edits aren't written to `changes`" with: "In
   the registry (S03-21), `geometry` is one field, `activity` and
   `practice_key` are one group, and `property_id` and the three
   `entry_features` ids are set once. History is on for
   `map_features.geometry`, `properties.boundary` and `entry_features`. One
   save of a drawing is one change." Deleting a feature leaves its links
   (Q57).

### S03-8 Map tab

1. **AC3.** The seam is `core/map/` (`map_surface.dart`, `map_scene.dart`,
   and the flutter_map implementation under `core/map/surface/`). A unit
   test fails if `package:flutter_map` or `package:latlong2` is imported
   anywhere else in `lib/`. The surface also reports a vertex's position
   while it is dragged, and exposes the camera's centre, zoom and visible
   bounds. Rotation is off.
2. **AC4, add.** "Areas are ordered largest first, so a small area inside a
   large one is on top and takes the tap. A point is described by its type,
   not an icon. A feature with no shape isn't in the scene."
3. **AC7, replace** `core/map/base_layer.dart` with
   `assets/map/base_layer.json` and a strict parser (M8): `format`,
   `version`, and layers with `id`, `name`, an `https` `tileUrl`, `minZoom`,
   `maxNativeZoom`, `tileSize`, `attribution`, `attributionUrl`, `source`
   and `retrieved`. A URL that isn't `https`, or a missing field, fails the
   parse. The map's deepest zoom is `maxNativeZoom` plus 3.
4. **New AC, the tile store** (MAP-10). "Given a tile fetched once through a
   fake HTTP client, when it is asked for again with a client that throws,
   then it is shown: also with the clock 400 days on, and whatever the first
   response's headers were (`max-age=1`; `no-cache` with `Expires: -1`;
   none). A tile never fetched, offline, is blank and reports the failure
   (AC8). Files are `map_tiles/<layer id>/<z>/<x>/<y>` under the app support
   folder, written to a temporary name and renamed. With the store over its
   cap (`maxTileStoreBytes`, 500 MB; the test uses a small one), start-up
   removes the least recently used until it fits. Requests carry the
   application id as the user agent and nothing about the property. [unit,
   with `MockClient` and a temporary folder]"
5. **New AC.** "Property details shows 'Saved imagery: 38.2 MB' and 'Clear
   saved imagery', which empties the store after a confirmation. [widget]"
   S03-22's backup rules and S03-26's export leave `map_tiles/` out.
6. **New AC.** "'+' and '−' buttons zoom one level each, are 48 dp, and are
   disabled at the ends of the zoom range. [widget]"
7. **AC11, replace** "pan, pinch zoom and rotate work one-handed" with "pan
   and the zoom buttons work one-handed". Add: "The handoff records, from
   the service itself: the tile URL, the deepest zoom with real imagery,
   whether labels are in the same service, the credit text as the service
   gives it, and one tile's response headers." Add a manual check: "With a
   release build and a seeded property of 300 features, 20,000 points and a
   2,000-point boundary, pan, zoom and dragging a handle stay smooth. QA
   records the slowest frames from the performance overlay."
8. **Notes.** Delete the Google Maps note. Replace "Check whether the
   installed flutter_map keeps tiles on disk" with a pointer to M7. The tile
   provider comes from a provider in `core/map/`, which widget tests
   override. Add `http` to CLAUDE.md's stack table once its publisher is
   confirmed.

### S03-9 Points

- The add sheet also lists "Point at the centre of the map", which opens the
  form for a point at the crosshair.
- `LocationService` goes in `core/platform/` (D10), not `core/location/`.

### S03-10 Feature details, and log entries on the map

- **AC1, add.** A line shows its length ("3.18 miles"). A feature with no
  shape shows "Shape can't be shown in this version" and has no "Edit
  shape".
- **AC8.** The picker saves through
  `EntryFeatureRepository.setFeatures`. With the one-feature assumption it
  passes none or one. The form shows every linked feature it finds.
- **AC9.** With several: "Location on map: Feeder 1, Feeder 2 and 4 more".
- **Notes.** The route is `/map?propertyId=<id>&featureId=<id>`, and opening
  it switches the current property first (F10).

### S03-11 Lines and areas

- **AC1, add.** A crosshair at the map's centre and an "Add point" button
  (56 dp) add a point there. "Add my position" adds one from a single GPS
  fix, with S03-9 AC2's accuracy line and warning. Taps still add points.
  Double-tap zoom is off while drawing or editing.
- **AC6, add.** While a handle moves, only its two edges are checked, and a
  crossing shows in the bar without ending the drag. The full check runs on
  Save.
- **AC9, add.** The device check includes drawing an area by walking its
  corners with "Add my position" in airplane mode over blank imagery, and
  moving a handle with a gloved hand.
- **Notes.** Handles are markers with a 48 dp target on flutter_map's own
  layers. No drawing plugin.

### S03-12 Property boundary

- The boundary is an area with parts throughout. The sheet's acreage is the
  sum.
- If the owner answers O11 with "several": the boundary sheet gets "Add
  another tract", which draws one more part, and "Delete this tract" on a
  tapped part. Otherwise add to section 3: "A boundary of several tracts
  (stored and measured; no tool to draw a second yet)".

### S03-13 Filters and the legend

- The year filter reads the links (S03-7 AC8).
- With O10's recommendation: a "No activity" chip and legend row, in grey.

### S03-19 Where each entry was logged

- **AC6 and S03-6 AC15.** "On site" is inside any part of the boundary. Add
  the two-tract case to the widget test.
- **AC8.** The fallback uses the entry's feature only when it has exactly
  one. With several, it uses the on-site logged position.
- **Notes.** The position is stored as the phone reports it (WGS84), never
  rounded and never converted. The three columns are one set-once group in
  the registry.

### Other

- **S03-14 AC11.** Takes the geometry type. With several parts, it uses the
  largest part's centroid.
- **S03-20 AC3.** The imagery credit comes from `base_layer.json`. With O13,
  add to "Important": "Loading map imagery tells the imagery provider's
  server roughly where your property is. Nothing else is sent."
- **Open questions.** Record O8 to O14. Q49: no caching package is needed
  (M7). Q52: see O10. Q60: an entry may count for several features.
- **Out of scope (section 3), add.** Choosing several features on one entry
  (if O9's picker stays single); restoring an earlier shape from history;
  saving imagery ahead of time (MAP-11, see O14).
- **Before S03-8 starts.** The half-day imagery check on a phone (O8), with
  the result written into Q49.

## 7. Not recommended, and left for later

- **A drawing or tile-caching plugin.** See 3.3 and 3.4.
- **A spatial index, or SpatiaLite.** Hundreds of features are filtered in
  Dart in well under a millisecond.
- **A general `attributes` JSON column on features.** It would merge as one
  opaque field. A bearing or a capacity is a nullable column when needed.
- **Storing acreage or length.** Derived (D18).
- **A screenshot of the live map for the report.** See 3.6.
- **Converting between NAD83 and WGS84.** Smaller than the GPS error.
- **A `kind` column.** The geometry says it.
- **Left for later because they are cheap then:** snapping; adding or
  removing a point on a saved shape; a "removed on" date so a retired feeder
  stays on past years' maps (a nullable column); counting a fix just outside
  the boundary, but within its own accuracy, as on site (a pure rule over
  nothing stored); a layer showing where entries were logged or photos were
  taken (derived).
