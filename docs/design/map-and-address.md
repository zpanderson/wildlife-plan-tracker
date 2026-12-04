# Map and address design (v0.3.1)

Written by the architect on 2026-12-03, at `sprint-04` commit `a864ac6`
(v0.3.0 plus the owner's decisions O24 to O28).

It designs the fixes the owner asked for after trying v0.3.0: address lookup
(O24), the address's point on the map (O25), the map finding the property and
a property picker, the icons (O28) and the feature form's activity list (O26).
They ship as v0.3.1 (O27). It builds on the
[foundations review](foundations-review.md), the [map design](map.md) and
[D1 to D21](decisions.md). Line numbers are that commit's.

Section 4.6, decisions D26 and D27, question 3 and story S04-9 were added
the same day at commit `f01dfb2`, for O31: users may change the map's icons
per property. Section 4.4, D24 and the proposals for S04-2, S04-6 and S04-8
were brought into line with it.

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

**O31, added afterwards, fits as well, and adds a third thing that is
expensive to get wrong: where a property's icon choices are stored.** They
belong in a small shared table with one row per property and symbol, whose
one changing field is the picture, null meaning the app's default (4.6). A
single column holding all the choices would lose one of two phones' changes
once sync exists, and a deleted row for "Reset to default" could lose a
later choice. The table joins schema v4, so v0.3.1 still has one migration.
The 115 pictures become constants generated from the checked library file,
with permanent ids, and the screens, the legend and the later report all ask
one pure rule which picture a symbol shows on a property.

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
  (then in `map-symbol-paths.json`, now in
  [map-symbol-library.json](map-symbol-library.json)).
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
"Move" (`_moving`), the crosshair (`_placingAtCenter`) and the selection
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
| The property's map point (placed, or the address's) | Center on it at zoom 15 (`propertyZoom`, beside `pointZoom` in `core/map/map_surface.dart`) |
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
| Domain | `enum MapSymbol`: one per specific type, one per activity and `noActivity`. The property marker is not a symbol (4.6). `featureSymbol(type, activity)`: a specific type gives its own symbol; "Other point", "Other line" and "Other area" give the activity's symbol, or `noActivity`. | `core/domain/map/map_symbol.dart` |
| Scene | `ScenePoint` carries `symbol` beside `type`, and the `picture` its property shows for it (4.6), set by `buildMapScene`. | `core/map/map_scene.dart` |
| Flutter | `MapSymbolIcon(picture, size, color)` draws a picture: a Material glyph, found by name in `materialGlyphs`, or a path. Which picture a symbol shows is the domain's rule (4.6), not a switch here. | `core/map/feature_icons.dart`, `core/map/map_symbol_icon.dart` |
| Report (later) | Draws the scene's pictures, from the same path data. | With RPT-6 |

`MapSymbolIcon` replaces `Icon(featureIcon(type))` in the five places that
draw one today: the map's discs (`flutter_map_surface.dart:679`),
`FeatureBadge`, the filter chips, the legend and the form's Type list. O28's
pictures are the library's defaults (4.6). Two symbols may share a picture,
so the test is that every symbol has a picture, not that they all differ.

**The legend.** An activity's row becomes a disc in its color with its
icon, which is exactly what an "Other" point of that activity looks like on
the map. So "Other point" needs no row of its own, and `MapLegend.pointTypes`
leaves it out. "No activity" is the gray disc with the pin. The form's
Activity list and the filter's activity chips use the same disc.

**Pictures from outside Material (game-icons.net and Material Design
Icons).** O28's second pass (2026-12-03) took 14 of its 24 pictures from
game-icons.net, and O31 ships the whole library of 115, of which 93 are
path pictures. So this mechanism is part of S04-6, not only the trap's
story. One small mechanism:

- Each path is stored as text, exactly as checked into
  [map-symbol-library.json](map-symbol-library.json) (from the npm packages
  `@iconify-json/game-icons` and `@iconify-json/mdi`, the icon only, without
  the set's background square), in the generated library constants with its
  box size and its credit (4.6). That file supersedes
  `map-symbol-paths.json`. Each picture has one path string today; the field
  is a list so a later picture with more than one needs no change. A unit
  test pins that every string holds nothing but path commands and numbers.
- On screen, `MapSymbolIcon` turns each string into the picture's `Path` with
  `path_parsing`'s `writeSvgPathDataToPath`, parsing each string on its own
  (some start with a relative `m`, which counts from 0,0 only at the start of
  a parse), once per picture, and paints it scaled from its box (512 or 24)
  to the icon's size in the icon's color with the default nonzero fill.
  About 40 lines.
- `path_parsing` is published by flutter.dev, so the package policy allows
  it without asking; it goes into CLAUDE.md's table. The approved `pdf`
  package depends on it already and draws path text with the same function
  (`PdfGraphics.drawShape`), so the report will draw the same text with the
  same parser.
- About's credits are built from the library's own authors and licenses,
  and a test pins that every one is named (4.6).
- Material's glyphs fill about 20 of their 24 units, and so do Material
  Design Icons' pictures; game-icons.net's fill most of their 512 box. A
  scale per set (game-icons.net starts at 0.85, Material Design Icons at
  1.0) makes them sit like the Material ones; QA judges it on the phone, at
  the map's 32 dp disc, since these pictures carry more detail than
  Material's.

No SVG package, no icon font file, and no second mechanism until a picture
needs more than this.

*For the report later (not verified):* Material glyphs can be drawn in a PDF
from the app's bundled icon font (`pw.Icon`), provided the font's asset path
under `material_ui` is found then. If that proves awkward, the report's
switch can use path text for every symbol with no change here.

**New types: yes, two, as points.**

| Stored name | Label | Default name | Preset activity | Picture (O28) |
| --- | --- | --- | --- | --- |
| `trap` | Trap | Trap | Predator control | game-icons `box-trap` (the default) |
| `erosionStructure` | Erosion structure | Erosion structure | Erosion control | game-icons `dam` (the default) |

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

This story is last in v0.3.1. The path mechanism and both pictures are
built in S04-6 with the library, so it adds two types and their two symbols
and can slip without holding the release.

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
| Sync (SYN-*) | The address and its point merge as one field. `map_point` merges alone. Nothing derived is stored. Lookups are a phone's own action; whether a phone can look up is not data. Icon choices merge per symbol: a row each, with one field that changes. | D22, the registry group, D27 |
| Plan versions (PLN-*) | The activity list reads the plan as the practice list does. Features stay free of versions. | 4.4 |
| Photos (PHO-*) | None. | — |
| Map (MAP-14, MAP-7) | The overview reuses the three-source map point, the marker item and the picker. New types and new pictures need no migration. The overview shows property markers, whose picture is fixed, so it never mixes two properties' icon choices. | 4.3, 4.6, D17 |
| Reports (RPT-6, PWD-885, PWD-888) | The report draws the scene's pictures, which are the property's choices, and reads the same path text with the parser the screens use. The forms ask for no coordinates. | D24, D26 |
| Reminders (SCH-*) | None. | — |
| Play Store (NFR-7) | One more thing leaves the phone: typed address text, to Google. The data safety form says so. About credits every icon set, and a licenses page is recommended (question 3). | 4.1, 4.6 |
| Roles (USR-4) | Who may change a property's icons is checked at the one write path. Nothing stored depends on the answer. | 4.6, D5 |
| iOS, later | A second adapter behind `AddressLookup`. | D23 |

### 4.6 Changing the map's icons per property (O31)

Added on 2026-12-03 at `sprint-04` commit `f01dfb2`, for O31: a property's
members may replace the picture of any symbol with another from the 115 in
[map-symbol-library.json](map-symbol-library.json), and everyone on the
property sees the same map once sync exists. It needs one small table in the
schema v4 that S04-2 already makes, the library as constants, one pure rule
and one screen, and no new package. Where this section differs from 4.4,
this section is the design; 4.4 has been brought into line.

**What was checked.**

- *The library file.* 115 pictures: 22 Material glyphs by name, 63 from
  game-icons.net on a 512 box (Delapouite 44, Lorc 12, Caro Asercion 4,
  Sbed 2, Skoll 1) and 30 from Material Design Icons on a 24 box. Every id
  matches `(material|game-icons|mdi):[a-z0-9_-]+`. Its `symbols` lists 24
  symbols, each with its default first among 1 to 7 suggestions; every
  picture is suggested somewhere and no id dangles.
- *The glyph names.* All 22, and `home` for the property marker (Q172), are
  constants of `Icons` in `material_ui` 1.11.1.
- *The paths.* All 93 path strings parse with `path_parsing` 1.1.0 in a
  scratch project outside the repo, in about 30 ms on this machine for the
  lot. They use curves and arcs, so 4.4's parser is needed as designed.
  Three (`game-icons:oak`, `game-icons:treehouse`, `game-icons:wildfires`)
  have bounds up to 2.3% outside their box, by `Path.getBounds`, which may
  count a curve's control points.
- *How full each box is* (the larger of width and height over the box, same
  caveat): game-icons.net 0.85 to 1.01, median 0.93; Material Design Icons
  0.70 to 1.00, median 0.83, which is how Material's own glyphs sit. So
  the one scale constant first proposed in 4.4 is a scale per set (below).
- *The licenses.* Material Design Icons' `LICENSE` (Templarian/MaterialDesign,
  `master`, read 2026-12-03) puts the icons under Apache 2.0, and that
  repository has no `NOTICE` file at its root. game-icons.net's
  `license.txt` (game-icons/icons, `master`) gives CC BY 3.0 for every
  contributor it doesn't mark CC0, and it marks none of the library's five.

**Storage: one row per property and symbol.** A new shared table,
`map_symbol_choices`, created by the same `_from3To4` step as
`address_point`:

```dart
/// core/data/tables/map_symbol_choices.dart
@TableIndex(name: 'map_symbol_choices_property', columns: {#propertyId})
class MapSymbolChoices extends Table with CommonColumns {
  TextColumn get propertyId => text().references(Properties, #id)();
  TextColumn get symbol => text()();             // MapSymbol.name
  TextColumn get picture => text().nullable()(); // an id; null: the default
  // CHECK (length(trim(symbol)) > 0)
  // CHECK (picture IS NULL OR length(trim(picture)) > 0)
}
```

- *The id* is `derivedId(['map_symbol_choices', propertyId, symbol])`, as
  `mapSymbolChoiceId` beside `practiceCompletionId`
  (`core/domain/ids.dart:49`). Two phones that change the same symbol make
  the same row (D1). No UNIQUE constraint (D8).
- *One field can change:* `picture`. `property_id` and `symbol` are set
  once. In the registry: shared, `OwnPropertyColumn()` (D14), no merge
  group, no history (no requirement asks for one; USR-6's stamps are on the
  row).
