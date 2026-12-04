# Sprint 04 QA report

## Round 1: S04-1, S04-7

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 99e10c0` ("Merge S04-1 and S04-7
into sprint-04", the merge of the developer's `bf93439`, "S04-1, S04-7: Add
the address lookup and the plan's activities first") on `sprint-04`.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-1 Address lookup: the rules, the adapter and the check on a phone | 9 | 6 | 1 (AC2: D04-1) | 2 (AC8 CI, AC9 owner) | Failed QA (D04-1 minor) |
| S04-7 The feature form's activity list | 6 | 5 | 1 (AC4: D04-2) | 0 | Failed QA (D04-2 major) |

### Results of analyze and test (round 1)

Run from `app/` after `git reset --hard 99e10c0`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5326 passed, 17 skipped, 0 failed (17:54). Without QA's tests that is 5299 passed and 13 skipped; QA's 4 skips are the D04-1 and D04-2 tests |

While the suite ran, two comments in QA's test files changed spelling
(American English, the owner's decision); `flutter analyze` was run again
after that edit.

QA added 31 tests (27 run, 4 skipped for the defects) in three new files.
No production code, Android file or fixture was changed. Throwaway probes
(the width of each marked label at 320, 360 and 411 dp and 1.0x, 1.3x and
2.0x text) ran in a test file that was deleted afterwards.

- `app/test/core/domain/address_lookup_qa_test.dart`: 18 tests, 17 run and
  1 skipped for D04-1 (S04-1 AC1 to AC3).
- `app/test/core/domain/map/feature_activity_choices_qa_test.dart`: 5
  tests (S04-7 AC1).
- `app/test/features/map/feature_activity_list_qa_test.dart`: 8 tests, 5
  run and 3 skipped for D04-2 (S04-7 AC2, AC4, AC6).

Run the skipped tests with:

```
flutter test --run-skipped --plain-name D04-1 test/core/domain/address_lookup_qa_test.dart
flutter test --run-skipped --plain-name D04-2 test/features/map/feature_activity_list_qa_test.dart
```

Each fails today (D04-1: `Expected: '1st Street' Actual: '1st 1st
Street'`; D04-2: no paragraph holding "not in this year's plan" is shown in
full, at 360 dp 1.0x, 411 dp 1.3x and 320 dp 2.0x). Each defect also has a
running test that pins today's behavior ("today, ..."), to delete with the
fix.

### CI

**AC8 is pending the main session's link.** The main session is watching
run 47125294908 for `99e10c0`. It must show analyze, test, the debug APK
("WPT debug", artifact `app-debug-apk`) and the release APK built with the
plugin merged.

### S04-1 Address lookup: the rules, the adapter and the check on a phone

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's 14 `S04-1 AC1` tests in `address_lookup_test.dart`: the table holds "12 Elm" (a query, `12 Elm, TX`), "CR 10" (null), "CountyRoad102" (null), a blank city and ZIP (`1234 County Road 102, TX`), blanks of spaces, a blank State, a blank State and ZIP, inner spaces collapsed, "CR  10" still 5 once collapsed, a blank street, grapheme counting and a PO box; and `the query joins as Address.oneLine does`. QA: `QA S04-1 AC1: exactly 6 characters needs two words; 5 with two words is null` ("123456" and "1 Elm" null), `… tabs and newlines count as spaces`, `… emoji and accents count as the user sees them` (a family emoji is one character), `… the State is cleaned into capitals and a 9-digit ZIP gets its hyphen in the query` (handoff assumption 3), `… a blank street is no query, whatever else is typed`. Read `lookupQuery`: `collapseSpaces`, `characterCount` (the `characters` package), a split on single spaces after collapsing, then `cleanAddress(...).oneLine`. | PASS |
| 2 | The developer's `S04-1 AC2` tests, one or more per row: country (not US, none, blank), street (both; the typed number with "County Road 102"; "1234B"; no typed number; no street name), city (locality; the county never used, with and without a typed city), state ("TX", "Texas", "TEXAS", "texas", " Texas ", "tx"; "Tejas" leaves the typed; New Mexico), ZIP ("7864" leaves the typed, "78643-1234" kept, 9 digits hyphenated, none), point (in range, the ends, town-only, a missing latitude or longitude, out of range, NaN and infinities, `keepPoints: false`), dropped (equal to typed ignoring case and both cleaned, kept when it adds a point, a repeat ignoring case, street over 200 and city over 100 with the limits kept), at most 3 in order, dropped places not counted, every suggestion is `cleanAddress`'s output and passes the four checks. QA: `QA S04-1 AC2: a place with a number but no street name keeps the typed street, and has no point`, `… the place's own number wins over the typed one`, `… a blank or spaces-only street name counts as none`, `… a point at (0, 0) is in range; with keepPoints false no point is kept`, `… a lower-case country code "us" is the US`, `… places equal to the typed address, dropped places and repeats never count towards the 3`, `… a very long street name: 200 user-perceived characters is kept, 201 is dropped`, `… with no typed street, a town-only place gives a suggestion with no street, and nothing throws`, `… a place in another state inside the Texas box is shown with its own state`. **But a typed street that starts with an ordinal ("1st St", "2nd street", "4th Ave") is read as a house number: with a place that has a street name and no number, the suggestion is "1st 1st Street". D04-1 (minor).** | FAIL (D04-1) |
| 3 | The developer's `S04-1 AC3` tests: every code in `usStateCodes` in four case and padding forms; the 56 names (50 states, DC, five territories) in four forms each, with `hasLength(56)` and 56 distinct codes; "new mexico"; anything else null ("Tejas", "XX", "New", "Llano County", "Ontario", "ON" and others). QA: `QA S04-1 AC3: inner spaces and tabs collapse; abbreviations and partial names are null` ("Tex.", "Tex", "State of Texas", "T X"), `… every name in usStateNames gives a code that stateError accepts`. | PASS |
| 4 | The developer's `S04-1 AC4` tests in `core/platform/address_lookup_test.dart`: the import pin over every file in `lib/` (with a check that it fails for either package in four other files and passes for the adapter, and that `geolocator` isn't caught), the names in each file, and the domain file passing `domainViolations`. The full suite's `test/core/layers_test.dart` and the domain purity tests pass. QA read both files: `core/domain/address_lookup.dart` imports only `map/geo_point.dart`, `map/geometry.dart`, `property_details_input.dart` and `text_input.dart` (no Flutter, Drift, clock or time zone); `core/platform/address_lookup.dart` is the only file in `lib/` importing `package:geocoding_android` (grep), and nothing imports `package:geocoding`. | PASS |
| 5 | The developer's `S04-1 AC5: isAvailable() is false, within 2 seconds, and doesn't throw`, `… find returns AddressLookupUnavailable within 2 seconds, and doesn't throw, with or without the Texas box` and `… the provider gives the Geocoder adapter, and the Android version reads as unknown`. QA read the adapter: `isAvailable` is `Build.getSdkVersion() >= 33` and `Geocoder.isPresent()`, under the timeout, any throw false; `find` is one `try` around `_find(...).timeout(timeout)`, and `_find` asks `isAvailable()` first, so with no plugin `MissingPluginException` from `getSdkVersion` gives false at once. Dart's `Future.timeout` handles a late error from the abandoned future, so nothing escapes after a timeout. The stand-in Geocoder tests (`geocoder_address_lookup_test.dart`, 11) cover API 32 and 33, no Geocoder, an error while asking, one call with 5 places and the box, each `Address` copied (latitude and longitude only with `hasLatitude`/`hasLongitude`), `onError`, a throw, a callback that never comes, and a second answer ignored. | PASS |
| 6 | The developer's `S04-1 AC6` tests: canned results per query and `fail`, `requests` with the box, unavailable, `holding` with `release` in any order and `releaseAll`, and `TestApp`'s defaults (unavailable, version unknown). `git diff 8e18d34 99e10c0 -- app/test` changes only `test_app.dart` (the three new overrides) and `add_point_test.dart` (S04-7's order; see the choices below); no other existing test changed, and the full suite passes. | PASS |
| 7 | The developer's five tests in `android_address_lookup_setup_test.dart`: both packages direct dependencies; the manifest's 10 permissions; `<queries>` only text processing and two browser intents, nothing named "geocod"; the plugin's own manifest (read from the pub cache through `package_config.json`) has no permission, `<queries>` or `<application>`; minSdk is 24. QA: `git log` shows the app's manifest last changed in S03-14/S03-15, so it is v0.3.0's. | PASS |
| 8 | CI run 47125294908 for `99e10c0`, watched by the main session. | Pending (main session's link) |
| 9 | Needs the owner's phone. The check screen and its "never in a release build" switch are verified below; the owner's steps are reviewed below and in "Owner's device checklist for S04-1 AC9". | Pending (owner) |

#### The check screen can't appear in a release build

Verified by reading and by the developer's tests:

- `debugChecksProvider` is `Provider<bool>((ref) => kDebugMode)`.
  `kDebugMode` is a compile-time constant, false in release and profile
  builds. Nothing in `lib/` overrides the provider (grep: only `app.dart`
  and `about_screen.dart` read it; `main.dart` doesn't mention it).
- `buildRouter` adds `/debug/address-lookup` only `if (debugChecks)`, and
  `debugChecks` defaults to false; `routerProvider` passes the provider's
  value. Without the route, a deep link or `go` to it shows "Page not
  found" (`S04-1 AC9: with the debug checks off, as in a release build,
  About has no check button and the route goes to "Page not found"`).
- About's bug icon is built only `if (ref.watch(debugChecksProvider))`.
- `S04-1 AC9: the switch is kDebugMode …` pins that only `app.dart` and
  `about_screen.dart` name `AppRoutes.addressLookupCheck`.

The screen's code is still compiled into the release APK (observation 5),
but nothing can reach it.

#### The owner's steps for AC9 (reviewed)

The handoff's six steps cover everything AC9 asks for: the Android version
and `isAvailable()` (step 3), the four addresses with the box on or off
(step 4), airplane mode (step 5), and the state's form (step 6: each place's
`state (getAdminArea)` line, with `state as a code (usStateCode)` beside it).
The stop rule is stated. Three gaps, added to the checklist below:

1. Step 1 doesn't say where the APK is: the artifact `app-debug-apk` of the
   CI run the main session links (a zip holding `app-debug.apk`), and that
   installing it may need "Install unknown apps" for the browser or Files.
2. Step 5 expects "Result: unavailable". Android's Geocoder with no network
   may instead answer with no places ("Result: 0 places"). Both mean no
   suggestions and are a pass, as long as there is no freeze and no error;
   the owner should record which one appeared.
3. Nothing says what to do if "Android version: unknown" shows. That means
   `Build.getSdkVersion()` failed: record it and stop, as for
   `isAvailable(): false`.

### S04-7 The feature form's activity list

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's 12 `S04-7 AC1` tests in `feature_activity_choices_test.dart`: three activities; all seven; no plan (none, a draft, years ended); no practice this year and an empty plan; only this year's practices; a version taking effect later this year, before and after; the same plan as `featurePracticeChoices` (both days); a selected activity outside the plan (listed in order, marked); one inside; no selection; the only other activity selected. QA: `QA S04-7 AC1: a plan whose last year is 2026 counts on Dec 31 and not on Jan 1` (and nothing is marked with no plan), `… a practice for 2027 only joins the list on Jan 1, and one for 2026 only leaves it` (and equals `featurePracticeChoices` on both days), `… a version taking effect on Jan 1 (carry-over of the practice keys) counts from Jan 1, not on Dec 31`, `… practices out of the activities' order and sharing activities give each activity once …; exactly 3 leaves 4 others, exactly 4 leaves 3`, `… for every one-activity and two-activity plan and every selection, listed and others split the seven …, and only the selection is ever marked` (29 plans by 8 selections). Read `featureActivityChoices`: `plans.forYear(today.year, today)?.practices`, as `featurePracticeChoices` does. | PASS |
| 2 | The developer's `S04-7 AC2: the list shows those three, then "No activity", with a 48 dp "Show all activities" under the field` (size, below the field and above Practice) and `… "Show all activities" adds the other four after the plan's, in the activities' order, for the rest of the form, and goes` (through a type preset, a planned activity and "No activity"). QA: `QA S04-7 AC2: an edited feature with "No activity" on a three-activity plan: the three, then "No activity", the button, and nothing marked`, `QA S04-7 AC2, AC4: an edited feature outside the plan, after "Show all activities": …` (the marked one stays in the activities' order among the plan's, the other three follow, then "No activity"; Save keeps it). | PASS |
| 3 | The developer's three `S04-7 AC3` tests (no plan; a plan with no practice this year, where a Feeder's preset is not marked; all seven), and the changed `S03-9 AC5, S04-7 AC3` test in `add_point_test.dart`. | PASS |
| 4 | The developer's `S04-7 AC4` tests: an edited feature's stored Predator control (listed, selected, marked, saved with notes, no dialog), a Feeder on a plan with no supplemental food (marked, no `errorText` or `error`, saved), and moving to a planned activity. QA read the screen: the marking is the item's text only, no color or validator; `_save` is unchanged. **But the marked label doesn't fit the field: the Text has `overflow: TextOverflow.ellipsis`, so the field shows "Supplemental shelter (not in t…" at 360 dp and 1.0x text, and "Supplemental sh…" at 2.0x. Of the labels QA measured (Supplemental shelter, Supplemental water, Predator control, Erosion control), every one is cut at 320 and 360 dp at any text size, and only Erosion control's fits at 411 dp and 1.0x. The menu's items carry the same ellipsis. D04-2 (major).** | FAIL (D04-2) |
| 5 | The developer's `S04-7 AC5: a planned activity offers its practices; one added by "Show all activities" offers its own (none in this plan) and is marked once chosen` (the practice under the old activity is cleared; back to Supplemental food offers "Feeders"; saved with its practice key). | PASS |
| 6 | The developer's two `S04-7 AC6` tests (light and dark, 320 dp, 2.0x, Roboto loaded: no exception, the menu opens, the button whole and 48 dp, both guidelines before and after "Show all activities"). QA: `QA S04-7 AC6: the longest marked label, "Supplemental shelter (not in this year's plan)", at 320 dp and 2.0x text` in both themes, with a 76-character feature name (no overflow, the menu opens, guidelines pass). Nothing overflows, as AC6 asks; that the marking is cut off is D04-2 under AC4. | PASS |

### The developer's flagged choices

1. **S04-7: "No activity" last, in every case.** Agreed. Design 4.4 says
   "The plan's activities, then 'No activity', then 'Show all
   activities'", and O26 lists "No activity" after the others; keeping the
   same order with and without a plan is easier to learn. This changes
   S03-9 AC5's order ("No activity" first); the analyst should note it in
   S04-7 or S03-9 so the next reader isn't surprised.
2. **The changed S03-9 AC5 test in `add_point_test.dart`.** Acceptable. The
   diff moves `'No activity'` from first to last in one `expect` and renames
   the test to cite S04-7 AC3; the swatch checks (gray for "No activity",
   each activity's color) are unchanged, so S03-9 AC5's color criterion is
   still pinned.
3. **`suggestionsFrom` dropping suggestions that fail State or ZIP.**
   Agreed. It happens only when the typed State or ZIP is invalid and the
   place has nothing valid to replace it (a valid place ZIP or a known
   state still replaces a bad typed one, so the suggestion fixes it). The
   alternatives are to offer an address the form refuses (AC2's last point
   forbids it) or to blank the user's own text silently. The analyst may
   want AC2 to say so.
4. **The check screen's entry in About's app bar.** Agreed. It keeps
   About's list exactly the release build's (S03-20's tests read it in
   order), the icon is 48 dp with the tooltip "Address lookup check (debug
   builds only)", and it is built only under the switch.

Also checked: handoff assumptions 1 (two extra `LookupPlace` fields, read by
no rule), 3 (the query through `cleanAddress`), 4 (`find` asks
`isAvailable` first), 5 (Virgin Islands names) and 7 (Q171 left to S04-3)
are fine. Assumption 6 (the check screen shows the rules' suggestions
beside the raw places) is useful for the owner; note that D04-1 shows there
for an in-town "1st Street" address.

### Review of the code against CLAUDE.md

| Rule | Finding |
| --- | --- |
| The domain stays pure | `core/domain/address_lookup.dart` and the new part of `core/domain/map/feature_form.dart` import only domain files; no clock or time zone (S04-7 takes `today`). The domain checks and `layers_test.dart` pass. |
| Only the adapter imports the plugin | Pinned by the AC4 test; grep agrees. The plugin's `src/` is imported only by a test (`geocoder_address_lookup_test.dart`, for `PigeonOverrides`; observation 3). |
| Features never import another feature | `features/settings/address_lookup_check_screen.dart` imports `core/` only; `features/map/feature_form_screen.dart` gains no import. `layers_test.dart` passes. |
| The lookup never throws and never delays anything | `find` and `isAvailable` are each one `try` with a timeout (6 s); nothing in the app awaits a lookup except the debug check screen. No screen uses the lookup in this batch, so nothing can be delayed yet. Observations 1 and 2. |
| Rules advise, validations block | The "(not in this year's plan)" marking is wording only, never blocks Save (AC4 tests). A suggestion is never forced: the lookup writes nothing. |
| 48 dp targets | "Show all activities" (`minimumSize` 48, `tapTargetSize.padded`, tested), About's bug icon (tested), the check screen's "Look up" (`minimumSize` 48), "Copy all" (an `IconButton`) and the checkbox row. |
| No secrets, no network in the offline core | The Geocoder needs no key; the manifest gains no permission. The lookup is the one new online call, behind `AddressLookup`, used only by the debug check screen until S04-3. |
| Packages | geocoding 5.0.1 and geocoding_android 5.1.0 (O24, O29), recorded in CLAUDE.md's table with their versions. |

### Defects (round 1)

#### D04-1 A typed street that starts with an ordinal ("1st St") is read as a house number, giving "1st 1st Street"

- Story: S04-1 AC2 (street). Severity: **minor** (no screen uses
  `suggestionsFrom` until S04-3, and the user would see the wrong
  suggestion before picking it; but S04-3's suggestions would offer it).
- Failing test: `QA S04-1 AC2 D04-1: a typed street that starts with an
  ordinal ("1st St") is not a house number` in
  `app/test/core/domain/address_lookup_qa_test.dart`, skipped with the ID.
- Steps: `suggestionsFrom([LookupPlace(streetName: '1st Street', city:
  'Llano', state: 'Texas', postalCode: '78643', countryCode: 'US')], typed:
  Address(street: '1st St Llano', state: 'TX'), keepPoints: true)`.
- Expected: the street "1st Street" (the user typed no house number).
- Actual: "1st 1st Street". The same for "2nd", "3rd", "4th", "21st".
  `_leadingNumber` takes the first word whenever it starts with a digit, as
  the story's note defines it ("1234", "1234B"). Geocoders often return a
  street with no number for an in-town street typed without one, and many
  Texas towns have numbered streets, so owners' mailing addresses will hit
  it.
- Suggested fix: a house number is the first word when it is digits with at
  most one letter after them (`^\d+[A-Za-z]?$`), which keeps "1234" and
  "1234B" and drops ordinals; or skip the typed number when the place's
  street name already starts with that word. The analyst should amend the
  note under S04-1 to match. When fixed, delete the running test `QA S04-1
  AC2: today, a typed ordinal street …` and un-skip the D04-1 test.

#### D04-2 The "(not in this year's plan)" marking is cut off in the Activity field and menu

- Story: S04-7 AC4 (and AC6's purpose: the form with a marked activity at
  2.0x text). Severity: **major** (nothing is blocked or lost, but the
  criterion's one visible effect doesn't reach the user on ordinary phones:
  at 1.0x text the end of the marking is cut on phones up to 411 dp wide,
  and at 2.0x none of it shows).
- Failing tests: `QA S04-7 AC4 D04-2: the marking "(not in this year's
  plan)" is read in full under or in the Activity field at <width> dp and
  <scale>x text` (360 dp 1.0x, 411 dp 1.3x, 320 dp 2.0x) in
  `app/test/features/map/feature_activity_list_qa_test.dart`, skipped
  (`skip: true`, the ID in the name).
- Steps: on a property whose plan covers Habitat control, Supplemental food
  and Census counts, edit an "Other point" whose activity is Supplemental
  shelter, on a 360 dp wide screen.
- Expected (AC4): the field shows "Supplemental shelter (not in this year's
  plan)", so the user can read that it is outside the plan.
- Actual: the item's `Text` has `overflow: TextOverflow.ellipsis` in a
  single line, about 236 dp wide at 360 dp. Measured full widths at 1.0x:
  Supplemental shelter 325 dp, Supplemental water 315, Predator control
  288, Erosion control 280; at 2.0x twice that. The field reads roughly
  "Supplemental shelter (not in t…" (about 73% of the label); at 2.0x
  "Supplemental sh…" (about 37%). At 411 dp and 1.0x (287 dp for the text)
  only Erosion control's marked label fits of those measured. The menu's
  items use the same `Text` and ellipsis. A screen reader still reads the
  whole label.
  The developer's AC6 test passes because ellipsis prevents an overflow.
- Suggested fix (for the analyst and developer to choose): let the marked
  item's text wrap to two lines (no ellipsis; `itemHeight: null` or a
  `selectedItemBuilder`), or keep the item's label as the activity and show
  "Not in this year's plan" as the field's helper text under it, where it
  wraps. Either way AC4's text should say where the marking is read.
  When fixed, delete the running test `QA S04-7 AC4: today, the marked
  label in the field is cut off at 360 dp and 1.0x text (D04-2)` and
  un-skip the three D04-2 tests.

### Observations (round 1; not defects)

1. **`isAvailable()` is kept for the adapter's life.** The provider makes
   one `GeocoderAddressLookup` per app run, and `_available ??=` keeps the
   first answer. If that first check fails for a passing reason (a 6 s
   timeout of `getSdkVersion` while the phone is busy at start), lookups
   stay off until the app restarts. Silent and harmless now; S04-3 might
   keep only a `true` answer, or ask again on the next form.
2. **A lookup that times out leaves its listener in `_waiting`.** When the
   Geocoder never calls back, `_find` stays suspended and its `finally`
   never runs, so the listener is held for the app's life (one small
   object per such lookup). It is what keeps the listener alive for a late
   answer, which is then ignored. Not worth a defect.
3. **A test imports the plugin's `src/`.** `geocoder_address_lookup_test.dart`
   imports `package:geocoding_android/src/geocoder/geocoder.g.dart` (with
   `// ignore: implementation_imports`) for `PigeonOverrides`. A plugin
   upgrade may move it; the lock file pins 5.1.0, so it breaks only on a
   deliberate upgrade, loudly.
4. **Small dead code and wording.** `LookupCheckTexts.entry` is never used.
   `FeatureActivityChoices.isOutsidePlan` is used only by tests and means
   something else than `outsidePlan` (true for every unplanned activity, not
   just the selected one), which a later story could misread.
   `debug_checks.dart`'s comment speaks of About's "Developer checks", but
   the entry is an icon in About's app bar.
5. **The check screen's code ships in the release APK, unreachable.**
   `debugChecks` reaches `buildRouter` as a runtime value, so the compiler
   can't drop `AddressLookupCheckScreen`. No route or button reaches it.
   S04-3 removes it or keeps it debug-only (Q171).
6. **`lookupQuery` doesn't cap the street's length.** A street over the
   form's 200 characters would still be sent (the form blocks saving it).
   S04-3 may want to skip the lookup when a field fails its check.
7. **The handoff doesn't record `flutter analyze` and `flutter test`
   results.** The Definition of done asks for both; QA's run above shows
   both pass.
