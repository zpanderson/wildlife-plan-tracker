# Map overview design (MAP-14, the rest of Sprint 4)

Written by the architect on 2026-12-04, at `sprint-04` commit `f76dbc4`
(v0.3.1 built). Line numbers are that commit's.

It designs what is left of MAP-14, the overview map of all properties, for
v0.4.0, and goes through the rest of Sprint 4's planned work for anything
else that needs a decision before stories are written. It builds on the
[map design](map.md), the [map and address design](map-and-address.md)
(4.3 and section 8) and [D1 to D27](decisions.md). The sync design pass
(O6) is not part of it.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [Findings, ranked by the cost of fixing them later](#3-findings-ranked-by-the-cost-of-fixing-them-later)
4. [The design](#4-the-design)
5. [The rest of Sprint 4: what needs a decision](#5-the-rest-of-sprint-4-what-needs-a-decision)
6. [Architecture decisions to record](#6-architecture-decisions-to-record)
7. [For the owner](#7-for-the-owner)
8. [Proposed stories](#8-proposed-stories)
9. [Left for later, and not recommended](#9-left-for-later-and-not-recommended)
10. [County lines and names, as an option (O37)](#10-county-lines-and-names-as-an-option-o37)
    (added later on 2026-12-04; it replaces the "County lines, not now"
    paragraph of 4.6, question 2 of section 7 and S04-17's data)

## 1. Verdict

**The overview fits what v0.3.1 built, with no schema change and nothing
stored.** `propertyMapPoint` already gives each property its point (D22),
`MapScene.properties` is already a list (`core/map/map_scene.dart:278`), and
the Map tab's picker already exists (D25). What is left is one flag of app
state, three small pure functions (which properties are placed, which share
a marker, where the camera goes), a few fields on the scene's marker, one tap
callback on `MapSurface`, and one small bundled data file.

Three things would be expensive to get wrong, and each has a cheap right
answer now:

1. **What the overview is.** It is a state of the Map tab, never "no current
   property" and never a stored setting. Nine files read the current property
   and expect one; none should learn about the overview (D28).
2. **Who may set the current property.** D25 says one function; the code has
   two writers (finding V1). The overview ends when a property is chosen, so
   it needs the one place D25 promised. Members, invites and links will add
   more selectors, so this is cheapest now.
3. **Where grouping and labels are decided.** In a pure function that fills
   the scene, never in the renderer (D29, as D21 and D26 already work), so a
   property is never hidden under another marker and the tests need no map
   package.

With no signal the overview works without imagery: markers and names over a
bundled outline of Texas (D30). Saved imagery starts at zoom 10
(`core/domain/map/tile_math.dart:12`) and a view of all of Texas is near zoom
5, so nothing saved covers it, and I recommend not building a second
downloader for it.

Of the rest of Sprint 4, three items need a decision before stories and get
one here: the "Discard?" prompts (item 3, D31), the last notification (item
13) and what a restored phone forgets (item 24). The others are plain
stories (5.6).

One thing could not be done from here: the outline's data. The cloud
machine's proxy refuses the Census Bureau's site, so the file's size is an
estimate and someone with a browser has to fetch it (section 7, question 4).

## 2. What was checked

- Read: `CLAUDE.md`, `docs/requirements.md` (MAP-1, MAP-10, MAP-11, USR-2,
  NFR-2, NFR-3, NFR-5, NFR-7, NFR-8, NFR-15), `docs/design/`, and
  `docs/backlog/sprint-04.md` ("Planned so far", "MAP-14: what it needs",
  carried-over items 1 to 28, the out of scope table and both triage
  tables). MAP-14 is not in `docs/requirements.md` yet; its wording is in
  `sprint-03.md` section 5 and Q109.
- The code under `app/lib/`: `core/map/` (scene, surface, tile store, base
  layer, imagery saver), `core/domain/map/` (`inner_point.dart`,
  `map_filter.dart`, `tile_math.dart`), `features/map/` (`map_screen.dart`,
  `map_data.dart`), `core/widgets/property_switcher_sheet.dart` and
  `property_title.dart`, `core/app/` (current property, routes,
  notifications, `property_route.dart`), `app.dart`, the properties
  screens, the reminder rules and `ReminderSync`, `DeviceIdentity` and the
  restore clean-up, and `test/support/fake_map_surface.dart`.
- One throwaway calculation outside the repo (Web Mercator arithmetic, the
  same formulas as `tile_math.dart`), at 31°N with 256 dp tiles:

  | Zoom | Meters per dp | A 360 dp screen is | 96 dp is |
  | --- | --- | --- | --- |
  | 5 | 4,193 | 1,510 km | 403 km |
  | 6 | 2,097 | 755 km | 201 km |
  | 8 | 524 | 189 km | 50 km |
  | 10 | 131 | 47 km | 12.6 km |
  | 12 | 33 | 12 km | 3.1 km |
  | 15 | 4.1 | 1.5 km | 0.4 km |

  Texas (about 25.84 to 36.50°N, 106.65 to 93.51°W) fits a 360 by 560 dp
  map with 64 dp padding at zoom 4.6, and a 411 by 700 dp map at 4.9. The
  tiles over that box number 1, 1, 1, 1, 1, 4, 9, 25, 90 and 360 at zooms
  0 to 9: 493 in all.
- **Not checked, and how to check it:**
  - *The outline's data.* `curl` to `www2.census.gov` returned 403 from the
    session's proxy, as `usgs.gov` did for O23, and GitHub access to other
    repositories is not enabled. So the outline's point count and size
    (section 4.6) are estimates. S04-17's first criterion measures the real
    file.
  - *How a marker with a label under it lays out in flutter_map 8.3.2*
    (`Marker.alignment`, so the disc's center sits on the point). Read from
    the existing marker code, not run. S04-13 tests it on the real surface
    with blank tiles, as `test/core/map/property_marker_surface_test.dart`
    does for today's marker.
  - *How the wide view looks on a phone:* the label's width, the outline's
    color on imagery, and the offline view. S04-15's manual check.
  - No app code was changed and no tests were run; this is design only.

## 3. Findings, ranked by the cost of fixing them later

| # | Finding | Cost of changing it later |
| --- | --- | --- |
| V1 | The current property has two writers | Each new selector (invites, links, sync) copies one of them; the overview's "ends when a property is chosen" would hang on whichever was forgotten |
| V2 | The overview could be built as "no current property" or as a remembered setting | Nine files that read the current property would each need a new case, or a restart would open on no property (against USR-2) |
| V3 | The scene's marker is one per property, with no group, label or selection, and takes no taps | Low now (additive); high if grouping were put in the flutter_map layer, since the tests and any later renderer would have to repeat it |
| V4 | The map point's source texts live in the properties feature | The overview, in the map feature, can't import them (D10); a copy would drift |
| V5 | The Map tab's overlay layout and network check are private to a 2,029-line file | A copy for the overview would have to follow every later layout fix |
| V6 | "The zoom that shows Texas" doesn't show Texas on a phone | Low: a constant; it matters only because the overview's empty and one-property views use it |
| V7 | Saved imagery starts at zoom 10; the wide view is zoom 5 to 9 | None if the overview never depends on imagery (D30) |

**V1. Two writers.** `selectCurrentProperty`
(`core/app/current_property.dart:39`) writes `lastPropertyId`, and so does
the router's `selectProperty` for `/home?propertyId=`
(`app.dart:436` to `449`, the write at line 444), which can't call the first
because it has no `WidgetRef`. D25 says "every picker sets it through
`selectCurrentProperty`". Nothing is wrong today, because both do the same
one thing. The overview makes selecting do a second thing.

**V2. What the overview is.** `currentPropertyProvider` or
`currentPropertyIdProvider` is read in 9 files outside its own (10 places),
and `MapScreen` (`features/map/map_screen.dart:93`) builds
`_PropertyMap` from it. `pickCurrentProperty` never gives null while a
property exists (`current_property.dart:11`). That is worth keeping.

**V3. The marker.** `SceneProperty` (`map_scene.dart:143`) has
`propertyId`, `name`, `point` and `approximate`. The surface draws each
under `IgnorePointer` (`core/map/surface/flutter_map_surface.dart:393` to
`409`) and has no callback for it (`core/map/map_surface.dart:213`, `217`).
At the zoom that fits Texas, 32 dp is about 150 km, so two properties in
neighboring counties would sit on top of each other with one hidden.

**V4. The texts.** "From the property boundary", "Placed on the map", "From
the address (approximate)" and "Not placed" are in
`features/properties/property_texts.dart:104` to `107`. `placeOnMapLabel`
already moved to `core/app/property_labels.dart` for the same reason.

**V5. The overlays.** `_MapOverlays` (`map_screen.dart:1541`),
`_MapButtons` (`:1851`), `_OfflineBanner` (`:1910`), `_SnackBarProbe` and
the network check (`_checkNetwork`, `:786`, with `_onTilesFailed` and
`_onTilesRecovered`) carry the fixes of D03-111, D03-140 and S03-32 AC6 and
AC10.

**V6. Texas.** `texasZoom` is 6 (`map_surface.dart:19`), at which a 360 dp
screen is 755 km across; Texas is about 1,250 km wide. The fit is near
zoom 4.6 to 4.9 (section 2).

**V7. Imagery.** The surface's background is plain gray
(`flutter_map_surface.dart:195`) and a tile that isn't stored and can't be
fetched is blank (`core/map/tile_store.dart:113`). Viewed tiles are kept
whatever their zoom, so a wide view opened once with signal shows again
without, until the 500 MB cap trims the least recently used
(`tile_store.dart:263`).

## 4. The design

### 4.1 The overview's place: how it is entered and left

**It is a state of the Map tab, held in one flag for the app's run.** A
provider in `core/app/` (for example `mapOverviewProvider`, a
`NotifierProvider<…, bool>` in `core/app/map_overview.dart`) says whether
the Map tab shows the overview. It is never written to the database or to
`local_settings`: after a restart the Map tab opens the last-used property,
as USR-2 asks.

**The current property doesn't change.** While the overview shows, Home,
Entries and "Log work" go on showing the current property. Nothing reads
"no property".

| | |
| --- | --- |
| **Enter** | The Map tab's title opens "Switch property" with a first row, "All properties". The row shows only on the Map tab's sheet, and only with two or more properties. Home's sheet doesn't have it. |
| **Title** | "All properties", with the same arrow, through `PropertyTitle`. It is always enabled: the overview has no tools. |
| **The sheet while it shows** | One check, on "All properties". Otherwise the check is on the current property, as today. |
| **App bar** | No "Filters" and no legend: both belong to one property. |
| **Leave** | (1) "Open map" on a marker's sheet (4.3). (2) Choosing a property in the sheet. (3) Choosing a property anywhere else: Home's sheet, the Properties tab, a reminder's route, a new property saved. (4) System back, which returns to the current property's map. (5) A Map route that names a feature (an entry's "Location on map"). |
| **After leaving** | The Map tab shows the current property where `mapStart` says, as when the tab first opens. |

Rule (3) is the one to weigh: choosing a property *anywhere* ends the
overview, even when it is the property already current. It keeps D25's
promise in its simplest form: after you pick a property, every tab shows
it. The other choice, the Map tab staying on the overview until left there,
would leave Home on B and the Map on "All properties" after a reminder for B
is tapped.

**How (V1).** `selectCurrentProperty` becomes the one writer of
`lastPropertyId` and also turns the flag off, in that order. The router's
`selectProperty` (`app.dart:436`) calls the same code after its existence
check; a small class behind a provider, which both a `WidgetRef` and a
`Ref` can read, is enough. A test scans `lib/` and finds
`SettingKeys.lastPropertyId` written in one file. Because "the property is
already current" changes no provider, the flag is turned off explicitly and
never derived from a change of id.

Rule (5) can't lean on that: `OpensForProperty` selects its property only
when it first opens (`core/app/property_route.dart:54`; triage R6.4), so a
second link on the same branch selects nothing. `MapScreen` therefore turns
the flag off itself whenever its route carries `featureId`. R6.4 itself can
stay where the triage put it.

**The screen.** `MapScreen` (`map_screen.dart:93`) builds a separate widget
for the overview, in its own file (`features/map/overview_map.dart`), when
the flag is on and there is a property. It does not add a mode to
`_PropertyMapState`, which holds every tool's state. Two things follow for
free: no tool can be running in the overview (the title is disabled while
one runs, `map_screen.dart:284`), and coming back builds a fresh property
map, which fits the camera by `_fitOnce` (`:820`) with no extra rule.

The overview has no "Add" button, no long-press, no crosshair and no "Go to
my location" (GPS has no part in it, NFR-8). Its buttons are "+", "−" and
"Show all properties", which fits the view again (4.5).

V5: the overlay layout, the offline banner, the zoom buttons and the
network check move to files of their own in `features/map/`, with no change
in behavior, and both maps use them.

### 4.2 What the overview draws

**The data.** A pure list, one item per property, made from the rows
`propertiesProvider` already gives (in name order):

```
propertiesProvider                     core/data, exists
  -> overview properties               features/map/overview_data.dart
     (id, name, county, acres,         each row through propertyMapPoint (D22)
      PropertyMapPoint)
  -> placed / not placed               core/domain/map/overview.dart, pure
  -> markers at the camera's zoom      pure
  -> buildOverviewScene(...)           core/map/map_scene.dart, pure
  -> MapSurface(scene, onPropertyTap)  D21
```

Every property with a point is placed, whatever its source: here a property
with a boundary gets a marker too, at the boundary's inner point. (On its
own map it has none, because its outline shows it; `map_data.dart:170`.)

**One marker.** The fixed house on its white disc (D26, Q172), 32 dp, with
the property's name under it: one line, ellipsized, white on a dark pill so
it reads on imagery and on the gray background (NFR-5). The disc's center
is on the point. The whole marker, disc and label, is one box of
`overviewMarkerWidth` by `overviewMarkerHeight` (96 by 56 dp, named
constants) and one touch target. The source is not drawn on the marker
(Q172 keeps the two point sources looking alike); the sheet says it (4.3).

**Markers that would overlap become one.** A pure function,
`groupOverviewMarkers(placed, zoom)`:

- positions are Web Mercator world coordinates in dp at `zoom` (256 dp
  tiles; the formulas of `tile_math.dart`, without the floor);
- in list order, a property joins the first marker whose anchor is nearer
  than the box's width in x and nearer than its height in y; otherwise it
  starts a marker and is its anchor;
- a marker is drawn at its anchor's point. With one property it shows the
  house and the name; with more it shows the count in the disc and "3
  properties" under it.

So no two markers' boxes overlap, no label covers another, and no property
is hidden: each is in exactly one marker. The same list and zoom always
give the same markers.

The screen calls it with the camera's zoom rounded down to a half level and
again only when that value changes, so markers don't regroup on every frame
of a pinch, and the real spacing is never tighter than the grouping
assumed.

| Properties | What shows |
| --- | --- |
| 1 (others not placed) | One marker, in a view of Texas |
| 2, far apart | Two markers with their names, fitted |
| 2 near and 1 far | At the fit, the near two are one marker, "2 properties"; its sheet lists both and offers "Zoom in" |
| 10 across Texas | Markers and a few groups; zooming in splits the groups |
| 50 in one county, seen from the state view | One marker, "50 properties"; its sheet scrolls; "Zoom in" fits them |
| Two at exactly the same point | One marker at every zoom; the sheet is the way to each |

The box is wide because of the label: at the zoom that fits Texas, 96 dp is
about 480 km, so only properties far apart stand alone there. That is the
price of names that never collide. The fit (4.5) is to the properties, not
to the state, so two properties 100 km apart open at about zoom 8, well
apart. The two constants are for the phone check to tune.

**The scene (D21).** Additions, all with defaults that leave today's
callers and the report untouched:

- `SceneProperty` gains the ids it stands for (`memberIds`, the anchor
  first; one id for a single), `label` (null on a property's own map, where
  no label is drawn) and `selected`. `propertyId` stays, as the anchor's.
- `MapScene` gains `reference`: lines drawn above the imagery and under
  everything else, which take no taps (4.6). The private constructor and
  the four methods that copy a scene (`map_scene.dart:253`, `:294` to
  `:350`) carry it.
- `MapSurface` gains `onPropertyTap(propertyId)`. Without it a marker takes
  no taps, as in v0.3.1 (S04-4 AC4 stands). With it, the tap is found in
  `_hitAt` (`flutter_map_surface.dart:298`) by a tag, as a point's is, so a
  double tap still zooms. A long-press still reaches the map.
- `FitToBounds` gains an optional deepest zoom (4.5).
- `FakeMapSurface` gains `tapProperty`.

The renderer draws what the scene says: it never groups, never makes a
label and never chooses a picture.

### 4.3 Tapping a marker

**A tap opens a sheet and changes nothing.** The marker is drawn selected
while its sheet is open, as a feature is. The sheet lists the marker's
properties, one row each:

- the name, in full (two lines at most);
- county and acres (`propertySubtitle`, as the Properties tab);
- where the point came from: "From the property boundary", "Placed on the
  map" or "From the address (approximate)";
- a button, "Open map".

With several properties the sheet has a title, "3 properties here", and
"Zoom in", which fits those properties (4.5) and closes the sheet. "Zoom
in" is left out when they all share one point.

"Open map" calls `selectCurrentProperty`. That makes the property current
for the whole app and ends the overview (4.1), and the Map tab shows it.

Why not switch on the tap itself: under D25 a tap would change the property
that Home and "Log work" use. A mis-tap on a map, in gloves, would then log
work to the wrong property with nothing on Home's log form to say so until
the user looks at the title. The sheet costs one more tap and also shows a
name the marker had to shorten. It is section 7's question 1.

The sheet's rows are read by id from the live list, so a property that is
renamed, or (with sync) removed on another phone while the sheet is open,
changes or leaves its row. When the overview ends by any route, its open
sheet closes (the same care `map_screen.dart:274` to `277` takes for the
property map's sheets; triage R3.2).

### 4.4 Properties with no map point

A property is "not on the map" when `propertyMapPoint` gives no point: none
stored, or a stored point this version can't read (D16; never rewritten by
looking).

- While there is at least one, a small card at the top left, where the
  filter bar and the offline banner go, says "2 properties aren't on the
  map" (or "1 property isn't on the map"), with "Show".
- "Show" opens a sheet, "Not on the map", with a row per property: its
  name, "Not placed" or "Shape can't be shown in this version" (the
  existing `unreadableShapeLabel`), and a "Place on map" button.
- "Place on map" pushes the existing route,
  `AppRoutes.placeOnMap(propertyId)`. It is in `core/app/`, so the map
  feature imports nothing from the properties feature (D10), and it doesn't
  change the current property. Property details offers the same button for
  an unreadable point (`map_point_row.dart`), so the overview follows it.
- After "Save" the user is back on the overview. The property leaves the
  list and gets its marker, the sheet closes when its list is empty, and
  the camera fits again, because the set of placed points changed (4.5).

When no property is placed, the map shows Texas with the card.

V4: the source texts move to `core/` (for example a `label` beside
`MapPointSource`, or `core/app/property_labels.dart`), and Property
details reads them from there.

### 4.5 The fit

One pure function, `overviewStart(points)`:

| Placed points | Camera |
| --- | --- |
| None | Fit `texasBounds` (a constant in `core/domain/map/`, so the pure rule can read it) |
| One | Fit `texasBounds` stretched to hold the point, so the view says where in Texas it is, and a point outside Texas still shows |
| Two or more | Fit the points' bounds with `overviewFitPadding` (72 dp, so no marker's box is cut by an edge), no deeper than `propertyZoom` (15) |
| Two or more at one point | Center on it at `propertyZoom` |

- *Far apart across Texas:* the fit lands near zoom 5.
- *All in one county:* near zoom 10 or 11.
- *Two adjoining tracts:* the cap at zoom 15 keeps the view about a mile
  across instead of zooming to the fence between them.
- *One alone* gets the state view because there is nothing to tell apart,
  and a lone marker on unlabeled imagery (O19) at zoom 10 says little.

The camera fits when the overview opens, when "Show all properties" is
pressed, and when the set of placed points changes (a property placed,
moved, removed or added). Nothing else moves it: renaming a property or
editing its acres doesn't.

`FitToBounds` needs the optional deepest zoom because today a fit goes as
deep as the layer allows (`flutter_map_surface.dart:590`). `texasZoom` and
the property map's empty start stay as they are (V6); moving that start to
`texasBounds` is a one-line change for whenever it is wanted.

### 4.6 With no signal, and the outline of Texas

**The overview needs no imagery.** With none, it shows the markers, their
names and the not-placed card on the gray background, and every tap works.
That is D20 ("everything except imagery works without it") applied to the
wide view.

**What the tile store gives without more work.** A wide view opened once
with signal shows again without, since viewed tiles are kept at any zoom
(V7). Zoomed in to 10 or deeper, a property whose imagery was saved
(S03-28) shows its own tiles, and the land between properties is blank.
The offline banner says so; the overview's wording should end "Your
properties still show." in place of "Your map features and GPS still
work."

**A bundled outline of Texas, yes.** On a blank background two markers say
nothing about where they are; and with signal, the imagery has no labels
(O19), so the state's shape helps there too. It is drawn always, so the
overview looks the same with and without signal and nothing has to detect
which.

- A data file, `assets/map/reference_lines.json`, read by a strict parser
  like the other data files (D13): `format`, `version`, and a list of
  lines, each with a permanent `id` (`texas`), a name, `source`,
  `retrieved`, the license, and its rings as longitude and latitude pairs
  to 4 decimal places (about 11 m, far finer than the view needs).
- Source: the U.S. Census Bureau's cartographic boundary file for states
  at 1:20,000,000, which is public domain. My estimate is a few hundred
  points and under 20 KB; it could not be fetched from here (section 2).
- The parser checks ranges and caps the points (2,000 in all), so a
  refreshed file (CAD-4) can't make the map slow.
- It is loaded when the overview first opens, never at start (NFR-3). If
  it can't be read, the overview shows without it; the fit uses the
  `texasBounds` constant and never waits for the file.
- Drawn as the scene's `reference` layer: a thin solid light line (1.5 dp,
  white at about 60%, named constants), unlike a property's boundary, which
  is dashed and 3 dp.
- About's "Data sources" gains a line for it.

**County lines, not now.** *(Replaced by section 10: the owner asked for
county lines and names as an option, O37.)* 254 counties are perhaps ten
times the data (not measured), and lines with no names say little; names
would need label
placement, which is where a GIS starts. The file's format takes a second
entry later (keyed by the FIPS codes `counties.json` already has), with no
change to the parser or the scene. It is question 2.

**No tiles in the APK, and no second downloader.** Saving the wide view's
imagery for the whole state's box would be 493 tiles down to zoom 9
(section 2), well inside `maxSavedTiles`, and the tile store and planner
could do it. But unlabeled imagery at state scale shows little that the
outline doesn't, it would add a button, a progress state and a USGS bulk
request to a screen that is for choosing a property, and it is cheap to
add later. It is question 3.

### 4.7 What changes and what doesn't

| | |
| --- | --- |
| **Schema, backups, sync** | Nothing. No table, column, `local_settings` key or backup content changes. v0.4.0 needs no migration for MAP-14. |
| **Stored on the phone** | Nothing new. The overview flag lives for the app's run. Tiles viewed on the wide view go into the tile store like any others. |
| **New pure code** | `core/domain/map/overview.dart` (placed and not placed, grouping, the fit); `buildOverviewScene` and the scene's new fields in `core/map/map_scene.dart`; the reference lines' parser in `core/map/`. |
| **Changed** | `selectCurrentProperty` and the router's selector (V1); `MapScreen` (which widget it builds); `PropertyTitle` and the switcher sheet (the row); `MapSurface`, the flutter_map surface and the fake (the tap, the label, the count, the reference layer, the fit's deepest zoom); the overlays moved out of `map_screen.dart` (V5); the source texts moved to `core/` (V4). |
| **New asset** | `assets/map/reference_lines.json`, declared in `pubspec.yaml`. |
| **New package** | None. |
| **Unchanged** | `propertyMapPoint`, `mapStart`, the property's own map and its tools, "Place on map", the tile store, `base_layer.json`, the legend, the report's use of the scene. |

Cost: rebuilding the list parses each property's boundary to find its inner
point. map.md 3.7 measured 0.6 ms for 2,000 points on the host, so 50
properties with large boundaries are tens of milliseconds on a phone, once
per change of the properties table and only while the overview is open.
No cache is needed until a phone shows otherwise.

### 4.8 Sync, members and later features

Nothing in MAP-14 is expensive to change once sync and members exist,
because it stores nothing and reads only what is already shared.

| Later feature | What the overview needs then | Settled now by |
| --- | --- | --- |
| Drive sync (SYN-*) | Nothing. `map_point`, the boundary and the address's point already merge as designed (D15, D22). | Nothing stored |
| Members and sharing (USR-4, USR-5) | "All of the user's properties" is every live property row on the phone, which will include properties shared with the user. A property removed on another phone leaves the stream, its marker and any open sheet. | Rows read by id from the live list (4.3) |
| Roles (USR-4) | "Place on map" is the same write as Property details' (`setMapPoint`, through the one write path, D5), so the role check attaches there, and Viewers get no button. | No second write path |
| A second selector (an invite accepted, a shared link) | It calls the one selector and so ends the overview. | V1, D28 |
| The report (RPT-6) | Nothing: the report is one property's. The scene's new fields have defaults. | D21 |
| The Play Store (NFR-7) | Nothing new to declare: the wide view's tile requests are the imagery requests About already describes. | — |

Two things would be expensive, and the design avoids both: a stored "show
on the overview" flag or a per-user marker color (shared data to merge; if
ever wanted, it takes D27's shape), and a remembered overview mode in
`local_settings` (a restart would open on no property).

## 5. The rest of Sprint 4: what needs a decision

Item numbers are those of `sprint-04.md`, "Carried over from Sprint 3".

### 5.1 Item 3, the "Discard?" prompts: needs a decision (D31)

Today the entry form guards only new photos (`entry_form_screen.dart:948`),
the property form, the feature form and the chore editor guard nothing, and
a notification's Home route replaces the stack with `go`
(`core/app/notifications.dart:201`), dropping any form under it. Every
later form (census, report settings, members) would otherwise invent its
own.

- **Changed means different from when it opened.** Each form gives one
  snapshot of its raw inputs (the controllers' texts and the selections,
  as a record or list), taken when it opens and compared when it is about
  to close. Typing a letter and deleting it is not a change. It can't be a
  comparison of `…Fields` objects: none of the seven has value equality,
  and a form holding invalid text can't build one. A "touched" flag per
  control is easier to forget than one function per form.
- **One guard.** A widget in `core/widgets/` wraps the form: `PopScope`
  with the one dialog, for the app bar's back and system back alike. The
  entry form's photo rule (S03-16 AC5) and the map's "Discard this
  drawing?" keep their own wording and move behind it only if that is
  free. "Edit shape" asks when the shape has changed (observation 215).
- **Navigation that replaces the stack asks first.** While a guard has
  changes it is registered in a small provider in `core/app/`.
  `openNotificationRoute` checks it before `go`: "Discard" goes on; "Keep
  editing" drops the tap (the chore still shows on Home). In the same
  place, before `go`, it closes the old screen's dialogs and sheets, which
  is the tidy fix triage R3.2 was waiting for.
- **Nothing is saved as a draft**, and nothing is stored.
- A property deleted under an open form (`OpensForProperty._goHome`)
  doesn't ask; there is nothing to keep. Changes arriving from another
  phone under an open form are for the sync design pass.

### 5.2 Item 13, the last notification: a plain story once these are pinned

O22 decided it. Four points aren't settled by the sprint file:

1. **Which day.** "The last day the schedule covers" is the horizon's end
   (`horizonEnd`, 90 days, `planned_notification.dart:14`), unless the cap
   of 400 (`notification_requests.dart:13`, `:140`) cut the list first: then
   it is the day of the last request kept. It takes one of the 400 places.
   It fires at the reminders' time of day and never in the past.
2. **Whether at all.** It is scheduled when a reminder could ever come: a
   kind that is on in this phone's settings has something to remind of in
   what `ReminderSync.plan` already loads (`reminder_sync.dart:184`): a
   plan with practices, a report due date, or an enabled chore. That
   includes the case where nothing falls inside the 90 days but something
   would later, which is exactly when a silent stop loses a reminder. With
   every reminder off, or no plan, chore or due date, it isn't scheduled.
   A pure predicate, unit tested. See question 5.
3. **Its identity.** A new `ReminderKind` (the name is permanent, for
   example `scheduleEnds`) with one fixed key, so it has one id and a later
   run replaces it instead of adding another. It names no property and
   opens `/home`. It goes to the reminders channel, so muting reminders
   mutes it.
4. **Its end.** When background rescheduling arrives with sync, the kind is
   no longer planned, and `diffNotifications` cancels the one already
   pending (it cancels "a pending id that isn't planned"). No clean-up
   step is needed.

### 5.3 Item 24, what a restored phone forgets: confirmed

The sprint file asks the architect to confirm how. Clear
`SettingKeys.clearedByRestore` inside `DeviceIdentity.renew`
(`core/data/device_identity.dart:42`), before the new id is stored, and
drop the loop in `core/app/backup.dart:65`. Then the app's own restore and
Android's backup share one path: wherever a database arrives from another
phone, the device id is renewed (`ensure`, `:29`) and the phone's records
go with it. A crash between the steps leaves the id's two copies
differing, so the next start does it all again; clearing twice is
harmless, and a first start clears nothing. The notification prompt may
come one start late if Home asks before `ensure` finishes; pin "by the next
start".

### 5.4 Items 19 and 12, saving imagery and tiles that aren't images: plain

The sprint file already pins the texts and the constant. Two notes for the
criteria, no decision:

- `fetchAndStore` returns `int?` (`tile_store.dart:170`), where null means
  both "the request failed" and "couldn't be written". Give it a sealed
  result (stored, none there, request failed, write failed) and give
  `ImagerySaveResult` a stop reason (the user, storage, the connection)
  instead of more booleans. The count of failures in a row goes by the
  order requests finish, and any answer, a 404 included, resets it.
- Item 12 changes the same function (`_download`): a body that isn't an
  image is a failed request. Build the two in one batch.

### 5.5 Triage R8.4, asking again for an "unavailable" address: one rule

An "unavailable" answer is not remembered as the answer for that text, and
a lookup is only ever started by something the user does in an address
field (typing, after D23's pause, or returning to the field). Never by a
timer and never by the network coming back. Each request then has one user
action behind it, so it can't loop.

### 5.6 The others

| Item | Verdict |
| --- | --- |
| 1, 2, 4, 5, 6, 8, 14, 15, 17, 18, 20, 21, 22, 23, 26, 27, 28 | Plain stories. The sprint file's proposals are enough. |
| 7 (refusals behind `on Exception`) | Plain. Worth doing before sync, when another phone's change can make a write refuse. |
| 10 (the point limit in `areaProblem`) | Plain; the analyst decided it. |
| 11 (holes and parts against each other) | Plain, and it can move to the sprint that builds MAP-7 (Next), where such shapes first arrive. "Never show a negative acreage" is worth doing now. |
| 9 (the import wizard once its property is deleted), triage R6.1 and R6.2 | The sync design pass, as the sprint file says. |
| 16 | Done (S04-4). |
| 25 | Done (S04-4 AC8; `flutter_map_surface.dart:258` to `265`). |
| Triage R2.7 (`MapView.isEmpty` means "the start is Texas") | Not needed by this design: the overview has its own view type, so `MapView` gains no second reason to start at Texas. Writing the condition out is three lines of housekeeping. |
| Triage R6.4 (`OpensForProperty` selecting again) | Stays later; the overview doesn't depend on it (4.1). |
| Triage R1.4, R8.7 | Plain housekeeping. |
| Framing the map point by acres; address suggestions below Android 13; a switch for suggestions; "Go to my location" on "Place on map"; more types | Later, as the out of scope table has them. None needs a decision now. |

## 6. Architecture decisions to record

Added to `docs/design/decisions.md` as proposed, after D27. D28 builds on
D25 and replaces nothing.

| # | Decision | Consequences |
| --- | --- | --- |
| D28 | The overview of all properties is a state of the Map tab and nothing else: one flag in `core/app`, kept for the app's run, never stored and never a property. It doesn't change the current property (D25). Selecting a property ends it, whichever screen selects and even when that property is already current: `lastPropertyId` is written by one function, which also ends the overview. System back, and a Map route that names a feature, end it too. (V1, V2, MAP-14) | No screen meets "no current property", a restart opens the last-used property (USR-2), and a later selector (an invite, a link) can't leave the map on the overview. |
| D29 | The overview is drawn as a pure `MapScene` through `MapSurface` (D21). The scene carries each marker with the properties it stands for, its label and whether it is selected. Which properties share a marker is one pure function of their points, the zoom and the marker's size, so no marker covers another and no property is hidden. Renderers never group and never make a label. A tap on a marker opens a sheet and changes nothing; only "Open map" selects a property. Nothing about the overview is stored or synced, and the marker keeps its one fixed picture (D26). (V3, MAP-14) | The overview is tested without a map package, a mis-tap can't change the property that "Log work" uses, and sync has nothing to merge. |
| D30 | Lines that help place things on the map (the outline of Texas; later, perhaps, counties) are a bundled data file (D13) drawn as a scene layer under everything else. Imagery is never shipped in the app. The overview needs no imagery (D20): with none it shows the lines, the markers and their names. No imagery is fetched for it beyond what the camera shows. (V7, MAP-14, NFR-2) | The overview looks the same with and without signal, more lines are a data change, and nothing is asked of USGS in bulk for it. |
| D31 | A form asks before it drops what the user changed. "Changed" is one comparison per form: its raw inputs now against a snapshot taken when it opened. One guard widget asks, for the app bar's back and system back alike. Navigation that replaces the stack (a notification's Home route) asks the open guards first and closes the old screen's dialogs. Nothing is kept as a draft. (Carried-over item 3, triage R3.2) | Every form, present and later, behaves the same, and a tapped reminder can't silently discard a half-typed entry. |

## 7. For the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | **Tapping a property's marker on the overview: show a small sheet first, or switch to that property at once?** The sheet shows the name, county and acres, where the point came from, and "Open map". | The sheet first. There is one current property for the whole app (D25), so a mis-tap would otherwise change what Home and "Log work" use. It costs one more tap, and it is also how several properties under one marker are told apart. |
| 2 | **County lines on the overview, as well as the outline of Texas?** *(Answered: yes, lines and names, as an option, O37. Designed in section 10.)* | The outline only, for v0.4.0. County lines without names say little, and names need label placement. The data file can take them later with no other change. |
| 3 | **Imagery for the wide view with no signal: save nothing extra, or add a "Save imagery" for the overview?** With no signal the overview shows markers and names on the outline; a wide view you opened once with signal still shows. | Nothing extra now. Saving the state's box is about 500 tiles and could be added later on the same tile store. Unlabeled imagery at that scale shows little the outline doesn't. |
| 4 | **Can you download one file?** The outline comes from the Census Bureau's "Cartographic Boundary Files": the states file at 1:20,000,000 (`cb_2023_us_state_20m.zip`, public domain). The cloud machine is refused by census.gov, as it was by usgs.gov (O23). | Yes: send it to the main session, and the developer cuts Texas out of it. If you would rather not, the outline story (S04-17) waits and the overview ships without it; nothing else depends on it. |
| 5 | **The last notification (O22) when nothing is scheduled inside the 90 days.** Example: reminders are on, and the next window opens in five months. | Send it then too, on the 90th day: that is when a silent stop would lose a reminder. Don't send it when no reminder could ever come (every reminder off, or no plan, chore or report date). |

Things to know, with no decision needed unless you disagree:

- **"All properties" is the first row of the Map tab's "Switch property"
  sheet,** and shows with two or more properties. While it shows, the title
  reads "All properties". Home, Entries and "Log work" stay on the property
  you last chose.
- **Choosing a property anywhere ends the overview:** on Home, on the
  Properties tab, by tapping a reminder. The Map tab then shows that
  property. Back also leaves it. After a restart the Map tab opens your
  last property, not the overview.
- **Properties close together share one marker with a count,** so none is
  hidden under another and names never run into each other. Zooming in
  splits them; tapping lists them.
- **A property with a boundary shows as a marker too** on the overview, at
  a point inside its boundary. Boundaries themselves aren't drawn there.
- **Properties not yet on the map are counted in a small card,** which
  opens a list with "Place on map" for each.
- **One property alone, or none placed, shows a view of Texas.**
- **The overview has no "Add", no filters and no legend.** It is for
  finding a property and opening its map.
- **The "Discard changes?" prompt** (item 3) will appear on every form
  only when something was actually changed. If a reminder is tapped while
  a changed form is open, the app asks before leaving it.

## 8. Proposed stories

For the analyst. Numbers are suggestions and continue from S04-11. All are
for the rest of Sprint 4 (v0.4.0). The order puts the pure rules first;
S04-17 and S04-18 can slip without holding the others. Tags follow the
backlog's.

Build order: S04-12, then S04-13 and S04-14 (either order, different
files), then S04-15, then S04-16; S04-17 after S04-12 and S04-13, whenever
the file arrives; S04-18 last.

### Texts

Suggestions; the stories quote the final ones exactly.

| Where | Text |
| --- | --- |
| The sheet's first row on the Map tab, and the Map tab's title while the overview shows | "All properties" |
| A marker standing for several | "3 properties" |
| Its sheet's title | "3 properties here" |
| A row's button in a marker's sheet | "Open map" |
| The group sheet's button | "Zoom in" |
| The fit button's tooltip | "Show all properties" |
| The card for properties with no map point | "1 property isn't on the map", "2 properties aren't on the map", with "Show" |
| Its sheet's title | "Not on the map" |
| The offline banner on the overview | "You're offline. Imagery you've viewed or saved still shows, and other areas stay blank until you reconnect. Your properties still show." |
| About, "Data sources" | "State outline: U.S. Census Bureau cartographic boundary files" |

### S04-12 The overview's rules and scene

Traces to MAP-14, O17, D21, D22, D29. Pure Dart; no screen.

Criteria must pin:

1. From a list of properties, the placed ones (any source, a boundary's
   inner point included) and the ones not on the map: no point, or a
   stored point this version can't read, each with which it is. One
   property through `propertyMapPoint`, never a second reading of the
   columns. `[unit]`
2. `groupOverviewMarkers`: 4.2's rule. Cases: two at one point; two far
   apart; a chain A, B, C where B is near both and C is far from A (two
   markers whose boxes don't overlap); the same input in the same order
   gives the same output; a deeper zoom splits a group; 50 in one county
   at zoom 5 give one marker of 50. `[unit]`
3. No two markers' boxes overlap, for a seeded random set at several
   zooms. `[unit]`
4. `overviewStart`: each row of 4.5's table, including a point outside
   Texas and several properties at one point. `[unit]`
5. `buildOverviewScene`: one `SceneProperty` per marker with its anchor's
   id, every member's id, its label (the name, or "3 properties"), and
   `selected` for the selection, drawn last; the reference lines in
   `reference`; no boundary, feature or point. `[unit]`
6. `SceneProperty`'s and `MapScene`'s new fields have defaults: the
   property's own map builds the scene it built in v0.3.1, and every copy
   of a scene (`withMyLocation`, `hiding`, `withSketch`, `withMovingPoint`)
   keeps `reference`. `[unit]`
7. `core/domain/` stays pure (the existing imports test). `[unit]`

### S04-13 The surface draws and reports property markers

Traces to MAP-14, D21, D29, NFR-5. On the real surface with blank tiles,
and the fake.

Criteria must pin:

1. A marker with a label draws the house (or the count, for several) with
   the label under it; the disc's center is at the point, at two zooms.
   `[widget]`
2. With `onPropertyTap`, a tap anywhere in the marker's box reports its
   anchor's id; a double tap on it zooms and reports nothing; a long-press
   on it reaches the map. Without `onPropertyTap`, a tap reaches the map
   (S04-4 AC4 unchanged). `[widget]`
3. The touch target is at least 48 dp each way. A screen reader hears a
   button named with the label, and its action is the tap. `[widget]`
4. A selected marker is drawn on top with the wider outline. `[widget]`
5. `reference` lines are drawn above the tiles and under everything else
   and take no taps. `[widget]`
6. `FitToBounds` with a deepest zoom never goes deeper; without one it
   behaves as today. `[widget]`
7. Only `core/map/surface/` imports the map package (the existing test);
   `FakeMapSurface` has `tapProperty`. `[unit]`

### S04-14 "All properties": entering and leaving the overview

Traces to MAP-14, D25, D28, USR-2. Findings V1, V2.

Criteria must pin:

1. `SettingKeys.lastPropertyId` is written in one file of `lib/`; the
   router's `/home?propertyId=` goes through the same code. `[unit]`
2. On the Map tab, "Switch property" has "All properties" as its first row
   with two or more properties, and not with one. Home's sheet never has
   it. `[widget]`
3. Choosing it shows the overview: the title reads "All properties", the
   sheet's one check is on that row, and "Filters" and the legend button
   are gone. Home still shows the same property, and `lastPropertyId` is
   unchanged. `[widget]`
4. Each of these ends it, and the Map tab then shows the current property
   where `mapStart` says: choosing a property in the Map tab's sheet (the
   current one included); choosing one in Home's sheet; tapping one on the
   Properties tab; a `/home?propertyId=` route; saving a new property;
   system back. `[widget]`
5. From the overview, an entry's "Location on map" opens that feature's
   sheet on its property's map, including when the Map branch has opened a
   link before (R6.4's trace). `[widget]`
6. After the app restarts, the Map tab shows the last-used property.
   Nothing about the overview is in the database (a test reads
   `local_settings`). `[unit]` `[widget]`
7. With no property, the Map tab shows "Add a property to get started"
   whatever the flag. `[widget]`
8. The title can't be opened while a tool runs (S04-5 AC3 unchanged), so
   the overview can't be entered then. `[widget]`

### S04-15 The overview map

Traces to MAP-14, O17, D29, NFR-2, NFR-5. Findings V5.

Criteria must pin:

1. The overlay layout, the zoom buttons, the offline banner and the
   network check are in files of their own, used by both maps; the
   property map's existing tests pass unchanged. `[widget]`
2. The overview shows one marker per placed property or group, from
   S04-12, and fits by `overviewStart` when it opens. `[widget]`
3. Markers are grouped at the camera's zoom rounded down to a half level,
   and again only when that changes. `[widget]`
4. Tapping a marker opens its sheet with each property's name, county and
   acres, source and "Open map", and the marker is drawn selected while it
   is open. Nothing is selected or saved by the tap. `[widget]`
5. "Open map" makes that property current (Home shows it), ends the
   overview and shows its map where `mapStart` says, including for the
   property that was already current. `[widget]`
6. A group's sheet has its title and "Zoom in", which fits its properties
   no deeper than `propertyZoom`; no "Zoom in" when they share one point.
   A sheet of 50 rows scrolls. `[widget]`
7. The camera fits again when a property is placed, moved, removed or
   added, and on "Show all properties". Renaming a property doesn't move
   it. `[widget]`
8. With tiles failing, the banner shows the overview's text, and markers,
   sheets and "Open map" all work. `[widget]`
9. No "Add" button, long-press, crosshair, "Go to my location" or filter
   bar. `[widget]`
10. When the overview ends by any route while a sheet is open, the sheet
    closes; a property renamed or removed while its sheet is open changes
    or leaves its row. `[widget]`
11. At 360 by 640 dp and 1.3x text, nothing overlaps the credit or the
    buttons (the overlay layout's existing rules). `[widget]`
12. On the phone, with two properties and then in airplane mode: the names
    read on imagery and on the blank background, a group splits when
    zoomed, and "Open map" lands on the property. Record the label width
    that reads best. `[manual]`

### S04-16 Properties that aren't on the map

Traces to MAP-14, S03-29, D10, D16. Finding V4.

Criteria must pin:

1. The source texts and "Not placed" are in `core/`, read by Property
   details and the overview; the layers test passes. `[unit]`
2. With one or more properties not on the map, the card says how many
   (singular and plural) with "Show"; with none, no card. `[widget]`
3. The sheet lists each with "Not placed" or the unreadable text, and
   "Place on map", which opens the existing route for that property
   without changing the current property. `[widget]`
4. After "Save", the overview is showing, the property has a marker and
   has left the list, the sheet closes if the list is empty, and the camera
   fits again. `[widget]`
5. A stored point this version can't read is never rewritten by opening
   the overview or the sheet. `[unit]`
6. With no property placed, the map shows Texas with the card. `[widget]`

### S04-17 The outline of Texas

Traces to MAP-14, D13, D30, NFR-2, NFR-3. Waits for the file (question 4).

Criteria must pin:

1. `assets/map/reference_lines.json` has `format`, `version` and one
   line, `texas`, with its source, retrieved date and license; it is under
   20 KB and 1,000 points, with coordinates to 4 decimal places. Record
   the real numbers in the handoff. `[unit]`
2. The parser is strict, as `parseBaseLayers` is: unknown format, a
   missing key, a coordinate out of range, an id that repeats, or more
   than 2,000 points in all are errors. `[unit]`
3. The overview draws it, with and without signal, under the markers. It
   is loaded when the overview first opens, never at start. `[widget]`
4. If the file can't be read, the overview shows without it and fits as
   before. `[widget]`
5. `texasBounds` holds every point of the outline. `[unit]`
6. About's "Data sources" has the line. `[widget]`

### S04-18 The property marker's sheet on its own map (optional)

Traces to MAP-14, map and address design 4.3. Small; it can slip to a later
sprint at no cost.

Criteria must pin:

1. On a property's own map, tapping its marker opens a sheet with the
   name, the source and "Place on map". S04-4 AC4 changes for the tap
   only: a long-press on the marker still reaches the map. `[widget]`
2. While a tool runs, the marker takes no taps. `[widget]`

### Also for the analyst

- **Item 3** becomes one story from 5.1 and D31, once the owner has seen
  it: the guard, each form's snapshot (property, entry, feature, chore,
  practice editor, "Edit shape"), and `openNotificationRoute` asking first
  and closing the old screen's dialogs (R3.2).
- **Item 13**'s criteria pin 5.2's four points, with question 5's answer.
- **Item 24**'s criteria pin 5.3.
- **Items 12 and 19** go in one batch, with 5.4's notes.
- **Triage R8.4** takes 5.5's rule.
- **Item 11** can move to MAP-7's sprint, except the negative acreage.
- **Out of scope for v0.4.0**, from section 9.
- **Requirements, at the next re-export.** MAP-14: "An overview map shows
  all of the user's properties, each at its map point. It is reached from
  the Map tab's property picker. Properties close together show as one
  marker with a count. Properties with no map point are listed, each with
  'Place on map'. It works with no signal, over an outline of Texas."
  SCH-6 or SCH-4: the last notification (O22).

## 9. Left for later, and not recommended

Left for later, because each is cheap then:

- County lines (question 2), and other reference lines. A data change.
  *(County lines are now designed in section 10, O37.)*
- Saving the wide view's imagery (question 3). The tile store and the
  planner already take any bounds.
- Drawing each property's boundary on the overview. The scene's `boundary`
  is already a list.
- A second way in, such as "Show on map" on the Properties tab. It sets
  the same flag.
- Marking the current property among the markers.
- Starting "Place on map" where the overview's camera is, for a property
  with nothing to start from.
- The property map's empty start fitting `texasBounds` instead of
  `texasZoom` (V6).

Not recommended:

- **"All properties" as a null current property, or as a stored setting.**
  See V2 and D28.
- **Switching property on a marker's tap.** See 4.3.
- **A clustering package.** None is approved, and the rule is about 40
  lines of pure Dart that the tests can read.
- **Grouping or label placement inside the flutter_map layer.** It would
  be untestable without the package and would have to be written again for
  any other renderer (D21).
- **Imagery tiles bundled in the APK.** A second source of tiles beside the
  store, which D20 keeps as the only one, and they would age with the
  release.
- **A per-property marker picture or color.** D26 fixes it so the overview
  reads the same for every property.
- **A hand-drawn outline of Texas.** The rivers and the coast need real
  data; a rough one would look wrong beside imagery.
- **A background job for the last notification.** That is what O22 puts
  off until sync brings workmanager.

## 10. County lines and names, as an option (O37)

Added by the architect on 2026-12-04, at `sprint-04` commit `1e1ff3a`, after
the owner answered question 2 with "can we include county lines & names as
optional?" (O37). Line numbers in this section are that commit's. None of
S04-12 to S04-18 was built at that commit, so every change here is to a
story that hadn't started.

### 10.1 Verdict

**County lines and names fit the overview the way D30 planned: a bundled
data file, drawn as a scene layer under everything else, with no schema
change.** One per-phone setting is new. Three things would be wrong or
expensive if built as first sketched, and each is free to change now,
because S04-17 hasn't started:

1. **The outline and the county lines must come from one file.** The 1:50m
   outline saved for S04-17 lies a median 0.95 km, and up to 13.6 km, from
   the edge of the 1:10m counties. Drawn together they would show two
   borders. The county file's own outer lines are the outline (they sit on
   Natural Earth's 1:10m state line), so S04-17 draws those instead.
2. **These lines are for the wide view only.** Measured against the Census
   Bureau's 1:500,000 county file, a tenth of Natural Earth's county-line
   points are more than 1.2 km off, and the worst is 7.7 km: a river is
   drawn as a few straight pieces. That is fine while a whole county is on
   the screen. On a property's own map it would put a county line in the
   wrong pasture, and the county decides which appraisal district values
   the land. So the option is on the overview only, the file says how deep
   its lines may be drawn, and a more exact file is a data change later.
3. **Names are placed by a pure rule, from a point and a clear radius the
   file carries for each county.** A name shows only where it fits inside
   its own county, so no name can overlap another, and the renderer never
   places or drops one (D29).

### 10.2 What was checked

- Read: `docs/design/decisions.md` (D1 to D31, O1 to O42),
  `docs/backlog/sprint-04.md` (S04-12 to S04-18, Q176 to Q185),
  `app/assets/catalog/counties.json`, `app/assets/map/base_layer.json`, and
  the code: `core/map/map_scene.dart`, `map_surface.dart`,
  `surface/flutter_map_surface.dart`, `core/data/map_filter_store.dart`,
  `repositories/local_settings_repository.dart`,
  `write/table_registry.dart`, `core/domain/about_texts.dart`.
- **The data, fetched from here.** Each download went into its own new
  directory and was read as data only, by throwaway Python run with `-I`
  from another directory. Nothing fetched is in the repository except the
  cut-out (10.5).
  - Natural Earth's 1:10m "Admin 2 – Counties", from its public
    repository `nvkelso/natural-earth-vector` at commit
    `ca96624a56bd078437bca8184e78163e5039ad19` (the commit the outline was
    read from, Q179): `geojson/ne_10m_admin_2_counties.geojson`,
    7,976,282 bytes, SHA-256 `9a80308d…cfdd1bb` (in full in the cut-out).
    3,224 counties, 254 of them with `REGION` "TX".
  - Its license, `LICENSE.md` at the same commit: "Everything here is
    public domain", and "Crediting the authors is unnecessary".
  - Natural Earth's 1:10m states file at the same commit, to compare
    outlines.
  - As a yardstick only, never shipped: the Census Bureau's 2010
    cartographic boundary file for counties at 1:500,000
    (`gz_2010_us_050_00_500k`), from a public GitHub mirror
    (`kjhealy/us-county`), since census.gov refuses this machine. A
    mirror's copy can't be vouched for as unchanged. Half of Natural
    Earth's county-line points lie within 12 m of it, which is what two
    copies of the same surveyed straight lines would give.
- **Measured** (throwaway scripts, outside the repo):

  | What | Result |
  | --- | --- |
  | Names and FIPS codes against `counties.json` | All 254 equal; no difference in spelling ("DeWitt", "McLennan", "La Salle") |
  | Source points for Texas | 8,001, each shared border counted twice; 5,813 with each border stored once |
  | Lines, once each | 757 between 491 junctions: 93 on the state's edge, 664 between two counties |
  | The counties' outer edge against Natural Earth's 1:10m state line | Every one of the state line's 2,329 points lies on it (0.00 km). The edge has one more point, a county corner on the Sabine near 31.18°N, 93.60°W, which leaves a 2 km kink |
  | The counties' outer edge against the 1:50m outline saved for S04-17 | Median 0.95 km apart, 3.1 km at the 90th percentile, 13.6 km at most |
  | County-line points against the Census 1:500,000 file (5,263 points) | Median 0.012 km, 0.29 km at the 75th percentile, 1.2 km at the 90th, 1.7 km at the 95th, 2.6 km at the 99th, 7.7 km at most (Pecos County, along the Pecos River) |
  | State's-edge points against it (2,469 points) | Median 0.59 km, 1.7 km at the 90th percentile, 10.7 km at most (the coast is drawn differently) |
  | Simplified at 0.2 km (10.5) | 4,437 points, 139,164 bytes; 35,916 bytes deflated, as an APK stores it |
  | Each county's label circle | Radius from 4.9 km (Aransas) to 54.2 km (Brewster), median 22.6 km. No two circles overlap on the screen at any zoom: the least gap is 2% of the smaller radius |
  | Reading the file in the Dart VM on this host | 1.5 ms (decode and range checks) |

- **Drawn at phone size** (360 by 560 dp, a throwaway renderer): the lines
  at the zoom that fits Texas, and the names the rule of 10.7 shows at
  zooms 6 to 10, with and without two markers in the way.
- **Read in flutter_map 8.3.2:** how the line layer culls, simplifies and
  batches (10.8).
- **Not checked, and how to check it:**
  - *How exact Natural Earth's lines are against the ground.* Only against
    the Census file above, itself drawn at 1:500,000 and reached through a
    mirror. The owner's appraisal district map, or the Census file
    downloaded from census.gov, would settle it for a county that matters.
  - *The names' drawn width in Flutter.* The rule estimates 6.4 dp a
    character at 11 sp. That held for all 254 names in the throwaway
    renderer's font, which is not the phone's. S04-45 measures every name
    with Flutter's own text painter.
  - *Frame times on a phone* with the lines on. S04-45's manual check.
  - No app code was changed and no tests were run.

### 10.3 Findings, ranked by the cost of fixing them later

| # | Finding | Cost of changing it later |
| --- | --- | --- |
| C1 | The outline chosen for S04-17 and the county lines don't meet | Once S04-17 ships: a second asset format, a parser change, new sizes in its tests, and a visible jump in the outline when the option is turned on |
| C2 | The lines available from here are only good to about a kilometer | High if they were drawn on a property's map: a user could read the wrong county off the app. None if the file states its own limit |
| C3 | S04-17's file format holds rings with an id, and its parser stops at 2,000 points | A format change (D13 keeps `format` 1 readable for good) if it ships first |
| C4 | S04-13 draws reference lines in white at 60% | Low: a constant. With a see-through color the map package draws each of the 757 lines on its own, every frame |
| C5 | The scene has a place for reference lines and none for their names | Low now (additive); high if names were placed in the renderer, as V3 said of grouping |
| C6 | The option is the app's first map setting that isn't one property's | Low: one key in a per-phone table. It would be high only if it were put in a shared table and had to be merged |

**C1.** S04-17 AC1 takes the outline from
`docs/design/data/texas-outline-natural-earth-50m.json` (459 points). The
two files are different generalizations, and a county line would end short
of the outline or run past it by up to 13.6 km, which is 26 dp at zoom 8.

**C2.** The table in 10.2. At zoom 10 a dp is 131 m (section 2), so 1.2 km
is 9 dp; at zoom 12 it is 36 dp, more than a marker's disc; at zoom 14,
where a 1,200-acre property fills the screen, it is about 150 dp.

**C3.** S04-17 AC1 and AC2, and S04-12's note ("a reference line is a list
of rings of `GeoPoint`s with an id").

**C4.** `polyline_layer/painter.dart:156` to `161` in flutter_map 8.3.2:
lines with the same style are added to one path and drawn once, but a line
whose color isn't opaque ends the batch, so each is drawn alone. S04-13 AC5
asks for "white at about 60% opacity".

**C5.** `MapScene` (`core/map/map_scene.dart:234`) and S04-12 AC5, AC6.

**C6.** The map's filters are already kept across restarts, per property,
in the local table (`core/data/map_filter_store.dart:14`, key
`map.filters.<propertyId>`). Nothing yet is kept for the map as a whole.

### 10.4 The option: where it shows and where it is kept

| | |
| --- | --- |
| **Where** | The overview only. A property's own map never draws reference lines (C2). |
| **The control** | A fourth map button on the overview, "Map layers", under "Show all properties". It opens a small sheet with one switch, "County lines and names", and under it "Approximate. They show when the map is zoomed out." |
| **Default** | Off, as the owner asked ("as optional"). The outline of Texas shows either way. |
| **One switch** | Lines and names go on and off together. Lines alone say little (overview design 4.6), and names alone would float. |
| **Kept** | Yes, on this phone: `local_settings`, key `map.countyLines`, "true" or "false"; no row reads as off. |
| **Shared or synced** | Never. `local_settings` is a local table in the registry (`write/table_registry.dart:431` to `440`), and local tables aren't synced. Each person's phone keeps its own view, as with the filters. |
| **Backup and restore** | A backup is the database file, so it carries the setting, as it carries the filters. It is a preference, not a fact about the phone, so it isn't in `SettingKeys.clearedByRestore` (`local_settings_repository.dart:57`). |
| **With no signal** | The same: the file is in the app. |

Why a sheet for one switch, and not a toggle button: the option needs
words. An icon that turns lines on says nothing about them being
approximate or about why they go away when the user zooms in. A sheet is
also where another set of lines would go, if one is ever added (D30).

Why it is stored when the overview itself is not (D28): D28 keeps the
*mode* out of storage, so a restart opens on a property. This is how the
overview looks once the user is there, and someone who wants county lines
wants them every time.

Why not on a property's own map: section 10.1, point 2. It is question 1
of 10.12, with what a source exact enough for it would take.

### 10.5 The data

**The cut-out is in the repository:**
`docs/design/data/texas-counties-natural-earth-10m.json`, 139,164 bytes.

| | |
| --- | --- |
| Source | Natural Earth, 1:10m Cultural Vectors, Admin 2 – Counties (10.2), public domain |
| Counties | 254, each with its FIPS code, its name, a label point and a label radius in meters |
| Lines | 757, each border once, with the FIPS code of the county on each side: 93 lines with one county (the state's edge, 1,730 points) and 664 with two (2,707 points) |
| Points | 4,437, as longitude and latitude to 4 decimal places (about 11 m) |
| Bounds | 106.6622°W to 93.5148°W, 25.8439°N to 36.5002°N |

- **Each border once.** A county file gives each county as its own ring, so
  a shared border is in it twice. The cut-out stores each stretch between
  two junctions as one line. That is 27% fewer points before any
  simplifying, no border is drawn twice, and the lines with only one
  county are, together, the outline of Texas.
- **Simplified at 0.2 km**, each line on its own with its two ends kept,
  so every line still meets its neighbors at the junctions (checked: every
  line end is shared by at least three lines). 0.2 km is 1.5 to 3 dp at
  the deepest zooms the lines are drawn (10.6), so it can hardly be seen,
  and it is a sixth of the data's own error. It takes the points from 5,813 to
  4,437. Going further saves little: 0.5 km gives 3,505 points and 121 KB,
  1 km gives 2,754 points and 107 KB, and the size isn't the constraint.
- **A label point and radius for each county:** the center of the largest
  circle that fits inside the county's largest part, and that circle's
  radius, rounded down after taking off the simplification. Every circle
  was checked to lie inside its county's lines as shipped.
- **Names and codes** equal `counties.json`'s (CAD-1), so a county's `fips`
  joins the two files.

**The app's asset** is generated from the cut-out by a script in
`app/tool/`, as `generate_symbol_library.dart` is for the icons:
`assets/map/reference_lines.json`, the file S04-17 already plans, with
this content in place of one `texas` ring:

```
{ "format": 1, "version": 1,
  "source": { "name": …, "url": …, "retrieved": …, "license": … },
  "maxZoom": 10,
  "counties": [ { "fips": "48001", "name": "Anderson",
                  "labelPoint": [-95.6696, 31.8553], "labelRadiusM": 21300 }, … ],
  "lines": [ { "counties": ["48003"],
               "points": [[-103.0651, 32.087], [-103.0628, 32.5222], …] },
             { "counties": ["48001", "48073"],
               "points": [[-95.4339, 32.0838], [-95.4315, 32.0389], …] }, … ] }
```

The parser is strict, as S04-17 AC2 says, with the caps raised to
what this file needs and no further: at most 20,000 points, 2,000 lines
and 1,000 counties, so a refreshed file (CAD-4) still can't make the map
slow. Each line names one or two counties that are in the file.

**The outline of Texas is this file's one-county lines.** S04-17 draws
them always; the option adds the two-county lines and the names. The
1:50m file `texas-outline-natural-earth-50m.json` is then no longer used.
The outline gains detail on the coast (bays and barrier islands), which
suits a line drawn beside imagery.

**`texasBounds` moves out a little.** S04-12's note gives "about 106.65 to
93.51°W". This file reaches 106.6622°W, so the constant, rounded outward,
is 106.67°W to 93.51°W and 25.84°N to 36.51°N. S04-17 AC5 already tests
it.

### 10.6 Drawing the lines

- **How deep.** The file's `maxZoom` is 10: lines and names are drawn
  while the camera's zoom is below 11, and not deeper. At zoom 10 the
  data's 90th-percentile error (1.2 km) is 9 dp, and just before zoom 11
  it is 18 dp, about half a marker's disc. It applies to the outline too,
  which is no more exact (10.2). From zoom 10 a phone's screen is 47 km
  wide or less (section 2), narrower than a county, so little is lost. A
  more exact file would carry a deeper `maxZoom`, and nothing else would
  change.
- **Styles** (named constants, for the phone check to tune): the state's
  edge 1.5 dp, white; county lines 1 dp, light gray (for example
  `0xFFBDBDBD`). Both opaque (C4), solid, and unlike a property's
  boundary, which is dashed and 3 dp.
- **In the scene (D21).** `MapScene.reference` holds the lines, each with
  its points, color and width, as the other scene items carry theirs.
  `MapScene.referenceLabels` holds the names (10.7). Both default to empty
  and every method that copies a scene carries them, as S04-12 AC6 says of
  `reference`.
- **On the surface.** One line layer straight above the tiles, and one
  marker layer for the names above it, both under every other layer and
  both taking no taps. The names are left out of the screen reader's tree:
  254 names would bury the markers, which are what the overview is for.
  The line layer is kept between rebuilds while `scene.reference` is the
  same list, as `_sceneLayers` keeps its layers
  (`flutter_map_surface.dart:330` to `340`), so regrouping the markers
  doesn't project the lines again.

### 10.7 The names

**One pure function** in `core/domain/map/` (for example
`county_names.dart`): from the counties' labels, the zoom, the text scale
and the boxes already taken by markers, it returns the names to draw and a
point for each. It imports nothing from `core/map/`; the parser hands it
plain values.

The rule, in dp at the zoom the markers were grouped at (4.2):

1. **Nothing past `maxZoom`.**
2. **A name's box** is its width by one line: `characters × 6.4 + 8` dp
   by 14 dp at 11 sp, times the text scale (named constants). The rule
   can't measure text, so it estimates, and a test holds the estimate
   against Flutter's own measure for all 254 names (10.2).
3. **It fits when the box fits in the county's circle:** half the box's
   diagonal is no more than the label radius in dp. The radius in dp is
   `labelRadiusM` over the meters in a dp at the label's latitude and this
   zoom.
4. **It is drawn centered on the label point**, unless a marker's box (the
   96 by 56 dp box of 4.2) covers it. Then it tries, in a fixed order,
   steps of 12 dp up, down, left and right of the label point, as far as
   the box stays inside the circle, and takes the first place clear of
   every marker. With none, the name isn't shown.
5. **The same input always gives the same output.**

What follows from it:

- **No name overlaps another, by construction.** Each box is inside its
  county's circle, each circle is inside its county, and the circles don't
  overlap on the screen (10.2). There is no collision pass to get wrong.
- **No name overlaps a marker**, and a marker never moves or hides for a
  name. The markers were placed first.
- **A property's own county is the name most likely to be hidden**,
  because the marker sits in it. Step 4 is there for that: in the trial,
  at zoom 8 two markers hid "Llano" and "Blanco", and from zoom 9 both
  names showed beside their markers. The marker's sheet also says the
  county (4.3).
- **Names come in as the user zooms in:**

  | Zoom | 6 | 6.5 | 7 | 7.5 | 8 | 8.5 | 9 | 10 |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | Names that fit, of 254, at normal text size | 1 | 4 | 56 | 166 | 234 | 246 | 252 | 254 |
  | At 1.3 times | 0 | 1 | 8 | 88 | 189 | 239 | 246 | 254 |
  | At 2 times | 0 | 0 | 1 | 4 | 56 | 166 | 234 | 252 |

  At the zoom that fits Texas (about 4.8) the user sees the familiar mesh
  of county lines and no names. From zoom 7, where a county is about 48 dp
  wide, the short names show; at zoom 8 nearly all do, about 20 on a
  phone's screen at once.
- **A name is never cut short.** "Collingsworth" shows whole or not at
  all.

**Drawn** (named constants): 11 sp, white with a dark outline so it reads
on imagery and on the gray background (NFR-5), no pill. The pill stays the
mark of a property's name.

The screen calls the rule when the markers regroup (the camera's zoom
rounded down to a half level, 4.2), when the set of markers changes and
when the option changes: never per frame. Because the real zoom is never
below the one the rule used, circles on the screen are never smaller than
the rule assumed.

### 10.8 Performance on a mid-range phone

| Cost | Size | Why it is small |
| --- | --- | --- |
| The APK | 36 KB more, deflated | — |
| Start-up (NFR-3) | None | The file is loaded when the overview first opens (S04-17 AC3), never at start |
| Reading the file | 1.5 ms on this host; a phone is perhaps 3 to 5 times slower | Once, then kept by its provider |
| Lines per frame | 757 lines, 4,437 points in all | The map package drops lines off the screen, thins each line to what the zoom can show (0.3 px by default), and draws all opaque lines of one style as one path: two draws for everything (C4) |
| Names per frame | At most about 30 on screen | The marker layer builds only markers on the screen; the rule runs on half-level zoom changes, 254 comparisons |
| Memory | A few hundred KB | 4,437 points and 254 small records |

Map design 3.7 planned the property map for 300 features and 20,000
points, so this is well inside what the surface is already asked to do.
It is still worth one look on the owner's phone, which S04-45 asks for:
the state view with the lines on, panned and pinched with the performance
overlay showing. If frames are slow, the fix is in the data (longer lines
joined in the generator, or a coarser file), not in the design.

### 10.9 Credits

Natural Earth asks for no credit. About's "Data sources" has one line
anyway, in place of S04-17 AC6's: "State outline and county lines: Natural
Earth (public domain)". No license text is needed, and nothing is added to
the "Licenses" page.

### 10.10 What changes and what doesn't

| | |
| --- | --- |
| **Schema, backups, sync** | No table or column. One new `local_settings` key, `map.countyLines`. No migration. |
| **New pure code** | The names' rule in `core/domain/map/`; the scene's `referenceLabels` and the two line styles. |
| **Changed** | S04-17's asset, its parser and its sizes; `texasBounds`; S04-13's line colors; the overview's buttons (one more) and a small sheet; About's line. |
| **New asset** | None beyond S04-17's `assets/map/reference_lines.json`, which is larger. |
| **New package** | None. |
| **Unchanged** | D28 to D31, the markers and their grouping, the fit, the property's own map and the report's scene, the tile store, the filters. |

| Later feature | What it needs from this | Settled now by |
| --- | --- | --- |
| Drive sync (SYN-*) | Nothing: the setting is per phone and the data is in the app | D34 |
| The directory refresh (CAD-4) | A refreshed lines file passes the same strict parser and caps (D13) | 10.5 |
| The report's map (RPT-6) | Nothing: a property's scene has no reference lines | D21 |
| County lines on a property's own map | A source exact to a few tens of meters, a deeper `maxZoom`, and the same layer | D32; question 1 |
| "Which county is this point in?" (advice for O16's additional counties, O17's accounts) | The file's lines name the county on each side, so areas can be rebuilt from it. Not at this accuracy | — |
| The Play Store (NFR-7) | Nothing to declare: no request is made for it | — |

### 10.11 Architecture decisions to record

Proposed, to follow D31 in `docs/design/decisions.md` once the owner
accepts them. They fill in D30 and replace nothing.

| # | Decision | Consequences |
| --- | --- | --- |
| D32 | *Proposed.* Reference lines that should meet come from one data file and one source: each border is stored once, as a line that names what is on each side of it, and the outline of Texas is the lines with one side. The file says how deep its lines may be drawn (`maxZoom`), set from its measured accuracy, and nothing draws them deeper. They are drawn in opaque colors. (C1, C2, C3, C4; O37) | The outline and the county lines can't disagree, a line is never shown at a scale where it would mislead, and a more exact file is a data change that shows deeper. |
| D33 | *Proposed.* A name on the map that isn't a feature's or a property's (first: a county's) is placed by one pure function of the zoom, the text scale and the boxes markers have taken. The data carries, for each name, a point and a clear radius inside its area. A name shows only where its box fits in that circle, moved within it to clear a marker, or not at all. The scene carries each name and its point; renderers never place, move or drop one (D29). (C5; O37) | Names can't overlap each other or a marker, the rule is tested without a map package, and any other renderer would show the same names. |
| D34 | *Proposed.* A map display option that isn't about one property is a per-phone setting in `local_settings` under `map.`, off by default, never shared and never synced; a backup carries it, as it carries the filters. County lines and names are one such option. Reference lines are drawn on the overview only, and not on a property's own map until a source exact enough for that scale is chosen. (C2, C6; O37) | Each phone keeps its own view, sync has nothing to merge, and a property's map never shows a county line in the wrong pasture. |

### 10.12 For the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | **County lines on the "All properties" map only, or on each property's own map too?** The lines we can get today are drawn for small-scale maps. Checked against a Census Bureau file, one point in ten is more than three quarters of a mile off, mostly along rivers, and the worst is nearly 5 miles. | **The "All properties" map only, for now.** There they show where your places are among the counties. On a property's own map, zoomed in to your pastures, a line that far off could show a pasture in the wrong county, and the county matters for your valuation. If you want a county line on a property's map later, it needs a far more detailed file (the Census Bureau's full-detail lines or your appraisal district's), and I'd label it "approximate" even then. Say if you want that looked into. |
| 2 | **Would you like more exact county lines on the "All properties" map?** With today's file the lines show while you're zoomed out (the screen about 15 miles across or wider) and are hidden closer in, where their error would show. A more exact, public-domain file exists at census.gov (`cb_2023_us_county_500k.zip`), but the cloud machine is refused there, so someone with a browser has to download it. | **Not needed for v0.4.0.** Ship with today's file. If the lines feel too rough, or you want them to stay on as you zoom in further, send that one file and the developer swaps it in: the lines then show deeper, by about two zoom levels (an estimate until that file is measured), and nothing else changes. |

Things to know, with no decision needed unless you disagree:

- **One switch, "County lines and names", off until you turn it on.** It
  is under a new "Map layers" button on the "All properties" map. The
  phone remembers it. Another person's phone keeps its own choice.
- **The outline of Texas shows with or without the switch.** It now comes
  from the same file as the county lines, so the two meet, and its coast
  has more detail than the one first planned. Like the county lines, it
  is hidden once you zoom in close.
- **Zoomed all the way out you see the county lines without names.** Names
  appear as you zoom in, each only when it fits inside its county, so they
  never run into each other. At about the zoom where 20 counties fill the
  screen, nearly all are named.
- **A name never covers a property's marker.** It moves aside within its
  county, or waits until you zoom in. The marker's sheet always says the
  county.
- **It works with no signal.** The lines are in the app (about 36 KB).
- **About's data sources** will credit Natural Earth for the outline and
  the county lines.

### 10.13 Proposed story changes

For the analyst, all for v0.4.0. S04-17 changes and one story is new;
S04-12 and S04-13 get one line each. If S04-13 is already built when this
is applied, its change moves into S04-17.

Build order: S04-17 as before (after S04-12, S04-13 and S04-16), then
S04-45 after S04-15 and S04-17. Neither runs beside S04-29 (About's
texts) or S04-35 (`pubspec.yaml`). If S04-45 isn't `Done` when the rest
is, v0.4.0 ships with the outline and without the option; nothing else
depends on it.

#### Texts for the county lines

| Where | Text |
| --- | --- |
| The overview's fourth map button, its tooltip, and its sheet's title | "Map layers" |
| The sheet's switch | "County lines and names" |
| Under the switch | "Approximate. They show when the map is zoomed out." |
| About, "Data sources" (replaces S04-17's line) | "State outline and county lines: Natural Earth (public domain)" |

#### S04-17 The outline of Texas (changed)

Its title can become "The outline of Texas and the county lines' data".
Traces add D32 and O37. "Waits for the file" no longer applies: the data
is `docs/design/data/texas-counties-natural-earth-10m.json`.

Criteria must pin (this list replaces AC1 to AC6):

1. `assets/map/reference_lines.json` is generated from the cut-out by a
   script in `app/tool/`, and a test fails when the two differ. It has
   `format`, `version`, `source` (name, URL, retrieved date, license),
   `maxZoom` 10, 254 counties (`fips`, `name`, `labelPoint`,
   `labelRadiusM`) and 757 lines, each with one or two counties and its
   points to 4 decimal places. It is under 200 KB and 6,000 points. The
   handoff records the real numbers. `[unit]`
2. The parser is strict: an unknown `format`, a missing key, a coordinate
   out of range, a `fips` that repeats, a line that names a county the
   file doesn't have, a line with no county or more than two, a line with
   fewer than 2 points, a radius that isn't above 0, a `maxZoom` outside
   0 to 22, or more than 20,000 points, 2,000 lines or 1,000 counties is
   an error. `[unit]`
3. The counties' codes and names equal `counties.json`'s. `[unit]`
4. The overview draws the lines with one county, with and without signal,
   under the markers, while the zoom is below `maxZoom` + 1, and none
   deeper. The lines with two counties aren't drawn (S04-45 adds them).
   The file is loaded when the overview first opens, never at the app's
   start. If it can't be read, the overview shows without it and fits as
   before, and nothing waits for it. `[widget]`
5. Lines are opaque: the state's edge 1.5 dp and white (named constants).
   This replaces "white at about 60% opacity" in S04-13 AC5. `[widget]`
6. `texasBounds` holds every point of every line (it becomes 106.67°W to
   93.51°W, 25.84°N to 36.51°N). `[unit]`
7. About's "Data sources" has "State outline and county lines: Natural
   Earth (public domain)". `[widget]`

Notes: the 1:50m file is no longer the source. Leave it in
`docs/design/data/` until S04-17 is `Done`, then it can go.

#### S04-12 and S04-13 (one line each)

- S04-12, notes: a reference line is one run of points with a color and a
  width (not rings with an id), and the scene also has `referenceLabels`
  (a text and a point each), empty by default and carried by every method
  that copies a scene. `texasBounds` as S04-17 AC6.
- S04-13 AC5: reference lines are opaque, each in its scene color and
  width. Names in `referenceLabels` are drawn above them and under every
  other layer, take no taps, and aren't in the screen reader's tree.

#### S04-45 County lines and names on the overview (new)

Traces to MAP-14, O37, D21, D29, D32, D33, D34, NFR-2, NFR-5.

As a landowner with places in several counties, I want to turn on county
lines and names on the map of all my properties, so that I can see which
county each one is in.

Criteria must pin:

1. The overview has a "Map layers" button (48 dp, with its tooltip) that
   opens a sheet with the switch "County lines and names" and the line
   under it. It is off on a fresh install. A property's own map has no
   such button. `[widget]`
2. The switch is kept in `local_settings` under `map.countyLines` and
   read again after a restart. It is in no shared table, and it isn't in
   `SettingKeys.clearedByRestore`: a restored backup keeps it. `[unit]`
   `[widget]`
3. With it on, the lines with two counties are drawn too, 1 dp in their
   own color, under the state's edge's rule for depth (S04-17 AC4), and
   take no taps. With it off, only the state's edge shows. `[widget]`
4. The names' rule is a pure function (10.7): nothing past `maxZoom`; a
   name shows only when its box fits its county's circle; with the
   constants as shipped, zooms 6, 7, 8 and 10 give the counts of 10.7's
   table at normal text size (the test pins whatever the final constants
   give); a larger text scale shows fewer. `[unit]`
5. For the shipped file, at every half zoom level from 5 to 10.5 and at
   text scales 1, 1.3 and 2, no two names' boxes overlap. `[unit]`
6. A marker's box over a label point moves the name to the first clear
   place inside its circle, in the fixed order; with no clear place the
   name isn't returned. No returned box overlaps a marker's box, for a
   seeded random set of markers. The same input gives the same output.
   `[unit]`
7. The estimate holds: for each of the 254 names, at text scales 1 and
   1.3, Flutter's measured width at the label's style is no more than the
   rule's width. `[widget]`
8. The scene carries the names in `referenceLabels`; the surface draws
   each centered on its point, in the label style, never cut short,
   taking no taps and outside the screen reader's tree. On the real
   surface with blank tiles, a name's center is on its point at zoom 8.
   `[widget]`
9. The names are worked out again only when the markers regroup, the set
   of markers changes or the switch changes: panning doesn't call the
   rule. `[widget]`
10. If the file can't be read, the overview shows without lines, and the
    "Map layers" button isn't shown. `[widget]`
11. The property's own map and its scene are unchanged: the existing
    scene and surface tests pass as they are. `[unit]`
12. On the phone: with the switch on, the state view pans and pinches
    smoothly (record the slowest frame from the performance overlay); the
    names read on imagery and in airplane mode; a name beside a marker
    doesn't touch it. `[manual]`

#### Also for the analyst, for the county lines

- **Open questions:** 10.12's questions 1 and 2 become Q188 and Q189,
  with the recommendations as the assumptions in use. Both are reversible
  with no data change.
- **Out of scope for v0.4.0, add:** county lines on a property's own map
  (Q188; needs a more exact source); a more exact county file (Q189; a
  data change); other reference lines (roads, rivers, ecoregions).
- **Out of scope, change:** the row "County lines on the overview (Q177)
  … Later" goes; it is S04-45.
- **Requirements, at the next re-export.** MAP-14's last sentence becomes:
  "It works with no signal, over an outline of Texas, with county lines
  and names as an option the user turns on."