- *"Reset to default" writes null.* It does not soft-delete the row. A value
  row with two fields that change (`picture` and `deleted_at`) can merge
  wrongly: phone A resets, phone B then picks a picture, and a field-by-field
  merge (SYN-4) keeps A's `deleted_at` beside B's `picture`, so B's later
  choice is lost. With one field, the later write wins whatever the sync
  design does. `entry_features` and the done marks soft-delete because
  their existence is all they hold (D19); this row holds a value.
  `deleted_at` stays for D3, set only if the property's rows are ever
  deleted together.
- *The default is never stored.* Choosing the picture that is the symbol's
  default is the same write as "Reset to default". So there is one way to
  be at the default, and if a later release changes a default, every
  property that hadn't chosen follows it.
- *No list CHECK on either text* (D17): both lists will grow. The two
  CHECKs above are true whoever writes the row (D8).
- *The names are permanent* (D6): the table, its three columns, each
  symbol's name and each picture's id.

Why rows, and not the alternatives:

| Alternative | Why not |
| --- | --- |
| A JSON column on `properties` (`{"feeder": "game-icons:barrel"}`) | One column is one merge field: two phones that change different symbols would lose one change. O31 asks for the opposite. |
| A column per symbol on `properties` | 24 columns now and a migration for every new type; D17 exists to avoid that. |
| `local_settings`, like the map's filters | Per phone, never synced. O31 says everyone on the property sees the same map. |
| A soft-deleted row for "Reset" | See above. |

**Schema v4 is defined once.** The table joins S04-2, not S04-9. CI builds a
debug APK from `sprint-04` on every push and the owner installs it (Q171),
so a build whose v4 lacked the table would leave a phone at version 4
without it, and no later step would add it. The step creates the table and
its index and adds `address_point`; it creates no rows, so there is nothing
to derive (D9). A v0.3.0 backup restores through the step with no choices,
which is every symbol at its default.

**Reading is tolerant; writing is strict** (D16).