8. **S04-7 choice 4.** Moving from an activity outside the plan to a
   planned one hides the outside one again behind "Show all activities".
   Fine: the button is still there, and it follows design 4.4 ("the current
   value").
9. **British spellings.** The new code and notes use some ("colour" in a
   `feature_form_screen.dart` comment, "labelled" in the handoffs). Covered
   by S04-10 (the owner's switch to American English); no defect.

### Owner's device checklist for S04-1 AC9

Use the debug APK from the `sprint-04` CI run the main session links
(artifact `app-debug-apk`, a zip holding `app-debug.apk`; the app is "WPT
debug", `com.wildlifeplantracker.app.debug`, and installs beside the
release app with its own data). The phone may ask to allow "Install unknown
apps" for the browser or Files app. Record each value.

| Record | Value |
| --- | --- |
| Phone model | |
| Commit the APK was built from | `99e10c0` or later |
| Date | |

1. Open "WPT debug", then Home's menu (top right), "About". Tap the bug
   icon at the top right ("Address lookup check (debug builds only)").
2. Record "Android version" and "isAvailable()". If "isAvailable(): false"
   on Android 13 or later, or "Android version: unknown", stop and send
   that.
3. With signal, for each address type Street address, City, State (TX is
   filled in) and ZIP, set the box, and tap "Look up":
   - the property's physical address, box **on**;
   - a mailing address in town, box **off** (if you have one on a
     numbered street such as "1st Street", use it: it shows D04-1);
   - a county-road address, box **on**;
   - a PO box, box **off**.
   For each, the card shows the query, "Took" and each place as received.
4. Turn on airplane mode and look up the property's address again, box on.
   Pass: "Result: unavailable" **or** "Result: 0 places", "Took" at most
   about 6 seconds, no freeze and no error. Record which result appeared.
5. Turn airplane mode off. Tap "Copy all" (top right) and paste the text
   into a message for the main session.
6. In the copied text, check each place's `state (getAdminArea)` line and
   `state as a code (usStateCode)` beside it. If any says "(none)", or the
   county-road address returns nothing useful (no street name, or nothing
   at all), say so: the developer stops and S04-3 waits for the owner's
   decision.

### Owner's device checklist for S04-7 (optional, on the same APK)

1. On a property with a plan, open the Map tab and long-press to add a
   point. The Activity list shows the plan's activities, then "No
   activity"; "Show all activities" sits under the field and adds the
   rest.
2. Choose the type "Feeder" on a plan with no supplemental food. Record
   what the Activity field shows: QA expects the end of "Supplemental food
   (not in this year's plan)" to be cut off with "…" (D04-2). Try again
   with the phone's text size set larger.

### Sprint 4 status after round 1

| Story | Status | Open defects |
| --- | --- | --- |
| S04-1 | Failed QA | D04-1 (minor); AC8 (CI) and AC9 (owner's check) pending |
| S04-7 | Failed QA | D04-2 (major) |

## Round 2: S04-2, S04-4

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard d341256` ("Merge S04-2 and S04-4
into sprint-04", the merge of the developer's `96ba27f`, "S04-2, S04-4: Add
schema v4 and open the map on the property") on `sprint-04`. The
developer's commit was built on `8e18d34`, before S04-1 and S04-7 were
merged. The review below reads `git diff adb4f40 d341256`, the change the
merge brings to `sprint-04`, and the suite ran on the merge.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-2 Schema v4: the address's point, the icon choices' table, and the map point's new order | 9 | 9 | 0 | 0 | Done |
| S04-4 The map finds the property | 8 | 8 | 0 | 0 | Done |

Round 2 found no defects. The developer's flags and QA's observations
follow; observations 1 to 3 are for the analyst, the architect and the
owner.

### Results of analyze and test (round 2)

Run from `app/` after `git reset --hard d341256`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean before QA's files (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5456 passed, 17 skipped, 0 failed (33:18). The 17 skips are the earlier ones, round 1's 4 for D04-1 and D04-2 among them; QA's 30 new tests all run |

QA added 30 tests in five new files. No production code, Android file or
fixture was changed. Throwaway probes (the v3 schema's `CREATE`
statements; the empty card's room and rows at six sizes and text scales,
online and offline) ran in test files that were deleted afterwards.

- `app/test/drift/app_database/migration_v3_to_v4_qa_test.dart`: 7 tests
  (S04-2 AC1, AC2, AC9).
- `app/test/core/data/schema_v4_qa_test.dart`: 1 test (S04-2 AC9, the
  developer's `trim()` flag).
- `app/test/core/domain/address_point_qa_test.dart`: 11 tests (S04-2 AC4,
  AC5).
- `app/test/features/properties/address_point_form_qa_test.dart`: 6 tests
  (S04-2 AC5, AC6 through "Edit property").
- `app/test/features/map/map_finds_property_qa_test.dart`: 5 tests (S04-4
  AC2 to AC6).

### S04-2 Schema v4: the address's point, the icon choices' table, and the map point's new order

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-2 AC1: a fresh database is version 4, …` and `… a database upgraded from version 3 has the same version 4 schema as a fresh one …` (`address_point` TEXT, nullable, no default, its CHECK; `map_symbol_choices`' nine columns and NOT NULLs, the one foreign key `property_id->properties.id`, both CHECKs, no UNIQUE, the index on `property_id`; equal `schemaShape`), `… the committed make-migrations files cover version 4 …` (`GeneratedHelper.versions` is `[1, 2, 3, 4]`; the v4 dump exists), `S04-2 AC1, D9: the step runs inside the one upgrade transaction …` (a leftover `tmp_for_copy_properties` makes the rebuild fail after `map_symbol_choices` is created: the file stays version 3, unchanged, without the table, and the next start upgrades) and `S04-2 AC1, D9: the foreign key check runs before the commit …` (two starts, both refused, version 3 kept). drift's generated `simple database migrations` (`migration_test.dart`) migrate and validate from 1, 2 and 3 to 4. D9's interruption tests (`migration_recheck_qa_test.dart`: a version 1 file stopped at each statement of the whole upgrade, on the same and on a background isolate) now run through the 3 to 4 step (9 tolerated statements, was 7). QA read `_upgrade` and `_from3To4`: foreign keys off, one `transaction`, `stepByStep(from1To2, from2To3, from3To4)`, `PRAGMA foreign_key_check` inside it with a `StateError` before the commit; the step creates the table and its index, then runs `TableMigration(properties, newColumns: [properties.addressPoint])`, and creates no rows. QA: `QA S04-2 AC1: every version 3 index survives the rebuild of properties …` (the 12 v3 indexes plus `map_symbol_choices_property`; no trigger), `… on an upgraded file, the rebuilt properties table still refuses what version 3 refused, and refuses an address_point that is not JSON …` (`county_fips`, `map_point`, `''` and `not json` refused; a Point and NULL accepted; the other tables' foreign keys to `properties` still enforced), `QA S04-2 AC1, AC9: on an upgraded file, map_symbol_choices refuses …`, and `QA S04-2 AC1: the committed version 4 dump is today's schema …` (the dump, a fresh database and an upgraded one have the same `CREATE` statements, spaces and quotes aside). | PASS |
| 2 | The developer's `S04-2 AC2: every row and value of a version 3 database …` (five properties: a boundary with a placed point and an address, a placed point only, an address only, a deleted one, a boundary in another written form; a feature, an owner, an account, a setting) and `S04-2 AC2: a version 3 backup (v0.3.0) restores on this version through the same step …`. QA: `QA S04-2 AC2: every value of every one of the sixteen version 3 tables, quoted (type included), reads the same in version 4 …` (a row in every table, linked as the app links them; every `properties` column filled; a deleted property with an odd map point; Dec 31, a December to February window, `9007199254740991`, a whole number in a REAL column, 5000-character unicode notes, an unknown feature type; `address_point` NULL, `map_symbol_choices` empty, `foreign_key_check` empty), `… an empty version 3 database (no rows at all) upgrades …`, and `QA S04-2 AC2: it restores on this version through the same step …` (a v0.3.0 backup holding that sixteen-table database: version 4, the same `schemaShape` as a fresh database, every value as it was, no icon choices). | PASS |
| 3 | The developer's three `S04-2 AC3` tests in `schema_v4_test.dart` (the merge group of five, `address_point` shared with no history, `map_point` and `boundary` in no group; `map_symbol_choices` shared, not append-only, `OwnPropertyColumn('property_id')`, `property_id` and `symbol` set once, `picture` the one shared field besides the stamps and `deleted_at`, no group, no history, one `RowRule` over `id`, `property_id` and `symbol` naming `derivedId([map_symbol_choices, property_id, symbol])` and `mapSymbolChoiceId`; every table and column listed). The updated `table_registry_test`, `wire_names_test`, `registry_v3_test` and `row_writer_test` pass. QA read the registry against D27 and D16 (the code review below). | PASS |
| 4 | The developer's eight `S04-2 AC4` tests (a readable boundary wins over every combination of points; placed before the address's; the address's point with its source; none; three unreadable boundaries fall through; four unreadable placed texts give a reason and never the address's; four unreadable address texts give a reason; no throw over 8 x 8 x 8 texts). QA: `QA S04-2 AC4: a placed text that is blank, JSON null, an empty object …` (`''`, spaces, `null`, `{}`, `[]` and `"Point"` never fall through; a point with an extra member reads as placed), `… a boundary with no area (an empty polygon) falls through …` and `… an address's point stored in another written form … is still read`. QA read `propertyMapPoint`: the order is D22's. | PASS |
| 5 | The developer's 12 `S04-2 AC5` tests (`sameLocality`: the same ZIP, ZIP+4, another ZIP, the ZIP deciding over the cities, city and state ignoring case, a ZIP on one side only, a missing city; `addressPointOnSave`: each row of design 4.2's table, the street-only edit, ZIP+4, another ZIP, city and state with no ZIP, a pick then a hand edit to another town, a new address with no pick). QA: `QA S04-2 AC5: spaces round a ZIP, a city or a state do not count`, `… a ZIP that is not 5 digits counts as none …`, `… with no ZIP, a state on one side only is not the same place …`, `… it is symmetric …` (81 pairs), `… a pick with a point over no stored address, then only the ZIP removed …`, `… a pick with no point, then a hand edit to another town: none`, `… a street-only address keeps no point …` and `… the saved address unchanged keeps the stored point …`. Through the form (the developer's tests call the rule directly): `QA S04-2 AC5: an edit to the street only, in the form, keeps the address's point as stored`, `… ZIP+4 added to the same ZIP in the form keeps the point; another 5-digit ZIP drops it` and `… clearing the four address parts in the form drops the point …`. Observation 3. | PASS |
| 6 | The developer's 11 `S04-2 AC6` tests (D15's one form on create and update, and null; a point with no address an `ArgumentError` with nothing written, any one part enough; an unreadable text read as none and kept while the four parts are unchanged, cleared when a part changes; a readable text in another form never rewritten; the import wizard's property step keeps the point and an unreadable text; `clearAddressPoint` through `RowWriter`, stamped, the address kept; an unknown property a `StateError`; `map_point` and `boundary` never changed). QA, through "Edit property": `QA S04-2 AC6: an edit away from the address (the name) keeps a point this version can't read, as stored` and `QA S04-2 AC6: Saves that keep and then drop the address's point leave the placed point and the boundary exactly as stored`. | PASS |
| 7 | The developer's six `S04-2 AC7` widget tests in `address_point_row_test.dart` (only an address's point: the point, "From the address (approximate)" and the three buttons; "Remove" keeps the address and the row says "Not placed"; "Use my current location" and "Place on map" each store a placed point, "Placed on the map", with the address's point kept; with both, "Remove" removes the placed one and the row shows the address's; with a boundary, "From the property boundary" and no buttons, whatever is stored). QA read `_remove`: `clearMapPoint` when `map_point` is stored, else `clearAddressPoint`. | PASS |
| 8 | The developer's three `S04-2 AC8` tests. QA worked the pinned values out again with Python's `uuid.uuid5` over the netstring name and got the same ids: `3bafef99-97e5-5c95-b0d4-b05d38c62e8a` (the test's property id and `feeder`), `89aac47d-e6b0-52bb-9810-d0e124ee5837` (`p`, `k`) and `1699c288-9dba-57d6-a42f-395580e1a451` (`practice_completions`, `p`, `k`). | PASS |
| 9 | The developer's four `S04-2 AC9` tests (`''`, one and three spaces refused for `symbol` and `picture`, raw and through the write path; a null picture accepted; `someNewType` and `game-icons:not-yet` accepted; the foreign key). QA: the same on an upgraded file (AC1's QA test), and `QA S04-2 AC9 (today): a symbol or picture of only tabs, newlines or a no-break space passes the CHECK as the story writes it …` (the developer's flag 1). | PASS |

### S04-4 The map finds the property

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's seven `S04-4 AC1` tests in `map_start_test.dart` (a readable boundary over every combination of features and points; unreadable boundaries fall through; visible features fitted, one point at zoom 17; every feature hidden by the filters fits every feature with a shape; the map point, placed or the address's, at `propertyZoom` (15); Texas; `startMove` for each `MapStart`). QA read `mapStart`: `cameraTarget(boundary, visible) ?? cameraTarget(null, features)`, then the map point, then Texas; the screens pass the boundary as read (an unreadable one is null). | PASS |
| 2 | The developer's `S04-4 AC2` tests in `map_finds_property_test.dart`: the Map tab (features with a shape before the map point; an unreadable boundary falls through to the map point; Texas) and "Place on map" (the address's point at 15; a placed point, with an address's, at the placed point at zoom 17; features, then a boundary, before the address's point). QA: `QA S04-4 AC2 (S04-2 AC4): "Place on map" with a placed point this version can't read and an address's point starts at Texas …`. Grep: `cameraTarget` is called only inside `mapStart`; `_start` in `place_on_map_screen.dart` and the Map tab both move with `startMove(mapStart(...))`. | PASS |
| 3 | The developer's `S04-4 AC3` widget tests (only an address's point: centered at 15, one `SceneProperty`, approximate; only a placed point: not approximate; both: the placed one; a boundary: no marker, fitted) and `S04-4 AC3: buildMapScene carries the property markers, whatever the filter hides`. QA: `QA S04-4 AC6, AC3: when the current property changes …` (the marker is the current property's, approximate only for the address's point) and `QA S04-4 AC3, AC5 (S04-2 AC4): a placed point this version can't read is not replaced by the address's …` (no marker, Texas, nothing rewritten). | PASS |
| 4 | Real surface (`property_marker_surface_test.dart`): `S04-4 AC4: it is drawn at its point, above lines and below feature points` (the layer order), `… it takes no taps: a tap and a long-press on it reach the map, at its point`, `… a tap on it over a line or a point reaches the line or the point` and `… a screen reader hears "Property location" and the property's name`. Fake surface: `S04-4 AC4: a long-press on the marker reaches the map: the new point form opens there` and `… the legend lists "Property location" while the marker shows, and not with a boundary`; pure: `S04-4 AC4: "Property location" is listed while the marker shows`. QA: `QA S04-4 AC4: the legend lists "Property location" after the features' rows …`. QA read the surface: the marker has its own `MarkerLayer` between the lines' layer and the points', with its child in `IgnorePointer`. | PASS |
| 5 | The developer's `S04-4 AC5` tests (the three buttons in order, "Add a point" last, and the sentence; "Place on map" opens `/properties/<id>/place-on-map`; a feature with an unreadable shape leaves the card; no card with an address's point, a placed point, a boundary or a feature; the card goes when a point is set and comes back when it is removed) and the changed Q122 test (`QA S03-13 AC2 (Q122), S04-4 AC5: … no "Put your property on the map" card, and the camera fits every feature …`). QA: `QA S04-4 AC6, AC5: with every feature hidden by the filters, a map point set or removed never moves the camera …, and no card shows`. | PASS |
| 6 | The developer's five `S04-4 AC6` tests (set, moved and removed with nothing else: each move where `mapStart` says, five in all, and none for a rename; "Place on map" saved from the card; with a feature or a boundary, no move; features added, moved and deleted, no move, the card going and coming back with the camera still; the boundary deleted moves to the map point). S03-8 AC6's property-change test still passes. QA: `QA S04-4 AC6, AC3: when the current property changes, the camera goes where mapStart says for the new one …` (an address's point, a placed point, Texas, and back) and the filters-hidden test above. QA read `_fitOnce` (the developer's flag 5). | PASS |
| 7 | The developer's `S04-4 AC7` tests in `empty_card_layout_test.dart`, light and dark: at 320 x 568 and 2.0x with Roboto on the real surface, no exception, "Add a point" whole, "Draw boundary" and "Place on map" whole after one scroll, the sentence reachable, the card scrolls back to its title, and "Place on map" opens its screen; `androidTapTargetGuideline` and `textContrastGuideline` pass at 320 dp and 2.0x, at the card's end and at its top (fake surface). QA measured the card at six sizes (the developer's flag 2). | PASS |
| 8 | Built. `S04-4 AC8: a tap on the dot over a point reaches the point, as a tap beside the dot does; the dot takes no taps` and `… a tap on the dot with nothing under it reaches the map` (real surface). QA read the surface: the dot's `Marker` (key `my-location`) holds `IgnorePointer(child: _MyLocationDot())` in its own top layer. Without it the dot's decorated box would claim the hit and stop the `Stack` before the points' layer, which is why the test fails without it, as the handoff says. Carried-over item 25 can leave the list. | PASS |

### The developer's flagged choices (round 2)

1. **SQLite's `trim()` lets a tabs-only value pass the CHECK.** Confirmed:
   `length(trim(x))` strips spaces only, so a symbol or picture of tabs,
   newlines or a no-break space passes (QA's `(today)` test). That is the
   CHECK the story and design 4.6 write, and the same as `map_features`'
   `type` and `name` CHECKs since S03-7, which the test pins beside it. No
   defect: CHECKs are a backstop (D8), the app writes symbol names from an
   enum and picture ids from the library, and design 4.6 has S04-9's
   repository throw an `ArgumentError` for an id outside the library.
   Changing the CHECK would need a table rebuild in a later schema, so
   S04-9's repository should also refuse a blank symbol by Dart's `trim()`
   (observation 4).
2. **S04-4 AC7: at 2.0x on 320 dp the address sentence scrolls.**
   Acceptable as AC7 is written: it asks that "Add a point" be whole and
   "the others", the other buttons, be at most a scroll away; the sentence
   isn't among them, and it can be scrolled to. QA measured the card's
   scroll room and what is cut off as it opens (scrolled to its end), with
   Roboto on the real surface:

   | Phone, text | Online: room; cut off | Offline (banner): room; cut off |
   | --- | --- | --- |
   | 360 x 640, 1.0x | 340 dp; nothing | 258 dp; the title, most of the first sentence |
   | 360 x 640, 1.3x | 376 dp; the title | 248 dp; the title, the first sentence, part of the address sentence |
   | 320 x 568, 1.3x | 282 dp; the title, the first sentence, part of the address sentence | 154 dp; those and part of "Draw boundary" |
   | 320 x 568, 2.0x | 282 dp; the title, the first sentence, most of the address sentence (320 dp tall) | 154 dp; those, "Draw boundary" and part of "Place on map" |
   | 360 x 780, 2.0x | 516 dp; the title, part of the first sentence | 388 dp; those and part of the address sentence |
   | 411 x 891, 2.0x | 627 dp; nothing | 499 dp; the title, part of the first sentence |

   On a 360 dp phone each of the three buttons takes its own row. The
   address sentence alone (320 dp at 2.0x on 320 dp) is taller than the
   room, so it is read by scrolling through it. More worth knowing: with no
   signal, on an ordinary 360 x 640 phone at 1.0x text, the card now opens
   with its title out of view (observation 1).
3. **"Place on map"'s label moved to `core/app/property_labels.dart`.**
   Agreed; it is what the story's note asks (D10). `features/map/` imports
   only `core/app/property_labels.dart` (`show placeOnMapLabel`), and
   `property_texts.dart` re-exports that file, so the properties feature
   keeps its one texts import. `test/core/layers_test.dart` passes.
4. **The S03-8 AC6 test's drag changed from 600 to 2000.** Acceptable. The
   test still first expects the title above the viewport, then drags down
   and expects it back in view; a longer drag stops at the scroll's start,
   so it can't pass by overshooting. 600 no longer reaches the top because
   the card is about 410 dp taller at 2.0x on 320 dp (the 320 dp sentence,
   its gap and a third button's row; about 120 dp at 1.0x on 360 dp).
5. **The camera moving when the map point changes.** Correct, by reading
   `_fitOnce` and by the tests. Once per property it moves to the start;
   after that it moves only when `MapView.propertyPoint` (the placed or the
   address's point; null with a readable boundary) differs from the last
   one seen, and only when the start is then the map point or Texas. So
   with a boundary, or any feature with a shape (shown or hidden), it
   stays. Adding a boundary hides the marker and leaves the camera, as the
   handoff says. Two small points, neither a defect: deleting the boundary
   through its sheet on a property with a map point and no features moves
   the camera twice to the same place (`_fitOnce` for the new map point,
   then `_refitWithoutBoundary`), which can't be seen; and a map point
   changed while the Map tab isn't showing moves the camera when the tab
   shows again, which is what AC6's "Place on map saved from Property
   details" asks.

### Review of the code against CLAUDE.md (round 2)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `inner_point.dart`, `map_filter.dart`, `property_details_input.dart` and `ids.dart` import only domain files (`map/geo_point.dart`, `geometry.dart`, `boundary.dart`, `geojson.dart`); no clock, time zone, Flutter or Drift. `sameLocality` and `addressPointOnSave` take everything as arguments. The domain checks and `layers_test.dart` pass. |
| No feature imports another | `features/map/` gains `core/app/property_labels.dart`, `core/map/property_marker.dart` and `core/domain/map/inner_point.dart`; `features/properties/` gains nothing from `features/map/`. `layers_test.dart` passes. D21: `property_marker.dart` is a plain widget; flutter_map's `Marker` and `MarkerLayer` stay in `core/map/surface/`. |
| Rules advise, validations block | "A point from the address needs an address" is a data validation (a required relation) in `validate`, so every writer meets it; the form can't produce it. Nothing new blocks a save on a rule: the address's point is worked out on Save and never refuses it. The marker and the camera are display only. |
| 48 dp targets | The card's new "Place on map" is a `FilledButton.tonalIcon` with Material's padded tap target; `androidTapTargetGuideline` passes in both themes at 320 dp and 2.0x. The marker and the location dot take no taps, so they need no target. Property details' row is unchanged (S03-29's tests). |
| Offline first, no secrets | Nothing new reads the network: the address's point is stored, and the camera, marker and card read the local database. No key or id was added. |
| Wire names (D6) | `address_point`, `map_symbol_choices`, `property_id`, `symbol`, `picture` and the derived id's first part are as the story names them; `wire_names_test` is updated for them. |
| D27 | One row per property and symbol by the UUID v5 id (no UNIQUE, D8); `property_id` and `symbol` set once; `picture` the one field that changes, nullable; no list CHECK (D17); `OwnPropertyColumn` (D14); no repository or provider yet, as the story says. |
| D16 and D22 | `address_point` is shared, in the address's merge group, with no history. It is written in D15's one form, read with `readPointText` (never throws), and an unreadable text is never rewritten while the address stays (AC6 tests). `propertyMapPoint`'s order is D22's, no source is stored, and an unreadable placed point never falls through. |
| D9 | One schema change, one step, in the one transaction with the foreign key check; the interruption tests run through it; the step creates no rows, so nothing needs a derived id. |

### Defects (round 2)

None.

### Observations (round 2; not defects)

1. **The empty card's title is out of view offline at ordinary sizes**
   (S04-4 AC5, AC7). With the offline banner, at 360 x 640 and 1.0x text,
   the card opens scrolled to its end and "Put your property on the map"
   is above its fold. The card is 340 dp tall there and its room 258 dp;
   without the sentence and the third button's row (about 120 dp) it would
   fit. Ranches often have no signal. AC7 doesn't ask for the title and
   the card scrolls, so this isn't a defect. For the analyst and the
   owner: a shorter sentence, the sentence only while lookup is available
   (it speaks of suggestions, which need signal), or a card that keeps its
   title in view.
2. **The sentence promises suggestions that S04-3 brings.** "Or add the
   property's address in Edit property and pick a suggestion" is true only
   once S04-3 is built. v0.3.1 ships with S04-3, so it is fine there; if
   the owner's AC9 check means S04-3 isn't built, the sentence must change
   too. CI's debug APKs from `sprint-04` show it before then.
3. **The address rule compares each Save with the stored address only**
   (S04-2 AC5, as designed). Two Saves that each count as "the same place"
   can move the address to another town and keep the point: change City
   from Llano to Mason keeping ZIP 78643 (the ZIP decides: kept), then
   clear the ZIP (Mason against the stored Mason: kept). Pinned by `QA
   S04-2 AC5 (observation): …` in `address_point_form_qa_test.dart`. It
   needs a mistyped City or ZIP to start with, and "Remove" clears the
   point, so it matches design 4.2's table; noted for the architect in case
   the rule is revisited. A related corner, also as designed and pinned by
   the developer: a pick with a point followed by a hand edit back to the
   stored address drops the stored point.
4. **For S04-9:** its repository should refuse a symbol or picture that is
   blank by Dart's `trim()` (tabs, newlines), since the CHECK (flag 1)
   only refuses spaces.
5. **British names.** `CentreOn`, `texasCentre`, `_placeAtCentre` and some
   comments ("centre") remain, and the S04-4 handoff says "centre" once;
   the new code otherwise uses "center". S04-10 sweeps them.
6. **The handoffs don't record `flutter analyze` and `flutter test`
   results** (as in round 1). QA's run above shows both pass on the merge.
7. **`MapView.isEmpty` is "the start is Texas".** Correct today: the start
   is Texas only with no readable boundary, no feature with a shape and no
   map point. If a later start (MAP-14's overview) can be Texas for
   another reason, the card's condition should be written out instead.

### Owner's device checklist for S04-2 and S04-4 (CI's debug APK from `d341256` or later)

Neither story has a `[manual]` criterion; these are the developer's manual
checks, which only a phone shows. Install the debug APK ("WPT debug",
artifact `app-debug-apk`) over a debug install that holds v0.3.0 data, or
restore a v0.3.0 backup into it. Record each result.

1. Upgrade: every property, entry, feature, photo and plan reads as before,
   and Property details' map point row says what it said (no property has
   an address's point yet).
2. Property details on a property with no boundary: "Place on map", move,
   Save: "Placed on the map". "Remove": "Not placed".
3. Map tab on a property with no boundary and no features: the card shows
   "Draw boundary", "Place on map" and "Add a point". Use "Place on map"
   and Save: back on the Map tab, the map is at the point at about a mile
   across, the house marker shows, the card is gone, and the legend lists
   "Property location".
4. Long-press on the marker: the new point form opens there. Tap it: the
   map behaves as for a tap beside it (no sheet).
5. Draw a boundary: the marker goes and the camera stays. Delete it: the
   map goes back to the marker.
6. "Go to my location" near a point feature: tap the blue dot where it
   covers the point, and the point's sheet opens.
7. With the phone's largest text on a narrow phone, the card's "Add a
   point" is whole, and the other buttons and the sentence scroll into
   view. In airplane mode at normal text size, record whether the card's
   title shows without scrolling (observation 1).
8. Switch property from Home's sheet, then open the Map tab: it opens on
   the new property (its boundary, features, point, or Texas).

### Sprint 4 status after round 2

| Story | Status | Open defects |
| --- | --- | --- |
| S04-1 | Failed QA (being fixed) | D04-1 (minor); AC8 (CI) and AC9 (owner's check) pending |
| S04-2 | Done | none |
| S04-4 | Done | none |
| S04-7 | Failed QA (being fixed) | D04-2 (major) |

## Round 3: D04-1, D04-2, S04-5

On 2026-12-03, in its own git worktree, after `git reset --hard 27a8da5`
("Merge S04-5 into sprint-04", `sprint-04`'s tip, holding the fixes'
`a2efda3` and S04-5's `75008d7`).

| Story | Result | Status |
| --- | --- | --- |
| S04-1 Address lookup | D04-1 fixed; AC1 to AC7 pass; AC8 passes for the branch push, and its release APK part is proven at the v0.3.1 release run; AC9 waits on the owner | Ready for QA (passed QA except AC8's release part and AC9, pending) |
| S04-5 The property picker on the Map tab | 6 of 6 pass | Done |
| S04-7 The feature form's activity list | D04-2 fixed; 6 of 6 pass | Done |

Round 3 found no new defects. D04-1 and D04-2 are closed.

### Results of analyze and test (round 3)

Run from `app/` after `git reset --hard 27a8da5`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5490 passed, 13 skipped, 0 failed (20:34). The 13 skips predate Sprint 4; round 1's four D04 skips now run and pass, and QA's 6 new tests run |

QA added 6 tests in one new file,
`app/test/features/map/property_picker_qa_test.dart` (S04-5 AC2 to AC4).
No production code was changed. A throwaway probe measured the feature
form's fields (below) and was deleted.

### D04-1 re-check (S04-1 AC2)

Fixed. `_leadingNumber` now takes the first word as the house number only
when it matches `^\d+[A-Za-z]?$`, as round 1 suggested, so "1st", "2nd",
"3rd", "4th" and "21st" stay in the street and "1234" and "1234B" are
still numbers. Round 1's `QA S04-1 AC2 D04-1: a typed street that starts
with an ordinal ("1st St") is not a house number` runs without `skip` and
passes (five ordinals; "1234B" kept); the "today" test that pinned the bug
is gone, as asked. The developer's own `S04-1 AC2` street tests ("1234",
"1234B", "1234 county rd 102 llano") still pass in the full run. The note
for the developer says "(changed for D04-1)", so the story and the code
agree. AC1 to AC7 stay PASS.

**S04-1 AC8.** `gh run view 47125294908` (push of `99e10c0` to
`sprint-04`): "Analyze, test and build debug APK" succeeded (43m39s),
artifact `app-debug-apk`, which holds the plugin (S04-1's packages were in
that commit). "Build release-signed APK" and "Publish GitHub Release" were
skipped (0s): they run only from the Release button. So AC8's push part
passes, and its release APK part is proven by the v0.3.1 release run
(`gh workflow run ci.yml --ref main -f version=v0.3.1`), which the main
session watches and records here. **AC9** waits on the owner's phone
(round 1's checklist). S04-1 has nothing else open.

### D04-2 re-check (S04-7 AC4, AC6)

Fixed. The Activity items have no ellipsis and no line limit,
`itemHeight` is null and the field isn't dense, with 8 dp of padding
above and below each item.

- Round 1's three `QA S04-7 AC4 D04-2: …` tests (360 dp 1.0x, 411 dp 1.3x,
  320 dp 2.0x) run without `skip` and pass; the "today" test is gone.
- The developer's new `S04-7 AC4 D04-2: at 320 dp and 2.0x text
  (light/dark) …` checks, in both themes, the closed field and the open
  menu: the paragraph is the whole label, with no ellipsis and no line
  limit; it is wider than its box on one line, so it wraps; it lies inside
  the 320 x 568 screen, and in the field it lies inside the field's frame;
  choosing it from the menu keeps it. QA read the test and agrees it is
  stricter than round 1's (it caught the dense field's clipping, which
  `didExceedMaxLines` misses).
- S04-7 AC6's tests (the developer's two and QA's two, 320 dp, 2.0x, both
  themes, `androidTapTargetGuideline` and `textContrastGuideline`) pass on
  the taller field.

**What else changed on the form.** QA measured each field's frame
(`InputDecorator`) with Roboto, on an edited "Other point":

| Phone, text, Activity | Type | Name | Activity | Practice |
| --- | --- | --- | --- | --- |
| 360 dp, 1.0x, "Supplemental food" | 56 | 56 | 80 | 56 |
| 360 dp, 1.0x, "No activity" | 56 | 56 | 80 | 56 |
| 360 dp, 1.0x, Supplemental shelter, marked (2 lines) | 56 | 56 | 96 | 56 |
| 320 dp, 2.0x, "Supplemental food" | 80 | 80 | 144 | 80 |
| 320 dp, 2.0x, Supplemental shelter, marked | 80 | 80 | 240 | 80 |

The menu's items are 48 dp for one line and grow with their text (64 dp
for the marked label at 360 dp 1.0x; 208 at 320 dp 2.0x). No exception, no
overflow, and the guidelines pass. So nothing breaks, but the Activity
field is now 24 dp taller than the Type and Practice fields beside it even
for a one-line label, and 64 dp taller at 2.0x, because the item's 8 dp
padding and the non-dense padding also apply to the closed field. That is
cosmetic (observation 1), not a defect: AC4 asks that the marking be read,
and it is.

### S04-7 The feature form's activity list (round 3)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Round 1's evidence; the domain code is unchanged by the fix. | PASS |
| 2 | Round 1's evidence; the full run passes the developer's and QA's AC2 tests on the taller field. | PASS |
| 3 | Round 1's evidence; unchanged. | PASS |
| 4 | Round 1's tests, and D04-2's re-check above: the marking reads in full, wrapped, in the closed field and the open menu at 360 dp 1.0x, 411 dp 1.3x and 320 dp 2.0x, both themes. | PASS |
| 5 | Round 1's evidence; unchanged. | PASS |
| 6 | The four AC6 tests pass with the wrapping items. | PASS |

### S04-5 The property picker on the Map tab

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-5 AC1: PropertyTitle is in core/widgets/; Home and the Map tab use it, and Home keeps no copy of its own`, `S04-5 AC1: features/map/ imports nothing from features/home/ or any other feature (D10)` and `S04-5 AC1: Home's title is as before …` (the name, the arrow, 48 dp, the sheet). `test/core/layers_test.dart` passes. QA compared `PropertyTitle` with the deleted `_PropertyTitle`: the same `Semantics(button, onTapHint 'Switch property')`, `InkWell`, 48 dp minimum, 4 dp padding, ellipsis and arrow; the only additions are `enabled` (true on Home) and the dimmed arrow when off. Home's earlier title tests (S01-7 AC8) pass in the full run. | PASS |
| 2 | The developer's `S04-5 AC2: the title opens "Switch property"; choosing B makes B current, Home shows B, and the camera goes where mapStart says for B` (`lastPropertyId` is B; the camera ends at `CenterOn(B's placed point, propertyZoom)`; choosing A fits A's boundary again). QA: `QA S04-5 AC2: choosing the property that is already current … changes nothing` (no camera move, same scene) and `QA S04-5 AC2, AC4: a feature selected on A, its sheet closed, then B chosen from the Map tab's own title …` (B at `propertyZoom`, then A fitted to its boundary again, nothing selected either time). QA read `showPropertySwitcher`: the sheet is on the root navigator and calls `selectCurrentProperty`. | PASS |
| 3 | The developer's four `S04-5 AC3: <tool>: the title is disabled and opens no sheet, as the legend button; once the tool ends it is back on` (drawing, shape edit, Move, crosshair; widget and semantics). QA read `_canSwitchProperty`: `!_toolRunning && _moving == null && !_placingAtCenter`. QA: `QA S04-5 AC3: while "Move" runs (light/dark), the disabled title keeps the name readable …` (`textContrastGuideline` passes; the name keeps its color). | PASS |
| 4 | The developer's ten `S04-5 AC4: <tool> on A, then B made current from <Home's sheet / a link> …` (Move with a dragged point, the crosshair, a selection with its sheet, a drawing with a point, a shape edit with a dragged vertex: B shows with no tool, A too, and A's feeder and fence are unchanged in the database), `… "Move Feeder 4 here?" still open when B becomes current by a link: its "Move" saves nothing …` and `… "Point at my location" waiting for a fix when B becomes current: the fix that comes opens no form`. QA: `QA S04-5 AC4: "Discard this drawing?" still open when B becomes current by a link: "Discard" / "Keep drawing" closes it over Home, saves nothing, and the Map tab shows B with no drawing`. QA read `didUpdateWidget` (every tool's state cleared, then the Map tab's own navigator popped down to its page after the frame), `_confirmMove` (saves only if the same property is current and the same point is moving) and `_addPointAtMyLocation` (no form after a change of property). The developer's decision is reviewed below. | PASS |
| 5 | The developer's `S04-5 AC5: "Add property" opens the property form` and `S04-5 AC5: with one property, the sheet shows it, checked, and "Add property"`. | PASS |
| 6 | The developer's two `S04-5 AC6: a 60-character name (light/dark) …` (Roboto, 320 dp, 2.0x: no exception, the paragraph ends in an ellipsis, the title at least 48 dp high and clear of the filter button, both guidelines pass, and the title still opens the sheet). | PASS |

### The developer's decision: dialogs left open over Home after a link switch

**Accepted, no defect.** "Move Feeder 4 here?" and "Discard this
drawing?" are root dialogs; if a link (a notification's
`/home?propertyId=B`) makes B current while one is open, it stays over
Home. QA accepts this because:

- Only a link can do it. Home's sheet can't be reached while the dialog
  covers the app, and the Map tab's title is off while Move or a drawing
  runs (AC3). A link needs the user to pull down the notification shade
  and tap a reminder while the dialog is up.
- Nothing is saved or drawn whatever is tapped: the developer's test for
  "Move", and QA's two tests for "Discard" and "Keep drawing" (the guards
  `identical(_drawing, drawing)`, and the property and point checks in
  `_confirmMove`).
- Closing root routes on a property change could close the switcher sheet
  itself, and moving the dialogs onto the Map tab's navigator would change
  how they look (they would no longer cover the navigation bar).

What the user sees is a question about A's point over B's Home, which
closes harmlessly. A tidier fix for later: keep the dialog's own route and
remove just that one (`Navigator.removeRoute`) when the property changes
(observation 2).

### Review of the code against CLAUDE.md (round 3)

| Rule | Finding |
| --- | --- |
| The domain stays pure | D04-1's change is a regular expression in `core/domain/address_lookup.dart`; no new import. |
| No feature imports another | `PropertyTitle` is in `core/widgets/`; Home and the Map tab import it from there. The S04-5 AC1 layer test and `layers_test.dart` pass. |
| Rules advise, validations block | The marking stays wording, wrapped, with no error color and no block (S04-7 AC4 tests save it). |
| 48 dp targets | The title's 48 dp minimum is kept (AC6 test); the Activity menu's items are at least 48 dp; the guidelines pass at 320 dp and 2.0x. |
| D25 | One current property: the Map tab's title calls the same sheet and `selectCurrentProperty`, keeps no choice of its own, and a change by any route ends every tool. |

### Defects (round 3)

None. D04-1 and D04-2 are closed.

### Observations (round 3; not defects)

1. **The Activity field is taller than its neighbors** (D04-2's fix). For
   a one-line label it is 80 dp beside the Type and Practice fields' 56 dp
   (144 against 80 at 2.0x), because each item's 8 dp padding and the
   non-dense padding also apply to the closed field. A `selectedItemBuilder`
   that drops the item's vertical padding would bring the closed field
   close to the others while the menu's items keep theirs. Cosmetic; for
   the developer when the form is next touched (S04-6 draws its discs
   there).
2. **A root dialog of the last property's can outlive a link switch**
   (S04-5, accepted above). Removing just that dialog's route on a change
   of property would close it without touching the switcher sheet.
   Candidate for the carried-over list.
3. **"Finding your position…" doesn't turn the title off.** Choosing
   another property while it shows is allowed, and the fix that comes then
   opens no form (the developer's guard). That is consistent with AC3's
   list, which doesn't name it.

### Sprint 4 status after round 3

| Story | Status | Open |
| --- | --- | --- |
| S04-1 | Ready for QA (passed QA except AC8's release part and AC9) | AC8's release APK at the v0.3.1 release run; AC9, the owner's check |
| S04-2 | Done | none |
| S04-4 | Done | none |
| S04-5 | Done | none |
| S04-7 | Done | none |

## Round 4: S04-6

On 2026-12-03, in its own git worktree, after `git reset --hard 7ca06c2`
("Merge S04-6 into sprint-04", holding S04-6's `311ee00` on top of
`9c0288e`).

| Story | Result | Status |
| --- | --- | --- |
| S04-6 Symbols: the picture library, the rule and the credits | AC1 to AC11 pass; AC12 needs the owner's phone | Done |

Round 4 found no defects.

### Results of analyze and test (round 4)

Run from `app/` after `git reset --hard 7ca06c2`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean (codegen is up to date) |
| `dart run tool/generate_symbol_library.dart` run again | no change to `symbol_library_data.dart` (`git diff` empty) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5557 passed, 13 skipped, 0 failed (43:30, on a machine shared with another run). The 13 skips predate Sprint 4; QA's 16 new tests run |

QA added 16 tests in one new file,
`app/test/features/map/map_symbols_qa_test.dart` (AC2 to AC6, AC7, AC9,
AC10). No production code was changed.

### The merge resolution in `feature_form_screen.dart`

Correct. The Activity items keep D04-2's shape (an 8 dp vertical
`Padding` around the row, the label in an `Expanded` `Text` with no
ellipsis and no line limit, `itemHeight: null`, not dense) and draw
S04-6's `ActivitySwatch` (24 dp, the activity's picture from
`symbolChoices.pictureFor(activitySymbol(activity))`) in place of the old
private `_Swatch`, which is gone with no leftover reference. The Type list
draws `MapSymbolIcon(symbolChoices.pictureFor(featureSymbol(type,
_activity)))`. `map_symbols_test.dart`'s `_row` and `_pictureOf` look
through a `Padding` and nothing else, so they don't hide a missing row.
In the full run, D04-2's tests (round 1's three `QA S04-7 AC4 D04-2: …`
at 360 dp 1.0x, 411 dp 1.3x and 320 dp 2.0x, the developer's `S04-7 AC4
D04-2: at 320 dp and 2.0x text (light/dark) …`, and the four S04-7 AC6
accessibility tests) and S04-6's AC6 and AC7 form tests all pass. The
swatch is 24 dp, as `_Swatch` was, so round 3's field heights are
unchanged.

### S04-6 Symbols: the picture library, the rule and the credits

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's three `S04-6 AC1: …` tests (each specific type gives its own symbol whatever the activity; the three "Other" types give the activity's symbol or `noActivity`; `MapSymbol` has 22 values, named by type or activity, unique, and no `property`). QA read `map_symbol.dart`: it imports only `../activity.dart` and `map_feature.dart`, and `featureSymbol` is an exhaustive switch. | PASS |
| 2 | The developer's six `S04-6 AC2: …` tests: JSON against the constants field by field, defaults and suggestions, every `MapSymbol` covered, the 115 shipped ids pinned in `_shippedIds` (length 115, no repeats, each in the library; new ids pass), every id matching the pattern, the committed file equal to `generateSymbolLibrary(json)`, and the generator refusing a key that differs from its id. QA checked independently with a Python script reading the JSON and the generated Dart: 115 pictures in the JSON's order (22 Material glyphs, 63 game-icons.net, 30 Material Design Icons), 24 symbols with each default first among its suggestions and every suggestion a picture, no unused picture, and every id matching the pattern. QA re-ran the generator: no diff. QA's `QA S04-6 AC2: every MapSymbol name is a library symbol, and the library's two symbols S04-8 adds are already there`. | PASS |
| 3 | The developer's `S04-6 AC3: 93 path pictures, each string only path commands and numbers …` and `… the box is 512 for game-icons.net and 24 for Material Design Icons …`. QA's script found the same 93 path strings, all made only of SVG path characters, with the same boxes, authors and licenses. QA's `QA S04-6 AC3: the property marker is outside the library, its glyph is drawable, and no symbol defaults to it`. `materialGlyphs` holds the 22 glyph names plus `home`, as constant `IconData`. | PASS |
| 4 | The developer's eight `S04-6 AC4: …` tests (O28's table for each symbol with `none`; a stored id of any library picture for any symbol; "game-icons:not-yet" and none give the default; another symbol's choice changes nothing; "someNewType" kept and ignored; never throws; equal by value; the property marker fixed). QA read `pictureFor` and `defaultPictureOf`: a lookup with a fallback to the default, then to the pin, so nothing can throw. QA's `QA S04-6 AC4: the property marker's id, an empty id, a null id and an id of the wrong case all give the default` and `QA S04-6 AC4: a glyph can stand for a path default and a path for a glyph default`. | PASS |
| 5 | The developer's three `S04-6 AC5: …` tests (symbol and picture on each `ScenePoint`; Feeder set to the barrel changes only the feeders; `map_scene.dart` and the library import no Flutter). QA read `map_scene.dart`'s imports: `dart:math` and `core/domain/map/` only (D21). QA found the moving point's `movingScenePoint` untested and added `QA S04-6 AC5: a moving point carries the symbol and picture it has when still` (with `none`, and with the barrel and a changed "No activity") and `QA S04-6 AC5: the moving point follows the choices it is given`. | PASS |
| 6 | The developer's tests in `map_symbols_test.dart`, one group per renderer: the real flutter_map surface (the boar on the red disc, the barrel by hand, the default without choices, the property marker drawing `propertyMarkerPicture`), `FeatureBadge`, the filter sheet's chips (Q173's pin on the three "Other" type chips), the legend (and its "Property location" row) and the form's Type and Activity lists. QA read every renderer's diff: each draws `MapSymbolIcon` with a picture it is handed, and only the callers call `pictureFor` (D26); nothing in `lib/` outside `core/domain/` reads `symbolPictures` or `defaultPictureOf`. QA added an activity's choice reaching the scene, the badge, the legend and the chips alike while a feeder with the same activity keeps its own; "No activity" changed reaching the three "Other" chips, the "No activity" chip and the scene's "Other point" but not a gate with no activity (Q173's note); and the map screen end to end (`QA S04-6 AC6, AC7: stored points reach the surface with their pictures, and the legend has the boar …`). The form's Type list draws the bare picture without a disc, as it did before (the developer's flagged choice); the red disc with the boar shows in the Activity list beside it. QA accepts this: AC6's "on the red disc" reads for the renderers that draw discs. | PASS |
| 7 | The developer's five `S04-6 AC7: …` tests (each activity row its color and picture; "No activity" the gray disc with the pin; no "Other point" row from `MapLegend.of`; the form's Activity list and the chips the same discs; black at 4.5:1 or more on every activity color and the gray). S03-8 AC5's contrast test still passes in the full run. QA's end-to-end test adds that the map screen's legend has no `legend-type-otherPoint` row. | PASS |
| 8 | The developer's `S04-6 AC8: each of the 93 path pictures at 24 / 32 dp paints its color inside its box and nothing outside it` (QA read it: a `toImage` of a grid with a 12 dp margin round each icon; any non-transparent pixel outside the box fails, any solid pixel of another color fails, and each picture must cover at least 4% of its box), `… a glyph picture draws as Icon does`, `… a path picture is size dp square and silent unless given a label`, `… the scale is a constant per set: game-icons.net 0.85, …` and `… each path is built once and kept by id`. QA read `MapSymbolIcon`: each string parsed on its own and added to one `Path`, cached by id, scaled from the box times the set's scale, centered, no clip, default nonzero fill. | PASS |
| 9 | The developer's four `S04-6 AC9: …` unit tests (`joinNames` with 1, 2, 3 and 5 names; the exact two lines; every set, author and license in a line, with both links; ordering) and two widget tests (the credits end "Data sources" with their 4 links, which open; they show when every data file fails, with no spinner). QA's script counted the game-icons.net authors: Delapouite 44, Lorc 12, Caro Asercion 4, Sbed 2, Skoll 1, which is the line's order; Material Design Icons' 30 are all Pictogrammers. QA's `QA S04-6 AC9: a new game-icons.net author joins the line, and a set the links table lacks has no links` and `QA S04-6 AC9: only glyphs give no lines`. | PASS |
| 10 | The developer's three `S04-6 AC10: …` tests (the row 48 dp or more, after the last credit's link and "Data sources"; it opens `LicensePage`, which lists "Material Design Icons" once after a second `registerAppLicenses()`; the entry's text equals the bundled file). QA's `QA S04-6 AC10: the file is the standard Apache License 2.0 text (sha256 pinned) and pubspec bundles its folder`: 11358 bytes, sha256 `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30`, as expected; the file is also byte for byte the `LICENSE` of an Apache 2.0 package in the pub cache. QA read `app_licenses.dart`: registration is guarded by a flag, `main()` calls it before `startApp()`, and the text is read from the asset bundle only when the page asks. The row reads "Licenses" (O34; Q174). | PASS |
| 11 | QA read `pubspec.yaml` (`path_parsing: ^1.1.0`) and `pubspec.lock` (1.1.0, direct main, hosted on pub.dev); pub.dev's API gives its publisher as `flutter.dev`; CLAUDE.md's stack table has the row "Map icon paths (S04-6's picture library: SVG path text to a `Path`) / path_parsing (flutter.dev)"; the handoff records it. `pdf` (approved, later) depends on `path_parsing` too, so the report can reuse it. | PASS |
| 12 | Each default recognizable at the map's 32 dp disc in both themes, and the path sets sitting like the Material glyphs, can only be judged on a phone. On the host, AC8's pixel test shows every path picture stays inside its box at 0.85 and 1.0 and covers at least 4% of it. Checklist below. | Needs device |

