# Sprint 04 (v0.4.0) QA report

The rest of Sprint 4 (`docs/backlog/sprint-04.md`, "v0.4.0: the rest of
Sprint 4"). Rounds 1 to 9 of Sprint 4 (v0.3.1) are in
`docs/qa/sprint-04-report.md`; defects here continue from D04-9.

## Round 1: S04-30

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 8fa2c4e` ("Merge S04-30 into
sprint-04", the merge of the developer's `fb4159d`, "S04-30: the map's
position after leaving the tab, a link's accuracy, the drawing warning").
The owner was away; developers were building S04-20, S04-21 and S04-28
alongside.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-30 The map's position: leaving the tab, a hand-made link and the drawing warning | 4 | 3 | 1 (AC3: D04-9) | 0 | Failed QA (D04-9 minor) |

### Results of analyze and test (round 1)

Run from `app/` after `git reset --hard 8fa2c4e`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date) |
| `flutter analyze` | No issues found! (after QA changed two double-quoted test names in its own files to single quotes) |
| `flutter test` (UTC) | All tests passed: 6058 passed, 15 skipped, 0 failed (32:51, on a machine shared with the developers' runs). Without QA's tests that is 6021 passed and 13 skipped; QA's 2 skips are the D04-9 tests |

QA added 39 tests (37 run, 2 skipped for D04-9) in two new files. No
production code, fixture or existing test was changed.

- `app/test/core/domain/map/map_position_qa_test.dart`: 22 unit tests, 21
  run and 1 skipped for D04-9 (AC3, AC4).
- `app/test/features/map/map_position_qa_test.dart`: 17 widget tests, 16
  run and 1 skipped for D04-9 (AC1 to AC4).

Run the skipped tests with:

```
flutter test --run-skipped --plain-name D04-9 test/core/domain/map/map_position_qa_test.dart test/features/map/map_position_qa_test.dart
```

Each `D04-9` test fails today with `Unsupported operation: Infinity or NaN
toInt` (thrown by `accuracyFeet`). Each also has a running test that pins
today's behavior ("today, ... (D04-9; delete with the fix)").

As a probe, QA put the pre-story `map_screen.dart` and `drawing_bar.dart`
back for one run of its widget file (then `git checkout -- app/lib`; the
worktree's `app/lib` is unchanged): the dialog-over-a-drawing, the failed
request under a sheet, the tab flips and both AC4 drawings fail on the old
code, so they test the change. The stand-in for the overview passes on
the old code too, as expected: a disposed map already dropped the fix
(`!mounted`).

### S04-30 The map's position: leaving the tab, a hand-made link and the drawing warning

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's eight `S04-30 AC1: …` tests in `test/features/map/map_position_test.dart`: after a tab switch, "Point at my location"'s fix (no form, no snack bar, nothing stored; back on Map no "Finding", "Add" enabled), and each of the three failed results (timed out, location off, denied) with no message there or back on Map; a pushed screen (About, on the root navigator) with no form then or when it closes; a feature's sheet (the tab's navigator); "Add my position" while drawing (no point, no accuracy line, the drawing goes on); and Move's "Use my location" (no "Move … here?", nothing moved, still draggable). QA: `QA S04-30 AC1: while drawing, with "Discard this drawing?" open when "Add my position"'s fix comes, no point and no message; "Keep drawing" goes back to the drawing as it was (reading 4)` (a root dialog: the shell's page not current), `… a failed request (location off) that ends while a feature's sheet is open shows no message, then or after the sheet closes (reading 2)`, `… Map, Home, Map, then Entries before the fix: it is dropped …`, and `QA S04-30 AC1 (stand-in for the overview): when the Map tab builds something else than the property's map before the fix comes (its only property deleted, say by sync), no form opens and nothing is saved`. QA read `_showing`: mounted; the map's page current in the tab's navigator; the shell's current branch's navigator is the map's; the shell's page current in the root navigator. All three requests that show "Finding your position…" check it after their `finally` clears "Finding", so it can't remain. **The overview itself (S04-14) isn't built**; when it replaces `_PropertyMap`, the state is disposed and the fix dropped, as QA's stand-in shows. S04-14 or S04-15 should add the overview's own case (the handoff says so too). | PASS |
| 2 | The developer's `S04-30 AC2: the form opens as today (S03-9)` and `… back on the Map tab before the fix comes, the form opens as today` ("Finding" still shows on return). QA: `QA S04-30 AC2: with the map showing, a failed request still shows S03-9 AC3's message` and `… while drawing with the map showing, "Add my position" still adds the point`. The S03-9, S03-10, S03-11 and S04-5 suites (`add_point_test.dart`, `move_point` tests, `draw_shapes_test.dart`, the property picker tests) pass unchanged in the full run. | PASS |
| 3 | The developer's unit tests (`8.0`, `8`, `48.77`, `0`, `0.0`, `12.5.toString()` are the accuracy; `NaN`, `Infinity`, `-Infinity`, `1e400`, `-1`, `-0.5`, `abc`, `8 ft`, empty and none are null) and widget tests through the route (`NaN`, `Infinity`, `-Infinity`, `-1`, `abc`: no accuracy line, no warning, no exception; the app's own link shows "Accurate to about 26 ft"). QA, unit: `-1e400`, `+Infinity`, `-NaN`, `nan`, `infinity`, one, three spaces and a tab, `-0.0001`, `-1e-300`, `0x10`, `8,5`, `1_000` are null; `-0`, `-0.0` and `1e-400` are 0 and show "Accurate to about 0 ft" (never "-0"); ` 8 `, a tab and newline round 8, `+8`, `.5`, `8.` are numbers (Dart's parse trims); the app's own link (`AppRoutes.newMapFeature`) read back unchanged for 13 accuracies from 0 to 1e21 and none staying none; a platform fix whose accuracy is NaN travels as "NaN" and reads as none. QA, widget, through the route: `1e400`, `+Infinity`, `-NaN`, empty, spaces and `-0.5` open the form with no accuracy line and no warning; `-0` shows "Accurate to about 0 ft". **But `accuracy=1e308`, a finite number of 0 or more, passes `readAccuracyMeters` and the form throws while it builds (`accuracyFeet`'s `round()` of an infinite number of feet). D04-9 (minor).** | FAIL (D04-9) |
| 4 | The developer's `S04-30 AC4: "Add my position" with a fix less accurate than 100 ft shows the drawing's text, and the point is added` (a line) and `… adding a feature keeps its own text (S03-9 AC2)`; unit tests for 160 ft, none at 5 m and 30.48 m, "about 100 ft" at 30.49 m, and `roughPositionWarning` unchanged. QA: `QA S04-30 AC4: "Property boundary": …` and `… "Area": …` (the exact text, no "save it here anyway", "Accurate to about 160 ft", the point added, Undo enabled); unit: the drawing's text never says "save" or "Long-press" and opens with the same sentence (the same feet) as adding a feature at 30.49, 48.77, 100 and 1000 m; none at 0 m. QA read `drawing_bar.dart`: one bar for every drawing target, so the boundary's and a feature's drawing share the text. | PASS |