| Stored | This build does |
| --- | --- |
| `picture` is an id in its library | Shows it |
| `picture` is null | Shows the symbol's default |
| `picture` is an id it doesn't have (a newer app's picture) | Shows the symbol's default; keeps the text; never rewrites it unless the user chooses again |
| `symbol` is a name it doesn't have (a newer app's type) | Keeps the row and never reads it |
| Two live rows for one symbol (this app can't make them) | Uses the one changed last, then the higher id |
| A write with an id outside the library | The repository throws an `ArgumentError`; the screen only offers the library |

Until sync, nothing can deliver an id this build doesn't know: a backup
from a newer schema is refused (`core/data/backup_service.dart:315`). The
fallback costs one line and is what lets a later release add pictures and
types with no migration.

**The library is generated Dart constants, not an asset read at start.**

| | Generated constants (recommended) | Bundled asset with a parser (D13's way) |
| --- | --- | --- |
| Reading it | Synchronous, everywhere | A `FutureProvider`, as `catalogProvider` is (`core/catalog/catalog_provider.dart:13`): every place that draws a symbol, the picker and About would handle "loading" and "failed" |
| The repository's check that an id exists | A lookup | The loaded library passed into the repository |
| Material glyphs | A `const` map from name to `Icons.x` either way: icon tree shaking needs constant `IconData` | The same map, plus the asset |
| Changing it without a release | No | Not for the 22 Material pictures; nothing asks for it |
| Purity | Strings and numbers in `core/domain/map/` | A parser and a provider |

D13 is for data that changes on its own calendar and can arrive by download
(CAD-4): counties, practices, the base layer. A picture id is a stored name
that each build either knows or reads with a fallback, like a feature type
(D6, D17). So the library is code generated from data:

- *The source* stays [map-symbol-library.json](map-symbol-library.json),
  the file the owner's choices were checked into.
- *The generator* is a small script, `app/tool/generate_symbol_library.dart`,
  that writes `lib/core/domain/map/symbol_library_data.dart`: the pictures
  by id, and each symbol's default and suggestions by symbol name. The file
  is committed. It is not named `.g.dart`: `analysis_options.yaml` excludes
  those from analysis, and this file should be analyzed.
- *A unit test* reads the JSON and fails unless the constants hold exactly
  its pictures and symbols, so the two can't drift. (S04-6 AC7 already
  compared constants with a JSON in `docs/design/`.)
- *A second unit test* holds the list of the 115 ids shipped in v0.3.1 and
  fails if one is missing from the library. Adding pictures passes; removing
  or renaming one means editing that list on purpose. An id is never given
  to another picture (D6).
- *The types* are hand-written beside it, in
  `core/domain/map/symbol_library.dart`: a sealed `SymbolPicture` (`id`,
  `label`, `set`) that is either a glyph (the Material name, as text) or
  paths (`viewBox`, `paths`, `author`, `license`). No Flutter import (D10).
- *The glyphs* are `const materialGlyphs = {'propane_tank':
  Icons.propane_tank, …}` in `core/map/feature_icons.dart`, with a test
  that every glyph picture has one.
- If downloaded icon packs are ever wanted, path pictures can come from a
  data file through the same `SymbolPicture`, with the constants as D13's
  bundled fallback. Nothing here blocks it.

**From a choice to a drawn picture.** D24's rule gains one step, in the
domain, and renderers stop choosing pictures:

| Layer | What | Where |
| --- | --- | --- |
| Domain | `featureSymbol(type, activity)` gives the `MapSymbol`, as in 4.4. `MapSymbol` is exactly what can be overridden: one per specific type, one per activity and `noActivity`. | `core/domain/map/map_symbol.dart` |
| Domain | `SymbolChoices`: one property's stored choices, symbol name to picture id, kept as read. `choices.pictureFor(symbol)` is the one rule: the chosen picture when the library has it, else the symbol's default. `SymbolChoices.none` is every default. | `core/domain/map/symbol_library.dart` |
| Data | `MapSymbolChoiceRepository.watchChoices(propertyId)` and `setPicture(propertyId, symbol, pictureId)` (null resets). | `core/data/repositories/` |
| App state | `symbolChoicesProvider(propertyId)`, a stream. | `core/map/map_providers.dart` |
| Scene | `buildMapScene(…, choices)` sets each `ScenePoint`'s `picture` beside its `symbol`. The scene stays pure (D21). | `core/map/map_scene.dart` |
| Flutter | `MapSymbolIcon(picture, size, color)` draws a `SymbolPicture` and knows nothing of symbols, properties or providers. | `core/map/map_symbol_icon.dart` |
| Report (later) | Draws the scene's pictures, and its legend asks `pictureFor`. It reads the same path text with the same parser. | With RPT-6 |

- The `symbolPicture(MapSymbol)` switch that 4.4 first proposed, and that
  the analyst's S04-6 AC2 names, is not built: the defaults are the
  library's, and a test pins that every `MapSymbol` has a default and at
  least that one suggestion.
- The map's discs draw `point.picture`. The legend and the filter sheet get
  `choices` in `MapView` (`features/map/map_data.dart:44`), which already
  gathers the property's streams, so the map draws only once the choices
  are read. `FeatureBadge` takes a `picture`; the feature form, the feature
  sheet and the log's location picker
  (`features/log/map_location_picker.dart:180`) read the provider for their
  property and draw the default while it loads.
- **The property marker is not a symbol.** The library has no entry for it,
  and MAP-14's overview shows several properties' markers at once, so it
  must look the same for all. `MapSymbol.property` is dropped; the marker
  and its legend row draw a fixed `propertyMarkerPicture` (Q172's `home`)
  through `MapSymbolIcon`.
- *Scale per set.* Material Design Icons' pictures fill their 24 box about
  as Material's glyphs do (measured above), so they start at scale 1.0.
  game-icons.net's start at 0.85. QA judges both on the phone. The painter
  doesn't clip, and the pixel test runs every picture (three reach just
  past their box).
- *A build order that works:* S04-6 builds everything in this table except
  the Data and App state rows, handing `SymbolChoices.none` in from its
  screens. S04-9 adds those two rows and replaces every `none` in
  `lib/features/` (a test scans for it).

**The screen.** One screen, "Map icons", for one property
(`features/map/`, route `AppRoutes.mapIcons(propertyId)`), reached from two
places by route name, so no feature imports another (D10, as "Place on map"
is reached from Property details, `features/properties/map_point_row.dart:166`):

| From | What |
| --- | --- |
| The legend card | A "Change icons" button beside "Close" (`features/map/legend_card.dart:159`). This is where a user sees a picture they would change. |
| Property details | A "Map icons" row by the map point and saved imagery (`property_details_screen.dart:160`, `:198`), saying how many are changed. This is where a property's settings are, and where a role check will sit. |

- *The list:* the symbols of the types this build has, grouped Points,
  Lines, Areas, then the seven activities and "No activity"; each row is
  the disc as the map draws it, the label, and whether it is changed.
- *Tapping a row* opens the picker: "Suggested" (the symbol's suggestions,
  default first and marked "Default"), then "All icons" (the rest of the
  library, by label), then "Reset to default", enabled when the symbol is
  changed. Tapping a picture saves it at once and returns to the list, as
  the filter sheet applies at once; there is nothing to validate and no
  Save button.
- Tiles are at least 48 dp, each has its picture's label for screen
  readers, and the current one is marked by more than color (NFR-5).
- With a stored id this build doesn't have, the row shows the default and
  nothing else. A line saying another phone chose a picture this version
  lacks can come with sync.
- Changes show everywhere at once, because every reader watches the table.

**The legend.** Its rules don't change, and it needed none: `MapLegend` is
built from one property's features, and the card shows that property's map.

- It draws each row through the same `pictureFor`, so it can't disagree
  with the map.
- It matters more than before. A picture no longer means the same thing on
  every property, so the label beside it is what tells a consultant with
  several clients' tracts (USR-5) what it is. Every place that shows a
  symbol already shows its label, or opens the feature sheet that does;
  keep that true.
- No view mixes two properties' choices. A scene is built for one property
  with its choices, and MAP-14's overview shows only property markers,
  whose picture is fixed. If the overview later shows features, each
  property's scene carries its own pictures and nothing else changes.
- Two symbols on one property may be given the same picture, as two
  defaults may already share one (4.4). The legend then shows two rows with
  one picture and two labels. That is allowed; advice about it is left out
  (section 8).

**Credits.** Every picture in the build is distributed, chosen or not, so
the credit is complete from the story that adds the library (S04-6), not
from S04-9 or S04-8.

- A pure function, `symbolCredits()` in `core/domain/map/`, builds one line
  per set that has authors, from the pictures' own fields: "Map icons by
  Delapouite, Lorc, Caro Asercion, Sbed and Skoll, game-icons.net, CC BY
  3.0" and "Map icons by Pictogrammers, Material Design Icons, Apache 2.0".
  Authors go by how many pictures they have, then by name, joined as the
  analyst's S04-6 AC9 has it.
- Each line has two links, the set's home and the license's text
  (`https://creativecommons.org/licenses/by/3.0/`,
  `https://www.apache.org/licenses/LICENSE-2.0`), held in a small
  hand-written table by set. About's "Data sources" shows them as its
  other rows do, with no loading or failed state.
- A unit test fails unless every set, author and license in the library is
  in a line and every such set has both links. So a picture added later
  can't ship uncredited.
- *The Apache 2.0 notice* (OWNER QUESTION 3, section 6). There is no
  `NOTICE` file to reproduce. Apache 2.0 asks that recipients get a copy of
  the license, and a link works only with signal. Recommended: register the
  license's text for "Material Design Icons" with Flutter's
  `LicenseRegistry` (a bundled text file of about 11 KB, read only when the
  page opens), and add a "Licenses" row to About that opens Flutter's
  own licenses page (`showLicensePage`, which `material_ui` has). The app
  has no such page today. That page also lists the licenses of the packages
  the app is built from. No requirement asks for that yet; those licenses
  ask that their notices travel with the app, so a public release will
  want it.

**Backup and restore.** The rows are in the database file, so a backup
carries them and a restore brings them back; `backup_service.dart` names no
table. `backupFormat` stays 1. v0.3.1's backups are schema v4, which v0.3.0
already refuses.

**The write path** (D5, S03-21). `MapSymbolChoiceRepository` extends
`StampedRepository` and writes through `RowWriter`: the first choice
inserts the row with its derived id, later ones update `picture`, and a
write of the value already stored stamps nothing. `created_by` and
`updated_by` are the stamp's actor, as on every row (D4). The registry test
fails until the table and its columns are listed.

**Who may change it, once roles exist** (USR-4, Next). Nothing stored
depends on the answer: the role check attaches at the one write path (D5),
and the screen hides its picker for those who may not. Recommended when
USR-4 is designed: the Owner and Editors, since an Editor may "edit map
pins" and this changes how the map looks without changing or losing any
record; Viewers see the choices and can't change them. A wrong picture is
put right with one tap by anyone who may.

## 5. Architecture decisions to record

Added to `docs/design/decisions.md` after D21. D26 and D27 were added for
O31, and D26 partly replaces D24 (decisions.md keeps D24's text and marks
the part replaced, as its own rule asks).

| # | Decision | Consequences |
| --- | --- | --- |
| D22 | A property's map point is worked out by one function and never stored as such: the boundary's inner point, else the placed point (`map_point`), else the address's point (`address_point`), else none. The address's point is stored with the address, in its merge group, and changes only with the address or by "Remove". No source is stored. The phone's position is only a way to place a point. (A1, O25) | The label is always right, a merge can't part a point from its address, and a placed point is never replaced. |
| D23 | An online lookup sits behind an interface in `core/platform`, never throws, completes within a timeout, and is used only where the platform call doesn't block (Android's Geocoder: Android 13 and later). It is asked after a pause, never per keystroke and never by opening a form. It writes nothing: a result fills a form only when the user picks it. Reading a result is a pure domain function. (A2, O24) | Lookups never block a save, a failure is silent, and the service can change without touching forms. |
| D24 | Which picture a feature shows is a pure `MapSymbol`, chosen by one domain function from its type and activity. Each renderer maps a symbol to a picture in one place. A picture from outside Material is path text in a pure constant with its credit. This replaces map.md 3.4's "the scene names each point by its type" with "by its symbol"; D21 itself stands. (A4, O28) *Partly replaced by D26 (2026-12-03, before anything was built on it): its sentences "Each renderer maps a symbol to a picture in one place" and "A picture from outside Material is path text in a pure constant with its credit" give way to D26's pictures, chosen by one pure function and carried in the scene. The rest stands.* | Screens, legend and report can't disagree, and a new picture is one line and one credit. |
| D25 | There is one current property for the whole app. Every picker sets it through `selectCurrentProperty`, and no screen keeps a property choice of its own. A change of property ends any tool in progress. The overview of all properties is a view of the Map tab reached from its picker. (A6, USR-2, MAP-14) | Screens can't show different properties, and MAP-14 adds no second way to choose one. |
| D26 | Which picture a symbol shows on a property is one pure function of the symbol, the property's choices and the app's picture library: the chosen picture when this build has it, else the symbol's default. The scene carries each point's picture; renderers draw pictures and never choose them. The library is pure constants generated from the checked data file, each picture with its set, author and license, and About's credits are built from it. A picture's id (`<set>:<name>`) and a symbol's name are permanent (D6): an id is never given to another picture, and one this build doesn't have reads as the default and is never rewritten (D16, D17). The property marker is not a symbol and has one fixed picture. (O31, O28) | A property's map looks the same on the screen, in the legend and in the report; a new picture or type needs no migration; no picture ships uncredited. |
| D27 | A property's icon choices are rows of the shared table `map_symbol_choices` (schema v4): one per property and symbol, with a UUID v5 id from the two (D1), `property_id` and `symbol` set once, and one field that changes, `picture`, where null means the app's default. "Reset to default" writes null and never deletes the row, and the default itself is never stored. A later setting that a property's members share, and that has independent parts, takes the same shape. (O31) | Two phones' changes to different symbols both survive, changes to one symbol merge as one field with the later winning (SYN-4), and a later change of defaults reaches every property that hadn't chosen. |