### Review of the code against CLAUDE.md and the decisions (round 4)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `map_symbol.dart`, `symbol_library.dart`, `symbol_library_data.dart` and `symbol_credits.dart` import only each other, `activity.dart` and `map_feature.dart`. The developer's AC5 import test and `layers_test.dart` pass. |
| D21: the scene is pure | `map_scene.dart` imports `dart:math` and `core/domain/map/` only; `ScenePoint` carries a `MapSymbol` and a `SymbolPicture`, both pure. flutter_map stays in `core/map/surface/`. |
| D26: renderers never choose | `_PointDisc`, `FeatureBadge`, `SymbolDisc`, `ActivitySwatch`, `PropertyMarker`, the chips, the legend and the form's lists all take a picture. `pictureFor` is called by the scene builder, `movingScenePoint` and the screens that own the choices; `featureIcon` and the old `propertyMarkerIcon` are gone. |
| D6: permanent names | `MapSymbol` names are the types' and activities' stored names plus `noActivity` (AC1 test); the 115 ids are pinned (AC2 test). |
| No feature imports another | `feature_form_screen.dart` imports `ActivitySwatch` from `legend_card.dart`, the same feature. `layers_test.dart` passes. |
| Packages | `path_parsing` only, published by flutter.dev, recorded in CLAUDE.md. No SVG package and no icon font. |
| Offline | The credits are constants and the license text is a bundled asset, so About and the licenses page need no network. |
| Secrets | None in the diff. |
| American spelling (O34) | The new code, tests and texts use "color", "gray", "centered", "license" and "Licenses". One rewrapped line of `buildMapScene`'s older doc comment keeps "colour", as the lines round it do. British names that predate the story (`centre` in `flutter_map_surface_test.dart`'s helper, `accuracyMetres`, `_placingAtCentre`) are left to S04-10. |