### The old test changed (`draw_shapes_test.dart`)

Not weakened. `git show fb4159d -- app/test/features/map/draw_shapes_test.dart`
changes only S03-11 AC1's rough-fix test: its name (S03-9 AC2's warning
becomes the drawing's, S04-30 AC4), a dated comment, and the expected text,
replaced word for word by the texts table's sentence. The setup, the
"Accurate to about 160 ft" line, `findsOneWidget`, and the check that a
further tap leaves "Finish" enabled (it never blocks) are unchanged.

### The app's own link still carries `accuracy`

`AppRoutes.newMapFeature` is unchanged (`'accuracy': ?accuracyMeters?.toString()`);
round 9's `QA S04-10 AC4: a GPS point's accuracy still travels in the new
feature route's "accuracy" query parameter …` passes in the full run, and
the route reads `query['accuracy']`. QA's round-trip test above shows every
value the app writes is read back unchanged.

### The developer's readings (handoff "For QA")

1. **All three requests that show "Finding your position…" drop a late
   fix.** Agree. AC1 is given by "Finding your position…", which all three
   show, and none of them should act on a map the user can't see: Move's
   "Move … here?" is a root dialog that would open over another tab, and a
   drawing's point would be added out of sight. "Go to my location" shows
   no "Finding" and is unchanged (observation 2).
2. **Failed requests show no message when the map isn't showing.** Agree.
   "As if the user had canceled" means nothing is said, and observation
   185's complaint was a snack bar on the Map tab's messenger that the user
   never sees. QA's test covers a sheet over the map too.
3. **A fix that comes after the user came back opens the form (AC2).**
   Agree. The map is showing when the fix comes, which is AC2's "Given",
   and "Finding your position…" is on screen again when the user returns,
   so the form is expected.
4. **A fix that comes while a sheet or dialog is over the map is dropped.**
   No criterion or rule is broken: the story's notes define "showing" as
   "no route is pushed over it", and sheets and dialogs are routes. It is
   also safer than the old behavior (a form over the sheet, or a point
   added under "Discard this drawing?"). But the map is still in sight
   behind a sheet, and the user gets no sign the request ended. See
   observation 1, for the analyst.