## 6. For the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | *Answered: yes (O29).* **Approve `geocoding_android` as a direct dependency?** It is the Android half of the `geocoding` package you approved (O24): the same publisher and repository, and already installed with it. Named directly, the app can use Android's Geocoder as it is. | Yes. One request then gives the address and its point together, errors are reported instead of waiting out a timeout, and the property's search can be limited to Texas. Without it the lookup still works, more slowly and less exactly (4.1). The developer builds whichever is approved when S04-1 starts. |
| 2 | *Answered: the phone is on 13 or later; accepted (O30).* **Address suggestions only on Android 13 and later. Which Android version is your phone on?** On Android 12 and earlier the package would freeze the app while it waits for the network (A2). | Accept it for v0.3.1 if your phone is on 13 or later. On an older phone the address is typed by hand, as now. If yours is older, tell us: the choices are a "Look up" button that may pause the form briefly, or a little Android code of our own, which the cloud machine can't build or test. |
| 3 | *Answered: the Licenses row (O32).* **How should the app carry Material Design Icons' Apache 2.0 license?** O31 asks for its notice. That project has no notice file of its own, so the notice is the credit line and the license. The license says whoever receives the icons gets a copy of it. This is my reading of the license, not legal advice. | Add a "Licenses" row to About that opens Flutter's built-in licenses page, with an entry for Material Design Icons holding the license's text (about 11 KB in the app). It works with no signal, and it also lists the licenses of the packages the app is built from, which a public release will want although no requirement asks for it yet. The smaller choice is the credit line with a link to apache.org, which needs signal to read. The credit lines with their links are built either way; the developer builds the "Licenses" row too unless you say otherwise (4.6). |
| 4 | *Answered: the Owner and Editors (O33).* **For later (USR-4): who may change a property's icons once people have roles?** | The Owner and Editors. An Editor may already edit map pins, and a change of icon loses nothing and is undone with one tap. Viewers see the choices and can't change them. Nothing stored now depends on the answer (4.6). |