### Defects (round 4)

None.

### Observations (round 4; not defects)

1. **S04-9's scan for `SymbolChoices.none` won't see a defaulted
   parameter.** `FeatureFormScreen.add` and `.edit` default
   `symbolChoices` to `SymbolChoices.none`, and `app.dart`'s two form
   routes pass nothing; `buildMapScene` defaults `choices` too. A scan of
   `lib/features/` for the literal finds the defaults' declarations but
   not the routes that rely on them. S04-9 should make `symbolChoices`
   (and `choices`) required, or read the choices inside the form, so a
   caller can't silently show the defaults.
2. **Road's picture is smallest in the filter chips.** Lines and areas
   have no disc on the map, so `game-icons:road`, the lightest default
   (about 7% of its box), shows at 18 dp in its type chip (about 15 dp
   after the 0.85 scale), at 24 dp in the form's Type list and at 25 dp on
   the feature sheet's 40 dp badge. The device check below looks there,
   not only on the 32 dp disc.
3. **`SymbolChoices` with a key mapped to null is not equal to `none`**,
   though both draw every default. Harmless now; S04-9 may want to drop
   null entries when it reads the table, so a reset choice compares equal
   to no choice.
4. **Round 3's observation 1 stands.** The Activity field is still taller
   than its neighbors; the 24 dp swatch is the old swatch's size, so
   S04-6 doesn't change it.

### Owner's device checklist for S04-6 AC12 (CI's debug APK from `7ca06c2` or later)

In light and then dark theme (Settings, Theme), on a property with one
feature of each type, an "Other point" for each activity and one with
"No activity":

1. **Road first** (`game-icons:road`, the lightest default). Open the map's
   Filters: the Road chip's 18 dp picture reads as a road. Tap a road
   line: the feature sheet's badge shows it on its 40 dp disc. Open
   "Edit": the Type list shows it at 24 dp. Note any that looks faint or
   broken up.
2. **Crosshair** (`game-icons:crosshair`, the next lightest; no symbol's
   default in this story, offered to choose in S04-9). Nothing to see
   until S04-9's chooser; check it there at the 32 dp disc.
3. On the map, every point type's 32 dp disc: Feeder (propane tank),
   Water source (water tank), Nest box (bird house), Blind or stand
   (watchtower), Game camera (CCTV camera), Photo point (camera), Gate
   (ranch gate). Each is recognizable in both themes.
4. On the map, each "Other point" by activity: Habitat control (tree
   growth), Erosion control (landslide), Predator control (boar, on red),
   Supplemental water (drop), Supplemental food (corn), Supplemental
   shelter (village), Census (binoculars), and "No activity" (the pin, on
   gray).
5. The game-icons.net pictures (boar, corn, binoculars, watchtower) sit
   about as large and as centered on their discs as the Material glyphs
   (propane tank, drop, pin) beside them. If a set looks too large or too
   small, say which; the developer adjusts `gameIconsScale` or
   `materialDesignIconsScale` and AC8's pixel test guards the box.
6. Open the legend: each activity row is the same disc as the map's
   "Other point" of that activity; there is no "Other point" row; the
   area and line types have no rows; "Property location" is the home on
   white.
7. Settings, About: "Data sources" ends with the two "Map icons by …"
   lines, each with its two links. Turn on airplane mode, tap
   "Licenses": the page opens, and "Material Design Icons" shows the
   Apache License 2.0.

### Sprint 4 status after round 4

