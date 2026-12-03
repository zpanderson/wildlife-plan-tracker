# Map and address design (v0.3.1)

Written by the architect on 2026-12-03, at `sprint-04` commit `a864ac6`
(v0.3.0 plus the owner's decisions O24 to O28).

It designs the fixes the owner asked for after trying v0.3.0: address lookup
(O24), the address's point on the map (O25), the map finding the property and
a property picker, the icons (O28) and the feature form's activity list (O26).
They ship as v0.3.1 (O27). It builds on the
[foundations review](foundations-review.md), the [map design](map.md) and
[D1 to D21](decisions.md). Line numbers are that commit's.

Contents:

1. [Verdict](#1-verdict)
2. [What was checked](#2-what-was-checked)
3. [Findings, ranked by the cost of fixing them later](#3-findings-ranked-by-the-cost-of-fixing-them-later)
4. [The design](#4-the-design)
5. [Architecture decisions to record](#5-architecture-decisions-to-record)
6. [For the owner](#6-for-the-owner)
7. [Proposed stories for v0.3.1](#7-proposed-stories-for-v031)
8. [Left for the rest of Sprint 4, and not recommended](#8-left-for-the-rest-of-sprint-4-and-not-recommended)

## 1. Verdict

**All five fixes fit the foundations as they are, and v0.3.1 can stay small:
one new column, one new platform adapter, and otherwise pure rules and screen
changes. Two things would be expensive to get wrong, and both have a cheap
right answer now.**

1. **Where the address's point is stored.** It belongs in a column of its
   own, `properties.address_point`, in the address's merge group, with the
   point's source worked out and never stored. A "source" flag beside
   `map_point` looks smaller and is worse: two phones could leave the flag and
   the address disagreeing, and "never replace a placed point" would depend
   on a check made at write time. This is schema v4, one nullable column.
2. **How the `geocoding` package is called.** Its source, read here, shows
   three problems in its top-level API on Android: it can't return an
   address's parts and its point from one request, it never completes when
   the Geocoder reports an error on Android 13 and later, and below Android 13
   it runs Android's blocking Geocoder on the app's main thread. The package's
   own lower-level library avoids the first two. The third means lookups run
   only on Android 13 and later. The owner approved naming
   `geocoding_android` (O29) and accepted the Android 13 limit (O30).

The rest is low risk: a pure `MapSymbol` so screens and the PDF report share
one rule for which picture a feature shows, one function for where the map
starts, a picker that reuses Home's sheet, and an activity list that reads
the same plan as the practice list. Trap and Erosion structure are added as
point types: no migration is needed (D17), and their stored names are chosen
once (D6).

One thing could not be checked from here and decides whether address lookup
is worth shipping: what Android's Geocoder returns for rural Texas addresses.
It is a geocoder, not an autocomplete service. The first story ends with that
check on the owner's phone.

## 2. What was checked

- Read: `CLAUDE.md`, `docs/requirements.md` (MAP-*, PLN-1, USR-2, NFR-2, NFR-5,
  NFR-7, NFR-8, NFR-15), `docs/design/`, `docs/backlog/sprint-04.md`, and the
  code under `app/lib/`: the map's rules, scene, surface and screens, the
  property tables, repository, service, form and details, the write
  registry, the migrations and the backup checks.
- **The `geocoding` package**, from a throwaway project outside the repo.
  `flutter pub add geocoding` on Flutter 3.50.1 gives `geocoding` 5.0.1
  (2026-10-28), `geocoding_android` 5.1.0 (2026-07-01) and
  `geocoding_platform_interface` 5.0.0, all published by baseflow.com. Paths
  below are in the pub cache.
- Three throwaway experiments, none in the repo:
  1. An adapter sketch against the package's lower-level library
     (`package:geocoding_android/geocoder.dart`) and one against its
     top-level `Geocoding` class. Both pass `flutter analyze`.
  2. Both sketches in `flutter test` with no plugin behind them: each returns
     "nothing" in under two seconds without hanging, so a widget test that
     forgets to fake the lookup can't stall.
  3. `flutter pub add path_parsing pdf`: `pdf` 3.13.1 (approved for the
     report) itself depends on `path_parsing` (flutter.dev) and draws SVG path
     text with it (`PdfGraphics.drawShape`, `lib/src/pdf/graphics.dart:1101`).
- The box-trap icon, from game-icons.net's repository
  (`game-icons/icons`, `skoll/box-trap.svg`): its author is Skoll, the set's
  `license.txt` gives CC BY 3.0, and the picture is one path of straight
  lines only (commands `M m L l h v z`, six closed outlines) on a 512 by 512
  box, over a background square that isn't needed.
- After O28's second pass, the main session checked the 13 other
  game-icons.net pictures the same way: each is one path of path commands and
  numbers on a 512 box, with its author from the repository's folders
  ([map-symbol-paths.json](map-symbol-paths.json)).
- Every Material icon name in O28 exists in `material_ui`'s `Icons`.
- **Not checked, and how to check it:**
  - *What the Geocoder returns.* No Android device or SDK is here. Whether a
    county-road address is found, whether the state comes back as "TX" or
    "Texas", and whether rural results carry a street number are all
    unknown. S04-1's device check records them (section 7).
  - *That the APK builds with the plugin.* `geocoding_android` 5.1.0 uses the
    same Gradle form as `url_launcher_android` 6.3.35, which v0.3.0 already
    builds with (a `com.android.library` plugin and a `kotlin {}` block, no
    Kotlin plugin applied), with minSdk 24 and compileSdk 36 against the
    app's 24 and 37. Only CI's APK build proves it.
  - *The switch-property defect in finding A6.* Read from the code, not
    reproduced.

## 3. Findings, ranked by the cost of fixing them later

| # | Finding | Cost of changing it later |
| --- | --- | --- |
| A1 | The address's point needs a home that merges with the address | A column that can never be removed (D6), a migration, and wrong labels meanwhile |
| A2 | The `geocoding` package's top-level API hangs on errors and blocks below Android 13 | A frozen form in the field; cheap to change, because it sits behind an interface |
| A3 | Feature type names are stored for good | A name chosen badly stays in every database and backup |
| A4 | Icons are keyed by type only, and the scene names the type | The report would repeat the "Other shows its activity" rule |
| A5 | Where the map starts is worked out in two places and ignores the map point | Low now; MAP-14 would add a third |
| A6 | Tool state survives a change of property | One tap away once the Map tab has a picker |
| A7 | The activity list and the practice list must read the same plan | Low: one function beside the other |

**A1. The address's point.** `properties.map_point` holds "only the placed
point" (`core/data/tables/properties.dart:92`), and
`propertyMapPoint` (`core/domain/map/inner_point.dart:140`) works the map
point out from the boundary and that column. O25 adds a third source. Section
4.2 weighs the ways to store it. The short form: a point that came from an
address is a fact about the address, so it is stored with the address and
merges with it.

**A2. The package.** From `geocoding_android-5.1.0/lib/src/geocoding_android.dart`:

- `locationFromAddress` returns latitudes and longitudes only, and
  `placemarkFromAddress` returns address parts only (lines 60 and 95). Getting
  both takes two requests.
- On Android 13 and later the listener's error callback is empty,
  `onError: (GeocodeListener listener, String? error) {}` (line 178), so
  when the Geocoder reports an error (offline is one) the returned future
  never completes.
- Below Android 13 it calls `getFromLocationNamePreAndroidApi33` (lines 72 and
  107). The generated handler
  (`android/…/AndroidGeocoderLibrary.g.kt:1473`) has no background queue, so
  `GeocoderProxyApi.getFromLocationNamePreAndroidApi33` runs Android's
  blocking `Geocoder.getFromLocationName` on the app's main thread. Android
  deprecated that call for exactly this. On a weak signal the form would
  freeze for as long as the request takes.

The same package exports Android's own classes
(`package:geocoding_android/geocoder.dart`: `Geocoder`, `GeocodeListener`,
`Address`, `GeographicBounds`, `Build`). One call through them returns each
result's parts and point together, reports errors, and can limit the search
to a box. See 4.1.

**A3. Type names.** `map_features.type` is plain text read with a fallback
(D17; `MapFeatureType.fromName`, `core/domain/map/map_feature.dart:92`), and
the repository keeps a stored name it doesn't know
(`map_feature_repository.dart:163`). So a new type needs no migration, and
v0.3.0 shows it as "Other point" and never rewrites it. The price is that the
stored name is permanent (D6). The two names are chosen in 4.4.

**A4. Icons.** `featureIcon(MapFeatureType)` returns a Flutter `IconData`
(`core/map/feature_icons.dart:8`), `ScenePoint` carries the type
(`core/map/map_scene.dart:114`) and the surface picks the icon from it
(`core/map/surface/flutter_map_surface.dart:679`). With O28, an "Other"
feature shows its activity's icon, so the picture depends on the type and the
activity. If that rule lived in the Flutter mapping, the report (RPT-6, D21)
would need a copy.

**A5. Where the map starts.** `cameraTarget`
(`core/domain/map/map_filter.dart:206`) uses the boundary, then the visible
features, then nothing. `PlaceOnMapScreen._start`
(`features/properties/place_on_map_screen.dart:70`) has its own order: the
placed point, then `cameraTarget`. Neither knows the address's point.

**A6. Tool state and a change of property.** `_PropertyMapState` is kept
when the current property changes, and `didUpdateWidget`
(`features/map/map_screen.dart:226`) ends a drawing and a shape edit only.
"Move" (`_moving`), the crosshair (`_placingAtCentre`) and the selection
(`_selected`) stay. "Move" saves by feature id (line 707), so after a switch
it would go on moving the first property's point, drawn in the second
property's scene. Today that takes a trip to Home's sheet in the middle of a
move. With a picker in the Map tab's app bar it is one tap.

**A7. The plan the form reads.** `featurePracticeChoices`
(`core/domain/map/feature_form.dart:40`) reads `plans.forYear(today.year,
today)`. The activity list must read the same, or the form could offer an
activity "from the plan" and then no practice under it.

## 4. The design

For each part: what is pure domain (`core/domain/`), data, platform or
screen, following D10. Every write goes through the repositories and
`RowWriter` (D5).

### 4.1 Address lookup (O24)

**Layers.**

| Layer | What | Where |
| --- | --- | --- |
| Domain | The query, the reading of results, the suggestion a result becomes, the state table. Pure, unit tested. | `core/domain/address_lookup.dart` |
| Platform | `AddressLookup` interface, its result types, the Geocoder adapter, the provider | `core/platform/address_lookup.dart` |
| Screen | The pause, one request at a time, the list of suggestions | `features/properties/address_suggestions.dart`, used by the property form's physical address and each owner card |

A lookup writes nothing. It fills form fields when the user picks a
suggestion, and the form saves as it does today.

**The interface.**

```dart
/// One result, as the phone's lookup gave it. Pure data (core/domain).
final class LookupPlace {
  final String? streetNumber, streetName, city, state, postalCode, countryCode;
  final double? latitude, longitude;
}

sealed class AddressLookupResult {}
final class AddressLookupFound extends AddressLookupResult {
  final List<LookupPlace> places; // may be empty
}
final class AddressLookupUnavailable extends AddressLookupResult {}

abstract interface class AddressLookup {
  /// Whether this phone can look addresses up without blocking.
  Future<bool> isAvailable();

  /// Never throws, and completes within [lookupTimeout].
  Future<AddressLookupResult> find(String query, {GeoBounds? within});
}
```

**The adapter**, `GeocoderAddressLookup`, over
`package:geocoding_android/geocoder.dart` (question 1 in section 6):

- `isAvailable`: `Build.getSdkVersion() >= 33` and `Geocoder.isPresent()`.
  Any error gives false.
- `find`: one `Geocoder().getFromLocationName(query, 5, listener, bounds)`.
  The listener's `onGeocode` completes with the addresses and its `onError`
  completes with "unavailable". A timeout of 6 seconds (`lookupTimeout`, a
  named constant) covers a callback that never comes. Each `Address` is copied
  into a `LookupPlace`: `getSubThouroughfare`, `getThouroughfare`,
  `getLocality`, `getAdminArea`, `getPostalCode`, `getCountryCode`, and the
  latitude and longitude when `hasLatitude` and `hasLongitude` say so. The
  whole body sits in one `try`, and anything thrown gives "unavailable".
- It holds no rule. Everything that can be wrong about a result is decided
  in the domain, where it is tested.

*If the owner doesn't approve `geocoding_android` as a direct dependency:*
the adapter uses `Geocoding().placemarkFromAddress(query)` and then
`locationFromAddress(query)`, each under the timeout, and pairs them by
position only when both lists have the same length; otherwise the places
carry no point. That is two requests per lookup, no search box, and a
6-second wait standing in for every error. The interface, the rules and the
screens are the same either way.

**When to ask.** Never per keystroke.

- After a pause of 1 second (`lookupPause`) since the last change to the
  address's street, city, state or ZIP, made by the user. Opening a form
  never asks, so a stored address is never sent just by looking at it.
- Only when `lookupQuery(street, city, state, zip)` gives a query: the street
  has at least 6 characters and two words (`minLookupLength`). The query is
  the parts that aren't blank, joined: `1234 County Road 102, Llano, TX
  78643`.
- Only when the query differs from the last one asked and from the address
  a picked suggestion just filled in.
- One request at a time per address. A result is used only if its query is
  still the current one.
- Up to 5 results are asked for and at most 3 suggestions shown
  (`maxSuggestions`). Expect one, usually.
- Save never waits for a lookup.

**Reading the results** (`suggestionsFrom`, pure). A suggestion is the whole
address as it would be saved, so the row shows exactly what a tap fills in.

| Part | Rule |
| --- | --- |
| Country | Only `US` results are kept. The State and ZIP validations would block anything else. |
| Street | With a number and a street name: both ("1234 County Road 102"). With a street name and no number: the number the user typed at the start of the street field, if any, then the street name; otherwise the name alone. With no street name: the street as typed. |
| City | The result's locality, else as typed. The county is never used as a city. |
| State | The result's state as a 2-letter code: a code in `usStateCodes`, or a state's name through a table (`usStateCode("Texas")` is `TX`). Otherwise as typed. |
| ZIP | The result's postal code when it passes `zipError`, else as typed. |
| Point | The result's latitude and longitude, only when it has a street name and both numbers are in range. A town or a ZIP alone fills the form and places nothing. |
| Dropped | A result that would change nothing, a repeat of an earlier suggestion, and one whose street or city is over the length limits. |

The result is passed through `cleanAddress`, so a suggestion can never fail
the form's own checks.

**Bias or filter?** Both, in different places.

- *Bias towards Texas:* the query includes the State field, which starts as
  "TX". For the property's physical address the adapter is also given
  `texasLookupBounds` (about 25.8 to 36.6 north, 106.7 to 93.5 west), the
  Geocoder's own search box. An owner's mailing address gets no box, since
  an owner can live anywhere.
- *Filter to the US:* always.
- A property result outside Texas but inside the box is shown. The form
  already accepts any US state, and hiding it would be a rule the form
  doesn't have.

**Nothing here ever blocks (NFR-15).**

| Case | What happens |
| --- | --- |
| No signal, a Geocoder error, a timeout | No suggestions. No message. The fields work as before. |
| No Geocoder on the phone, or Android 12 and earlier | `isAvailable` is false: no lookups and no notice. |
| No results, or none that pass | No suggestions. |
| The plugin missing (a test, or a later platform) | As "unavailable". Experiment 2. |
| A suggestion picked, then edited by hand | Allowed. It is the user's address. |

**The privacy notice.** The typed text goes to Google through the phone.

- Under the address, whenever lookup is available: "With signal, the address
  you type is sent to Google to suggest matches."
- The suggestions' heading: "Suggested addresses, from Google".
- About, "Important", one more paragraph: "When you type an address with
  signal, it is sent to Google through this phone's address lookup, to
  suggest matching addresses. Nothing else is sent."
- NFR-7 gains a third exception and NFR-2 a fifth, at the next requirements
  re-export.
- No switch to turn lookup off in v0.3.1 (section 8).

**Android.** No new permission: the plugin's manifest is empty, and the
Geocoder is a system service that needs none. No `<queries>` entry. minSdk
stays 24. Lookups run only where `Build.VERSION.SDK_INT >= 33` (A2, D23).

**Tests.**

- The rules are pure: a table of `LookupPlace`s to suggestions.
- `FakeAddressLookup` in `test/support/` returns canned results, records the
  queries it was asked, and can be unavailable. `test_app.dart`'s default
  overrides make the lookup unavailable, so no existing test touches the
  plugin.
- Widget tests pump `lookupPause` and assert the queries asked, the rows
  shown and the fields filled.
- The real adapter with no plugin returns "unavailable" and doesn't hang.
- What the Geocoder actually returns is a recorded check on the owner's
  phone.

### 4.2 The address's point (O25)

**The order.** `propertyMapPoint` takes three stored texts and gives the
first that applies:

1. the boundary's inner point (`areaInnerPoint`), "From the property
   boundary";
2. the placed point, `map_point`, "Placed on the map";
3. the address's point, `address_point`, "From the address (approximate)";
4. none, "Not placed".

The phone's position is not a fourth stored source. It is how a point gets
placed when the user asks ("Use my current location", which S03-29 stores in
`map_point`), and it is never read by itself (NFR-8). So a point from the
phone's position is a placed point, and an address never replaces it. That is
my reading of O25's order; see section 6.

A placed point this version can't read still gives "no point, and a reason",
as S03-29 has it. It does not fall through to the address: the user placed a
point, and showing the address instead would replace it in effect. The same
holds for an `address_point` that can't be read (D16).

**Must the source be stored? No. The address's point must.**

| Option | For | Against |
| --- | --- | --- |
| **A column `address_point`, in the address's merge group. The source is worked out.** | The point and its address can't be separated by a merge (D8). "Never replaces a boundary or a placed point" is true by construction, with no check at write time. Nothing derived is stored (D7). | One schema change. |
| A column `map_point_source` beside `map_point` | One column too. | The address is one merge group and the point another, so two phones can leave "from the address" beside an address it didn't come from. "Only when there is no boundary and no placed point" becomes a check at write time, which another phone's change can make false. Clearing the address must remember to clear a column in another group. |
| A `source` member inside `map_point`'s GeoJSON | No migration. v0.3.0 reads it (the reader ignores members it doesn't know, `geojson.dart:106`). | It breaks D15's one written form, which the write path compares as text, and has the same merge problem. |
| A per-phone setting | No migration. | Shared data kept as local state: another phone, or a restore, would say "Placed on the map" and never move it (F3). |
| Store nothing and look the address up when the map opens | — | Not offline first. |

So: schema v4 adds `properties.address_point`, a nullable GeoJSON `Point` in
D15's written form, with `CHECK (address_point IS NULL OR
json_valid(address_point))`, the same as `map_point`. Owners' mailing
addresses get no point; nothing would use it.

**Against O15 and D9.** This is the cheapest kind of upgrade: one nullable
column, no rows changed and none created. The step is `_from3To4`, made with
`make-migrations`, rebuilding `properties` with
`TableMigration(properties, newColumns: [properties.addressPoint])` as
`_from2To3` did for `map_point`, inside the one upgrade transaction with the
foreign key check (`database.dart`, `_upgrade`). The generated schema tests
cover it; O15 asks for nothing more before v1.0. It is Sprint 4's one schema
change (D9). Anything else Sprint 4 turns out to need joins a later version.
A v0.3.1 backup is refused by v0.3.0 as "made by a newer version", which is
the existing rule (`backup_service.dart:315`), and a v0.3.0 backup restores
on v0.3.1 through the same step (`_checkOpens`).

**Data.**

- `tables/properties.dart`: the column and its CHECK. The comment "never
  looked up online (O16)" at line 86, and `inner_point.dart:5`, are out of
  date since O24.
- `write/table_registry.dart`: `'address_point': ColumnRole.shared`, and the
  address group at line 287 becomes `{address_street, address_city,
  address_state, address_zip, address_point}`.
- `PropertyFields` gains `addressPoint` (a `GeoPoint?`). `validate` refuses
  a point with no address. `PropertyFields.of` reads the column tolerantly,
  and `update` leaves a stored text it can't read alone while the address's
  four parts are unchanged, as it does for `additional_counties`
  (`property_repository.dart:415`).
- `PropertyRepository.clearAddressPoint(propertyId)` for the row's "Remove",
  through `_writeColumn` like `clearMapPoint`.
- `map_point` and the boundary are never touched by any of this.

**When the address changes or is cleared** (`addressPointOnSave`, pure, in
`core/domain/property_details_input.dart`). The form calls it on Save with
the stored address and point, the address being saved, and the suggestion
picked in this edit, if any.

| Case | The address's point |
| --- | --- |
| The address is cleared | None. |
| A suggestion with a point was picked, and the saved address is still in the same place as it | The suggestion's point. |
| No suggestion picked (or it had no point), and the saved address is in the same place as the stored one | The stored point, kept. |
| Anything else | None. |

"In the same place" (`sameLocality`) means the same 5-digit ZIP when both
have one; otherwise the same city, ignoring case, and state; otherwise not.
So fixing a typo in the street, or adding ZIP+4, keeps the point, and typing
a different town's address by hand with no signal drops it instead of
leaving the property shown in the wrong town. The rule is one pure function
over nothing extra stored, so it can change later with no migration.

**Screen** (`features/properties/map_point_row.dart`). The row shows the
point and its source. With an address's point showing it offers "Place on
map", "Use my current location" and "Remove"; "Remove" clears the address's
point and keeps the address. With a placed point over an address's point,
"Remove" removes the placed one and the row falls back to the address's.

### 4.3 The map finds the property, and the property picker

**Where the map starts** (`mapStart`, pure, `core/domain/map/`), one
function for the Map tab and "Place on map":

| First that applies | Camera |
| --- | --- |
| A readable boundary | Fit its bounds, as today |
| Visible features with a shape; if the filters hide them all, every feature with a shape | Fit them; one point at zoom 17, as today |
| The property's map point (placed, or the address's) | Centre on it at zoom 15 (`propertyZoom`, beside `pointZoom` in `core/map/map_surface.dart`) |
| Nothing | Texas |

"Place on map" starts at the placed point when there is one, else here.

Zoom 15 shows about a mile across on a phone, which suits a point that
stands for a whole property; zoom 17 is right for one feeder. Saved imagery
(S03-28) covers zoom 10 to 16.

The second row folds in carried-over item 16 (Q122): the same function and
the same card are being rewritten, so doing it now avoids changing and
checking them twice.

**The marker.** `MapScene` gains `properties`, a list of `SceneProperty`
(`propertyId`, `name`, `point`, `approximate`), drawn above lines and below
feature points. It is a list because MAP-14's overview is the same item,
once per property. On a property's own map it holds one marker when the map
point is placed or from the address, and none when it comes from the
boundary, whose outline already shows the property. In v0.3.1 the marker
takes no taps (they reach the map under it), and the legend lists it as
"Property location" while it shows. `approximate` is true for an address's
point.

**The empty card.** It shows only when the property has no boundary, no
feature with a shape and no map point (item 16). It gains a third button,
"Place on map", which opens the existing `/properties/<id>/place-on-map`
route, and a sentence about the address, for example: "Or add the property's
address in Edit property and pick a suggestion: the map will go there." The
route is in `core/app/app_routes.dart`, so `features/map/` imports nothing
from `features/properties/` (D10).

**The picker.** The Map tab's title becomes the tappable property name that
Home has. `_PropertyTitle` (`features/home/home_screen.dart:194`) moves to
`core/widgets/` and both tabs use it. It opens the same "Switch property"
sheet (`core/widgets/property_switcher_sheet.dart`), which calls
`selectCurrentProperty`. The Map tab already follows the current property
and fits the camera once per property (`_fitOnce`,
`features/map/map_screen.dart:759`), so choosing a property moves the camera
with no new state.

- There is one current property for the whole app (D25). Choosing one on
  the Map tab changes Home and the log too, as Home's sheet does. That
  answers "how would you select which property the map applied to".
- The title is disabled while a drawing, a shape edit, "Move" or the
  crosshair is running, as the legend button is.
- On a change of property, however it happens, every tool state ends: the
  drawing and the edit as today, and also "Move", the crosshair and the
  selection (A6).

**MAP-14's overview.**

| In v0.3.1 | Waits for the rest of Sprint 4 |
| --- | --- |
| `propertyMapPoint` with three sources | "All properties" as the sheet's first row on the Map tab, which shows every property's marker and fits them all |
| `SceneProperty` and its drawing | Tapping a marker: on the overview it makes that property current and zooms in; on a property's own map it opens a small sheet with the source and "Place on map" |
| The picker, and the camera going to the map point | Listing properties with no map point, each with "Place on map" |
| | Low-zoom imagery with no signal (saved imagery starts at zoom 10) |

So the overview becomes a choice in the picker v0.3.1 builds. That settles
the open point in `sprint-04.md` about where it lives.

### 4.4 Icons, types and the activity list (O26, O28)

**Symbols.** One pure rule says which picture a feature shows, and each
renderer maps a symbol to a picture in one place.

| Layer | What | Where |
| --- | --- | --- |
| Domain | `enum MapSymbol`: one per specific type, one per activity, `noActivity` and `property`. `featureSymbol(type, activity)`: a specific type gives its own symbol; "Other point", "Other line" and "Other area" give the activity's symbol, or `noActivity`. | `core/domain/map/map_symbol.dart` |
| Scene | `ScenePoint` carries `symbol` beside `type`, set by `buildMapScene`. | `core/map/map_scene.dart` |
| Flutter | `symbolPicture(MapSymbol)`: an exhaustive switch giving a Material glyph or a path. `MapSymbolIcon(symbol, size, color)` draws either. | `core/map/feature_icons.dart`, `core/map/map_symbol_icon.dart` |
| Report (later) | Its own switch over the same enum and the same path data. | With RPT-6 |

`MapSymbolIcon` replaces `Icon(featureIcon(type))` in the five places that
draw one today: the map's discs (`flutter_map_surface.dart:679`),
`FeatureBadge`, the filter chips, the legend and the form's Type list. O28's
pictures go into `symbolPicture`. Two symbols may share a picture, so the
test is that every symbol has a picture, not that they all differ.

**The legend.** An activity's row becomes a disc in its colour with its
icon, which is exactly what an "Other" point of that activity looks like on
the map. So "Other point" needs no row of its own, and `MapLegend.pointTypes`
leaves it out. "No activity" is the grey disc with the pin. The form's
Activity list and the filter's activity chips use the same disc.

**Pictures from outside Material (game-icons.net).** O28's second pass
(2026-12-03) took 14 of its 24 pictures from game-icons.net, so this
mechanism is part of S04-6, not only the trap's story. One small mechanism:

- Each path is stored as text, exactly as checked into
  [map-symbol-paths.json](map-symbol-paths.json) (from the npm package
  `@iconify-json/game-icons`, the icon only, without the set's background
  square), in a pure Dart constant with its box size and its credit:
  `SymbolPath(viewBox: 512, paths: ['m…'], author: 'Delapouite',
  source: 'game-icons.net', licence: 'CC BY 3.0')`, in
  `core/map/symbol_paths.dart`. Each symbol has one path string today; the
  field is a list so a later picture with more than one needs no change. A
  unit test pins that every string holds nothing but path commands and
  numbers.
- On screen, `MapSymbolIcon` turns each string into the symbol's `Path` with
  `path_parsing`'s `writeSvgPathDataToPath`, parsing each string on its own
  (some start with a relative `m`, which counts from 0,0 only at the start of
  a parse), once per symbol, and paints it scaled from the 512 box to the
  icon's size in the icon's colour with the default nonzero fill. About 40
  lines.
- `path_parsing` is published by flutter.dev, so the package policy allows
  it without asking; it goes into CLAUDE.md's table. The approved `pdf`
  package depends on it already and draws path text with the same function
  (`PdfGraphics.drawShape`), so the report will draw the same text with the
  same parser.
- About's "Data sources" gets one credit, built from the constants' authors:
  "Map icons by Delapouite, Caro Asercion and Skoll, game-icons.net,
  CC BY 3.0". A test pins that every author of a path constant is named.
- Material's glyphs fill about 20 of their 24 units, and game-icons.net's
  pictures fill most of their 512 box. One scale constant (start at 0.85)
  makes them sit like the Material ones; QA judges it on the phone, at the
  map's 32 dp disc, since these pictures carry more detail than Material's.

No SVG package, no icon font file, and no second mechanism until a picture
needs more than this.

*For the report later (not verified):* Material glyphs can be drawn in a PDF
from the app's bundled icon font (`pw.Icon`), provided the font's asset path
under `material_ui` is found then. If that proves awkward, the report's
switch can use path text for every symbol with no change here.

**New types: yes, two, as points.**

| Stored name | Label | Default name | Preset activity | Picture (O28) |
| --- | --- | --- | --- | --- |
| `trap` | Trap | Trap | Predator control | game-icons `box-trap` |
| `erosionStructure` | Erosion structure | Erosion structure | Erosion control | game-icons `dam` |

- *Why now.* The starter catalog has six predator control practices and six
  erosion control practices (`assets/catalog/practices.json`: feral hog and
  cowbird control, which are done with traps; ponds, dikes and water
  diversions, which are structures), and no type presets either activity.
  With these two, the Type list has an entry for each of the seven
  activities.
- *D17 and D16.* No migration. v0.3.0, and any older phone later, reads
  either as "Other point" and keeps the stored name.
- *D6.* The two stored names are permanent. Labels can change freely.
- *Backups.* v0.3.1's backups are schema v4, which v0.3.0 refuses anyway.
- *Filters and legend.* The chips and rows come from `MapFeatureType.values`,
  so both appear with no other change. A stored filter is a list of names
  and is unaffected. They go before `otherPoint` in the enum; nothing stores
  an index.
- *Lines and areas* for erosion or predator work stay "Other line" and
  "Other area", which now show the activity's icon.
- MAP-2 gains the two types at the next requirements re-export.

This story is last in v0.3.1. The path mechanism it needs is built in
S04-6, so it adds two types and two pictures and can slip without holding
the release.

**The feature form's activity list (O26).** A pure function beside
`featurePracticeChoices`:

```dart
/// core/domain/map/feature_form.dart
FeatureActivityChoices featureActivityChoices(
  PropertyPlans plans,
  DateTime today, {
  required Activity? selected,
});
// .planned: the plan's activities, in the activities' order
// .others:  the rest
// .hasPlan
```

- *Which plan.* `plans.forYear(today.year, today)`: the version that counts
  for this year, and its practices that apply this year. That is the plan
  the Practice list already reads (A7), and "the plan's activities" is what
  PLN-12 counts: the activities of those practices. Not the map's year
  filter, which is about logged work, and features aren't tied to plan
  versions (map.md 3.5).
- *The list.* The plan's activities, then "No activity", then "Show all
  activities", a 48 dp button under the field that adds the others for the
  rest of that form. A dropdown can't hold an item that expands it, so the
  button sits outside it.
- *No plan in effect,* or a plan with no practices this year: all seven and
  "No activity", and no button.
- *An activity outside the plan that is the current value* (an edited
  feature's stored activity, or the one a type presets, such as Trap on a
  plan with no predator control) is always in the list, marked "(not in this
  year's plan)". It is advice by wording only and never blocks (NFR-15,
  O18). The dropdown must contain its value in any case.
- The filter sheet's activity chips keep all seven.

### 4.5 Later features

| Feature | Effect | Settled by |
| --- | --- | --- |
| Sync (SYN-*) | The address and its point merge as one field. `map_point` merges alone. Nothing derived is stored. Lookups are a phone's own action; whether a phone can look up is not data. | D22, the registry group |
| Plan versions (PLN-*) | The activity list reads the plan as the practice list does. Features stay free of versions. | 4.4 |
| Photos (PHO-*) | None. | — |
| Map (MAP-14, MAP-7) | The overview reuses the three-source map point, the marker item and the picker. New types need no migration. | 4.3, D17 |
| Reports (RPT-6, PWD-885, PWD-888) | The report maps `MapSymbol` to pictures and draws path text with the parser the screens use. The forms ask for no coordinates. | D24 |
| Reminders (SCH-*) | None. | — |
| Play Store (NFR-7) | One more thing leaves the phone: typed address text, to Google. The data safety form says so. | 4.1 |
| iOS, later | A second adapter behind `AddressLookup`. | D23 |

## 5. Architecture decisions to record

Added to `docs/design/decisions.md` after D21.

| # | Decision | Consequences |
| --- | --- | --- |
| D22 | A property's map point is worked out by one function and never stored as such: the boundary's inner point, else the placed point (`map_point`), else the address's point (`address_point`), else none. The address's point is stored with the address, in its merge group, and changes only with the address or by "Remove". No source is stored. The phone's position is only a way to place a point. (A1, O25) | The label is always right, a merge can't part a point from its address, and a placed point is never replaced. |
| D23 | An online lookup sits behind an interface in `core/platform`, never throws, completes within a timeout, and is used only where the platform call doesn't block (Android's Geocoder: Android 13 and later). It is asked after a pause, never per keystroke and never by opening a form. It writes nothing: a result fills a form only when the user picks it. Reading a result is a pure domain function. (A2, O24) | Lookups never block a save, a failure is silent, and the service can change without touching forms. |
| D24 | Which picture a feature shows is a pure `MapSymbol`, chosen by one domain function from its type and activity. Each renderer maps a symbol to a picture in one place. A picture from outside Material is path text in a pure constant with its credit. This replaces map.md 3.4's "the scene names each point by its type" with "by its symbol"; D21 itself stands. (A4, O28) | Screens, legend and report can't disagree, and a new picture is one line and one credit. |
| D25 | There is one current property for the whole app. Every picker sets it through `selectCurrentProperty`, and no screen keeps a property choice of its own. A change of property ends any tool in progress. The overview of all properties is a view of the Map tab reached from its picker. (A6, USR-2, MAP-14) | Screens can't show different properties, and MAP-14 adds no second way to choose one. |

## 6. For the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | *Answered: yes (O29).* **Approve `geocoding_android` as a direct dependency?** It is the Android half of the `geocoding` package you approved (O24): the same publisher and repository, and already installed with it. Named directly, the app can use Android's Geocoder as it is. | Yes. One request then gives the address and its point together, errors are reported instead of waiting out a timeout, and the property's search can be limited to Texas. Without it the lookup still works, more slowly and less exactly (4.1). The developer builds whichever is approved when S04-1 starts. |
| 2 | *Answered: the phone is on 13 or later; accepted (O30).* **Address suggestions only on Android 13 and later. Which Android version is your phone on?** On Android 12 and earlier the package would freeze the app while it waits for the network (A2). | Accept it for v0.3.1 if your phone is on 13 or later. On an older phone the address is typed by hand, as now. If yours is older, tell us: the choices are a "Look up" button that may pause the form briefly, or a little Android code of our own, which the cloud machine can't build or test. |

Things to know, with no decision needed unless you disagree:

- **This is a lookup, not Google's type-ahead.** Android's Geocoder finds an
  address once enough of it is typed, and usually offers one match. It may
  not know a county-road address, or may find the road without the number;
  the number you typed is then kept. S04-1 ends with a check on your phone
  using your own addresses. If the results aren't good enough, the
  alternatives are the ones O24 listed.
- **"Use my current location" counts as a point you placed,** so an address
  never replaces it. O25's order reads "…then the address's point, then the
  phone's position"; I have taken that last step as what the app offers when
  nothing else is known, not as a point an address may overwrite. Say if you
  meant otherwise.
- **A town or ZIP match fills in the city, state and ZIP but doesn't place
  the property.** A marker in the middle of town would be wrong by miles.
- **Fixing a typo in the address keeps its place on the map.** Changing it
  by hand to another ZIP or town removes the place; pick a suggestion to set
  it again.
- **Trap and Erosion structure are added as point types** (your icons from
  O28: the box trap and the dam).

## 7. Proposed stories for v0.3.1

For the analyst. Numbers are suggestions. The order puts the riskiest first:
S04-1 depends on things outside the repo, and S04-2 changes the schema.
S04-8 is last so it can slip without holding the release. Tags follow the
backlog's: `[unit]`, `[widget]`, `[manual]`.

### S04-1 Address lookup: the rules, the adapter and the check on a phone

Traces to O24, D23, NFR-2, NFR-15. Needs question 1 answered; until then the
developer builds the fallback adapter.

Criteria must pin:

1. `lookupQuery`: null under 6 characters or with one word; otherwise the
   non-blank parts joined; a table of cases. `[unit]`
2. `suggestionsFrom`: every row of 4.1's table, with a case each: a
   non-US result dropped; "Texas" and "TX" both giving TX; a state it
   doesn't know leaving the typed one; a result with a street name and no
   number keeping the typed number ("1234 county rd 102 llano" with "County
   Road 102" gives "1234 County Road 102"); no typed number giving the name
   alone; a town-only result keeping the typed street and carrying no point;
   a ZIP that fails `zipError` ignored; latitude or longitude missing or out
   of range giving no point; repeats and no-change results dropped; at most
   3; every suggestion passing the form's own validations. `[unit]`
3. `usStateCode`: every code in `usStateCodes`, each state's name in any
   case, and null otherwise. `[unit]`
4. `AddressLookup` in `core/platform/` with `GeocoderAddressLookup` and
   `addressLookupProvider`. The layers test still passes: the plugin is
   imported only there. `[unit]`
5. The real adapter with no plugin: `isAvailable` is false, and `find`
   returns "unavailable" within 2 seconds without throwing. `[unit]`
6. `FakeAddressLookup` in `test/support/`, and `test_app.dart`'s default is
   an unavailable lookup. `[unit]`
7. The manifest gains no permission (a test like
   `android_location_setup_test.dart`). `[unit]`
8. CI builds the release APK with the plugin. `[manual]`
9. On the owner's phone, with a throwaway button or the finished form,
   recorded in the handoff: the Android version; `isAvailable`; for the
   property's address, a mailing address in town, a county-road address and
   a PO box: the query, how long it took, and each result's parts and point
   as received; the same in airplane mode (nothing shown, no freeze, no
   error). If the state comes back in a form the table doesn't know, or
   rural addresses return nothing, stop and tell the owner before S04-3.
   `[manual]`

Notes: `geocoding` and, if approved, `geocoding_android` are added with
`flutter pub add` and recorded in CLAUDE.md's table. Constants: `lookupPause`
1 s, `lookupTimeout` 6 s, `minLookupLength` 6, `maxSuggestions` 3,
`texasLookupBounds`.

### S04-2 Schema v4: the address's point, and the map point's new order

Traces to O25, D22, D9, O15, PLN-1.

Criteria must pin:

1. `properties.address_point`, nullable, with the `json_valid` CHECK, in a
   fresh database and an upgraded one; schema version 4; the
   `make-migrations` dump and generated tests for v3 to v4. `[unit]`
2. The upgrade changes no row: every v3 property reads the same, with no
   address point. A v0.3.0 backup restores. `[unit]`
3. The registry lists the column as shared, in the address group. `[unit]`
4. `propertyMapPoint(boundary:, mapPoint:, addressPoint:)`: the four-step
   order; a boundary that can't be read falls through; a placed point that
   can't be read gives no point and a reason and does *not* fall through; an
   address point that can't be read, with no placed point, gives none and a
   reason; never throws. `[unit]`
5. `sameLocality` and `addressPointOnSave`: each row of 4.2's table, and:
   a street-only edit keeps the point; ZIP+4 added keeps it; another ZIP
   drops it; no ZIP on either side compares city and state, ignoring case;
   a pick without a point leaves the stored-address rule to decide. `[unit]`
6. `PropertyFields.addressPoint`: written in D15's form; a point with no
   address throws an `ArgumentError`; an unreadable stored text is left as it
   is while the address's four parts are unchanged; the import wizard's
   property step keeps it. `clearAddressPoint` clears only that column.
   Neither ever changes `map_point` or `boundary`. `[unit]`
7. Property details' row: the three source lines; with an address's point,
   "Place on map", "Use my current location" and "Remove"; "Remove" keeps
   the address; with both points stored, "Remove" drops the placed one and
   the row shows the address's. `[widget]`

Notes: update the two comments that say the address is never looked up.

### S04-3 Address suggestions in the property form

Traces to O24, O25, NFR-7, NFR-15, NFR-5. After S04-1 and S04-2.

Criteria must pin:

1. Suggestions appear under the address after `lookupPause`, for the
   physical address (with the Texas box) and for each owner's mailing
   address (without). The fake records exactly one query per pause, however
   many keys were pressed. `[widget]`
2. Opening Add or Edit property asks nothing. A query equal to the last, or
   to the address a pick just filled, isn't asked again. `[widget]`
3. A result for an earlier query is ignored. `[widget]`
4. Tapping a suggestion fills street, city, state and ZIP and clears the
   list; rows are at least 48 dp; the list can be dismissed. `[widget]`
5. Save with a picked suggestion stores the address and its point
   (`addressPointOnSave`); on an owner card it stores the address only.
   A new property saved this way opens on the map at its address (with
   S04-4). `[widget]`
6. Unavailable, empty, slow or failing lookups show nothing and never delay
   or stop Save; Save with a lookup in flight saves at once. `[widget]`
7. The notice line shows only when lookup is available; the suggestions'
   heading names Google; About's "Important" has the new paragraph, with
   S03-20 AC2's test updated. `[widget]`
8. On the phone: type the property's address, pick, save, and see the row
   say "From the address (approximate)". `[manual]`

### S04-4 The map finds the property

Traces to O25, O17 (MAP-14's groundwork), S03-8 AC6, carried-over item 16
(Q122).

Criteria must pin:

1. `mapStart`: each row of 4.3's table, with the filters hiding every
   feature, and with a boundary this version can't read. `[unit]`
2. The Map tab and "Place on map" both use it; "Place on map" starts at the
   placed point when there is one. `[widget]`
3. A property with only an address's or a placed point opens centred on it
   at `propertyZoom`, with one `SceneProperty` in the scene (`approximate`
   for an address's point); a property with a boundary has none. `[unit]`
   `[widget]`
4. The marker takes no taps: a tap or long-press on it reaches the map.
   The legend lists "Property location" while it shows. `[widget]`
5. The empty card shows only with no boundary, no feature with a shape and
   no map point; it has "Draw boundary", "Place on map" and "Add a point"
   (last, as D03-111 requires) and the address sentence. With every feature
   hidden by the filters there is no card. QA's Q122 test changes with it.
   `[widget]`
6. After "Place on map" saves, or the boundary is deleted, the camera goes
   where `mapStart` says. `[widget]`

### S04-5 The property picker on the Map tab

Traces to O26's consequence, USR-2, D25, D10.

Criteria must pin:

1. The property title widget is in `core/widgets/` and used by Home and the
   Map tab; `features/map/` imports nothing from another feature (the layers
   test). `[unit]`
2. Tapping the Map tab's title opens "Switch property"; choosing a property
   makes it current (`lastPropertyId`), shows it on Home too, and moves the
   camera to it by S04-4's rule. `[widget]`
3. The title is disabled while drawing, editing a shape, moving a point or
   placing at the centre. `[widget]`
4. When the current property changes by any route (this picker, Home's
   sheet, a notification's route), a move in progress, the crosshair and the
   selection end, and nothing is saved to the old property's feature. Start
   "Move", switch property from Home, come back: the Map tab shows the new
   property with no tool running. `[widget]`
5. "Add property" in the sheet still opens the form. With one property the
   sheet shows it and "Add property". `[widget]`

### S04-6 Symbols: a picture per type and per activity

Traces to O28, MAP-13, D24, D21. Builds 4.4's path mechanism, since most of
O28's pictures now come from game-icons.net.

Criteria must pin:

1. `featureSymbol`: each specific type gives its own symbol whatever the
   activity; each "Other" type gives the activity's symbol, or `noActivity`.
   `[unit]`
2. `symbolPicture` has a picture for every symbol, and each is O28's: a
   Material glyph or a path constant from `map-symbol-paths.json`. The test
   `feature_icons_test.dart` changes with it. `[unit]`
3. `ScenePoint.symbol` is set by `buildMapScene`; the scene still has no
   Flutter type. `[unit]`
4. The map's discs, `FeatureBadge`, the filter chips, the legend and the
   form's Type list draw through `MapSymbolIcon`. An "Other point" with
   Predator control shows the boar on the red disc in all of them.
   `[widget]`
5. The legend's activity rows are discs with the activity's icon; "Other
   point" has no row of its own; "No activity" is the grey disc with the
   pin. `[unit]` `[widget]`
6. The icon colour keeps 4.5:1 on every activity colour (S03-8 AC5's test
   still passes). `[unit]`
7. Every path constant: its strings hold only path commands and numbers,
   its box is 512, and its author, source and licence are set; the authors
   are those in `map-symbol-paths.json`. `[unit]`
8. `MapSymbolIcon` paints a path symbol at the size and colour asked, in a
   golden or a pixel check, and never throws on any constant. `[widget]`
9. About's "Data sources" credits "Map icons by Delapouite, Caro Asercion
   and Skoll, game-icons.net, CC BY 3.0", built from the constants. `[widget]`
10. `path_parsing` is added with `flutter pub add` and recorded in
    CLAUDE.md's table as a flutter.dev package. `[manual]`
11. On the phone, each picture is recognisable at the map's disc size, and
    the game-icons.net pictures sit like the Material ones. `[manual]`

### S04-7 The feature form's activity list

Traces to O26, MAP-4, NFR-15, O18.

Criteria must pin:

1. `featureActivityChoices`: a plan covering three activities; no plan in
   effect; a plan with no practice this year; a selected activity outside
   the plan; none selected. It reads the same plan as
   `featurePracticeChoices` for the same `today`. `[unit]`
2. The list shows the plan's activities, "No activity" and "Show all
   activities"; the button adds the others and then goes. `[widget]`
3. With no plan, all seven and no button. `[widget]`
4. Editing a feature whose activity is outside the plan, and choosing a
   type that presets one, shows it marked "(not in this year's plan)" and
   saves. Nothing blocks. `[widget]`
5. After choosing an activity the Practice list offers that activity's
   practices, as S03-9 AC5 has it. `[widget]`

### S04-8 Trap and Erosion structure, and the box trap's picture

Traces to O28, MAP-2, D17, D6. After S04-6. May slip to the rest of Sprint 4.

Criteria must pin:

1. `MapFeatureType` has 19 types: `trap` and `erosionStructure` as in 4.4's
   table, before `otherPoint`. The tests that count 17 change. `[unit]`
2. A feature stored as `trap` reads as "Other point" under a build without
   the type, and its stored name is kept when another field is saved (the
   existing D16 test, with this name). `[unit]`
3. The two types' symbols draw the box trap and the dam through S04-6's
   path mechanism; their constants pass S04-6 AC7, and Skoll is in About's
   credit. `[unit]`
4. Choosing "Trap" presets Predator control and names it "Trap 1";
   "Erosion structure" presets Erosion control. The filter sheet and the
   legend list both. `[widget]`
5. On the phone, the trap and the dam are recognisable at the map's disc
   size. `[manual]`

### Also for the analyst

- Questions 1 and 2 of section 6 are answered (O29, O30); record them as
  answered in the sprint file.
- Requirements, at the next re-export: PLN-1 (the address's point), MAP-2
  (two types), MAP-13 (an "Other" feature shows its activity's icon), MAP-14
  (the overview is reached from the Map tab's picker), NFR-2 and NFR-7
  (address suggestions).
- Carried-over item 16 is done by S04-4. Item 25 (the location dot taking
  taps) is the same kind of fix as S04-4's marker and can join it if the
  sprint has room.

## 8. Left for the rest of Sprint 4, and not recommended

Left for the rest of Sprint 4, or later, because each is cheap then:

- MAP-14's overview, and what tapping a marker does (4.3).
- Framing the map point by the property's total acres instead of a fixed
  zoom. A pure function over nothing stored.
- Address suggestions on Android 12 and earlier (question 2).
- A switch to turn address suggestions off. A per-phone setting with no data
  change; it fits the Play Store pass (NFR-7).
- "Go to my location" on the "Place on map" screen.
- More types (a brush pile, a pond, a trough). Each is one name, one picture
  and no migration.
- An iOS adapter for `AddressLookup`.

Not recommended:

- **A stored source for the map point.** See 4.2.
- **A CHECK tying `address_point` to the address columns.** The repository
  already refuses a point with no address, and a reader that meets one can
  still use it.
- **A point for owners' mailing addresses.** Nothing would use it.
- **Placing the property from a town or ZIP match.** See section 6.
- **`flutter_svg` or an icon font file for one picture.** Path text and
  `path_parsing` do it in about 40 lines, and the report reads the same text.
- **Going to the phone's position automatically when the map has nothing to
  show.** It would run GPS and ask for the permission with no request from
  the user (NFR-8).
- **Looking the stored address up in the background to fill in a missing
  point.** It would send addresses to Google without the user typing
  anything (D23).