Things to know, with no decision needed unless you disagree:

- **Choosing a symbol's default picture is the same as "Reset to default".**
  A property that hasn't changed a symbol follows the app: if a later
  release changes a default, that property's map changes with it. A changed
  symbol stays as chosen.
- **The property's own marker (the house) can't be changed.** The view of
  all properties shows several markers at once, so it has to be the same
  for every property.
- **About credits all five game-icons.net authors and Material Design
  Icons from the first build that holds the library,** whichever pictures a
  property uses, because every picture is in the app.
- **Until sync exists, icon choices live on the phone that made them.** A
  backup carries them to another phone.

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

For O31 (4.6), added after the analyst wrote S04-1 to S04-8 from this
section: S04-9 is new, S04-2 gains a table, S04-6 is built on the library
and S04-8 loses its pictures. Each change is marked "O31" below. S04-9 comes
after S04-2 and S04-6, and v0.3.1 ships with it; S04-8 may still slip.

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

Traces to O25, D22, D9, O15, PLN-1; and, for O31, D27, D1, D8, D14, D17.

**O31: the story also creates `map_symbol_choices`** (4.6), so schema v4 is
built whole in one story and no build ever has half of it. Suggested title:
"Schema v4: the address's point, the icon choices' table, and the map
point's new order". The repository and the screens are S04-9's. Add to the
criteria below:

- To criterion 1: `map_symbol_choices` in a fresh database and an upgraded
  one, with the common columns, `property_id` (a foreign key to
  `properties`), `symbol` (text, required), `picture` (text, nullable), the
  two CHECKs of 4.6 and the index `map_symbol_choices_property`. `[unit]`
- To criterion 2: the upgrade creates no row in it. `[unit]`
- To criterion 3: the registry lists it as shared, with
  `OwnPropertyColumn()`, `property_id` and `symbol` set once, `picture`
  shared, no merge group, no history, and a `RowRule` naming its derived
  id. `[unit]`
- New: `mapSymbolChoiceId(propertyId, symbol)` is
  `derivedId(['map_symbol_choices', propertyId, symbol])`, pinned by one
  written-out example value (the id is a wire format, D1), and differs from
  `practiceCompletionId` for the same parts. `[unit]`
- New: the database refuses an empty `symbol` and an empty `picture`,
  accepts a null `picture`, and accepts a symbol name and a picture id that
  no build knows (D17: no list CHECK). `[unit]`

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
3. A property with only an address's or a placed point opens centered on it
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
   placing at the center. `[widget]`
