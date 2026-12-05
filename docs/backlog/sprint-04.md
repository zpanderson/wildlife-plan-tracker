# Sprint 04 backlog

Started by the analyst on 2026-11-30 from the owner's decision O17
(`docs/design/decisions.md`). Sprint 4 builds on Sprint 3 (`sprint-03.md`).

**Planned.** Updated on 2026-12-04: v0.3.1's stories, S04-1 to S04-11 (with
D04-3 and D04-5), are in the next section ("v0.3.1: map and address fixes").
The owner asked for these fixes after trying v0.3.0. v0.3.1 is built, and
its release runs from `main` (O27). **The rest of Sprint 4 is now being
planned** in "v0.4.0: the rest of Sprint 4", after v0.3.1's section. It
covers MAP-14's overview (S04-12 to S04-18, from the architect's
`docs/design/map-overview.md`), the items carried over from Sprint 3, and
the items v0.3.1 left for the rest of Sprint 4 (S04-19 to S04-35). The owner
is away while it is planned, so its open questions (Q176 to Q181) each carry
an assumption marked "(owner away; assumption in use)". The Drive sharing
spike and the architect's sync design pass are not part of Sprint 4 (see
"Planned so far"). Sprint 4 ends with v0.4.0.

## v0.3.1: map and address fixes

Written by the analyst on 2026-12-03 from the architect's map and address
design (`docs/design/map-and-address.md`; its section 7 proposes these
stories and the points their criteria pin, as updated for O28's second
pass and for O31), the owner's decisions O24 to O33 and the architecture
decisions D22 to D27 (`docs/design/decisions.md`; D26 partly replaces D24),
and the checked picture library in `docs/design/map-symbol-library.json`
(115 pictures with their sets, authors and licenses, and each symbol's
default and suggestions). The library supersedes
`docs/design/map-symbol-paths.json` (O31), which no story reads. The
design's section numbers are quoted as "design 4.1" and so on.

Updated later on 2026-12-03 for O31 to O33 (design 4.6 and section 7's
changes marked "O31"): S04-2 also creates the icon choices' table, S04-6 is
rewritten on the library and builds the credits and the "Licenses" row,
S04-8 only adds its two types and their symbols, and S04-9 is new. S04-1 and
S04-7 are unchanged.

Updated again on 2026-12-03 for O34 (American English spelling): S04-10
is new. It runs last in v0.3.1, alone, and Q174 is answered.

Updated again on 2026-12-03 by the analyst's triage of QA's observations
from rounds 1 to 6 ("Observations triaged before release", below): D04-3
(S04-7's Activity field) and S04-11 (the empty map card) are fixed in
v0.3.1 before S04-10; S04-3 gains AC10 and AC11 and a limit in AC1; the
deferred items join the out of scope table.

Updated again on 2026-12-03 by the analyst's triage of QA round 8's
observations on S04-3 (rows marked "(round 8)" in "Observations triaged
before release"): D04-5 (the first suggestion behind the keyboard) is
fixed in v0.3.1, after S04-10; two items join the out of scope table.

### Goal

Typing a property's or an owner's address offers matching addresses from
the phone's own lookup, and picking one puts a property with no boundary
and no placed point on the map. The Map tab opens where the property is and
has a property picker; the map's icons look like the things and their
activities, and each property can change any of them, the same for everyone
on it; and the feature form offers the plan's activities first.
Everything still works with no signal: the address lookup is the app's one
new online call, a failed lookup is silent, and it never delays Save.

### Build order

| Story | After | Why |
| --- | --- | --- |
| S04-1 Address lookup: rules, adapter, check on a phone | — | The riskiest: it depends on what Android's Geocoder returns, which only the owner's phone shows. Its AC9 is the gate before S04-3. |
| S04-2 Schema v4: the address's point and the icon choices' table | — | Sprint 4's one schema change (D9), built whole in one story so no build has half of it. |
| S04-3 Address suggestions in the property form | S04-1's AC9 check, S04-2, S04-11 | Built only once the owner's check says the results are worth showing. Its AC10 adds the empty map card's address sentence back to the card S04-11 leaves. |
| S04-4 The map finds the property | S04-2 | Reads the address's point. Does carried-over item 16. |
| S04-5 The property picker on the Map tab | S04-4 | The camera moves by S04-4's rule. |
| S04-6 Symbols: the picture library, the rule and the credits | S04-4 | Draws S04-4's property marker with the fixed `propertyMarkerPicture`. Every screen gets every symbol's default (`SymbolChoices.none`). |
| S04-7 The feature form's activity list | — | Independent. Its discs come from S04-6 when that is built first; otherwise the form keeps today's swatch until S04-6. |
| S04-9 A property's own map icons | S04-2, S04-6 | Needs S04-2's table and S04-6's library and rule; replaces every `SymbolChoices.none` in the screens. |
| S04-8 Trap and Erosion structure | S04-6 | Last, so it can slip to the rest of Sprint 4 without holding v0.3.1. Before or after S04-9: either order works. |
| D04-3 The Activity field's height (S04-7) | S04-7 | From the triage before release. Touches only the feature form (`feature_form_screen.dart`). |
| S04-11 The empty map card with no signal | S04-4 | From the triage before release. Touches only the Map tab's card; before S04-3, which brings a shorter address sentence back. D04-3 and S04-11 touch different files and can be one batch. |
| S04-10 American English spelling | Every other v0.3.1 story and fix merged: S04-1 to S04-9 (S04-3 unless the owner decides it isn't built), D04-3 and S04-11 | Last of v0.3.1's stories, and alone, with no story in parallel: it renames spellings in about 150 files the other stories touch, so it runs once they are merged and no merge conflicts arise. A story built after it starts from its commit. |
| D04-5 The first suggestion behind the keyboard (S04-3) | S04-10 | From the triage of QA round 8 (below). Starts from S04-10's commit, so S04-10's guard (AC5) holds it to American spelling. Touches the suggestions' place and the form's scrolling: `address_suggestions.dart`, `property_form_screen.dart`, `owner_cards.dart` and their tests. The last fix in v0.3.1. |

While the owner's check (S04-1 AC9) is pending, the developer goes on with
S04-2, S04-4 to S04-7 and S04-9, then D04-3 and S04-11; S04-3 waits. v0.3.1
ships when S04-1 to S04-7, S04-9, S04-11 and S04-10 are `Done`, D04-3
is fixed and D04-5 is `Done` (after S04-10), with S04-8 if it is `Done` by then (O31
ships in v0.3.1); S04-8 may slip. If the check finds the results aren't good enough, the owner
decides whether S04-3 is built (design 6, "Things to know").

### Texts and labels

New texts used by more than one criterion. The stories quote them exactly.

| Where | Text |
| --- | --- |
| Property details' map point source, for the address's point (S04-2) | "From the address (approximate)" |
| Under an address that offers suggestions, while lookup is available (S04-3) | "With signal, the address you type is sent to Google to suggest matches." |
| The suggestions' heading (S04-3) | "Suggested addresses, from Google" |
| The suggestions' close button's tooltip (S04-3) | "Hide suggestions" |
| About, "Important", a new last paragraph (S04-3) | "When you type an address with signal, it is sent to Google through this phone's address lookup, to suggest matching addresses. Nothing else is sent." |
| The empty map card's new button (S04-4) | "Place on map" |
| The empty map card's address sentence, only while lookup is available and the map shows no offline banner (S04-3 AC10; S04-11 removes S04-4's longer sentence) | "Or type its address in Edit property and pick a suggestion." |
| The legend's row for the property marker (S04-4) | "Property location" |
| The feature form's button (S04-7) | "Show all activities" |
| An activity outside this year's plan in the feature form (S04-7) | "Supplemental food (not in this year's plan)" |
| About, "Data sources", the game-icons.net credit (S04-6; built by `symbolCredits()` from the library, so S04-8 doesn't change it) | "Map icons by Delapouite, Lorc, Caro Asercion, Sbed and Skoll, game-icons.net, CC BY 3.0" |
| About, "Data sources", the Material Design Icons credit (S04-6) | "Map icons by Pictogrammers, Material Design Icons, Apache 2.0" |
| About's row that opens Flutter's licenses page (S04-6, O32; spelling O34, S04-10) | "Licenses" |
| The licenses page's entry for the icons' Apache 2.0 text (S04-6, O32) | "Material Design Icons" |
| The legend card's button beside "Close legend" (S04-9) | "Change icons" |
| The icons screen's title, and Property details' row that opens it (S04-9) | "Map icons" |
| Property details' "Map icons" row, its summary (S04-9) | "App defaults" with nothing changed; otherwise "1 changed", "3 changed" |
| The icons screen's group headings (S04-9; the filter sheet's own words) | "Points", "Lines", "Areas", "Activities" |
| A changed symbol's mark in the icons screen's list (S04-9) | "Changed" |
| The picker's title, for a symbol (S04-9) | "Icon for Feeder" (the symbol's label: the type's or activity's, or "No activity") |
| The picker's headings (S04-9) | "Suggested", "All icons" |
| The default picture's mark in the picker (S04-9) | "Default" |
| The picker's button (S04-9) | "Reset to default" |
| A choice that couldn't be saved (S04-9) | "The icon couldn't be saved. Try again." |

### S04-1 Address lookup: the rules, the adapter and the check on a phone

Status: Done (AC8 passed at the v0.3.1 release run; AC9's remaining lookups need the owner's phone)
Traces: O24 (address lookup while typing, through Android's Geocoder and the `geocoding` package), O29 (`geocoding_android` named directly), O30 (lookups only on Android 13 and later), D23 (an online lookup behind an interface: silent, timed out, never per keystroke, writes nothing), D10; NFR-2 and NFR-7 (the one new online call; worded at the next re-export), NFR-15 (a lookup never blocks); PLN-1 (S03-29's physical address and owners' mailing addresses); design 4.1, finding A2

Plumbing story, ending with a check on the owner's phone. It builds the
pure rules that turn what the phone's lookup returns into suggestions, the
platform adapter over Android's Geocoder, and a fake for tests. No screen
uses them yet: S04-3 adds suggestions to the forms once AC9 shows the
Geocoder's results for the owner's own addresses are worth showing.

**Acceptance criteria**

1. Given `lookupQuery(street:, city:, state:, zip:)`, then it is null when
   the street, trimmed with inner spaces collapsed, has fewer than 6
   user-perceived characters (`minLookupLength`) or fewer than two words;
   otherwise it is the parts that aren't blank, joined as `Address.oneLine`
   joins them: "1234 County Road 102, Llano, TX 78643". A table of cases
   includes "12 Elm" (a query), "CR 10" (5 characters: null),
   "CountyRoad102" (one word: null), a blank city and ZIP ("1234 County
   Road 102, TX"), a blank State, and inner spaces collapsed. [unit]
2. Given `suggestionsFrom(places, typed:, keepPoints:)` with `LookupPlace`s
   and the address as typed, then each row of design 4.1's "Reading the
   results" table holds, with a case each:
   - a place whose country code isn't `US`, or has none, is dropped;
   - street: a number and a street name give both ("1234 County Road
     102"); a street name with no number keeps the number the user typed
     at the start of the street ("1234 county rd 102 llano" with "County
     Road 102" gives "1234 County Road 102"); with no typed number, the
     name alone; with no street name, the street as typed;
   - city: the place's locality, else as typed; a place with a county and
     no locality never puts the county in City;
   - state: "TX", "Texas" and "TEXAS" each give TX; a state it doesn't know
     ("Tejas") leaves the typed one;
   - ZIP: a postal code that fails `zipError` ("7864") leaves the typed
     one; "78643-1234" is kept;
   - point: set only when the place has a street name and a latitude from
     -90 to 90 and a longitude from -180 to 180 (finite numbers); a
     town-only place keeps the typed street and has no point; a missing
     latitude or longitude gives no point; with `keepPoints: false` (an
     owner's mailing address) no suggestion has a point;
   - dropped: a suggestion whose address equals the typed one (both cleaned
     by `cleanAddress`, ignoring case) unless it adds a point; a repeat of
     an earlier suggestion's address (ignoring case); one whose street is
     over 200 or city over 100 characters;
   - at most 3 (`maxSuggestions`), in the lookup's order;
   - every suggestion's address is `cleanAddress`'s output and passes
     `streetError`, `cityError`, `stateError` and `zipError`; so a
     suggestion whose State or ZIP would still fail (typed so, with nothing
     from the place to replace it) is dropped (worded by the triage before
     release, QA round 1's flag 3; the code already does this).
   [unit]
3. Given `usStateCode(text)`, then every code in `usStateCodes` in any case
   gives itself in capitals; the name of each of the 50 states, the
   District of Columbia and the five territories, in any case and with
   spaces trimmed, gives its code ("new mexico" gives NM); anything else
   gives null. [unit]
4. Given `core/platform/address_lookup.dart`, then it holds the
   `AddressLookup` interface (`isAvailable()`, `find(query, {within})`),
   `AddressLookupFound` and `AddressLookupUnavailable`,
   `GeocoderAddressLookup` and `addressLookupProvider`; `LookupPlace`,
   `lookupQuery`, `suggestionsFrom`, `usStateCode` and the constants are in
   `core/domain/address_lookup.dart`. The layers test still passes, the
   pure-domain test covers the new domain file, and a test pins that
   `package:geocoding` and `package:geocoding_android` are imported nowhere
   else in `lib/`. [unit]
5. Given the real `GeocoderAddressLookup` in `flutter test`, with no plugin
   behind it, then `isAvailable()` is false and `find` returns
   `AddressLookupUnavailable` within 2 seconds, and neither throws. [unit]
6. Given `FakeAddressLookup` in `test/support/`, then it returns canned
   results per query, records each query and its `within` box, can be
   unavailable, and can hold a result until the test releases it (for
   S04-3's slow and out-of-order cases). `test_app.dart`'s default overrides
   make the lookup unavailable, so no existing test reaches the plugin, and
   every existing test still passes unchanged. [unit]
7. Given `android/app/src/main/AndroidManifest.xml`, then it gains no
   permission and no `<queries>` entry for the lookup, pinned by a test like
   `android_location_setup_test.dart`, and minSdk stays 24. (The plugin's
   own manifest is empty, design 4.1; CI's build in AC8 merges it.) [unit]
8. Given a push of the branch, then CI analyzes, tests and builds the debug
   APK with the plugin, and the release build job builds the release APK
   (CI's run is linked in the handoff). [manual, CI]
9. Given the owner's phone and the "WPT debug" APK from this branch's CI run
   (Q171), then the developer's check screen records, and the handoff
   copies:
   - the phone's Android version, and `isAvailable()`;
   - for the property's address, a mailing address in town, a county-road
     address and a PO box (each typed by the owner): the query, how long
     `find` took, and each place's parts and point as received;
   - the same in airplane mode: no result shown, no freeze, no error;
   - whether the state comes back as "TX", "Texas" or something else.
   If the state comes back in a form `usStateCode` doesn't know, or rural
   addresses return nothing useful, the developer stops and the main
   session tells the owner before S04-3 starts. [manual, Needs device]

**Notes for the developer**

- Packages: `flutter pub add geocoding geocoding_android` (O24, O29;
  baseflow.com). Record both, with their versions, in CLAUDE.md's
  "Address lookup (Sprint 4, O24)" row and in the handoff. The design read
  `geocoding` 5.0.1, `geocoding_android` 5.1.0 and
  `geocoding_platform_interface` 5.0.0; take what `pub add` pins.
- The adapter (design 4.1): `isAvailable` is `Build.getSdkVersion() >= 33`
  and `Geocoder.isPresent()`, false on any error. `find` makes one
  `Geocoder().getFromLocationName(query, 5, listener, bounds)` call;
  `onGeocode` completes with the places and `onError` with "unavailable";
  `lookupTimeout` (6 s) covers a callback that never comes; the whole body
  is in one `try`, so anything thrown is "unavailable". Copy each `Address`
  with `getSubThouroughfare`, `getThouroughfare`, `getLocality`,
  `getAdminArea`, `getPostalCode`, `getCountryCode`, and the latitude and
  longitude only when `hasLatitude` and `hasLongitude` say so. The adapter
  holds no rule. The fallback over `Geocoding()` (design 4.1, "If the owner
  doesn't approve") isn't built: O29 approved.
- Constants, named in `core/domain/address_lookup.dart`: `lookupPause`
  (1 s), `lookupTimeout` (6 s), `minLookupLength` (6), `maxSuggestions` (3),
  `lookupResultsAsked` (5) and `texasLookupBounds` (about 25.8 to 36.6
  north, 106.7 to 93.5 west), as a `GeoBounds`. The adapter turns the box
  into a `GeographicBounds`.
- An `AddressSuggestion` is an `Address` (S03-29's class) and an optional
  `GeoPoint`. `keepPoints` is true for the property's physical address and
  false for an owner's mailing address (design 4.2: owners get no point).
  A typed address with no point to add is the one "would change nothing"
  case: a place that matches the typed address exactly but brings a point
  is kept, or a user who typed the address in full could never place the
  property from it.
- The typed number "at the start of the street" is the first word of the
  typed street when it is digits with at most one letter after them
  (`^\d+[A-Za-z]?$`: "1234", "1234B"). An ordinal such as "1st", "2nd" or
  "4th" is part of the street's name, not a house number. (changed for
  D04-1)
- Lookups run only on Android 13 and later (O30, D23); minSdk stays 24.
  Nothing else in the app changes for older phones.
- AC9's check screen: see Q171. Print what the Geocoder returns exactly;
  don't run it through `suggestionsFrom` first, so the owner's check shows
  what the rules must handle.

**Handoff (developer)**

Built on 2026-12-03. AC1 to AC7 have tests; AC8 and AC9 can't run here
(no Android SDK, no phone) and are planned below. No screen uses the
lookup yet: S04-3 does, after AC9.

*What changed*

- **Rules** (`app/lib/core/domain/address_lookup.dart`, pure): the
  constants (`lookupPause` 1 s, `lookupTimeout` 6 s, `minLookupLength` 6,
  `maxSuggestions` 3, `lookupResultsAsked` 5, `texasLookupBounds` 25.8 to
  36.6 N, 106.7 to 93.5 W), `LookupPlace`, `AddressSuggestion` (an
  `Address` and an optional `GeoPoint`), `lookupQuery`, `suggestionsFrom`,
  `usStateNames` and `usStateCode`.
- **Adapter** (`app/lib/core/platform/address_lookup.dart`, the only file
  in `lib/` that imports `package:geocoding_android`; nothing imports
  `package:geocoding` itself): `AddressLookup`, `AddressLookupResult`
  (`AddressLookupFound`, `AddressLookupUnavailable`),
  `GeocoderAddressLookup` and `addressLookupProvider`, as design 4.1 has
  them. Also `androidSdkVersionProvider` (`Build.getSdkVersion()`, null on
  any error), read only by the check screen.
- **Fake** (`app/test/support/address_lookup_fakes.dart`):
  `FakeAddressLookup` with `answer`/`fail` per query, `requests` (query and
  `within`), `available`, `holding` with `release(query)` and `releaseAll()`,
  and `availabilityChecks`. `TestApp` exports it, and its overrides make the
  lookup unavailable (`app.addressLookup`), the Android version unknown
  (`app.androidSdkVersion`) and the debug checks off (`app.debugChecks`).
- **Check screen** (Q171): `app/lib/features/settings/address_lookup_check_screen.dart`,
  route `AppRoutes.addressLookupCheck` (`/debug/address-lookup`), reached
  from a bug icon in About's app bar (tooltip "Address lookup check (debug
  builds only)", 48 dp). The switch is `debugChecksProvider`
  (`app/lib/core/app/debug_checks.dart`), which is `kDebugMode`, a constant:
  the router adds the route and About the button only when it is true, so a
  release build has neither. `buildRouter`'s `debugChecks` defaults to
  false. The button is in the app bar, not in About's list, so About's own
  text stays the release build's: S03-20's About tests pump `AboutScreen`
  in a debug test run without overrides and read the list's text in order.
- Also touched: `app/lib/app.dart` (the route under the switch),
  `app/lib/core/app/app_routes.dart`, `app/lib/features/settings/about_screen.dart`,
  `app/test/support/test_app.dart`, `app/pubspec.yaml`, `app/pubspec.lock`,
  `CLAUDE.md` (the versions in the "Address lookup" row).

*Packages* (owner-approved, O24 and O29; `flutter pub add geocoding
geocoding_android`): **geocoding 5.0.1** and **geocoding_android 5.1.0**,
the versions the design read. Transitive: geocoding_platform_interface
5.0.0 and geocoding_darwin 1.0.3 (the iOS half, unused). Recorded in
CLAUDE.md's stack table.

*Tests* (98 new):

- `app/test/core/domain/address_lookup_test.dart` (56): AC1's table
  (including "12 Elm", "CR 10", "CountyRoad102", a blank city and ZIP, a
  blank State, collapsed spaces, grapheme counting), every row of AC2 with a
  case each, AC3 for every code and all 56 names, and the constants.
- `app/test/core/platform/address_lookup_test.dart` (13): AC4 (the import
  pin over `lib/`, with a check that it fails; where each name lives; the
  domain file passes the domain's checks, which scan `lib/core/domain/`
  recursively and so cover it), AC5 (the real adapter with no plugin:
  `isAvailable()` false and `find` unavailable within 2 s, no throw, with
  and without the box) and AC6 (the fake, and `TestApp`'s defaults).
- `app/test/core/platform/geocoder_address_lookup_test.dart` (11): the
  adapter over a stand-in Geocoder through the plugin's own test hooks
  (`PigeonOverrides`): API 33 and later only (API 32 never reaches the
  Geocoder), no Geocoder, errors while asking, one call asking for 5 places
  with the box passed through, each `Address` copied as received (latitude
  and longitude only when `hasLatitude`/`hasLongitude`), `onError`, a
  throw, a callback that never comes, and a late second answer ignored.
- `app/test/android_address_lookup_setup_test.dart` (5): AC7: both
  packages are direct dependencies; the manifest's permissions are exactly
  v0.3.0's; `<queries>` holds only text processing and the two browser
  intents; the plugin's own manifest is empty; minSdk is 24.
- `app/test/features/settings/address_lookup_check_test.dart` (13): the
  check screen in a debug build, and AC9's "never in a release build": with
  the switch off, About has no button and the route shows "Page not
  found"; `buildRouter()` has no such route by default; the switch is
  `kDebugMode` and only `app.dart` and About name the route.

*Assumptions and choices to check (QA, analyst)*

1. `LookupPlace` has two fields beyond design 4.1's: `county`
   (`getSubAdminArea`) and `addressLine` (`getAddressLine(0)`). No rule
   reads them (a test pins that the county never becomes the City); they
   are there so AC9's check shows what rural and PO box results look like.
   The adapter still holds no rule.
2. `suggestionsFrom` drops a suggestion that would fail any of the form's
   four checks, not only an over-long street or city: a typed State or ZIP
   the form refuses, with nothing from the place to replace it ("Tejas",
   "7864"), drops it, so AC2's last point ("every suggestion passes") always
   holds.
3. `lookupQuery` builds the query through `cleanAddress`, so the State is in
   capitals and a 9-digit ZIP gets its hyphen ("tx" gives "TX").
4. `GeocoderAddressLookup.find` asks `isAvailable()` first (the answer is
   kept for the adapter's life), so the Geocoder is never reached below
   Android 13 or with no plugin. With no plugin, this is what makes AC5
   hold without the plugin's unawaited constructor calls failing a test.
   (Changed by S04-3 AC11: only a check that completed is kept now; one
   that threw or timed out isn't, so the next call asks again.)
5. `usStateCode` also reads "United States Virgin Islands" and "Virgin
   Islands" as VI, and collapses inner spaces.
6. The check screen shows, after each lookup's raw places and clearly
   labeled, what `suggestionsFrom` would suggest from them, to help the
   owner judge whether the results are worth showing. Its "Search within
   Texas (a property's address)" box (on by default) sends
   `texasLookupBounds` and keeps points; off, it is an owner's mailing
   address (no box, no points). "Copy all" (top right) copies everything.
7. Q171: S04-3 removes the check screen or keeps it debug-only, and says
   which.

*AC8 (manual, CI):* the main session pushes `sprint-04` and links the CI
run here: analyze, test, the debug APK ("WPT debug") and the release APK
must build with the plugin merged (its manifest is empty; minSdk 24 is the
plugin's own).

*AC9 (manual, needs the owner's phone): what the owner does*

1. Install "WPT debug" from this branch's CI run. It installs beside the
   release app and has its own data.
2. Open it, then Home's menu (top right), "About". Tap the bug icon at
   the top right of About ("Address lookup check (debug builds only)").
3. At the top, note "Android version" and "isAvailable()". If it says
   `isAvailable(): false` on Android 13 or later, stop and send that.
4. With signal, for each address below type Street address, City, State
   (TX is filled in) and ZIP, set the box, and tap "Look up". A card shows
   the query, how long it took, and each place exactly as received.
   - The property's physical address: box **on**.
   - A mailing address in town: box **off**.
   - A county-road address: box **on**.
   - A PO box: box **off**.
5. Turn on airplane mode and look up the property's address again (box on).
   Expected: "Result: unavailable", the screen doesn't freeze and shows no
   error, and "Took" is at most about 6 seconds.
6. Tap "Copy all" (top right) and paste the text into a message for the
   main session. The developer copies it here: the Android version,
   `isAvailable()`, each query, its time and places, the airplane mode
   result, and whether the state came back as "TX", "Texas" or something
   else (each place's "state (getAdminArea)" line, with "state as a code"
   beside it).

If a state comes back in a form `usStateCode` doesn't know ("state as a
code: (none)"), or the rural addresses return nothing useful, the developer
stops and the main session tells the owner before S04-3 starts.

*AC8 and AC9 results:* **AC8 passed** on 2026-12-04: the v0.3.1 release run
(https://github.com/zpanderson/wildlife-plan-tracker/actions/runs/47240412126,
on `main` at 7b485f6) analyzed, tested, built the debug APK, built and
signed the release APK with the plugin, and published
`wildlife-plan-tracker-v0.3.1.apk`. AC9 in progress:
the owner's first lookup, received 2026-12-03, is below. The address and
its point are left out on purpose, because this repository is public;
the main session keeps them in its conversation, not here.

- Android version: not yet sent (the owner said 13 or later, O30).
  `isAvailable()`: true.
- The property's physical address, box **on** ("Within: the Texas box"):
  a county-road address outside town, typed with a lowercase "rd" and a
  trailing space after the city. Took 843 ms. 1 place, with every part
  filled: number, street (the Geocoder spelled out "Road"), city,
  county ("… County"), state "Texas" (state as a code: "TX"), ZIP,
  country "US", and a point. Address line 0 used "Rd". The rules
  (`keepPoints: true`) gave 1 suggestion, with its point.
- Still to come: a mailing address in town (box off), a county-road
  address (box on), a PO box (box off), and airplane mode.

So far the state comes back as "Texas", which `usStateCode` knows, and a
rural address returns a useful place, so nothing stops S04-3 yet.

**QA note (round 1, 2026-12-03, at `99e10c0`):** Failed QA: D04-1
(minor). AC1, AC3 to AC7 pass; AC2 fails: a typed street that starts with
an ordinal ("1st St") is read as a house number, so a place with "1st
Street" and no number gives "1st 1st Street" (the note's "starts with a
digit" rule; suggested fix `^\d+[A-Za-z]?$`, and the analyst amends the
note). AC8 (CI run 47125294908) is pending the main session's link and AC9
the owner's check; the owner's steps are complete, with three additions in
QA's checklist (where the APK is, "0 places" in airplane mode is also a
pass, and stop on "Android version: unknown"). The check screen can't
appear in a release build. The four flagged choices are accepted. Once
D04-1 is fixed, the story stays `Ready for QA` until AC8 and AC9 are in.
See `docs/qa/sprint-04-report.md`, "Round 1".

**Fixes for QA round 1 (developer, 2026-12-03, on `adb4f40`)**

- **D04-1:** a typed street's first word counts as a house number only
  when it matches `^\d+[A-Za-z]?$` ("1234", "1234B"). An ordinal ("1st",
  "2nd", "4th", "21st") is part of the street name, so "1st St Llano" with
  a place "1st Street" and no number now gives "1st Street". The change is
  in `_leadingNumber` (`app/lib/core/domain/address_lookup.dart`), with
  `suggestionsFrom`'s doc comment to match. The note for the developer
  above says so, marked "(changed for D04-1)".
- **Tests:** QA's `QA S04-1 AC2 D04-1: …` in
  `app/test/core/domain/address_lookup_qa_test.dart` now runs and passes; it
  failed before the fix. QA's `QA S04-1 AC2: today, a typed ordinal street
  …` is deleted.
- **Results:** `flutter analyze` reports no issues. The full `flutter test`
  run passed: 5330 passed, 13 skipped, 0 failed. QA's four D04 skips now
  run; the 13 skipped are the ones from before this sprint.
- AC8 and AC9 are still pending.

**QA (round 3, 2026-12-03, on `27a8da5`)**

Passed QA except AC8's release part and AC9, pending
(`docs/qa/sprint-04-report.md`, "Round 3: D04-1, D04-2, S04-5"). D04-1 is
fixed: QA's `QA S04-1 AC2 D04-1: …` runs and passes (1st, 2nd, 3rd, 4th
and 21st stay in the street; "1234B" is still a number), so AC2 passes and
AC1 to AC7 all pass. AC8: CI run 47125294908 (the push of `99e10c0`)
passed analyze, tests and the debug APK with the plugin (artifact
`app-debug-apk`); its release APK and publish jobs were skipped, since they
run only from the Release button, so the release APK part is proven by the
v0.3.1 release run, which the main session records. AC9 waits on the
owner's check (round 1's checklist). Nothing else is open.

### S04-2 Schema v4: the address's point, the icon choices' table, and the map point's new order

Status: Done
Traces: O25 (a picked address places a property with no boundary and no placed point), D22 (the map point worked out, never stored; the address's point stored with the address), D9 (one schema change per sprint), O15 (make-migrations steps before v1.0), D6, D8, D15, D16; PLN-1 (the property's map point; worded at the next re-export); S03-29 AC17 to AC21; design 4.2, finding A1. For O31 (the icon choices' table): D27 (a row per property and symbol, one field that changes), D1 (a derived id), D8, D14, D17 (no list CHECK); design 4.6, "Storage" and "Schema v4 is defined once"

As a landowner whose property has no boundary yet, I want the address I
picked to put my property on the map, and to see where its map point came
from, so that the map opens in the right place without my drawing anything,
and a point I placed myself is never moved.

Schema v4 adds one nullable column, `properties.address_point`, and one
new shared table, `map_symbol_choices` (O31: a property's icon choices). No
row is changed or created by the upgrade. S04-3 fills the column from a
picked suggestion; this story stores it, reads it and shows it. The table's
repository and screens are S04-9's; this story only creates and registers
the table, so that every build at schema version 4 has all of v4 (design
4.6: CI's debug APK from `sprint-04` is installed on the owner's phone, and
a v4 without the table would never gain it).

**Acceptance criteria**

1. Given a fresh database and one upgraded from v3, then:
   - `properties` has `address_point`, nullable text, with `CHECK
     (address_point IS NULL OR json_valid(address_point))`;
   - `map_symbol_choices` exists with the common columns, `property_id`
     (text, required, a foreign key to `properties`), `symbol` (text,
     required), `picture` (text, nullable), `CHECK (length(trim(symbol)) >
     0)`, `CHECK (picture IS NULL OR length(trim(picture)) > 0)`, and the
     index `map_symbol_choices_property` on `property_id`;
   - the schema version is 4.
   The `make-migrations` dump for v4 and the generated v3-to-v4 tests are
   committed, and `_from3To4` runs inside the one upgrade transaction with
   the foreign key check. [unit]
2. Given a v3 database with properties (with and without boundaries,
   placed points and addresses), when it is upgraded, then every row reads
   the same as before, with no address point, and `map_symbol_choices` has
   no row. Given a v0.3.0 backup, then it restores on this version through
   the same step, with no icon choices. [unit]
3. Given the table registry, then:
   - `address_point` is `ColumnRole.shared` and in the address's merge
     group with `address_street`, `address_city`, `address_state` and
     `address_zip`;
   - `map_symbol_choices` is a shared table with `OwnPropertyColumn()`
     (D14); `property_id` and `symbol` are `ColumnRole.setOnce`, `picture`
     is `ColumnRole.shared`,
     in no merge group and with no history; and its `RowRule` names the
     derived id of AC8.
   The registry test passes, so no column is unlisted. [unit]
4. Given `propertyMapPoint(boundary:, mapPoint:, addressPoint:)`, then the
   first that applies is the point: the boundary's inner point ("From the
   property boundary"); the placed point ("Placed on the map"); the
   address's point ("From the address (approximate)"); none ("Not
   placed"). A boundary this version can't read falls through. A placed
   point that can't be read gives no point and a reason, and does *not*
   fall through to the address's point. An address's point that can't be
   read, with no placed point, gives no point and a reason. It never
   throws. [unit]
5. Given `sameLocality(a, b)` and `addressPointOnSave(stored:,
   storedPoint:, saved:, picked:)`, then each row of design 4.2's table
   holds: a cleared address gives none; a pick with a point whose locality
   matches the saved address gives the pick's point; with no pick, or a
   pick with no point, a saved address in the stored one's locality keeps
   the stored point; anything else gives none. And: an edit to the street
   only keeps the point; ZIP+4 added to the same ZIP keeps it; another
   5-digit ZIP drops it; with no ZIP on either side, the same city and
   state, ignoring case, keep it and another city drops it; a pick with a
   point followed by a hand edit to another town gives none. [unit]
6. Given `PropertyFields.addressPoint` (a `GeoPoint?`), then it is written
   in D15's one form; a point with no address throws an `ArgumentError`
   from `validate`; a stored text this version can't read is left as it is
   while the four address parts are unchanged; the import wizard's property
   step keeps it. `PropertyRepository.clearAddressPoint(propertyId)` clears
   only that column through `RowWriter`. None of them ever changes
   `map_point` or `boundary`. [unit]
7. Given Property details' map point row, then:
   - with only an address's point: the point, "From the address
     (approximate)", and "Place on map", "Use my current location" and
     "Remove";
   - "Remove" clears the address's point and keeps the address; the row
     then says "Not placed";
   - "Use my current location" or "Place on map" stores a placed point, and
     the row says "Placed on the map";
   - with a placed point and an address's point stored, "Remove" removes
     the placed one and the row shows the address's, "From the address
     (approximate)";
   - with a boundary, "From the property boundary" and no buttons, as
     today, whatever points are stored.
   [widget]
8. Given `mapSymbolChoiceId(propertyId, symbol)` in `core/domain/ids.dart`,
   then it is `derivedId(['map_symbol_choices', propertyId, symbol])`,
   pinned by one written-out example value (the id is a wire format, D1),
   gives the same id on every call for the same two parts, and differs
   from `practiceCompletionId` for the same parts. [unit]
9. Given `map_symbol_choices`, then the database refuses a row whose
   `symbol` is empty or only spaces, or whose `picture` is empty or only
   spaces, and accepts a null `picture`, and a symbol name and a picture id
   that no build knows ("someNewType", "game-icons:not-yet") (D17: no list
   CHECK, so an older build can hold a newer one's rows). [unit]

**Notes for the developer**

- Files for the icon choices' table (design 4.6, "Storage"):
  `core/data/tables/map_symbol_choices.dart` (`MapSymbolChoices` with
  `CommonColumns`, the two CHECKs and `@TableIndex(name:
  'map_symbol_choices_property', columns: {#propertyId})`), the table in
  `core/data/database.dart`'s list and created in `_from3To4`
  (`m.createTable` and its index, beside the `address_point` column),
  `core/data/write/table_registry.dart` (its `TableSpec`), and
  `core/domain/ids.dart` (`mapSymbolChoiceId` beside
  `practiceCompletionId`). No UNIQUE constraint (D8): the derived id is
  what makes one row per property and symbol. No repository and no
  provider here; S04-9 adds them.
- The names are permanent (D6): the table, its three columns, and the
  derived id's first part, `map_symbol_choices`.
- Files (design 4.2, "Data"): `core/data/tables/properties.dart` (the
  column and CHECK; its comment "never looked up online (O16)" is out of
  date since O24), `core/data/write/table_registry.dart` (the role and the
  merge group), `core/data/repositories/property_repository.dart`
  (`PropertyFields.addressPoint`, `clearAddressPoint` through
  `_writeColumn` like `clearMapPoint`, tolerant reading like
  `additional_counties`), `core/domain/map/inner_point.dart` (the third
  source; its line 5 comment is out of date too),
  `core/domain/property_details_input.dart` (`sameLocality`,
  `addressPointOnSave`, pure), `features/properties/map_point_row.dart` and
  `property_texts.dart` (`fromAddressLabel`), `core/data/database.dart`
  (`_from3To4` with `TableMigration(properties, newColumns:
  [properties.addressPoint])`, as `_from2To3` did for `map_point`).
- The import wizard's property step doesn't show the address
  (`propertyStepHiddenFields`); add `addressPoint` there so the step keeps
  it.
- D22: the address's point is stored with the address even when the
  property has a boundary or a placed point; it shows only when neither
  does. Deleting the boundary or removing the placed point then shows it.
  So "never replaces a boundary or a placed point" (O25) holds by the
  order, with no check at write time.
- `sameLocality` compares the first 5 digits of each ZIP when both have
  one; otherwise city (ignoring case) and state; otherwise not the same.
- Owners' mailing addresses get no point (design 4.2).
- A v0.3.1 backup is refused by v0.3.0 as "made by a newer version"; that
  is the existing rule and needs no change.
- This is Sprint 4's one schema change (D9). Anything else the rest of
  Sprint 4 needs in the schema joins a later version.

**Handoff (developer)**

What changed:
- Schema 4, in one step (`_from3To4` in `core/data/database.dart`). It
  creates `map_symbol_choices` and its index, then rebuilds `properties`
  with `TableMigration(newColumns: [properties.addressPoint])`, as
  `_from2To3` did. It runs inside the one upgrade transaction, with the
  foreign key check before commit.
  - The table is in `core/data/tables/map_symbol_choices.dart`, with both
    CHECKs, no UNIQUE (D8) and no list CHECK (D17).
  - The v4 dump, `database.steps.dart` (`Schema4`, `from3To4`) and
    `test/drift/app_database/generated/schema_v4.dart` were made with
    `build_runner` and `dart run drift_dev make-migrations`.
- The registry (`core/data/write/table_registry.dart`):
  - `address_point` is shared and in the address's merge group;
  - `map_symbol_choices` has `OwnPropertyColumn()`, `property_id` and
    `symbol` set once, `picture` shared, and a `RowRule` naming
    `mapSymbolChoiceId`.
- `mapSymbolChoiceId` is in `core/domain/ids.dart`. Its pinned values were
  worked out with Python's `uuid.uuid5`, as S03-25's were.
- The map point's order (`core/domain/map/inner_point.dart`):
  `propertyMapPoint(boundary:, mapPoint:, addressPoint:)`,
  `MapPointSource.address` and `PropertyMapPoint.fromAddress`. A new
  public `readPointText` is shared with the repository.
- The address rules, pure, in `core/domain/property_details_input.dart`:
  - `sameLocality` and `addressPointOnSave`;
  - `PickedAddress`, a record `({Address address, GeoPoint? point})`.
    S04-3 maps S04-1's suggestion into it.
- `core/data/repositories/property_repository.dart`:
  - `PropertyFields.addressPoint` (`GeoPoint?`), written in D15's form and
    read tolerantly;
  - `validate` refuses a point with no address part, with the message
    "A point from the address needs an address";
  - `update` leaves a stored text it can't read as it is while the four
    address parts are unchanged, and never rewrites a readable text it
    keeps;
  - `clearAddressPoint` goes through `_writeColumn`, like
    `clearMapPoint`.
- Screens:
  - The map point row (`features/properties/map_point_row.dart`) shows
    "From the address (approximate)" (`fromAddressLabel` in
    `property_texts.dart`). "Remove" removes the placed point when there
    is one, otherwise the address's.
  - The property form's Save already calls `addressPointOnSave` with no
    pick, so an edit that leaves the locality keeps the point and one that
    changes it drops it. S04-3 passes the pick.
  - The import wizard keeps the point: `addressPoint` is added to
    `propertyStepHiddenFields`.
- The out-of-date comments in `properties.dart` (O16) and
  `inner_point.dart` are updated.

Tests (52 new):
- `test/drift/app_database/migration_v3_to_v4_test.dart` (7: AC1, AC2, D9)
- `test/core/data/schema_v4_test.dart` (7: AC3, AC9)
- `test/core/domain/address_point_test.dart` (18: AC4, AC5)
- `test/core/data/property_address_point_test.dart` (11: AC6)
- `test/features/properties/address_point_row_test.dart` (6: AC7)
- `test/core/domain/ids_test.dart` (3 new: AC8)

Existing tests updated for version 4, as S03-7 did for version 3:
- the schema version and `user_version` pins in the migration, backup,
  schema and database tests (a "newer" backup is now 5);
- the table list (17 tables);
- `wire_names_test`, `table_registry_test`, `registry_v3_test` and
  `row_writer_test`, for the new names;
- the `propertyMapPoint` calls in `inner_point_test` and
  `inner_point_round14a_qa_test` gained `addressPoint: null`.

No test was weakened.

Notes for QA:
- AC9: SQLite's `trim()` strips spaces only. A symbol or picture made only
  of tabs passes the CHECK as the story writes it, so the tests use spaces.
- `placeOnMapLabel` moved to `core/app/property_labels.dart` for S04-4.
  `property_texts.dart` still reaches it through that file.
- Manual checks: no criterion is tagged `[manual]`. Until S04-3 fills
  `address_point` from a suggestion, nothing on a phone sets it. On a
  phone, check that:
  - a v0.3.0 install upgrades and every property reads as before;
  - "Place on map" and "Remove" on Property details still work.

**QA (round 2, 2026-12-03, on `d341256`)**

Done: AC1 to AC9 pass, with no defects (`docs/qa/sprint-04-report.md`,
"Round 2: S04-2, S04-4"). QA added 25 tests for this story:
`test/drift/app_database/migration_v3_to_v4_qa_test.dart` (a row in every
one of the 16 version 3 tables upgraded and restored from a v0.3.0 backup,
value by value; the CHECKs, foreign keys and indexes on an upgraded file;
the v4 dump against a fresh and an upgraded database),
`test/core/data/schema_v4_qa_test.dart`,
`test/core/domain/address_point_qa_test.dart` and
`test/features/properties/address_point_form_qa_test.dart` (the rule
through "Edit property"). The pinned ids of AC8 were checked again with
Python's `uuid5`. The flag about `trim()` is accepted as the story writes
the CHECK (the same as `map_features`'); S04-9's repository should refuse a
blank symbol or picture by Dart's `trim()` (observation 4). Observation 3
(the rule compares each Save with the stored address only) is for the
architect, as designed. The owner's device checklist in the report repeats
the manual checks above.

### S04-3 Address suggestions in the property form

Status: Done (AC9 needs the owner's phone; D04-5, from the triage of QA round 8, below: Done in QA round 8d, D04-7 and D04-8 fixed, its criterion 7 needs the owner's phone)
Traces: O24 (suggestions after a pause, only with signal; typing by hand always works), O25 (a picked suggestion places the property), D23, D22; NFR-7 and NFR-2 (the notice; worded at the next re-export), NFR-15 (never blocks Save), NFR-5 (48 dp rows, readable in both themes); PLN-1 (S03-29's physical address and owner cards); S03-20 AC2 (About's "Important"); design 4.1 and 4.2

**Starts only after S04-1's AC9 check** and its result has been reported to
the owner, and after S04-2. *The owner decided on 2026-12-03 (O35) to build
it after AC9's first lookup, which was good (S04-1's AC9 results); the
other lookups are recorded as they come and don't hold it.*

As a landowner typing my ranch's address in the truck, I want the app to
offer the full address once I've typed enough, so that I can fill the form
with one tap and the property lands on the map, and I can still type it by
hand with no signal.

**Acceptance criteria**

1. Given Add property or Edit property with a fake lookup that is
   available, when the user types in the physical address's street, city,
   state or ZIP, then 1 second (`lookupPause`) after the last change the
   lookup is asked `lookupQuery`'s query once, with `texasLookupBounds`;
   for an owner card's mailing address, the same with no box. Typing
   "1234 County Road 102" one key at a time and pausing records exactly one
   query. A street too short for `lookupQuery` asks nothing, and neither
   does a street over 200 or a city over 100 user-perceived characters (the
   form's own limits; added by the triage, QA round 1's observation 6).
   [widget, with `FakeAddressLookup`]
2. Given Add property, or Edit property for a property with a stored
   physical address and owners with mailing addresses, when the form opens
   and the test pumps past `lookupPause`, then nothing is asked. A query
   equal to the last one asked, or to the address a picked suggestion just
   filled in, isn't asked again. [widget]
3. Given a request for "1234 County Ro" held by the fake, when the user
   types on to "1234 County Road 102" and pauses, then nothing more is
   asked while the first request runs (one request at a time per address);
   when it returns, its places are ignored, since its query is no longer
   the current one, and "1234 County Road 102, TX" is asked; only that
   answer's suggestions show. The physical address and an owner card each
   have their own request. [widget]
4. Given suggestions, then they show under the address that asked
   (changed for D04-5: directly under the field or row of that address
   the user last edited, Street address, City, or the State and ZIP row,
   and scrolled into view as D04-5 says), headed
   "Suggested addresses, from Google", one row each with its one-line
   address; each row is at least 48 dp. Tapping one fills street, city,
   state and ZIP with the suggestion's parts and closes the list; the close
   button ("Hide suggestions") closes it with nothing filled; editing the
   fields afterwards is allowed. [widget]
5. Given a picked suggestion with a point, when the property form is saved,
   then the address and `address_point` are stored by
   `addressPointOnSave`, and Property details' row says "From the address
   (approximate)". Given the property's stored address and point and a
   hand edit to another ZIP, then Save stores no address point. Given a
   pick on an owner card, then the owner's mailing address is stored and no
   point anywhere. `map_point` and the boundary are never changed. [widget]
6. Given the lookup unavailable, returning nothing, failing or never
   answering, then no suggestions and no message show, and the fields work
   as before. Given a request in flight, when the user taps Save, then the
   form saves at once with what is typed, and a result arriving afterwards
   changes nothing. [widget]
7. Given lookup available, then "With signal, the address you type is sent
   to Google to suggest matches." shows under the physical address and
   under each owner card's address; given it unavailable, it doesn't show.
   About's "Important" ends with "When you type an address with signal, it
   is sent to Google through this phone's address lookup, to suggest
   matching addresses. Nothing else is sent.", and S03-20 AC2's test is
   updated for the new paragraph. [widget]
8. Given the property form with three suggestions showing, at 320 dp with
   2.0x text in both themes, then nothing overflows, every row and the
   close button can be reached, and the form passes
   `androidTapTargetGuideline` and `textContrastGuideline`. [widget]
9. Given the owner's phone with signal: type the property's address in Edit
   property, pick a suggestion, save, and see the row say "From the address
   (approximate)"; with S04-4 built, the Map tab opens centered there. In
   airplane mode, typing shows nothing, and Save works at once. Recorded in
   the handoff. [manual, Needs device]
10. Given the Map tab's empty card as S04-11 leaves it, with the lookup
    available and no offline banner showing, then a sentence follows the
    card's first one: "Or type its address in Edit property and pick a
    suggestion."; with the lookup unavailable, or with the offline banner
    showing, the card has no such sentence. With it, at 360 x 640 dp and
    1.0x text, the card's title and its three buttons still show whole with
    no scroll (S04-11 AC2), and S04-4 AC7 still holds at 320 dp and 2.0x
    text in both themes. (Added by the triage, QA round 2's observations 1
    and 2: the card speaks of suggestions only where they can work.)
    [widget, with `FakeAddressLookup`]
11. Given `GeocoderAddressLookup.isAvailable()`, then a true answer is kept
    for the app's run, and so is a false one from a check that completed
    (Android 12 or earlier, no Geocoder); a check that threw or timed out
    isn't kept, so the next call (the next form that opens) asks again.
    (Added by the triage, QA round 1's observation 1: a passing failure of
    the first check would otherwise turn suggestions off until the app
    restarts.) [unit, through the stand-in Geocoder of
    `geocoder_address_lookup_test.dart`]

**Notes for the developer**

- Triage additions (AC1's limits, AC10, AC11): the card's sentence lives
  in `features/map/map_screen.dart` beside `emptyMapMessage`; the Map tab
  asks `addressLookupProvider`'s `isAvailable()` once and hides the
  sentence while `_offline` is set. AC11 changes
  `core/platform/address_lookup.dart`'s `_available ??=`.
- Files: `features/properties/address_suggestions.dart` (the pause, one
  request at a time per address, the list), used by
  `property_form_screen.dart` and `owner_cards.dart`. The lookup comes from
  `addressLookupProvider` (S04-1); `isAvailable()` is asked once when the
  form opens (it sends nothing).
- Only a change the user makes counts as a change: filling the fields from
  a pick, or the form setting its initial values, starts no pause.
- A user whose property has a stored address and no point re-types any
  part of it to get suggestions; opening the form never asks (D23).
- The form keeps the suggestion picked in this edit and passes it to
  `addressPointOnSave` (S04-2) on Save; a pick followed by a hand edit is
  allowed and decided by that rule.
- Save never awaits the lookup: dispose the pending timer and ignore any
  answer once the form is closing.
- The "Important" text lives in `core/domain/about_texts.dart`
  (`importantParagraphs`). Carried-over item 21 also rewords a paragraph
  there; it isn't part of v0.3.1.
- No switch to turn lookups off in v0.3.1 (design 4.1; out of scope
  below).

**Handoff (developer)**

Built on 2026-12-03 on `c3968b4`, after O35. AC1 to AC8 and AC11 have
tests; AC9 is the owner's check on the phone (steps below). AC10 was added
afterwards on `4e9c1df`, once S04-11 was merged (its own section, "AC10",
at the end of this handoff).

*What changed*

- **The suggestions** (`app/lib/features/properties/address_suggestions.dart`,
  new):
  - `AddressSuggester`, one per address (a `ChangeNotifier` over the
    address's four controllers). Only `userEdited()`, called from the
    fields' `onChanged` (the user's own typing), starts the `lookupPause`
    timer; filling the fields from a pick, or the form's initial values,
    never does. When the pause ends it asks `lookupQuery`'s query once,
    with its box (`texasLookupBounds` for the physical address, none for an
    owner), unless the query is null, is the last one asked, or is the
    address a pick just filled in.
  - One request at a time per address: a query due while one runs waits,
    and is asked when that one returns. An answer shows only while its
    query is still the fields' current one, and only if no pick, hide or
    close came after it was asked. Answers go through `suggestionsFrom`
    with the address as typed (`keepPoints` true for the physical
    address, false for an owner).
  - `close()` stops it for good (timer canceled, every later answer
    ignored); `dispose()` closes it.
  - `AddressSuggestionsView`: under an address, while the lookup is
    available, the notice, then the list, if any: a heading "Suggested
    addresses, from Google" with a close button ("Hide suggestions", 48 dp),
    and a `ListTile` per suggestion with its one-line address (56 dp, at
    least 48). A tap fills street, city, state and ZIP and closes the list.
- **The property form** (`property_form_screen.dart`): asks
  `addressLookupProvider`'s `isAvailable()` once in `initState` (it sends
  nothing); with a true answer every address's suggester gets the lookup
  (new owner cards get it as they're added). The physical address's four
  fields call the suggester; the list and notice sit under the State and
  ZIP row, above Location. Save closes every suggester once the form's
  checks pass, then passes the physical address's pick to
  `addressPointOnSave` (`picked:`), so Save never waits on a lookup.
- **Owner cards** (`owner_cards.dart`): each `OwnerDraft` owns a suggester
  (no box, no points), disposed with the draft. The card's address fields
  call it; the list and notice sit under the card's State and ZIP, above
  Phone. A pick checks the card's Name again (its error depends on the
  address).
- **Texts:** `addressLookupNotice`, `suggestionsHeading` and
  `hideSuggestionsTooltip` in `property_texts.dart`; About's new last
  "Important" paragraph is `addressLookupParagraph` in
  `core/domain/about_texts.dart` (`importantParagraphs`).
- **AC1's limits** (`core/domain/address_lookup.dart`): `lookupQuery` gives
  null when `streetError` or `cityError` refuses the text (over 200 or 100
  user-perceived characters, counted as the form counts them: trimmed).
  So the check screen also asks nothing for such an address.
- **AC11** (`core/platform/address_lookup.dart`): `isAvailable()` keeps the
  answer of a check that completed (true; or false below Android 13 or
  with no Geocoder) for the adapter's life, which is the app's run. A check
  that threw or timed out gives false and isn't kept, so the next call
  (the next form that opens, or the next `find`) asks again. Calls while a
  check runs share it.
- **Q171:** the debug-only address check screen (`/debug/address-lookup`,
  About's bug icon in debug builds) **stays, debug-only**, unchanged: the
  owner still uses it for S04-1 AC9's remaining lookups.

*Files*

- New: `app/lib/features/properties/address_suggestions.dart`,
  `app/test/features/properties/address_suggestions_test.dart`.
- Changed: `app/lib/features/properties/property_form_screen.dart`,
  `owner_cards.dart`, `property_texts.dart`;
  `app/lib/core/domain/address_lookup.dart`, `about_texts.dart`;
  `app/lib/core/platform/address_lookup.dart`.
- Tests changed: `app/test/core/platform/geocoder_address_lookup_test.dart`
  (AC11), `app/test/core/domain/address_lookup_test.dart` (AC1's limits),
  and S03-20 AC2's tests for the seventh paragraph (AC7):
  `test/core/domain/about_texts_test.dart`,
  `test/features/settings/about_screen_test.dart` (its name now says
  seven) and QA's `about_screen_qa_round10a_test.dart`, which read the
  imagery paragraph as `.last` and now read it as `[5]`; each still checks
  the same text.

*Tests* (43 new):

- `address_suggestions_test.dart` (34, the whole app with the fake
  available): AC1 (one key at a time gives exactly one query, exactly
  1 s after the last key, with the Texas box; city, state and ZIP each ask;
  an owner card asks with no box and its Name asks nothing; short streets
  ask nothing; a street over 200 or a city over 100 asks nothing, at the
  limits it does), AC2 (Add and Edit, with a stored address and owners'
  mailing addresses, ask nothing past the pause and check availability
  once; the last query and a picked address aren't asked again), AC3 (a
  later query waits; the first answer is ignored; only the current
  answer shows; an answer arriving before the pause ends is ignored; the
  property and an owner card run at once), AC4 (heading, rows of at least
  48 dp under the address that asked, a tap fills and closes, close fills
  nothing, edits afterwards, an owner's pick fills that card only, a pick
  clears a ZIP error), AC5 (a pick saves address and `address_point` and
  Property details says "From the address (approximate)", also from Add
  property; a hand edit to another ZIP stores no point; a pick then a
  hand edit to another town stores none; an owner's pick stores the
  mailing address and no point; `map_point` and the boundary unchanged),
  AC6 (unavailable, nothing found, failing, never answering, only dropped
  places: nothing shows, no SnackBar; Save with a request in flight saves
  at once and the late answer changes nothing; Save or Back during the
  pause asks nothing), AC7 (the notice under the physical address and
  each owner card, also a new one, and not when unavailable), AC8 (320 x
  568 dp, 2.0x text, both themes: no overflow, every row and the close
  button reached and hit-testable, tap-target and contrast guidelines).
- `geocoder_address_lookup_test.dart` (8, AC11, through the stand-in
  Geocoder): true kept; false kept below Android 13 and with no Geocoder;
  a throw of either check not kept, and the next true then kept; a
  timeout not kept; calls during a check share it; `find` asks again
  after a failed check.
- `address_lookup_test.dart` (1, AC1): `lookupQuery` at and over the
  limits, in user-perceived characters, spaces around not counted.

*Results:* `flutter analyze` reports no issues. The full `flutter test` run passed: 5705 passed, 13 skipped (the same 13 as before), 0 failed.

*Assumptions and choices to check (QA, analyst)*

1. The suggestions stay showing while the user types on, and go when the
   pause ends with a different query (or one too short); a new query's
   answer replaces them. Hidden suggestions stay hidden for the same query.
2. "The address a picked suggestion just filled in": after a pick, its
   query counts as the last one asked, so typing away and back to it asks
   nothing; any other change asks.
3. The list and the notice sit under the State and ZIP row (the whole
   address), not under the street field. The notice shows above the list.
4. AC1's limits are in `lookupQuery` itself (QA round 1's observation 6
   suggested skipping a field that fails its check); State and ZIP aren't
   checked, as AC1 asks: a partly typed ZIP is part of the query.
5. Save closes the suggesters only once the form's checks pass; if a
   check fails, suggestions go on working while the user fixes it.
6. The fake's `available` is read by the form through `isAvailable()` once
   at open, so a test sets it before pumping.

*AC9 (manual, needs the owner's phone): what the owner does*

Use the "WPT debug" APK from CI's run of the commit that brings S04-3
(artifact `app-debug-apk`; it installs beside the release app, with its
own data). Use a property with no boundary and no placed point, or the
Property details row shows those instead (D22's order); a new property
from "Add property" is simplest.

1. With signal, open Home's menu, "Edit property". Under the ZIP, the line
   "With signal, the address you type is sent to Google to suggest
   matches." shows. If it doesn't, stop and say so (the lookup says it
   isn't available).
2. Clear Street address and type the property's street (the number and
   the road are enough; City, State and ZIP may stay as they are), then
   stop typing. About a second later "Suggested addresses, from Google"
   shows under the address, with one to three rows.
3. Tap the right row. Street address, City, State and ZIP fill in and the
   list closes. Nothing is asked again until you change the address.
4. Tap "Save". The form closes at once.
5. Open Home's menu, "Property details". The map point row says "From the
   address (approximate)".
6. Open the Map tab: it opens centered on that point (S04-4).
7. Turn on airplane mode. Open "Edit property", change the street (add a
   letter), wait 3 seconds: no list and no message show, and the screen
   doesn't freeze. Tap "Save": it saves at once.
8. Optional: with signal, "Add owner", type a name and a mailing street,
   pick a suggestion and save; the owner shows that address in Property
   details.

Send: whether the notice and the suggestions showed, about how long they
took, whether the pick filled each field correctly, the row's words, the
Map tab's center, and what airplane mode did. The developer copies them
here. The debug check screen (About's bug icon) is still there for S04-1
AC9's other lookups.

*AC10 (added 2026-12-03 on `4e9c1df`, after S04-11's merge)*

- `app/lib/features/map/map_screen.dart`: `emptyMapAddressSentence` ("Or
  type its address in Edit property and pick a suggestion.") beside
  `emptyMapMessage`. `_PropertyMapState` asks `addressLookupProvider`'s
  `isAvailable()` once in `initState` (it sends nothing) and passes
  `lookupAvailable` to `_MapBody`; `_EmptyMapCard` shows the sentence,
  after the first one with a 4 dp gap, only when the lookup is available
  and `offline` (the banner's own condition, `_offline || _tilesFailing`)
  is false. Nothing else in the card changes. `features/map` imports
  `core/platform/address_lookup.dart`, not `features/properties` (D10).
- Measured (real surface, Roboto, 360 x 640 dp, 1.0x, both themes, online
  with the lookup available): the card is **292 dp** with its 4 dp margins
  (S04-11's 248 plus the sentence's two lines and gap), in 386 dp of room,
  so 94 dp to spare and no scroll. Offline the sentence doesn't show, so
  S04-11's 248 dp in 258 dp is unchanged.
- Tests: `app/test/features/map/empty_card_address_sentence_test.dart`
  (new, 11; `empty_card_layout_test.dart` is unchanged): the sentence
  word for word; with the lookup available and no banner, the card's
  texts in order (title, first sentence, the new one, the three buttons),
  all whole at 360 x 640 dp and 1.0x with no scroll and the card at most
  300 dp, `isAvailable` asked once and nothing looked up (both themes);
  with the lookup available and the banner, no sentence and S04-11 AC2
  still holds (both themes); with the lookup unavailable, online or
  offline, no sentence; at 320 x 568 dp and 2.0x with the sentence (both
  themes), S04-4 AC7: no exception, "Add a point" whole, the other two
  buttons and the sentence whole after one scroll, a drag back to the
  title, "Place on map" opens its screen; and the tap-target and contrast
  guidelines on the fake surface, at the card's end, at the sentence and
  at the title.
- For QA: the Map tab asks `isAvailable()` each time its map state is
  made (opening the tab); on the phone the adapter keeps a completed
  answer, so that asks the phone nothing after the first time. The banner
  showing later (the network check, failing tiles) hides the sentence at
  once; it comes back when tiles load again.
- Results with AC10, on `4e9c1df`: `flutter analyze` reports no issues;
  the full `flutter test` run passed: 5732 passed, 13 skipped, 0 failed.

**QA note (round 8, 2026-12-03, at `291da50`):** Done. AC1 to AC8, AC10
and AC11 pass; AC9 needs the owner's phone (round 8's device checklist,
which also checks AC10's sentence on the phone). No defects. Nothing is
asked by opening a form, by the form's own values or by a pick; one
request runs at a time per address and stale answers are ignored; Save,
Back and removing an owner card never wait, and a late answer changes
nothing and throws nothing; a pick stores `address_point` by
`addressPointOnSave`, owners get no point, and `map_point` and the
boundary never change. The developer's choices 1 to 6 are accepted. Seven
observations for the analyst and the owner, chiefly: the Map tab asks
`isAvailable()` once per map state, which it keeps across tab switches
(not "each time it opens"); on a 360 x 640 dp phone the first suggestion
lands behind the keyboard, since the list sits under State and ZIP; and a
query that came back "unavailable" isn't asked again until the address
changes. QA's 23 tests are in
`app/test/features/properties/address_suggestions_qa_test.dart`,
`app/test/features/map/empty_card_address_sentence_qa_test.dart` and
`app/test/core/platform/geocoder_address_lookup_qa_test.dart`. See
`docs/qa/sprint-04-report.md`, "Round 8: S04-3".

**D04-5 The first suggestion is behind the keyboard** (from the analyst's
triage of QA round 8, 2026-12-03)

Status: Done (D04-7 and D04-8 fixed; criterion 7 needs the owner's phone)
Source: QA round 8's observation 3 and the developer's handoff item 3.
Severity: moderate. The suggestions work, but a user typing an address
may never see them, which defeats the feature. QA measured the best
case: at 360 x 640 dp, 1.0x text, with a 280 dp keyboard (visible to
y 360) and Street address just under the app bar (y 60 to 116), the first
row is at y 400 to 472, under the keyboard. The list sits under the State
and ZIP row, about 410 dp from the street field's top to the first row's
bottom, in about 300 dp of room, so no scroll can show both. By the same
arithmetic the usual case is worse on any phone: a field tapped low on the
screen is scrolled by the phone to just above the keyboard, and the list,
two fields below it, starts under the keyboard even on a 393 x 851 dp
phone. So the fix doesn't wait for the owner's phone check: it moves the
list under the field being typed in and scrolls it into view.

1. Given the property form at 360 x 640 dp and 1.0x text (Roboto), a
   280 dp keyboard (the view's bottom inset), the lookup available and
   three suggestions for the query, when the user types in Street address
   and the pause ends, then the list shows directly under Street address,
   above City, and Street address (the whole field), the heading
   "Suggested addresses, from Google" with "Hide suggestions", and the
   whole first suggestion row all lie between the app bar's bottom and the
   keyboard's top (y 360). This holds from two starting places: Street
   address just under the app bar, and Street address with its bottom at
   the keyboard's top (where the phone leaves a field it scrolls into
   view). Street address keeps its focus. [widget]
2. Given the same, when the user types in City instead, then the list
   shows directly under City, above the State and ZIP row; when the user
   types in State or ZIP, it shows under the State and ZIP row (today's
   place). In each case the field typed in, the heading and the whole
   first row are visible as in criterion 1, from both starting places.
   Given a list showing under Street address, when the user types in City
   and the next answer comes, then that answer's list shows under City and
   none is left under Street address (one list per address). Until an
   answer replaces it, a list stays where it is while the user types on
   (S04-3 handoff item 1). [widget]
3. Given an owner card's mailing address at the same size, keyboard and
   text, when the user types in the card's street and the pause ends, then
   the list shows directly under that card's street field, and that field,
   the heading and the whole first row are visible as in criterion 1.
   [widget]
4. Given suggestions arriving, then the form scrolls only when an answer's
   list appears or replaces another, and only as far as needed: with the
   field, the heading and the first row already visible, the scroll offset
   doesn't change. A pick, "Hide suggestions", and an answer with no
   suggestions don't scroll the form. The field the user typed in is never
   scrolled out of view. [widget]

   *Clarified by the main session on 2026-12-03, for D04-8 (QA round
   8c):* where the two sentences conflict, the second wins. "Don't scroll
   the form" means the form doesn't scroll toward the list. When a list
   above the part being edited goes away, for any reason (a new query, an
   empty answer, a pick or "Hide suggestions"), the part being edited stays
   where it was on screen (D04-7's correction), so it never ends under the
   app bar.
5. Given 360 x 640 dp with 2.0x text and the same keyboard, where the
   field, the heading and the first row can't all fit, when an answer
   comes for Street address, then Street address stays wholly visible and
   the heading's top is above the keyboard's top, so the user sees that
   suggestions came; the rows are reached by scrolling. [widget]
6. Unchanged: S04-3 AC8 at 320 dp with 2.0x text in both themes, with the
   list under Street address and with it under the State and ZIP row
   (nothing overflows, every row and the close button can be reached, and
   the form passes `androidTapTargetGuideline` and
   `textContrastGuideline`). The notice ("With signal, the address you
   type is sent to Google to suggest matches.") stays under the State and
   ZIP row and the card's State and ZIP (S04-3 AC7). What is asked and
   when (S04-3 AC1 to AC3), what a pick fills and saves (AC4, AC5), and
   AC6, AC7, AC10 and AC11 don't change: their tests pass, except that a
   test pinning the list under ZIP is changed to the new place, and each
   such change is named in the handoff. [widget]
7. Given the owner's phone with a build that has D04-5, with signal, Edit
   property, Street address tapped and the street typed (round 8's
   checklist, step 4), then the first suggestion shows under Street
   address with the keyboard up, without scrolling or closing the
   keyboard. The record gives the phone's display size and font size. If
   the owner has already run step 4 on `291da50`, that note is the
   "before". [manual, Needs device]

*Notes for the developer:*

- **Where the list goes:** the part of the address the user last edited
  (Street address, City, or State and ZIP, which share a row) when the
  answer is shown. `AddressSuggester.userEdited()` can take that part from
  each field's `onChanged`; the suggester keeps the part with the answer it
  shows, and the form places one `AddressSuggestionsView`'s list in that
  slot. Split the notice from the list, so the notice stays under the
  State and ZIP row. Nothing about when to ask changes (D23).
- **Scrolling:** after the frame that shows a new list, bring the rect
  from the typed field's top to the first row's bottom into view with the
  least movement (`showOnScreen` or `Scrollable.ensureVisible` with
  `ScrollPositionAlignmentPolicy.keepVisibleAtEnd`); when that rect is
  taller than the room, put the field's top at the top of the room instead
  (criterion 5). Don't move focus or the caret. The form is one
  `SingleChildScrollView`; an owner card's fields are inside it.
- **Tests:** a 280 dp keyboard is
  `tester.view.viewInsets = FakeViewPadding(bottom: 280 * dpr)` (the
  Scaffold resizes its body). "Visible" is the widget's rect within the
  app bar's bottom and y 360. QA's round 8 probe numbers are the "before".
  Place Street address low by scrolling the form until its bottom is at
  y 360 before typing.
- **Measure and record** in the handoff, at 360 x 640 dp with the
  keyboard: the street field, heading and first row's y at 1.0x and at
  1.15x (Android's "Large"), from both starting places. Criterion 1 is
  pinned at 1.0x only; if 1.15x also fits, say so.
- **Files:** `app/lib/features/properties/address_suggestions.dart`,
  `property_form_screen.dart`, `owner_cards.dart`;
  `app/test/features/properties/address_suggestions_test.dart` and QA's
  `address_suggestions_qa_test.dart` where they pin the list's place.
  No text, query, stored value or package changes. American spelling
  (S04-10's guard).

*Handoff (developer)*

Built on 2026-12-03 on `93bda97` (sprint-04 with S04-10). Criteria 1 to 6
have tests; criterion 7 is the owner's check on the phone (round 8's
checklist, step 4, with a build that has D04-5). All criteria are met
together; none needed bending.

*What changed*

- `app/lib/features/properties/address_suggestions.dart`:
  - `AddressPart` (street, city, stateZip). `AddressSuggester.userEdited`
    takes the part edited (optional: with none it keeps the last one,
    State and ZIP at first). When an answer's list is shown, the suggester
    keeps the part then last edited (`shownPart`) and counts the list
    (`listsShown`); the part changes only when another answer's list
    replaces it, so a list stays put while the user types on. Nothing
    about when or what to ask changed.
  - `AddressSuggestionsView` is split in two. `AddressLookupNotice` is the
    notice alone (same text and style). `AddressSuggestionsSlot` wraps a
    part's field (or the State and ZIP row) and shows the list (same
    heading, close button, rows and key) under it while `shownPart` is
    that part. When a new list arrives in a slot, after that frame it
    brings the rect from the field's top to the first row's bottom into
    view with the least movement (`getOffsetToReveal` at 0 and 1, the
    current offset clamped between them, so a rect already in view
    doesn't scroll); when the rect is taller than the room it puts the
    field's top at the room's top. It animates 200 ms and never touches
    focus. Pick, hide, an empty answer and a list going away don't scroll.
- `property_form_screen.dart`: Street address, City and the State and ZIP
  row are each a slot; each field's `onChanged` passes its part. The
  notice stays under the State and ZIP row, above Location.
- `owner_cards.dart`: the same for each card (street, city, the State and
  ZIP row; 12 dp spacing, as the card's fields); the notice stays under
  the card's State and ZIP, above Phone; a pick still checks Name again.

*Measured* (360 x 640 dp, Roboto, 280 dp keyboard, so the room is y 56 to
360; "heading" is the heading text with the 48 dp close button; y in dp;
from `address_suggestions_keyboard_test.dart`):

| Case | Start (field) | Scroll | Field | Heading | First row |
| --- | --- | --- | --- | --- | --- |
| 1.0x, Street address, top | 56 to 112 | none | 56 to 112 | 128 to 176 | 176 to 240 |
| 1.0x, Street address, low | 304 to 360 | 128 | 176 to 232 | 248 to 296 | 296 to 360 |
| 1.15x, Street address, top | 56 to 116 | none | 56 to 116 | 132 to 180 | 180 to 252 |
| 1.15x, Street address, low | 300 to 360 | 136 | 164 to 224 | 240 to 288 | 288 to 360 |
| 1.0x, City, top / low | 56 to 112 / 304 to 360 | none / 128 | 56 to 112 / 176 to 232 | 128 to 176 / 248 to 296 | 176 to 240 / 296 to 360 |
| 1.0x, ZIP (and State), top / low | as City | none / 128 | as City | as City | as City |
| 1.0x, owner's street, top / low | 56 to 112 / 304 to 360 | none / 124 | 56 to 112 / 180 to 236 | 124 to 172 / 248 to 296 | 172 to 236 / 296 to 360 |
| 2.0x, Street address, top / low | 56 to 136 / 280 to 360 | none / 224 | 56 to 136 | 152 to 272 | 272 to 432 (rows by scrolling) |

So criterion 1's "before" (QA: first row at y 400 to 472 with the street
at 60 to 116) is now y 176 to 240 with no scroll, and y 296 to 360 from the
low start. **1.15x also fits** from both starts. At 2.0x the field (80),
heading (120) and first row (160) are taller than the 304 dp room, so
criterion 5's rule applies: the field's top at y 56, the heading's top at
y 152.

*Tests*

- New: `app/test/features/properties/address_suggestions_keyboard_test.dart`
  (22, Roboto, 360 x 640 dp, `viewInsets` bottom 280 dp with the form's
  real Scaffold resizing). Each test types as the user does (focus, then
  text), then, before the pause ends, scrolls the form so the field is
  exactly at the start (top: its top at the app bar's bottom; low: its
  bottom at y 360) and checks it got there. AC1 (both starts: list
  between Street address and City, three rows, field, heading with close
  button and the whole first row within y 56 to 360, Street address keeps
  focus, the notice still under ZIP); AC2 (City, State and ZIP, both
  starts each: the list under City above the State and ZIP row, or under
  the row above the notice, all in the room, focus kept; a list under
  Street address stays there while City is typed during the pause, and
  the next answer's list shows under City, one list only, in the room);
  AC3 (owner card's street, both starts: under it above the card's City,
  in the room, focus kept, no box); AC4 (already visible: offset
  unchanged; low: the first row's bottom ends exactly at y 360; a pick, "Hide
  suggestions", an answer with no suggestions and an answer that takes a
  list away leave the offset unchanged; a ZIP answer replacing a Street
  list scrolls just enough, ZIP in the room); AC5 (2.0x, both starts:
  Street address whole at the room's top, the heading's top above y 360,
  focus kept, each row reached by `ensureVisible` and hit-testable in the
  room); 1.15x (both starts, in the room); dark theme (1.0x, low).
- `address_suggestions_test.dart`, 2 new (criterion 6): `D04-5 AC6: S04-3
  AC8 with the list under the State and ZIP row ...` (320 x 568 dp, 2.0x,
  light and dark: list under ZIP and above the notice, three rows; no
  overflow; the close button and every row reached and hit-testable, 48
  dp; tap-target and contrast guidelines). S04-3's own AC8 test, unchanged,
  now runs with the list under Street address (it types the street).
- **Changed because they pinned the list under ZIP** (only the place
  checks; everything else in them is as it was), in
  `address_suggestions_test.dart`:
  - `S04-3 AC4: suggestions show under the physical address, headed, one
    48 dp row each; ...`: was below ZIP and above Location; now below
    Street address and above City.
  - `S04-3 AC4: an owner card's suggestions show under that card's
    address, and a tap fills the card's fields only`: was below the
    card's ZIP and above Phone; now below "Street or PO box" and above the
    card's City.
  QA's `address_suggestions_qa_test.dart` needed no change (it calls
  `userEdited()` with no part, which still works). S04-3 AC7's notice test
  is unchanged and passes.

*Results:* `flutter analyze` reports no issues. Full `flutter test`:
5947 passed, 13 skipped (the same 13 as before), 0 failed.

*Choices to check (QA)*

1. Under the State and ZIP row the list now comes directly under the row
   and the notice after it (before, the notice came first). The notice is
   still under the row (AC7's test unchanged); this keeps "directly under"
   the same for all three parts and the reveal rect shorter.
2. The list sits after the field's own bottom space (16 dp in the form,
   12 dp in a card) and has the same space under it.
3. Found while testing (fixed, and its test, AC3 low, failed before the
   fix): the slot's "lists seen" count must be read when the slot is
   made, or a card added after the lookup was known didn't scroll for its
   first list.
4. When a list goes away (pick, hide, empty answer) near the form's end,
   the content gets shorter and Flutter clamps the offset if it is past
   the new end. That isn't a scroll the form makes; no test start meets
   it (the owner card has Add owner and the form's padding under it).
5. The tests set the start after typing: a field's own caret scroll
   (`scrollPadding` 20 dp) would otherwise leave a field placed with its
   bottom at y 360 at about y 281 to 337 before the pause ends.

*Criterion 7 (manual, needs the owner's phone):* with the build from CI's
run of the commit that brings D04-5 (artifact `app-debug-apk`), round 8's
checklist step 4: Edit property, tap Street address, type the street and
stop typing. The first suggestion shows under Street address with the
keyboard up, without scrolling or closing the keyboard. Send the phone's
display size and font size (Settings, Display), and whether the screen
moved by itself when the list came.

*QA note (round 8b, 2026-12-03, at `9296c59`):* Failed QA: D04-7 (minor).
Criteria 1, 2, 3, 5 and 6 pass; criterion 7 needs the owner's phone
(round 8's checklist, step 4, updated, and a new step 4a). QA's own
measurements agree with the handoff: the first row is now above a 280 dp
keyboard from both starts, at 1.0x and 1.15x text, and focus and the caret
are never touched. Criterion 4 fails in one case the tests didn't reach.
With a list under Street address, the user types in City or ZIP (where
the phone's caret scroll leaves it, y 281 to 337). When the pause ends,
the old list goes and the field moves up under the app bar (y 25 to 81;
at 1.15x y -3 to 57, wholly hidden). It stays there until an answer
brings a list for it, or until the next key if the answer brings none.
The same happens on an owner card. The suggested fix is in the report.
Choices 1 to 5 are accepted; choice 4's clamp is benign (the fields above
slide into view, "Add owner" stays put). Only the two named tests' place
checks changed. QA's 10 tests (6 running, 4 skipped for D04-7) are in
`app/test/features/properties/address_suggestions_keyboard_qa_test.dart`.
See `docs/qa/sprint-04-report.md`, "Round 8b: D04-5".

*Handoff (developer, D04-7), 2026-12-03, on `6d786e1`:* fixed. Criterion
7 still needs the owner's phone.

- **Fix** (`app/lib/features/properties/address_suggestions.dart`, only
  file changed in `lib/`): the suggester exposes `editedPart`.
  - When a slot's list goes away while the part being edited lies below
    that slot, the slot moves the scroll offset back by the height the
    list took (the list and the space under it), clamped at the form's
    start. That covers the pause ending on another query and an answer
    bringing none.
  - The correction is made when the list goes, before the next layout,
    so the content below it, and the field typed in, stays exactly where
    it was on screen with no one-frame jump.
  - A pick or "Hide suggestions" in that list is the user's own action
    and gets no correction, as QA suggested and as criterion 4 asks ("a
    pick … doesn't scroll the form"). With the list going, the content
    below it moves up as before.
  - Focus, the caret and the text are not touched. What is asked and
    when is unchanged.
- **Also:** the header comment's long line (line 5) is wrapped.
- **QA's tests** (`address_suggestions_keyboard_qa_test.dart`):
  - The 4 D04-7 tests are unskipped and pass unchanged: City and ZIP at
    1.0x, City at 1.15x, and the owner card's City.
  - `QA D04-5 today (D04-7): …`, which pinned the old behavior, is
    deleted.
- **New tests** (`address_suggestions_keyboard_test.dart`, group "D04-7"):
  - `D04-7: when the pause ends on City and the list under Street address
    goes, City stays exactly where it was on screen, with its focus and
    caret, and after an answer with nothing`. City's top is the same
    before and after, to within 1e-10. This test fails without the fix.
  - `D04-7 and D04-5 AC4: a pick / a hide in the list under Street
    address while City is being typed in doesn't scroll the form`. These
    pin the exception above: the offset is unchanged.
- No other test changed. All D04-5, S04-3 and QA round 8 and 8b tests
  pass.
- **Results:** `flutter analyze` reports no issues. Full `flutter test`:
  5962 passed, 13 skipped (the earlier 13; QA's 4 D04-7 skips are gone),
  0 failed.

*QA note (round 8c, 2026-12-03, at `b231ca2`):* Failed QA: D04-8 (minor).
D04-7 is fixed. When the pause ends on another query, or an answer brings
nothing, the field typed in stays exactly where it was on every frame. QA
checked this at 1.0x and 1.15x, for City, ZIP and an owner card's City,
with focus and a mid-text caret untouched. Street address comes back into
view above the field. The clamp at the form's top can't be reached in the
property form, since Street address starts about 800 dp down. Criteria 1,
2, 3, 5 and 6 still pass; 7 needs the owner's phone (round 8's checklist,
steps 4, 4a and the new 4b).

Criterion 4 still fails in one case. With a list under Street address and
City being typed in where the caret scroll leaves it, a pick or "Hide
suggestions" in that list gets no correction. City lands where the list's
top was, which is itself under the app bar: y 25 to 81 at 1.0x, y -3 to
57 at 1.15x. The exception came from QA's own round 8b suggestion. The
analyst chooses between applying the correction there too (recommended)
and accepting it with criterion 4 reworded; the details are in the
report. QA's 9 new tests (6 running, 3 skipped for D04-8) are in
`app/test/features/properties/address_suggestions_keyboard_qa_test.dart`.
See `docs/qa/sprint-04-report.md`, "Round 8c: D04-5 with D04-7's fix".

*Handoff (developer, D04-8), 2026-12-03, on `fb3ae16`:* fixed, following
criterion 4's clarification (option (a)). Criterion 7 still needs the
owner's phone.

- **Fix:** D04-7's correction now applies to a pick and "Hide
  suggestions" too, whenever the part being edited lies below the list.
  When the list goes, the scroll offset moves back by the list's height
  before the next layout. The field being typed in stays exactly where it
  was on screen, and Street address comes back into view above it, with
  the filled address after a pick. In `address_suggestions.dart`, the
  `_closingHere` exception is removed and the doc comments are updated.
  No other file changed in `lib/`.
- **What stays the same:**
  - A pick or hide in a list that isn't above the part being edited
    still leaves the offset unchanged: the list under the field typed in,
    which is the usual case. The `D04-5 AC4: a pick / "Hide suggestions"
    doesn't scroll the form` tests are unchanged and pass.
  - Focus and the caret aren't touched. Nothing about what is asked or
    when changed.
- **Tests:**
  - In `address_suggestions_keyboard_test.dart`, my two pick and hide
    tests are now `D04-8 and D04-5 AC4: a pick / a hide in the list under
    Street address while City is being typed in leaves City where it was
    on screen, with its focus and caret, and Street address back in view
    above it`.
    - They type City where the caret scroll leaves it and tap the visible
      part of the row or the X.
    - They check that City's top is unchanged on the frame of the tap and
      after settling, that focus is kept, and that Street address is in
      view with its text.
    - After a pick, City reads "Llano". After a hide, City still reads
      "Llan" with the caret at 4.
    - They no longer check that the offset is unchanged, since the
      correction moves it.
  - In `address_suggestions_keyboard_qa_test.dart`, QA's 3 `QA D04-7
    D04-8: …` tests are unskipped and pass unchanged. `QA D04-7 today
    (D04-8): …` is deleted.
  - No other test changed.
- **Results:** These were rerun on 2026-12-04 after a container restart
  that interrupted the first run. `flutter pub get` and `build_runner`
  left the generated files unchanged. `flutter analyze` reports no
  issues. Full `flutter test`: 5970 passed, 13 skipped (the earlier 13;
  QA's 3 D04-8 skips are gone), 0 failed.

*QA note (round 8d, 2026-12-04, at `f76dbc4`):* Done. D04-8 is fixed. QA
checked a pick or "Hide suggestions" in a list above the field being typed
in at 1.0x and 1.15x, for City, ZIP, an owner card's City and an owner
card's ZIP. The field stays exactly where it was on every frame, with its
focus, text and caret, and the street comes back into view above it. A
pick or hide in the list under the field typed in still doesn't scroll
the form, and the D04-7 cases are unchanged. Criteria 1 to 6 pass.
Criterion 7 needs the owner's phone (round 8's checklist, steps 4, 4a and
4b; 4b now expects City to stay put). No new defects. One observation
(R8d.1, not raised): the correction follows the part last edited, not the
focused field. QA's 19 new tests are in
`app/test/features/properties/address_suggestions_keyboard_qa_test.dart`.
See `docs/qa/sprint-04-report.md`, "Round 8d: D04-5 with D04-8's fix".

### S04-4 The map finds the property

Status: Done
Traces: O25 (the address's point), O17 and MAP-14 (groundwork: the property marker as a scene item, D25), D22, D21; S03-8 AC6 (where the map starts and the empty card), S03-29 AC20 ("Place on map"); carried-over item 16 (Q122, observation 251); optionally carried-over item 25 (observation 291); NFR-5; design 4.3, finding A5

As a landowner opening the Map tab for a property I haven't drawn yet, I
want the map to go to where the property is, so that I don't have to
scroll from the middle of Texas to find it.

**Acceptance criteria**

1. Given `mapStart(boundary:, features:, visible:, mapPoint:)`, then the
   first that applies is the camera: a readable boundary, fit its bounds;
   visible features with a shape, fit them (one point at zoom 17); with
   every feature hidden by the filters, every feature with a shape; the
   property's map point (placed or the address's), center on it at zoom 15
   (`propertyZoom`); nothing, Texas. Cases include a boundary this version
   can't read (falls through) and the filters hiding every feature. [unit]
2. Given the Map tab and "Place on map" (S03-29 AC20), then both start
   where `mapStart` says, except that "Place on map" starts at the placed
   point when there is one. `cameraTarget` and `PlaceOnMapScreen._start`'s
   own order are replaced. [widget, with the fake surface]
3. Given a property with only an address's point, or only a placed point,
   when the Map tab opens, then the camera centers on it at `propertyZoom`
   and the scene has one `SceneProperty` there (`approximate` true for the
   address's point only); a property with a boundary has none. [unit,
   widget]
4. Given the property marker on the map, then it is drawn above lines and
   below feature points, and takes no taps: a tap or long-press on it
   reaches the map (a long-press opens the new point form there). The
   legend lists "Property location" while the marker shows. [widget]
5. Given the empty card ("Put your property on the map"), then it shows only
   when the property has no boundary, no feature with a readable shape and
   no map point. It has "Draw boundary", "Place on map" and "Add a point",
   with "Add a point" last (D03-111), and the sentence "Or add the
   property's address in Edit property and pick a suggestion: the map will
   go there." *(Replaced on 2026-12-03 by S04-11, which removes this
   sentence, and S04-3 AC10, which shows a shorter one only while the
   lookup is available and there is signal.)* "Place on map" opens
   `/properties/<id>/place-on-map`. With
   every feature hidden by the filters there is no card, and the camera
   goes where it would with nothing hidden; QA's Q122 test
   (`map_filters_round13a_qa_test.dart`) changes with it. [widget]
6. Given the Map tab at its start, then the camera moves on its own only
   when: the property changes; the boundary is deleted (S03-12 AC7, as
   today); or the map point is set, moved or removed while the property
   has no boundary and no feature with a shape (for example "Place on map"
   saved from the card or from Property details), when it goes where
   `mapStart` now says. Adding, moving or deleting a feature never moves
   it. [widget]
7. Given the empty card with all three buttons, at 320 dp with 2.0x text in
   both themes, then nothing overflows, "Add a point" is whole on screen
   and the others are at most a scroll away, and the card passes
   `androidTapTargetGuideline` and `textContrastGuideline`. [widget]
8. *Optional: carried-over item 25.* Given "Go to my location"'s dot over a
   point feature, when the user taps the dot, then the tap reaches the
   point and opens its sheet, as a tap beside the dot does; the dot takes
   no taps. If this isn't built in the story's batch, the handoff says so,
   item 25 stays in the carried-over list and QA skips this criterion.
   [widget]

**Notes for the developer**

- Files: `core/domain/map/map_filter.dart` (`mapStart` beside or instead of
  `cameraTarget`), `core/map/map_surface.dart` (`propertyZoom` = 15 beside
  `pointZoom`), `core/map/map_scene.dart` (`SceneProperty`: `propertyId`,
  `name`, `point`, `approximate`; `MapScene.properties`, a list because
  MAP-14's overview will hold one per property), the surface's marker
  layer, `features/map/map_data.dart`, `map_screen.dart`, `legend_card.dart`
  and `features/properties/place_on_map_screen.dart`.
- The map point comes from S04-2's `propertyMapPoint`. With it from the
  boundary, the scene has no marker: the outline already shows the
  property.
- The marker's picture until S04-6: Q172. S04-6 draws it, and its legend
  row, with the fixed `propertyMarkerPicture` through `MapSymbolIcon`. The
  marker is not a `MapSymbol` and users can't change it (D26, design 4.6).
- D10: the route is in `core/app/app_routes.dart`
  (`AppRoutes.placeOnMap`). "Place on map"'s label is in
  `features/properties/property_texts.dart`; move it to a shared place in
  `core/` (or give the map its own constant with the same text) so
  `features/map/` imports nothing from `features/properties/`.
- AC6: today `_fitOnce` fits once per property. Keep that, and add the map
  point change as the one new reason to move, as `_refitWithoutBoundary`
  does for a deleted boundary.
- AC8 (item 25): the dot is `_MyLocationDot` in
  `core/map/surface/flutter_map_surface.dart`. Wrap it so it ignores
  pointers, as the marker in AC4 does, so the hit test finds the point
  under it. It fits here because the marker needs the same treatment.

**Handoff (developer)**

What changed:
- `core/domain/map/map_filter.dart`: `mapStart(boundary:, features:,
  visible:, mapPoint:)` returns a sealed `MapStart`:
  - `MapStartFit`, `MapStartFeaturePoint`, `MapStartPropertyPoint` or
    `MapStartTexas`;
  - with every feature hidden, it falls back to every feature with a
    shape (item 16).
  `cameraTarget` stays as its helper (bounds only). No screen calls it
  for the camera any more.
- `core/map/map_surface.dart`: `propertyZoom = 15` and
  `startMove(MapStart)`, the one place a start becomes a camera move.
- `core/map/map_scene.dart`: `SceneProperty` (`propertyId`, `name`,
  `point`, `approximate`) and `MapScene.properties`, a list. Every scene
  copy keeps it.
- The marker, `core/map/property_marker.dart`:
  - `PropertyMarker` is a white disc with a black outline and a house
    icon.
  - It is a stand-in until S04-6: `propertyMarkerIcon = Icons.home`
    stands where S04-6's fixed `propertyMarkerPicture` will go (Q172),
    and S04-6 replaces it with `MapSymbolIcon`.
  - The real surface draws it in its own `MarkerLayer`, between the lines
    and the points, inside `IgnorePointer`, with the semantics label
    "Property location, <name>".
- `features/map/map_data.dart`:
  - `mapPropertyPointProvider` reads the property's name and map point
    through `propertyMapPoint`.
  - `MapView` now has `start`, `propertyPoint` and `isEmpty` (which
    replaced `target`).
  - There is a marker only for a placed or address point with no readable
    boundary.
  - The legend gets `hasPropertyLocation`. `MapLegend.propertyLocation`
    and the "Property location" row are in `legend_card.dart`.
- `features/map/map_screen.dart`:
  - `_fitOnce` still fits once per property. It also moves when the
    property's map point is set, moved or removed and the start is the
    map point or Texas (AC6).
  - `_refitWithoutBoundary` uses the start.
  - The empty card shows when the start is Texas. It has "Draw boundary",
    "Place on map" and "Add a point" (still last), and the address
    sentence (`emptyMapAddressMessage`).
  - "Place on map" pushes `AppRoutes.placeOnMap`. Its label now lives in
    `core/app/property_labels.dart` (D10).
- `features/properties/place_on_map_screen.dart`: a placed point starts
  there at zoom 17, as in S03-29 AC20. Otherwise the screen starts at
  `startMove(mapStart(...))`, with the address's point as the map point.
  The old `_start` order is gone.
- AC8 (item 25) is built: the my-location dot is wrapped in
  `IgnorePointer` (key `my-location`). Item 25 can leave the carried-over
  list once QA passes it.
- QA's Q122 test (`map_filters_round13a_qa_test.dart`) now expects no
  card, and the camera fitted to every feature, as AC5 says. A comment
  there says why.
- In `map_overlays_layout_test.dart`, S03-8 AC6's 320 dp, 2.0x test now
  drags 2000 instead of 600 to scroll back to the card's title. The card
  is taller now, with the third button and the sentence. What it checks is
  unchanged.

Tests (45 new, 1 changed):
- `test/core/map/map_start_test.dart` (9: AC1, and the pure parts of AC3
  and AC4)
- `test/features/map/map_finds_property_test.dart` (26, fake surface: AC2,
  AC3, AC4's long-press and legend, AC5, AC6)
- `test/core/map/property_marker_surface_test.dart` (6, real surface: AC4's
  layer order, taps and long-press through the marker, the semantics label;
  AC8). The AC8 test fails with the `IgnorePointer` removed.
- `test/features/map/empty_card_layout_test.dart` (4: AC7 in both themes).
  - The layout runs on the real surface with Roboto.
  - The tap-target and contrast guidelines run on the fake surface, since
    the real one merges the credit into the map's node (observation 147).

Notes and assumptions:
- AC7: at 2.0x on 320 dp the address sentence is taller than the card's
  room. It can be scrolled to, and the card scrolls back to its title.
  "Add a point" is always whole, and the other two buttons are whole after
  one scroll.
- AC6: when a boundary is added, the marker goes and the camera stays.
  When the boundary is deleted, the camera goes where `mapStart` says (now
  possibly the map point).

Manual checks (for QA on a phone, with CI's debug APK):
1. On a property with no boundary and no features, use "Place on map" from
   the Map tab's card and Save. The map is at the point at about a mile
   across, the house marker shows, and the legend lists "Property
   location".
2. Long-press on the marker: the new point form opens there. Tap it: the
   map behaves as for a tap beside it.
3. Draw a boundary: the marker goes. Delete it: the map goes back to the
   marker.
4. "Go to my location" over a point feature: tap the blue dot, and the
   point's sheet opens.
5. With large text (Settings, Display size and text, largest) on a narrow
   phone, the card's "Add a point" is whole, and the other buttons and the
   sentence scroll into view.

**QA (round 2, 2026-12-03, on `d341256`)**

Done: AC1 to AC8 pass, with no defects (`docs/qa/sprint-04-report.md`,
"Round 2: S04-2, S04-4"). AC8 is built and passes, so carried-over item 25
can leave the list. QA added 5 tests in
`test/features/map/map_finds_property_qa_test.dart` (the property
changing; a map point set with every feature hidden by the filters; a
placed point this version can't read, on the Map tab and in "Place on
map"; the legend beside features). The developer's flags are accepted: the
AC7 sentence scrolling meets AC7 as written; the label in
`core/app/property_labels.dart` keeps D10; the drag of 2000 doesn't weaken
S03-8 AC6's test; the camera's moves match AC6. For the analyst and the
owner: offline, on a 360 x 640 phone at normal text size, the empty card
now opens with its title scrolled out of view, and its sentence speaks of
suggestions that only S04-3 brings (observations 1 and 2).

**Triage before release (analyst, 2026-12-03):** observations 1 and 2
become S04-11, which removes AC5's address sentence from the card and
keeps the title and the three buttons in view offline at 360 x 640 dp;
S04-3's AC10 brings a shorter sentence back only where suggestions can
work. AC5's sentence and AC7's note about it are replaced by S04-11's
criteria.

### S04-5 The property picker on the Map tab

Status: Done
Traces: USR-2 (the property switcher; one current property), D25 (one current property for the whole app; a change of property ends any tool), D10; O26's consequences (the map's picker comes in the same batch); MAP-14 (groundwork: the overview becomes a choice in this picker); S01-7 AC8 (Home's title and sheet); design 4.3, finding A6

As a landowner with several properties, I want to switch property from the
Map tab and have the map go there, so that I don't have to go back to Home
to look at another ranch.

**Acceptance criteria**

1. Given the property title with its dropdown arrow, then it is one widget
   in `core/widgets/`, used by Home and the Map tab, and Home looks and
   works as before. The layers test passes: `features/map/` imports nothing
   from `features/home/` or any other feature. [unit]
2. Given the Map tab with property A, when the user taps its title, then
   "Switch property" opens (`core/widgets/property_switcher_sheet.dart`);
   when they choose B, then B is current (`selectCurrentProperty`,
   `lastPropertyId`), Home shows B, and the camera goes where S04-4's
   `mapStart` says for B. [widget, with the fake surface]
3. Given a drawing, a shape edit, "Move" or "Point at the center of the map"
   running, then the Map tab's title is disabled (it doesn't open the
   sheet), as the legend button is. [widget]
4. Given "Move" running, the crosshair showing or a feature selected on the
   Map tab, when the current property changes by any route (this picker,
   Home's sheet, or a link such as a notification's `/home?propertyId=B`),
   then the move, the crosshair and the selection end, along with a
   drawing and a shape edit as today, and nothing is saved to A's feature.
   Start "Move" on A, switch to B from Home, and go back: the Map tab shows
   B with no tool running, and A's point is where it was. [widget]
5. Given the sheet from the Map tab, then "Add property" still opens the
   property form; with one property the sheet shows it and "Add property".
   [widget]
6. Given a 60-character property name, at 320 dp with 2.0x text in both
   themes, then the Map tab's title doesn't overflow (it ends in an
   ellipsis), its target is at least 48 dp, and the app bar passes
   `androidTapTargetGuideline` and `textContrastGuideline`. [widget]

**Notes for the developer**

- Move `_PropertyTitle` (`features/home/home_screen.dart`) to `core/widgets/`
  with an `enabled` flag; Home always passes true.
- The Map tab already follows the current property and fits once per
  property (`_fitOnce`), so choosing a property moves the camera with no
  new state (design 4.3).
- `_PropertyMapState.didUpdateWidget` ends the drawing and the edit on a
  change of property; add `_moving`, `_movedTo`, `_placingAtCenter` and
  `_selected`, and close an open feature sheet of the old property's. A
  "Move" save already in flight (`_moving?.id` checks) must not save to the
  old feature once the property has changed.
- D25: no screen keeps a property choice of its own. The overview of all
  properties ("All properties" as the sheet's first row on the Map tab) is
  MAP-14's, in the rest of Sprint 4.

**Handoff (developer)**

What changed:

- `core/widgets/property_title.dart` (new): `PropertyTitle(name:, enabled:)`
  is Home's old `_PropertyTitle` (the name with an ellipsis, the dropdown
  arrow, a 48 dp minimum height, a "Switch property" tap hint), plus an
  `enabled` flag. When it's off, the title doesn't open the sheet, its
  semantics say it is disabled, the arrow is dimmed, and the name keeps its
  color so it stays readable. `features/home/home_screen.dart` uses it with
  the default `enabled: true` and no longer has its own copy.
  `property_switcher_sheet.dart` was already in `core/widgets/` (S01-7), so
  only the title had to move.
- `features/map/map_screen.dart`:
  - The app bar title is `PropertyTitle`. It's enabled only when no
    drawing, shape edit, "Move" or crosshair is running, which is the same
    condition as the legend button. I left the legend button's own code
    alone to keep clear of S04-6.
  - `didUpdateWidget`: on a change of property, it now also clears
    `_moving`, `_movedTo`, `_placingAtCenter` and `_selected`, alongside the
    drawing and the edit as before. In a post-frame callback it then pops
    the Map tab's own navigator down to its page. That closes the old
    property's open feature sheet and its "Add to the map" sheet. Their
    callers get no result, and `_openFeature`'s `mounted` and `null` checks
    already cover that. It deliberately leaves the root navigator alone:
    "Switch property" lives there and pops itself.
  - `_confirmMove` records the property before "Move Feeder 4 here?" opens.
    After the dialog closes, it saves only if the same property is current
    and the same point is still being moved.
  - `_addPointAtMyLocation` records the property before asking for a fix. A
    fix that comes back after a change of property opens no form. This is a
    small extra beyond the ACs, in the same spirit as AC4: without it, the
    form for A's point would open over B.

Tests (`app/test/features/map/property_picker_test.dart`, 24 tests):

- AC1: a source check that the title is in `core/widgets/`, that Home and
  the Map tab both use it, and that Home has no copy. A layer check that
  `features/map/` imports no other feature and nothing from `home/`. A
  widget test that Home's title looks and works as before.
- AC2: choosing B from the Map tab's title. B becomes current
  (`lastPropertyId`), Home shows B, and the camera ends at
  `CenterOn(B's placed point, propertyZoom)`. Choosing A again fits A's
  boundary again.
- AC3: one test each for a drawing, a shape edit, "Move" and the crosshair.
  The title is disabled (both the widget and its semantics), and so is the
  legend button. Tapping the title opens nothing. After the tool's
  "Cancel", the title is enabled again.
- AC4: each tool (Move with a dragged point, the crosshair, a selection
  with its sheet open, a drawing with a point, a shape edit with a dragged
  vertex) is started on A, then B is made current. There are two routes
  for each: Home's "Switch property", and the link `/home?propertyId=B`.
  Back on the Map tab, B shows with no bar, no crosshair, no sheet, nothing
  selected, draggable or sketched, and the title is enabled. Switching back
  to A shows no tool either, and A's feeder and fence geometry are
  unchanged in the database. There is also "Move Feeder 4 here?" left open
  across a link switch (its "Move" saves nothing), and "Point at my
  location" with the fix arriving after the switch (no form, nothing
  saved).
  - I checked that the tests pin the fix. With the new `didUpdateWidget`
    lines removed, the six Move, crosshair and selection tests and the
    dialog test fail. With the my-location guard removed, its test fails.
- AC5: "Add property" from the Map tab's sheet opens the property form.
  With one property, the sheet has two rows: the property, checked, and
  "Add property".
- AC6: a 60-character name at 320 dp with 2.0x text, with Roboto loaded, in
  light and dark. There's no exception, the paragraph ends in an ellipsis,
  the title is at least 48 dp high and clear of the filter button, the app
  passes `androidTapTargetGuideline` and `textContrastGuideline`, and the
  title still opens the sheet.

How to verify by hand: open the Map tab, tap the title, and choose another
property; the map moves there. Start "Move" on a point, go to Home, switch
property, and come back: no tool is running.

Notes and assumptions:

- "Move Feeder 4 here?" and "Discard this drawing?" are dialogs on the
  root navigator, as before. A switch by link while one of them is open
  leaves it showing over Home. Whatever the user taps, nothing is saved,
  and the guards above make sure of that. Closing root dialogs
  automatically could also pop the switcher sheet itself, so I didn't. If
  QA or the owner wants these dialogs closed too, they would have to move
  onto the Map tab's navigator, which is a visible change: they would no
  longer cover the navigation bar.
- No packages added. No acceptance criteria changed.

Results (after the last code change): `flutter analyze`: no issues found. Full `flutter test`: 5454 passed, 13 skipped, 0 failed.

**QA (round 3, 2026-12-03, on `27a8da5`)**

Done: AC1 to AC6 pass, with no defects (`docs/qa/sprint-04-report.md`,
"Round 3: D04-1, D04-2, S04-5"). QA added 6 tests in
`app/test/features/map/property_picker_qa_test.dart` (choosing the current
property changes nothing; a selection ended by the Map tab's own picker,
back and forth; "Discard this drawing?" left open over Home by a link
saves and draws nothing with either button; the disabled title's contrast
in both themes). The decision to leave "Move Feeder 4 here?" and "Discard
this drawing?" open over Home after a link switch is accepted: only a link
can cause it, nothing is saved whatever the user taps, and closing root
routes blindly could close the switcher sheet. A tidier later fix is to
remove just that dialog's route on a change of property (round 3,
observation 2).

**Triage before release (analyst, 2026-12-03):** the decision is
confirmed for v0.3.1. The tidier fix joins carried-over item 3's rule for
forms and notification routes in the rest of Sprint 4 (out of scope
table).

### S04-6 Symbols: the picture library, the rule and the credits

Status: Done
Traces: O28 (the default pictures, second pass of 2026-12-03), O31 (the 115-picture library each symbol can later be changed to; every shipped picture credited), O32 (the "Licences" row and the Apache 2.0 text), D24 (`MapSymbol`, one domain rule from type and activity; partly replaced by D26), D26 (a symbol's picture is one pure function of the symbol, the property's choices and the library; the scene carries it; renderers never choose; permanent ids and names), D21, D6, D16, D17; MAP-2 (types with their own icons), MAP-13 (an "Other" feature shows its activity's icon; worded at the next re-export), NFR-5 (contrast); S03-8 AC5, S03-13 AC6, S03-20 AC3; design 4.4 and 4.6, finding A4

As a landowner looking at the map, I want each icon to look like the thing
it marks, and an "Other" point to show what kind of work it is for, so that
I can read the map at a glance.

O31 ships the whole library of 115 pictures in
`docs/design/map-symbol-library.json` (22 Material glyphs, 63 game-icons.net
paths on a 512 box, 30 Material Design Icons paths on a 24 box), with O28's
choices as each symbol's default. This story builds the library as
generated constants, the one rule from a symbol and a property's choices to
a picture (`SymbolChoices.pictureFor`), the path drawing, and the credits,
since every picture in the build is distributed whether chosen or not.
Every screen hands in `SymbolChoices.none` (every default); S04-9 stores
choices and replaces each `none`. The property marker is not a symbol: it
has one fixed picture (D26, Q172).

**Acceptance criteria**

1. Given `featureSymbol(type, activity)` in `core/domain/map/map_symbol.dart`,
   then each specific type gives its own symbol whatever the activity;
   "Other point", "Other line" and "Other area" give the activity's symbol,
   or `noActivity` with no activity. `MapSymbol` has one value per specific
   type, one per activity and `noActivity`, and no `property`. Each
   value's name is its type's or its activity's stored name (or
   `noActivity`), and no two are the same (D6). [unit]
2. Given the generated library (`core/domain/map/symbol_library_data.dart`)
   and `docs/design/map-symbol-library.json`, then:
   - the constants hold exactly the JSON's 115 pictures (id, label, set,
     and either the glyph's name or the box, paths, author and license) and
     each of its symbols' default and suggestions, default first;
   - every `MapSymbol` has a default and at least that one suggestion, and
     every id a symbol names is a picture in the library;
   - a test holds the list of the 115 ids shipped in v0.3.1 and fails if
     one is missing (adding pictures passes); every id matches
     `(material|game-icons|mdi):[a-z0-9_-]+`;
   - `app/tool/generate_symbol_library.dart` is committed, and running it
     again changes nothing.
   [unit]
3. Given each path picture, then every string holds only SVG path commands
   and numbers; the box is 512 for game-icons.net and 24 for Material
   Design Icons; its author and license are set. Every glyph picture's
   name, and `propertyMarkerPicture`'s (`home`), is a key of
   `materialGlyphs` in `core/map/feature_icons.dart`. [unit]
4. Given `SymbolChoices.pictureFor(symbol)`, then with `SymbolChoices.none`
   each symbol gives its O28 default (the table in the notes); a stored id
   the library has gives that picture, for any symbol, suggested or not; a
   stored id the library doesn't have ("game-icons:not-yet") gives the
   default; a choice for another symbol doesn't change this one; a stored
   name that is no `MapSymbol` ("someNewType") is kept and ignored; it never
   throws. [unit]
5. Given `buildMapScene(…, choices)`, then each `ScenePoint` carries
   `symbol` and `picture` beside `type`; with choices setting Feeder to
   `game-icons:barrel`, the feeder points' picture is the barrel and no
   other point's changes; `core/map/map_scene.dart` still imports no
   Flutter type. [unit]
6. Given the map's point discs, `FeatureBadge`, the filter sheet's chips,
   the legend and the feature form's Type list, then each draws through
   `MapSymbolIcon(picture)`, and none chooses a picture itself:
   - an "Other point" with Predator control shows the boar on the red disc
     in each;
   - each, given choices by hand (Feeder set to the barrel), shows the
     barrel;
   - each "Other" type in a list with no feature behind it shows Q173's
     picture;
   - S04-4's property marker and its legend row draw
     `propertyMarkerPicture`.
   [widget]
7. Given the legend, then each activity's row is a disc in its color with
   the activity's picture (what an "Other" feature of that activity looks
   like); "Other point" has no row of its own (`MapLegend.pointTypes`
   leaves it out); "No activity" is the gray disc with the pin. The form's
   Activity list and the filter sheet's activity chips show the same discs.
   The icon color keeps a contrast of at least 4.5:1 on each activity
   color and the gray (S03-8 AC5's test still passes). [unit, widget]
8. Given `MapSymbolIcon` with each of the 93 path pictures, at 24 and 32 dp
   in a color, then it paints that color inside the icon's box and
   nothing outside it (a pixel check on the host), without throwing; a
   glyph picture draws as `Icon` does. The scale is a constant per set:
   game-icons.net starts at 0.85, Material Design Icons at 1.0. [widget]
9. Given `symbolCredits()` in `core/domain/map/`, then it gives one line
   per set that has authors, from the pictures' own fields: "Map icons by
   Delapouite, Lorc, Caro Asercion, Sbed and Skoll, game-icons.net, CC BY
   3.0" and "Map icons by Pictogrammers, Material Design Icons, Apache
   2.0"; authors once each, most pictures first, ties by name, joined as
   "A", "A and B" or "A, B and C" (a unit test of the joining rule has one,
   two, three and five authors). A test fails unless every set, author and
   license in the library is in a line and every such set has a home link
   and a license link. About's "Data sources" ends with both lines, each
   with its two links, with no loading or failed state. [unit, widget]
10. Given About, then it has a "Licences" row, at least 48 dp high, after
    "Data sources", that opens Flutter's licenses page
    (`showLicensePage`); that page has an entry "Material Design Icons"
    whose text is the Apache License 2.0, read from a file bundled with
    the app, so it opens with no signal. [widget]
11. Given `path_parsing`, then it is added with `flutter pub add`, is
    published by flutter.dev, and is recorded in CLAUDE.md's stack table
    and the handoff. [manual]
12. Given the owner's phone, then each default picture is recognizable at
    the map's 32 dp disc in both themes, and the pictures of both path
    sets sit like the Material ones (each set's scale is adjusted if not).
    Recorded in the handoff and QA's device checklist. [manual, Needs
    device]

**Notes for the developer**

- O28's defaults (and the library's `default` for each symbol; Material
  names are Flutter's `Icons`). AC4's test checks this table:

  | Symbol | Default picture id |
  | --- | --- |
  | Feeder | `material:propane_tank` |
  | Water source | `game-icons:water-tank` |
  | Nest box or bird house | `game-icons:bird-house` |
  | Blind or stand | `game-icons:watchtower` |
  | Game camera | `game-icons:cctv-camera` |
  | Photo point | `material:photo_camera` |
  | Gate | `game-icons:ranch-gate` |
  | Spotlight route | `material:flashlight_on` |
  | Fence | `material:fence` |
  | Road | `game-icons:road` |
  | Food plot | `material:agriculture` |
  | Brush treatment | `game-icons:berry-bush` |
  | Burn unit | `game-icons:burning-forest` |
  | Pasture | `material:grass` |
  | Habitat control | `game-icons:tree-growth` |
  | Erosion control | `material:landslide` |
  | Predator control | `game-icons:boar` |
  | Supplemental water | `material:water_drop` |
  | Supplemental food | `game-icons:corn` |
  | Supplemental shelter | `material:holiday_village` |
  | Census | `game-icons:binoculars` |
  | No activity | `material:place` |
  | (S04-8) Trap | `game-icons:box-trap` |
  | (S04-8) Erosion structure | `game-icons:dam` |

  The property marker is not in the library: `propertyMarkerPicture` is a
  fixed glyph picture, Material `home` (Q172).
- Files (design 4.6, "The library is generated Dart constants"):
  - `core/domain/map/symbol_library.dart`, hand-written and pure: a sealed
    `SymbolPicture` (`id`, `label`, `set`) that is a glyph (the Material
    name, as text) or paths (`viewBox`, `paths`, `author`, `license`);
    `SymbolChoices` (one property's stored choices, symbol name to picture
    id, kept as read; `SymbolChoices.none`; `pictureFor`);
    `propertyMarkerPicture`; `symbolCredits()` (or beside it in
    `core/domain/map/`).
  - `core/domain/map/symbol_library_data.dart`, generated by
    `app/tool/generate_symbol_library.dart` from
    `docs/design/map-symbol-library.json` and committed. Not named
    `.g.dart`, since `analysis_options.yaml` excludes those from analysis
    and this file should be analyzed. The pure-domain test covers both
    files.
  - `core/map/feature_icons.dart`: `const materialGlyphs = {'propane_tank':
    Icons.propane_tank, …}` (constant `IconData`, so icon tree shaking
    works); `featureIcon(type)` goes.
  - `core/map/map_symbol_icon.dart`: `MapSymbolIcon(picture, size,
    color)`, which draws a `SymbolPicture` and knows nothing of symbols,
    properties or providers.
  - `core/map/map_scene.dart` (`ScenePoint.symbol`, `ScenePoint.picture`,
    `buildMapScene`'s `choices`), and the five renderers.
- Not built (design 4.6): the `symbolPicture(MapSymbol)` switch and
  `core/map/symbol_paths.dart`. Which picture a symbol shows is the
  domain's rule; renderers draw the picture they are given (D26).
- The path drawing (design 4.4): `MapSymbolIcon` builds each picture's
  `Path` once (cache it by id), parsing each string on its own with
  `writeSvgPathDataToPath` (some start with a relative `m`, which counts
  from 0,0 only at the start of a parse), and paints it scaled from its box
  (512 or 24) to the icon's size, times its set's scale, centered, in the
  icon's color with the default nonzero fill. The painter doesn't clip:
  three pictures (`game-icons:oak`, `game-icons:treehouse`,
  `game-icons:wildfires`) reach up to 2.3% past their box by
  `Path.getBounds`, which may count control points, so AC8's pixel test
  runs every picture and the scale keeps them inside the icon's box. No SVG
  package and no icon font file.
- `SymbolChoices.none` is handed in by every screen in this story; S04-9
  replaces each one in `lib/features/` and a test there scans for it. The
  feature form, the feature sheet and the log's location picker
  (`features/log/map_location_picker.dart`) use it too.
- The library's `symbols` also holds `trap` and `erosionStructure`, which
  join `MapSymbol` with their types in S04-8. So AC2 asks that every
  `MapSymbol` is in the library, not the reverse, and the generator writes
  every symbol of the file.
- Credits (design 4.6, "Credits"): the set's home and license links are a
  small hand-written table by set: game-icons.net, `https://game-icons.net/`
  and `https://creativecommons.org/licenses/by/3.0/`; Material Design Icons,
  `https://pictogrammers.com/library/mdi/` and
  `https://www.apache.org/licenses/LICENSE-2.0`. The Material glyphs' set
  ("Material icons (in Flutter)") has no authors in the library and gets
  no line; Flutter's own license entries cover it. The rows look like
  About's other source rows (`_SourceRow`), with no "Retrieved" date.
- The "Licences" row (O32): register the license's text with
  `LicenseRegistry.addLicense` once, as a `LicenseEntryWithLineBreaks`
  named "Material Design Icons", reading a bundled text file (about 11 KB,
  for example `assets/licenses/material-design-icons-apache-2.0.txt`) only
  when the page asks for it. The text is the Apache License 2.0 as
  published at `https://www.apache.org/licenses/LICENSE-2.0.txt`,
  unchanged; if the cloud machine can't fetch it, copy the identical text
  from an Apache-2.0 package's `LICENSE` in the pub cache and say which in
  the handoff. Register it where both `main.dart` and the test app's setup
  reach it, so registering twice can't happen. `showLicensePage` takes the
  app's name and version from `about_texts.dart` and `app_version.dart`.
  The page also lists the packages' own licenses, which Flutter collects.
- The scene names each point by its symbol and carries its picture (D24,
  D26); D21 stands. The report (RPT-6) will draw the scene's pictures,
  reading the same path text with the same parser (`pdf` depends on
  `path_parsing`).
- The existing accessibility tests of the legend, the filter sheet, the
  form and About must still pass.

**Handoff (developer)**

Built on `sprint-04` at d341256. Not committed.

What changed:

- **Symbols and the rule.** `core/domain/map/map_symbol.dart` holds `MapSymbol` (22 values), `featureSymbol(type, activity)` and `activitySymbol(activity)`. `core/domain/map/symbol_library.dart` holds the sealed `SymbolPicture` (`GlyphPicture`, `PathPicture` with `viewBox`, `paths`, `author`, `license`), `SymbolSuggestions`, `SymbolChoices` (`none`, `pictureFor`, compared by value), `defaultPictureOf` and `propertyMarkerPicture` (Material `home`, outside the library).
- **The library is generated.** `app/tool/generate_symbol_library.dart` writes `core/domain/map/symbol_library_data.dart` from `docs/design/map-symbol-library.json`: 115 pictures and 24 symbols, in the JSON's order, including S04-8's `trap` and `erosionStructure`. The file carries `// dart format off`, so the formatter leaves it alone. To regenerate, run `dart run tool/generate_symbol_library.dart` from `app/`. Running it again gives the same file (md5 3c298f9d…).
- **The JSON's keys.** The JSON's renamed keys (`license`, `activityColor`) are followed, so the field is `PathPicture.license`.
- **Credits.** `core/domain/map/symbol_credits.dart` holds `symbolCredits()`, `joinNames()` and the links table for each set.
- **Drawing.** `core/map/map_symbol_icon.dart` holds:
  - `MapSymbolIcon(picture, size, color, semanticLabel)`. A glyph draws as `Icon`. A path is parsed one string at a time with `path_parsing`, cached by id, and scaled from its box, times its set's scale, centered, with no clip.
  - The scales: `gameIconsScale = 0.85` and `materialDesignIconsScale = 1.0`.
  - `SymbolDisc`, which `FeatureBadge` now uses.
- **`feature_icons.dart`** now holds only `materialGlyphs`: the 22 glyphs plus `home`, as constant `IconData`. `featureIcon` is gone.
- **The scene.** `ScenePoint` gains `symbol` and `picture`, and `buildMapScene(..., choices)` defaults to `SymbolChoices.none`.
- **Every renderer now draws the picture it is given:**
  - the surface's `_PointDisc`;
  - `FeatureBadge(picture:, activity:)`;
  - the filter sheet (`choices` is required);
  - `MapLegendCard` (`choices` is required);
  - the feature form's Type and Activity lists;
  - `PropertyMarker`, which draws `propertyMarkerPicture` (S04-4's `propertyMarkerIcon` is gone).
- **The legend.** `ActivitySwatch` now draws the activity's picture on its disc, used by the legend, the chips and the form. `MapLegend.pointTypes` leaves out "Other point" (AC7).
- **`SymbolChoices.none` is handed in at:**
  - `features/map/map_data.dart` (carried on `MapView.choices` to the filter sheet, the legend and `movingScenePoint`);
  - `features/properties/place_on_map_screen.dart`;
  - `features/map/feature_sheet.dart`;
  - `features/log/map_location_picker.dart`;
  - `FeatureFormScreen`'s new optional `symbolChoices` parameter (default `SymbolChoices.none`), so a test can hand choices in by hand (AC6).

  S04-9 replaces each of these.
- **About.** "Data sources" ends with the two credit rows. Each is a `_SourceRow` with its two links and no date. They are built from the library, so there is no loading or failed state.
- **The "Licenses" row.** It is spelled the American way (O34), and `licensesLabel` is in `about_texts.dart`. It is 48 dp high, comes after Data sources, and opens `showLicensePage` with the app's name and version.
- **License registration.** `core/app/app_licenses.dart` holds `registerAppLicenses()` and `appLicenses()`:
  - `registerAppLicenses()` is idempotent. `main()` calls it, and so does the row before it opens the page, which is how widget tests reach it.
  - The text is read lazily from `assets/licenses/material-design-icons-apache-2.0.txt` (the asset folder is declared in `pubspec.yaml`).
  - That file was fetched directly from https://www.apache.org/licenses/LICENSE-2.0.txt, unchanged: 11358 bytes, md5 3b83ef96387f14655fc854ddc3c6bd57.
- **Package.** `path_parsing` 1.1.0 was added with `flutter pub add` (verified publisher flutter.dev) and recorded in CLAUDE.md's stack table (AC11).

New tests (49), named `S04-6 ACn: ...`:

- `test/core/domain/map/map_symbol_test.dart` (AC1).
- `test/core/domain/map/symbol_library_test.dart` (AC2 to AC4). It checks:
  - JSON against constants, field by field;
  - the 115 ids shipped in v0.3.1;
  - generator output against the committed file;
  - path text, boxes, authors and licenses;
  - O28's defaults table;
  - `pictureFor`'s fallbacks and that it never throws.
- `test/core/domain/map/symbol_credits_test.dart` (AC9): `joinNames` with 1, 2, 3 and 5 names, the exact two lines, coverage and links, and ordering.
- `test/core/map/map_scene_symbols_test.dart` (AC5): the barrel changes only the feeders, and the scene and library files import no Flutter.
- `test/core/map/map_symbol_icon_test.dart` (AC8):
  - A pixel check of all 93 path pictures at 24 and 32 dp, through `toImage` with a 12 dp margin. Nothing is painted outside the box, solid pixels are the icon's color, and each covers at least 4% of its box.
  - A glyph draws as `Icon`.
  - The scale constants.
  - I checked the pixel test catches a picture drawn too large: with game-icons' scale at 1.05, it fails on `game-icons:nest-birds`.
- `test/features/map/map_symbols_test.dart` (AC6, AC7). For each renderer: the real flutter_map surface, `FeatureBadge`, the filter sheet, the legend, and the form's Type and Activity lists. It checks:
  - the boar on the red disc;
  - the barrel when choices are handed in by hand;
  - Q173's pin for "Other" types;
  - `propertyMarkerPicture` on the marker and its legend row;
  - the same activity discs in the legend, the chips and the form;
  - no "Other point" legend row;
  - contrast of at least 4.5:1.
- `test/features/settings/about_symbols_test.dart` (AC9 and AC10 on About):
  - the credits end Data sources, and their links open;
  - the credits still show when every data file fails;
  - the Licenses row's height and position;
  - the page lists "Material Design Icons" once;
  - the entry's text equals the bundled file.

Existing tests changed by this story (none weakened):

- `feature_icons_test.dart`: S03-8 AC5's "17 distinct icons" becomes "14 specific types, 14 symbols and 14 default pictures". The "Other" types now show their activity's picture (MAP-13).
- ScenePoint constructors in three surface tests gain `symbol` and `picture`.
- `FeatureBadge.type` checks become `.picture` checks in `feature_sheet_test` and `map_location_test`.
- In `map_filters_test` and `map_filters_round13a_qa_test`:
  - `find.byIcon(featureIcon(...))` becomes `findDefaultPicture(...)` (in `test/support/symbol_finders.dart`);
  - the legend no longer has an otherPoint row (AC7), and the test now checks the windmill's picture on its activity's row.
- S03-20 AC3's About lists (`about_screen_test`, `about_screen_qa_round10a_test`) now expect the two credit rows, their 4 links and the "Licenses" row at the end. The QA test's bundled links go from 14 to 18, so its 2.0x text and accessibility pass covers the new links too.

Results, after the last change:

- `flutter analyze`: No issues found.
- `flutter test` (full suite): All tests passed, +5477 ~17 (17 skipped, as before).
- `build_runner`: nothing to regenerate.

Deferred, assumed, for QA:

- **AC6, the form's Type list.** It draws the bare picture (no disc), as the Type list did before, so "the boar on the red disc" there shows as the boar. The red disc with the boar shows in the form's Activity list.
- **AC11 (manual), recorded here.** `path_parsing` was added with `flutter pub add path_parsing` (^1.1.0, lock 1.1.0). Its publisher on pub.dev is flutter.dev. It is recorded in CLAUDE.md's stack table.
- **AC12 (manual, needs device): plan for QA's device checklist.**
  - On the phone, light and dark theme, open the Map with one feature of each type, and an "Other point" for each activity and for none.
  - Check each default picture is recognizable on the 32 dp disc, and that game-icons and MDI pictures sit like the Material glyphs.
  - If a set looks too large or small, adjust `gameIconsScale` or `materialDesignIconsScale` in `core/map/map_symbol_icon.dart` (AC8's pixel test guards the box).
  - From the pixel test, the lightest pictures are `game-icons:road` (a default; about 7% of its box) and `game-icons:crosshair` (about 8%). Check Road first.

**QA (round 4, 2026-12-03, on `7ca06c2`)**

Done: AC1 to AC11 pass, with no defects; AC12 needs the owner's phone
(`docs/qa/sprint-04-report.md`, "Round 4: S04-6", with the device
checklist, Road first). The merge resolution in the form's Activity items
is correct: D04-2's tests and AC6 and AC7's form tests all pass. QA added
16 tests in `app/test/features/map/map_symbols_qa_test.dart` (the moving
point's picture; an activity's and "No activity"'s choice reaching every
renderer alike; the map screen end to end; library edge cases; credits
for a new author; the license file's sha256). For S04-9 (observation 1):
the form's routes in `app.dart` and `buildMapScene` rely on a defaulted
`SymbolChoices.none`, which a scan for the literal won't find; make the
choices required or read them inside.

### S04-7 The feature form's activity list

Status: Done (D04-3, from the triage before release, below: Done in QA round 7b with D04-4's fix)
Traces: O26 (the plan's activities first, then the others behind "Show all activities", and "No activity"; nothing hidden for good), MAP-4 (a feature's activity, or "No activity"), PLN-12 (the plan's activities are those its practices cover), NFR-15 and O18 (an activity outside the plan is advice, never a block); S03-9 AC5; design 4.4, finding A7

As a landowner marking a feeder on the map, I want the form to offer my
plan's activities first, so that I pick the right one quickly, and can
still choose any activity for work the plan doesn't cover yet.

**Acceptance criteria**

1. Given `featureActivityChoices(plans, today, selected:)` in
   `core/domain/map/feature_form.dart`, then `planned` is the activities of
   the practices of `plans.forYear(today.year, today)` that apply this
   year, each once, in the activities' order; `others` is the rest; and
   `hasPlan` says whether such a plan has a practice. Cases: a plan
   covering three activities; a plan covering all seven (no others); no
   plan in effect; a plan with no practice this year; a plan version that
   takes effect later this year (the one in effect today counts); a
   selected activity outside the plan (listed with the plan's, in the
   activities' order, and marked as outside it); no selection.
   For the same `today`, its plan is the one `featurePracticeChoices`
   reads. [unit]
2. Given a plan covering three activities, then the form's Activity list
   shows those three, then "No activity", and under the field a "Show all
   activities" button at least 48 dp high; tapping it adds the other four
   (after the plan's, in the activities' order) for the rest of that form,
   and the button goes. [widget]
3. Given no plan in effect, or a plan with no practice this year, then the
   list shows all seven and "No activity", and there is no button. A plan
   covering all seven shows no button either. [widget]
4. Given an edited feature whose stored activity isn't in this year's plan,
   or a type whose preset activity isn't (a Feeder on a plan with no
   supplemental food), then that activity is in the list, selected and
   labeled "Supplemental food (not in this year's plan)", and Save stores
   it with no warning dialog. Nothing blocks. The marking is read in full,
   wrapped, in the closed field and in the open menu (worded by the
   triage before release, after D04-2). [widget]
5. Given an activity chosen from the list, including one added by "Show
   all activities", then the Practice list offers that activity's
   practices, as S03-9 AC5 has it. [widget]
6. Given the form with the button and a marked activity, at 320 dp with
   2.0x text in both themes, then nothing overflows and the form passes
   `androidTapTargetGuideline` and `textContrastGuideline`. [widget]

**Notes for the developer**

- `FeatureActivityChoices` holds `planned`, `others` and `hasPlan`, and
  says which activity is outside the plan. A dropdown can't hold an item
  that expands it, so "Show all activities" sits under the field (design
  4.4). The dropdown must always contain its current value.
- Not the Map tab's year filter: that is about logged work, and features
  aren't tied to plan versions (map.md 3.5).
- The filter sheet's activity chips keep all seven.
- The marking is wording only, never an error color or a block.
- "No activity" is last in every case, with or without a plan, which
  changes S03-9 AC5's order (it was first). Noted by the triage before
  release (QA round 1's flag 1).

**Handoff (developer)**

Built on 2026-12-03, before S04-6, so each row keeps today's color swatch
(build order); S04-6 swaps in the activity discs.

*What changed*

- `app/lib/core/domain/map/feature_form.dart`: `FeatureActivityChoices`
  (`planned`, `others`, `hasPlan`, plus `outsidePlan`, the selected
  activity when it isn't in the plan; `listed`, the plan's with that one in
  the activities' order; `offersShowAll`; `isOutsidePlan`),
  `featureActivityChoices(plans, today, selected:)`, which reads
  `plans.forYear(today.year, today)` exactly as `featurePracticeChoices`
  does, and `outsidePlanActivityLabel` ("Supplemental food (not in this
  year's plan)").
- `app/lib/features/map/feature_form_screen.dart`: the Activity list shows
  `listed`, then (with no plan, or after "Show all activities") `others`,
  then "No activity". "Show all activities" is a `TextButton` under the
  field (48 dp, key `feature-show-all-activities`), shown when a plan
  doesn't cover every activity; tapping it sets a flag for the rest of the
  form. The current activity outside the plan is labeled with
  `outsidePlanActivityLabel`; nothing else changes about it (no error color,
  no dialog, Save as before). `FeatureFormTexts.showAllActivities` holds
  the button's text.

*Tests* (23 new, 1 changed):

- `app/test/core/domain/map/feature_activity_choices_test.dart` (12): AC1's
  cases (three activities; all seven; no plan in effect, including a draft
  and a plan whose years ended; no practice this year; a version taking
  effect later this year, before and after; a selected activity outside the
  plan; no selection), and that the plan is the one
  `featurePracticeChoices` reads.
- `app/test/features/map/feature_activity_list_test.dart` (11): AC2 (the
  list, the button's size and place, what it adds and that it stays for the
  rest of the form), AC3 (no plan, no practice this year, all seven), AC4
  (an edited feature's stored activity and a Feeder's preset, both marked,
  selected and saved with no dialog and no error text), AC5 (a planned
  activity's practices, and one added by "Show all activities"), AC6 (320
  dp, 2.0x text, Roboto, light and dark: no overflow, the menu opens, the
  button is whole and 48 dp, and both guidelines pass before and after
  "Show all activities").
- Changed: `app/test/features/map/add_point_test.dart`, S03-9 AC5's "Activity
  offers 'No activity' ... then the 7 activities". With no plan it now
  expects the seven, then "No activity" (renamed to say S04-7 AC3). The
  color checks are unchanged.

*Choices to check (QA, analyst)*

1. "No activity" is last in every case, including with no plan (AC3 says
   "all seven and 'No activity'" without an order). Before, it was first.
   The list now has the same order with or without a plan.
2. After "Show all activities", the four others come after the plan's and
   before "No activity" ("after the plan's", AC2).
3. Only the current activity is marked "(not in this year's plan)" (design
   4.4: "the current value"). The others "Show all activities" adds aren't
   marked until one is chosen, which keeps the list short at 2.0x text.
4. If the user moves from an activity outside the plan to a planned one, the
   outside one goes back behind "Show all activities", unless it was already
   tapped.
5. As AC5 has it, an activity added by "Show all activities" has no
   practices in this year's plan, so its Practice list is "None" only.

No `[manual]` criteria. QA may want to see the button and a marked
activity on the phone.

**QA note (round 1, 2026-12-03, at `99e10c0`):** Failed QA: D04-2
(major). AC1, AC2, AC3, AC5 and AC6 pass; AC4 fails: the marked label has
`TextOverflow.ellipsis` on one line, so "(not in this year's plan)" is cut
off in the field and the menu at 320 and 360 dp at any text size, and
mostly at 411 dp ("Supplemental shelter (not in t…" at 360 dp 1.0x,
"Supplemental sh…" at 2.0x). The fix (wrap the marked item, or show the
marking as helper text under the field) is for the analyst and developer
to choose; AC4 should then say where the marking is read. The flagged
choices are accepted: "No activity" last (design 4.4, O26; S03-9 AC5's
order changes, which the analyst may note) and the changed S03-9 AC5 test
(order only; the swatch checks stay). See `docs/qa/sprint-04-report.md`,
"Round 1".

**Fixes for QA round 1 (developer, 2026-12-03, on `adb4f40`)**

- **D04-2:** the Activity field's items now wrap instead of being cut off.
  The text has no ellipsis, `itemHeight` is null (each item as tall as its
  text, at least 48 dp) and the field isn't dense, because a dense field
  fixes its height to one line. So "(not in this year's plan)" is read in
  full in the closed field and in the open menu. At 320 dp and 2.0x text,
  "Supplemental shelter (not in this year's plan)" takes 4 lines in the
  field and 3 in the menu. The wording, the "Texts and labels" row and
  Save are unchanged, and nothing blocks (NFR-15). File:
  `app/lib/features/map/feature_form_screen.dart`.
- **Side effect:** the Activity field is a little taller than before for a
  one-line label, because it is no longer dense. Labels too long for one
  line (for example "Supplemental shelter" at 2.0x) now wrap rather than
  ending in "…".
- **For the analyst:** AC4 could now say where the marking is read: in the
  field and in the menu, wrapped.
- **Tests:**
  - QA's three `QA S04-7 AC4 D04-2: …` tests (360 dp 1.0x, 411 dp 1.3x,
    320 dp 2.0x) in `app/test/features/map/feature_activity_list_qa_test.dart`
    now run and pass. QA's `QA S04-7 AC4: today, the marked label in the
    field is cut off …` is deleted.
  - New: `S04-7 AC4 D04-2: at 320 dp and 2.0x text (light/dark) …` in
    `app/test/features/map/feature_activity_list_test.dart`. In both the
    closed field and the open menu, it checks the whole label, no
    ellipsis and no line limit, that the text is wider than its box on one
    line and so wraps onto several, and that it sits inside the screen and
    inside the field's frame. It found the dense field's 32 dp clipping,
    which `didExceedMaxLines` alone doesn't report.
- **Results:** `flutter analyze` reports no issues. The full `flutter test`
  run passed: 5330 passed, 13 skipped, 0 failed.

**QA (round 3, 2026-12-03, on `27a8da5`)**

Done: D04-2 is fixed and AC1 to AC6 pass (`docs/qa/sprint-04-report.md`,
"Round 3: D04-1, D04-2, S04-5"). QA's three D04-2 tests run and pass, and
the developer's new test checks the wrapped label in the closed field and
the open menu at 320 dp and 2.0x in both themes. Nothing else on the form
broke (no overflow; the guidelines pass), but the Activity field is now
24 dp taller than the Type and Practice fields for a one-line label (80
against 56 dp at 1.0x), because the items' padding also applies to the
closed field: cosmetic, observation 1 of round 3, with a suggested
`selectedItemBuilder`. The analyst may still amend AC4 to say the marking
is read wrapped in the field and the menu.

**D04-3 The Activity field is taller than the fields beside it** (from
the analyst's triage before release, 2026-12-03)

Status: Done (D04-4 fixed; QA round 7b)
Source: QA round 3's observation 1 and round 4's observation 4, a side
effect of D04-2's fix. Severity: minor (cosmetic). Every new feature
passes through this form, so a user of v0.3.1 sees it each time: the
Activity field is 80 dp beside the Type and Practice fields' 56 dp at
1.0x text, for a one-line label.

1. Given the feature form at 360 x 640 dp and 1.0x text with Roboto, with
   an activity whose label fits on one line ("Supplemental food", "No
   activity"), then the closed Activity field's frame (`InputDecorator`)
   is as tall as the Type field's and the Practice field's, within 2 dp.
   [widget]
2. Given the marked label "Supplemental shelter (not in this year's
   plan)" at 360 dp and 1.0x text, and at 320 dp and 2.0x text, in both
   themes, then it is still read in full, wrapped, inside the closed
   field's frame, with no ellipsis and no line limit (D04-2's tests pass
   unchanged), and the field is taller than the Type field by no more than
   the label's lines after the first (within 2 dp). [widget]
3. Given the open Activity menu, then its items are as before: at least
   48 dp, wrapped, with their padding (D04-2's menu checks pass
   unchanged). [widget]
4. Given the form at 320 dp with 2.0x text in both themes, then nothing
   overflows and it passes `androidTapTargetGuideline` and
   `textContrastGuideline` (S04-7 AC6's tests pass unchanged). [widget]

*Notes for the developer:* QA's suggestion is a `selectedItemBuilder` that
builds the closed field's item without the menu items' 8 dp vertical
padding (the same swatch and `Expanded` text, no ellipsis), keeping
`itemHeight: null`. By QA's measure that brings 80 dp to about 64; the
other 8 dp is the non-dense decoration's padding, which the Activity
field's `contentPadding` can match to the Type field's (the Type field
is dense with `itemHeight: 56`; a dense Activity field clipped wrapped
labels, D04-2). File: `app/lib/features/map/feature_form_screen.dart`.
Round 3's field measure (each field's `InputDecorator` height) is the
model for the tests. No text, order or behavior changes. If criterion 1
can't be met without breaking criterion 2, stop and say so in the
handoff.

*Handoff (developer, 2026-12-03, on `29d9947`)*

- **What changed:** the Activity field has a `selectedItemBuilder` that
  builds the closed field's row without the menu items' 8 dp vertical
  padding and without `DropdownMenuItem`'s 48 dp minimum: the same
  swatch (24 dp) and `Expanded` label, no ellipsis, no line limit.
  `itemHeight` stays null and the field stays not dense (D04-2). The menu's
  items are unchanged (8 dp padding, at least 48 dp, wrapped). The row is
  built by one local function, `activityRow`, used by both the items and
  the closed field, so the two can't drift apart. No `contentPadding`
  change was needed: the field's frame is the same 56 dp as the Type
  field's once the item's padding and minimum are gone (the "other 8 dp"
  in the note was `DropdownMenuItem`'s 48 dp minimum, not the
  decoration). No text, order or behavior changed. File:
  `app/lib/features/map/feature_form_screen.dart`.
- **Measured** (each field's `InputDecorator`, Roboto, an edited "Other
  point" on a plan covering three activities):

  | Phone, text, Activity | Type | Practice | Activity before | Activity now |
  | --- | --- | --- | --- | --- |
  | 360 dp, 1.0x, "Supplemental food" | 56 | 56 | 80 | 56 |
  | 360 dp, 1.0x, "No activity" | 56 | 56 | 80 | 56 |
  | 360 dp, 1.0x, marked shelter (2 lines of 24) | 56 | | 96 | 80 (56 + 24) |
  | 320 dp, 2.0x, marked shelter (4 lines of 48) | 80 | | 240 | 224 (80 + 144) |

- **Tests:** `app/test/features/map/activity_field_height_test.dart` (8
  new): AC1 ("Supplemental food" and "No activity" at 360 x 640 dp, 1.0x:
  the Activity frame within 2 dp of the Type and Practice frames); AC2
  (the marked label at 360 dp 1.0x and 320 dp 2.0x, light and dark: the
  whole label, no ellipsis or line limit, more than one line, inside the
  frame and the screen, and the frame taller than the Type field's by no
  more than the label's height past its first line, plus 2 dp); AC3 (the
  open menu at 360 dp 1.0x and 320 dp 2.0x: every item in view at least
  48 dp with its 8 dp vertical `Padding`, the marked item wrapped with 8 dp
  above and below its text, and no `DropdownMenuItem` left in the closed
  field). All 8 fail on `29d9947` without the fix (80 against 56; 96
  against at most 82; 240 against at most 226; the closed field held a
  menu item). AC2 and AC3's "unchanged" parts and AC4 are D04-2's and
  S04-7 AC6's tests, which pass unchanged:
  `feature_activity_list_test.dart`, `feature_activity_list_qa_test.dart`,
  and `add_point_test.dart`, `map_symbols_test.dart` and
  `map_symbols_qa_test.dart` (which read the items, not the closed field).
- **For QA:** the closed field is an `IndexedStack` of every entry's row,
  so it is as tall as the tallest row in the list, not only the chosen
  one. At 1.0x on 360 dp every unmarked label fits one line, and the marked
  label is the only one marked, so the criteria hold. At 2.0x on 320 dp
  the unmarked labels wrap to two lines, so a one-line choice there is
  still a two-line field (about 128 dp by the same arithmetic, down from
  QA's 144; not measured, and not in the criteria).
- **Results:** see S04-11's handoff (one batch, one run).

*QA note (round 7, 2026-12-03, at `da5c3a5`)*

Failed QA: D04-4 (minor, cosmetic). Criteria 2, 3 and 4 pass, and
criterion 1 passes as written at 360 x 640 dp and 1.0x text (the
developer's two tests, and QA's for a marked choice changed to
"Supplemental food", with and without "Show all activities", and for
every entry with no plan). It fails criterion 1's intent with larger
text: the closed field takes the height of the tallest entry in the list,
so once another entry wraps, a one-line choice sits in a two-line field.
At 2.0x text on 360 x 640 and 393 x 851 dp phones, "No activity" or
"Census counts" is 128 dp beside the Type field's 80 (round 3 measured
144). It also happens at 2.0x on 411 dp with no plan, at 1.5x on 320 dp
(104 against 68), and at 1.3x on 320 dp with no plan (94 against 63).
Every size from 1.0x to 1.5x on 360 and 393 dp is within 2 dp. Criterion
1 names one size and doesn't exclude the others, and the code's comment
promises the same height at any size, so QA raises it rather than accept
it. The case the developer flagged, a short choice beside a marked label,
can't happen: the marking follows the choice, so it goes when another
activity is chosen. Suggested fix (not tried by QA): `selectedItemBuilder`
builds the chosen entry's row and an empty box for the others. QA's five
skipped `QA D04-3 AC1 D04-4: …` tests in
`app/test/features/map/activity_field_height_qa_test.dart` should then
run and pass; delete the `QA D04-3 today (D04-4): …` test. If the analyst
limits criterion 1 to 1.0x text instead, D04-3 passes as it is. See
`docs/qa/sprint-04-report.md`, "Round 7: D04-3, S04-11".

*Fix for QA round 7 (developer, 2026-12-03, on `bc28c1d`)*

- **D04-4:** the Activity field's `selectedItemBuilder` now builds
  `activityRow` for the chosen entry only and `SizedBox.shrink()` for
  every other entry. The list stays as long as the items, as the dropdown
  requires. The closed field stacks all of them and takes the tallest
  one's height, so now only the chosen row counts. The chosen entry is
  `_activity`: the field's key follows it (`feature-activity-<name>`), so
  it is always the field's value. The menu's items, `itemHeight: null`,
  `isDense: false` and D04-2's wrapping are unchanged. The code's comment
  now says "at any text size" and gives the reason (D04-4). File:
  `app/lib/features/map/feature_form_screen.dart`. No text, order or
  behavior changed.
- **Semantics and the menu:** the closed field held and read every
  entry's row before, though only the chosen one was on stage. Now it
  holds only the chosen row's texts. Its semantics node and the nodes
  under it name the chosen entry and no other one. The open menu lists
  every entry, each at least 48 dp, built from `items` as before.
- **Tests:**
  - QA's five `QA D04-3 AC1 D04-4: …` tests in
    `app/test/features/map/activity_field_height_qa_test.dart` run
    without `skip` and pass, unchanged:
    - 360 x 640 dp, 2.0x;
    - 393 x 851 dp, 2.0x, no plan;
    - 411 x 891 dp, 2.0x, no plan;
    - 320 x 568 dp, 1.5x;
    - 320 x 568 dp, 1.3x, no plan.
    `QA D04-3 today (D04-4): …` is deleted. Only comments changed in the
    file's header and the group's note, so they describe the fix.
  - New, in `app/test/features/map/activity_field_height_test.dart`:
    `D04-4: at 360 x 640 dp and 2.0x text, the closed field holds and
    reads only the chosen entry; the menu still lists every entry; a
    choice from it shows in the field at its own height`. It checks:
    - with "No activity" chosen, the field's only entry text and what its
      semantics read; its height equals Type's (within 2 dp);
    - the open menu lists all four entries, each at least 48 dp;
    - choosing "Supplemental food" (two lines at 2.0x) shows it alone,
      with the field taller than Type by its second line only;
    - choosing "Census counts" brings the field back to Type's height.
  - These six tests all fail on `bc28c1d` without the fix.
  - D04-3's other tests, D04-2's tests and S04-7 AC6's tests pass
    unchanged.
- **Results:** `flutter analyze`: no issues. Full `flutter test`: all
  tests passed, 5760 passed, 13 skipped, 0 failed.

*QA note (round 7b, 2026-12-03, at `3ebb18e`)*

Done: D04-4 is fixed and criteria 1 to 4 pass, including criterion 1's
intent at larger text. QA's five `QA D04-3 AC1 D04-4: …` tests run
unskipped and pass; only the file's header and the group's comment
changed, and `QA D04-3 today (D04-4)` is gone. QA added 121 tests in
`app/test/features/map/activity_field_closed_qa_test.dart`:
- At round 7's 13 sizes and text scales, for every activity, "No
  activity" and a marked label, the closed field holds that entry only
  and is Type's height plus the label's lines after the first, within
  2 dp.
- A screen reader hears the chosen entry, and only it, and hears the new
  one after each change.
- No stale entry: after a saved activity outside the plan, after "Show
  all activities" (an outside choice shown marked), after choosing the
  same entry again, after types that preset the activity (marked when
  outside the plan), and at 2.0x after a wrapped choice.

D04-2's and S04-7 AC6's tests are unchanged and pass in the full run.
See `docs/qa/sprint-04-report.md`, "Round 7b: D04-3 with D04-4's fix".

### S04-8 Trap and Erosion structure

Status: Done
Traces: O28 (new types: Trap, default picture game-icons `box-trap`; Erosion structure, game-icons `dam`), O31 (their pictures are already in S04-6's library), MAP-2 (two point types; worded at the next re-export), D17 (types stored as text, read with a fallback; no migration), D6 (stored names are permanent), D16, D24, D26; design 4.4 ("New types") and section 7 ("S04-8", O31), finding A3

**May slip** to the rest of Sprint 4 without holding v0.3.1.

As a landowner who traps feral hogs and builds erosion structures, I want a
point type for each, so that my traps and dams are marked as what they are
and preset to the right activity.

**Acceptance criteria**

1. Given `MapFeatureType`, then it has 19 types: `trap` (label "Trap",
   default name "Trap", Predator control) and `erosionStructure` ("Erosion
   structure", "Erosion structure", Erosion control) are points, before
   `otherPoint`. The tests that count 17 types, or 8 point types, change.
   [unit]
2. Given a feature stored as `trap`, read by a build that doesn't know the
   type (`MapFeatureType.fromName` with the name removed from the lookup),
   then it reads as "Other point", and saving another of its fields keeps
   the stored name (the existing D16 test, with this name). [unit]
3. Given the two types, then `MapSymbol` gains `trap` and
   `erosionStructure`, which `featureSymbol` gives for them whatever the
   activity, and `SymbolChoices.none.pictureFor` gives their library
   defaults, `game-icons:box-trap` and `game-icons:dam`. S04-6's library
   tests pass unchanged (the pictures and the symbols' entries were there
   already), and About's credits don't change. A choice stored for `trap`
   before this story (kept and ignored, S04-6 AC4) now shows. [unit]
4. Given the new point form, when the user chooses "Trap", then the
   activity is Predator control and the name "Trap 1"; "Erosion structure"
   presets Erosion control. The filter sheet's type chips and the legend
   list both types, each with its picture. With S04-9 built, the "Map
   icons" screen lists both under "Points", and either can be changed like
   any other symbol. [widget]
5. Given the owner's phone, then the trap and the dam are recognizable at
   the map's 32 dp disc in both themes. [manual, Needs device]

**Notes for the developer**

- This story adds no picture, no path and no credit: the box trap (Skoll)
  and the dam (Delapouite) are in S04-6's library, and About's credit has
  named Skoll since S04-6 (every shipped picture is credited, O31).
- The stored names `trap` and `erosionStructure` are permanent (D6), as
  type names and as symbol names in `map_symbol_choices`; labels can change
  later. No migration (D17): v0.3.0 reads both as "Other point" and keeps
  the name. Nothing stores an enum index.
- Lines and areas for erosion or predator work stay "Other line" and
  "Other area", which show the activity's picture since S04-6.
- S04-9's list is built from `MapSymbol`, so it needs no change for the
  two; if S04-9 is built first, its tests that count the list's rows change
  here.
- With S04-7 built, a Trap on a plan with no predator control shows
  "Predator control (not in this year's plan)" (S04-7 AC4).

**Handoff (developer)**

Built on `sprint-04` at 7ca06c2. Not committed.

What changed:

- **The types.** `core/domain/map/map_feature.dart` adds two point types after Gate and before "Other point", which makes 19 types:
  - `trap`: "Trap", default name "Trap", Predator control;
  - `erosionStructure`: "Erosion structure", default name "Erosion structure", Erosion control.

  The stored names are permanent (D6). No migration is needed (D17).
- **Reading as an older build.** `MapFeatureType.fromName` takes an optional `known` name map, so a test can read as an older build does (AC2). By default it uses every type's name, cached.
- **The D16 rule.** The rule "keep the stored type name while the user keeps the type it reads as" is now the pure function `typeNameToStore` in the same file. `MapFeatureRepository.update` calls it, with the same behavior as before; the edit is three lines.
- **The symbols.** `core/domain/map/map_symbol.dart` adds `MapSymbol.trap` and `MapSymbol.erosionStructure`, and `featureSymbol` maps the two types to them.
  - Their defaults (`game-icons:box-trap`, `game-icons:dam`) come from the library that was already generated.
  - No picture, path, credit or generated file changed.
- **Screens.** No screen changed. The form's Type list, the filter sheet's chips and the legend are all built from `MapFeatureType.values`.

New tests:

- `test/core/domain/map/new_types_test.dart` (AC1 to AC3, 8 tests):
  - the 19 types, the order, labels, names and activities;
  - `fromName` with `trap` and `erosionStructure` removed from the lookup reads "Other point", and `typeNameToStore` keeps `trap`/`erosionStructure` (and `windmill`) when the type is kept;
  - the two symbols, their defaults, and a stored `trap` choice now showing.
- `test/features/map/new_types_test.dart` (AC4, 4 widget tests):
  - "Trap" presets Predator control and "Trap 1" (a second is "Trap 2"); "Erosion structure" presets Erosion control and "Erosion structure 1";
  - the Type list draws the box trap and the dam;
  - the filter chips list both among the points, with their pictures;
  - the legend lists both, with their pictures.

Existing tests changed (counts and lists, none weakened):

- `map_feature_test` (S03-6 AC8): 17 types become 19, with the two rows added.
- `add_point_test` (S03-9 AC5): the Type list's 8 labels become 10.
- `feature_icons_test`: 14 specific types, symbols and pictures become 16.
- `map_symbol_test`: 14 + 7 + 1 becomes 16 + 7 + 1.
- `map_filters_round13a_qa_test`: 7 legend point types become 9.
- `wire_names_test` (S03-21 AC7): `trap` and `erosionStructure` are added to `MapFeatureType`'s stored names.
- `add_point_test` (S03-9 AC5) and `feature_sheet_test` (S03-10 AC4) now run on a phone-sized screen, 411 x 914 dp. With 10 point types (560 dp of items), the open Type menu no longer fits the test's default 600 dp screen and scrolls, so the far items weren't built and the test couldn't tap them. Phones are taller. Neither test's checks changed.
- S04-6's library and credit tests pass unchanged.

Results, after the last change:

- `flutter analyze`: No issues found.
- `flutter test` (full suite): All tests passed, +5552 ~13.
- `build_runner`: nothing to regenerate.

Deferred, assumed, for QA:

- **AC4's "Map icons" screen** is S04-9's, which isn't in this build. S04-9's list is built from `MapSymbol`, so the two should show under "Points" with no change; if its tests count rows, they change by 2.
- **AC2 is checked at the domain level.** A real v0.3.0 can't run here, so AC2 is tested through `fromName(..., known:)` and the `typeNameToStore` rule that the repository uses. The existing D16 widget test (S03-10 AC4, `windmill`) still covers the repository path.
- **AC5 (manual, needs device), a plan for QA's checklist.** On the phone, in light and dark themes, add a Trap and an Erosion structure on the Map. Check the box trap on the red disc and the dam on the orange disc are recognizable at 32 dp, both on the map and in the legend.

**QA (round 5, 2026-12-03, on `952170d`)**

Done: AC1 to AC4 pass, with no defects; AC5 needs the owner's phone, and
AC4's "Map icons" sentence is checked in S04-9's round, where that list's
row counts rise by 2 (`docs/qa/sprint-04-report.md`, "Round 5: S04-8",
with the device checklist). The stored names `trap` and
`erosionStructure` are pinned in `wire_names_test` (D6); the repository's
D16 rule is unchanged, now through `typeNameToStore`. Moving `add_point_test`'s
S03-9 AC5 and `feature_sheet_test`'s S03-10 AC4 to 411 x 914 dp is
accepted: the open Type menu scrolls on the default 600 dp screen, which
is normal dropdown behavior, and nothing they check changed. QA added 6
tests in `app/test/core/data/map_feature_new_types_qa_test.dart` (stored
names by SQL; a renamed "trap" keeps its name, on a point and as "Other
area") and `app/test/features/map/new_types_qa_test.dart` (the Type menu
scrolled and chosen at 360 x 640 1.0x and 320 x 568 2.0x; the two types on
the map with their pictures and colors, and a "Trap" filter).

### S04-9 A property's own map icons

Status: Done
Traces: O31 (a picture per symbol and per property, chosen from the library, shared by everyone on the property; ships in v0.3.1), O33 (for USR-4: Owners and Editors may change them; nothing now), D26 (the one rule `pictureFor`; renderers draw what the scene carries), D27 (a row per property and symbol, one field that changes, "Reset to default" writes null), D1, D5 (one write path), D10, D16, D17; MAP-13 (the legend shows the property's own pictures; worded at the next re-export), USR-6 (each row's stamps), NFR-5 (48 dp, labels, more than color); design 4.6 and section 7 ("S04-9", O31)

**After S04-2** (the `map_symbol_choices` table) **and S04-6** (the library,
`SymbolChoices` and `MapSymbolIcon`). It comes before S04-8 in the build
order and ships in v0.3.1; it is written after S04-8 here only to keep the
new section apart from the others.

As a landowner, I want to choose the picture each kind of feature and each
activity shows on my property's map, so that the map reads the way I think
of my place, and everyone I share the property with sees the same.

**Acceptance criteria**

1. Given `MapSymbolChoiceRepository.setPicture(propertyId, symbol,
   pictureId)`, then:
   - the first choice inserts one row with the id `mapSymbolChoiceId`
     gives, the property, the symbol's name and the picture's id, stamped
     with the actor (`created_*` and `updated_*`);
   - a second choice changes only `picture` and the row's `updated_*`;
   - the value already stored writes and stamps nothing;
   - null ("Reset to default") sets `picture` to null and keeps the row
     live (`deleted_at` stays null);
   - the symbol's default id is stored as null, the same write as a reset;
   - a reset with no row writes nothing.
   [unit]
2. Given a write with an id the library doesn't have, or for a property
   that is missing or deleted, then it throws (an `ArgumentError` for the
   id; as `PropertyRepository` does for the property) and writes nothing.
   Every write goes through `RowWriter`, and the write-path scan (D03-50)
   passes. [unit]
3. Given `watchChoices(propertyId)`, then it gives the property's
   `SymbolChoices`: a null `picture` and a soft-deleted row give no
   choice; an id and a symbol name this build doesn't have come back as
   stored, and their rows stay exactly as stored after another symbol is
   changed; with two live rows for one symbol, the one changed last counts,
   then the higher id; another property's rows never appear; it emits again
   after each change. [unit]
4. Given two databases (two phones) that each change Feeder on the same
   property, then both rows have the same id; given changes to Feeder and
   to Gate, then the two rows' ids differ. (The merge itself is sync's.)
   [unit]
5. Given property A with Feeder set to `game-icons:barrel` and Predator
   control set to `game-icons:wolf-head`, then the map's discs, the
   legend, the filter sheet's type and activity chips, the feature form's
   Type and Activity lists, the feature sheet's badge and the log's
   location picker show the barrel for a feeder and the wolf for an "Other
   point" with Predator control; property B, with no choices, shows the
   defaults in each. No file under `lib/features/` passes
   `SymbolChoices.none` (a scan test, like `layers_test.dart`). [widget,
   unit]
6. Given the "Map icons" screen for a property, then it lists every
   `MapSymbol` of this build under "Points", "Lines", "Areas" and
   "Activities" ("No activity" last), each row with its picture on its
   disc, its label, and "Changed" when the property has changed it. It
   opens from the legend card's "Change icons" and from Property details'
   "Map icons" row, whose summary reads "App defaults", or "1 changed",
   "3 changed". `features/map/` and `features/properties/` import nothing
   from each other (the layers test passes). [widget]
7. Given a row tapped, then the picker "Icon for Feeder" shows
   "Suggested" (the symbol's suggestions, the default first and marked
   "Default"), then "All icons" (the rest of the library by label, then as
   Q175 says, none shown twice), then "Reset to default", enabled only when
   the symbol is changed. The current picture is marked with a check, not
   by color alone. Tapping a picture saves it and returns to the list,
   which shows it at once; tapping the default resets; Back changes
   nothing. A write that fails shows "The icon couldn't be saved. Try
   again." and stays on the picker. [widget]
8. Given a stored id this build doesn't have, then the symbol's row shows
   the default and isn't marked "Changed", it isn't counted in Property
   details' summary, "Reset to default" is off, and the stored text is
   unchanged until the user picks a picture. [widget, unit]
9. Given a backup made with choices, then a restore brings them back and
   the map shows them; given a v0.3.0 backup (schema v3), then it restores
   with no choices and every symbol shows its default. [unit]
10. Given the "Map icons" list and the picker, at 320 dp with 2.0x text in
    both themes, then nothing overflows, every row and tile is at least
    48 dp and reachable by scrolling, each tile's semantics label is its
    picture's label, told apart as Q175 says when pictures share a label
    ("Corn"), and it says when it is the current one, and both pass
    `androidTapTargetGuideline`, `labeledTapTargetGuideline` and
    `textContrastGuideline`. The legend card with "Change icons" beside
    "Close legend" passes the same at that size. [widget]
11. Given the owner's phone, when Feeder is changed to another picture,
    then the map, the legend, the filter sheet and the feature form show it
    at once in both themes, and "Reset to default" puts the default back.
    Recorded in the handoff and QA's device checklist. [manual, Needs
    device]

**Notes for the developer**

- Files (design 4.6):
  `core/data/repositories/map_symbol_choice_repository.dart`
  (`MapSymbolChoiceRepository extends StampedRepository`, `watchChoices`,
  `setPicture`), `core/map/map_providers.dart` (`symbolChoicesProvider`, a
  stream family by property id), `features/map/map_data.dart` (`MapView`
  gathers the choices with the property's other streams, so the map draws
  once they are read), `features/map/map_icons_screen.dart` (the list and
  the picker), `features/map/legend_card.dart` ("Change icons"),
  `features/properties/property_details_screen.dart` (the "Map icons" row,
  right after the map point row), `core/app/app_routes.dart`
  (`AppRoutes.mapIcons(propertyId)`, for example
  `/properties/<id>/map-icons`), and each place S04-6 handed
  `SymbolChoices.none`.
- The feature form, the feature sheet and the log's location picker
  (`features/log/map_location_picker.dart`) read `symbolChoicesProvider`
  for their property and draw the defaults while it loads; nothing waits
  for it.
- The write (design 4.6, "The write path"): the first choice inserts the
  row with its derived id; later ones update `picture`; a reset never
  soft-deletes (D27: a value row with two changing fields can lose a later
  choice in a merge). The repository checks the id against the library
  (`symbol_library_data.dart`); the screen offers only the library and
  this build's symbols.
- "Changed" means `pictureFor(symbol)` is not the symbol's default. So a
  stored id this build lacks is not "Changed" (AC8), and the summary
  counts the same way.
- A row's disc: a type's row uses its preset activity's color (gray with
  none), as a new feature of that type looks; an activity's row uses the
  activity's color; "No activity" is gray. Lines and areas show their
  picture on the same disc, as the filter chips and the form's Type list
  show them.
- The legend's button opens the screen for the property the map shows
  (D25). The legend button is already disabled while a tool is running.
- No role check in v0.3.1 (O33): with USR-4, the check attaches in
  `setPicture` and the screen hides the picker for Viewers. Nothing stored
  changes.
- Backups need no code: the rows are in the database file and
  `backup_service.dart` names no table; `backupFormat` stays 1.
- Choices apply to one property only. Nothing copies them to another
  property, and no view mixes two properties' choices (design 4.6, "The
  legend").

**Handoff (developer)**

Built on `sprint-04` at 7ca06c2. Not committed. No packages added, no
schema change (S04-2's table is used as it is), and `build_runner` has
nothing to regenerate.

What changed:

- **Repository.** `core/data/repositories/map_symbol_choice_repository.dart`
  holds `MapSymbolChoiceRepository extends StampedRepository`.
  - `setPicture(propertyId, MapSymbol, pictureId)` writes only through
    `RowWriter`.
    - The first choice inserts the row with `mapSymbolChoiceId`; later
      ones update `picture`.
    - The default's id is stored as null, the same write as a reset. A
      reset never soft-deletes, and a reset with no row writes nothing.
  - **Strict writing.** A blank id (checked with Dart's `trim()`, as QA
    suggested, since SQLite's CHECK lets tabs through) or an id outside
    the library throws an `ArgumentError`. A missing or deleted property
    throws a `StateError`, as `PropertyRepository` does. Nothing is
    written then.
  - `setPicture` takes a `MapSymbol`, so a symbol this build lacks can't
    be written.
  - `watchChoices` / `getChoices` read the live rows, oldest change
    first, then by id. A later row of a symbol wins, null pictures are
    dropped, and the stream is `distinct()`.
    - Dropping nulls answers QA round 4's second note: a property whose
      only rows are resets reads as `SymbolChoices.none`, equal by value,
      so nothing rebuilds for it.
- **Providers.**
  - `mapSymbolChoiceRepositoryProvider` is in `core/data/providers.dart`.
  - `symbolChoicesProvider` (a stream family by property) is in
    `core/map/map_providers.dart`.
  - Beside it, `symbolChoicesOrDefaultsProvider` gives every default
    while the choices load, for the screens that wait for nothing.
- **Domain.**
  - `SymbolChoices.isChanged(symbol)` (`pictureFor` isn't the default)
    and `changedCount`.
  - The new `core/domain/map/map_icons.dart` (pure) holds:
    - the list's rows: `mapIconRows`, `MapIconGroup` and each row's disc
      activity;
    - the picker's pictures: `mapIconChoices`, with the default first and
      none twice;
    - Q175's order, `comparePictures` (label, then Material, game-icons,
      MDI, then id);
    - `spokenPictureLabel`, which reads "Road, 1 of 3".
- **Every place S04-6 handed `SymbolChoices.none` now reads the
  property's choices:**
  - `MapView` (`map_data.dart`) waits for them with the property's other
    streams, so the discs, the legend, the filter sheet and
    `movingScenePoint` follow them.
  - The feature sheet's badge, the log's location picker and "Place on
    map" read `symbolChoicesOrDefaultsProvider`.
  - The feature form drops S04-6's `symbolChoices` parameter and reads the
    provider itself, so both form routes (`/map-features/new` and
    `/map-features/<id>/edit`) follow the property.
- **QA round 4's first note.** `buildMapScene`'s `choices` is now
  `required`, so no caller gets the defaults without naming them. The 24
  test calls that relied on the default now name `SymbolChoices.none`; no
  assertion changed. A scan test pins that nothing under `lib/core` or
  `lib/features` takes `SymbolChoices` with a default value or as an
  optional `this.symbolChoices`, and that the form reads the provider. A
  widget test opens the new-feature route and "Place on map" for both
  properties.
- **Screen.** `features/map/map_icons_screen.dart` holds `MapIconsScreen`
  and `MapIconPickerScreen`.
  - The routes are `AppRoutes.mapIcons(propertyId)` and
    `AppRoutes.mapIconPicker(propertyId, symbol)`, at
    `/properties/<id>/map-icons/<symbol>`. A symbol this build doesn't
    have opens Not found.
  - Each list row is a `FeatureBadge` (the disc as described in the
    notes) with the label, "Changed" as a subtitle when changed, and a
    chevron.
  - The picker is a list of 56 dp `ListTile`s, each picture on the
    symbol's disc:
    - "Suggested" comes first, the default marked "Default"; then "All
      icons"; then the "Reset to default" button.
    - The current tile is `selected` and has a check with the semantics
      label "Current".
    - The title's `semanticsLabel` is Q175's spoken label.
  - A tap saves and pops. The default's tile writes null. A failed write
    shows "The icon couldn't be saved. Try again.", turns the tiles back
    on and stays.
  - I chose labeled rows over a grid of bare pictures so labels show and
    nothing overflows at 2.0x on 320 dp.
- **Legend.** `MapLegendCard` takes an optional `onChangeIcons`, and
  "Change icons" sits beside "Close legend" in an `OverflowBar` (stacked
  when there's no room). The map passes it with the shown property (D25).
- **Property details.** `features/properties/map_icons_row.dart` is
  `MapIconsRow`, placed right after `MapPointRow`. It reads "Map icons" with
  "App defaults" or "N changed" (`changedCount`), as one merged button for
  screen readers, and opens the route. Neither feature imports the other.

Tests (new files, named `S04-9 ACn: ...`):

- `test/core/data/map_symbol_choice_repository_test.dart` (AC1 to AC4,
  AC8). It covers:
  - insert, update, no-op, reset, default-as-null, and a reset with no
    row;
  - the bad ids: tabs, spaces, empty, unknown, a leading space;
  - missing and deleted properties;
  - the sink's changes;
  - tolerant reading, last-changed then higher id, isolation between
    properties, and emits;
  - two databases;
  - an unknown id left as stored.
- `test/core/domain/map/map_icons_test.dart` (AC6 to AC8, AC10 labels):
  - rows, groups, discs;
  - suggested and all, Q175 order;
  - "Road, 1 of 3", "Corn, 3 of 3", and no two pictures read alike;
  - `isChanged` and `changedCount`;
  - purity.
- `test/core/data/backup_map_icons_test.dart` (AC9):
  - a backup with choices restores row for row and the scene draws them;
  - a schema v3 (v0.3.0) backup restores with no rows and every default,
    replacing the phone's own choices.
- `test/features/map/map_icons_screen_test.dart` (AC5 to AC8, AC10):
  - **AC5:**
    - on A and on B, the discs, the legend, the filter's type and
      activity chips, the form's Type and Activity lists, the sheet's
      badge and the location picker;
    - a change shows on the map at once;
    - the `SymbolChoices.none` scan and the default-parameter scan;
    - the new-feature route and "Place on map".
  - **AC6:**
    - the list's order, pictures, discs and "Changed";
    - "Change icons" opens the shown property's list;
    - the details row's summaries, position, semantics and height;
    - map and properties import nothing from each other.
  - **AC7:** order, "Default", the check, a save, an "All icons" pick,
    reset by default and by button, Back, and a failed write.
  - **AC8:** default shown, not changed, not counted, Reset off, text kept
    until a pick.
  - **AC10:** at 320 dp and 2.0x in both themes, the list, the picker
    (every row and tile reached, at least 48 dp, no clipped text, spoken
    labels and selected state) and the legend card all pass the three
    guidelines.
    - Before the end-of-list checks, the test lines a row edge up with
      the app bar, so contrast isn't measured on a row half under it.

Existing tests changed (none weakened):

- `map_symbols_test.dart`: `_editOtherPoint` now stores the choices
  through the repository instead of passing the removed form parameter,
  so the test title drops "by hand". Its assertions are unchanged.
- 13 test files name `choices: SymbolChoices.none` in their
  `buildMapScene` calls (above).
- `property_screens_qa_round9b_test.dart` (S03-29 AC15, QA's):
  - The new "Map icons" row moved Property details' layout. One of its
    fixed 350 dp drags then left "Add document" mostly under the app bar,
    12 dp showing, and the tap-target guideline measured that sliver.
    I added `_unclipTop`: after each drag, if a button 120 dp or shorter
    is cut by the top of the scroll view, the view moves back just
    enough to show it.
  - Every screenful is still checked with the same guidelines. QA may
    prefer another fix.

For QA:

- **An existing limitation, found while testing; not changed.**
  `OpensForProperty` makes its property current only in `initState`.
  Going from `/map?propertyId=B` straight to `/map?propertyId=A`, with
  the Map tab already open on such a route, keeps B. The S04-9 test
  switches through `/home?propertyId=A` instead. It may deserve a defect
  if a link can do this in practice.
- Two notification links in a row, or a feature link while the Map tab
  is open on another property's link, could hit it.
- "Reset to default" sits after "All icons", as the criteria order it.
  The default's tile at the top of "Suggested" does the same and is
  always in the first view.
- O33: no role check, as the notes say.

**AC11 (manual, needs device): plan for QA's device checklist.**

1. Install the CI debug APK from `sprint-04`, open a property with a
   boundary, a feeder and an "Other point" with Predator control.
2. Map tab, light theme: open the legend, then "Change icons". The list
   shows every symbol under Points, Lines, Areas and Activities.
3. Tap "Feeder" and pick the barrel. The list shows it with "Changed".
   Back to the map: the feeder's disc, the legend's Feeder row, the
   filter sheet's Feeder chip, and the feature form's Type list (open
   the feeder, then "Edit") all show the barrel.
4. Repeat steps 2 and 3 in dark theme.
5. Property details shows "Map icons: 1 changed". Open it, tap "Feeder",
   then "Reset to default" (or the default's tile). The propane tank is
   back everywhere, and the summary reads "App defaults".
6. Another property still shows the defaults throughout.
7. With TalkBack, a picker tile reads its label, "Road, 1 of 3" for
   shared labels, and "selected" or "Current" on the chosen one.

Results (after the last code change): `flutter analyze`: no issues found. Full
`flutter test`: all tests passed, 5599 passed and 13 skipped.

**QA (round 6, 2026-12-03, on `78fb5e0`)**

Done: AC1 to AC10 pass, with no defects; AC11 needs the owner's phone
(`docs/qa/sprint-04-report.md`, "Round 6: S04-9", with the device
checklist). QA added 30 tests in four files:

- `app/test/core/data/map_symbol_choice_repository_qa_test.dart`;
- `app/test/core/data/backup_map_icons_qa_test.dart`;
- `app/test/core/map/symbol_choices_parameters_qa_test.dart`, an
  analyzer scan that no `SymbolChoices` parameter in `lib/` has a default
  or is optional;
- `app/test/features/map/map_icons_screen_qa_test.dart`.

The developer's two flags:

- `_unclipTop` keeps the round 9b test's strength.
- No link in the app reaches `OpensForProperty`'s limit: notifications
  never open `/map`, and every `/map?propertyId=` link names the current
  property.

Observation 1 is for the analyst. Tapping the default in the picker,
for a symbol whose stored id this build lacks, writes null; it could pop
without writing when the tile is already current.

### S04-11 The empty map card with no signal

Status: Done (AC4 needs the owner's phone)
Traces: S03-8 AC6 and S04-4 AC5 and AC7 (the card; this story replaces AC5's address sentence), D03-111 ("Add a point" whole at large text), O24 and O25 (suggestions place a property; only S04-3 brings them), NFR-5; QA round 2's observations 1 and 2 (from the analyst's triage before release, 2026-12-03)

**After S04-4; before S04-3 and S04-10.** Ranches often have no signal. On
an ordinary 360 x 640 dp phone at normal text size, with the offline
banner showing, the card S04-4 made opens with its title scrolled out of
view (QA measured 340 dp of card in 258 dp of room), and its sentence
promises address suggestions that only S04-3 brings, and only on Android
13 and later with signal.

As a landowner opening the map for a new property with no signal, I want
the card to show its title and its three buttons at once and to promise
only what the app can do, so that I know what to do without scrolling.

**Acceptance criteria**

1. Given the empty card (S04-4 AC5: no boundary, no feature with a
   readable shape, no map point), then it has the title "Put your property
   on the map", the sentence "Draw your boundary or add a point, and the
   map will show it here.", and "Draw boundary", "Place on map" and "Add a
   point" in that order, and no sentence about the address.
   `emptyMapAddressMessage` is gone, and the tests that found it change
   (`empty_card_layout_test.dart`; S04-4 AC5's tests in
   `map_finds_property_test.dart` if any reads it). If S04-3 is built, its
   AC10 adds a shorter address sentence where suggestions can work; if the
   owner decides it isn't built, this is the card v0.3.1 ships. [widget]
2. Given a 360 x 640 dp screen at 1.0x text with Roboto, in both themes,
   with the offline banner showing, when the Map tab opens on a property
   with nothing to show, then the card's title and all three buttons are
   whole on screen, with no scroll. The same holds with no banner. [widget,
   on the real surface, as S04-4 AC7's layout test]
3. Given 320 x 568 dp at 2.0x text, with and without the offline banner,
   in both themes, then S04-4 AC7 still holds: nothing overflows, "Add a
   point" is whole, the other buttons are at most a scroll away, the card
   scrolls back to its title, and it passes `androidTapTargetGuideline`
   and `textContrastGuideline`; S03-8 AC6's layout test in
   `map_overlays_layout_test.dart` still passes. [widget]
4. Given the owner's phone in airplane mode at its usual text size, on a
   property with nothing on the map, then the card shows its title and its
   three buttons without scrolling. Recorded in QA's device checklist; it
   answers round 2's checklist item 7. [manual, Needs device]

**Notes for the developer**

- File: `app/lib/features/map/map_screen.dart` (`_EmptyMapCard` and the
  texts above it).
- QA's measure (round 2, flag 2): offline at 360 x 640 dp and 1.0x text
  the room is 258 dp and the card 340 dp; the sentence and its gap are
  about 70 dp of that, so removing it leaves about 270 dp, still a little
  over. Tighten the card too, for example the `Wrap`'s `runSpacing` (the
  buttons' padded 48 dp tap targets already keep 8 dp between their 40 dp
  bodies) or the card's padding, and leave a few dp to spare. Each button
  keeps its 48 dp target, and the scroll stays anchored at the card's end
  (D03-111). No text other than the address sentence changes. If AC2
  can't be met without changing a text, stop and say so in the handoff.
- S04-3 AC10, built after this story, shows its sentence only while the
  lookup is available and the banner isn't showing, so AC2's offline case
  holds with S04-3 too.

**Handoff (developer, 2026-12-03, on `29d9947`; with D04-3 in one batch)**

*What changed* (`app/lib/features/map/map_screen.dart`, `_EmptyMapCard`):

- AC1: the address sentence and `emptyMapAddressMessage` are gone. The
  card reads "Put your property on the map", "Draw your boundary or add a
  point, and the map will show it here.", then "Draw boundary", "Place on
  map" and "Add a point" ("Add a point" last, the scroll still anchored at
  the card's end, D03-111). No other text changed; S04-3's AC10 sentence
  isn't added.
- AC2: the card is tighter. Vertical padding 12 dp (was 16; horizontal
  stays 16, so the texts wrap as before), 4 dp between the sentence and
  the buttons (was 8), and the `Wrap`'s `runSpacing` 0 (was 8). Each
  button keeps its padded 48 dp tap target, whose 4 dp above and below
  the 40 dp body still leave 8 dp between the button bodies and between
  the sentence and the first button.

*Measured* (real surface, Roboto, 360 x 640 dp, 1.0x text, both themes;
the card's height includes its 4 dp margins):

| | Card | Room for the card | Spare | Scroll |
| --- | --- | --- | --- | --- |
| Before (QA round 2) | 340 | 258 offline | -82 | title out of view |
| Sentence removed only | 276 | 258 offline | -18 | title out of view |
| Now, offline (banner) | 248 | 258 | 10 | none |
| Now, online (no banner) | 248 | 386 | 138 | none |

Offline, the cards' column runs from y 64 to 450 (386 dp): the status
column (the banner) gets the 130 dp the card leaves, an 8 dp gap, then the
card from y 202 to 450. The card's room offline is the column less the
status cards' 120 dp minimum and the gap (`_CardsColumn`), whatever the
banner's length. Each button keeps a 48 dp target; the three sit on their
own rows at 360 dp.

*Tests:*

- `app/test/features/map/empty_card_layout_test.dart` (rewritten; 12
  tests, was 4):
  - `S04-11 AC2` (4, new): 360 x 640 dp, 1.0x, offline with the banner
    and online with none, light and dark, on the real surface: the
    title, the sentence, the three buttons and the whole card are on
    screen and unclipped, and the card's scroll has no extent. The
    offline cases fail before the tightening (the title clipped by 18 dp).
  - `S04-4 AC7, S04-11 AC3` (4): S04-4 AC7's layout test now runs offline
    (as before) and online, both themes: no exception, "Add a point"
    whole, the other two whole after one scroll, the card's sentence
    reached, the drag back to the title, and "Place on map" opening its
    screen. It also checks the card holds exactly five texts (no address
    sentence).
  - `S04-4 AC7, S04-11 AC3` guidelines (4): the tap-target and contrast
    guidelines on the fake surface, now online and offline (the banner
    showing), both themes, at the card's end and scrolled to its title.
- `app/test/features/map/map_finds_property_test.dart`: S04-4 AC5's card
  test (renamed `S04-4 AC5, S04-11 AC1: ...`) now expects the card's texts
  in order (title, sentence, the three buttons) and nothing about an
  address or a suggestion, in place of the old sentence.
- `app/test/features/map/map_overlays_layout_test.dart`: `pumpMap` takes
  an optional `online` (default false, so every existing caller is
  unchanged), for AC2 and AC3's cases with no banner. S03-8 AC6's 320 dp
  2.0x test passes unchanged; its comment now says S04-11 removed the
  sentence (the drag of 2000 stays).

*Manual:* AC4 (the owner's phone in airplane mode) is for QA's device
checklist; it answers round 2's checklist item 7.

*For QA:*

- At 320 x 568 dp and 2.0x the card still scrolls, as S04-4 AC7 allows
  (S03-8 AC6's test still expects the title above the fold there).
- The spare is 10 dp at 360 x 640 and 1.0x. A shorter screen, a phone
  whose font runs wider than Roboto, or a slightly larger text size (1.1x
  and up was not measured) can still make the card scroll, anchored at
  "Add a point" as before. AC4's device check is the real answer for the
  owner's phone.

*Results (D04-3 and S04-11 together):* `flutter analyze`: no issues.
Full `flutter test`: all tests passed, 5678 passed, 13 skipped, 0
failed.

**QA note (round 7, 2026-12-03, at `da5c3a5`):** Done. AC1 to AC3 pass;
AC4 needs the owner's phone (round 7's device checklist, which answers
round 2's item 7). The address sentence and `emptyMapAddressMessage` are
gone and no other text changed (QA read the diff); each button is 48 dp
and the tap-target and contrast guidelines also pass at 360 x 640 dp and
1.0x text. QA measured the margin offline at 360 x 640 dp: 10 dp spare at
1.0x text and none at 1.1x, where the card still fits with no scroll. At
Android's next text size, 1.15x, the card scrolls 29 dp, anchored at "Add
a point", with the title above the fold. On a 393 x 851 dp phone the card
fits offline at every size from 1.0x (221 dp spare) to 2.0x (19 dp).
These are observations, not defects: AC2 is for 1.0x text. QA's 19 tests
are in `app/test/features/map/empty_card_layout_qa_test.dart`. See
`docs/qa/sprint-04-report.md`, "Round 7: D04-3, S04-11".

### S04-10 American English spelling

Status: Done
Traces: O34 (American English everywhere: the app's text, code identifiers, comments, tests and CI; answers Q174: About's row reads "Licenses"), D6 (stored names are a wire format and never change); CLAUDE.md's Conventions ("American English spelling everywhere")

**Last in v0.3.1, and alone.** Built after S04-9 and every other v0.3.1
story is merged to `sprint-04` (S04-3 too, unless the owner decides it
isn't built; S04-8 if it ships in v0.3.1), with no other story in progress
while it runs. It touches about 150 files that the other stories also
touch, so running it alone avoids merge conflicts. A story built after it
(D04-5, from the triage of QA round 8, and S04-8 if it slips) starts from
its commit, and AC5's guard holds that story to the same spelling.

As a landowner in Texas, I want the app to read in American English, so
that its words are spelled the way I spell them ("the center of the map",
"meters", "color").

**Acceptance criteria**

1. Given every user-visible text in `lib/` (texts, labels, hints,
   tooltips, semantics labels, error, advice and empty-state messages,
   notification titles and bodies, and texts a share or a backup writes
   for the user), then none has a British spelling. For example, "Point at
   the center of the map", "Tap the center, then a point on its edge.",
   "meters", "canceled", "color", "gray", "labeled". About's row reads
   "Licenses", the same as the title of the Flutter licenses page it
   opens (O34, Q174). The tests that find these texts by their words find
   the American text. [widget, unit]
2. Given our own identifiers in `lib/` and `test/` (classes, enums that
   aren't stored, members, parameters, constants, widget keys, providers
   and test helpers), then they are American. For example,
   `accuracyMetres` becomes `accuracyMeters`, `metresPerMile` becomes
   `metersPerMile`, `pointAtCentre` becomes `pointAtCenter`,
   `lengthMetres` becomes `lengthMeters`, `isCancelled` becomes
   `isCanceled`, and the key `add-point-at-centre` becomes
   `add-point-at-center`. Third-party API names keep their own spelling
   (Flutter's `Colors.grey`), and so do stored names (AC4). [unit]
3. Given the comments, doc comments, and test and group names in `lib/`
   and `test/`, the messages and comments in `.github/workflows/ci.yml`
   ("labelled WPT debug" becomes "labeled WPT debug", and the same for
   "labelled Wildlife Plan Tracker"), and the comment in
   `app/android/app/build.gradle.kts`, then they are American. A test that
   reads `ci.yml` (`release_signing_qa_test.dart`) and pins a message
   pins the American text. A test name keeps its story and criterion ID;
   only the spelling in it changes. [unit]
4. Given every persisted name, then none is renamed. That covers table and
   column names, stored enum, type and symbol names, JSON keys (GeoJSON,
   backup manifest, plan import), local setting keys, notification channel
   ids and payloads (including the route paths and query parameter names
   in a payload), picture ids, and file and folder names in app storage or
   a backup. `app/drift_schemas/` is unchanged byte for byte,
   `schemaVersion` is unchanged, and the existing migration, backup and
   restore tests pass unchanged. A stored name that is British keeps its
   spelling. It gets a comment where it is declared
   (`// Stored name (D6): keeps its British spelling (O34).`), goes on the
   guard's allow-list (AC5) and is listed in the handoff. None was found
   before the story; if none is found, the handoff says so. [unit]
5. Given a guard test, `test/core/american_spelling_test.dart`, then:
   - it reads every text file under `lib/`, `test/`, `assets/catalog/`
     and `../.github/` (Dart, YAML, JSON and any other text);
   - it fails on each British spelling from its word list (see the notes),
     naming the file, the line and the word. It matches whole words in any
     case and the parts of camelCase, snake_case and kebab-case names, so
     "Centre", `accuracyMetres`, `ACCURACY_METRES` and
     `add-point-at-centre` fail, while `propertyRepository`, "analysis",
     "analyst", "cancellation", "otherwise", "advise", "hour" and
     `cancelLabel` pass;
   - its allow-list holds only stored names (D6) and third-party API names
     (`Colors.grey`). Each entry is a file, the exact token and a reason,
     and an entry that matches nothing fails the test, so the list can't
     go stale;
   - it skips only its own word list;
   - a self-check plants a British string, identifier and comment in
     memory and sees each fail, and sees an allow-listed token pass.
   It runs in `flutter test`, so CI fails on new British text. [unit]
6. Given the story's commit, then `flutter analyze` reports no issues,
   `dart run build_runner build --delete-conflicting-outputs` leaves the
   generated files as committed, and `flutter test` passes. [unit, manual:
   the developer's and QA's runs, recorded in the handoff and the QA
   report]
7. Given the diff, then nothing changes but spelling. No logic, layout,
   route, stored value or test expectation changes except the renamed
   texts and identifiers. The test count is the count before the story
   plus the guard's own tests: no test is removed, skipped or merged into
   another. The handoff records both counts, from `flutter test`'s summary
   line on the commit before the story and on the story's commit. [manual:
   QA compares the counts and reads the diff]

**Notes for the developer**

- **Model and effort:** mechanical code and test work. It runs on the
  developer's usual settings (Opus, high) in one batch. It needs no
  architect pass, no schema change and no new package.
- **Size (the main session's count, before S04-1 to S04-9):** about 430
  British spellings in 64 files under `lib/`, and about 690 in 88 files
  under `test/`. In `lib/` they are mostly metre(s) (187) and centre (153),
  then cancelled or cancelling (24), colour(s) (22), neighbour (6), grey
  (6) and labelled (3), plus one each of recognise, kilometre, initialise
  and behaviour. Tests also have "honoured" and "spelt". There are two in
  `ci.yml` and one in `build.gradle.kts`. The stories merged since then
  add some, especially "colour", "grey" and "licence" from S04-6 and
  S04-9.
- **Order of work:** write the guard first. Its failure list is the
  to-do list. Rename identifiers with the analyzer's rename (by symbol,
  not by text replace), so a string that happens to share a word is
  never swept up by accident. Then change the texts, comments and test
  names, and run analyze and the tests.
- **The words the guard checks.** It flags the British form, in any
  inflection, so the American form is the one that passes:
  - color (colour, colours, coloured, colouring, colourful);
  - center (centre, centres, centred, centring);
  - meter and kilometer (metre(s), kilometre(s)); also fiber, liter and
    theater (fibre, litre, theatre);
  - license, the noun too (licence, licences);
  - canceled and canceling (cancelled, cancelling); "cancel" and
    "cancellation" are American and pass;
  - gray (grey, greys, greyed, greyish);
  - labeled and labeling (labelled, labelling); also modeled, modeling,
    traveled and traveling (modelled, modelling, travelled, travelling);
  - neighbor, behavior, honor and favor (neighbour(s), neighbouring,
    behaviour(s), honour(ed), favour(ed), favourite);
  - analyze (analyse, analysed, analysing, analyser); "analysis",
    "analyses", "analyst" and "analyzer" pass;
  - -ize and -ization: the -ise forms of recognize, initialize, organize,
    normalize, serialize, localize, summarize, prioritize, minimize,
    maximize, optimize, finalize, customize, authorize, categorize,
    standardize, synchronize, visualize, realize, emphasize, utilize,
    specialize, sanitize and apologize, with their -ised, -ising, -iser
    and -isation forms. The guard uses this list, not a rule for "-ise",
    because "otherwise", "advise", "raise", "precise", "promise",
    "exercise" and "surprise" are American;
  - catalog (catalogue, catalogues);
  - also dialog (dialogue), judgment (judgement), defense (defence),
    program (programme), practice as a verb (practise, practised,
    practising), spelled (spelt), learned (learnt) and while (whilst).
  "Towards" is accepted American usage and isn't flagged. The list lives
  in the guard test. A word added later is one line there.
- **Stored names: where to look before renaming.** Look at
  `core/data/tables/`, `drift_schemas/`, the enums stored by `.name`, the
  JSON writers (GeoJSON, backup manifest, plan import), the local setting
  keys, the notification channels and payloads, the backup's file names,
  and the picture ids in the symbol library. The main session found none
  British. The accuracy columns are stored as `..._accuracy_m`
  (`logged_accuracy_m`) and the route's query parameter is `accuracy`, so
  renaming the Dart names around them (`accuracyMetres`,
  `locationAccuracyMetres`, `loggedAccuracyMetres`) changes nothing
  stored. If a Drift column getter turns out to be British, keep it (AC4)
  rather than renaming it with `.named(...)`: the schema dump must not
  change.
- **Third-party names.** Flutter's `Colors.grey` is used in
  `test/features/map/map_filters_round13a_qa_test.dart`. Allow-list it
  there. The map key `'grey'` beside it is ours and becomes `'gray'`. If
  a generated file (`*.g.dart`) trips the guard on drift's own text,
  allow-list that token with the reason "generated by drift". Don't skip
  generated files wholesale: their names come from ours.
- **The "Licenses" row.** S04-6's criteria and notes predate O34 and say
  "Licences". If S04-6 built "Licences", this story changes the row to
  "Licenses", along with the tests that find it. The texts table above and
  Q174 say "Licenses". The licenses page's "Material Design Icons" entry
  doesn't change.
- **Reading `.github/`:** `flutter test` runs in `app/`, so the guard
  reads `../.github/`, as `release_signing_qa_test.dart` reads
  `../.github/workflows/ci.yml`. `app/android/` isn't scanned: fix its one
  comment by hand. No file names are British (checked under `lib/`,
  `test/` and `assets/`).
- **Out of reach:** Flutter's and the packages' own texts. Documents are
  out of reach too: the main session swept the living docs on 2026-12-03.
  Past sprints' backlogs, QA reports and published release notes stay as
  written (O34), so a QA report from before this story may cite a test
  name in its old spelling.
- **Handoff:** list the before and after test counts (AC7), the hits
  fixed under `lib/`, `test/` and `.github/`, every allow-list entry with
  its reason, and the stored British names (expected: none).

**Handoff (developer)**

Built on `914032d` (sprint-04 with S04-1 to S04-9, S04-11, D04-3, D04-4 and
their QA merged), alone.

- **Test counts (AC7).** Before the story (`914032d`): `+5915 ~13: All
  other tests passed!`. After: `+5923 ~13: All other tests passed!` (5915 + 8 = 5923 passed; the same 13 skipped). The difference is the
  guard's 8 tests; no test was removed, skipped or merged.
- **Guard (AC5).** New `app/test/core/american_spelling_test.dart`, written
  first; its failure list was the to-do list. It reads every UTF-8 text
  file under `lib/`, `test/`, `assets/catalog/` and `../.github/` (files
  with a NUL byte or that aren't UTF-8 are not text), splits each line
  into letter runs and their camelCase parts (snake_case and kebab-case
  split at `_` and `-`), and fails on each part in its word list, in any
  case, as `file:line: word`. The word list is the notes' list, one line
  per American word, plus the -ise stems expanded with -e, -es, -ed, -ing,
  -er, -ers, -ation and -ations. It skips only the lines between its
  `// spelling-guard: word list start` and `... end` markers, in its own
  file only. The allow-list tokens and the self-check's planted text are
  written with a `~` that the test removes in memory, so they aren't
  skipped and don't trip the scan. 8 tests: the scan (with the stale
  allow-list check), the word list's forms, and six self-checks (a
  planted string, identifiers in camelCase, SCREAMING_SNAKE_CASE and
  kebab-case, a comment with its file, line and word, American words
  passing, an allow-listed token passing while the same word elsewhere
  fails and an unused entry staying unused, and the word-list skip
  applying to the guard's file only). Checked by hand that it fails on
  real text: putting "labelled" back in `ci.yml` line 165 failed it with
  `../.github/workflows/ci.yml:165: labelled`.
- **Hits fixed:** 391 in 51 files under `lib/`, 719 in 86 files under
  `test/`, 2 in `.github/workflows/ci.yml` (the two "labeled" error
  messages), 1 comment in `app/android/app/build.gradle.kts`; 139 files,
  988 lines changed, each line one-for-one. None in `assets/catalog/`.
  By word (counting each name part): centre, centres or centred 578,
  metre(s) or kilometres 350, cancelled or cancelling 71, colour(s) or
  coloured 63, grey 16 (2 more kept on the allow-listed line), labelled 14, neighbour(s) or neighbouring 13, and one or
  two each of behaviour, initialise(d/s), recognising, honoured and spelt.
- **Identifiers renamed (AC2):** about 45 compound names, for example
  `accuracyMetres`, `locationAccuracyMetres`, `loggedAccuracyMetres`,
  `onSiteAccuracyMetres`, `lengthMetres`, `radiusMetres`, `metresPerMile`,
  `squareMetresPerAcre`, `metresBetween`, `feetPerMetre`, `pointAtCentre`,
  `mapCentre`, `texasCentre`, `CentreOn` (the camera move class),
  `isCancelled`, `_placingAtCentre`, `onPlaceAtCentre`, and the test
  helpers `expectCentreClear`, `keepCentreClear`, `idleCentre`,
  `tapCentre`; plus the one-word names `centre` (the map controller's
  getter, parameters, record fields and locals), `metres`, `colour(s)`
  and `PhotoSourceResult.cancelled`; and the widget key
  `add-point-at-centre`, now `add-point-at-center`. How: a case-keeping
  rewrite of whole words and name parts from a fixed British-to-American
  table, after checking that no string literal holding one of these words
  is stored (only user texts, `toString`s and that widget key were), and
  that no new name clashes with one already in scope (the only existing
  `center`s are qualified, such as `TextAlign.center` and
  `Rect.fromCenter(center: ...)`, or the GeoJSON key `"center"`, which
  was already American). `flutter analyze` then reports no issues.
- **User texts (AC1):** "Point at the center of the map", "Tap the
  center, then a point on its edge.", "Tap a point on the circle's edge,
  away from its center.", and the tests that find them. About's row was
  already "Licenses" (S04-6 built it after O34), so nothing changed there.
- **Stored names (AC4): none British found.** Checked `core/data/tables/`,
  `drift_schemas/` (no hit), every string literal in `lib/` holding a word
  from the list, the route's query parameters (`accuracy` unchanged), the
  symbol library's JSON (`docs/design/map-symbol-library.json`: no
  British id or label) and `assets/`. `app/drift_schemas/`, the
  `*.g.dart` files and `schemaVersion` are unchanged: `build_runner`
  after the renames leaves `git status` showing no generated file.
- **Allow-list (one entry):**
  `test/features/map/map_filters_round13a_qa_test.dart`, the token
  `'grey': Colors.grey`, as a third-party API name. **QA please look:**
  the notes say the map key `'grey'` is ours and becomes `'gray'`, but
  the test builds the names it searches `lib/` for from that key
  (`Colors.$name[500]`, `Colors.$name,` and so on). As `'gray'` it would
  search for `Colors.gray`, which Flutter doesn't have, so it could no
  longer catch a `Colors.grey` in `lib/`: the test would be weakened.
  So the key keeps Flutter's spelling and is allow-listed with
  `Colors.grey`.
- **ci.yml pin (AC3):** no test pins either "labelled" message
  (`release_signing_qa_test.dart` pins the "WPT debug" label and the
  application id, not the error text), so no test changed for them; the
  guard now covers `ci.yml`.
- **Not changed:** `docs/` (the main session's sweep), file names (none
  British), Flutter's and packages' texts. Only the new guard was run
  through `dart format`; no other file was reformatted.
- **Analyze and generated code (AC6):** `flutter analyze`: no issues.
  `dart run build_runner build --delete-conflicting-outputs`: no
  generated file changes.

**QA note (round 9, 2026-12-03, at `93bda97`):** Done. AC1 to AC7 pass and
there are no defects (`docs/qa/sprint-04-report.md`, "Round 9: S04-10").
A line-by-line check found that each of the 988 changed lines in the 139
files is exactly its old line made American, with no line added or
removed. No stored name changed: `drift_schemas/`, the `*.g.dart` files,
the tables and `assets/` are untouched, and the route parameter stays
`accuracy`. QA compared the JSON test reports before (`914032d`) and after
the story by name: every old test is still there with the same run or
skip, and the only new ones are the guard's 8. QA planted British text in
`lib/`, `test/`, `assets/catalog/`, `ci.yml` and the guard itself, and the
guard caught each one. A stale allow-list entry fails. The `'grey':
Colors.grey` allow-list entry is right: with the key `'gray'`, the S03-13
AC7 test missed a planted `Colors.grey[500]`. That entry replaces the note
saying the key becomes `'gray'`. QA added 3 tests in
`app/test/core/american_spelling_qa_test.dart`. `flutter analyze` reports
no issues, and `flutter test` passes 5926 with 13 skipped. Observations
for the analyst: `tool/counties/build_counties.dart` keeps the identifier
`_labelled`, outside the guard's roots, and the guard doesn't scan
`tool/`, `app/tool/` or `app/android/`. British stems inside longer
lower-case words (such as "greyscale") pass, as AC5 allows.

### Observations triaged before release

By the analyst on 2026-12-03, from `docs/qa/sprint-04-report.md` rounds 1
to 6 (each round's "Observations" and flagged choices) and the stories'
handoffs. "R2.1" is round 2's observation 1. The rule: fix in v0.3.1 only
what a user of v0.3.1 would notice or what would be expensive later.
Fixes are done before S04-10 (build order). No item needs the owner's
call.

Round 8 (S04-3) was triaged by the analyst later on 2026-12-03, by the
same rule; its rows are marked "(round 8)", and "R8.3" is round 8's
observation 3. Its one fix, D04-5, is built after S04-10, from its commit.
No round 8 item needs the owner's call.

| Item (source) | Decision | Reason |
| --- | --- | --- |
| R3.1, R4.4: the feature form's Activity field is 24 dp taller than the Type and Practice fields (D04-2's side effect) | **Fix: D04-3** (S04-7) | Every new feature goes through this form; a `selectedItemBuilder` and matching padding are a small change, guarded by D04-2's tests. |
| R2.1: offline on a 360 x 640 dp phone at 1.0x, the empty map card opens with its title out of view | **Fix: S04-11** | Ranches often have no signal, and this is the first thing the Map tab shows for a new property; v0.3.0's card fit. |
| R2.2: the card's sentence promises suggestions that only S04-3 brings | **Fix: S04-11** removes it; S04-3 AC10 brings back "Or type its address in Edit property and pick a suggestion." only while the lookup is available and the map shows no offline banner | Without S04-3 nothing sets an address's point, so the sentence would be false. If S04-3 isn't built, the card reads "Put your property on the map", "Draw your boundary or add a point, and the map will show it here.", then "Draw boundary", "Place on map" and "Add a point" (S04-11 AC1), and no other story changes it. |
| R1.1: `isAvailable()` is kept for the app's run, a failed first check included | **Fix in S04-3** (AC11) | S04-3 is the first screen to ask; a passing failure would turn suggestions off silently until a restart. A few lines. Without S04-3 only the debug check screen asks. |
| R1.6: `lookupQuery` doesn't cap the street's length | **Fix in S04-3** (AC1's limits) | No query for an address the form refuses to save. Nothing asks before S04-3. |
| R2.3: the address-point rule compares each Save with the stored address only, so it isn't transitive | Accept | As designed (design 4.2, `addressPointOnSave`): it takes a mistyped City or ZIP and two Saves, the point stays labeled approximate, and "Remove" clears it. QA's test pins it; for the architect if the rule is revisited. |
| R3.2, S04-5's flag: "Move" and "Discard" dialogs stay over Home after a link switches property | Accept (confirmed); the tidier fix later | Only a reminder tapped from the shade while the dialog is open does it, and nothing is saved whichever button is tapped. Removing just that dialog's route goes with carried-over item 3 (out of scope table). |
| R4.2: Road (`game-icons:road`) is the smallest picture in the filter chips | Accept, pending S04-6 AC12 | The owner's device check looks at Road first (round 4's checklist, item 1). If it reads poorly, the owner names another default or the set's scale changes: a library data change, no schema. Any property can already change it (S04-9). |
| R6.4, S04-9's flag: `OpensForProperty` selects its property only when it first opens, and keeps listening to it | Later | QA traced every link in the app: none reaches it. It matters when a link from outside the app opens `/map?propertyId=`, or properties can be deleted (out of scope table). |
| R5.2: MAP-2's wording gains Trap and Erosion structure | Accept | Already item 2 of "For the next requirements re-export". |
| R5.3: a downgrade to v0.3.0 drops "trap" from a saved map filter | Accept | Downgrades aren't supported before v1.0 (O15); it is one phone's setting, and no stored data is lost. |
| R6.1: tapping the picker's current tile, when the stored id is one this build lacks, writes null | Later, with sync | Such an id comes only from a newer build or another phone, which v0.3.1 can't receive (a newer backup is refused). Before sync, tapping the current tile closes the picker with no write (out of scope table). |
| R6.2: bringing a soft-deleted icon choice back writes `picture` and `deleted_at` together | Later: the sync design pass | Unreachable today (nothing deletes a choice row); a line for D3's cascade (out of scope table). |
| R6.3: `_unclipTop` (a test helper) can't move less than the touch slop and could loop at a page's end | Accept | Both fail loudly, never pass wrongly. Reuse QA's `jumpTo` helper if it's needed again. |
| R6.5: a deleted property's picker shows the pictures, then "The icon couldn't be saved." | Accept | Only a stale route opens it, and the list says "This property no longer exists."; properties can't be deleted today. |
| R2.7: `MapView.isEmpty` means "the start is Texas" | Later, with MAP-14 | Correct today; MAP-14's overview may add another reason for Texas (out of scope table). |
| R1.4: small dead code and wording (`LookupCheckTexts.entry`, `FeatureActivityChoices.isOutsidePlan`, `debug_checks.dart`'s comment) | Later | Housekeeping no user meets (out of scope table); S04-3 settles the check screen's texts if it removes it (Q171). |
| R1.5: the check screen's code ships in the release APK, unreachable | Accept for v0.3.1 | No route or button reaches it in a release build. S04-3 removes it or keeps it debug-only (Q171); if S04-3 isn't built it stays unreachable. |
| R1.2: a lookup that times out keeps its listener | Accept | One small object per lookup that never answers; it is what lets a late answer be ignored. |
| R1.3: a test imports the plugin's `src/` | Accept | The lock pins 5.1.0; an upgrade breaks it loudly. |
| R1.7, R2.6: handoffs without analyze and test results | Accept | QA's runs show both pass; the later handoffs record them (Definition of done). |
| R1.8: S04-7's choice 4 (an outside activity goes back behind "Show all activities") | Accept | Design 4.4 ("the current value"); QA agreed. |
| Round 1's flags 1 and 3, D04-2: S03-9 AC5's order, `suggestionsFrom`'s drops, where the marking is read | Accept; wording only | Noted in S04-7's notes and AC4 and in S04-1 AC2. No code changes. |
| R3.3: "Finding your position…" doesn't turn the Map tab's title off | Accept | The fix that arrives after a switch opens no form (S04-5's guard). |
| Round 2's flag 5: deleting the boundary can move the camera twice to the same place | Accept | Not visible. |
| S04-6's flag: the form's Type list draws the bare picture, no disc | Accept | QA accepted it (round 4); the disc shows in the Activity list beside it. |
| S04-9's flag: "Reset to default" sits after "All icons" | Accept | AC7's order; the default's tile at the top of "Suggested" does the same. |
| R1.9, R2.5, round 4 and 6's spelling notes | Accept | S04-10. |
| R2.4, R4.1, R4.3, R5.1 | Closed | Done in S04-9 (the blank-id check, required choices, nulls dropped) and checked in round 6 (Trap and Erosion structure in "Map icons"). |
| R8.3 and S04-3's handoff item 3 (round 8): at 360 x 640 dp with a 280 dp keyboard the first suggestion is behind the keyboard, even with Street address at the top, since the list sits under the State and ZIP row | **Fix: D04-5** (S04-3), after S04-10 | Unseen suggestions defeat v0.3.1's main feature, and not only on small phones: a field the phone scrolls to just above the keyboard leaves the list under it on any size. Moving the list under the field typed in and scrolling it into view is a layout change with no new rule, cheaper now than in a later release; the owner's phone check can't stand for every phone and font size. |
| R8.1 (round 8): the Map tab asks `isAvailable()` once per map state, kept across tab switches, not each time it opens | Accept | It is what S04-3's note asks for; a failed first check only leaves the card's sentence out (the safe side), and each form asks again (AC11). Only the handoff's wording said more. |
| R8.2 (round 8): with no signal, the card's sentence shows until the network check brings the banner | Accept | Brief and harmless, and the banner itself arrives the same way; the owner's checklist (step 2) records it. |
| R8.4 (round 8): a query that came back "unavailable" isn't asked again for the same text once signal returns | Later | Rare (the form stays open while the signal comes back), any change to the address asks again, and a retry needs a rule that can't loop (out of scope table). |
| R8.5 (round 8): online, the card with the sentence scrolls at 1.3x on 360 x 640 dp and at 1.0x on 320 x 568 dp | Accept | AC10's size holds with 94 dp spare and up to Android's "Large" text; past that the card scrolls anchored at "Add a point" (D03-111), and offline, with no sentence, S04-11's fit is unchanged. |
| R8.6 (round 8): a timed-out availability check runs on in the background | Accept | Its late answer is dropped (QA's AC11 test), and it is a local call that sends nothing. |
| R8.7 (round 8): State and ZIP have no length limit in the query | Later | No user meets it: the text is the user's own address, under the notice that says it is sent. Leaving out a State over 2 or a ZIP over 10 characters is one rule in `lookupQuery` for when the lookup is next changed (out of scope table). |

### Out of scope for v0.3.1

From design section 8, and what a reader might expect here. Each is cheap
to add later.

| Item | Requirement IDs | When |
| --- | --- | --- |
| MAP-14's overview of all properties ("All properties" as the Map tab picker's first row), and what tapping a property marker does | MAP-14, O17 | The rest of Sprint 4 (design 4.3); D25 settles that it is reached from S04-5's picker |
| Listing properties with no map point, each with "Place on map"; low-zoom imagery with no signal for the overview | MAP-14, MAP-11 | The rest of Sprint 4 |
| Framing the map point by the property's total acres instead of a fixed zoom | — | Later; a pure function over nothing stored |
| Address suggestions on Android 12 and earlier | — | Later (O30) |
| A switch to turn address suggestions off | NFR-7 | With the Play Store pass |
| "Go to my location" on the "Place on map" screen | MAP-3 | Later |
| More types (a brush pile, a pond, a trough) | MAP-2 | When the owner asks; each is a name and a default picture, no migration |
| Who may change a property's icons once roles exist: Owners and Editors; Viewers see the choices and get no picker (O33) | USR-4 | With USR-4 (Next): the check attaches in `setPicture`; nothing stored changes |
| For the icon choices (design section 8): advice when two symbols of a property show the same picture; "Reset all icons"; a search box in the picker; copying one property's choices to another; a line saying another phone chose a picture this version lacks; icon packs added without a release | MAP-13, SYN-4 | Later, when asked; none needs a schema change. The "another phone" line comes with sync |
| Changing the property marker's picture | MAP-14 | Not planned: it is fixed so MAP-14's overview looks the same for every property (D26) |
| The report (RPT-6) drawing the property's own pictures and legend | RPT-6 | With the report; it reads the scene's pictures and `pictureFor` (D26) |
| An iOS adapter for `AddressLookup` | NFR-12 | Later (D23) |
| The other carried-over items (1 to 15, 17 to 24 and 26 to 28; item 25 unless S04-4 AC8 is built) | see the list below | The rest of Sprint 4 |
| A root dialog of the last property's ("Move Feeder 4 here?", "Discard this drawing?") closed when a link changes property, by removing just that route (triage R3.2) | USR-2, D25 | The rest of Sprint 4, with carried-over item 3's rule for forms and notification routes |
| `OpensForProperty` selecting and listening again when its link names another property (triage R6.4) | USR-2, D25 | When a link from outside the app opens `/map?propertyId=`, or properties can be deleted; no link in the app reaches it today |
| Tapping the picker's current tile closes it with no write, so a choice this build lacks isn't reset by a look (triage R6.1) | MAP-13, SYN-4 | With sync, before another phone's choices can arrive |
| How a soft-deleted icon choice comes back, which writes `picture` and `deleted_at` together today (triage R6.2) | SYN-4 | The architect's sync design pass ("Planned so far", item 3), with D3's cascade |
| The empty card's condition written out, not "the start is Texas" (`MapView.isEmpty`, triage R2.7) | MAP-14 | With MAP-14's overview |
| Housekeeping: `LookupCheckTexts.entry` unused, `FeatureActivityChoices.isOutsidePlan` used only by tests and easily misread, `debug_checks.dart`'s comment (triage R1.4) | — | The rest of Sprint 4; no user meets them |
| Asking again, once signal returns, for an address whose lookup came back "unavailable", with a rule that can't loop (triage R8.4) | O24, D23 | The rest of Sprint 4, or sooner if the owner meets it |
| `lookupQuery` leaving out a State over 2 or a ZIP over 10 characters, so nothing is sent that the form can't save (triage R8.7) | NFR-7 | The rest of Sprint 4, with the lookup's next change |
| Not recommended by the design, and not planned: a stored source for the map point; a CHECK tying `address_point` to the address columns; a point for owners' mailing addresses; placing a property from a town or ZIP match; `flutter_svg` or an icon font file; going to the phone's position automatically when the map is empty (NFR-8); looking a stored address up in the background (D23); one JSON column for a property's icon choices, or a soft-deleted row for "Reset to default"; storing the default's id as a choice; reading the icon library from an asset at start; a CHECK listing the picture ids or the symbols | — | — |

### Open questions for v0.3.1

Each has the assumption the developer uses until it is answered.
Numbering continues from `sprint-03.md` (Q170).

**Answered by the owner**

O29 and O30 were answered before the stories were written; O32 and O33
after, with O31 (design section 6, questions 3 and 4).

| # | Question | Assumption |
| --- | --- | --- |
| O32 | The design's question 3: how does the app carry Material Design Icons' Apache 2.0 license? | **Answered by the owner on 2026-12-03 (O32):** a "Licenses" row in About opens Flutter's licenses page, which has an entry "Material Design Icons" holding the Apache 2.0 text, so it reads with no signal; About's "Data sources" also credits both icon sets. Built in S04-6 (AC9, AC10). See Q174 for the page's own title. |
| O33 | The design's question 4: once roles exist, who may change a property's map icons? | **Answered by the owner on 2026-12-03 (O33):** the property's Owners and Editors; Viewers see the choices and can't change them. Nothing in v0.3.1: S04-9 has no role check, and USR-4 adds it in `setPicture` and hides the picker for Viewers (out of scope above). |
| O29 | The design's question 1: may the address lookup's adapter name `geocoding_android` directly? | **Answered by the owner on 2026-12-03 (O29): yes.** S04-1 builds the adapter over `package:geocoding_android/geocoder.dart`, so one request gives each place's parts and point, errors are reported, and the property's search is limited to a box around Texas. The fallback over `Geocoding()` isn't built. |
| O30 | The design's question 2: address suggestions only on Android 13 and later, since below that the package blocks the app's main thread? | **Answered by the owner on 2026-12-03 (O30): accepted.** The owner's phone is on Android 13 or later. On Android 12 and earlier `isAvailable()` is false and addresses are typed by hand, as in v0.3.0, with no notice. Lookups below 13 are out of scope above. |

**New**

| # | Question | Assumption |
| --- | --- | --- |
| Q171 | S04-1 AC9's check needs a build on the owner's phone before S04-3's form exists. How does the owner run it? | A check screen shown only in debug builds (`kDebugMode`), reached from About, in the "WPT debug" APK that CI builds from `sprint-04` on every push and installs beside the release app. It has the four address fields, "Look up", and shows the query, the time taken and every place's parts and point as received. The release APK never shows it. S04-3 removes it, or keeps it debug-only, and says which in its handoff. |
| Q172 | The property marker (S04-4) needs a picture, which O28 doesn't name. Should an address's point (approximate) look different from a placed one? | Material `home`, black on a white disc with the feature points' outline, 32 dp, the same for both sources; the legend's row is "Property location" either way, and Property details says which source it is. *Rechecked for O31 (2026-12-03): still holds, with one change.* The marker is no longer a `MapSymbol` (`MapSymbol.property` is dropped, D26, design 4.6): its picture is the fixed `propertyMarkerPicture`, a glyph picture outside the library, drawn through `MapSymbolIcon`. It isn't in "Map icons" and users can't change it, so MAP-14's overview looks the same for every property. The owner can still choose another fixed picture at QA: a one-line change to `propertyMarkerPicture`. |
| Q173 | In lists that show a type with no feature behind it (the filter sheet's type chips and the feature form's Type list), which picture does "Other point", "Other line" or "Other area" show, now that an "Other" feature shows its activity's icon (O28)? | The filter chips show `featureSymbol(type, null)`, the "No activity" pin, for all three. The form's Type list shows each "Other" type with the form's current activity, so it previews what the feature will look like (the pin with "No activity"). *Rechecked for O31: still holds.* Each picture comes from the property's choices (`pictureFor`), so with "No activity" changed, the chips show the changed picture. |
| Q174 | O32's row is "Licences", as the app writes "centre" and "colour". Flutter's licenses page titles itself "Licenses" (its US English text), so the row and the page it opens are spelled differently. Should the page's title follow the app? | **Answered by the owner on 2026-12-03 (O34):** American English everywhere, so the row reads "Licenses", the same as Flutter's page; no override of Flutter's texts is needed. S04-10 makes the change (AC1) if S04-6 built "Licences". |
| Q175 | Many of the library's 115 pictures share a label, sometimes within one set: "Corn", "Road", "Camera", "Fence", "Tractor", "Drop", "Flashlight", "Forest", "Grass" and others (Material Design Icons has two "Road"s). S04-9's picker sorts "All icons" by label and reads each tile's label to screen readers, so tiles with the same label sort and sound alike. How are they told apart? | Sort by label, then by set (Material icons, game-icons.net, Material Design Icons), then by id. A tile whose label other pictures share reads its place among them after the label, in that order: "Road, 1 of 3", "Road, 2 of 3". The same holds in "Suggested". The labels in `map-symbol-library.json` stay as they are; if the owner prefers distinct labels, the file and the generated constants change, with no stored data (ids are what is stored). |

### For the next requirements re-export

From design section 7 ("Also for the analyst"). The main session updates
`docs/requirements.md` from this list; the wording is a suggestion.

1. **PLN-1:** the optional physical address may be looked up online while
   typed (O24), and the property's map point comes from its boundary, else
   a placed point, else the address's point, else none (D22, O25). This
   replaces `sprint-03.md` section 5 item 1's "never looked up online" and
   item 3's "The address is never geocoded".
2. **MAP-2:** points add "trap" and "erosion structure" (with S04-8).
3. **MAP-13:** an "Other" feature shows its activity's icon (O28). Added
   for O31: a property's members can change the picture of each type and
   of each activity's icon (and "No activity"), choosing from the app's
   picture library; the choice is the property's, shared by everyone on
   it; "Reset to default" goes back to the app's picture; the legend,
   filters, feature form and the report show the property's own pictures.
   The property's own marker keeps one fixed picture.
4. **MAP-14:** the overview of all properties is reached from the Map
   tab's property picker (D25).
5. **NFR-2:** a fifth exception, address suggestions (Android's Geocoder).
   **NFR-7:** a third exception: address text the user types is sent to
   Google through the phone's address lookup, to suggest matches (the
   About screen says so).
6. **Data model** (O31, D27): a new shared entity, a map icon choice:
   property, symbol, picture (null for the app's default), one per
   property and symbol.
7. **USR-4's roles table** (O33), when USR-4 is designed: Owners and
   Editors may change a property's map icons; Viewers can't.
8. **NFR (licenses), if the requirements want it stated** (O31, O32):
   About credits every icon set and author shipped in the app, and a
   "Licenses" row opens the licenses of the icon sets and packages the app
   is built from, readable with no signal.

## v0.4.0: the rest of Sprint 4

Written by the analyst on 2026-12-04, while the owner is away (about 10
hours, with no one to answer questions). Sources:

- the architect's map overview design (`docs/design/map-overview.md`,
  quoted as "overview design 4.1" and so on). Its section 8 proposes
  S04-12 to S04-18 and the points their criteria pin. Its section 5
  settles carried-over items 3, 13 and 24 and gives notes on the others;
- the decisions D28 to D31 (`docs/design/decisions.md`), accepted by the
  owner on 2026-12-04 (O36);
- "Carried over from Sprint 3" (items 1 to 28, below);
- the rows v0.3.1 left for the rest of Sprint 4: its out of scope table and
  the "Later" rows of "Observations triaged before release";
- QA round 8d's observation R8d.1 (`docs/qa/sprint-04-report.md`).

D28 to D31 were proposed when this plan was written. The owner accepted
them on 2026-12-04 (O36), with the overview design's answers as
recommended, so MAP-14's stories (S04-12 to S04-18), the "Discard
changes?" stories (S04-19, S04-22, S04-33, then S04-25), S04-34 and
S04-35 are built now, in the order under "Build order". None of D28 to
D31 stores anything.

Updated by the analyst on 2026-12-04 from the owner's answers of that day
(O36 to O42) and two reports and a request from the owner's phone:

- S04-38 stays (O38). Q182 (O39), Q183 (O40) and Q184 (O41) became
  S04-40, S04-41 and S04-42. CLAUDE.md's `analyzer` row was updated by the
  main session (O42, Q185).
- The owner's report that options at the bottom of forms are cut off by
  Android's 3-button navigation bar became S04-43, early in the order.
- The owner's request for a box on an owner card saying the owner's
  mailing address is the property's became S04-44.
- The owner's question about address suggestions coming sooner is
  answered with no story (Q186).
- **Coming, not yet stories:** county lines and names on the overview, as
  an option the user turns on (O37): the architect is designing it in a
  new section of `docs/design/map-overview.md`, and S04-17 will likely
  change. Changes to the map by year (the owner: features moved from one
  year to another): the architect is designing it in
  `docs/design/map-history.md`, likely for v0.5.0. The analyst writes
  their stories once the designs are in. *(2026-12-05: the county lines
  are S04-17, changed, and S04-45; the map by year is v0.5.0's, O49 and
  O50.)*

Updated by the analyst on 2026-12-05 from the owner's answers of that day
(O43 to O52), the architect's revision of `docs/design/map-overview.md`
section 10 for the Census Bureau's county file ("overview design 10.5"
and so on), and QA rounds 23 and 24:

- **County lines and names** (D32 to D34 accepted, O43; the "All
  properties" map only, O44; the Census Bureau's file, O45; `maxZoom` 10,
  O51; D39 accepted, O52): S04-17 is changed to ship the Census file's
  outline of Texas and the data the option reads, with About's credit,
  and S04-45 adds the option. S04-12 and S04-13, `Done`, each have a
  dated note. Q188 and Q189 are answered, and so are the design's
  questions 3 and 4 (O51, O52).
- Q187 (O46) and Q190 (O47) are answered as built; nothing changes.
- **Q191 (O48): yes.** S04-48 counts a practice chore toward the last
  notification only while its practice is in the plan from today on.
- **Observations 88 to 95** (rounds 23 and 24) are triaged under
  "Observations triaged during v0.4.0": 89 and 91 became S04-49, 94 a
  sentence in "Texts and labels", and 95 a sentence in S04-35 AC13.
  D04-13 (round 24) is fixed in S04-34's batch, with no story.
- **Observations 96 to 114** (rounds 25 to 27) are triaged under
  "Observations triaged during v0.4.0": 104 became S04-50 (optional), and
  96, 97, 101 and 107 criteria of S04-35 (AC15, AC16, AC9). D04-16 and
  D04-17 (round 27) are fixed in S04-48 and S04-49's batch, and D04-15
  (round 26) in S04-35's, with no story.
- The map by year (O49, O50) is for v0.5.0; its stories come with
  Sprint 5.

### Goal

The Map tab's property picker offers "All properties", a map of every
property at its map point. Each marker has its name, markers that would
overlap become one with a count, and each property opens its own map. The
properties not yet on the map are listed with "Place on map". It works with
no signal, over an outline of Texas, with county lines and names as an
option the user turns on (added on 2026-12-05; O37, O45). Alongside it,
the app stops dropping
work silently: a form asks before it discards changes, and so does a tapped
reminder over a changed form. Reminders warn before they run out, and saving
imagery stops when it can't go on. The small fixes carried over from
Sprint 3 are done. Added on 2026-12-04 from the owner: every form keeps
its last controls above Android's navigation bar, an owner card keeps a
State typed on its own and can take the property's address, the last
notification counts only what can still bring a reminder, and saving
imagery stops after a minute with no answer. Nothing in it needs a
network, a schema change or a new package.

### What this plan covers

Each carried-over item and each item v0.3.1 deferred, with where it goes.

| Item | Where |
| --- | --- |
| 1 An error while closing "Edit plan" | S04-34 |
| 2 A position found after leaving the Map tab | S04-30 |
| 3 "Discard?" prompts on forms (observations 186, 121, 215) | S04-19 (the guard, the entry form, a tapped reminder), S04-22 (the other forms), S04-33 ("Edit shape"). Settled by D31 (overview design 5.1) |
| 4 The new-feature route's `accuracy` | S04-30 |
| 5 An owner card with only its State changed | S04-27 |
| 6 S03-14's small rule gaps | S04-26 (observations 191 to 193), S04-28 (observation 194) |
| 7 Refusals behind `on Exception` (observations 195, 216, 236) | S04-34 |
| 8 "Remove B.pdf?" for a deleted plan file | S04-29 |
| 9 The import wizard once its property is deleted | **Not this sprint:** only sync can delete a property under an open wizard. It goes with the sync design pass (overview design 5.6) |
| 10 The point limit in `areaProblem` | S04-28 |
| 11 Holes and parts checked against each other | S04-28 for "never show a negative acreage". The two new shape problems move to the sprint that builds MAP-7 (Next), where such shapes first arrive (overview design 5.6) |
| 12 A stored tile that isn't an image | S04-23 |
| 13 A last notification when scheduled reminders run out | S04-20 (overview design 5.2, Q180) |
| 14 "Add my position"'s warning while drawing | S04-30 |
| 15 "Show" also sets "Any year" | S04-31 |
| 16 "Put your property on the map" only for an empty property | **No longer applies:** done by S04-4 AC5 (v0.3.1; QA round 2) |
| 17 The Entry screen's line for a boundary this version can't read | S04-29 |
| 18 The map's other messages lift the overlays | S04-32 |
| 19 Saving imagery stops when it can't go on | S04-24, built on S04-23's results (overview design 5.4: no decision needed) |
| 20 A hidden feature opened from an entry | S04-31 |
| 21 About's imagery sentence | S04-29 |
| 22 Photos being prepared for a feature whose sheet was closed | S04-26 |
| 23 The entry form while Save waits | S04-25 |
| 24 Android's own backup brings the phone's "already asked" records | S04-21 (overview design 5.3 confirms the fix) |
| 25 The "Go to my location" dot takes a tap on a point's center | **No longer applies:** done by S04-4 AC8 (v0.3.1; QA round 2 passed it) |
| 26 A chore's preset and days chosen under the other "Repeats" | S04-29 |
| 27 Shape checks while editing, and the form's size | S04-33 |
| 28 Housekeeping | S04-35 |
| v0.3.1: MAP-14's overview and what tapping a property marker does | S04-12 to S04-15; S04-18 (optional) for the marker on a property's own map |
| v0.3.1: properties with no map point; low-zoom imagery with no signal | S04-16; the outline of Texas instead of imagery (S04-17, D30, Q178) |
| Triage R3.2: a root dialog left over Home after a link changes property | S04-19 (D31: the Home route closes the old screen's dialogs) |
| Triage R1.4: small dead code and wording | S04-35 |
| Triage R2.7: `MapView.isEmpty` means "the start is Texas" | S04-35. MAP-14 doesn't need it: the overview has its own view (overview design 5.6) |
| Triage R8.4: asking again for an "unavailable" address | S04-27 (overview design 5.5's rule) |
| Triage R8.7: State and ZIP limits in the query | S04-27 |
| QA round 8d, R8d.1: the correction keys on the part last edited | S04-27 |
| Triage R6.4: `OpensForProperty` selecting again | **Not this sprint:** no link in the app reaches it, and the overview doesn't depend on it (overview design 4.1) |
| Triage R6.1 and R6.2: icon choices from another phone | **Not this sprint:** with sync |
| O39: an owner card keeps a State typed on its own (Q182) | S04-40 (added on 2026-12-04) |
| O40: the last notification counts only what can still bring a reminder (Q183; observations 6 and 7) | S04-41 (added on 2026-12-04) |
| O41: saving imagery also stops after 60 s with no answer (Q184; observation 19) | S04-42 (added on 2026-12-04) |
| The owner's report: options at the bottom of forms cut off by Android's 3-button navigation bar | S04-43 (added on 2026-12-04) |
| The owner's request: a box on an owner card for "the mailing address is the property's" | S04-44 (added on 2026-12-04) |
| The owner's question: address suggestions sooner, while typing | **No story:** as designed (Q186) |
| O37: county lines and names on the overview, as an option (O43 to O45, O51, O52; overview design 10) | S04-17 (changed on 2026-12-05: the Census Bureau's outline, the lines' data and About's credit) and S04-45 (the option, added on 2026-12-05) |
| The owner's question: changes to the map by year | **Not this sprint:** v0.5.0, before Drive sync (O49, O50; `docs/design/map-history.md`, D35 to D38), with Sprint 5's stories |
| O48: a practice chore counts toward the last notification only while its practice is in the plan from today on (Q191; v0.4.0 observation 68) | S04-48 (added on 2026-12-05) |
| v0.4.0 observations 89 and 91: the owner box's hint in the disabled color, and its guard row's `shows` | S04-49 (added on 2026-12-05) |
| v0.4.0 observation 104: opened with no signal, the offline banner comes after the overview's first fit and can cover the top marker | S04-50 (added on 2026-12-05; optional) |
| D04-15, D04-16 and D04-17 (QA rounds 26 and 27; minor, older than the stories QA was checking) | D04-16 and D04-17 in S04-48 and S04-49's batch; D04-15 in S04-35's (added on 2026-12-05; no story) |

### Build order

At most two developers. MAP-14 comes first because it is the sprint's
headline, in the architect's order: the rules and the scene, then the surface
and "All properties" in parallel, then the overview map, then the properties
that aren't on the map. Beside it, the second developer takes the riskiest
of the other items first: the "Discard changes?" guard, which touches every
form and the notification route, then reminders and restore. Stories that
touch the same files never run at the same time. In particular, every story
that changes `features/map/map_screen.dart` runs in the first developer's
column, one after another.

**Updated on 2026-12-04 after the owner's answers (O36 to O41).** This
order replaces the first plan's steps 1 to 11. The stories that didn't
follow D28 to D31 were built while the owner was away and are `Done`
(S04-20, S04-21, S04-23, S04-24, S04-26 to S04-32 and S04-36 to S04-39;
see "While the owner was away" below). The rules are the same: at most two
developers; every story that changes `features/map/map_screen.dart` runs
in Developer 1's column, one after another; stories that touch the same
files never run at the same time.

S04-43 comes first in Developer 2's column: the owner meets it on every
form, and it touches the same forms as S04-19 and S04-22, so their guards
are built over its padding. If S04-19 has already started when this
lands, S04-43 takes Developer 2's next free step instead and the column
otherwise keeps its order. Both orders are safe, since the two run one
after the other in one column.

| Step | Developer 1 | Developer 2 | Why this pairing is safe |
| --- | --- | --- | --- |
| 1 | S04-12 The overview's rules and scene (being built) | S04-43 Every form's last controls stay above Android's navigation bar | Pure map code (`core/domain/map/overview.dart`, `core/map/map_scene.dart`) against the bottom padding of pages, sheets and their scroll views, and a new guard test. S04-43 changes nothing in `core/map/` or `core/domain/map/`, and not `map_screen.dart`. |
| 2 | S04-13 The surface draws and reports property markers | S04-19 "Discard changes?": the guard, the entry form and a tapped reminder | The surface files (`core/map/map_surface.dart`, `core/map/surface/`, `core/map/property_marker.dart`, the fake) against the guard, `core/app/form_guards.dart`, `core/app/notifications.dart` and the entry form (after S04-43). |
| 3 | S04-14 "All properties": entering and leaving the overview | S04-41 The last notification counts only what can still bring a reminder; then S04-42 Saving imagery stops after a minute with no answer (one batch) | The selector, `app.dart`, the switcher sheet, `PropertyTitle` and `MapScreen` against `core/domain/reminders/schedule_ends.dart`, then `core/map/imagery_downloader.dart` and `core/domain/map/tile_math.dart` (S04-12, which may add to `tile_math.dart`, is merged by then). |
| 4 | S04-15 The overview map | S04-22 "Discard changes?" on the other forms | The overview and the overlays moved out of `map_screen.dart` against the property form, owner cards, feature form, chore editor and practice editor. |
| 5 | S04-16 Properties that aren't on the map | S04-25 The entry form while Save waits | The source texts' move (`property_texts.dart`, `map_point_row.dart`, Property details), `overview_map.dart`, `overview_sheet.dart` and the selector (`core/app/current_property.dart`, S04-16 AC9) against `entry_form_screen.dart` and the guard's registration (`core/widgets/discard_guard.dart`, S04-25 AC6) (S04-19 is merged). |
| 6 | S04-18 The marker's sheet on its own map (optional), then S04-33 Editing a shape | S04-40 An owner card keeps a State typed on its own; then S04-44 An owner's mailing address can be the property's (one batch) | `map_screen.dart`, `features/map/drawing/` and the feature form's Size against `core/domain/property_details_input.dart`, `owner_cards.dart`, `property_form_screen.dart` and `property_texts.dart`. S04-22 (owner cards' guard) and S04-16 (`property_texts.dart`'s move) are merged. S04-33 needs S04-22 and S04-28. |
| 7 | S04-34 Failed writes show a message (being built, with D04-13's fix); then S04-47 A reminder tapped while a form saves, and "Discard" with photos being prepared; then S04-48 A practice chore counts toward the last notification only while its practice applies, and S04-49 The owner box's hint is easy to read (one batch, with the fixes of D04-16 and D04-17) | S04-46 The overview's fit keeps markers below its status cards; then S04-17 The outline of Texas and the county lines' data; then S04-45 County lines and names; then S04-50 The overview fits again when the offline banner comes after its fit (optional) | S04-34 runs after every other story that touches the entry form, the map, the import wizard and Property details, and (AC9 and AC10, added on 2026-12-04 from v0.4.0 observations 78 and 76) the property form, the feature form and the chore editor: S04-33 (the feature form) and S04-40 and S04-44 (the property form) are merged by then, and so is S04-25, whose guard rule (AC6) AC10 uses. S04-17 (changed on 2026-12-05) touches `overview_map.dart`, `core/map/map_scene.dart`, the real surface, a new asset with its script in `app/tool/` and its parser in `core/map/`, About's data sources and two tests that pin reference lines, none of which S04-34 changes; it no longer touches `pubspec.yaml`. S04-46 (added on 2026-12-05 from v0.4.0 observation 79) touches `overview_map.dart`, `map_overlays.dart`, `FitToBounds` in `core/map/map_surface.dart`, the real and fake surfaces' fit and `core/domain/map/overview.dart`, none of which S04-34 changes. It comes before S04-17, which changes `overview_map.dart` too, and it doesn't wait for the county design. S04-47 (added on 2026-12-05 from v0.4.0 observations 84 and 86) runs after S04-34 in the same column: both change the entry form, and its AC2 needs the `busy` that S04-34 AC10 gives the four other forms. It touches `core/app/notifications.dart`, `core/app/form_guards.dart`, `core/widgets/discard_guard.dart`, `core/widgets/photo_list.dart` and the entry form, none of which S04-46, S04-17 or S04-45 changes. Added on 2026-12-05: S04-45 (O37, O43, O44) follows S04-17 in the same column, since both change `overview_map.dart`, `map_scene.dart` and the real surface; it also touches the fake surface, `map_buttons.dart`, `local_settings_repository.dart`, a new `core/domain/map/county_names.dart` and a new sheet in `features/map/`, none of which Developer 1's stories change. S04-48 (O48) changes `core/domain/reminders/schedule_ends.dart`, `core/domain/dashboard.dart` and their tests, which no other `Todo` story touches. S04-49 (observations 89 and 91) changes `features/properties/owner_cards.dart` and one row of S04-43's guard list, after S04-34, whose AC9 and AC10 change the property form. Neither touches what S04-47 changes, so the two are one small batch after it. S04-45's new guard row and S04-49's changed one are in the same test file; as the note on S04-43's guard says, that is part of each story, not a reason to reorder. Added on 2026-12-05 from QA round 27: D04-16's fix changes `features/log/entry_form_screen.dart` (`_addPhotos`), and D04-17's `features/map/boundary_sheet.dart` and `features/map/feature_sheet.dart`; none of these is changed by S04-48, S04-49, S04-45 or S04-50, and neither fix touches `map_screen.dart`. S04-50 (observation 104) changes `overview_map.dart`, so it starts once S04-45 is `Done`; if S04-45 comes back from QA, its fix and S04-50 are one batch. |
| 8 | S04-35 Housekeeping, alone, last, with D04-15's fix | — | It renames and moves code many stories touch (the location provider, dead code, `pubspec.yaml`), so it runs once they are merged. D04-15's fix (added on 2026-12-05) changes `core/map/surface/flutter_map_surface.dart`, which S04-45 changes too, so it waits for S04-45 to be `Done`; S04-35 AC9 already edits that file's comments. |

- **S04-17** needs S04-12, S04-13, S04-16 and S04-46. *Changed on
  2026-12-05:* the county design is in (overview design 10; D32 to D34
  accepted, O43; D39, O52), the data is in the repository
  (`docs/design/data/texas-counties-census-500k.json`, O45) and `maxZoom`
  10 is the owner's (O51), so it waits for nothing else. It no longer
  touches `pubspec.yaml`. If it isn't `Done` when everything else is,
  v0.4.0 ships without the outline and without S04-45, and nothing else
  changes.
- **S04-45** (added on 2026-12-05) needs S04-17. If it isn't `Done` when
  the rest is, v0.4.0 ships with the outline and without the option;
  nothing else depends on it (overview design 10.13).
- **S04-48 and S04-49** (added on 2026-12-05) are small and touch
  different files, so they are one batch.
- **Defects D04-15 to D04-17** (added on 2026-12-05; QA rounds 26 and 27;
  minor, and none caused by the story QA was checking) need no story and
  no owner answer. Each is fixed in a batch that has a story, and is
  fixed when QA's skipped test passes unskipped: D04-16 and D04-17 in
  S04-48 and S04-49's batch (S04-49's notes), and D04-15 in S04-35's
  (S04-35's notes), after S04-45, since both change the real map surface.
  D04-15 needs no architect pass first: D30 says what and D21 where, and
  both ways in S04-35's notes stay in the surface. If neither works in
  flutter_map 8.3.2, the developer stops, and the main session asks the
  architect.
- **S04-50** (added on 2026-12-05) is optional, like S04-18: if it isn't
  `Done` when the rest is, it moves to the next release, and nothing
  depends on it.
- **S04-18** is optional. It can slip to a later sprint at no cost.
- **One batch:** S04-41 and S04-42 are small and touch different files.
  S04-40 and S04-44 both change the owner cards, so S04-40 is built first
  in their batch.
- **S04-43's guard:** its scan (S04-43 AC5) fails when a page, sheet or
  dialog isn't on the guard's list, so the stories after it that add one
  (S04-15's marker sheet, S04-16's "Not on the map" sheet, S04-19's and
  S04-33's dialogs, S04-44's box on the property form, and S04-45's "Map layers" sheet,
  added on 2026-12-05) add a line to that
  list. That is part of each story, not a reason to reorder. Each new
  row's `shows` names something only the full surface has (a field or a
  button), not only the screen's type, which also matches the screen's
  empty or error state (v0.4.0 observation 50).
- **S04-19's dialog and S04-25's message** are built after S04-43, so the
  guard checks them as they arrive.

**While the owner was away (main session, 2026-12-04; kept as a
record).** D28 to D31 were proposed, and `decisions.md` said no story
follows them until the owner accepts them (Q181). So until the owner
answered, only the stories that don't follow them were built: S04-12 to
S04-19, S04-22 and S04-33 waited, and so did S04-25 (it needs S04-19),
S04-34 (it runs after the stories that touch the same screens) and S04-35
(last). The order meanwhile, keeping the same pairing rules (every story
in it is `Done`):

| Step | Developer 1 | Developer 2 |
| --- | --- | --- |
| A | S04-30 The map's position | S04-20 The last notification, then S04-21 What a restored phone forgets |
| B | S04-28 Shape rules | S04-26 Photos: rule gaps and photos being prepared |
| C | S04-31 "Show" brings a hidden feature back (after S04-26) | S04-23, then S04-24 (one batch) |
| D | S04-32 The map's messages and the tool bars | S04-29 Four small fixes users could see |
| E | — | S04-27 The address form's fixes |
| F | S04-36 Photos saved after their feature is deleted go with it (after D04-10's fix is merged) | S04-37 An accuracy too large to show is shown as none |
| G | S04-38 "Show" keeps a year that doesn't hide the feature | — |
| H | S04-39 A photo that wasn't saved never says it was added (after S04-36 and S04-38 are merged) | — |

Steps F and G were added on 2026-12-04 by "Observations triaged during
v0.4.0 (owner away)" (below). None of the three stories follows D28 to
D31, changes the schema or a stored name, or adds a package. S04-36 and
S04-38 run one after the other in one column, because both may touch
`features/map/feature_sheet.dart`. S04-37 touches the accuracy texts in
`core/domain/` and their callers (the drawing bar, Move, the feature form,
the map point row, the Entry screen's line and the photo location), none
of which S04-36 or S04-38 changes.

Step H was added on 2026-12-04 from v0.4.0 observations 44 and 45. S04-39
follows no proposed decision and changes no schema, stored name, text or
package. It changes `core/widgets/add_photos_sheet.dart` and
`features/map/feature_sheet.dart`, so it runs in the column that built
S04-36 and S04-38, after both.

The owner accepted D28 to D31 on 2026-12-04 (O36), so MAP-14 and the
"Discard changes?" stories follow the updated order under "Build order";
the overlays S04-32 touched are moved by S04-15 as written.

v0.4.0 ships when S04-12 to S04-16, S04-19 to S04-44 and S04-46 to
S04-49 are `Done` (S04-36 to S04-38 added on 2026-12-04 by the triage
below, S04-39 the same day from observations 44 and 45, S04-40 to S04-44
the same day from the owner's answers O39 to O41, report and request,
S04-46 on 2026-12-05 from observation 79, S04-47 the same day from
observations 84 and 86, S04-48 the same day from O48, and S04-49 from
observations 89 and 91), with D04-15 to D04-17 fixed (QA rounds 26 and
27; see the note on these defects above). S04-50, added on 2026-12-05
from observation 104, is optional: if it isn't `Done` when the rest is,
it moves to the next release. S04-17 and S04-45, changed and added on
2026-12-05 for the county lines (O43 to O45), are planned for v0.4.0. If
S04-45 isn't `Done` when the rest is, v0.4.0 can ship with the outline
and without the option; without S04-17 it ships with neither (overview
design 10.13). Nothing else depends on them. S04-18 is `Done` (QA round
24). With S04-17, v0.4.0's release notes credit the U.S. Census Bureau
for the outline and the county lines (D39). A `[manual, Needs device]`
criterion (S04-42 AC8, S04-43 AC6, S04-33 AC5, S04-17 AC10, S04-45 AC12)
is recorded when the owner or QA sends it, as for S04-24 AC6; it doesn't
hold the story's other criteria. The owner's phone checks
still open from v0.3.1 (S04-1 AC9, S04-3 AC9, D04-5 criterion 7, S04-11
AC4) are recorded when the owner sends them. They aren't stories here.
S04-25's optional phone check (the three steps in its handoff) is
recorded the same way, and is also run with TalkBack on (added on
2026-12-05 from v0.4.0 observation 87): after a double tap on Save, what
TalkBack says when the wait starts (Save's label becomes "Finding your
position…" or "Saving photos…"), and whether it reads "Saving… The form
closes when the entry is saved." when Back is pressed during the wait.
If nothing is said when the wait starts, a small later story adds an
announcement (NFR-10, Next); none is built before the check.

Added on 2026-12-05 from QA rounds 23 and 24 (with v0.4.0 observations
89 and 90): these checks are recorded the same way when the owner sends
them, and none holds a story.

- **The owner card's box with TalkBack** (S04-44; round 23's steps 1, 2
  and 4). On Add property, "Add owner", the disabled box under Name is
  one stop that reads "Mailing address is the property's address", "Type
  the property's address above first.", "not checked", "checkbox" and
  "disabled" (in any order), and a double tap does nothing. With a
  street typed above and the box checked, the next swipe reaches Street
  or PO box: record whether it reads the property's street and says
  "read only" (observation 90). A tap on a checked card's Street brings
  no keyboard, and a long-press still copies. If the copied fields read
  as broken, a small later story gives them a sign; none is built before
  the check.
- **The box's hint in daylight** (round 23's step 3), in the light and
  dark themes, once S04-49 is built (observation 89).
- **S04-33 AC5** (`[manual, Needs device]`; round 24's steps 1 to 3): on
  a release or profile build, draw an area with as many points as is
  practical, tap Finish, type a 20-letter name quickly, delete it and
  type in Notes; record any lag, the phone and the point count. Its
  optional step 4: on the seeded 2,000-point boundary, "Edit shape",
  drag a handle and let go, and record whether letting go stalls.
- **S04-18 AC3 with TalkBack** (optional; round 24): on a property's own
  map with its marker showing, the marker is read on its own as
  "Property location, Home Ranch" and "button", not with the map's
  credit, and a double tap opens its sheet; while a line is being drawn
  it is read with the credit, and a double tap does nothing.

Added on 2026-12-05 from QA rounds 25 to 27 (with v0.4.0 observations 98,
104, 105, 106 and 112, and D04-16): these checks are recorded the same
way when the owner sends them, and none holds a story.

- **Failed writes' messages over a sheet** (S04-34, optional; round 25's
  steps 1 to 5). It needs a debug build in which the developer has made
  `PropertyRepository.clearBoundary`, `FeatureService.softDelete` and
  `MapFilterStore.save` throw (a local change, never committed); only a
  broken database makes these writes fail on a phone. In the light theme,
  on a 360 dp wide phone if possible: on the boundary's short sheet,
  "Delete boundary", then "Delete": "The boundary couldn't be deleted."
  shows at the bottom of the sheet, over it and above the navigation bar,
  for about 4 seconds; record whether covering "Delete boundary"
  meanwhile reads badly (observation 98). On a feature's sheet dragged to
  full height and then to about half, "Delete", then "Delete": "The
  feature couldn't be deleted." at the sheet's bottom at either height,
  and dragging the sheet by the message still moves it. "Filters", a
  chip: "The change couldn't be saved." over the filter sheet, and the
  chip back as it was. The same in the dark theme (the message stands out
  from the sheet), and, optionally, the first step with TalkBack on (the
  message read out when it appears, "Delete boundary" still reachable
  and double-tappable). If the message over the last button reads badly,
  a small later story moves it; none is built before the check.
- **S04-17 AC10, with S04-46's checks** (`[manual, Needs device]`; round
  26's steps 1 to 7, on the release build). Two properties placed far
  apart and one not placed; the Map tab's title, "All properties": the
  "Not on the map" card at the top left and every marker below it. Watch
  the moment the overview opens: record whether a dark gray frame shows
  as a flash before the map (observation 105) and whether the opening
  hitches (observation 106). With signal, "Show all properties": the
  white outline of Texas under the markers, and the marker nearest the
  top left opens its own sheet, not "Not on the map". At Android's
  largest text size, "Show all properties": every marker below the card.
  In airplane mode, the overview left and opened again: record whether
  the offline banner comes after the map and then covers a marker
  (observation 104; once S04-50 is built, the camera fits again then);
  "Show all properties" puts every marker below the card and the banner,
  and the outline still shows on the gray background. Pinch in on the
  state's edge until the screen is less than about 20 miles across (the
  camera's zoom 10.5): the outline goes, and a little farther out it is
  back; pinch slowly through several zoom levels and record any stutter.
  Settings, About: "State outline and county lines: U.S. Census Bureau,
  2023 cartographic boundary files", "Retrieved Dec 5, 2026" and the
  link, which opens the Bureau's directory in the browser; record whether
  About's first opening hitches too. Record the phone, the build and what
  was seen at each step. If the openings hitch, a small later story moves
  the file's parse off the main isolate (observation 106); if the gray
  frame shows as a flash, the measuring frame is looked at again; none is
  built before the check.
- **S04-47's photos after "Discard"** (optional; round 27's steps 1 to 3,
  on the release build, with D04-16's fix). On a new entry, "Add photos",
  "Choose from gallery", about 10 large photos; while they are being
  prepared, Back, then "Discard": the form closes at once and the screen
  under it shows; a message afterwards only says that a photo couldn't
  be added, if one couldn't (observation 112). With storage access for
  the app off in Android's settings, on a new entry, "Add photos", "Take
  photo", and right after taking it, Back, "Discard": no message says the
  photo was added or kept in the app (D04-16). Record the phone, the
  build and what was seen.

### Texts and labels

New texts used by these stories. The stories quote them exactly.

| Where | Text |
| --- | --- |
| The Map tab's "Switch property" sheet, first row (two or more properties), and the Map tab's title while the overview shows (S04-14) | "All properties" |
| A marker for several properties, under its count (S04-12, S04-13) | "3 properties" |
| That marker's sheet, its title (S04-15) | "3 properties here" |
| A row's button in a marker's sheet (S04-15) | "Open map" |
| A group's sheet, its button (S04-15) | "Zoom in" |
| The overview's fit button, its tooltip (S04-15) | "Show all properties" |
| The overview's card for properties with no map point, with "Show" (S04-16) | "1 property isn't on the map", "2 properties aren't on the map" |
| That card's sheet, its title (S04-16) | "Not on the map" |
| The overview's offline banner (S04-15) | "You're offline. Imagery you've viewed or saved still shows, and other areas stay blank until you reconnect. Your properties still show." |
| About, "Data sources", the row for the outline and the county lines (the asset's `source.name`; S04-17 AC9; changed on 2026-12-05 with O45 and D39: it replaces "State outline: Natural Earth (public domain)", which was never built) | "State outline and county lines: U.S. Census Bureau, 2023 cartographic boundary files" |
| That row when the file can't be loaded (S04-17 AC9) | "The state and county lines couldn't be loaded." |
| The overview's fourth map button, its tooltip, and its sheet's title (S04-45) | "Map layers" |
| That sheet's switch (S04-45) | "County lines and names" |
| Under the switch (S04-45) | "Approximate. They show when the map is zoomed out." |
| Where a point comes from, in the overview's sheets (S04-15, S04-16, S04-18; existing texts, moved to `core/` by S04-16) | "From the property boundary", "Placed on the map", "From the address (approximate)", "Not placed", "Shape can't be shown in this version" |
| A form with changes, on Back or a tapped reminder (S04-19, S04-22): title, text, buttons | "Discard changes?", "What you changed here won't be saved.", "Keep editing", "Discard" |
| "Edit shape" with changes, on Cancel or Back (S04-33): title, text, buttons (the text, the forms' own from `askDiscardChanges`, added to this row on 2026-12-05 from v0.4.0 observation 94) | "Discard changes to this shape?", "What you changed here won't be saved.", "Keep editing", "Discard" |
| The last notification (S04-20): title, then text (the text is O22's) | "Your reminders stop after today", "Open Wildlife Plan Tracker to keep your reminders coming." |
| Saving imagery stopped by a write failure (S04-24) | "Saving stopped: imagery couldn't be stored on this phone. Free some space and try again." |
| Saving imagery stopped by failed requests (S04-24) | "Saving stopped: the connection was lost. Try again later." |
| The saved imagery section after "Stop", until the open requests end (S04-24) | "Stopping…" |
| The entry form's Back, or a tapped reminder, while Save waits (S04-25; also a reminder whose route is pushed, S04-47, added on 2026-12-05 from v0.4.0 observation 84) | "Saving… The form closes when the entry is saved." |
| Back or a tapped reminder while Save writes on the property form, the feature form, the chore editor or the practice editor (S04-34 AC10, added on 2026-12-04 from v0.4.0 observation 76; the entry form keeps its own, above) | "Saving… The form closes when it's saved." |
| "Add my position" while drawing, beyond 100 ft (S04-30) | "Your position is only accurate to about 160 ft. Tap the map or use "Add point" to place this point exactly, or keep it." |
| A feature's sheet when the filters hide it, with "Show" (S04-31) | "Your filters hide this feature." |
| About's imagery sentence (S04-29) | "Map imagery you view or save is kept on this phone, up to 500 MB, until you clear it in Property details." |
| The Remove dialog for a plan file whose document is deleted (S04-29) | "Remove B.pdf (deleted)?" |
| An owner card's box, under Name (S04-44; the owner's wording, Q187, O46) | "Mailing address is the property's address" |
| Under that box while the property's physical address is empty (S04-44) | "Type the property's address above first." |
| A feature's sheet when the save of two or more photos fails (S04-34 AC8, added on 2026-12-04 from v0.4.0 observation 46; one photo keeps "The photo couldn't be added. Try again.") | "The photos couldn't be added. Try again." |
| A failed Save on the property form, the chore editor and the practice editor (S04-34 AC9, added on 2026-12-04 from v0.4.0 observation 78; the feature form keeps "The feature couldn't be saved.") | "The property couldn't be saved.", "The chore couldn't be saved.", "The practice couldn't be saved." |
| The screen reader's label for the check on "Switch property"'s "All properties" row while the overview shows (S04-14; the developer's text, recorded on 2026-12-04 from v0.4.0 observation 67) | "Shown on the map" |
| The screen reader's label for a row's button in a marker's sheet and in "Not on the map", with the property's name (S04-16 AC8, added on 2026-12-04 from v0.4.0 observation 74; the visible text stays "Open map" or "Place on map") | "Open map, Bar B", "Place on map, Bar B" |

### S04-12 The overview's rules and scene

Status: Done
Traces: MAP-14 (O17; reaches `docs/requirements.md` at the next re-export), D21, D22, D26, D29 (accepted, O36); overview design 4.2, 4.4 and 4.5, finding V3; v0.4.0 observation 48 (AC1's words, changed on 2026-12-04)

Plumbing story: pure Dart, with no screen. It makes every rule the overview
draws from, so S04-13 to S04-16 only show what it decides.

*Note added on 2026-12-05 (O43, overview design 10.13):* what the county
lines design first asked of this story is now in S04-17 and S04-45, and
nothing here changes. `texasBounds` stands as built (overview design
10.5); S04-17 AC8 checks that it holds the Census file's lines and label
points. `SceneReferenceLine` keeps its `id` and `rings` and gains a color
and a width in S04-17 (AC4); the scene gains `referenceLabels` in S04-45
(AC8). The criteria, and the code QA passed in round 13, stand.

**Acceptance criteria**

1. Given a list of properties, in name order as `propertiesProvider` gives
   them, when the overview's placement splits them, then each property that
   `propertyMapPoint` gives a point (from any source: the boundary's inner
   point, a placed point, or the address's point) is placed at that point.
   Each other property is "not on the map", with its reason: no point, or a
   stored point this version can't read (overview design 4.4). A boundary
   this version can't read falls through, as S04-2 AC4 says: with a
   readable point the property is placed there, and alone it is "no
   point". Each property goes
   through `propertyMapPoint` once, and nothing reads the columns a second
   way. The order is kept. [unit]

   *Changed on 2026-12-04 from v0.4.0 observation 48:* AC1's reasons read
   "a stored point or boundary this version can't read", which can't hold
   together with one `propertyMapPoint` call and no second reading,
   because `propertyMapPoint` lets an unreadable boundary fall through
   (D22, S04-2 AC4). "Or boundary" is dropped, as overview design 4.4
   words it. This is what was built and passed in QA round 13 (the
   developer's reading 1), so no code or test changes. S04-16 AC3 and AC5
   follow it.
2. Given placed properties and a zoom, when `groupOverviewMarkers` runs,
   then it follows overview design 4.2. Positions are Web Mercator world
   coordinates in dp at that zoom (256 dp tiles, `tile_math.dart`'s
   formulas without the floor). In list order, a property joins the first
   marker whose anchor is nearer than `overviewMarkerWidth` (96 dp) in x
   and nearer than `overviewMarkerHeight` (56 dp) in y. Otherwise it starts
   a marker and is that marker's anchor. These cases are pinned:
   - two properties at one point give one marker of 2;
   - two far apart give two markers;
   - in a chain A, B, C, where B is near A and C is near B but not near A,
     A and B share a marker and C has its own, and the two markers' boxes
     don't overlap;
   - the same list in the same order gives the same markers;
   - a deeper zoom splits a group;
   - 50 properties in one county at zoom 5 give one marker of 50.
   [unit]
3. Given a seeded random set of 200 points across Texas, at zooms 5, 7, 9
   and 11, then no two markers' boxes (96 by 56 dp, centered on their
   anchors) overlap, and every property is in exactly one marker. [unit]
4. Given placed points, then `overviewStart` gives each row of overview
   design 4.5's table:
   - with no point, a fit of `texasBounds`;
   - with one point, a fit of `texasBounds` stretched to hold it. A point
     outside Texas (for example in Oklahoma) is inside the fit;
   - with two or more points, a fit of their bounds with
     `overviewFitPadding` (72 dp), going no deeper than `propertyZoom`
     (15);
   - with two or more all at one point, the camera centered on it at
     `propertyZoom`.
   [unit]
5. Given markers, a selected property id (or none) and reference lines,
   when `buildOverviewScene` builds the scene, then it holds:
   - one `SceneProperty` per marker, with the anchor's id as `propertyId`,
     every member's id in `memberIds` (the anchor first), and its `label`:
     the property's name for one, "3 properties" for several;
   - `selected` set on the marker whose members include the selected id,
     and that marker drawn last;
   - the reference lines in `reference`;
   - no boundary, feature, point, sketch or position.
   [unit]
6. Given the property's own map, then `SceneProperty`'s new fields
   (`memberIds` defaults to the one `propertyId`, `label` to null and
   `selected` to false) and `MapScene.reference` (empty) leave the scene
   v0.3.1 built unchanged: the existing scene tests pass as they are. Each
   method that copies a scene (`withMyLocation`, `hiding`, `withSketch`,
   `withMovingPoint`, and any other) keeps `reference`. [unit]
7. Given `core/domain/`, then it stays pure: the existing imports test
   passes, and `texasBounds` and the marker and fit constants live in
   `core/domain/map/`. [unit]

**Notes for the developer**

- **Files:** new `app/lib/core/domain/map/overview.dart`, with the
  placement, `groupOverviewMarkers`, `overviewStart`, `texasBounds`,
  `overviewMarkerWidth`, `overviewMarkerHeight` and `overviewFitPadding`.
  Changed: `app/lib/core/map/map_scene.dart` (`SceneProperty`'s fields,
  `MapScene.reference`, `buildOverviewScene`). New tests in
  `app/test/core/domain/map/overview_test.dart` and
  `app/test/core/map/overview_scene_test.dart`.
- `overviewStart` returns a pure value: bounds, padding and deepest zoom,
  or a point and a zoom. The overview screen (S04-15) turns it into a
  `CameraMove`, as the property map does with `mapStart`. The camera move
  that takes a deepest zoom is S04-13's.
- `texasBounds`: about 25.84 to 36.50°N and 106.65 to 93.51°W (overview
  design 2). Round it outward. S04-17 AC5 checks that it holds the outline.
- A reference line is a list of rings of `GeoPoint`s with an id. Keep its
  type in `core/map/map_scene.dart`, beside the other scene items.
- Grouping is O(n × markers). Fifty properties is nothing; no index is
  needed.
- Nothing is stored. No schema, `local_settings` or backup change.

**Handoff (developer, 2026-12-04)**

The overview's rules and its scene, pure Dart with no screen, built on
`1e1ff3a` (D28 to D31 accepted, O36). No schema, stored name or value,
`local_settings` key, backup content, route, package or county line
(O37) changes. No text is shown yet; "3 properties" is built here and
drawn by S04-13.

- New `app/lib/core/domain/map/overview.dart`:
  - `OverviewPropertyInput` (id, name and the three stored texts:
    `boundary`, `mapPoint`, `addressPoint`) and
    `placeOverviewProperties(inputs)`, which calls `propertyMapPoint` once
    per property and splits them, in order, into `placed`
    (`PlacedProperty`: id, name, point, `MapPointSource`) and `notOnMap`
    (`NotOnMapProperty`: id, name, `NotOnMapReason.noPoint` or
    `.unreadable`, and `detail`, `propertyMapPoint`'s reason, for logs).
  - `overviewWorldPosition(point, zoom)` (dp, 256 dp tiles),
    `groupOverviewMarkers(placed, zoom)` giving `OverviewMarker`s
    (`members`, the anchor first; `anchor`, `point`, `memberIds`).
  - `overviewStart(points)` giving `OverviewFit(bounds, padding,
    maxZoom)` or `OverviewCenter(point, zoom)`, pure values with `==`,
    for S04-15 to turn into a `CameraMove`.
  - Constants: `texasBounds` (25.8 to 36.6°N, 106.7 to 93.5°W),
    `overviewMarkerWidth` (96), `overviewMarkerHeight` (56),
    `overviewFitPadding` (72), `overviewTileSize` (256) and
    `propertyZoom` (15, moved here; see below). `propertyCountLabel(n)`
    gives "3 properties".
- `app/lib/core/domain/map/tile_math.dart`: new `mercatorX` and
  `mercatorY` (the formulas without the floor, fractional zoom allowed).
  `tileColumn` and `tileRow` now floor them; the arithmetic is the same
  operations in the same order, and the existing tile tests pass.
- `app/lib/core/map/map_scene.dart`: `SceneProperty` gains `memberIds`
  (a private named parameter; the getter gives the one `propertyId` when
  none was passed), `label` (null) and `selected` (false), all in `==`
  and `hashCode`. New `SceneReferenceLine` (id and rings of `GeoPoint`s,
  unmodifiable). `MapScene` gains `reference` (default empty), drawn
  first, carried by the private constructor and by `withMyLocation`,
  `hiding`, `withSketch` and `withMovingPoint`. New
  `buildOverviewScene(markers, {selection, reference})`.
- `app/lib/core/map/map_surface.dart`: `propertyZoom` is no longer
  declared here; it is imported from `overview.dart` and re-exported
  (`export ... show propertyZoom`), so every existing caller compiles
  unchanged.

*Tests*

- New `app/test/core/domain/map/overview_test.dart` (28): AC1 (7: each
  source placed; a boundary wins over stored points; no point; unreadable
  points, including an unreadable placed point over a readable address;
  an unreadable boundary falling through; every mix of stored texts
  shuffled, each matching `propertyMapPoint` and in input order; the
  source calls `propertyMapPoint` once and no other reader), AC2 (11:
  world positions against `tileColumn`/`tileRow` and a half level; the
  96 by 56 box; the edges of "nearer" in x and y; and each pinned case:
  one point, far apart, the chain, first marker not nearest, same input
  same markers, deeper zoom splits, 50 in Travis County at zoom 5; empty
  input), AC3 (200 seeded points across `texasBounds` at zooms 5, 7, 9
  and 11, checked with an independent box overlap test, each property in
  one marker; it also checks the counts grow with zoom so the case is
  real), AC4 (7: the constants, each row of 4.5's table, Ponca City OK
  and Lafayette LA outside Texas, and `texasBounds` holding Texas's
  extremes), AC7 (2: `overview.dart` passes `domainViolations`, and the
  constants are declared there and `propertyZoom` isn't declared in
  `map_surface.dart`).
- New `app/test/core/map/overview_scene_test.dart` (12): AC5 (8: one
  `SceneProperty` per marker, its ids and label, "2" and "50
  properties"; selection by a member that isn't the anchor and by an
  anchor, drawn last; no or unknown selection; reference lines; no
  boundary, feature, point, handle, sketch or position; empty markers;
  unmodifiable lists), AC6 (4: the defaults and their equality, the new
  fields in equality, `MapScene().reference` empty and a property's own
  map with none, every copy method keeping `reference`, by identity for
  those that share lists).
- AC6 and AC7 also rest on the existing tests passing unchanged in the
  full run: `map_scene_test.dart`, `map_scene_symbols_test.dart`, the
  map screens' `SceneProperty` expectations, `tile_math_test.dart` and
  `no_flutter_imports_test.dart`.

*Readings where the story was unclear*

- AC1, "a stored point or boundary this version can't read": the
  placement calls `propertyMapPoint` once and reads nothing else, and
  `propertyMapPoint` lets an unreadable boundary fall through (D22). So a
  property whose only stored shape is an unreadable boundary is
  `noPoint` ("Not placed"), as Property details' row shows it today; an
  unreadable boundary with a readable point is placed at that point.
  `unreadable` is only for an unreadable stored point, as overview
  design 4.4 says. Telling the unreadable boundary apart would need a
  second reading of the column, which AC1 forbids; if S04-16 wants
  "Shape can't be shown in this version" for it, that is a change to
  `propertyMapPoint`'s result, not here.
- AC1: the placement takes the stored texts and calls `propertyMapPoint`
  itself, rather than the feature's data calling it (design 4.2's
  diagram), so "once, and nothing reads the columns a second way" is
  pinned by a unit test. S04-14/15's `overview_data.dart` only maps each
  `Property` row to an `OverviewPropertyInput`, and can look a row up by
  id for county and acres.
- AC4, "going no deeper than `propertyZoom`": the pure rule can't read
  `core/map/` (AC7), so `propertyZoom` moved to `overview.dart` and
  `map_surface.dart` re-exports it: one declaration. All three fit rows
  carry `overviewFitPadding` and `maxZoom: propertyZoom`; the story names
  them only for the "two or more" row, and they change nothing for a
  state-sized box, while a lone point near Texas's edge keeps its box on
  screen.
- `texasBounds`: "about 25.84 to 36.50°N and 106.65 to 93.51°W, round it
  outward". The Panhandle's north line is 36.5007°N and the Sabine
  reaches about 93.508°W, so a two-decimal rounding would cut both;
  outward to a tenth of a degree gives 25.8, 36.6, −106.7 and −93.5.
  S04-17 AC5 checks it against the real outline.
- AC3's boxes are "centered on their anchors". The drawn marker has the
  disc's center on the point and the label below (design 4.2), so its
  box is offset, but by the same amount for every marker, so the
  non-overlap holds for the drawn boxes too.
- A group's `SceneProperty.name` is its anchor's name, and
  `approximate` its anchor's (an address's point); the label is what
  says "3 properties". Q172 draws both sources alike, so S04-13 can
  ignore `approximate` on the overview.

*For QA and later stories*

- O37 (county lines and names): `MapScene.reference` holds lines only,
  with no style and no text. A second set of lines is just more
  `SceneReferenceLine`s (a ring is drawn as one line through its points,
  so open county borders work as well as closed rings). If counties need
  a different line style from the outline, or the scene needs county
  names, those are additive: a style field on `SceneReferenceLine` with a
  default, or a new scene list of labels. Nothing here blocks them. One
  thing to settle then: the grouping assumes marker boxes only collide
  with each other, so county name labels would need their own placement
  rule (or to give way to markers).
- `SceneProperty.memberIds` returns a new unmodifiable list each call;
  cheap for the overview's sizes.

*Results* (on `1e1ff3a` plus this change): `build_runner` left the tree
clean; `flutter analyze` no issues; `flutter test` 6,777 passed, 12
skipped, none failed (about 26 minutes). The spelling guard was run
again after this note was written. Changed files formatted with
`dart format`. `[manual]` criteria: none in this story.

**QA (round 13, 2026-12-04, on `7b26579`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 13: S04-12"); all
seven criteria pass, no defect. The placement calls `propertyMapPoint`
once per property and keeps the order; the grouping follows design 4.2
(exactly 96 dp in x, or 56 dp in y, apart is two markers; nearness is to
the anchor), and no two markers' boxes overlap for spread and clustered
sets at every half level from 4.5 to 12, centered or as drawn;
`overviewStart` gives each row of 4.5's table, with points outside
Texas and at one microdegree. `buildOverviewScene` and the scene's new
fields meet AC5 and AC6, and every copy keeps `reference`. `propertyZoom`
has one declaration (`overview.dart`), re-exported by `map_surface.dart`,
and its callers are unchanged; `tileColumn` and `tileRow` give v0.3.1's
results at zooms 0 to 22. The developer's readings 2 to 6 meet the
story and the design: `texasBounds` (reading 4) holds every point of the design's
1:50m outline and 1:10m county lines, and centered boxes (reading 5) are
the drawn boxes moved alike. Reading 1 (an unreadable boundary alone is
"Not placed") follows design 4.4 and D22 but not AC1's words "or
boundary", which can't hold together with one `propertyMapPoint` call:
observation 48, for the analyst before S04-16. Observation 49 (the
marker's drawn box, for S04-13 and the proposed county names) is
trivial. Nothing blocks the proposed D32 to D34. QA added 24 tests in
`app/test/core/domain/map/overview_round13_qa_test.dart` and
`app/test/core/map/overview_scene_round13_qa_test.dart`.

### S04-13 The surface draws and reports property markers

Status: Done
Traces: MAP-14, D21, D26, D29 (accepted, O36), NFR-5; S04-4 AC4 (the marker takes no taps today); overview design 4.2, finding V3; S04-12 AC3 and v0.4.0 observation 49 (AC8, added on 2026-12-04)

Plumbing story: the renderer draws S04-12's markers and reports a tap on
one, on the real surface with blank tiles and on the fake.

*Note added on 2026-12-05 (O43, overview design 10.13):* AC5's "white at
about 60% opacity" is replaced by S04-17 AC4 (D32, accepted on
2026-12-05): reference lines are opaque, each in its own color and
width, and the one expectation that pins 60% changes there. The surface
keeps its reference layer apart from its other layers (S04-17 AC7,
overview design finding C9) and draws the counties' names (S04-45 AC8).
Nothing else in the story changes; its criteria stand as QA passed them
in round 15.

**Acceptance criteria**

1. Given a `SceneProperty` with a label, then the surface draws the fixed
   house picture (`propertyMarkerPicture`, D26) on its white disc, 32 dp,
   with the label under it. The label is one line, ellipsized, white on a
   dark pill. For several members, the disc shows the count instead of the
   house. The disc's center is on the point, checked at zoom 8 and at
   zoom 12. With no label, as on the property's own map, the marker is
   drawn as in v0.3.1. [widget, real surface with blank tiles]
2. Given `onPropertyTap`, when the user taps anywhere in a marker's box
   (`overviewMarkerWidth` by `overviewMarkerHeight`), then the surface
   reports the anchor's id. A double tap on it zooms and reports nothing,
   and a long-press on it reaches the map. Without `onPropertyTap`, a tap
   on the marker reaches the map, as S04-4 AC4 says, and that test passes
   unchanged. [widget]
3. Given a labeled marker, then its touch target is at least 48 dp each
   way, and a screen reader hears a button named with its label ("Hilltop
   Ranch", or "3 properties") whose action is the tap. [widget]
4. Given a selected marker, then it is drawn on top of the others, with the
   wider outline the selected feature points use. [widget]
5. Given `reference` lines, then they are drawn above the tiles and under
   every other layer, 1.5 dp wide in white at about 60% opacity (named
   constants), and they take no taps: a tap on one reaches the map. [widget]
6. Given `FitToBounds` with a deepest zoom, then the camera never goes
   deeper than it; without one, a fit behaves as today. [widget]
7. Given the label's pill in both themes, then the marker passes
   `textContrastGuideline`. Only `core/map/surface/` imports the map
   package (the existing test). `FakeMapSurface` has `tapProperty(id)`,
   which calls `onPropertyTap` as the real surface does. [unit]
8. Given a labeled marker, with a one-word name, a name too long for one
   line ("Rancho Las Golondrinas on the Upper Frio River"), "3 properties"
   and "50 properties", selected and not, at text scales 1.0, 1.3 and 2.0
   and with bold text on, then everything drawn for it (the disc, the
   count or house, the pill and the selected outline) lies inside the box
   S04-12 groups by: `overviewMarkerWidth` by `overviewMarkerHeight` (96 by
   56 dp), horizontally centered on the point, with the disc's center on
   the point. The label is ellipsized within 96 dp and never makes the
   marker taller than 56 dp. The box sits the same distance below the
   centered one for every marker (12 dp with today's 32 dp disc), so
   S04-12 AC3's "no two boxes overlap" holds for the markers as drawn.
   Added on 2026-12-04 from v0.4.0 observation 49. [widget, real surface
   with blank tiles]

**Notes for the developer**

- **Files:** `app/lib/core/map/map_surface.dart` (`onPropertyTap`, the
  deepest zoom on `FitToBounds`), `app/lib/core/map/surface/flutter_map_surface.dart`,
  `app/lib/core/map/property_marker.dart`,
  `app/test/support/fake_map_surface.dart`. Test on the real surface as
  `app/test/core/map/property_marker_surface_test.dart` does.
- The marker is drawn under `IgnorePointer` today
  (`flutter_map_surface.dart`, about lines 393 to 409). With
  `onPropertyTap`, find the tap in `_hitAt` by a tag, as a point's is, so
  a double tap still zooms (overview design 4.2). Keep `IgnorePointer`
  when there is no callback.
- `Marker.alignment` in flutter_map 8.3.2 sets where the box sits around
  the point. The architect read it but didn't run it (overview design 2),
  so pin the disc's center with a test.
- The renderer never groups, never makes a label and never chooses a
  picture (D29). It draws what the scene says.
- (Added on 2026-12-04 for AC8, v0.4.0 observation 49; the main session
  passed it to the developer the same day.) S04-12's grouping keeps
  centered 96 by 56 dp boxes apart (its AC3), which holds for the drawn
  markers only while each fits its box and sits on its point the same
  way. A larger text size can't grow the label past the box: as
  `MapCredit` does (`maxTextScale`, D03-111), let the label follow the
  phone's text size only up to a named cap chosen so it fits. The full
  name is in the marker's sheet (S04-15 AC4) and in the screen reader's
  label (AC3). If the cap leaves names hard to read on the phone, S04-15
  AC12 tunes the two constants. If a test needs the drawn box's offset,
  name it in `overview.dart` beside the two constants rather than writing
  a number in the test (QA's suggestion; a later rule that places things
  around markers would read it there).

**Handoff (developer, 2026-12-04)**

The surface draws S04-12's scene for the overview and reports a tap on a
marker, on `7b26579` (S04-12 merged). No schema, stored name or value,
`local_settings` key, backup content, route, package, screen or county
line (O37) changes. Nothing calls `onPropertyTap` or passes a label yet;
S04-15 does.

- `app/lib/core/map/map_surface.dart`: `MapSurface.onPropertyTap`
  (`ValueChanged<String>?`, the anchor's id). `FitToBounds` gains an
  optional `maxZoom` (null: the layer's deepest, as before), in `==`,
  `hashCode` and `toString`.
- `app/lib/core/map/map_scene.dart`: two constants beside
  `SceneReferenceLine`: **`referenceLineColor = 0x99FFFFFF`** (white at
  60%, ARGB, the one place the color and opacity are set: D32's opaque
  line is `0xFFFFFFFF`, one line) and `referenceLineWidth = 1.5`.
- `app/lib/core/map/property_marker.dart`: `PropertyMarker` gains
  `count` (shown, bold, scaled down to fit, instead of the house) and
  `selected` (outline `selectedPointOutlineWidth`); its defaults draw it
  as before (legend and own map). New `LabeledPropertyMarker`: a box of
  `overviewMarkerWidth` by `overviewMarkerHeight` (96 by 56) with the
  32 dp disc at the top (`discCenter`, 48, 16, derived from
  `overviewMarkerBoxOffset`) and the label under it (12 sp on a 1.2 line,
  white, one line, ellipsized, on a `0xCC000000` pill, the map credit's,
  following the text size up to 1.3x), and one `Semantics` node: a
  button named with the label whose tap is `onTap`, or just the label
  without `onTap`. Constants `propertyLabelTextColor`,
  `propertyLabelBackground`, `propertyLabelFontSize`,
  `propertyLabelLineHeight` and `propertyLabelMaxTextScale`.
- `app/lib/core/domain/map/overview.dart` (S04-12's file, one constant
  for AC8, as the story's note asks): `overviewMarkerBoxOffset = 12.0`,
  how far below the box centered on the point the drawn box sits.
- `app/lib/core/map/surface/flutter_map_surface.dart`:
  - `_propertyMarker`: a property with a label is drawn as a
    `LabeledPropertyMarker` in a 96 by 56 `Marker` whose `alignment`
    (`Marker.computePixelAlignment`, left 48, top 16) puts the disc's
    center on the point. Without a label it is the 32 dp disc as in
    v0.3.1 (same size, no alignment, same semantics label).
  - Without `onPropertyTap` the marker is under `IgnorePointer`, as
    before. With it, the box is wrapped in an opaque `MetaData` with a
    `_PropertyTag`, and `_hitAt` finds it (as a point's `_PointTag`), so
    `_onMapTap` reports the anchor's id after the double-tap wait; a
    double tap zooms; a long-press reaches the map. The map's `onTap` is
    now also set when only `onPropertyTap` is given.
  - Reference lines: one `PolylineLayer` under `IgnorePointer` (key
    `reference-layer`), straight after the `TileLayer` and before every
    other layer, one `Polyline` per ring in the constants' color and
    width. It is part of `_sceneLayers`' cached set (the key now holds
    `scene.reference` and whether `onPropertyTap` is set).
  - `FitToBounds.maxZoom` caps the fit in `_CameraView.apply` (and for a
    point's bounds caps `pointZoom`) and in `initialCameraFit`, through
    `_capZoom`; never deeper than the layer either.
- `app/test/support/fake_map_surface.dart`: `FakeMapSurface.tapProperty(id)`
  calls `onPropertyTap(id)`; it throws `StateError` if the surface has no
  `onPropertyTap` or `id` isn't a drawn marker's `propertyId` (a member
  that isn't the anchor can't be tapped on the real surface either).
  `FakeCameraView` keeps a fit's `maxZoom` (zoom 15 as before, or less).

*Tests*: new `app/test/core/map/overview_marker_surface_test.dart`
(47, real surface, blank tiles from `FakeTileSource`):

- AC1 (7): house picture on the white 32 dp disc, label under it, one
  line, ellipsis, white on the dark pill, inside the 96 by 56 box; a long
  name ellipsized inside the box; at text scale 2.0 the label stays in
  the box with no overflow; "3" and "50" in the disc with no house, and
  "3 properties"/"50 properties" under it; the disc's center on an
  off-center point within 0.5 dp at zoom 8 and at zoom 12 (against
  flutter_map's own projection), with the box's top 16 dp above the
  point; no label: 32 dp marker, no alignment, no label, the house, the
  normal outline.
- AC2 (8): taps on the disc, the label and the four corners of the box
  report the anchor's id and nothing else; just outside the box reaches
  the map; the report waits for the double-tap wait; double tap zooms
  one level and reports nothing; long-press reaches the map at the
  point; without `onPropertyTap` a tap on a labeled marker reaches the
  map (under `IgnorePointer`); with `onPropertyTap` an unlabeled marker
  reports from its 48 dp target (see readings); a feature point above a
  marker keeps its tap. S04-4 AC4's tests in
  `property_marker_surface_test.dart` pass unchanged.
- AC3 (4): the box and its semantics node are at least 48 dp each way,
  and `androidTapTargetGuideline` passes; a screen reader hears a button
  named "Hilltop Ranch" and one named "3 properties", and its tap action
  reports the anchor's id; without `onPropertyTap` it is a label, not a
  button.
- AC4 (2): the selected marker has `selectedPointOutlineWidth`, the other
  `pointOutlineWidth`, and is last in the marker layer
  (`buildOverviewScene` with `selection`); two overlapping markers built
  by hand: the selected (last) one takes the tap in the overlap and is
  painted after the other.
- AC5 (4): the reference layer is the map's second child, straight after
  the tiles and before the boundary, areas, lines, markers, points,
  handles, sketch and "my location" layers; 1.5 dp, `0x99FFFFFF` (alpha
  0.6, white); one line per ring; a tap and a long-press on a line reach
  the map with feature taps on; no layer without reference lines.
- AC6 (5): a small area's fit with `maxZoom: 12` stops at 12, and at
  `propertyZoom`, and without one goes deeper, as today; a `maxZoom`
  deeper than the fit changes nothing; a fit asked for before the map is
  on screen keeps it; a point's fit goes to `pointZoom`, or to `maxZoom`
  when that is less; `FitToBounds`'s `==`, `hashCode` and `toString`.
- AC7 (4): `textContrastGuideline` passes in `lightTheme` and in
  `darkTheme` with a single and a group marker (the test first checks
  that both labels are hit-testable text, so the guideline really
  evaluates them); `FakeMapSurface.tapProperty` reports the anchor and
  refuses a non-anchor member, an unknown id and a surface without the
  callback; the fake camera keeps a fit's deepest zoom. "Only
  `core/map/surface/` imports the map package" is the existing
  `map_imports_test.dart`, unchanged and passing.
- AC8 (13, built from the criterion added at `5a0aca8`; this file
  doesn't carry the criterion's text, which the main session merges):
  one unit test that `overviewMarkerBoxOffset` (12) and
  `LabeledPropertyMarker.discCenter` agree with the 32 dp disc; and 12
  widget tests, text scales 1.0, 1.3 and 2.0, each with bold text off
  and on, each unselected and selected. Each draws four markers:
  "Hilltop", "Rancho Las Golondrinas on the Upper Frio River", "3
  properties" and "50 properties", and checks for each: the drawn box
  equals the 96 by 56 dp box centered on the point moved
  `overviewMarkerBoxOffset` down (within 0.5 dp), horizontally centered
  on the point; the disc's center on the point; the disc, the house or
  count, the label and the pill inside the box; the outline drawn inside
  the disc (`strokeAlignInside`), wider when selected; the long name
  ellipsized; the pill no wider than 96 dp; bold applied when on; the
  label's own line height fits the space it was laid out in (so no glyph
  is painted outside its rectangle); no layout exception; and the four
  boxes don't overlap.
- Mutation checks run by hand: with the marker's `alignment` removed,
  both disc-center tests (and three tap tests) fail; with the fit's cap
  removed, the AC6 live-fit test fails; with the label's cap raised to
  2.0, the four AC8 tests at text scale 2.0 fail.
- AC8 found a real fault, fixed before handoff: the label took the
  theme's body line height (1.43), so at 1.3x its line (22.3 dp) was
  taller than the 20 dp the pill gave it and spilled out. The label now
  sets its own line height, `propertyLabelLineHeight` (1.2).

*Readings where the story was unclear*

- AC4, "the wider outline the selected feature points use": the width,
  `selectedPointOutlineWidth` (4 dp). A selected feature point's outline
  is also white (`selectedPointOutlineColor`), which on the marker's
  white disc would only make the disc look larger, so the marker keeps
  its black outline (`pointOutlineColor`) at the wider width. For the
  phone check (S04-15) to confirm.
- AC8, the reading taken: the notes' suggestion. The box is fixed at 96
  by 56 dp because S04-12's grouping assumes it, so the label follows
  the phone's text size only up to `propertyLabelMaxTextScale` (1.3x,
  15.6 sp, as `MapCredit.maxTextScale`) and then stays; at 1.3x the
  label and pill take 22.7 of the 24 dp under the disc. The disc and the
  count don't grow with text size (the count scales down to fit the
  32 dp disc). The full name is in the screen reader's label and in
  S04-15's sheet. "Everything drawn" is read as the disc with its
  outline, the house or count, the label text and its pill; nothing else
  is drawn for a marker. "The same distance below" is the named constant
  `overviewMarkerBoxOffset` in `overview.dart`, as the notes suggest.
  Bold text changes no height here (one line, same line height), and
  the test checks it with bold on. If 1.3x leaves names hard to read on
  the phone, S04-15 AC12 tunes the constants.
- AC2: `onPropertyTap` also makes an unlabeled marker (a property's own
  map) tappable, in a 48 dp target centered on the disc, so the callback
  means the same thing on any marker; nothing passes it there today
  (S04-18, optional, would). Without it the own map's marker is exactly
  v0.3.1's (S04-4 AC4).
- AC4, "drawn on top": the surface draws markers in the scene's order and
  never reorders them (D29); `buildOverviewScene` puts the selected one
  last (S04-12 AC5).
- AC6: the cap also applies to a fit of a single point (bounds that are
  a point go to `pointZoom` today), since "never goes deeper than it".

*For QA and later stories*

- D32 (O37, not accepted yet): switching reference lines to opaque is
  `referenceLineColor` in `app/lib/core/map/map_scene.dart`. D32's
  per-line color and width (and `referenceLabels`) would replace these
  constants with fields on `SceneReferenceLine`; the layer code reads
  them in one place (`_sceneLayers`, the `reference-layer` block).
- The count in the disc is `memberIds.length`, not parsed from the label.

*Results* (on `7b26579` plus this change, AC8 included):
`build_runner` left the tree clean; `flutter analyze` no issues;
`flutter test` 6,824 passed, 12 skipped, none failed (about 49 minutes
on a loaded machine). Changed files formatted with `dart format`.
`[manual]` criteria: none in this story. One earlier partial run
(before AC8) saw `tile_store_round5_qa_test.dart`'s "(race, as built)"
test fail once under load; it passes alone and in the final run, and
this story doesn't touch the tile store.

**QA (round 15, 2026-12-04, on `f75b6d3`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 15: S04-13"); all
eight criteria pass, no defect. On the real surface with blank tiles, a
labeled marker draws the house or the count on the 32 dp disc with its
center on the point at zooms 8 and 12, and the label's pill under it;
everything drawn stays in the 96 by 56 dp box, 12 dp
(`overviewMarkerBoxOffset`) below the centered one, at text scales 0.85
to 3.0, bold or not, selected or not, with a long name and a long single
word ellipsized; the label follows text size to 1.3x on its 1.2 line.
The screen reader hears the full name as one button at 1.0, 1.3 and 2.0.
Taps anywhere in the box report the anchor (also with `onPropertyTap`
as the only callback, and over a tappable area), a double tap zooms, a
long-press reaches the map; without the callback the own map's marker
is v0.3.1's, and with it a 48 dp button. The selected marker is last
with the 4 dp black outline; reference lines sit straight above the
tiles in `referenceLineColor`, taking no taps; a fit's `maxZoom` caps
areas and single points, live and before the map is on screen. The fake
and the real surface agree on taps and the cap. The developer's six
readings meet the story and the design. S04-43's guard and scan pass at
`f75b6d3`. Nothing blocks the proposed D32. Observations 54 (the label
at 130% when the phone is at 200%, for S04-15 AC12), 55 (the fake
camera's zoom after a fit, for S04-15's tests), 56 (two long comment
lines) and 57 (the own map's marker read with the credit, as in
v0.3.1) are minor or trivial. QA added 15 tests in
`app/test/core/map/overview_marker_round15_qa_test.dart`.

### S04-14 "All properties": entering and leaving the overview

Status: Done (QA round 17 of v0.4.0)
Traces: MAP-14, USR-2, D25, D28 (accepted, O36); overview design 4.1, findings V1 and V2; S04-30 AC1 (AC9, added on 2026-12-04 from v0.4.0 observation 5)

As a landowner with several ranches, I want to choose "All properties" from
the Map tab's property picker, so that I can see all of them at once and go
back to one ranch whenever I pick it.

**Acceptance criteria**

1. Given `lib/`, then `SettingKeys.lastPropertyId` is written in one file
   only, by one function. That function writes the id and then ends the
   overview. Every way of choosing a property goes through it: the
   switcher sheet, the Properties tab, a new property saved, the entry
   form's save, the Agenda's route, `OpensForProperty`, and the router's
   `/home?propertyId=`. A test scans `lib/` for writes of the key. [unit]
2. Given two or more properties, when the user opens "Switch property"
   from the Map tab's title, then "All properties" is its first row. With
   one property it isn't there. Home's sheet never has it. [widget]
3. Given the Map tab with property A, when the user chooses "All
   properties", then the overview shows:
   - the title reads "All properties", with the same arrow (`PropertyTitle`,
     always enabled);
   - opened again, the sheet's one check is on "All properties";
   - "Filters" and the legend button are gone.

   Home still shows A, and `lastPropertyId` is unchanged. Going to Home and
   back to the Map tab still shows the overview. [widget]
4. Given the overview, then each of these ends it, and the Map tab then
   shows the current property where `mapStart` says, as when the tab first
   opens:
   - choosing a property in the Map tab's sheet, A included;
   - choosing one in Home's sheet, A included;
   - tapping one on the Properties tab;
   - a `/home?propertyId=` route (a tapped reminder);
   - saving a new property;
   - system back on the Map tab.
   [widget]
5. Given the overview, when the user opens an entry's "Location on map",
   then the feature's sheet opens on its property's map. This also holds
   when the Map branch has opened a link before (triage R6.4's trace).
   [widget]
6. Given the overview showing, when the app restarts, then the Map tab
   shows the last-used property. Nothing about the overview is stored: a
   test reads `local_settings` and the database before and after entering
   it. [unit, widget]
7. Given no property, then the Map tab shows "Add a property to get
   started", whatever the flag says. [widget]
8. Given a drawing, a shape edit, "Move" or the crosshair running, then the
   Map tab's title can't be opened (S04-5 AC3 unchanged), so the overview
   can't be entered. [widget]
9. Given "Point at my location" waiting for its fix ("Finding your
   position…" shows, and the Map tab's title can still be opened), when
   the user chooses "All properties" before the fix comes, then the fix
   is dropped as S04-30 AC1 says: no form opens, nothing is saved and no
   message shows, on the overview or after leaving it. This test, with
   the overview itself, sits beside QA's stand-in (`QA S04-30 AC1
   (stand-in for the overview): …`). Added on 2026-12-04 from v0.4.0
   observation 5. [widget]

**Notes for the developer**

- **Files:** new `app/lib/core/app/map_overview.dart` (the flag: a
  `NotifierProvider<…, bool>`, for the app's run, never stored);
  `app/lib/core/app/current_property.dart` (the one selector, for example
  a small class behind a provider that a `WidgetRef` and a `Ref` can both
  read); `app/lib/app.dart` (the router's `selectProperty`, about line
  436, calls the selector after its existence check);
  `app/lib/core/widgets/property_switcher_sheet.dart` (the row, only when
  the caller asks for it); `app/lib/core/widgets/property_title.dart`;
  `app/lib/features/map/map_screen.dart` (`MapScreen` builds the overview
  when the flag is on and a property exists); new
  `app/lib/features/map/overview_map.dart`.
- The selector writes `lastPropertyId` first, then turns the flag off. It
  turns the flag off explicitly, never by watching for a change of id,
  because choosing the property that is already current changes no
  provider (overview design 4.1).
- Today's callers of `selectCurrentProperty` (`property_switcher_sheet.dart`,
  `properties_screen.dart`, `property_form_screen.dart`,
  `entry_form_screen.dart`, `agenda_screen.dart`, `property_route.dart`)
  keep calling it. Only what it does changes.
- A Map route that names a feature (`featureId`) turns the flag off in
  `MapScreen` itself, because `OpensForProperty` selects only when it first
  opens (R6.4).
- **The overview's body in this story** is the start that S04-15 fills: an
  empty scene with no markers, at `overviewStart` with no points (Texas),
  and the app bar. It is a separate widget in its own file, not a mode of
  `_PropertyMapState`, so no tool can run in it, and coming back builds a
  fresh property map that fits by `_fitOnce`.
- System back: a `PopScope` on the overview ends it. It doesn't leave the
  Map tab.

**Handoff (developer, 2026-12-04)**

"All properties" on the Map tab, entering and leaving the overview, on
`c878ec1` (S04-12, S04-13, S04-19, S04-43 merged). No schema, stored name
or value, `local_settings` key, backup content, route, package or county
line (O37) changes. The overview's body is the empty start S04-15 fills.

- New `app/lib/core/app/map_overview.dart`: `MapOverview`, a
  `Notifier<bool>` (`show()`, `end()`), and `mapOverviewProvider`, false at
  each start; nothing reads or writes it to storage.
- `app/lib/core/app/current_property.dart`: new `CurrentPropertySelector`
  with `select(id)`, which awaits `setValue(SettingKeys.lastPropertyId,
  id)` and then calls `endOverview` (explicitly, never derived from a
  change of id), behind `currentPropertySelectorProvider` (a plain
  `Provider`, so a `Ref` and a `WidgetRef` both read it).
  `selectCurrentProperty(WidgetRef, id)` keeps its signature and now calls
  the selector, so its six callers are unchanged.
- `app/lib/app.dart`: the router's `selectProperty` calls
  `currentPropertySelectorProvider`'s `select` after its existence check;
  `app.dart` no longer imports `local_settings_repository.dart`.
- `app/lib/core/widgets/property_switcher_sheet.dart`: `allPropertiesLabel`
  ("All properties"); `showPropertySwitcher(context, {offerAllProperties})`
  and `PropertySwitcherSheet.offerAllProperties` (default false). With it
  and two or more properties, the first row is "All properties" (key
  `switcher-all-properties`), which calls `show()` and closes the sheet.
  While the overview shows, that row has the sheet's one check (a screen
  reader hears "Shown on the map"); otherwise the check is on the current
  property, as before.
- `app/lib/core/widgets/property_title.dart`: `offerAllProperties`
  (default false), passed to the sheet. Home doesn't pass it.
- `app/lib/features/map/map_screen.dart`: `MapScreen` watches the flag.
  With a property and the flag on, it builds `OverviewMap`; with a
  `featureId` in the route it builds the property's map at once and ends
  the flag after the frame (a provider can't change during build). The
  property map's title passes `offerAllProperties: true`. Nothing else in
  `_PropertyMapState` changes.
- New `app/lib/features/map/overview_map.dart`: `OverviewMap` (its own
  `ConsumerStatefulWidget`): an app bar with `PropertyTitle("All
  properties", offerAllProperties: true)`, always enabled, and no actions;
  a `MapSurface` with `buildOverviewScene(const [])` and no callbacks; the
  camera at `overviewStart([])` (Texas, padding 72, no deeper than
  `propertyZoom`) through `overviewCameraMove`, which S04-15 can reuse;
  and `PopScope(canPop: false)` whose back calls `end()`.

*Tests*

- New `app/test/core/app/current_property_selector_test.dart` (6, unit):
  - AC1: an analyzer scan of `lib/` for every `SettingKeys.lastPropertyId`
    in code (doc comments aside), each classed by the call it is an
    argument of: the only use that isn't `getValue`/`watchValue` is
    `setValue` in `CurrentPropertySelector.select`
    (`core/app/current_property.dart`), the reads are all in
    `watch_providers.dart`, and the text `'lastPropertyId'` appears only
    in `SettingKeys`. A second test feeds the scanner a write through a
    map, a variable, `remove` and a string, so the first can't pass by
    missing one. A source test that the six callers still call
    `selectCurrentProperty(ref, …)` and `app.dart` calls the selector and
    names no `lastPropertyId`. The order: when `endOverview` runs, the id
    is already stored. With a `ProviderContainer`: the flag on, `select`
    of the current property, of another and of the same again each turn
    it off.
  - AC6 (unit): every row of every table (`local_settings` included) is
    the same before, while and after the flag is on; a new container
    starts off.
- New `app/test/features/map/map_overview_test.dart` (32, widget, fake
  surface):
  - AC2 (4): the row's place and order with two and three properties (at
    least 48 dp); none with one; Home's sheet never has it, also while
    the overview shows (its check stays on the current property).
  - AC3 (2): the title, arrow, enabled, 48 dp, no "Filters" or legend,
    the sheet's one check on "All properties" (and its screen reader
    label, with no "Current property"), a new camera with
    `[FitToBounds(texasBounds, padding 72, max 15)]`, an empty scene and
    no long-press or marker callback; Home shows A and `lastPropertyId`
    is unchanged; Home and back keeps it. Choosing "All properties" again
    keeps it.
  - AC4 (14): for B and for A (already current) each: the Map tab's
    sheet, Home's sheet, the Properties tab, `/home?propertyId=` by the
    router, and a tapped reminder through `NotificationTaps` (S04-19's
    route); then saving a new property; system back on the Map tab
    (stays on the tab, `lastPropertyId` unchanged, can be entered
    again). Each checks the overview is gone and the Map tab's camera is
    a new one whose moves are exactly `[mapStart's move]` (A's boundary
    fit, B's point at `propertyZoom`, Texas for the new one). Also:
    system back on another tab leaves the overview alone, and back with
    the sheet open closes only the sheet.
  - AC5 (2): from the overview, "Location on map: Feeder 4" opens the
    feeder's sheet on A's map centered on it, and the overview can be
    entered again afterward and stays; and the same after the Map branch
    has opened the link before, twice (R6.4's trace).
  - AC6 (1): enter, Home and back, then a restart (a new
    `ProviderScope`): the Map tab shows Home Ranch's map; every table
    matches the snapshot taken before entering.
  - AC7 (2): no property with the flag on shows "Add a property to get
    started"; the overview showing when both properties are deleted
    (as sync could) shows it too.
  - AC8 (4): drawing, shape edit, Move and the crosshair: the title opens
    no sheet and the flag stays off.
  - AC9 (3): "Finding your position…" with the title enabled, "All
    properties" chosen, then the fix comes on the overview (and back to
    the map), or after leaving it; and a `LocationOff` on the overview.
    No form, no snack bar, no "Finding", nothing stored. These sit beside
    QA's stand-in in `map_position_qa_test.dart`, which is unchanged.
- Mutation checks by hand: without `_endOverview()` in `select`, 11 AC4
  tests and 2 AC1 tests fail; without `MapScreen`'s end on `featureId`,
  AC5's R6.4 test fails (the first AC5 test passes then, since a freshly
  opened `OpensForProperty` selects).

*Readings where the story was unclear*

- AC3, "the sheet's one check": the check goes on "All properties" only
  in the Map tab's sheet. Home's sheet, which never has the row, keeps
  its check on the current property while the overview shows, since Home
  shows that property (D28).
- AC2 with one property while the overview shows (a property deleted
  after entering): the row isn't offered, so the check goes back on the
  current property; the overview itself stays until left (no criterion
  ends it then). For S04-15 to weigh.
- AC5: a route with `featureId` ends the flag after the frame and builds
  the property map in the same frame, so the overview never shows over a
  feature link. The flag is turned off whenever the route carries
  `featureId` while it is on, whichever property it names.
- AC4, "choosing one in Home's sheet": also covered for a tapped
  reminder, since S04-19's notification route goes through the router's
  `/home?propertyId=`; S04-19's asking the open forms first is unchanged
  (the router still selects only after it).
- System back on another tab doesn't end the overview: D28 says system
  back "on the Map tab".
- S04-5 AC1's source test expects the text `showPropertySwitcher(context)`
  in `property_title.dart`, so the title calls it in two forms (with
  `offerAllProperties: true`, or plain) rather than passing the flag
  through. Behavior is the same; the test is unchanged.

*For QA*

- Order on choosing another property from the overview: the flag ends
  after `setValue` returns, and the current property follows when drift's
  watch of `lastPropertyId` emits. In tests the Map tab never drew A on
  the way to B (checked: every surface built after the choice is B's, and
  the camera's moves are B's start only). On a phone, a frame of A's map
  (or its spinner) before B's is conceivable; worth a glance in S04-15's
  phone check (AC12).
- No new page, sheet or dialog: the overview is a state of the Map tab's
  route (already in S04-43's list) and the sheet is the existing
  `showPropertySwitcher`, so `system_bar_surfaces.dart` needs no row.
- `[manual]` criteria: none in this story.

*Results* (on `c878ec1` plus this change): `build_runner` left the tree
clean; `flutter analyze` no issues; `flutter test` 7,192 passed, 12
skipped, none failed (about 56 minutes). After that run the check's
screen reader label was named ("Shown on the map") and AC3's test checks
it; the two new files, `property_picker_test.dart`,
`property_picker_qa_test.dart` and `system_bar_scan_test.dart` were run
again (77 passed) and `flutter analyze` again (no issues). Changed files
formatted with `dart format`.

**QA (round 17, 2026-12-04, on `1716021`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 17: S04-14"); all
nine criteria pass, no defect. `lastPropertyId` has one writer in
`lib/`, also by a wider scan of every identifier of that name (an import
prefix, or the plain name inside `SettingKeys`, which the developer's
scan can't see); a restore never writes it, deleting or creating a
property stores nothing else, and a failed write leaves the overview on
and the current property as it was. While the overview shows, a
reminder tapped over a changed "Log work" form keeps everything on "Keep
editing" and ends the overview on "Discard"; system back on Home,
Entries and Properties does what it does without the overview, and
leaves it; a link to another property's feature opens that property's
map and ends it; with one property left, the overview stays and choosing
the property ends it. The developer's six readings meet the story and
D28. S04-43's guard and scan pass with the new row, and the sheet opened
from the overview clears the bar. Observations 63 (on a phone, choosing
another property from the overview can show the old property's map for
a few frames, as reading 5 says; QA's test with the id 40 ms late shows
about four; for S04-15 AC12's phone check), 64 (a selector rebuilt
during its write, as a restore can make it, throws after the write and
leaves the overview on), 65 (the developer's scan's blind spots, closed
by QA's test), 66 (a restore leaves the overview on) and 67 ("Shown on
the map" is the developer's text) are minor or trivial. QA added 18
tests in `app/test/features/map/map_overview_round17_qa_test.dart`.

### S04-15 The overview map

Status: Done (QA round 19 of v0.4.0; AC12 Needs device)
Traces: MAP-14, O17, D20, D21, D29 (accepted, O36), NFR-2, NFR-5, NFR-8; overview design 4.1 to 4.3, 4.5 and 4.6, finding V5; Q176 (O36)

As a landowner, I want to see every property I manage on one map with its
name, and open any of them from there, so that I can find a ranch quickly
and switch to it without going through lists.

**Acceptance criteria**

1. Given the property map, then its overlay layout, zoom buttons, offline
   banner and network check (`_MapOverlays`, `_MapButtons`,
   `_OfflineBanner`, `_SnackBarProbe`, `_checkNetwork` and its tile
   callbacks) are in files of their own in `features/map/`, used by both
   maps. The property map's existing tests pass unchanged; only their
   imports may change. [widget]
2. Given properties with map points, when the overview opens, then it
   shows one marker per placed property or group, from S04-12, and the
   camera fits by `overviewStart`. [widget, fake surface]
3. Given the overview, when the camera's zoom changes, then markers are
   grouped again only when the zoom rounded down to a half level changes.
   A pinch within one half level doesn't regroup. [widget]
4. Given a marker, when the user taps it, then its sheet opens, and the
   marker is drawn selected while the sheet is open. Each of its
   properties has one row:
   - the name in full, on two lines at most;
   - the county and acres (`propertySubtitle`, as on the Properties tab);
   - where the point comes from: "From the property boundary", "Placed on
     the map" or "From the address (approximate)";
   - "Open map".

   The tap changes nothing: the current property is the same, and nothing
   is saved (Q176). [widget]
5. Given a marker's sheet, when the user taps "Open map" on a row, then
   that property becomes current (Home shows it), the overview ends, and
   the Map tab shows its map where `mapStart` says. This holds for the
   property that was already current too. [widget]
6. Given a marker for several properties, then its sheet's title is "3
   properties here", and "Zoom in" fits those properties no deeper than
   `propertyZoom` and closes the sheet. When they all share one point,
   there is no "Zoom in". A sheet of 50 rows scrolls, and every row's
   "Open map" can be reached. [widget]
7. Given the overview, then the camera fits again when a property is
   placed, moved, removed or added, and when the user taps "Show all
   properties". Renaming a property or changing its acres doesn't move
   the camera. [widget]
8. Given tiles failing or no network, then the banner reads "You're
   offline. Imagery you've viewed or saved still shows, and other areas
   stay blank until you reconnect. Your properties still show.", and the
   markers, sheets and "Open map" all work. [widget]
9. Given the overview, then it has "+", "−" and "Show all properties", and
   no "Add" button, long-press, crosshair, "Go to my location" or filter
   bar. It asks for no position (NFR-8). [widget]
10. Given a marker's sheet open, when the overview ends by any route (S04-14
    AC4), then the sheet closes. When a property in the sheet is renamed,
    its row changes; when it is removed, its row goes, and the sheet closes
    if it has no rows left. [widget]
11. Given 360 x 640 dp and 1.3x text, in both themes, then nothing overlaps
    the credit or the buttons (the overlay layout's existing rules), and the
    sheet passes `androidTapTargetGuideline` and `textContrastGuideline`.
    [widget]
12. Given the owner's phone (or QA's) with two properties, then: the names
    read on imagery and on the blank background; a group splits when the
    user zooms in; "Open map" lands on the property; in airplane mode the
    markers, names and sheets still work. Record the label width that reads
    best (`overviewMarkerWidth`). [manual, Needs device]

**Notes for the developer**

- **Files:** `app/lib/features/map/overview_map.dart` (from S04-14), new
  `app/lib/features/map/overview_data.dart` (the list from
  `propertiesProvider` through `propertyMapPoint`), new overlay files in
  `app/lib/features/map/` (for example `map_overlays.dart`,
  `offline_banner.dart`, `network_watch.dart`), and
  `app/lib/features/map/map_screen.dart` (the overlays moved out, with no
  change in behavior).
- Do V5's move first, in its own commit inside the batch, so QA can check
  "no change in behavior" on its own.
- The sheet reads its rows by id from the live list, so a rename or a
  removal shows at once (overview design 4.3).
- The selection is the overview widget's own state. Nothing about it is
  stored.
- Cost: the list parses each boundary for its inner point. It is rebuilt
  once per change of the properties table, and only while the overview is
  open. No cache unless a phone shows otherwise (overview design 4.7).
- The label width (96 dp) and height (56 dp) are S04-12's constants. AC12
  may tune them; a change is S04-12's constants plus their tests.

**Handoff (developer, 2026-12-04)**

The overview map, on `447cce4` (S04-12, S04-13, S04-14, S04-19 and S04-43
merged). No schema, stored name or value, `local_settings` key, backup
content, route, package, asset or county line (O37) changes. Nothing about
the overview is stored. One new sheet, on S04-43's guard list.

*V5 first (AC1; it can be its own commit: the four new overlay files and
the `map_screen.dart` move, with no change in behavior).* Moved out of
`map_screen.dart`, renamed public, code unchanged:

- New `app/lib/features/map/map_overlays.dart`: `MapOverlays` (was
  `_MapOverlays`, with `_CardsColumn`, `_Scrolling` and the three layout
  constants) and `MapSnackBarProbe` (was `_SnackBarProbe`).
- New `app/lib/features/map/map_buttons.dart`: `MapButtons` ("+" and "−",
  then a `last` button the map passes) and `mapButtonStyle()` (48 dp).
  The property map passes "Go to my location", built exactly as before;
  the overview passes "Show all properties".
- New `app/lib/features/map/offline_banner.dart`: `OfflineBanner(text:)`.
  `offlineBannerText` stays in `map_screen.dart` (tests import it there).
- New `app/lib/features/map/network_watch.dart`: `mixin MapNetworkWatch`
  on `ConsumerState`, with `checkNetwork()`, `onTilesFailed()`,
  `onTilesRecovered()` and `mapOffline` (was `_checkNetwork`,
  `_onTilesFailed`, `_onTilesRecovered` and three fields of
  `_PropertyMapState`), so both maps decide alike with `setState` as
  before.
- `map_screen.dart` mixes it in and uses the four files; no test file
  changed for it. The map and `core/map` suites (1,676 tests) passed
  straight after the move, before the overview was built.

*The overview (S04-15 proper)*

- `app/lib/features/map/overview_map.dart`: `OverviewMap` now draws the
  markers. `overviewOfflineBannerText` (AC8). `overviewGroupingZoom(zoom)`
  rounds down to a half level; the state listens to the camera and
  regroups (`groupOverviewMarkers`) only when that level changes (AC3).
  No marker is drawn before the camera has a zoom (one frame), so nothing
  is grouped for a zoom it isn't at. The scene is cached and rebuilt only
  when the data, the level or the selection changes. The camera fits by
  `overviewStart` when the data first arrives, again when the placed
  points change (compared by property id and point, so a rename or new
  acres never fits; AC7), and on "Show all properties". A marker's tap
  opens the sheet with the marker drawn selected (`buildOverviewScene`'s
  `selection`, the overview's own state); "Zoom in" fits the group's live
  points through `overviewStart` (no deeper than `propertyZoom`); "Open
  map" calls `selectCurrentProperty` after the sheet has closed (AC5).
  The overlays are `MapOverlays` with the banner as its only status card
  (S04-16's card goes there), `MapButtons` with "Show all properties"
  (`Icons.zoom_out_map`), no bottom card and no action; its own
  `ScaffoldMessenger` and `MapSnackBarProbe`, as the property map. The
  surface gets `onPropertyTap` and the tile callbacks only: no `onTap`,
  long-press, feature or boundary callbacks, and nothing asks for a
  position (AC9).
- New `app/lib/features/map/overview_data.dart`: `OverviewData.of(rows)`
  (S04-12's `placeOverviewProperties` over `propertiesProvider`'s rows,
  plus each row by id, `placedById` and `subtitle` through
  `propertySubtitle`) and `overviewDataProvider`, an `autoDispose`
  provider, so it is worked out once per change of the properties table
  and only while the overview (or its sheet) watches it.
- New `app/lib/features/map/overview_sheet.dart`:
  `showOverviewMarkerSheet` (the Map tab's navigator, `useSafeArea`,
  scroll controlled), `OverviewMarkerSheet` and `OverviewTexts` ("Open
  map", "Zoom in", "Show all properties", "3 properties here"). Each row:
  the name (two lines at most, ellipsized), `propertySubtitle`, the
  source's text and "Open map". With two or more rows, the title and,
  unless every point is the same, "Zoom in" beside it at the top, so it
  never scrolls away. The rows are read by id from `overviewDataProvider`
  (AC10); the sheet closes when no row is left or when
  `mapOverviewProvider` turns off.
- `app/lib/core/app/current_property.dart` (S04-14's file, for QA
  observation 63 at the main session's request): `CurrentPropertySelector`
  gains an optional `readBack`, and `select` now writes, waits for it, then
  ends the overview. The app's provider passes one that completes when
  `lastPropertyIdProvider` reads the chosen id (or reads another id than
  it did when asked, or fails), so the overview ends only once the current
  property is the chosen one (reading 2). A write that fails still throws
  before anything ends. `map_screen.dart` changes only for V5.
- `app/lib/core/app/property_labels.dart`: the three source texts ("From
  the property boundary", "Placed on the map", "From the address
  (approximate)") moved here from `features/properties/property_texts.dart`,
  with `mapPointSourceLabel(MapPointSource)`, because `features/map/` may
  not import `features/properties/` (D10, finding V4).
  `property_texts.dart` already re-exports this file, so Property details
  and its tests are unchanged. "Not placed" stays for S04-16, which moves
  it (S04-16 AC1).

*Tests*

- New `app/test/features/map/overview_map_test.dart` (33): AC1 (2: a
  source test that the private classes and the network check left
  `map_screen.dart`, the new files declare them, and both maps use each;
  a widget test that both maps lay out with `MapOverlays`/`MapButtons`
  and show their own banner text when tiles fail, and it goes when they
  load), AC2 (3: three sources placed, one not, the camera's one move is
  `overviewStart`'s, the scene equals `buildOverviewScene(groupOverviewMarkers(…, 9))`,
  the three group at zoom 5; one placed property gets Texas stretched to
  hold a point in Oklahoma; no marker before the camera's zoom), AC3 (2:
  two properties 3.5° apart are one marker at 5.0 to 5.4999 with the scene
  the same object, though grouping at 5.45 would split them, and two at
  5.5 and 5.9; "+" and "−" regroup), AC4 (2: the sheet's name, "Llano
  County · 1,250 acres", "From the property boundary", "Open map", no
  title or "Zoom in"; the marker selected and last; every table the same
  after the tap and after closing; each source's text in a group of
  three, a long name on at most two lines, rows in the marker's order),
  AC5 (5: "Open map" on Bar B and on Home Ranch, already current, each
  through S04-14's `expectPropertyMap`, Home showing it; with
  `lastPropertyId` fed late through a stream the test controls, choosing
  Bar B by "Open map" and by "Switch property" over the overview keeps
  the overview, flag on, until the id is read back, and no property map
  is built on the way; entering again and back afterward), AC6 (3: "3 properties here",
  "Zoom in" 48 dp, its fit and the sheet closed; two at one point, no
  "Zoom in"; 50 rows scroll and rows 1, 18, 34 and 50 each scroll fully
  into view, take a hit test, and the last one's "Open map" lands), AC7
  (2: placed, moved, removed, added (a property added with no point
  doesn't fit), and a boundary moved, each one more move equal to
  `overviewStart`'s; a rename and new acres don't move the camera; "Show
  all properties" fits, twice), AC8 (2: no network and tiles failing: the
  overview's text, markers, sheet and "Open map"), AC9 (1), AC10 (8: the
  sheet closes for Home's sheet with B and with A, the Properties tab, a
  `/home?propertyId=` route, a new property saved; back closes only the
  sheet; a rename changes the row, removals leave rows and the title goes
  at one row, the last removal closes the sheet; a removed point leaves
  its row), reading 1 (1), AC11 (2: real surface, Roboto, 360 x 640 dp,
  1.3x text, offline, light and dark: the banner and the three buttons
  above the credit and apart, the credit above the shell's bar, then the
  marker tapped on screen and its sheet passes both guidelines).
- Mutation checks by hand: with the sheet's listen on
  `mapOverviewProvider` off, the AC10 tests that end the overview from
  another tab (Home's sheet with B and with A, a route, a new property)
  fail; with the read-back off,
  the two late-stream AC5 tests and QA's reading-5 test fail (the Map tab
  shows Home Ranch's map while `lastPropertyId` still reads A).
- `app/test/features/map/map_overview_round17_qa_test.dart` (QA round 17,
  on `sprint-04` at `263e5bc`, not on this batch's base `447cce4`): copied
  into this worktree so it runs here, with one test changed. "(developer's
  reading 5)" pinned the flash as built (Home Ranch's map first, no
  overview frame); it now pins the fix: the overview first, then Bar B,
  never Home Ranch, no Home Ranch scene drawn, ending on Bar B with
  `mapStart`'s one move. Its name says so. Every other test in the file is
  unchanged and passes, "a write that fails leaves the overview on" and
  observation 64's included. **For the main session:** the file is an
  addition on both sides, so the merge takes this worktree's version.
- `app/test/features/map/map_overview_test.dart` (S04-14 AC3's test):
  its lines that pinned the start S04-15 fills ("an empty scene, the
  camera on Texas", no `onPropertyTap`) now expect what S04-15 draws: the
  camera's one move is `overviewStart` of the two placed properties, two
  markers "Bar B" and "Home Ranch", `onPropertyTap` set, still no
  long-press and no boundary, area, line or point. Nothing else in the
  file changed.
- `app/test/support/system_bar_surfaces.dart`: one row, "A marker's sheet
  on the overview (two properties at one marker)", key
  `sheet features/map/overview_sheet.dart showOverviewMarkerSheet`; it
  places both guard properties a few meters apart, enters the overview
  and taps the marker.

*Readings where the story was unclear*

1. **S04-14 reading 2 (one property left):** the overview stays until the
   user leaves it, with one marker in the Texas view (design 4.5's "1"
   row). D28 and design 4.1 end it only by a choice, back or a feature's
   route, and no S04-15 criterion ends it, so nothing new ends it. The
   title still opens "Switch property", whose check is then on the
   current property (S04-14's reading), and back leaves. A test pins it.
2. **S04-14 reading 5 and QA observation 63 (the old map for a few
   frames): avoided, for every way of choosing.** As QA suggested,
   `select` ends the overview once `lastPropertyIdProvider` has read the
   new id back, not as soon as the write returns, so `MapScreen` goes
   from the overview straight to the chosen property's map ("Open map",
   "Switch property" over the overview, and the others alike). The wait
   reads through `lastPropertyIdProvider` (no new read of the key, so
   S04-14 AC1's scans pass) and can't hang: it ends on the chosen id, on
   any other id than it first read (a later choice came first), or on an
   error; choosing the property already current ends at once, since the
   first read is that id. The order "write, then end" is unchanged.
   Callers that await `select` (the switcher sheet's `pop`, the
   Properties tab's `go(home)`, the router's `/home?propertyId=`, the
   entry form and the property form) now continue after the read-back,
   about 40 ms later on a phone; the full suite passes with it. (An
   earlier version of this story kept the overview on screen in
   `MapScreen` for "Open map" only; it was replaced by this.)
3. **AC10 "removed":** a row leaves when its property is deleted *or*
   leaves the map (its point removed): the sheet lists the marker's
   properties on the map, and S04-16's list is where unplaced ones go.
   With one row left the title and "Zoom in" go (a single's sheet has
   none, design 4.3).
4. **AC7 "added":** the camera fits when the set of placed points
   changes (design 4.5), so a property added with no point doesn't move
   it; it fits when the property gets one. A removed property with no
   point doesn't move it either.
5. **AC5 for the property already current:** the read-back completes at
   once (the stored id is already the chosen one), the flag ends, and the
   property map is built fresh with `mapStart`'s move only, as S04-14 AC4
   expects.
6. **"Zoom in" and the map's "+" tooltip** are both "Zoom in"; the sheet
   is modal, so a screen reader meets only one at a time.
7. **The sheet's "Open map" buttons** read "Open map" alone; each sits in
   its row beside the name. If the owner wants the screen reader to say
   "Open map, Hilltop Ranch", that is a semantics label for later.

*For QA*

- The read-back in `select` (reading 2) is a change to S04-14's selector;
  worth a look at its exits: the id read back, a later choice read first,
  an error, and a provider rebuilt while it waits (observation 64's test:
  it still throws after the write and the overview stays on).
- The fake camera's zoom after a fit is 15 (QA observation 55); the
  regrouping tests set the zoom themselves.
- `system_bar_surfaces.dart` and `qa_s04_43_system_bar_test.dart` pass
  with the new row (the sheet is in the Map tab's navigator, above the
  shell's bar).

*AC12 [manual, Needs device]: not done.* Phone check steps for the owner
(or QA), on a build with this story:

1. Have two properties with points far apart (for example one placed in
   Llano County and one with a boundary near Kerrville), and a third
   within a few miles of one of them.
2. Map tab, tap the title, choose "All properties". The names read
   clearly on the imagery; check with signal and then in airplane mode
   (the gray background): white text on the dark pill.
3. Two nearby properties show as one marker "2 properties". Pinch in:
   it splits into two named markers. Pinch out: they join again.
4. Tap a marker: the sheet shows its name, county and acres, where the
   point comes from, and "Open map"; the marker is outlined. Tap "Open
   map": the Map tab goes from the overview straight to that property's
   map, with no frame of the previous property's map (reading 2; also try
   choosing a property from the title's "Switch property" on the
   overview), and Home shows it.
5. Airplane mode: open the overview again. The banner ends "Your
   properties still show."; markers, names, sheets, "Zoom in" and "Open
   map" all work.
6. Set the phone's font size to the largest (200%): the marker's label
   stays at 130% (QA observation 54, `propertyLabelMaxTextScale`), and
   the sheet's rows show names in full on up to two lines.
7. Record the phone, its Android version, and the label width that reads
   best (`overviewMarkerWidth`, 96 dp today): if names are cut too
   short, a wider box (S04-12's constant and its tests) is the change.

*Results* (on `447cce4` plus this change, with QA round 17's file
copied in): `build_runner` leaves the tree clean; `flutter analyze` no
issues; `flutter test` 7,338 passed, 12 skipped, none failed (three runs
in a row: the top-level files, `test/drift` and `test/features/map`
1,778; `test/core` 4,091; the other feature folders 1,469; about 40
minutes in all). An earlier full pass, before the selector's read-back,
also passed. Changed files formatted with `dart format`.

**QA (round 19, 2026-12-04, on `331e132`)**

Done, with AC12 Needs device (`docs/qa/sprint-04-v0.4.0-report.md`,
"Round 19: S04-15"); AC1 to AC11 pass, no defect. The overlay move
(`55a7ca3`) changes no behavior: the moved code is identical to what left
`map_screen.dart` (compared with `diff` after the renames), "Go to my
location" is built as before, and the map and `core/map` tests pass at
`55a7ca3` itself. The selector's read-back ends on the chosen id, on
another id read first, on an error and at once for the property already
current; a failed write still throws with the overview on; round 17's
observation 64 test passes unchanged. The one test changed in QA's round
17 file is a fair, stricter pin of the fix; nothing else in it changed.
QA's tests add: nothing placed (Texas, then a fit when one is placed), a
group's "Zoom in" splitting it, "Zoom in" on the live rows, "Open map" on
a group's member placed from its address, a marker's sheet left open
under a tapped reminder over a changed "Log work" form ("Keep editing"
and "Discard", S04-19) and under a feature link, and the sheet at 200%
text. The developer's seven readings meet the story and the design;
reading 7 ("Open map" without the name) is against no criterion (NFR-10
is a Next requirement). S04-43's scan and guard pass with the new sheet.
Observations 71 (a selector rebuilt while it waits for the read-back
never returns, so the overview stays on; only a restore racing a
selection can do it), 72 (two choices within one read end the overview on
the first), 73 (the sheet shows names in full only up to about 50
characters at 1.0x on 360 dp, 29 at 1.3x and 16 at 2.0x), 74 ("Open map"
is read without the name) and 75 (two unused names) are minor or
trivial. AC12's phone steps are in the report. QA added 22 tests in
`app/test/features/map/overview_map_round19_qa_test.dart`.

### S04-16 Properties that aren't on the map

Status: Done
Traces: MAP-14, S03-29 AC20 ("Place on map"), D10, D16, D22; overview design 4.4, finding V4; S04-2 AC4, S04-12 AC1 and v0.4.0 observation 48 (AC3 and AC5, changed on 2026-12-04); S04-15 AC4 and overview design 4.3 (AC7, changed), NFR-10's direction (AC8), D28 and S04-14 AC1 (AC9), from v0.4.0 observations 73, 74, 64 and 71, added on 2026-12-04; Q190

As a landowner who hasn't placed every ranch yet, I want the overview to
tell me which properties are missing and let me place each one, so that the
overview shows all of them.

**Acceptance criteria**

1. Given the map point's source texts and "Not placed", then they live in
   `core/` (beside `MapPointSource`, or in `core/app/property_labels.dart`).
   Property details and the overview both read them from there, and the
   layers test passes: `features/map/` imports nothing from
   `features/properties/`. [unit]
2. Given the overview with one property not on the map, then a card at the
   top left reads "1 property isn't on the map" with "Show". With two, it
   reads "2 properties aren't on the map". With every property placed,
   there is no card. With the offline banner showing too, the card and the
   banner don't overlap. [widget]
3. Given the card, when the user taps "Show", then a sheet titled "Not on
   the map" lists each such property with its name, its reason's text and
   "Place on map". The texts are those Property details' row shows (S04-2
   AC4 and AC7):
   - "Not placed" for no point (`NotOnMapReason.noPoint`): none stored,
     or only a boundary this version can't read, which falls through
     (D22);
   - "Shape can't be shown in this version" for a stored point this
     version can't read (`NotOnMapReason.unreadable`).

   "Place on map" opens the existing route,
   `AppRoutes.placeOnMap(propertyId)`, for that property, and the current
   property doesn't change. [widget]

   *Changed on 2026-12-04 from v0.4.0 observation 48:* which text goes
   with which property is spelled out. A property whose only shape is a
   boundary this version can't read reads "Not placed", as on Property
   details, not "Shape can't be shown in this version": S04-12's
   placement doesn't tell it apart (S04-12 AC1, changed the same day),
   and telling it apart would change `propertyMapPoint`'s result and what
   S04-2 AC4 shows, which needs the owner. Only a boundary written by a
   newer version gets there.
4. Given "Place on map" from the sheet, when the user saves a point, then
   the overview shows again, the property has a marker and has left the
   list, the sheet closes if the list is empty, and the camera fits again
   (S04-15 AC7). Canceling changes nothing. [widget]
5. Given a property whose stored point or boundary this version can't read,
   then opening the overview, its card or its sheet never rewrites it (D16):
   the row is byte for byte the same afterwards. And given a property
   whose only shape is a boundary this version can't read, when a point
   is saved for it through "Place on map", then only `map_point` changes:
   the boundary's stored text is byte for byte the same, and the
   placement now puts the property at the saved point. (The second case
   was added on 2026-12-04 from v0.4.0 observation 48.) [unit]
6. Given no placed property, then the overview shows Texas (S04-12 AC4)
   with the card. [widget]
7. Given a marker's sheet (S04-15) or the "Not on the map" sheet (AC3),
   then each row shows its property's name in full, on as many lines as
   it needs, with no ellipsis. At 360 x 640 dp with Roboto, a name of 100
   characters (the limit) shows whole at 1.0x, 1.3x and 2.0x text, the
   row's button can still be reached and tapped, nothing overflows, and
   the sheet passes `androidTapTargetGuideline`. This replaces S04-15
   AC4's "on two lines at most" (and overview design 4.3's), which can't
   hold beside "in full": on 360 dp two lines hold about 50 characters at
   1.0x, 29 at 1.3x and 16 at 2.0x. Changed with it, each with a dated
   note naming v0.4.0 observation 73: S04-15's check that the long name
   has `maxLines` 2 and an ellipsis (`overview_map_test.dart`), and QA's
   three `QA S04-15 AC4 (observation 73, as built): …` tests
   (`overview_map_round19_qa_test.dart`), which now expect no name cut
   (`didExceedMaxLines` false) at each size. Added on 2026-12-04 from
   v0.4.0 observation 73; the owner confirms it (Q190). [widget]
8. Given a screen reader on either sheet, then each row's button is read
   with its property's name: "Open map, Bar B" in a marker's sheet and
   "Place on map, Bar B" in "Not on the map". Each is still one button
   whose tap does what the visible button does, its visible text is
   unchanged ("Open map", "Place on map"), and the sheets pass
   `labeledTapTargetGuideline`. QA's `QA S04-15 (reading 7, observation
   74, as built): …` test changes to expect "Open map, Home Ranch", with
   a dated note. Added on 2026-12-04 from v0.4.0 observation 74 (NFR-10's
   direction). [widget]
9. Given `currentPropertySelectorProvider` rebuilt while `select(id)` runs
   (its settings provider changes when a restore reopens the database;
   QA's tests invalidate it), then `select` neither throws because of the
   rebuild nor waits for good:
   - rebuilt while the write waits: when the write returns, `select` ends
     the overview and returns, with no exception;
   - rebuilt while it waits for the read-back: it ends the overview and
     returns once the old selector is disposed, without waiting for the
     chosen id to be read.

   A write that fails still throws before any wait and leaves the overview
   on, and the read-back's other exits (QA round 19's list, observation
   72's included) are unchanged. QA's `QA S04-14 AC1 (observation 64, as
   built): …` (`map_overview_round17_qa_test.dart`) and `QA S04-15
   (observation 71, as built): …` (`overview_map_round19_qa_test.dart`)
   change to expect this, each with a dated note. With the end on
   disposal removed, the changed observation 71 test fails. Added on
   2026-12-04 from v0.4.0 observations 64 and 71. [unit]

**Notes for the developer**

- **Files:** `app/lib/features/properties/property_texts.dart` (the four
  labels leave it), `app/lib/features/properties/map_point_row.dart`,
  `app/lib/features/properties/property_details_screen.dart`,
  `app/lib/core/app/property_labels.dart` or `core/domain/map/inner_point.dart`,
  and `app/lib/features/map/overview_map.dart`.
- `placeOnMapLabel` already moved to `core/app/property_labels.dart`
  (S04-4). Moving the source texts is the same move.
- The card sits where the filter bar and the offline banner go on the
  property map, through S04-15's overlay layout.
- "Place on map" is the same write as Property details' (`setMapPoint`,
  through the one write path, D5), so a role check can attach there later
  (overview design 4.8).
- (Added on 2026-12-04 for AC3 and AC5, v0.4.0 observation 48.) The
  row's text comes from S04-12's `NotOnMapReason`, which already follows
  `propertyMapPoint`; read nothing else from the columns.
  `propertyMapPoint` and S04-2 AC4 don't change. Test both: a property
  with only an unreadable boundary (a boundary text this version doesn't
  know, as S04-12's AC1 tests write one) reads "Not placed", and one
  with an unreadable placed point reads "Shape can't be shown in this
  version".
- (Added on 2026-12-04 for AC7 to AC9, v0.4.0 observations 73, 74, 64
  and 71.) **Files:** `app/lib/features/map/overview_sheet.dart`
  (`_PropertyRow`: drop `maxLines: 2` and the ellipsis; give the button
  its label, for example from a new `OverviewTexts.openMapFor(name)`), the
  "Not on the map" sheet's row the same way, and
  `app/lib/core/app/current_property.dart` (AC9).
- AC7: the name keeps its style; only the line limit goes. If the owner
  answers Q190 with two lines, both sheets take `maxLines: 2` back, and
  AC7's tests change with them.
- AC9, as QA suggests: read `mapOverviewProvider.notifier` once, before
  the write, so ending the overview doesn't go through a disposed `ref`
  (the overview's flag doesn't depend on the database, so its notifier
  outlives the selector's rebuild); end a pending read-back in the
  selector provider's `ref.onDispose`, and skip the wait when the
  provider is already disposed as the write returns. D28 holds: the write
  comes first, and the overview ends explicitly.

**Handoff (developer, 2026-12-05)**

On `4290188`. No schema, stored name or value, `local_settings` key,
backup content, route, package, asset or county line (O37) changes.
Nothing about the overview is stored. One new sheet, on S04-43's guard
list. None of S04-22's files is touched (the property form, owner cards,
feature form, chore editor, practice editor, `core/app/form_guards.dart`).

*What changed*

- `app/lib/core/app/property_labels.dart` (AC1, finding V4): "Not placed"
  (`notPlacedLabel`) moved here from
  `features/properties/property_texts.dart`, beside the three source texts
  S04-15 moved, with `notOnMapReasonLabel(NotOnMapReason)`: "Not placed"
  for `noPoint`, `unreadableShapeLabel` ("Shape can't be shown in this
  version", still declared in `core/domain/map/geometry.dart`, now also
  exported here) for `unreadable`. `property_texts.dart` re-exports the
  file as before, so Property details and its tests are unchanged.
- `app/lib/features/properties/map_point_row.dart`: the source text now
  comes from `mapPointSourceLabel` (it had its own copy of the switch); an
  unneeded import went. Its behavior is unchanged.
- New `app/lib/features/map/not_on_map_sheet.dart`: `NotOnMapCard` ("1
  property isn't on the map" / "2 properties aren't on the map" and a 48 dp
  "Show", laid out like the property map's filter bar, a `Wrap` so "Show"
  drops under the text at large sizes), `showNotOnMapSheet` (the Map tab's
  navigator, `useSafeArea`, scroll controlled, as the marker's sheet) and
  `NotOnMapSheet`: the title "Not on the map" and one row per property in
  `OverviewData.placement.notOnMap` (S04-12's order, by name): the whole
  name, `notOnMapReasonLabel(reason)` and "Place on map", which does
  `context.push(AppRoutes.placeOnMap(id))` and nothing else (the route is a
  full-screen route outside the shell; it changes no current property).
  The rows are read from the live `overviewDataProvider`, so a placed
  property leaves its row once saved; the sheet closes when no row is
  left, or when the overview ends.
- `app/lib/features/map/overview_map.dart`: the card is the first of
  `MapOverlays`' status cards, above the offline banner, while
  `notOnMap` isn't empty (AC2, AC6), and the overview now passes
  `keepCenterClear: true` (reading 8). Nothing else changed: the fit after
  a placement is S04-15 AC7's existing "placed points changed" fit.
- `app/lib/features/map/overview_sheet.dart`: `OverviewTexts` gains
  `openMapFor(name)`, `placeOnMapFor(name)`, `notOnMapCount(count)`,
  `show` and `notOnMapTitle`. `_PropertyRow`'s name lost `maxLines: 2` and
  the ellipsis (AC7; same style). "Open map"'s child is
  `Semantics(label: 'Open map, <name>', excludeSemantics: true)` over the
  same `Text('Open map')`, so the button stays one node, with its tap, and
  reads the name (AC8); "Place on map" does the same. The sheet's
  "close once, after the frame" code moved, unchanged, into a mixin
  `OverviewSheetClosing` that both sheets use.
- `app/lib/core/app/current_property.dart` (AC9, observations 64 and 71):
  `CurrentPropertySelector`'s `endOverview` is now a
  `void Function() Function()`: `select` asks for the overview's ender
  once, before the write, then writes, waits for the read-back and calls
  it. The app's provider gives `ref.read(mapOverviewProvider.notifier).end`
  (the flag doesn't depend on the database, so its notifier outlives the
  selector's rebuild). The provider keeps a `disposed` completer
  (`ref.onDispose`): a read-back asked for after disposal returns at once
  (rebuilt while the write waited), and a pending one ends when it
  completes (rebuilt while it waited). The write still comes first, a
  failed write still throws before any wait with the overview on, and the
  read-back's other exits (the chosen id, another id read first, an error,
  observation 72's) are unchanged (D28).

*Tests*

- New `app/test/features/map/not_on_map_test.dart` (27): AC1 (2: the
  label functions; a source scan that the four texts are declared only in
  `core/app/property_labels.dart` and their words appear nowhere else in
  `lib/`, `map_point_row.dart` reads them, both sheets import the file,
  and nothing in `features/map/` imports `properties/`), AC2 (6: one and
  two, singular and plural, "Show" 48 dp at the top left, the card gone
  once every property is placed; the texts; offline by no network and by
  tiles failing, at 1.0x and 1.3x on 360 x 640 dp with Roboto: the card
  above the banner, no overlap, neither under the buttons, the map's
  center and the 48 dp square's top corners hit the map, and "Show" still
  opens the sheet), AC3 (4: the
  rows in name order with "Not placed" for none stored and for an
  unreadable boundary and "Shape can't be shown in this version" for an
  unreadable placed point; each reason equals Property details'
  `map-point-value` for the same property, for two unreadable boundaries,
  an unreadable address point and none; "Place on map" opens
  `/properties/<id>/place-on-map` with `lastPropertyId` and the overview
  flag unchanged; the sheet closes when the overview ends), AC4 (2: three
  placements through the real `PlaceOnMapScreen` and "Save", each back on
  the overview with a marker, the row gone, one more camera move equal to
  `overviewStart`'s, the last one closing the sheet and the card; Cancel
  and system Back change no table, row or camera move), AC5 (4: the
  overview's data over unreadable rows rewrites nothing; opening the
  overview, the card and the sheet (twice) leaves each unreadable row and
  the whole database the same; for each of two unreadable boundaries,
  "Place on map" and "Save" change only `map_point` and the stamp, the
  boundary's text is the same, and the placement puts it at the saved
  point, "Placed on the map"), AC6 (1: nothing placed, the one camera move
  is Texas's fit, no marker, "2 properties aren't on the map", both
  listed), AC7 (6: both sheets at 1.0x, 1.3x and 2.0x on 360 x 640 dp with
  Roboto: the 100-character name has no line limit or ellipsis, lays out
  in more than two lines with every line inside its paragraph, each
  row's button scrolls fully into view, is 48 dp and takes a hit test,
  no exception, `androidTapTargetGuideline`, and the tap works), AC8 (2:
  each row's button node reads "Open map, <name>" / "Place on map,
  <name>", is a button with a tap action, is the only node with that
  label, still shows the plain text; `labeledTapTargetGuideline`; the
  semantics tap opens the map / "Place on map").
- New `app/test/core/app/current_property_rebuild_test.dart` (5, AC9):
  rebuilt while the write waits (the settings provider invalidated, as a
  restore does): select returns with no exception, the overview ends, the
  id is written, the new selector works; rebuilt while the read-back
  waits: it ends once the old selector is disposed, before the chosen id
  is read; without a rebuild it still waits for the chosen id; a failed
  write throws, no read-back, overview on; the order "ender taken, write,
  read-back, end".
- Mutation checks by hand (each restored): without the end on disposal,
  my read-back test and QA's changed observation 71 test fail (as the
  story asks); without the skip when already disposed, my write test and
  QA's changed observation 64 test fail; with the notifier read after the
  write, both fail; with `keepCenterClear` off, the four AC2 offline tests
  and S04-15's AC11 tests fail.
- Changed, each with a dated note naming its observation:
  `overview_map_test.dart`'s S04-15 AC4 test (the name has no `maxLines`
  and no ellipsis; observation 73), QA's three `QA S04-15 AC4
  (observation 73, …)` tests in `overview_map_round19_qa_test.dart` (no
  name cut at each size, `didExceedMaxLines` false for every sample), QA's
  `QA S04-15 (reading 7, observation 74, …)` test (expects "Open map, Home
  Ranch"), QA's `QA S04-15 (observation 71, …)` test (select ends and the
  overview ends once the old selector is disposed, before the id is read;
  the new selector works), QA's `QA S04-14 AC1 (observation 64, …)` test
  in `map_overview_round17_qa_test.dart` (completes, overview off, id
  written), and `current_property_selector_test.dart`'s "writes the id
  first, then ends the overview" (only the `endOverview` argument's shape,
  for the new signature; what it checks is the same). Their names now say
  "changed for S04-16 ACn" instead of "as built".
- `app/test/support/system_bar_surfaces.dart`: one row, '"Not on the map"
  on the overview (two properties with no point)', key `sheet
  features/map/not_on_map_sheet.dart showNotOnMapSheet`; the scan, the
  guard and QA's S04-43 file pass with it (314 tests).

*Readings where the story was unclear*

1. **The sheet stays open under "Place on map".** AC4's "the sheet closes
   if the list is empty" implies it is still there after "Save", so "Place
   on map" pushes the route over the overview and the sheet (the route is
   on the root navigator) without closing it. After "Save" or Cancel the
   user is back on the sheet; it closes by itself once empty.
2. **"Only `map_point` changes" (AC5)** is read as "only `map_point` among
   the property's data": `setMapPoint` stamps the row (`updated_at`,
   `updated_by`), as every write does for sync. The test allows those two
   and nothing else.
3. **The four labels "leave" `property_texts.dart`:** "Not placed" was the
   one left there; the three source texts had already moved (S04-15).
   `unreadableShapeLabel` stays declared in `core/domain/map/geometry.dart`
   (the feature sheet and boundary sheet use it too) and is re-exported by
   `property_labels.dart`, so it is already in `core/`.
4. **The "Not on the map" sheet also closes when the overview ends** by
   any route, as a marker's sheet does (S04-15 AC10). No criterion asks;
   without it the sheet could be left over the property's map.
5. **Order of the status cards:** the card first, then the offline banner,
   as the property map puts its filter bar above the banner.
6. **"Place on map" isn't a guarded form (S04-19).** `PlaceOnMapScreen`
   is a crosshair screen with Save and Cancel, not registered with
   `FormGuards`, and this story doesn't change that: opened from the
   overview it behaves as it does from Property details and the empty map
   card today.
7. **AC9's selector signature:** `endOverview` now gives the function
   (`void Function() Function()`), the one public-API change; the only
   other constructor call is the test above.
8. **The map's center stays clear on the overview.** With the card added,
   S04-15's AC11 test (360 x 640 dp, 1.3x, offline, with one property not
   placed in its data) failed: the card pushed the banner down over the
   map's center, where the fit puts a lone marker or group, so the marker
   couldn't be tapped. The overview now passes `MapOverlays`'
   `keepCenterClear: true` (D03-140's rule for the crosshair): the status
   cards end above a 48 dp square at the center and scroll within that
   space. At 1.0x the card and banner alone fit; at larger sizes the
   banner's end is a scroll away. AC2's offline tests check the center is
   hit by the map, not a card, and fail without it (even at 1.0x, at the
   square's top corners). S04-15's test passes unchanged. Markers away
   from the center can still sit under the cards, as features do under the
   property map's banner; the fit's 72 dp padding doesn't count the cards.

*For QA*

- **Tall rows at 2.0x (AC7, Q190).** With the whole name, a 100-character
  name's row at 360 dp is 156 dp tall at 1.0x (name 120 dp, 5 lines), 290
  dp at 1.3x and 816 dp at 2.0x (name 116 dp wide, 15 lines, 720 dp),
  while "Not on the map"'s list shows 448 dp at 2.0x; "Place on map" is
  196 dp wide there and sits at the row's middle. It meets AC7 (whole,
  reachable by scrolling, nothing overflows), but the row is taller than
  the sheet at 2.0x. Q190's other way (the button under the texts at
  large sizes) would roughly halve it; that is for the owner and the
  phone check, not built here.
- The selector's AC9 change touches every choice of a property; the full
  suite passes with it, and QA round 19's exits list is unchanged.
- `keepCenterClear` on the overview (reading 8) is a layout change beyond
  the card itself; worth a look at large text sizes offline, where the
  banner's end now scrolls within the status cards.

*Manual:* none of AC1 to AC9 is `[manual]`. Phone check (optional, for
S04-15 AC12's session): add a property with no point, open the overview,
see "1 property isn't on the map", "Show", "Place on map", Save; the
marker appears and the camera fits. With TalkBack, the row's buttons read
"Open map, <name>" and "Place on map, <name>".

*Results* (on `4290188` plus this change): `build_runner` leaves the tree
clean; `flutter analyze` no issues; `flutter test` 7,485 passed, 12
skipped, none failed, all on the final code, in five runs, two at a
time: `test/core` 4,157 (12 min); `test/features/map`, `test/drift` and
the top-level files but the two system bar files 1,582 (9 min); those two
250 (6 min); `accessibility_qa`, `end_to_end_qa`, `forms`, `home`,
`import`, `links`, `log` and `plan` 854 (17 min); `properties`,
`schedule` and `settings` 642 (15 min). The tile store's known flake
didn't show. Changed files formatted with `dart format`.

**QA (round 21, 2026-12-05, on `f61a0d9`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 21: S04-16"); AC1 to
AC9 pass, no defect. The texts live in `core/app/property_labels.dart`
and no feature imports another. The card, the sheet, its reasons and
"Place on map" behave as the criteria say; placing a property whose
boundary or address point can't be read changes only `map_point` and the
stamps (the developer's reading of AC5 is right). Whole names hold at
2.0x: every line and the button reach the screen by scrolling. AC9 holds
also when the database provider is rebuilt with a new database, as a
restore does, and with two selects waiting; nothing else uses the old
`endOverview` shape. `keepCenterClear` is right for the marker the fit
centers and hides nothing for good, though more of the status cards is a
scroll away (the banner's end at every size on 360 x 640 dp). The six
changed tests still check what they did. QA's 18 tests are in
`app/test/features/map/not_on_map_round21_qa_test.dart`; QA changed the
guard rows of both overview sheets so their `shows` names a row's
button. Observations 79 (the card can cover the marker the fit puts near
the top left, at every text size), 80 (a select waiting when the whole
scope is disposed now throws), 81 (at 2.0x a 100-character name's row is
taller than either sheet, for Q190), 82 (the two guard rows; QA fixed
them) and 83 ("Place on map" isn't a guarded form; QA recommends no
change). `flutter analyze` no issues; `flutter test` 7635 passed, 12
skipped, none failed.

### S04-17 The outline of Texas and the county lines' data

Status: Done (QA round 26 of v0.4.0; AC10 Needs device)
Traces: MAP-14, D13, D20, D21, D30 (accepted, O36), D32 (accepted, O43), D39 (accepted, O52), NFR-2, NFR-3, NFR-7 (About's credits), CAD-1 (the counties' names and codes); overview design 4.6, 10.5, 10.6, 10.8 and 10.9, findings C7 to C9; Q177 (O37), Q179 (O36; replaced by O45), Q189 (O45), O51

*Changed on 2026-12-05* from the owner's answers O43 (D32 to D34
accepted), O45 (the Census Bureau's county file in place of Natural
Earth, in v0.4.0), O51 (`maxZoom` 10, the Bureau's display scale) and
O52 (D39), and the architect's revision of overview design section 10
(10.13). Its ten criteria replace the first plan's AC1 to AC6, and its
title now names the county lines' data. The outline of Texas is the
Census file's lines with one county (D32); the same file carries the
county lines and names that S04-45 draws, so the asset, its parser and
the scene's line style are built once, here. Nothing waits on the owner:
the cut-out is in the repository
(`docs/design/data/texas-counties-census-500k.json`), and how deep the
lines show is one number in it (O51, D39).

As a landowner looking at the overview with no signal, I want to see the
outline of Texas under the markers, so that I can tell where each ranch is.

**Acceptance criteria**

1. Given the cut-out `docs/design/data/texas-counties-census-500k.json`,
   when the script in `app/tool/` (for example
   `generate_reference_lines.dart`) runs, then it writes
   `app/assets/map/reference_lines.json` with `format` 1, `version` 1,
   `source` (`name`: About's row text, from "Texts and labels"; `url`;
   and the cut-out's `retrieved` and `license`), `maxZoom` copied from the
   cut-out (10, O51), 254 counties (`fips`, `name`, `labelPoint`,
   `labelRadiusM`) and 796 lines (`counties`, `points`): 123 with one
   county and 673 with two, 19,231 points in all, to 5 decimal places.
   The file is under 500 KB, and the handoff records its real size. A
   test reads the asset and the cut-out and fails when their counties,
   lines, `maxZoom`, `retrieved` or `license` differ. [unit]
2. Given the asset's parser (in `app/lib/core/map/`, strict as
   `parseBaseLayers` is), when it reads a file with any of these, then it
   gives an error that names what is wrong: an unknown `format`; a missing
   key; a coordinate out of range; a `fips` that repeats; a line that
   names a county the file doesn't have, or the same county twice; a line
   with no county or more than two; a line with fewer than 2 points; a
   `labelRadiusM` that isn't above 0; a `maxZoom` that isn't a multiple of
   0.5 from 0 to 22; more than 30,000 points, 2,000 lines or 1,000
   counties. A closed line (its first point repeated as its last) is
   valid, and the shipped asset parses. Each limit is tested at its edge
   (30,000 points pass and 30,001 fail; `maxZoom` 10.5 passes and 10.25
   fails). [unit]
3. Given the parsed asset and `app/assets/catalog/counties.json`, then
   the 254 counties' FIPS codes and names are equal, spelling included
   (CAD-1). [unit]
4. Given `SceneReferenceLine`, then it gains a `color` (ARGB) and a
   `width` (dp), defaulting to opaque white (`referenceLineColor` becomes
   `0xFFFFFFFF`) and 1.5 dp, both part of `==` and `hashCode`. When the
   surface draws a scene's reference lines, then each line's runs are
   drawn in its own color and width. This replaces "white at about 60%
   opacity" in S04-13 AC5 (D32): the expectation of an opacity of 0.6 in
   `app/test/core/map/overview_marker_surface_test.dart` (about lines 757
   to 760) changes to an opaque line, with a dated note naming D32, and
   every other scene and surface test passes as it is. [unit, widget]
5. Given the overview with the asset read, with and without signal, when
   its grouping zoom (`overviewGroupingZoom`: the camera's zoom rounded
   down to a half level) is at most `maxZoom`, then the lines with one
   county are drawn as one reference line `texas`, 1.5 dp, opaque white,
   above the tiles and under the markers, taking no taps. When the
   grouping zoom is deeper, then no reference line is drawn. With
   `maxZoom` 10: drawn at a camera zoom of 10.4, and not at 10.5. The
   lines with two counties aren't drawn (S04-45 adds them). No request is
   made for the lines. [widget]
6. Given the app starting, then the asset isn't read: a provider reads it
   once, when the overview or About first needs it, and keeps it. Given
   the asset can't be read (a parse error, or the asset missing in a
   test), when the overview opens, then it shows without reference lines
   and fits as before, and nothing waits for the file. [widget]
7. Given the overview, then it makes its reference lines once, when the
   file is read, and puts the same objects in every scene. Given the
   surface, when a new scene has the same reference lines (the same
   objects in the same order, whatever list holds them), then its
   reference layer is the same widget as before, so the map package
   doesn't project and thin the lines again: after the markers regroup,
   and after a marker is selected (finding C9). When the lines change
   (the grouping zoom crosses `maxZoom`, or S04-45's switch), then the
   layer is replaced once. [widget]
8. Given `texasBounds` (S04-12, unchanged), then it holds every point of
   every line and every label point in the asset. QA's test in
   `app/test/core/domain/map/overview_round13_qa_test.dart` (about lines
   480 to 505) reads the Census cut-out in place of the Natural Earth
   files, with a dated note, and `texas-counties-natural-earth-10m.json`
   and `texas-outline-natural-earth-50m.json` are removed from
   `docs/design/data/` in the same change. No test is left skipped for
   want of a file. [unit]
9. Given About's "Data sources", then it has a row built from the
   asset's `source`, as the other data files' rows are (S03-20 AC3):
   "State outline and county lines: U.S. Census Bureau, 2023 cartographic
   boundary files", "Retrieved Dec 5, 2026" and its link. While the asset
   loads, the row behaves as the other rows do; when it can't be read,
   the row shows "The state and county lines couldn't be loaded.". The
   row doesn't say "public domain", and nothing is added to the
   "Licenses" page (overview design 10.9). A test fails when the asset is
   bundled and the row is missing (D39). [widget]
10. Given the owner's phone with a release build, when the overview shows
    the state view, with signal and in airplane mode, then the outline of
    Texas shows; when the map is zoomed in until the screen is less than
    about 20 miles across, then it is gone. The phone and what was seen
    are recorded. [manual, Needs device]

**Notes for the developer**

- *(Changed on 2026-12-05; the first plan's notes on the Natural Earth
  file and "No county lines in these criteria" no longer apply.)*
- **The data** (overview design 10.5): the cut-out is the Census Bureau's
  2023 county file at 1:500,000, Texas only, each border stored once, with
  its note, source, checksum, terms, `retrieved` date and `maxZoom`. The
  generator reshapes and copies; it doesn't simplify, round or work out
  label points, which the cut-out already carries. `source.name` is
  About's row text, not the cut-out's long `source`. `source.url` is the
  Bureau's directory for the 2023 files (overview design 10.9), not the
  zip's own address, unless the owner prefers the Bureau's page; it is
  the asset's one place. `format` 1 has never shipped, so nothing here is
  a format change, and D13 keeps it readable from now on.
- **Files** (overview design 10.13): new `app/tool/generate_reference_lines.dart`,
  `app/assets/map/reference_lines.json` and a parser and provider in
  `app/lib/core/map/` (for example `reference_lines.dart`, as
  `base_layer.dart` is); `app/lib/core/map/map_scene.dart`;
  `app/lib/core/map/surface/flutter_map_surface.dart` (the one line layer
  straight above the tiles reads each line's color and width; the
  reference layer kept apart from the scene's other layers, AC7);
  `app/lib/features/map/overview_map.dart`;
  `app/lib/features/settings/about_screen.dart` and
  `app/lib/core/domain/about_texts.dart`; the two tests in AC4 and AC8;
  and the two files removed from `docs/design/data/`. `assets/map/` is
  already declared in `app/pubspec.yaml`, so `pubspec.yaml` doesn't
  change. No package.
- **The parser hands plain values on:** the lines with one county become
  the `texas` reference line; the lines with two, and each county's
  `fips`, name, label point and radius, are kept for S04-45 (its names'
  rule imports nothing from `core/map/`).
- **`maxZoom` is a half level** (overview design 10.6): the lines show
  while the overview's grouping zoom is at most `maxZoom`, so the event
  that regroups the markers also shows and hides them, and nothing new
  is watched. It applies to the outline too, which is the same file
  under the same terms; past it the overview shows markers on imagery,
  or on the gray background with no signal. O51 keeps 10; going deeper
  would be the owner's decision, recorded with the file (D39), and one
  number in the cut-out.
- **Styles** are named constants, for the phone check to tune: the
  state's edge 1.5 dp, white, solid and opaque (findings C4 and C8).
  Opaque lines of one style are drawn as one path.
- **Finding C9:** the scene's constructor copies its lists, so keep the
  reference layer by the identity of the line objects, not of the list.
  Selecting or regrouping must not replace the line layer's widget.
- **The terms (D39):** the file is drawn and credited, and nothing in the
  app measures on it or works out a county from it. About's row is the
  required credit; the release notes for v0.4.0 credit the Bureau too
  (the main session).
- No schema, stored name, `local_settings` key, route or package change.
  Two new texts (About's row and its failure line).

**Handoff (developer, 2026-12-05)**

On `c119e4c`, in one batch after S04-46. No schema, stored name,
`local_settings` key, route or package change, and `pubspec.yaml` is
unchanged (`assets/map/` was already declared). Two new texts (About's
row, from the asset, and its failure line). One new asset. The two
Natural Earth files are removed from `docs/design/data/`. None of
S04-34's files is touched. AC10 is not done: it needs the owner's phone
(steps below).

*What changed*

- New `app/tool/generate_reference_lines.dart` (AC1): reads
  `docs/design/data/texas-counties-census-500k.json` and writes
  `app/assets/map/reference_lines.json`: `format` 1, `version` 1,
  `source` (`name`: About's row text, "State outline and county lines:
  U.S. Census Bureau, 2023 cartographic boundary files"; `url`:
  `https://www2.census.gov/geo/tiger/GENZ2023/shp/`, the Bureau's
  directory for the 2023 files and no other link; the cut-out's
  `retrieved` and `license`), the cut-out's `maxZoom` (10), and its
  counties and lines, copied (one to a row, no other spaces). It doesn't
  simplify, round or work out anything. It checks its output with the
  app's own parser. Run from `app/`: `dart run
  tool/generate_reference_lines.dart`.
- New `app/assets/map/reference_lines.json`: **459,512 bytes** (138,687
  with `gzip -9`, about what the APK adds); 254 counties, 796 lines (123
  with one county and 673 with two), 19,231 points. From `"counties"` on
  it is byte for byte the cut-out's text.
- New `app/lib/core/domain/map/reference_data.dart`: the file's plain
  values (`ReferenceLinesData`, `ReferenceSource`, `ReferenceCounty` with
  `fips`, `name`, `labelPoint` and `labelRadiusM`, and `ReferenceBorder`
  with its one or two `counties` and its `points`; `stateEdge` and
  `countyLines`). Pure Dart, in `core/domain/`, so S04-45's names rule can
  read the counties without importing `core/map/`.
- New `app/lib/core/map/reference_lines.dart` (AC2, AC5, AC7): pure Dart,
  like `base_layer.dart`. `parseReferenceLines` is strict and names what
  is wrong (the file, then the county or line and its index, then the
  key): an unknown `format`; an unknown or missing key at every level; a
  `version` below 1; a `source` without clean text, an `https://` `url`
  or a real `retrieved` date; a `maxZoom` that isn't a multiple of 0.5
  from 0 to 22; no counties or lines; more than 1,000 counties, 2,000
  lines or 30,000 points (the lines' points; label points aren't
  counted); a `fips` that isn't five digits or repeats; a name that isn't
  clean text; a coordinate that isn't `[longitude, latitude]` in range; a
  `labelRadiusM` not above 0; a line naming no county, more than two, one
  the file doesn't have or the same one twice; a line with fewer than 2
  points. A closed line is valid. Also `stateEdgeColor` (0xFFFFFFFF) and
  `stateEdgeWidth` (1.5), the state edge's named style, and
  `OverviewReferenceLines`: made once from the file, it holds the `texas`
  `SceneReferenceLine` (the 123 one-county lines as its runs, 6,130
  points) and `at(groupingZoom)`, which gives the same one-element list
  while the grouping zoom is at most `maxZoom`, and an empty list deeper
  or before the camera has a zoom. It keeps the plain values (`data`) for
  S04-45.
- New `app/lib/core/map/reference_lines_provider.dart` (AC6):
  `referenceLinesProvider` reads the asset with `rootBundle.load` and
  decodes it there (`loadString` hands a file over 50 KB to another
  isolate), parses it once and keeps it, and never retries;
  `overviewReferenceLinesProvider` makes the scene's lines from it once.
  Nothing reads either at start-up: only the overview and About watch
  them. It is its own file (not `map_providers.dart`, which imports
  `http`) so that what reads the lines imports nothing that reaches the
  network.
- `app/lib/core/map/map_scene.dart` (AC4): `SceneReferenceLine` gains
  `color` (ARGB) and `width` (dp), defaulting to `referenceLineColor`,
  now `0xFFFFFFFF`, and `referenceLineWidth` (1.5), and `==` (the id, the
  color, the width and every point of every run) and `hashCode` (the id,
  the color, the width and the number of runs, so it stays cheap).
- `app/lib/core/map/surface/flutter_map_surface.dart` (AC4, AC7): the
  reference layer is built by `_referenceLayer`, apart from
  `_sceneLayers` (whose cache key no longer has `scene.reference`), and
  sits straight above the tiles as before, under an `IgnorePointer`. Each
  line's runs are drawn in its own color and width. The layer widget is
  kept while a new scene's lines are the same objects in the same order
  (identity, whatever list holds them), and built again once when they
  change.
- `app/lib/features/map/overview_map.dart` (AC5 to AC7): watches
  `overviewReferenceLinesProvider` without waiting for it (`.value`: null
  while it is read or when it can't be) and puts `lines.at(groupZoom)` in
  each scene; the scene is rebuilt when that list changes too. The
  class's doc comment says so.
- `app/lib/features/settings/about_screen.dart` and
  `app/lib/core/domain/about_texts.dart` (AC9): a row after the imagery's
  and before the map icons' credits, built from the asset's `source` as
  the other rows are (name, "Retrieved Dec 5, 2026", the link through
  `openLink`), the loading bar while it loads and "The state and county
  lines couldn't be loaded." (`referenceLinesFailedMessage`) when it
  can't be read. It doesn't say "public domain", and the "Licenses" page
  is unchanged.
- Removed `docs/design/data/texas-counties-natural-earth-10m.json` and
  `docs/design/data/texas-outline-natural-earth-50m.json` (AC8).

*Tests* (new tests named `S04-17 ACn: …`)

- New `app/test/core/map/reference_lines_test.dart` (28, unit): AC1 (the
  asset is exactly what the generator writes from the cut-out; its
  counties, lines, `maxZoom`, `retrieved` and `license` equal the
  cut-out's, and a cut-out changed in any of them writes another asset;
  the keys, the source's name and link, 254 counties, 796 lines, 123 and
  673, 19,231 points, at most 5 decimal places; under 500 KB), AC2 (the
  shipped asset and a small file parse; a closed line, 27 in the asset;
  each error in the criterion, named in the message, with every edge:
  30,000 points pass and 30,001 fail, 2,000 and 2,001 lines, 1,000 and
  1,001 counties, `maxZoom` 0, 0.5, 10, 10.5, 12.5 and 22 pass and 10.25,
  10.1, −0.5, 22.5, 23 and "10" fail; −180/−90 and 180/90 are in range),
  AC3 (FIPS codes and names equal `counties.json`'s), AC4 (defaults; color
  and width in `==` and `hashCode`), AC5 and AC7 (`texas` has the 123
  one-county lines, 6,130 points, white and 1.5 dp; shown at 10.0 (a
  camera at 10.4) and not at 10.5 or before a zoom; the same list and
  object every time), AC8 (`texasBounds`, unchanged, holds all 19,231
  points and 254 label points; the Natural Earth files are gone), and a
  scan that the parser, the provider and the domain file import nothing
  that reaches the network and that the provider reads the bundled asset.
- New `app/test/core/map/reference_layer_surface_test.dart` (3, widget,
  real surface): AC4, each line's runs in its own color and width; AC7, a
  scene built by `buildOverviewScene` with the same line objects in a new
  list keeps the same layer widget after a regroup and after a selection,
  past `maxZoom` the layer goes, on the way back a new one is built once
  and then kept, other line objects (even equal ones) or another order
  replace it.
- New `app/test/features/map/overview_reference_lines_test.dart` (7,
  widget): AC5 with and without signal (fake surface: `texas`, 123 runs,
  white, 1.5 dp, at 10.4 and 5.2, none at 10.5, the markers still there);
  AC5 on the real surface offline (the layer straight above the tiles,
  under an `IgnorePointer`, before the markers' layer, 123 lines); AC6
  (an override counts reads: none at start-up or on the property's map,
  one when the overview opens, still one after leaving and coming back,
  the same object; a file that can't be read: no lines, the same fit as
  before, the markers; a file that never finishes: the fit and markers
  without it, then the lines join with no camera move); AC7 (the same
  object after a regroup, with a marker selected, and after crossing
  `maxZoom` and back).
- New `app/test/features/settings/about_reference_lines_test.dart` (4,
  widget): AC9 with the bundled asset (the real provider): the row's three
  texts, in place, its link opening through `openLink`; the test also
  checks that `pubspec.yaml` declares `assets/map/` and the file is there,
  so it fails if the asset is bundled and the row is missing (D39); the
  loading bar in the row's place; the failure line; no "public domain"
  and no Census entry among the licenses.
- Existing tests changed, each with a dated note:
  - `app/test/core/map/overview_marker_surface_test.dart` (AC4, D32): the
    S04-13 AC5 test expects an opaque line (`color.a` 1.0, not 0.6) and is
    renamed "… opaque white (S04-17 AC4)". Every other scene and surface
    test passes as it was.
  - `app/test/core/domain/map/overview_round13_qa_test.dart` (AC8): QA's
    reading 4 test reads the Census cut-out (19,231 + 254 points) and
    expects it to be there, with no skip.
  - `app/test/features/settings/about_screen_test.dart` (AC9): `pumpAbout`
    overrides the lines' provider with a fixture (and has
    `failReferenceLines`), and the "each source … in order" list has the
    row after the imagery's.
  - `app/test/features/settings/about_screen_qa_round10a_test.dart` (AC9):
    QA's list of bundled links has the Bureau's after the imagery's (18 to
    19, in two places), and "Retrieved Dec 5, 2026" shows once.
  - `app/test/features/settings/about_catalog_source_test.dart`: its tall
    screen is 5,600 px, not 5,200, because the new row pushed "Licenses"
    out of the list's built area in its "no other row changes from
    version 3" test. No criterion names it; it is the one change made only
    so the whole list is still built. QA may want to confirm.
- Probes (each broken, a test seen failing, then restored): the asset's
  `maxZoom` edited (6 fail), the points cap doubled (1), the half-level
  check removed (1), the color back to 60% (2), the surface drawing every
  line in the default style (1), the layer kept by list identity only (2),
  lines past `maxZoom` (3), new line objects in each scene (2), About's
  row removed (4).
- The batch (S04-46 and S04-17): `flutter analyze` reports no issues;
  `flutter test`, run in six folder groups, passes 7,878 tests with 13
  skipped (the time zone tests that need `TZ=America/Chicago`); codegen
  leaves the tree clean.

*Readings*

- `fips` must be five digits, not Texas's own codes: the parser reads the
  file, and AC3's test pins the Texas codes against `counties.json`.
- No lines before the camera has a zoom (as no markers), so the first
  frame never draws them for a zoom the camera isn't at.
- The two-county lines and the counties' plain values are parsed and
  kept (`OverviewReferenceLines.data`), not drawn (S04-45).

*For QA*

- The file is read and parsed on the main isolate, once, when the overview
  or About first needs it: about 2 ms here, perhaps 10 to 25 ms on a
  mid-range phone (overview design 10.8). A one-time hitch as the
  overview first opens is possible; worth watching in AC10.
- The release notes for v0.4.0 should credit the Bureau too (the main
  session; D39).

*AC10, not done: the owner's phone (release build)*

1. Install the release build. Open the Map tab, then "All properties"
   (with at least two properties placed far apart, or none placed), and
   "Show all properties" for the state view.
2. With signal: the white outline of Texas shows under the markers, along
   the Red River, the Sabine, the Gulf coast and the Rio Grande.
3. Airplane mode, then leave the overview and open it again (or "Show all
   properties"): the outline still shows on the gray background, with the
   offline banner.
4. Pinch in on a part of the state's edge until the screen is less than
   about 20 miles across (about 33 km; the camera's zoom 10.5): the
   outline is gone. Pinch out a little: it is back.
5. Record the phone, the build, and what was seen at each step (and any
   hitch when the overview first opens).

**QA (round 26, 2026-12-05, on `beafcd5`)**

Done, with AC10 Needs device (`docs/qa/sprint-04-v0.4.0-report.md`,
"Round 26: S04-46 and S04-17"); AC1 to AC9 pass. The generator rewrites
the asset byte for byte (459,512 bytes; 138,687 with `gzip -9`), and
`pubspec.yaml` is unchanged (`assets/map/` was declared). The parser
refused QA's 16 more malformed and oversized files, each naming what is
wrong (wrong types at every level, infinite numbers, non-ASCII digits in
a `fips`, a single line over the 30,000-point cap, a cap reached by the
last line); 30,000 points with 1,000 label points pass. The shipped data
is clean for S04-45: each county is closed by its own lines with its
label point inside them, and the state's edge is closed. On the real
surface the outline shows at 10.4 and not 10.5, and pinching from 6 to 10
by half levels keeps the reference layer's widget and its `State`
(flutter_map clears its projection only in `didUpdateWidget`). QA agrees
with the readings (`rootBundle.load`, the provider in its own file, the
taller About test screen, which still compares every row). Observations:
106 (low, phone check: the first parse measured 18 to 81 ms in the test
VM under load, not 2 ms), 107 (trivial, a stale comment naming
`map_providers.dart`), 108 (trivial, the generator hard-codes `version`
1), 109 (notes for S04-45). Phone steps: the report's "The owner's phone
steps (round 26)". QA added 23 unit tests in
`app/test/core/map/reference_lines_round26_qa_test.dart` and 4 widget
tests in `app/test/features/map/overview_reference_lines_round26_qa_test.dart`.

### S04-18 The property marker's sheet on its own map (optional)

Status: Done (QA round 24 of v0.4.0)
Traces: MAP-14, S03-29 AC20, S04-4 AC4, D29 (accepted, O36); map-and-address design 4.3; overview design 8; v0.4.0 observation 57 (AC3, added on 2026-12-04)

As a landowner, I want to tap the house marker on my property's map and see
where its point came from, with "Place on map", so that I can move it from
the map.

**Acceptance criteria**

1. Given a property's own map with its marker (no boundary), when the user
   taps the marker, then a sheet opens with the property's name, where the
   point came from ("Placed on the map" or "From the address
   (approximate)"), and "Place on map", which opens that route. S04-4 AC4
   changes for the tap only: a long-press on the marker still reaches the
   map and opens the new point form there. [widget]
2. Given a drawing, a shape edit, "Move" or the crosshair running, then the
   marker takes no taps, and a tap reaches the tool as today. [widget]
3. Given a property's own map with its marker and no tool running, on the
   real surface, then a screen reader reads the marker as a button of its
   own, "Property location, Home Ranch", apart from the map's credit, and
   its tap action opens AC1's sheet. While a tool runs (AC2), the marker
   is read as in v0.3.1, together with the credit. Added on 2026-12-04
   from v0.4.0 observation 57. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/map/map_screen.dart` (passes
  `onPropertyTap` only while no tool runs). It uses S04-13's callback and
  S04-16's texts in `core/`.
- If it slips, S04-4 AC4 stands as it is.
- (Added on 2026-12-04 for AC3, v0.4.0 observation 57.) S04-13's surface
  already makes the marker its own button, labeled "Property location,
  Home Ranch", whenever `onPropertyTap` is passed; AC3 checks it on the
  property map. If S04-18 slips, observation 57 slips with it.

**Handoff (developer)**

Built on 2026-12-05, on `820dfa5`, in one batch with S04-33. AC1 to
AC3 have tests; none is `[manual]`. It was no larger than
its criteria suggest: one small sheet and one callback. No new package,
no schema, stored format or text change (the sheet uses S04-16's texts in
`core/app/property_labels.dart`).

*What changed*

- `app/lib/features/map/property_marker_sheet.dart` (new):
  `showPropertyMarkerSheet(context, propertyId:)` opens
  `PropertyMarkerSheet` in the Map tab's navigator, as the feature and
  boundary sheets are, so S04-5's `popUntil` closes it when another
  property becomes current. It reads `mapPropertyPointProvider` live: the
  name in full (`titleLarge`, as many lines as it needs), where the point
  came from (`mapPointSourceLabel`: "Placed on the map" or "From the
  address (approximate)") and "Place on map" (`placeOnMapLabel`, a tonal
  button with the push pin, as the empty card's). "Place on map" pops
  `true`. A rename shows at once; the sheet closes itself (S04-15's
  `OverviewSheetClosing.closeSheet`) once the marker is gone: no placed or
  address point left, or a readable boundary, which shows the property
  instead (S04-4 AC3).
- `app/lib/features/map/map_screen.dart`: `_openPropertySheet` opens the
  sheet and, on "Place on map", pushes `AppRoutes.placeOnMap` once it has
  closed, if the same property is still current. `onPropertyTap: idle ?
  _openPropertySheet : null`, through `_MapBody` to `MapSurface`; `idle`
  is the same test as the boundary's tap (no drawing, shape edit, "Move"
  or crosshair). The long-press is untouched, so it still reaches the map
  (S04-4 AC4).
- `app/test/support/system_bar_surfaces.dart`: the row `sheet
  features/map/property_marker_sheet.dart showPropertyMarkerSheet`, whose
  `shows` is the sheet's "Place on map" button (only on the full sheet,
  observation 50). The scan fails without it (checked by renaming the
  row's key once).

*Tests* (new, `test/features/map/property_marker_sheet_test.dart`, 12)

- AC1, fake surface: a placed point (name, "Placed on the map", "Place on
  map"); an address's point ("From the address (approximate)"); "Place
  on map" closes the sheet and opens `PlaceOnMapScreen`, whose Back
  returns to the map; closing the sheet opens nothing; a rename shows and
  `clearMapPoint` closes the sheet; a long-press at the marker's point
  opens the new point form there, with `onPropertyTap` passed.
- AC2, fake surface: drawing (`onPropertyTap` null, `tapProperty`
  refused, a tap at the marker adds a point, and the callback is back
  once drawing ends); a shape edit (null, back after Cancel); "Move";
  the crosshair of "Point at the center of the map".
- AC3, the real surface (flutter_map, `mapOverrides` without the fake):
  with no tool, the node labeled "Property location, Home Ranch" has
  exactly that label, is a button with a tap action, and isn't the
  credit's node; its semantic tap opens the sheet. While drawing, the
  marker's label is read with the credit (`"Property location, Home
  Ranch\n<credit>"`) and isn't a button, as in v0.3.1.

*Tests updated* (dated 2026-12-05 in the files)

- `test/features/map/overview_map_test.dart`: two tests told the
  overview's surfaces from the property map's by `onPropertyTap` ("no
  marker is drawn before the camera has a zoom", and S04-15 AC5's "no
  property map was built while A was current"). The property map now
  passes it too, so they tell them apart by `onLongPress`, which only the
  property map has (S04-14's tests already pin that). Without this the
  second check would pass whatever happened.

*Readings taken*

- **"Place on map" in this sheet is read as its visible text.** S04-16
  AC8's "Place on map, Bar B" is for rows in a list of several
  properties; here the sheet's title is the one property's name. A
  one-line change if QA wants it.
- **The marker isn't drawn selected while its sheet is open,** as the
  overview's is: the own map has one marker and AC1 doesn't ask.
- **AC2's tools only.** The marker still takes taps while "Go to my
  location" or "Point at my location" waits for a fix (neither is a
  tool AC2 lists); a fix that comes while the sheet is up is dropped, as
  S04-30 AC1 has it for any sheet over the map.

*For QA*

- The AC3 tests use the bundled credit (`bundledCredit()`) and the real
  surface's semantics; on a phone, TalkBack should read the marker on its
  own, then "Place on map" in the sheet.

*Checks* (with S04-33, below)

`flutter analyze`: no issues. Full `flutter test`, in five folder groups
(two at a time): 7,709 passed, 12 skipped, none failed (65 min of test
time, about 33 min on the clock). 45 tests are new (12 for S04-18, 33
for S04-33). `build_runner` leaves the tree unchanged. Only the changed
and new files were formatted (the changed ones needed nothing). The
known `tile_store_round5_qa_test.dart` flake didn't show.

**QA (round 24, 2026-12-05, on `c688b2b`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 24: S04-18 and
S04-33"); all three criteria pass, no defect. The marker takes taps only
while `idle` (no drawing, shape edit, "Move" or crosshair, the boundary's
test), and on the real surface a tap on it opens the sheet, a tap on it
while drawing adds a point, and a long-press opens the new point form
(S04-4 AC4). The sheet follows the property live (a rename, an address's
point placed, a cleared point, a boundary saved, another property made
current), and "Place on map" opens `AppRoutes.placeOnMap` for the
sheet's property. A 100-character name shows in full at 320 dp and 2.0x
text; the sheet meets the tap target and contrast guidelines, light and
dark. The two changed overview tests still tell the maps apart: the
property map always passes `onLongPress` and the overview never does.
QA agrees with readings 1 to 3. The marker also takes taps while "Go to
my location" waits, as features and the boundary do; that request's fix
isn't dropped under the sheet (it moves the camera behind it), unlike
the handoff's reading, which holds for "Point at my location"
(observation 93, trivial). S04-43's new row opens the full sheet, and
its `shows` is scoped to it. Phone check (optional): TalkBack on the
marker. QA added 13 widget tests in
`app/test/features/map/property_marker_sheet_round24_qa_test.dart`.

### S04-19 "Discard changes?": the guard, the entry form and a tapped reminder

Status: Done
Traces: D31 (accepted, O36); carried-over item 3 (observations 186 and 121), triage R3.2; LOG-1 (the entry form), SCH-6 and SCH-8 (a chore's notification), S03-5 AC8 (`openNotificationRoute`), S03-16 AC5 and S03-18 AC8 (the photo and file prompts), S04-5 (the root dialogs); NFR-15 (a prompt never blocks a save); overview design 5.1

As a landowner typing an entry when a chore reminder comes in, I want the
app to ask before it throws away what I typed, so that I don't lose an
entry by tapping a notification or Back.

**Acceptance criteria**

1. Given a form's snapshot of its raw inputs (each text field's text and
   each selection), taken when the form opens, then "changed" means the
   inputs now differ from it. Typing a letter and deleting it is no change,
   and neither is choosing another value and choosing the first one again.
   Text is compared as typed, not trimmed. [unit]
2. Given the guard widget in `core/widgets/`, wrapping a form:
   - with no change, the app bar's back and system back close the form at
     once, with no dialog;
   - with a change, both show "Discard changes?", with the text "What you
     changed here won't be saved." and the buttons "Keep editing" and
     "Discard";
   - "Keep editing", system back on the dialog and a tap outside it leave
     the form open with every value as it was;
   - "Discard" closes the form, and nothing is written.

   Save never asks. [widget]
3. Given the entry form, new or editing an entry, then it uses the guard.
   For an edit, the snapshot is taken once the entry has loaded. When new
   photos or files were added, the existing prompt shows instead ("Discard
   3 new photos?", S03-16 AC5 and S03-18 AC8, unchanged), whether or not
   other fields changed, so the user sees one dialog at most. Opening the
   form and pressing Back with nothing changed shows no dialog. [widget]
4. Given a guarded form, then it is registered in a provider in
   `core/app/` only while it has a change. Once it closes, saves or has no
   change, it isn't. [unit]
5. Given the entry form with a change, when a notification whose route is
   Home's (`/home?propertyId=B`) is tapped, then "Discard changes?" shows
   over the form before anything moves:
   - "Discard" goes on as today, to Home with B current;
   - "Keep editing" drops the tap: the form stays with its values, the
     current property doesn't change, and nothing is saved.

   Without a change, the tap goes on at once, as today. A notification
   whose route is pushed (an Agenda) doesn't ask, since it opens over the
   form and keeps it (observation 61). [widget]
6. Given "Move Feeder 4 here?" or "Discard this drawing?" open on the root
   navigator over the Map tab (triage R3.2), when a notification's Home
   route is tapped, then every dialog and sheet on the root navigator
   closes before the route is opened, and Home shows B. Nothing is saved
   (S04-5's guards). [widget]
7. Given the dialog at 320 dp with 2.0x text, in both themes, then nothing
   overflows, and it passes `androidTapTargetGuideline` and
   `textContrastGuideline`. [widget]

**Notes for the developer**

- **Files:** new `app/lib/core/widgets/discard_guard.dart` (the guard:
  `PopScope` with the one dialog, for the app bar's back and system back
  alike); new `app/lib/core/app/form_guards.dart` (the registry);
  `app/lib/core/app/notifications.dart` (`openNotificationRoute`, about
  line 195: ask the registry before `router.go`, then close the root
  navigator's popup routes); `app/lib/features/log/entry_form_screen.dart`.
  The texts go in a `core/` texts file. Reuse `keepEditingLabel` and
  `discardLabel` (`core/domain/photos/photo_messages.dart`) or move them
  beside the new texts.
- **The snapshot** is one function per form returning a record or a list
  of its raw inputs. It can't compare the `…Fields` objects: none has
  value equality, and a form holding invalid text can't build one
  (overview design 5.1).
- **Closing the old screen's dialogs:** pop the root navigator while its
  top route is a `PopupRoute` (dialogs and modal sheets), after the guard
  has answered. A form that is a page goes with `go`.
- The prompts that already exist keep their words: the plan wizard's
  (S02-13 AC12, S03-30), the drawing's "Discard this drawing?" (S03-11
  AC4) and the photo and file prompts. Move one behind the guard only if
  that changes nothing a user sees.
- Nothing is kept as a draft, and nothing is stored (D31).
- While Save waits, the entry form's Back is refused today (D03-170).
  S04-25 adds its message. Don't change that path here, except that the
  guard doesn't ask while Save waits.
- A property deleted under an open form (`OpensForProperty._goHome`)
  doesn't ask: there is nothing to keep.

**Handoff (developer)**

Built on 2026-12-04, on `98236af` (after S04-43). AC1 to AC7 have tests;
none is `[manual]`. No new package, no schema or stored format change,
nothing kept as a draft (D31).

*What changed*

- `app/lib/core/domain/form_changes.dart` (new, pure): `inputsChanged(opened,
  now)`, the one comparison (AC1). Lists compare in order, sets and maps by
  content, anything else with `==`; text as typed. `DiscardTexts` holds the
  title, the text and the two labels; the labels are `keepEditingLabel`
  and `discardLabel` from `photo_messages.dart`, reused, not moved.
- `app/lib/core/app/form_guards.dart` (new): the registry (AC4).
  `formGuardsProvider` holds a `FormGuards`; a form registers with a
  `FormGuard(ask:, discard:)` while it has a change. `mayReplaceStack()`
  asks every registered form, the last registered first; only when every
  answer is "Discard" does each `discard` run and the result is true. At
  the first "Keep editing" nothing is dropped anywhere.
- `app/lib/core/widgets/discard_guard.dart` (new): `askDiscardChanges(context,
  {title})`, the dialog (AC2, AC7: `scrollable: true`), and `DiscardGuard`,
  the guard. It takes the snapshot of `inputs()` in its first build,
  rechecks on every rebuild of the form and on `listenable` (the text
  controllers), keeps `PopScope.canPop` true only while unchanged, so
  unchanged Back pops at once (system back on a root form still bubbles as
  before), and registers the form only while changed and not `leaving`.
  Back while changed asks `ask` (default "Discard changes?"); "Discard"
  runs `discard`, then `close` (default: the route pops). A Back and a
  notification that come while the dialog shows share it: one dialog.
- `app/lib/core/app/notifications.dart`: `openNotificationRoute` takes
  `guards`; for Home's route it awaits `guards.mayReplaceStack()` (false
  drops the tap), then `closeRootPopups(router)` pops the root navigator
  while its top route is a `PopupRoute`, then `go`. `NotificationTaps`
  passes `ref.read(formGuardsProvider)`. Pushed routes are unchanged.
- `app/lib/features/log/entry_form_screen.dart`: the form's `PopScope` and
  `_canLeave` are replaced by `DiscardGuard`. `_inputs()` lists the
  activity, "What was done", both date texts, "Date range", amount, unit,
  hours, cost, "Performed by", notes, the chosen places (a set), the
  photos on the form as `(id, caption, includeInReport)` and the receipts
  as `(id, kind)`, so a removed saved photo or a changed receipt kind is a
  change and putting a value back is not. `_askLeave` shows S03-16 AC5's
  and S03-18 AC8's prompt (`_confirmLeave`, same words, same scan key)
  whenever new photos or files are on the form, else "Discard changes?".
  `_discardNew` (refuse Save, wait for photos being prepared, delete the
  new copies) runs on "Discard" from Back and from a notification. While
  Save waits the guard is `busy`: Back is refused with no dialog, as
  D03-170 had it.
- `app/test/support/system_bar_surfaces.dart`: the dialog's row,
  `dialog core/widgets/discard_guard.dart askDiscardChanges`, with
  `clearBy: showDialogSafeArea`.

*Tests* (new)

- `test/core/domain/form_changes_test.dart`: AC1 (typing and deleting,
  choosing and choosing back, untrimmed text, sets, maps, rows) and the
  texts.
- `test/core/app/form_guards_test.dart`: AC4 (the provider, register,
  unregister, order) and the registry's AC5 rule (all "Discard": each
  discards; any "Keep editing": nothing is dropped).
- `test/core/widgets/discard_guard_test.dart`: the guard on a small form of
  its own. AC2 for the app bar's back and system back alike (no change,
  typed and deleted, the dialog's words and buttons, "Keep editing",
  system back on the dialog and a tap outside keeping every value,
  "Discard" writing nothing, Save never asking, Back while Save waits),
  AC4 through the guard (not at open, changed, changed back, saved,
  closed by `go`), one dialog for Back and a notification at once, and
  AC7 at 320 dp with 2.0x text in both themes.
- `test/features/log/entry_form_discard_test.dart`: AC3 on the entry form,
  new and edit (an edit with two saved photos and a receipt shows no
  dialog, so its snapshot is taken after it loaded), typing back and
  "Date range" on and off, "Discard" on an edit leaving the row unchanged,
  a saved photo removed through the viewer, and the photo and file prompts
  showing instead (one dialog).
- `test/core/app/notification_discard_test.dart`: AC5 ("Discard changes?"
  over the form before anything moves; "Discard" to Home with B current;
  "Keep editing" and system back on the dialog keep the form, the current
  property and the database; no change goes on at once; an Agenda is
  pushed without asking; a new photo shows the photo prompt and its
  "Discard" deletes the files) and AC6 ("Move Feeder 4 here?", "Discard
  this drawing?" and a root modal sheet closed before Home shows B, with
  nothing saved). The three AC6 tests fail with `closeRootPopups`
  commented out.
- `test/support/discard_helpers.dart`: `discardChangesDialog`,
  `dialogButton`, `discardChanges`, `pageBackDiscarding`.

*Tests updated* (the new prompt, intended by AC2 and AC5; nothing removed)

- `test/core/app/notification_taps_qa_round8_test.dart`: QA's observation
  121 test pinned "closed without a prompt, as it is now". It now expects
  "Discard changes?" over the form first, then taps "Discard" and checks
  everything it checked before.
- `test/features/log/log_work_qa_test.dart`: two tests changed the form (an
  amount, "Date range") and pressed Back to move on; they now discard
  through the dialog (`pageBackDiscarding`), which also checks it shows.

*Readings taken*

- **A notification while Save waits** is refused with no dialog: the
  guard answers the registry "no" while `busy`, so the tap is dropped and
  the save goes on. Before, `go` disposed the form mid-save and the entry
  could be lost. S04-25 adds the message; it only needs to pass `onBusy`
  to the guard, which is already called for Back and for the registry.
- **"Discard" from a notification** runs the form's `discard` too (the new
  photos' copies are deleted), as Back's "Discard" does. Before, `go`
  dropped them and left their files.
- **Several changed forms** (an Agenda pushed over a changed form, then
  another form): each is asked, top one first, and their files are
  deleted only after every answer is "Discard".
- **Only the root navigator's popups close** (the story's note). A sheet a
  screen shows on its own branch navigator goes with `go` as before.
  `popUntil` pops without asking a dialog's own `PopScope`, so each closes
  with no answer (null), which every caller treats as a cancel.
- **A property deleted under an open form** goes Home with no question:
  `OpensForProperty` replaces the form, and the guard unregisters when it
  is disposed.

*How S04-22, S04-25 and S04-33 reuse it*

- **S04-22 (the other forms):** wrap each form's `Scaffold` in
  `DiscardGuard(inputs: _inputs, listenable: Listenable.merge([...controllers]),
  leaving: _closing, child: ...)` and write one `_inputs()` per form,
  returning texts and selections (owner cards and accounts as lists of
  records of their texts). Build the guard once the form is filled in (an
  edit, once loaded), as the snapshot is its first build. A form whose
  Save closes it sets `leaving` before it pops. The property form's "TX"
  default is in the snapshot, so it is no change. AC6 needs nothing more:
  the guard registers the form.
- **S04-25 (Save waits):** the entry form already passes `busy: _saving ||
  _discarding`. Add `onBusy: _showSavingMessage`; the guard calls it for
  Back and for a notification's Home route, and the tap is dropped.
- **S04-33 ("Edit shape"):** not a page, so no `DiscardGuard`: register
  directly with `ref.read(formGuardsProvider).register(this,
  FormGuard(ask: () => askDiscardChanges(context, title: 'Discard changes
  to this shape?'), discard: ...))` while the points differ from those
  when the edit began (`inputsChanged`), and `unregister(this)` when they
  don't or the edit ends.

*Checks*

`flutter analyze`: no issues. Full `flutter test`: 7,107 passed, 12
skipped, none failed (49 min 53 s). 51 tests are new. `build_runner`
leaves the tree unchanged. Only the changed files were formatted.

*What QA might look at*

- The Back path of a form opened with `go` (a cold start from a chore's
  notification): `close` is the form's own `_close`, which goes Home when
  nothing is under it; covered by the existing D03-41 tests, not by new
  ones.
- S04-13 is changing the fake surface in parallel. The AC6 tests use only
  `mapWithProperty`, `sheetButton` (the fake's `tapFeature`), `tapMap`
  (its `tap`), `startDrawing` and `tapBar`; if S04-13 renames any of
  those, the AC6 tests need the same rename.

**QA (round 16, 2026-12-04, on `434380c`)**

Failed QA: D04-12 (minor) (`docs/qa/sprint-04-v0.4.0-report.md`, "Round
16: S04-19"). AC1 to AC4, AC6 and AC7 pass; AC5 fails in one sequence:
when Back's dialog ("Discard changes?" or "Discard 1 new photo?") is
already open and a Home reminder is tapped, the two share the one dialog
as designed, but after "Discard" Back's `close` pops the form after the
registry's `go` and before go_router applies it, so the user lands on the
screen under the form with the old property current and the reminder's
tap is lost (nothing is saved and the files are deleted once). The
snapshot is taken once an edit has loaded (an edit filled with every
input opens unchanged), and `_inputs()` covers every input: a receipt's
kind, a place, a photo's caption and report setting are each a change,
and putting each back is none. With two changed forms, one "Keep
editing" stops everything and files are deleted only after every
"Discard"; a disposed form unregisters; the root date picker closes after
"Discard". QA agrees with the developer's readings 2 to 5; reading 1
holds only for a changed form: an unchanged new form's Save waiting for
the position isn't registered, so a Home tap replaces it and the entry is
never saved (observation 58, major, for S04-25: the guard must register
the form while `busy`, whatever its inputs). The changed round 8 and
log work tests still check what they did; the photo prompt is unchanged;
a launch payload's form goes Home on Back. S04-43's guard and scan list
the new dialog and pass. Observations 59 to 62 are trivial. QA added 15
tests (14 run, 1 skipped for D04-12) in
`app/test/features/log/entry_form_discard_round16_qa_test.dart` and
`app/test/core/app/notification_popups_round16_qa_test.dart`.

**Fix (developer, 2026-12-04, on `7fe92b8`): D04-12 and observation 59**

*D04-12: a reminder tapped while Back's dialog shows is no longer lost.*
QA's suggested fix, with one addition.

- `app/lib/core/widgets/discard_guard.dart`: when the registry asks a form,
  the guard sets a `_replacing` completer before it awaits the shared
  question. When Back's `_back` gets "Discard" while that completer is set,
  it no longer discards or closes. It waits for the registry's outcome
  instead. If the registry goes on, the guard's `discard` (from the
  registry) settles the completer and drops the files once, then `go`
  replaces the form. `_back` returns without popping, so the `go` is no
  longer undone. "Keep editing" works as before: both answers are false,
  nothing moves, and the completer is cleared. Disposal also clears it.
- The addition, in `app/lib/core/app/form_guards.dart`: `FormGuard` has an
  optional `kept` callback. `mayReplaceStack()` calls it on every form it
  asked when it drops the navigation. It drops it when a form under the
  top one answers "Keep editing". Then the top form's waiting Back goes on:
  it discards and closes that form, as the user chose. Without this, the
  user's "Discard" on Back would be ignored, and the form would stay open
  with its changes.
- The reverse order (reminder first, then Back): while the reminder's
  dialog shows, system back closes the dialog (it is the top route), which
  is "Keep editing", so the tap is dropped and the form stays. The app
  bar's back is under the dialog's barrier. A Back that reaches the form
  anyway (only code can) shares the dialog and waits, as above, and
  "Discard" goes to B.

*Observation 59: the hidden end date.* `_inputs()` in
`app/lib/features/log/entry_form_screen.dart` now lists the end date's text
only while "Date range" is on (`_range ? _endText.text : null`), because Save
writes no end date when it is off. So:

- On a new entry, "Date range" on, another end date, then "Date range" off
  is no change.
- Turning "Date range" on is a change. The end date starts over at the
  start date (`_setRange`), so the same end date can't come back. Turning
  it off again is no change.
- On an edit saved as a range, turning the range off is a change, and so
  is turning it on again, since its end date starts over at the start date
  and no longer matches the saved one.
- I found no other hidden input. On a planned entry the activity, "What
  was done" and the unit aren't shown, but nothing can change them, so they
  always match the snapshot. On unplanned work a unit with no amount is
  still saved (QA S01-11), so it stays in the list.

*Tests*

- QA's file `app/test/features/log/entry_form_discard_round16_qa_test.dart`:
  - The D04-12 test is unskipped and passes.
  - The two "D04-12 (today)" tests are changed, with a dated comment: they
    now expect Creek Place's Home with Creek Place current. They still
    expect the files deleted once and nothing saved.
  - The observation 59 test ("as built") is changed, with a dated comment.
    It now expects no change once the range is off, and Back closing the
    form with no dialog.
- New, `app/test/features/log/entry_form_discard_d04_12_test.dart` (5):
  - Back, then a reminder, then "Keep editing", with and without a new
    photo: the form, its notes and photo, and the current property stay.
    Back then asks again, and "Discard" closes the form to Home Ranch.
  - The reminder first, then system back on its dialog: the tap is
    dropped. A second tap with "Discard" goes to B.
  - The reminder first, then a Back that reaches the form: one dialog,
    and "Discard" goes to B.
  - Two changed forms, Back on the top one, a reminder, "Discard" for the
    top one and "Keep editing" for the one under it: the tap is dropped,
    the top form closes with its photo's files deleted, and the one under
    it stays with its notes.
- `app/test/core/app/form_guards_test.dart`:
  - The test helper's guard now also logs `kept`.
  - The "Keep editing" test also expects `kept` for both forms asked
    (an expectation added, none removed).
  - New test: `kept` goes only to the forms asked, and never on "Discard".
- `app/test/core/widgets/discard_guard_test.dart`:
  - My round 15 test "Back and the registry asking at once …" is changed,
    with a dated comment. It expected Back itself to close the form after
    the shared "Discard". It now expects the form still there when the
    registry answers (Back didn't pop, so it can't undo the navigation),
    no longer registered, and gone once the caller's `go` runs.
  - New test: when a form under it drops the navigation, Back goes on and
    closes the form.
- `app/test/features/log/entry_form_discard_test.dart`: 2 new
  observation 59 tests (a new entry's range off, then on again; an edit
  saved as a range).
- With the `_back` change commented out, QA's D04-12 test, the two changed
  "D04-12" tests and the two-forms test fail.

*Checks:* `flutter analyze` reports no issues. The full `flutter test`
ran in four folder groups, because background runs stop after 30 minutes:
7,306 passed, 12 skipped, 0 failed (about 58 minutes, sharing the machine
with another developer's run). In the first run of the last group, my
round 15 guard test failed, as the D04-12 change intended. I changed that
test (above) and ran the whole group again; it passed. `build_runner`
leaves the tree unchanged. Only the changed files were formatted.

Nothing changed for observations 58, 60, 61 or 62. Observation 58 goes to
S04-25.

**QA (round 18, 2026-12-04, on `dd65339`)**

Done. D04-12 is fixed (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 18:
S04-19 retest (D04-12), S04-41 and S04-42"); all seven criteria pass. The
defect's steps now end on Creek Place's Home with Creek Place current,
nothing saved and the new photo's files deleted once: round 16's skipped
D04-12 test runs and passes, and the two "(today)" tests now expect the
same. The `kept` addition reads right: the waiting mark (`_replacing`)
is cleared on "Keep editing" (the button, system back on the dialog),
on "Discard" (`_discardToBeReplaced`), on disposal, and when a form under
it keeps its changes (`kept`); Back after "Keep editing" asks again; a
second reminder after "Keep editing" asks on its own and "Discard" goes to
B; a reminder for a property deleted since replaces the form with the
current property's Home and leaves nothing waiting; with two changed
forms, the lower one's Back afterwards asks and closes as usual. The
reverse order (a reminder first, then Back) is as the developer says.
Observation 59's fix holds for the developer's cases, and on an edit
saved as a range, picking the saved end date again after "Date range" off
and on is no change, so Back closes with no dialog and the row is
unchanged. Observations 58, 60, 61 and 62 are unchanged (58 goes to
S04-25). Observation 70 (trivial, by reading) is for the developer. QA
added 5 tests in
`app/test/features/log/entry_form_discard_round18_qa_test.dart`.

### S04-20 The last notification before reminders run out

Status: Done (QA round 2 of v0.4.0; the owner's phone check is optional)
Traces: O22 (the owner's answer to Q116), SCH-4, SCH-5, SCH-6, SCH-7, SCH-8, S03-2, S03-5; carried-over item 13; overview design 5.2; Q180

*Changed on 2026-12-04:* the owner answered Q183 (O40), so AC2 is
narrowed by S04-41: a plan counts only when a saved version is in effect
today or later, and the monthly notification doesn't count a chore
alone. This story stays `Done`; S04-41 changes the rule and the tests
that pin AC2's old reading.

As a landowner who hasn't opened the app for three months, I want a
notification before my reminders stop, so that I open the app and keep
getting them.

**Acceptance criteria**

1. Given a plan of notifications under the cap, then the last notification
   fires on `horizonEnd(now, 90)` at the reminder time
   (`ReminderSettings.time`). Given more than 399 other notifications,
   then the others are capped at 399, and it fires on the day of the last
   one kept, at the reminder time. In both cases the total is at most 400
   (`maxScheduledNotifications`). If that instant isn't after `now`, it
   fires on the next day at the reminder time, so it is never in the past.
   [unit]
2. Given the phone's reminder settings and what `ReminderSync.plan` loads,
   then it is planned only when a reminder could ever come. That is when
   any of these holds:
   - a window reminder kind is on and some property has a plan with
     practices;
   - the monthly notification is on and some property has a plan with
     practices, an enabled chore or a report due date;
   - report reminders are on and some property has a report due date;
   - chore reminders are on and some enabled chore exists.

   "Only the monthly plan notification" turns the other kinds off, as it
   does today. The rule holds when nothing falls inside the 90 days (Q180):
   with reminders on and the next window five months away, it is planned on
   the 90th day. With every kind off, or with no plan, chore or due date, it
   isn't planned, and one pending from an earlier run is canceled. The rule
   is a pure function. [unit]
3. Given it is planned, then:
   - its kind is a new `ReminderKind`, `scheduleEnds` (the name is
     permanent, D6), with one fixed key, so every run plans the same id;
   - a later run moves it and never adds a second;
   - it names no property, opens `/home`, and goes to the channel the
     window reminders use, so muting that channel mutes it;
   - its title is "Your reminders stop after today" and its text "Open
     Wildlife Plan Tracker to keep your reminders coming.".
   [unit]
4. Given the app opened from it (a tap), then the reminders are scheduled
   again for the next 90 days, as on any open, and the last notification
   moves to the new horizon's end. [widget, with the fake scheduler]
5. Given a later plan without the kind (as when background rescheduling
   arrives with sync), then `diffNotifications` cancels the pending one
   with no extra step. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/domain/reminders/planned_notification.dart`
  (the kind; `propertyId` is required today, so allow none, and check
  every reader of it, such as keys, payloads and the Reminders screen);
  `app/lib/core/domain/reminders/notification_requests.dart` (the cap: 399
  others and this one); a new pure file for the rule, for example
  `app/lib/core/domain/reminders/schedule_ends.dart`;
  `app/lib/core/data/reminder_sync.dart`.
- Dates are wall-clock values built from calendar fields (the library
  comment in `planned_notification.dart`), so a daylight-saving change
  can't shift the day.
- No network, no new package and no background work (O22). Workmanager
  comes with sync and then replaces this notification.

**Handoff (developer)**

Built on 2026-12-04, with S04-21 in one batch. AC1 to AC5 have tests; the
owner's phone check is below. No network, no new package, no background
work, no schema or stored format change.

*What changed*

- `app/lib/core/domain/reminders/planned_notification.dart`: a new
  `ReminderKind.scheduleEnds` (last in the enum; persisted by name).
  `PlannedNotification.propertyId` is now `String?`: null only for this
  kind. Its readers were checked: keys, payloads, ids and channels never
  read it, and no screen reads `PlannedNotification` (the Reminders screen
  reads settings only).
- `app/lib/core/domain/reminders/schedule_ends.dart` (new, pure):
  `scheduleEndsKey` (`scheduleEnds`, fixed; its id `scheduleEndsId` is
  310706070), the title, text and route (`/home`); `remindersCouldCome`
  (AC2's rule); `scheduleEndsAt` (the day at the reminder time, or the day
  after today at that time when that isn't after now); and
  `withScheduleEnds`, which adds the notification to `planReminders`'
  list when the rule holds, on `horizonEnd(now, 90)`, or on the day of the
  399th notification kept when the cap cuts the list.
- `app/lib/core/domain/reminders/notification_requests.dart`: the cap. With
  a `scheduleEnds` notification in the list, `notificationRequests` keeps
  it and caps the others at 399 (`limit - 1`); a new
  `keptNotifications` holds the old loop (earliest by time then key, ids
  deduplicated) and is shared with `withScheduleEnds`, so the day it picks
  is the day of the last one actually kept. `channelOf(scheduleEnds)` is
  `reminders`, the window reminders' channel. No channel or id was renamed.
- `app/lib/core/data/reminder_sync.dart`: `plan()` returns
  `withScheduleEnds(planReminders(...))`; `run()` is unchanged.

*Tests*

- New: `test/core/domain/reminders/schedule_ends_test.dart` (AC1, AC2 with
  Q180, AC3, AC5), `test/core/data/reminder_sync_schedule_ends_test.dart`
  (AC1 to AC3 through `ReminderSync`, including the pending one canceled
  when every kind is turned off or the only chore is disabled) and
  `test/core/app/schedule_ends_open_test.dart` (AC4: an open, 90 days
  pass, everything fires, the last notification's tap starts the app on
  Home, and the next 90 days and the moved last notification are held).
- Updated, because every run now plans one more notification (expectations
  added, none removed): `reminder_sync_test.dart`,
  `reminder_sync_qa_round8_test.dart`, `reminder_sync_zone_test.dart`,
  `reminder_sync_zone_qa_round10a_test.dart`,
  `restore_scheduled_at_round10b_qa_test.dart`,
  `wall_clock_dst_qa_round8_test.dart` (its helper returns the chores only)
  and `plan_reminders_test.dart` (`planReminders` makes every kind but
  `scheduleEnds`, which is added after it). Where a test said "nothing
  else is canceled" on a later day, it now says that only the last
  notification is, as AC3 moves it.

*Readings taken (owner away)*

- **A report due date** in AC2 is the one the report reminders use
  (`reportDueOf`): a property whose report is marked not required doesn't
  count, since no report reminder could come from it. If the owner wants
  any stored due date to count, it is one line in `remindersCouldCome`.
- **"A plan with practices"** is any saved version with at least one
  practice, whatever its years, the broadest reading.
- **The monthly notification with only an enabled chore** counts, as AC2
  says, although `monthlyPlanBody` today needs a plan or a due date to say
  anything. So that case plans the last notification with nothing else.
- **"The next day"** in AC1 is the day after today. It only matters when the
  chosen day is today, where both readings agree.
- **It moves every day the app opens**, because its day is today + 90: each
  open on a new day cancels and schedules this one id (other ids are left
  alone).
- **Capped case:** it fires on the 399th notification's day at the reminder
  time, which can be before or after that notification's own time. Others
  on that day that were cut stay cut until the app opens.

*What the owner checks on the phone* (optional; the alarm is 90 days away)

1. Open the app. In Reminders, turn everything off except "When a window
   opens", on a property whose next window opens more than 90 days from
   today (or any setup with few reminders: changing the date in step 2
   fires every reminder before it at once).
2. In Android Settings, System, Date and time, turn automatic date off and
   set the date to today + 90 days and the time to 7:58 AM (the default
   reminder time is 8:00 AM).
3. Within a few minutes (alarms are inexact): a notification "Your
   reminders stop after today", "Open Wildlife Plan Tracker to keep your
   reminders coming.". Under the app's notification settings it belongs to
   "Reminders"; with that channel off, it doesn't show.
4. Tap it: the app opens on Home. Turn automatic date back on and open the
   app again, which schedules from the real date.

**QA (round 2, 2026-12-04, on `20aaf97`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 2: S04-20, S04-21,
S04-28"). AC1 to AC5 pass; no defect. QA agrees with the six readings: the
report due date through `reportDueOf`, "a plan with practices" as any
saved version, the monthly notification with only an enabled chore, "the
next day" as the day after today, the move on each open on a new day, and
the capped day. The two changed assertions are fair: on a later day the
only id canceled is the last notification's, and the round 8 cap test
still proves the earliest others are kept; QA's own tests check both more
strictly (exactly the earliest 399 others, the last notification at the
reminder time on the 399th's day, nothing else touched on the next day).
Existing ids, keys, kind names and channels are unchanged (D6). Two
readings work as written but may surprise the owner (observations 6 and
7: the last notification with no reminder ever coming, for a plan that
ended years ago or for the monthly notification with only a chore). QA
added 16 tests in
`app/test/core/domain/reminders/schedule_ends_round2_qa_test.dart` and
`app/test/core/data/reminder_sync_schedule_ends_round2_qa_test.dart`.

### S04-21 What a restored phone forgets

Status: Done (QA round 2 of v0.4.0)
Traces: O4, D4, S03-22 (the device id renewed when a database arrives from another phone), S03-5 (the notification prompt), S03-19 (the entry form's location prompt); carried-over item 24 (observation 274); overview design 5.3

Plumbing story. A database restored by Android's own backup on a new phone
forgets the old phone's "already asked" records, as the app's own restore
already does.

**Acceptance criteria**

1. Given `DeviceIdentity.renew`, then it clears every key in
   `SettingKeys.clearedByRestore` (`reminders.permissionAsked`,
   `location.askedForEntries`, `location.permissionAsked`) before it
   stores the new id. `core/app/backup.dart`'s own loop over those keys is
   gone, and the app's own restore still clears them: its tests pass. [unit]
2. Given a database that arrived by Android's backup (the device id file
   missing, or holding another id), when the app starts and `ensure` runs,
   then the three keys are gone. The next Home with an active plan asks
   for notification permission again, and the entry form asks for
   location again, by the next start at the latest. [unit, widget]
3. Given a crash between clearing the keys and storing the id, then the
   next start clears them and renews again. Clearing twice is harmless. A
   first start on a fresh install clears nothing. [unit]
4. Given local settings outside `clearedByRestore` (for example
   `lastPropertyId` and the map filters), then a renewal keeps them. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/data/device_identity.dart` (`renew`, about line
  42; `ensure`, about line 29), `app/lib/core/app/backup.dart` (about line
  65), and their tests.
- The notification prompt may come one start late if Home asks before
  `ensure` finishes, which is why AC2 says "by the next start" (overview
  design 5.3).
- This changes no stored format and no backup content.

**Handoff (developer)**

Built on 2026-12-04, with S04-20. AC1 to AC4 have tests. No stored format,
backup content or schema change.

*What changed*

- `app/lib/core/data/device_identity.dart`: `renew` removes every key in
  `SettingKeys.clearedByRestore` (`reminders.permissionAsked`,
  `reminders.scheduledAt`, `location.askedForEntries`,
  `location.permissionAsked`), then stores the new id in `local_settings`,
  then in the file. `ensure` calls `renew` whenever the two copies differ or
  one is missing, so a database from Android's backup loses them at start.
- `app/lib/core/app/backup.dart`: the restore's own loop is gone;
  `afterRestore` only renews and invalidates `deviceIdProvider`.
- `app/lib/core/data/repositories/local_settings_repository.dart`: the
  comment on `clearedByRestore` says `renew` clears it.

*Tests*

- New: `test/core/data/device_identity_restored_test.dart` (AC1: the keys
  and their order before the id; `backup.dart` no longer loops. AC2: the
  file missing, or holding another id; and a matching pair keeps
  everything. AC3: a crash when the id is stored, then the next start
  clears and renews; clearing twice writes no new rows; a fresh install's
  first start writes no row for any of the keys. AC4: `lastPropertyId`, a
  map filter, reminder settings, `changes.seq` and the actor id are kept)
  and `test/core/app/restored_phone_test.dart` (AC2 widget: through
  `AppStartUp`, the records go; by the second start Home has asked for
  notification permission, and a new entry's form shows the location
  prompt once). Both fail with the clearing taken out of `renew`.
- The app's own restore tests run unchanged (for example
  `entry_location_round14c_qa_test.dart` goes through
  `backupServiceProvider`). One comment in
  `logged_position_round13b_qa_test.dart` that pointed at `backup.dart`'s
  loop now points at `DeviceIdentity.renew`.

*Readings taken (owner away)*

- AC1 names three keys; the list has a fourth, `reminders.scheduledAt`
  (D03-100's instants). `renew` clears the whole list, as AC1 says ("every
  key"). On a phone the backup came to, its alarms aren't there anyway, so
  the first reminder run schedules everything afresh.
- The clearing runs on every renewal, including a fresh install's first
  start, where there is nothing to clear (no row is written).
- Home may ask before `ensure` clears the record on the first start; then
  it asks again on the next start, as the notes allow. Android shows no
  dialog for a permission already granted.

**QA (round 2, 2026-12-04, on `20aaf97`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 2: S04-20, S04-21,
S04-28"). AC1 to AC4 pass; no defect. QA agrees with the three readings:
`renew` clears the whole `clearedByRestore` list, `reminders.scheduledAt`
included (AC1 says "every key", and the restored phone holds none of the
old alarms); Home's prompt "by the next start"; and the order (clear, then
the setting, then the file) is safe. QA's tests crash it part way through
the clearing and between the setting and the file: each time the next
start clears and renews. The first start's reminder run beside `ensure`
costs at most one extra scheduling of each reminder at the next start,
with nothing canceled. QA added 4 tests in
`app/test/core/data/device_identity_round2_qa_test.dart`.

### S04-22 "Discard changes?" on the other forms

Status: Done
Traces: D31 (accepted, O36); carried-over item 3 (observation 186); PLN-1 (the property form and owner cards), MAP-4 (the feature form), SCH-6 (the chore editor), IMP-2 and IMP-4 (the practice editor); NFR-15; overview design 5.1

As a landowner, I want every form to ask before it drops my changes, so
that Back never loses what I typed.

**Acceptance criteria**

1. Given the property form, Add or Edit, then it uses S04-19's guard. Its
   snapshot covers every field: the owner cards (added, removed or
   edited), accounts, additional counties, the physical address and the
   address's point. A picked address suggestion that changed the fields is
   a change. Add property opened and closed with only its prefilled values
   ("TX") shows no dialog. [widget]
2. Given the feature form, new or editing a feature, then it uses the
   guard, and its snapshot covers every input: name, type, activity,
   practice and notes. [widget]
3. Given the chore editor, new or editing a chore, then it uses the guard,
   and its snapshot covers every input: name, "Repeats", days, time,
   practice and whether it is on. [widget]
4. Given the practice editor in the import wizard, then it uses the guard
   for its own fields. The wizard's own prompts ("Discard this plan
   import?", "Discard your plan changes?", "Discard this edit?") are
   unchanged. [widget]
5. Given each of the four forms, then:
   - typing and deleting the same text shows no dialog;
   - with a change, the app bar's back and system back both ask;
   - "Keep editing" keeps every value;
   - "Discard" closes the form, and the database is unchanged.
   [widget]
6. Given the property form with a change, when a notification's Home route
   is tapped, then it asks first, as S04-19 AC5 says. One test for this
   story's forms is enough, since they register through the same guard.
   [widget]
7. Given any of the four forms, when Save fails, then the form stays open
   with its values and still asks on Back. Save itself never asks.
   [widget]

**Notes for the developer**

- **Files:** `app/lib/features/properties/property_form_screen.dart`,
  `owner_cards.dart`, `app/lib/features/map/feature_form_screen.dart`,
  `app/lib/features/schedule/chore_editor.dart`,
  `app/lib/features/import/practice_editor_screen.dart`, and their tests.
- Add no text to `property_texts.dart`. S04-16 moves texts out of it in
  the same step.
- An owner card's fields and the address suggester's state change while
  the user types. The snapshot reads only the raw inputs, not the
  suggestions shown.
- "Edit shape" is S04-33's, with its own title.
- (Added on 2026-12-04.) The owner card's box "Mailing address is the
  property's address" comes later (S04-44), and S04-44 adds it to this
  form's snapshot. AC1 covers the inputs the form has when this story is
  built.

**Handoff (developer)**

Built on 2026-12-04 on `8449b5f`. AC1 to AC7 have tests; none is
`[manual]`. No new package, text, dialog, schema or stored format change;
nothing is kept as a draft (D31). I didn't touch `map_screen.dart`,
`overview_map.dart`, the map surface or `property_texts.dart`.

*What changed*

Each form's `Scaffold` is wrapped in S04-19's `DiscardGuard(inputs:,
listenable:, leaving: _closing)`, with one `_inputs()` per form listing
what Save writes, texts as typed. `_closing` is set (with `setState`) once
Save has written, so the saved form isn't registered while it closes.

- `app/lib/features/properties/property_form_screen.dart` (AC1):
  `_inputs()` lists the name, the location (county, district, ecoregion),
  additional counties (in order, as saved), "Report required", the due
  month and day, both acres, the four address texts, the address's point
  as Save would write it (`_addressPoint`, now shared with `_save`), the
  location and legal descriptions, the high fence and its note, the
  accounts as `(id, number, county)` and the owner cards. It listens to
  every text controller, each account's number, each owner card's fields
  and the physical address's suggester (a pick sets the point after the
  texts). Two additions:
  - *The ecoregion match.* The form matches a stored ecoregion text to the
    list when the list loads (S02-6 AC9), which can be after the snapshot.
    The location as matched while still unchanged counts as the location
    opened (`_openedLocation`, `_matchedOpened`), so a Sprint 1 property
    opens with no change. The form still opens while the list loads (QA's
    D02-4 test pins that).
  - *"Discard" stops the address lookups* (`discard: _stopLookups`), as
    Save does. Before, Back closed the form at once; now the dialog and
    the page's closing can outlast the 1 s pause, and S04-3 AC6's test
    ("leaving the form during the pause asks nothing") saw a lookup go out
    after "Discard". With this, nothing is asked once "Discard" is chosen,
    from Back or from a notification.
- `app/lib/features/properties/owner_cards.dart`: `OwnerDraft.texts` (its
  six controllers; `dispose` uses it) and `OwnerDraft.inputs()`: the
  card's id and its six fields as typed, or null for a card Save drops.
- `app/lib/features/map/feature_form_screen.dart` (AC2): type, name,
  activity, practice (only with an activity, as Save writes none without
  one) and notes.
- `app/lib/features/schedule/chore_editor.dart` (AC3): "For", the name
  (only under "Something else"), "Repeats", the days (only while weekly),
  the day of the month (only while monthly) and the time. "Delete chore"
  sets `_closing` too, so it leaves with no second question.
- `app/lib/features/import/practice_editor_screen.dart` (AC4): description,
  target, unit, location, both window months, frequency, "Times a year"
  (only with "Set number of times"), "Every plan year" and the years (only
  with it off). "Delete practice" sets `_closing` too. The wizard's
  screens and prompts are untouched.
- **Beyond the story, from QA observation 70:**
  `app/lib/core/app/form_guards.dart`'s `mayReplaceStack()` now has a
  `try`/`catch` around the asking loop. When a question throws, every form
  asked so far (the one that threw too) is told `kept`, so a Back waiting
  on the shared question goes on, and the error is rethrown (the
  notification's navigation is dropped, as for "Keep editing").

*How S04-44 extends the property form's snapshot*

Add the box's value to `OwnerDraft.inputs()` in `owner_cards.dart` (one
more entry in its list). Nothing else in the snapshot changes. If the box
isn't a text controller, the property form must rebuild when it changes
(the cards' `onChanged` already calls `setState`). If, with the box on,
Save writes the property's address instead of the card's fields, list
what Save writes there, as observation 59 asks: for example the box and
`null` for the hidden fields while it is on. A card with only the box
ticked: decide whether `toFields()` drops it, since `inputs()` follows it.

*Tests* (all new tests are named `S04-22 ACn: …`)

- New `app/test/features/properties/property_form_discard_test.dart`
  (43): AC1 (Add with only "TX" and a filled Edit open unchanged, both
  ways back; a Sprint 1 ecoregion text matched before and after the form
  opened; 18 inputs on Add and 9 on Edit each a change, with "Discard"
  leaving every table as it was; a picked suggestion; a pick with the same
  texts and another point), AC5, AC6 (a Home notification over the changed
  form: "Keep editing", then "Discard" to Creek Place) and AC7 (a refused
  write, Save on Edit and Add never asking).
- New `app/test/features/map/feature_form_discard_test.dart` (15),
  `app/test/features/schedule/chore_editor_discard_test.dart` (22) and
  `app/test/features/import/practice_editor_discard_test.dart` (25): AC2
  to AC5 and AC7 for each form, new and edit, both ways back. The practice
  editor's tests run in the import and the edit wizard and check that
  "Discard this plan import?", "Discard this edit?" and "Discard your plan
  changes?" still show as before.
- New `app/test/support/form_discard_helpers.dart`: both backs,
  `formGuardsOf`, `databaseRows` (every row of every table, to show
  "Discard" wrote nothing), `refuseWrites` (a SQLite trigger that fails
  inserts and updates of one table), `keepEditing`, `tapCatchingErrors`.
- Observation 70: a unit test in `app/test/core/app/form_guards_test.dart`
  (a lower question throwing, async and sync) and a widget test in
  `app/test/core/widgets/discard_guard_test.dart` (Back shares the dialog,
  the form under it throws, and Back still closes the form). Both fail with
  the `catch` taken out.
- With the ecoregion addition taken out, the "matched after the form
  opened" test fails; without `_stopLookups`, S04-3 AC6's test does.

*Tests updated* (the new prompt, as AC1 to AC3 and AC5 intend; each with
a dated comment, nothing removed): six tests changed a form and pressed
Back to leave it; each now discards through the dialog
(`discardChanges` or `pageBackDiscarding`, which also check it shows):
`s03_1_qa_round9b_test.dart` (QA S03-1 AC6), `location_pickers_test.dart`
(S02-6 AC11, both themes), `address_suggestions_test.dart` and
`address_suggestions_qa_test.dart` (S04-3 AC6), `chores_screen_test.dart`
(S03-4 AC11, both themes) and `add_point_test.dart` (S03-9 AC6, "closing
the form without saving adds nothing", after choosing a type).
`s03_1_qa_round9b_test.dart` was also reformatted by `dart format` (two
hunks, whitespace only).

*Readings taken*

- **AC1, owner cards and accounts "added":** a card or account row added
  and left blank (the card's prefilled "TX" alone) isn't a change, because
  Save drops it (S03-29 AC10) and nothing is lost, as observation 59 asks.
  Once anything is typed in it, it is a change; cleared again, it isn't.
- **AC1, "the address's point":** the snapshot holds the point Save would
  write (`addressPointOnSave`), not the suggester's state. So a picked
  suggestion is a change when it changes the fields or the point; typing
  the fields back to the opened values is no change.
- **AC3, "whether it is on":** the editor has no on/off input; the switch
  is on "Repeating chores" and saves at once, and the editor's Save keeps
  the stored value. Nothing on the editor can change it, so it isn't in
  `_inputs()`. A test checks an "off" chore opens unchanged and stays off
  after "Discard".
- **Hidden inputs** (observation 59): the chore's name outside "Something
  else", days while monthly and the day while weekly; the practice
  editor's "Times a year" with another frequency and years with "Every
  plan year" on; the feature's practice with no activity. None counts, as
  Save doesn't write it.
- **"Delete" with changes** (chore and practice editors): no "Discard
  changes?" after "Delete this chore?" or "Delete this practice?". The
  user chose to delete.
- **AC7, Save failing:** the feature form shows "The feature couldn't be
  saved." as before. The property form, the chore editor and the practice
  editor don't catch a failed write (as before; QA's observation 164 test
  pins it for the property form): the form stays open with its values and
  no message, the error reaches the zone, and Back asks. Adding a message
  needs text, which this story doesn't add.

*Checks*

`flutter analyze`: no issues. Full `flutter test` in three folder groups
(two at once, then the third): 7,495 passed, 12 skipped, 0 failed (about
53 minutes of test time, 32 minutes on the clock). 107 tests are new. In
the first run of the map group, `add_point_test.dart`'s S03-9 AC6 test
failed on the new prompt; I changed it (above) and ran the file and then
the whole map folder again: they pass.
`build_runner` leaves the tree unchanged. Only the changed files were
formatted (the five `lib` files changed and the new and changed tests).

*What QA might look at*

- The property form's ecoregion addition and `_stopLookups` above.
- The feature form opened from the map (a drawn shape, then Back): only
  `feature_form_screen.dart` changed, and the tests open it by its routes,
  so S04-15's map changes don't touch them.
- `Listenable.merge` is built in each build of the property form (its
  rows change), so the guard swaps its listener on each rebuild. Cheap,
  and removing a listener from a disposed controller is allowed.

**QA (round 20, 2026-12-04, on `b500b49`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 20: S04-22"); AC1 to
AC7 pass, no defect. Each form's `_inputs()` lists exactly what its Save
writes, and each snapshot is taken after the form's values load (the
property form, the feature form, the chore editor and the practice
editor are built only once their rows have loaded; the ecoregion match,
the one value the property form sets by itself afterwards, counts as
opened, also for a stored text that matches nothing). The developer's
readings (blank cards and rows, the address's point, "whether it is on",
the hidden inputs, Delete with changes) meet the story. The six changed
tests still check what they did, plus the dialog. Observation 70's
`try` is right and its rethrow sensible. QA's tests add: a stored
ecoregion that matches nothing, slow lists, Sprint 1 rows the form fills
in, values put back (the address and its point, owner order, a blank
card's State), a suggestion with the same point, "Discard" from a
notification and from an owner card stopping the lookups, "Keep editing"
leaving them on, and a Home notification over the feature form, the
chore editor and the practice editor. S04-43's scan and guard pass.
Observations 76 (Back while Save waits on these four forms, which pass
no `busy`: "Discard" can't stop a save already writing, and a save that
ends while the dialog shows closes the dialog instead of the form; the
feature form's then trips an assertion), 77 (a `discard` that throws is
outside observation 70's `try` and leaves the form unable to go Back;
no discard can throw today) and 78 (a failed write on the property form,
chore editor and practice editor shows no message; S04-34 doesn't cover
them as written) are minor or trivial, for the analyst and the
developer.

### S04-23 The tile store tells its failures apart, and refuses tiles that aren't images

Status: Done (QA round 5 of v0.4.0)
Traces: MAP-10, MAP-11, D20, S03-8, S03-28; carried-over item 12 (observation 146), groundwork for item 19; overview design 5.4

Plumbing story. It is built in one batch with S04-24, and first in that
batch.

**Acceptance criteria**

1. Given `fetchAndStore`, then it returns a sealed result instead of
   `int?`:
   - stored, with the size;
   - none there (a 404, or no tile at that place);
   - request failed (no connection, a timeout, another status, or a body
     that isn't an image);
   - write failed (the file couldn't be written).

   `TileStoreDownloader` counts saved tiles as before. [unit]
2. Given a 200 answer whose body doesn't start with JPEG's `FF D8 FF` or
   PNG's `89 50 4E 47`, whatever its `content-type`, then nothing is
   stored, the result is "request failed", and the next view fetches it
   again. [unit]
3. Given a tile stored before this version whose first bytes are neither
   JPEG's nor PNG's, when it is read, then it is deleted and fetched again
   as if it were missing. [unit]
4. Given the map's view, then it shows each result as before: a stored
   tile shows, and every other result is blank. D03-180's test (a write
   failure isn't reported as saved) passes. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/map/tile_store.dart` (`fetchAndStore`, about
  line 170; `_download`, about line 197),
  `app/lib/core/map/imagery_downloader.dart` (its one caller), and their
  tests.
- Check the first bytes in `_download`, the function the map's view and
  the saver share, so both get the check.

**Handoff (developer)**

Built on 2026-12-04 on `d167bfb`, while the owner is away, in one batch
with S04-24 (built first). Nothing here follows D28 to D31. No schema,
stored data, package or tile source change. I didn't touch `features/map/`.

*What changed*

- `app/lib/core/domain/map/tile_math.dart`: `isTileImage(bytes)`, pure
  Dart: true when the bytes start with JPEG's `FF D8 FF` or PNG's
  `89 50 4E 47` (AC2, AC3). Also S04-24's `maxFailedInARow`.
- `app/lib/core/map/tile_store.dart`:
  - AC1: the sealed `TileSaveResult`, with `TileStored(size)`,
    `TileNoneThere()`, `TileRequestFailed()` and `TileWriteFailed()`
    (each with `==`). `fetchAndStore` returns it instead of `int?`.
  - AC2: `_download`, which the map's view and the saver share, refuses a
    200 answer whose body isn't an image. It is a failed request, and
    nothing is written.
  - AC3: `_readStored` (the map's view) and `read()` (the report's reader)
    delete a stored file that isn't an image. The view then fetches the
    tile as if it were missing, and `read()` gives null.
- `app/lib/core/map/imagery_downloader.dart`: the loop switches on the
  result. Stored and none there count as fetched, with the bytes, as
  before (AC1). S04-24 adds the stop.

*Tests*

- New `app/test/core/domain/map/tile_image_test.dart`, 3 unit tests:
  JPEG and PNG starts, then pages, GIF, WebP, empty, cut-short and
  off-by-one bytes.
- New `app/test/core/map/tile_store_results_test.dart`, 42 unit tests:
  - AC1: each result (a JPEG, a PNG, 404, no connection, a timeout,
    6 other statuses, a page, a write failure). The four results are told
    apart. The downloader counts as before.
  - AC2: 5 bodies that aren't images × 3 image content types. Each is
    nothing stored, request failed, blank in the view, asked again on
    each view, and stored once the server sends a tile. A stale tile
    refreshed with a page keeps the stored tile.
  - AC3: 5 legacy bodies are deleted and fetched again. Offline, the
    tile is deleted and blank. `read()` deletes it with no request. A
    stored JPEG and PNG read as before. A save after the view deleted it
    fetches the tile.
  - AC4: stored shows; none there, a failed request and a page are
    blank. The D03-180 case: a write failure isn't `TileStored`, and the
    view still shows that tile this once.
- Updated, each with a dated note (2026-12-04, S04-23 AC1):
  `tile_store_test.dart`, `tile_store_round14b_qa_test.dart`,
  `imagery_round13a_qa_test.dart` and `imagery_downloader_test.dart`.
  `isNull` became `const TileWriteFailed()`, and a size became
  `TileStored(size)`. The round-14b check `isNotNull` (always true now)
  became the exact `TileStored` size. D03-180's tests otherwise pass
  unchanged (AC4).
- With the first-bytes check and the delete-on-read put back to the old
  code, the new tests fail. A changed API fails at compile time.

*Readings I took*

- **AC2, "whatever its content-type":** the old check stays. An answer
  must be labeled `image/…` *and* start with JPEG's or PNG's bytes. So a
  real JPEG served with no content type is still refused, as QA round
  13a's test asserts. To accept it, drop the content type condition in
  `_download`.
- **AC2, PNG:** checked on the 4 bytes the criterion gives, not PNG's
  full 8-byte signature.
- **AC3, "when it is read":** the map's view and `read()` delete such a
  file. `holds()` (the save's "already stored?") still only checks that
  the file exists and isn't empty. It doesn't read every tile, and
  doesn't change the access time the size cap uses. So a save skips a
  legacy non-image until the map reads it; after that, the next save
  fetches it. Empty files are unchanged (not held, and replaced when
  written).
- **AC4, "every other result is blank":** I took "as before" to govern.
  A tile whose write failed still shows this once, as D03-180 decided and
  its tests assert. None there and a failed request are blank.
- A tile with no valid file name (a layer id the parser would refuse)
  makes no request and is "request failed".

*For QA*

- `tile_store_test.dart` and `tile_store_round14b_qa_test.dart` were
  also reformatted by `dart format`. Outside the edits above, that is
  whitespace only.

**QA (round 5, 2026-12-04, on `7573d58`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 5: S04-32, S04-23,
S04-24"). AC1 to AC4 pass; no defect. QA agrees with the readings: the
content-type check stays (AC2 says what is refused, not that every image
start is taken; a JPEG with no content type is still refused), PNG on its
4 bytes, only the view and `read()` delete a bad stored file, and a tile
whose write failed still shows once (D03-180). QA's probes: an empty body
and an HTML error page served as image/jpeg are failed requests; a PNG
served or kept where a JPEG tile goes is stored, shown and kept; a JPEG
cut short after its first bytes is stored (the check reads only the first
bytes, as AC2 asks). Observations 22 and 24: the view's delete of a
legacy non-image can race a save writing the same tile (rare; the tile is
fetched again later), and a save counts a legacy non-image as stored
until the map reads it. QA added 12 tests in
`app/test/core/map/tile_store_round5_qa_test.dart`.

### S04-24 Saving imagery stops when it can't go on

Status: Done (QA round 5 of v0.4.0; AC6 needs a phone)
Traces: MAP-11, O14, O23, S03-28 AC3 and AC4; carried-over item 19 (Q150, observation 255); overview design 5.4

*Changed on 2026-12-04:* the owner answered Q184 (O41), so S04-42 adds
a time limit beside AC2's count: a save also stops when 60 seconds pass
with no answer. This story stays `Done`.

As a landowner saving a property's imagery before a trip, I want the save
to stop and tell me why when the phone is full or the connection is gone,
so that I'm not left waiting on a save that can't finish.

**Acceptance criteria**

1. Given a save, when a tile can't be written (S04-23's "write failed"),
   then the save starts no further request. When the open requests end,
   the section reads "Saving stopped: imagery couldn't be stored on this
   phone. Free some space and try again." [unit, widget]
2. Given a save, after 20 failed requests in a row (`maxFailedInARow`, a
   named constant), counted in the order requests finish, then it stops in
   the same way and reads "Saving stopped: the connection was lost. Try
   again later." Any answer, a stored tile or a 404, resets the count. A
   test with 19 failures, a 404 and 19 more doesn't stop. [unit, widget]
3. Given a save, when the user taps "Stop", then the section reads
   "Stopping…" with "Stop" disabled until the open requests end. It then
   reads as after a stop today. [widget]
4. Given a stopped save (for any reason), then what was stored stays, and
   saving again fetches only what is missing (S03-28 AC3, unchanged).
   [unit]
5. Given `ImagerySaveResult`, then it carries one stop reason (the user,
   storage or the connection) instead of more booleans. [unit]
6. Given the owner's or QA's phone saving a property's imagery, when
   airplane mode is turned on, then the save stops with the connection
   message within about a minute, and the section can save again once
   signal returns. [manual, Needs device]

**Notes for the developer**

- **Files:** `app/lib/core/map/imagery_downloader.dart` (`ImagerySaveResult`,
  `StopSignal`, the loop), `app/lib/core/map/imagery_saver.dart`,
  `app/lib/core/map/saved_imagery_section.dart`, and their tests.
- Requests run 2 at a time with the store's 20 s timeout. A hanging
  connection takes at most 20 s per request, and an offline phone fails
  fast.
- Nothing stored changes, and the 5,000-tile limit and the zooms are
  unchanged (O23).

**Handoff (developer)**

Built on 2026-12-04, in one batch after S04-23. No schema, stored data or
package change. The 5,000-tile limit, the zooms and the 2 requests at once
are unchanged (O23).

*What changed*

- `app/lib/core/domain/map/tile_math.dart`: `maxFailedInARow = 20`,
  beside the save's other limits.
- `app/lib/core/domain/map/saved_imagery.dart`: the texts
  `stoppingImageryLabel` ("Stopping…"), `imageryStoppedStorageMessage`
  and `imageryStoppedConnectionMessage`, as in "Texts and labels".
- `app/lib/core/map/imagery_downloader.dart`:
  - AC5: `enum ImagerySaveStop { user, storage, connection }`.
    `ImagerySaveResult.stopReason` (null when the save went through the
    whole plan) replaces the `stopped` field. `stopped` is now a getter
    derived from it, not a stored boolean.
  - AC1: a `TileWriteFailed` ends the save with the storage reason.
  - AC2: `TileRequestFailed` adds to a count kept in the order results
    arrive. Stored and none there reset it. At `maxFailedInARow`, the
    save ends with the connection reason.
  - Either way, workers start no further request, and the save returns
    when the open ones end.
- `app/lib/core/map/imagery_saver.dart`: `ImagerySaving.stopping`.
  `stop()` sets it at once, and progress keeps it until the save ends
  (AC3). The fallback for a downloader that throws gives the user reason
  or none.
- `app/lib/core/map/saved_imagery_section.dart`:
  - AC3: while stopping, the line reads "Stopping…" and "Stop" is
    disabled.
  - AC1, AC2: a save stopped by storage or the connection puts its
    message on a line under "Save imagery for offline use". There is no
    snackbar. The line stays until a save starts again or the screen
    closes.
  - A user's stop shows nothing, as before.

*Tests*

- New `app/test/core/map/imagery_stop_test.dart`, 15 unit tests. They
  use the real store and downloader with a server that holds each request
  until the test answers it, so the order requests finish is fixed:
  - AC1: no request after the first failed write, then the storage
    reason. Stored tiles before it are kept and counted.
  - AC2:
    - 20 failures in a row: no further request, then the connection
      reason, and the open tile is still stored.
    - 19 failures, a 404 and 19 more: no stop. The same with a stored
      tile in place of the 404.
    - Counting in the order requests finish: the oldest request
      answered after 20 newer failures doesn't reset the count. Answered
      after 19, it does.
    - With every request failing at once, it stops after 20 or 21.
  - AC4: for each reason, the 3 stored tiles stay, and saving again asks
    only for the 27 missing.
  - AC5: the three reasons; none for a whole save; the user's reason for
    "Stop", kept when a write fails after it.
  - AC3: the saver's `stopping` flag.
- New `app/test/core/domain/map/tile_image_test.dart`: `maxFailedInARow`
  is 20.
- New `app/test/features/properties/save_imagery_stop_test.dart`, 11
  widget tests with S03-28's fakes:
  - AC1, AC2: each message after the open requests end. There is no
    snackbar, and the section can save again. The message goes when a
    save starts.
  - AC1: the message shows when Property details opens after the save
    stopped. Another property's section doesn't show it.
  - AC3: "Stopping…" with "Stop" disabled, through a progress report;
    then as after a stop before. "Stopping…" is still shown after
    leaving and reopening the screen.
  - Tap-target and contrast guidelines, both themes, stopping and
    stopped. The message fits at 320 dp with 2.0x text.
- `app/test/features/properties/save_imagery_test.dart`: the fake's
  `finish` takes an optional `reason` and builds `stopReason` (dated
  note).
- Updated, each with a dated note (2026-12-04, S04-24 AC1). These
  asserted that a full-disk save went on through every tile, which AC1
  replaces:
  - `imagery_downloader_test.dart`: the zoom-16 blocker and the saver
    on a full disk.
  - `imagery_round13a_qa_test.dart`: the zoom-16 blocker.
  - `tile_store_round14b_qa_test.dart`: the disk filling after 5 tiles,
    saving again, each write step failing for zoom 16, the saver, and
    holds and the cap.
  - `save_imagery_round14b_qa_test.dart`: the widget test now ends on
    the storage message, with no request after the failure. Its gate
    moved from the 14th request to the 12th, so the size line is still
    checked part-way.
- Where the real store and downloader run with 2 workers, it depends on
  timing whether the other worker's request is still open when the first
  write fails. Those updated tests accept 1 or 2 failed tiles
  (`inInclusiveRange(1, 2)`). Their other counts follow from that number.
  The new held-server tests pin exact counts.
- With the two stop calls and the section's "Stopping…" and message put
  back to the old behavior, 44 of the new tests fail.

*Readings I took*

- **Which reason wins:** if "Stop" was tapped before a failed write or the
  20th failure, the reason is the user's, because it was asked first.
  After it, the storage or connection reason stands.
- **"Stopping…" only after the user's "Stop"**, as "Texts and labels"
  says. After an automatic stop, the line keeps "Saving imagery: n of m"
  while the other open request ends (at most 20 s), then shows the
  message.
- **Where the message shows:** on a line in the section ("the section
  reads"), not as a snackbar. It stays until a save starts or Property
  details closes. A save that stops while the screen is closed shows it
  when the screen opens, once, as S03-28 AC5's message does.
- **The last tile:** if the write that fails, or the 20th failure, is the
  plan's last tile, the reason is still given. The section says why
  rather than "Imagery saved, except N tiles…".
- A failed write is counted as failed. It neither adds to nor resets the
  count of failures in a row, since it ends the save anyway.
- A user's stop gives the user reason only when tiles were left
  (`done < total`), as before.
- `maxFailedInARow` lives in `tile_math.dart` with the other save limits,
  not in `imagery_downloader.dart`.

*Phone steps for AC6 [manual, Needs device]*

1. On Wi-Fi, open a property with a drawn boundary large enough for a
   few hundred tiles (or first clear saved imagery in Property details).
2. In Property details, "Saved imagery", tap "Save imagery for offline
   use", then "Save". Wait until the line reads "Saving imagery: 30 of …"
   or more.
3. Turn on airplane mode. Start a timer.
4. Expect, within about a minute: the line goes, and the section reads
   "Saving stopped: the connection was lost. Try again later." There is
   no snackbar, and "Save imagery for offline use" is enabled. Record the
   time.
5. Turn airplane mode off. When the signal is back, tap "Save imagery
   for offline use" and "Save". Expect the message to go and the count to
   start at the tiles already saved. It ends with "Imagery saved for
   offline use".
6. Optional: on a phone with little free space, a save should end with
   "Saving stopped: imagery couldn't be stored on this phone. Free some
   space and try again."

*For QA*

- With airplane mode, requests fail at once, so the stop is quick. On
  Wi-Fi with no internet behind it (requests hang), each request takes
  the 20 s timeout, 2 at a time. 20 failures then take about 200 s, more
  than "about a minute". AC6 names airplane mode, so it is met, but the
  owner may want a shorter timeout for saves or a lower limit.

**QA (round 5, 2026-12-04, on `7573d58`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 5: S04-32, S04-23,
S04-24"). AC1 to AC5 pass; no defect. AC6 needs a phone (the
developer's six steps). QA agrees with the readings: "Stop" asked first
keeps the user's reason, "Stopping…" only after the user's "Stop", the
message as a line in the section, the reason given on the last tile, and
a failed write neither adding to nor resetting the count (it can't change
an outcome). The updated tests that accept 1 or 2 failed tiles aren't
loosened beyond what the 2 workers' timing forces: each still pins the
requests, the tiles fetched, the bytes, the reason and the size from that
number, and the held-server tests pin exact counts. QA's probes: which
reason wins when a failed write and the 20th failure meet (the order they
finish), a plan of exactly 20 and 19 failures, 404s only, a captive
portal and 503s (both stop with "the connection was lost"), and a widget
test with the real store: the connection drops after 5 tiles, the
section reads the connection message, and saving again asks for only
the 57 missing tiles. Observations for the owner: 30 (on Wi-Fi with no
internet the stop takes about 200 s, not "about a minute"; AC6 names
airplane mode, so not a defect), 34 (the save button is disabled for a
frame or two after any save ends, older than this story) and 36. QA
added 13 tests in `app/test/core/map/imagery_stop_round5_qa_test.dart`
and `app/test/features/properties/save_imagery_round5_qa_test.dart`.

### S04-25 The entry form while Save waits

Status: Done (QA round 22 of v0.4.0)
Traces: LOG-1, LOG-14, S03-15 AC7, S03-16 AC2, S03-19 AC2, D03-170, D31 (accepted, O36); carried-over item 23 (observations 272 and 235); S04-19 AC4 (widened) and v0.4.0 observation 58 (AC6, added on 2026-12-04)

As a landowner saving an entry with a camera photo, I want the form to show
that it is saving and not take changes I can't save, so that what I see is
what gets saved.

**Acceptance criteria**

1. Given Save tapped while a camera photo is prepared (up to 30 s) or the
   position is found (up to 5 s), then until the save ends, the form's
   fields, chips, pickers and buttons can't be changed, and Save shows
   that it is working. [widget]
2. Given Save waiting, when the user presses Back (the app bar's or
   system back), then a message shows: "Saving… The form closes when the
   entry is saved." The form doesn't close, and "Discard changes?" doesn't
   show. [widget]
3. Given Save waiting, when a notification's Home route is tapped, then the
   same message shows and the tap is dropped. The form isn't left, and the
   chore still shows on Home afterwards. [widget]
4. Given the save ending, then:
   - if it saved, the form closes as today;
   - if it failed, the fields can be changed again with their values, the
     form shows "The entry couldn't be saved.", and Back asks as S04-19
     says.
   [widget]
5. Given a saved entry, then it holds exactly the values shown when Save
   was tapped. [widget]
6. Given a new entry with nothing changed (it is valid: the amount is
   optional), when the user taps Save and Save waits for the position
   ("Finding your position…", up to 5 s), then the form is registered with
   `formGuardsProvider` from the tap until the save ends, whether or not
   it has a change. When a notification's Home route (`/home?propertyId=B`)
   is tapped during the wait, then "Saving… The form closes when the entry
   is saved." shows (AC3's message), no dialog shows, the tap is dropped
   and the current property doesn't change. When the wait ends, the entry
   is saved once, with the position if it came, and the form closes as
   today (AC4). Back during the wait shows the same message (AC2). After
   a save that fails, the form is registered again only while it has a
   change. This widens S04-19 AC4 ("only while it has a change") to
   "while it has a change or Save waits", for every guarded form. Added on
   2026-12-04 from v0.4.0 observation 58. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/log/entry_form_screen.dart` and its tests.
  It needs S04-19 (the guard and the registry).
- The registry (S04-19) answers "saving" for this form while Save waits.
  `openNotificationRoute` then shows the message and drops the tap, with no
  dialog. *(Changed on 2026-12-04 from v0.4.0 observation 58.)* For that,
  the guard must also register the form while Save waits, changed or not
  (AC6): `DiscardGuard._check` registers only while the inputs differ from
  the snapshot, so an unchanged form is never asked, and passing `onBusy`
  alone isn't enough. One way: register while `_changed || widget.busy`
  (and not `leaving`); the guard rebuilds when `busy` changes, so `_check`
  runs then. Every guarded form that passes `busy` gets the same rule;
  name in the handoff any S04-22 test that changes with it.
- QA's `QA S04-19 AC5 (round 16 observation 58, as built): …` test in
  `app/test/features/log/entry_form_discard_round16_qa_test.dart` pins the
  lost entry. It changes to expect AC6, with a dated note naming
  observation 58. A probe: with the registration while `busy` removed,
  AC6's test fails.
- Update QA's tests that pin Back being refused silently (D03-170) for
  the message, and name them in the handoff.

**Handoff (developer)**

Built on 2026-12-05. D31 applies; nothing here follows D32 to D34. No
schema, stored data, route, package or surface change; one text added.
None of S04-16's files is touched.

*What changed*

- `app/lib/core/widgets/discard_guard.dart` (AC6): `_check` registers the
  form while `(_changed || widget.busy) && !widget.leaving && !_left`.
  This widens S04-19 AC4 for every guarded form that passes `busy`. Today
  only the entry form does; S04-22's four forms pass none, so nothing
  changes for them (S04-34 AC10 is theirs). The doc comments say so.
  `_askToBeReplaced` already answered "busy" before looking at the
  inputs, so an unchanged form that is registered while Save waits calls
  `onBusy` and refuses, with no dialog.
- `app/lib/core/app/form_guards.dart`: doc comments only (the registry
  holds forms with a change or a Save waiting).
- `app/lib/core/widgets/entry_texts.dart`: `EntryTexts.savingWait`,
  "Saving… The form closes when the entry is saved."
- `app/lib/features/log/entry_form_screen.dart`:
  - AC1, AC5: a new `_locked`, set once Save's checks pass (in the same
    microtask as the tap, so no input comes between) and cleared when the
    save ends without closing. While it is set, the form's column is
    wrapped in `IgnorePointer` and `ExcludeFocus`: no field, switch,
    dropdown, date picker, "Location on map", photo, receipt menu or
    button takes a tap, and the focused field loses its focus, so the
    keyboard closes and typing reaches nothing. The scroll view is outside
    them, so the form still scrolls. The app bar's Save was already
    disabled with "Saving photos…" or "Finding your position…".
  - AC2, AC3, AC6: the guard gets `onBusy: _savingNotice`, which shows the
    message as a snack bar, once while it shows (a second Back doesn't
    queue another).
  - AC4: when the save ends, the message is hidden, so "The entry couldn't
    be saved." shows at once instead of waiting 4 s behind it, and the
    message doesn't linger on Home after the form closes.

*Tests*

- New `app/test/features/log/entry_form_save_waits_test.dart`, 10 tests
  (1 unit for the text, 9 widget):
  - AC1, AC5 (photo wait, unplanned form): with the Notes field focused,
    Save shows "Saving photos…" and is disabled; Notes loses its focus
    and the keyboard has no client; typing into Notes and Hours, "Date
    range", the date picker, the Activity and Unit dropdowns, "Location
    on map", "Add photos", "Attach files" and the receipt's menu change
    nothing and open nothing. The entry then holds exactly the tapped
    values, its photo and its receipt.
  - AC1, AC5 (position wait): "Finding your position…", disabled; the
    form scrolls; typing and "Date range" change nothing; the entry has
    the tapped notes and the fix.
  - AC2: the app bar's back and system back (one test each): the message,
    no dialog, the form stays; a second press shows one snack bar; the
    save then closes the form once and the message goes.
  - AC3: a Home tap for B on a changed form waiting for the position: the
    message, no dialog, the form stays, the current property stays; after
    the save, Home Ranch's Home still shows its overdue chore, and the
    reminder tapped again opens B.
  - AC4: a refused write after the wait (with Back pressed during it):
    "The entry couldn't be saved." shows within a second and the message
    is gone; Save is enabled; the notes are kept and can be typed again;
    "Date range" toggles; Back asks "Discard changes?".
  - AC6: an unchanged new entry: not registered at open, registered from
    the tap; a Home tap for B shows the message with no dialog and is
    dropped (B not current); system back shows it too; the fix comes: one
    entry with it, the form closes, nothing registered.
  - AC6, AC4: after a refused write the unchanged form isn't registered
    (registered again only while changed), a Home tap then goes on to B;
    and Back closes it at once.
- `app/test/core/widgets/discard_guard_test.dart` (the developer's):
  two new guard tests for AC6 on its sample form (unchanged and
  registered while Save waits, refused and told, unregistered when saved;
  after a failed save, registered only while changed). The sample form's
  Save can now fail (its wait completed with a `StateError`).
- Existing tests changed with the wider rule, each with a dated note:
  - QA's `QA S04-19 AC5 (round 16 observation 58, as built): …` in
    `entry_form_discard_round16_qa_test.dart` is now `QA S04-19 AC5
    (round 16 observation 58; S04-25 AC6): …`: the unchanged form is
    registered while Save waits, the Home tap shows the message with no
    dialog and is dropped, and after the 5 s the entry is saved once
    without the late fix and the form closes to Home Ranch.
  - QA's `QA S04-19 AC5 (the developer's reading): …` in the same file
    also expects the message (renamed with "S04-25 AC3").
  - Back refused silently (D03-170), now expecting the message:
    - QA's `QA S03-16 AC2, AC4 (D03-170) on the edit form: …` in
      `entry_form_round13b_qa_test.dart`;
    - QA's `QA S03-19 AC2 with D03-170: back while "Finding your
      position…" asks nothing; …` in `logged_position_round13b_qa_test.dart`
      (two presses, one message);
    - the developer's `S03-16 AC2, AC5 (D03-170): back while "Saving
      photos…" asks nothing …` in `entry_form_photo_fixes_test.dart`.
  - Not changed: QA's two round 12b tests that press Back while Save runs
    (`entry_photos_round12b_qa_test.dart`,
    `entry_documents_round12b_qa_test.dart`) don't pin silence, and
    still pass. No S04-22 test changes: those forms pass no `busy`.
    `discard_guard_test.dart`'s S04-19 AC4 group ("only while it has a
    change") still passes as written: none of its forms waits on Save.
- Probes, each run and then undone:
  - Registration while `busy` removed: both new guard tests, the two AC6
    tests and QA's rewritten observation 58 test fail.
  - `_locked` never set: both AC1 tests fail.
  - `onBusy` not passed: 10 fail: both AC2 tests, the AC3, AC4 and first
    AC6 tests, and the five changed existing tests above.
  - The message not hidden when the save ends: both AC2 tests and the AC4
    test fail.
- `flutter analyze`: no issues. Full `flutter test`, in four folder
  groups (two at a time, about 32 minutes in all): 7,592 passed, 12
  skipped (QA's skipped tests elsewhere), none failed; the round 5 tile
  store flake didn't show. Codegen leaves the tree clean. `system_bar_scan_test.dart` passes (no
  surface added: a snack bar isn't one).

*Readings I took*

- **AC3's "the chore still shows on Home afterwards".** Home doesn't list
  custom chores, so I read it as: the dropped tap changes nothing, and
  what the reminder was about is still there. The test checks Home
  Ranch's overdue chore row after the save, and that the same reminder
  tapped again opens B's Home with its practice.
- **AC1's "camera photo".** The test holds a gallery photo in
  preparation; the camera's goes through the same intake and the same
  wait (S03-16 AC2), so the lock is the same.
- **AC1's "can't be changed" is a lock, not a disabled look.** The fields
  keep their colors; Save's label says why nothing responds, and Back
  says it in words. Graying every field would mean passing `enabled` to
  each; I kept it to one wrapper. Easy to change if the owner wants it.
- **The lock starts once Save's checks pass**, not at the tap itself:
  when a field is wrong, Save brings it into view and focuses it (S02-7
  AC7), which a lock from the tap would stop. A valid form's checks end
  in the same microtask as the tap, so nothing can be typed between.
- **"Discard" while photos are prepared** (D03-170) still makes the form
  `busy` without saving. Back then returns silently through the guard's
  own `_discarding`, as before; `_savingNotice` also shows only while
  `_saving`, so "Saving…" never shows for a discard.
- **One message at a time.** A second Back while it shows shows nothing
  new; after it has gone (4 s), Back shows it again.

*For QA*

- The wider registration in `discard_guard.dart`, and that S04-22's forms
  are unaffected (they pass no `busy`).
- The four changed tests and QA's rewritten observation 58 test.
- No `[manual]` criteria. An optional phone check:
  1. Log work with location on, somewhere the fix is slow (indoors).
  2. Type a note, tap Save: "Finding your position…". Tap the note: the
     keyboard doesn't open.
  3. Press Back: "Saving… The form closes when the entry is saved." The
     form stays, then closes when saved, with the note.

**QA (round 22, 2026-12-05, on `583b6e4`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 22: S04-25"); AC1 to
AC6 pass, no defect. The wider registration is right for every guarded
form: only the entry form passes `busy`, S04-22's four forms reduce to
the old rule exactly, the guard unregisters an unchanged form in the
build where `busy` ends, and after a failed save the form is registered
only while changed. While locked nothing on the form takes a tap, the
keyboard, a hardware key or Tab, or a screen reader's action; it still
scrolls and is read. The saved entry holds what was shown at the tap,
also with a photo prepared during the position wait and with a camera
photo. The message shows once while visible, goes when the save ends,
and "Entry saved" still shows on Home. QA agrees with the developer's
readings (AC3's chore, the camera photo, the lock after the checks, the
lock without a disabled look); "Discard" staying silent is acceptable
here. The changed tests still check what they did, plus the message;
the two round 12b tests don't require silence. S04-43's scan and guard
pass. QA's 12 tests are in
`app/test/features/log/entry_form_save_waits_round22_qa_test.dart`.
Observations 84 (major, outside AC3: a reminder whose route is pushed,
not Home, isn't dropped while Save waits, and the save's `router.pop`
then closes the reminder's screen, a typed form's notes included, with
no question), 85 (trivial: the frame between the tap and the rebuild),
86 (minor: after "Discard" with a photo being prepared the form waits
with no sign and still takes typing) and 87 (screen readers, for the
owner's phone). `flutter analyze` no issues; `flutter test` 7659 passed,
12 skipped, none failed.

### S04-26 Photos: small rule gaps, and photos being prepared for a closed sheet

Status: Done (QA round 4 of v0.4.0; the owner's phone check is optional)
Traces: PHO-1, PHO-2, S03-14 (assumption 4), S03-15, S03-17 AC2; carried-over items 6 (observations 191, 192 and 193) and 22 (observation 271)

Plumbing story: four small rule fixes. No user meets these on one phone in
normal use.

**Acceptance criteria**

1. Given an EXIF time offset, then the whole offset is checked against
   −12:00 to +14:00. "+14:00" and "−12:00" are read, while "+14:01",
   "+14:59", "−12:01" and "−14:59" are ignored, as S03-14's assumption 4
   says. [unit]
2. Given a file's `ftyp` box, then a byte over `0x7F` in its brand gives
   null (the type isn't known), never a brand read through a mask. A box of
   size 1 reads its 64-bit size, and a box of size 0 runs to the end of the
   data. Neither is read as a box under 16 bytes. [unit]
3. Given room for one photo and a pick of A, B and a copy of B, then A is
   added, and the limit's message counts B and its copy as over the limit.
   No message says the copy is "already on this entry". Only photos that
   were accepted count as repeats. [widget]
4. Given a feature's sheet with photos still being prepared, when the
   sheet is closed and opened again, then the count of photos being
   prepared is kept by feature id, so the reopened sheet offers only what
   is left. QA's skipped test for observation 271
   (`app/test/features/log/entry_form_round13b_qa_test.dart`) is unskipped
   and passes: the feature stays at 20, and "A map feature can have up to
   20 photos, so 2 weren't added." shows. [widget]
5. Given preparation ending (saved, failed or discarded), then the count
   for that feature goes down, so it never leaks. [unit]

*Clarified by the main session on 2026-12-04, for the developer's
reading 1:* AC4's two sentences can't both hold. Once the reopened sheet
offers only what is left, the user can't pick the 2 photos that the
message says "weren't added". The first sentence governs: the reopened
sheet shows the photos still being prepared and offers nothing more when
they fill the feature. QA's test for observation 271 is rewritten to
check that, and nothing is refused. The message "A map feature can have
up to 20 photos, so 2 weren't added." still shows where a refusal can
happen: another writer fills the feature while the closed sheet's photos
are being prepared. For the owner to confirm (away log).

**Notes for the developer**

- **Files:** `app/lib/core/domain/photos/photo_location.dart` (the
  offset), `app/lib/core/domain/photos/photo_type.dart` (`_ascii` and the
  box size), the photo intake or `core/widgets/photo_list.dart` (repeats),
  `app/lib/core/data/feature_service.dart` and
  `app/lib/features/map/feature_sheet.dart` (the count by feature id).
- Run S03-14's and S03-15's tests unchanged. Only QA's skipped test is
  unskipped.

**Handoff (developer)**

Built on 2026-12-04, while the owner is away. Nothing here follows D28 to
D31. No schema, stored data, package or text change. I didn't touch
`feature_form.dart`, the reminder files, the device identity files or
`geometry.dart`.

*What changed*

- `app/lib/core/domain/photos/photo_metadata.dart` (AC1): `_parseOffset`
  checks the signed offset against −12:00 to +14:00. Before, it only
  checked the hours against 14.
- `app/lib/core/domain/photos/photo_type.dart` (AC2):
  - `_ascii` returns null when a byte is over `0x7F`, instead of masking
    it. So `E6 F4 F9 F0` isn't `ftyp`, and a brand with such a byte
    matches no brand.
  - `_isoBrandType` reads a box of size 1 by its 64-bit size (bytes 8 to
    15; 4 GB or more runs past the 32 bytes read), with the major brand
    at 16 and the compatible brands from 24.
  - A box of size 0 runs to the end of the data. Fewer than 20 bytes with
    size 1 gives null.
- `app/lib/core/domain/photos/photo_screening.dart` (AC3): `screenPhotos`
  takes the candidates in order. The type, size and repeat checks come
  first, and the repeat check is against live photos and the candidates
  *accepted* so far. A candidate that passes them is accepted while
  there is room, and is over the limit otherwise. `skipped` keeps its old
  order: the checks' skips, then those over the limit.
- `app/lib/core/data/feature_service.dart` (AC4, AC5): the count of photos
  being prepared, by feature id, kept in memory for the app's run and
  never stored:
  - `startPreparing(featureId, count)` returns a `PhotoPreparation`, and
    its `end()` can be called any number of times but counts once.
  - `photosPreparing(featureId)`, `featuresPreparingPhotos` and the
    `photosPreparingChanged` stream.
  - `addPhotos(…, preparation:)` ends the preparation once the photos
    are stored or refused.
- `app/lib/features/map/feature_sheet.dart` (AC4, AC5): the sheet no
  longer keeps its own `_preparing`:
  - It reads the service's count for its placeholders and for `reserved`,
    and redraws when that count changes.
  - A pick starts a preparation. The save ends it (`addPhotos`), and so
    does a `finally` around the whole pick, which covers an intake that
    throws.
- `docs/backlog/sprint-03.md`: a dated note under S03-14's assumptions
  for AC1 to AC3.

*Tests*

- New `app/test/core/domain/photos/photo_rule_gaps_test.dart`, 15 unit
  tests:
  - AC1: the two ends are read, the four outside values are ignored, and
    values just inside are read.
  - AC2: the masked `ftyp` name; a major brand and compatible brands
    with high bytes; size 1 (brands, a 4 GB size, the size bounding the
    brands, too few bytes); size 0.
  - AC3: A, B and a copy of B; a copy of an *accepted* photo is still a
    repeat; with no room because of photos being prepared; a repeat of a
    live photo.
- New `app/test/core/widgets/photo_repeats_over_limit_test.dart`, 2
  widget tests for AC3. They use the real `PhotoIntake` on real files,
  behind "Add photos" and a fake gallery. The snackbar is "An entry can
  have up to 20 photos, so 2 weren't added.", with no "already on".
- New `app/test/core/data/feature_photos_preparing_test.dart`, 10 unit
  tests for AC4 and AC5:
  - picks add up per feature, and a change is announced with its
    feature id;
  - `end()` counts once, and the feature leaves the list at 0;
  - the count goes down after a save, a refusal (the feature full), a
    failure (the feature gone) and an empty pick;
  - a negative count, and many picks ended in any order.
- New `app/test/features/map/feature_photos_preparing_test.dart`, 5
  widget tests for AC4 and AC5:
  - with 16 saved and 2 being prepared, the reopened sheet shows 2
    placeholders and opens the gallery with a limit of 2;
  - with 18 saved, the reopened sheet shows "A map feature can have up
    to 20 photos." and doesn't open the gallery;
  - a closed sheet's 2 photos are refused because another writer filled
    the feature meanwhile: the feature stays at 20, 2 files are
    discarded and "A map feature can have up to 20 photos, so 2 weren't
    added." shows;
  - a save with the sheet open frees the places again;
  - when nothing could be prepared, the placeholders go.
- `app/test/features/log/entry_form_round13b_qa_test.dart`: QA's skipped
  test for observation 271 is unskipped and updated, with a dated note.
  See the first reading.
- Run against the old `lib/`:
  - 10 of the 15 domain tests fail, and the AC3 widget test fails. The
    other domain tests pin values that already held.
  - With the old feature sheet, the three widget tests for the reopened
    sheet and the open-sheet save fail, and so does QA's updated test.
- `flutter analyze`: no issues. Full `flutter test`: 6,148 passed, 14
  skipped, none failed (QA's skipped tests elsewhere).

*Readings I took (the owner was away)*

- **AC4's two halves can't both hold in QA's test as it was written.**
  - That test picks 2 more photos on the reopened sheet, with 18 saved
    and 2 being prepared, and expects those 2 to be refused with "…so 2
    weren't added." AC4's first sentence, "the reopened sheet offers
    only what is left", means that sheet offers nothing. Its rows are
    disabled, so the 2 more can't be picked, and nothing is refused.
  - I followed the first sentence, which is what fixes observation 271.
    The skipped test is now unskipped, with a dated note. It checks
    that:
    - the reopened sheet shows the 2 placeholders and the full message;
    - the gallery isn't opened again;
    - the closed sheet's 2 are saved ("2 photos added");
    - the feature stays at 20;
    - nothing is refused or thrown.
  - The message AC4 quotes still shows where a refusal can happen: a
    closed sheet's photos refused because the feature filled meanwhile.
    Today only another writer (sync, later) can do that, and my widget
    test covers it.
  - If the owner or QA meant something else, only the tests change.
- **AC1's range wins over S03-14's assumption 4.** That assumption said
  "beyond ±14:00", but AC1 says −12:00 to +14:00. So "−12:01" to
  "−14:00", which were read before, are now ignored. "−00:00" reads as
  UTC.
- **AC2: a brand with a byte over `0x7F` is not a brand**, rather than
  making the whole box unknown:
  - A box whose only brands are like that gives null, which is AC2's
    example.
  - A readable HEIC or HEIF brand in the same box still counts. This
    follows D16's "read tolerantly" and is one line to change.
  - A malformed size from 2 to 15 keeps the old tolerant reading (the
    major brand is still read).
- **AC5's "discarded"** is read as the refusal path, where the files are
  discarded, and as a pick where nothing could be prepared. "Failed" is
  read as a save that throws.
  - An intake that throws also ends the count, through the `finally`.
  - Its error still escapes unhandled, as before; failed writes showing
    a message is S04-34's. So that case has no widget test: an uncaught
    error fails a widget test.
- The count is the phone's own, for the app's run. It isn't stored or
  synced, and a restart forgets it, as it forgets the photos being
  prepared.

*For QA*

- The first reading, and the updated QA test.
- The two documents changed outside the story's files: the note in
  `docs/backlog/sprint-03.md`, and QA's round 13b test.
- No `[manual]` criteria. An optional check on the phone:
  1. Open a map feature with 18 photos.
  2. Tap "Add photos" and pick 2 large photos.
  3. Close the sheet at once and open it again. It shows 2 placeholders,
     and "Add photos" says "A map feature can have up to 20 photos."
  4. When they finish, the feature has 20.

**QA (round 4, 2026-12-04, on `13d53e2`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 4: S04-26"). AC1 to
AC5 pass; no defect. QA accepts the rewrite of its round 13b test for
observation 271: it checks the clarified AC4 (the reopened sheet shows the
2 being prepared, is full, opens no gallery, and the closed sheet's 2 are
saved with nothing refused) and keeps the old checks (never more than 20,
nothing thrown). "A map feature can have up to 20 photos, so 2 weren't
added." still shows where a refusal can happen: the developer's test and
QA's, with the reopened sheet open, where another writer fills the
feature meanwhile. QA agrees with the readings: AC1's −12:00 to +14:00
overrides S03-14's assumption 4 ("−12:01" to "−14:00" ignored, "−00:00"
as UTC), and no other reader of an EXIF offset exists; a brand with a byte
over `0x7F` matches no brand while a readable HEIC or HEIF brand still
counts (D16), which meets AC2's aim that no masked byte becomes a brand;
the count is kept by feature id, in memory only (no table changes, so no
backup carries it; D6). QA's probes: every offset minute from −14:59 to
+14:59; `ftyp` sizes 0, 1, 2 to 15, 64-bit sizes of 4 GB or more and
under 16, and cut data; copies of A, copies across the limit and copies of
a live photo; sheets closed and reopened three times; other features and
properties; canceled, refused and failed picks; an intake that throws;
`end()` called many times; a save failing with any error. QA added 46
tests, all running, in `app/test/core/domain/photos/photo_rule_gaps_round4_qa_test.dart`,
`app/test/core/widgets/photo_repeats_round4_qa_test.dart`,
`app/test/core/data/feature_photos_preparing_round4_qa_test.dart` and
`app/test/features/map/feature_photos_preparing_round4_qa_test.dart`.
Observation 15, for the analyst: photos still being prepared when their
feature is deleted are stored as live rows on the deleted feature (S03-17's
save doesn't check `deleted_at`); the count itself goes to 0.

### S04-27 The address form: an owner card's State, asking again, the query's limits and the focused field

Status: Done (QA round 7 of v0.4.0)
Traces: PLN-1, O24, D23, NFR-7, NFR-15, S03-29 AC2, S04-3 AC1 and AC2, D04-5 criterion 4 (as clarified for D04-8); carried-over item 5 (observation 161), triage R8.4 and R8.7, QA round 8d's R8d.1; overview design 5.5

*Changed on 2026-12-04:* the owner answered Q182 (O39): an owner card
keeps a State typed on its own. The handoff's reading 1 (the State
dropped once a name is typed) is replaced by S04-40, which changes the
tests that pin it. This story stays `Done`.

As a landowner typing an owner's out-of-state address, I want the form to
keep what I typed and ask for what is missing, so that nothing I enter
vanishes on Save.

**Acceptance criteria**

1. Given a new owner card, when the only change is State "CO", then the
   card counts as having a value: it shows "Enter the owner's name", and
   Save is blocked until a name is typed or the card is removed (a data
   validation, NFR-15). A State is a value when, trimmed, it is neither
   empty nor "TX" (in any case). A card with only the prefilled "TX", or an
   empty State, is dropped on Save as today (S03-29 AC2). [unit, widget]
2. Given an address whose last lookup came back "unavailable", then that
   answer isn't remembered for its query:
   - when the user returns to an address field (focus) without changing
     it, the query is asked once more after `lookupPause`;
   - when the user's typing ends on the same text, the query is asked once
     more as well.

   A query that got suggestions, or no match, isn't asked again by
   returning to the field (S04-3 AC2, unchanged). With the fake lookup
   turning available after "unavailable" and no user action, no request is
   made: lookups are never started by a timer or by the network returning.
   [widget, with `FakeAddressLookup`]
3. Given `lookupQuery`, then a State over 2 or a ZIP over 10
   user-perceived characters gives no query, as a street over 200 or a
   city over 100 does (S04-3 AC1): nothing is sent that the form can't
   save. [unit]
4. Given a list under Street address, "Llan" typed in City, then the form
   dragged down and Street address tapped (focus) before the pause ends
   (QA's R8d.1 probe), when the list goes (at the pause's end, or on a
   pick), then Street address stays where it was on screen with its focus.
   The correction of D04-7 and D04-8 applies only when the focused field,
   if any, is below the list too. With City focused, D04-7's and D04-8's
   tests pass unchanged. [widget]
5. Given S04-3, D04-5, D04-7 and D04-8's tests, then they pass unchanged,
   except any test that pins re-asking after "unavailable", which changes
   for AC2 and is named in the handoff. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/properties/owner_cards.dart` and the owner
  input rule in `app/lib/core/domain/` (AC1);
  `app/lib/features/properties/address_suggestions.dart` (AC2 and AC4,
  `_keepBelowStill`); `app/lib/core/domain/address_lookup.dart` (AC3).
- AC2's rule is overview design 5.5's: each request has one user action
  behind it, so it can't loop.
- AC3 matches AC1 of S04-3: no query at all, rather than a query without
  that part. A State or ZIP over its limit already shows the form's own
  error.

**Handoff (developer)**

Built on 2026-12-04 on `a57338e`. AC1 to AC4 have new tests; AC5 is the
earlier tests passing (one QA test changed for AC1, named below; none
for AC2). No `[manual]` criterion. No package, text, stored value or
schema change.

*What changed*

- **AC1** (`app/lib/core/domain/property_details_input.dart`): new
  `ownerStateIsValue(state)` (trimmed, not empty and not "TX" in any
  case) and `ownerCardHasValue(...)` (a street, city or ZIP once cleaned,
  a phone, or such a State). `ownerNameError` now uses
  `ownerCardHasValue`, so a card with only State "CO" shows "Enter the
  owner's name" and Save is blocked (the form's validator, as for a card
  with only a City). `OwnerDraft.toFields()`
  (`app/lib/features/properties/owner_cards.dart`) drops a card by the
  same rule. `cleanAddress` is unchanged.
- **AC2** (`app/lib/features/properties/address_suggestions.dart`):
  - `AddressSuggester` remembers whether the last query's answer was
    "unavailable" (`_lastUnavailable`; a timeout or an error is
    "unavailable" too, as before). Such a query is asked once more only
    when a user action is behind the ask: the pause after typing ends
    (even on the same text), or the new `userReturned(part)` (focus came
    into an address field without a change) followed by `lookupPause`.
  - An answer arriving never asks the same query again by itself, and
    nothing is asked by a timer or the network returning, so it can't
    loop (overview design 5.5). If the user's pause ends while a request
    runs, that pause counts as the action for the ask made when it
    returns (`_userDue`).
  - Suggestions, or no match, are remembered as before (S04-3 AC2):
    returning to the field asks nothing.
  - `AddressSuggestionsSlot` listens to `FocusManager` and calls
    `userReturned(part)` when focus comes into its field from outside it
    (moving between State and ZIP stays in one part). No widget is added
    to the tree.
- **AC3** (`app/lib/core/domain/address_lookup.dart`): new
  `maxLookupStateLength` (2) and `maxLookupZipLength` (10); `lookupQuery`
  gives null when the State or ZIP is over them, counted as the form
  counts (trimmed, user-perceived characters, `maxLengthError`).
- **AC4** (`address_suggestions.dart`): before `_keepBelowStill`, the
  slot checks `_focusedFieldAbove()`. When the primary focus is a text
  field in the same scroll view whose top is above the list's top, the
  correction is skipped, so the focused field, which is above the list,
  stays where it was. With no text field focused, or one in another
  scroll view, the correction applies as before, keyed on the part last
  edited.

*Files*

- Changed: `app/lib/core/domain/property_details_input.dart`,
  `app/lib/core/domain/address_lookup.dart`,
  `app/lib/features/properties/address_suggestions.dart`,
  `app/lib/features/properties/owner_cards.dart`.
- New tests: `app/test/core/domain/address_form_fixes_test.dart` (9 unit
  tests), `app/test/features/properties/address_form_fixes_test.dart` (20
  widget tests).
- Test changed (AC1 replaces what it pinned):
  `app/test/features/properties/property_screens_qa_round9b_test.dart`,
  `QA S03-29 AC1, AC10 (observation 161): a new owner card with only
  State changed to "CO" shows no error and is dropped on Save, like an
  untouched card`. It is now `... (observation 161; S04-27 AC1): ... shows
  "Enter the owner's name" and blocks Save, and is dropped once removed`,
  with a dated note.

*Tests* (29 new; every story-specific one fails with `lib/` as it was at
`a57338e`. Checked by reverting `lib/` only: the 11 widget tests for AC1,
AC2 and AC4 and the changed QA test fail; the unit file doesn't compile.
The 9 that pass there pin unchanged behavior: "TX" or an empty State
dropped, no re-ask with no user action, no re-ask after suggestions or no
match, and the correction with no field focused.)

- AC1, unit: `ownerStateIsValue` cases ("CO", "co", " OK ", "Tex" yes;
  "", spaces, "TX", "tx", " tX " no); `ownerCardHasValue`;
  `ownerNameError` with only State "CO", "TX" or empty; `cleanAddress`
  unchanged. Widget: only "CO" shows the error, Save is blocked, a name
  lets it save; "co" and " CO " count; only the prefilled "TX", "tx",
  " TX " or an empty State: no error, dropped; "Remove owner" lets Save go
  on.
- AC2, widget, with `FakeAddressLookup`: no request with no user action
  once the fake turns available (an answer added after `fail`, and
  `available` false then true), over a minute of pumping; typing that
  ends on the same text asks once more, exactly at `lookupPause`, and the
  answer shows; returning to Street address asks once more at
  `lookupPause` (Name, which isn't an address field, asks nothing);
  returning to ZIP asks, and the list shows under the State and ZIP row;
  a re-ask that is "unavailable" again asks nothing more by itself, and
  the next return asks once more; after suggestions, or no match,
  returning to any address field or typing back to the same text asks
  nothing; a pause on the same text while the request runs asks once
  more when it returns "unavailable"; an owner card follows the same rule
  with no box.
- AC3, unit: a State at 2 gives a query and at 3 or "Texas" none; a ZIP
  at 10 ("78643-1234") gives one, at 11 or 12 none, a partly typed ZIP
  still gives one; spaces around don't count, and combining accents count
  as one character; the street, city and blank limits are unchanged.
- AC4, widget (360 x 640 dp, Roboto, 280 dp keyboard, QA's R8d.1 probe:
  a three-row list under Street address, "Llan" typed in City, the form
  moved so Street address is 40 dp under the app bar, Street address
  tapped before the pause ends): at the pause's end, and on a pick of the
  first row, the list goes and Street address's top is unchanged on that
  frame and after settling, with its focus. With no field focused, City
  (edited) stays where it was when the list goes, as before.
- AC5: D04-7's and D04-8's tests (`address_suggestions_keyboard_test.dart`
  and QA's `address_suggestions_keyboard_qa_test.dart`, all with City or
  ZIP focused) and S04-3's and D04-5's tests pass unchanged. No existing
  test pinned "no re-ask after unavailable", so none changed for AC2.

*Results:* `build_runner` left the generated files unchanged.
`flutter analyze` reports no issues. Full `flutter test`, rerun after a
container restart stopped the first run: 6428 passed, 13 skipped (the
earlier 13), 1 failed. The failure was `save_imagery_round5_qa_test.dart`'s
`QA S04-24 AC2 AC6: the connection drops after 5 tiles ...`, timing out in
its `runUntil`. That loop waits on real file I/O with a wall-clock limit
(400 x 10 ms) and ran out under the full suite's load. This story touches
nothing on that path. Rerun alone, with both S04-27 files and
`test/core/american_spelling_test.dart`, all 38 tests passed.

*Readings I took*

1. **AC1, what a card with a name and only State "CO" saves.** AC1 asks
   that the card count as a value and ask for a name. It doesn't change
   S03-29 AC2, which says "the same function cleans an owner's mailing
   address" and drops a State with no street, city or ZIP. So once a
   name is typed, the owner is saved with the name and no mailing State.
   This is the smaller change, and changing it later is a code change
   with no migration. If the analyst wants a lone State other than "TX"
   kept for owners, that changes S03-29 AC2 for owner cards, and
   Property details would then show the address as "CO". The AC1 test
   pins today's reading with a comment.
2. **AC1, "TX" in any case**: compared after trimming, as AC1 says. A
   State such as "T X" or "Tex" counts as a value (it also shows the
   State's own error).
3. **AC2, "returns to an address field (focus)"**: focus coming into
   Street address, City, or the State and ZIP row from anywhere outside
   that part, including from another address field. Moving between State
   and ZIP (one row, one part) isn't a return. It asks only when the
   current text's last answer was "unavailable".
4. **AC2, where a re-asked list shows**: under the part returned to, as
   if it were the part last edited, so the list comes under the field
   with the caret and D04-5's reveal keeps that field in view.
5. **AC2, a pause during the request**: if the user's pause ends while
   the "unavailable" request runs, that pause is the action behind one
   more ask when the request returns. Only one request is ever asked per
   action.
6. **AC4, "the focused field, if any, is below the list"**: read on
   screen. The correction is skipped only when a text field in the form
   has focus and its top is above the list's top. A focused field below
   the list, no focused field, or focus outside the form's scroll view
   (none today) keep D04-7's and D04-8's correction.
7. **AC3, counted trimmed**: as `streetError` and `cityError` count
   (S04-3 AC1), via `maxLengthError`. Inner spaces count ("T X" is 3).

*For QA*

- Reading 1 above (an owner saved with no mailing State) is the main
  question for the analyst.
- AC4's other order: the list going while Street address is focused and
  *below* the list can't happen in the property form (Street address is
  the first part), but in theory a focused field in an owner card below
  the physical address's list keeps the correction. With City focused,
  D04-7 and D04-8 are unchanged.
- The focus listener is a `FocusManager` listener in each slot, so it
  adds nothing to the widget or semantics tree.
- Phone check (optional, not a criterion): in airplane mode, Edit
  property, change the street and wait 2 s; turn airplane mode off and
  wait: nothing shows. Tap City, then tap Street address again: about a
  second later the suggestions show under Street address.

**QA (round 7, 2026-12-04, on `7d3a700`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 7: S04-27, S04-32
retest (D04-10)"). AC1 to AC5 pass; no defect. QA agrees that each
reading meets the criteria: "TX" compared trimmed, with "Tex" or "T X" a
value (which also shows the State's own error); a return is focus coming
into a part from outside it (Street to City is one, State to ZIP isn't,
another address's fields never are); a re-asked list shows under the
part returned to; a pause ending during an "unavailable" request is the
action for one more ask; "below the list" read on screen; AC3 counted
trimmed, as the form counts. Reading 1 (Q182) is recorded, not failed: a
name and only State "CO" saves the owner with no mailing address at all.
QA probed AC2 with `FakeAddressLookup`: the network back, ten minutes,
the lookup set to null, back or replaced, "Hide suggestions", the app
going to the background and back, and Save during a pause ask nothing; a
throwing lookup counts as "unavailable"; each return asks once, many
within one pause ask once, and nothing loops over an hour. QA added the
missing AC4 case (an owner card's field focused below the physical
address's list keeps the correction and stays still). S04-3's and
D04-5's to D04-8's tests are unchanged and pass; QA accepts the changed
round 9b test (it follows AC1). QA added 26 tests in
`app/test/core/domain/address_form_round7_qa_test.dart`,
`app/test/features/properties/address_suggester_round7_qa_test.dart` and
`app/test/features/properties/address_form_round7_qa_test.dart`.
Observations 32 (a return while the first request runs doesn't ask
again once it comes back "unavailable") and 33 (a State or ZIP within
AC3's lengths that the form can't save, such as "ZZ", is still sent).

### S04-28 Shape rules: the point limit, negative acreage and crossed parts

Status: Done (QA round 2 of v0.4.0)
Traces: MAP-3, MAP-6, MAP-7 (groundwork), D16, D18, O12, S03-6 AC4 and AC5, S03-14 AC11; carried-over items 10 (observation 142), 11 in part (observation 144) and 6's observation 194

Plumbing story. These shapes come only from imports, other phones or a
later version, so no user meets them on one phone today.

**Acceptance criteria**

1. Given `areaProblem`, then it keeps only the shape checks (fewer than 3
   points, all in a line, edges that cross). An area with more points than
   today's limit has no problem and is measured. The limit still blocks
   where shapes are made: `validateArea`, `validateLine` and the drawing
   tools (S03-11). A test pins both: such an area gets no problem from
   `areaProblem` and an error from `validateArea`. [unit]
2. Given an area whose holes make a part's net area zero or less (a hole
   outside its part, or larger than it), then the shape is "Can't be
   measured" (D16) everywhere an acreage shows: Property details, the
   boundary sheet, a feature's sheet and the feature form's Size. It never
   shows a negative acreage or "<0.1 acres". A real area under 0.1 acres
   still shows "<0.1 acres". [unit]
3. Given a part whose edges cross, then `partSquareMeters` sums the
   absolute areas of its lobes. A symmetric bow-tie of two lobes of about
   1 ha each measures about 2 ha, not 0, so S03-14 AC11's "largest part"
   chooses it over a valid part of 0.5 ha. Simple parts measure as before,
   and the existing tests pass. Such a part still shows "Can't be
   measured" (D16); the lobes only rank parts. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/domain/map/geometry.dart` (`areaProblem`,
  `partSquareMeters`), `app/lib/core/domain/map/drawing.dart`,
  `app/lib/core/domain/map/feature_details.dart`, and their callers in
  `app/lib/core/data/repositories/map_feature_repository.dart` and
  `property_repository.dart` if they rely on `areaProblem` for the limit.
- S03-6 AC4 and AC5 allowed either reading of the limit. Add a dated note
  under them in `docs/backlog/sprint-03.md` ("2026-12-xx, S04-28:
  `areaProblem` no longer checks the point limit; `validateArea` does"),
  and record it in the handoff.
- Lobes: split the ring at its crossing points into simple loops, and sum
  their absolute areas on the ellipsoid (D18).
- Not in this story: "a hole must be inside its part" and "parts can't
  overlap" as shape problems. They wait for MAP-7's sprint (out of scope).

**Handoff (developer)**

Built on 2026-12-04, while the owner is away. AC1 to AC3 have unit tests.
No stored GeoJSON, schema or package changes, and no screen code changed:
the screens already read `areaAcres` and `featureMeasure`.

*What changed*

- `app/lib/core/domain/map/geometry.dart`:
  - `areaProblem` keeps only the shape checks (fewer than 3 points, in a
    line, edges that cross), ring by ring as before (AC1).
  - New `areaPointCountProblem(AreaGeometry)`: the limit message when all
    rings together have more than `maxShapePoints` points (repeated points
    dropped), else null. That is the old count, moved out of `areaProblem`.
  - `areaAcres` is null when any part's net area (its outer ring less its
    holes) is zero or less (AC2). Every acreage shown goes through it:
    the feature sheet (`featureMeasure`), the boundary sheets (Finish and
    the stored boundary, with their acres offer), the feature form's Size,
    and the map point's inner point.
  - `partSquareMeters` sums the absolute areas of each ring's lobes (AC3).
    Each crossing (and a vertex the ring passes through twice) is inserted
    into both its edges. The ring is walked, and each time it returns to
    a point already on the walk, that loop is cut off. Lobes are measured
    in the same local WGS84 plane as before (D18). A simple ring is one
    loop, so it measures exactly as before.
- Keeping the limit where shapes are made:
  - `map_feature_repository.dart` (`_checkShape`) and
    `property_repository.dart` (`setBoundary`) check
    `areaPointCountProblem(shape) ?? areaProblem(shape)`, so they refuse
    exactly what they refused before, in the same order.
  - In `drawing.dart`, `ShapeEdit.area` starts with the same check, so
    "Edit shape" on a stored area over the limit shows the message as
    before. Its Save and a drawing's Finish already used `validateArea` and
    `validateLine`, which keep the limit.
- `docs/backlog/sprint-03.md`: a dated note under S03-6 AC5 covering AC4
  and AC5 (the limit's move, the net-area null and the lobes).

*Tests*

- New `app/test/core/domain/map/shape_rules_test.dart` (16 tests):
  - AC1: an area of 2,100 points gets no problem and is measured, while
    `validateArea` refuses it; `areaPointCountProblem` counts every ring;
    the shape checks stay; the limit still blocks in `validateLine`,
    Finish (line and area) and "Edit shape".
  - AC2: a hole outside its part, larger than it, or the same as it; one
    bad part among good ones; no acres offer. Each shows "Can't be
    measured", and so does the feature sheet's measure. 100 m² still
    shows "<0.1 acres", and a hole inside is taken off as before.
  - AC3: a 200 m bow-tie measures about 2 ha; it is chosen over a 0.5 ha
    part in either order (`featureLocation`); it still shows "Can't be
    measured" with the crossing advice; an off-center bow-tie's two lobes;
    a ring through one point twice; a {5/2} star; and simple parts
    (rectangle, circle, L, with a hole) equal `areaAcres` to 1e-6 m².
- New `app/test/core/data/shape_limit_test.dart`: the feature repository
  (add and update) and `setBoundary` still refuse 2,001 points with the
  same message, and accept 2,000.
- With the old `lib/`, 8 of the new domain tests fail. The rest pin what
  was already true.
- Three earlier tests pinned the behavior this story changes. Each was
  updated with a dated note:
  - `geometry_test.dart`: the 2,400-point count is now
    `areaPointCountProblem`'s, and `areaProblem` gives none.
  - `map_domain_round9a_qa_test.dart`: the hole outside its ring now gives
    null and "Can't be measured", not a negative acreage shown as "<0.1
    acres". That test was "recorded, not asserted as right".
  - `photo_rules_round11a_qa_test.dart`: the symmetric bow-tie now measures
    about 534,760 m², so it is chosen over the small part (observation
    194).

*Readings (the owner was away)*

- **The repositories keep the limit.** The criteria name `validateArea`,
  `validateLine` and the drawing tools. The repositories' writes only
  ever receive shapes from those tools today. Keeping the limit there
  means nothing that used to be refused gets written. Sync or MAP-7's
  import, when they come, can choose differently.
- **"Zero or less" is exact.** A part with any net area left (a hole
  nearly filling it) is measured and may show "<0.1 acres", as a real
  small area does. AC2 adds no advice message, so the feature sheet shows
  "Can't be measured" with no reason under it. "A hole must be inside its
  part", with its own message, waits for MAP-7's sprint as the notes say.
- **Property details shows no boundary acreage in this version** (only
  the typed Total and Wildlife acres), so AC2 changes nothing there.
- Holes are also measured by their lobes in `partSquareMeters`, so a
  crossed hole takes off what it looks like. Edges that overlap along a
  stretch (parallel) aren't split; their loops count as they come. Both
  only affect ranking.

**QA (round 2, 2026-12-04, on `20aaf97`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 2: S04-20, S04-21,
S04-28"). AC1 to AC3 pass; no defect. QA agrees with the readings: the
repositories keep the limit (nothing refused before is written now); AC2
is strict "zero or less", with no reason line; Property details shows no
boundary acreage (QA read `property_details_screen.dart`). QA's lobe edge
cases pass: a ring stored closed, repeated points, any start point or
direction, a vertex touching another edge, three edges through one point,
a spike, points in a line, and a {5/2} star (it measures its outline plus
its center once more, since the center is wound twice; ranking only).
Speed: a simple 2,000-point ring takes about 7 ms in `partSquareMeters`
and about 6 ms in `areaAcres` on the test host, which is acceptable where
they are called (the photo viewer's location line, the sheets and the
drawing bar; neither runs on each frame, and `areaAcres` doesn't split
lobes). The worst a 2,000-point ring can be ({2000/999}, about 2 million
crossings) takes about 26 s, but no such shape can reach a phone today
(observation 12). QA added 15 tests in
`app/test/core/domain/map/shape_rules_round2_qa_test.dart`.

### S04-29 Four small fixes users could see

Status: Done
Traces: PLN-3 (item 8), LOG-14 and D16 (item 17), NFR-7 and S03-20 AC2 (item 21), SCH-6 and S03-32 AC9 (item 26); carried-over items 8 (observation 82), 17 (Q131, observation 273), 21 (observation 253) and 26 (observation 294)

**Acceptance criteria**

1. Given a plan file whose document is deleted (shown "B.pdf (deleted)" in
   step 1's list and its File options), when the user taps Remove, then
   the dialog's title is "Remove B.pdf (deleted)?", the same name the list
   shows. A file that isn't deleted keeps "Remove B.pdf?". [widget]
2. Given an entry with a position on a property whose stored boundary this
   version can't read, then the Entry screen's line is "Logged at
   30.75102, -98.67541" alone, with no status and no chip. With no
   boundary, or with a readable one, the line is as today. [unit, widget]
3. Given About, then its imagery sentence reads "Map imagery you view or
   save is kept on this phone, up to 500 MB, until you clear it in
   Property details." S03-20 AC2's exact text and its test change with it.
   [widget]
4. Given a saved "Every Saturday" chore switched to Monthly, when the user
   picks a practice whose preset is Weekly, then the preset doesn't apply,
   because a day is chosen under Weekly. "Repeats" stays Monthly, and
   Saturday is kept under Weekly. A practice's preset applies only when no
   day is chosen under either kind. [unit, widget]

**Notes for the developer**

- **Files:** `app/lib/features/import/attach_step.dart` (the Remove
  dialog's title, about line 110), `app/lib/core/domain/map/logged_site.dart`
  and `app/lib/features/log/logged_site_line.dart`,
  `app/lib/core/domain/about_texts.dart` (about line 46),
  `app/lib/core/domain/reminders/chore_form.dart` or
  `app/lib/features/schedule/chore_editor.dart`.
- Don't build it beside S04-17 (both change `about_texts.dart`).

**Handoff (developer, 2026-12-04)**

Built on `4c6a1a3` (sprint-04 after QA round 4), while the owner is away.
Every criterion is `[unit]` or `[widget]` and has tests; there are no
phone steps. No schema change, no stored name or value changed, no new
package, nothing in D28 to D31 used, and no change to `features/map/`.

*What changed*

- AC1, `app/lib/features/import/attach_step.dart`: the Remove dialog's
  title is `Remove ${document.title}?`, the same `planFileTitle` name the
  list and its File options show ("B.pdf (deleted)"). "Remove all" is
  unchanged (it counts files).
- AC2, `app/lib/core/domain/map/logged_site.dart`: a new
  `LoggedSiteStatus.unreadableBoundary`, and `loggedSiteStatus` takes an
  optional `boundaryUnreadable` (default false), used only when there is
  no readable boundary. Its line is "Logged at 30.75102, -98.67541"
  alone. The status is worked out each time it is shown and never stored
  (Q75, D7), so the new value isn't a stored name (D6).
  `app/lib/features/log/logged_site_line.dart` passes
  `BoundaryReading.isUnreadable`. The chip shows only for `onSite`, so
  there is none; a photo's fallback to the logged position also needs
  `onSite` (Q67), so it is unchanged.
- AC3, `app/lib/core/domain/about_texts.dart`: "Map imagery you view or
  save is kept on this phone, …". S03-20 AC2's quoted text in
  `docs/backlog/sprint-03.md` now reads the same, with a dated note.
- AC4, `app/lib/core/domain/reminders/chore_form.dart`: `presetApplies`
  is `weekdays.isEmpty && !dayOfMonthChosen` and no longer takes `kind`;
  `app/lib/features/schedule/chore_editor.dart` calls it so (formatter
  put the call on one line).

*Tests added* (each fails without the lib changes; checked by reverting
`app/lib` and rerunning: the two domain files fail to compile against the
old API, the widget tests fail on their expectations)

- New `app/test/features/import/remove_deleted_plan_file_title_test.dart`
  (2): AC1 on the edit wizard's step 1: "Remove B.pdf (deleted)?" for
  the deleted file, "Remove A.pdf?" beside it; a B.pdf that isn't
  deleted keeps "Remove B.pdf?".
- `app/test/core/domain/map/logged_site_test.dart` (+3, group "S04-29
  AC2"): the status for an unreadable boundary at any accuracy; the line
  alone at any accuracy; with no boundary or a readable one (inside and
  outside) the status is as before, and with no position
  `notRecorded`.
- `app/test/features/log/logged_position_test.dart` (+1): the Entry
  screen with no boundary (the "Draw …" line), then a stored boundary
  this version can't read (written as QA's round 13b test does): exactly
  "Logged at 30.75102, -98.67541", no chip, nothing thrown; then a
  readable boundary around it: on site with the chip.
- `app/test/features/settings/about_screen_test.dart` (+1): About shows
  AC3's sentence and no "Map imagery you view is".
- `app/test/core/domain/reminders/chore_followups_test.dart` (+2,
  group "S04-29 AC4"): Saturday chosen with Monthly shown, and a day of
  the month chosen with Weekly shown, refuse the preset.
- `app/test/features/schedule/chore_followups_test.dart` (+2): the
  AC's saved "Every Saturday" chore, switched to Monthly, then Feeders
  (Weekly): "Repeats" stays Monthly, Weekly still has Saturday, and Save
  stores Weekly on Saturday at 7:00 AM; and the reverse, a saved monthly
  chore on day 15 switched to Weekly with no weekday, then Water source
  checks (Monthly): stays Weekly with no day, and Monthly still shows 15.

*Tests changed* (each with a dated note; they asserted what this story
replaces)

- `app/test/features/log/logged_position_round13b_qa_test.dart`, QA's
  "QA S03-19 AC6, AC7 (D16, Q131): a stored boundary this version can't
  read …": expected the no-boundary line; now the position alone (name
  updated to say so).
- `app/test/core/domain/reminders/chore_followups_test.dart`, "S03-32
  AC9: presetApplies": its two cases that let the preset apply with a
  day chosen under the other kind now expect false, and the calls drop
  `kind`.
- `app/test/features/schedule/chores_screen_test.dart`, "S03-4 AC7: a
  Weekly practice preselects …": its middle step (day 20 under Monthly,
  then Weekly, then a Monthly practice) expected Monthly on day 1; now
  "Repeats" stays Weekly and Monthly keeps day 20.
- The imagery sentence's exact text in
  `app/test/features/settings/about_screen_test.dart` (S03-20 AC2),
  `app/test/features/settings/about_screen_qa_round10a_test.dart` (two
  places) and `app/test/core/domain/about_texts_test.dart`.

*Readings I took*

1. AC2's "alone" leaves out the accuracy too, as the AC's example does:
   "Logged at 30.75102, -98.67541" whatever the fix's accuracy. Adding
   it back is one line in `loggedSiteLine`.
2. AC2: a boundary that fails to load (a stream error, not a stored
   shape this version can't read) still reads as no boundary, as before.
   Only `BoundaryReading.isUnreadable` gives the new line.
3. AC2 is on the Entry screen only. The entry form's photo fallback
   (S03-16 AC11, S03-19 AC8) reads the boundary too, and is unchanged:
   with an unreadable boundary nothing is on site, as before.
4. AC4: "Saturday is kept under Weekly" means the editor still has it
   when "Repeats" is switched back to Weekly (it always kept it; Save
   writes only the shown kind's days, as before). So a user who leaves
   it on Monthly and saves gets Monthly on the day shown (day 1, not
   chosen), as Save did before this story.
5. AC4: `presetApplies` drops its `kind` parameter rather than keeping an
   unused one.
6. AC1: only step 1's Remove dialog names plan files. The documents'
   "Remove Contract.pdf?" (S03-18 AC3) has no "(deleted)" form and is
   untouched.

*For QA*

- An unreadable boundary is written straight into `properties.boundary`
  (`{"type":"GeometryCollection","geometries":[]}`), as round 13b did;
  only a newer version or another phone makes one.
- `test/core/american_spelling_test.dart` passes with the new texts.
- Results: `flutter analyze` no issues; `build_runner` up to date (no
  generated file changed); full `flutter test` 6,372 passed, 12 skipped
  (the skips were there before), 0 failed, in 28:39.

**QA (round 6, 2026-12-04, on `1ebfb88`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 6: S04-31, S04-29").
AC1 to AC4 pass; no defect. QA agrees that each reading meets the
criteria: AC2's line leaves out the accuracy; a boundary that fails to
load still gives the no-boundary line, and only a stored boundary this
version can't read gives the position alone; AC2 changes the Entry screen
only (the photos' fallback is unchanged); "Saturday is kept under Weekly"
is the editor keeping it, and Save writes only the kind shown;
`presetApplies` without `kind`; AC1 only on step 1's dialog (only plan
files have a "(deleted)" form). QA accepts every changed test (round 13b's
Q131 test, now stricter; "S03-32 AC9: presetApplies"; "S03-4 AC7"; the
About sentence in three files): each follows its criterion with a dated
note. S03-20 AC2's quoted text in `docs/backlog/sprint-03.md` was updated
with a dated note. QA's probes: Remove confirmed on a deleted file, a
very long deleted name, "Remove all"; a poor fix, no position, the
unreadable boundary deleted, a failed boundary load; the AC's chore saved
on Monthly, a new chore's Saturday kept, a day of the month blocking a
Weekly preset, and a preset applying once no day is chosen under either
kind. QA added 11 tests in
`app/test/features/log/logged_site_round6_qa_test.dart`,
`app/test/features/import/remove_plan_file_round6_qa_test.dart` and
`app/test/features/schedule/chore_preset_round6_qa_test.dart`.
Observations 29 (a failed boundary load still asks the user to draw a
boundary), 30 (a weekly chore saved on Monthly gets day 1, as before) and
31 ("S03-4 AC7"'s name no longer matches its body, for S04-35).

### S04-30 The map's position: leaving the tab, a hand-made link and the drawing warning

Status: Done
Traces: MAP-3, MAP-10, NFR-8, S03-9 AC2 (choice 3), S03-11 AC1, S04-5; carried-over items 2 (observation 185), 4 (observation 187) and 14 (Q119, observation 210)

**Acceptance criteria**

1. Given "Finding your position…" on the Map tab, when the user switches
   tab before the fix comes, then the fix opens no form and shows no
   message, as if the user had canceled. Nothing is saved, and back on the
   Map tab no "Finding" state remains. The same holds when the overview
   (S04-14) or a pushed screen shows instead of the property's map when the
   fix comes. [widget]
2. Given the Map tab showing the property's map when the fix comes, then
   the form opens as today (S03-9). [widget]
3. Given the new-feature route's `accuracy`, then a value that isn't a
   finite number of 0 or more (`NaN`, `Infinity`, `-Infinity`, a negative
   number, or text) counts as no accuracy, as a fix with none does (S03-9's
   choice 3). Nothing shows "NaN ft". [unit]

   *Clarified by the main session on 2026-12-04, for D04-9 (QA round 1):*
   a value over 100,000 meters (100 km) also counts as no accuracy. No
   phone reports one, and larger values make the feet overflow (1e308
   throws; 1e300 shows a 19-digit number). The limit is a named constant
   beside `readAccuracyMeters`; 100,000 itself is kept.
4. Given a drawing, when "Add my position" finds a fix less accurate than
   100 ft, then the warning reads "Your position is only accurate to about
   160 ft. Tap the map or use "Add point" to place this point exactly, or
   keep it." It never blocks: the point is added. Adding a feature (S03-9
   AC2) keeps its own text. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/map/map_screen.dart` (the fix's arrival;
  S04-5 already drops a fix after a change of property), the route's
  parsing in `app/lib/app.dart` or `app/lib/core/app/app_routes.dart`,
  and the drawing's texts (`app/lib/features/map/drawing/drawing_bar.dart`).
- "Showing" means that the Map tab is the shell's current branch, the
  property map (not the overview) is built, and no route is pushed over
  it.

**Handoff (developer)**

Built on 2026-12-04, while the owner is away. AC1 to AC4 have tests. No
schema change, no new package, nothing in D28 to D31 used.

*What changed*

- **Rules** (`app/lib/core/domain/map/feature_form.dart`, pure):
  `readAccuracyMeters(String?)` (AC3): a finite number of 0 or more, else
  null; and `drawingRoughPositionWarning(double)` (AC4): the texts table's
  sentence beyond 100 ft (same threshold and feet as S03-9 AC2), else null.
  `roughPositionWarning` (adding a feature) is unchanged.
- **Route** (`app/lib/app.dart`): `/map-features/new` reads `accuracy`
  with `readAccuracyMeters` in place of `double.tryParse`.
- **Drawing bar** (`app/lib/features/map/drawing/drawing_bar.dart`): its
  warning is `drawingRoughPositionWarning`. The boundary's drawing (S03-12)
  uses the same bar, so it gets the same text.
- **Map** (`app/lib/features/map/map_screen.dart`): a new `_showing`
  getter, true only when the state is mounted, the map's page is the
  current route in the tab's navigator (no sheet over it), the shell's
  current branch is the one whose navigator holds the map, and the shell's
  page is the current route in the root navigator (no pushed screen or
  dialog over it). Outside a `StatefulNavigationShell` only the first two
  apply. The fix's arrival checks it in all three requests that show
  "Finding your position…": "Point at my location" (S03-9), "Add my
  position" while drawing (S03-11) and "Use my location" while moving
  (S03-10). When it isn't showing, the result is dropped: no form, no
  point, no "Move … here?" dialog and no message (a found position or one
  of S03-9 AC3's), as if the user had canceled. The "Finding" state ends
  as before, in the request's `finally`, so it never remains.

*Tests*

- `app/test/core/domain/map/map_position_test.dart` (unit, AC3 and AC4).
- `app/test/features/map/map_position_test.dart` (widget): AC1 for a tab
  switch (a fix, and each of the three no-fix results), a pushed screen
  (About), a sheet over the map (a feature's), drawing's "Add my
  position" and Move's "Use my location"; AC2 on the map and after
  leaving and coming back before the fix; AC3 through the route for
  `NaN`, `Infinity`, `-Infinity`, `-1` and `abc`, plus the app's own link;
  AC4 in a drawing, and the feature form keeping S03-9 AC2's text. With
  the old `map_screen.dart`, `app.dart` and `drawing_bar.dart`, 13 of
  these 18 widget tests fail (`Infinity` also threw while formatting the
  feet; `abc`, the app's own link, AC2 and the S03-9 text passed
  already).
- `app/test/features/map/draw_shapes_test.dart`: S03-11 AC1's rough-fix
  test now expects the drawing's text, with a dated note (S04-30 AC4
  replaces the text that test pinned; nothing else in it changed).

*How to verify*

From `app/`: `flutter analyze`, then `flutter test
test/features/map/map_position_test.dart
test/core/domain/map/map_position_test.dart`.

*Readings and assumptions (the owner was away)*

- **AC1's three requests.** The criterion says "Given 'Finding your
  position…'"; all three requests show that text, so all three drop a fix
  that comes while the map isn't showing (the conservative reading: none
  of them acts on a hidden map). "Go to my location" shows no "Finding"
  and is unchanged: it only moves the camera and its dot.
- **No message for a failed request either.** "Shows no message, as if
  the user had canceled" is read to cover S03-9 AC3's messages (location
  off, denied, timed out) too, so nothing waits on the Map tab's own
  messenger.
- **Back before the fix comes.** Then the map is showing when the fix
  comes, so AC2 applies and the form opens; "Finding" shows until then.
  AC1's "no 'Finding' state remains" is read as: none is left after the
  dropped fix.
- **A sheet or dialog counts as "a route pushed over it"** (the notes'
  definition), so a fix that comes while, for example, a feature's sheet
  is open is dropped. Today it would have pushed the form over the sheet.
- **The overview (S04-14)** isn't built yet (it waits for D28 to D31).
  When it replaces the property map, `_PropertyMap`'s state is disposed,
  so `_showing` is false and the fix is dropped; S04-14 or S04-15 should
  add the overview case to this test file once the overview exists.

**QA (round 1, 2026-12-04, on `8fa2c4e`)**

Failed QA: D04-9 (minor) (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 1:
S04-30"). AC1, AC2 and AC4 pass; AC3 fails for one class of values. A
hand-made `accuracy=1e308` is a finite number of 0 or more, so
`readAccuracyMeters` keeps it, and the feature form throws while it builds
(`accuracyFeet` rounds an infinite number of feet: "Unsupported
operation: Infinity or NaN toInt"). Any value over about 5.5e307 does it;
`1e300` shows "Accurate to about 9,223,372,036,854,775,807 ft". Every
other hand-made value QA tried (`1e400`, `-0`, empty, spaces, `+Infinity`,
`-NaN`, `0x10` and more) behaves as AC3 asks, and the app's own link still
carries `accuracy`. QA agrees with readings 1 to 3. Reading 4 (a fix under
a sheet or dialog is dropped) follows the notes' definition of "showing"
and breaks no criterion; it is observation 1 for the analyst. QA added 39
tests (37 run, 2 skipped for D04-9) in
`app/test/core/domain/map/map_position_qa_test.dart` and
`app/test/features/map/map_position_qa_test.dart`. The changed
`draw_shapes_test.dart` test wasn't weakened. The overview's case of AC1
waits for S04-14 (QA's stand-in, a map replaced by another screen, drops
the fix).

**Handoff (developer, D04-9, 2026-12-04)**

D04-9 fixed: `readAccuracyMeters` now also counts a value over 100,000
meters (100 km) as no accuracy, as AC3's clarification of 2026-12-04 says;
100,000 itself is kept. The limit is `maxReadAccuracyMeters` beside it,
with a comment on why (no phone reports one; larger values overflow the
feet). No schema change, no new package.

*Files changed*

- `app/lib/core/domain/map/feature_form.dart`: `maxReadAccuracyMeters`
  (100000.0) and the check in `readAccuracyMeters`; its doc comment.
- `app/lib/app.dart`: the route's comment only (the call is unchanged).
- `app/test/core/domain/map/map_position_test.dart`: `S04-30 AC3 D04-9:
  100,000 m is kept and 100,000.001 m is not` (also `1e5` kept, and
  "Accurate to about 328,084 ft" at the limit), and `"1e6"`, `"1e21"`,
  `"1e300"`, `"1e308"` count as no accuracy.
- `app/test/features/map/map_position_test.dart`: the route's no-accuracy
  loop also covers `100000.001`, `1e300` and `1e308`; a new test,
  `accuracy=100000` shows "Accurate to about 328,084 ft" and the warning
  without an error.
- QA's files: unskipped `QA S04-30 AC3 D04-9: a finite accuracy too large
  to turn into feet (1e308) can be shown without an error`
  (`app/test/core/domain/map/map_position_qa_test.dart`) and `QA S04-30
  AC3 D04-9: accuracy="1e308" (finite, 0 or more) opens the form without
  an error` (`app/test/features/map/map_position_qa_test.dart`); deleted
  the two "today" tests they replace (`QA S04-30 AC3: today, a finite
  accuracy of 1e308 passes readAccuracyMeters and throws when shown in
  feet …` and `QA S04-30 AC3: today, accuracy="1e308" throws while the
  form builds …`).
- **QA's round-trip test changed** (`QA S04-30 AC3: the app's own link
  (AppRoutes.newMapFeature) is read back unchanged …`): its list had
  `1e21`, which the clarified AC3 now reads as none. `1e21` moved out of
  the loop to a check that it still travels in the link and reads back as
  none, with a dated comment; `100000` joined the loop. Nothing else in it
  changed. QA, please confirm this reading.

*Other readers checked*

- The route (`app.dart`) is the only place a hand-made value enters; it
  goes through `readAccuracyMeters`, so the form now gets at most 100,000
  m: 328,084 ft, far from overflowing (`accuracyLabel`,
  `roughPositionWarning`).
- The drawing's warning and "Use my location" (Move) get their accuracy
  only from the location service, never from a link. The service refuses a
  non-finite or negative accuracy but has no upper limit; a phone
  reporting over about 5.5e307 m would still overflow the feet there. No
  phone does, and this story's AC3 is about the route, so it is left as
  is; say if you want the same limit there.

*How to verify*

From `app/`: `flutter analyze`, then `flutter test
test/core/domain/map/map_position_test.dart
test/core/domain/map/map_position_qa_test.dart
test/features/map/map_position_test.dart
test/features/map/map_position_qa_test.dart`.

**QA (round 3, 2026-12-04, on `06e040b`)**

Done. D04-9 is fixed (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 3:
S04-30 retest (D04-9)"). Through the route, `accuracy=1e308`, `1e300`,
`1e21`, `100000.001` and the largest double open the form without an
error, as no accuracy, and the form saves; `100000` (also `1e5` and
`100000.0`) is kept and shows "Accurate to about 328,084 ft" with the
warning. Round 1's two D04-9 tests run and pass. QA accepts the change to
its round-trip test: under the clarified AC3, 1e21 must read back as none,
the moved check still pins that its `1e+21` text travels in the link, and
`100000` in the loop pins the limit. AC1, AC2 and AC4 are untouched by the
fix and their tests pass again. QA added 33 tests, all running, in
`app/test/core/domain/map/map_position_round3_qa_test.dart` and
`app/test/features/map/map_position_round3_qa_test.dart`. An accuracy that
doesn't come through the route (the phone's fix, a stored row) still has
no upper limit; no Android fix can reach the overflow (a float), so it is
observation 14 for the owner, not a defect.

### S04-31 "Show" brings a hidden feature back

Status: Done
Traces: MAP-9, S03-13 AC5, S03-10 AC9; carried-over items 15 (Q121, observation 250) and 20 (observation 254)

As a landowner with filters set, I want "Show" to really show the feature I
just added or opened, so that I can see it on the map.

**Acceptance criteria**

1. Given a year filter set, when a new feature is added and "Feeder 4
   added. Your filters hide it." shows, then "Show" shows the feature's
   activity and type again and sets "Any year". The feature then shows on
   the map. QA's Q121 test changes with it and is named in the handoff.
   [widget]
2. Given no year filter set, then "Show" does as today. [widget]
3. Given an entry's "Location on map" for a feature the filters hide, then
   the feature's sheet opens with "Your filters hide this feature." and
   "Show". "Show" works as in AC1: the feature shows on the map, and it
   stays selected with its sheet open. A feature the filters don't hide
   has no such line. [widget]
4. Given "Show", then the property's saved filters (MAP-9) are the changed
   ones. [unit]

**Notes for the developer**

- **Files:** `app/lib/features/map/map_screen.dart` (`_announceAdded`,
  about line 1015), `app/lib/features/map/feature_sheet.dart`,
  `app/lib/features/map/filters_sheet.dart` (texts),
  `app/lib/core/domain/map/map_filter.dart`.
- It runs after S04-26, which also changes `feature_sheet.dart`.

**Handoff (developer, 2026-12-04)**

Built on `1455cb3` (sprint-04 with S04-26, S04-30 and S04-32 merged),
while the owner is away. AC1 to AC4 have tests. No schema change, no new
package, nothing in D28 to D31 used. The saved filter's key
(`map.filters.<propertyId>`) and its JSON names are unchanged (D6).

*What changed*

- `app/lib/core/domain/map/map_filter.dart`:
  `showingActivityAndTypeOf` is replaced by `MapFilter.showing(feature)`:
  the feature's activity (or "No activity") and type shown again, and any
  year (AC1, AC2); the other hidden activities and types stay hidden. New
  `MapFilter.hides(feature, entryYearsByFeature)`: whether the filter
  keeps a feature with a readable shape off the map (AC3). Pure Dart.
- `app/lib/core/data/map_filter_store.dart`: `showFeature(propertyId,
  feature)` loads the property's saved filter, applies `showing` and
  saves it (AC4). It starts from what is saved at the tap, not the map's
  copy.
- `app/lib/features/map/map_data.dart`: `showHiddenFeature(ref,
  propertyId, feature)`, the one "Show" both places call. A save that
  fails with an `Exception`, `ArgumentError` or `StateError` leaves the
  map as it was, with no message, as the filter sheet's own taps do;
  other errors still surface (S04-34's rule).
- `app/lib/features/map/map_screen.dart`: `_announceAdded`'s "Show"
  calls it (AC1, AC2). Nothing else in the file changed.
- `app/lib/features/map/feature_sheet.dart`: the sheet watches the
  property's filter and entry years; while `hides` is true, its first
  line is "Your filters hide this feature." with a "Show" text button
  (48 dp), key `feature-sheet-hidden` (AC3). The line follows the
  filter live, so it goes after "Show", or when "Log work here" logs work
  in the filter's year. The map's `_selected` is untouched, so the
  feature is drawn selected as soon as it is on the map, with its sheet
  still open. S04-26's and S04-32's code in the file is unchanged.
- `app/lib/features/map/filters_sheet.dart`: the text
  `MapFilterTexts.hidesFeature`, "Your filters hide this feature."

*Tests*

- New `app/test/core/domain/map/map_filter_show_test.dart` (7, unit):
  AC1 (`showing` with a year set: activity, type, any year, the rest
  kept), AC2 (no year: as before), AC3 (`hides` by activity, "No
  activity", type and year; not hidden when shown; a shape this version
  can't read is never "hidden by the filters"; not hidden after
  `showing`).
- `app/test/core/data/map_filter_store_test.dart`: 3 new AC4 tests (the
  saved filter is the changed one, under the same key and JSON names,
  another property's untouched; with no year; from the filter saved
  now).
- New `app/test/features/map/show_hidden_feature_test.dart` (11,
  widget): AC1 (a year, an activity and a type set; only a year set:
  the snack bar's "Show" puts the new feeder on the map, stored filter
  checked), AC2 (no year: the rest kept, still any year), AC3 (opened
  from an entry's "Location on map", hidden by year and activity, then by
  type only: the line and "Show", which puts it on the map drawn
  selected with the sheet open and the line gone; closed, it stays on
  the map unselected; a feature the filters don't hide, from an entry or
  tapped, has no line; a shape this version can't read has no line;
  work logged in the filter's year removes the line and keeps the year;
  tap target and contrast guidelines in both themes; 320 x 568 at 2.0x
  with Roboto: line and "Show" whole, "Show" at least 48 dp and working).
- **Changed, with a dated note** (behavior AC1 replaces):
  - QA's Q121 test, `app/test/features/map/map_filters_round13a_qa_test.dart`,
    "QA S03-13 AC5 (Q121), S04-31 AC1: with a year set, "Show" shows the
    type again and sets "Any year", so the new feeder shows and the bar
    goes" (was "…keeps the year, so the new feeder stays hidden and the
    bar still counts it"). It now expects `MapFilter.none()` stored, both
    feeders drawn and no filter bar.
  - `app/test/core/domain/map/map_legend_test.dart`, group "S03-13 AC5:
    "Show"": the method's rename in the first two tests (same
    expectations), and "S03-13 AC5: the year is kept (Q120)" became
    "S03-13 AC5, S04-31 AC1: the year is no longer kept: "Show" sets
    "Any year" (Q121)".
- With the story's behavior taken out of `lib/` (no `withYear(null)` in
  `showing`, the sheet's line never shown), 15 of these fail: every AC1
  and AC3 positive case and the two changed tests. The ones that pass
  then are the AC2 cases, the "no such line" cases, the `hides` unit
  tests and AC4's no-year case, which pin what must stay as it was.

*How to verify*

From `app/`: `flutter analyze`, then `flutter test
test/features/map/show_hidden_feature_test.dart
test/core/domain/map/map_filter_show_test.dart
test/core/data/map_filter_store_test.dart
test/core/domain/map/map_legend_test.dart
test/features/map/map_filters_round13a_qa_test.dart`.
On a phone: set Filters to a year with no work on a feeder and hide
Supplemental food, then open an entry that names the feeder and tap
"Location on map": the sheet says "Your filters hide this feature.";
"Show" puts the feeder on the map, highlighted, with the sheet open.

*Results* (on `1455cb3` plus this change): `build_runner` wrote nothing
new; `flutter analyze` no issues; `flutter test` 6,265 passed, 12
skipped, none failed. `american_spelling_test.dart` was run again after
this note was written. Changed files formatted with `dart format`
(only the lines this story touched).

*Readings I took (the owner was away)*

- **"Works as in AC1" from the sheet (AC3).** "Show" always sets "Any
  year", even when the year isn't what hides the feature (for example a
  feeder with 2026 work, hidden only by its activity, under 2026). That is
  AC1's wording, and the same action in both places. The other reading
  (clear the year only when it hides the feature) is one line in
  `MapFilter.showing`, given the entry years.
- **Where the line sits (AC3).** First in the sheet, above the name, so
  it is in the first view at 2.0x and explains the empty spot under the
  sheet. It shows only while the filters hide the feature, however the
  sheet was opened; a tapped feature is never hidden (hidden features
  can't be tapped), so in practice it is the entry's route.
- **A shape this version can't read (AC3).** No line: it is never drawn
  whatever the filters say (D16), and its sheet already says "Shape
  can't be shown in this version". "Show" couldn't bring it back.
- **The camera after "Show" (AC3).** It doesn't move: the entry's route
  already centered on the feature (S03-10 AC9).
- **A filter that can't be saved.** No message, the map stays as it
  was, as for the filter sheet's taps and "Clear" today; there is no
  text for it in the table. S04-34 could add one.

*For QA*

- S04-35 AC1's first half (rename `map_legend_test.dart`'s "(Q120)"
  label to Q121, observation 256) is done here, since that test changed
  with this story: the test is now named "S03-13 AC5, S04-31 AC1: the
  year is no longer kept: "Show" sets "Any year" (Q121)". The analyst may
  want to drop that half from S04-35.
- `MapFilter.showingActivityAndTypeOf` is gone (only `map_screen.dart`
  and `map_legend_test.dart` used it).
- `feature_sheet.dart` gained an import of `filters_sheet.dart` (same
  feature, so D10 holds) for the texts.

**QA (round 6, 2026-12-04, on `1ebfb88`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 6: S04-31, S04-29").
AC1 to AC4 pass; no defect. QA agrees that each reading meets the
criteria: "Show" from the sheet always sets "Any year" (AC1's wording,
used for AC3), the line at the top of the sheet, no line for a shape this
version can't read (D16), the camera left where the entry's route put it,
and a failed filter save leaving the map as it was with no message. QA
accepts the changed Q121 test and `map_legend_test.dart`'s "Show" group:
they follow AC1 and assert whole filters, so nothing is weakened. The
key `map.filters.<propertyId>` and the JSON names are unchanged (D6), and
`feature_sheet.dart`'s import of `filters_sheet.dart` stays inside
`features/map/` (D10). QA's probes: several activities and types hidden
(only the feature's own come back), a "No activity" gate, a feeder hidden
only by the year, the line coming and going while the sheet is open (the
filters saved elsewhere, the only entry of the year deleted), and a save
that fails, from the sheet and from the snack bar. QA added 12 tests in
`app/test/features/map/show_hidden_feature_round6_qa_test.dart`.
Observations for the owner: 26 ("Show" on the sheet also clears a year
that wasn't hiding the feature, so other features come back too) and 27
(the feature is centered under the open sheet, older than this story);
for the analyst: 28 (a failed save says nothing; S04-34 could add a
message) and 31 (S04-35 AC1's first half is done).

### S04-32 The map's messages and the tool bars

Status: Done (QA round 7 of v0.4.0; D04-10 fixed; AC4 needs a phone)
Traces: MAP-3, MAP-5, MAP-6, NFR-5, S03-10, S03-11, S03-12, S03-32 AC6; carried-over item 18 (Q142, observations 293 and 214)

**Acceptance criteria**

1. Given a message from the feature sheet ("Entry saved" after logging
   from a feature) or from the boundary sheet (a failed delete), then it
   shows on the Map tab's own messenger, and the overlays lift over it as
   S03-32 AC6 says. "Add" stays whole and can be tapped while it shows.
   [widget]
2. Given a drawing or a shape edit, when a message shows ("Food plot 1
   added", or any other), then the bar's "Cancel" and "Finish" (or "Save")
   lift over it and can be tapped. This holds at 360 x 640 dp with 1.0x
   text and at 320 dp with 2.0x text. [widget]
3. Given the overlay tests of S03-32 AC6, D03-111 and D03-140, then they
   pass unchanged. [widget]
4. Given QA's device checklist item 112 (the Q142 check), then it is run
   on a phone and recorded. [manual, Needs device]

**Notes for the developer**

- **Files:** `app/lib/features/map/map_screen.dart`,
  `app/lib/features/map/feature_sheet.dart`,
  `app/lib/features/map/boundary_sheet.dart`, the overlay files S04-15
  makes, and `app/lib/features/map/drawing/drawing_bar.dart`.
- Give the sheets the Map tab's messenger, or have them return the message
  for `_showMessage`. Either works; say which in the handoff.

**Handoff (developer, 2026-12-04)**

Built on `d167bfb` (sprint-04 with S04-26 merged), while the owner is
away. AC1 to AC3 have tests; AC4 needs a phone (steps below). No schema
change, no new package, nothing in D28 to D31 used. S04-15 isn't built, so
the overlays are still in `map_screen.dart` and the change is made there.

*The messenger: the sheets are given it*

The sheets get the Map tab's messenger as a callback, `onMessage`, which
the map sets to its own `_showMessage` (the `GlobalKey` messenger of
S03-32 AC6, which replaces the message showing). Chosen over returning
the message because the sheets' messages come while they stay open
("Entry saved", a failed delete), not as they close. Without `onMessage`,
a sheet uses the nearest messenger as before.

*What changed*

- `app/lib/features/map/feature_sheet.dart` (messenger wiring only, kept
  small for the merge with S04-26): `showFeatureSheet` and `FeatureSheet`
  take `onMessage`; a `_messages()` helper picks it, else the nearest
  messenger. "Entry saved", "The feature couldn't be deleted." and the
  viewer's "photo deleted" go through it.
- `app/lib/features/map/boundary_sheet.dart`: `showBoundarySheet` and
  `BoundarySheet` take `onMessage`, and so does `useBoundaryAcres`.
  "The boundary couldn't be deleted." and "Total acres couldn't be
  changed." go through it, from the sheet's "Use as total acres" and from
  the map's own offer after a boundary is drawn or reshaped.
- `app/lib/features/map/map_screen.dart`:
  - passes `_showMessage` to both sheets and to `useBoundaryAcres`;
    `_showMessage` does nothing once the map's state is gone;
  - `_MapBody.liftToolBar` (true for the drawing bar and the
    shape-editing bar): the bar sits on a spacer as tall as the Map tab's
    snack bar (the same `_SnackBarProbe` height the overlays use), so it
    rides above the message and comes back when it goes. The bar is then
    capped in the body less the message (`maxBarHeight(body - message)`),
    so the map keeps D03-140's 240 dp where it can: the room comes out of
    the map first, then out of the bar's scrolling text. "Cancel" and
    "Finish" (or "Save") stay whole as before. The overlays' own lift
    sees the bar and the spacer under the map and adds nothing.
- `app/lib/features/map/drawing/drawing_bar.dart`: unchanged; the lift is
  done where the bar is placed.

*Tests*

- New `app/test/features/map/map_messages_test.dart` (19):
  - AC1 (6): "Entry saved" after "Log work here", and a failed "Delete
    boundary", at 360 x 640 1.0x and 320 x 568 2.0x (Roboto): the
    message is in the Map tab's Scaffold and nowhere else, waits under
    the open sheet (5 s pass and it is still there), and once the sheet
    closes "Add" and the map's buttons are above it (S03-32's
    `expectAboveSnackBar`) and "Add" opens its sheet. Also "Use as total
    acres" failing, from the sheet and from the map's offer after
    drawing a boundary. A `PropertyRepository` subclass refuses the
    writes.
  - AC2 (12): each drawing mode of the layout tests (area, area with
    Finish's error, boundary, shape edit) on the real surface, with S03-9
    AC3's longest message through the Map tab's messenger, at both
    sizes: "Cancel" and "Finish"/"Save" whole, 48 dp or more, above the
    snack bar and hit-testable; the bar above the message and under the
    map; the map at least `min(240, 60%)` of what the message leaves; the
    crosshair at the map's center (and clear of the map's buttons while
    the map keeps 240 dp); everything back in place when it goes. Then
    real flows at both sizes: "Food plot 1 added", then a new line drawn
    while it shows ("Cancel" asks "Discard this drawing?", "Finish"
    opens the form), and "Edit shape" on the new plot while it shows
    ("Save" and "Cancel" each end the edit). One more pins that the
    crosshair bar of "Point at the center of the map" keeps its place
    under a message.
  - With the old `lib/`, 18 of the 19 fail (the crosshair bar one passes,
    as it should).
- Changed: `app/test/features/map/map_followups_round14a_qa_test.dart`,
  QA's "QA S03-32 AC6 (Q142, as built)" test, which asserted the
  behavior AC1 replaces (the message in the app's Scaffold, over "Add").
  It now expects the Map tab's Scaffold and no overlap, with a dated
  note; it fails with the old `lib/`.
- AC3: `map_overlays_layout_test.dart`, `map_overlays_round10b_qa_test.dart`,
  `map_tools_round12a_qa_test.dart`, `add_point_round10b_qa_test.dart`,
  `feature_sheet_round11a_qa_test.dart`, `map_followups_test.dart` and
  the rest of `test/features/map/` pass unchanged.

*How to verify*

From `app/`: `flutter analyze`, then `flutter test
test/features/map/map_messages_test.dart
test/features/map/map_followups_round14a_qa_test.dart
test/features/map/map_overlays_layout_test.dart`.

*Results* (on `d167bfb` plus this change): `build_runner` wrote nothing
new; `flutter analyze` no issues; `flutter test` 6,211 passed, 12
skipped, none failed. `american_spelling_test.dart` was run again after
this note was written: 8 passed. Changed files formatted with
`dart format`.

*AC4 on a phone (checklist item 112's Q142 check, with this story's)*

1. Smallest phone at hand, largest font size. A feature with a practice
   in this year's plan: open its sheet, "Log work here", Save. Note
   whether "Entry saved" is seen while the sheet is open (it is expected
   not to be: it waits under the sheet). Close the sheet at once: "Entry
   saved" shows at the bottom of the Map tab for about 4 seconds, "Add"
   and the map's buttons sit above it, and "Add" opens "Add to the map"
   while it shows.
2. Add, Area, draw and Finish, save as "Food plot 1". While "Food plot 1
   added" shows, Add, Line: the drawing bar's "Cancel" and "Finish" sit
   above the message and both respond (Cancel with 2 points asks first).
3. While a message shows, "Edit shape" on the plot: "Cancel" and "Save"
   sit above it and respond.
4. Draw an area indoors and tap "Add my position" until the timeout
   message shows: "Cancel", "Finish" and the crosshair stay usable, and
   the bar moves back down when the message goes. Record the phone, the
   font size and what was seen.
5. Item 112's other steps (S03-32 AC11) as listed there.

*Readings I took (the owner was away)*

- **Which bars lift (AC2).** Only the drawing bar and the shape-editing
  bar, as AC2 says ("a drawing or a shape edit"). The crosshair bar of
  "Point at the center of the map" keeps its place: S03-32 AC6's layout
  test pins its rect and the credit under a snack bar ("the bar takes the
  snackbar's first part"), and AC3 says that test passes unchanged.
  "Move"'s bar is the same widget in the same slot, so it is left the
  same way. Both can join with one line (`liftToolBar` in
  `map_screen.dart`) if the analyst wants them to; S03-32 AC6's
  placing case would then need its expectation changed.
- **Where the room comes from (AC2).** From the map first, down to D03-140's
  240 dp, then from the bar's scrolling text, down to the existing 40%
  share. So the map's crosshair stays usable for an ordinary message, and
  the bar's buttons always stay whole. The other reading (the bar keeps
  its height and the map shrinks below 240 dp) is the same one line.
- **A sheet's message while the sheet is open (AC1).** It goes to the Map
  tab's messenger at once, so it waits under the sheet, and its 4 seconds
  start only when the sheet closes (the messenger runs its timer only
  while its route is current). The user sees the sheet's own change
  (the new entry in "Log entries") meanwhile; a failed delete is seen
  only once the sheet closes. This follows AC1's wording; showing it over
  the sheet too would need the message moved between messengers.
- **Which messages count as the sheets' (AC1).** Every message the two
  sheets show themselves, plus the acreage offer's failure from the map.
  The add-photos flow's messages ("2 photos added", camera refused and so
  on) come from `core/widgets/add_photos_sheet.dart`, shared with the
  forms and just changed by S04-26; they still use the sheet's nearest
  messenger (the app's), so they can still cover "Add" for their 4
  seconds after the sheet closes. Left for the analyst: routing them is
  an optional messenger parameter on `addPhotos`.

*For QA*

- At 320 x 568 with 2.0x text, S03-9 AC3's longest message is 188 dp
  tall, leaving 244 dp for the map and the bar. The bar keeps its 56 dp
  buttons whole and shrinks to 98 dp (its prompt scrolls); the map gets
  146 dp, too short for its buttons in a column, so they lie in a row
  and "Zoom in" covers the crosshair until the message goes (4 s). With
  "Food plot 1 added" (one line) the map keeps more. The test checks the
  crosshair against the buttons only while the map keeps 240 dp.
- At 360 x 640 with 1.0x text, while a message shows the drawing bar
  shrinks from 264 to 196 dp and the map keeps 240 dp; the bar's
  "Undo", "Add my position" and "Add point" row may then be a scroll
  away for those seconds.
- `feature_sheet.dart`'s change is the messenger wiring only (merged with
  S04-26's photo counting by hand, keeping both).

**QA (round 5, 2026-12-04, on `7573d58`)**

Failed QA: D04-10 (minor) (`docs/qa/sprint-04-v0.4.0-report.md`, "Round
5: S04-32, S04-23, S04-24"). AC2 and AC3 pass; AC4 needs a phone; AC1
fails for one flow. "Add photos" on a feature's sheet still shows its
messages ("2 photos added", a refused camera, …) through `addPhotos`'s
`ScaffoldMessenger.of(context)`, the app's messenger, and once the sheet
closes "2 photos added" covers "Add" for its 4 seconds, which is the
Q142 behavior AC1 removes. The feature sheet's own `onPrepared` writes
that message, so QA counts it as a message from the feature sheet (the
handoff's reading 4 left it for the analyst). Fix: the optional
`onMessage` on `addPhotos` the handoff suggests, set by the feature sheet.
QA agrees with readings 1 to 3 and 5: only the drawing and shape-edit
bars lift (AC3 pins the crosshair bar); the room comes out of the map
first; a sheet's message waits under the open sheet (observation 20: a
failed delete is unseen until the sheet closes); and the cramped cases
break neither AC2 nor D03-140 (observation 21: at 320 x 568 with 2.0x
text "Zoom in" covers the crosshair's top-right arm, not its center, for
the message's 4 seconds; at 360 x 640 the bar's "Undo", "Add my
position" and "Add point" are a scroll away meanwhile). QA's tests also
tap "Cancel", "Finish" and "Save" with the longest message at 320 x 568
2.0x, use the real "Add my position" timeout while drawing, and check
D03-140's banner stays off the crosshair while a message shows. The
change to QA's Q142 test follows AC1. QA added 15 tests (14 run, 1
skipped for D04-10) in
`app/test/features/map/map_messages_round5_qa_test.dart`.

**Handoff (developer, 2026-12-04): D04-10 fixed**

D04-10 fixed: "Add photos" on a feature's sheet now shows every message
of its flow in the Map tab's own messenger, so once the sheet closes "Add"
and the map's buttons lift over "2 photos added" (AC1). Built on
`df39afd`. No new text, package or schema change.

- `app/lib/core/widgets/add_photos_sheet.dart`: `addPhotos` takes an
  optional `onMessage`. When it is set, every message of the flow goes
  through it: a refused or failed camera or gallery, the caller's
  `onPrepared` messages ("2 photos added", the limit, a failed photo),
  the intake's messages and the once-only ones. They are joined into one
  message as before. Without it, the messenger nearest `context` is read
  where it was before, so the entry form is unchanged.
- `app/lib/features/map/feature_sheet.dart`: `_addPhotos` passes the
  sheet's `onMessage` (S04-32's, the map's `_showMessage`), read before
  any await. S04-26's preparing count, `onPicked`, `onPrepared` and both
  `finally` blocks are unchanged. A sheet opened without `onMessage`
  still uses the nearest messenger.

*Tests*

- Unskipped QA's `QA S04-32 AC1 (D04-10): "2 photos added", from the
  feature sheet's "Add photos", shows in the Map tab's own messenger, and
  "Add" sits above it once the sheet closes` in
  `app/test/features/map/map_messages_round5_qa_test.dart`, and deleted
  its `QA S04-32 AC1 (D04-10, today): …` test, which pinned the defect.
  The file's header comment says so, with the date.
- New `app/test/features/map/add_photos_messages_test.dart` (5):
  - from the feature sheet: a refused camera; "1 photo added" with a
    once-only message (gallery copy refused), joined; and "2 photos
    added" for photos still being prepared when the sheet closed, shown
    once they are saved. Each is in the Map tab's messenger only;
  - from the entry form, with the Map tab opened first so its messenger
    is in the tree: a refused camera, and the gallery-copy message after
    preparing. Both still show over the form, in the app's own messenger
    (MaterialApp's), and nothing shows in the Map tab.
- Without the fix (the sheet not passing `onMessage`), QA's unskipped test
  and the 3 feature sheet tests fail. The 2 entry form tests pass, as
  they should, since they check that the entry form didn't change.

*Results* (on `df39afd` plus this change): `flutter analyze` no issues;
`flutter test` 6,426 passed, 12 skipped, none failed (run again in full
after the container restarted). `american_spelling_test.dart` was run
again after this note was written. Changed files formatted with
`dart format`.

*For QA*

- The photo viewer's "photo deleted" message from the sheet already went
  through `onMessage` (S04-32). The entry form is the only other caller
  of `addPhotos`, and it passes no `onMessage`.
- A message shown while the sheet is open (for example "2 photos added")
  now waits under the sheet in the Map tab's messenger, as "Entry saved"
  does (S04-32 reading 3, observation 20), and its 4 seconds start when
  the sheet closes.

**QA (round 7, 2026-12-04, on `7d3a700`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 7: S04-27, S04-32
retest (D04-10)"). D04-10 is fixed: every message of "Add photos" from a
feature's sheet goes through the sheet's `onMessage` to the Map tab's
messenger, and the entry form, which passes none, is unchanged. QA's
round 5 D04-10 test is unskipped and passes, and its "today" test is
gone. S04-26's preparing count, `onPicked`, `onPrepared` and both
`finally` blocks are unchanged (the fix adds 4 lines to the sheet). AC1
to AC3 pass; AC4 needs a phone. QA added 7 tests in
`app/test/features/map/add_photos_messages_round7_qa_test.dart` (a
refused gallery, no camera, a failing camera or gallery, the intake's own
message, photos refused after their sheet closed, and "Add" tapped while
"2 photos added" shows). QA also made its own round 5 imagery test wait
on a wall-clock limit instead of a count of rounds (S04-24; observation
34).

### S04-33 Editing a shape: checks when a drag ends, the form's Size and "Discard?"

Status: Done (QA round 24 of v0.4.0; AC5 Needs device)
Traces: MAP-3, MAP-6, S03-6 AC4, S03-11 AC2 and AC6, D31 (accepted, O36); carried-over items 27 (observations 213 and 217) and 3 (observation 215)

**Acceptance criteria**

1. Given "Edit shape", while a handle moves, then its two edges are
   checked as today. When the drag ends, S03-6 AC4's full check runs once.
   A crossing found anywhere keeps its message and "Can't be measured"
   until it is fixed. The bar never shows a net acreage that Save would
   refuse. [widget]
2. Given the feature form for an area or a line, then its "Size" is worked
   out once per shape, not at each rebuild: typing in Name doesn't run the
   shape checks again. A test counts the checks through a seam. [widget]
3. Given "Edit shape" with the shape unchanged (no move, or moves that put
   every point back), when the user taps Cancel or Back, then the edit
   ends without asking. With the shape changed, "Discard changes to this
   shape?" shows with "Keep editing" and "Discard". "Discard" puts the
   shape back, and "Keep editing" stays in the edit with the moves.
   [widget]
4. Given "Edit shape" with a change, when a notification's Home route is
   tapped, then it asks first, as S04-19 AC5 says. "Keep editing" stays in
   the edit. [widget]
5. Given QA's device checklist item 65 (typing in the form of an area with
   2,000 points), then no lag is felt, and it is recorded. [manual, Needs
   device]

**Notes for the developer**

- **Files:** `app/lib/features/map/map_screen.dart` (the edit and its
  Cancel and Back), `app/lib/features/map/drawing/` (the bar and the
  texts), `app/lib/features/map/feature_form_screen.dart` (Size).
- It needs S04-22 (the feature form's guard) and S04-28 (`areaProblem`'s
  shape checks).
- The edit's "changed" compares the shape's points with those when the
  edit began, as S04-19's snapshot does for a form. It registers with
  S04-19's registry while changed.

**Handoff (developer)**

Built on 2026-12-05, on `820dfa5`, in one batch with S04-18. AC1 to
AC4 have tests; AC5 is `[manual, Needs device]` and not done (phone
steps below). No new package, no schema or stored format change. One new
text, the dialog's title (from "Texts and labels").

*What changed*

- `app/lib/core/domain/map/drawing.dart` (pure): `ShapeEdit` keeps an
  area's last full check (`_checked`: set when the edit begins, when a
  drag ends, and by a refused Save; kept in Undo's history). `drag` still
  checks only the moved vertex's two edges; without a crossing there, its
  `error` is the last full check's problem instead of null, so a crossing
  anywhere keeps its message and `acres` stays null ("Can't be
  measured"). New `dragEnded()` runs `validateArea` (Save's check) once
  for an area and sets `error` to its answer; a line is returned as it
  is. `changed` is unchanged (the points against those when the edit
  began); its doc now says moves that put every point back are no change.
- `app/lib/features/map/map_screen.dart`:
  - `_onVertexDragEnd` calls `dragEnded()` once per drag, only when a
    handle was held, so a stray end report runs nothing (AC1).
  - `_cancelEdit` (Cancel and system Back) asks "Discard changes to this
    shape?" through `askDiscardChanges(context, title:)` when the shape
    is changed; "Discard" ends the edit (the shape is back as saved),
    "Keep editing" leaves it with its moves and Undo history (AC3). It
    asks nothing while Save writes (as before, Cancel then just ends the
    edit). The question is shared (`_askingShape`): Cancel, Back and a
    reminder that come while it shows get the same dialog (D04-12).
  - The registry (AC4): each build registers the state with
    `formGuardsProvider` while the shape is changed and Save isn't
    writing, and unregisters it otherwise; `dispose` unregisters. Its
    `FormGuard`: `ask` returns true at once when unchanged or unmounted,
    else the shared question; `discard` unregisters and ends the edit.
    No `kept`: nothing waits on the answer, and a Back that shared the
    question ends the edit on its own "Discard" (a local `setState`, no
    navigation, so it can't undo the registry's `go`, unlike D04-12's
    form). `mayReplaceStack()`'s try/catch (observation 70) needs nothing
    more: a lower form that throws leaves the edit as it was.
- `app/lib/features/map/drawing/drawing_bar.dart`:
  `DrawingTexts.discardShapeTitle`. The buttons are `DiscardTexts`'.
  The dialog also shows `askDiscardChanges`' sentence, "What you changed
  here won't be saved." (the table lists only the title and buttons;
  S04-19's handoff and observation 70 have S04-33 use the same dialog).
- `app/lib/features/map/feature_form_screen.dart` (AC2): new top-level
  `shapeSizeLabel(shape)` (the length or acreage text, `areaAcres` for an
  area) and `shapeSizeLabelProvider`, the seam the test counts through.
  The form keeps `_size`, the label and the shape it was worked out for,
  and works it out again only for a different shape (`==`). S04-34 AC9
  and AC10 (Save) are untouched.
- No new surface for S04-43: the dialog is `askDiscardChanges`, already
  on the list.

*Tests* (new)

- `test/core/domain/map/shape_edit_checks_test.dart` (7, `[unit]` for
  AC1): QA round 12a's notched plot: a crossing made by one drag stays
  while another handle moves and after it is let go; fixing it clears the
  message when the drag ends; a crossing at the moved edges comes and
  goes while the handle moves, as today; a stored crossing area keeps its
  message; Undo brings back the full check's answer; a line is unchanged
  by `dragEnded`; 400 random drags, after each of which `acres` is null
  exactly when Save refuses.
- `test/features/map/shape_edit_discard_test.dart` (22): AC1 on the map
  (the notch, then the east bulge while held and let go, then the notch
  put back; a drag end with no drag changes nothing); AC3 for Cancel and
  Back alike (no move, moves put back, "Keep editing" with both moves
  still undoable, "Discard" writing nothing), system Back and a tap
  outside the dialog, Save never asking, a line edit asking too; AC4 (the
  registration follows the change, Undo and the end; a Home reminder asks
  first, "Keep editing" keeps the edit, the Map tab, the property and the
  row; "Discard" goes to Home with B current and the shape unsaved; no
  change goes on at once; a reminder during Cancel's question shares it,
  for "Discard" and "Keep editing"; a lower form that throws (observation
  70) or answers "Keep editing" leaves the edit with its moves); the
  texts.
- `test/features/map/feature_form_size_test.dart` (4, AC2): through the
  seam, an area's form works out its size once while Name and Notes are
  typed letter by letter and a type is chosen (a `setState`); a line's
  once; a point's never; `shapeSizeLabel`'s answers. Both form tests fail
  with the cache turned off (checked once).
- Checked by mutation once each: without the registration, 7 AC4 tests
  fail; without `dragEnded` in `_onVertexDragEnd`, the AC1 map test fails.

*Tests updated* (dated 2026-12-05 in the files; intended by AC1 and AC3)

- `test/core/domain/map/drawing_test.dart`, S03-11 AC6 "Save runs the full
  S03-6 AC4: a crossing between edges the moved point doesn't touch is
  caught there": after the drag, `error` is now the crossing (it was
  null); Save still refuses, as the test checks.
- `test/features/map/draw_shapes_test.dart`: "Cancel puts the shape back"
  and "system back while editing does what Cancel does" now answer
  "Discard" in the new dialog (`discardShapeChanges`); "Save runs the full
  S03-6 AC4 ... blocks Save, in the bar" now expects the message and
  "Can't be measured" after the drag (they were null and an acreage).
- `test/features/map/boundary_test.dart`, S03-12 AC6 "Edit shape" moves
  the boundary's points ... "Cancel" puts it back: answers "Discard".
- `test/features/map/draw_shapes_round12a_qa_test.dart`: QA's observation
  213 test pinned that the message went and the net acreage showed after
  another point moved. It now expects the message and "Can't be measured"
  (renamed to say so); Save, Undo and the rest are as they were.
- `test/core/domain/map/shown_accuracy_round8_qa_test.dart`: the scan of
  `lengthLabel`'s callers names `feature_form_screen.dart shapeSizeLabel`
  instead of `_FeatureFormState.build` (the call moved; still a length).
- `test/support/discard_helpers.dart`: `discardShapeDialog` and
  `discardShapeChanges`.

*Readings taken*

- **"Once" when the drag ends:** `dragEnded` runs per drag end that
  follows a held handle. While a handle is held only its two edges are
  checked, as AC1 says "as today", so a shape squeezed under the minimum
  area shows its tiny acreage until the handle is let go; then the full
  check answers.
- **The full check is Save's (`validateArea`),** so the point limit is in
  it: a stored area of more than 2,000 points (a later version's) keeps
  "A shape can have up to 2,000 points…" and "Can't be measured" through
  its drags, where before a drag cleared it and showed an acreage that
  Save refused. That is AC1's last sentence; flag it if the owner wants
  such an area measured while edited.
- **While Save writes,** the edit isn't registered and Cancel or Back
  don't ask: the moves are being saved, so a tapped reminder goes on and
  the save completes (S04-47's note says a map edit isn't busy). Cancel
  during the write still ends the edit at once and the write lands, as
  before; not changed here.
- **The shared question:** after "Discard", Back ends the edit itself;
  the registry's `discard` then finds it ended. With "Keep editing" from
  a form under it, nothing is dropped by the registry, but a Back that
  shared the question still ends the edit (the same outcome as
  `DiscardGuard`'s Back after D04-12).
- **AC2's "once per shape":** the shape is compared with `==`, so the
  route building the form again with an equal shape doesn't count again.
  The edit form shows no "Size" (as before), so only new features use it.

*For QA*

- Concern outside this story: `_saveEdit` reads `widget.property.id`
  after its write, so if another property became current while a
  boundary's write was in flight, the acreage offer would go to the new
  property. Not reachable in a test without a slow write; left as is.

*Phone steps for AC5 [manual, Needs device] (not done)* (QA's device
checklist item 65, observation 217)

1. On a release or profile build, open the Map tab on a property and
   draw an area with the Points tool, tapping as many points as is
   practical (the new area form shows "Size" only for a shape just drawn,
   and no tool or seed draws 2,000 points into it; the seeded backup's
   2,000-point shape is the boundary, whose Finish opens its own sheet).
   Record the number of points.
2. Tap Finish. In the form, type a 20-letter name quickly, then delete
   it, then type in Notes.
3. Expect no lag between key presses and the letters showing. Record any
   felt lag, the phone, and the point count.
4. Optional, for AC1: with the seeded 2,000-point boundary (S03-8 AC16),
   "Edit shape", drag a handle and let go: record whether letting go
   stalls (the full check runs once then, about 32 ms on the host).

*Checks* (with S04-18, above)

`flutter analyze`: no issues. Full `flutter test`, in five folder groups
(two at a time): 7,709 passed, 12 skipped, none failed (65 min of test
time, about 33 min on the clock). 45 tests are new (12 for S04-18, 33
for S04-33). `build_runner` leaves the tree unchanged. Only the changed
and new files were formatted (the changed ones needed nothing). The
known `tile_store_round5_qa_test.dart` flake didn't show.

**QA (round 24, 2026-12-05, on `c688b2b`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 24: S04-18 and
S04-33"); AC1 to AC4 pass, AC5 is `[manual, Needs device]` (the owner's
phone steps, from the handoff, are in the report). `dragEnded()` runs
Save's `validateArea` once per held drag (a pointer cancel ends a drag
too); a crossing keeps its message and "Can't be measured" until fixed;
once a handle is let go the bar measures exactly when Save would take
the shape (3,000 random held moves and 600 drags), including the point
limit: a stored area of 2,001 points stays refused through its drags.
While a handle is held, a shape squeezed under 1 square meter shows
"<0.1 acres" until let go; QA reads AC1 as allowing it ("as today" for
the held check, and Save refuses it even with a second finger), and
records it as observation 92 (low). "Size" is worked out once per shape
and nothing else in the form runs a shape check. "Changed" compares the
points with those when the edit began. The registry without `kept` is
safe, also with a changed form under the edit and with a `discard` that
throws (observation 77; observation 95 for S04-35 AC13). The dialog's
sentence "What you changed here won't be saved." isn't in the texts
table (observation 94, trivial). While Save writes, the edit isn't
registered and Cancel doesn't ask, as S04-47's note has it. The changed
existing tests keep their checks except what AC1 and AC3 change, each
with a dated note; QA agrees with the rename of its observation 213 test.
QA agrees with readings 1 to 5. The developer's suspected bug is real:
**D04-13** (minor, outside this story's criteria, in S03-12's offer):
when another property becomes current while a boundary's write is in
flight, "Use the boundary's acreage?" is offered to that property, and
"Use" writes its total acres; QA's failing test is skipped with the ID.
QA added 6 unit tests in
`app/test/core/domain/map/shape_edit_round24_qa_test.dart` and 12 widget
tests (1 skipped, D04-13) in
`app/test/features/map/shape_edit_round24_qa_test.dart`.


### S04-34 Failed writes show a message

Status: Done
Traces: PLN-7 (item 1), MAP-5, MAP-6, LOG-1, PHO-5 (item 7), D11, NFR-15; carried-over items 1 (observation 170) and 7 (observations 195, 216 and 236); MAP-9 and v0.4.0 observations 28 and 20 (AC6 and AC7, added on 2026-12-04); PHO-1, S03-15 AC4, S04-39 AC2 and v0.4.0 observation 46 (AC8, added on 2026-12-04); PLN-1, MAP-4, SCH-6, IMP-2, IMP-4, D31 (accepted, O36), S04-22 AC7, S04-25 AC6 and v0.4.0 observations 78 and 76 (AC9 and AC10, added on 2026-12-04)

Plumbing story. A refused or failed write shows a message instead of
nothing. Before sync, only a broken database reaches these paths; with
sync, another phone's change can make a write refuse.

*(Added on 2026-12-04 from v0.4.0 observations 78 and 76.)* AC9 adds the
property form, the chore editor and the practice editor, whose Saves show
nothing when the write fails; a value another writer stored already
reaches the property form's (QA's observation 164 test). AC10 changes the
same four Saves (with the feature form's): while their write runs, Back
and a tapped reminder show a message instead of "Discard changes?", as
S04-25 does for the entry form. Both are built in one pass per form.

**Acceptance criteria**

1. Given "Edit plan" closing, when `isEditUnchanged` or `discardEdit`
   throws, then the wizard closes to the Plan screen as with a changed
   draft: the draft stays, and the Plan screen's card offers to continue
   it. No error goes unhandled. [widget]
2. Given the Move save on the map, when `setGeometry` refuses with an
   `ArgumentError` or a `StateError`, then "The point couldn't be moved."
   shows, as for an `Exception`. [widget]
3. Given the entry form's Save, when `setFeatures` refuses with an
   `ArgumentError` or a `StateError`, then "The entry couldn't be saved."
   shows, and the form stays open with its values. [widget]
4. Given "Delete boundary", when `clearBoundary` refuses with a
   `StateError`, then "The boundary couldn't be deleted." shows. [widget]
5. Given the Entry screen's and Property details' document kind and
   "Remove", then `setKind` and `softDelete` are awaited. A failure shows
   "The change couldn't be saved." (`photoChangeFailedMessage`), and the
   list shows what is stored. [widget]
6. Given "Show" (the snack bar's after a feature is added, or a feature
   sheet's), a chip in the filter sheet or its "Clear", when saving the
   property's filter fails with an `Exception`, an `ArgumentError` or a
   `StateError`, then "The change couldn't be saved." shows, and the map,
   the sheet's "Your filters hide this feature." line and the stored
   filter stay as they were. From an open sheet it shows as AC7 says.
   Added on 2026-12-04 from v0.4.0 observation 28. [widget]
7. Given a feature's sheet or the boundary's sheet that stays open after
   a write from it fails ("The feature couldn't be deleted.", "The
   boundary couldn't be deleted."), then the message shows over the open
   sheet, where it can be read, rather than waiting under it until the
   sheet closes. Messages after a success, such as "Entry saved", still
   wait in the Map tab's messenger (S04-32 AC1). Added on 2026-12-04 from
   v0.4.0 observation 20. [widget]
8. Given a feature's sheet with two or more prepared photos (a gallery
   pick), when their save fails (`FeatureService.addPhotos` throws an
   `Exception` or a `StateError`), then the message reads "The photos
   couldn't be added. Try again.", with the intake's own lines after it
   as today (for example "c.jpg couldn't be added."). With one prepared
   photo (a camera photo, or a pick where only one could be read) it
   still reads "The photo couldn't be added. Try again." A refusal by the
   limit keeps its own message, and nothing else S04-39 settled changes:
   nothing says a photo was added, the files are discarded and the
   preparing count goes to 0. Added on 2026-12-04 from v0.4.0
   observation 46. [widget]
9. Given the property form (Add or Edit), the chore editor (new or
   editing) or the practice editor (in the import wizard or "Edit plan"),
   when Save's write fails with an `Exception`, an `ArgumentError` or a
   `StateError`, then the form shows "The property couldn't be saved.",
   "The chore couldn't be saved." or "The practice couldn't be saved."
   respectively, as the feature form shows "The feature couldn't be
   saved.". No error goes unhandled. The form stays open with its values,
   Save can be tapped again, and Back still asks (S04-22 AC7). The feature
   form's Save shows its message for an `ArgumentError` or a `StateError`
   too, as it does for an `Exception`. The S04-22 AC7 tests "when Save
   fails, …" of the three forms and QA's `QA S03-29 (observation 164): …`
   (`property_screens_qa_round9b_test.dart`), which expect the error to
   reach the zone with no message, change to expect this, each with a
   dated note naming observation 78. Added on 2026-12-04 from v0.4.0
   observation 78. [widget]
10. Given the property form (Add or Edit), the feature form, the chore
    editor or the practice editor, from the tap on Save until its save
    ends (the check of the fields, then the write), then the form passes
    `busy` to its guard (S04-19's `DiscardGuard`), changed or not, and:
    - Back (the app bar's or system back) shows "Saving… The form closes
      when it's saved." The form doesn't close, and "Discard changes?"
      doesn't show.
    - A notification's Home route (`/home?propertyId=B`) tapped meanwhile
      shows the same message, with no dialog: the tap is dropped and the
      current property doesn't change (S04-25 AC6's rule for a form that
      passes `busy`).
    - When the write ends and it saved, the form closes as today (Add
      property goes Home with the new property selected; the feature form
      returns to the map with its result), with no dialog left open, no
      other route closed and no error. When it failed, AC9's message shows
      (the feature form's "The feature couldn't be saved."), the fields
      can be changed again with their values, the form is registered only
      while it has a change, and Back asks as S04-22 AC7 says.
    - When the check of the fields fails, Save ends there: the errors
      show as today, and Back asks while the form has a change.

    The notification case needs one test for the four forms, since they
    register through the same guard; Back and the end of the write need
    one test per form. QA's three `QA S04-22 (observation 76, as built):
    …` tests (`app/test/features/forms/s04_22_forms_round20_qa_test.dart`)
    change to expect this, each with a dated note naming observation 76.
    Added on 2026-12-04 from v0.4.0 observation 76. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/import/import_wizard_screen.dart`
  (`_closeEdit`, about line 110), `app/lib/features/map/map_screen.dart`
  and `move_point.dart`, `app/lib/features/map/boundary_sheet.dart`,
  `app/lib/features/log/entry_form_screen.dart`,
  `app/lib/features/log/entry_screen.dart`,
  `app/lib/features/properties/property_documents_section.dart`.
- Catch `ArgumentError` and `StateError` beside `Exception`, not every
  `Error`: other errors are bugs and should still surface in tests.
- Use fake repositories that throw, as QA's existing failure tests do.
- (Added on 2026-12-04 for AC6 and AC7.) **Files:**
  `app/lib/features/map/map_data.dart` (`showHiddenFeature`, which today
  leaves the map as it was with no message),
  `app/lib/features/map/filters_sheet.dart` (the chips and "Clear",
  `_saveFilter`), `app/lib/features/map/feature_sheet.dart` and
  `boundary_sheet.dart` (`_messages`). "The change couldn't be saved." is
  `photoChangeFailedMessage`, as AC5 uses. For AC7, one way is the
  sheet's own `ScaffoldMessenger` around its content, used only for a
  failure while the sheet stays open. S04-32 AC1's tests pass unchanged.
- (Added on 2026-12-04 for AC8.) The message is chosen in
  `app/lib/features/map/feature_sheet.dart`'s `onPrepared` `catch`
  (`photoFailedMessage`, about line 304), by the number of photos given
  to the save (`photos.length`), not the number picked. Put the new text
  beside `photoFailedMessage` in
  `app/lib/core/domain/photos/photo_messages.dart` (a second constant, or
  a function of the count). Leave `add_photos_sheet.dart`'s camera and
  picker failure (`PhotoSourceFailure.failed`) as it is: it is always
  about one photo. QA's round 12 test of a pick of three where c.jpg
  can't be read and the save fails
  (`app/test/features/map/photo_not_stored_round12_qa_test.dart`)
  expects the singular for two photos; change that expectation to the
  plural with a dated note naming observation 46, as S04-39 AC7 did for
  round 11's tests. Tests of one photo stay as they are.
- (Added on 2026-12-04 for AC9 and AC10, v0.4.0 observations 78 and 76.)
  **Files:** `app/lib/features/properties/property_form_screen.dart`
  (`_save`), with its new text where S04-16 left the form's texts
  (`property_texts.dart` or its successor);
  `app/lib/features/schedule/chore_editor.dart` (`_save`, `_close`, the
  text beside `saveChoreLabel`);
  `app/lib/features/import/practice_editor_screen.dart` (`_save`, the
  text beside the editor's others);
  `app/lib/features/map/feature_form_screen.dart` (`_save`,
  `_validateAndSave`'s `on Exception`, `_close`); and
  `app/lib/core/domain/form_changes.dart` (`DiscardTexts`, for the general
  "Saving…" text, for example `DiscardTexts.saving`). Tests:
  `app/test/features/properties/property_form_discard_test.dart`,
  `app/test/features/map/feature_form_discard_test.dart`,
  `app/test/features/schedule/chore_editor_discard_test.dart`,
  `app/test/features/import/practice_editor_discard_test.dart`, and the
  QA tests AC9 and AC10 name.
- **What the fix runs into** (QA round 20, "S04-25 AC6 and S04-22's
  forms"):
  - The property form and the chore editor set `_saving` without
    `setState`, and reset it in `finally` without one, so `busy: _saving`
    wouldn't rebuild the guard. Set and clear it with `setState` (the
    reset only while `mounted`).
  - The property form, the chore editor and the practice editor set
    `_saving` after `validateAndReveal`, which awaits; the feature form
    sets it first. Set it first in all four, and clear it when the check
    fails, so `busy` covers the check too: a "Discard changes?" opened
    during the check would otherwise still be showing when the write
    starts.
  - None of the four has an `onBusy` message. Each passes one that shows
    the general text, the same way S04-25 shows the entry form's (hide the
    current message first, so repeated Backs don't queue copies).
  - Their Saves close with `router.pop()` (the feature form with
    `router.pop(result)`), which pops whatever route is on top: during the
    write that was "Discard changes?" (on the feature form, a debug
    assertion, since the dialog's route expects a `bool`). With `busy`
    passed, no dialog can open during the write, so the form is on top.
    *(Changed on 2026-12-05 from v0.4.0 observation 84.)* A dialog
    can't, but a reminder whose route is pushed (a practice chore's
    `/log/new`, the Agenda, Property details) still opens over a busy
    form today, and the pop would then close that screen instead.
    S04-47, built right after this story, drops such a tap while a form
    is busy; it covers these four forms through the `busy` that AC10
    passes, so nothing more is needed here.
    Still check `mounted` before each close: the property form's Edit
    pops with no check today, and the practice editor pops whether or not
    it is mounted.
- AC9 catches the write only (`PropertyService.save`, the reminder
  repository's `add` or `update`, the plan repository's `addPractice` or
  `updatePractice`). What follows a saved write is unchanged: if Add
  property's `selectCurrentProperty` fails, the property is saved, and
  that path stays as it is.
- With S04-25 merged, a guard whose `busy` is true is registered changed
  or not (S04-25 AC6), so an unchanged Edit property whose Save is
  writing also refuses a tapped reminder with the message. Nothing else in
  S04-22 changes: `_closing` still feeds `leaving`, and `_inputs()` is
  independent of `busy`.
- Holding a write: QA's round 20 file has a gated reminder repository and
  a held feature repository; a refused write: `refuseWrites`
  (`app/test/support/form_discard_helpers.dart`) gives an `Exception`; for
  `ArgumentError` and `StateError` use fakes that throw, as AC2 and AC3
  do. Probes: with `busy` taken out of a form, its AC10 test fails; with
  its catch taken out, its AC9 test fails.
- The practice editor's wizard prompts ("Discard this plan import?",
  "Discard this edit?", "Discard your plan changes?") are unchanged.

**Handoff (developer, 2026-12-05)**

Built on 2026-12-05, on `51f6613`, with D04-13 in the same batch. AC1 to
AC10 have tests (all `[widget]`). No package, schema, stored format,
route or surface change. New texts, as "Texts and labels" has them:
"Saving… The form closes when it's saved.", "The photos couldn't be
added. Try again.", "The property couldn't be saved.", "The chore
couldn't be saved." and "The practice couldn't be saved.".

*Shared pieces*

- `app/lib/core/domain/write_refusal.dart` (new, pure Dart):
  `isWriteRefusal(error)` (an `Exception`, an `ArgumentError` or a
  `StateError`; any other error is a bug and surfaces) and
  `writeSucceeded(write)`, which runs a write and returns false for a
  refusal, rethrowing anything else.
- `app/lib/core/widgets/failed_write.dart` (new): `saveOrSay(messenger,
  write)`, a change saved at once that, when refused, shows "The change
  couldn't be saved." (`photoChangeFailedMessage`) (AC5).
- `app/lib/core/widgets/sheet_messenger.dart` (new): `SheetMessenger`, a
  sheet's own `ScaffoldMessenger` (AC7). It stacks a transparent
  `Scaffold` the size of the sheet's content over it, under
  `IgnorePointer`, so the content keeps its own size and every tap
  reaches it; `show(message)` puts a message over the sheet and returns
  false once the sheet has gone. `ScaffoldMessenger.of` under it still
  finds the outer one, so nothing else the sheets show moves.
- `app/lib/core/widgets/saving_notice.dart` (new): `SavingNotice`, the
  four forms' `onBusy` (AC10): shows "Saving… The form closes when it's
  saved." (`DiscardTexts.saving`, in `core/domain/form_changes.dart`)
  after hiding the current message, once while it shows (repeated Backs
  don't queue copies), and `hide()` takes it away when the save ends, so
  AC9's message shows at once and a closed form leaves nothing behind.
  The entry form keeps its own (S04-25); S04-47 can use this class or
  pass its own text.

*Per criterion*

1. `import_wizard_screen.dart` `_askAndDiscardUnchanged`: a refused
   `isEditUnchanged` returns "close" (as a changed draft does), and
   "Discard"'s `discardEdit` runs through `writeSucceeded`, so the wizard
   closes either way and the draft stays when it wasn't discarded.
2. `map_screen.dart` `_confirmMove`: the write goes through the screen's
   existing `_written`, which takes the three types; "The point couldn't
   be moved." shows and moving goes on.
3. No code change: `entry_form_screen.dart` already caught the three
   types (S03-16). Tests added for `setFeatures` refusing.
4. `boundary_sheet.dart` `_delete` (and `useBoundaryAcres`' write, which
   lacked `StateError`) go through `writeSucceeded`.
5. `entry_screen.dart` and `property_documents_section.dart`: `setKind`
   and `softDelete` are awaited through `saveOrSay`; the list is the
   stream of what is stored, so a refused change leaves it as it was.
6. `map_data.dart`: `showHiddenFeature` returns whether it saved, and new
   `saveMapFilter` does the same for a whole filter. The snack bar's
   "Show" and the filter bar's "Clear" (`map_screen.dart`) say "The
   change couldn't be saved." in the Map tab's messenger; the sheet's
   "Show" (`feature_sheet.dart`) and the filter sheet's chips and "Show
   everything" (`filters_sheet.dart`) say it over the open sheet (AC7).
   The filter sheet's chips go back to what they showed before the tap,
   unless another tap came since (its own save decides then). The map and
   the stored filter never changed, since nothing was written.
7. The feature sheet, the boundary sheet and the filter sheet are
   wrapped in `SheetMessenger`. A failure while the sheet stays open
   ("The feature couldn't be deleted.", "The boundary couldn't be
   deleted.", "Total acres couldn't be changed." from "Use as total acres",
   AC6's "The change couldn't be saved.") shows over it; if the sheet
   has gone it falls back to the Map tab's messenger as before. Messages
   after a success ("Entry saved", "2 photos added") are untouched and
   still wait in the Map tab's messenger. The feature sheet's delete now
   also takes `ArgumentError` and `StateError`.
8. `photo_messages.dart`: `photosFailedMessage` and
   `photosNotAddedMessage(count)`; `feature_sheet.dart`'s `onPrepared`
   catch uses it with `photos.length` (the photos given to the save).
   The limit's refusal, the discard and the preparing count are as
   S04-39 left them.
9. and 10. One pass per form (`property_form_screen.dart`,
   `feature_form_screen.dart`, `chore_editor.dart`,
   `practice_editor_screen.dart`), the same shape in each: `_save` sets
   `_saving` with `setState` before anything else and clears it in
   `finally` (only while mounted and not closing), so `busy` covers the
   check of the fields too; `_validateAndSave` does the check, then
   catches only the write (`PropertyService.save`, the reminder
   repository's `add`/`update`, the plan repository's
   `addPractice`/`updatePractice`, the feature repository's
   `add`/`update`) with `isWriteRefusal`, shows the form's message and
   returns; after a saved write it checks `mounted` before closing. Each
   passes `busy: _saving` and `onBusy` (its `SavingNotice`). What follows
   a saved write is unchanged (Add property's `selectCurrentProperty` is
   outside the catch). A second tap on Save while one runs, or once
   closing, does nothing. New texts: `propertySaveFailedMessage`
   (`property_texts.dart`), `choreSaveFailedMessage` (beside
   `saveChoreLabel`), `practiceSaveFailedMessage` (top of the practice
   editor's file, where it has no text constants of its own otherwise);
   the feature form keeps `FeatureFormTexts.saveFailed`.

*D04-13: fixed.* `map_screen.dart`: `_saveEdit` and `_saveBoundary` keep
the property's id from before the write; after it lands they go on only
while that property is still current (`_isCurrent`), so no offer is made
to, and no camera fit happens on, a property that became current
meanwhile. `_offerBoundaryAcres(propertyId, acres)` reads and offers for
that id, and checks again after its read. A failed write after a switch
no longer touches the new property's tool state. The drawn-anew boundary
(`_saveBoundary`) had the same flaw, with a camera fit too; it is fixed
the same way. QA's `QA S04-33 D04-13: …` test is unskipped and its two
"(as built)" tests deleted (dated note in the file).

*Tests* (new, 75)

- `test/features/import/edit_close_fails_test.dart` (7, AC1): each of
  the three types from `isEditUnchanged` (closes with no dialog) and
  from `discardEdit` (after "Discard"); the draft stays, the card
  shows, "Continue editing" reopens the same draft; nothing reaches the
  zone; a working check still asks.
- `test/features/map/failed_writes_map_test.dart` (20): AC2 (three
  types; the point stays as stored); AC4 (`ArgumentError`, `StateError`;
  over the sheet; the boundary stays); AC6 (a chip with each type: over
  the sheet, chip back, map and stored filter as they were; "Show
  everything"; "Clear" with each type in the Map tab; the sheet's "Show"
  with `ArgumentError` and `StateError` over the sheet, the line stays);
  AC7 (the feature sheet's failed delete over the sheet, not in the Map
  tab; "Delete" still takes a tap through the message; gone with the
  sheet); AC8 (two photos with an `Exception` and a `StateError`: plural,
  both discarded, preparing 0; one photo: singular; a pick of three
  where one was read: singular, then the two unreadable lines).
- `test/features/log/failed_writes_log_test.dart` (14): AC3
  (`setFeatures` refusing with `ArgumentError` and `StateError`: the
  message, the form open with its notes and feature, nothing stored);
  AC5 (kind and "Remove", three types each, on the Entry screen and on
  Property details).
- `test/features/forms/save_busy_test.dart` (31), per form (property
  Edit, feature Edit, chore editing, practice in the import wizard): AC9
  with `ArgumentError` and with `StateError` (message, no zone error,
  values kept, Save tapped again writes again, Back asks); AC10 with each
  back (message twice, one snack bar, no dialog, form stays; when the
  write ends the form closes once, nothing left open, the screen under it
  shows, not registered, saved; the feature form's route returns its
  result); Back, then a failed write (AC9's message at once, "Saving…"
  gone, fields change again, registered while changed, Back asks); a Home
  reminder for another property while the write is held (message, no
  dialog, tap dropped, current property unchanged, then saved). Also:
  Back during the property form's check (the scroll to the first error)
  shows "Saving…", then the check fails and Back asks; an unchanged
  chore is registered only while its write runs; AC9 on Add property, a
  new chore, a new point (`StateError`) and the practice editor in "Edit
  plan"; AC10 on Add property (Home with the new property current).
- `test/features/map/boundary_offer_d04_13_test.dart` (3): D04-13 by
  S04-5's route during "Edit shape"'s write, and for a boundary drawn
  anew (no offer, no camera move); the offer is unchanged when the same
  property stays current.

*Existing tests changed* (each with a dated note naming its observation)

- Observation 78 (AC9): `property_form_discard_test.dart`,
  `chore_editor_discard_test.dart`, `practice_editor_discard_test.dart`
  (S04-22 AC7 "when Save fails, …": now the message, nothing in the zone,
  and a second Save), and `property_screens_qa_round9b_test.dart` (`QA
  S03-29 (observation 164): …`: the `ArgumentError` now shows "The
  property couldn't be saved." and nothing reaches the zone). The feature
  form's S04-22 AC7 test passed unchanged.
- Observation 76 (AC10): `s04_22_forms_round20_qa_test.dart`, QA's three
  `QA S04-22 (observation 76, as built): …` tests, now expect "Saving…"
  with no dialog and the form closing once saved (the feature form with
  its result and no assertion).
- Observation 20 (AC7): `map_messages_test.dart`, S04-32 AC1's two
  "The boundary couldn't be deleted." tests (both phones) and its "Use as
  total acres" test, and `map_messages_round5_qa_test.dart`'s `QA S04-32
  AC1 (observation): …`: the failure now shows over the open sheet and
  goes with it. New helper `expectOverSheet` in `map_messages_test.dart`.
- Observation 28 (AC6): `show_hidden_feature_round6_qa_test.dart`'s two
  reading 5 tests now expect "The change couldn't be saved." (over the
  sheet; in the Map tab after the snack bar's "Show").
- Observation 46 (AC8): `photo_not_stored_round12_qa_test.dart`'s pick
  of three where c.jpg can't be read now expects the plural, and so does
  `feature_photos_deleted_with_test.dart`'s `S04-36 AC5: a save that
  fails: …`, whose failed save is of two prepared photos (not named in
  AC8's notes, but it is the same case).
- D04-13: `shape_edit_round24_qa_test.dart` (see above).

*Probes* (each fix broken, its tests seen failing, then restored):
`busy` taken out of each form (its AC10 tests fail); each form's catch
made to rethrow, and the feature form's put back to `on Exception` (its
AC9 tests fail); AC1's two catches; AC2's write back to `on Exception`;
`isWriteRefusal` narrowed to `Exception` (AC1, AC4, AC5, AC6, AC8 fail);
`SheetMessenger.show` always declining (AC4, AC6, AC7 and the changed
S04-32 tests fail); the plural (AC8); `saveOrSay`'s message (AC5); the
filter sheet's message and revert, the map's "Clear" and snack bar
"Show", and the sheet's "Show" (AC6); D04-13's `_isCurrent` (the two new
tests fail; with `_offerBoundaryAcres` also reading `widget.property`
again, QA's test fails too).

*Results*: `flutter analyze` reports no issues; `build_runner` leaves the
tree clean; the full `flutter test`, run in seven folder groups (two at a
time), passes: 7,889 tests, 12 skipped, about 35 minutes of test time
(about 20 minutes on the clock). `system_bar_scan_test.dart`,
`layers_test.dart` and the American spelling tests pass in it. Every
file this story changed is formatted with `dart format`.

*Readings*

- **AC7 against S04-32 AC1.** S04-32 AC1 says a failed boundary delete
  shows in the Map tab's messenger, and its tests pinned that; AC7 says
  it now shows over the open sheet. I read AC7 as superseding S04-32 AC1
  for failures while a sheet stays open, so those tests changed (above).
  The note "S04-32 AC1's tests pass unchanged" holds for its success
  messages ("Entry saved"), not for the failed delete; please confirm.
- **Which failures show over a sheet.** Every failure from a sheet that
  stays open: the two deletes, "Use as total acres" and AC6's filter
  messages. Not the photo flow's messages (AC8's included): S04-32 and
  D04-10 settled that the flow's messages go to the Map tab's messenger
  because the flow outlives the sheet, and its success and failure lines
  come in one message; they still wait under an open sheet. A story
  could move them if wanted.
- **"Clear"** in AC6 is the filter bar's "Clear" on the map; the filter
  sheet's "Show everything" is treated like a chip.
- **The fields while busy (AC10).** The four forms aren't locked while
  Save runs (the entry form is, by S04-25 AC1); AC10 doesn't ask for it.
  Typing during the write changes nothing saved; a saved form closes.
- **"Saving…" during the check.** As AC10 says, Back during the check of
  the fields (for example the 200 ms scroll to the first error) shows
  "Saving…" too, though the check then fails.
- **The property form's address lookups** close when Save starts (S04-3
  AC6) and stay closed after a failed write, so suggestions don't come
  back until the form is opened again. Reopening them was outside AC9.
- **Delete during a busy Save** (chore and practice editors): not
  blocked; it closes the editor and the save's close then finds it
  unmounted and does nothing. Unchanged from before.

*For QA*

- The `SheetMessenger` layout on a phone (the message's place at the
  bottom of a short boundary sheet and of a dragged feature sheet), and
  that it reads well in dark mode; widget tests check it is drawn within
  the sheet and the screen only.
- S04-43: no new surface; the sheets are the same routes. The sheet's
  Scaffold takes no taps.

**QA (round 25, 2026-12-05, on `ef48c8a`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 25: S04-34 and
D04-13"); AC1 to AC10 pass. The developer's tests cover each criterion
with the three types where the criterion names them; QA read each write
path: the four forms set `_saving` with `setState` before the field
check, clear it in `finally`, catch only the write, check `mounted`
before closing and pass `busy` and `onBusy`. QA confirms the reading of
AC7 against S04-32 AC1: AC7, the later and specific criterion, names the
failed boundary delete and keeps S04-32 AC1 only for success messages
("Entry saved" and "2 photos added" still wait in the Map tab's
messenger, their tests unchanged); S04-32 AC1's text needs a dated note
(observation 102). `SheetMessenger` takes no tap or drag (a drag from
the message scrolls the sheet), and a screen reader gets the message as
a live region with the sheet's buttons still actionable; on a short
sheet it covers the last button for 4 seconds (observation 98, phone
check). QA agrees with the other readings ("Clear" is the filter bar's,
"Show everything" is a chip, "Saving…" during the check is AC10's own
words, the photo flow's messages stay in the Map tab), and with the
changed tests, S04-36 AC5's two-photo test included. **D04-13 is
fixed** (retested: QA's test unskipped and passing, the "(as built)"
tests gone, and a new test for the offer's second check). One new
defect, outside this story and not caused by it: **D04-14** (minor),
"Edit shape" from the boundary's sheet opens on the property that became
current while the boundary was read, and Save writes the first
property's shape as its boundary (`_openBoundary`; QA's failing test is
skipped with the ID). Observations 96 to 103: two overlapping failing
chip saves can leave a chip showing what isn't stored (96); a chip's
save that fails after the filter sheet closed says nothing (97);
`isWriteRefusal` also takes `RangeError`, `IndexError` and the
collections' `StateError`s (100); notes for S04-47 (103). QA added 6
unit tests in `app/test/core/domain/write_refusal_round25_qa_test.dart`,
3 widget tests in
`app/test/features/forms/s04_34_forms_round25_qa_test.dart` and 11
widget tests (1 skipped, D04-14) in
`app/test/features/map/s04_34_map_round25_qa_test.dart`.

### S04-35 Housekeeping

Status: Failed QA (D04-19, minor; QA round 31)
Traces: D10 (observation 276); carried-over item 28 (observations 256, 221, 237, 238 and 276), triage R1.4 and R2.7; v0.4.0 observations 9, 17 and 31 (added on 2026-12-04); v0.4.0 observations 47 and 43 (AC9) and the main session's request to format the code (AC10 and AC11), added on 2026-12-04; v0.4.0 observations 75 (AC3), 56 (AC9) and 51 (AC12, S04-43 AC5), added on 2026-12-04; D31 (accepted, O36), S04-19 AC5 and v0.4.0 observation 77 (AC13), added on 2026-12-04; D28, S04-16 AC9 and v0.4.0 observation 80 (AC14), added on 2026-12-05; S04-33 AC4 and v0.4.0 observation 95 (AC13's wording and QA's round 24 test), added on 2026-12-05; S04-34 AC6 and v0.4.0 observations 96 and 97 (AC15), S04-34 and v0.4.0 observation 101 (AC16), v0.4.0 observation 107 (AC9), and D04-15 (D30, D21, NFR-7; fixed in this story's batch), added on 2026-12-05

Plumbing story, last and alone. No user meets any of these, except AC7's
channel description, which shows only in Android's notification settings
for the app, and AC15's filter messages, which only a refused settings
write brings. Its batch also fixes D04-15 (see the notes), which waits for
S04-45 because both change the real map surface.

**Acceptance criteria**

1. Given the tests, then `stored_files_qa_test.dart`'s test name adds
   "and documents deleted more than 30 days ago" (observation 238), and
   `chores_screen_test.dart`'s "S03-4 AC7: a Weekly practice preselects
   Weekly and Monday; a Monthly practice preselects Monthly and day 1, …"
   is renamed for what it checks since S04-29 AC4: a day chosen under one
   kind keeps a practice's preset from applying. The rename was added on
   2026-12-04 from v0.4.0 observation 31. [unit]

   *Changed on 2026-12-04 from v0.4.0 observation 31:* AC1's first half
   (`map_legend_test.dart`'s "S03-13 AC5: the year is kept (Q120)" to say
   Q121, observation 256) is dropped. S04-31 renamed that test when it
   changed it: "S03-13 AC5, S04-31 AC1: the year is no longer kept:
   "Show" sets "Any year" (Q121)".
2. Given `app/pubspec.yaml`, then a comment beside `flutter_map` reads
   "re-check `FlutterMapSurface._remount` on upgrade" (observation 221).
   [manual: read in review]
3. Given `lib/`, then `FormPhotoList.addPrepared`,
   `PhotoRepository.existingOn` (observation 237),
   `LookupCheckTexts.entry` and `FeatureActivityChoices.isOutsidePlan`
   (R1.4) are gone. Tests that used `isOutsidePlan` use what the app uses
   (`outsidePlan`), and `flutter analyze` reports no issues. Gone too:
   `OverviewData.fitKey` (`app/lib/features/map/overview_data.dart`) and
   `texasFit` in `app/test/features/map/map_overview_test.dart`, unless a
   story merged before S04-35 has started to use one (say so in the
   handoff). The last sentence was added on 2026-12-04 from v0.4.0
   observation 75. [unit]
4. Given `debug_checks.dart`, then its comment names About's app bar icon,
   not "Developer checks" (R1.4). [manual: read in review]
5. Given the location service's provider, then it lives in `core/data/`,
   and the layers test checks that `core/platform/` imports nothing from
   `core/data/` (observation 276, D10). [unit]
6. Given the property map's empty card, then its condition is written out:
   no boundary, no feature with a readable shape and no map point (S04-4
   AC5), not "the start is Texas" (`MapView.isEmpty`, R2.7). The card
   tests of S04-4, S04-11 and S04-3 AC10 pass unchanged. [widget]
7. Given the "Reminders" notification channel, then its description
   reads "Practice windows, the annual report, repeating chores and when
   reminders stop", since the last notification (S04-20 AC3) is on it.
   Its id (`reminders`) and its name are unchanged (D6). Added on
   2026-12-04 from v0.4.0 observation 9. [unit]
8. Given S03-14 AC8 ("huge numbers never throw"), whose test's "−14:00"
   is ignored since S04-26 AC1 so that it now takes the wall-clock path,
   then a new test reads "9999:12:31 23:59:59" with "−12:00" as an
   instant in year 10000, with nothing thrown. S03-14's own test stays as
   it is. Added on 2026-12-04 from v0.4.0 observation 17. [unit]
9. Given the comments, then:
   - `app/lib/core/widgets/add_photos_sheet.dart`: `addPhotos`'s doc
     comment has no line over 80 characters. Its 127-character line
     ("[notices]; the intake's messages and the location notice still
     show. Both are called …") is rewrapped with its words unchanged;
   - `app/test/features/map/feature_photos_deleted_with_round11_qa_test.dart`:
     its opening comment says what the file checks since S04-39 (a failed
     save and a refusal show their message alone, and the sheet keeps its
     notices while it is open), with no line left saying they "show what
     they showed before the fix" or that "the sheet keeps no notices". Its
     test `QA observation 45 (today): …` drops "(today)", since the name
     already says "(since S04-39)";
   - `app/test/features/map/show_hidden_feature_round6_qa_test.dart`: its
     86-character line 4 is rewrapped (observation 43);
   - `app/lib/core/map/map_surface.dart`: the `MapSurface` class comment's
     line "a point or a vertex handle's position while it is dragged and
     when the drag ends, and when", and
     `app/lib/core/map/surface/flutter_map_surface.dart`: the
     `FlutterMapSurface` comment's line "lines, property markers, points,
     vertex handles and the "my location" dot, and the", are rewrapped to
     80 columns with their words unchanged (added on 2026-12-04 from
     v0.4.0 observation 56). In these two files only comments change.
   - `app/lib/core/map/reference_lines.dart`: its header comment names
     `reference_lines_provider.dart`, not `map_providers.dart`, as the
     file whose provider reads the asset. Only the comment changes (added
     on 2026-12-05 from v0.4.0 observation 107).

   In the two test files only comments and that one test name change:
   no expectation, finder or setup. Added on 2026-12-04 from v0.4.0
   observation 47. [manual: read in review, with `git diff`]
10. Given `app/lib` and `app/test` with every other v0.4.0 story merged,
    then the story's first commit formats them with `dart format` (the
    SDK that CI pins, Flutter 3.50.1) and changes nothing else: about 42
    files today. Files that build_runner writes (`*.g.dart`,
    `*.steps.dart`, `test/drift/app_database/generated/`) stay as
    build_runner writes them, so CI's generated-code check stays clean,
    and `symbol_library_data.dart` keeps its `// dart format off`. The
    check: on the commit's parent, the same command gives exactly the
    commit's tree (`git diff` empty); the commit touches only `.dart`
    files under `app/lib` and `app/test`; `flutter analyze` reports no
    issues; and `flutter test` passes with the parent's counts. Added on
    2026-12-04 at the main session's request. [manual: QA runs the
    command on the parent and compares]
11. Given a `.dart` file under `app/lib` or `app/test` that `dart format`
    would change (other than the files build_runner writes), then
    `flutter test` fails and names the file; on the tree as committed it
    passes. The check is a test (for example
    `app/test/formatting_test.dart`) that runs `dart format --output=none
    --set-exit-if-changed` on AC10's set of files. A probe: the same
    helper run on a temporary folder with one badly formatted file fails
    and names it, and passes once that file is formatted. Added on
    2026-12-04 at the main session's request. [unit]
12. Given S04-43's scan (`app/test/support/surface_scan.dart`, S04-43
    AC5), then it also finds `showGeneralDialog`, `showAdaptiveDialog`,
    `showCupertinoModalPopup` and `showBottomSheet` calls, the calls and
    routes it already finds when made through an import prefix (for
    example `m.showDialog`), and the router's `errorBuilder` (the
    not-found page). Each surface it finds must be on S04-43's guard list,
    as today. A probe per kind: a temporary source with one such call that
    isn't on the list makes the scan fail and name it. A route pushed
    through a variable not named for the navigator stays outside the scan
    (finding it needs type resolution), and the scan's comment says so.
    Added on 2026-12-04 from v0.4.0 observation 51. [unit]
13. Given a tapped reminder's `FormGuards.mayReplaceStack()` with every
    registered form answering "Discard", when one form's `discard`
    throws, then:
    - the error reaches the caller and the navigation is dropped, as when
      a question throws (observation 70);
    - the forms after it aren't discarded;
    - every form asked is told `kept`, as after "Keep editing", so a Back
      waiting on a shared question goes on;
    - each form still open, the one whose `discard` threw and any
      discarded before it, is usable again: it isn't left discarding, it
      is registered again while it has a change, and Back (the app bar's
      or system back) asks "Discard changes?" while it has a change and
      closes it at once when it doesn't;
    - a guard whose `discard` ends what it guards, rather than leaving a
      form open, has ended once discarded: the shape edit (S04-33),
      discarded before a form whose `discard` threw, stays ended with
      its shape back and nothing written, as the user's "Discard" asked,
      and isn't asked again or registered again. (Added on 2026-12-05
      from v0.4.0 observation 95.)

    Nothing is written. QA's `QA observation 77 (as built): …` tests in
    `app/test/core/app/form_guards_round20_qa_test.dart` and
    `app/test/core/widgets/discard_guard_round20_qa_test.dart` change to
    expect this, each with a dated note. So does QA's `QA S04-33 AC4 (as
    built): the edit asked first, then a form under it whose discard
    throws: …` (`app/test/features/map/shape_edit_round24_qa_test.dart`):
    the form under the edit is then told `kept` once (today it expects
    none, "S04-35 AC13 is not built yet"), with a dated note naming
    observation 95, and its other checks stay. Added on 2026-12-04 from
    v0.4.0 observation 77. [unit, widget]
14. Given `CurrentPropertySelector.select` waiting when the whole provider
    scope is disposed (the app closing, or a test ending), then nothing is
    called on the disposed overview notifier, and no error comes from it:
    - disposed while it waits for the read-back: `select` returns with
      no exception;
    - disposed while its write waits, and the write then completes (a
      held settings repository, as QA's round 21 tests use): the same.
      A write that fails still throws its own error (S04-16 AC9).

    The app's ender calls `end` only while the overview's notifier is
    still mounted. S04-16 AC9's cases are unchanged: with the selector
    rebuilt while the write or the read-back waits, the overview still
    ends. QA's `QA S04-16 AC9 (observation 80, as built): …` test
    (`app/test/features/map/not_on_map_round21_qa_test.dart`), which
    expects Riverpod's `UnmountedRefException`, changes to expect this,
    with a dated note; with the check taken out, it fails. And
    `mapOverviewProvider`'s doc comment (`app/lib/core/app/map_overview.dart`)
    says that the selector takes its notifier before the write and relies
    on it depending on no other provider, so that it outlives a rebuild of
    the selector. Added on 2026-12-05 from v0.4.0 observation 80. [unit]
15. Given the filter sheet's chips and "Show everything" (`_set` in
    `app/lib/features/map/filters_sheet.dart`, S04-34 AC6), then:
    - when two taps' saves are both refused, whichever ends first, the
      chips end showing the filter last known to be stored (the one the
      sheet opened with, replaced by each save that succeeds), never a
      filter that was never stored;
    - when a save is refused after the sheet has closed, "The change
      couldn't be saved." shows in the Map tab's messenger, as the
      feature and boundary sheets' failures do once their sheet has gone,
      and the map and the stored filter stay as they were;
    - a save that succeeds, a refusal while the sheet is open (the
      message over the sheet) and an `UnsupportedError` (it surfaces,
      with no message) are as S04-34 AC6 says.

    QA's two "(as built)" tests for observations 96 and 97 in
    `app/test/features/map/s04_34_map_round25_qa_test.dart` change to
    expect this, each with a dated note naming its observation. Added on
    2026-12-05 from v0.4.0 observations 96 and 97. [widget]
16. Given `map_screen.dart`'s `_written` (Move, "Edit shape" and the drawn
    boundary), `feature_sheet.dart`'s `onPrepared` `catch` and
    `entry_form_screen.dart`'s Save, then each decides what is a refusal
    with `isWriteRefusal` or `writeSucceeded`
    (`app/lib/core/domain/write_refusal.dart`), with no list of the three
    types of its own, and anything else still surfaces. The feature
    sheet's `catch` still tells the limit (an `ArgumentError`) from a
    failed save. Nothing else changes: S03-16's, S04-34's and S04-39's
    tests of these paths and QA's `write_refusal_round25_qa_test.dart`
    pass unchanged. Added on 2026-12-05 from v0.4.0 observation 101.
    [unit, widget: the existing tests; manual: read in review]

**Notes for the developer**

- **Files:** many and small; see each criterion. It starts from the
  commit with every other story merged, so no rename conflicts with
  them.
- The debug-only address check screen stays (Q171): the owner still uses
  it for S04-1 AC9's other lookups.
- (Added on 2026-12-04 for AC7 and AC8.) AC7:
  `app/lib/core/platform/notification_scheduler.dart` (or wherever the
  channel is declared); Android updates a channel's description when the
  app creates the channel again, and its id never changes. AC8: a new
  test beside S03-14's in `app/test/core/domain/photos/`.
- (Added on 2026-12-04 for AC9 to AC11.) **Order:** format first
  (AC10), as its own commit inside the batch, as S04-15 does with V5's
  move. Run it on the merged tree before any other change, and list the
  files it touched in the handoff, so the main session commits it alone
  (`S04-35: Format app/lib and app/test with dart format`). Then the
  other criteria and the guard (AC11), whose own files are formatted. One
  way to list the files: `git ls-files 'lib/*.dart' 'test/*.dart'`, less
  the `*.g.dart`, `*.steps.dart` and `/generated/` paths.
- `dart format` doesn't wrap comments, so AC10 doesn't fix AC9's lines;
  rewrap them by hand.
- AC11's test: use `$FLUTTER_ROOT/bin/dart` when `FLUTTER_ROOT` is set,
  else `dart` on the `PATH` (CI's Flutter action and the commands in
  CLAUDE.md put it there). If neither runs, fail with a message that
  says so; don't skip, or the guard goes quiet. Give it a 5-minute
  timeout, as the write-path scans have. It uses the SDK's own
  formatter, so a Flutter upgrade that changes the formatter's output
  fails it; the fix is a format-only commit with the upgrade. No
  package: `dart format` comes with the SDK.
- **A test, not a CI step:** a test runs wherever `flutter test` runs: in
  the developer's and QA's own runs before a commit, and in CI (twice,
  in UTC and Central time). A CI step (`dart format --output=none
  --set-exit-if-changed …` after "Analyze") would catch a file only after
  a push, and it is a change to `.github/workflows/ci.yml`, which needs
  the owner. If the owner ever prefers a step, the test's command moves
  there and the test goes.
- (Added on 2026-12-04 for AC12, v0.4.0 observation 51.) None of the new
  kinds is used in `lib/` today, so the wider scan should find nothing new
  but the not-found page, which sits in a `SafeArea` and which QA's round
  14 test already checks; give it a row on the guard list if it has none.
  Match a call by its method name whatever its target, so `m.showDialog`
  and `showDialog` are alike. Test-only: no file under `lib/` changes for
  AC12.
- (Added on 2026-12-04 for AC13, v0.4.0 observation 77.) **Files:**
  `app/lib/core/app/form_guards.dart` (`mayReplaceStack`, and the doc
  comments of it and of `FormGuard.kept`, which say only a question
  throwing) and `app/lib/core/widgets/discard_guard.dart` (the
  registration's `kept`, `_discardToBeReplaced`). One way: move the
  discard loop inside the `try`, so its `catch` tells every form `kept`
  and rethrows; and let the guard's `kept` clear `_discarding` and
  rebuild while mounted, so `_check` registers the form again while it
  has a change. No discard can throw today (the property form's closes
  its suggesters; the entry form's stores catch their errors), so no user
  sees a change. In the widget test, let the `discard` throw only the
  first time, so Back's own "Discard" can then close the form. It runs
  after S04-25, S04-34 and S04-47, which change the same guard, the
  registry and the forms' `busy`.
- (Added on 2026-12-05 for AC14, v0.4.0 observation 80.) **Files:**
  `app/lib/core/app/current_property.dart` (the provider's
  `endOverview`) and `app/lib/core/app/map_overview.dart` (the doc
  comment only). One way: the ender reads the notifier before the write,
  as today, and returns a function that calls `end` only while that
  notifier's `ref.mounted` is true (Riverpod 3). Catching the unmounted
  error instead would also hide other errors from `end`. The check
  doesn't cover a later `mapOverviewProvider` that watches another
  provider: Riverpod would then make a new notifier on each rebuild, the
  old one would be unmounted, and the overview would stay on. The doc
  comment is there so that whoever makes that change also changes the
  ender (for example, to read the notifier again at the end while the
  selector is mounted). No user meets AC14: only the app closing does,
  and the router catches it. D28 holds: the write comes first and the
  overview ends explicitly.
- (Added on 2026-12-05 for AC15, v0.4.0 observations 96 and 97.)
  **Files:** `app/lib/features/map/filters_sheet.dart` (`_set`) and, if
  the sheet has no way to reach the Map tab's messenger yet, the call
  that opens it in `app/lib/features/map/map_screen.dart`, which passes
  the Map tab's message callback as it does to the feature sheet. Read it
  before the await, as the feature sheet's `_failures()` does. One way:
  keep the last stored filter in the sheet's state (the opening one,
  replaced after each save that succeeds), and on a refusal go back to it
  when no tap came since. No new text.
- (Added on 2026-12-05 for AC16, v0.4.0 observation 101.) Same behavior,
  fewer copies of the rule: `_written` still returns false for a
  refusal, and the entry form's Save keeps its message and its rethrow.
  It comes after D04-16's change to `_addPhotos` in the same file (S04-48
  and S04-49's batch).
- (Added on 2026-12-05 from QA round 26.) **D04-15, fixed in this
  batch** (minor; older than S04-46, so no story): a map opened at a fit
  asks for tiles of Texas's start (about 20 tiles at zoom 6) in its first
  frame, because `FlutterMapSurface.build` passes the pending fit as
  `initialCameraFit` with Texas's center and `texasZoom`, and flutter_map
  8.3.2 applies that fit only after the first frame. It happens on the
  overview, with or without the card, and on the property map before its
  boundary's fit. That goes against D30 ("No imagery is fetched for it
  beyond what the camera shows") and NFR-7 (imagery requests tell USGS
  roughly which area is viewed). **Expected:** from its first frame the
  surface asks only for tiles of the view it starts at, whatever move is
  pending when it is built (a fit, or a point's bounds). **File:**
  `app/lib/core/map/surface/flutter_map_surface.dart` only (D21's one
  place). **One way (preferred):** work out the start before the first
  build: a `LayoutBuilder` gives the map's size; a `MapCamera` of that
  size at Texas's start goes through flutter_map's own
  `CameraFit.bounds(...).fit(camera)` (with `_fitInsets` and `_capZoom`
  as today), and the result is passed as `initialCenter` and
  `initialZoom`, with no `initialCameraFit`, so the first frame is the
  fit flutter_map would have made. With no size yet, or a fit that can't
  be made, start as today. **Another way:** leave the `TileLayer` out
  until the start fit has been applied (one frame of
  `mapBackgroundColor`, like S04-46's measuring frame). Name the way
  chosen in the handoff, and check `_remount`'s start with it (AC2's
  comment). No design pass is needed first; if neither way works in
  flutter_map 8.3.2, stop and say so in the handoff, and the main session
  asks the architect. **Tests:** unskip QA's `QA D04-15: with the card,
  the overview asks for tiles only at the zoom of the view it shows …`
  (`app/test/features/map/overview_fit_round26_qa_test.dart`) and delete
  its two "(as built)" twins; add a test for the property map opened at
  its boundary's fit (tiles asked for only at the fit's zoom). S04-46
  AC2's surface tests (within 1 dp), QA's test of a map 0 dp tall and
  every other camera test pass unchanged.

**Handoff (developer, 2026-12-05)**

On `ce14a1e` (every other v0.4.0 story merged), with D04-15 and, at the
main session's request, D04-18 (QA round 30, `7ebf2bd`) in the same
batch. **D04-15: fixed. D04-18: fixed** (same change; S04-50's status
line is left for QA's retest). No text, schema, stored name, route or
package change, except AC15's existing message now also showing in the
Map tab. `core/domain/` stays pure; flutter_map stays in
`core/map/surface/` (D21); `layers_test.dart` passes with AC5's new rule.

*Order of the batch (AC10).* At the main session's request the
formatting is the **last** change, not the first: commit the other
changes first, then the formatting alone. Every file I changed or added
was formatted at `ce14a1e` (checked file by file), so my own edits are
formatted and the formatting commit touches only the 41 files below.
The patch of everything but the formatting, checked with `git apply
--cached --check` against `ce14a1e`, is in the session's scratchpad
(`dev-s04-35-changes.patch`, 69 files). AC10's check holds on it:
`ce14a1e` + that patch, with `dart format` run on AC10's set (1,017
files), gives exactly this tree (0 files differ).

*D04-15 and D04-18* (`app/lib/core/map/surface/flutter_map_surface.dart`
only; the preferred way). `build` wraps `FlutterMap` in a
`LayoutBuilder`; on the first layout of each mounted map, `_startFor`
works out the start from the move waiting then (`_restore` or the
controller's `pending`): a fit goes through flutter_map's own
`CameraFit.bounds(...).fit(camera)` on a `MapCamera` of the map's size
at Texas's start (with `_fitInsets` and `_capZoom`, as
`_CameraView.apply`); a point's bounds start at the point at
`pointZoom` (capped); a center at its center. Zooms are clamped to the
layer, as the controller's `move` would. The result is passed as
`initialCenter` and `initialZoom`, with **no `initialCameraFit`**, so
the first frame is the view shown, and flutter_map never applies a start
fit of its own after `onMapReady` (D04-18: that post-frame fit undid the
overview's refit for the banner). With no size yet (0 dp, or unbounded)
or a fit that gives no finite camera, the start is as before (Texas,
with the fit as `initialCameraFit`, which flutter_map applies once it
has a size). The start is kept per mounted map (`_start`, cleared by
`_remount`, so a remount starts at `_restore`, as AC2's comment asks to
re-check). The controller still applies the waiting move on attach,
which leaves the camera where it started. S04-46's measuring frame is
unchanged (it builds no surface); S04-50's second fit is applied on
attach and now stays.

- QA's `QA D04-15: …` (round 26) unskipped; its two "(as built)" twins
  deleted, with a dated note.
- QA's round 30 file brought in from `7ebf2bd`
  (`overview_fit_banner_round30_qa_test.dart`, as the main session
  asked): its three `QA D04-18: at …x …` tests unskipped and its two
  "(as built)" twins deleted, with a dated note. The "(fake vs real, as
  built)" test stays: what the overview leaves waiting is unchanged.
- Observation 123 (the fake doesn't model flutter_map's start fit): no
  change to the fake. A fake that re-applied its build-time fit after
  attach would have caught D04-18 as built, but that start fit no longer
  exists: the real surface now starts at the waiting move and applies
  only the waiting move on attach, which is what the fake does. The
  guard against it coming back is on the real surface: QA's D04-18 tests
  and my `S04-35 (D04-18): a move that replaces the waiting one after the
  first build …` (below).
- Probes: with the old start put back, 6 D04-15 tests fail (each zoom
  set gains 6) and QA's D04-18 tests at 1.0x and 1.3x fail, as does my
  D04-18 surface test; restored.

*Per criterion*

- AC1: `stored_files_qa_test.dart`'s test name adds "and documents
  deleted more than 30 days ago"; `chores_screen_test.dart`'s test is
  renamed "S03-4 AC7, S04-29 AC4: a day chosen under one kind keeps a
  practice's preset from applying: …". Each with a dated note; nothing
  else in them changes.
- AC2: `app/pubspec.yaml`: `flutter_map: ^8.3.2 # re-check
  \`FlutterMapSurface._remount\` on upgrade`.
- AC3: gone from `lib/`: `FormPhotoList.addPrepared`
  (`core/widgets/photo_list.dart`), `PhotoRepository.existingOn`,
  `LookupCheckTexts.entry`, `FeatureActivityChoices.isOutsidePlan`,
  `OverviewData.fitKey`; `texasFit` gone from `map_overview_test.dart`.
  No story merged before used any of them in `lib/`. Tests changed:
  `feature_activity_choices_test.dart` uses `outsidePlan` (3 places,
  dated notes); and, **not named by AC3**, two QA tests used
  `addPrepared`: `discard_gallery_chain_round14d_qa_test.dart` (2 places)
  and `s04_47_discard_files_round27_qa_test.dart` (1) now add the photo
  as the app does (`preparing(1, Future.value(…))`, then `await
  photos.idle`), with dated notes. Same order and end state.
- AC4: `core/app/debug_checks.dart`'s comment names the address lookup
  check's icon in About's app bar.
- AC5: `locationServiceProvider` moves to the new
  `core/data/location_service_provider.dart`; its users import it there
  (4 `lib/` files; 7 test files' imports). **Also moved, not named by
  AC5:** `core/platform/document_files.dart` →
  `core/data/document_files.dart` (it reads a `Document` row; observation
  276 called it the earlier exception), so the rule holds with no
  exception; `core/widgets/plan_files.dart` and two tests' imports
  follow. `test/support/import_rules.dart` gains
  `platformImportViolations`; `layers_test.dart` gains 4 tests (the rule
  on `lib/core/platform/`, the provider's home, and probes for and
  against).
- AC6: `MapView.isEmpty` is a field set from the new pure
  `mapHasNothingToShow` (`core/domain/map/map_filter.dart`): no readable
  boundary, no feature with a readable shape (shown or hidden) and no
  map point. New `test/core/domain/map/map_empty_test.dart` (3 tests,
  one checking it agrees with "the start is Texas" on 32 combinations).
  The card tests run unchanged.
- AC7: `core/platform/notification_scheduler.dart`: the "Reminders"
  description reads as AC7 says; id and name unchanged. The map is now
  public (`notificationChannels`) for the test. **Added:** the scheduler
  creates both channels again when it initializes
  (`createNotificationChannel`), so phones that have them get the new
  description (the plugin's notifications only create a missing
  channel); a failure there is ignored and scheduling goes on. New
  `test/core/platform/notification_channels_test.dart` (3 tests).
- AC8: new `test/core/domain/photos/photo_metadata_year_10000_test.dart`:
  "9999:12:31 23:59:59" with "-12:00" is the instant 10000-01-01
  11:59:59Z, nothing thrown. S03-14's test unchanged.
- AC9 (read with `git diff`): `add_photos_sheet.dart`'s line rewrapped;
  `feature_photos_deleted_with_round11_qa_test.dart`'s opening comment
  and the `QA observation 45` name ("(today)" dropped), each with a
  dated note, nothing else; `show_hidden_feature_round6_qa_test.dart`'s
  line 4 rewrapped; `map_surface.dart`'s `MapSurface` line rewrapped;
  `reference_lines.dart`'s header names
  `reference_lines_provider.dart`. **`FlutterMapSurface`'s comment needed
  nothing:** S04-45 had already rewrapped it (no line over 80 at
  `ce14a1e`).
- AC10: see the order above and the file list below.
- AC11: new `app/test/formatting_test.dart` (3 tests, 5-minute
  timeout): `$FLUTTER_ROOT/bin/dart` or `dart` on the `PATH`, `dart
  format --output=none --set-exit-if-changed` on AC10's set (every
  `.dart` under `lib/` and `test/` but `*.g.dart`, `*.steps.dart` and
  `test/drift/app_database/generated/`); a failure names each file and
  the command; it fails (never skips) when `dart` can't be run. Probe in
  the test: a temporary folder with one bad file fails and names it,
  then passes once formatted; a `.g.dart` there is left out. Probed on
  the tree too: one line unformatted in `map_surface.dart` fails and
  names it; restored. About 4 s.
- AC12 (`test/support/surface_scan.dart`; no `lib/` change): finds
  `showGeneralDialog`, `showAdaptiveDialog` (dialogs),
  `showCupertinoModalPopup`, `showBottomSheet` (sheets, also
  `Scaffold.of(c).showBottomSheet`), every call by name whatever its
  target (`m.showDialog`, `m.GoRoute`, `const g.GoRoute`,
  `m.MaterialPageRoute`, `m.Navigator…push`, `m.showLicensePage`,
  `m.MaterialApp(home:)`), and a router's `errorBuilder` or
  `errorPageBuilder`, keyed `route errorBuilder <file> <declaration>` so
  a second router can't hide behind the first's row. The comment says
  that a route pushed through a variable not named for the navigator
  stays outside. Only the not-found page is new in `lib/`; its row
  ("Page not found", `route errorBuilder app.dart buildRouter`, opened
  by pushing an unknown path) is on the guard's list, and the guard runs
  it at its four views. `system_bar_scan_test.dart` gains 18 tests (the
  row, a probe per kind, `useSafeArea` on the new kinds, the variable
  case).
- AC13: `core/app/form_guards.dart`: the discard loop is inside the
  `try`, so a `discard` that throws tells every form asked `kept`, stops
  the loop and rethrows; doc comments of `mayReplaceStack` and
  `FormGuard.kept` updated. `core/widgets/discard_guard.dart`: the
  registration's `kept` (`_keptByRegistry`) clears the discarding the
  registry started and rebuilds, so `_check` registers the form again
  while it has a change, then lets a Back waiting on the shared question
  go on. **A change of timing to read:** `_discardToBeReplaced` no
  longer tells that Back "replaced" before discarding; the Back now
  waits until the form is disposed (replaced) or told `kept`, so a Back
  on a form discarded before a later throw also goes on (AC13's third
  point). With every discard succeeding it ends as before (the form is
  disposed by the navigation; D04-12's tests pass). The shape edit has
  no `kept`: once discarded it stays ended. QA's three "(as built)"
  tests changed with dated notes (round 20's two; round 24's
  `lowerKept` now 1, naming observation 95). New
  `test/core/widgets/discard_throws_test.dart` (7 tests: the registry's
  order, two stacked forms usable again, a form back at its snapshot
  closing at once, Backs that shared the question going on, D04-12's
  success case) and `test/features/map/shape_edit_discard_throws_test.dart`
  (the edit ended, its shape back, nothing written, not asked or
  registered again). Probes: the old registry fails 10 tests; a `kept`
  that doesn't clear the discarding fails 5; restored.
- AC14: `MapOverview.ender()` (`core/app/map_overview.dart`) takes the
  notifier's `Ref` now and returns a function that calls `end` only
  while `ref.mounted`; the selector's provider
  (`core/app/current_property.dart`) uses it. Doc comments of
  `mapOverviewProvider` (as AC14 asks), `select` and `_endOverview`.
  QA's round 21 `(observation 80, as built)` test changed with a dated
  note (no exception). New `test/core/app/current_property_disposed_test.dart`
  (5 tests: disposed during the read-back, during a held write that
  then completes, and that then fails with its own error; the overview
  still ends when alive; the ender itself). Probe: with the check taken
  out, 4 fail (QA's included); restored.
- AC15: `features/map/filters_sheet.dart`: the sheet keeps the filter
  last known to be stored (the opening one, replaced by each success)
  and a tap counter; a refusal with no tap since puts the chips back to
  it, and an earlier tap's success after the last tap's refusal brings
  the chips to what is stored. Once the sheet has closed, the refusal
  shows through the new `onMessage` (read before the await), which
  `map_screen.dart` passes as the feature sheet's. QA's two "(as built)"
  tests (observations 96, 97) changed with dated notes. New
  `test/features/map/filter_chips_refused_test.dart` (6 tests). Probe:
  the as-built `_set` fails 6 tests; restored.
- AC16: `map_screen.dart`'s `_written` is `writeSucceeded(() => write)`;
  `feature_sheet.dart`'s `onPrepared` catch and `entry_form_screen.dart`'s
  Save use `isWriteRefusal`; the limit (`ArgumentError`), the messages
  and the rethrow are unchanged. Existing tests only. Probe: with
  `StateError` taken out of `isWriteRefusal`, 16 tests of these paths
  fail (S04-34 AC2, AC3, AC8 among them); restored.

*D04-15/D04-18 tests added*: `test/core/map/flutter_map_surface_start_test.dart`
(7: a fit with its top padding, a capped fit, a point's bounds, a center
deeper than the layer, nothing waiting (Texas), a map with no height,
and D04-18's move replacing the waiting one before attach) and
`test/features/map/map_start_tiles_test.dart` (the property map opened at
its boundary's fit asks only at the fit's zoom; the overview without the
card).

*Format-only files (AC10; 41)*. After the other changes are committed,
the rest of the diff in these files is `dart format`'s alone.
`test/core/data/content_hash_test.dart` is the one exception: formatting
splits its 82-character `if (bytes != null) await …;` line, which
`curly_braces_in_flow_control_structures` then flags, so the braces are
in the other changes (in the patch) and only its formatting is here.

- lib: `core/data/attachment_service.dart`, `core/data/database.dart`,
  `core/data/document_providers.dart`, `core/data/tables/documents.dart`,
  `core/data/tables/file_states.dart`, `core/data/tables/photos.dart`,
  `core/platform/file_store.dart`, `features/import/new_version_dialog.dart`,
  `start_up.dart`.
- test: `core/data/appraisal_account_repository_test.dart`,
  `core/data/attachment_service_test.dart`,
  `core/data/backup_restore_recovery_test.dart`,
  `core/data/change_order_test.dart`, `core/data/content_hash_test.dart`,
  `core/data/database_test.dart`, `core/data/device_identity_qa_test.dart`,
  `core/data/entry_feature_repository_test.dart`,
  `core/data/file_store_test.dart`,
  `core/data/map_feature_repository_test.dart`,
  `core/data/map_filter_store_test.dart`,
  `core/data/plan_document_repository_qa_test.dart`,
  `core/data/property_boundary_test.dart`,
  `core/data/property_owner_repository_test.dart`,
  `core/data/schema_v3_test.dart`, `core/data/write/registry_v3_test.dart`,
  `core/data/write/row_writer_qa_test.dart`,
  `core/domain/attachments_test.dart`, `core/map/base_layer_test.dart`,
  `core/map/flutter_map_surface_test.dart`, `core/map/map_imports_test.dart`,
  `core/map/map_scene_test.dart`, `core/map/saved_imagery_section_test.dart`,
  `drift/app_database/migration_recheck_qa_test.dart`,
  `drift/app_database/migration_test.dart`,
  `drift/app_database/migration_v2_to_v3_test.dart`,
  `features/import/import_wizard_test.dart`,
  `features/log/entry_photos_test.dart`,
  `features/map/map_filters_round13a_qa_test.dart`,
  `features/map/map_screen_round9a_qa_test.dart`,
  `features/map/map_screen_test.dart`, `features/map/property_picker_test.dart`.

The `*.g.dart`, `*.steps.dart` and `test/drift/app_database/generated/`
files are untouched, and `symbol_library_data.dart` keeps its `// dart
format off` (the formatter leaves it as it is).

*Runs.* Flutter 3.50.1 (CI's). `flutter analyze`: no issues. Codegen
(`build_runner build`) leaves the tree clean. Full `flutter test` in
groups,
two at a time, on the final (formatted) tree, every one of the 655 test
files: **8,252 passed, 12 skipped, 0 failed** (core data, domain,
catalog and platform 3,633 + 6 skipped, 307 s; the rest of core 743 + 2,
137 s; the Map tests in two halves 721 and 892 + 1, 302 s and 283 s, and
`map/drawing` 7; the other features 1,774 + 1, 770 s; top-level and
drift 482 + 2, 114 s). The 12 skips are the existing ones (none is
D04-15's or D04-18's). The tile store's "(race, as built)" flake didn't
show.

*Readings and what QA should look at*

1. D04-15's first frame on the overview opened offline with the check
   answering at once: the surface starts at the card's fit (what is
   waiting when it is built) and the banner's fit is applied on attach,
   in the next post-frame callbacks; so that one frame's tiles are the
   card's fit's (a view drawn for a frame, at a nearby zoom), then the
   banner's. No Texas tiles. Starting at the banner's fit would need the
   overview to build the surface after the check answers (S04-50's
   side), not the surface.
2. AC13's Back timing (above): a Back that shared the question now waits
   for the form's disposal rather than returning at the discard. Every
   guarded form is a route outside the shell, which `go(home)` disposes.
3. AC7 adds channel creation at start (one call per channel). It needs
   the phone to show "Practice windows, the annual report, repeating
   chores and when reminders stop" under Settings, Apps, the app's
   notifications, Reminders, after an upgrade: a phone check.
4. AC5 moved `document_files.dart` too; AC3 changed two QA tests that
   used `addPrepared`. Neither is named by its criterion; both follow
   from it.
5. `features/properties/property_documents_section.dart` still has its
   own refusal rule (`Exception` or `ArgumentError`, no `StateError`).
   AC16 names three places and says nothing else changes, so it is left;
   for the analyst.
6. QA's `overview_fit_banner_round30_qa_test.dart` was checked out from
   `7ebf2bd` (then unstaged, so the index stays at `ce14a1e`); it is in
   the patch as a new file with my edits.

**QA (round 31, 2026-12-05, on `f4e6bd4`)**

Failed QA: D04-19 (minor; not a regression, and no user can reach it
today) (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 31: S04-35, D04-15,
D04-18 and S04-50"). AC1 to AC12 and AC14 to AC16 pass; AC13 fails on the
app's own Log work form. With the Log work form registered above a form
whose `discard` throws, "Discard" from a tapped Home reminder runs the Log
work form's discard (`_discardNew`, which sets the form's own
`_discarding`), then the throw: the guard is told `kept` and is usable
again, but the form's `_discarding` stays set, so Save stays disabled and
the form stays "busy" to its guard: Back (the app bar's or system back)
does nothing at all, with no question and no message, and a later reminder
is refused too. AC13's fourth point ("usable again … Back asks 'Discard
changes?'") doesn't hold for it. Add property, in the same place, is usable
again (its address suggestions stay off; observation 129). No discard can
throw today, so no user meets it; before S04-35 the same case left every
form stuck. The fix is in the forms (the Log work form told that the
registry's navigation was dropped, clearing its `_discarding` and its
photo and document lists' "discarded" state), not in the two files AC13's
notes name; the analyst may choose to defer it.

D04-15 and D04-18 are **fixed** (retested). AC10 holds exactly: `dart
format` on `0f04534`'s 1,017 files gives `022c2d8`'s `app/lib` and
`app/test` byte for byte (41 files changed, only `.dart` files under them;
`content_hash_test.dart`'s braces are in `0f04534`). AC11's check finds a
new untracked file and leaves out build_runner's paths (probe); about 4 s.
AC7's channel creation at start needs a phone check (no duplicate channel,
the user's settings kept, the new description shown); by reading, the
channel is created with the same defaults as its notifications
(importance default), so Android changes only its name and description.
The changed existing tests each have a dated note and still check what
they did. Observations 127 to 133. QA added 20 tests (19 run, 1 skipped
for D04-19) in three files:
`app/test/core/map/flutter_map_surface_start_round31_qa_test.dart`,
`app/test/features/map/map_start_round31_qa_test.dart` and
`app/test/features/log/s04_35_discard_throws_round31_qa_test.dart`.

### S04-36 Photos saved after their feature is deleted go with it

Status: Done
Traces: PHO-1, S03-17 AC2 and AC5, S03-15 AC8 (O18, Q110), S04-26 AC4 and AC5, D3, D10; v0.4.0 observation 15 (QA round 4)

Added on 2026-12-04 by "Observations triaged during v0.4.0 (owner away)".

As a landowner who deletes a feature while its new photos are still being
prepared, I want those photos to go with the feature, as the delete dialog
says, so that nothing is left behind that I can't see or remove.

Today (S03-17, unchanged by S04-26), photos picked on a feature's sheet
and still being prepared when the feature is deleted are stored afterwards
as live rows on the deleted feature, and "2 photos added" shows. They show
nowhere, but they and their files stay and a backup carries them, and the
delete dialog's "Its 3 photos are deleted with it." didn't count them.
S03-15 AC8 (O18, confirmed by Q110) writes to a deleted target so that the
user's photos are never lost, and they come back when it is restored. This
story keeps that: the photos are kept, and they are stored as deleted with
the feature (D3), which is what the dialog promised.

**Acceptance criteria**

1. Given a feature that is deleted when photos picked on its sheet are
   saved (`FeatureService.addPhotos`), then they are stored in one
   transaction with the feature's own `deleted_at`, numbered after every
   photo deleted with it, so no two of its photos share a position.
   Nothing is refused. Restoring the photos deleted at that time
   (`restoreDeletedWith`) brings them back with the others, after them in
   pick order. [unit]
2. Given a live feature, then `FeatureService.addPhotos` stores photos as
   today. `PhotoRepository.addAll` called on its own is unchanged: a
   deleted target is still written to as given (S03-15 AC8). A test pins
   both. [unit]
3. Given a feature's sheet with 3 saved photos and 2 being prepared (from
   this sheet or one closed meanwhile, S04-26 AC4), when the user taps
   Delete, then the dialog's message includes "Its 5 photos are deleted
   with it." With none being prepared it reads as today. "Copies in the
   phone's gallery stay." still follows the saved photos only. [widget]
4. Given 2 photos being prepared when their feature is deleted, when they
   finish, then neither "2 photos added" nor any other message about them
   shows, and the feature's photos are listed nowhere. The count of
   photos being prepared goes to 0 (S04-26 AC5). Their files stay, as the
   feature's other photos' files do, until the sweep takes deleted
   photos' files (S03-15 AC10). [unit, widget]
5. Given QA's two tests `QA S04-26 AC5: a feature deleted while its photos
   are being prepared: …` (one unit, one widget), which pin today's live
   rows, then they change to AC1's and AC4's behavior, with a dated note
   naming v0.4.0 observation 15. A save that fails, or a refusal, behaves
   as today: the files are discarded and S04-26's messages show. [unit,
   widget]

**Notes for the developer**

- **Files:** `app/lib/core/data/feature_service.dart` (`addPhotos` reads
  the feature in the same transaction as the write; `getFeature` returns
  a deleted one with its `deletedAt`),
  `app/lib/core/data/repositories/photo_repository.dart` (if needed, a
  way to store photos already deleted at a given time and numbered after
  the target's photos deleted then, for example an optional `deletedAt:`
  on `addAll` that only the service passes; its default keeps S03-15
  AC8), `app/lib/features/map/feature_sheet.dart` (`_delete` adds
  `_features.photosPreparing(feature.id)` to the count it gives
  `deletedWithText`; `onPrepared` returns no message when the stored rows
  are deleted).
- Today's `addAll` numbers from the live photos, which are none once the
  feature is deleted, so it would give positions 1, 2, … again beside the
  deleted ones. AC1 asks for the next position after them.
- A delete that commits while the photos are being written takes them as
  any delete does (`softDeleteForFeature`); AC1 is the other order. Both
  end with the photos sharing the feature's `deleted_at`.
- No new text: the dialog uses `deletedWithText`. No schema, stored name
  or package change. The inserted rows are recorded for sync as any
  insert is.
- Rows the old behavior already wrote (live photos on a deleted feature)
  stay as they are: hidden, and back with the feature when it is
  restored. No repair and no migration.
- Run after D04-10's fix is merged (it changed `feature_sheet.dart` and
  `add_photos_sheet.dart`), and before S04-38.
- For the owner to confirm (away log): the photos are kept and come back
  with the feature, as O18 promises, but are stored deleted rather than
  live. Only code changes if the owner prefers otherwise.

**Handoff (developer, 2026-12-04)**

Photos still being prepared when their feature is deleted are now kept
and stored with the feature's own `deleted_at` (D3), numbered after the
photos deleted with it, and nothing is said of them; the delete dialog
counts them. Built on `52722a4`. No schema, stored name or value, text or
package change.

- `app/lib/core/data/repositories/photo_repository.dart`: `addAll` takes
  an optional `deletedAt:`. With it, the photos are numbered after the
  target's photos that aren't deleted and those deleted at that time
  (both show once the target is restored), the limit counts both, and
  each new row is inserted, then marked deleted at that time through
  `writer.update` in the same transaction (`RowWriter.insert` refuses
  `deleted_at` on a new row). Each is recorded for sync as an insert and
  then a delete (`RowWriter` reports `deleted_at` going from null to a
  time as a delete; corrected on 2026-12-04, QA observation 40). Without it nothing changes: a deleted target is still
  written to live, numbered from the photos that show (S03-15 AC8). The
  private `_onTarget` query takes an optional `deletedWith:` for this.
- `app/lib/core/data/feature_service.dart`: `addPhotos` reads the feature
  (`getFeature`, deleted or not) in a transaction around the write and
  passes its `deletedAt`, so a delete commits wholly before or after the
  save; either way the photos end with the feature's `deleted_at`.
- `app/lib/features/map/feature_sheet.dart` (two small changes):
  `onPrepared` returns no message when the stored rows are deleted, and
  `_delete` gives `deletedWithText` the saved photos plus
  `photosPreparing(feature.id)`; "Copies in the phone's gallery stay."
  still follows the saved photos only.

*Tests*

- New `app/test/core/data/feature_photos_deleted_with_test.dart` (12,
  unit): AC1 (stored with the feature's `deleted_at`, numbered 4 and 5
  after 3, after every photo deleted with it but not one deleted earlier,
  1 and 2 on a feature with none, `restoreDeletedWith` brings them back
  after the others in pick order, one transaction, recorded as inserts,
  a delete and a save at once in either order); AC2 (a live feature as
  before; `addAll` on its own still writes live rows to a deleted
  feature); AC5 (a refusal and a failing save for a deleted feature
  behave as before, the count goes to 0).
- New `app/test/features/map/feature_photos_deleted_with_test.dart` (10,
  widget): AC3 ("Its 5 photos are deleted with it." with 2 being prepared
  from this sheet and from a sheet closed meanwhile; 3 as before with
  none; 2 with none saved; the gallery line with saved camera photos,
  and none for a camera photo being prepared); AC4 (deleted from the
  same sheet, and from a sheet opened again: no message, rows stored
  deleted with none live, count 0, files not discarded); AC5 (a refusal
  shows the limit message and discards the files; a save that fails
  shows "The photo couldn't be added. Try again." and discards them).
- Changed, with a dated note naming v0.4.0 observation 15 (AC5): QA's
  `QA S04-26 AC5: a feature deleted while its photos are being prepared:
  …` in `app/test/core/data/feature_photos_preparing_round4_qa_test.dart`
  (now expects the rows stored with the feature's `deleted_at`; its
  `_FailingPhotos.addAll` override takes the new `deletedAt:` parameter)
  and in `app/test/features/map/feature_photos_preparing_round4_qa_test.dart`
  (now expects 5 rows sharing the feature's `deleted_at`, none live, and
  no snackbar). Their names say "since S04-36" instead of "today".
- Without the lib changes (checked on a copy of `52722a4` with these
  tests), 8 of the 12 new unit tests, 8 of the 10 new widget tests and
  both changed QA tests fail. Those that pass pin what doesn't change:
  AC2's two, a failing save (unit and widget), one transaction (unit),
  and the dialog with none being prepared (widget).

*Results* (on `52722a4` plus this change): `build_runner` wrote nothing
new; `flutter analyze` no issues; `flutter test` 6,511 passed, 12
skipped, none failed. `american_spelling_test.dart` was run again after
this note was written. Changed files formatted with `dart format`.

*Readings I took (the owner was away)*

- **What "numbered after every photo deleted with it" counts (AC1).**
  The photos deleted at the feature's time and any that aren't deleted
  (rows the old behavior wrote live on a deleted feature, which also show
  after a restore), so no two photos that show together share a position.
  A photo deleted earlier on its own doesn't come back and isn't counted.
- **"Nothing is refused" and the 20-photo limit (AC1, AC5).** A deleted
  feature is never refused for being deleted. The limit (a data
  validation) still applies, counting the photos that would show after a
  restore, so a restore can't bring back more than 20. The sheet's pick
  already reserves room for photos being prepared, so only another
  writer (as in QA's S04-26 AC4 test) can reach it; then the files are
  discarded and the limit message shows, as AC5 says a refusal does.
  Counting only the photos deleted with it, or none, is one line in
  `addAll`.
- **"Any other message about them" (AC4).** Only the sheet's own
  message ("2 photos added") is dropped, as the notes say (`onPrepared`
  returns none). The intake's messages about photos that couldn't be
  prepared ("A.jpg couldn't be added.") and the once-only phone messages
  (location off, gallery copy refused) still show: they are about other
  photos or the phone, not the stored ones. Dropping them too would
  need a change in `core/widgets/add_photos_sheet.dart`.
- **How the deleted row is written.** `RowWriter.insert` refuses
  `deleted_at`, so each row is inserted, then `deleted_at` is set by
  `writer.update` with the same stamp, in the same transaction. Its
  `updated_at` is the save's time and its `deleted_at` the feature's,
  as for any row deleted with the feature. Sync sees an insert and then
  a delete (`RowWriter` reports `deleted_at` going from null to a time
  as a delete, not an update; corrected on 2026-12-04, QA observation
  40), both in the write's transaction.

*For QA*

- `addAll`'s new parameter is passed only by `FeatureService.addPhotos`
  (grep `deletedAt:` in `lib/`); `applyChanges` and the entry form don't
  pass it, so S03-15 AC8 is unchanged for entries.
- The dialog's count adds `photosPreparing` at the moment Delete is
  tapped; photos that then fail to prepare were counted but are
  discarded, as any failed photo is.
- In a widget test, awaiting a drift `watch…().first` in the test body
  hangs until the 10-minute timeout (its timer runs in fake time); the
  widget tests read rows with `.get()` instead.

**QA (round 9, 2026-12-04, on `fa14b1f`)**

Failed QA: D04-11 (minor) (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 9:
S04-36"). AC1, AC2, AC3 and AC5 pass; AC4 fails for a camera photo. When
a camera photo whose gallery copy was refused or failed is stored deleted
with its feature, "The photo was added, but it wasn't saved to the
phone's gallery …" (or "… couldn't be saved to the phone's gallery. It's
kept in the app.") still shows: a message about it, which AC4 rules out.
QA agrees with readings 1, 2 and 4: the numbering counts the photos
deleted with the feature and live rows on it, not one deleted earlier on
its own; the limit counts the photos a restore would show; and an insert
then a soft delete in one transaction is acceptable for D3 (the sink sees
`insert` then `delete`, not `update`; `photos` keeps no history, so
`changes` and `changes.seq` don't move). Reading 3 holds for the intake's
messages and the location-off notice, not for the two gallery messages.
A delete racing several saves, a restore afterwards, a backup and restore
of such rows, and the dialog's count with photos that then fail all
behave as the story says; the entry form and `applyChanges` are
unchanged. QA's two round 4 tests were changed as AC5 asks and aren't
weaker. QA added 26 tests (24 run, 2 skipped for D04-11) in
`app/test/core/data/feature_photos_deleted_with_round9_qa_test.dart` and
`app/test/features/map/feature_photos_deleted_with_round9_qa_test.dart`.
Observations 38 to 40 are for the analyst.

**Handoff (developer, 2026-12-04): D04-11 fixed**

D04-11 fixed: a camera photo stored deleted with its feature no longer
gets "The photo was added, but it wasn't saved to the phone's gallery …"
or "… couldn't be saved to the phone's gallery. It's kept in the app."
(AC4). Built on `bfb2f30`. No new text, package or schema change.

- `app/lib/core/widgets/add_photos_sheet.dart`: `onPrepared` now returns
  a `PreparedOutcome` (its messages, and `storedDeleted` when the photos
  were stored deleted with their feature) instead of a list of messages.
  With `storedDeleted`, `addPhotos` leaves out the two gallery copy
  messages; the intake's own messages ("c.jpg couldn't be added.") and
  the location-off notice still show (reading 3, which QA accepted).
  `PhotoNotices.take` takes `aboutStoredPhotos:` (default on); off, it
  skips the gallery messages without marking them shown. The entry form
  passes no `onPrepared`, so it is unchanged; D04-10's `onMessage`
  routing is unchanged.
- `app/lib/features/map/feature_sheet.dart`: `onPrepared` returns
  `PreparedOutcome.storedDeleted()` when the stored rows are deleted,
  and its other messages ("2 photos added", the limit, a failed save) as
  a `PreparedOutcome`, as before. S04-26's preparing count and both
  `finally` blocks are unchanged.

The earlier handoff's "recorded for sync as an insert and then an
update" (and the same in reading 4) now says "a delete", as QA's
observation 40 notes.

*Tests*

- Unskipped QA's two `QA S04-36 AC4 (D04-11): a camera photo stored
  deleted with its feature, its gallery copy refused/failed: no message
  about it shows`, and deleted the two `QA S04-36 AC4 (D04-11, today):
  …` tests they replace, with a dated note, in
  `app/test/features/map/feature_photos_deleted_with_round9_qa_test.dart`.
- Added to `app/test/features/map/feature_photos_deleted_with_test.dart`
  (3): a live feature's camera photo with its gallery copy refused, and
  failed, still shows "1 photo added" with the gallery message (2); and a
  photo stored deleted with both a refused gallery copy and location off
  shows only the location-off notice (1).
- Without the fix (checked on a copy of `bfb2f30` with these tests),
  QA's two unskipped tests and the third new test fail; the two
  live-feature tests pass, as they check what doesn't change.

*Results* (on `bfb2f30` plus this change): `build_runner` wrote nothing
new; `flutter analyze` no issues; `flutter test` 6,671 passed, 12
skipped, none failed. `american_spelling_test.dart` was run again after
this note was written. Changed files formatted with `dart format`.

*For QA*

- A save that fails still shows the gallery message with "The photo
  couldn't be added. Try again.", as before (the story's AC5 keeps a
  failed save as it was); only photos stored deleted drop it.

**QA (round 11, 2026-12-04, on `3a685c2`)**

Done. D04-11 is fixed (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 11:
S04-36 retest (D04-11)"); all five criteria pass. A camera photo stored
deleted with its feature shows no gallery message, refused or failed:
round 9's two `QA S04-36 AC4 (D04-11): …` tests run and pass, and the two
`(D04-11, today)` tests are gone. The intake's messages and the
location-off notice still show, in the Map tab's messenger (D04-10); a
live feature's camera photo still gets "1 photo added" with the gallery
message; the entry form passes no `onPrepared` and is unchanged; S04-26's
count goes to 0. `PhotoNotices.take(aboutStoredPhotos: false)` leaves
the gallery messages unshown, so a later live photo with the same
notices still gets them once. A failed save or a refusal still shows the
gallery message next to its own, as before the fix, which meets AC5
("behaves as today"); that pair is observation 44 for the analyst. AC1,
AC2, AC3 and AC5 are untouched by the fix, and their tests pass again.
QA added 18 tests in
`app/test/core/widgets/photo_notices_round11_qa_test.dart` and
`app/test/features/map/feature_photos_deleted_with_round11_qa_test.dart`.
Observations 44 and 45 (numbered to avoid round 10's) are for the
analyst.

### S04-37 An accuracy too large to show is shown as none

Status: Done
Traces: MAP-3, MAP-10, LOG-14, PHO-2, S04-30 AC3 (D04-9), D11, D16; v0.4.0 observation 14 (QA round 3)

Added on 2026-12-04 by "Observations triaged during v0.4.0 (owner away)".

Plumbing story. Only the new-feature route caps an accuracy at
`maxReadAccuracyMeters` (100 km, D04-9). Every other accuracy shown in
feet comes from the phone, which can't report one large enough to matter,
or from a stored row: `log_entries.logged_accuracy_m` and
`photos.location_accuracy_m`, whose checks allow any number of 0 or more.
A restore checks the backup's files, not the values in its rows (F7), and
changes from other phones will skip validations (D11). An accuracy over
about 5.5e307 m makes the Entry screen or the photo viewer throw while its
feet are formatted, and one over about 2.8e18 m shows a clamped 19-digit
number. As D16 asks of shapes, reading a row should never break a screen.

**Acceptance criteria**

1. Given an accuracy to show, then one function beside
   `maxReadAccuracyMeters` gives it back when it is finite, 0 or more and
   at most `maxReadAccuracyMeters`, and null otherwise: over the limit,
   `NaN`, an infinity or negative. 100,000 m is kept and 100,000.001 m
   isn't. `readAccuracyMeters` uses it after parsing, and S04-30 AC3's
   tests pass unchanged. [unit]
2. Given an entry logged inside a readable boundary whose stored
   `logged_accuracy_m` is over the limit (`1e308`, `1e300`, `3.4e38`),
   then the Entry screen opens without an error, and its line has no
   "accurate to about": "Logged at 30.75102, -98.67541. That's too rough
   to show it was on site." The status is worked out from the stored
   value, as today. [unit, widget]
3. Given a photo whose stored `location_accuracy_m` is over the limit,
   then the viewer's location line reads "From the phone's GPS", with no
   error. [unit, widget]
4. Given an accuracy over the limit reaching the drawing bar ("Add my
   position"), Move's "Use my location", the feature form or the
   property's map point row, then each shows no accuracy line and no
   rough-position warning, as for a fix with no accuracy (S03-9's choice
   3), and nothing throws. An accuracy up to the limit shows as today,
   with its warning. [unit, widget]
5. Given QA's round 3 tests that pin today's behavior for observation 14
   (`QA S04-30 obs 14: today an accuracy over about 5.5e307 m that
   doesn't come through the route still throws …` and `QA S04-30 obs 14:
   today the feet of Android's largest possible accuracy (a float, about
   3.4e38 m) show without an error`), then they change to AC2 to AC4's
   behavior, with a dated note naming v0.4.0 observation 14. Nothing
   stored changes: rows keep their values. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/domain/map/feature_form.dart` (the function,
  beside `maxReadAccuracyMeters`, and `accuracyLabel`,
  `roughPositionWarning` and `drawingRoughPositionWarning`),
  `app/lib/core/domain/map/feature_details.dart`
  (`moveRoughPositionWarning`), `app/lib/core/domain/map/logged_site.dart`
  (`loggedSiteLine`), `app/lib/core/domain/photos/photo_location.dart`,
  and the callers that show `accuracyLabel`:
  `app/lib/features/map/drawing/drawing_bar.dart`,
  `app/lib/features/map/move_point.dart`,
  `app/lib/features/map/feature_form_screen.dart` and
  `app/lib/features/properties/map_point_row.dart`.
- Prefer applying the function inside the domain texts (for example
  `accuracyLabel` taking a `double?` and giving null), so that no caller
  can forget it. A test lists every function that formats feet.
- Don't change `location_service.dart`, any stored value or the columns'
  checks: only what is shown changes.

**Handoff (developer)**

Built on 2026-12-04, while the owner is away. AC1 to AC5 have tests. No
schema change, no stored value or column check changed, no new package,
nothing in D28 to D31 used. `location_service.dart`, `LoggedFix` and
`loggedSiteStatus` are unchanged.

*What changed*

- **The function** (`app/lib/core/domain/map/feature_form.dart`, pure):
  `shownAccuracyMeters(double?)` beside `maxReadAccuracyMeters` (AC1):
  the value when it is finite, 0 or more and at most 100,000 m, else
  null. `readAccuracyMeters` is now `shownAccuracyMeters` of the parsed
  text (same results as before).
- **The texts take `double?` and give null for an accuracy that isn't
  shown**, so no caller can forget the check: `accuracyLabel` (now
  `String?`), `roughPositionWarning` and `drawingRoughPositionWarning`
  (same file), `moveRoughPositionWarning`
  (`app/lib/core/domain/map/feature_details.dart`). `loggedSiteLine`
  (`app/lib/core/domain/map/logged_site.dart`) and `photoLocation`
  (`app/lib/core/domain/photos/photo_location.dart`) leave the accuracy
  out of the line, as for none (AC2, AC3). The status is still worked
  out from the stored value (AC2).
- **Callers** (AC4): `app/lib/features/map/drawing/drawing_bar.dart`,
  `app/lib/features/map/move_point.dart` and
  `app/lib/features/map/feature_form_screen.dart` show the label and the
  warning only when the domain gives one;
  `app/lib/features/properties/map_point_row.dart` shows its "Accurate
  to about 650 ft" warning only for a rough fix whose label is shown.

*Tests*

- `app/test/core/domain/map/shown_accuracy_test.dart` (unit, 22): AC1
  (100,000 kept, 100,000.001 not; over the limit, NaN, the infinities and
  negatives are null; `readAccuracyMeters` agrees with it), AC2's line
  for 1e308, 1e300 and 3.4e38 (and the limit as today), AC3's photo line,
  AC4's label and three warnings. **The list of every function that
  formats feet:** a parse of `lib/` (the analyzer, already a dev
  dependency) checks that the functions calling `accuracyFeet` are
  exactly `accuracyLabel`, `roughPositionWarning`,
  `drawingRoughPositionWarning`, `moveRoughPositionWarning`,
  `loggedSiteLine` and `photoLocation`, and that `feetPerMeter` is read
  only by `accuracyFeet` and `lengthLabel` (a length, not an accuracy);
  each listed function then gets 16 values it mustn't show and gives no
  feet, "NaN" or "Infinity", and shows "328,084 ft" at the limit. A new
  caller of `accuracyFeet` fails the test until it is listed and checked.
- `app/test/features/log/shown_accuracy_test.dart` (widget, 8): AC2, an
  entry inside the boundary with `logged_accuracy_m` written into its row
  as 1e308, 1e300 or 3.4e38 opens the Entry screen with no error and
  "Logged at 30.75102, -98.67541. That's too rough to show it was on
  site.", no chip, and the row keeps its value; AC3, a photo with
  `location_accuracy_m` written the same way reads "30.75102, -98.67541 ·
  From the phone's GPS" in the viewer, with the row unchanged; 100,000 m
  shows as today in both.
- `app/test/features/map/shown_accuracy_test.dart` (widget, 16): AC4 for
  the drawing bar ("Add my position"), Move's "Use my location" and the
  feature form (given the accuracy directly, and through "Point at my
  location"), with 100,000.001, 3.4e38, 1e300 and 1e308: no accuracy
  line, no warning, no error, and the point is added or moved; 100,000 m
  shows its line and warning as today.
- `app/test/features/properties/shown_accuracy_test.dart` (widget, 5):
  AC4 for the map point row: the point is stored with no warning; 100,000
  m warns "Accurate to about 328,084 ft".
- With the old `lib/`, 24 tests fail (an error, or the clamped 19-digit
  feet): every over-the-limit widget test except the one through "Point
  at my location", which the route already guarded, and QA's two changed
  tests. The unit file doesn't compile. The at-the-limit checks pass, as
  they should.
- **Changed (AC5):** QA's two round 3 tests in
  `app/test/core/domain/map/map_position_round3_qa_test.dart`, with a
  dated note naming v0.4.0 observation 14. Renamed, since their names
  said "today … still throws": `QA S04-30 obs 14: today the feet of
  Android's largest possible accuracy (a float, about 3.4e38 m) show
  without an error` is now `QA S04-30 obs 14 (S04-37 AC4): Android's
  largest possible accuracy (a float, about 3.4e38 m) shows as no
  accuracy, without an error` (its three no-error checks kept, plus null
  for each); `QA S04-30 obs 14: today an accuracy over about 5.5e307 m
  that doesn't come through the route still throws when shown in feet
  (the drawing, Move and a restored entry)` is now `QA S04-30 obs 14
  (S04-37 AC2 to AC4): an accuracy over about 5.5e307 m that doesn't come
  through the route shows as none, without an error (the drawing, Move, a
  restored entry and a restored photo)`. The old names are in the note.
  S04-30 AC3's tests (developer's, QA's rounds 1 and 3) pass unchanged.

*How to verify*

From `app/`: `flutter analyze`, then `flutter test
test/core/domain/map/shown_accuracy_test.dart
test/core/domain/map/map_position_round3_qa_test.dart
test/features/log/shown_accuracy_test.dart
test/features/map/shown_accuracy_test.dart
test/features/properties/shown_accuracy_test.dart`.

*Readings I took (the owner was away)*

- **`accuracyFeet` stays as it was** (`String accuracyFeet(double)`), the
  raw formatter, unguarded. AC1 asks that S04-30 AC3's tests pass
  unchanged, and QA's round 3 AC3 test calls
  `accuracyFeet(meters).replaceAll(…)`, which a `String?` would break.
  The guard is in every text that calls it, and the scan test above keeps
  that list closed. Easy to change later: making it `String?` touches six
  callers and that one test.
- **The map point row has no accuracy line of its own**: its only
  accuracy text is the rough-fix warning ("Accurate to about 650 ft"),
  so over the limit it shows no warning. The point is still stored, as
  for a fix with no accuracy (rules advise; nothing blocks).
- **The feature form** gets an accuracy only through the route, which
  already reads one over the limit as none (S04-30 AC3). The form is now
  guarded too; its widget test gives the screen 1e308 directly, and
  another goes through "Point at my location" with a 1e308 fix.
- **NaN, infinities and negatives** are covered by the unit tests only:
  the columns refuse negatives, SQLite stores NaN as NULL, and the
  location service already refuses non-finite and negative fixes.
- **`-0.0` is kept** (shown as "0 ft"), as `readAccuracyMeters` did.

*For QA*

- The two renamed round 3 tests (above): please confirm the rename is
  acceptable; the dated note keeps the old names.
- The scan test parses every file in `lib/` (about 10 seconds, most of it
  the symbol library's data).
- "Go to my location" draws a dot only and shows no feet, so it isn't in
  the list.

**QA (round 8, 2026-12-04, on `4089f43`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 8: S04-37"). AC1 to
AC5 pass; no defect. The readings are accepted: `accuracyFeet` unchanged
with its six callers guarded, the map point row with no warning over the
limit (the point still stored), and -0.0 shown as "0 ft". The rename of
QA's two round 3 tests follows AC5 and doesn't weaken them. The
developer's scan catches every new caller QA tried in a scratch copy;
QA's own scan (`shown_accuracy_round8_qa_test.dart`) also pins a
same-named member, every " ft" text, every feet factor and the uses of
`lengthLabel` (observation 35). A real backup and restore keeps 1e308,
3.4e38 and infinity in both columns and shows them as none; SQLite can
hold infinity but not NaN (bound as NULL). QA added 33 tests in five
`*_round8_qa_test.dart` files, gave the developer's scan test a 5-minute
timeout (observation 36), and made its round 14b imagery test wait on
wall-clock time (round 7's observation 34).

### S04-38 "Show" keeps a year that doesn't hide the feature

Status: Done
Traces: MAP-9, S04-31 AC1, AC3 and AC4, Q121; v0.4.0 observation 26 (QA round 6)

Added on 2026-12-04 by "Observations triaged during v0.4.0 (owner away)".

As a landowner looking at one year's work, I want "Show" on a hidden
feature's sheet to keep my year when the year isn't what hides it, so
that only that feature comes back, not every feature without work that
year.

S04-31 AC3's "Show" works as in AC1, which always sets "Any year". Q121
chose "Any year" because a feature just added has no work in any year, so
the year always hides it. A feature opened from an entry's "Location on
map" usually has work in the year shown (the entry's own) and is hidden
only by its activity or type. Clearing the year then brings back every
feature without work that year.

**Acceptance criteria**

1. Given a year filter set and a feature with work logged that year (the
   entry years the map draws with), when "Show" is tapped on its sheet,
   then its activity (or "No activity") and type are shown again and the
   year stays. The feature shows on the map, selected with its sheet open
   (S04-31 AC3), and a feature with no work that year stays hidden.
   [unit, widget]
2. Given a year filter set and a feature with no work logged that year,
   then "Show" also sets "Any year", as S04-31 AC1 and AC3 say. The snack
   bar's "Show" after a feature is added is unchanged, since a new
   feature has no work in any year: S04-31 AC1's and AC2's tests and QA's
   Q121 test pass unchanged. [unit, widget]
3. Given "Show", then the years with work are read at the tap, with the
   filter saved at the tap (S04-31 AC4), and the saved filter is the
   changed one, under the same key and JSON names (D6). [unit]
4. Given QA's round 6 test of a feeder with 2026 work hidden only by
   Supplemental food under 2026
   (`app/test/features/map/show_hidden_feature_round6_qa_test.dart`,
   reading 1), which pins "Any year", then it changes to expect 2026 kept
   and a gate with no 2026 work still hidden, with a dated note naming
   v0.4.0 observation 26. [widget]

**Notes for the developer**

- **Files:** `app/lib/core/domain/map/map_filter.dart`
  (`MapFilter.showing` takes the feature's years with work and keeps the
  year when it is one of them), `app/lib/core/data/map_filter_store.dart`
  (`showFeature` passes them on), `app/lib/features/map/map_data.dart`
  (`showHiddenFeature` reads them from `entryYearsByFeatureProvider`).
  `map_screen.dart`'s `_announceAdded` and `feature_sheet.dart` shouldn't
  need a change; if the sheet does, this runs after S04-36 (it does in
  "While the owner is away").
- "The year hides the feature" is the year part of `MapFilter.hides`:
  reuse it rather than writing a second rule.
- For the owner to confirm (away log): the developer and QA read S04-31
  as written, and QA left observation 26 for the owner. This narrows
  Q121's "Any year" to the case Q121 was about. Going back is one line in
  `showing`.

**Handoff (developer, 2026-12-04)**

Built on `fa14b1f` (sprint-04 with S04-36 merged), while the owner is
away. AC1 to AC4 have tests. No schema change, no new package, nothing in
D28 to D31 used. The saved filter's key (`map.filters.<propertyId>`) and
its JSON names are unchanged (D6). `map_screen.dart` and
`feature_sheet.dart` are unchanged.

*What changed*

- `app/lib/core/domain/map/map_filter.dart`: new
  `MapFilter.hidesByYear(feature, entryYearsByFeature)`, the year part of
  the rule: a year is set and the feature has no work logged in it.
  `visibleFeatures` now uses it for its year test (same result), so
  `hides`, the map and "Show" share one rule. `showing(feature,
  {entryYearsByFeature = const {}})` shows the activity (or "No
  activity") and type as before, and sets "Any year" only when
  `hidesByYear` is true. The one line to go back to S04-31's "Any year"
  every time is marked in a comment ("for the owner to confirm"). Pure
  Dart.
- `app/lib/core/data/map_filter_store.dart`: `showFeature(propertyId,
  feature, {entryYearsByFeature = const {}})` passes the years on to
  `showing`, still starting from the filter saved at the tap (AC3).
- `app/lib/features/map/map_data.dart`: `showHiddenFeature` reads
  `entryYearsByFeatureProvider(propertyId)` at the tap (the years the map
  and the sheet's line use) and passes them on. Both "Show"s go through
  it, so the snack bar's "Show" reads them too; a new feature has none, so
  it still sets "Any year" (AC2).

*Tests*

- New `app/test/core/domain/map/map_filter_show_year_test.dart` (7,
  unit): AC1 (2026 kept for a feeder with 2026 work hidden by activity and
  type; only it comes back, a feeder with 2025 work and a gate with none
  stay hidden; a "No activity" gate with 2026 work), AC2 (work in other
  years only; a new feature, with the years given, without them, and
  with an empty set; no year set), and `hidesByYear` agreeing with
  `visibleFeatures` and `hides` for each year and feature.
- New `app/test/core/data/map_filter_store_show_year_test.dart` (3,
  unit, AC3): the saved filter keeps 2026, read back by `load` and
  `watch`, written as `{"hiddenActivities":["census"],
  "hideNoActivity":false,"hiddenTypes":["gate"],"year":2026}` under
  `map.filters.property-a`, another property untouched; with no work that
  year, `"year":null`; the year checked is the one saved at the tap.
- New `app/test/features/map/show_keeps_year_test.dart` (6, widget): AC1
  (from an entry's "Location on map": a feeder with 2026 work hidden by
  its activity under 2026, "Show" stores 2026 kept, draws only the feeder,
  selected, sheet open, line gone, bar "Showing 1 of 3 features"; closed,
  it stays drawn; a "No activity" gate hidden by "No activity" and its
  type), AC2 (a feeder with only 2025 work: "Any year" and the gate comes
  back; the snack bar's "Show" for a new feeder sets "Any year" though
  another feeder has 2026 work), AC3 (the 2026 entry deleted while the
  sheet is open: "Show" sets "Any year"; 2026 work logged while it is
  open: "Show" keeps 2026).
- **Changed, with a dated note (AC4):** QA's round 6 test in
  `app/test/features/map/show_hidden_feature_round6_qa_test.dart`, now
  "QA S04-31 AC3 (reading 1), S04-38 AC4: a feeder with work in 2026,
  hidden only by its activity under 2026: "Show" shows the activity and
  keeps 2026, so a gate with no 2026 work stays hidden" (was "…and also
  sets "Any year", so features without 2026 work show too"). It now
  expects `MapFilter(year: 2026)` stored, only the feeder drawn (the gate
  not), the feeder selected. Its group was renamed to match, and the
  file's header comment notes the narrowing. No other existing test
  changed: S04-31's tests, QA's Q121 test
  (`map_filters_round13a_qa_test.dart`), `map_legend_test.dart`'s "Show"
  group and QA's D6 test pass unchanged.
- With `showing` put back to `return shown.withYear(null);`, 9 of the
  new and changed tests fail (every keep-the-year case in the four
  files); with `showHiddenFeature` not passing the years, the 3 widget
  keep-the-year cases fail. The AC2 cases and the "entry deleted" AC3
  case pass either way: they pin what must stay as it was.

*How to verify*

From `app/`: `flutter analyze`, then `flutter test
test/core/domain/map/map_filter_show_year_test.dart
test/core/data/map_filter_store_show_year_test.dart
test/features/map/show_keeps_year_test.dart
test/features/map/show_hidden_feature_round6_qa_test.dart
test/features/map/show_hidden_feature_test.dart
test/core/domain/map/map_filter_show_test.dart
test/core/data/map_filter_store_test.dart
test/core/domain/map/map_legend_test.dart
test/features/map/map_filters_round13a_qa_test.dart`.
On a phone: log work on a feeder in 2026, set Filters to 2026 and hide
Supplemental food, open the entry and tap "Location on map", then "Show":
the feeder shows, highlighted, the year chip still says 2026, and features
without 2026 work stay off the map.

*Results* (on `fa14b1f` plus this change): `build_runner` wrote
nothing new (`git status` shows only this story's files); `flutter
analyze` no issues; `flutter test` 6,611 passed, 12 skipped, none failed
(35:05), run once at the end. The spelling guard
(`american_spelling_test.dart`, `american_spelling_qa_test.dart`, 11
passed) was run again after this note was written. Only the changed
files were formatted with `dart format`.

*Readings I took (the owner was away)*

- **"The entry years the map draws with" (AC1, AC3).** The value of
  `entryYearsByFeatureProvider` at the tap, the one the map and the
  sheet's line draw from, so "Show" can't disagree with what the user
  sees. While it has no value (still loading, or failed), the feature
  counts as having no work, so "Show" sets "Any year" as S04-31 did: the
  feature then shows for sure, and nothing is blocked (NFR-15).
- **The years are an optional parameter.** `showing` and `showFeature`
  take `entryYearsByFeature` as an optional named parameter whose default
  (no years) is a feature with no work in any year, Q121's case. So
  S04-31's unit tests and QA's D6 test, which call them without years,
  pass unchanged, and undoing the story is the one marked line.
- **A feature hidden only by the year** always gets "Any year", since it
  has no work that year by definition (QA's round 6 test of that case is
  unchanged).
- **The filter bar stays** after "Show" when the year is kept and other
  features have no work that year; that is the filter doing its job.

*For QA*

- The snack bar's "Show" now reads the years too (it goes through the
  same `showHiddenFeature`). For a new feature that changes nothing, which
  the AC2 widget test and S04-31's AC1 tests pin.
- `visibleFeatures` now calls `hidesByYear` instead of its own year test;
  the map's drawing, counts and legend go through it (the S03-6, S03-7
  and S03-13 filter tests ran in the full suite).
- `feature_sheet.dart` is untouched, so it doesn't meet S04-36's or
  S04-37's changes.

**QA (round 10, 2026-12-04, on `db2fde3`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 10: S04-38"). AC1 to
AC4 pass; no defect. QA agrees that each reading meets the criteria: the
years are `entryYearsByFeatureProvider`'s at the tap, and while they are
loading or failed "Show" sets "Any year" (the sheet's line can't show
before they load, so only the snack bar's "Show", for a new feature,
reaches that case); the years are an optional parameter, so callers
without them get S04-31's "Any year", and the undo is one marked
statement; a feature hidden only by the year always gets "Any year"; and
the filter bar stays while the kept year hides other features (it goes
once nothing is hidden). `visibleFeatures` through `hidesByYear` draws,
counts and builds the legend and scene exactly as the rule did before,
for 300 filter combinations over features with work in several years and
shapes this version can't read. The snack bar's "Show" for a new feature
still sets "Any year", the key and JSON names are unchanged (D6), and
the changed round 6 test follows AC4 and isn't weakened. "Show" tapped
twice in one frame stores one result. QA added 15 tests in
`app/test/core/domain/map/map_filter_show_year_round10_qa_test.dart` and
`app/test/features/map/show_keeps_year_round10_qa_test.dart`. For the
owner to confirm, as the story says (observation 41).

### S04-39 A photo that wasn't saved never says it was added

Status: Done
Traces: PHO-1, S03-15 AC7 and AC16, S03-17 AC2, S04-26 AC4 and AC5, S04-36 AC4 and AC5 (D04-11), D10; v0.4.0 observations 44 and 45 (QA round 11)

Added on 2026-12-04 by the main session from v0.4.0 observation 44. AC5
is from observation 45, in the same flow.

As a landowner whose camera photo couldn't be saved to a map feature, I
want the message to say only that it wasn't added, so that I take it
again rather than believe it is kept in the app.

Today, when a feature sheet's save of a camera photo fails, or the limit
refuses it (another writer filled the feature meanwhile, S04-26 AC4),
its files are discarded (S04-36 AC5), and the snack bar reads "The photo
couldn't be added. Try again." or "A map feature can have up to 20
photos, so 1 wasn't added." Then, when the photo's gallery copy was
refused or failed, S03-15 AC16's message follows: "The photo was added,
but …". That is untrue, and the failed one ends "It's kept in the app."
about a photo that is now neither in the app nor in the gallery. AC16's
messages are for a photo that "is still attached". D04-11's fix already
leaves them out for photos stored deleted (`PreparedOutcome`); this story
leaves them out for photos not stored at all.

The sheet also passes no `PhotoNotices` to `addPhotos`, so the once-only
messages show again on each "Add photos" while the sheet is open
(observation 45). S03-15 AC7 and AC16 say "at most once while the form or
sheet is open", as the entry form already does.

No new text. The text that already shows tells the user the photo wasn't
kept: "The photo couldn't be added. Try again." (S03-15 AC4) for a failed
save, and "A map feature can have up to 20 photos, so 1 wasn't added."
(S03-14 AC9) for the limit. Without the gallery message, nothing says it
was kept anywhere.

**Acceptance criteria**

1. Given `addPhotos` with an `onPrepared` that returns an outcome saying
   none of the prepared photos was stored, with its messages, then the
   one snack bar shows those messages, then the intake's own ("c.jpg
   couldn't be added."), then the location-off notice, as today, and
   neither gallery message. The gallery messages aren't marked shown, so
   a later photo stored live with the same `PhotoNotices` still gets them
   once. `PreparedOutcome()` and `PreparedOutcome.storedDeleted()` behave
   as today. [unit, widget]
2. Given a feature's sheet and a camera photo whose gallery copy was
   refused, and again one whose copy failed, when its save fails, on a
   live feature and on a deleted one, then the one snack bar, in the Map
   tab's messenger (D04-10), reads "The photo couldn't be added. Try
   again." and nothing starting "The photo was added". Its files are
   discarded, no row is stored, and the count of photos being prepared
   goes to 0 (S04-26 AC5). With location off as well, the location-off
   notice is on the next line. [widget]
3. Given a camera photo whose gallery copy was refused, and again one
   whose copy failed, that the limit refuses when it is saved (another
   writer filled the feature meanwhile, S04-26 AC4), on a live feature and
   on a deleted one, then the one snack bar reads "A map feature can have
   up to 20 photos, so 1 wasn't added." and nothing starting "The photo
   was added". Its files are discarded, the feature keeps its 20 photos,
   and the count goes to 0. [widget]
4. Given a camera photo with its gallery copy refused, and again one with
   it failed, saved to a live feature, then "1 photo added" shows with
   that gallery message, as today. Stored deleted with its feature, it
   shows neither (S04-36 AC4, unchanged). [widget]
5. Given a feature's sheet left open, when two camera photos are added
   one after the other, each with its gallery copy refused and location
   off, then the first snack bar has "1 photo added", the location-off
   notice and the gallery message, and the second only "1 photo added"
   (S03-15 AC7, AC16). After a failed save (AC2) on that sheet, the next
   photo stored from it still gets the gallery message, once. A sheet
   opened again starts afresh: its first such photo gets both messages.
   [widget]
6. Given the entry form, which passes no `onPrepared`, then nothing
   changes: a camera photo with its gallery copy refused or failed
   reaches the form, and its gallery message shows once while the form
   is open. D04-10's entry form tests
   (`app/test/features/map/add_photos_messages_test.dart`) and
   `app/test/features/log/entry_photos_test.dart` pass unchanged.
   [widget]
7. Given QA's round 11 tests that pin today's behavior in
   `app/test/features/map/feature_photos_deleted_with_round11_qa_test.dart`,
   then `QA S04-36 AC5 (D04-11 retest): a save that fails on a live
   feature: …` and `… on a deleted feature: …` change to expect
   "The photo couldn't be added. Try again." alone, and `QA S04-36 AC5
   (D04-11 retest): refused by the limit on a deleted feature …` the
   limit message alone, each with a dated note naming v0.4.0 observation
   44; `QA observation 45 (today): …` changes to expect "1 photo added"
   alone on the second photo, with a dated note naming observation 45.
   What else they check (files discarded, rows, the count, the Map tab's
   messenger) stays. [widget]

**Notes for the developer**

- **Files:**
  - `app/lib/core/widgets/add_photos_sheet.dart`: a `PreparedOutcome`
    for photos not stored, with its messages (for example
    `PreparedOutcome.notStored(messages)`, or a flag beside
    `storedDeleted`). `addPhotos` passes `aboutStoredPhotos: false` to
    `PhotoNotices.take` for it, as it does for `storedDeleted`. Keep
    `PreparedOutcome()`, `PreparedOutcome.storedDeleted()`, the
    two-argument form and `storedDeleted` as they are, so QA's round 11
    unit tests (`app/test/core/widgets/photo_notices_round11_qa_test.dart`)
    pass unchanged. The doc comments of `PreparedOutcome`,
    `PhotoNotices.take` and `addPhotos` then say "stored deleted, or not
    stored".
  - `app/lib/features/map/feature_sheet.dart`: in `_addPhotos`,
    `onPrepared`'s `catch` returns the new outcome with its message (the
    limit or the failed save). `_FeatureSheetState` keeps one
    `PhotoNotices` for as long as it is open, as the entry form's
    `_notices` does, and passes it as `notices:` (AC5).
- **Not changed:** `entry_form_screen.dart`, `photo_intake.dart`,
  `photo_messages.dart`, `documents_section.dart`, `feature_service.dart`.
- **Why only the feature sheet meets observation 44.** The intake sets
  the gallery flags only for photos it prepared. The entry form passes no
  `onPrepared`, so every prepared photo reaches the form, and the gallery
  message is true there. Receipts (`addReceiptPhoto`) set the flags only
  with a document. The sheet's save is one transaction
  (`FeatureService.addPhotos`), so its photos are stored all or none, and
  a camera pick is one photo.
- **The location-off notice still shows** with a failed save or a
  refusal: it is about the phone and the next photos, as S04-36's
  reading 3 (accepted by QA) says for photos stored deleted.
- **A sheet closed meanwhile** (S04-26 AC4): `addPhotos` and `onPrepared`
  must not use the sheet's `ref` or `context`. The `PhotoNotices` is a
  plain object read when "Add photos" is tapped, so a flow that ends after
  the sheet closed uses that sheet's notices; a sheet opened again has
  new ones (AC5).
- **Tests:** new widget tests beside
  `app/test/features/map/feature_photos_deleted_with_test.dart` (for
  example `app/test/features/map/photo_not_stored_test.dart`, AC2 to
  AC5), and flow tests beside `app/test/core/widgets/add_photos_sheet_test.dart`
  (AC1). If another existing test pins the repeated or the paired
  messages, it changes as AC7 says, with a dated note.
- No new text, schema, stored name or value, route or package. Nothing
  follows D28 to D31. Run after S04-36 and S04-38 are merged (step H of
  "While the owner is away").

**Handoff (developer, 2026-12-04)**

A camera photo that the feature sheet couldn't save (a failed save, or a
refusal by the limit) no longer says "The photo was added, but …" (AC2,
AC3), and the sheet keeps its once-only messages to once while it is
open (AC5). Built on `10ab6a2`. No new text, schema, stored name or
value, route or package.

- `app/lib/core/widgets/add_photos_sheet.dart`: `PreparedOutcome` gains
  `PreparedOutcome.notStored(messages)`, a `notStored` field and an
  `aboutStoredPhotos` getter (false when stored deleted or not stored).
  `addPhotos` passes that getter to `PhotoNotices.take`, so the gallery
  messages are left out, and stay unshown, for both. `PreparedOutcome()`,
  `PreparedOutcome.storedDeleted()`, the two-argument form and
  `storedDeleted` are as they were. The doc comments of
  `PreparedOutcome`, `PhotoNotices.take` and `addPhotos` say "stored
  deleted, or not stored".
- `app/lib/features/map/feature_sheet.dart`: `onPrepared`'s `catch`
  returns `PreparedOutcome.notStored([...])` with the limit or the failed
  save message, as before. `_FeatureSheetState` keeps one `PhotoNotices`
  (`_notices`) while it is open and passes it as `notices:`.
- Not changed: `entry_form_screen.dart`, `photo_intake.dart`,
  `photo_messages.dart`, `documents_section.dart`, `feature_service.dart`.

*Tests*

- New `app/test/core/widgets/add_photos_not_stored_test.dart` (4, AC1):
  the outcome's forms (unit); through `addPhotos`, a `notStored` outcome
  shows its messages, the intake's ("c.jpg couldn't be added.") and the
  location-off notice, and neither gallery message; the gallery messages
  stay unshown, so a later live photo with the same notices gets them
  once; `PreparedOutcome()` and `storedDeleted()` as before.
- New `app/test/features/map/photo_not_stored_test.dart` (14, widget):
  AC2 (a failed save, refused and failed gallery copy, live and deleted
  feature: "The photo couldn't be added. Try again." alone in the Map
  tab's messenger, the file discarded, no row, the count at 0; with
  location off, the notice on the next line); AC3 (the limit, the same
  four cases: the limit message alone, 20 photos kept); AC4 ("1 photo
  added" with the gallery message on a live feature, nothing when stored
  deleted); AC5 (two photos on an open sheet; a failed save, then the
  gallery message once on the next stored photo; a sheet opened again
  starts afresh).
- Changed, each with a dated note (AC7), in
  `app/test/features/map/feature_photos_deleted_with_round11_qa_test.dart`:
  `QA S04-36 AC5 (D04-11 retest): a save that fails on a live feature: …`
  and `… on a deleted feature: …` now expect "The photo couldn't be
  added. Try again." alone, and `… refused by the limit on a deleted
  feature …` the limit message alone (observation 44); `QA observation 45
  (today): …` now expects "1 photo added" alone on the second photo
  (observation 45). Their names say "since S04-39"; what else they check
  is unchanged. The file's header has a dated line too.
- AC6: the entry form passes no `onPrepared` and its own `_notices`, so
  it is unchanged; `add_photos_messages_test.dart` and
  `entry_photos_test.dart` pass unchanged in the full run.
- Without the lib changes (checked on a copy of `10ab6a2` with these
  tests), 11 of the 14 new widget tests and QA's 4 changed tests fail,
  and the AC1 file doesn't compile (`PreparedOutcome.notStored` doesn't
  exist). The 3 that pass check what doesn't change: AC4's two and "a
  sheet opened again starts afresh".

*Results* (on `10ab6a2` plus this change): `build_runner` wrote nothing
new; `flutter analyze` no issues; `flutter test` 6,722 passed, 12
skipped, none failed. `american_spelling_test.dart` was run again after
this note was written. Changed files formatted with `dart format`.

*Readings I took (the owner was away)*

- **The new outcome's shape (AC1).** A named constructor
  `PreparedOutcome.notStored(messages)` with a `notStored` flag, plus an
  `aboutStoredPhotos` getter that `addPhotos` reads, rather than a third
  positional argument, so QA's round 11 unit tests (which use the
  two-argument form) pass unchanged. Merging the two flags into one
  "not stored live" flag later is a small change.
- **Which notices the sheet keeps (AC5).** One `PhotoNotices` per open
  sheet, made with the sheet's state, read when "Add photos" is tapped:
  a flow that ends after the sheet closed uses that sheet's notices, and
  a sheet opened again (or another feature's sheet) has new ones. Nothing
  is kept by feature id.
- **The location-off notice** still shows with a failed save or a
  refusal (on the next line), as the notes say: it is about the phone.

*For QA*

- `_snackGone` in the new widget tests pumps 10 seconds so the Map tab's
  snack bar goes before the next photo; QA's observation 45 test reads
  `.last` instead, and both pass.
- With the sheet's notices shared, the location-off notice also shows
  once per open sheet now (it was once per "Add photos"), as S03-15 AC7
  asks.

**QA (round 12, 2026-12-04, on `60f5503`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 12: S04-39"); all
seven criteria pass, no defect. A camera photo whose save fails, or that
the limit refuses, on a live or a deleted feature, shows only "The photo
couldn't be added. Try again." or the limit message (with the
location-off notice on the next line when location is off), in the Map
tab's messenger (D04-10); its file is discarded, no row is stored, and
S04-26's count goes to 0. The gallery messages, left unshown, still come
once with the next photo stored live. The sheet keeps one `PhotoNotices`
while open. The developer's three readings meet the criteria:
`PreparedOutcome.notStored` with `aboutStoredPhotos` leaves the
two-argument form and round 11's unit tests unchanged (AC1); a flow that
ends after its sheet closed uses that sheet's notices, and a sheet opened
again or another feature's sheet starts afresh (AC5); the location-off
notice once per open sheet, with a failed save or a refusal too, is what
S03-15 AC7 asks. Round 11's four tests changed by AC7 follow it and
aren't weakened. The entry form is unchanged (AC6). Photos stored
deleted still say nothing of the gallery (S04-36, D04-11). A gallery pick
of three with one unreadable says only true things when stored, failed
or refused. QA added 15 tests in
`app/test/core/widgets/photo_notices_round12_qa_test.dart`,
`app/test/features/map/photo_not_stored_round12_qa_test.dart` and
`app/test/features/log/entry_photos_round12_qa_test.dart`. Observations
46 (a failed save of several photos says "The photo" in the singular)
and 47 (two comment leftovers) are trivial, for the analyst.

### S04-40 An owner card keeps a State typed on its own

Status: Done
Traces: PLN-1 (owners' mailing addresses), O39 (the owner's answer to Q182), O16, S03-29 AC2 (changed for owner cards only), S04-27 AC1 and its reading 1, NFR-14, NFR-15

Added on 2026-12-04 from the owner's answer O39.

As a landowner entering a co-owner who lives out of state, I want the
State I typed on the owner's card to be kept even when I don't know the
rest of the address yet, so that nothing I type vanishes on Save.

Today an owner card whose address has only a State other than "TX" asks
for the owner's name (S04-27 AC1). Once a name is typed, Save stores the
owner with no mailing address at all, because S03-29 AC2's
`cleanAddress` drops a State with no street, city or ZIP. O39 keeps that
State, for owner cards only.

**Acceptance criteria**

1. Given an owner's mailing address as saved from a card, when street,
   city and ZIP are blank and the State is a value of its own
   (`ownerStateIsValue`: trimmed, neither empty nor "TX" in any case),
   then the State is kept, trimmed and in capitals: "CO", "co" and " co "
   give "CO", with street, city and ZIP null. With only "TX" ("tx",
   " TX ") or an empty State, the address is empty, as today. With a
   street, city or ZIP, it is `cleanAddress`'s result, unchanged. [unit]
2. Given `cleanAddress` itself, then it is unchanged:
   `cleanAddress(state: 'CO')` is still empty, so the property's physical
   address still drops a State typed on its own (S03-29 AC2, unchanged
   for the property). [unit]
3. Given Edit property and a new owner card with Name "Jane Roe" and only
   State "CO", when the user saves, then the owner is stored with mailing
   State "CO" and no street, city or ZIP. Property details shows "CO"
   under the name instead of "No mailing address", and Edit property
   opens the card with State "CO". [widget]
4. Given an owner card with a name and only the prefilled "TX", "tx",
   " TX " or an empty State, then Save stores no mailing address. A card
   with no name and only that State still shows no error and is dropped
   (S04-27 AC1, unchanged). [widget]
5. Given a card with only a State that isn't a state code ("Tex", "ZZ"),
   then the State's own error shows and Save is blocked, as for any State
   (S03-29 AC1), so nothing invalid is stored. [widget]
6. Given Add property with only State "OK" typed in the physical address,
   then Save stores no physical address, as today. [widget]
7. Given the tests that pin the old behavior, then each changes with a
   dated note naming O39:
   - `app/test/features/properties/address_form_fixes_test.dart`,
     `S04-27 AC1: a new owner card whose only change is State "CO" shows
     "Enter the owner's name" and blocks Save until a name is typed`: its
     last check expects mailing State "CO";
   - `app/test/features/properties/address_form_round7_qa_test.dart`,
     `QA S04-27 AC1 (reading 1, Q182, as built): a name and only State
     "CO" saves the owner with no mailing address at all`: it expects
     State "CO" and no street, city or ZIP, and its name says so;
   - `app/test/core/domain/address_form_round7_qa_test.dart`, `QA S04-27
     AC1 (reading 1, Q182, as built): a name and only State "CO" clean to
     no mailing address, so the State isn't saved`: its `cleanAddress`
     checks stay (AC2); its name says that is the property's rule, and it
     checks the owner's rule (AC1) beside it.

   Any other test that pins the old behavior is named in the handoff with
   its change. [unit, widget]

**Notes for the developer**

- **Files:** `app/lib/core/domain/property_details_input.dart` (a new pure
  function for an owner's mailing address, for example
  `cleanOwnerAddress`, which calls `cleanAddress` and keeps a lone State
  that `ownerStateIsValue` accepts),
  `app/lib/features/properties/owner_cards.dart` (`OwnerDraft.toFields`
  uses it), and the tests in AC7.
- **Why the property's own address is unchanged:** O39 is about owner
  cards, and decisions.md records it as "S03-29 AC2 changes for owner
  cards only". A property's State on its own carries nothing: every
  property is a Texas property placed by its county (PLN-1), the form
  prefills "TX", and the address lookup needs a street. So the physical
  address keeps S03-29 AC2.
- `ownerCardHasValue` and `ownerNameError` don't change: S04-27 AC1
  already counts such a State as a value.
- Nothing else needs a change for a lone State: the owner repository
  checks only `stateError` (it accepts "CO" alone), `Address.oneLine`
  shows "CO", and backup and restore carry the column as it is.
  `lookupQuery` asks nothing without a street, so S04-3 is unchanged.
- No schema, stored name, text or package change. Stored rows aren't
  rewritten: an owner saved before this story without the State stays
  as it is.

**Handoff (developer, 2026-12-05)**

Built on `593bc7d`, in one batch with S04-44 (built after it, in the same
files). AC1 to AC7 have tests; none is `[manual]`. No schema, stored
name, text, route or package change; stored rows aren't rewritten.

*What changed*

- `app/lib/core/domain/property_details_input.dart`: new
  `cleanOwnerAddress({street, city, state, zip})`, the owner's rule. It
  returns `cleanAddress`'s result, except when that is empty and
  `ownerStateIsValue(state)` holds: then it is `Address(state: …)` with
  the State trimmed (inner spaces collapsed, as every part is) and in
  capitals. `cleanAddress` itself is unchanged (AC2); its doc comment now
  says it is the physical address's rule and points to the owner's.
- `app/lib/features/properties/owner_cards.dart`: `OwnerDraft.toFields()`
  cleans the mailing address with `cleanOwnerAddress`; its doc comment
  says a lone State is kept once a name is typed. `ownerCardHasValue`,
  `ownerNameError`, the repository and Property details are untouched, as
  the notes say.

*Tests* (new ones named `S04-40 ACn: …`)

- New `app/test/core/domain/owner_address_test.dart`: AC1 (4 unit tests:
  "CO", "co", " co " and a tab give "CO", also with blank parts; "TX",
  "tx", " TX ", empty, spaces and null give an empty address; with a
  street, city or ZIP it equals `cleanAddress`'s result) and AC2 (1:
  `cleanAddress(state: 'CO')` and "OK" stay empty). The same file holds
  S04-44 AC4's four unit tests.
- New `app/test/features/properties/owner_lone_state_test.dart` (13
  widget tests): AC3 (Jane Roe with only "CO": stored State "CO" and no
  street, city or ZIP; Property details shows "CO" in her row and not "No
  mailing address"; Edit opens her card with State "CO"; " co " saves
  "CO"), AC4 (a named card with the prefilled "TX", "tx", " TX " or an
  empty State saves no mailing address; the same with no name shows no
  error and is dropped), AC5 ("Tex" and "ZZ" show the State's error, Save
  stays on the form, nothing stored) and AC6 (Add property with only
  State "OK" stores no physical address). AC3's first test fails before
  the change (mailing State null).
- Changed for AC7, each with a dated note naming O39:
  - `app/test/features/properties/address_form_fixes_test.dart`, "S04-27
    AC1: a new owner card whose only change is State "CO" …": its last
    check expects mailing State "CO", and street, city and ZIP null.
  - `app/test/features/properties/address_form_round7_qa_test.dart`: now
    "QA S04-27 AC1 (reading 1 replaced by S04-40, O39): a name and only
    State "CO" saves the owner with mailing State "CO" and no street,
    city or ZIP", expecting that.
  - `app/test/core/domain/address_form_round7_qa_test.dart`: now "QA
    S04-27 AC1 (reading 1 replaced by S04-40, O39): only State "CO"
    cleans to no address by the property's rule (cleanAddress), and to
    State "CO" alone by the owner's (cleanOwnerAddress)". Its
    `cleanAddress` checks stay; `cleanOwnerAddress` is checked beside them.
- No other test pinned the old behavior. I searched the tests for owner
  cards given a lone State and for owners expected with no mailing State:
  `property_screens_qa_round9b_test.dart`'s "only State CO" card is
  removed before Save; `property_form_details_test.dart`'s "ZZ" and
  "CO" cards have a street; round 20's blank card with "OK" checks the
  snapshot, which reads the raw texts. None changed.

*Checks (the batch, S04-40 and S04-44, 2026-12-05)*

`flutter analyze`: no issues. `flutter test`, in six groups of at most
two at a time: 7701 passed, 12 skipped, 0 failed, from 01:27 to 01:56
UTC (about 29 minutes; 46 minutes of group time). The tile store's
"(race, as built)" test passed. `build_runner` leaves the tree clean.
Only the files changed here were formatted.

*Readings*

1. "Trimmed" also collapses inner spaces, as for every part of an
   address. It makes no difference to what can be saved: a State with an
   inner space ("C O") fails `stateError`, which blocks Save (AC5).
2. `cleanOwnerAddress` keeps any lone State that `ownerStateIsValue`
   accepts, valid or not ("zz" gives "ZZ"; a unit test says so). Nothing
   invalid is stored because the State's own error blocks Save first, and
   the owner repository checks `stateError` too.

*For QA*

- The physical address's Save still calls `cleanAddress`
  (`property_form_screen.dart`, `_save` and `_inputs`), so a lone State
  there is still dropped (AC6).
- S04-44's box never copies a lone State: a physical address with only a
  State is empty once cleaned, so a checked card follows it to four
  empty fields (S04-44 AC7's test).

**QA (round 23, 2026-12-05, on `c287e52`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 23: S04-40 and
S04-44"); all seven criteria pass, no defect. Only owner cards keep a lone
State: `cleanOwnerAddress` is called only by `OwnerDraft.toFields`, and it
equals `cleanAddress` on every input QA tried except a lone State of its
own; the physical address still drops it. Every invalid lone State the
rule keeps ("zz" gives "ZZ", "Tex", "T X") fails `stateError`, so the
State's own error blocks Save, and the owner repository refuses an owner
with only "ZZ" and writes nothing (`ArgumentError` naming
`mailingState`). The three changed tests keep their earlier checks, change
only what O39 changes, and each has a dated note naming O39. QA agrees
with readings 1 and 2. QA added 4 tests (3 unit, 1 on the repository) in
`app/test/core/data/owner_address_round23_qa_test.dart`.

### S04-41 The last notification counts only what can still bring a reminder

Status: Done
Traces: O40 (the owner's answer to Q183), O22, SCH-4, SCH-5, SCH-6, SCH-7, SCH-8, PLN-6 (a plan's years), PLN-9 (the version in effect), S04-20 AC2 (changed); v0.4.0 observations 6 and 7

Added on 2026-12-04 from the owner's answer O40.

As a landowner whose plan's years are over, I want no "Your reminders
stop after today" notification when no reminder could come anyway, so
that the app asks me to open it only when it matters.

**Acceptance criteria**

1. Given `remindersCouldCome` with today (the calendar date of `now`,
   passed in; the domain reads no clock), then a property's plan counts
   only when a saved version with at least one practice is in effect on
   today or a later day, in a year its plan covers (PLN-6: its start year
   through its end year, or every year on for an ongoing plan). Pinned,
   with today 2026-12-04 unless named:
   - a plan for 2018 to 2020 whose only version is active with no end
     date: doesn't count;
   - a plan "2024 onward": counts;
   - a plan for 2027 to 2031 whose version takes effect on Jan 1, 2027:
     counts;
   - a plan for 2026 only, with a Dec–Feb window: counts on Dec 31, 2026,
     and doesn't on Jan 1, 2027, since its practices don't apply in 2027
     and no reminder for it fires then;
   - a version superseded on Dec 31, 2025, followed by one with no
     practices: doesn't count;
   - only a draft: doesn't count;
   - a version that is never in effect (`isEverInEffect` false): doesn't
     count.
   [unit]
2. Given the monthly notification on, then it counts a plan as AC1 reads
   it, or a report due date (`reportDueOf`, unchanged). An enabled chore
   alone doesn't count for it, under "Only the monthly plan
   notification" and with the monthly notification on and chore
   reminders off: `monthlyPlanBody` lists chores only beside a plan in
   effect, so it says nothing for a chore alone. With chore reminders on
   (and "Only the monthly plan notification" off), an enabled chore
   counts, as today. [unit]
3. Given a seeded random set of properties (plans with various years and
   effective dates, practices with windows that wrap the year end,
   chores enabled and not, report due dates and "not required") and every
   combination of the reminder settings, at dates across a year end, then
   whenever `planReminders` from that date over 1,096 days gives any
   notification, `remindersCouldCome` is true. The rule never says no
   reminder can come when one would. [unit]
4. Given what AC2 of S04-20 still says, then it holds: a window reminder
   kind with a plan that counts, report reminders with a due date, and
   chore reminders with an enabled chore each plan the last notification;
   Q180 holds (with window reminders on and an ongoing plan's next window
   five months away, it is planned on the 90th day). With every kind off,
   or nothing that counts, it isn't planned, and one pending from an
   earlier run is canceled. S04-20 AC1, AC3 to AC5 are unchanged. [unit]
5. Given `ReminderSync` on a phone whose only plan ended in 2020, with
   window reminders on and a last notification pending from an earlier
   run, when it runs, then no last notification is planned and the
   pending one is canceled. [unit, with the fake scheduler]
6. Given the tests that pin S04-20 AC2's old reading, then each changes
   with a dated note naming O40:
   - in `app/test/core/domain/reminders/schedule_ends_round2_qa_test.dart`,
     `QA S04-20 AC2 (reading): a plan that ended years ago still counts
     as "a plan with practices"; …` and `QA S04-20 AC2 (reading): the
     monthly notification on with only an enabled chore plans the last
     notification and nothing else (recorded)` now expect no last
     notification;
   - in `app/test/core/domain/reminders/schedule_ends_test.dart`,
     `S04-20 AC2: the monthly notification on, with a plan with
     practices, an enabled chore or a report due date` changes for its
     chore case, and `S04-20 AC2: "Only the monthly plan notification"
     turns the other kinds off, and the monthly one on` too if it counts
     a chore.

   Any other test whose fixture plan ended before its `now`, and which
   so plans no last notification now, is named in the handoff with its
   change. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/domain/reminders/schedule_ends.dart`
  (`remindersCouldCome` takes `now`; `withScheduleEnds` already has it
  and passes it on), perhaps a helper beside `PropertyPlans.planOn` in
  `app/lib/core/domain/` that answers "does a plan apply on some day from
  today on", and the tests in AC6. `ReminderSync` should need no change.
- Read the plan the way `planOn` does (`PlanVersionInfo.isEverInEffect`,
  `isInEffectOn`, `appliesInYear`, and the practices that apply in a
  year), so the rule and the reminders can't disagree; AC3 checks it.
  Work it out from the versions' dates and years rather than looping
  over days.
- **Reading taken (for the owner to see):** O40 (b) names "Only the
  monthly plan notification". AC2 also covers the monthly notification
  on with chore reminders off, by the rule the owner agreed ("count only
  what can still bring a reminder"): in both, the monthly notification
  says nothing for a chore alone. Going back is one condition in
  `remindersCouldCome`.
- S04-20's reading "a plan with practices is any saved version" is
  replaced by AC1. Nothing stored changes; the key, id, kind and channel
  are unchanged (D6). No text, schema or package change.

**Handoff (developer)**

Built on 2026-12-04 on `b3d731c`, in one batch with S04-42; this story
was built first. AC1 to AC6 have tests. No text, schema, stored name,
key, id, kind, channel or package change (D6). `ReminderSync` is
unchanged. I didn't touch `core/app/`, `features/` or the map.

*What changed*

- `app/lib/core/domain/dashboard.dart`: `PropertyPlans.hasPracticesFrom(today)`
  (beside `planOn`): whether `planOn` gives at least one practice on
  `today` or some later day. It works from the versions' dates and years,
  not day by day: the version in effect (`versionInEffectOn`, so drafts
  and versions never in effect are left out, and the highest version
  number wins an overlap) can change only on a version's first day or the
  day after its last. Between those days one version decides, over a range
  of years, and a practice counts when `appliesInYear` holds in some year
  of that range (the plan's years and the practice's own).
- `app/lib/core/domain/reminders/schedule_ends.dart`: `remindersCouldCome`
  takes `now` (a wall-clock value; today is its calendar date, and no clock
  is read). A plan counts by `hasPracticesFrom(today)` (AC1). The monthly
  notification counts a plan that counts or a report due date
  (`reportDueOf`), and no longer an enabled chore alone (AC2). Window
  kinds, report reminders and chore reminders are as before.
  `withScheduleEnds` passes its `now` on.

*Tests*

- New `app/test/core/domain/reminders/schedule_ends_s04_41_test.dart`, 21
  unit tests:
  - AC1: each pinned case with today 2026-12-04 (2018 to 2020; "2024
    onward"; 2027 to 2031 from Jan 1, 2027; 2026 only with a Dec–Feb
    window on Dec 31, 2026 and Jan 1, 2027, where `planReminders` over
    1,096 days gives nothing; superseded on Dec 31, 2025 then a version
    with no practices; only a draft; never in effect). Also practices
    limited to years, a later version with no practices taking over, a
    gap before a later version, the time of day, and 300 seeded random
    plans where `hasPracticesFrom` equals `planOn` read day by day to 2037.
  - AC2: the monthly notification with a plan or a due date; "Only the
    monthly plan notification" and "monthly on, chores off" with a chore
    alone (false, and nothing planned); chore reminders on with a custom
    or practice chore (true, as before).
  - AC3: 30 seeded random sets of 1 to 3 properties (0 to 3 versions with
    random statuses, years, effective dates, end dates that can come
    before the start; 0 to 3 practices with random windows, wrapping or
    not, and years of their own; chores enabled or not, custom or for a
    practice; due dates and every report requirement) × all 128
    combinations of the 7 switches (random reminder and monthly times and
    days) × 5 dates across two year ends. Whenever `remindersCouldCome`
    is false, `planReminders` over 1,096 days is empty (and so is
    `withScheduleEnds`). It checks that both answers occur over a
    thousand times each, and that the new narrowing is exercised (windows
    on, a version with practices, still false) over 50 times.
  - AC4: S04-20 AC2's remaining cases, Q180 on 2026-12-04 (fires
    2027-03-04 at 8:00), and the pending one canceled for every kind off,
    an ended plan with default or window-only settings, and a chore alone
    with only the monthly notification.
- New `app/test/core/data/reminder_sync_schedule_ends_s04_41_test.dart`, 2
  unit tests with the fake scheduler (AC5): a plan for 2018 to 2020 run on
  2019-11-29 schedules the last notification; run again on 2026-12-04 with
  window reminders only (and with the default settings) it is canceled and
  none is planned. An enabled chore with chore reminders on brings it back.
- Changed, each with a dated note naming O40 (AC6):
  - `schedule_ends_round2_qa_test.dart`: `QA S04-20 AC2 (reading): a plan
    that ended years ago …` and `QA S04-20 AC2 (reading): the monthly
    notification on with only an enabled chore …` now expect
    `remindersCouldCome` false and nothing planned. Their names keep the
    old text and add "changed by S04-41 (O40): …".
  - `schedule_ends_test.dart`: `S04-20 AC2: the monthly notification on,
    with a plan with practices, an enabled chore or a report due date`
    (renamed to say a chore alone no longer counts) and `S04-20 AC2:
    "Only the monthly plan notification" turns the other kinds off, and
    the monthly one on` expect false for the chore alone; the latter
    gains a due-date case.
  - Both files' `could` helpers pass their fixture's `now`.
- **Other tests whose plan ended before their `now`:** none; no other test
  changed. The full suite passes with only the four above changed (the
  reminder fixtures' plans are ongoing from 2026).
- With `hasPracticesFrom` taking no account of later versions, 4 of the new
  tests fail (AC3's among them). With S04-20's rule put back, 13 of the 23
  new tests fail (AC1 to AC5), and so do the 4 changed ones.

*Readings taken*

- **"In effect on today or a later day"** is read through `planOn`, the
  way the reminders read it: on each day, the version in effect then and
  its practices that apply in that day's year. So a plan for 2026 only
  counts until Dec 31, 2026, as AC1 pins, even if no reminder for it falls
  on its last days (the rule may say yes when nothing comes; AC3 checks
  only the other way).
- **Today** is `now`'s calendar date, whatever the time: on Dec 31 at
  23:59 a 2026-only plan still counts.
- **Chore reminders** keep counting any enabled chore, a practice chore
  included, whether or not its practice still applies (AC2: "as today").
- **Report due dates** are unchanged (`reportDueOf`): a due date with the
  report marked not required doesn't count.
- The helper is in `core/domain/dashboard.dart`, beside `planOn`, as the
  notes suggest; nothing in `core/app/` changed.

*For QA*

- Checks after both stories: `flutter analyze` reports no issues; the full
  `flutter test` passed, 7,274 tests with 12 skipped and none failing, run
  in 5 parts (about 52 minutes); `build_runner` leaves the tree clean.
- Nothing to see on a phone: the rule only decides whether the last
  notification is scheduled. To try it: a property whose only plan's
  years are over (or only "Only the monthly plan notification" with a
  chore), open the app: no "Your reminders stop after today" is pending.
- Files for this story (commit on their own): `app/lib/core/domain/dashboard.dart`,
  `app/lib/core/domain/reminders/schedule_ends.dart`,
  `app/test/core/domain/reminders/schedule_ends_s04_41_test.dart`,
  `app/test/core/data/reminder_sync_schedule_ends_s04_41_test.dart`,
  `app/test/core/domain/reminders/schedule_ends_test.dart`,
  `app/test/core/domain/reminders/schedule_ends_round2_qa_test.dart`, and
  this note.

**QA (round 18, 2026-12-04, on `dd65339`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 18: S04-19 retest
(D04-12), S04-41 and S04-42"); all six criteria pass, no defect.
`PropertyPlans.hasPracticesFrom(today)` equals `planOn` read day by day on
600 more seeded plans, each read on up to 5 days (year ends, Feb 29, a
version's first and last day and the day after as today, equal version
numbers, versions in any order, Dec-Feb windows, practices with years
outside the plan's) and on each day as a local time at 23:59. The developer's
readings hold: a 2026-only plan counts on Dec 31, 2026 at 23:59 (local or
UTC) and not at 00:00 on Jan 1, 2027; with chore reminders on, a practice
chore whose practice no longer applies still counts, as AC2's "as today"
says, though it brings no reminder, so the last notification is planned
alone (observation 68). On a plan's last day the last notification is
planned alone too, as AC1 pins (observation 69). The four changed tests
keep every other check. Observations 68 and 69 are trivial, for the
analyst. QA added 6 tests in
`app/test/core/domain/reminders/schedule_ends_round18_qa_test.dart`.

### S04-42 Saving imagery stops after a minute with no answer

Status: Done
Traces: MAP-11, O41 (the owner's answer to Q184), O14, O23, S04-24 (a time limit beside AC2's count), S03-28 AC3; v0.4.0 observation 19

Added on 2026-12-04 from the owner's answer O41.

As a landowner saving imagery on Wi-Fi that has no internet behind it,
I want the save to stop and tell me within about a minute, so that I'm
not left waiting over three minutes for a save that can't go on.

Today each hanging request waits the store's 20 s timeout, 2 at a time,
until 20 have failed in a row: about 200 s.

**Acceptance criteria**

1. Given a save whose requests get no answer (each waits the store's
   20 s timeout and fails), when 60 seconds (`maxSaveSilence`, a named
   constant beside `maxFailedInARow`) pass with no answer since the first
   request started or since the last answer, then no further request
   starts, and when the open ones end, the save ends with the connection
   reason (`ImagerySaveStop.connection`). It ends at most 80 s (the 60 s
   and one request's timeout) after the last answer. [unit, fake time]
2. Given a save, then an answer is a stored tile or a 404 (S04-23's
   "stored" and "none there"), and each one starts the 60 s again. A
   failed request (no connection, a timeout, another status, a body that
   isn't an image) doesn't. Pinned: a server that answers one request
   every 50 s and lets the others hang never stops on time; a server that
   answers every request after 15 s (slow, within the timeout) finishes
   the plan with no stop. [unit, fake time]
3. Given S04-24's other stops, then they are unchanged: a failed write
   stops at once with the storage reason; 20 failed requests in a row
   stop with the connection reason, and any answer resets that count;
   "Stop" asked first keeps the user's reason. When the time limit and
   another reason meet, the first one reached is the reason. [unit]
4. Given the save's first step (checking which tiles are already
   stored), then the 60 s don't run during it: they start with the first
   request. A save with nothing missing makes no request and never stops
   on time. Once a save ends, for any reason, no timer is left running.
   [unit]
5. Given the map's view, then it is unchanged: `tileRequestTimeout` is
   still 20 s, the store has no time limit of its own, and
   `app/lib/core/map/tile_store.dart` doesn't change. [unit]
6. Given Property details' saved imagery section after a stop on time,
   then it reads "Saving stopped: the connection was lost. Try again
   later." (`imageryStoppedConnectionMessage`, S04-24's text; no new
   text), with no snackbar, and "Save imagery for offline use" can save
   again, fetching only what is missing (S03-28 AC3). [widget, with
   S03-28's fakes]
7. Given QA's arithmetic test in
   `app/test/core/map/imagery_stop_round5_qa_test.dart` that records
   about 200 s on a hanging network (10 rounds of the 20 s timeout), then
   it changes with a dated note naming O41 to AC1's bound. S04-24's other
   tests and QA's pass unchanged. [unit]
8. Given the owner's or QA's phone saving a property's imagery on Wi-Fi,
   when the internet behind the Wi-Fi goes (for example a second phone's
   hotspot with its mobile data turned off), then the save stops with
   the connection message within about 80 s; record the time. With the
   internet back, saving again fetches only what is missing. [manual,
   Needs device]

**Notes for the developer**

- **Files:** `app/lib/core/domain/map/tile_math.dart` (`maxSaveSilence`
  beside `maxFailedInARow`), `app/lib/core/map/imagery_downloader.dart`
  (the loop), and their tests.
- The time limit only sets the stop reason; the workers check it before
  each request, as for the other stops. A request in flight can't be
  canceled, so the save ends when the open ones end (each at most 20 s).
- **Fake time:** give `TileStoreDownloader` a seam for its timer or clock
  (a constructor argument with the real one as default), so tests run on
  fake time with no wall-clock waits (observation 34). That needs no new
  package.
- **Reading taken:** the owner's "within about a minute" is met as 60 s
  with no answer, then at most one request's 20 s timeout: 60 to 80 s.
  A shorter request timeout for saves was the other option in Q184 and
  wasn't chosen, so a slow connection that still answers isn't stopped.
- The 2 requests at once, the 5,000-tile limit and the zooms are
  unchanged (O23). Nothing stored changes.

**Handoff (developer)**

Built on 2026-12-04 on `b3d731c`, in one batch after S04-41. AC1 to AC7
have tests; AC8 needs a phone (steps below, not done). No text, schema,
stored data or package change. `tile_store.dart`, `tileRequestTimeout`,
the map's view, `map_surface.dart`, `core/map/surface/`, `imagery_saver.dart`
and `saved_imagery_section.dart` are unchanged; the 2 requests at once,
the 5,000-tile limit and the zooms too (O23).

*What changed*

- `app/lib/core/domain/map/tile_math.dart`: `maxSaveSilence =
  Duration(seconds: 60)`, beside `maxFailedInARow`.
- `app/lib/core/map/imagery_downloader.dart`:
  - `TileStoreDownloader` takes `startTimer` (`Timer Function(Duration,
    void Function())`, default `Timer.new`): the seam for fake time. The
    provider in `imagery_saver.dart` uses the default.
  - The loop starts a `maxSaveSilence` timer just before the save's first
    request (not during the "already stored?" check), and starts it again
    on each answer (`TileStored`, `TileNoneThere`). A failed request or a
    failed write doesn't. When it fires it calls the same `cannotGoOn` as
    the other stops, with `ImagerySaveStop.connection`, so the workers
    start no further request and the save ends when the open ones do.
    "Stop" asked first keeps the user's reason; a reason already set
    stays (the first one reached wins).
  - The timer is canceled when the workers end (in a `finally`), so none
    outlives a save, whatever the reason.
  - The docs of `ImagerySaveStop.connection` and `ImageryDownloader.save`
    name the time limit.

*Tests*

- New `app/test/core/map/imagery_save_silence_test.dart`, 21 unit tests on
  fake time. A `FakeTime` runs the save in a zone whose timers are fake
  (so the store's 20 s timeout is fake too) and is also given to the
  downloader's seam; time moves only when the test moves it, firing timers
  in order and letting microtasks run between them. Most tests use a store
  in memory (a `TileStore` subclass overriding `holds` and
  `fetchAndStore`, with the store's `tileRequestTimeout`); two use the real
  store with a server that never answers.
  - AC1: a network that never answers: requests at 0, 0, 20, 20, 40 and 40
    s, then none, ending at 60 s with the connection reason (with the
    memory store and with the real store and its own timeout). The bound:
    the first request answered at 1 s, a request started at 60 s (59 s
    after it) is waited for, and the save ends at exactly 80 s; no request
    starts after 61 s.
  - AC2: one request answered every 50 s while the others hang goes
    through all 30 tiles with no stop; a first answer due at 70 s comes
    too late (stopped at 60 s); every request answered after 15 s (tiles,
    or tiles and 404s) finishes 40 tiles in 300 s with no stop; requests
    failing every 10 s stop at 60 s after 12 failures (failures don't
    restart the 60 s); a 404 at 50 s moves the limit to 110 s.
  - AC3: a failed write at 5 s stops with storage (ends at 20 s); 20
    failures in a row at 1 s each stop on the count at 11 s (21 requests:
    the other worker's started just before the 20th failure); 19
    failures, a 404 and 19 more don't stop; "Stop" at 50 s keeps the
    user's reason when the limit comes at 60 s; the limit first keeps the
    connection reason when "Stop" is tapped, or a write fails, after it;
    a write failing first keeps storage when the limit comes later.
  - AC4: with each "already stored?" check taking 1 s, the first request
    starts at 60 s and the save stops at 120 s; nothing missing makes no
    request and starts no timer; after a whole save, a stop on time, a
    storage stop, a user stop and a stop on the count, no timer is left
    active (the downloader's or the store's).
  - AC5: `tileRequestTimeout` is 20 s and the store's default; the real
    store's `fetchAndStore` called 5 times in a row on a server that never
    answers fails each after its whole 20 s (at 20, 40, 60, 80, 100 s: no
    limit of its own); `tile_store.dart` doesn't name `maxSaveSilence` or
    the downloader.
- New `app/test/features/properties/save_imagery_silence_test.dart`, 1
  widget test (AC6) with S03-28's fakes for the store's size and the
  network check, and the real `TileStoreDownloader` over the memory store,
  so the 60 s run on the widget test's fake time. 4 tiles are answered,
  then nothing: still "Saving imagery: …" at 58 s; by 80 s the section
  reads "Saving stopped: the connection was lost. Try again later."
  (`imageryStoppedConnectionMessage`), no snackbar, "Save imagery for
  offline use" enabled. With the internet back, saving again asks for the
  17 missing tiles only and ends "Imagery saved for offline use".
- Changed with a dated note naming O41 (AC7):
  `app/test/core/map/imagery_stop_round5_qa_test.dart`, `QA S04-24 AC2
  (timing, for the owner)`: it keeps the 200 s arithmetic for the count
  alone and now expects AC1's bound: 60 s plus one 20 s timeout = 80 s,
  less than 200 s, with 6 requests failing before the limit (fewer than
  20). Its name says so. S04-24's tests and QA's other tests pass
  unchanged.
- With the timer's callback emptied, 9 of the 21 unit tests and the
  widget test fail; without the restart on a stored tile, 4 fail; without
  the cancel at the end, the AC4 timer test fails.

*Readings taken*

- **When the limit is checked:** a timer, not a check at each request's
  end, so "the first one reached" is decided by time: a limit reached at
  60 s keeps the connection reason even if "Stop" is tapped at 70 s while
  a request is still open. With a check at each request's end, that case
  would have given the user's reason.
- **The plan's last tiles:** if the limit fires while the plan's last
  requests are open, the save ends with the connection reason (the
  section says why), as S04-24 does for its count on the last tile.
- **Ties:** when the limit and a request's 20 s timeout fall at the same
  instant, the limit's timer (started earlier) fires first, so no request
  starts at that instant.
- **"Since the first request started":** the timer starts just before the
  first worker's first request; the second worker's first request starts
  in the same turn.
- The seam is a timer factory, not a clock: the notes allowed either, and
  a timer is what fires the stop while every request is still hanging.

*For QA*

- Checks after both stories: `flutter analyze` reports no issues; the full
  `flutter test` passed, 7,274 tests with 12 skipped and none failing, run
  in 5 parts (about 52 minutes); `build_runner` leaves the tree clean.
- `tile_store.dart` has no diff (`git diff --stat` on the batch).
- The fake time is hand-written (no package): `FakeTime` and `MemoryStore`
  in `imagery_save_silence_test.dart`, which the widget test imports.
- Files for this story (commit on their own):
  `app/lib/core/domain/map/tile_math.dart`,
  `app/lib/core/map/imagery_downloader.dart`,
  `app/test/core/map/imagery_save_silence_test.dart`,
  `app/test/features/properties/save_imagery_silence_test.dart`,
  `app/test/core/map/imagery_stop_round5_qa_test.dart`, and this note.

*Phone steps for AC8 [manual, Needs device] (not done)*

1. Turn on a second phone's hotspot, with its mobile data on, and connect
   the test phone to it.
2. Open a property with a boundary large enough for a few hundred tiles
   (or clear its saved imagery in Property details first).
3. In Property details, "Saved imagery", tap "Save imagery for offline
   use", then "Save". When the line reads "Saving imagery: 30 of …" or
   more, turn the second phone's mobile data off (Wi-Fi with no internet
   behind it). Start a timer.
4. Expect within about 80 s: the line goes, the section reads "Saving
   stopped: the connection was lost. Try again later.", no snackbar, and
   "Save imagery for offline use" is enabled. Record the time.
5. Turn the second phone's mobile data back on. Tap "Save imagery for
   offline use", then "Save": the count starts at the tiles already saved
   and ends "Imagery saved for offline use".

**QA (round 18, 2026-12-04, on `dd65339`)**

Done, with AC8 Needs device (`docs/qa/sprint-04-v0.4.0-report.md`,
"Round 18: S04-19 retest (D04-12), S04-41 and S04-42"); AC1 to AC7 pass,
no defect. AC8 needs the owner's phone and two networks; the report has
the numbered steps. The timer starts just before the first request (not
during the "already stored?" check), restarts on each stored tile or 404
only, and is canceled in a `finally` once the workers end: QA's fake-time
tests add an error thrown by the store (the other worker goes on until
the limit, then no timer is left), "Stop" during the check (no request,
no timer), and a second save with the same downloader (its own 60 s). The
developer's readings hold: the timer decides "the first one reached"; at
the same instant the limit wins over an answer and over a timeout, as its
timer was started first; when the limit comes while the plan's last
request is open, the save ends with the connection reason when it
answers, the late tile is kept, and earlier requests have failed, so the
message is right. `tile_store.dart`, `tileRequestTimeout` (20 s) and the
map's view are untouched; QA's changed arithmetic test (60 s + 20 s = 80
s, 6 requests failing before the limit) is right and keeps the 200 s
arithmetic. QA added 7 tests in
`app/test/core/map/imagery_save_silence_round18_qa_test.dart`.

### S04-43 Every form's last controls stay above Android's navigation bar

Status: Done
Traces: NFR-5 (touch targets of at least 48 dp; quick add reachable with one thumb), NFR-1 (Android); the owner's report of 2026-12-04; D04-5 (the keyboard)

Added on 2026-12-04 from the owner's report: "options at the bottom of
forms are cut off by the 3 button menu in Android".

As a landowner filling a form on my phone, I want the buttons and fields
at the bottom of every form to sit above Android's navigation buttons,
so that I can see and tap them.

**Why it happens** (the analyst's reading, 2026-12-04): Android 15 and
later draw an app edge to edge, behind the navigation bar. The app
targets Flutter's default SDK (`targetSdk = flutter.targetSdkVersion` in
`app/android/app/build.gradle.kts`) and sets no system UI mode, so its
screens reach the bottom edge, and Flutter reports the bar's height as
the view's bottom padding (about 48 dp with 3-button navigation, less
with gestures). The shell's navigation bar pads for it. A page's scroll
view with padding of its own doesn't (for example
`SingleChildScrollView(padding: EdgeInsets.all(16))` in the property
form, about line 408, and in the entry form, about line 1008), and a
modal sheet's `useSafeArea: true` keeps only its top clear (the feature
sheet's list pads 24 dp at the bottom). So the last controls end under
the bar. The developer records the target SDK in the handoff.

**Acceptance criteria**

1. Given every page the user can open (each route of the router and each
   page pushed with `Navigator`) and every modal bottom sheet, pumped at
   360 x 640 dp with a 48 dp bottom system inset (the view's padding and
   view padding), 1.0x text and the light theme, with data that fills it
   (for example Edit property with two owner cards and two accounts, or
   an entry with photos and files), when each scroll view on it is
   scrolled to its end, then every control that takes a tap or text and
   shows on screen lies wholly above the inset (its bottom at most
   592 dp), and a tap at the center of the last one reaches it. The same
   holds at 320 x 640 dp with 2.0x text, and in the dark theme. One
   existing dialog (for example "Remove B.pdf?") is checked the same way.
   [widget]
2. Given a 24 dp inset (gesture navigation), then AC1's checks pass. With
   no inset, nothing moves: the existing layout tests pass unchanged.
   [widget]
3. Given the shell's four tabs with the 48 dp inset, then the navigation
   bar's items lie above the inset with no extra blank band of the bar's
   height, and Home's quick add is wholly above the navigation bar
   (NFR-5). The Map tab's buttons and the drawing bar stay above the
   shell's bar, as today. [widget]
4. Given a form with the keyboard up (a 300 dp bottom view inset, which
   covers the navigation bar) and the 48 dp bar, then no extra gap of the
   bar's height shows above the keyboard: the padding follows what the
   keyboard leaves (`MediaQuery.paddingOf`), not the bar's full height
   (`MediaQuery.viewPaddingOf`). D04-5 criterion 1 holds with the bar
   (Street address, the heading and the first suggestion between the app
   bar and the keyboard's top), and the tests of D04-5, D04-7, D04-8 and
   S04-27 AC4 pass unchanged. [widget]
5. Given `lib/`, then a scan test (with `analyzer`, as the write-path
   scan is) finds every `GoRoute` builder, every page pushed with
   `Navigator` (`MaterialPageRoute` or `push`), and every
   `showModalBottomSheet` and `showDialog` call. It fails when one isn't
   on AC1's list, or when a sheet or dialog passes `useSafeArea: false`.
   Taking a surface off the list makes it fail. So a new page, sheet or
   dialog can't arrive without the check. [unit]
6. Given the owner's phone with 3-button navigation (Settings, System,
   Navigation mode) and a build with this story, when the owner opens each
   of these and scrolls to the end: Add property; Edit property with an
   owner; the entry form (Log work); a chore; a map feature's form; a map
   feature's sheet pulled up; Filters; Add photos; Switch property;
   Reminders; Backup; About; and the practice editor in Edit plan, then
   the last control on each is wholly above the three buttons and responds
   to a tap. Record the phone, its Android version and the navigation
   mode, and repeat one form with gesture navigation. [manual, Needs
   device]

**Notes for the developer**

- **Files:** many, each a small change. Likely one shared helper in
  `app/lib/core/widgets/` that adds `MediaQuery.paddingOf(context).bottom`
  to a scroll view's padding (a `ListView` with no padding adds it
  itself; one with padding of its own doesn't), used by the pages the
  guard finds: `property_form_screen.dart`, `entry_form_screen.dart`,
  `chore_editor.dart`, `feature_form_screen.dart`,
  `practice_editor_screen.dart`, Backup, Reminders, About and the others.
  Sheets: their content keeps clear of the bar (`SafeArea(top: false)` or
  the helper), for example `feature_sheet.dart`'s list,
  `filters_sheet.dart` and the others the guard finds. `showDialog`
  keeps dialogs clear by default.
- **Not `map_screen.dart`:** the Map tab sits in the shell, above its
  navigation bar, and its dialogs keep clear by default. If the guard
  finds a control from `map_screen.dart` under the bar, record it in the
  handoff and leave it for Developer 1's column (the next story there
  that touches the file); don't change the file in this story.
- Don't wrap the whole router in a `SafeArea`: it leaves a band under
  every screen, changes every layout test and doubles nothing only by
  accident.
- **The guard's list:** one table in the test, each row a surface's name,
  how to open it and its data, reusing `TestApp` and the existing
  helpers. Test names start "S04-43". Set `tester.view.padding` and
  `tester.view.viewPadding` (physical pixels), and reset them.
- It is the biggest of the new stories. Build it in two commits in one
  batch: pages, then sheets and the scan.
- No text, schema or package change.

**Handoff (developer, 2026-12-04)**

Pages and sheets that reach the bottom of the screen now pad their last
controls above Android's navigation bar, through one helper, and a guard
opens every page and sheet with the bar (and one dialog) to check it. A
scan of `lib/` keeps the guard's list whole. Built on `d881d52`. No text,
schema, stored name, route or package change; nothing in `core/map/`,
`core/domain/map/` or `features/map/map_screen.dart` changed.

*Target SDK (as the story asks):* `targetSdk = flutter.targetSdkVersion`,
which is 36 (Android 16) on this Flutter (3.50.1, `FlutterExtension.kt`);
`compileSdk = maxOf(flutter.compileSdkVersion, 37)`, `minSdk = 24`. The
app sets no system UI mode and has no edge-to-edge opt-out, so from
Android 15 it is drawn edge to edge, as the analyst read.

*The approach: one helper.* `app/lib/core/widgets/system_bar.dart` has
`padAboveSystemBar(context, padding)`: the scroll view's own padding with
`MediaQuery.paddingOf(context).bottom` added below it. Chosen over
`SafeArea` wrappers because the content still scrolls behind the
translucent bar (edge to edge) and only its end stops above it; it adds
nothing with no inset (AC2), nothing inside the shell (whose `Scaffold`
with a `NavigationBar` already removes the bottom padding from its body,
AC3), and, being the padding and not the view padding, nothing while the
keyboard covers the bar (AC4). A `ListView` with no padding of its own
already does the same, so those were left alone.

*Files (lib), each a one-line padding change and the import:*

- Pages: `features/properties/property_form_screen.dart`,
  `property_details_screen.dart`; `features/log/entry_form_screen.dart`
  (Log work and Edit entry), `entry_screen.dart`, `pick_practice_screen.dart`,
  `map_location_picker.dart`; `features/map/feature_form_screen.dart`,
  `map_icons_screen.dart` (both lists); `features/schedule/chore_editor.dart`,
  `chores_screen.dart`, `agenda_screen.dart`;
  `features/import/practice_editor_screen.dart`; `features/plan/plan_screen.dart`;
  `features/settings/backup_screen.dart` (both lists), `about_screen.dart`,
  `reminders_screen.dart`, `address_lookup_check_screen.dart`,
  `restore_recovery_screen.dart`.
- Sheets: `core/widgets/plan_files.dart` (the "Plan files" sheet's list).
  The other sheets opened from pages outside the shell already wrap their
  content in `SafeArea` (Add photos, Learn more, Switch property, Places
  on the map, Add document, Add to the map, the boundary's Save sheet).
- New: `core/widgets/system_bar.dart`.

*Tests (all names start "S04-43")*

- `app/test/support/system_bar_surfaces.dart`: the guard's list
  (`barSurfaces`), one row per surface: its name, the scan key, how to
  open it (`open`) and what shows once open (`shows`, so a row that stops
  opening its surface fails rather than checking another), over one
  seeded world (`GuardWorld`: "Rocking R Ranch" with two owner cards, two
  accounts and an address; a saved plan of four practices with A.pdf and
  B.pdf; an entry with three photos, two receipts and two places on the
  map; two features with photos; a chore; and "Hilltop Ranch"). 55 rows
  are opened: the 34 routes (Edit plan as its five steps), the county
  picker, "Location on map", Licenses, the restore's recovery screen, the
  11 sheets (the feature sheet pulled up), and two dialogs ("Remove
  B.pdf?", AC1's example, and Caption). The other 20 dialogs carry
  `clearBy: showDialogSafeArea` (showDialog keeps them clear; the scan
  refuses `useSafeArea: false`).
- `app/test/support/system_bar_checks.dart`: `GuardView` (360 x 640 at
  1.0x light, 320 x 640 at 2.0x, dark, and 24 dp; the inset set as the
  view's padding and view padding in physical pixels, reset after; Roboto
  loaded, as the layout tests do) and `expectClearOfBar`: each vertical
  scroll view scrolled to its end, every control (buttons, icon buttons,
  text fields, checkboxes, switches, ink wells with a tap) on the top
  surface that shows (clipped by its scroll views) ends at or above
  640 - inset, and a hit test at the center of the last one reaches it.
- `app/test/system_bar_guard_test.dart` (220, AC1, AC2): every opened row
  at the four views. Without the helper (it made to add nothing), 41 of
  them fail: Add property, Edit property, Property details, Edit entry,
  Log work's form and its practice list, the practice editor, both chore
  forms, Map icons and its picker, Backup, About, Plan files and the
  restore's screen.
- `app/test/system_bar_shell_keyboard_test.dart` (22): AC3 for each tab
  at 360 and at 320 with 2.0x (the bar ends at the bottom, is 80 dp plus
  the inset once, its items end at the inset; every other control ends
  above the bar), Home's "Log work" above the bar and reached by a tap,
  and the Map tab's drawing bar above the shell's bar; AC2 (Add property,
  Backup, About and Reminders keep their own padding with no inset and
  add 48 dp with the bar); AC4 (Add property, Edit property, Log work and
  Edit entry scrolled to the end with a 300 dp keyboard over the 48 dp
  bar end where they end with no bar, less than the bar's height above
  the keyboard; these fail if the helper reads `viewPaddingOf`) and D04-5
  criterion 1 with the bar under a 280 dp keyboard, both starts.
- `app/test/core/widgets/system_bar_test.dart` (4, AC2 to AC4): the
  helper with no inset, 48 and 24 dp, the keyboard over the bar, and
  inside a Scaffold with a navigation bar.
- `app/test/core/system_bar_scan_test.dart` and
  `app/test/support/surface_scan.dart` (9, AC5, with the `analyzer`'s
  parser): finds every `GoRoute` with a builder (keyed by its nested
  paths), every page pushed with Navigator (`MaterialPageRoute` and the
  other page routes, a `Navigator…push` of a route built elsewhere,
  `showLicensePage`, and an app's `home:`, which is how the restore's
  recovery screen shows), and every `showModalBottomSheet` and
  `showDialog` (keyed by file and declaration, numbered within one). It
  fails on a surface not on the list, on a sheet or dialog passing
  `useSafeArea` other than a literal `true`, and on a list row the scan no
  longer finds. A test takes each key off the list in turn and expects
  the failure; another checks the scan on a sample source; two check
  that only dialogs go unopened and every page and sheet is opened.

*How a later story adds its surface (S04-15, S04-16, S04-19, S04-33,
S04-44):* run `test/core/system_bar_scan_test.dart`; its failure prints
the new key, for example `sheet features/map/marker_sheet.dart
showMarkerSheet (features/map/marker_sheet.dart:40) is not on the guard's
list`. Add one row to `barSurfaces`:
`BarSurface('Its name', '<key>', shows: find.byType(TheSheet), open: (tester, w) async { ... })`
(helpers: `push`, `tab`, `pushThenTap`, `editPlanStep`, `reveal`), or,
for a dialog, `BarSurface('<key>', '<key>', clearBy: showDialogSafeArea)`.
S04-44's checked card isn't a new surface: it adds a row for Edit
property whose opener checks the box (or gives the world's first owner
the property's address).

*Readings and things for QA*

- **Sheets on the Map tab need nothing.** The analyst's notes named
  `feature_sheet.dart` and `filters_sheet.dart`. A sheet opened from a
  tab opens in that tab's navigator, inside the shell's body, above its
  navigation bar, so the Map tab's sheets (feature, filters, add, the
  boundary's two) already end above the system bar; the guard opens each
  and they pass. They are unchanged.
- **`map_screen.dart`:** nothing on the Map tab ends under the bar; its two
  dialogs are on the list as showDialog's. Nothing to leave for
  Developer 1.
- **Pages padded that the guard's data doesn't fail without the
  helper:** the Entry screen, "Location on map", the Plan screen,
  Reminders, Repeating chores, the Agenda, the feature form and the
  lookup check end their lists with text, not a control, so their last
  control isn't under the bar with this data; their list still reaches
  the bottom edge, so they get the same one-line padding, which a longer
  list would need.
- **Dialogs:** AC1 opens one ("Remove B.pdf?"); Caption is opened too
  (a text field). Flutter's date and time pickers aren't in AC5's list
  and keep showDialog's `SafeArea`; `showGeneralDialog` and `showMenu`
  aren't used.
- **Sheets' `useSafeArea`:** a sheet that doesn't pass it gets Flutter's
  default (false, which only drops the top inset). AC5 refuses passing
  `false`, as written; whether a sheet keeps its bottom clear is the
  guard's check.
- **Fonts:** with the test font's square glyphs, 320 dp at 2.0x showed
  rows overflowing on Home (3-of-7), the Plan screen, the wizard's bar and
  the Agenda. With Roboto, which the guard loads, nothing overflows; they
  were the test font's widths, not defects.
- **What counts as a control:** buttons and icon buttons (enabled or
  not), FABs, text fields, checkboxes, switches, sliders and ink wells
  with a tap, on the top route of each navigator; a control inside
  another counts once (the outer). Pages under a sheet or dialog aren't
  checked while it is open.
- **Commits:** the story asks for two in one batch. A split that keeps
  each green: (1) `core/widgets/system_bar.dart`, the page changes and
  `test/core/widgets/system_bar_test.dart`; (2) `plan_files.dart` and the
  guard, scan, list and shell/keyboard tests.
- **Overlap with the next stories:** `entry_form_screen.dart`,
  `property_form_screen.dart`, `chore_editor.dart`,
  `practice_editor_screen.dart` and `feature_form_screen.dart` each
  change in one line (their scroll view's padding), which S04-19, S04-22,
  S04-33 and S04-44 merge over easily.
- **AC6 [manual, Needs device]: not done.** It needs the owner's phone
  with 3-button navigation (and one form with gesture navigation).

*Results* (on `d881d52` plus this change): `build_runner` leaves the
tree clean; `flutter analyze` no issues; `flutter test` 6,992 passed, 12
skipped, none failed (45 min 39 s), the 255 new tests among them and the
D04-5, D04-7, D04-8 and S04-27 AC4 tests unchanged. Changed files
formatted with `dart format`.

**QA (round 14, 2026-12-04, on `98236af`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 14: S04-43"); criteria
1 to 5 pass, AC6 is Needs device (the owner's phone; numbered steps in
the report), no defect. The guard's 220 tests, the shell and keyboard
tests and the scan pass. QA confirmed that the Map tab's sheets open in
the Map branch's navigator and end at the shell's bar's top (Filters with
`isScrollControlled`, the feature sheet pulled up, at two views), that
Switch property, opened from the root navigator over the shell, keeps
its controls above the bar, that the helper's `paddingOf` leaves no gap
above the keyboard over a 48 or a 24 dp bar, and that the 8 pages padded
without a failing case are harmless (all outside the shell; no text ends
under the bar). A tap reaches every control on every opened row, not
only the last; dropdown menus, a snack bar's action and the not-found
page stay above the bar. The scan fails, as it should, on a probe route
and a probe sheet (on a copy of `lib/`). QA fixed the guard's row "Edit
plan: a new practice", which opened a "no longer open" screen instead of
the form (observation 50), and added 75 tests in
`app/test/qa_s04_43_system_bar_test.dart`. Observations 51 (what the scan
doesn't find), 52 (dropdown menus keep 48 dp from the edge, Flutter's
behavior) and 53 (how strong the guard's checks are) are minor or
trivial, for the developer.

### S04-44 An owner's mailing address can be the property's address

Status: Done
Traces: PLN-1 (owners' mailing addresses), O16, S03-29 AC2 and AC8, S04-3 (suggestions; `keepPoints`), S04-27 AC1, S04-40, D22 (the address's point stays with the physical address), D31 (the snapshot), NFR-5, NFR-15; the owner's request of 2026-12-04; Q187

Added on 2026-12-04 from the owner's request: a box on the owner's card
saying the owner lives at the property, so the address isn't typed
twice.

As a landowner who lives on my ranch, I want to mark on my owner card
that my mailing address is the property's address, so that I don't type
the same address twice.

**The design:** the box copies the property's physical address into the
card on the form. Nothing new is stored (v0.4.0 has no schema change): on
opening, the box is worked out from the two saved addresses. A stored
"same as the property" link that follows later changes made outside the
property form would need a schema change; it is a later option (out of
scope table).

**Acceptance criteria**

1. Given the property form's owner card, then under Name there is a
   checkbox "Mailing address is the property's address" (wording for the
   owner, Q187), on a row at least 48 dp tall. While the physical address
   on the same form is empty (street, city and ZIP blank once cleaned, so
   the prefilled "TX" alone is empty), the box is disabled, with "Type the
   property's address above first." under it, and a screen reader hears
   it as disabled with that reason. [widget]
2. Given a physical address on the form, when the user checks the box,
   then the card's Street, City, State and ZIP show the physical address
   as cleaned (`cleanAddress`), read only, and follow it as it is edited,
   including when a picked suggestion fills it. The card's own lookup
   asks nothing while the box is checked. [widget, with
   `FakeAddressLookup`]
3. Given the box checked, when the user saves, then the owner's mailing
   street, city, State and ZIP are the physical address's saved values.
   No point goes with the owner: the address's point stays with the
   physical address only (D22; `keepPoints`, map-and-address design
   4.2). Property details shows the owner with that address. [widget]
4. Given the form opening for a property whose owner's saved mailing
   address equals its saved physical address, each of the four parts
   compared trimmed, with inner spaces collapsed and ignoring case (as
   `suggestionsFrom` compares addresses), then that owner's box shows
   checked. A different address, a part blank on one side only, or an
   empty physical address shows it unchecked. [unit, widget]
5. Given the box checked, when the user unchecks it, then the copied
   values stay in the card's fields, now editable, and no longer follow
   the physical address. Edits to them are the owner's own (S04-3 and
   S04-27 apply as on any card). [widget]
6. Given the box checked, when the physical address is then cleared, then
   the card follows (its fields empty), the box stays checked and can be
   unchecked, and Save stores no mailing address for that owner. [widget]
7. Given a card's rules, then they read the copied values as values typed
   on the card: with Name blank, a checked box over a physical address
   shows "Enter the owner's name" and blocks Save (S04-27 AC1). A lone
   State is never copied, since a physical address with only a State is
   empty (AC1); S04-40 applies only to a State typed on the card. More
   than one card may be checked (co-owners who live there). [widget]
8. Given "Discard changes?" (S04-22), then the box is part of the
   property form's snapshot: checking or unchecking it is a change, and
   returning it to how it was at opening, with the fields as they were,
   is none. A form opened with a box checked and closed with nothing
   changed shows no dialog. [widget]
9. Given the box at 320 dp with 2.0x text in both themes, checked and
   disabled, then nothing overflows and the form passes
   `androidTapTargetGuideline` and `textContrastGuideline`. S04-43's
   guard covers the property form with a checked card. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/properties/owner_cards.dart` (the box and
  the read-only fields; `OwnerDraft` holds whether it is checked, for the
  form's run only), `app/lib/features/properties/property_form_screen.dart`
  (gives `OwnerCards` the physical address's fields, or a listenable of
  its cleaned value), `app/lib/features/properties/property_texts.dart`
  (the two texts), `app/lib/core/domain/property_details_input.dart` (the
  comparison in AC4, a pure function such as `sameAddress`), and tests.
- **Following:** while checked, set the card's controllers from the
  physical address on each change, as a pick fills fields: not a user
  edit, so no pause and no lookup (S04-3's notes).
- **Which story checks the snapshot:** this one (AC8). S04-22 is built
  first and covers the inputs that exist then; this story adds its own
  input to the snapshot S04-22 built.
- **Case:** a form opened checked for an owner whose address differs from
  the property's only in case saves the property's text for the owner on
  Save (a case change at most).
- It runs after S04-40 in one batch (both change `owner_cards.dart`).
- No schema, stored name or package change. Two new texts.

**Handoff (developer, 2026-12-05)**

Built on `593bc7d` after S04-40, in the same batch. AC1 to AC9 have
tests; none is `[manual]`. Nothing new is stored: no schema, stored name,
route or package change. Two new texts, in `property_texts.dart`. The
wording is Q187's recommended text, as the assumption meanwhile.

*What changed*

- `app/lib/core/domain/property_details_input.dart`: `sameAddress(a, b)`
  (AC4): the four parts compared trimmed, inner spaces collapsed and
  ignoring case; a part blank on one side only differs; an address with
  every part blank is never the same as another, so an empty physical
  address never opens a box checked.
- `app/lib/features/properties/property_texts.dart`:
  `mailingIsPropertyAddressLabel` ("Mailing address is the property's
  address") and `typePropertyAddressFirstHint` ("Type the property's
  address above first.").
- `app/lib/features/properties/owner_cards.dart`:
  - `OwnerDraft.atProperty`, a `ValueNotifier<bool>` for the form's run
    only. `OwnerDraft.of(owner, property:)` opens it checked when
    `sameAddress(mailing, property)`, and then fills the card with the
    property's text (the notes' "Case").
  - `setAtProperty(value, property)`: checking copies the physical
    address and holds the card's suggester; unchecking releases it and
    leaves the copied values in the fields (AC5).
  - `follow(property)`: sets the four controllers from the physical
    address as cleaned, as a pick fills fields (not a user edit: no pause
    and no lookup). A part the address lacks is emptied (AC6).
  - `inputs()` lists the box after the name (AC8). With the box on, the
    four address entries are the followed texts, which are what Save
    writes.
  - The card: the box under Name (`_AtPropertyBox`, a
    `CheckboxListTile` keyed `owner-at-property`, `minTileHeight: 48`,
    the box leading). It is disabled while the physical address is empty
    and the box isn't checked, with the hint as its subtitle, so a screen
    reader hears the label, the hint and "disabled" together. While
    checked, Street, City, State and ZIP are `readOnly`.
  - `OwnerCards` takes `propertyAddress`, a `ValueListenable<Address>`.
- `app/lib/features/properties/property_form_screen.dart`: `_physical`, a
  `ValueNotifier<Address>` of the physical address as cleaned, updated
  from its four controllers (so typing and a pick both count). When its
  value changes, each checked card follows it and its Name is checked
  again (AC7). The owner cards open against `_physical`'s first value
  (the saved address, cleaned). `_typing` also listens to each card's box.
- `app/lib/features/properties/address_suggestions.dart`:
  `AddressSuggester.held`. While it is set, `userEdited`, `userReturned`
  and `_askIfDue` do nothing. Setting it cancels a running pause, hides
  the list and bumps the round, so an answer already on its way isn't
  shown. Clearing it asks nothing by itself.

*Tests* (all named `S04-44 ACn: …`)

- `app/test/core/domain/owner_address_test.dart`: AC4's 4 unit tests
  (the same address with case and spaces; four different ones, each way
  round; a part blank on one side; empty addresses never the same).
- New `app/test/features/properties/owner_at_property_test.dart` (27
  widget tests):
  - AC1 (2): the box's place under Name and above the street, its row's
    height, disabled with the hint, the semantics (label and hint,
    enabled state false, unchecked), a tap that changes nothing; the box
    enabled by a street, city or ZIP and disabled again when it's
    cleared, with "tx", "OK" or an empty State alone.
  - AC2 (4): copying as cleaned, read only, following each edit; a
    picked suggestion followed, with only the physical query asked (the
    Texas box), nothing asked from the card's read-only fields, and the
    point kept with the property; checking during the card's own pause
    asks nothing; after an "unavailable" answer for the same address,
    returning to the checked card's fields asks nothing. That last test
    fails with `held` taken out of the suggester.
  - AC3 (1): the owner's saved address equals the property's saved
    address, the property's point is unchanged, and Property details
    shows the owner's address.
  - AC4 (5): opened checked over a saved address that differs only in
    case and spaces (Save writes the property's text); opened unchecked
    for a different address, a ZIP blank on the owner only, and an empty
    physical address (with and without the owner's address).
  - AC5 (1), AC6 (2), AC7 (4): see the criteria. AC7 also covers a blank
    card checked and then left with an empty physical address: no error,
    and the card is dropped.
  - AC8 (4): opened checked and closed unchanged, by both backs, shows no
    dialog; unchecking a box opened checked is a change though the texts
    don't change, and checking it again is none; checking is a change,
    unchecking with the copied texts left is still one, typing the old
    street back is none, and "Discard" leaves every table as it was.
    Both AC8 change tests fail with the box taken out of `inputs()`.
  - AC9 (4): the box checked and disabled, at 320 x 640 dp with 2.0x
    text (Roboto), in light and dark: no exception, the row within the
    width and at least 48 dp, `androidTapTargetGuideline` and
    `textContrastGuideline` pass, and the form scrolls to "Add owner"
    with nothing overflowing.
- `app/test/support/system_bar_surfaces.dart` (S04-43's guard): a new row,
  "Edit property with an owner card's box checked", which opens Edit
  property and checks Jane Doe's box (`pushThenTap`). Its `shows` is a
  checked `CheckboxListTile`, which only the full form has. It adds 4
  guard tests and 1 QA test. The form's last control is still "Add
  owner", so the other rows' `shows` are unchanged.
- No existing test changed for this story.

*Checks:* as in S04-40's handoff (one run for the batch).

*Readings*

1. **The hint** shows whenever the physical address is empty. That
   includes a checked box over an emptied address (AC6), where the box
   stays enabled so it can be unchecked. "Disabled" means unchecked and
   empty.
2. **Read only** is `readOnly`, not `enabled: false`. The copied text
   keeps its full contrast and can still be selected and copied, and the
   fields' checks still run.
3. **A checked card's Name** is checked again on each change to the
   physical address, as the card's own address fields already do when
   edited. So a blank Name shows "Enter the owner's name" as soon as the
   box is checked (AC7), and the error goes if the address is emptied.
4. **A checked card over an empty physical address** with no name and no
   phone is a blank card: Save drops it and the snapshot ignores it, like
   any blank card (S04-22's handoff asked for this decision). With a name
   it saves with no mailing address (AC6).
5. **Opening checked and the snapshot.** The card opens with the
   property's text, and the snapshot is taken with it. So a form opened
   for an owner whose saved text differs only in case closes with no
   dialog, though Save would have rewritten that case. Nothing the user
   typed is lost, and it is the notes' "a case change at most".
6. **Unchecking** asks no lookup by itself. The next edit in the card's
   fields asks as on any card (AC5's test).

*For QA*

- One `ValueKey('owner-at-property')` on each card's box (siblings in
  different cards); tests use `.at(i)`.
- `_physical` changes only when the cleaned address changes, so a
  selection change or a space typed at the end of the street doesn't
  rewrite the cards.
- No `[manual]` criterion. On a phone, worth a look at QA's discretion:
  TalkBack on the disabled box should read the label, then the hint, then
  "disabled".

**QA (round 23, 2026-12-05, on `c287e52`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 23: S04-40 and
S04-44"); all nine criteria pass, no defect. The box is disabled only when
unchecked over a physical address that is empty once cleaned; one
semantics node carries the label, the hint, the checked state and the
enabled state. `AddressSuggester.held` drops an answer already on its way
even when following leaves the card's query unchanged, hides a list
showing, and releasing it asks nothing (a minute of frames); the next
edit asks. No point goes with the owner (no column; `keepPoints: false`).
"Discard changes?": a tapped reminder over a form whose only change is
the box asks first, and "Discard" leaves no lookup running. Checked cards
can be moved and removed; the Name check, a repeated name and an invalid
physical State ("ZZ", shown on both State fields) block Save. QA agrees
with readings 1 to 6; reading 4 can be reached with no change at all on
Add property, and nothing Save would keep is lost; under reading 5 any
Save of that form rewrites the owner's case. S04-43's new row opens the
right state, but its `shows` also matches the plan wizard's activities
step (observation 91); at 360 x 640 with 1.3x text and 3-button
navigation, the form's controls stay above the bar with the box checked
and disabled, the last one "Add owner". Observations: 89 (minor, the
hint is drawn in the disabled color, 2.7:1 light and 3.6:1 dark), 88
(trivial, the lookup notice under a checked card), 90 (the read-only
fields' look, for a phone), 91 (trivial). Phone steps: TalkBack on the
disabled and checked box. QA added 14 widget tests in
`app/test/features/properties/owner_at_property_round23_qa_test.dart` and
4 unit tests in `app/test/core/data/owner_address_round23_qa_test.dart`.

### S04-45 County lines and names

Status: Done (QA round 28 of v0.4.0)
Traces: MAP-14, O37, O43 (D32 to D34 accepted), O44 (the "All properties" map only), O45, O51 (`maxZoom` 10), D21, D29, D32, D33, D34, D39 (accepted, O52), NFR-2, NFR-5; overview design 10.4, 10.6, 10.7 and 10.8, findings C5 and C6

Added on 2026-12-05 from the owner's answers O37, O43 and O44 and
overview design 10.13. It builds on S04-17's asset, parser and line
style. One switch, off until the user turns it on, adds the county lines
and the counties' names to the "All properties" map, and the phone keeps
the choice. Names are placed by a pure rule, so they never overlap each
other or a property's marker.

As a landowner with places in several counties, I want to turn on county
lines and names on the map of all my properties, so that I can see which
county each one is in.

**Acceptance criteria**

1. Given the overview with S04-17's asset read, then it has a fourth map
   button, "Map layers" (a 48 dp target, with that tooltip), under "Show
   all properties". When it is tapped, then a sheet titled "Map layers"
   opens with the switch "County lines and names" and, under it,
   "Approximate. They show when the map is zoomed out." On a fresh
   install the switch is off. Given a property's own map, then it has no
   such button (O44). The sheet passes `androidTapTargetGuideline` and
   `textContrastGuideline` in both themes, nothing overflows at 320 dp
   with 2.0x text, and S04-43's guard list has a row for the sheet whose
   `shows` names its switch. [widget]
2. Given the switch, when it is turned on or off, then the choice is kept
   in `local_settings` under `map.countyLines` ("true" or "false"; no row
   reads as off) and read again after a restart. It is in no synced
   table, and it isn't in `SettingKeys.clearedByRestore`: a restored
   backup keeps it (D34). [unit, widget]
3. Given the switch on, when the grouping zoom is at most `maxZoom`, then
   the lines with two counties are drawn too, as a second reference line
   `counties`, 1 dp, in its own opaque color (a named constant, for
   example `0xFFBDBDBD`), listed before `texas` so the state's edge is
   drawn over their ends, and taking no taps. Deeper than `maxZoom`,
   neither line shows (S04-17 AC5). Given the switch off, then only
   `texas` shows. Turning the switch changes the lines at once, with no
   camera move, with and without signal, and no request is made for
   them. [widget]
4. Given the names' rule, a pure function in `core/domain/map/` (for
   example `county_names.dart`, importing nothing from `core/map/`), with
   the counties' labels, the zoom the markers were grouped at, the text
   scale and the markers' boxes, then:
   - past `maxZoom` it returns no name;
   - a name is returned only when its box (`characters × 6.4 + 8` dp by
     14 dp at 11 sp, times the text scale; named constants) fits its
     county's circle: half the box's diagonal is no more than
     `labelRadiusM` in dp at the label's latitude and that zoom;
   - with no markers, at text scale 1, zooms 6, 7, 8 and 10 give 1, 61,
     238 and 254 names with the constants as designed. The test pins
     what the final constants give, and the handoff records any
     difference from these counts;
   - at text scales 1.3 and 2 it never gives more names than at 1, and
     gives fewer at zooms 7 and 8.
   [unit]
5. Given the shipped file, at every half zoom level from 5 to `maxZoom`
   and at text scales 1, 1.3 and 2, with no markers, then no two returned
   names' boxes overlap. [unit]
6. Given a marker's box (96 by 56 dp as drawn, with S04-13 AC8's offset,
   `overviewMarkerBoxOffset`) over a label point, then the name moves to
   the first place clear of every marker, trying steps of 12 dp up, down,
   left and right of the label point in that fixed order, as far as its
   box stays inside the circle; with no clear place it isn't returned.
   Given a seeded random set of markers across Texas at several zooms,
   then no returned name's box overlaps a marker's box, and the same
   input always gives the same output. [unit]
7. Given each of the 254 names, at text scales 1 and 1.3, then Flutter's
   measured width in the names' drawn style is no more than the rule's
   width. [widget]
8. Given `MapScene`, then it gains `referenceLabels` (a text and a point
   each; empty by default; part of `==`; carried by every method that
   copies a scene, as `reference` is). Given the surface, then it draws
   each name centered on its point in the names' style (11 sp, white
   with a dark outline, no pill; named constants), never cut short, in
   one layer above the reference lines and under every other layer,
   taking no taps and outside the screen reader's tree. On the real
   surface with blank tiles, a name's center is on its point at zoom 8
   (within 1 dp). The fake surface records the names it is given.
   [widget]
9. Given the overview with the switch on, then the names are worked out
   again only when the markers regroup (the grouping zoom changes), the
   set of markers changes or the switch changes: panning, and zooming
   within one half level, don't call the rule (a test counts the calls
   through a seam). [widget]
10. Given S04-17's asset can't be read, when the overview opens, then it
    shows without lines or names, and the "Map layers" button isn't
    shown. [widget]
11. Given a property's own map, then its scene has no reference lines and
    no names, whatever the switch says, and the existing scene and
    surface tests pass as they are. [unit, widget]
12. Given the owner's phone with a release or profile build and the
    switch on, then: the state view pans and pinches smoothly (the
    slowest frame from the performance overlay is recorded, and whether a
    pinch that crosses a whole zoom level stutters); the names read on
    imagery and, in airplane mode, on the gray background, in both
    themes; a name beside a marker doesn't touch it; and the lines and
    names are gone once the screen is less than about 20 miles across.
    [manual, Needs device]

**Notes for the developer**

- **Files** (overview design 10.13): new
  `app/lib/core/domain/map/county_names.dart` (the rule) and a sheet in
  `app/lib/features/map/` (for example `map_layers_sheet.dart`);
  `app/lib/core/map/map_scene.dart` (`referenceLabels`), the real surface
  (`core/map/surface/flutter_map_surface.dart`) and the fake
  (`app/test/support/fake_map_surface.dart`),
  `app/lib/features/map/overview_map.dart`,
  `app/lib/features/map/map_buttons.dart`,
  `app/lib/core/data/repositories/local_settings_repository.dart` (the
  key in `SettingKeys`), and S04-43's guard list
  (`app/test/support/system_bar_surfaces.dart`) for the sheet.
- **The setting** lives in `core/` (for example beside the map filters'
  store, `core/data/map_filter_store.dart`), since a feature imports no
  other feature (D10). It is the app's first map setting that isn't one
  property's (finding C6). It is stored where the overview's mode is not
  (D28): the mode is where the user is, this is how the overview looks
  once there.
- **The rule's input** is plain values from S04-17's parser: each
  county's name, label point and `labelRadiusM`, and `maxZoom`. Markers'
  boxes are S04-12's, in world dp at the grouping zoom
  (`overviewWorldPosition`), moved by `overviewMarkerBoxOffset` as drawn.
  The radius in dp uses Web Mercator's meters in a dp at the label's
  latitude and that zoom, which is how the file's radius was measured
  (overview design 10.5; 10.7, step 3).
- **When it runs:** on a regroup, a change in the markers and a change of
  the switch; never per frame. The real zoom is never below the one the
  rule used, so a circle on the screen is never smaller than the rule
  assumed.
- **Text size:** the names follow the phone's text size, with no cap; a
  name that doesn't fit at that size isn't shown. AC7 holds the estimate
  against Flutter's own measure.
- **The lines are S04-17's objects,** made once. With the switch on, the
  scene's reference list is `counties` then `texas`; off, `texas`. Both
  are the same objects in every scene, so S04-17 AC7's layer is kept on a
  regroup, and the line layer is replaced only when the switch turns or
  the grouping zoom crosses `maxZoom`.
- **The screen reader:** names are left out (254 would bury the markers,
  which are what the overview is for). The county a property is in is on
  its marker's sheet (S04-15), from the property's record.
- **The terms (D39):** nothing reads a county from these lines; the app
  only draws them.
- **Phone check (AC12):** write the steps in the handoff, as S04-33's
  were.
- No schema, stored name or package change. One `local_settings` key and
  three texts ("Texts and labels").

**Handoff (developer, 2026-12-05)**

On `1fd7ba8` (S04-46 and S04-17 at `Ready for QA`, QA round 26 on them).
No schema, stored name, route or package change; `pubspec.yaml` is
unchanged. One `local_settings` key (`map.countyLines`) and the three
texts of "Texts and labels". None of S04-48's, S04-49's or S04-35's files
is touched. AC12 is not done: it needs the owner's phone (steps below).

*What changed, by criterion*

- AC1: new `app/lib/features/map/map_layers_sheet.dart`: `MapLayersTexts`
  ("Map layers", "County lines and names", "Approximate. They show when
  the map is zoomed out."), `showMapLayersSheet` (a modal sheet with
  `useSafeArea`, like "Not on the map") and `MapLayersSheet`: the title
  (a header) and one `SwitchListTile` (key `map-layers-county-lines`)
  with the line under it as its subtitle. It closes when the overview
  ends (`OverviewSheetClosing`). `app/lib/features/map/map_buttons.dart`:
  `MapButtons` gains `more` (buttons under `last`, default none), so the
  property map's buttons are unchanged. `overview_map.dart` passes a
  fourth `IconButton.filled` (`mapButtonStyle`, 48 dp, tooltip "Map
  layers", `Icons.layers`, key `overview-map-layers`) only while the
  lines' file has been read. S04-43's guard list
  (`app/test/support/system_bar_surfaces.dart`) has a row for the sheet,
  scan key `sheet features/map/map_layers_sheet.dart showMapLayersSheet`,
  whose `shows` is the sheet's `SwitchListTile` "County lines and names".
- AC2: `SettingKeys.mapCountyLines` (`'map.countyLines'`) in
  `local_settings_repository.dart`, not in `clearedByRestore`. New
  `app/lib/core/data/map_layers_store.dart` (`MapLayersStore`, beside the
  filters' store): `countyLines()`, `watchCountyLines()` (distinct) and
  `setCountyLines(bool)` ("true" or "false"); only "true" reads as on, so
  no row, a removed row or any other text is off.
  `mapLayersStoreProvider` (`core/data/providers.dart`) and
  `countyLinesProvider` (a `StreamProvider<bool>`, `watch_providers.dart`;
  the overview reads `.value ?? false`). A failed save shows the existing
  "The change couldn't be saved." over the sheet and the switch shows the
  stored value again, as the filters' sheet does (S04-34 AC6); no new
  text.
- AC3: `app/lib/core/map/reference_lines.dart`: `countiesLineId`
  (`counties`), `countyLineColor` (`0xFFBDBDBD`, opaque) and
  `countyLineWidth` (1.0). `OverviewReferenceLines.counties` is the 673
  two-county lines as one `SceneReferenceLine`, made once (lazily, the
  first time the option shows it); `at(groupingZoom, {countyLines})`
  gives one fixed list `[counties, texas]` with the option on and the
  existing `[texas]` off, and `const []` past `maxZoom` or before a zoom
  (new `shownAt`). So the surface's reference layer (S04-17 AC7) is
  replaced only when the switch turns or `maxZoom` is crossed. The lines
  take no taps (the existing `IgnorePointer` layer).
- AC4 to AC6: new `app/lib/core/domain/map/county_names.dart`, pure
  (imports `dart:math`, `characters` and `core/domain/map/` only):
  - constants `countyNameCharacterWidth` 6.4, `countyNameWidthPadding` 8,
    `countyNameBoxHeight` 14, `countyNameFontSize` 11, `countyNameStep`
    12;
  - `WorldBox` (world dp, `overlaps` strict: touching isn't overlapping);
    `overviewMarkerDrawnBox(point, zoom)` and `overviewMarkerBoxes` (96 by
    56 dp moved down by `overviewMarkerBoxOffset`); `countyNameBoxSize`;
    `metersPerDp(latitude, zoom)` (2π × 6,378,137 m over 256 × 2^zoom dp,
    times cos latitude); `overviewWorldPoint` (the inverse of
    `overviewWorldPosition`);
  - `placeCountyNames(counties, {zoom, maxZoom, textScale, markerBoxes})`
    and its `typedef CountyNamesRule`. It returns `CountyName`s (FIPS,
    name, point, box) in the file's order.
- AC7: new `app/lib/core/map/county_name_label.dart` (no map-package
  type): `CountyNameLabel`, the names' drawn style: 11 sp,
  `FontWeight.w500`, no letter or word spacing, line height 1.2, the
  app's font; a white fill (`countyNameColor`) over a 3 dp stroke of
  `countyNameOutlineColor` (`0xFF212121`), no pill.
- AC8: `app/lib/core/map/map_scene.dart`: `SceneReferenceLabel` (`text`,
  `point`; `==` and `hashCode` on both) and `MapScene.referenceLabels`
  (empty by default, unmodifiable), carried by `withMyLocation`,
  `withMovingPoint`, `hiding` and `withSketch`; `buildOverviewScene`
  takes `referenceLabels`. The real surface
  (`core/map/surface/flutter_map_surface.dart`): one `MarkerLayer` (key
  `reference-labels-layer`) straight after the reference layer and
  before every other layer, under `IgnorePointer` and `ExcludeSemantics`.
  Each name is a `Marker` at its point, the rule's box for the phone's
  text size, centered (flutter_map's default), with the label in an
  unbounded `OverflowBox`, so it is never cut short or wrapped. The layer
  is kept while the names are the same objects in the same order and the
  text size is the same. The fake surface
  (`app/test/support/fake_map_surface.dart`) records `labelsAtBuild` and
  gives `referenceLabels`.
- AC9: `overview_map.dart`: the markers are grouped when the data or the
  grouping zoom change (as before); the names come from `_countyNames`,
  which calls the rule through `countyNamesRuleProvider` (a seam in
  `reference_lines_provider.dart`, `placeCountyNames` by default) only
  when the lines' file, the grouping zoom, the text scale or the markers'
  drawn boxes (compared by value) differ from the last call, or the
  option has just been turned on. It isn't called with the option off,
  before the file is read or past `maxZoom`. The scene is built again
  when the markers, the selection, the lines or the names change.
- AC10: the button is in `more` only with the file read; with no file the
  scene has no lines and no names whatever the setting says (as before).
- AC11: nothing on a property's own map reads the setting:
  `buildMapScene` and `map_screen.dart` are unchanged.

*Tests* (all new tests named `S04-45 ACn: …`)

- New `app/test/core/domain/map/county_names_test.dart` (14, unit):
  AC4 (the constants; past `maxZoom` none, a `maxZoom` given is obeyed;
  the fit at half the diagonal ± 0.001 dp at zooms 6, 8 and 10 and at
  1.3x, the radius by latitude, `metersPerDp`; the counts below, pinned;
  1.3x and 2x never more at any half level and fewer at 7 and 8; names in
  file order, each box inside its circle; the rule's imports), AC5 (no
  overlap at 11 half levels × 3 scales, 2,000+ names checked), AC6 (the
  drawn marker box; the name on its point when clear; a marker on the
  point moves it up 24 dp; the order up, down, left, right with markers
  placed to block each in turn; the circle's reach ± 0.01 dp; no clear
  place, no name; seeds 1, 2, 3 and 45 with 60 properties grouped at six
  zooms and three scales: no name over a marker or a name, each inside
  its circle, the same output twice, never more names than with no
  markers, and some names moved rather than dropped).
- New `app/test/core/data/map_layers_store_test.dart` (7, unit): AC2
  (the key; no row off; "true" and "false" stored and read; only "true"
  is on; watching; read again after the database is closed and opened;
  `local_settings` is a local table and the key appears only in
  `SettingKeys`; not in `clearedByRestore`, and `DeviceIdentity.renew`
  keeps it).
- New `app/test/core/map/county_names_surface_test.dart` (13): AC8 unit
  (`SceneReferenceLabel` equality; default empty, unmodifiable,
  `buildOverviewScene`; every copying method carries them), AC11 unit
  (`buildMapScene` has neither), AC8 widget on the real surface (layer
  order: tiles, reference lines, names, then the marker and point layers;
  `IgnorePointer`; no semantics node for a name while a marker's label
  has one; a tap on a name is the map's tap; each name's center within
  1 dp of its point at zoom 8; the style; no pill; at 1.0x and 2.0x no
  paragraph exceeds its line or is narrower than its text; the layer kept
  for the same name objects and rebuilt for others; none with no names),
  the fake surface's record, and AC7 at 1.0x and 1.3x (all 254 names in
  `CountyNameLabel` under `MaterialApp`, Roboto loaded and checked as the
  font).
- New `app/test/features/map/county_lines_test.dart` (16, widget, fake
  surface unless named): AC1 (the button: 48 dp, tooltip, icon, under
  "Show all properties" in the same column; the sheet's texts; off on a
  fresh install, opening it stores nothing; no button on a property's
  map; the guidelines in the light and the dark theme, off and on; 320 dp
  at 2.0x in Roboto with no exception), AC2 (on, off, on stored as text;
  after a restart, the app pumped again on the same database, the lines,
  names and switch are on; "false" and "on" read as off), AC3 (online and
  offline: `counties` (673 runs, `0xFFBDBDBD`, 1 dp) then the same
  `texas`, at once behind the sheet with no camera move; the same objects
  after a regroup; none at 10.5; back at 10.4; off, `texas` alone; on the
  real surface offline: 673 + 123 polylines in the `IgnorePointer`
  reference layer, county lines first, and turning the switch moves no
  camera, asks for no tile and makes no network check), AC9 (a counting
  rule: 0 calls while the fit is past `maxZoom`; 1 at zoom 8; panning,
  8.2, 8.49, selecting a marker and renaming a property add none; 8.5,
  10 and moving Bar B add one each; 10.5 none; off none, on one; and a
  reading test: a text size change calls it once more), AC9 (the drawn
  names equal the rule's for the scene's markers), AC10 (a file that
  can't be read with the setting on: no lines, no names, no button, the
  markers and "Show all properties"), AC11 (the property's map with the
  setting on has no lines or names, before and after a visit to the
  overview).
- S04-43's guard: the new row adds 4 tests to
  `app/test/system_bar_guard_test.dart` (each view), and
  `app/test/core/system_bar_scan_test.dart` passes with it.
- Existing tests changed: none. Two support files gained what the story
  asks: `fake_map_surface.dart` (the names it records) and
  `system_bar_surfaces.dart` (the row).
- Probes (each broken, a test seen failing, then restored): the circle
  check removed (6 fail), left and right swapped (1), the names worked out
  on every build (1), the names' layer above the markers (1), the names'
  layer in the semantics tree (1), the setting in `clearedByRestore` (1),
  `texas` before `counties` (5), the button without the file (1), `hiding`
  dropping the names (1), 5.4 dp a character (AC7, 2), the overview
  passing no marker boxes (1).
- The batch: `flutter analyze` reports no issues; `flutter test`, run in
  six folder groups (two at a time, beside QA's run), passes 8,046 tests
  with 12 skipped (as before: the time zone tests that need
  `TZ=America/Chicago`, and an opt-in seed writer),
  in about 39 minutes of wall time; codegen leaves the tree clean. The
  files this story adds or changes are formatted.

*Measured*

- Names that fit with no markers, of 254 (pinned in the tests; they equal
  overview design 10.7's table, so no difference to record):

  | Zoom | 5 | 5.5 | 6 | 6.5 | 7 | 7.5 | 8 | 8.5 | 9 | 9.5 | 10 |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | 1x | 0 | 0 | 1 | 4 | 61 | 171 | 238 | 246 | 253 | 254 | 254 |
  | 1.3x | 0 | 0 | 0 | 2 | 12 | 89 | 194 | 240 | 247 | 253 | 254 |
  | 2x | 0 | 0 | 0 | 0 | 1 | 4 | 61 | 171 | 238 | 246 | 253 |

- Widths (Roboto Medium from the Flutter SDK, in `CountyNameLabel`): the
  measured width is at most 0.893 of the rule's and 0.731 on average, at
  every scale. The tightest is "Camp": 28.9 dp against 33.6 at 1x (4.7 dp
  spare), 37.6 against 43.7 at 1.3x, 57.8 against 67.2 at 2x;
  "Collingsworth" is 68.2 against 91.2 at 1x. Heights: 13.0 dp at 1x
  against the rule's 14, 17.0 against 18.2 at 1.3x, 26.0 against 28 at
  2x. So the estimate holds with room; it drops some names that would
  fit (the counts above are the design's, as asked).
- The rule's time per regroup on this host (Dart VM in `flutter test`,
  median of 60 calls): 0.05 ms at zoom 6, 0.17 ms at 8 and 0.05 ms at 10
  with no markers; 0.02 to 0.09 ms with 19 to 60 markers' boxes (the
  first calls, before the VM warms up, up to 1.4 ms). Perhaps 5 to 10
  times that on a mid-range phone: well under a frame, once per half
  level.

*Readings*

- "Part of `==`" (AC8): `MapScene` has no `==` today, and adding one
  would change how every scene compares. Read as each name being equal
  by value (`SceneReferenceLabel ==` on text and point); the scene
  carries them in every copy, and the surface keeps its layer by the
  names' identity, as S04-17 does for the lines.
- The steps (AC6): one step (12 dp) out in each direction, up, down,
  left, right, then two steps, and so on; a place whose box leaves the
  circle is skipped, and the search ends when none of the four fits. The
  first clear place wins, so a nearer place in any direction beats a
  farther one up.
- The text scale is the phone's scale for 11 sp
  (`MediaQuery.textScalerOf(context).scale(11) / 11`), so Android 14's
  nonlinear text scaling is counted as drawn. A change of text size is a
  change of the rule's input, so it calls the rule once (tested); AC9
  doesn't name it.
- "The set of markers changes" (AC9) is read as their drawn boxes
  changing: a rename regroups nothing and doesn't call the rule; a moved,
  added or removed placed property does.
- The rule isn't called with the option off, before the file is read, or
  past `maxZoom`: it would return no name there.
- The button is hidden until the file is read, not only when it can't be
  (AC1 says "with S04-17's asset read"; AC10).
- The names' weight (Medium), line height (1.2), outline (3 dp,
  `0xFF212121`) and the button's icon (`Icons.layers`) are the
  developer's, as named constants for the phone check to tune.

*For QA*

- AC7 measures with the SDK's Roboto. A phone whose system font is wider
  (some makers' own fonts) could draw a name wider than the rule's box.
  The name is still whole (the `OverflowBox`), but two neighbors could
  then touch; the estimate has 11% room at the tightest. Worth a look in
  AC12.
- The first time the switch turns on, the map package projects and thins
  the 13,101 county-line points once (overview design 10.8); afterwards
  the layer is kept until the switch turns or `maxZoom` is crossed.
- The "Map layers" button makes the overview's button column four high;
  on a short map with large text it wraps into a second column, as
  `MapButtons` already does (D03-111). S04-46's 640 x 360 dp tests pass
  with it.

*AC12, not done: the owner's phone (release or profile build)*

1. Install the build. Open the Map tab, then "All properties" (with at
   least two properties placed far apart), and "Map layers": the switch
   "County lines and names" is off, with "Approximate. They show when
   the map is zoomed out." under it. Turn it on and close the sheet.
2. Turn on the performance overlay (`flutter run --profile`, then `P`,
   or Android's "Profile HWUI rendering" bars). Tap "Show all
   properties" for the state view: gray county lines under the white
   outline, and no names. Pan around Texas and pinch in and out for half
   a minute; record the slowest frame, and whether a pinch that crosses a
   whole zoom level (for example from the state view to a few counties)
   stutters.
3. Zoom in until about 20 counties fill the screen: names show, white
   with a dark outline. Check they read on imagery, then turn airplane
   mode on and check them on the gray background, in the light and the
   dark theme (Android's dark theme setting).
4. Zoom so that a property's marker sits in its county with its name
   near: the name sits beside the marker (moved up, down, left or right)
   or isn't shown; it never touches the marker or its label.
5. Pinch in until the screen is less than about 20 miles across: the
   county lines, the names and the outline are gone. Pinch out a little:
   they are back.
6. Turn the switch off: the county lines and names go at once and the
   outline stays. Close and reopen the app, then "All properties" and
   "Map layers": the switch is as you left it.
7. Record the phone, the build, the text size and what was seen at each
   step.

**QA (round 28, 2026-12-05, on `1fe0a98`)**

Done, with AC12 Needs device (`docs/qa/sprint-04-v0.4.0-report.md`,
"Round 28: S04-45"); AC1 to AC11 pass, no defect. The names' rule is pure
and matches design 10.7's counts exactly. QA's probes found no name over
another or a marker, or outside its circle, in 148,428 names placed for
24 random marker sets (spread over Texas, or stacked on label points) at
every half level and five text scales, nor with the camera up to 0.49
levels deeper than the grouping zoom; the step order is by rings (one step
left beats two up), as the handoff reads it. On the real surface a pinch
within a half level neither calls the rule nor rebuilds the lines' or the
names' layer, and a regroup calls it once and keeps the lines' layer. A
failed save puts the switch back with "The change couldn't be saved." over
the sheet; the button is hidden while the file is still being read; on
640 x 360 dp at 2.0x the four buttons stay clear of each other and the
cards. QA agrees with the readings (`SceneReferenceLabel ==`, the ring
order, the text scale through `TextScaler`, a text size change calling the
rule, a rename not calling it, the button hidden until the file is read).
Observations: 115 (low, phone check: a font wider than Roboto could draw a
name past its box; Roboto's worst is 0.893 of it), 116 (low, phone check:
the first switch-on frame took 85 to 89 ms and a new whole zoom level 36
to 83 ms in the test VM), 117 (trivial: on a short map "Map layers" wraps
beside "Show all properties"), 118 (note: names out of the screen reader's
tree, agreed), 119 (QA's own round 27 test, fixed). Phone steps: the
developer's seven with QA's additions, in the report's "The owner's phone
steps (round 28)". QA added 7 unit tests in
`app/test/core/domain/map/county_names_round28_qa_test.dart` and 6 widget
tests in `app/test/features/map/county_lines_round28_qa_test.dart`.

### S04-46 The overview's fit keeps markers below its status cards

Status: Done (QA round 26 of v0.4.0)
Traces: MAP-14, S04-12 AC4 (unchanged), S04-15 AC2, AC6 and AC7 (the fits), S04-16 AC2 and AC6 (the card), overview design 4.5, D21, D03-111, D03-140; v0.4.0 observation 79 and QA round 21's reading of `keepCenterClear` (added on 2026-12-05)

Added on 2026-12-05 from v0.4.0 observation 79. The overview's fit keeps
72 dp from each edge of the map (`overviewFitPadding`) but doesn't count
the status cards at the top left: S04-16's "Not on the map" card and the
offline banner. So with any property not placed, the placed property the
fit puts nearest the top left sits under the card, at every text size and
online too, and a tap on its marker opens "Not on the map" instead. "Show
all properties" fits it there again. QA measured, on 360 x 640 dp with
Roboto (the map 504 dp tall): the card ends 112 dp into the map at 1.0x
("Show" wraps under the text on 360 dp), 114 dp at 1.3x and 168 dp at
2.0x. Offline, the card and the banner reach the 212 dp that
`keepCenterClear` leaves them (to 220 dp) at every size.

As a landowner who hasn't placed every ranch yet, I want the overview to
show each placed ranch clear of the card at the top, so that I can tap the
one nearest the top left without panning first.

**Acceptance criteria**

1. Given `overviewFitTopPadding(cardsBottom:, mapHeight:)`, a pure
   function in `core/domain/map/overview.dart` (dp as doubles, with no
   Flutter type; `core/domain/` stays pure), where `cardsBottom` is the
   status cards' bottom edge measured from the map's top (0 with no
   status card), then it treats that edge as the map's top edge: it is
   `cardsBottom` + `overviewFitPadding`. It never leaves less than
   `overviewMarkerHeight` (56 dp) between itself and the bottom padding
   (`overviewFitPadding`), and is never less than `overviewFitPadding`:
   it is min(`cardsBottom` + 72, max(72, `mapHeight` − 72 − 56)). For
   example: 0 and 504 give 72; 112 and 504 give 184; 220 and 504 give
   292; 220 and 224 give 96; 80 and 150 give 72. [unit]
2. Given `FitToBounds` (`core/map/map_surface.dart`), then it takes a top
   padding of its own (for example `topPadding`, a double, defaulting to
   `padding`), part of its `==` and `hashCode`. The real surface fits with
   `padding` on the left, right and bottom and the top padding at the top,
   both for the start and for a later move. A `FitToBounds` without it
   fits as today, so the property map's fits don't change. flutter_map's
   types stay in `core/map/surface/` (D21). On the real surface at 360 x
   640 dp, a fit of two points with a top padding of 200 puts the northern
   point at least 200 dp below the map's top and the southern one at least
   72 dp above its bottom (within 1 dp). [unit, widget]
3. Given the overview with one or more status cards showing, when the
   camera fits (when the overview opens, when the placed points change,
   on "Show all properties", and on "Zoom in" in a group's sheet), then
   the move is `overviewStart`'s fit with the top padding of AC1, for the
   status cards as laid out when the move is made. With no status card,
   each move is exactly as today, so S04-14's and S04-15's camera tests
   that show no card pass unchanged. An `OverviewCenter` (every point at
   one place) is unchanged: `keepCenterClear` keeps the map's center
   clear of the cards. When the overview opens with the card showing,
   the camera still makes one move (S04-15 AC2), and that move already
   counts the card. At 360 x 640 dp with Roboto, at 1.0x, 1.3x and 2.0x,
   online with one property not placed, the move's top padding equals the
   card's bottom edge, measured from the map's top, plus 72. [widget,
   fake surface]
4. Given a fit made, when only the status cards change (the offline
   banner shows or goes, or the text size changes), then the camera
   doesn't move: S04-15 AC7's list of what moves it is unchanged. The
   next fit ("Show all properties") counts the cards showing then.
   [widget, fake surface]
5. Given QA's case on the real surface (flutter_map) at 360 x 640 dp with
   Roboto, at 1.0x, 1.3x and 2.0x: Dalhart and Amarillo placed and one
   property not placed, then:
   - online, when the overview opens and again after "Show all
     properties", each placed property's marker (its drawn box) lies
     wholly below the card's bottom edge, and a tap on each marker's disc
     opens its sheet, not "Not on the map";
   - offline (the card and the banner), after "Show all properties", the
     same holds below the status cards' bottom edge (the end of their
     scrolling column);
   - no exception.

   QA's three `QA S04-16 (observation 79, as built): …` tests
   (`app/test/features/map/not_on_map_round21_qa_test.dart`) change to
   expect this, each with a dated note naming observation 79. [widget]
6. Given a map too short for the cards and the fit (640 x 360 dp, 2.0x
   text, offline, one property not placed), when the overview opens and
   on "Show all properties", then the top padding is AC1's cap (the fit
   keeps 56 dp of height), the camera moves with no exception, and the
   markers show. [widget]
7. Given the comments, then:
   - `overview_map.dart`'s comment at `keepCenterClear` says what it
     keeps clear: the marker the fit centers, a group of properties at
     one point or close enough that the fit stops at `propertyZoom`, and
     any marker the user pans to the center; one placed property gets
     Texas's fit (overview design 4.5), not the center; and the other
     markers are kept below the status cards by the fit's top padding
     (this story). It no longer says that a single marker sits at the
     map's center;
   - `MapOverlays`' doc comments (the class and the `keepCenterClear`
     field, `app/lib/features/map/map_overlays.dart`) name both uses: on
     the property map while a tool's bar shows (D03-140), and always on
     the overview, for the marker the fit centers (S04-16).

   [manual: read in review]

**Notes for the developer**

- **Files:** `app/lib/core/domain/map/overview.dart`
  (`overviewFitTopPadding`), `app/lib/core/map/map_surface.dart`
  (`FitToBounds`'s top padding), `app/lib/core/map/surface/flutter_map_surface.dart`
  (both places that make `CameraFit.bounds`: the start and `move`),
  `app/test/support/fake_map_surface.dart` (if it reads the padding),
  `app/lib/features/map/map_overlays.dart` (it reports the status cards'
  bottom edge; the doc comments) and `app/lib/features/map/overview_map.dart`
  (`overviewCameraMove` takes the top padding; `_fitAll`,
  `_fitWhenPlacedChange` and "Zoom in"; the comment).
- **Measuring:** for example, an optional callback or `ValueNotifier` on
  `MapOverlays` for the status column's bottom edge in the map's
  coordinates (0 with no status card), reported after layout, as
  `MapSnackBarProbe` reports the snack bar's height: a camera move can't
  happen during layout. The property map doesn't pass it, so nothing
  changes there.
- **The first fit:** when the overview opens with a status card, the
  first move waits for the cards' first report. Don't let the surface
  start at another view for a frame meanwhile: it would ask for tiles of
  a place the user never sees. One way: build the surface from the frame
  after the report (for that one frame the overlays show over the map's
  background). With no status card, nothing waits.
- **What doesn't change:** `overviewStart`, `overviewFitPadding` and
  S04-12 AC4; `OverviewCenter`; the property map's fits; what moves the
  camera (S04-15 AC7); `keepCenterClear` and the cards' layout. A larger
  top padding leaves a smaller area, so the fit's zoom can be a little
  lower and markers may group a little sooner (S04-12 groups at the
  camera's zoom). That is expected.
- **Tests that change:** those that compare the overview's camera move
  with `overviewStart`'s while a status card shows. For example, S04-15
  AC2's "three sources placed, one not", S04-16 AC4's placements while
  the card still shows, S04-16 AC6's Texas fit with the card, and QA's
  tests that do the same. Each changes to expect AC3's top padding, with
  a dated note naming observation 79. No other expectation changes.
- **Not chosen:** a shorter card ("Show" on the text's line at 1.0x).
  It would help only at 1.0x and without the banner, and the card is laid
  out like the property map's filter bar.
- No schema, stored name, text, route or package change. Nothing is
  stored.

**Handoff (developer, 2026-12-05)**

On `c119e4c`, in one batch with S04-17 (built after this story). No
schema, stored name or value, `local_settings` key, text, route or
package change. Nothing is stored. No new surface, so S04-43's guard list
is unchanged. None of S04-34's files is touched (`map_screen.dart`,
`move_point.dart`, the sheets, `map_data.dart`, the forms, the import
wizard, `discard_guard.dart`).

*What changed*

- `app/lib/core/domain/map/overview.dart` (AC1): `overviewFitTopPadding
  ({cardsBottom, mapHeight})`, pure: min(`cardsBottom` + 72, max(72,
  `mapHeight` − 72 − 56)), from `overviewFitPadding` and
  `overviewMarkerHeight`. `overviewStart`, `overviewFitPadding` and
  `OverviewFit` are unchanged (S04-12 AC4).
- `app/lib/core/map/map_surface.dart` (AC2): `FitToBounds` gains
  `topPadding` (a double; the constructor takes `double? topPadding` and
  stores `topPadding ?? padding`, so a fit without it is equal, `==` and
  `hashCode`, to one given its padding). Its `toString` names it when it
  differs. A new constant `mapBackgroundColor` (0xFF3A3A3A), the real
  surface's background, now read from here, and the overview's one
  measuring frame (below).
- `app/lib/core/map/surface/flutter_map_surface.dart` (AC2): both places
  that make `CameraFit.bounds` (the start, from the pending move, and
  `_CameraView.apply`) use `_fitInsets(padding, topPadding)`:
  `EdgeInsets.fromLTRB(padding, topPadding, padding, padding)`. Nothing
  else in the fits changed, so the property map's fits are as before.
- `app/lib/features/map/map_overlays.dart` (AC3, AC7): a new
  `MapStatusCardsMeasure`, given to `MapOverlays` as the optional
  `statusCardsMeasure` (the property map passes none, so its tree and
  layout don't change). Two pass-through render boxes register with it:
  the overlays' own box and the status cards' scrolling column. Its
  `measure()` gives the column's bottom edge in the overlays'
  coordinates (the map's: both fill the same `Stack`), 0 with no status
  card, and the overlays' height, or null before the first layout. It is
  read after layout only, in a post-frame callback, so a camera move is
  never made in build or layout. The doc comments of the class and of
  `keepCenterClear` now name both uses (AC7).
- `app/lib/features/map/overview_map.dart` (AC3, AC4, AC7):
  - `overviewCameraMove(start, {double? topPadding})`: a fit takes the
    top padding when given; a center (`OverviewCenter`) is unchanged.
  - Every fit (opening, a change in the placed points, "Show all
    properties", a group's "Zoom in") goes through `_move(start)`, which
    makes the move after the frame (`_moveNow`) with
    `overviewFitTopPadding` for the cards as laid out then. The one
    exception is a move before the surface is on screen with no status
    card: it is set as the surface's start at once, as before, with no top
    padding (so it equals today's move).
  - The first fit (AC3): when the overview opens with a status card, the
    first build shows the overlays over a `ColoredBox` of
    `mapBackgroundColor` (key `overview-measuring`) in place of the
    surface; after that frame's layout, the first fit is set as the
    surface's start with the measured top padding, and the surface is
    built in the next frame. So the surface never starts at another view
    (no tiles asked for a view the user doesn't see) and the camera still
    makes one move. With no status card the surface is built at once.
  - What moves the camera is unchanged (S04-15 AC7): the status cards
    changing moves nothing (AC4); the next fit counts the cards then.
  - The comment at `keepCenterClear` now says what it keeps clear: the
    marker the fit centers (a group at one point, or close enough that the
    fit stops at `propertyZoom`) and any marker panned to the center; that
    one placed property gets Texas's fit, not the center; and that the
    other markers are kept below the cards by the fit's top padding (AC7).
- `app/test/support/fake_map_surface.dart`: `FakeMapSurface` records
  `pendingAtBuild`, the move waiting when each surface was built (where a
  real surface starts). Nothing else in it changed: the fake's camera
  doesn't read the padding.

*Tests* (all new tests named `S04-46 ACn: …`)

- New `app/test/core/domain/map/overview_fit_top_padding_test.dart` (6,
  unit): AC1's five examples; a sweep of map heights 0 to 900 and card
  edges 0 to 600 (never under 72, the cards' edge plus 72 while the map
  has room, else the cap, or 72); 0 gives 72 at any height. AC2:
  `FitToBounds` without a top padding equals one with its padding (also
  `startMove`'s and the overview's no-card move); the top padding is in
  `==`, `hashCode` and `toString`. AC3: `overviewCameraMove` with a top
  padding, and a center unchanged.
- New `app/test/core/map/fit_top_padding_surface_test.dart` (3, widget,
  real surface at 360 x 640 dp): a fit of two points (34°N and 30°N, so
  the height limits it) with a top padding of 200 puts the northern point
  200 dp below the top and the southern 72 dp above the bottom (within
  1 dp), at the start and for a later move; without one, 72 all round,
  and the property map's 48.
- New `app/test/features/map/overview_fit_cards_test.dart` (12, widget):
  - AC3 at 1.0x, 1.3x and 2.0x (360 x 640 dp, Roboto, online, one
    property not placed, fake surface): one move, its top padding equal to
    the card's bottom edge from the map's top plus 72, and the overview's
    first surface built with that move pending; "Show all properties", a
    placement while the card stays and a group's "Zoom in" each fit with
    the cards as laid out then; with no card each move is exactly as
    before and the surface starts at it; every property at one point is
    still centered at `propertyZoom` with the card.
  - AC4: the banner showing and going, and 1.0x to 2.0x text, move
    nothing; the next "Show all properties" counts the card and the
    banner, then the card alone (equal to the first move).
  - AC5, offline, on the real surface at 1.0x, 1.3x and 2.0x: Dalhart and
    Amarillo, one property not placed; after "Show all properties" each
    marker's drawn box is wholly below the status cards' column and a tap
    on each disc opens its sheet, not "Not on the map"; no exception.
  - AC6, 640 x 360 dp, 2.0x, offline: on the real surface the overview
    opens and "Show all properties" fits with no exception and the markers
    show; on the fake surface both moves' top padding is the cap.
- Existing tests changed, each with a dated note naming observation 79:
  - `overview_map_test.dart`: S04-15 AC2's "one marker per placed
    property, from any source…" (three placed, one not) and "one placed
    property (the other not)…" now expect the top padding;
  - `not_on_map_test.dart`: S04-16 AC4's first fit after a placement
    (the card still shows; the last one, with the card gone, is unchanged)
    and S04-16 AC6's Texas fit with the card;
  - `overview_map_round19_qa_test.dart`: QA's "with no property placed
    the camera fits Texas…" (the card shows throughout);
  - `not_on_map_round21_qa_test.dart`: QA's three `QA S04-16
    (observation 79, as built)` tests are now `(observation 79, changed
    for S04-46 AC5)`: online at each size, when the overview opens and
    after "Show all properties", each marker's box is below the card, its
    disc doesn't hit the cards, and a tap on it opens its sheet.
  No other expectation changed. The helpers `fitBelowCards` and
  `cardsTopPadding` (in the new test file) measure the status column the
  way QA's `statusCards` finder does.
- Probes (each broken, a test seen failing, then restored): the cap in
  AC1 (3 fail), `topPadding` left out of `==` (1), the real surface
  ignoring the top padding (2), the overview passing no top padding (9),
  and the surface built before the cards are measured (3).

*Measured* (360 x 640 dp, Roboto; the map 504 dp tall, 56 to 560):

| Text | Card's bottom (online) | Top padding | Offline after "Show all" |
| --- | --- | --- | --- |
| 1.0x | 112 dp | 184 dp | cards end 220 dp; Dalhart's box top 276 dp |
| 1.3x | 114 dp | 186 dp | the same |
| 2.0x | 168 dp | 240 dp | the same |

QA's figures (112, 114, 168 and 220 dp) hold. Offline the cards are held
to 220 dp by `keepCenterClear`, so the padding is 292 and Dalhart's box
top is 220 + 72 − 16 = 276 dp (the disc's center on the point). At 640 x
360 dp (AC6) the map is 224 dp tall, the cards end 80 dp in, and the top
padding is the cap, 96 dp (224 − 72 − 56).

*Readings*

- "Measured after layout" is a measure object read when the move is
  made, not a value reported by a callback: the move is made in a
  post-frame callback and reads the live layout then, so it can't read a
  stale report or depend on the order of post-frame callbacks.
- The top padding uses the status column's bottom edge (the end of its
  scrolling column), which with the card alone is the card's bottom.
- A move asked for before the surface attaches while a card shows (only
  if the placed points change in that gap) is made after the frame and
  applied when the surface attaches, as a pending move is today.

*For QA*

- The measuring frame: on a phone with a property not placed, the
  overview's first frame shows the card over the dark gray background for
  one frame before the map. Worth a look on the device (it should not be
  visible as a flash).
- With large text the fit area is small (140 dp at 2.0x offline on 360 x
  640 dp), so markers group a little sooner, as the story expects.

**QA (round 26, 2026-12-05, on `beafcd5`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 26: S04-46 and
S04-17"); all seven criteria pass. QA's figures hold: the card ends 112,
114 and 168 dp into the map (top padding 184, 186 and 240), and offline
the status column ends at 220 dp with Dalhart's box top at 276 dp; at 640
x 360 dp the top padding is the cap, 96 dp. `topPadding` reaches
flutter_map only in the surface's `_fitInsets` (D21); the property map's
fits are unchanged. The measuring frame lasts exactly one frame, builds
no surface and asks for no tile, and it can't stick (a 0 dp map ends it
with a top padding of 72); the card coming or going in the same change
as the placed points is counted as laid out then, and a card alone moves
nothing. QA's three observation 79 tests check what AC5 says. One defect
outside the criteria and not caused by the story: D04-15 (minor), the
real surface's first frame asks for about 20 zoom-6 tiles around Texas's
center before flutter_map applies its start fit, on both maps, with or
without the card. Observations: 104 (low, opened with no signal, the
banner comes after the first fit and can cover the top marker until
"Show all properties"), 105 (the gray frame, phone check). QA added 10
widget tests (1 skipped for D04-15) in
`app/test/features/map/overview_fit_round26_qa_test.dart`.

### S04-47 A reminder tapped while a form saves, and "Discard" with photos being prepared

Status: Done
Traces: D31 (accepted, O36), D03-170, S03-5 AC8 (`openNotificationRoute`), S03-16 AC5, S04-19 AC5, S04-25 AC3, AC4 and AC6, S04-34 AC10; SCH-4, SCH-5, SCH-6 and SCH-7 (the reminders whose route is pushed), LOG-1, PHO-1; v0.4.0 observations 84 and 86 (added on 2026-12-05)

Added on 2026-12-05 from v0.4.0 observations 84 and 86. While a form's
Save runs, S04-25 drops a tapped reminder whose route is Home's, with the
form's "Saving…" message (AC3, AC6). A reminder whose route is pushed
isn't dropped: a practice chore's (`/log/new?…`), the monthly and window
reminders' Agenda (`/schedule?…`) and the report reminder's
(`/properties/<id>`) open over the waiting form. When the save ends, the
form's close (`router.pop`) pops the top route, which is now the
reminder's screen: a form there closes with what was typed in it and no
question (against D31), the reminder's push receives the first form's
result, and the saved form is left open with Save disabled until Back.
S04-34 AC10 makes four more forms `busy`, so they would meet it too.
Separately, "Discard" while a photo is being prepared keeps the form open
for up to 30 s with no sign: Back does nothing, and the fields take
typing that is then dropped.

As a landowner who taps a reminder while an entry is saving, I want the
app to finish the save and tell me so, so that neither the entry nor what
I type for the reminder is lost.

**Acceptance criteria**

1. Given the entry form whose Save waits (for a photo being prepared or
   for the position, S04-25), changed or not (S04-25 AC6), when a
   notification whose route is pushed is tapped: a practice chore's
   (`/log/new?propertyId=…&practiceKey=…&date=today`), the monthly or a
   window reminder's Agenda (`/schedule?propertyId=…&month=…`) or the
   report reminder's (`/properties/<id>`), then:
   - "Saving… The form closes when the entry is saved." shows (S04-25
     AC3's message, once while it shows), no dialog shows, nothing is
     pushed and the current property doesn't change: the tap is dropped;
   - when the save ends and it saved, the entry is saved once with the
     values shown at the tap (S04-25 AC5), and the form closes to the
     screen under it as today (S04-25 AC4), with no other route closed
     and no error. Its caller gets its result as today: from Home's
     overdue row, Home shows "Entry saved";
   - when the save fails, "The entry couldn't be saved." shows and the
     form stays with its values (S04-25 AC4). The same reminder tapped
     then is pushed over the form, which keeps its values (S04-19 AC5).

   One test per kind of route (three), at least one with the form
   unchanged. QA's two `QA S04-25 (observation 84, as built): …` tests
   (`app/test/features/log/entry_form_save_waits_round22_qa_test.dart`)
   change to expect this, each with a dated note naming observation 84.
   [widget]
2. Given the property form, the feature form, the chore editor or the
   practice editor while its Save runs (S04-34 AC10's `busy`: the check
   of the fields, then the write), when a notification whose route is
   pushed is tapped, then "Saving… The form closes when it's saved."
   shows, no dialog shows and the tap is dropped. When the write ends,
   the form closes as S04-34 AC10 says (the feature form returns its
   result to the map), with no other route closed. One test covers the
   four forms, since they register through the same guard (as AC10's
   notification case): one of them with a pushed route. [widget]
3. Given no registered form whose `busy` is true, when a notification
   whose route is pushed is tapped, then it is pushed at once, as today:
   over a form with a change nothing asks, and Back from the pushed
   screen returns to the form with its values (S04-19 AC5; the Agenda
   test in `app/test/core/app/notification_discard_test.dart` passes
   unchanged). The same holds after a save that failed. Home's route is
   unchanged (S04-19 AC5, S04-25 AC3 and AC6). A probe: with the new
   check taken out of `openNotificationRoute`, AC1's and AC2's tests
   fail. [widget]
4. Given the entry form, new or editing an entry, with one or more photos
   still being prepared, when the user chooses "Discard" in S03-16 AC5's
   question ("Discard 2 new photos?", from Back), then the form closes at
   once, without waiting for the photos: it is gone before any of them is
   ready. Nothing is saved (D03-170), and an edited entry's row is
   unchanged. The app's copies of the new photos already prepared and of
   the new files are deleted, and each photo still being prepared is
   deleted when its preparation ends, prepared or failed, so no new copy
   is left; gallery copies stay (S03-33). "Discard" in the question a
   tapped Home route asks (S04-19 AC5) goes Home at once in the same way.
   "Keep editing", and "Discard" with no photo being prepared, are
   unchanged. Tests, with a photo held in preparation: the form is gone
   (and, from a Home route, B's Home shows) before the hold is released;
   once released, no entry, no photo row, that photo's copy discarded
   once and no exception. These change to expect the form closed right
   after "Discard", each with a dated note naming observation 86 and
   every other check kept (nothing saved, every new copy discarded,
   closed once): QA's `QA S04-25 (observation 86, as built): …`
   (`entry_form_save_waits_round22_qa_test.dart`), the developer's
   `S03-16 AC5 (D03-170): once Discard is chosen while photos are being
   prepared, …` (`entry_form_photo_fixes_test.dart`) and QA's `QA S03-16
   AC5, S03-18 AC8 (D03-170): Back and Discard while 2 photos are
   prepared, …` (`entry_form_round13b_qa_test.dart`). Name any other test
   that changes in the handoff. [widget]

**Notes for the developer**

- **Files:** `app/lib/core/app/notifications.dart`
  (`openNotificationRoute`: before `router.push`, ask the registry
  whether a form is busy, and return when it is);
  `app/lib/core/app/form_guards.dart` (a way to ask that without asking
  "Discard changes?", for example a `busy` callback on `FormGuard` that
  calls the form's `onBusy` and answers true while it is busy, and a
  `FormGuards` method that is true when any registered form answers so);
  `app/lib/core/widgets/discard_guard.dart` (pass it from the guard's
  `busy` and `onBusy`); `app/lib/features/log/entry_form_screen.dart`
  (`_discardNew`); `app/lib/core/widgets/photo_list.dart` (photos that
  finish after "Discard"). Update the doc comments of
  `openNotificationRoute` and `FormGuards`.
- **The new check never asks.** A pushed route doesn't ask a changed
  form (S04-19 AC5), so the check must not call `ask`, show a dialog or
  tell any form `kept`. Only a form whose `busy` is true answers. A map
  edit that registers itself (S04-33) isn't busy and isn't affected.
- **The four forms:** the rule is in the registry, so they get it from
  the `busy` S04-34 AC10 passes; nothing changes in their files.
- **Not chosen: closing a form by its own route** (for example
  `Navigator.removeRoute`) instead of popping the top one. With AC1 and
  AC2, nothing can be pushed over a form while its Save runs: Back and
  the app bar are refused, the entry form is locked, and every reminder
  is dropped. The one gap is the frame after the Save tap (v0.4.0
  observation 85, no change). Removing a route that isn't on top under
  go_router, and sending the form's result to a screen the user can't
  see, isn't worth it for a case no user meets. If a later story adds
  another way to push over a busy form (a link from outside the app, or
  sync), that story makes the close follow the form's own route.
- **AC4, one way:** `_discardNew` sets `_discarding` (Save stays refused,
  D03-170), deletes the new photos already prepared and the new files at
  once, and no longer awaits `_photos.idle`. `FormPhotoList` already
  deletes a photo that finishes after `dispose` (`_disposed`); make it do
  the same for a photo that finishes after `discardNew` (for example
  with a flag set there), so one that finishes between "Discard" and the
  form's disposal isn't left on the list with its copy. Check that a
  receipt still being added goes as today (`_addReceiptPhoto` discards it
  when the form is gone).
- If the app is closed before a photo still being prepared is ready, its
  copy is left, as it is today when the app is closed during the wait.
  Nothing new.
- QA's two `(observation 85, as built)` tests in the round 22 file stay
  as they are.
- No schema, stored name, route, text or package change. No page, sheet
  or dialog is added, so S04-43's guard list is unchanged.

**Handoff (developer, 2026-12-05)**

Built on `1251feb`, in one batch with D04-14's fix. AC1 to AC4 have
tests; none is `[manual]`. No schema, stored name, route, text or package
change; no page, sheet or dialog is added, so S04-43's surface list is
unchanged (`system_bar_scan_test.dart` passes).

*What changed, per criterion*

- AC1 to AC3, the registry's second question.
  - `app/lib/core/app/form_guards.dart`:
    - `FormGuard` takes an optional `busy` callback.
    - `FormGuards.refusesPush()` asks the registered forms, the last
      registered first, and is true at the first one whose `busy`
      answers true. It never calls `ask`, `discard` or `kept`, and a
      registration with no `busy` (a map edit, S04-33) is never busy.
    - The class's doc comment says so.
  - `app/lib/core/widgets/discard_guard.dart`: the guard's registration
    passes `busy: _busyToBePushedOver`, which is true only while the
    form's `busy` is, and then calls `onBusy`, so the form says
    "Saving…" as for Back. A changed, idle form answers false and is
    asked nothing (S04-19 AC5).
  - `app/lib/core/app/notifications.dart`: `openNotificationRoute` returns
    before `router.push` when `guards.refusesPush()`. Home's route is
    unchanged. The doc comment says so.
  - The entry form's message is S04-25's `_savingNotice`, so it shows
    once while it shows (AC1). The four forms get it through their
    existing `busy`/`onBusy` (AC2); nothing changed in the chore editor,
    the feature form or the practice editor.
- AC2, observation 103 (Add property's window). Choice: **the form stays
  busy and registered until it has gone Home.**
  - `app/lib/features/properties/property_form_screen.dart`: for Add
    property, `_closing` is now set after `selectCurrentProperty`, in a
    `finally`, just before `router.go(home)`. Until then `_saving` stays
    true, so the guard is busy and registered: a pushed reminder is
    dropped with "Saving…", Back shows "Saving…", and a Home reminder is
    refused as during the write.
  - If `selectCurrentProperty` throws, `_closing` is still set and the
    error goes on as before (no `go`, as today).
  - Edit property is unchanged: it sets `_closing` and pops in the same
    frame.
- AC4.
  - `app/lib/features/log/entry_form_screen.dart`: `_discardNew` no
    longer awaits `_photos.idle`. It sets `_discarding`, then deletes the
    new photos already prepared and the new files. The guard closes the
    form as soon as that ends.
  - `app/lib/core/widgets/photo_list.dart`: `discardNew()` sets
    `_discarded` before anything else. A photo whose preparation ends
    after that is discarded with its files, as after `dispose`, instead of
    being added to the list. A failed preparation discards nothing, as
    before.
  - Receipts: `_addReceiptPhoto` and `_attachFiles` now discard what
    comes back when `!mounted || _discarding`, so a receipt that is ready
    between "Discard" and the form's disposal isn't left on the form.
    `_addReceiptPhoto` reads `attachmentServiceProvider` before its first
    await, as `_attachFiles` already did, so the discard after disposal
    doesn't use `ref` once the widget is gone.
  - "Keep editing", and "Discard" with nothing being prepared, are
    unchanged.

*D04-14: fixed*

`app/lib/features/map/map_screen.dart`, `_openBoundary`: the property's
id is kept before the boundary's sheet, the boundary is read by that id,
and the edit starts only while `_isCurrent(id)` (D04-13's pattern). If
another property became current during the sheet or the read, no edit
opens.
- QA's `QA S04-34 D04-14: when Creek Place becomes current while "Edit
  shape" reads …` (`app/test/features/map/s04_34_map_round25_qa_test.dart`)
  is unskipped, with a dated note.
- Its "(as built)" test is deleted.

*Tests* (new ones named `S04-47 ACn: …`)

- New `app/test/core/app/form_guards_busy_test.dart` (5 unit tests):
  - no form: false;
  - a changed, idle form: false, and it is asked nothing else;
  - a registration with no `busy`: false;
  - busy forms: true, asked last first, stopping at the first busy one,
    with nothing asked, discarded, unregistered or told `kept`;
  - false again once the busy form is unregistered.
- New `app/test/features/log/entry_form_busy_reminder_test.dart` (11
  widget tests):
  - AC1, one per route, each tapped twice:
    - `/log/new?…`, form changed, Save waiting for the position: "Saving…"
      once, no dialog, nothing pushed, current property unchanged; then
      saved once with the tapped notes, closed to Home;
    - `/schedule?…`, unchanged form from Home's overdue row: dropped;
      when saved, Home shows "Entry saved";
    - `/properties/<id>` with the insert refused: dropped; "The entry
      couldn't be saved." shows, the form keeps its values; the same
      reminder tapped then is pushed with no question, and Back returns
      to the form with its notes (AC3's "after a save that failed").
  - AC3: a chore's `/log/new` over a changed, idle form opens its form at
    once, with no question, and Back returns to the first form with its
    notes.
  - AC4, with photos held in preparation:
    - new entry, one photo prepared and one held: the form is gone before
      the hold is released, the prepared copy is discarded at once, the
      held one once ready; no entry, no photo row, no exception;
    - editing an entry: gone at once; the row's `updatedAt` and text are
      unchanged, no photo row, discarded once;
    - a held photo whose preparation fails after the close: nothing to
      discard, no entry, no photo row, no exception;
    - a Home route's "Discard 1 new photo?": Creek Place's Home shows
      before the release; discarded once, nothing saved;
    - a photo ready between "Discard" and the close (the new file's
      deletion held): discarded once, not shown on the form;
    - a receipt still being added when the form closes: discarded when
      ready, no document row;
    - a receipt ready between "Discard" and the close: discarded with
      the new file.
- `app/test/features/forms/save_busy_test.dart` (5 new widget tests):
  - AC2, in the loop over the four forms (one test per form): the forms
    take turns with `/schedule?…` and `/properties/<id>`. Each tap is
    made twice and shows "Saving… The form closes when it's saved." once,
    with no dialog. Nothing is pushed and the current property stays.
    Once the write ends, the form closes once to the screen under it, it
    is unregistered and the feature form returns "Feeder 5".
  - Observation 103: Add property with the new property's selection held
    after the write. The form is still registered; `/properties/<Home
    Ranch>` is dropped with "Saving…". When the selection ends, Home shows
    Creek Place and nothing is registered.
- Existing tests changed, each with a dated note naming its observation:
  - `entry_form_save_waits_round22_qa_test.dart`:
    - both `QA S04-25 (observation 84, as built): …` tests now expect the
      chore's reminder dropped with "Saving…", one form only, the entry
      saved once and the form closed. The second one no longer types in
      a second form (none opens), and checks one registration (busy),
      then none;
    - `QA S04-25 (observation 86, as built): …` now expects the form gone
      right after "Discard", the copy discarded once after the release,
      nothing saved. The Back and typing checks went with the form. It
      pumps 10 frames after "Discard", not 5, for the dialog's and the
      route's closing animations;
    - the file's header has a dated line.
  - `entry_form_photo_fixes_test.dart`, `S03-16 AC5 (D03-170): once
    Discard is chosen while photos are being prepared, …`: now expects
    the form closed with no Save to tap and nothing discarded until the
    release, then one discard and no rows. Its name's tail changed to
    say so.
  - `entry_form_round13b_qa_test.dart`, `QA S03-16 AC5, S03-18 AC8
    (D03-170): Back and Discard while 2 photos are prepared, …`: now
    expects the form closed right after "Discard", the receipt's copy
    discarded at once and the photos' not yet. Its later checks are kept
    (nothing saved, 2 photo copies and 1 file discarded, closed once,
    Home under it). The Save tap and second Back went with the form, and
    its name's tail changed to say so.
  - QA's two `(observation 85, as built)` tests are unchanged and pass.
  - The Agenda test in `notification_discard_test.dart` is unchanged and
    passes.
- No other test changed.

*Probes* (each broken, run, then restored)

1. AC3's probe, the `refusesPush` check taken out of
   `openNotificationRoute`: 10 tests fail. They are AC1's three, QA's
   two observation 84 tests, AC2's four and the Add property test.
2. Add property's `_closing` set before `selectCurrentProperty` again:
   the Add property test fails.
3. `FormPhotoList`'s `_discarded` check removed: the "photo ready between
   Discard and the close" test fails (no discard).
4. `_discarding` removed from `_addReceiptPhoto`'s check: the "receipt
   ready between Discard and the close" test fails (only the file is
   discarded).
5. `await _photos.idle` put back in `_discardNew`: five AC4 tests fail
   (new entry, editing, the Home route, the photo ready before the close
   and the receipt still being added), and so does the failed-preparation
   test, run on its own with the same break after it was added.
6. D04-14: `_openBoundary`'s `_isCurrent` check put back to `mounted`:
   QA's unskipped D04-14 test fails.

*Checks*

- `flutter analyze`: no issues.
- `flutter test`, in six groups of at most two at a time
  (`test/core` and `test/features/map` each split in two): 7929 passed,
  12 skipped, 0 failed.
  - It ran from 06:28 to 07:01 UTC: about 33 minutes, and 61 minutes of
    group time.
  - The tile store's "(race, as built)" test passed in its group.
- `build_runner` leaves the tree clean.
- Only the files changed here were formatted.

*Readings*

1. **The busy query and Back share `onBusy`.** While the entry form's
   `_discarding` (busy, but not `_saving`), a pushed reminder is dropped
   with no message, since `_savingNotice` speaks only while Save runs. The
   form is then about to close by popping the top route, so dropping is
   what keeps the reminder's screen from being popped.
2. **The registry stops at the first busy form**, so only that form
   speaks. Two busy forms can't both be open now: nothing is pushed over
   a busy form.
3. **The entry form's `_close` when it can't pop** (a form opened with
   `go`) has the same window as Add property: `_closing`, then
   `selectCurrentProperty`, then `router.go(home)`. Nothing in the app
   opens the entry form with `go` (notifications push it), so I left it.
   If a later story opens it with `go`, it should follow Add property.
4. **A preparation's message can show after "Discard".** A photo that
   fails, or that S03-14 AC9 skips, after the form has closed shows its
   message ("IMG_0001.jpg couldn't be added.") on the screen under the
   form: `addPhotos` shows it on the messenger it read before the wait.
   That was already the case when the form was gone for another reason,
   but it is now the usual case after "Discard" with photos being
   prepared. I left it, since no criterion covers it. Hiding it would
   mean `addPhotos` checking the form.
5. **Only `_addReceiptPhoto` has a test for the `_discarding` check.**
   `_attachFiles` got the same one-line change, untested: the file
   picker's fake answers at once, so it can't be held between "Discard"
   and the close.

*For QA*

- Observation 103's other two points are left as asked: the four forms'
  fields aren't locked while busy, and "Delete" in the chore and practice
  editors isn't blocked while Save runs.
- The gap in the frame after the Save tap (observation 85) is unchanged:
  an unchanged form isn't registered until its next build, so a reminder
  in that frame is still pushed.
- D04-14's `deleted` branch (`_refitWithoutBoundary`) still has no
  property check. It only refits the map that is showing.

**QA (round 27, 2026-12-05, on `3eab04d`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 27: S04-47 and
D04-14"); all four criteria pass. `refusesPush()` asks the registrations
newest first, stops at the first busy one and never calls `ask`,
`discard` or `kept`; a disposed form is unregistered and answers false,
and a changed, idle form is pushed over with no question
(`notification_discard_test.dart` is unchanged and passes). QA's probes,
on a copy of `app/`: without the check in `openNotificationRoute` the
developer's ten tests and QA's three fail; with Add property's
`_closing` set before the selection again, the developer's test and two
of QA's fail; without `_discarded`, the developer's test and QA's
real-file test fail; without `_attachFiles`' `_discarding` check, QA's
new test fails. Add property's window holds when the selection throws
(the error goes on as before, the form unregistered) and when the form
is disposed during it. On real files, nothing is left in the app's
folder after "Discard" with photos still being prepared, and the gallery
copy stays. The changed tests keep their other checks; QA's two
observation 85 tests are unchanged. QA agrees with the readings: the
silent drop while the form discards (observation 110), `_close` with
`go` (nothing opens the form so today), the failure messages after
"Discard" (observation 112); reading 5's untested check now has QA's
test. **D04-14 is fixed** (retested: QA's test unskipped and passing,
its "(as built)" twin gone, a probe back to `mounted` fails it, and a
switch while the sheet is open opens no edit). The `deleted` branch
can't refit another property's map (the switch pops the sheet with no
result). Two new defects, outside the criteria and not caused by the
story: **D04-16** (minor), a camera photo whose gallery copy failed,
ready after "Discard", makes the screen under the closed form say "The
photo was added, … It's kept in the app." (`addPhotos`' gallery
messages, as before S04-47 while the form waited); **D04-17** (minor), a
boundary or feature sheet's delete whose write ends while the sheet is
closing after a property switch pops the Map tab's page (go_router's
"You have popped the last page" in a debug build). Observations 110 to
114. QA added 6 widget tests (1 skipped, D04-16) in
`app/test/features/log/s04_47_round27_qa_test.dart`, 3 in
`app/test/features/forms/s04_47_add_property_round27_qa_test.dart`, 3
unit tests in `app/test/core/widgets/s04_47_discard_files_round27_qa_test.dart`
and 3 widget tests (1 skipped, D04-17) in
`app/test/features/map/d04_14_retest_round27_qa_test.dart`.

### S04-48 A practice chore counts toward the last notification only while its practice applies

Status: Done
Traces: O48 (the owner's answer to Q191), O40, O22, SCH-6 (chores), SCH-8, PLN-6 (a plan's and a practice's years), PLN-9 (the version in effect), S04-41 AC1 (its reading, for one practice) and AC2 (narrowed for practice chores); v0.4.0 observation 68

Added on 2026-12-05 from the owner's answer O48. With chore reminders
on, any enabled chore keeps the last notification ("Your reminders stop
after today") coming (S04-41 AC2: "as today"). A chore for a practice
comes only on days when its practice is in the plan in effect and in
season (`planChoreReminders`), so on a phone whose plan has ended and
whose only chore is for one of its practices, the last notification
still comes every 90 days though no reminder can.

As a landowner whose plan has ended, I want no "Your reminders stop after
today" notification for a chore of a practice that no longer applies, so
that the app asks me to open it only when a reminder could come.

**Acceptance criteria**

1. Given `remindersCouldCome` with chore reminders on ("Only the monthly
   plan notification" off), the window reminders and the monthly
   notification off, and a property whose only enabled chore is for a
   practice, then the chore counts only while that practice (by its
   `practiceKey`) is in a saved version in effect on today or a later
   day, in a year its plan covers and the practice applies in: S04-41
   AC1's reading, for that one practice. Pinned, with today 2026-12-04
   unless named:
   - a plan for 2018 to 2020 with the practice: doesn't count
     (observation 68's case);
   - a plan "2024 onward" with the practice: counts;
   - in an ongoing plan, the practice limited to 2025: doesn't count;
     limited to 2027: counts;
   - the version in effect today lacks the practice, and a version from
     Jan 1, 2027 has it (the same `practiceKey`): counts;
   - a version from Jan 1, 2027 drops the practice: counts on Dec 31,
     2026, and doesn't on Jan 1, 2027;
   - a plan for 2026 only, the practice's window Dec–Feb: counts on
     Dec 31, 2026, and doesn't on Jan 1, 2027;
   - the practice only in a draft, or only in a version never in effect:
     doesn't count;
   - the plan in effect from today has other practices but not this one:
     the chore doesn't count, so nothing is planned.
   [unit]
2. Given chore reminders on, then an enabled custom chore (no
   `practiceKey`) counts as today, whatever the plan; a disabled chore
   never counts. "Only the monthly plan notification", and the monthly
   notification with chore reminders off, are as S04-41 AC2 says (a chore
   alone doesn't count). Window reminders, the monthly notification and
   report reminders count as before. [unit]
3. Given S04-41 AC3's seeded random check, with practice and custom
   chores, enabled and not, and practices kept, added and dropped across
   versions, then whenever `planReminders` from that date over 1,096 days
   gives any notification, `remindersCouldCome` is true. The narrowing is
   exercised: with chore reminders on and only practice chores enabled,
   `remindersCouldCome` is false at least 50 times. [unit]
4. Given `ReminderSync` on a phone whose only plan ended in 2020, with
   chore reminders on, a practice chore for one of its practices and a
   last notification pending from an earlier run, when it runs, then no
   last notification is planned and the pending one is canceled. With an
   enabled custom chore added, it is planned again. [unit, with the fake
   scheduler]
5. Given QA's round 18 test `QA S04-41 (reading, as built): with chore
   reminders on, a practice chore whose practice no longer applies still
   counts, …` (`app/test/core/domain/reminders/schedule_ends_round18_qa_test.dart`),
   then it changes to expect `remindersCouldCome` false and
   `withScheduleEnds` empty for that chore, with a dated note naming O48
   and observation 68; its other checks (a practice chore whose practice
   applies brings reminders; "Only the monthly plan notification" or a
   disabled chore plans nothing) stay. Any other test that expects a
   practice chore whose practice doesn't apply from its `now` to count is
   named in the handoff with its change. [unit]

**Notes for the developer**

- **Files:** `app/lib/core/domain/reminders/schedule_ends.dart` (the one
  condition in `remindersCouldCome` for chores, and its doc comment's
  chore line), `app/lib/core/domain/dashboard.dart` (a helper beside
  `PropertyPlans.hasPracticesFrom`, for example
  `hasPracticeFrom(today, practiceKey)`, or an optional `practiceKey` on
  `hasPracticesFrom`, sharing its segments so the two can't disagree),
  and the tests. `ReminderSync` should need no change.
- **"In the plan", not "in season":** a practice chore counts while its
  practice is in the plan from today on, even if none of the chore's
  days falls in the practice's window. The rule may say yes when nothing
  comes (S04-41's reading 1); AC3 checks only the other way.
- **`practiceKey` is stable across versions,** so a practice kept by a
  later version is the same practice, and one added by a later version
  counts from today too.
- S04-41 AC2's "an enabled chore counts, as today" now holds for custom
  chores only. S04-41 is `Done` and isn't edited; this story changes it.
- Nothing stored changes: no text, schema, key, id, kind, channel (D6) or
  package.

**Handoff (developer)**

Built on 2026-12-05 on `573e27c`, in one batch with S04-49 and the fixes
for D04-16 and D04-17 (Developer 1's last batch at build order step 7).
AC1 to AC5 have tests. No text, schema, stored name, key, id, kind,
channel or package change (D6). `ReminderSync` is unchanged.

*What changed*

- `app/lib/core/domain/dashboard.dart`: `PropertyPlans.hasPracticeFrom(today,
  practiceKey)`, beside `hasPracticesFrom`: whether `planOn` gives the
  practice with that `practiceKey` on `today` or a later day. Both now call
  one private `_hasPracticeFrom(today, test)`, which holds the segments
  (the days the version in effect can change) and asks `test` of each
  practice, so the two can't disagree: `hasPracticesFrom` passes "any
  practice", `hasPracticeFrom` "this key". Pure Dart, no clock read.
- `app/lib/core/domain/reminders/schedule_ends.dart`: in
  `remindersCouldCome`, with chore reminders on, an enabled chore counts
  when it is custom (no `practiceKey`), or when
  `property.plans.hasPracticeFrom(today, key)` holds. The doc comment's
  chore line says so and names S04-48 and O48. The monthly notification,
  window reminders and report reminders are as before.

*Tests*

- New `app/test/core/domain/reminders/schedule_ends_s04_48_test.dart`, 14
  unit tests:
  - AC1: each pinned case with today 2026-12-04 (2018 to 2020; "2024
    onward"; limited to 2025 and to 2027; the version in effect lacks the
    practice and one from Jan 1, 2027 has it; one from Jan 1, 2027 drops it,
    on Dec 31, 2026 and Jan 1, 2027; 2026 only with a Dec-Feb window, at
    00:00 and 23:59 on Dec 31 and on Jan 1; only in a draft, only in a
    version never in effect; the plan in effect has other practices but not
    this one). Each "doesn't count" case also checks that `planReminders`
    over 1,096 days and `withScheduleEnds` plan nothing. Plus 300 seeded
    plans where `hasPracticeFrom` equals `planOn` read day by day for each
    of 4 shared keys, and `hasPracticesFrom` equals "some key".
  - AC2: an enabled custom chore counts with no plan, no versions, an ended
    plan, a current plan, and beside a practice chore that doesn't count; a
    disabled chore (custom, or for a practice that applies) never counts;
    "Only the monthly plan notification" (with chores on or by default) and
    the monthly notification with chores off don't count a chore alone;
    window kinds, the monthly notification and report reminders as before
    (a plan that counts, an ended plan, a due date, "not required").
  - AC3: 30 seeded random sets of 1 or 2 properties whose versions draw
    practices from 4 shared keys (so later versions keep, add and drop
    them), with 1 to 3 chores (custom, for a shared key, or for a key in no
    plan; enabled two times in three), × all 128 switch combinations × 5
    dates. Whenever `remindersCouldCome` is false, `planReminders` over
    1,096 days and `withScheduleEnds` are empty. Both answers occur over a
    thousand times; the narrowing (chore reminders on, only practice
    chores enabled, still false) is reached at least 50 times; more than
    10 sets have versions with different keys.
- New `app/test/core/data/reminder_sync_schedule_ends_s04_48_test.dart`, 2
  unit tests with the fake scheduler (AC4): a plan for 2018 to 2020 with a
  weekly chore for its practice, run on 2019-11-29 (chore reminders and
  the last notification planned), then on 2026-12-04: the last
  notification is canceled and nothing is held; an enabled custom chore
  brings it back (fires 2027-03-04 at 8:00). Once with chore reminders
  only, once with the default settings.
- Changed, each with a dated note naming O48 and observation 68 (AC5):
  - `app/test/core/domain/reminders/schedule_ends_round18_qa_test.dart`,
    `QA S04-41 (reading, as built): with chore reminders on, a practice
    chore whose practice no longer applies still counts, …`: now expects
    `remindersCouldCome` false and `withScheduleEnds` empty for that chore.
    Its name keeps the old text and adds "changed by S04-48 (O48): that
    chore no longer counts, and nothing is planned". Its other checks stay
    (a practice chore whose practice applies brings reminders, and now
    also checks that it counts; "Only the monthly plan notification", or a
    disabled chore, plans nothing).
  - **Another test that expected such a chore to count:**
    `app/test/core/domain/reminders/schedule_ends_s04_41_test.dart`,
    `S04-41 AC2: with chore reminders on (and "Only the monthly plan
    notification" off), an enabled chore counts, as before`. Its practice
    chore (for `burn`, on a fixture whose v1 has no practices) counted under
    "as today". Now that chore expects false, and the same chore on a plan
    with `burn` expects true. Its "Only the monthly plan notification"
    check keeps the property without a plan practice (with one, the monthly
    notification would count the plan). The custom chore's checks are
    unchanged. Renamed to add "changed by S04-48 (O48): a practice chore
    only while its practice applies".
  - No other test changed for this story. S04-41's AC3 random check passes
    unchanged: its chores are for keys of its own versions, and it checks
    only the other direction.
- **Probes:** with the old rule (any enabled chore counts), 7 of the 14 new
  domain tests fail (AC1's six "doesn't count" cases and AC3's narrowing
  count, 0 instead of at least 50), and so do both AC4 tests and the two
  changed tests. With the plan-wide `hasPracticesFrom(today)` instead of
  the key, 3 fail (the dropped practice, the other practices, the draft
  and never-in-effect case). With `_hasPracticeFrom` reading only the first
  segment (the version in effect today), 3 fail (the later version, the
  300-plan check and AC3). Each was restored.

*Readings taken*

- **"In the plan", not "in season"**, as the notes say: a practice chore
  counts while its practice is in the plan from today on, even if none of
  the chore's days falls in the practice's window. So the rule may still
  say yes when nothing comes (as S04-41's reading 1); AC3 checks only the
  other way.
- **The practice is matched by `practiceKey` only**, across versions, as
  the reminders match it (`_practiceInSeason`). A chore whose key is in no
  version (`gone` in AC3's generator) never counts.
- **Several properties:** a chore counts by its own property's plans.
- `remindersCouldCome` still returns at the first thing that counts, so
  `hasPracticeFrom` is only read for an enabled practice chore with chore
  reminders on.

*For QA*

- Nothing to see on a phone: the rule only decides whether the last
  notification is scheduled. To try it: a property whose only plan's years
  are over, with a chore for one of its practices, and only chore
  reminders on: open the app, and no "Your reminders stop after today" is
  pending. Add a custom chore, open the app again, and it is.
- Checks for the batch are under S04-49's handoff.
- Files for this story: `app/lib/core/domain/dashboard.dart`,
  `app/lib/core/domain/reminders/schedule_ends.dart`,
  `app/test/core/domain/reminders/schedule_ends_s04_48_test.dart`,
  `app/test/core/data/reminder_sync_schedule_ends_s04_48_test.dart`,
  `app/test/core/domain/reminders/schedule_ends_round18_qa_test.dart`,
  `app/test/core/domain/reminders/schedule_ends_s04_41_test.dart`, and
  this note.

**QA (round 29, 2026-12-05, on `ea0714b`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 29: S04-48, S04-49,
D04-16 and D04-17"); all five criteria pass, no defect. `hasPracticeFrom`
and `hasPracticesFrom` share `_hasPracticeFrom`, which is S04-41's
segments with the test applied per practice. QA's independent seeded
check (200 plans with drafts, versions never in effect or ending before
they start, practices from shared keys with years inside and outside
their plan's, at every version's first day and the day before, its last
day and the day after, and the Dec 31 and Jan 1 around its end year)
found `remindersCouldCome` for one practice chore exactly equal to
"`planOn` gives its key on some day from today", so the rule never says
no when a reminder will come. QA's pinned cases: today on a version's
first day counts and the day after its last doesn't; a practice limited
to a year its plan doesn't cover never counts; a key in no version
doesn't, beside a current plan too; a chore counts by its own property's
plans only. QA's probe (the plan-wide `hasPracticesFrom` instead of the
key, on a copy of `app/`): three of QA's tests fail. QA agrees with
reading 1: the changed `S04-41 AC2` test still checks what S04-41 asked,
adjusted only by O48; its last check is now false with or without "Only
the monthly plan notification", which no fixture can avoid and other
tests cover (observation 121). Reading 2 holds: "in the plan" may say yes
when nothing comes within the horizon (a practice limited to 2031 plans
the last notification alone; observation 122), never no when one will.
QA added 7 unit tests in
`app/test/core/domain/reminders/schedule_ends_s04_48_round29_qa_test.dart`.

### S04-49 The owner box's hint is easy to read, and its guard row is its own

Status: Done
Traces: NFR-5 (high contrast, readable outdoors), S04-44 AC1 and AC9, S04-43 AC5 (a guard row's `shows`); v0.4.0 observations 89 and 91 (added on 2026-12-05)

Added on 2026-12-05 from v0.4.0 observations 89 and 91. Under an owner
card's disabled box, "Type the property's address above first." is the
tile's subtitle, so it is drawn in the disabled color with the label:
about 2.7:1 in the light theme and 3.6:1 in the dark against the card.
WCAG exempts an inactive control's own text, and `textContrastGuideline`
skips it, but this line is the only one that says what to do. And
S04-43's guard row for the checked box finds any checked
`CheckboxListTile`, which the plan wizard's activities step also shows.

As a landowner adding an owner before typing the ranch's address, I want
the line under the grayed-out box to be easy to read outdoors, so that I
know what to do first.

**Acceptance criteria**

1. Given an owner card's box disabled because the property's physical
   address is empty (S04-44 AC1), then "Type the property's address
   above first." is drawn in the theme's helper-text color
   (`onSurfaceVariant`), not the disabled color, with at least 4.5:1
   contrast against the card in the light and dark themes. The box and
   its label still show as disabled. A test measures the hint's color
   against the card's in both themes. [widget]
2. Given that box, then a screen reader still hears one node with the
   label, the hint, unchecked and disabled (S04-44 AC1), and a double tap
   changes nothing. Given the box checked over an empty physical address,
   then the hint shows as built (S04-44's reading 1), in the same color.
   [widget]
3. Given S04-44's tests, then each passes unchanged, AC9's at 320 dp with
   2.0x text in both themes, checked and disabled, included (no overflow,
   the row at least 48 dp, `androidTapTargetGuideline` and
   `textContrastGuideline`). QA's `QA S04-44 AC1 (as built, observation
   89): …` tests (`app/test/features/properties/owner_at_property_round23_qa_test.dart`)
   change to expect at least 4.5:1, with a dated note naming observation
   89. [widget]
4. Given S04-43's guard row "Edit property with an owner card's box
   checked" (`app/test/support/system_bar_surfaces.dart`), then its
   `shows` finds the box by its key (`ValueKey('owner-at-property')`)
   with the box checked, not any checked `CheckboxListTile`. A probe: the
   row's `shows` finds nothing on the plan wizard's activities step with
   its checked tiles. The guard's views for the row pass. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/properties/owner_cards.dart`
  (`_AtPropertyBox`), the guard row, QA's round 23 test, and a new test.
- **One way** (observation 89): give the subtitle's `Text` its own style
  with `onSurfaceVariant`, which wins over the tile's disabled text
  style, or draw the hint as a line under the tile with the box's
  semantics kept as one node (AC2). Either keeps the text, the box's row
  height and S04-44's behavior.
- The owner's phone check of the hint in daylight ("Build order", round
  23's step 3) is made on this build.
- No text, schema, stored name, route or package change.

**Defects fixed in this batch** (S04-48 and S04-49's; added on 2026-12-05
from QA round 27). Both are minor and older than S04-47, so neither has a
story, and no criterion of S04-48 or S04-49 changes. Each is fixed when
QA's skipped test passes unskipped.

- **D04-16** (S03-15 AC16 with S03-16 AC5): a camera photo still being
  prepared at "Discard", whose gallery copy was refused or failed, shows
  "The photo was added, but it couldn't be saved to the phone's gallery.
  It's kept in the app." (or, refused, "The photo was added, but it
  wasn't saved …") on the screen under the closed form, though the photo
  is deleted. **Expected:** the photo is deleted and nothing is written,
  as today, and no message says it was added or kept in the app.
  **File:** `app/lib/features/log/entry_form_screen.dart` (`_addPhotos`):
  pass `addPhotos` an `onPrepared` that returns
  `PreparedOutcome.notStored(const [])` once the form's new photos were
  discarded (`_discarding`) or the form has gone (not `mounted`), and
  `PreparedOutcome()` otherwise, as the feature sheet does since S04-36
  and S04-39. It reads only the state's own fields, never `ref` or
  `context` (S04-26 AC4). A photo that reaches the form still gets its
  gallery message once, so S04-39 AC6's outcome holds and its tests pass
  unchanged, though the form now passes an `onPrepared`. The intake's own
  failure lines and the location notice still show (observation 112: no
  change). **Tests:** unskip QA's `QA S04-47 D04-16: a camera photo ready
  after "Discard" closed the form is deleted, and no message says it was
  added or kept in the app` (`app/test/features/log/s04_47_round27_qa_test.dart`)
  and delete its "(as built)" twin; add the same with the gallery copy
  refused.
- **D04-17** (S03-12 AC7, S03-11, S04-34 AC4 and AC7): when another
  property becomes current while a sheet's delete writes, the Map tab
  pops the sheet; if the write ends while the sheet is still animating
  away, the sheet's own `pop` pops the Map tab's page instead (in a debug
  build, go_router's "You have popped the last page off of the stack").
  **Expected:** no exception, the Map tab stays on the new property's
  map, no edit opens, and the delete is stored. **Files:**
  `app/lib/features/map/boundary_sheet.dart` (`_delete`: `if (mounted)
  Navigator.of(context).pop(BoundarySheetResult.deleted);`) and
  `app/lib/features/map/feature_sheet.dart` (`_delete`, about line 408:
  `if (mounted) Navigator.of(context).pop();`): pop only while the
  sheet's route is current (`ModalRoute.of(context)?.isCurrent == true`),
  as the boundary sheet's close for a boundary deleted elsewhere already
  does. Check the two sheets' other pops that can run after an await (for
  example the feature sheet's `_close`), guard them the same way, and
  name them in the handoff. **Tests:** unskip QA's `QA D04-14 (the deleted
  branch): the same, with the write ending while the sheet is still
  closing: …` (`app/test/features/map/d04_14_retest_round27_qa_test.dart`),
  and add its twin for the feature sheet's "Delete". S04-34 AC4's and
  AC7's tests pass unchanged.

**Handoff (developer)**

Built on 2026-12-05 on `573e27c`, in one batch with S04-48 (built first)
and the fixes for D04-16 and D04-17. AC1 to AC4 have tests. No text,
schema, stored name, route or package change. S04-45's files, S04-35,
S04-50 and D04-15 weren't touched.

*What changed*

- `app/lib/features/properties/owner_cards.dart` (`_AtPropertyBox`): the
  subtitle "Type the property's address above first." is a `Text` with its
  own style, `color: colorScheme.onSurfaceVariant`, which wins over the
  tile's disabled text style (the notes' first way). The tile, its
  `enabled`, its label, its row height and its semantics are unchanged; the
  doc comment says the hint keeps that color while the box is disabled.
- `app/test/support/system_bar_surfaces.dart`: the row "Edit property with
  an owner card's box checked" finds a `CheckboxListTile` whose key is
  `ValueKey('owner-at-property')` and whose value is true, not any checked
  `CheckboxListTile` (AC4, observation 91), with a dated comment.

*Tests*

- New `app/test/features/properties/owner_at_property_s04_49_test.dart`, 7
  widget tests:
  - AC1, light and dark: on Add property with a new owner card, the hint's
    `RichText` color is the theme's `onSurfaceVariant`, opaque, with at
    least 4.5:1 against the card's color (WCAG's ratio, measured as QA's
    round 23 test does); the label keeps the disabled color (alpha under
    0.5, not the hint's), and the checkbox's `onChanged` is null.
  - AC2: one semantics node with the label and the hint, unchecked,
    disabled and with no tap action; the label's and the hint's texts give
    that same node; two taps change nothing (unchecked, disabled, the card's
    street still empty). And, light and dark: a box checked over a physical
    address then cleared shows the hint (S04-44's reading 1) in
    `onSurfaceVariant`, at 4.5:1 or more.
  - AC4: the row opens Edit property and its `shows` finds exactly the
    checked box by its key; the probe: on the Edit plan wizard's step 3
    (activities), where the old finder finds checked tiles, the row's
    `shows` finds nothing.
- Changed (AC3), with a dated note naming observation 89:
  `app/test/features/properties/owner_at_property_round23_qa_test.dart`,
  the two `QA S04-44 AC1 (as built, observation 89): …` tests (light and
  dark) now expect the hint opaque, equal to `onSurfaceVariant`, at 4.5:1
  or more, with the box still disabled; `textContrastGuideline` still
  passes. Their group and test names keep the old text and add "changed
  by S04-49".
- Unchanged and passing (AC3): every S04-44 test in
  `app/test/features/properties/owner_at_property_test.dart`, AC9's four
  at 320 dp with 2.0x text in both themes (checked and disabled) included;
  the guard's four views of the row (`system_bar_guard_test.dart`), QA's
  round 23 navigation bar test of the row, and the scan
  (`test/core/system_bar_scan_test.dart`, 9 passed).
- **Probes:** with the subtitle back to a plain `Text`, the two AC1 tests
  and QA's two changed tests fail (the AC2 checked case passes, since an
  enabled tile already draws its subtitle in `onSurfaceVariant`). With the
  row's key check taken out, the AC4 probe fails. Each was restored.

**Defects fixed in this batch**

- **D04-16: fixed.** `app/lib/features/log/entry_form_screen.dart`
  (`_addPhotos`): `addPhotos` gets an `onPrepared` that returns
  `PreparedOutcome.notStored([])` when the form has gone (`!mounted`) or its
  new photos were discarded (`_discarding`), and `PreparedOutcome()`
  otherwise. It reads only the state's own fields, never `ref` or `context`
  (S04-26 AC4). So the gallery copy messages are left out for a photo
  deleted by "Discard"; a photo that reaches the form still gets its
  gallery message once (S04-39 AC6's tests pass unchanged). The intake's
  own failure lines and the location notice still show (observation 112).
  Tests in `app/test/features/log/s04_47_round27_qa_test.dart`: QA's `QA
  S04-47 D04-16: a camera photo ready after "Discard" closed the form is
  deleted, and no message says it was added or kept in the app` is
  unskipped, its "(as built)" twin deleted, and a twin with the gallery
  copy refused added (`discardBeforeReady` takes `refused`); the file's
  header notes the fix, dated. Probe: with `onPrepared` always returning
  `PreparedOutcome()`, both fail.
- **D04-17: fixed.** The sheets pop only while their route is current
  (`ModalRoute.of(context)?.isCurrent == true`), as the boundary sheet's
  close for a boundary deleted elsewhere already did:
  - `app/lib/features/map/boundary_sheet.dart`, `_delete`'s pop after the
    write.
  - `app/lib/features/map/feature_sheet.dart`, `_delete`'s pop after the
    write, and `_close`, which the post-frame close for a feature deleted
    elsewhere calls (it now returns without setting `_closing` when the
    route isn't current; "Move" and "Edit shape" call it from a tap, when
    it is).
  - The sheets' other pops don't run after an await: the dialogs' buttons
    pop their own dialogs, and "Edit shape" on the boundary sheet pops from
    its tap. `useBoundaryAcres` and the feature sheet's "Log work here",
    "Edit" and photo viewer await but don't pop.
  Tests in `app/test/features/map/d04_14_retest_round27_qa_test.dart`:
  QA's `QA D04-14 (the deleted branch): the same, with the write ending
  while the sheet is still closing: …` is unskipped; added `D04-17: the
  feature sheet's "Delete" write ending while the sheet is still closing:
  …` (a `FeatureService` whose `softDelete` is held) and `D04-17: the
  feature deleted elsewhere while its sheet is still closing: the sheet's
  own close doesn't pop the Map tab's page`. `_ranches` takes `extra`
  overrides for them (the existing tests pass none). Probes: without the
  `_delete` guards, the boundary and the feature "Delete" tests fail with
  go_router's "popped the last page" assertion; without `_close`'s guard,
  the "deleted elsewhere" test fails. S04-34 AC4's and AC7's tests pass
  unchanged.

*Readings taken*

- AC1's "the box and its label still show as disabled" is read as the
  label keeping the tile's disabled color and the checkbox having no
  `onChanged`; only the hint's color changes.
- AC2's "double tap" is checked as the node having no tap action and two
  taps changing nothing (a widget test has no screen reader).
- D04-17: when the feature sheet's route isn't current, `_close` does
  nothing and leaves `_closing` false; the route is then already closing.

*For QA*

- The owner's phone check of the hint in daylight (round 23's step 3) is
  made on this build: Add property, "Add owner", read the gray line under
  the grayed-out box in light and dark themes.
- Checks for the batch (S04-48, S04-49, D04-16, D04-17): `flutter
  analyze` reports no issues; the full `flutter test` passed, 8,122 tests
  with 13 skipped and none failing, run in 5 folder groups, two at a time
  with `-j 2` (test/core/data and domain: 3,306 and 1 skipped, 331 s; the
  rest of test/core: 1,015 and 7, 172 s; test/features/map: 1,553 and 2,
  628 s; the other features: 1,774 and 1, 1,076 s; test/drift and the
  top-level files: 474 and 2, 138 s; about 39 minutes of runs). The
  tile store's "(race, as built)" test passed in its group. `build_runner`
  leaves the tree clean. Formatted only the files changed.
  `test/core/system_bar_scan_test.dart` and the guard's row pass.
- Files: S04-49: `app/lib/features/properties/owner_cards.dart`,
  `app/test/support/system_bar_surfaces.dart`,
  `app/test/features/properties/owner_at_property_s04_49_test.dart`,
  `app/test/features/properties/owner_at_property_round23_qa_test.dart`.
  D04-16: `app/lib/features/log/entry_form_screen.dart`,
  `app/test/features/log/s04_47_round27_qa_test.dart`. D04-17:
  `app/lib/features/map/boundary_sheet.dart`,
  `app/lib/features/map/feature_sheet.dart`,
  `app/test/features/map/d04_14_retest_round27_qa_test.dart`. And this
  note.

**QA (round 29, 2026-12-05, on `ea0714b`)**

Done (`docs/qa/sprint-04-v0.4.0-report.md`, "Round 29: S04-48, S04-49,
D04-16 and D04-17"); all four criteria pass, no defect. The hint is drawn
in `onSurfaceVariant`: QA measured 8.87:1 against the card in the light
theme and 10.97:1 in the dark (the label stays disabled, at 2.66:1 and
3.63:1); one semantics node as before; S04-44's tests are unchanged and
pass, AC9's at 320 dp with 2.0x text included; QA's two round 23 tests
changed as asked. The guard row finds the box by its key only while it is
checked: QA's tests find nothing for the keyed box unchecked (disabled on
Add property, enabled on Edit property) and the box once ticked; the
developer's probe on the plan wizard's activities step finds nothing. The
daylight check stays a phone step (the report's "The owner's phone steps
(round 29)"). QA added 2 widget tests in
`app/test/features/properties/owner_at_property_round29_qa_test.dart`.

**D04-16 is fixed** (retested): QA's test is unskipped and passes, its
"(as built)" twin is gone, the twin with the gallery copy refused passes,
and QA's probe (`onPrepared` always "stored") fails both; S04-39 AC6's
tests are unchanged and pass. **D04-17 is fixed** (retested): QA's round
27 test is unskipped and passes, the developer's two feature sheet twins
pass, and QA's probe without `_close`'s check fails the developer's
"deleted elsewhere" twin and QA's new test. Reading 5: forms, the photo
viewer and dialogs open on the root navigator, so a sheet closes under
them at once; the "Add photos" sheet is the one route above a sheet in its
own navigator, and once it closes, the sheet of a feature deleted
elsewhere closes on its own (QA's test; before the fix the close popped
the "Add photos" sheet instead and left the feature's sheet open). No
other pop in the map's sheets runs after an await unguarded. One narrow
case stays open, empty, until Back: the sheet's own "Delete" with "Add
photos" opened during its write (observation 120, trivial, not a
regression). QA added 6 widget tests in
`app/test/features/map/d04_17_retest_round29_qa_test.dart`.

### S04-50 The overview fits again when the offline banner comes after its fit (optional)

Status: Done (QA round 31 of v0.4.0; D04-18 fixed in S04-35's batch)
Traces: MAP-14, NFR-2 (offline), S04-15 AC7 (what moves the camera: one case added) and AC8 (the banner), S04-46 AC3 and AC4 (AC4 changed for this one case); v0.4.0 observation 104 (added on 2026-12-05)

Added on 2026-12-05 from v0.4.0 observation 104. S04-46 counts the status
cards in the overview's fit, but only the cards laid out when the fit is
made. Opened with no signal, the network check (S02-4) usually answers
after the first fit, so the offline banner comes afterwards and, as
S04-46 AC4 says, the camera doesn't move. QA measured at 1.0x on 360 x
640 dp: the status cards then end 220 dp into the map while the top
marker's box starts at 168 dp, so its disc is under the banner and a tap
there reaches the cards. "Show all properties" puts it right. The same
happens when tiles start failing after the overview opens.

As a landowner opening "All properties" at the ranch with no signal, I
want every marker clear of the offline banner, so that I can tap the one
nearest the top without first tapping "Show all properties".

**Acceptance criteria**

1. Given the overview whose last fit (a move of S04-15 AC7's list, with
   S04-46's top padding) was made with no offline banner, when the banner
   shows and the camera is still where that fit put it (no pan, pinch,
   double tap, "+" or "−" since), then the camera makes one move: the same
   fit (the same bounds; after a group's "Zoom in", that group's) with
   the top padding for the status cards as laid out with the banner
   (S04-46 AC1). An `OverviewCenter` (every point at one place) doesn't
   move; `keepCenterClear` keeps it clear, as today. [widget, fake
   surface]
2. Given the camera moved by the user since the last fit, or the last fit
   made while the banner showed, when the banner shows, then the camera
   doesn't move. The banner going, the "Not on the map" card coming or
   going, and the text size changing move nothing (S04-46 AC4, otherwise
   unchanged). So the banner going and coming back over the same fit
   moves nothing the second time. [widget, fake surface]
3. Given QA's case on the real surface (S04-46 AC5's: 360 x 640 dp,
   Roboto, two properties placed and one not) at 1.0x, 1.3x and 2.0x,
   when the network check answers "offline" after the first fit, then
   once the banner shows each placed property's marker (its drawn box)
   lies wholly below the status cards' bottom edge, and a tap on each
   marker's disc opens its sheet; no exception. With every property
   placed (no card), the same holds below the banner. QA's `…
   (observation 104, as built)` test
   (`app/test/features/map/overview_fit_round26_qa_test.dart`) changes to
   expect this, with a dated note naming observation 104. [widget]
4. Given S04-46 AC4's test that the banner showing and going moves
   nothing (`app/test/features/map/overview_fit_cards_test.dart`), then it
   changes to show the banner after a pan (no move), with a dated note
   naming observation 104, and a new case shows the banner with the
   camera still at the fit (one move). S04-15's, S04-16's and S04-46's
   other camera tests pass unchanged. [widget]

**Notes for the developer**

- **Files:** `app/lib/features/map/overview_map.dart` and its tests;
  `app/test/support/fake_map_surface.dart` only if the fake can't report
  a user's camera change. Not the surfaces' fits, `map_overlays.dart` or
  `core/domain/`.
- **"Where the last fit put it":** for example, keep the camera the
  surface reports once the overview's own move has been applied, and
  compare it with the camera when the banner shows (center and zoom,
  within a small tolerance); or clear a flag on any camera change the
  overview didn't ask for. Keep, with the fit, whether the banner was
  laid out when `_moveNow` measured.
- The move goes through `_move` (after layout), so it reads the cards as
  laid out with the banner, as every overview fit does since S04-46.
- **Not chosen:** holding the first fit until the network check answers.
  It would hold the map back each time the overview opens, online too,
  and the check's time on a phone isn't known.
- **Optional:** if it isn't `Done` when the rest of v0.4.0 is, it moves
  to the next release; nothing depends on it. The owner sees it in the
  phone check of S04-17 AC10 with S04-46's checks (airplane mode) and may
  want a view on the camera moving once by itself.
- No text, schema, stored name, route or package change. No new surface,
  so S04-43's guard list is unchanged.

**Handoff (developer, 2026-12-05)**

On `8ab8e53`, alone in its batch (S04-48 and S04-49 were built at the
same time by another developer; none of their files is touched). No
text, schema, stored name, route or package change; nothing is stored.
No new surface, so S04-43's guard list is unchanged. Not touched: the
surfaces' fits, `map_overlays.dart`, `core/domain/`,
`app/test/support/fake_map_surface.dart` (the fake can already report a
user's camera change: its camera's `onChanged`).

*What changed* (`app/lib/features/map/overview_map.dart` only)

- The overview keeps its last fit (`_LastFit`): the start (every placed
  property's, or a group's after its "Zoom in"), the move made, whether
  the offline banner was laid out when the move measured the status
  cards (`_bannerShown`, set by each build; the move is made after that
  build's layout), the camera the move put the map at, and whether the
  camera has moved since. Every overview move records it: `_moveNow`
  (after layout) and `_move`'s one direct move (no card, before the
  surface is on screen: no banner, so it counts none).
- "Where the last fit put it" (`_noteCamera`, called from the camera
  listener and after each move): the first camera the controller gives
  once the fit is applied (no move pending) is noted; any later camera
  that differs (the center, which `GeoPoint` holds to a millionth of a
  degree, or the zoom by more than 1e-6) marks the fit as moved by the
  user. The flag sticks, so "+" then "−", or a pan and back, still count
  as moved. On the real surface flutter_map's own start-fit report comes
  before `attach`, while the controller has no view, so it is ignored.
- The one added case (AC1): in build, when the banner shows, the last
  fit didn't count it, the camera hasn't moved since, no fit is already
  waiting for this frame's layout (that one counts the banner) and the
  start is an `OverviewFit`, the same start goes through `_move` (after
  layout, so it measures the cards with the banner). In `_moveNow` the
  move is dropped if another fit was made or the user moved the camera
  in the meantime. An `OverviewCenter` never moves (`keepCenterClear`).
- Once made, the new fit counted the banner, so the banner going and
  coming back moves nothing (AC2). The card and the text size never
  trigger anything: only the banner does, and only against a fit that
  didn't count it.
- The class's doc comment names the added case.

*Tests* (new ones named `S04-50 ACn: …`)

- New `app/test/features/map/overview_fit_banner_test.dart` (28 widget
  tests):
  - AC1, fake surface: tiles failing after the first fit (one move: the
    same bounds and deepest zoom, the top padding for the card and the
    banner as laid out); the network check answering "offline" late at
    1.0x, 1.3x and 2.0x; with every property placed (the first move has
    no top padding; the second's is the banner's bottom + 72); after a
    pan and then "Show all properties"; after a group's "Zoom in" (that
    group's bounds, not every property's); every property at one point
    (a center: no move, the center still clear of the cards); the cap
    case (below); the banner and "Show all properties" in the same frame
    (one move, counting the banner).
  - AC2, fake surface: after a pan, a pinch, a double tap (a camera
    change the overview didn't ask for), "+", "−", "+" then "−" (back at
    the fit's zoom), and a pan and back, the banner moves nothing and the
    next "Show all properties" counts it (7 tests); after "Show all
    properties" made with the banner showing, the banner going and coming
    back moves nothing; opened offline, one move counting the banner and
    nothing when it goes and comes back; after the banner's one move, the
    banner going and coming back, the card coming and 2.0x text move
    nothing; with no banner, the card coming and going and the text size
    move nothing.
  - AC3, real surface (flutter_map), 360 x 640 dp, Roboto, at 1.0x, 1.3x
    and 2.0x: Dalhart and Amarillo placed and one not, the check answering
    "offline" after the first fit: each marker's box wholly below the
    status column, a tap on each disc opens its sheet, no exception; the
    same with every property placed (no card), below the banner. And a
    real-surface AC2 case: a drag after the fit, then the banner: the
    markers stay where the drag left them.
- `app/test/features/map/overview_fit_cards_test.dart` (AC4): S04-46
  AC4's test now pans before the banner shows (no move), with a dated
  note naming observation 104; its other steps are unchanged. New case
  `S04-50 AC4: the offline banner showing with the camera still at the
  fit makes one move…`.
- `app/test/features/map/overview_fit_round26_qa_test.dart` (AC3): QA's
  `(observation 104, as built)` test is now `(observation 104, changed
  for S04-50 AC3)`, with a dated note: once the banner shows, Dalhart's
  box is below the status cards, a tap on its disc doesn't reach them and
  opens its sheet; the "Show all properties" step after it is unchanged.
- No other test changed. S04-15's, S04-16's and S04-46's other camera
  tests pass as they were.
- Probes (each broken, tests seen failing, then restored): the user's
  move never noted, so the banner always fits again (the key rule: 9
  fail, the 7 fake AC2 user-move tests, the changed S04-46 AC4 test and
  the real-surface drag test); the added case taken out (16 fail,
  including QA's changed test).

*Results* (from `app/`, on the final code): `dart run build_runner build
--delete-conflicting-outputs` leaves the tree clean (only the four files
above and the sprint file change); `flutter analyze`: no issues; the
changed and new files are formatted with `dart format`. `flutter test`:
8137 passed, 15 skipped, 0 failed, in seven groups, at most two at a
time (another developer was running tests too): `test/core` without
`map` (9:00; 3834 passed, 8 skipped), `test/core/map` (1:22; 478; the
tile store's "(race, as built)" test passed), `test/features/map`'s
first 43 entries with `drawing/` (6:47; 683, 1 skipped) and its other 43
(6:42; 902, 2 skipped), `forms`, `home`, `import`, `links`, `log` and the
two files in `test/features` (16:04; 798, 2 skipped), `plan`,
`properties`, `schedule` and `settings` (18:12; 968), and `test/drift`,
`test/support` and the files directly in `test/` (4:20; 474, 2
skipped). 62:27 of group time. The 29 new tests are 28 in the new file
and 1 in `overview_fit_cards_test.dart`.

*Measured* (360 x 640 dp, Roboto, real surface, the check answering
late): the status cards end 220 dp into the map at 1.0x, 1.3x and 2.0x
(`keepCenterClear`'s limit), and Dalhart's box top is at 276 dp after
the banner's move (220 + 72 − 16), as after "Show all properties" in
S04-46 AC5. QA's 168 dp before it is gone.

*Readings*

- **The cap.** When the top padding was already at its cap (S04-46 AC1;
  for example 640 x 360 dp at 2.0x, where the card alone reaches it),
  the fit counting the banner is the same move, so it isn't sent again:
  the camera is already there. The fit is then counted as having the
  banner. Tested ("on 640 x 360 dp at 2.0x…": one move in all). I read
  AC1's "one move" as "where the move would change the camera"; if QA
  reads it as a move sent every time, the check `move == again.move` in
  `_moveNow` is the only thing to remove.
- **"Moved by the user"** is any camera the surface reports, after the
  fit's own, that differs from it. A camera change the overview didn't
  ask for and that changes nothing (flutter_map reporting the same
  camera, for example on a resize, which keeps the center and zoom) is
  not a move.
- **Banner before the surface attaches.** With the fake surface, opened
  with the check answering "offline" at once, the answer comes after the
  measuring frame's fit but before the surface attaches: the fit made
  again replaces the waiting one, so the camera still makes one move,
  counting the banner. On the real surface flutter_map would then apply
  the first fit as its start for a frame and the second on `attach`
  (D04-15's kind of first frame, not new).

*For QA*

- The phone check (S04-17 AC10's airplane-mode step, observation 104's
  step 4): opened with no signal, the map should settle once, then move
  once more when the banner shows, a small step down from the top. The
  owner may want a view on the camera moving by itself (the story's
  notes).
- Tiles failing after a pan: no move (as the drag test shows on the real
  surface).

**QA (round 30, 2026-12-05, on `8af46de`)**

Failed QA: D04-18 (major for this story; not a regression)
(`docs/qa/sprint-04-v0.4.0-report.md`, "Round 30: S04-50"). AC1, AC2 and
AC4 pass; AC3 fails in one timing, the one the developer's reading 2
describes. Opened offline on the real surface with the network check
answering after the measuring frame's fit but before the frame that
builds the surface, the fit made again for the banner replaces the
waiting move and is applied when the surface attaches, and then
flutter_map's own start fit (`initialCameraFit`, applied in a post-frame
callback after `onMapReady`) puts the camera back at the card's fit: at
1.0x Dalhart's box top is at 168 dp and at 1.3x at 170 dp, under the
cards ending at 220 dp (2.0x passes), and `_noteCamera` takes the move
as the user's, so nothing corrects it. The fake surface doesn't model
that start fit, so the developer's "opened offline" test passes. The fix
belongs in the surface's start or in holding the overview's fit until
the surface attaches; S04-35's D04-15 fix may remove it if it stops
passing `initialCameraFit` (rerun QA's skipped tests on its merge). When
the check answers after the surface is up (the developer's AC3 tests),
every marker is below the cards at 1.0x, 1.3x and 2.0x (Dalhart at
276 dp). The rest holds: flutter_map reports no camera of its own after
a fit (idle, at 360 x 640 and 640 x 360 dp, three text sizes) and a
rotation reports none; a pan in the banner's frame, a zoom 2e-6 off or a
center a millionth of a degree off counts as the user's, smaller
differences don't; the banner flickering, the card, a placed property's
removal or the text size in the banner's frame give one move; reading 1
(the cap) is consistent with AC1; D21 holds; the changed S04-46 AC4 and
round 26 tests still check what they did, with dated notes. Observations
123 to 126 (the fake's start, a move under an open sheet, landscape at
the cap, `_fitsWaiting` never deciding). QA added 26 tests (23 run, 3
skipped for D04-18) in
`app/test/features/map/overview_fit_banner_round30_qa_test.dart`.

**QA (round 31, 2026-12-05, on `f4e6bd4`)**

Done. D04-18 is fixed by S04-35's batch (`flutter_map_surface.dart`
starts at the move waiting when it is first laid out and passes no
`initialCameraFit`, so nothing undoes the move applied on attach). All
four criteria pass again (`docs/qa/sprint-04-v0.4.0-report.md`, "Round
31: S04-35, D04-15, D04-18 and S04-50"): QA's three `QA D04-18: at …x …`
tests (round 30, now unskipped) and QA's new round 31 tests on the real
surface, opened offline with the check answering at once, at 1.0x, 1.3x
and 2.0x on 360 x 640 dp: the status cards end 220 dp into the map and
Dalhart's box top is at 276 dp at each size, as when the check answers
later, and the camera is where "Show all properties" puts it; with every
property placed (no card), each marker is below the banner and its disc
opens its sheet; on 640 x 360 dp, nothing moves after "Show all
properties". The developer's AC1, AC2 and AC4 tests and AC3's
real-surface tests pass unchanged. The round 30 file's two "(as built)"
twins are deleted with a dated note; its "(fake vs real, as built)" test
still holds (the surface starts at the card's fit for one frame; its
tiles all lie within the view it ends at, observation 127). The phone
step stays with S04-17 AC10's airplane-mode check (round 30's steps 1 to
6).

### Out of scope for v0.4.0

What a reader might expect here, and where it goes instead.

| Item | Requirement IDs | When |
| --- | --- | --- |
| The Drive sharing spike (S03-27), the sync design pass, sign-in, Drive sync, members, roles and invites | USR-3 to USR-7, SYN-2 to SYN-11 | After the owner's Google Cloud setup (Q96) and the architect's sync design pass (O6, "Planned so far") |
| The import wizard once its property is deleted (carried-over item 9) | IMP-1, SYN-4 | With sync |
| Tapping the picker's current tile with no write; a soft-deleted icon choice coming back (triage R6.1, R6.2) | MAP-13, SYN-4 | With sync |
| `OpensForProperty` selecting again for a second link (triage R6.4) | USR-2, D25 | When a link from outside the app opens `/map?propertyId=`, or properties can be deleted |
| "A hole must be inside its part" and "parts can't overlap" as shape problems (carried-over item 11); with them, a reason under "Can't be measured" for a part with no area left (v0.4.0 observation 13) | MAP-7 | The sprint that builds MAP-7's import (Next); S04-28 does "never a negative acreage" now |
| Changes arriving from another phone under an open form; drafts of a form | SYN-4 | The sync design pass; D31 keeps no drafts |
| Background rescheduling of reminders (workmanager), which replaces the last notification, and so also sends the reminders the 400-notification cap leaves for the last notification's day (v0.4.0 observation 8) | SCH-8, NFR-8 | With sync (O22) |
| County lines on a property's own map | MAP-14, D34 | Not planned (O44). The Census file's terms keep it to small scales (D39); it would need the Bureau's full-detail TIGER/Line lines, cut the same way, with the coast from elsewhere (overview design 10.10) |
| County lines from the Bureau's full-detail TIGER/Line file, to show them closer in | MAP-14, D39 | Only if the owner wants the lines closer in for good (overview design 10.12, question 3; O51 keeps the Bureau's scale). Showing this file to `maxZoom` 12.5 would be one number in the cut-out, past the Bureau's stated scale (D39) |
| Working out a property's county from the map (for example advice for O16's additional counties or O17's accounts) | CAD-1, D39 | Not from the Census file: its terms rule it out (overview design 10.9, 10.10). A later feature starts from a file that allows it |
| Other reference lines (roads, rivers, ecoregions) | MAP-14 | Later, if asked; the "Map layers" sheet (S04-45) is where they would go (D30) |
| Changes to the map by year: features moved from one year to another (the owner's question, 2026-12-04) | MAP (the design traces it) | v0.5.0, before Drive sync (O49, O50; `docs/design/map-history.md`, D35 to D38), with Sprint 5's stories |
| Saving the wide view's imagery for use with no signal (Q178) | MAP-11, MAP-14 | Later; the tile store and the planner already take any bounds |
| Drawing each property's boundary on the overview; marking the current property among the markers; a second way in (such as "Show on map" on the Properties tab); starting "Place on map" where the overview's camera is | MAP-14 | Later, when asked (overview design 9) |
| The property map's empty start fitting `texasBounds` instead of `texasZoom` (finding V6) | MAP-1 | Later; one line |
| A sign that the map's status cards scroll when they're cut. While the map's center is kept clear (the property map's tools, D03-140, and the overview always, S04-16), the cards get 212 dp on a 360 x 640 dp phone, so the offline banner's end is a scroll away at every text size, with nothing to show it (QA round 21, with v0.4.0 observation 79) | MAP-1, MAP-14 | Later: the next pass on the map's overlays, for both maps at once (`MapOverlays`). The owner's phone check (S04-15 AC12) can say whether it is needed sooner |
| "Go to my location"'s failure messages after the Map tab is left: checking `_showing`, as the three requests that show "Finding your position…" do (v0.4.0 observation 2) | MAP-3 | Later: the next change to the property map's location requests, after MAP-14's stories |
| A bound on S04-28's lobe split before crossed shapes can arrive: no measuring in `featureLocation` for a one-part area, and the absolute shoelace sum past some number of crossings (v0.4.0 observation 12) | MAP-7, SYN-4 | The first sprint that brings shapes from outside the drawing tools (MAP-7's import or sync), as one of its criteria |
| Saved imagery: watching the boundary while a save runs, so "Save imagery for offline use" isn't disabled for a frame when it ends (v0.4.0 observation 23); checking a JPEG's end marker, or a save reading the tiles it counts as stored (observation 24) | MAP-11 | Later, with the saved imagery's next change (for example Q178's save for the overview) |
| A feature opened from an entry centered in the part of the map above its sheet (S03-10 AC9; v0.4.0 observation 27) | MAP-5 | Later: the map's next pass on the camera |
| How a feature restore numbers the photo rows that v0.3.x stored live on a deleted feature, at positions beside the photos deleted with it (S04-36 notes; v0.4.0 observation 39) | PHO-1, D3 | When a deleted feature can be restored (the app has no feature restore yet) |
| How a row inserted and then soft-deleted in one transaction (S04-36's photos) reaches the sync sink: an insert, then a delete (v0.4.0 observation 40) | SYN-4, D3 | The sync design pass (first row) |
| Repositories throwing a refusal type of their own, so that the screens' shared rule (`isWriteRefusal`) no longer takes `RangeError`, `IndexError` or a collection's "No element" `StateError`, which are bugs (v0.4.0 observation 100) | SYN-4, NFR-4 | The sync design pass (first row): sync brings most of the writes that can be refused, and its design names their errors. Until then such a bug in a write path shows "couldn't be saved", as S04-34's notes chose, and QA's unit test pins the rule |
| The county lines' generator (`tool/generate_reference_lines.dart`) taking the file's `version` from the cut-out, or as an argument, instead of always writing 1 (v0.4.0 observation 108) | MAP-14, D13 | The first refresh of the Census cut-out, which raises the version (D13) and changes S04-17 AC1's test with it |
| A pure "is a form busy?" query beside `FormGuards.refusesPush()`, which shows "Saving…" while it answers (v0.4.0 observation 111) | D31 | With the first caller that only wants to know, without dropping anything (sync, or a link from outside the app) |
| Not recommended, and not planned: "All properties" as a null current property or a stored setting; switching property on a marker's tap; a clustering package; grouping or labels inside the flutter_map layer; imagery tiles in the APK; a per-property marker picture or color; a hand-drawn outline of Texas; a background job for the last notification | — | — (overview design 9) |
| Removing the debug-only address check screen | — | Once the owner's S04-1 AC9 lookups are recorded (Q171) |
| Address suggestions as the user types, like Google Maps (type-ahead) | O24, D23 | Not planned: it needs Google's Places service with an API key and billing (Q186) |
| A stored "same as the property's address" link on an owner, which follows later changes made outside the property form | PLN-1 | Later, if asked: a schema change. S04-44 copies the address on the form instead |
| A lone State on the property's own physical address | PLN-1, S03-29 AC2 | Not planned: O39 is for owner cards only (S04-40's notes) |
| Everything in v0.3.1's out of scope table marked "Later" or "With the Play Store pass": framing the map point by acres; suggestions on Android 12 and earlier; a switch to turn suggestions off; "Go to my location" on "Place on map"; more types; roles for icons; the icon choices' extras; an iOS adapter | see that table | As that table says |

### Open questions for v0.4.0

Each has the assumption the developer uses until the owner answers.
Numbering continues from v0.3.1's (Q175). Q176 to Q180 are the architect's
questions 1 to 5 (overview design 7), and their assumptions are the
architect's recommendations. Q188 and Q189 are the county questions in
`docs/design/map-overview.md` (10.12), answered by the owner on
2026-12-05 (O44, O45); Q190 and Q191 come
from the triage of observations 50 to 75, and were answered the same day
(O47, O48). The county design's questions 3 (`maxZoom`) and 4 (D39) were
answered the same day too (O51, O52), so they have no number here. On
2026-12-05 no question is open, and neither the triage of observations
88 to 95 nor that of observations 96 to 114 raises one (Q192 is the next
number). Every one of Q176 to Q180 is
chosen to be reversible with no
data change.

| # | Question | Assumption |
| --- | --- | --- |
| Q176 | (owner away; assumption in use) On the overview, does tapping a property's marker show a small sheet first (name, county and acres, where the point came from, "Open map"), or switch to that property at once? | **A sheet first** (S04-15 AC4, D29). There is one current property for the whole app (D25), so a mis-tap would otherwise change the property Home and "Log work" use. It costs one more tap, and it is also how properties under one marker are told apart. If the owner prefers switching at once for a single property, only the tap handler changes. **Owner, 2026-12-04 (O36): agreed, a sheet first.** |
| Q177 | (owner away; assumption in use) County lines on the overview, as well as the outline of Texas? | **The outline only** for v0.4.0 (S04-17). County lines without names say little, and names need label placement. The data file takes them later, with no change to the parser or the scene. **Owner, 2026-12-04 (O37): county lines and names too, as an option the user turns on.** The architect designs it; MAP-14's stories are amended. *(2026-12-04: the design is in progress; S04-17 will likely change, and new stories follow the design.)* *(2026-12-05: S04-17, changed, and S04-45, from overview design 10 with the owner's O43 to O45, O51 and O52.)* |
| Q178 | (owner away; assumption in use) Imagery for the overview's wide view with no signal: save nothing extra, or add "Save imagery" for the overview? | **Nothing extra** (D30). With no signal the overview shows markers and names over the outline, and a wide view opened once with signal still shows. Saving the state's box (about 500 tiles) can be added later on the same tile store. **Owner, 2026-12-04 (O36): agreed, nothing extra.** |
| Q179 | Can the owner download the Census Bureau's states file at 1:20,000,000 (`cb_2023_us_state_20m.zip`, public domain) and send it to the main session? The cloud machine is refused by census.gov, as it was by usgs.gov (O23). | **Answered by the main session on 2026-12-04, no download needed:** Texas comes from Natural Earth's 1:50m states and provinces (public domain), read from its public GitHub repository (`nvkelso/natural-earth-vector`), and is saved in `docs/design/data/texas-outline-natural-earth-50m.json` (459 points, about 9 KB). About credits Natural Earth (S04-17 AC6). The owner may still prefer the Census file; swapping it is a data change only. **Owner, 2026-12-04 (O36): Natural Earth agreed.** *(2026-12-05: replaced by the Census Bureau's county file at 1:500,000, O45 and Q189; S04-17 removes the Natural Earth files from `docs/design/data/`, and About credits the Bureau.)* |
| Q180 | (owner away; assumption in use) Is the last notification (O22) sent when nothing is scheduled inside the 90 days, for example with reminders on and the next window five months away? | **Yes, on the 90th day,** because that is when a silent stop would lose a reminder. It isn't sent when no reminder could ever come: every reminder off, or no plan, chore or report due date (S04-20 AC2). **Owner, 2026-12-04 (O36): agreed.** |
| Q181 | (owner away) May stories build on the proposed decisions D28 to D31 before the owner accepts them? `docs/design/decisions.md` says that no story follows them until they are accepted. | **Answered by the main session on 2026-12-04: no.** `decisions.md`'s rule stands: v0.3.1's stories built on D22 to D27 only after the owner accepted them. So S04-12 to S04-19, S04-22 and S04-33 wait for the owner, and so do S04-25, S04-34 and S04-35 (see "While the owner is away"). The stories that don't follow D28 to D31 are built meanwhile. **Owner, 2026-12-04 (O36): D28 to D31 are accepted, so the waiting stories are built now.** |
| Q182 | (owner away; no assumption needed yet) S04-27 makes an owner card with only State "CO" ask for the owner's name. Once a name is typed, Save stores the owner with no mailing State, because S03-29 AC2 drops a State with no street, city or ZIP. Should an owner card keep a State typed on its own? | **Open, for the owner.** Built as S03-29 AC2 says (the State is dropped), and a test pins it. Recommended: keep it, since S04-27's story says nothing typed should vanish on Save. That is a change to S03-29 AC2 for owner cards only: a code change with no migration. **Owner, 2026-12-04 (O39): keep the State.** For owner cards only: S04-40. |
| Q183 | (owner away) The last notification (S04-20) comes every 90 days the app isn't opened while S04-20 AC2's conditions hold, even when no reminder could come. (a) A plan whose years are all over (say 2018 to 2020) counts as "a plan with practices" (v0.4.0 observation 6). (b) With "Only the monthly plan notification" and nothing but an enabled chore, the monthly notification has nothing to say (`monthlyPlanBody` needs a plan or a due date), yet the chore counts (v0.4.0 observation 7). Should AC2 count only what can still bring a reminder? | **Open, for the owner.** Built as S04-20 AC2 says (both count), and QA's tests pin it. **Recommended (owner away; recommended, not built):** yes to both. (a) A plan counts only when a saved version is in effect today or later. (b) Under "Only the monthly plan notification", an enabled chore doesn't count. That changes S04-20 AC2 and a line or two in `remindersCouldCome`, with nothing stored. **Owner, 2026-12-04 (O40): yes to both.** S04-41. |
| Q184 | (owner away) On Wi-Fi with no internet behind it, saving imagery takes about 200 s to stop: each hanging request waits the store's 20 s timeout, 2 at a time, until 20 have failed in a row (S04-24 AC2; v0.4.0 observation 19). In airplane mode, which S04-24 AC6 names, it stops in seconds. Should it stop within about a minute there too? | **Open, for the owner.** Built as S04-24 says, and QA's arithmetic test records it; "Stop" works meanwhile. **Recommended (owner away; recommended, not built):** yes, with a time limit beside the count: a save also stops with "Saving stopped: the connection was lost. Try again later." when 60 seconds pass with no answer at all (any answer, a tile or a 404, starts the 60 seconds again). The map's view keeps the 20 s timeout, and a slow connection that still answers isn't stopped. A shorter timeout for a save's requests (say 6 s) would also do it, but could stop a slow rural connection that still answers. One named constant and the loop in `imagery_downloader.dart`; nothing stored changes. **Owner, 2026-12-04 (O41): yes, as recommended.** S04-42, reusing S04-24's connection message. |
| Q185 | (owner away) CLAUDE.md's stack row for `analyzer` reads "Write-path scan in tests (dev only, D03-50)", but the package is now used by four test scans: the write-path scan, S04-37's scan of `accuracyFeet`'s callers and QA's scans (v0.4.0 observation 37). May the row say so? | **Open, for the owner; nothing waits on it.** Every use is dev-only, `lib/` doesn't import it, and CLAUDE.md's package policy lets the team add `tools.dart.dev` packages without asking, so nothing is built differently. CLAUDE.md is the owner's file, so the team leaves the row as it is. **Recommended (owner away; recommended, not built):** yes: the row's first column reads "Source scans in tests (dev only; D03-50, S04-37)". **Owner, 2026-12-04 (O42): yes; CLAUDE.md updated by the main session.** |
| Q186 | (owner, 2026-12-04) "Can we improve the suggestion to pop up quicker instead of having you type the whole address line and only suggest once you click off it?" | **Answered with the owner on 2026-12-04: as designed, no story.** Suggestions are asked after a pause in typing (`lookupPause`, 1 s), never per keystroke (D23, S04-3), once the street has at least 6 characters and two words (`minLookupLength`). Android's lookup matches whole addresses: it finds the place only once the street name is complete, so with a two-word street name the list comes when the address is complete. The owner: "I get that now." Suggestions as the user types, like Google Maps, would need Google's Places service with an API key and billing, which isn't planned (O24; out of scope table). If the list is ever hidden by the keyboard while the street field has focus, that is a defect against D04-5, whose phone check (criterion 7) is still open; nothing here shows it, so no question is raised for it. |
| Q187 | (2026-12-04) S04-44's box on an owner card: the owner suggested "I live at that property". An owner card can be another person (a co-owner who lives elsewhere, a trust's trustee), and the box is about the mailing address. Which wording? | **Recommended, and the assumption meanwhile:** "Mailing address is the property's address". It reads right for any owner and says what is copied. Changing it is one text in `property_texts.dart`. **Answered by the owner on 2026-12-05 (O46): "Mailing address is the property's address", as built.** |
| Q188 | (2026-12-04; overview design 10.12, question 1) County lines on the "All properties" map only, or on each property's own map too? | **Recommended:** the "All properties" map only (D34): lines at a property's scale need a more exact source. **Answered by the owner on 2026-12-05 (O44): the "All properties" map only.** S04-45 (AC1, AC11). |
| Q189 | (2026-12-04; overview design 10.12, question 2) Would you like more exact county lines on the "All properties" map? | **Answered by the owner on 2026-12-05 (O45): yes, the Census Bureau's county file at 1:500,000, in v0.4.0,** which replaces Natural Earth for the outline too (D32). The architect cut and measured it (overview design 10.2, 10.5). Its display scale is followed (O51: `maxZoom` 10), and About credits the Bureau (D39, O52). S04-17 (changed) and S04-45. |
| Q190 | (2026-12-04, v0.4.0 observation 73) The overview's marker sheet shows each property's name "in full, on two lines at most" (S04-15 AC4, overview design 4.3), but a name can have up to 100 characters. On a 360 dp phone, two lines beside "Open map" hold about 50 characters at the normal text size, 29 at 1.3x and 16 at the largest (2.0x), and longer names are cut with "…": at 2.0x, "Rancho Las Golondrinas" is cut. Should the sheet show the whole name on more lines, or keep two lines? | **Recommended, and the assumption meanwhile: the whole name, on as many lines as it needs**, in the marker's sheet and in "Not on the map" (S04-16 AC7). The sheets scroll already, most ranch names are short, and the sheet is where a name the marker shortened is read whole (design 4.3). Other ways: keep two lines and show the full name when it is tapped (hidden, and one more tap); or, at large text sizes, put "Open map" under the texts so the name has the row's full width (about twice the characters per line), which can be added to the first if rows at 2.0x look too tall at S04-15 AC12's phone check (step 8). Going back to two lines is one line in each sheet and its tests. *(Added on 2026-12-05 from v0.4.0 observation 81: QA's measurements of S04-16 as built, on 360 x 640 dp with Roboto.)* The cost at the largest text size (2.0x): a 100-character name's row is taller than its sheet's list. In "Not on the map" the row is 816 dp in a 448 dp list (the name 15 lines, 116 dp wide beside "Place on map"); in a marker's sheet it is 832 dp in a 344 dp list (about 12 lines, 159 dp wide beside "Open map"). At 1.0x the row is 156 dp and at 1.3x 290 dp. Every line and the button reach the screen by scrolling and nothing overflows (S04-16 AC7), but at 2.0x the name's start and the button aren't in view together. With the button under the name at large sizes, the name has the row's full width, about twice the characters per line, and the row is roughly half as tall. **The recommendation stands:** the whole name. The button under the name at large sizes is the add-on if the owner finds those rows too tall; it is a small story. **Answered by the owner on 2026-12-05 (O47): the whole name, as recommended and built (S04-16 AC7).** |
| Q191 | (2026-12-04, v0.4.0 observation 68) With chore reminders on, any enabled chore keeps the last notification ("Your reminders stop after today") coming (S04-41 AC2: "as today"). A chore for a practice comes only on days its practice is in the plan in effect and in season, so on a phone whose plan has ended and whose only chore is for one of its practices, the last notification still comes every 90 days though no reminder can. Should such a chore count only while its practice can still bring a reminder? | **Assumption meanwhile: as built** (S04-41 AC2; QA's round 18 "as built" test pins it). **Recommended:** yes, in line with O40 ("count only what can still bring a reminder"): a practice chore counts only while its practice is in the plan in effect on today or a later day (S04-41 AC1's reading, for that one practice); a custom chore counts as today. It narrows the rule beyond O40's two answers, so it is the owner's call. If yes, a small new story changes one condition in `remindersCouldCome` (`schedule_ends.dart`, which no story still `Todo` touches) and QA's test, with nothing stored; it can join v0.4.0 in Developer 2's column. **Answered by the owner on 2026-12-05 (O48): yes, as recommended; a new v0.4.0 story follows.** S04-48. |

### Observations triaged during v0.4.0 (owner away)

By the analyst on 2026-12-04, while the owner is away, from
`docs/qa/sprint-04-v0.4.0-report.md` rounds 1 to 6 (observations 1 to 31,
numbered as in the report) and the developers' "For QA" notes they refer
to. Round 5's observations were renumbered by the main session, so
S04-24's QA note calls 19, 23 and 25 "30, 34 and 36". The rule: fix in
v0.4.0 only a defect in behavior users or data can meet that is small and
safe to build while the owner is away, follows accepted decisions only
(not D28 to D31), and needs no schema, stored name or package change.
Criteria added to existing stories say "Added on 2026-12-04 from v0.4.0
observation N".

- **Fix in v0.4.0 (new stories), 3:** observations 15 (S04-36), 14
  (S04-37) and 26 (S04-38), built in steps F and G of "While the owner is
  away".
- **Added to an existing story, 6:** 5 (S04-14 AC9), 28 and 20 (S04-34
  AC6 and AC7), and 31, 9 and 17 (S04-35 AC1, AC7 and AC8).
- **Later sprint, 7:** 2, 8, 12, 13, 23, 24 and 27 (rows in "Out of scope
  for v0.4.0").
- **Owner question, 3, in two questions:** 6 and 7 (Q183), 19 (Q184).
- **No change, 12:** 1, 3, 4, 10, 11, 16, 18, 21, 22, 25, 29 and 30.

Observations 32 to 43 (rounds 7 to 10) were triaged by the analyst on
2026-12-04 by the same rule, while QA round 11 ran; round 11's
observations wait for the next triage.

- **Fix in v0.4.0 (new stories), 0.**
- **Added to an existing story, 0.**
- **Later sprint, 2:** 39 and 40 (rows in "Out of scope for v0.4.0").
- **Owner question, 1:** 37 (Q185).
- **No change, 9:** 32, 33, 34, 35, 36, 38, 41, 42 and 43.

Observations 44 and 45 (round 11) were triaged by the analyst on
2026-12-04 by the same rule.

- **Fix in v0.4.0 (new stories), 2, in one story:** 44 and 45 (S04-39;
  45 is its AC5), built in step H of "While the owner is away".
- **Added to an existing story, 0.**
- **Later sprint, 0.**
- **Owner question, 0.**
- **No change, 0.**

Observations 46 to 49 (rounds 12 and 13) were triaged by the analyst on
2026-12-04 by the same rule, with D28 to D31 now accepted (O36). None
needs the owner: 48 keeps D22 and S04-2 AC4 as they are.

- **Fix in v0.4.0 (new stories), 0.**
- **Added to an existing story, 4:** 46 (S04-34 AC8), 47 (S04-35 AC9,
  with observation 43's line), 48 (S04-12 AC1's words; S04-16 AC3 and
  AC5) and 49 (S04-13 AC8).
- **Later sprint, 0.**
- **Owner question, 0.**
- **No change, 0.**

The same day, at the main session's request and not from an
observation, S04-35 gained AC10 and AC11: the files under `app/lib` and
`app/test` that `dart format` would change (about 42) are formatted in
one commit with no other change, and a test keeps them formatted.

Observations 50 to 75 (rounds 14 to 19) were triaged by the analyst on
2026-12-04 by the same rule. Only stories still `Todo` take criteria;
S04-22, being built, is left as it is, and Done stories are changed only
through a `Todo` story's criterion (S04-16 AC7 for S04-15 AC4, S04-25 AC6
for S04-19 AC4).

- **Fix in v0.4.0 (new stories), 0.**
- **Added to an existing story, 9:** 58 (S04-25 AC6), 73, 74, 64 and 71
  (S04-16 AC7, AC8 and AC9), 57 (S04-18 AC3), and 75, 56 and 51 (S04-35
  AC3, AC9 and AC12). 73 is built as recommended, and the owner confirms
  it (Q190).
- **Later sprint, 0.**
- **Owner question, 1:** 68 (Q191).
- **No change, 16:** 50, 52, 53, 54, 55, 59, 60, 61, 62, 63, 65, 66, 67,
  69, 70 and 72. With them, 50 adds a line to "Build order"'s note on
  S04-43's guard, and 67 a row to "Texts and labels".

Observations 76 to 78 (round 20, S04-22) were triaged by the analyst on
2026-12-04 by the same rule. None needs the owner: 76 applies D31 and
S04-25 AC6 to the four forms S04-22 guarded, 78 is S04-34's purpose, and
77 completes observation 70's change; the new texts follow those S04-25
and S04-34 already use.

- **Fix in v0.4.0 (new stories), 0.**
- **Added to an existing story, 3:** 78 and 76 (S04-34 AC9 and AC10) and
  77 (S04-35 AC13). With them, two rows join "Texts and labels", and
  "Build order"'s step 7 says S04-34 now also touches the property form,
  the feature form and the chore editor.
- **Later sprint, 0.**
- **Owner question, 0.**
- **No change, 0.**

Observations 79 to 83 (round 21, S04-16) were triaged by the analyst on
2026-12-05 by the same rule. Only stories still `Todo` take criteria;
S04-25, being built, is left as it is. No new owner question is needed:
S04-46 keeps `overviewStart` and S04-12 AC4 as they are, 81 adds QA's
measurements to Q190, whose recommendation stands, and 83 applies D31 as
S04-19 and S04-22 did.

- **Fix in v0.4.0 (new stories), 1:** 79 (S04-46), with QA's two notes
  on the comments about `keepCenterClear` (S04-46 AC7). It is built in
  Developer 2's column at step 7, before S04-17.
- **Added to an existing story, 1:** 80 (S04-35 AC14).
- **Later sprint, 0.** With 79, round 21's note that the status cards
  scroll with no sign of it joins "Out of scope for v0.4.0".
- **Owner question, 1:** 81 (Q190's text extended; no new question).
- **No change, 2:** 82 (QA fixed it; test only) and 83.

Observations 84 to 87 (round 22, S04-25) were triaged by the analyst on
2026-12-05 by the same rule. Only stories still `Todo` take criteria;
S04-40 and S04-44, being built, are left as they are, and S04-25 is
`Done`. No new owner question is needed: 84 applies S04-25 AC3's rule (a
reminder tapped while Save runs is dropped, with the message) to the
reminders whose route is pushed, as D03-170 refuses leaving while Save
runs, and S04-19 AC5 is unchanged for a form whose Save isn't running;
86 keeps D03-170 (nothing saved, every new copy deleted once) and adds
no text.

- **Fix in v0.4.0 (new stories), 2, in one story:** 84 and 86 (S04-47),
  built in Developer 1's column at step 7, after S04-34, whose AC10 gives
  the four other forms their `busy`. With it, S04-34's note that the form
  is on top during the write names S04-47, and S04-35 AC13's note says it
  runs after S04-47 too.
- **Added to an existing story, 0.**
- **Later sprint, 0.**
- **Owner question, 0.** 87 joins the phone checks under "Build order":
  S04-25's optional check, also with TalkBack on.
- **No change, 2:** 85 and 87.

Observations 88 to 95 (round 23, S04-40 and S04-44; round 24, S04-18 and
S04-33) were triaged by the analyst on 2026-12-05 by the same rule. Only
stories still `Todo` take criteria (S04-17, S04-35, S04-45 to S04-49);
S04-34, being built, is left as it is. D04-13 (round 24) is a defect, not
an observation: it is fixed in S04-34's batch and needs no story. No new
owner question is needed: 89 changes a color, not a text or a rule, and
S04-44 AC1's words hold; 92 keeps S04-33 AC1 as QA read it, and the fix
the owner could ask for would keep AC1's words; 94 records a sentence the
dialog already shows.

- **Fix in v0.4.0 (new stories), 2, in one story:** 89 and 91 (S04-49),
  built in Developer 1's column at step 7 with S04-48, after S04-47.
- **Added to an existing story, 1:** 95 (S04-35 AC13's wording, and QA's
  round 24 test with it).
- **Later sprint, 0.**
- **Owner question, 0.** 90 joins the phone checks under "Build order"
  (round 23's steps, with the box's TalkBack check), and so do round
  24's (S04-33 AC5 and S04-18 AC3). 92 is for the owner to read here.
- **No change, 5:** 88, 90, 92, 93 and 94. With them, 94 adds the
  dialog's sentence to the S04-33 row of "Texts and labels".

Observations 96 to 114 (round 25, S04-34; round 26, S04-46 and S04-17;
round 27, S04-47 and D04-14's retest) were triaged by the analyst on
2026-12-05 by the same rule, with the defects of rounds 26 and 27. Only
stories still `Todo` take criteria (S04-35, S04-48 and S04-49); S04-45,
in QA, is left as it is, and `Done` stories aren't edited (102 is
recorded here instead). No owner question is needed, so Q192 is unused:
S04-50 adds one case to what moves the overview's camera (S04-15 AC7,
S04-46 AC4), which came from the architect's design, not from an owner's
answer; 97 carries S04-34 AC6's purpose past the sheet's close; and 102
records a reading QA confirmed. The owner may want a view later on
S04-50's camera move and on 98, both seen in the phone checks.

- **Fix in v0.4.0 (new stories), 1:** 104 (S04-50, optional), built in
  Developer 2's column at step 7 after S04-45.
- **Added to an existing story, 4:** 96 and 97 (S04-35 AC15), 101
  (S04-35 AC16) and 107 (S04-35 AC9).
- **Later sprint, 3:** 100, 108 and 111 (rows in "Out of scope for
  v0.4.0").
- **Owner question, 0.** The phone steps of rounds 25 to 27 join the
  phone checks under "Build order", with 98, 104, 105, 106 and 112.
- **No change, 11:** 98, 99, 102, 103, 105, 106, 109, 110, 112, 113 and
  114.
- **Defects, 3, with no story:** D04-16 and D04-17 are fixed in S04-48
  and S04-49's batch (Developer 1, step 7; S04-49's notes), and D04-15 in
  S04-35's batch (step 8; S04-35's notes), after S04-45, which changes
  the same surface file. D04-15 needs the architect only if neither of
  its two ways works in flutter_map 8.3.2. Each is fixed when QA's
  skipped test passes unskipped.

| # | What it is | Disposition | Reason |
| --- | --- | --- | --- |
| 1 | A position fix that comes while a sheet or dialog is over the map is dropped with no word (S04-30 reading 4) | No change | It meets S04-30's definition of "showing". Nothing is lost that one more tap doesn't redo, and it is safer than the old behavior (a form over the sheet, or a point added under "Discard this drawing?"). |
| 2 | "Go to my location"'s failure messages still go to the Map tab's messenger after a tab switch, unseen (S03-9 AC3) | Later sprint: the map (out of scope table) | Low: it shows no "Finding", moving the camera is harmless, and the message is advice the next tap repeats. `map_screen.dart` waits behind MAP-14's stories. |
| 3 | `_showing` reads `ModalRoute.of(context)` outside `build`, so the map rebuilds when a sheet opens or closes | No change | Harmless, as QA says: the map already rebuilds then. |
| 4 | A hand-made accuracy with spaces around it (" 8 ") is read as 8 m | No change | Dart's parse trims. S04-30 AC3 asks only for finite numbers from 0 to the limit, and only a hand-made link carries spaces. |
| 5 | S04-30 AC1's case for the overview itself waits for S04-14 | **Add to S04-14** (AC9) | QA's stand-in shows that a replaced map drops the fix; the overview's own test belongs to the story that builds it. |
| 6 | The last notification keeps coming for a plan whose years are all over | **Owner question Q183** | It meets S04-20 AC2 ("a plan with practices"). Whether a plan that can bring no reminder should count is the owner's rule, as Q180 was. |
| 7 | With only the monthly notification on and nothing but an enabled chore, the last notification comes though no reminder can | **Owner question Q183** | It meets AC2, which lists the chore; the same question. |
| 8 | With over 399 other reminders, those the cap cuts later on the last notification's day wait until the app opens | Later sprint: background rescheduling of reminders, with sync (out of scope table) | Only a phone with hundreds of reminders meets it, the handoff says so, and the background job that replaces the last notification ends it. |
| 9 | The "Reminders" channel's description doesn't mention the last notification, which is on that channel | **Add to S04-35** (AC7) | A text in Android's settings. A channel's description can change; its id can't (D6). |
| 10 | A same-phone restore that crashes in `renew` keeps the records not yet cleared | No change | They are this phone's own records, so nothing is wrong (QA's test). |
| 11 | The first start's reminder run beside `ensure` may schedule each reminder once more | No change | Harmless: the same ids, nothing canceled, then quiet (QA's test). |
| 12 | The lobe split (S04-28 AC3) can take about 26 s on the worst crossed 2,000-point ring, on the UI thread, in the photo viewer | Later sprint: MAP-7's import or sync, whichever first brings shapes from outside (out of scope table) | No phone can hold such a shape today: the drawing tools refuse crossed edges. The guard must be in before such shapes can arrive, and that sprint's criteria carry it. |
| 13 | No reason under "Can't be measured" for a part with no area left | Later sprint: MAP-7 (out of scope table, with "A hole must be inside its part") | No user meets such a shape today. The reason comes with the shape problems MAP-7 brings, as S04-28's notes say. |
| 14 | A stored accuracy over about 5.5e307 m (an entry's or a photo's, from a restored backup) makes the Entry screen or the photo viewer throw; one over about 2.8e18 m shows a 19-digit number | **Fix in v0.4.0: S04-37** | Data can reach it: a restore checks files, not values, the columns allow any number of 0 or more, and changes from other phones will skip validations (D11). One function beside `maxReadAccuracyMeters`, used wherever feet are shown; nothing stored changes. |
| 15 | Photos still being prepared when their feature is deleted are stored as live rows on the deleted feature, "2 photos added" shows, and the delete dialog didn't count them | **Fix in v0.4.0: S04-36** | A data defect from S03-17 that one user on one phone can cause. The fix keeps O18's promise (S03-15 AC8: the photos are kept and come back with the feature) and stores them with the feature's `deleted_at` (D3), as the dialog says. QA's suggested refusal isn't used: it would drop the user's photos, which O18 and Q110 rule out. |
| 16 | A copy of a photo that was accepted and then failed to prepare is called "already on", and neither is added | No change | It needs two files with the same content and a failure on the first, and the message also says "A.jpg couldn't be added.", so the user can tell. |
| 17 | S03-14 AC8's "huge numbers" test now takes the wall-clock path, since S04-26 AC1 ignores its "−14:00" | **Add to S04-35** (AC8) | A test with "−12:00" keeps AC8's purpose covered; S03-14's own test stays. |
| 18 | `FeatureService`'s change stream is never closed | No change | Only a restore rebuilds the service. Closing the old one would make a preparation that ends afterwards throw, which is worse than leaving it to the garbage collector. |
| 19 | On Wi-Fi with no internet, saving imagery takes about 200 s to stop | **Owner question Q184** | S04-24 AC6 names airplane mode, which stops in seconds. "About a minute" on a hanging network needs a new limit, and the choice (a time limit or a shorter timeout) is the owner's. |
| 20 | A failed Delete on a feature's or the boundary's sheet shows its message only under the sheet, once it closes | **Add to S04-34** (AC7) | S04-34 is about failed writes showing a message, and one the user can't see while the sheet stays open misses its aim. |
| 21 | While a long message shows on a small phone at 2.0x text, "Zoom in" covers the crosshair's top-right arm, and "Undo", "Add my position" and "Add point" are a scroll away | No change | S04-32 AC2 and D03-140 hold, "Cancel" and "Finish" stay whole, and it lasts the message's 4 seconds. The owner's phone check (S04-32 AC4) records it. |
| 22 | The map's delete of a legacy non-image tile can race a save of the same tile | No change | It needs a non-image stored before v0.4.0 at that exact tile, shown during a save, and the next view online or the next save fetches the tile again. |
| 23 | "Save imagery for offline use" is disabled for a frame or two after a save ends (S03-28) | Later sprint: saved imagery (out of scope table) | A flash whose only effect is a tap lost in that instant; older than v0.4.0. |
| 24 | A JPEG cut short after its first bytes is stored, and a legacy non-image counts as saved until the map reads it | Later sprint: saved imagery (out of scope table) | What S04-23's criteria ask, and both heal: a refresh within 30 days, and the map's delete. |
| 25 | A server answering every request with an error, or a captive portal, stops with "the connection was lost"; "Stop" while the last writes fail gives no message | No change | No imagery comes through either way, and "Try again later" is the right advice. "Stop" is the user's own choice, and a full phone shows on the next save (S04-24 AC1). |
| 26 | "Show" on a hidden feature's sheet also clears a year that wasn't hiding it, so every feature without work that year comes back | **Fix in v0.4.0: S04-38** | It is S04-31 AC3's usual case: a feature opened from an entry has work in the entry's year. Q121 set "Any year" because a new feature has no work in any year, so keeping a year that doesn't hide the feature serves its purpose, and the snack bar's "Show" is unchanged. One rule in `MapFilter.showing`. |
| 27 | After "Show", the feature from an entry's "Location on map" is centered under the open sheet (S03-10 AC9) | Later sprint: the map's camera (out of scope table) | Older than S04-31, and the sheet can be lowered. Centering above a sheet needs camera padding in `map_screen.dart`, which waits behind MAP-14's stories. |
| 28 | A failed filter save says nothing ("Show", the filter sheet's chips and "Clear") | **Add to S04-34** (AC6) | Exactly S04-34's purpose. |
| 29 | A boundary that fails to load still asks the user to draw one, on the Entry screen | No change | Only a broken database gets there, and S04-29 AC2 keeps today's line for it; the app has no text for a failed read. |
| 30 | A weekly chore switched to Monthly and saved gets day 1, never chosen | No change | The editor shows day 1 under Monthly before Save, the default a new monthly chore gets too (S03-4 AC7), and Save stores what is shown, as in v0.3.0. S04-29 AC4 is about presets, and it holds. |
| 31 | S04-31 did S04-35 AC1's first half, and "S03-4 AC7"'s test name no longer matches what it checks | **Add to S04-35** (AC1 changed) | The done half is dropped with a dated note, and the rename joins AC1. |
| 32 | A return to the address while its first request is still running doesn't ask again when that request then comes back "unavailable"; a pause that ends meanwhile does (S04-27 reading 5) | No change | It meets S04-27 AC2: at the return, the last lookup hadn't come back "unavailable", so there was nothing to ask again. The next return or typing asks once, each ask still has one user action behind it (overview design 5.5), and QA's tests pin it. |
| 33 | A State or ZIP within S04-27 AC3's lengths that the form can't save ("ZZ", "78643 1234") is still sent in the query | No change | AC3's limits are lengths, and over-long text was its aim. Nothing breaks: the lookup ignores the part or finds nothing, and the form's own error blocks Save (NFR-15). A State format check would also stop suggestions while a State is half typed, and a ZIP being typed must be sent anyway. QA's `… (observation 33, today)` test pins it. |
| 34 | Round 14b's imagery test had the same 400-round wall-clock limit as round 5's flaky one (QA's own test) | No change | QA changed it in round 8, as it changed round 5's in round 7, with nothing it checks loosened. |
| 35 | The developer's scan of `accuracyFeet`'s callers (S04-37) misses a same-named member in the same file, a second unguarded call inside a listed function, and feet made without `accuracyFeet` | No change | QA's round 8 scan (`shown_accuracy_round8_qa_test.dart`) pins all three for today's code, with probes. |
| 36 | The developer's scan test had the default 30 s timeout, and it parses `lib/` twice | No change | QA gave it 5 minutes in round 8, as the write-path scans have. One shared parse would only make a test faster; it can come with the next change to that file. |
| 37 | CLAUDE.md's `analyzer` row names only the write-path scan, though four test scans now use it | **Owner question Q185** | CLAUDE.md is the owner's file. Every use is dev-only and within the package policy (`tools.dart.dev`), so only the row's wording is out of date. |
| 38 | The delete dialog counts the photos being prepared at the tap, so "Its 6 photos are deleted with it." can be followed by 5 rows when one then fails (S04-36 AC3) | No change | AC3 asks for exactly that count, and the handoff says so. A photo that can't be prepared is discarded, as any failed photo is, and the intake's own message about it still shows. |
| 39 | Live photo rows that v0.3.x wrote on a deleted feature keep positions 1, 2, … beside the photos deleted with it, so a feature restore would show two photos at one position (S04-36 notes) | Later sprint: when a deleted feature can be restored (out of scope table) | The app has no feature restore yet, and S04-36's notes rule out a repair or migration now. Only phones that ran v0.3.x and deleted a feature mid-save have such rows, and new photos are numbered clear of them (QA's test). The restore's story decides how they are numbered. |
| 40 | S04-36's handoff called the second write an update; `RowWriter` reports `deleted_at` going from null to a time as a delete | Later sprint: the sync design pass (out of scope table) | The handoff and its reading were corrected on 2026-12-04, and nothing depends on it today. The sync design says how a row inserted and soft-deleted in one transaction reaches the sink (two changes, in order). |
| 41 | S04-38 narrows S04-31's and Q121's "Any year": "Show" keeps a year the feature has work in | No change | Already for the owner to confirm (S04-38's notes and the away log). Going back is the one marked statement in `MapFilter.showing`, and the keep-the-year tests change with it. |
| 42 | If the owner declines S04-38, `showing`'s `entryYearsByFeature` would be unused and `showHiddenFeature` would still read the years | No change | It arises only if the owner declines (observation 41), and neither is wrong. That undo removes the parameter (and `showFeature`'s) and the read along with the marked statement. |
| 43 | A comment line of 86 characters in `show_hidden_feature_round6_qa_test.dart` (line 4) | No change | Cosmetic: `dart format` and `flutter analyze` accept it. Rewrap it the next time the file changes, for example with observation 42's undo. |
| 44 | A camera photo whose save on a feature's sheet fails, or that the limit refuses, still gets "The photo was added, but …" after the failure message; with a failed gallery copy it says "It's kept in the app." though the photo is in neither place (S03-15 AC16; S04-36 AC5 kept it) | **Fix in v0.4.0: S04-39** | Users can meet it, rarely (the gallery copy and the save must both fail, or the limit be reached), and it tells them a lost photo is kept. AC16's messages are for a photo that "is still attached". With D04-11's `PreparedOutcome` it is one more outcome in the shared flow and one line in the sheet. No new text: "The photo couldn't be added. Try again." and the limit message already say it wasn't added. The entry form doesn't meet it: every photo it prepares reaches the form. |
| 45 | The feature sheet passes no `PhotoNotices`, so the once-only messages show again on each "Add photos" while it is open (S03-15 AC7, AC16) | **Fix in v0.4.0: S04-39** (AC5) | Against AC16's "at most once while the form or sheet is open", in the same flow and file as observation 44, and as small: one field and one argument, as the entry form has. With it, D04-11's "left unshown" also holds on the sheet. |
| 46 | A failed save of a gallery pick of two or more photos on a feature's sheet says "The photo couldn't be added. Try again." in the singular (S03-15 AC4's text) | **Add to S04-34** (AC8) | Not untrue, but next to "c.jpg couldn't be added." it reads as if only c.jpg was lost and the others were added. S04-34 is about the messages of failed writes and is still `Todo`; the fix is one new text and a count in the sheet's `catch`. Rare (only a refused write gets there), so it joins S04-34 rather than a story of its own. |
| 47 | Two comment leftovers: a 127-character line in `addPhotos`'s doc comment (`add_photos_sheet.dart`), and round 11's QA file's opening lines and one test name describing the sheet before S04-39 | **Add to S04-35** (AC9) | Housekeeping with no behavior. S04-35 runs last and alone, after every other change to those files. Observation 43's long line joins it, since `dart format` (AC10) doesn't wrap comments. |
| 48 | S04-12 AC1 lists "a stored point or boundary this version can't read" as a reason, which can't hold with one `propertyMapPoint` call: an unreadable boundary falls through (D22, S04-2 AC4), so alone it is "Not placed" | **Add to S04-12 and S04-16** (S04-12 AC1's words; S04-16 AC3 and AC5 changed) | QA's recommendation: AC1 says "a stored point", as overview design 4.4 does, and the code QA passed stays. Extending `propertyMapPoint` instead would change what Property details shows (S04-2 AC4) and need the owner, for a case only a newer version's boundary reaches, and "Place on map" already works for it. S04-16 AC3 made the same assumption, so before it is built it now says which text goes with which reason, and AC5 checks that "Place on map" leaves such a boundary as stored. |
| 49 | S04-12 groups by 96 by 56 dp boxes centered on the anchors, which holds for the drawn markers only if each fits its box with the disc's center on the point | **Add to S04-13** (AC8) | S04-13 AC1 pins the disc's center and an ellipsized label, but not the box, nor larger text sizes. The main session passed the point to the developer building S04-13 on 2026-12-04; AC8 records it. A named offset for the drawn box is optional (S04-13's notes) until a rule needs it, such as the proposed county names (D33, not accepted). |
| 50 | S04-43's guard row "Edit plan: a new practice" reached only "These plan changes are no longer open.", and its `shows` still matched (QA fixed the row; test only) | No change | Nothing in the app was missed: the new practice form is the practice editor's `_PracticeForm`, which the guard checked. For the rows still to come (S04-16, S04-33, S04-44), "Build order"'s note on S04-43's guard now says a row's `shows` names something only the full surface has. |
| 51 | S04-43's scan misses `showGeneralDialog`, `showAdaptiveDialog`, `showCupertinoModalPopup`, `showBottomSheet`, calls through an import prefix, a route pushed through a variable and the router's `errorBuilder` | **Add to S04-35** (AC12) | None is used in `lib/` today, but S04-35 is the sprint's last story, so the gap closes before a later sprint uses one. Test only. A route pushed through any variable needs type resolution and stays out, as the scan's comment will say. |
| 52 | A dropdown's menu keeps 48 dp from the screen's bottom edge, not from the navigation bar | No change | Flutter's own behavior. With 3-button navigation's 48 dp bar the menu ends at the bar's top (QA's tests), with gestures it is clear, and under a taller bar the menu scrolls, so its last row can be reached. |
| 53 | The guard hit-tests only the lowest control on the top route; drift's "created the database class multiple times" warning in two tests | No change | The position check is what catches the bar, and it is sound; QA's file adds a hit test of every control, and all pass. The warning is noise. |
| 54 | At 200% text the overview's marker label shows at 130% | No change | As designed (S04-12's box, as the map's credit, D03-111); the screen reader reads the full name, and the sheet shows it. S04-15 AC12's phone check (step 8) records it and tunes the box or the cap if names are hard to read. |
| 55 | The fake camera puts every fit at zoom 15 (or the cap), not at the fit's zoom | No change | Test only. S04-15's tests set the fake camera's zoom wherever markers depend on it (QA round 19, AC3), and the real surface is checked on the phone (S04-15 AC12). |
| 56 | Two doc comments in `map_surface.dart` and `flutter_map_surface.dart` run past 80 columns | **Add to S04-35** (AC9) | Housekeeping beside AC9's other comment lines; `dart format` (AC10) doesn't wrap comments. |
| 57 | The property map's own marker is read together with the map's credit | **Add to S04-18** (AC3) | Unchanged from v0.3.1. S04-18 gives the marker its tap, which makes it a button of its own (S04-13); AC3 checks that a screen reader then reads it alone. If S04-18 slips, this slips with it. |
| 58 | An unchanged new entry's Save, waiting up to 5 s for the position, is lost to a tapped reminder: the form isn't registered, so the Home route replaces it with no message (major) | **Add to S04-25** (AC6; its note changed) | An entry the user saved isn't saved, and nothing says so. S04-25 AC3 already wants the message and the tap dropped while Save waits, but S04-19 AC4 registers a form only while it has a change, so the registry never asks an unchanged one. AC6 registers the form while Save waits, changed or not, and reuses AC3's message, "Saving… The form closes when the entry is saved." |
| 59 | "Date range" off kept a hidden end date as a change | No change | Fixed with D04-12 (S04-19's fix, 2026-12-04): `_inputs()` lists the end date only while "Date range" is on; QA round 18 passed it. |
| 60 | A form opened with `go` alone on the stack: unchanged system back leaves the app; "Discard" after a change goes Home | No change | As before S04-19. No app path opens the form that way (a launch payload pushes it over Home); only a hand-made link does. |
| 61 | Sheets and menus on a tab's own navigator stay after a tapped reminder | No change | What stays acts on what the user sees: the Map tab closes a feature's sheet when the property changes, and Home's menu acts on B. S04-19 AC6 is about the root navigator's dialogs, which could save to the wrong property. If the owner ever wants nothing left over, `closeRootPopups` can also pop the branch's popups. |
| 62 | A second changed form's question doesn't say which form it is about | No change | It needs two changed forms open at once and a tapped reminder, and nothing is dropped unless every form answers "Discard" (QA's test). |
| 63 | Choosing a property from the overview could show the old property's map for a few frames | No change | Fixed in S04-15: the overview ends once the choice is read back (QA round 19). S04-15 AC12's phone check (step 6) confirms it on a phone. |
| 64 | A selector rebuilt during its write throws after the write and leaves the overview on | **Add to S04-16** (AC9, with 71) | One fix closes both, as QA suggests: read the overview's notifier before the write, and end the wait when the selector is disposed. |
| 65 | The developer's S04-14 AC1 scan sees `SettingKeys.lastPropertyId` only when written that way | No change | QA's scan of every identifier `lastPropertyId` closes it and passes. |
| 66 | A restore leaves the overview on | No change | A restore isn't a selection (D28), and the overview then shows the restored properties, which is right. If the owner wants a restore to start afresh, the restore can end it. |
| 67 | "Shown on the map", the screen reader's label for the check on "All properties", is the developer's own text | No change (the text is added to "Texts and labels") | It reads well, and S04-14 AC3's test pins it. |
| 68 | With chore reminders on, a practice chore whose practice no longer applies still plans "Your reminders stop after today" | **Owner question Q191** | It meets S04-41 AC2 ("an enabled chore counts, as today"), but such a chore brings no reminder, which goes against O40's aim. Counting less than O40's two answers say is the owner's rule; recommended yes. |
| 69 | On a plan's last days, the last notification is planned alone | No change | S04-41 AC1 pins it (a 2026-only plan counts on Dec 31, 2026): the rule may say yes when nothing comes, and any run from Jan 1 cancels it. |
| 70 | A lower form whose question throws would leave the top form's Back waiting | No change | No form's question can throw: each only shows a dialog, and S04-22's and S04-33's use the same `askDiscardChanges`. The story that first adds a question that can throw wraps the registry's loop and calls `kept`. |
| 71 | A selector rebuilt while it waits for the read-back never returns: the switcher sheet stays open, a saved new property doesn't go Home, and the overview stays on (minor) | **Add to S04-16** (AC9) | Only a selection racing a restore meets it, but a caller then waits for good. S04-16 is the next MAP-14 story in the column that built the selector's read-back (S04-14, S04-15), and it runs well before S04-35, which is for what no user meets. |
| 72 | Two choices before either is read back end the overview on the first | No change | It needs two choices within about one read (40 ms); the end state is right, and the frames shown are those of a property the user chose. |
| 73 | The marker's sheet cuts names after two lines: on 360 dp, about 50 characters at 1.0x, 29 at 1.3x and 16 at 2.0x | **Add to S04-16** (AC7); **owner question Q190** to confirm | S04-15 AC4 asks for "in full" and "two lines at most", which can't both hold for names up to 100 characters, and the sheet is where a name the marker shortened is read (design 4.3). The whole name on as many lines as it needs is one line per sheet, and the sheets scroll already. S04-16's new sheet has names too, so both change together. |
| 74 | A screen reader hears each row's button as "Open map" alone | **Add to S04-16** (AC8) | Cheap and NFR-10's direction: one label per row, "Open map, Bar B". S04-16's "Not on the map" sheet has the same kind of row ("Place on map"), so both are done together. |
| 75 | Two unused names: `OverviewData.fitKey` and `texasFit` in a test | **Add to S04-35** (AC3) | Dead code, with S04-35's others. S04-35 runs last, so a story that starts using either before then keeps it. |
| 76 | Back while Save writes, on the property form, the feature form, the chore editor and the practice editor, asks "Discard changes?": "Discard" doesn't stop the save (the chore is saved anyway), a write that ends under the dialog closes the dialog instead of the form (on the feature form, with a debug assertion), and the property form's Edit can pop the screen under it (minor) | **Add to S04-34** (AC10) | A form that closes on "Discard" and saves anyway, or stays open after saving, is wrong, even though the window is one local write (a sync or a slow phone could widen it). The fix is S04-25's: pass `busy` (with `setState`) and an `onBusy` message, so Back and a tapped reminder show "Saving… The form closes when it's saved." and S04-25 AC6 registers the form while Save waits. One general text, since these forms don't save an entry and each form's title says what it saves. It goes in S04-34, not S04-25: 78 changes the same four Saves (one pass per form), and S04-34 runs at step 7 after S04-25 (the guard rule), S04-33 (the feature form) and S04-40 and S04-44 (the property form), with nothing beside it touching these files, while S04-25 runs at step 5 before them. QA's three snags are in S04-34's notes. |
| 77 | A `discard` that throws in `mayReplaceStack()` is outside observation 70's `try`: the forms below it are neither discarded nor told `kept`, and the form whose discard ran stays open with Back doing nothing | **Add to S04-35** (AC13) | No user meets it: no discard can throw today. It completes observation 70's change, which the developer made beyond S04-22, so a later discard that can throw can't leave a form that Back can't close. Guard housekeeping with no visible change, so it joins S04-35, which runs last, after S04-25's and S04-34's changes to the same guard and forms. |
| 78 | A failed write on the property form, the chore editor and the practice editor shows no message, and the error goes unhandled (minor) | **Add to S04-34** (AC9) | Exactly S04-34's purpose, though its criteria and files named other screens. Not only a broken database reaches it: QA's observation 164 test shows a value another writer stored makes the property form's write refuse today. Three texts in S04-34's style ("The … couldn't be saved."), catching the three error types its notes name; the feature form's catch takes `ArgumentError` and `StateError` too, so the four forms agree. |
| 79 | With any property not placed, the "Not on the map" card covers the placed property the fit puts nearest the top left, at 1.0x, 1.3x and 2.0x, online too, and "Show all properties" fits it under the card again. With it: the overview's comment says a single marker sits at the map's center (one placed property gets Texas's fit), and `MapOverlays`' doc comment gives only the tools' use of `keepCenterClear` | **Fix in v0.4.0: S04-46** | Any user with a property not placed meets it at every text size, and a tap on that marker opens the card's sheet instead. Counting the status cards in the fit's top padding fixes it at every size, with the offline banner too. A shorter card would help only at 1.0x and without the banner, and the card is laid out like the property map's filter bar. It is a story of its own, not a criterion on S04-17, which may wait for the county design (O37); it runs just before S04-17, which also changes `overview_map.dart`. `overviewStart` and S04-12 AC4 don't change. The padding is a pure function of two numbers in `core/domain/`, and flutter_map's types stay in `core/map/surface/` (D21). The two comments are fixed with the code they describe (S04-46 AC7). QA's other note, that the cards' 212 dp leave the banner's end a scroll away with no sign that they scroll, is as on the property map since D03-140, and hides nothing for good: a sign is "Later" (out of scope table). |
| 80 | A select still waiting when the whole provider scope is disposed now throws Riverpod's `UnmountedRefException`; before S04-16 it waited for good | **Add to S04-35** (AC14) | No user meets it: only the app closing does, and the router catches it, but a widget test that ends during a select would see it. The fix is one check (`ref.mounted`) before `end`, and a doc comment on `mapOverviewProvider` saying the selector relies on it depending on no other provider, which is what makes the ender taken before the write safe. Plumbing in `current_property.dart`, which no other `Todo` story touches. S04-35 runs last. |
| 81 | At 2.0x on 360 x 640 dp a 100-character name's row is taller than its sheet: 816 dp in a 448 dp list in "Not on the map", and 832 dp in a 344 dp list in a marker's sheet | **Owner question Q190** (its text extended); S04-16 AC7 unchanged | AC7 holds: the whole name and the button reach the screen by scrolling, and nothing overflows. The heights are the cost of Q190's recommendation, so they go where the owner chooses. The recommendation stands: the case is the longest name at the largest text size, and most ranch names are short. The other way, the button under the name at large sizes (about half the height), stays the add-on for the owner's phone check. |
| 82 | S04-43's guard rows for the two overview sheets named only each sheet's type, which also matches its loading and empty state (QA fixed both; test only) | No change | QA's fix follows "Build order"'s note from observation 50, and both rows reached the full sheet, so nothing in the app was missed. |
| 83 | "Place on map" isn't a guarded form: Back or a tapped reminder drops a pan with no question | No change | Confirmed against D31 and S04-19: "changed" compares a form's raw inputs, each text field's text and each selection (S04-19 AC1), and "Place on map" has none. Its one input is the camera under the cross, which one pan redoes, and nothing is written until Save. S04-19 and S04-22 guard the forms with fields, and the property map's crosshair isn't guarded either. The map tools that build what one gesture can't redo ask with their own dialogs ("Discard this drawing?"; S04-33's "Discard changes to this shape?"). If the owner wants crosshair screens to ask too, that is a small later story, with the camera's start as the snapshot. |
| 84 | A reminder whose route is pushed (a practice chore's `/log/new?…`, the monthly and window reminders' Agenda, the report reminder's Property details) isn't dropped while the entry form's Save waits; when the save ends, the form's `router.pop` closes the reminder's screen instead, a form typed into there loses its notes with no question, and the saved form stays open with Save disabled (major; as before S04-25, outside its AC3) | **Fix in v0.4.0: S04-47** (AC1 to AC3) | A tapped reminder can silently discard a typed form, against D31, and S04-34 AC10 makes four more forms meet it. Two ways were weighed. (a) Drop a pushed reminder while any registered form is busy, with that form's message: the rule S04-25 AC3 and AC6 already apply to Home's route, and D03-170's (nothing leaves a form while its Save runs), so there is one rule for every reminder. The wait is at most 5 s for the position or 30 s for a photo, the message says the form closes when saved, and what the reminder was about is still in the app afterwards (Home, the Agenda, Property details). (b) Closing each form by its own route would open the reminder at once, but go_router would have to remove a page that isn't on top, the form's result (the entry form's "Entry saved", the feature form's result for the map) would go to a screen out of sight, and a failed save would say "couldn't be saved" over the reminder's screen. With (a), nothing can be pushed over a form while its Save runs (only in observation 85's one frame), so (b) isn't built, and S04-34 AC10's note that the form is on top holds again. Holding the tap and opening it after the save wasn't chosen either: AC3 drops Home's route rather than holding it. S04-19 AC5 is unchanged for a form whose Save isn't running. |
| 85 | The lock and the registration take effect at the frame after the Save tap: keyboard text arriving in that frame shows but isn't saved, and a Home tap in it still replaces an unchanged form (trivial) | No change | It lasts one frame (about 16 ms). No one can pull down the notification shade and tap a reminder within it, or type on the screen's keyboard while tapping Save; only a hardware key pressed in that instant could, and its letter shows on a form that then closes with what was shown at the tap. A pushed reminder in that frame (84's case) is as unreachable. The fix would register the form outside the guard's build, a second path to keep in step with `_check` for every form that passes `busy`. QA's two "as built" tests pin today's behavior. |
| 86 | After "Discard" while a photo is being prepared, the form stays open up to 30 s with no sign: Back shows nothing, and the fields still take typing, which is dropped (minor) | **Fix in v0.4.0: S04-47** (AC4) | The user chose to leave, so the form closes at once, without waiting for the photo; no lock, message or new text is needed. D03-170 holds: nothing is saved, and each photo still being prepared is deleted when it is ready, as the photo list already does for a form that is gone (S03-16 AC5). "Discard" from a tapped Home route then goes Home at once too, not after the photo. A "Discarding…" lock was weighed: it would say what is happening, but it adds a text and keeps the user waiting for something they discarded. It goes with 84 because both change how the busy entry form ends, in the same files. |
| 87 | Nothing is announced to a screen reader when Save's wait starts; what TalkBack says for Save's changed label and for the message's snack bar needs a phone | No change; the owner's phone check ("Build order": S04-25's optional check, also with TalkBack on) | NFR-10 (screen-reader labels) is Next. The fields are still read, and Save's node reads the wait and is disabled (QA's test). The user has just double-tapped Save, so TalkBack's focus is on the control whose label changes, and Flutter's snack bars are live regions; whether TalkBack speaks them needs a phone, and an announcement added before that could make it say the same thing twice. If the check finds nothing is said when the wait starts, a small later story adds an announcement. |
| 88 | The lookup's notice ("With signal, the address you type is sent to Google to suggest matches.") still shows under an owner card whose box is checked, though nothing is typed or sent from it while checked (trivial) | No change | The notice is the disclosure for the card's fields (O24), and it is true of them: once the box is unchecked, what is typed there is sent. Nothing is sent while it is checked (S04-44 AC2, QA's tests), so hiding it gains no privacy, and it would move the card's layout under the user's finger at each check and uncheck. QA's test pins it as built. |
| 89 | "Type the property's address above first." under the disabled box is drawn in the disabled color, about 2.7:1 (light) and 3.6:1 (dark) against the card, though it is the only line that says what to do (minor) | **Fix in v0.4.0: S04-49** (AC1 to AC3) | Every new owner card on Add property shows it until the address is typed, and NFR-5 asks for high contrast outdoors. WCAG 1.4.3 exempts an inactive control's own text, and `textContrastGuideline` skips it, but this line is an instruction, not the control's label. The helper-text color (`onSurfaceVariant`), with the box and its label still disabled, changes no text, rule or stored value, so S04-44 AC1 holds and the owner isn't asked. It runs after S04-34, which changes the property form. |
| 90 | With the box checked, the copied Street, City, State and ZIP look like editable fields; a tap focuses one with no keyboard (trivial) | No change now; the owner's phone check ("Build order": the owner card's box with TalkBack) | S04-44's reading 2 chose `readOnly` for full contrast on purpose, and the checked box just above says why. Whether it reads as broken, and whether TalkBack says "read only", needs a phone. If it reads as broken, a small later story gives the fields a sign; nothing is built before the check. |
| 91 | S04-43's guard row for the checked owner box finds any checked `CheckboxListTile`, which the plan wizard's activities step also shows (trivial; test only) | **Fix in v0.4.0: S04-49** (AC4) | "Build order"'s note on S04-43's guard (observation 50) asks that a row's `shows` name something only the full surface has; the box's key, `owner-at-property`, does. It goes with 89, which changes the same box and must keep that row passing. |
| 92 | While a handle is held, a shape squeezed under 1 square meter shows "<0.1 acres" until let go; the full check then says "in a line" and "Can't be measured" (S04-33 AC1; low) | No change in v0.4.0; for the owner to read here | QA reads S04-33 AC1 as allowing it: its first sentence keeps the held check "as today" (the two moved edges), the value shown is the shape's real size, Save can't be tapped while the only finger holds a handle, and a Save tapped with a second finger runs the full check and refuses it. Nothing wrong can be saved, and letting go corrects the bar. If the owner wants the bar never to measure such a shape even while held, a small later story counts a ring under 1 square meter as "Can't be measured" while held (a linear check). That makes AC1's last sentence ("never shows a net acreage that Save would refuse") hold while held too, without changing its words, so no question is raised. |
| 93 | "Go to my location"'s fix moves the camera and draws the dot behind the property marker's sheet; S04-18's handoff said a fix that comes under the sheet is dropped (trivial; a reading) | No change | QA corrected the reading: S04-30 drops the fixes of the three requests that open or add something ("Point at my location", "Add my position", "Use my location"); "Go to my location" only moves the camera, as it does behind the feature and boundary sheets. Nothing opens or is saved, and the user sees the result when the sheet closes. QA's test pins it. |
| 94 | "Discard changes to this shape?" shows the sentence "What you changed here won't be saved.", which "Texts and labels" didn't list for S04-33 (trivial) | No change (the sentence is added to the S04-33 row of "Texts and labels") | It is true, and it is the forms' own sentence: the edit uses `askDiscardChanges`, as S04-19's handoff and observation 70 intended, so every "Discard changes?" dialog reads alike. Dropping it would make the shape's dialog the one without it. Sprint 3's "Discard this drawing?" keeps none. |
| 95 | S04-35 AC13 says each form still open after a throwing `discard` is usable again, but the shape edit's `discard` ends the edit; and QA's round 24 test expects no `kept` on the form under the edit (trivial) | **Add to S04-35** (AC13's wording and its tests) | AC13 now says that a guard whose `discard` ends what it guards (the shape edit) has ended once discarded, with its shape back, as the user's "Discard" asked, and that QA's `QA S04-33 AC4 (as built): the edit asked first, then a form under it whose discard throws: …` (`shape_edit_round24_qa_test.dart`) changes with it to expect the form under the edit told `kept`. Wording and one test; no behavior beyond AC13's own. |
| 96 | Two overlapping chip saves on the filter sheet that both fail can leave a chip showing a filter that was never stored, until the sheet is opened again (S04-34 AC6; low) | **Add to S04-35** (AC15) | AC6's words hold (the map, the line and the stored filter are right), and only a refused settings write gets there. But a chip showing what isn't stored is what AC6 set out to prevent, and QA's fix is small: go back to the last filter known to be stored. It goes with 97, in the same function, in S04-35, which runs last and alone; `filters_sheet.dart` is in no other `Todo` story. |
| 97 | A filter chip's save that fails after the filter sheet has closed says nothing (S04-34 AC6; low) | **Add to S04-35** (AC15) | Observation 28's case (S04-34's purpose), once the sheet has gone. The feature and boundary sheets already fall back to the Map tab's messenger (`_failures()`); the filter sheet does the same, with the existing "The change couldn't be saved.". The window is one settings write. |
| 98 | On a short sheet, "The boundary couldn't be deleted." covers the sheet's last button ("Delete boundary") for its 4 seconds; a tap there still reaches the button (S04-34 AC7; low) | No change now; the owner's phone check ("Build order": failed writes' messages over a sheet) | AC7 asks for the message over the sheet, where it can be read, and nothing is blocked: the message takes no tap and the button still works. Only a refused write shows it. Whether covering the button reads badly, in light and dark, needs a phone; if it does, a small later story moves the message. The owner may want a view then. |
| 99 | The property form's address suggestions don't come back after a failed save (S04-34 AC9; trivial) | No change | Not a regression: Save closes the suggesters for good (S04-3 AC6), as before S04-34. Only a refused write gets there, the form keeps every value, and suggestions come back when the form is opened again. |
| 100 | `isWriteRefusal` also takes `RangeError`, `IndexError` and a collection's "No element" or "Too many elements" `StateError`, so such a bug inside a write path shows "couldn't be saved" instead of surfacing in tests (S04-34; low) | Later sprint: the sync design pass (out of scope table) | It follows S04-34's notes (`StateError` for a row that is gone), and no user is worse off: the write fails either way and the message is true. QA's cure, repositories throwing a refusal type of their own, changes every repository and every catch, and sync brings most of the writes that can be refused, so its design names those errors. QA's unit test pins the rule meanwhile. |
| 101 | Three places list the three refusal types themselves instead of calling `isWriteRefusal`: `map_screen.dart`'s `_written`, `feature_sheet.dart`'s `onPrepared` `catch` and `entry_form_screen.dart`'s Save (S04-34; trivial) | **Add to S04-35** (AC16) | Same behavior today, but one rule in three copies; on the shared rule, 100's later change is made in one place. Housekeeping with no behavior change, so it joins S04-35, which runs after D04-16's change to the entry form. |
| 102 | S04-32 AC1's text still sends the failed boundary delete to the Map tab's messenger, and S04-34's note says "S04-32 AC1's tests pass unchanged" (trivial) | No change (recorded here) | S04-32 and S04-34 are `Done` and aren't edited. QA confirmed the developer's reading, which this row records: S04-34 AC7, the later and specific criterion, replaces S04-32 AC1 for a failure while its sheet stays open ("The boundary couldn't be deleted." shows over the sheet), and S04-32 AC1 holds for messages after a success ("Entry saved", "2 photos added"); S04-34's note "S04-32 AC1's tests pass unchanged" means its success messages' tests. |
| 103 | Notes for S04-47: the registry couldn't be asked whether a form is busy; Add property's window between its write and the `go`; the four forms' fields and the editors' "Delete" aren't locked while Save runs | No change | S04-47 used the first two (`FormGuard.busy` and `refusesPush()`; Add property sets `_closing` after the selection), and QA passed it in round 27. The other two leave nothing wrong: typing during the write isn't saved and the saved form closes; "Delete" during a Save closes the editor, and the save's close then finds it gone, as before S04-34. |
| 104 | Opened with no signal, the offline banner usually comes after the overview's first fit, so the top marker can sit under it, a tap there reaching the cards, until "Show all properties" (S04-46 AC3 and AC4; low) | **Fix in v0.4.0: S04-50** (optional) | With no signal is a usual case at a ranch, and the first thing the user meets is a marker that can't be tapped. QA's rule is small and keeps S04-46 AC4's aim (the camera never leaves where the user put it): when the banner shows and the camera is still where the last fit put it, and that fit didn't count the banner, the same fit is made again counting it. Holding the first fit until the network check answers was weighed: it would hold the map back each time the overview opens, online too. It changes `overview_map.dart`, so it follows S04-45 in Developer 2's column, and it is optional so that it holds nothing back. No owner question: what moves the camera (S04-15 AC7) came from the architect's design, not an owner's answer; the owner sees it in the airplane-mode step of S04-17 AC10's phone check and may want a view then. |
| 105 | The overview's measuring frame is one gray frame before the map when it opens with a status card (S04-46 AC3) | No change; the owner's phone check ("Build order": S04-17 AC10 with S04-46's checks) | One frame (about 16 ms), chosen in S04-46's notes so that no tile is asked for a view the user never sees. Whether it shows as a flash needs a phone. |
| 106 | The county file's first parse took 18 to 81 ms in the test VM under load, so the overview's or About's first opening may hitch on a phone (S04-17 AC6; low) | No change now; the owner's phone check (S04-17 AC10 with S04-46's checks) | The test VM (JIT, a load of about 14 on 4 cores) isn't a phone running a release build, and the parse runs once per run of the app (AC6). If the phone shows a hitch, a small later story moves the decode and the parse to `Isolate.run`, with `runAsync` or an override in the tests; the architect can look at it then (overview design 10.8). |
| 107 | `core/map/reference_lines.dart`'s header names `map_providers.dart` as the file that reads the asset; it is `reference_lines_provider.dart` (S04-17; trivial) | **Add to S04-35** (AC9) | A stale comment, beside AC9's other comment lines. S04-35 runs after S04-45, which may touch the same file. |
| 108 | `tool/generate_reference_lines.dart` writes `version` 1 whatever the cut-out, so a refreshed cut-out would ship as version 1 again (S04-17 AC1; trivial) | Later sprint: the first refresh of the Census cut-out (out of scope table) | Nothing differs until the cut-out changes, and v0.4.0 ships version 1 (format 1, never shipped before). The change that first refreshes the cut-out raises the version (D13: it only goes up) and lets the cut-out carry it, with S04-17 AC1's test. |
| 109 | Notes for S04-45: the shipped data is clean; S04-45 needs a second kept list of lines, a names layer and no dash | No change | Notes for S04-45, which is in QA with them. |
| 110 | A pushed reminder tapped while the entry form deletes its new files after "Discard" is dropped with no message (S04-47, the developer's reading 1; low) | No change | The window is the deletion of the files (milliseconds since S04-47 AC4), and the form is closing. "Saving…" would be untrue, a new text for a moment no one sees isn't worth it, and a pushed screen would be popped by the form's close. What the reminder was about is still in the app afterwards (Home, the Agenda, Property details), as observation 84's row says. QA's test pins it. |
| 111 | `FormGuards.refusesPush()` shows "Saving…" through each busy form's `onBusy` while it answers (S04-47; trivial) | Later sprint: with the first caller that only wants to know (out of scope table) | Right for its one caller, `openNotificationRoute`, which drops the tap whenever the answer is yes, and its name says it refuses. A pure "is busy" query beside a separate "say why" is needed only when a caller (sync, a link from outside the app) asks without dropping anything; that story splits them. |
| 112 | A photo's preparation failure ("IMG_0001.jpg couldn't be added.") for a form already discarded shows on the screen under it (S04-47, the developer's reading 4; low) | No change; the owner's phone check ("Build order": S04-47's photos after "Discard") | The message is true, and the user has just left that form, so it reads as the end of what they did; before S04-47 it showed while the form waited. Hiding it would need an outcome that drops the intake's own lines, which S04-39 kept in every case. D04-16, the untrue message of the same kind, is fixed in S04-48 and S04-49's batch. |
| 113 | A photo already on the form keeps its tile after "Discard" until the form closes, pointing at a deleted file (S03-16 AC5; trivial) | No change | Milliseconds since S04-47 AC4, the form is closing, and nothing is written. QA's unit test pins it. |
| 114 | If making the new property current fails after Add property's write, the error surfaces and the form stays, saved and unregistered (S04-47 AC2; trivial) | No change | As before S04-47. Only a failed settings write gets there, the property is saved, and Back closes the form with no question. QA's test pins it. |

### For the next requirements re-export (v0.4.0)

From overview design 8 ("Also for the analyst"). The main session updates
`docs/requirements.md` from this list; the wording is a suggestion. Item 4
of v0.3.1's list above is replaced by item 1 here.

1. **MAP-14 (MVP):** "An overview map shows all of the user's properties,
   each at its map point. It is reached from the Map tab's property picker.
   Properties close together show as one marker with a count. Properties
   with no map point are listed, each with 'Place on map'. It works with no
   signal, over an outline of Texas, with county lines and names as an
   option the user turns on." (The last sentence was extended on
   2026-12-05 from overview design 10.13, with S04-45.)
2. **SCH-4 or SCH-8:** "When reminders are scheduled on the phone, one last
   notification on the last day they cover asks the user to open the app
   to keep them coming (O22)."
3. **NFR-14 or a new NFR, if the requirements want it stated (D31):** "A
   form asks before it discards changes, on Back and when a notification
   would leave it."
4. **NFR-5 (added on 2026-12-04, S04-43):** "… and every control stays
   clear of the phone's own navigation bar."
5. **PLN-1 (added on 2026-12-04, S04-40 and S04-44):** "An owner's
   mailing address may be only a State. On the property form, an owner's
   mailing address can be set to the property's physical address."

## Planned so far

1. **MAP-14: an overview map of all properties** (O17, the answer to Q109;
   MVP). "An overview map shows all of the user's properties, each at its map
   point." MAP-14 reaches `docs/requirements.md` at the next re-export
   (`sprint-03.md`, section 5).

2. **The Drive sharing spike's results** (S03-27, O6), once the owner has done
   the Google Cloud setup (Q96). They feed the next item.
3. **The architect's sync design pass** (O6), one design for sign-in, Drive
   sync, members, roles, invites and removing a member: how an actor id maps
   to a Google account (D4), where roles are checked (S03-21's write path),
   and what happens to a removed member's entries (USR-7).

The order the owner agreed on 2026-11-30 after that: a sprint for sign-in
and Drive sync of the owner's own properties (USR-3, SYN-2 to SYN-7,
SYN-11; MVP), then a sprint for members, roles and invites (USR-4, USR-5,
USR-7, SYN-9; Next), built and verified before any property is shared.
Sharing never ships without user management in front of it.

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

Updated on 2026-12-03 by v0.3.1's planning (above): the map point gains a
third source, the address's point, stored in schema v4 (S04-2, D22), so
`propertyMapPoint` takes `addressPoint:` too. The property marker
(`SceneProperty`, S04-4) and the Map tab's property picker (S04-5) are
built in v0.3.1, and D25 settles where the overview lives: "All
properties" as the first row of the Map tab picker's sheet (design 4.3).
What a marker does when tapped, the list of properties with no map point
and the overview's fit are still for the rest of Sprint 4.

Updated on 2026-12-04: planned as S04-12 to S04-18 in "v0.4.0: the rest of
Sprint 4", from the architect's `docs/design/map-overview.md` (D28 to D30,
proposed; Q176 to Q179). The owner accepted D28 to D31 the same day
(O36), so they are built now.

### Coming: county lines, and the map by year

Recorded on 2026-12-04; no stories yet. *Updated on 2026-12-05:* county
lines and names are S04-17 (changed) and S04-45 in v0.4.0 (O43 to O45,
O51, O52; overview design 10). The map by year is planned for v0.5.0,
before Drive sync (O49, O50), with Sprint 5's stories.

- **County lines and names on the overview** (O37), as an option the user
  turns on, beside the outline of Texas. The architect is designing the
  option, the data and where the names go, in a new section of
  `docs/design/map-overview.md` (D30: a bundled data file). S04-17 will
  likely change with it; the analyst amends MAP-14's stories once the
  design is in.
- **Changes to the map by year.** The owner asked how the map can handle
  features moved from one year to another. The architect is designing it
  in `docs/design/map-history.md`, likely for v0.5.0. Its stories, and
  the requirement they trace to, come from that design.

## Carried over from Sprint 3

Added by the analyst on 2026-12-01 from the triage of Sprint 3's open QA
observations (`docs/qa/sprint-03-report.md`; `sprint-03.md`, the update of
2026-12-01 and section 3). Each is low or trivial: no user meets it on one
phone in normal use today, so it didn't hold up v0.3.0. Each becomes a
story, or joins one, when Sprint 4 is planned. What a user would meet went
into S03-32 instead.

Updated on 2026-12-04: "What this plan covers", in "v0.4.0: the rest of
Sprint 4", gives each item's story. Items 16 and 25 were done in v0.3.1.
Item 9 waits for sync, and item 11's two new shape problems wait for
MAP-7's sprint.

1. **An error while closing "Edit plan"** (observation 170; S03-30, PLN-7).
   `_closeEdit` runs unawaited, with `try`/`finally` and no `catch`. If
   `isEditUnchanged` or `discardEdit` throws (a database error), the error
   goes unhandled and the wizard stays open with no message. Show a
   snackbar, or close as before with the card. Only a broken database
   reaches it.
2. **A position found after leaving the Map tab** (observation 185; S03-9,
   MAP-3). If the user switches tab while "Finding your position…" shows,
   the feature form opens over the other tab when the fix comes (it is
   outside the shell), and the "added" snackbar shows on the Map tab's own
   messenger, unseen. Proposal: when the Map tab isn't showing as the fix
   arrives, drop it, with no form and no message, as if the user had
   canceled.
3. **"Discard?" prompts on forms** (observations 186 and 121; S03-9, S03-5,
   S01-11). The feature form, like the entry form, drops what was typed on
   Back with no prompt, and a custom chore's notification route
   (`/home?propertyId=B`, opened with `go`) replaces an open form the same
   way. The plan wizard (S02-13 AC12), drawing (S03-11 AC4) and new photos
   (S03-16 AC5) already ask. The analyst writes one rule for every form when
   the sprint is planned; the notification route then pushes, or asks
   first. Added on 2026-12-03 (observation 215; S03-11 AC6): "Edit shape"'s
   Cancel and Back put the shape back without asking, after any number of
   moves; under the same rule they ask when the shape has changed, as a
   drawing with points asks "Discard this drawing?".
4. **The new-feature route's `accuracy`** (observation 187; S03-9,
   trivial). `double.tryParse` accepts `NaN`, `Infinity` and negatives from
   a hand-made link, which would show "Accurate to about NaN ft". Only the
   app builds the link. A value that isn't a finite number of 0 or more
   should count as no accuracy, as a fix with none does (S03-9's choice 3).
5. **An owner card with only its State changed** (observation 161; S03-29,
   PLN-1, low). A new owner card whose only change is State "CO" shows no
   "Enter the owner's name" and is dropped on Save, since S03-29 AC2 drops a
   state with no street, city or ZIP. The user typed something and it
   vanishes. Proposal: any State other than the prefilled "TX" counts as a
   value, so the card asks for a name.
6. **S03-14's small rule gaps** (PHO-1, PHO-2; trivial or low):
   - observation 191: S03-14's assumption 4 says an offset beyond ±14:00 is
     ignored, but the code checks only the hours, so "+14:01" to "+14:59"
     (and "−12:01" to "−14:59") read as instants. Check the whole offset. No
     real offset is there;
   - observation 192: `_ascii` masks each byte with `0x7F`, so bytes over
     `0x7F` can read as `ftyp` or a HEIC brand; such a byte can't be in a
     brand, so it should give null. A `ftyp` box of size 0 or 1 is read as
     a box under 16 bytes; no phone writes those;
   - observation 193: with room for one photo and a pick of A, B and a copy
     of B, B is skipped by the limit, and its copy is reported as "already
     on this entry, so it wasn't added again", though B wasn't added. Count
     only accepted photos as repeats;
   - observation 194: `partSquareMeters` nets the lobes of a part whose
     edges cross, so a symmetric bow-tie counts as about 0 m² and a much
     smaller valid part is chosen as the largest (S03-14 AC11). Summing the
     lobes' absolute areas would rank parts by what the user sees. Such
     parts come only from imports or other phones (O12).
7. **Refusals behind `on Exception`** (observation 195; S03-10, MAP-5,
   trivial). The Move save (`map_screen.dart`) and the entry form's Save
   catch `Exception`, but `setGeometry` and `setFeatures` refuse with
   `ArgumentError` or `StateError`, so a refusal there shows nothing. Catch
   them too and show the "couldn't be saved" message. Not reachable on one
   phone today; it matters once changes from another phone can arrive.
   Added on 2026-12-03: "Delete boundary" catches only `Exception`, so
   `clearBoundary`'s `StateError` would escape (observation 216; S03-12);
   and the Entry screen's and Property details' document kind and "Remove"
   call `setKind` and `softDelete` without awaiting or catching, so a
   failed write shows nothing (observation 236; S03-18). Each shows a
   message, as the photo viewer's `photoChangeFailedMessage` does.

Added on 2026-12-01 by the analyst's second triage (observations 82, 84,
142, 144 and 146). Same rule: none is met on one phone in normal use today.
The owner answered Q116 on 2026-12-02 (O22): item 13 below adds one
last notification when the 90 days of scheduled reminders run out.

8. **"Remove B.pdf?" for a deleted plan file** (observation 82; S03-31,
   PLN-3, trivial). Step 1's list and its File options say "B.pdf
   (deleted)", but the Remove dialog's title uses the bare file name. Use
   the same "(deleted)" name in the title. A plan file whose document is
   deleted comes only from a restore or, later, another phone.
9. **The import wizard once its property is deleted** (observation 84;
   IMP-1, SYN-4; with sync). If the property's row is deleted while the
   Property step is open, the screen becomes "Import plan" with a spinner
   that never ends. On one phone today nothing deletes a property under an
   open wizard (QA). When sync is planned: close the wizard with a
   message such as "This property was deleted on another phone.", keeping
   no draft that names it.
10. **The point limit in `areaProblem`** (observation 142; S03-6, MAP-3,
    MAP-7). Decided by the analyst: QA's reading. `areaProblem` keeps only
    the shape checks (fewer than 3 points, in a line, edges cross), so a
    valid area from a later version that allows more points is still
    measured on an older phone (M4: the limit can rise with no migration).
    The limit stays a block where shapes are made: `validateArea`,
    `validateLine`, the drawing tools and MAP-7's import (which simplifies).
    Do it before any version raises the limit or reads shapes from another
    phone. S03-6 AC4 and AC5 allow either reading, so it is a code change
    with a dated note on those criteria.
11. **Holes and parts checked against each other** (observation 144;
    S03-6, MAP-7; before MAP-7's import). `areaProblem` checks each ring
    alone, so a hole outside its part, a hole crossing it, or two
    overlapping parts pass, and the acreage is wrong; a hole outside gives a
    negative area, shown as "<0.1 acres". Sprint 3's tools draw one ring, so
    only an import or another app makes these. Add "a hole must be inside
    its part" and "parts can't overlap" as shape problems ("Can't be
    measured", D16), and never show a negative acreage.
12. **A stored tile that isn't an image** (observation 146; S03-8, MAP-1,
    low). The tile store trusts `content-type: image/*`, so a portal page
    labeled as an image is stored and that tile shows blank for 30 days.
    Check the first bytes before storing (JPEG `FF D8 FF`, PNG
    `89 50 4E 47`), or delete a stored tile that fails to decode so it is
    fetched again.
13. **A last notification when scheduled reminders run out** (Q116,
    answered by the owner on 2026-12-02 as O22; SCH-6, S03-5). Reminders
    are scheduled 90 days ahead and rebuilt only when the app opens or a
    notification is tapped. Schedule one more notification on the last
    day the schedule covers: "Open Wildlife Plan Tracker to keep your
    reminders coming". Tapping it opens the app, which schedules the next
    90 days. No network and no new package. It stays until background
    rescheduling (workmanager) arrives with sync.

Added on 2026-12-03 by the analyst's third triage: the answers to Q119,
Q121, Q122, Q131, Q142 and Q150, and QA observations from rounds 12a to 14a
(`sprint-03.md`, section 4, "Observations triaged by the analyst
(2026-12-03)"). Same rule: none is wrong or loses data for a user on one
phone in normal use, so none holds up v0.3.0. Items 3 and 7 above also
gained observations 215, 216 and 236.

14. **"Add my position"'s warning while drawing** (Q119, observation 210;
    S03-11 AC1, MAP-3, trivial). Beyond 100 ft, drawing reuses S03-9 AC2's
    warning, which ends "…or save it here anyway.", though nothing is saved
    while drawing. Drawing gets its own: "Your position is only accurate to
    about 160 ft. Tap the map or use "Add point" to place this point
    exactly, or keep it." It never blocks.
15. **"Show" also sets "Any year"** (Q121, observation 250; S03-13 AC5,
    low). "Feeder 4 added. Your filters hide it." with "Show" shows the
    feature's activity and type again, but with a year set a new feature
    has no entries, so it stays hidden. "Show" also sets "Any year". QA's
    Q121 test, which pins today's behavior, changes with it.
16. **"Put your property on the map" only for an empty property** (Q122,
    observation 251; S03-8 AC6, S03-13, low). The card shows only when the
    property has no feature with a readable shape and no boundary. When the
    filters hide every feature, there is no card, the camera goes where it
    would with nothing hidden, and the bar's "Showing 0 of 12 features"
    with "Clear" (and the legend's "Nothing to show…") explain the empty
    map. QA's Q122 test changes with it. **Done by S04-4 (v0.3.1),** whose
    AC5 also adds "Place on map" to the card and leaves it out once the
    property has a map point (design 4.3).
17. **The Entry screen's line for a boundary this version can't read**
    (Q131, observation 273; S03-19 AC6, LOG-14, D16, trivial). It shows the
    no-boundary line, "… Draw the property boundary on the map …", though a
    boundary exists. With a stored boundary this version can't read, the
    line is "Logged at 30.75102, -98.67541" alone, with no status and no
    chip. Only a newer version or another phone can store such a boundary.
18. **The map's other messages lift the overlays** (Q142, observations 293
    and 214; S03-10, S03-11, S03-12, S03-32 AC6, low). The feature and
    boundary sheets show their messages ("Entry saved" after logging from a
    feature, a failed boundary delete) through the app's messenger, so once
    the sheet closes they cover "Add" for up to 4 seconds; and "Food plot 1
    added" and other messages lie over the drawing and editing bars'
    "Cancel" and "Finish" or "Save". Route the sheets' messages through the
    Map tab's messenger (give the sheets it, or have them return the
    message for `_showMessage`), and lift the tool bars over messages as
    S03-32 AC6 lifts the other overlays. QA's device checklist item 112
    has the Q142 check.
19. **Saving imagery stops when it can't go on** (Q150, observation 255;
    S03-28 AC3 and AC4, MAP-11, low). Today a save on a full phone, or with
    a lost or hanging connection, tries every remaining tile, and a hanging
    one takes the store's 20 s per tile, 2 at a time. Then:
    - when a tile can't be written, the save stops before its next
      request: "Saving stopped: imagery couldn't be stored on this phone.
      Free some space and try again." The store tells a write failure from
      a request failure (today both are null from `fetchAndStore`);
    - after 20 failed requests in a row (a named constant; a 404 isn't a
      failure), it stops: "Saving stopped: the connection was lost. Try
      again later.";
    - after "Stop", the section reads "Stopping…" with "Stop" disabled
      until the open requests end.
    What was stored stays, and saving again fetches only what is missing
    (AC3).
20. **A hidden feature opened from an entry** (observation 254; S03-13,
    S03-10 AC9, low). An entry's "Location on map" opens the feature's
    sheet even when the filters hide it, over an empty spot. The sheet
    then adds "Your filters hide this feature." with "Show", which works as
    item 15's "Show" does.
21. **About's imagery sentence** (observation 253; S03-20 AC2, S03-28,
    trivial). "Map imagery you view is kept on this phone, up to 500 MB, …"
    reads "Map imagery you view or save is kept on this phone, up to
    500 MB, …". S03-20 AC2's exact text and its test change with it.
22. **Photos being prepared for a feature whose sheet was closed**
    (observation 271; S03-17 AC2, PHO-1, low). The count of photos still
    being prepared belongs to the sheet, so a sheet closed and opened again
    near the 20-photo limit offers more. The feature stays at 20, but the
    first sheet's refused photos are deleted with no message, since their
    sheet is gone (their originals stay in the gallery). Keep the count by
    feature id (for example in `FeatureService`), so the reopened sheet
    offers only what is left. QA's skipped test states the wanted message.
23. **The entry form while Save waits** (observations 272 and 235; S03-16
    AC2, S03-19 AC2, LOG-1, low). Save can wait about 35 s (S03-15 AC7's
    30 s for a camera photo, then up to 5 s for the position). Meanwhile
    Back does nothing and says nothing (D03-170's fix), and a field changed
    during the wait isn't saved, since the values are read before it, with
    nothing said. Decided by the analyst: while Save waits, the form's
    fields can't be changed, and Back shows "Saving… The form closes when
    the entry is saved."
24. **Android's own backup brings the phone's "already asked" records**
    (observation 274; S03-22, S03-5, S03-19, O4, D4, low). A database
    restored by Android's backup on a new phone keeps
    `reminders.permissionAsked`, `location.askedForEntries` and
    `location.permissionAsked`, since `SettingKeys.clearedByRestore` is
    cleared only by the app's own restore. That phone then never shows the
    notification prompt (the Reminders screen's "Try again", Q32, is the
    way out) or the entry form's location prompt. Proposal: clear the same
    keys whenever a database arrives from elsewhere, where the device id is
    renewed (S03-22). The architect confirms how before the story is
    written.
25. **The "Go to my location" dot takes a tap on a point's center**
    (observation 291; S03-8, S03-9, low). The 22 dp dot is drawn on top, so
    after "Go to my location" a tap on the middle of the feeder the user
    stands at is a tap on the map. The dot ignores pointers, so the tap
    reaches the point. **Offered as S04-4 AC8 (v0.3.1), optional:** it is
    the same fix as S04-4's property marker. If S04-4's batch doesn't build
    it, it stays here for the rest of Sprint 4.
26. **A chore's preset and days chosen under the other "Repeats"**
    (observation 294; S03-32 AC9, SCH-6, low). A practice's preset applies
    when no day is chosen under the kind shown, so a saved "Every Saturday"
    chore switched to Monthly, then given a Weekly practice, becomes Weekly
    on Monday. The preset applies only when no day is chosen under either
    kind.
27. **Shape checks while editing, and the form's size** (observations 213
    and 217; S03-11 AC2 and AC6, MAP-3, MAP-6, low). While a handle moves,
    only its two edges are checked, so once another handle moves the bar
    drops an earlier crossing message and shows a net acreage that Save
    will refuse. Run S03-6 AC4's full check once when a drag ends, so the
    message and "Can't be measured" stay until the crossing is fixed. And
    the feature form's "Size" runs `areaProblem` at each rebuild (each
    keystroke; about 32 ms at 2,000 points on the host): work it out once
    per shape. QA's device checklist item 65 records any lag.
28. **Housekeeping** (trivial; no user meets these):
    - observation 256: `map_legend_test.dart`'s "S03-13 AC5: the year is
      kept (Q120)" means Q121;
    - observation 221: a note beside `flutter_map` in `pubspec.yaml`,
      "re-check `FlutterMapSurface._remount` on upgrade";
    - observation 237: `FormPhotoList.addPrepared` and
      `PhotoRepository.existingOn` have no caller in `lib/`;
    - observation 238: `stored_files_qa_test.dart`'s test name adds "and
      documents deleted more than 30 days ago";
    - observation 276: `core/platform/location_service.dart`'s provider
      moves to `core/data`, so the platform folder imports no data code
      (D10).

Not carried over: observation 196 (the start-up sweep and a photo type this
version doesn't know) went to the developer; observations 188, 190, 197 to
200 needed only wording or nothing (QA agreed, or closed them). From the
second triage: observations 126 and 148 went into S03-32 (AC9, AC10);
80, 86, 102 and 129 (points 4 and 5) needed only wording in `sprint-03.md`;
87, 127, 147 and 149 to 152 needed nothing; 129 point 6 is the owner's
question Q116 (`sprint-03.md`, section 4), answered as O22 (item 13).
From the third triage (2026-12-03): the observations marked "No action" in
`sprint-03.md`'s table; 231 and 275 are the architect's; 233 (the discard
dialog's gallery sentence when the gallery copy failed) is done in Sprint 3
as S03-33.