### Review of the code against CLAUDE.md and the decisions (round 1)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `readAccuracyMeters` and `drawingRoughPositionWarning` are in `core/domain/map/feature_form.dart`, which imports domain files only. `layers_test.dart` and the domain checks pass. |
| No feature imports another | `app.dart` imports `readAccuracyMeters` from `core/`; `map_screen.dart` and `drawing_bar.dart` gain no import. |
| Rules advise, validations block (NFR-15) | The drawing's warning never blocks (AC4 tests: the point is added, Finish stays enabled). A hand-made `accuracy` is ignored, never refused: the form opens. |
| Offline, secrets, packages | Nothing new needs the network; no secret; no package. |
| D28 to D31 | Not used (the overview isn't built). |
| American spelling (O34) | "canceled" in the comments; the spelling guard passes in the full run. |
| Dead code | None found. `roughPositionWarning` is still used by the feature form. |

### Defects (round 1)

#### D04-9 A hand-made `accuracy` too large to turn into feet (`1e308`) makes the feature form throw

- Story: S04-30 AC3. Severity: **minor** (only a hand-made link reaches it;
  the app's own link carries a phone's accuracy).
- Failing tests: `QA S04-30 AC3 D04-9: a finite accuracy too large to turn
  into feet (1e308) can be shown without an error` in
  `app/test/core/domain/map/map_position_qa_test.dart` and `QA S04-30 AC3
  D04-9: accuracy="1e308" (finite, 0 or more) opens the form without an
  error` in `app/test/features/map/map_position_qa_test.dart`, both
  skipped with the ID.
- Steps: open `/map-features/new?propertyId=<id>&geometry=<a point>&accuracy=1e308`.
- Expected: the form opens without an error, as for any other hand-made
  value (the story's purpose: a hand-made link can't break the form, which
  the handoff notes `Infinity` did by throwing while formatting the feet).
- Actual: `readAccuracyMeters('1e308')` is 1e308 (finite, 0 or more), and
  the form's build throws `Unsupported operation: Infinity or NaN toInt`
  from `accuracyFeet` (`(meters * feetPerMeter).round()`: 1e308 m is
  infinite in feet). In a release build the form shows a gray error box.
  Any value over about 5.5e307 does it, and `1e300` shows "Accurate to
  about 9,223,372,036,854,775,807 ft" (the integer clamped).
- Suggested fix: make `readAccuracyMeters` also refuse a value whose feet
  aren't finite (the smallest fix that meets AC3 as written), or better, an
  upper bound that a phone never reports (for example over 100 km counts
  as none), which the analyst would add to AC3's text. When fixed, delete
  the two "today, …" tests and un-skip the D04-9 tests.

### Observations (round 1; not defects)

1. **A fix dropped under a sheet or dialog says nothing** (reading 4; for
   the analyst). After "Point at my location", a tap on a feature opens its
   sheet; the fix that comes then is dropped and "Finding your position…"
   simply goes away, with the map in sight behind the sheet. While drawing,
   "Cancel" stays enabled during the request, so "Discard this drawing?"
   can be open when the fix comes; after "Keep drawing" the point isn't
   there (QA's test). The same goes for "Switch property" opened and closed
   without a change, since the title isn't disabled while "Finding" shows.
   Nothing is lost that one more tap doesn't redo, and it matches the notes'
   definition. Options, if the analyst wants: keep it; or hold a fix that
   comes under a sheet or dialog until it closes; or disable feature taps,
   "Cancel" and the title while "Finding" shows.
2. **"Go to my location"'s messages still go to the Map tab's messenger
   unseen** (S03-9 AC3; low). It shows no "Finding", so AC1 doesn't cover
   it, but a "Turn on location …" or "Couldn't find your position …" that
   ends after a tab switch is shown where the user can't see it, as
   observation 185 described for the form's request. Moving the camera
   there is harmless. It could use `_showing` too.
3. **`_showing` reads `ModalRoute.of(context)` outside `build`.** This
   subscribes `_PropertyMap` to its route's changes, so the map rebuilds
   when a sheet opens or closes over it. Harmless (the map already
   rebuilds then for other reasons); `ModalRoute.isCurrentOf` would do the
   same. No action needed.
4. **Spaces around a hand-made accuracy are accepted** (` 8 ` is 8 m),
   since Dart's `double.tryParse` trims. The criterion asks only for finite
   numbers of 0 or more; QA pins it as today's behavior.
5. **The overview's case of AC1 waits for S04-14.** QA's stand-in shows a
   map that is replaced drops the fix; S04-14 or S04-15 should add a test
   with the overview itself, as the handoff says.

### Sprint 4 (v0.4.0) status after round 1

- S04-30: **Failed QA** (D04-9, minor). AC1, AC2 and AC4 pass; AC3 fails
  for one class of values (finite but too large to show in feet).
