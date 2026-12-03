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