4. When the current property changes by any route (this picker, Home's
   sheet, a notification's route), a move in progress, the crosshair and the
   selection end, and nothing is saved to the old property's feature. Start
   "Move", switch property from Home, come back: the Map tab shows the new
   property with no tool running. `[widget]`
5. "Add property" in the sheet still opens the form. With one property the
   sheet shows it and "Add property". `[widget]`

### S04-6 Symbols: a picture per type and per activity

Traces to O28, O31, MAP-13, D24, D26, D21. Builds 4.4's path mechanism and
4.6's library and rule, with every property at its defaults. After S04-4.

**O31: rewritten.** The pictures are the generated library, not twelve
constants; `symbolPicture(MapSymbol)` and `core/map/symbol_paths.dart` are
not built; `MapSymbolIcon` takes a picture; `MapSymbol` has no `property`;
the credit is complete from this story. Criteria 1, 5, 6 and 8 keep what the
analyst's S04-6 AC1, AC4, AC5 and AC6 say, with the changes shown.

Criteria must pin:

1. `featureSymbol`: each specific type gives its own symbol whatever the
   activity; each "Other" type gives the activity's symbol, or `noActivity`.
   `MapSymbol` has one value per specific type, one per activity and
   `noActivity`, and no `property`. Each value's name is its type's or its
   activity's stored name, and no two are the same (D6). `[unit]`
2. The library constants hold exactly what `map-symbol-library.json` holds:
   115 pictures (id, label, set, and a glyph name or box, paths, author and
   license) and each symbol's default and suggestions, default first. Every
   `MapSymbol` has a default and at least that one suggestion, and every id
   they name is a picture. The generator is committed, and running it
   changes nothing. `[unit]`
3. The 115 ids shipped in v0.3.1 are listed in a test that fails if one is
   missing from the library; every id matches
   `(material|game-icons|mdi):[a-z0-9_-]+`. `[unit]`
4. Every path string holds only path commands and numbers; the box is 512
   for game-icons.net and 24 for Material Design Icons; author and license
   are set. Every glyph picture's name, and the property marker's, is in
   `materialGlyphs`. `[unit]`
5. `SymbolChoices.pictureFor`: with no choices, each symbol gives O28's
   picture (the table in the analyst's notes); a stored id the library has
   gives that picture; a stored id it doesn't have, and a choice stored for
   another symbol, give the default; a stored name that is no symbol is
   kept and ignored; it never throws. `[unit]`
6. `buildMapScene(…, choices)`: each `ScenePoint` carries `symbol` and
   `picture`; a choice for Feeder changes the feeder points' picture and no
   other point's; the scene still has no Flutter type. `[unit]`
7. The map's discs, `FeatureBadge`, the filter chips, the legend and the
   form's Type list draw through `MapSymbolIcon(picture)`. An "Other point"
   with Predator control shows the boar on the red disc in all of them; and
   each, given choices by hand, shows the chosen picture. The property
   marker and its legend row draw `propertyMarkerPicture`. `[widget]`
8. The legend's activity rows are discs with the activity's icon; "Other
   point" has no row of its own; "No activity" is the gray disc with the
   pin. The icon color keeps 4.5:1 on every activity color (S03-8 AC5's
   test still passes). `[unit]` `[widget]`
9. `MapSymbolIcon` paints each of the 93 path pictures at 24 and 32 dp in
   the color asked, inside the icon's box and nothing outside it, without
   throwing; a glyph picture draws as `Icon` does. The scale is per set:
   game-icons.net starts at 0.85 and Material Design Icons at 1.0.
   `[widget]`
10. `symbolCredits()` gives "Map icons by Delapouite, Lorc, Caro Asercion,
    Sbed and Skoll, game-icons.net, CC BY 3.0" and "Map icons by
    Pictogrammers, Material Design Icons, Apache 2.0", each with its set's
    link and its license's link. A test fails unless every set, author and
    license in the library is in a line. About's "Data sources" shows both
    lines with their links. `[unit]` `[widget]`
11. *Question 3, answered by O32.* About has a
    "Licenses" row that opens Flutter's licenses page, and that page has an
    entry "Material Design Icons" holding the Apache 2.0 text. `[widget]`
12. `path_parsing` is added with `flutter pub add` and recorded in
    CLAUDE.md's table as a flutter.dev package. `[manual]`
13. On the phone, each default picture is recognizable at the map's disc
    size in both themes, and the pictures of both path sets sit like the
    Material ones. `[manual]`

Notes: screens hand in `SymbolChoices.none` in this story; S04-9 replaces
each one. The symbols `trap` and `erosionStructure` are in the library file
already and join `MapSymbol` with their types in S04-8, so criterion 2 asks
that every `MapSymbol` is in the library, not the reverse. The analyst's
"Texts and labels" row for the credit becomes criterion 10's two lines,
from this story on.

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

### S04-8 Trap and Erosion structure

Traces to O28, MAP-2, D17, D6. After S04-6. May slip to the rest of Sprint 4.

Criteria must pin:

1. `MapFeatureType` has 19 types: `trap` and `erosionStructure` as in 4.4's
   table, before `otherPoint`. The tests that count 17 change. `[unit]`
2. A feature stored as `trap` reads as "Other point" under a build without
   the type, and its stored name is kept when another field is saved (the
   existing D16 test, with this name). `[unit]`
3. *O31: changed.* `MapSymbol` gains `trap` and `erosionStructure`, which
   `featureSymbol` gives for the two types. Their defaults, the box trap
   and the dam, are in S04-6's library already, so this story adds no
   picture and doesn't change About's credit. With S04-9 built, the "Map
   icons" list shows both. `[unit]`
4. Choosing "Trap" presets Predator control and names it "Trap 1";
   "Erosion structure" presets Erosion control. The filter sheet and the
   legend list both. `[widget]`
5. On the phone, the trap and the dam are recognizable at the map's disc
   size. `[manual]`

### S04-9 A property's own map icons

*O31: new.* Traces to O31, MAP-13, D26, D27, D5, D16, D17, USR-6, NFR-5.
After S04-2 (the table) and S04-6 (the library and the rule). Design 4.6.

Suggested story: as a landowner, I want to choose the picture each kind of
feature and each activity shows on my property's map, so that the map reads
the way I think of my place, and everyone I share the property with sees
the same.

Criteria must pin:

1. `MapSymbolChoiceRepository.setPicture(propertyId, symbol, pictureId)`:
   the first choice inserts one row with the id `mapSymbolChoiceId` gives,
   the property, the symbol's name and the picture's id, stamped with the
   actor; a second choice changes only `picture` and the row's `updated_*`;
   the value already stored stamps nothing; null sets `picture` to null and
   keeps the row live; the symbol's default id is stored as null; a reset
   with no row writes nothing. `[unit]`
2. Strict writing: an id the library doesn't have throws an
   `ArgumentError`, and a missing or deleted property throws as
   `PropertyRepository` does, each writing nothing. Every write goes
   through `RowWriter` (the write-path scan passes). `[unit]`
3. Tolerant reading, `watchChoices(propertyId)`: a null `picture` and a
   soft-deleted row give no choice; an id and a symbol name this build
   doesn't have come back as stored, and stay exactly as stored after
   another symbol is changed; with two live rows for one symbol, the one
   changed last counts, then the higher id; another property's rows never
   appear; it emits again on a change. `[unit]`
4. Two phones: two databases that change the same symbol of one property
   make the same row id, and that change different symbols make different
   rows. (The merge itself is sync's.) `[unit]`
5. Every place that draws a symbol follows the property's choices: with
   Feeder set to the barrel, the map's discs, the legend, the filter chip,
   the form's Type list, the feature sheet's badge and the log's location
   picker show the barrel for that property, and another property still
   shows the default. No file under `lib/features/` passes
   `SymbolChoices.none` (a scan, like `layers_test.dart`). `[widget]`
   `[unit]`
6. The "Map icons" screen lists the symbols of the types this build has,
   grouped Points, Lines, Areas and Activities with "No activity", each as
   the map draws it, with its label and whether it is changed. It opens
   from the legend's "Change icons" and from Property details' "Map icons"
   row, which says how many are changed. Neither feature imports the other
   (D10). `[widget]`
7. The picker: "Suggested" with the default first and marked "Default";
   "All icons" with the rest of the library by label, none shown twice; the
   current picture marked by more than color; tapping a picture saves it
   and returns to the list; "Reset to default" is enabled only for a
   changed symbol; tapping the default resets. Tiles are at least 48 dp and
   carry the picture's label for screen readers. `[widget]`
8. A stored id this build doesn't have: the row shows the default, is not
   marked changed and "Reset to default" is off; the stored text stays
   until the user picks a picture. `[widget]` `[unit]`
9. A backup made with choices restores them; a v0.3.0 backup restores with
   none, and every symbol shows its default. `[unit]`
10. On the phone, changing Feeder to another picture shows on the map, the
    legend, the filters and the feature form at once, in both themes, and
    "Reset to default" puts it back. `[manual]`

Texts for the analyst to settle: the screen's title and Property details'
row ("Map icons"), the legend's button ("Change icons"), the picker's
headings ("Suggested", "All icons"), the default's mark ("Default"), a
changed row's mark ("Changed"), the button ("Reset to default") and the
row's summary ("App defaults", "3 changed").

### Also for the analyst

- Questions 1 and 2 of section 6 are answered (O29, O30); record them as
  answered in the sprint file.
- Requirements, at the next re-export: PLN-1 (the address's point), MAP-2
  (two types), MAP-13 (an "Other" feature shows its activity's icon), MAP-14
  (the overview is reached from the Map tab's picker), NFR-2 and NFR-7
  (address suggestions).
- *O31.* Build order: S04-9 after S04-2 and S04-6. v0.3.1 ships when S04-1
  to S04-7 and S04-9 are `Done`, with S04-8 if it is `Done` by then.
- *O31.* S04-6's notes and criteria should name `map-symbol-library.json`
  wherever they name `map-symbol-paths.json`, which O31 supersedes (the
  main session deleted it on 2026-12-03).
- *O31.* Q172 stands, with the marker's picture held as
  `propertyMarkerPicture` instead of `MapSymbol.property`. Q173 stands: the
  chips and the Type list ask the property's choices.
- *O31.* Questions 3 and 4 of section 6 are open; record them in the sprint
  file, with question 3's assumption (build the "Licenses" row).
- *O31.* Requirements, at the next re-export: MAP-13 (a property's members
  can change the picture of each type and each activity; the legend shows
  the property's own pictures), the data model's list (a map icon choice:
  property, symbol, picture) and the roles table when USR-4 is designed
  (question 4).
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
- For the icon choices (4.6): advice when two symbols of a property show
  the same picture; "Reset all icons"; a search box in the picker; copying
  one property's choices to another; a line saying another phone chose a
  picture this version lacks (with sync); icon packs added without a
  release. None needs a schema change.

Not recommended:

- **A stored source for the map point.** See 4.2.
- **A CHECK tying `address_point` to the address columns.** The repository
  already refuses a point with no address, and a reader that meets one can
  still use it.
- **A point for owners' mailing addresses.** Nothing would use it.
- **Placing the property from a town or ZIP match.** See section 6.
- **`flutter_svg` or an icon font file for the path pictures.** Path text
  and `path_parsing` do it in about 40 lines, and the report reads the same
  text.
- **One JSON column for a property's icon choices, or a deleted row for
  "Reset to default".** Either loses a change when two phones sync (4.6).
- **Storing the default's id as a choice.** A later change of defaults
  would then skip that property for no reason the user chose.
- **Reading the icon library from an asset at start.** Every place that
  draws an icon would gain a loading and a failed state (4.6).
- **A CHECK listing the picture ids or the symbols.** Both lists grow
  (D17), and an older app must be able to hold a newer one's rows.
- **Going to the phone's position automatically when the map has nothing to
  show.** It would run GPS and ask for the permission with no request from
  the user (NFR-8).
- **Looking the stored address up in the background to fill in a missing
  point.** It would send addresses to Google without the user typing
  anything (D23).