| Story | Status | Open |
| --- | --- | --- |
| S04-1 | Ready for QA (passed QA except AC8's release part and AC9) | AC8's release APK at the v0.3.1 release run; AC9, the owner's check |
| S04-2 | Done | none |
| S04-4 | Done | none |
| S04-5 | Done | none |
| S04-6 | Done | AC12, the owner's check (above) |
| S04-7 | Done | none |

## Round 5: S04-8

On 2026-12-03, in its own git worktree, after `git reset --hard 952170d`
("Merge S04-8 into sprint-04", the developer's `bae47ea` on top of round
4's `c2b0dae`; no conflict).

| Story | Result | Status |
| --- | --- | --- |
| S04-8 Trap and Erosion structure | AC1 to AC4 pass (AC4's "Map icons" part waits for S04-9); AC5 needs the owner's phone | Done |

Round 5 found no defects.

### Results of analyze and test (round 5)

Run from `app/` after `git reset --hard 952170d`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | 5573 passed, 13 skipped, 1 failed (23:01). The one failure was QA's own round 4 test `QA S04-6 AC2: every MapSymbol name is a library symbol, and the library's two symbols S04-8 adds are already there`, which pinned that `MapSymbol` lacked `trap` and `erosionStructure` before S04-8. QA updated it to expect both and that the library's symbols are exactly `MapSymbol`'s; its file then passed on its own (16 of 16). Every other test passed; the 13 skips predate Sprint 4 |

QA added 6 tests in two new files: `app/test/core/data/map_feature_new_types_qa_test.dart`
(AC1, AC2 at the repository) and `app/test/features/map/new_types_qa_test.dart`
(AC3, AC4 on small phones and on the map). QA also updated one of its own round 4 tests (below). No production code was changed.

### S04-8 Trap and Erosion structure

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-8 AC1: 19 types; Trap and Erosion structure are points, after Gate and before "Other point", with their labels, default names and activities`, and the counts changed in `map_feature_test` (S03-6 AC8, 17 to 19), `add_point_test` (S03-9 AC5, 8 to 10 labels), `feature_icons_test`, `map_symbol_test` and `map_filters_round13a_qa_test`. QA read `map_feature.dart`: the two values match design 4.4's table (stored name, label, default name, preset activity). QA's `QA S04-8 AC1: a Trap and an Erosion structure are stored as "trap" and "erosionStructure", and read back as themselves` reads the `type` column by SQL. | PASS |
| 2 | The developer's three `S04-8 AC2: …` tests: this build reads both names as themselves on a point and as the kind's "other" type on a line or area; with both names removed from the lookup (`fromName(…, known:)`, as v0.3.0 reads), each reads as "Other point"; `typeNameToStore` keeps `trap`, `erosionStructure` and `windmill` while the type it reads as is kept, and stores the new type's name when it changes. QA read the repository's diff: `update` now calls `typeNameToStore(storedName: row.type, readAs: stored.type, saved: fields.type)`, which is `readAs == saved ? storedName : saved.name`, the same expression it replaced. The existing D16 test `S03-10 AC4: renaming a feature whose type this version doesn't know … never rewrites them` (`windmill`, through the form and the repository) passes in the full run. QA added the repository path with these names: `QA S04-8 AC2: renaming a "trap" kept as Trap stores "trap"; choosing "Other point" stores "otherPoint"` and `QA S04-8 AC2: a "trap" or "erosionStructure" row this build reads as something else (on a polygon, "Other area") keeps its stored name when another field is saved …`. | PASS |
| 3 | The developer's `S04-8 AC3: MapSymbol has trap and erosionStructure, which featureSymbol gives for the two types whatever the activity`, `… their defaults are the box trap and the dam` and `… a choice stored for "trap" before this story, kept and ignored then, now shows`. `git show --stat bae47ea` lists no change to `symbol_library_data.dart`, `symbol_library_test.dart`, `symbol_credits_test.dart` or the About tests, and all of them pass, so the library and About's credits are unchanged (Skoll, the box trap's author, has been credited since S04-6). QA's `QA S04-8 AC3, AC4: stored traps and erosion structures reach the map with their symbols, pictures and colors …` (the box trap on red, the dam on orange, a trap with no activity keeps the box trap on gray). | PASS |
| 4 | The developer's four `S04-8 AC4: …` widget tests ("Trap" presets Predator control and "Trap 1", a second is "Trap 2"; "Erosion structure" presets Erosion control and "Erosion structure 1"; the Type list draws both pictures; the filter chips list both among the points, after Gate and before "Other point", with their pictures; the legend lists both with their pictures). QA's `QA S04-8 AC4: on a 360 x 640 dp phone at 1.0x text / on a 320 x 568 dp phone at 2.0x text, the open Type menu scrolls to "Other point", "Erosion structure" and "Trap", and each can be chosen` (presets checked again) and the map test above, where a stored filter hiding "Trap" hides only the traps. The "Map icons" screen (S04-9) isn't in this build: that part of AC4 is checked in S04-9's round, where its row counts rise by 2. | PASS (Map icons part with S04-9) |
| 5 | The trap and the dam at the map's 32 dp disc in both themes can only be judged on a phone. Checklist below. | Needs device |

### The two tests moved to a 411 x 914 dp screen

**Accepted.** `add_point_test`'s `S03-9 AC5 …` and `feature_sheet_test`'s
`S03-10 AC4: the form opens with the saved values …` now set the view to
1080 x 2400 px at 2.625, which is 411 x 914 dp, a common phone. With 10
point types the open Type menu is about 560 dp of items, more than the
test's default 800 x 600 screen shows, so it scrolls and the items far
from the chosen one aren't built; tapping by text then fails. QA saw the
same thing: QA's first small-phone test failed at 320 x 568 because
"Trap" wasn't built until the menu was scrolled. Neither moved test's
checks changed (the diff only adds the view size and, in S03-9 AC5, the
two labels). The menu scrolling is the normal dropdown behavior, not a
defect, and QA's two small-phone tests show the far items are reached by
scrolling and chosen with their presets, at 1.0x and 2.0x text.

### Review of the code against CLAUDE.md and the decisions (round 5)

| Rule | Finding |
| --- | --- |
| D6: permanent names | `trap` and `erosionStructure` are added to `wire_names_test`'s stored names for `MapFeatureType` (S03-21 AC7), which fails if one is renamed or removed; `MapSymbol` uses the same two names (S04-6's AC1 test). Nothing stores an index: the type column is text, and the filter stores names. |
| D16, D17 | No migration and no CHECK on the type column. `fromName` still never throws; `mappers.dart` reads an unknown name as the kind's "other" type. The D16 rule is unchanged (above). |
| Domain stays pure | `typeNameToStore` and the `known` parameter are in `core/domain/map/map_feature.dart`, with no new import. |
| No screen changed | The Type list, the chips and the legend are built from `MapFeatureType.values`; no switch elsewhere names the point types (QA searched `lib/`). |
| Secrets, network | None. |
| American spelling | The new code and tests use it. |

### Defects (round 5)

None.

### Observations (round 5; not defects)

1. **S04-9's "Map icons" list grows by 2** ("Trap" and "Erosion
   structure" under "Points"), since it is built from `MapSymbol`. Its
   tests that count rows change, and QA checks S04-8 AC4's last sentence
   in S04-9's round.
2. **MAP-2's wording** gains the two types at the next requirements
   re-export (design 4.4).
3. **An older build drops a hidden "trap" from a stored filter.** v0.3.0's
   `MapFilter.fromJson` skips names it doesn't know, so after a downgrade
   the filter shows the traps (read as "Other point") and rewrites the
   list without `trap` when the user next changes it. It's a setting on
   that phone, and downgrades aren't supported before v1.0 (O15), so
   nothing to do now.

### Owner's device checklist for S04-8 AC5 (CI's debug APK from `952170d` or later)

In light and then dark theme:

1. On the Map, long-press, choose "Trap": the activity is Predator control
   and the name "Trap 1". Save. The box trap on the red 32 dp disc is
   recognizable as a trap.
2. Add an "Erosion structure": Erosion control, "Erosion structure 1".
   The dam on the orange disc is recognizable.
3. Open the Type menu on the phone: it scrolls to "Trap", "Erosion
   structure" and "Other point" smoothly.
4. Open the legend: "Trap" and "Erosion structure" have rows with their
   pictures. Open Filters: both chips are among the points.

### Sprint 4 status after round 5

| Story | Status | Open |
| --- | --- | --- |
| S04-1 | Ready for QA (passed QA except AC8's release part and AC9) | AC8's release APK at the v0.3.1 release run; AC9, the owner's check |
| S04-2 | Done | none |
| S04-4 | Done | none |
| S04-5 | Done | none |
| S04-6 | Done | AC12, the owner's check |
| S04-7 | Done | none |
| S04-8 | Done | AC5, the owner's check; AC4's "Map icons" part in S04-9's round |

## Round 6: S04-9

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 78fb5e0` on `sprint-04`: the
developer's `6d11dd9` ("S04-9: Let a property choose its own map icons"),
merged after S04-8 as `3efba44`, plus the main session's update of
`map_icons_test.dart`'s expected rows for S04-8's Trap and Erosion
structure. The review reads `git show 6d11dd9`.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-9 A property's own map icons | 11 | 10 | 0 | 1 (AC11) | Done |

Round 6 found no defects. QA added 30 tests in four new files; no
production code was changed.

### Results of analyze and test (round 6)

Run from `app/` after `git reset --hard 78fb5e0`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, with QA's
tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean apart from QA's four new test files (codegen is up to date) |
| `flutter analyze` | No issues found! (after QA removed two unused imports from its own new files) |
| `flutter test` (UTC) | 5655 passed, 13 skipped, 1 failed (18:25 to 18:44). The 13 skips predate Sprint 4. All of S04-9's tests, the developer's and QA's 30, pass. The one failure isn't S04-9's (see below). QA's two files with the removed imports were run again afterwards: 27 passed |

**The one failure comes from S04-8's merge, not S04-9.** Round 4's `QA
S04-6 AC2: every MapSymbol name is a library symbol, and the library's
two symbols S04-8 adds are already there`
(`app/test/features/map/map_symbols_qa_test.dart`, around line 364)
still expects `MapSymbol` to have no `trap` and no `erosionStructure`.
S04-8 adds both, as planned, so that last `expect` is out of date. The
fix is to drop that `expect` or reverse it (`containsAll(['trap',
'erosionStructure'])`). QA left the file alone because round 5 (S04-8),
running in parallel, owns that change and would hit the same line. It
isn't a defect in the app. *Merge note (main session): round 5 made that
change, and the test passes on the merged branch.*

QA's tests:

- `app/test/core/data/map_symbol_choice_repository_qa_test.dart` (18):
  - a soft-deleted row: a reset or the default writes nothing; a picture
    brings the same row back live, stamped, as one reported change;
  - 13 more bad ids, each refused with an `ArgumentError`, nothing
    written or reported, with and without a row: `\n`, `\r\n`, mixed
    spaces, tab and newline, a no-break space, an em space, a byte order
    mark, a trailing tab, a trailing space, `Game-Icons:Barrel`,
    `game-icons:BARREL`, the property marker's `material:home`,
    `game-icons:` and `:barrel`;
  - a bad id refused for a missing property too;
  - a stored id this build lacks is untouched by another property's
    writes, and replaced by null when the user picks the default;
  - the id is a UUID v5 of the table, property and symbol, differing by
    property and by symbol;
  - another property's writes don't make the stream emit again.
- `app/test/core/data/backup_map_icons_qa_test.dart` (1): a newer app's
  picture id, a newer app's symbol and a soft-deleted row restore row for
  row, read back as stored, count 0 changed, and draw the defaults.
- `app/test/core/map/symbol_choices_parameters_qa_test.dart` (2): an
  analyzer scan of `lib/` on resolved code finds no parameter of type
  `SymbolChoices` with a default value or that is optional.
  - A probe file in an overlay proves it finds `this.choices = …`,
    `super.choices = …`, an optional positional, `SymbolChoices? choices`
    with no default and odd spacing. The developer's text scan would miss
    the first four.
  - It also proves it sees the real parameters of `buildMapScene`, the
    legend, the filter sheet and `movingScenePoint`.
- `app/test/features/map/map_icons_screen_qa_test.dart` (9):
  - the edit form's route for B's feature, opened while A is current,
    draws B's icons (and A's draws A's);
  - the form's Type list follows a change made while it is open;
  - the point "Move" drags carries the property's picture;
  - a symbol this build lacks opens Not found;
  - a deleted property's list says "This property no longer exists.",
    and its picker refuses the write and stays;
  - the current tile's semantics say "Current" and selected, the
    default's say "Default" and not selected; Road's "Suggested" reads
    "Road, 1 of 3", "Road, 3 of 3" and "Road, 2 of 3" (Q175 holds in
    Suggested);
  - the list and the feeder's picker meet all three guidelines on every
    screenful at 320 dp and 2.0x in both themes (more than 3 and more
    than 10 screenfuls; no tile cut by the top);
  - the developer's `OpensForProperty` flag (below).

### S04-9 A property's own map icons

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's eight `S04-9 AC1: …` tests: the first choice inserts one row with `mapSymbolChoiceId`, the property, the symbol's name and the picture, `created_*` and `updated_*` the actor's; a second choice changes only `picture` and `updated_*`; the stored value again writes, stamps and reports nothing; null keeps the row live with `picture` null; the default's id is stored as null, with and without a row; a reset with no row writes nothing; a reset of a null row writes nothing; a choice after a reset reuses the row. QA read `setPicture`: the default id is mapped to null before any write, every write is `writer.insert` or `writer.update` inside one transaction, and nothing calls `softDelete`. QA's `QA S04-9 AC1: a soft-deleted row: a reset writes nothing; a picture brings the same row back live …`. | PASS |
| 2 | The developer's six bad-id tests (unknown, `barrel`, empty, spaces, tabs, a leading space), `… a missing property throws a StateError, as PropertyRepository does …`, `… a deleted property throws a StateError and writes nothing, a choice or a reset` and `… each write is reported to the change sink …` (an insert, then updates of `picture` only). QA's 13 more bad ids and the missing-property case above. The id check is `trim().isEmpty`, then `symbolPictures.containsKey`, so anything not exactly a library id is refused. The write-path scans (`write_path_scan_test.dart`, `write_path_analyzer_test.dart`, `write_path_scan_qa_test.dart`) pass in the full run; `map_symbol_choices` is in the registry since S04-2. | PASS |
| 3 | The developer's five `S04-9 AC3: …` tests (live rows by symbol; null and deleted give none; an unknown id and an unknown symbol kept as stored, their rows untouched by another symbol's change; two live rows, last changed then higher id, and a later null counts as none; other properties' rows never appear; it emits after each change). QA read `_choices`: `deletedAt IS NULL` and the property, ordered by `updatedAt` then `id` ascending, folded so the last wins, nulls dropped after the fold, then `distinct()`. QA's `… another property's change doesn't make this property's stream emit again (distinct)`. | PASS |
| 4 | The developer's `S04-9 AC4: two databases that change Feeder on one property make the same row id; Feeder and Gate make different ids`. QA's `QA S04-9 AC4: the id is a UUID v5 named by the table, the property and the symbol …` (version and variant bits; it differs by property and by symbol; `p-1f` with `eeder` doesn't collide with `p-1` with `feeder`). | PASS |
| 5 | The developer's two `S04-9 AC5: on A / B …` tests (the map's discs, the legend, the filter sheet's type and activity chips, the form's Type and Activity lists through the sheet's "Edit", the sheet's badge and the log's location picker), `… a change shows on the map at once …`, `… the new feature form's route and "Place on map" …`, the `SymbolChoices.none` scan of `lib/features/` and the default-parameter text scan. QA grepped `lib/` for every `pictureFor`, `FeatureBadge(`, `MapSymbolIcon(`, `ActivitySwatch(` and `buildMapScene(`: each takes a picture its caller chose or reads the property's choices (`mapViewProvider`; `symbolChoicesOrDefaultsProvider` in the form, the sheet, the location picker and "Place on map"). The only `SymbolChoices.none` left outside the domain is the loading fallback in `map_providers.dart`. `buildMapScene`'s `choices` is `required`; the form has no choices parameter, and both form routes in `app.dart` pass none. QA's analyzer scan, the edit route for B's feature while A is current, a change while the form is open, and the "Move" point. | PASS |
| 6 | The developer's four `S04-9 AC6: …` tests (the list's keys in group order with "No activity" last, each row's disc activity, picture, label and "Changed"; "Change icons" opens the shown property's list, B then A; the details row after the map point row, "App defaults", "1 changed", "3 changed", then "2 changed" after a reset, one merged button 48 dp or more; the import test). `map_icons_test.dart`'s rows (with S04-8's Trap and Erosion structure after Gate) and discs. QA read `property_details_screen.dart`: `MapIconsRow` comes right after `MapPointRow`. `layers_test.dart` passes. QA's deleted-property list. | PASS |
| 7 | The developer's five `S04-9 AC7: …` tests: the exact order ("Suggested", the suggestions with the default first and marked "Default" once, "All icons" as `mapIconChoices` gives, every library id once); the check on the barrel and `selected`; the feeder's disc on each tile; a tap saves and pops and the list shows it, from "Suggested" and from "All icons"; tapping the default writes null and keeps the row; "Reset to default" off when unchanged, on and resetting when changed; Back writes nothing; a failing repository shows "The icon couldn't be saved. Try again.", stays and turns the tiles back on. `map_icons_test.dart`'s Q175 order (label, then Material, game-icons, MDI, then id; the three Tractors and Roads in order). QA's spoken-label test ("Current" in the current tile's label, "Default" on the default's) and Not found for an unknown symbol. | PASS |
| 8 | The developer's `S04-9 AC8: …` unit test (reads as the default, not changed or counted; kept through another symbol's change; replaced when a picture is chosen) and widget test (the map draws the default; the details summary says "App defaults"; the row isn't "Changed"; the picker checks the default and "Reset to default" is off; the stored text is unchanged after Back and replaced by a pick). QA's unit and backup tests above. See observation 1 for what tapping the default does to such a row. | PASS |
| 9 | The developer's two `S04-9 AC9: …` tests (a backup with choices, a reset row among them, restores row for row and the scene draws them; a schema v3 backup restores with no rows and every default, replacing the phone's choices, and the restored property takes a choice). `backup_service.dart` isn't in the diff: it names no table and `backupFormat` is unchanged. QA's backup test of unknown ids, unknown symbols and a deleted row. | PASS |
| 10 | The developer's six `S04-9 AC10: …` tests (light and dark, Roboto, 320 dp, 2.0x: every list row and picker tile reached, 48 dp or more, no clipped text, spoken labels starting with Q175's, "Corn, 3 of 3", the selected state; the legend card with both buttons 48 dp; the three guidelines at the top and at the end). Those run the guidelines on two screenfuls only; QA's `QA S04-9 AC10 (light/dark): the list and the feeder's picker meet the three guidelines on every screenful` checks every screenful, moving with `jumpTo` and lining up any tile cut by the top. `map_icons_test.dart`'s `… no two pictures of the library read the same`. | PASS |
| 11 | On the owner's phone; the developer's plan is in the handoff and the checklist below. On the host, AC5 to AC7 run the same flow with the fake map surface. | Needs device |

### The developer's flagged choices (round 6)

**`_unclipTop` in `property_screens_qa_round9b_test.dart`: accepted; the
test keeps its strength.** QA ran a copy of the file twice:

- Without the helper, both themes fail as the handoff says: "Add
  document" (80 dp tall at 2.0x) is measured as a 288 × 12 dp sliver
  under the app bar.
- With the helper, instrumented: the 68 dp cut is dragged back exactly,
  and "Add document" is then measured whole at the top of the view. Every
  screenful still runs both guidelines, the forward step is still 350 dp
  and a move back is at most 120 dp, so every row is still seen whole on
  some screenful.

It has two limits, and neither can make the test pass wrongly
(observation 3). A move back under the drag's touch slop (about 20 dp)
does nothing: QA saw a 10 dp request move 0, which left an 80 dp button
70 dp visible, and that passes honestly. A button cut at the very end of
the page would loop until the 80-screenful guard fails. QA's own
every-screenful helper uses `jumpTo` and stops at the end.

**`OpensForProperty` switches only when it first opens: no real link
reaches it, so no defect.** QA traced every route to the Map tab:

- Notifications never open `/map`. Their routes are
  `/home?propertyId=…`, `/log/new?propertyId=…`, `/schedule?propertyId=…`
  and `/properties/<id>` (`chore_reminders.dart`,
  `window_reminders.dart`, `monthly_plan.dart`, `report_reminders.dart`).
  So two notification links in a row can't do it.
- Only these places in `lib/` build a `/map?propertyId=` link, and each
  names the property that is already current:
  - the Entry screen's "Location on map" (`_openOnMap` and the "Places on
    the map" sheet in `entry_screen.dart`): the entry's property, and
    every list that opens an entry shows the current property's;
  - the map's own `_focusOnce`, which resets the location to the current
    property's map once it has focused;
  - the feature form's close when it can't pop: the new-feature route is
    itself wrapped in `OpensForProperty`, so its property is current, and
    the edit form is reached only from the current property's map.
- No screen can change the current property while an Entry screen is
  open, and a notification's `go` replaces it.

QA's `QA S04-9: the real map links reuse the Map tab's OpensForProperty
after a switch and still show the linked property …` drives it. A's
entry's link opens the Map tab on A (the branch's `OpensForProperty` for
A). A notification's `/home?propertyId=B` makes B current. B's entry's
link reuses the same state and shows B, with its sheet and B's icons;
then back to A the same way. A future link from outside the app straight
to `/map?propertyId=` (a shared link, F10) would hit it (observation 4).

### Review of the code against CLAUDE.md and the decisions (round 6)

| Rule | Finding |
| --- | --- |
| D5, D27: one write path, never delete | Every write is `writer.insert` or `writer.update` in one transaction; no `softDelete`; the default and a reset are the same null write; the write-path scans pass. |
| D1: a derived id | `mapSymbolChoiceId(propertyId, symbol.name)`, a UUID v5 (QA's AC4 test). No UNIQUE constraint. |
| D16, D17, D26: strict writing, tolerant reading | `setPicture` takes a `MapSymbol` and a library id; reading keeps unknown ids and symbols as stored, and `pictureFor` falls back to the default. Nothing rewrites a row except the user's pick for that symbol. |
| D21, D24, D26: renderers draw, never choose | `pictureFor` is called by `buildMapScene`, `movingScenePoint` and the screens that own the choices; `FeatureBadge`, `MapSymbolIcon` and `ActivitySwatch` take a picture. `map_scene.dart` stays pure. |
| D10: features | `features/map/` and `features/properties/` import nothing from each other; both reach "Map icons" by `AppRoutes.mapIcons`. `layers_test.dart` passes. |
| D25: the shown property | The legend's "Change icons" pushes `AppRoutes.mapIcons(property.id)` for the property the map shows (the developer's test, B then A). |
| O33 | No role check, as the notes say. |
| NFR-5 | 56 dp tiles; a check labeled "Current", not color alone; the summary row is one merged button of 48 dp or more; the reset button is 48 dp. |
| Offline | No network anywhere in the change. |
| Packages, secrets | None added; no secrets. |
| American spelling (O34) | The new code, texts and tests use "color" and "gray". The only British spelling in the diff is the existing `accuracyMetres` parameter, kept in the form's constructor and left to S04-10. |
| Dead code | None found. `MapIconsTexts.loadFailed` shows on a stream error. |

### Defects (round 6)

None.

### Observations (round 6; not defects)

1. **Tapping the default, for a symbol whose stored id this build
   lacks, writes null.** The picker shows the default with the check
   (AC8), so it looks like the current choice. Tapping it calls
   `setPicture(…, null)`, which replaces the newer phone's id with null.
   That is a pick, which AC8 and design 4.6 allow ("unchanged until the
   user picks a picture"; "never rewrites it unless the user chooses
   again"), so it isn't a defect. Once sync exists, though, a user who
   only meant to look would reset another phone's choice. For the
   analyst: tapping the tile that is already current could pop without
   writing. QA's `… only a pick changes it …` pins today's behavior.
2. **Bringing back a soft-deleted choice row writes two fields**
   (`picture` and `deleted_at`). D27 avoids that shape for merges, but no
   path in the app deletes a choice row today (properties can't be
   deleted, and a deleted property refuses writes), so it is unreachable.
   Worth a line in the sync design when D3's cascade is built.
3. **`_unclipTop` can't move less than the touch slop**, and at the
   page's end it would loop to the 80-screenful guard. Both fail loudly,
   not silently. If the helper is reused, `ScrollPosition.jumpTo` with a
   stop at the end (as in QA's helper) avoids both.
4. **`OpensForProperty` keeps listening to the property it first opened
   for.** Once A's link has opened the Map tab's branch, that state
   listens to A even while the location names B, and A's deletion would
   send the user Home from wherever they are. The app can't delete a
   property today. When shared links (F10) or property deletion come,
   `OpensForProperty` should listen again and select again in
   `didUpdateWidget`.
5. **A deleted property's picker shows the pictures, then "The icon
   couldn't be saved."** Only a stale route can open it (the list itself
   says "This property no longer exists."), so it's harmless.

### Owner's device checklist for S04-9 AC11 (CI's debug APK from `78fb5e0` or later)

The developer's plan, in light and then dark theme (Settings, Theme):

1. Open a property with a boundary, a feeder and an "Other point" with
   Predator control. On the Map tab, open the legend, then "Change
   icons": the list shows every symbol under Points, Lines, Areas and
   Activities, with "No activity" last.
2. Tap "Feeder" and pick the barrel. The list shows it with "Changed".
   Back on the map, the feeder's disc, the legend's Feeder row, the
   filter sheet's Feeder chip and the feature form's Type list (open the
   feeder, then "Edit") all show the barrel.
3. Property details shows "Map icons" with "1 changed". Open it, tap
   "Feeder", then "Reset to default" (or the propane tank's tile). The
   propane tank is back everywhere, and the summary reads "App defaults".
4. Another property still shows the defaults throughout.
5. With TalkBack, a picker tile reads its label, "Road, 1 of 3" for a
   shared label in Road's picker, and "selected" or "Current" on the
   chosen one.
6. Round 4's item 2: pick "Crosshair" (`game-icons:crosshair`, the
   second-lightest picture) for a point type and judge it on the map's
   32 dp disc.

### Sprint 4 status after round 6

| Story | Status | Open |
| --- | --- | --- |
| S04-9 | Done | AC11, the owner's check (above) |

Round 5 (S04-8, written in parallel) gives the other stories' status.

## Round 7: D04-3, S04-11

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard da5c3a5` ("Merge D04-3 and S04-11
into sprint-04", the merge of the developer's `6692763`). The review reads
`git diff c3968b4 da5c3a5`, which is exactly `6692763`'s seven files.

| Item | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| D04-3 The Activity field is taller than the fields beside it (S04-7) | 4 | 3 | 1 (AC1's intent, D04-4) | 0 | Failed QA (D04-4) |
| S04-11 The empty map card with no signal | 4 | 3 | 0 | 1 (AC4) | Done |

Round 7 found one defect, D04-4 (minor, cosmetic). QA added 39 tests in
two new files; no production code was changed.

### Results of analyze and test (round 7)

Run from `app/` after `git reset --hard da5c3a5`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean before QA's files (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5712 passed, 18 skipped, 0 failed (21:22). The 18 skips are the 13 earlier ones and QA's 5 for D04-4; QA's other 34 new tests run and pass |

QA's new files:

- `app/test/features/map/activity_field_height_qa_test.dart`: 20 tests,
  15 passing and 5 skipped for D04-4. The 5 fail when run with
  `--run-skipped` (128 against 80 dp, 104 against 68, 94 against 63).
- `app/test/features/map/empty_card_layout_qa_test.dart`: 19 tests
  (S04-11 AC2 at more sizes, the card's spare room, the 1.15x scroll, and
  the 48 dp targets and guidelines at 360 x 640 dp).

Throwaway probes measured the Activity field at 13 sizes and text scales
(89 cases) and the card's room at 10 sizes, online and offline.
They ran in test files that were deleted afterwards.

### D04-3 The Activity field is taller than the fields beside it

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | As written (360 x 640 dp, 1.0x), it passes. The developer's two `D04-3 AC1: with "Supplemental food" / "No activity", the closed Activity field is as tall as the Type and Practice fields, within 2 dp` (56 = 56 = 56). QA: `QA D04-3 AC1: a marked "Supplemental shelter" changed to "Supplemental food" from the plan / after "Show all activities" leaves no marked label in the list, and the closed field is as tall as Type …` (56 against 56); `QA D04-3 AC1: with no plan, "No activity" / "Census counts" / "Supplemental shelter" at 360 x 640 dp and 1.0x text is as tall as Type …` (all eight entries listed); `QA D04-3 AC1: at 360 x 640 dp and 1.1x / 1.3x / 1.5x, and 393 x 851 dp and 1.5x, "No activity" is as tall as Type …` (with a plan and with none). It fails the intent with larger text: a one-line choice is 48 dp taller than Type at 2.0x text on 360, 393 and 411 dp phones (D04-4; QA's five skipped tests). | FAIL (D04-4) |
| 2 | The developer's four `D04-3 AC2: at 360.0 / 320.0 dp and 1.0x / 2.0x text (light/dark), "Supplemental shelter (not in this year's plan)" is whole inside the field …` (80 = 56 + 24; 224 = 80 + 144). D04-2's tests are unchanged by the diff and pass in the full run: `S04-7 AC4 D04-2: at 320 dp and 2.0x text (light/dark) …` and QA's three `QA S04-7 AC4 D04-2: …` (360 dp 1.0x, 411 dp 1.3x, 320 dp 2.0x). QA: `QA D04-3 AC2: an unmarked label that wraps ("Supplemental food", 2 lines at 320 dp and 2.0x text) makes the field taller than Type by its extra line only` (128 = 80 + 48). | PASS |
| 3 | The developer's two `D04-3 AC3: at 360.0 / 320.0 dp …, every menu item is at least 48 dp, with 8 dp of padding above and below its label, and the marked one wraps` (and the closed field holds no `DropdownMenuItem`). D04-2's menu checks are unchanged and pass. QA read the diff: the items keep `Padding(vertical: 8)` around the same row, and `itemHeight: null`, `isDense: false` are kept. | PASS |
| 4 | S04-7 AC6's tests are unchanged by the diff and pass in the full run: the developer's two and QA's two in `feature_activity_list_test.dart` and `feature_activity_list_qa_test.dart` (320 dp, 2.0x, light and dark, no overflow, both guidelines, before and after "Show all activities"). `add_point_test.dart`, `map_symbols_test.dart` and `map_symbols_qa_test.dart` also pass. | PASS |

**The closed field's height with a short choice and a marked label in the
list.** QA measured what the developer flagged (each field's
`InputDecorator`, Roboto, an "Other point" on a plan covering Habitat
control, Supplemental food and Census counts):

| Phone, text | Case | Type | Activity |
| --- | --- | --- | --- |
| 360 x 640, 1.0x | marked "Supplemental shelter" chosen | 56 | 80 (2 lines; AC2) |
| 360 x 640, 1.0x | then "Supplemental food" chosen, from the plan or after "Show all activities" | 56 | 56 |
| 320 x 568, 2.0x | marked "Supplemental shelter" chosen | 80 | 224 (4 lines; AC2) |
| 320 x 568, 2.0x | then "Supplemental food" chosen (2 lines at 2.0x) | 80 | 128 (one extra line; AC2's rule) |

A short choice beside a marked label can't happen. `featureActivityChoices`
marks only the chosen activity (`outsidePlan` is `selected` when the plan
doesn't cover it), and the form passes the current choice. So once
"Supplemental food" is chosen, "Supplemental shelter" either leaves the
list or, after "Show all activities", comes back unmarked on one line.
The developer's arithmetic was right, though, and it reaches further than
the flag says. The closed field is an `IndexedStack` of every entry's row
(material_ui 1.11.1, `dropdown.dart`), which takes its tallest child's
height. So whenever any entry wraps, a one-line choice is as tall as that
entry:

| Phone, text | Plan | One-line choice | Type | Activity |
| --- | --- | --- | --- | --- |
| 360 x 640, 1.0x to 1.5x | either | "No activity", "Census counts", "Habitat control" | 56 to 68 | the same, within 0.4 dp |
| 393 x 851, 1.0x and 1.5x | either | the same | 56, 68 | the same |
| 360 x 640, 2.0x | either | the same | 80 | 128 |
| 393 x 851, 2.0x | either | the same | 80 | 128 |
| 411 x 891, 2.0x | none (all seven listed) | "No activity", "Census counts" | 80 | 128 |
| 411 x 891, 2.0x | the three-activity plan | the same | 80 | 80 |
| 320 x 568, 1.5x | either | the same | 68 | 104 |
| 320 x 568, 1.3x | none | the same | 63 | 94 |

Ordinary phones at the largest text are a case users meet, and criterion
1 doesn't exclude them: it names one size to measure, and the code's own
comment says a one-line label "is as tall as the Type field's". So QA
raises D04-4 rather than accept it. It is much smaller than before (48 dp
at 2.0x, was 64), and only cosmetic.

### S04-11 The empty map card with no signal

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-4 AC5, S04-11 AC1: with nothing, the card has its title, its sentence, then "Draw boundary", "Place on map" and "Add a point", "Add a point" last, and no sentence about the address` (the card's `Text`s are exactly those five, in order; nothing containing "address" or "suggestion"). The `S04-4 AC7, S04-11 AC3` tests also expect exactly five texts in the card. A search finds `emptyMapAddressMessage` and the old sentence nowhere in `lib/` or `test/`. S04-3's AC10 sentence isn't added. | PASS |
| 2 | The developer's four `S04-11 AC2: at 360 x 640 dp and 1.0x text, offline, with the banner / with no banner (light/dark), the card's title and its three buttons are whole on screen with no scroll` (real surface, Roboto; the scroll's extent is 0). QA measured the card offline: 248 dp in 258 dp of room, 10 dp to spare, as the handoff says. QA: `QA S04-11 AC2: at 393.0 x 851.0 dp and 1.0x / 1.1x, and 360.0 x 640.0 dp and 1.1x, offline and online (light/dark), the card's title, sentence and three buttons are whole on screen with no scroll` (12); `QA S04-11 (observation): offline at 360 x 640 dp and 1.0x / 1.1x text, the card has 10.0 / 0.0 dp to spare`; `QA S04-11 AC2: at 360 x 640 dp and 1.0x text, offline / with no banner (light/dark), each card button is 48 dp tall and the Map tab passes the tap-target and contrast guidelines` (4; the buttons' rects don't overlap). | PASS |
| 3 | The developer's eight `S04-4 AC7, S04-11 AC3` tests in `empty_card_layout_test.dart` (320 x 568 dp, 2.0x, offline and online, light and dark: no exception, "Add a point" whole, the other two whole after a scroll, the sentence reached, the drag back to the title, "Place on map" opens its screen; the tap-target and contrast guidelines at the card's end and its top). S03-8 AC6's 320 dp 2.0x test in `map_overlays_layout_test.dart` passes. The diff changes only its comment, and `pumpMap`'s new `online` defaults to false, so every earlier caller runs as before. QA: `QA S04-11 (observation): offline at 360 x 640 dp with Android's "Large" text (1.15x), the card scrolls, anchored at its end …` (S04-4 AC7's behavior where it now scrolls). | PASS |
| 4 | The owner's phone in airplane mode: the checklist below. | Needs device |

**The 10 dp spare.** Offline (with the banner), measured on the real
surface with Roboto. The room is the most height the card's scroll view
may take (`_CardsColumn`'s `cardMax`); the card includes its 4 dp margins.

| Phone, text | Room offline | Card | Spare | Scroll |
| --- | --- | --- | --- | --- |
| 360 x 640, 1.0x | 258 | 248 | 10 | none |
| 360 x 640, 1.1x | 254 | 254 | 0 | none |
| 360 x 640, 1.15x (Android's "Large") | 252 | 281 | -29 | the title above the fold, "Add a point" whole |
| 360 x 640, 1.3x | 248 | 324 | -76 | the title and part of the sentence above the fold |
| 393 x 851, 1.0x | 469 | 248 | 221 | none |
| 393 x 851, 1.1x | 465 | 254 | 211 | none |
| 393 x 851, 1.3x | 459 | 293 | 166 | none |
| 393 x 851, 1.5x | 459 | 346 | 113 | none |
| 393 x 851, 2.0x | 459 | 440 | 19 | none |

Online, the room is 128 dp more, and the card fits at 360 x 640 up to
1.3x (52 dp spare). On a 360 x 640 phone, the margin runs out between
1.1x and 1.15x text. On the next common size, 393 x 851, the card fits
offline at every text size up to 2.0x. AC2 is for 1.0x text, so this is
an observation (1), not a defect.

**No other text changed, and every target is kept.** In `map_screen.dart`
the diff removes `emptyMapAddressMessage`, its `Text` and the 8 dp gap
after it, sets the card's padding to 16 dp across and 12 dp down, and
drops the `Wrap`'s `runSpacing: 8`. The title, sentence and button
labels, the offline banner's text, and the buttons' kind and order are
unchanged. In `feature_form_screen.dart` the Activity row moves into one
local `activityRow`, with the same swatch, gap and `switch` over the same
texts. Each card button measures 48 dp tall at 360 x 640 and 393 x 851,
online and offline (the padded tap target around a 40 dp body). The
tap-target guideline passes at 360 x 640 and 1.0x (QA) and at 320 x 568
and 2.0x (the developer).

### Review of the code against CLAUDE.md and the decisions (round 7)

| Rule | Finding |
| --- | --- |
| No feature imports another (D10) | No import changed in either file. |
| Rules advise, validations block | The marking stays wording only (the same `switch`); Save is untouched. |
| 48 dp targets | Kept: the card's buttons (above), the Activity menu's items (D04-3 AC3) and "Show all activities" (unchanged). |
| Offline first, no secrets | Nothing new reads the network; no key, id or URL added. |
| American spelling (O34) | The added lines in code, tests and docs have no British spellings (QA searched the diff). |
| Dead code | `emptyMapAddressMessage` is removed with its only use. Nothing else is left behind. |
| Comments | The Activity field's comment ("a one-line label is as tall as the Type field's") is true only while every entry fits one line (D04-4). |

### Defects (round 7)

**D04-4** (D04-3, S04-7). Severity: minor (cosmetic). With larger text, a
one-line Activity choice is as tall as the list's tallest entry.

- Steps: QA's `QA D04-3 AC1 D04-4: …` tests in
  `app/test/features/map/activity_field_height_qa_test.dart`, run with
  `--run-skipped`. Or by hand: a 360 x 640 dp phone at 2.0x text with
  Roboto; a property whose plan covers Habitat control, Supplemental food
  and Census counts; open an "Other point" with "No activity" and choose
  "Edit".
- Expected (D04-3 criterion 1's intent): the closed Activity field, showing
  "No activity" on one line, is as tall as the Type field (80 dp), within
  2 dp.
- Actual: 128 dp. The field is as tall as "Supplemental food", which wraps
  to two lines at 2.0x. The same happens with "Census counts" or "Habitat
  control" on 360 and 393 dp at 2.0x, on 411 dp at 2.0x with no plan, on
  320 dp at 1.5x (104 against 68), and at 1.3x with no plan (94 against
  63).
- Cause: `DropdownButton` stacks every `selectedItemBuilder` entry in an
  `IndexedStack`, which takes the tallest one's height.
- Suggested fix (not tried by QA): have `selectedItemBuilder` build
  `activityRow` for the chosen entry only, and an empty box
  (`SizedBox.shrink()`) for the others, keeping the list as long as the
  items. Then remove `skip` from QA's five tests and delete `QA D04-3 today
  (D04-4): …`. D04-3's other tests should pass unchanged. If the analyst
  instead limits criterion 1 to 1.0x text, D04-3 passes as it is, and the
  `today` test becomes the pin.

### Observations (round 7; not defects)

1. **S04-11's card is just in at 360 x 640 offline.** It has 10 dp to
   spare at 1.0x text, none at 1.1x, and scrolls by 29 dp at 1.15x,
   Android's "Large" setting, which is one step up from the default.
   There it opens as before S04-11, anchored at "Add a point", with the
   title a scroll away. 393 x 851 phones have room at every text size. The
   device check (AC4) is the real answer for the owner's phone. If it
   scrolls there, the next saving is the card's 12 dp vertical padding or
   the title's size, not a text.
2. **S04-4 AC5 in the sprint file still quotes the old sentence.** S04-11's
   Traces say it replaces that sentence, and the tests follow S04-11. A
   reader of S04-4 alone would expect it, so the analyst may add "(replaced
   by S04-11 AC1)" there.
3. **The case the developer flagged can't happen.** A marked label is
   always the chosen one (above). The marking and its height go together.

### Owner's device checklist for S04-11 AC4 (CI's debug APK from `da5c3a5` or later)

Install the debug APK ("WPT debug", artifact `app-debug-apk`). Record each
result. This answers round 2's checklist item 7.

1. Write down the phone's model, its display size and its font size
   (Settings, Display, "Font size" or "Font size and style"; "Display
   size").
2. Add a property ("Add property", a name only, no address), or use one
   with no boundary, no features and no map point.
3. Turn on airplane mode, with Wi-Fi and mobile data off.
4. Open the Map tab on that property. The offline banner shows.
   **AC4:** "Put your property on the map", "Draw your boundary or add a
   point, and the map will show it here.", "Draw boundary", "Place on map"
   and "Add a point" all show without scrolling the card, and there is no
   sentence about the address. If not, note what is hidden.
5. Switch to the dark theme (Settings, Theme) and look again.
6. Turn airplane mode off and look again (no banner; the card should fit
   easily).
7. Optional: set the font one step larger and look again offline. If the
   card scrolls, "Add a point" should be whole and the title a scroll
   away (observation 1).
8. Optional, for D04-3: at your usual font size, add an "Other point" and
   compare the Activity field's height with the Type field's above it.

### Sprint 4 status after round 7

| Item | Status | Open |
| --- | --- | --- |
| D04-3 (S04-7) | Failed QA | D04-4 (minor) |
| S04-11 | Done | AC4, the owner's check (above) |

The other stories are as after rounds 5 and 6. S04-3 is being built in
parallel and isn't covered here.

## Round 7b: D04-3 with D04-4's fix

On 2026-12-03, in its own git worktree, after `git reset --hard 3ebb18e`
("Merge D04-4 into sprint-04", the developer's `05b36fe`, on `sprint-04`
with QA round 7 and S04-3 AC10 merged). The review reads `git show
05b36fe`. S04-3 is verified by another QA in parallel and isn't covered
here.

| Item | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| D04-3 The Activity field is taller than the fields beside it (S04-7) | 4 | 4 | 0 | 0 | Done |

D04-4 is closed. Round 7b found no new defects. QA added 121 tests in one
new file; no production code was changed.

### Results of analyze and test (round 7b)

Run from `app/` after `git reset --hard 3ebb18e`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5892 passed, 13 skipped, 0 failed (23:03). The 13 skips predate Sprint 4; QA's five D04-4 tests run and pass |

QA's new file: `app/test/features/map/activity_field_closed_qa_test.dart`
has 121 tests:
- 117 at the sizes round 7 measured;
- 4 for semantics and stale entries.

### The fix

`selectedItemBuilder` builds `activityRow` for the entry equal to
`_activity` and `SizedBox.shrink()` for the others, so the list keeps the
items' length (the dropdown asserts it). The closed field's `IndexedStack`
now takes the chosen row's height. The items, `itemHeight: null`,
`isDense: false` and D04-2's wrapping are unchanged, and no text changed.

**The chosen entry and the field's value always agree.**
- The field's key is `feature-activity-${_activity?.name}`, and its
  `initialValue` is `_activity`.
- Every write of `_activity` goes through `_changeActivity` inside a
  `setState`. That happens from `_setActivity` (the menu, which returns
  early when nothing changes) or from `_setType` (a type's preset).
- So any change to `_activity` makes a new field, whose value is
  `_activity`. The field's value can't change without `_activity`, since
  `onChanged` is `_setActivity`.
- The list always holds `_activity`: `listed` includes the chosen
  activity when it is outside the plan.

The tests below confirm this.

**QA's round 7 file.** `git show 05b36fe` changes
`activity_field_height_qa_test.dart` in three places only:
- the header comment, which now describes the fix;
- the D04-4 group's comment, now "(fixed)";
- `skip: true` removed from the five `QA D04-3 AC1 D04-4: …` tests, and
  the `QA D04-3 today (D04-4)` test deleted.

The cases (sizes, plans, choices) and `_expectOneLineAsTallAsType` are
unchanged, and all 19 tests in the file pass.

### D04-3 (round 7b)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's two `D04-3 AC1` tests. QA's round 7 tests, including the five `QA D04-3 AC1 D04-4: …` tests, now unskipped: 360 x 640 at 2.0x, 393 x 851 at 2.0x, 411 x 891 at 2.0x, and 320 x 568 at 1.5x and 1.3x. All are within 2 dp of Type. QA's 117 `QA D04-3 (round 7b): at <size> and <scale>x text, "<label>" makes the closed field as tall as Type plus its lines after the first, within 2 dp`. They cover round 7's 13 sizes and text scales (320 x 568 at 1.0, 1.3, 1.5 and 2.0x; 360 x 640 at 1.0, 1.1, 1.3, 1.5 and 2.0x; 393 x 851 at 1.0, 1.5 and 2.0x; 411 x 891 at 2.0x). At each size they check the seven activities and "No activity" with no plan (all eight listed), and a marked "Supplemental shelter" on the three-activity plan. Each time, the closed field holds exactly the chosen label, and its height is Type's plus the label's lines after the first. So a one-line choice is as tall as Type at every size. | PASS |
| 2 | The developer's four `D04-3 AC2` tests, D04-2's tests (unchanged since round 7, passing in the full run) and QA's `QA D04-3 AC2: an unmarked label that wraps …`. The marked label is also among the 117 above, at every size. | PASS |
| 3 | The developer's two `D04-3 AC3` tests (every menu item at least 48 dp, with its 8 dp padding, the marked one wrapped). The developer's new `D04-4: at 360 x 640 dp and 2.0x text, the closed field holds and reads only the chosen entry; the menu still lists every entry; …` (every entry in the menu, each at least 48 dp). | PASS |
| 4 | S04-7 AC6's four tests and D04-2's tests are unchanged since round 7 (`git diff bc28c1d 3ebb18e` touches no other activity test file) and pass in the full run. So do `add_point_test.dart`, `map_symbols_test.dart` and `map_symbols_qa_test.dart`. | PASS |

**Screen readers.** The developer's D04-4 test checks what the closed
field's semantics node and the nodes under it read, at 360 x 640 dp and
2.0x: "No activity", then "Supplemental food", then "Census counts", each
alone. QA's tests read the same nodes after more kinds of change:
- `QA D04-3 (round 7b): a saved activity outside the plan, then a planned one, then the outside one after "Show all activities", then another: …`.
  The steps are marked "Supplemental shelter", "Supplemental food", then
  "Show all activities" (the field is unchanged), marked "Supplemental
  shelter" again, "Census counts" and "No activity". After each change
  the field holds that entry's text only, and a screen reader hears it and
  no other entry. The previous entry is never heard.
- `QA D04-3 (round 7b): after "Show all activities", an activity outside the plan is shown marked, alone, and choosing the one already chosen keeps it`.
- `QA D04-3 (round 7b): a type that presets the activity updates the field, marked when outside the plan, until the user picks one`.
  On a new point the field shows "No activity". Trap gives marked
  "Predator control", Feeder gives "Supplemental food", and Gate gives
  "No activity". After the user picks "Census counts", choosing Trap
  leaves the field on "Census counts".
- `QA D04-3 (round 7b): at 320 x 568 dp and 2.0x text, a wrapped choice then a one-line one: …`.
  Marked "Supplemental shelter" (four lines) is followed by "No activity"
  (one line). The field shrinks back to Type's height and reads only "No
  activity".

**No stale entry.** None of the cases above leaves an old entry in the
closed field or in what it reads. The field rebuilds with its key on every
change of `_activity`, and choosing the current entry again changes
nothing.

### Review of the code (round 7b)

| Rule | Finding |
| --- | --- |
| Rules advise, validations block | The marking is unchanged wording; Save is untouched. |
| 48 dp targets | The menu's items are unchanged (AC3 tests); the closed field is still at least Type's height. |
| American spelling (O34) | The added comment and test text use American spelling. |
| Comments | The field's comment now matches the behavior ("at any text size", and why the other entries are empty). |
| Dead code, secrets, network | None added. |

### Sprint 4 status after round 7b

| Item | Status | Open |
| --- | --- | --- |
| D04-3 (S04-7) | Done | none |
| S04-11 | Done (round 7) | AC4, the owner's check (round 7's checklist) |

S04-3 is verified in parallel and isn't covered here.

## Round 8: S04-3

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 291da50` ("Merge S04-3 AC10 into
sprint-04"): `d4b0cf3` (AC1 to AC9 and AC11) and `339fea6` (AC10). The
review reads those two commits' diffs; the rest of `c3968b4..291da50` is
round 7's D04-3 and S04-11.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-3 Address suggestions in the property form | 11 | 10 | 0 | 1 (AC9) | Done |

Round 8 found no defects (the next ID stays D04-5). QA added 23 tests in
three new files; no production code was changed. Observations 1, 3, 4
and 7 are for the analyst; 2 and 3 are also in the owner's device
checklist.

### Results of analyze and test (round 8)

Run from `app/` after `git reset --hard 291da50`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean before QA's files (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5789 passed, 18 skipped, 0 failed (22:16). That is the developer's 5732, round 7's 34 running QA tests (merged after the developer's run) and QA's 23 new ones; the 18 skips are the 13 earlier ones and round 7's 5 for D04-4 |

QA's new files:

- `app/test/features/properties/address_suggestions_qa_test.dart`: 18
  tests (AC2 to AC6 through the form, and the suggester on its own).
- `app/test/features/map/empty_card_address_sentence_qa_test.dart`: 3
  tests (AC10 with the banner coming and going; observations 1 and 2).
- `app/test/core/platform/geocoder_address_lookup_qa_test.dart`: 2 tests
  (AC11: shared failed checks, a late answer after a timeout).

Throwaway probes measured the empty card online with the sentence at eight
sizes and text scales, and where the suggestions land with a 280 dp
keyboard up at 360 x 640 dp. They ran in test files that were deleted
afterwards.

### S04-3 Address suggestions in the property form

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-3 AC1: typing "1234 County Road 102" one key at a time …` (20 keys 300 ms apart: nothing at 999 ms after the last, exactly one query at 1000 ms, with `texasLookupBounds`, still one 5 s later), `… a change to the city, the state or the ZIP each asks again after its pause`, `… an owner card's mailing address asks the same way, with no box` (and its Name asks nothing), `… a street too short for lookupQuery asks nothing`, `… a street over 200 or a city over 100 user-perceived characters asks nothing; at the limits it asks`, and the domain's `S04-3 AC1: a street over 200 or a city over 100 …` (accents and a family emoji counted as the user sees them; spaces around not counted). QA read the code: only the fields' `onChanged` (the user's typing) calls `userEdited()`; `pick` sets the controllers directly, which doesn't call `onChanged`; `lookupQuery` now returns null first when `streetError` or `cityError` refuses the text. QA: `QA S04-3 AC2: in Edit property, edits to fields other than the addresses (Name, Total acres, Location, an owner's Name and Phone) ask nothing`. | PASS |
| 2 | The developer's `S04-3 AC2: opening Add property asks nothing; isAvailable is asked once`, `… opening Edit property with a stored physical address and owners with mailing addresses asks nothing` (3 s and settled), `… a query equal to the last one asked is not asked again` (away and back within the pause; spaces only) and `… the address a picked suggestion just filled in is not asked, even once retyped`. QA: `QA S04-3 AC2: a pick made while a pause runs (the user typed on, then tapped a row) cancels it: nothing more is asked`. Grep: nothing in `features/properties/` sets an address controller except `pick`. | PASS |
| 3 | The developer's `S04-3 AC3: a later query waits for the one running; the first one's places are ignored, and only the current answer's suggestions show` (AC3's own case, held by the fake), `… an answer that comes back after the user typed on, before the pause ends, is ignored; the pause then asks`, `… the physical address and an owner card each have their own request` (both held at once). QA: `QA S04-3 AC3: while one request runs, two more changes ask only the latest once it returns, never the one in between` and `… typed away and back to the query running, its answer shows (it is current again) and nothing more is asked`. QA read `_askIfDue` and `_ask`: `_asking` guards one request per suggester; an answer is shown only when its round (bumped by pick, hide and close) and its query are still current; after an answer the next due query is asked only if no pause is running. | PASS |
| 4 | The developer's `S04-3 AC4: suggestions show under the physical address, headed, one 48 dp row each; a tap fills street, city, state and ZIP and closes the list; the fields can be edited afterwards`, `… "Hide suggestions" closes the list with nothing filled; it is 48 dp`, `… an owner card's suggestions show under that card's address, and a tap fills the card's fields only`, `… a pick clears the fields' errors`. QA: `QA S04-3 AC4: the list stays while the user types on, and goes when the pause ends on a street too short to ask`, `… a new query replaces the list with its own answer; one with no suggestions leaves no list`, `… hidden suggestions stay hidden when typed away and back within the pause; another change asks and shows its own`. Read: rows are `ListTile(minTileHeight: 48)`, measured at least 48 dp, the heading is a `Semantics(header: true)`. | PASS |
| 5 | The developer's six `S04-3 AC5` tests (a pick saves the address and `address_point` and Property details says "From the address (approximate)", from Edit and from Add; a hand edit to another ZIP over a stored address and point stores none; a pick then a hand edit to another town stores none; an owner's pick stores the mailing address and no point anywhere; with a placed point and a boundary, `map_point` and `boundary` unchanged). QA: `QA S04-3 AC5: a pick, then a hand edit to the street only (same ZIP), keeps the pick's point`, `… a pick in the stored ZIP replaces the stored point with the pick's`, `… a town-only pick (no point) back into the stored address's ZIP keeps the stored point`, `… an owner's pick stores the mailing address and leaves the physical address's stored point as it is` (asked with no box), `QA S04-3 AC5 (D22): a pick on a property with a placed point stores the address point, keeps map_point, and Property details still says "Placed on the map"`. Read `_save`: `addressPointOnSave(stored:, storedPoint:, saved:, picked: _addressSuggester.picked)`; only the physical address's suggester is passed, and owner suggesters have `keepPoints: false`. | PASS |
| 6 | The developer's `S04-3 AC6` tests (unavailable; returning nothing, failing, never answering, only dropped places: no list, no SnackBar, fields work; Save with a request in flight saves at once, the late answer changes nothing, `updatedAt` unchanged; Save during the pause and Back during the pause ask nothing). QA: `QA S04-3 AC6: Back with a request in flight, then the answer: no exception, nothing saved, nothing more asked` (the physical address and an owner card both held), `… an owner card removed with a request in flight, then the answer: no exception; the physical address still gets suggestions`, `QA S04-3 AC6 (handoff item 5): a Save the form's checks refuse leaves the suggestions working; a pick then saves with its point`, and on the suggester alone: `… disposed with a request in flight, the answer notifies no one and nothing throws`, `… after close, edits, picks, hides and a new lookup do nothing, and a pick made before close is still given to Save`, `… a lookup whose find throws (against its contract) shows nothing, and the next change is still asked`. Read: `_save` closes every suggester right after the form's checks and never awaits the lookup; `_ask` returns before touching the controllers or notifying once `_closed`. | PASS |
| 7 | The developer's `S04-3 AC7: with the lookup available, the notice shows under the physical address and under each owner card's address` (between ZIP and Location, and between each card's ZIP and Phone; a new card too) and `… with the lookup unavailable, the notice doesn't show`. About: `S03-20 AC2, S04-3 AC7: … exactly the seven "Important" paragraphs` (the new last paragraph word for word, through the screen) and `about_texts_test.dart`. | PASS |
| 8 | The developer's two `S04-3 AC8: three suggestions at 320 dp with 2.0x text (light/dark)` tests: no exception, three rows, the close button and every row reached and hit-testable, each row at least 48 dp, `androidTapTargetGuideline` and `textContrastGuideline` at the heading and at each row, and the close button works from there. | PASS |
| 9 | Needs the owner's phone with signal and in airplane mode: the checklist below, which also covers AC10 on the phone. | Needs device |
| 10 | The developer's 11 tests in `empty_card_address_sentence_test.dart`: the sentence word for word; available and no banner (both themes): the card's texts in order (title, first sentence, the new one, three buttons), all whole at 360 x 640 dp and 1.0x with no scroll, `isAvailable` asked once, nothing looked up; available with the banner (both themes): no sentence and S04-11 AC2 holds; unavailable, online or offline: no sentence; 320 x 568 dp at 2.0x with the sentence (both themes): S04-4 AC7 (no exception, "Add a point" whole, the rest after one scroll, the drag back to the title, "Place on map" opens its screen) and both guidelines at the end, the sentence and the title. QA: `QA S04-3 AC10: online with the lookup available, tiles that fail later bring the banner and take the sentence away; tiles that load again bring it back`. QA's probe matches the developer's measure: online at 360 x 640 and 1.0x the card is 292 dp in 386 dp of room (94 dp spare; table below). Read: the card's flag is `lookupAvailable && !offline`, where `offline` is the banner's own condition (`_offline || _tilesFailing`). | PASS |
| 11 | The developer's eight `S04-3 AC11` tests (true kept; false kept below Android 13 and with no Geocoder; a throw of either check not kept and the next true then kept; a timeout not kept; calls during a check share it; `find` asks again after a failed check). QA: `QA S04-3 AC11: calls made while a check runs share it even when it throws: each gets false, the phone is asked once, and the next call asks again` and `… calls made while a check times out share it; a late true answer from the timed-out check is not kept, and the next call asks again`. Read: `_known` is set only on the success path of `_checkAvailable`; `_checking` is cleared in `whenComplete`. | PASS |

**The card online with the sentence** (real surface, Roboto, lookup
available, no banner; the card includes its 4 dp margins):

| Phone, text | Room | Card | Spare |
| --- | --- | --- | --- |
| 360 x 640, 1.0x | 386 | 292 | 94 |
| 360 x 640, 1.1x | 382 | 302 | 80 |
| 360 x 640, 1.15x (Android's "Large") | 380 | 331 | 49 |
| 360 x 640, 1.3x | 376 | 406 | -30 (scrolls, anchored at "Add a point") |
| 393 x 851, 1.0x | 597 | 292 | 305 |
| 393 x 851, 1.5x | 587 | 440 | 147 |
| 393 x 851, 2.0x | 587 | 564 | 23 |
| 320 x 568, 1.0x | 314 | 336 | -22 (scrolls) |

The room is enough for AC10 (360 x 640 at 1.0x) and up to Android's
"Large" text; offline the sentence never shows, so S04-11's 248 dp in
258 dp is unchanged.

### No surprise network use (D23, NFR-7)

| Question | Finding |
| --- | --- |
| Does opening a form, or the form setting its values, ask? | No. Only `onChanged` calls `userEdited()`; initial values come from the controllers' constructors and `pick` sets `.text`, neither of which calls `onChanged`. The form asks `isAvailable()` once in `initState`, which sends nothing. AC2's tests and QA's AC2 tests. |
| Does a pick trigger a new ask? | No. `pick` cancels the pause, and its query counts as the last one asked. QA's pick-during-a-pause test. |
| One request at a time, stale answers ignored? | Yes, per address (AC3 tests, QA's three-query and away-and-back tests). The physical address and each owner card have their own suggester. |
| Anything asked beyond the length limits? | No. `lookupQuery` refuses a street over 200 or a city over 100 user-perceived characters, so neither the form nor the debug check screen sends one. State and ZIP aren't checked (handoff item 4), as AC1 asks: a State or ZIP the form would refuse on Save, however long, is still part of the query (observation 7). |
| Which network calls are new? | Only `AddressLookup.find`, through the phone's Geocoder; the Map tab only asks `isAvailable()`. No key, client id or URL was added. |

### The developer's open choices (handoff items 1 to 6)

1. **Suggestions stay while the user types on.** Agreed. They go when the
   pause ends on a different query or one too short, and a new answer
   replaces them (QA's AC4 tests). A user who keeps typing can still tap
   an older row, which then fills the fields as shown: that is a tap the
   user chose, and the row says exactly what it fills.
2. **Hidden stays hidden for the same query; a pick counts as the last
   query.** Agreed: both follow AC2's "isn't asked again", and they keep
   the phone quiet while the user tidies an address by hand. Any real
   change asks again (QA's hide test). The same rule means a query that
   came back "unavailable" (no signal) isn't asked again until the user
   changes the address (observation 4).
3. **The list under the State and ZIP row.** Meets AC4 ("under the address
   that asked"). In the truck, on a 360 x 640 dp phone with a 280 dp
   keyboard up, the first row lands behind the keyboard even with the
   street field at the top of the screen (observation 3). Taller phones
   are fine. Not a defect; the device check records it.
4. **AC1's limits in `lookupQuery`.** Agreed; the check screen follows
   the same rule.
5. **Save closes the suggesters only once the checks pass.** Agreed:
   while the user fixes an error the suggestions keep working, and a pick
   then saves its point (QA's test). If the save itself throws after the
   checks (a database error), the suggesters stay closed for the rest of
   that edit; harmless, and no criterion covers it.
6. **The fake's `available` read once at open.** Fine; the phone's adapter
   keeps a completed answer anyway (AC11).

### Review of the code against CLAUDE.md and the decisions (round 8)

| Rule | Finding |
| --- | --- |
| No feature imports another (D10) | `features/map/map_screen.dart` gains `core/platform/address_lookup.dart` only; `features/properties/` gains its own `address_suggestions.dart` and `core/` files. Grep finds no import between `features/map` and `features/properties`; `layers_test.dart` passes. |
| Only the adapter imports the plugin | Unchanged: `core/platform/address_lookup.dart` (S04-1 AC4's pin passes). |
| The debug check screen (Q171) | Unchanged and still debug-only: `app.dart` and `about_screen.dart` weren't touched; S04-1 AC9's "never in a release build" tests pass. |
| Rules advise, validations block (NFR-15) | A lookup never blocks: no `await` on it in Save; failures show nothing; a pick only fills fields the user can edit. |
| Offline first, no secrets | The one online call is behind `AddressLookup`; the notice and About say what is sent. No key, id or URL added. |
| 48 dp targets, both themes | Rows (`minTileHeight: 48`, measured at least 48 dp), "Hide suggestions" (48 dp `IconButton`), guidelines at 320 dp and 2.0x in both themes (AC8). |
| American spelling (O34) | QA searched both commits' added lines: none British. |
| Tests weakened? | No. `about_texts_test.dart`, `about_screen_test.dart` and QA's `about_screen_qa_round10a_test.dart` read the imagery paragraph as `[5]` instead of `.last` and still compare the same full text; the paragraph lists now expect seven paragraphs word for word. `geocoder_address_lookup_test.dart` and `address_lookup_test.dart` only gained tests. |
| Disposal | The form disposes its suggester before the controllers; each `OwnerDraft` disposes its suggester first. `close()` is idempotent, and an answer after `dispose` returns before reading a controller or notifying (QA's suggester tests). |
| Dead code | None found. `_lookup` in the form is used for new owner cards. |

### Defects (round 8)

None. The next defect ID is D04-5.

### Observations (round 8; not defects)

1. **The Map tab asks `isAvailable()` once per map state, not each time it
   opens.** The tab's state lives in the shell's indexed stack, so it is
   made the first time the Map tab opens and kept across tab switches
   (QA's `QA S04-3 AC10 (observation 1)` pins it). The story's note asks
   for exactly this ("asks ... once"); only the handoff's "each time its
   map state is made (opening the tab)" reads as more. Effect: if that one check threw or timed out
   (AC11), the card shows no sentence while the tab keeps its state,
   usually the app's run. That is the safe side, and the form asks again
   each time it opens.
2. **The sentence shows until the network check answers.** With no
   signal, the card first shows the sentence, then the banner comes and
   the sentence goes, as the banner itself appears late today (QA's `QA
   S04-3 AC10 (observation 2)`). Brief and harmless; the device check
   records it.
3. **Suggestions can land behind the keyboard on small phones.** Measured
   at 360 x 640 dp, 1.0x text, with a 280 dp keyboard (visible to y 360):
   with the street field just under the app bar (y 60 to 116) the notice
   ends near y 320, the heading starts at y 332 and the first row is at
   y 400 to 472, under the keyboard. On 393 x 851 dp phones the first row
   is above a keyboard of that size. AC4 asks for the list "under the
   address that asked", which this meets. If the owner's check shows it,
   the analyst could put the list under the field being edited, or scroll
   the first row into view when suggestions arrive.
4. **A query that came back "unavailable" isn't asked again for the same
   text.** Typing an address with no signal and then driving into signal
   shows nothing until the user changes the address (AC2's rule, applied
   to every query asked). Changing it back to the old query would not
   loop, but simply not recording an unavailable query as asked would
   make the suggester ask again at once after each answer; a fix needs
   care. Low value in practice; noted for the analyst.
5. **Online, the card with the sentence scrolls at 1.3x text on 360 x 640
   dp** (30 dp) **and on 320 x 568 dp at 1.0x** (22 dp), anchored at "Add a
   point" (D03-111). AC10 asks for 1.0x on 360 x 640, which holds with
   94 dp to spare.
6. **A timed-out availability check runs on in the background.** Its late
   answer is dropped (QA's AC11 test), but it can still ask the phone for
   the Geocoder once; that is a local call and sends nothing.
7. **State and ZIP have no limit in the query.** Neither field has a
   `maxLength`, and `lookupQuery` checks only the street and the city
   (AC1, handoff item 4). A pasted or mistyped State or ZIP that the form
   would refuse on Save ("Texas", "786431", or a long paste) is still
   sent as typed. If the analyst wants nothing sent beyond what the form
   can save, `lookupQuery` could leave out a State over 2 or a ZIP over
   10 characters, keeping a partly typed ZIP, which helps the lookup. The
   text is the user's own address either way, and the notice says it is
   sent.

### Owner's device checklist for S04-3 AC9 (and AC10), on "WPT debug" from `291da50` or later

Install the debug APK ("WPT debug", artifact `app-debug-apk`, a zip holding
`app-debug.apk`; it installs beside the release app with its own data).
Don't send addresses or coordinates in the report back; say "right" or
"wrong" for each part and the town only if needed.

| Record | Value |
| --- | --- |
| Phone model, Android version | |
| Display size and font size (Settings, Display) | |
| Commit the APK was built from | `291da50` or later |
| Date | |

*Map card (AC10), before any address is picked*

1. With signal, "Add property", a name only, Save. Open the Map tab. The
   card shows "Put your property on the map", its first sentence, then
   "Or type its address in Edit property and pick a suggestion.", then
   "Draw boundary", "Place on map" and "Add a point", with no scrolling.
   If the sentence is missing, note it and go on (observation 1: it is
   asked once per app run; close the app fully and reopen to retry).
2. Turn on airplane mode, close the app fully and reopen it, open the Map
   tab. The offline banner shows and the card has no address sentence.
   Note whether the sentence flashed before the banner came
   (observation 2). Turn airplane mode off.

*The property form (AC9)*

3. With signal, Home's menu, "Edit property". Under the ZIP, "With
   signal, the address you type is sent to Google to suggest matches."
   shows. If not, stop and say so.
4. Tap Street address and type the property's street (number and road),
   then stop typing. About a second later "Suggested addresses, from
   Google" shows **directly under Street address** (updated for D04-5 in
   round 8b; on `291da50` it showed under State and ZIP). With the
   keyboard still up, the first suggestion should show whole without
   scrolling or closing the keyboard; the screen may move by itself a
   little to show it. Note whether it did, whether the screen moved, and
   about how long the list took (D04-5 criterion 7). If you ran this step
   on `291da50` before, that note is the "before".
4a. (Round 8b, D04-7; updated in round 8c.) With that list showing, don't
   pick: tap City, type the town and stop typing. Expected with D04-7's
   fix (`b231ca2` or later): when the list under Street address goes, City
   stays where it is on screen, and Street address comes back into view
   above it. Note whether City moved at all. Then put City back as it
   was, tap Street address and go on once its list shows again.
4b. (Round 8c, D04-8; updated in round 8d.) With the list under Street
   address showing again, tap City and type part of the town, then tap
   the right suggestion. Expected with D04-8's fix (`f76dbc4` or later):
   City stays where it is on screen with the keyboard up, and Street
   address comes back into view above it with the address filled in.
   Note whether City moved at all, or went up under the top bar. Then go
   on with step 5 (type the street again to bring a list back if needed).
5. Tap "Hide suggestions" (the X): the list closes and no field changes.
   Wait 3 seconds: it stays closed. Add a space at the end of the street
   and stop: it stays closed (the same address).
6. Delete the street's last character, wait 2 seconds, type it back and
   stop: the list shows again. Tap the right row. Street address, City,
   State and ZIP fill in and the list closes. Note whether each part was
   right.
7. Tap "Save". The form closes at once.
8. Home's menu, "Property details". The map point row says "From the
   address (approximate)".
9. Open the Map tab. It opens centered on that point with the property
   marker, and the empty card is gone.
10. Turn on airplane mode. "Edit property", add a letter to the street,
    wait 3 seconds: no list and no message, and the screen doesn't freeze.
    Tap "Save": it saves at once. Turn airplane mode off.

*Optional*

11. With signal, "Edit property", "Add owner", a name and a mailing street
    with a small typo in the city; pick the suggestion and Save. Property
    details shows the owner's corrected address, and the map point row
    still says what it said in step 8.
12. In About, "Important" ends with the paragraph about the address
    lookup.

Send: the table above, which steps passed, the times, the row's words in
step 8, where the Map tab opened, what airplane mode did, and the notes
for steps 1, 2, 4, 4a and 4b.

### Sprint 4 status after round 8

| Item | Status | Open |
| --- | --- | --- |
| S04-3 | Done | AC9, the owner's check (above) |

The other stories are as after round 7. D04-3 (D04-4) is being fixed in
parallel and isn't covered here.

## Round 9: S04-10

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 93bda97` ("Merge S04-10 into
sprint-04", the merge of the developer's `dcca126`). The review reads
`git diff 914032d dcca126`. The commit before the story is `914032d`;
`cbbff8b`, between them, changes only docs.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-10 American English spelling | 7 | 7 | 0 | 0 | Done |

Round 9 found no defects. The next ID stays D04-6, because D04-5 is the
developer's fix to the address suggestions, running in parallel. QA added
3 tests in one new file and changed no production code. Observations 1 and
2 are for the analyst.

### Results of analyze and test (round 9)

Run from `app/` after `git reset --hard 93bda97`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | Clean before QA's file was added, so codegen is up to date and no `*.g.dart` changed |
| `flutter analyze` | No issues found! |
| `flutter test --reporter json` (UTC) | All tests passed: 5926 passed, 13 skipped, 0 failed. That is the developer's 5923 (5915 before the story plus the guard's 8) plus QA's 3 new tests |
| `flutter test --reporter json` on `914032d` (before the story), for AC7 | 5902 passed, 13 skipped and 13 errors. The errors came only from QA's copy of the tree: it was exported with `git archive 914032d app .github`, which leaves out `docs/` and `tool/`, and those 13 tests read files there (`release_signing_qa_test.dart`, the catalog review tests and `ecoregion_data_qa_test.dart`). 5902 + 13 matches the developer's 5915 |

QA's new file is `app/test/core/american_spelling_qa_test.dart`, with 3
tests: one for AC3 (the CI and Gradle texts) and two for AC4 (the route's
`accuracy` parameter and the names in the schema dumps).

### S04-10 American English spelling

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The guard's scan (`S04-10 AC5: no file under lib/, test/, assets/catalog/ or ../.github/ has a British spelling, ...`) passes over all of `lib/`, which holds every user-visible text: labels, hints, tooltips, semantics labels, messages, notification texts, and share and backup texts. QA also searched every text file outside `docs/` for British stems inside longer words (such as "centreline" or "greyscale"), which the guard's whole-word match can't see. It found none in `lib/`. Tests find the American texts: `S03-9 AC1: the FAB "Add" opens "Add to the map" ...` (`find.text('Point at the center of the map')`), `S03-11 AC5: Circle: "Tap the center, then a point on its edge."; ...` and `S03-11 AC5: an edge point under 1 m from the center gives "Tap a point on the circle's edge, away from its center."`. About's row is checked by `S04-6 AC10: a "Licenses" row at least 48 dp high, ...` and by the row list in `about_screen_test.dart` (`'Licenses'`). `about_screen.dart` already read "Licenses" before the story, because S04-6 was built after O34. | PASS |
| 2 | The guard passes over `lib/` and `test/`, and its self-checks show that it splits camelCase, SCREAMING_SNAKE_CASE and kebab-case names. QA read the diff: `accuracyMeters`, `metersPerMile`, `pointAtCenter` (both the `AddSheetTexts` constant and the `AddToMapChoice` value), `lengthMeters`, `isCanceled`, `PhotoSourceResult.canceled`, `CenterOn`, the controller's `center`, the test helpers, and the key `add-point-at-center`, which `add_point_round10b_qa_test.dart` uses. Third-party names kept their own spelling: `Colors.grey` is allow-listed (see below), and no other British third-party name is used. | PASS |
| 3 | Every changed comment, doc comment, test name and group name is its old line made American (see the line check under AC7). In `ci.yml`, lines 165 and 321 read "labeled WPT debug" and "labeled Wildlife Plan Tracker"; in `build.gradle.kts`, line 82 reads `labeled "WPT debug"`. No test pinned either message before (`release_signing_qa_test.dart` pins the label and the application ID), so QA added `QA S04-10 AC3: ci.yml's debug and release APK checks say "labeled", and the Gradle file's debug comment too`. Every test name keeps its story and criterion ID (see the name comparison under AC7). | PASS |
| 4 | `git diff --stat 914032d dcca126 -- app/drift_schemas app/lib/core/data/tables app/assets` and the same for every `*.g.dart` are empty. So the schema dumps are unchanged byte for byte, and `schemaVersion` stays 4 because `app_database.dart` wasn't touched. The migration, backup and restore tests pass, and their only changed lines are spelling in names and comments. QA read every changed line in `lib/` that holds a string literal. They are user texts, two `toString`s (`LoggedFix` and `CenterOn`, neither stored nor parsed) and the widget key `add-point-at-center`. The route's query parameter stays `accuracy` (`app_routes.dart` line 51, read back in `app.dart` line 178), and the stored columns are still `logged_accuracy_m` and `location_accuracy_m`. `AddToMapChoice` is never stored: nothing uses its `.name`, `byName` or `values`. `backup_service.dart`, `reminder_sync.dart`, `notification_requests.dart`, `notification_scheduler.dart` and `table_registry.dart` changed only in comments, so no manifest key, setting key, channel ID, payload, or file or folder name changed. No test fixture changed, and `test/core/catalog/fixtures/*.json` contain no British word. No stored name is British, as the handoff says. QA added `QA S04-10 AC4: a GPS point's accuracy still travels in the new feature route's "accuracy" query parameter ...` and `QA S04-10 AC4: the schema dumps keep the accuracy columns (logged_accuracy_m, location_accuracy_m), and no stored table or column name took a renamed word`, which covers schema v1 to v4. | PASS |
| 5 | QA read and ran the guard's 8 tests and planted British text of its own (all reverted; `git status` clean afterwards): "Licence colours" in a `lib/` comment; `qaPlantACCURACY_METRES` in `lib/`; `'map-centre-key'` with "initialise; Analyse; spelt" in a `test/` file; "neighbour" in a new `.txt` file under `test/`; "Neighbour" in a name in `assets/catalog/practices.json`; "behaviour" in a `ci.yml` comment; "centred" on the guard's own first line; and "behaviour" between copies of the word-list markers in a `lib/` file. The guard reported each one as `file:line: word` (12 hits). The markers skipped nothing outside the guard's own file, and "cancellation analyst otherwise advise hour" on the same lines passed. A file that isn't UTF-8 was skipped, as designed. Stale entry: QA changed line 453 of `map_filters_round13a_qa_test.dart` so the allow-listed token matched nothing, and the guard failed with "allow-list entries matching nothing". The one entry has a file, the exact token and a reason. The word list matches the list in the notes, with every -ise stem expanded. | PASS |
| 6 | QA's runs above: `flutter analyze` reports no issues, `build_runner` left every generated file unchanged, and `flutter test` passes. The developer's runs are in the handoff. | PASS |
| 7 | **Spelling only:** a script compared each of the 139 changed files (every changed file except the new guard and the sprint file). It paired old and new lines (`difflib`, without autojunk) and changed each old line's British forms to American, keeping case: centre, metre, colour, cancelled, grey, labelled, neighbour, behaviour, honour, initialis, recognis, licence and spelt, with their inflections. Every file keeps its line count, and each of the 988 changed lines is exactly its old line made American. No line was added, removed or otherwise changed, so no logic, layout, route, stored value or expectation changed. QA also checked that no renamed name could capture another: none of the new American names existed in the tree before the story, and the old files had no unqualified `center` in scope (the existing ones were qualified, such as `TextAlign.center`, or were the GeoJSON key `"center"`). **Count:** QA compared the two JSON reports (`914032d` before the story and QA's run after it) by file and test name, with the old names made American. Every old test is in the new run with the same kind of outcome (run or skipped), and the 13 skipped tests are the same 13. The only new tests are the guard's 8 and QA's 3. No test was removed, skipped or merged. | PASS |

### The allow-list entry for `'grey': Colors.grey` (handoff)

QA agrees with the developer: keeping the key and allow-listing it is
right, and the notes' "becomes `'gray'`" shouldn't be followed. The key
isn't a word of ours. It is the name of Flutter's constant, and the test
builds the texts it searches `lib/` for from it (`Colors.$name[$shade]`,
`Colors.$name.shade$shade`, `Colors.$name,` and so on). QA checked both
keys with `// QA plant: Colors.grey[500]` planted in `legend_card.dart`
(reverted afterwards):

| Key | `QA S03-13 AC7: no file in lib/ but activity_colors.dart names a Material color equal to ...` |
| --- | --- |
| `'grey'` (as committed) | Fails: `lib/features/map/legend_card.dart: Colors.grey[500]` |
| `'gray'` (as the notes say) | Passes: the test no longer sees `Colors.grey` |

Any reshaped test that is just as strong must still contain the text
`Colors.grey`, or split it to get past the guard, which is worse. So the
allow-list entry, which names this one line and gives its reason, is the
honest form. The guard would still flag a `Colors.grey` added to `lib/`,
because the entry covers only this test file. For the analyst: this entry
replaces the note in S04-10 that says "The map key `'grey'` beside it is
ours and becomes `'gray'`".

### Review of the code against CLAUDE.md and the decisions (round 9)

| Rule | Finding |
| --- | --- |
| Stored names never change (D6) | None changed (AC4 above). |
| No production change beyond spelling | 988 lines, each changed one for one (AC7). |
| No secrets, no network | None added. The guard reads only local files. |
| Generated code up to date | `build_runner` leaves no change. |
| Dead code | None. Every helper in the guard is used; `_Allowed.toString` names the entry when the stale check fails. |
| Formatting | Only the guard was formatted. Lines that got shorter elsewhere (for example "cancelled" to "canceled") weren't reformatted, which is fine because CI has no `dart format` check. |

### Defects (round 9)

None. The next defect ID is D04-6.

### Observations (round 9; not defects)

1. **British text outside the guard's roots.** The repository's `tool/`
   folder is outside S04-10's `lib/`, `test/`, `assets/catalog/` and
   `.github/`. In it, `tool/counties/build_counties.dart` has a private
   function `_labelled` (lines 229 and 286), which kept its spelling and
   which the guard can't see. O34 asks for American identifiers
   everywhere. The guard doesn't scan `app/tool/`, `app/android/` or the
   repository's `tool/`, so British text could come back there. Today,
   `_labelled` is the only British word in any text file outside `docs/`,
   `.git/`, `.claude/` and the allow-listed line (QA's search). For the
   analyst: rename `_labelled` (one line) and add `../tool/`, `tool/` and
   `android/` to the guard's roots. Binary files are already skipped.
2. **The guard matches whole words and name parts only.** As AC5 asks, a
   British stem inside a longer lower-case word passes: "centreline",
   "greyscale", "millimetre", "centimetre", "colourless", "behavioural".
   None of these is in the scanned roots today. If they matter, each one
   is a line in the word list.
3. **The handoff's figures match QA's.** QA counted the same 139 files,
   988 changed lines and 8 guard tests.

### Sprint 4 status after round 9

| Item | Status | Open |
| --- | --- | --- |
| S04-10 | Done | Nothing |

The other stories are as after round 8. D04-5 is being fixed in parallel
and isn't covered here.

## Round 8b: D04-5

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 9296c59` ("Merge D04-5 into
sprint-04": S04-10's spelling sweep, then the developer's `d2e488e` for
D04-5). The review reads `git show d2e488e`.

| Item | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| D04-5 The first suggestion is behind the keyboard (S04-3) | 7 | 5 | 1 (criterion 4: D04-7) | 1 (criterion 7) | Failed QA (D04-7) |

Round 8b found one defect, D04-7 (minor): a list that goes away above the
field the user is typing in moves that field up under the app bar. The
fix itself works: the first suggestion now shows above a 280 dp keyboard
from both starting places, at 1.0x and at 1.15x text. QA added 10 tests in
one new file (6 run, 4 skipped for D04-7); no production code was changed.
S04-3's own criteria still hold (its status is unchanged).

### Results of analyze and test (round 8b)

Run from `app/` after `git reset --hard 9296c59`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean before QA's file (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5953 passed, 17 skipped, 0 failed (17:41). That is the developer's 5947 and QA's 6 running tests; the 17 skips are the 13 earlier ones and QA's 4 for D04-7 |

QA's new file: `app/test/features/properties/address_suggestions_keyboard_qa_test.dart`,
10 tests, 6 running and 4 skipped for D04-7. The 4 fail with
`--run-skipped --plain-name D04-7` (City at y 25 to 81, ZIP at y 25 to 81,
City at 1.15x at y -2.7 to 57.3, and the owner card's City, each against a
room of y 56 to 360). Throwaway probes measured the fields and lists with
the keyboard and the end-of-form clamp; they ran in a test file that was
deleted afterwards.

QA's tests place the field where the phone's own caret scroll leaves it
(the field tapped, then typed in), where the developer's tests scroll the
form to an exact start after typing (their choice 5). Both are useful: the
caret scroll leaves a field low at about y 281 to 337, which is how D04-7
showed up.

### D04-5 The first suggestion is behind the keyboard

| Criterion | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's two `D04-5 AC1: at 360 x 640 dp, 1.0x text and a 280 dp keyboard, typing in Street address (top/low) …` (list between Street address and City, three rows; the field, the heading with "Hide suggestions" and the whole first row within y 56 to 360; focus kept; the notice still under ZIP), `D04-5 AC1 at 1.15x (top/low)` and `D04-5 AC1 in the dark theme (low)`. QA measured the same layout independently. Street address placed by `ensureVisible` at y 60 to 116 gives a list at y 132 to 372, the heading at about 132 to 180 and the first row at 180 to 244, all above y 360 with no scroll. That is the developer's 56/128/176 shifted by the 4 dp of a different start. In round 8, the first row was at y 400 to 472. QA: `QA D04-5 AC4: the reveal leaves focus, the caret and the text as they were …` (Street address low: the form scrolls, and the first row ends in the room). | PASS |
| 2 | The developer's six `D04-5 AC2: typing in City / State / ZIP (top/low) …` and `D04-5 AC2: a list under Street address stays there while the user types in City; the next answer's list shows under City and none is left under Street address`. QA: `QA D04-5 AC2: from a three-row list under Street address to City's own answer, with City where the caret scroll leaves it: City, the heading and the first row end in view, one list only`. | PASS |
| 3 | The developer's two `D04-5 AC3: typing in an owner card's street (top/low) …` (no box). QA: `QA D04-5 AC3: typing in an owner card's City …` and `… ZIP …` (under the card's City and above its State, or under the State and ZIP row and above Phone; field, heading and first row in view; focus kept). The cards in these tests are added after the lookup is known (the case the developer fixed, choice 3). | PASS |
| 4 | The developer's `D04-5 AC4` tests: the offset is unchanged when the rect is already visible; from the low start the first row's bottom ends at y 360; a pick, "Hide suggestions", an empty answer and an answer that takes a list away leave the offset unchanged; a ZIP answer replacing a Street list scrolls just enough. QA read `_reveal`: least movement (the current offset clamped between the offsets that put the rect's top at the room's top and its bottom at the room's bottom), or the field's top at the room's top when the rect is taller; it runs only when `listsShown` changes and the slot is showing. QA: `QA D04-5 AC4: the reveal leaves focus, the caret and the text as they were; typing on during its 200 ms animation throws nothing and the field stays in view`. **But "the field the user typed in is never scrolled out of view" fails when a list goes away above that field.** With a three-row list under Street address, the user taps City (the caret scroll leaves it at y 281 to 337) and types. When the pause ends, the old list goes (City's query differs) and City moves up by the list's height to y 25 to 81, with 31 of its 56 dp under the app bar. At 1.15x it moves to y -2.7 to 57.3, entirely under the app bar. It stays there while the next answer is on its way (about a second on the owner's phone, S04-1 AC9), and for good if that answer brings no list, until the next key. The same happens for ZIP and for an owner card's City. D04-7. | FAIL (D04-7) |
| 5 | The developer's two `D04-5 AC5: at 360 x 640 dp with 2.0x text and the keyboard (top/low) …` (Street address whole with its top at the room's top, the heading's top above y 360, focus kept, each row reached by scrolling and hit-testable in the room). QA read the rule in `_reveal`: when the rect is taller than the room, it goes to `atTop`. | PASS |
| 6 | The developer's two new `D04-5 AC6: S04-3 AC8 with the list under the State and ZIP row …` (light and dark), and S04-3's own AC8 tests (unchanged, now with the list under Street address). The full suite passes, including every S04-3 test, QA's round 8 tests (unchanged: `userEdited()` with no part still works), S04-3 AC7's notice test, and S04-10's spelling guard. Diff check: in `address_suggestions_test.dart` only the two named tests' place checks changed. Under the physical address, "below ZIP, above Location" became "below Street address, above City". On the owner card, "below the card's ZIP, above Phone" became "below Street or PO box, above the card's City". Each still pins the list between two fields; nothing else in those tests or any other test changed. | PASS |
| 7 | The owner's phone: round 8's checklist, step 4 (updated) and new step 4a. | Needs device |

**Measured** (360 x 640 dp, Roboto, 280 dp keyboard, so the room is y 56 to
360; QA's probes, placement by the caret scroll unless noted):

| Case | Field typed in | After the pause | After an answer with no list |
| --- | --- | --- | --- |
| 1.0x, Street address (placed by `ensureVisible`), its list arrives | 60 to 116 | list 132 to 372, first row 180 to 244 | n/a |
| 1.0x, then City typed under that three-row list | 281 to 337 | 25 to 81 (list gone) | 25 to 81 |
| 1.0x, then ZIP typed under that list | 281 to 337 | 25 to 81 | 25 to 81 |
| 1.15x, then City typed under that list | 277 to 337 | -3 to 57 | -3 to 57 |

When the next answer does bring a list for City, the reveal brings City,
the heading and the first row into view (QA's AC2 test), so with signal
and a useful answer the jump lasts as long as the lookup takes.

**Focus and the caret.** Untouched. `_reveal` only animates the scroll
position; focus, the selection and the text are the same before, during
and after the reveal, and typing on in the middle of the 200 ms animation
throws nothing and leaves the field and the first row in view (QA's AC4
test). The probes found the City field's caret where the user left it
after the list above it went away.

**The list moving between fields while the user types on.** As the
criteria say, a list stays where it is while a pause runs, goes when the
pause ends on another query, and the next answer's list shows under the
field then edited. The step in between (the list going away above the
field) is D04-7.

### The developer's choices (D04-5)

1. **Under the State and ZIP row, the list comes first and the notice
   after it.** Agreed. The notice is still under the row (S04-3 AC7's test
   is unchanged), "directly under" means the same for all three parts, and
   the rect to reveal is shorter.
2. **The list after the field's own bottom space, with the same space
   under it.** Agreed; it reads as part of the field above it.
3. **The card added after the lookup was known.** Confirmed fixed:
   `_seen` is read in `initState`, and QA's owner card tests (cards added
   after the form opened) and the developer's AC3 (low) show the list
   revealed.
4. **Flutter clamping the offset when a list goes away near the form's
   end.** A user wouldn't notice anything wrong. QA's `QA D04-5
   (developer's choice 4): …` test covers it. With two owner cards, the
   list under the last card's State and ZIP row, the form scrolled to its
   end and the last row picked, the offset clamps. The fields above the
   list slide down into view (the card's ZIP from above the room to
   y 52 to 108), and "Add owner" stays exactly where it was. It reads as
   the list collapsing. "Hide suggestions" can't be tapped there, since
   it is scrolled off the top.
5. **The tests set the start after typing.** Reasonable for pinning the
   criteria's two starts; QA's tests add the caret scroll's own place.

### Review of the code (round 8b)

| Rule | Finding |
| --- | --- |
| No feature imports another (D10) | `address_suggestions.dart` adds `package:flutter/rendering.dart` (`RenderAbstractViewport`) only; `layers_test.dart` passes. |
| Nothing about when or what to ask changed (D23) | `userEdited` only records the part; `_paused`, `_askIfDue` and `_ask` are unchanged. S04-3 AC1 to AC3 tests and QA's round 8 tests pass unchanged. |
| 48 dp targets, both themes | Rows and "Hide suggestions" unchanged; guidelines pass with the list under Street address and under the State and ZIP row (criterion 6). |
| Listeners and disposal | The slot adds its listener in `initState`, moves it in `didUpdateWidget` (owner cards that move up), and removes it in `dispose`; `_reveal` checks `mounted`, `attached` and that the list still shows. |
| American spelling (O34, S04-10's guard) | The guard test passes; QA's new file and this section use American spelling. |
| Small things | The file's header comment has one line over 80 characters ("… and each owner card. What to ask and how an answer becomes suggestions are the domain's"); cosmetic. |

### Defects (round 8b)

**D04-7** (D04-5, S04-3). Severity: minor. A list going away above the
field the user is typing in moves that field up under the app bar.

- Steps: QA's four skipped `QA D04-5 AC4 D04-7: …` tests in
  `app/test/features/properties/address_suggestions_keyboard_qa_test.dart`,
  run with `--run-skipped --plain-name D04-7`. Or by hand: a 360 x 640 dp
  phone, the keyboard up; type a street with three suggestions and don't
  pick; tap City (the phone scrolls it to just above the keyboard) and
  type the town; stop typing.
- Expected (D04-5 criterion 4): "The field the user typed in is never
  scrolled out of view": City stays between the app bar and the keyboard
  when the list under Street address goes, while the next answer is on its
  way, and after an answer with no list.
- Actual: City moves from y 281 to 337 up to y 25 to 81 (31 dp under the
  app bar) as soon as the pause ends, and at 1.15x text to y -3 to 57
  (wholly under it). It comes back only when an answer brings a list for
  City (after the lookup's time, about a second on the owner's phone) or
  when the user types again; with an answer that brings nothing, it stays
  hidden. The same for ZIP, and for an owner card's City under a list on
  the card's street.
- Cause: at the pause's end `_paused` clears the list for the old query,
  so the content above the field shrinks by the list's height (about
  256 dp with three rows at 1.0x) at an unchanged scroll offset. No scroll
  is made, but the field leaves the view all the same. Before D04-5 the
  list sat below all four fields, so a list going away never moved the
  field typed in.
- Suggested fix (not tried by QA): when a slot's list goes away while the
  part being edited lies below that slot (the suggester's last edited part
  comes after the slot's part, or the focused field is below it), keep the
  content below still: after that frame, move the offset back by the
  height the slot lost, clamped. A pick or "Hide suggestions" in the
  slot itself isn't this case, so criterion 4's "a pick … doesn't scroll"
  still holds. Then remove `skip` from QA's four D04-7 tests and delete
  `QA D04-5 today (D04-7): …`.

### Observations (round 8b; not defects)

1. **The low start depends on the phone.** The developer's "low" start
   (the field's bottom at the keyboard's top) and the caret scroll's own
   place (bottom about 23 dp higher, from `scrollPadding`) both reveal
   well; the owner's check (criterion 7) is the real answer for their
   phone and keyboard height.
2. **At 2.0x text the rows are reached by scrolling**, as criterion 5
   allows; the heading's top shows above the keyboard so the user sees
   that suggestions came.

### Owner's device checklist

Round 8's checklist above is updated: step 4 now expects the list
directly under Street address with the first suggestion in view and the
keyboard up (D04-5 criterion 7), and step 4a records D04-7 on the phone.
Use a "WPT debug" APK built from `9296c59` or later.

### Sprint 4 status after round 8b

| Item | Status | Open |
| --- | --- | --- |
| D04-5 (S04-3) | Failed QA | D04-7 (minor); criterion 7, the owner's check |
| S04-3 | Done | AC9, the owner's check; D04-5 above |

S04-10 is being verified by another QA in parallel and isn't covered here.

## Round 8c: D04-5 with D04-7's fix

On 2026-12-03, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard b231ca2` ("Merge D04-7 into
sprint-04", the developer's `e43dff6`). The review reads `git show
e43dff6`. In `lib/` it changes only `address_suggestions.dart`.

| Item | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| D04-7 (D04-5 criterion 4: a list going away above the field typed in) | 1 | 1 | 0 | 0 | Fixed |
| D04-5 The first suggestion is behind the keyboard (S04-3) | 7 | 5 | 1 (criterion 4: D04-8) | 1 (criterion 7) | Failed QA (D04-8) |

D04-7 is fixed: when the pause ends on another query, the field typed in
stays exactly where it was on every frame. That holds at 1.0x and 1.15x
text, for City and ZIP and for an owner card's City, with focus and the
caret untouched. One case of criterion 4 is left, and it is new as a
defect: a pick or "Hide suggestions" in the list above the field typed in
still moves that field under the app bar. QA's round 8b suggestion
excluded pick and hide from the correction (to keep "a pick … doesn't
scroll the form"), and the developer followed it, so the case came from
QA's own advice. It is raised as D04-8 (minor), with a choice for the
analyst between two of criterion 4's sentences.

### Results of analyze and test (round 8c)

Run from `app/` after `git reset --hard b231ca2`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean before QA's changes (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5968 passed, 16 skipped, 0 failed (16:21). That is the developer's 5962 and QA's 6 new running tests; the 16 skips are the 13 earlier ones and QA's 3 for D04-8 |

QA added 9 tests to `app/test/features/properties/address_suggestions_keyboard_qa_test.dart`,
in the group "QA D04-7 (round 8c): the fix": 6 run and 3 are skipped for
D04-8. The 3 fail with `--run-skipped --plain-name D04-8`: City at y 25 to
81 after a pick at 1.0x, at y -2.7 to 57.3 after a pick at 1.15x, and at
y 25 to 81 after a hide at 1.0x, each against a room of y 56 to 360. A
throwaway probe measured where the Street address field sits with the form
at its top, and pick and hide from the caret scroll's place; it was
deleted afterwards.

### D04-7 re-check

| Check | Evidence | Result |
| --- | --- | --- |
| Round 8b's cases | QA's four `QA D04-5 AC4 D04-7: …` tests, unskipped by the developer and otherwise unchanged, now pass: City and ZIP at 1.0x, City at 1.15x, and an owner card's City. Each holds while the answer is on its way and after an answer with nothing. QA added ZIP and the owner card's City at 1.15x in the frame test below. | PASS |
| No one-frame jump | `QA D04-7: at 1.0x / 1.15x text, City / ZIP / an owner card's City stays exactly where it was on every frame …` (four tests). They pump 16 ms frames through the frame the pause ends in and 20 frames after it, then the answer's frame and the settle. The field's top is the same on every frame. Read: `_keepBelowStill` calls `jumpTo` in the suggester's listener, before `setState` removes the list, so the next layout applies both together. | PASS |
| Focus and the caret | The same four tests set the caret mid-text (offset 2) before the pause ends. Focus and the caret are unchanged after the list goes and after the answer. The developer's `D04-7: when the pause ends on City …` checks focus and the caret at the end. `_keepBelowStill` only moves the scroll position. | PASS |
| What the correction moves | `QA D04-7: the correction is the list with its space: …`. The content above the list moves down by exactly the list and the space under it, so Street address comes back into view just above City. | PASS |
| The clamp at the form's top | It can't be reached in the property form. With the form at its top, Street address starts at y 804 at 360 x 640 dp and at y 788 at 393 x 851 and 411 x 914 dp (1.0x, 280 dp keyboard). For City to be on screen below a list, the offset must be at least City's place in the form (876 dp plus the list) less the room's bottom (360 dp), which is more than the list's height. Owner cards sit further down. If a clamp ever applied (a tall phone with no keyboard), it would only leave the field up to that many dp higher, still on screen. No test can make it happen, so none pins it. | PASS (unreachable) |
| Nothing else changed | The diff in `lib/` is `editedPart`, the slot's `_listBox` key, `_wasShowing` and `_closingHere` flags, `_keepBelowStill`, and the two `onPressed`/`onTap` wrappers. When and what is asked is unchanged. In the tests, QA's four D04-7 tests lost only `skip`, QA's "today" test is deleted, and three tests were added; no other test changed. The full suite passes: S04-3's tests, D04-5's 22 keyboard tests and QA's rounds 8 and 8b tests. | PASS |
| Small things | Line 5's long comment is wrapped (no line over 80 characters in the file). | PASS |

### D04-5 (round 8c)

| Criterion | Result |
| --- | --- |
| 1, 2, 3, 5, 6 | PASS, as in round 8b; their tests pass unchanged. |
| 4 | FAIL (D04-8). The pause ending on another query and an answer with nothing now keep the field still (D04-7 above). A pick or "Hide suggestions" in the list above the field being typed in still moves it out of view. |
| 7 | Needs device (round 8's checklist, steps 4 and 4a; 4a now expects City to stay put). |

### Pick or hide in the list above the field typed in

Does a user meet it? Yes, in the same flow as D04-7. A street brings three
suggestions; the user doesn't pick and taps City, which the phone's caret
scroll puts at y 281 to 337. The list stays while they type (S04-3 handoff
item 1), directly above City, from y 25 to 265 at 1.0x (y -3 to 261 at
1.15x). Its heading and "Hide suggestions" are partly (1.0x) or wholly
(1.15x) under the app bar, and its rows are on screen. If the user now
sees the right row and taps it, or taps the visible part of "Hide
suggestions", the list goes with no correction. City then lands where the
list's top was: y 25 to 81 at 1.0x, 31 dp under the app bar, and y -3 to
57 at 1.15x, wholly under it. The list's top was itself under the app bar,
so "the field lands where the list was" isn't on screen. Street address,
just above, is hidden too.

- After a pick the address is filled in, but the user can't see Street or
  City to check it without scrolling. Focus stays in City.
- After a hide the user is mid-word in a field they can't see, until the
  next key's caret scroll brings it back (to y 60 to 116).
- At 1.15x "Hide suggestions" can't be tapped from there (it is under the
  app bar; in QA's probe a tap there hit the app bar's title and the form
  scrolled to its top).

### The developer's choices (D04-7)

1. **The correction is made in the suggester's listener, before the next
   layout.** Agreed: it is what gives no one-frame jump (QA's frame
   tests).
2. **Clamped at the form's top.** Harmless, and unreachable here (above).
3. **No correction for a pick or "Hide suggestions".** It keeps the scroll
   offset unchanged, as criterion 4's "a pick … doesn't scroll the form"
   reads and as QA suggested in round 8b. Measured from where the caret
   scroll leaves City, though, it breaks the same criterion's "the field
   the user typed in is never scrolled out of view": D04-8.

### Review of the code (round 8c)

| Rule | Finding |
| --- | --- |
| D10, D23 | No import changes beyond `dart:math`; what is asked and when is unchanged. |
| Listeners | `_wasShowing` is set in `initState` and `didUpdateWidget`; `_closingHere` is set and cleared around the synchronous `hide()` and `pick()` calls, so it can't leak into a later change. |
| American spelling (O34) | The guard test passes; QA's new tests use American spelling. |

### Defects (round 8c)

**D04-8** (D04-5, S04-3). Severity: minor. A pick or "Hide suggestions"
in the list above the field being typed in moves that field under the app
bar.

- Steps: QA's three skipped `QA D04-7 D04-8: …` tests in
  `app/test/features/properties/address_suggestions_keyboard_qa_test.dart`,
  run with `--run-skipped --plain-name D04-8`. Or by hand: at 360 x 640 dp
  with the keyboard up, type a street with three suggestions, don't pick,
  tap City and type part of the town, then tap a suggestion (or the
  visible part of "Hide suggestions").
- Expected (D04-5 criterion 4): the field typed in is never scrolled out
  of view.
- Actual: City goes from y 281 to 337 to y 25 to 81 (31 dp under the app
  bar) at 1.0x, and to y -3 to 57 (wholly under it) after a pick at 1.15x.
  After a pick it stays there; after a hide, until the next key. QA's
  `QA D04-7 today (D04-8): …` pins it.
- Cause: `_closingHere` skips the D04-7 correction for a pick or a hide in
  that list. That is what QA suggested in round 8b, to keep criterion 4's
  "a pick … doesn't scroll the form".
- For the analyst: criterion 4's two sentences conflict here. (a) The
  suggested fix: apply the same correction to a pick or hide when the part
  being edited lies below the list (drop the `_closingHere` exception in
  that case). The field typed in then stays still, and Street address
  comes back into view just above it, so after a pick the user sees the
  whole filled address. "A pick doesn't scroll the form" would then be
  read as "doesn't move the field the user is looking at"; the developer's
  two `D04-7 and D04-5 AC4: a pick / a hide … doesn't scroll the form`
  tests would check that City doesn't move, and a pick or hide in the
  list under the part being edited (the usual case) would still leave the
  offset unchanged. Then remove `skip` from QA's three D04-8 tests and
  delete `QA D04-7 today (D04-8): …`. (b) Or accept it: the pick
  completes the address and a hide is undone by the next key. Then
  criterion 4 should say the pick and hide case is an exception, and the
  `today` test becomes the pin.

### Owner's device checklist

Round 8's checklist above is updated: step 4a now expects City to stay
where it is when the list under Street address goes (D04-7), and a new
step 4b records D04-8. Use a "WPT debug" APK built from `b231ca2` or
later.

### Sprint 4 status after round 8c

| Item | Status | Open |
| --- | --- | --- |
| D04-5 (S04-3) | Failed QA | D04-8 (minor; the analyst's choice of (a) or (b)); criterion 7, the owner's check |
| S04-3 | Done | AC9, the owner's check; D04-5 above |

## Round 8d: D04-5 with D04-8's fix

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard f76dbc4` ("Merge D04-8 into
sprint-04": the developer's `1dcdc34` and the main session's `fb3ae16`,
which clarifies criterion 4). The review reads `git show 1dcdc34`. In
`lib/` it changes only `address_suggestions.dart`.

| Item | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| D04-8 (D04-5 criterion 4: a pick or hide in a list above the field typed in) | 1 | 1 | 0 | 0 | Fixed |
| D04-5 The first suggestion is behind the keyboard (S04-3) | 7 | 6 | 0 | 1 (criterion 7) | Done |

D04-8 is fixed. A pick or "Hide suggestions" in a list above the field
being typed in now leaves that field exactly where it was on every frame,
with its focus and caret. The street comes back into view above it. This
holds at 1.0x and 1.15x for City, ZIP, an owner card's City and an owner
card's ZIP. A pick or hide in the list under the field typed in still
leaves the offset unchanged. No new defects. One observation, R8d.1,
below.

### Results of analyze and test (round 8d)

Run from `app/` after `git reset --hard f76dbc4`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`. Analyze and
the full suite ran once, at the end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | clean before QA's changes (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 5989 passed, 13 skipped, 0 failed (17:42). That is the developer's 5970 and QA's 19 new tests; the 13 skips are the earlier ones |

QA added 19 tests to
`app/test/features/properties/address_suggestions_keyboard_qa_test.dart`,
in the group "QA D04-8 (round 8d): a pick or hide in a list above the
field typed in". A throwaway probe measured the places below. It was
deleted afterwards.

### D04-8 re-check

| Check | Evidence | Result |
| --- | --- | --- |
| Round 8c's cases | QA's three `QA D04-7 D04-8: a pick / a hide … leaves City in view` tests are unskipped and otherwise unchanged (pick at 1.0x and 1.15x, hide at 1.0x). They pass. | PASS |
| City, ZIP and an owner card's City and ZIP, at 1.0x and 1.15x, pick and hide | `QA D04-8: at 1.0x / 1.15x text, a pick / a hide in the list on the street while City / ZIP / an owner card's City / an owner card's ZIP is being typed in …` (16 tests). Each field is typed where the phone's caret scroll leaves it, with the caret moved to offset 2. City stays at y 281 to 337 (1.0x) or 277 to 337 (1.15x). The street comes back to y 209 to 265 (1.0x) or 201 to 261 (1.15x). On an owner card the street comes back to y 213 to 269 or 205 to 265. For ZIP at 1.0x it comes back to y 137 to 193. | PASS |
| No one-frame jump | The same 16 tests pump 20 frames, 16 ms apart, from the tap. The list is gone on the first frame and the field's top is the same on every frame and after settling. Read: `_keepBelowStill` still runs in the suggester's listener, before `setState`. | PASS |
| Focus and the caret | The same tests: focus stays. After a hide the text and the caret (offset 2) are unchanged. After a pick the field holds the picked part, with the caret at its end. | PASS |
| The rows and the X tappable where seen | Each test taps 8 dp above the bottom of the first row showing below the app bar, or of the X, and the pick or hide happens. For ZIP at 1.15x the first row is under the app bar, so the second row is tapped. The X is under the app bar whenever the field typed in is ZIP (both scales), and for City and an owner card's City at 1.15x. In those cases the user must drag the form down to see the X, as round 8c noted. The tests do that, and the field then stays where the drag left it. | PASS |
| A list under City while ZIP is typed in | `QA D04-8: a pick in the list under City while ZIP is being typed in (before the pause ends) leaves ZIP where it was`. | PASS |
| A list not above the field typed in | `QA D04-8: a pick / a hide in City's own list while City is being typed in (the list isn't above it) doesn't scroll the form on any frame` (2 tests). The developer's `D04-5 AC4: a pick doesn't scroll the form` and `"Hide suggestions" doesn't scroll the form` (Street address's own list) are unchanged and pass. | PASS |
| D04-7 cases | QA's round 8b and 8c D04-7 tests (the pause ending on another query and an answer with nothing, frame by frame) and the developer's `D04-7: when the pause ends on City …` are unchanged and pass. | PASS |
| Nothing else changed | In `lib/` the diff removes the `_closingHere` flag, its check in `_changed` and the two wrappers around `hide()` and `pick()`. The rest is doc comments. When and what is asked is unchanged. In the tests, only the developer's two pick and hide tests changed (they now check that City stays put, with focus, caret and text, and that Street address is in view with its text). QA's three D04-8 tests lost only `skip`, and QA's "today" test is deleted, as the handoff says. All property tests pass (417), as does the full suite. | PASS |

### D04-5 (round 8d)

| Criterion | Result |
| --- | --- |
| 1, 2, 3, 5, 6 | PASS, as in round 8b; their tests pass unchanged. |
| 4 | PASS, as clarified on 2026-12-03 (the field typed in is never scrolled out of view). A list going away above the field being typed in, for any reason, leaves that field still (D04-7 and D04-8 above). A list not above it doesn't scroll the form. |
| 7 | Needs device: the owner's phone (round 8's checklist, steps 4, 4a and 4b; 4b now expects City to stay put after a pick). |

### Review of the code (round 8d)

| Rule | Finding |
| --- | --- |
| D10, D23 | No import changes; what is asked and when is unchanged. |
| Dead code | None left: `_closingHere` is removed everywhere. The doc comments on the slot and `_keepBelowStill` match the new behavior. |
| American spelling (O34) | The guard test passes; QA's new tests use American spelling. |

### Defects (round 8d)

None.

### Observations (round 8d; not defects)

**R8d.1** The correction keys on the part last edited, not on the field
that has focus. QA hit this in a probe with a three-row list under Street
address. The user types "Llan" in City, then, within the 1 s pause, drags
the form down and taps Street address without typing (it is at y 83 to
139). When the list then goes, Street address moves down by the list's
height, to y 339 to 395, partly behind the keyboard. That happens on a
pick of a row or at the pause's end. City, the field typed in, stays
still, so criterion 4 holds. The pause-end path has been like this since
D04-7. A pick only does sooner what the pause end would do anyway. The
next key's caret scroll brings Street address back. A user meets this
only by moving up to Street address within a second of the last key in
City, so QA doesn't raise it. If the analyst wants it closed, the
correction could also check that the focused field is below the list.

### Owner's device checklist

Round 8's checklist above is updated: step 4b now expects City to stay
where it is after a pick, with Street address back in view above it
(D04-8). Use a "WPT debug" APK built from `f76dbc4` or later.

### Sprint 4 status after round 8d

| Item | Status | Open |
| --- | --- | --- |
| D04-5 (S04-3) | Done | Criterion 7, the owner's check (steps 4, 4a and 4b) |
| S04-3 | Done | AC9, the owner's check |
