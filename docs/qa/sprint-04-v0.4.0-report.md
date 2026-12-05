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

- **Fixed** (round 3, verified on `06e040b`; the fix is `c08d410`).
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

## Round 2: S04-20, S04-21, S04-28

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 20aaf97` ("Merge S04-20 and S04-21
into sprint-04", which follows `5c71f42`, "Merge S04-28 into sprint-04";
the developer's commits are `1bdebfb` and `b1f34a4`). The owner was away;
developers were fixing D04-9 and building S04-26 alongside, in other
worktrees.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-20 The last notification before reminders run out | 5 | 5 | 0 | 0 (the owner's phone check is optional) | Done |
| S04-21 What a restored phone forgets | 4 | 4 | 0 | 0 | Done |
| S04-28 Shape rules: the point limit, negative acreage and crossed parts | 3 | 3 | 0 | 0 | Done |

### Results of analyze and test (round 2)

Run from `app/` after `git reset --hard 20aaf97`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | only QA's four new test files (codegen is up to date) |
| `flutter analyze` | No issues found! (after QA removed an unused import from its own file) |
| `flutter test` (UTC) | All tests passed: 6150 passed, 15 skipped, 0 failed (29:10, on a machine shared with the developers' runs). Without QA's round 2 tests that is 6115 passed; the 15 skips are the earlier ones (round 1's two D04-9 tests among them) |

QA added 35 tests, all running (none skipped: no defect), in four new
files. No production code, fixture or existing test was changed.

- `app/test/core/domain/reminders/schedule_ends_round2_qa_test.dart`: 14
  unit tests (S04-20).
- `app/test/core/data/reminder_sync_schedule_ends_round2_qa_test.dart`: 2
  tests through `ReminderSync` on a database (S04-20).
- `app/test/core/data/device_identity_round2_qa_test.dart`: 4 tests
  (S04-21).
- `app/test/core/domain/map/shape_rules_round2_qa_test.dart`: 15 unit
  tests (S04-28), one of them a timing probe that prints its measurements.

### S04-20 The last notification before reminders run out

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-20 AC1: …` tests in `schedule_ends_test.dart` (under the cap on `horizonEnd(now, 90)` at the reminder time; 399 others give 400; 500 others are capped at the earliest 399 and it fires at the reminder time on the 399th's day; a reminder time before that one's; duplicates by id take no place; a time not after now moves to the next day, exactly now included; daylight saving and month ends; a limit below 2 refused) and `S04-20 AC1, AC3: a run schedules it on today + 90 days …` through `ReminderSync`. QA: `QA S04-20 AC1: exactly 400 others: the 400th is cut, 399 are kept, and it fires on the 399th's day`; `… under the cap, the others' requests are exactly what they were without it: same ids, keys, channels and payloads (D6)`; `… capped, with the 399th today and the reminder time passed, it fires tomorrow at the reminder time`; Dec 15 + 90 is Mar 15; 2027-12-01 + 90 is 2028-02-29; Dec 31 23:59 gives Mar 31; and through `ReminderSync`, `QA S04-20 AC1: six daily chores: the phone holds the earliest 399 of them and the last notification, at 8:00 on the 399th's day`. QA read `withScheduleEnds` and `notificationRequests`: both use `keptNotifications` on the same sorted list with the last notification's id reserved, so the day picked is the day of the 399th notification actually kept. | PASS |
| 2 | The developer's `S04-20 AC2: …` tests (each of the four conditions, any property, "Only the monthly plan notification", every kind off or nothing to remind of, Q180's window five months away planned on the 90th day, a pending one canceled, the rule pure) and the two `ReminderSync` tests (every kind turned off cancels it; a property with nothing plans nothing, an enabled chore is enough). QA: the report due date counts only when the report isn't marked not required (with the report switch, and with the monthly switch); a plan that ended in 2020 counts; the monthly switch with only an enabled chore plans the last notification and nothing else; a disabled chore alone never counts; no property plans nothing. QA read `remindersCouldCome`: it uses the settings' `…On` getters, so "Only the monthly plan notification" turns the others off as the rules do, and it reads no date. Drafts never reach it (`getVersions` and `getSavedPractices` leave them out). | PASS |
| 3 | The developer's `S04-20 AC3: …` tests (the kind, fixed key, no property, `/home`, the reminders channel, the title and text, the same id on every run, a later run moving it) and `S04-20 AC3: a later run moves it and never adds a second; a run on the same day changes nothing`. QA: `QA S04-20 AC3: a run on the next day cancels and schedules only the last notification, one day later; nothing else changes`; the kind names (the seven earlier ones unchanged, `scheduleEnds` added last), the channels' names and every earlier kind's channel; `scheduleEndsId` is `notificationId('scheduleEnds')` (310706070) and the hash of an earlier key is unchanged. QA read `notification_scheduler.dart`: not touched, so the Android channel ids (`reminders`, `monthly_plan`) are as before. `AppRoutes.home` is `/home`. | PASS |
| 4 | The developer's widget test `S04-20 AC4: opened from the last notification, the app shows Home, schedules the next 90 days and moves the last notification to the new horizon's end` (`schedule_ends_open_test.dart`): 90 days pass with the app closed, every notification fires, the last one's payload starts the app through `AppStartUp`, Home shows, the next month's notification is held, and the last one is on the new horizon's end, once. | PASS |
| 5 | The developer's `S04-20 AC5: diffNotifications cancels the pending one with no extra step`; QA read `diffNotifications`, which cancels every pending id not planned, with no special case for any kind. | PASS |

#### The readings checked (S04-20)

1. **The report due date counts only when the report is required
   (`reportDueOf`).** Agree. No report reminder and no report line in the
   monthly notification can come from a report marked not required, so
   nothing could come from that date. "Unknown" counts, as it does for the
   report reminders. QA's test pins both.
2. **"A plan with practices" is any saved version with at least one
   practice.** Meets the criterion as written. It is the broadest reading,
   so a plan that ended years ago still plans the last notification with
   nothing else (QA's test; observation 6).
3. **The monthly notification with only an enabled chore plans the last
   notification.** Meets the criterion as written ("an enabled chore"),
   though `monthlyPlanBody` has nothing to say then, so with chore
   reminders off no reminder ever comes (QA's test; observation 7).
4. **"The next day" is the day after today.** Agree. The instant can only
   be not after now when the chosen day is today (the capped case, or a
   horizon of 0), where the two readings agree. QA's capped test with the
   399th today gives tomorrow at the reminder time.
5. **It is canceled and rescheduled on each open on a new day.** Agree:
   AC3 says a later run moves it, and its day is today + 90. The cost is
   one cancel and one schedule per day the app opens (QA's next-day test:
   nothing else is touched).
6. **The two changed assertions are fair.** "Only the last notification is
   canceled on a later day" (`reminder_sync_test.dart`'s `S03-5: a fired
   notification drops out without a call`, and round 10a's zone tests)
   still says no other id is canceled, which is what those S03-5 tests
   are about; the last notification's move is AC3's. The round 8 cap test
   now measures "latest held" over the others and still checks that
   nothing planned and left out is earlier than it, which is S03-5 AC4's
   "the earliest". QA's `ReminderSync` test checks the stronger form:
   exactly the earliest 399 others, plus the last notification at 8:00 on
   the 399th's day.
7. **The cap keeps the last notification and caps the others at 399; ids,
   keys and channels of existing notifications are unchanged (D6).**
   Agree. `notificationId` is unchanged; every earlier key is built as
   before; `channelOf` gives every earlier kind its old channel; the
   enum's earlier names are unchanged, and kinds are persisted by name.
   Under the cap, the others' requests are identical with and without the
   last notification (QA's test).

### S04-21 What a restored phone forgets

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-21 AC1: …` tests in `device_identity_restored_test.dart` (the list's keys; `renew` removes each before it stores the id, in the setting and then the file, by the order of calls; `backup.dart` no longer loops). QA read the diff: `afterRestore` only renews and invalidates `deviceIdProvider`; the loop and its import are gone. The app's own restore tests pass unchanged in the full run (for example `entry_location_round14c_qa_test.dart`; `restore_scheduled_at_round10b_qa_test.dart`'s one change is the last notification's fixed id). | PASS |
| 2 | The developer's unit tests (the file missing, the file holding another id, a matching pair keeping everything) and the widget test `S04-21 AC2: after Android's backup brings another phone's database (no device id file), ensure clears its records; …` (`restored_phone_test.dart`: through `AppStartUp`, the location records are gone after the first start; by the second start Home has asked for notification permission; a new entry's form shows the location prompt once). QA: `QA S04-21 AC2: the reminders run before ensure clears reminders.scheduledAt: …`, a first-start order the app can't rule out. | PASS |
| 3 | The developer's `S04-21 AC3: …` tests (a crash when the id is stored, then the next start clears and renews; clearing twice writes no new rows; a fresh install's first start writes no row for any key). QA: `QA S04-21 AC3: a crash part way through the clearing: the next start clears the rest and renews` and `… a crash after the setting holds the new id and before the file does: the next start renews again, and the records a first run wrote meanwhile go too`. | PASS |
| 4 | The developer's `S04-21 AC4: lastPropertyId, the map filters, the reminder settings and changes.seq are kept` (and the actor id). QA read `renew`: it removes only `clearedByRestore`'s keys. | PASS |

#### The readings checked (S04-21)

1. **`renew` clears the whole `clearedByRestore` list, including
   `reminders.scheduledAt`.** Agree. AC1 says "every key in
   `SettingKeys.clearedByRestore`" and names three of the four; the app's
   own restore already cleared all four. On a phone a database reached by
   Android's backup, none of the old phone's alarms exist, so the stored
   instants describe nothing there. Clearing them only means the first
   run treats every reminder as new (D03-100's "isn't known").
2. **Home's permission prompt is checked "by the next start".** Agree, as
   the notes allow: `AppStartUp` starts the reminders and the start-up
   tasks after the first frame, and Home may ask before `ensure` has
   cleared the record. The widget test checks the second start.
3. **The order (clear, then the id in the setting, then in the file) is
   safe if the app dies in between.** Agree. A crash anywhere before the
   file is written leaves the two copies of the id differing (the
   database holds the other phone's id or a new one, the file this
   phone's or none), so the next start's `ensure` renews and clears again;
   QA's tests crash it after two of the four removals, and between the
   setting and the file. A crash after a restore and before `renew` is now
   covered too, since `ensure` clears at the next start (before S04-21,
   the records then stayed). The one case where the next start doesn't
   clear again is the app's own restore of a backup from this same phone
   with its id unchanged; the records left are then this phone's own,
   which is harmless (QA's test; observation 10).

### S04-28 Shape rules: the point limit, negative acreage and crossed parts

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-28 AC1: an area over the limit has no problem from areaProblem and is measured, but validateArea gives an error` (the test that pins both), the count over every ring, the shape checks kept, and the limit in `validateLine`, Finish and "Edit shape"; `shape_limit_test.dart` (the feature repository's add and update, and `setBoundary`, refuse 2,001 points with the same message and accept 2,000). QA: 2,001 points split between an outer ring and a hole (no shape problem, measured, refused by the count, also with a hole crossing its ring); a closed ring of 2,000 points plus the repeated first point is at the limit, not over; "Edit shape" on 2,050 points. QA read the callers: `_checkShape`, `setBoundary` and `ShapeEdit.area` check `areaPointCountProblem(…) ?? areaProblem(…)`, the old order. The dated note is under S03-6 AC5 in `sprint-03.md`. | PASS |
| 2 | The developer's `S04-28 AC2: …` tests (a hole outside its part, larger than it or the same as it, one bad part among good ones, no acres offer, `featureMeasure`, 100 m² still "<0.1 acres"). QA: two holes inside the part that overlap and together take 112% of it give "Can't be measured", never negative; a hole outside, larger, the same, or the same reversed gives null; a sliver left gives "<0.1 acres" (the strict reading); the map point skips a part with no area and uses the good one. QA read every place an acreage shows: the boundary sheets (`BoundaryTexts.cantBeMeasured` when `areaAcres` is null), the feature sheet (`featureMeasure`), the feature form's Size (`acresLabel(areaAcres(area))`) and the drawing bar all go through `areaAcres`; Property details shows only the typed Total and Wildlife acres (`property_details_screen.dart`). | PASS |
| 3 | The developer's `S04-28 AC3: …` tests (a 200 m bow-tie about 2 ha; chosen over a 0.5 ha part in either order; still "Can't be measured" with the crossing advice; an off-center bow-tie; a ring through one point twice; a {5/2} star; simple parts equal to `areaAcres`). The earlier tests in `geometry_test.dart`, `map_domain_round9a_qa_test.dart` and `photo_rules_round11a_qa_test.dart` pass. QA's lobe edge cases, below. | PASS |

#### The readings checked (S04-28)

1. **The repositories still refuse areas over the point limit.** Agree.
   AC1 asks for the limit "where shapes are made"; the repositories'
   writes are where those shapes are stored, and keeping the check there
   means nothing refused before is written now (`shape_limit_test.dart`).
   Sync and MAP-7's import will have to choose for themselves, as the
   handoff says.
2. **AC2 is strict "zero or less", with no explanation line.** Agree: the
   criterion says "zero or less" and adds no message. A part with any net
   area left is measured and may show "<0.1 acres" (QA's sliver test).
   The feature sheet then shows "Can't be measured" with no reason under
   it, and the boundary sheet shows no advice (observation 13).
3. **Property details has no boundary acreage.** Confirmed by reading
   `property_details_screen.dart`: only `totalAcres` and `wildlifeAcres`.
4. **Lobe edge cases.** QA's tests pass for: a ring stored closed (its
   first point repeated), simple or crossed, measures as the open ring;
   repeated points in a row; every start point and both directions of a
   bow-tie; a vertex touching another edge without crossing (cut there,
   the two loops add up to the outline); three edges through one point
   and a spike doubling back (finite, never negative); points all in a
   line, crossed or not, measure 0. A {5/2} star measures 1,571,739 m²:
   its outline (1,200,701 m²) plus its center pentagon (371,037 m²) once
   more, because the walk goes round the center twice. That still only
   ranks parts, and it is never shown. A ring of fewer than 3 points can't
   be built (`AreaPart` refuses it).
5. **Speed of the O(n²) lobe split on 2,000 points.** Measured by
   `QA S04-28 AC3 (speed): …` on the test host (JIT, median of 5): a
   simple 2,000-point ring takes about 7 ms in `partSquareMeters`, 6 ms in
   `areaAcres` and 5 to 10 ms in `areaProblem`; a 2,000-point ring with
   about 200 crossings, 7 ms. The pair loop is quadratic but cheap (boxes
   first); the cost grows with the number of crossings. A star {600/299}
   (about 180,000 crossings) takes 1.9 s; QA measured {2000/999} (about 2
   million crossings, the worst a 2,000-point ring can be) once, at 26 s.
   Where they are called:
   - `areaAcres` doesn't split lobes (its net area is one shoelace sum per
     ring), and stops at `areaProblem` for a crossed ring (0.2 to 1 ms for
     the stars). It runs in the boundary sheets, the feature sheet, the
     feature form's Size and the drawing bar (on each change of the
     drawing, not on each frame; a drag's live readout uses
     `unvalidatedAcres`). Acceptable.
   - `partSquareMeters` runs only in `featureLocation`'s `_largest`, for
     the photo viewer's location line of a photo with no position on an
     area feature, when that page builds (not on each frame). It is
     computed even for a one-part area. Acceptable for the shapes a phone
     can hold today: the drawing tools refuse crossed edges, and imports
     and sync aren't built. A pathological crossed ring brought later
     would freeze that page (observation 12).

### Review of the code against CLAUDE.md and the decisions (round 2)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `schedule_ends.dart` imports reminder domain files only and reads no clock (now is passed in); the geometry changes are pure. `layers_test.dart` and the domain checks pass. |
| No feature imports another | No feature file changed. |
| Rules advise, validations block (NFR-15) | The point limit stays a blocking data validation where shapes are made and written; `areaProblem` stays advice. "Can't be measured" blocks nothing. |
| Stored names never change (D6) | `scheduleEnds` is new and fixed; every earlier key, id, kind name and channel is unchanged (QA's tests). No stored format, backup content or schema changed. |
| Offline, secrets, packages | Nothing needs the network; no background work (O22); no secret; no package. |
| American spelling (O34) | "canceled" throughout; the spelling guard passes in the full run. |
| Dead code | None found. `unvalidatedAcres` is still used (a drag's readout); `keptNotifications` is shared by both callers. |

### Defects (round 2)

None.

### Observations (round 2; not defects)

Numbered on from round 1.

6. **The last notification for a plan that ended years ago** (S04-20
   reading 2; for the owner). With only a plan whose years are over (say
   2018 to 2020) and the window reminders on, the last notification comes
   every 90 days the app isn't opened, though no window reminder can
   come. AC2 says "a plan with practices", so this meets it. If the owner
   prefers, the rule could ask for a version in effect today or later
   (one line in `remindersCouldCome`).
7. **The monthly switch with only an enabled chore** (S04-20 reading 3;
   for the owner). With chore reminders off, the monthly notification on,
   and nothing but an enabled chore, no reminder ever comes
   (`monthlyPlanBody` needs a plan or a due date), but the last
   notification does, every 90 days. AC2 lists this case, so it meets the
   criterion. Either AC2 drops "an enabled chore" from the monthly line,
   or the monthly notification later lists the month's chores.
8. **The capped day can leave reminders cut on that same day** (S04-20;
   low). With more than 399 others, the last notification is on the
   399th's day at the reminder time; others later that day that the cap
   cut wait until the app opens. Only phones with hundreds of reminders
   reach it, and the handoff says so.
9. **The "Reminders" channel's description** in Android's settings still
   reads "Practice windows, the annual report and repeating chores"
   (`notification_scheduler.dart`), and the last notification is on that
   channel (AC3). Cosmetic; a later story may add "and when reminders
   stop" (a channel's description can change; its id can't).
10. **A same-phone restore that crashes in `renew`** (S04-21 reading 3).
    The next start keeps the id and the records not yet cleared, because
    the two copies still match; those records are this phone's own, so
    nothing is wrong. Recorded by QA's test.
11. **The first start's reminder run beside `ensure`** (S04-21). The
    reminders start after the first frame, beside the start-up tasks. If
    the first run writes `reminders.scheduledAt` before `ensure` clears
    it, the next start schedules each reminder once more under its own
    id, cancels nothing, and is then quiet (QA's test). Harmless.
12. **Bound the lobe split before crossed shapes can arrive** (S04-28
    reading 5; for the architect and the analyst, with MAP-7 or sync).
    The worst 2,000-point ring takes about 26 s on the test host, on the
    UI thread, when the photo viewer shows a photo with no position on
    that feature. Cheap guards: skip `_largest`'s measuring for a one-part
    area, and stop splitting past some number of crossings (falling back
    to the absolute shoelace sum, as before S04-28). No phone can hold
    such a shape today.
13. **No reason under "Can't be measured" for a part with no area left**
    (S04-28 reading 2). The feature sheet shows "Can't be measured" with
    no advice line, unlike a crossed shape. "A hole must be inside its
    part", with its own message, waits for MAP-7's sprint, as the story's
    notes say. No user meets such a shape today.

### The owner's phone steps (round 2)

All optional; every criterion is verified by tests.

- **S04-20:** the developer's four steps in the story's handoff ("What the
  owner checks on the phone"): set the phone's date to today + 90 days at
  7:58 AM, see "Your reminders stop after today" under the "Reminders"
  channel (and nothing with that channel off), tap it to open Home, then
  turn automatic date back on and open the app.
- **S04-21:** only if a second phone, or a reset one, can be set up from
  the Google backup of a phone that has used the app:
  1. On the first phone, open Home with an active plan (answer the
     notification prompt) and log an entry (answer the location prompt).
     Run Android's backup (Settings, Google, Backup, "Back up now").
  2. Set up the second phone from that backup, so the app comes back with
     its data.
  3. Open the app twice. By the second start, Home asks for notification
     permission (Android shows its dialog only if the permission isn't
     already granted on that phone), and the first new entry's form asks
     for location once.
  4. The data is all there, and reminders arrive on the second phone.
- **S04-28:** none. Such shapes can't be made on a phone; the tests cover
  them.

### Sprint 4 (v0.4.0) status after round 2

- S04-20: **Done.** AC1 to AC5 pass; the phone check is optional.
- S04-21: **Done.** AC1 to AC4 pass.
- S04-28: **Done.** AC1 to AC3 pass.
- S04-30: Failed QA (D04-9, minor), unchanged from round 1; its fix is in
  progress.

## Round 3: S04-30 retest (D04-9)

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 06e040b` ("Merge QA round 2
(S04-20, S04-21, S04-28) into sprint-04", which follows `0d8c02f`, "Merge
the D04-9 fix (S04-30) into sprint-04"; the developer's commit is
`c08d410`, "D04-9: Count an accuracy over 100 km as no accuracy"). The
owner was away; developers were building S04-26 and S04-32 alongside, in
other worktrees.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-30 The map's position: leaving the tab, a hand-made link and the drawing warning | 4 | 4 | 0 | 0 | Done (D04-9 fixed) |

### Results of analyze and test (round 3)

Run from `app/` after `git reset --hard 06e040b`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6192 passed, 13 skipped, 0 failed (27:21, on a machine shared with the developers' runs). Without QA's round 3 tests that is 6159 passed. The skips are 2 fewer than round 2's 15: round 1's two D04-9 tests now run. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 33 tests, all running (none skipped: no new defect), in two new
files. No production code, fixture or existing test was changed.

- `app/test/core/domain/map/map_position_round3_qa_test.dart`: 24 unit
  tests (AC3 at and over the limit, the app's own link over the limit,
  and two that pin observation 14).
- `app/test/features/map/map_position_round3_qa_test.dart`: 9 widget
  tests through the route.

S04-30's files, run on their own, all pass with no skips:
`test/core/domain/map/map_position_test.dart` 19,
`test/core/domain/map/map_position_qa_test.dart` 21,
`test/features/map/map_position_test.dart` 22,
`test/features/map/map_position_qa_test.dart` 16, and QA's round 3 files
24 and 9 (163 in all with `draw_shapes_test.dart`). Round 1's two D04-9
tests run and pass (`flutter test --plain-name D04-9` on QA's two round 1
files: 2 passed). Round 1's files had 21 and 16 running tests plus one
skip each; each lost its "today, …" test and gained the unskipped one.

### What the fix changed

`git show c08d410`: `feature_form.dart` adds `maxReadAccuracyMeters`
(100000.0), with a comment on why, beside `readAccuracyMeters`, which now
also returns null for a value over it; `app.dart` changes only the route's
comment (the call is unchanged). In the tests: the developer's unit and
route tests for the limit; QA's two D04-9 tests unskipped and the two
"today, …" tests deleted, as round 1 asked; and QA's round-trip test
changed (below). No other test, no fixture, no schema and no package
changed.

### S04-30 The map's position: leaving the tab, a hand-made link and the drawing warning

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unchanged by the fix (`c08d410` touches neither `map_screen.dart` nor the AC1 tests). The developer's eight `S04-30 AC1: …` tests and QA's four `QA S04-30 AC1: …` tests from round 1 pass again. | PASS |
| 2 | Unchanged by the fix. The developer's two `S04-30 AC2: …` tests and QA's two `QA S04-30 AC2: …` tests pass again; so do the S03-9, S03-10, S03-11 and S04-5 suites in the full run. | PASS |
| 3 | **D04-9 fixed.** The clarified criterion: over 100,000 m counts as no accuracy, 100,000 itself is kept, and the limit is a named constant beside `readAccuracyMeters`. QA read the check: `value > maxReadAccuracyMeters` after the finite and 0-or-more checks, so 100,000 is kept and anything above it is null. Round 1's `QA S04-30 AC3 D04-9: a finite accuracy too large to turn into feet (1e308) can be shown without an error` and `QA S04-30 AC3 D04-9: accuracy="1e308" (finite, 0 or more) opens the form without an error` now run and pass. The developer's `S04-30 AC3 D04-9: 100,000 m is kept and 100,000.001 m is not`, its `"1e6"`, `"1e21"`, `"1e300"`, `"1e308"` unit tests, the route loop with `100000.001`, `1e300` and `1e308`, and `S04-30 AC3 D04-9: accuracy=100000, the largest kept, shows its feet and the warning without an error` pass. QA, round 3, unit: `QA S04-30 AC3 D04-9: the limit is a named constant of 100,000 m beside readAccuracyMeters, and its own text is kept`; `"1e308"`, `"1e300"`, `"1e21"`, `"1e+21"`, `"100000.001"`, `"100000.00000000002"` (the next double above 100,000), `"100001"`, `"1e5000"`, `"1.7976931348623157e308"` (the largest finite double) and `"5.5e307"` count as no accuracy; `"100000"`, `"100000.0"`, `"1e5"`, `"1.0E5"`, `"+100000"`, `" 100000 "`, `"100000.000000000001"` (parses to exactly 100,000) and `"99999.999"` are kept; at the limit the feet are "328,084" in the line and both warnings; whatever is kept shows with no error and at most 6 digits; the app's own link with 100,000.001, 1e6, 1e21, 1e300, 1e308 or the largest double still carries `accuracy` and reads back as none. QA, round 3, widget, through the route: `accuracy=` `1e308`, `1e300`, `1e21`, `100000.001` and `1.7976931348623157e308` open the form with no exception, the point's coordinates, no accuracy line, no warning, and no "NaN" or "Infinity"; with `1e308` the form saves the point (one stored feature, the form closes); `100000`, `1e5` and `100000.0` show "Accurate to about 328,084 ft" and the warning in the same feet. Round 1's other values (`NaN`, `Infinity`, `-Infinity`, `1e400`, `-1`, `-0`, text, spaces and more) pass again. | PASS |
| 4 | Unchanged by the fix (`drawing_bar.dart` and `drawingRoughPositionWarning` untouched). The developer's two `S04-30 AC4: …` tests, QA's two `QA S04-30 AC4: …` drawings and its AC4 unit tests pass again, and so does `draw_shapes_test.dart`. | PASS |

### The changed round-trip test (QA's, from round 1)

`QA S04-30 AC3: the app's own link (AppRoutes.newMapFeature) is read back
unchanged for every accuracy a fix can give, and none stays none`: the
developer moved `1e21` out of the loop into a check after it, and added
`100000` to the loop. **QA accepts the change: it follows the clarified
criterion and doesn't weaken the test.**

- The loop asks that every value be read back unchanged. Under the
  clarified AC3, 1e21 m (over 100 km) must read back as none, so keeping
  it in the loop would make the test contradict the criterion.
- What 1e21 was there for is kept. It was the one value whose text has a
  positive exponent (`1e+21`), with a `+` that a query could turn into a
  space. The new check still asserts that the link carries exactly
  `1e21.toString()`, and adds that it reads back as none. Dart writes a
  double with a positive exponent only from 1e21 up, so no value that is
  kept can have one, and nothing the loop could check is lost. `1e-7`
  still covers a negative exponent.
- `100000` in the loop pins the limit itself through the app's own link:
  the inclusive edge the clarification asks for.

One weak spot, not a defect: round 1's unskipped `QA S04-30 AC3 D04-9: a
finite accuracy too large to turn into feet (1e308) can be shown without
an error` shows `meters ?? 0`, so with the fix it only checks that 0
shows. QA's round 3 tests check that `1e308` is null and that every value
the function keeps shows without an error, so nothing rests on it.

### Other places that show an accuracy in feet

`accuracyFeet` is used by the feature form's line and warning, the
drawing's line and warning, Move's warning (`feature_details.dart`), the
property screen's map point row, an entry's "Logged on site" line
(`logged_site.dart`) and a photo's location line (`photo_location.dart`).
Only the route reads an accuracy from text, and it goes through
`readAccuracyMeters`. Every other accuracy comes from the phone through
`location_service.dart`, which turns away a non-finite or negative one but
sets no upper limit, and two are stored (`log_entries.logged_accuracy_m`,
`photos.location_accuracy_m`; their checks are only "0 or more").

**Not a defect against S04-30.** AC3 is about the route's `accuracy`, and
the route is fixed. AC4 is given by "a fix less accurate than 100 ft" from
"Add my position", and no phone fix can make it throw: geolocator_android
5.2.1 (pinned) reports `(double) location.getAccuracy()`, a Java `float`,
so a fix is never over about 3.4e38 m, far below the 5.5e307 m where the
feet become infinite. QA's `QA S04-30 obs 14: today the feet of Android's
largest possible accuracy (a float, about 3.4e38 m) show without an error`
checks the line, the drawing's warning and Move's warning at that value.
The rest is observation 14.

### Review of the code against CLAUDE.md and the decisions (round 3)

| Rule | Finding |
| --- | --- |
| The domain stays pure | The constant and the check are in `core/domain/map/feature_form.dart`, which imports domain files only. `layers_test.dart` and the domain checks pass in the full run. |
| Rules advise, validations block (NFR-15) | A hand-made value over the limit is ignored, never refused: the form opens and saves (QA's test). |
| Offline, secrets, packages | Nothing new needs the network; no secret; no package; no schema change. |
| American spelling (O34) | The new comments and tests pass the spelling guard in the full run. |
| Dead code | None. `maxReadAccuracyMeters` is used by `readAccuracyMeters` and the tests; the two "today, …" tests are gone. |

### Defects (round 3)

None. D04-9 is fixed.

### Observations (round 3; not defects)

Numbered on from round 2.

14. **An accuracy that doesn't come through the route has no upper limit**
    (for the owner; low). Only the route uses `maxReadAccuracyMeters`. An
    accuracy over about 5.5e307 m that reached the drawing, Move, the
    "Logged on site" line or a photo's location line would still throw
    while its feet are formatted (QA's `QA S04-30 obs 14: today an
    accuracy over about 5.5e307 m that doesn't come through the route
    still throws when shown in feet (the drawing, Move and a restored
    entry)` pins it), and one over about 2.8e18 m shows the clamped
    19-digit number. No Android phone can report such a fix (a float is at
    most about 3.4e38 m, which shows the 19-digit number but doesn't
    throw). The one other way in is a backup whose database was edited by
    hand to hold such a value in an entry's or a photo's accuracy: a
    restore checks the zip's listing, manifest, sizes, SHA-256 hashes and
    the database's integrity and version (F7), not the values in its rows,
    and the columns' checks allow any number of 0 or more. If the owner
    wants it closed everywhere, the change is small and in one place:
    `accuracyFeet`'s callers (or `accuracyFeet` itself) treat an accuracy
    over `maxReadAccuracyMeters` as none, or the location service and the
    restore refuse one. A story for the analyst, not a fix within S04-30.

### Sprint 4 (v0.4.0) status after round 3

- S04-30: **Done.** AC1 to AC4 pass; D04-9 is fixed.
- S04-20, S04-21, S04-28: Done (round 2), unchanged.

## Round 4: S04-26

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 13d53e2` ("Merge QA round 3
(S04-30) into sprint-04", which follows `d167bfb`, "Clarify S04-26 AC4:
the reopened sheet offers only what is left", and `9ddb642`, "Merge S04-26
into sprint-04"; the developer's commit is `d9c44cf`). The owner was away;
developers were building S04-32 (the map's messages) and S04-23/S04-24
(the imagery tile store) alongside, in other worktrees. QA touched none of
their files.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-26 Photos: small rule gaps, and photos being prepared for a closed sheet | 5 | 5 | 0 | 0 (the owner's phone check is optional) | Done |

### Results of analyze and test (round 4)

Run from `app/` after `git reset --hard 13d53e2`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's four new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6271 passed, 12 skipped, 0 failed (19:41, on a machine shared with the developers' runs). Without QA's round 4 tests that is 6225 passed. The skips are 1 fewer than round 3's 13: QA's round 13b test for observation 271 now runs. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 46 tests, all running (none skipped: no defect), in four new
files. No production code, fixture or existing test was changed.

- `app/test/core/domain/photos/photo_rule_gaps_round4_qa_test.dart`: 23
  unit tests (AC1, AC2, AC3).
- `app/test/core/widgets/photo_repeats_round4_qa_test.dart`: 4 widget
  tests with the real `PhotoIntake` on real files (AC3).
- `app/test/core/data/feature_photos_preparing_round4_qa_test.dart`: 9
  tests on `FeatureService` and a database (AC4, AC5, the count in memory
  only).
- `app/test/features/map/feature_photos_preparing_round4_qa_test.dart`:
  10 widget tests through the Map tab and the feature sheet (AC4, AC5).

### What the story changed

`git diff 06e040b 13d53e2 -- app/lib`: five files; no schema, stored
format, package, text or route change.

- `photo_metadata.dart`: `_parseOffset` builds the signed offset and
  checks it against −12:00 and +14:00 (minutes over 59 are still
  malformed).
- `photo_type.dart`: `_ascii` gives null for a byte over `0x7F`;
  `_isoBrandType` reads a size of 1 (a 64-bit size, brands from byte 16)
  and a size of 0 (to the end of the data).
- `photo_screening.dart`: one pass in pick order; a candidate that passes
  the type, size and repeat checks is accepted while there is room and is
  over the limit otherwise, and only accepted hashes join the repeat set.
- `feature_service.dart`: `startPreparing`, `photosPreparing`,
  `featuresPreparingPhotos`, `photosPreparingChanged`, and
  `PhotoPreparation`, whose `end()` counts once; `addPhotos(…,
  preparation:)` ends it in a `finally`.
- `feature_sheet.dart`: the sheet's own `_preparing` field is gone. It
  reads the service's count, redraws on its feature's changes, passes the
  count as `reserved`, starts a preparation in `onPicked`, and ends it in
  `onPrepared`'s `finally` and in a `finally` around the whole pick.

The tests changed: the developer's four new files and QA's round 13b test
(below). S03-14's and S03-15's tests are unchanged
(`git diff --stat 06e040b 9ddb642 -- app/test`).

### S04-26 Photos: small rule gaps, and photos being prepared for a closed sheet

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-26 AC1: …` tests in `photo_rule_gaps_test.dart` ("+14:00" and "−12:00" read; "+14:01", "+14:59", "−12:01", "−14:59" ignored; "+13:45", "−11:59", "−00:00" read). QA read `_parseOffset`: the sign is applied before the range check, against `Duration(hours: -12)` and `Duration(hours: 14)`, both inclusive. QA: `QA S04-26 AC1: every minute from -14:59 to +14:59 is read exactly when it is from -12:00 to +14:00, as an instant that subtracts it` (all 1,799 values, on Dec 31 at 23:30); `"-12:01" to "-14:00", read before, are ignored`; `"-00:00" and "+00:00" read as UTC instants, with the wall-clock value`; "−12:00" moves the instant across the year end; the same range for the digitized date's offset; minutes over 59 and hours of 99 are ignored, never thrown. S03-14's tests (`photo_metadata_test.dart`, `photo_rules_round11a_qa_test.dart`) pass unchanged. | PASS |
| 2 | The developer's `S04-26 AC2: …` tests (the masked `E6 F4 F9 F0` name; high-byte major and compatible brands; size 1 with brands, a 4 GB size, the size bounding the brands, fewer than 20 bytes; size 0). QA: a 32-bit size of 2 to 15 reads the major brand and only it; size 1 never reads as a 1-byte box (HEIC, HEIF and AVIF by compatible brand, with HEIC winning over AVIF as for a 32-bit size); a 64-bit size whose high word isn't 0 (`1:0`, `1:FFFFFFFF`, `FFFFFFFF:FFFFFFFF`, `7FFFFFFF:0`) and `0:FFFFFFFF` run to the end of the bytes read; a 64-bit size of 0, 1, 8, 15, 16, 20 or 23 reads the major brand and no compatible one; size 1 cut to 12 to 19 bytes gives null, 20 bytes the major brand, 28 bytes a compatible one; size 0 reads to byte 32 and no further, and cut data as far as it goes; a high-byte brand matches nothing while a readable HEIC or HEIF brand in the same box counts; a high byte in the minor version changes nothing; `ftyp` with any one byte over `0x7F` is no box; JPEG and PNG unchanged. None throws. | PASS |
| 3 | The developer's four `S04-26 AC3: …` unit tests and two widget tests with the real intake (`photo_repeats_over_limit_test.dart`: A, B and a copy of B on an entry with 19 gives "An entry can have up to 20 photos, so 2 weren't added." and no "already on"). QA, unit: copies of A with room for one; copies across the limit (room for two, A, B, C, a copy of C, a copy of A: the copy of C is over the limit, the copy of A a repeat); a copy of a live photo is a repeat even with no room, and a copy of a deleted one is accepted once; the skipped list's order (the checks' skips in pick order, then those over the limit in pick order, with a non-photo, one of 50 MB + 1 byte, and one of exactly 50 MB that is only over the limit); room for all; `reserved` over the limit, negative, and a limit of 0; an empty pick. QA, widget, real files behind "Add photos": copies of A ("2 photos are already on this entry, so they weren't added again.", every picked file deleted); copies across the limit on a map feature (A and B added; "A copy.jpg is already on this map feature, so it wasn't added again. A map feature can have up to 20 photos, so 2 weren't added."); a copy of a live photo takes no room (room for one: the copy is "already on", New is added, New 2 is over the limit); B, a copy of B and a copy of a live photo. | PASS |
| 4 | QA's round 13b test for observation 271, as rewritten (below), passes. The developer's widget tests in `feature_photos_preparing_test.dart` (16 saved and 2 being prepared: the reopened sheet shows 2 placeholders and opens the gallery with a limit of 2; 18 saved: the reopened sheet is full; another writer fills the feature while the closed sheet's photos are prepared: "A map feature can have up to 20 photos, so 2 weren't added.", 2 files discarded, the feature at 20) and unit tests (counted per feature, changes announced). QA: three sheets each closed while preparing (12 saved; picks of 2, 3 and 3 offered 8, 6 and 3, with `reserved` 0, 2 and 5; the fourth sheet shows 8 placeholders and says the feature is full, and both rows are disabled: tapping "Take photo" opens no camera; then all 20 are saved, nothing refused); Feeder 4's photos being prepared never show on, or take room from, Blind 1's sheet; another writer fills the feature while the *reopened* sheet shows the closed sheet's 2: they are refused with the message, their placeholders go, and "2 photos added" doesn't show; features of two properties are counted apart, by feature id. | PASS |
| 5 | The developer's `S04-26 AC5: …` unit tests (ending once, saved, refused, failed with the feature gone, an empty pick, a negative count, many picks in any order) and widget tests (a save with the sheet open frees the places; nothing prepared removes the placeholders). QA, unit: `end()` called three times counts once and announces one change, and a second pick on the feature keeps its count; a pick of 0 announces nothing; a save failing with an `Exception`, a `StateError` or an `UnsupportedError` (one the sheet rethrows) still ends the preparation, and the error reaches the caller; a feature deleted while its photos are prepared keeps its count until the save ends it. QA, widget: a canceled gallery, a refused gallery, a failed gallery and the "Add photos" sheet closed without a choice count nothing, and the next pick has all the room; **the intake itself throwing** (caught in a zone around the tap, since it escapes unhandled as before): the count goes to 0, the placeholders go, nothing is stored, and for a sheet closed meanwhile the reopened sheet gets its room back; a feature deleted while its photos are prepared ends at 0. | PASS |

#### QA's rewritten round 13b test (observation 271)

`QA S03-17 AC2 (D03-172), S04-26 AC4: with 18 photos, 2 being prepared and
the sheet closed and opened again: the reopened sheet shows the 2 and
offers no more, never more than 20, nothing refused or thrown`
(`app/test/features/log/entry_form_round13b_qa_test.dart`). **QA accepts
the rewrite: it checks the clarified criterion and isn't weaker than it
needs to be.**

- The clarification says the first sentence governs: the reopened sheet
  shows the photos still being prepared and offers nothing more when they
  fill the feature, and nothing is refused. The test checks each part:
  the reopened sheet's placeholders `preparing-0` and `preparing-1` and no
  third; "A map feature can have up to 20 photos." on "Add photos"; the
  gallery opened once, for the first sheet (`galleryLimits` is `[2]`), and
  the intake called once; then the feature at exactly 20, no file
  discarded, "2 photos added", no "weren't added", and no exception.
- What the old version tested and can no longer happen (the reopened
  sheet's 2 more refused) is replaced by the stronger check that they
  can't be picked at all. The old version's other checks (never more than
  20, nothing thrown) are kept.
- It doesn't check the rows' `enabled` flags directly; `galleryLimits`
  staying `[2]` after the tap on "Choose from gallery" shows the row did
  nothing. QA's round 4 test checks both rows' flags, and that "Take
  photo" opens no camera.
- **The message still shows where a refusal can happen.** "A map feature
  can have up to 20 photos, so 2 weren't added." is checked by the
  developer's test (another writer fills the feature after the sheet is
  closed, with no sheet open) and by QA's round 4 test with the reopened
  sheet open: the refused photos are the closed sheet's, their
  placeholders go from the reopened sheet, and the message shows over it.

#### The readings checked (S04-26)

1. **AC4's first sentence governs (the main session's clarification).**
   Agree, as above. The refusal path keeps its message, which is what
   observation 271 asked for.
2. **AC1's range overrides S03-14's assumption 4.** Agree: AC1 and
   observation 191 both name −12:00 to +14:00, so "−12:01" to "−14:00"
   are now ignored, and "−00:00" reads as UTC (as "+00:00" does). The
   dated note is under S03-14's assumptions in `sprint-03.md`. **No other
   reader of the offset uses ±14:00**: QA searched `lib/` for
   `OffsetTime`, `offsetTime`, `14:00`, `hours: 14` and `> 14`. Only
   `_parseOffset` reads one; `exif_reader.dart` passes the tag's text
   through (`exifValuesOf`) and checks nothing; the reminders' offsets
   (`wall_clock_instant.dart`, `notification_scheduler.dart`) are the
   phone's own, not EXIF's. S03-14's `S03-14 AC8: huge numbers never
   throw` uses "−14:00", now ignored, so that test now takes the
   wall-clock path; it still passes (observation 17).
3. **AC2: a high-byte brand matches no brand, rather than making the box
   unknown.** Agree; it meets "a byte over `0x7F` in its brand gives null
   (the type isn't known), never a brand read through a mask". The
   criterion's point (observation 192) is that a masked byte must never
   *become* a brand: `E6 F4 F9 F0` is not `ftyp`, and a high-bit `heic`
   is not HEIC. With the developer's reading that holds for every brand,
   and a box whose brands all have such bytes gives null, which is the
   criterion's case. A box with one garbled brand and a readable HEIC or
   HEIF brand is still read by the readable one, as D16 ("read
   tolerantly") asks; refusing it would turn away a photo the phone can
   open, and no real writer puts a non-ASCII brand there. A 32-bit size
   of 2 to 15, and a 64-bit size under 16, keep the major brand (the old
   tolerant reading); "neither is read as a box under 16 bytes" is about
   sizes 0 and 1, and holds.
4. **AC3: only accepted photos count as repeats; the skipped list keeps
   its order.** Agree. QA's mixes all give the message AC3 asks for, and
   a copy of a live photo is still "already on" and takes no room.
5. **AC5's "discarded" and "failed".** Agree with the developer's
   readings. QA added the cases they leave open: an intake that throws (a
   widget test is possible by catching the error in a zone around the
   tap; the count does go to 0), a pick that ends before the intake
   (canceled, refused, failed, the sheet closed), and `end()` called many
   times.
6. **The count is kept by feature id, in memory only.** Agree. Feature
   ids are UUIDs, so counting by feature id alone is counting across
   properties (QA's two-property test). The count isn't cleared when a
   feature is deleted, and needn't be: the pick's save then ends it
   (QA's tests; what happens to those photos is observation 15). Nothing
   writes the count: `FeatureService` keeps it in a map and a broadcast
   stream, and QA's test finds every table's row count unchanged while
   preparations start and end, so no backup (a copy of the database file)
   can carry it, and no stored name is added or changed (D6). A new
   `FeatureService` (a restart, or the database reopened by a restore,
   which rebuilds `featureServiceProvider`) starts with nothing counted.

### Review of the code against CLAUDE.md and the decisions (round 4)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `photo_metadata.dart`, `photo_type.dart` and `photo_screening.dart` import domain files only and read no clock. `layers_test.dart` passes in the full run. |
| No feature imports another | `feature_sheet.dart` adds `core/data/feature_service.dart`, a core file. |
| Rules advise, validations block (NFR-15) | Unchanged: the 20-photo limit and the repeats stay data validations on a pick; a refusal is said, never thrown. |
| Stored names never change (D6) | No schema, column, setting key, backup content or stored value changed; the count is in memory only (QA's test). |
| Offline, secrets, packages | Nothing needs the network; no secret; no package (`dart:async` only). |
| American spelling (O34) | The new comments and tests ("canceled") pass the spelling guard in the full run. |
| Dead code | None. The sheet's old `_preparing` field and `picked` counter are gone. `featuresPreparingPhotos` is used only by tests: a small accessor, harmless. |
| Life cycle | The sheet subscribes in `initState`, cancels in `dispose`, and compares each change's id with `widget.featureId`. The service's `StreamController` is never closed (observation 18). |

### Defects (round 4)

None.

### Observations (round 4; not defects)

Numbered on from round 3.

15. **Photos saved to a feature deleted while they were being prepared**
    (S03-17, before S04-26; for the analyst; low). Pick 2 photos on a
    feature's sheet, then tap Delete on the same sheet (or close it and
    delete the feature) before they finish: the feature and its photos
    are deleted, then the 2 are stored as live rows on the deleted
    feature, and "2 photos added" shows. `PhotoRepository.addAll` finds
    the feature's row and doesn't check `deleted_at`. The count of photos
    being prepared does go to 0, so S04-26 is met. The rows show nowhere
    (the feature is gone), but they and their files stay, and a backup
    carries them. QA's tests `QA S04-26 AC5: a feature deleted while its
    photos are being prepared: …` (one unit, one widget) record today's
    behavior. A fix is small: `addAll` refuses a deleted target, and the
    sheet reports it as a failure (with its own message: today the sheet
    reads every `ArgumentError`, "No such target" included, as the
    limit). The delete dialog's "deletes its N photos" also counts only
    the saved photos, not those being prepared.
16. **A copy of a photo that was accepted but couldn't be prepared**
    (S03-14 AC9; trivial). Screening runs before preparing, so when A is
    accepted and then fails (for example, its display copy can't be made),
    a copy of A in the same pick has already been called "already on this
    entry", and neither is added. The message also has "A.jpg couldn't be
    added.", so the user can tell. It needs two files with the same
    content and a failure on the first; not worth a change now.
17. **S03-14 AC8's "huge numbers" test now takes the wall-clock path**
    (trivial). Its offset "−14:00" is out of range since AC1, so the test
    no longer turns year 9999 into an instant. It still passes, and it is
    S03-14's (left unchanged, as the story asks). Year 9999 with "−12:00"
    gives year 10000, which `DateTime` holds, so nothing would throw; a
    test could pin it if the analyst wants.
18. **`FeatureService`'s change stream is never closed** (trivial). The
    provider is rebuilt only when a restore reopens the database; the old
    service's controller is then left for the garbage collector, and a
    sheet still listening holds the old service until it closes. No leak
    a user can notice.

### The owner's phone steps (round 4)

All optional; every criterion is verified by tests.

- **AC4** (the developer's steps): open a map feature with 18 photos, tap
  "Add photos" and pick 2 large photos, then close the sheet at once and
  open it again. It shows 2 placeholders, and "Add photos" says "A map
  feature can have up to 20 photos." with both rows grayed out. When they
  finish, the feature has 20 and "2 photos added" shows.
- **AC1 to AC3:** none. Such offsets, boxes and copies can't be made on
  purpose with the phone's camera; the tests cover them.

### Sprint 4 (v0.4.0) status after round 4

- S04-26: **Done.** AC1 to AC5 pass; no defect.
- S04-20, S04-21, S04-28, S04-30: Done (rounds 2 and 3), unchanged.

## Round 5: S04-32, S04-23, S04-24

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 7573d58` ("Merge S04-23 and S04-24
into sprint-04", which follows `1455cb3`, "Merge S04-32 into sprint-04";
the developer's commits are `ed1f179` (S04-32) and `0043422` (S04-23 and
S04-24)). The owner was away; a developer was building S04-31 and QA round
4 was verifying S04-26 alongside, in other worktrees.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-32 The map's messages and the tool bars | 4 | 2 | 1 (AC1: D04-10) | 1 (AC4, Needs device) | Failed QA (D04-10, minor) |
| S04-23 The tile store tells its failures apart, and refuses tiles that aren't images | 4 | 4 | 0 | 0 | Done |
| S04-24 Saving imagery stops when it can't go on | 6 | 5 | 0 | 1 (AC6, Needs device) | Done |

### Results of analyze and test (round 5)

Run from `app/` after `git reset --hard 7573d58`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | only QA's four new test files (codegen is up to date) |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6354 passed, 13 skipped, 0 failed (28:05, on a machine shared with the other agents' runs). Without QA's round 5 tests that is 6315 passed and 12 skipped; the new skip is D04-10's. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 40 tests in four new files: 39 run, and 1 is skipped for D04-10
with a "today" test of the current behavior beside it. No production
code, fixture or existing test was changed.

- `app/test/features/map/map_messages_round5_qa_test.dart`: 15 widget
  tests (S04-32); two of them print their measurements.
- `app/test/core/map/tile_store_round5_qa_test.dart`: 12 unit tests
  (S04-23); one uses `IOOverrides` to hold a delete and a write's
  stamping, to show a race.
- `app/test/core/map/imagery_stop_round5_qa_test.dart`: 12 unit tests
  (S04-24) with the developer's held server.
- `app/test/features/properties/save_imagery_round5_qa_test.dart`: 1
  widget test (S04-24 AC2, and AC6's steps without a phone) with the real
  store and downloader.

### S04-32 The map's messages and the tool bars

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-32 AC1: …` tests in `map_messages_test.dart`: "Entry saved" after "Log work here" and a failed "Delete boundary", each at 360 x 640 1.0x and 320 x 568 2.0x, are in the Map tab's Scaffold and in no other (one `SnackBar`), wait under the open sheet, and once it closes "Add" and the map's buttons sit above them (`expectAboveSnackBar`) and "Add" opens its sheet; "Use as total acres" failing, from the sheet and from the offer after drawing a boundary, goes to the Map tab too. QA read the wiring: `showFeatureSheet`, `showBoundarySheet` and `useBoundaryAcres` get `onMessage: _showMessage`, and every `showSnackBar` the two sheets made now goes through it ("Entry saved", the failed deletes, the viewer's "photo deleted", total acres not changed). **But "Add photos" on the feature sheet still shows its messages ("2 photos added", a refused camera, …) in the app's messenger**: `addPhotos` in `core/widgets/add_photos_sheet.dart` uses `ScaffoldMessenger.of(context)`, and the feature sheet's own `onPrepared` writes "2 photos added". QA's `QA S04-32 AC1 (D04-10, today): …` finds it in the app's Scaffold, not the Map tab's, covering "Add" once the sheet closes. | FAIL (D04-10) |
| 2 | The developer's 12 `S04-32 AC2: …` tests: each drawing mode of the layout tests (area, area with Finish's error, boundary, shape edit) with S03-9 AC3's longest message, at 360 x 640 1.0x and 320 x 568 2.0x, Roboto, the real surface: "Cancel" and "Finish" (or "Save") whole, at least 48 dp, above the message and hit-testable; the bar above the message and under the map; the map at least `min(240, 60%)` of what the message leaves; everything back in place when it goes; and the real flows ("Food plot 1 added", then a line drawn, "Cancel" asking and "Finish" opening the form; "Edit shape" with "Save" and "Cancel"). QA added real taps where the developer checked hit-testing: at 320 x 568 2.0x with the longest message, "Cancel" asks "Discard this drawing?" and "Finish" opens the form, and "Save" ends a shape edit. QA also used the real "Add my position" timing out while an area is drawn (S03-9 AC3's message, from the fake location service): at both sizes the bar lifts, and "Finish" then opens the form. QA read `_MapBody`: the spacer is `min(snack bar, body)` tall only when `liftToolBar`, which is `drawing != null \|\| edit != null`. Placing and drawing can't run together (`_placingAtCenter` is refused while a tool runs), so the crosshair bar never lifts. The overlays' own lift computes `snack bar - (body - map)`, which is 0 or less with the spacer, so nothing lifts twice. | PASS |
| 3 | `git show --stat ed1f179 0043422`: no file of S03-32 AC6's, D03-111's or D03-140's tests changed (`map_overlays_layout_test.dart`, `map_overlays_round10b_qa_test.dart`, `map_tools_round12a_qa_test.dart`, `add_point_round10b_qa_test.dart`, `feature_sheet_round11a_qa_test.dart`, `map_followups_test.dart`, `map_screen_round9a_qa_test.dart`); they pass in the full run. The one test changed is QA's Q142 test, which AC1 replaces (below). QA also checked D03-140 under the new layout: offline, drawing an area or the boundary with the longest message showing, at 360 x 640 1.0x, 320 x 568 2.0x and 360 x 740 1.3x, the banner's visible rect stays off the crosshair, and the crosshair is at the map's center (6 tests). | PASS |
| 4 | Checklist item 112's Q142 check, with the developer's five phone steps in the handoff. No device here. | Needs device |

#### The readings checked (S04-32)

1. **Only the drawing and shape-edit bars lift.** Meets the criterion.
   AC2 names "a drawing or a shape edit", and AC3 asks that S03-32 AC6's
   layout test, which pins the crosshair bar's rect under a snack bar,
   pass unchanged. "Move"'s bar is the same `CrosshairBar` in the same
   slot, so leaving it alone is consistent. The developer's last AC2 test
   pins the crosshair bar's place.
2. **The room comes out of the map first, down to 240 dp, then out of the
   bar's scrolling text.** Meets the criterion and keeps D03-140 where it
   can. QA measured 360 x 640 at 1.0x: the map keeps 240 dp (56 to 296)
   and the bar shrinks from 264 to 196 dp. "Cancel" and "Finish" never
   shrink.
3. **A sheet's message waits under the open sheet, and its 4 seconds
   start when the sheet closes.** Meets AC1's wording ("it shows on the
   Map tab's own messenger"). QA's `QA S04-32 AC1 (observation): …`
   measures it: the boundary sheet covers the whole message while it is
   open, 10 seconds pass and the message is still there, and it shows for
   4 seconds once the sheet closes. So a failed delete gives no visible
   sign while the sheet stays open (observation 20). Before S04-32 it was
   drawn under the sheet too (the app's Scaffold is under the sheet's
   route), and its 4 seconds ran there unseen, so this is no worse.
4. **The add-photos flow's messages still go to the app's messenger.**
   **Does not meet AC1.** "2 photos added" after "Add photos" on a
   feature's sheet is a message from the feature sheet: the sheet's own
   `onPrepared` returns it. It covers "Add" when the sheet closes, which
   is the Q142 behavior AC1 removes. D04-10 (minor).
5. **The cramped cases.** Neither breaks AC2 or an earlier criterion
   (observation 21):
   - At 320 x 568 with 2.0x text and the longest message (188 dp), the
     map is 146 dp tall (56 to 202.4) and its buttons lie in a row.
     "Zoom in" (152 to 200, 76.4 to 124.4) covers the crosshair's
     top-right (136 to 184, 105.2 to 153.2) by 32 x 19 dp, but not its
     center (160, 129.2). AC2 asks only that "Cancel" and "Finish" lift
     and can be tapped, which they do. D03-140 is about the offline
     banner covering the crosshair, and QA's tests show the banner stays
     clear while a message shows. Every target stays at least 48 dp. When
     the message goes, no button touches the crosshair.
   - At 360 x 640 with 1.0x text, with 4 points drawn, "Undo", "Add my
     position" and "Add point" scroll out of view while the longest
     message shows (QA's test, which also scrolls "Add point" back and
     finds it hit-testable). "Add point" is already partly a scroll away
     with no message: the bar has been capped at that size since D03-140.
     The criteria ask nothing of those buttons while a message shows.

#### QA's Q142 test, changed by the developer

`map_followups_round14a_qa_test.dart`, `QA S03-32 AC6 (Q142, as changed by
S04-32 AC1): …`. **QA accepts the change: it follows AC1.** It now expects
the message in the Map tab's Scaffold (`mapTabSnackBar` finds one) and no
snack bar overlapping "Add" once the sheet closes, with a dated note, and
the file's header says what changed. It doesn't tap "Add" while the
message shows, but the developer's AC1 tests do. The header's "Q142, as
built" sentence still describes v0.3.0 and is followed by the change
note, so it reads correctly.

### S04-23 The tile store tells its failures apart, and refuses tiles that aren't images

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-23 AC1: …` tests in `tile_store_results_test.dart` (a JPEG and a PNG stored with their size; 404; no connection; a timeout; 500, 503, 429, 403, 301 and 204; a page; a write failure; the four told apart by `==` and by an exhaustive `switch`; `TileStoreDownloader` counting stored and none there as fetched). QA read `fetchAndStore`: the sealed `TileSaveResult` with its four final classes, and `TileStoreDownloader`, its only caller (`grep` finds none outside `core/map/`). Apart from S04-24's changes, the four updated test files changed only `isNull` to `TileWriteFailed()` and a size to `TileStored(size)`. | PASS |
| 2 | The developer's 15 `S04-23 AC2: …` cases (5 bodies × 3 image content types: not stored, failed, blank in the view, asked again on each view, stored once a tile comes) and the stale tile refreshed with a page. QA: an empty body served as image/jpeg; an HTML error page served as image/jpeg with 200, 500 and 502; `isTileImage` on 4-byte PNG and 3-byte JPEG starts, 3 bytes of PNG, a byte order mark before a page and a page with spaces first; a PNG served as image/jpeg is stored and shown. QA read `_download`: the check is in the function the map's view and the saver share, after the 404 case and before `_write`. | PASS |
| 3 | The developer's `S04-23 AC3: …` tests (5 legacy bodies deleted and fetched again; offline, deleted and blank; `read()` deleting with no request; a stored JPEG and PNG read as before; a save after the view deleted one fetches it). QA: a valid PNG kept where a JPEG tile goes (the store's files have no extension) is read and shown, not deleted, with no request; an empty stored file is left alone when read, isn't held, and is replaced when the view fetches the tile; a legacy non-image counts as stored for a save until the map reads it (reading 3); and a race between the view's delete and a save's write (observation 22). | PASS |
| 4 | The developer's `S04-23 AC4: …` tests (stored shows; none there, a failed request and a page are blank; `S04-23 AC4 (D03-180): a write failure isn't reported as saved, and the view shows that tile only this time, as before`). D03-180's tests in `imagery_round13a_qa_test.dart` and `tile_store_round14b_qa_test.dart` keep their assertions with the new type. | PASS |

### S04-24 Saving imagery stops when it can't go on

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unit: the developer's held-server tests in `imagery_stop_test.dart` (after the first failed write, no further request: 2 requests, the storage reason; stored tiles before it kept and counted). Widget: `save_imagery_stop_test.dart` (the storage message after the open requests end, no snackbar, saving again possible, shown when Property details opens later, not on another property's section, 320 dp at 2.0x) and the updated `save_imagery_round14b_qa_test.dart` with the real store (exactly 14 requests, the message, 1.2 MB on disk). QA: 19 failures and then a failed write gives storage, with nothing asked after it, even when the open request then fails as the 20th; a plan of 1 tile whose write fails gives storage. QA read the loop: `stopping()` is checked before each next tile, so a worker takes no tile once a reason is set. | PASS |
| 2 | Unit: the developer's tests (20 in a row: 21 requests, the connection reason, the open tile stored; 19, a 404 and 19 more; the same with a stored tile; counted in the order requests finish, both ways; every request failing at once stops after 20 or 21). Widget: `save_imagery_stop_test.dart` for the message. QA: 19 failures, then the 20th, then a failed write gives connection (the order decides); a plan of exactly 20 failures gives connection, and 19 give none; 60 404s, and failures alternating with 404s, never stop; a captive portal (HTML as image/jpeg) and a server answering 503 stop with connection after 20 or 21 requests, storing nothing. QA's widget test with the real store and downloader: 5 tiles stored, then no connection; the section reads "Saving stopped: the connection was lost. Try again later." on its own line (`save-imagery-stopped`), after 25 or 26 requests in all, with no snackbar and no "Stop"; with the connection back, saving again asks for exactly the 57 missing tiles and ends with "Imagery saved for offline use", and the line goes. `maxFailedInARow` is a named constant of 20 in `tile_math.dart` (the developer's test). | PASS |
| 3 | The developer's widget tests (`S04-24 AC3: after "Stop" the section reads "Stopping…" with "Stop" disabled until the open requests end; …` and the same after leaving and reopening) and the saver's unit test (`stopping` set at once, kept through progress, a second "Stop" changes nothing, cleared at the end). QA read `ImagerySaver.stop` and the section: "Stopping…" replaces the count, and `onPressed` is null while `stopping`. | PASS |
| 4 | The developer's `S04-24 AC4: …` test for each reason: the 3 stored tiles stay and saving again asks only for the 27 missing. QA's widget test does the same through Property details after a connection stop. | PASS |
| 5 | The developer's `S04-24 AC5: …` tests (the three reasons, none for a whole save, "Stop" gives the user's, kept when a write fails after it). QA: "Stop" tapped while the plan's last 2 tiles are open, then both writes fail, gives the user's reason; "Stop" after a write failed keeps storage. QA read the type: `stopReason` is the one stored field, and `stopped` is a getter derived from it. | PASS |
| 6 | Airplane mode on a phone during a save. The developer's six phone steps are in the handoff. No device here; QA's widget test runs the same sequence with a fake connection. | Needs device |

#### The readings checked (S04-23, S04-24)

1. **The content-type check stays, with the first-bytes check on top.**
   Meets AC2. The criterion says what is refused (a body that doesn't
   start as a JPEG or a PNG, whatever its content type), not that every
   body that does is taken. A real JPEG with no content type, or with
   `application/octet-stream` or `text/html`, is still refused (QA's
   test), as QA round 13a's test asserts. USGS serves `image/jpeg`.
2. **PNG is checked on 4 bytes.** Meets AC2, which gives those 4 bytes
   (QA's test pins it).
3. **Only the map's view and `read()` delete a bad stored file; the save's
   "already stored?" still checks only the size.** Meets AC3 ("when it is
   read"): `holds()` only reads the file's size. The effect, pinned by
   QA's test: a save counts a legacy non-image as stored, the map then
   deletes it, and until the next save that tile is blank offline
   (observation 24). Such files can only come from a server that labeled
   a page as an image before v0.4.0.
4. **A tile whose write failed still shows once (D03-180).** Agree: AC4
   says "as before", and D03-180's test must pass.
5. **"Stop" by the user before a failure keeps the reason "user".**
   Agree: it was asked first. QA's edge case: with "Stop" tapped while the
   plan's last 2 tiles are open and both writes failing, every tile was
   tried and the reason is still the user's, so the section says nothing
   (observation 25).
6. **The stop message is a line in the section, not a snackbar.** Agree:
   AC1 and AC2 say "the section reads".
7. **A failed write doesn't add to or reset the count of failures in a
   row.** Agree. It can't change an outcome: the failed write ends the
   save with storage whatever the count is, and a later 20th failure
   can't replace a reason already set (QA's tests).
8. **Updated tests that accept 1 or 2 failed tiles.** Not loosened beyond
   what the timing forces. With the real store, 2 workers and a server
   that answers at once, whether the second worker's zoom-16 request is
   open when the first write fails depends on the order of real file I/O,
   and 1 or 2 is exactly `maxConcurrentTileRequests`. Each such test
   still pins everything else from that number: `server.requests` is 4
   (or 5) plus `failed`, `fetched` is exactly 4 (or 5), `bytesSaved` is
   exact, and so are the storage reason, the progress report and the size
   on disk. The held-server tests pin exact counts (2 requests and 2
   failed; 21 requests, 20 failed and 1 fetched; 45 requests, 38 failed
   and 7 fetched; 3 kept and 27 asked), and the round 14b widget test
   pins 14 requests.
9. **AC6's timing on Wi-Fi with no internet.** Not a defect: AC6 names
   airplane mode, where requests fail at once (the 2 already open may
   take up to the 20 s timeout). On Wi-Fi with nothing behind it, each
   request may wait the whole 20 s, 2 at a time, so 20 failures take
   about 200 s (QA's arithmetic test). Observation 19, for the owner.

#### The probes asked for

- **A tile body that starts like a JPEG but is cut short:** stored and
  shown (QA's `… (as built)` test). The check reads only the first bytes,
  as AC2 asks. On a real connection, `http` usually raises an error when
  a body ends before its `Content-Length`, which is a failed request; a
  body sent without a length can't be told apart (observation 24).
- **An empty body:** a failed request, nothing written, blank in the
  view.
- **An HTML error page served as image/jpeg:** a failed request with 200,
  500 or 502; nothing written.
- **A valid PNG under a ".jpg" name:** tile files have no extension. A
  PNG kept where a JPEG tile goes is read, shown and kept, and a PNG
  served as image/jpeg is stored.
- **Deleting a bad stored file while a save writes the same tile:** it
  can race (observation 22). QA's test holds the view's delete after it
  has read the bad file, lets the save write and rename the new tile,
  then lets the delete go: the new tile is deleted, though the save
  reported `TileStored(100)` and the view, which joined the save's
  request, shows it. If the save's request has already ended, the view
  makes its own request and stores the tile again, so the window is
  between the save's rename and the end of its request.

### Review of the code against CLAUDE.md and the decisions (round 5)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `isTileImage` and `maxFailedInARow` are in `core/domain/map/tile_math.dart`, pure Dart; the texts are in `core/domain/map/saved_imagery.dart`. `layers_test.dart` and the domain checks pass. |
| No feature imports another | `feature_sheet.dart` and `boundary_sheet.dart` stay in `features/map/`; `onMessage` is a plain `ValueChanged<String>`. The tile store, downloader, saver and section are in `core/map/`. |
| Rules advise, validations block (NFR-15) | Nothing new blocks saving data; the stop is the imagery save's own end, and what was stored stays. |
| Offline, secrets, packages | The offline paths are unchanged; the tile requests are the ones S03-8 and S03-28 already make. No secret, package, schema or stored-name change. |
| American spelling (O34) | The new texts and comments pass the spelling guard in the full run. |
| Dead code | None found. `ImagerySaveResult.stopped` is now a getter and still used; each sheet's `_messages` is used by every message there. |
| Obvious bugs | D04-10. Two small issues, one older than this round: after any save ends, the section stops showing its boundary for a frame or two (observation 23), and the race of observation 22, which needs a legacy file. |

### Defects (round 5)

#### D04-10: "Add photos" on a feature's sheet still shows its messages in the app's messenger

- **Fixed** (round 7, verified on `7d3a700`; the fix is `70ff56f`).
- **Story:** S04-32 (AC1). **Severity:** minor. Nothing is lost; a
  message covers "Add" for at most 4 seconds, as in v0.3.0.
- **Steps:** a feature, its sheet, "Add photos", "Choose from gallery",
  two photos; then close the sheet. QA's tests `QA S04-32 AC1 (D04-10):
  "2 photos added", from the feature sheet's "Add photos", shows in the
  Map tab's own messenger, and "Add" sits above it once the sheet closes`
  (skipped) and `QA S04-32 AC1 (D04-10, today): …`.
- **Expected:** a message from the feature sheet shows in the Map tab's
  own messenger, and "Add" and the map's buttons lift over it once the
  sheet closes (AC1).
- **Actual:** "2 photos added" is in the app's Scaffold, not the Map
  tab's, and once the sheet closes it overlaps "Add" until it goes. Every
  message of that flow does the same ("1 photo added" after the sheet
  was closed while photos were prepared, a refused camera or gallery,
  the limit, a failed photo). `addPhotos`
  (`core/widgets/add_photos_sheet.dart`) shows them with
  `ScaffoldMessenger.of(context)`, and the feature sheet's own
  `onPrepared` writes "2 photos added".
- **Fix idea:** the handoff's own suggestion: an optional `onMessage` (or
  messenger) parameter on `addPhotos`, which the feature sheet sets to
  its `onMessage`; the forms keep the default. S04-26 just changed that
  file, so the fix should follow its merge.

### Observations (round 5; not defects)

Numbered on from round 4 (renumbered by the main session from 30 to 36).

19. **Saving on Wi-Fi with no internet takes about 200 s to stop**
    (S04-24 reading 9; for the owner). Requests that hang wait the 20 s
    timeout, 2 at a time, so 20 failures in a row take 10 rounds.
    Airplane mode, which AC6 names, stops in seconds. If the owner wants
    "about a minute" there too: a shorter timeout for a save's requests
    (say 6 s), or a time limit beside the count.
20. **A sheet's message is unseen while the sheet is open** (S04-32
    reading 3; for the owner and the analyst). "Entry saved" and a failed
    delete wait under the sheet and show once it closes. After a failed
    "Delete", nothing on the open sheet says it failed. Before S04-32 it
    was also under the sheet, and its 4 seconds could run out there. If
    wanted, a failed delete could also say so on the sheet itself.
21. **The cramped cases while a long message shows** (S04-32 reading 5).
    At 320 x 568 with 2.0x text, "Zoom in" covers the crosshair's
    top-right arm (not its center) for the message's 4 seconds. At 360 x
    640 with 1.0x text, "Undo", "Add my position" and "Add point" are a
    scroll away for those seconds. "Cancel" and "Finish" are always whole.
    QA's two `(cramped case, today)` tests print the rects and pin what
    they show. Worth a look on the owner's phone with item 112.
22. **The map's delete of a legacy non-image can race a save of the same
    tile** (S04-23; low). If a save renames a new tile into place between
    the view's read and its delete, and the view then joins the save's
    request, the new tile is deleted though the save counted it as
    stored. The next view online or the next save fetches it again. It
    needs a non-image kept before v0.4.0 at that exact tile, shown by the
    map during a save. A fix, if wanted: delete only if the file is still
    the one read (for example, its modified time is unchanged), or rename
    it aside first.
23. **The save button is disabled for a moment after a save ends**
    (S03-28, older than this round; low). While saving, the section shows
    the progress line and stops watching the boundary (an auto-dispose
    provider), so when the save ends the boundary is read again. For a
    frame or two, "Save imagery for offline use" is disabled with "Draw
    the property boundary on the map to save its imagery." under it.
    QA's widget test sees it in the frame where the stop message first
    shows; it is gone 3 frames later. A tap in that instant does nothing.
24. **What the first-bytes check doesn't catch** (S04-23 readings 1 and
    3). A JPEG cut short after its first bytes, sent without a length, is
    stored and shows as a broken tile until it is refreshed (30 days). A
    legacy non-image counts as saved for a save until the map reads and
    deletes it. Both are what the criteria ask; a later story could check
    JPEG's end marker (`FF D9`) or have the save read the tiles it counts
    as stored.
25. **Two stop messages that may read oddly** (S04-24; for the owner). A
    server that answers every request with an error status, or a captive
    portal, ends with "the connection was lost" (QA's tests). And "Stop"
    tapped while the last tiles are open, with their writes then failing,
    gives the user's reason and no message, though every tile was tried
    and some failed (reading 5).

### The owner's phone steps (round 5)

- **S04-32 AC4:** the developer's five steps (checklist item 112's Q142
  check, with this story's), on the smallest phone at the largest font
  size. Also note observation 21: while "Food plot 1 added" or the
  location message shows during a drawing, whether "Zoom in" covers the
  crosshair and whether "Add point" is a scroll away.
- **S04-24 AC6:** the developer's six steps (airplane mode during a save,
  then saving again). If convenient, also try a Wi-Fi network with no
  internet behind it (a phone hotspot whose own data is off) and record
  how long the stop takes (observation 19).

### Sprint 4 (v0.4.0) status after round 5

- S04-32: **Failed QA** (D04-10, minor). AC2 and AC3 pass; AC4 needs a
  phone.
- S04-23: **Done.** AC1 to AC4 pass.
- S04-24: **Done.** AC1 to AC5 pass; AC6 needs a phone.
- S04-20, S04-21, S04-28, S04-30: Done (rounds 2 and 3), unchanged.

## Round 6: S04-31, S04-29

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 1ebfb88` ("Merge S04-29 into
sprint-04", which follows `df39afd`, "Merge S04-31 into sprint-04"; the
developer's commits are `e6f010f` (S04-31) and `38355bf` (S04-29)). The
owner was away; a developer was fixing D04-10 (S04-32) and another was
building S04-27, in other worktrees.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-31 "Show" brings a hidden feature back | 4 | 4 | 0 | 0 | Done |
| S04-29 Four small fixes users could see | 4 | 4 | 0 | 0 | Done |

### Results of analyze and test (round 6)

Run from `app/` after `git reset --hard 1ebfb88`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty before QA's tests (codegen is up to date); then only QA's four new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6455 passed, 13 skipped, 0 failed (47:50, on a machine shared with the other agents' runs; rerun from the start after the container restarted). Without QA's round 6 tests that is 6432 passed; the 13 skips were there before (D04-10's among them). QA's 23 pass on their own too. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 23 tests in four new files, all running (no defect, so no skip).
No production code, fixture or existing test was changed.

- `app/test/features/map/show_hidden_feature_round6_qa_test.dart`: 11
  widget tests and 1 unit test (S04-31); one prints its measurement.
- `app/test/features/log/logged_site_round6_qa_test.dart`: 4 widget tests
  (S04-29 AC2).
- `app/test/features/import/remove_plan_file_round6_qa_test.dart`: 3
  widget tests (S04-29 AC1).
- `app/test/features/schedule/chore_preset_round6_qa_test.dart`: 4 widget
  tests (S04-29 AC4).

### S04-31 "Show" brings a hidden feature back

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's two `S04-31 AC1: …` widget tests in `show_hidden_feature_test.dart` (a year, two activities and two types hidden: the snack bar's "Show" stores the census and gate filter with any year, and Feeder 4 and the three older feeders are drawn with no filter bar; only a year set: `MapFilter.none()` stored, the feeder drawn), and the unit tests in `map_filter_show_test.dart` (`showing` with a year: activity, type, any year, the rest kept). The changed Q121 test (below). QA read `_announceAdded`: its "Show" now calls `showHiddenFeature`, which calls `MapFilterStore.showFeature`: the filter saved at the tap, `showing(feature)`, saved again. QA's test: the snack bar's "Show" with a save that fails leaves the filter and the map as they were and throws nothing (reading 5). | PASS |
| 2 | The developer's `S04-31 AC2: …` widget test (no year: the activity and type shown, "No activity" and the census and gate kept, year still null) and unit test (the same, plus a gate's "No activity", and `MapFilter.none()` unchanged). `withYear(null)` on a filter with no year changes nothing, so AC2 is today's behavior plus nothing. | PASS |
| 3 | The developer's AC3 widget tests: hidden by the year and its activity, then by type only, opened from an entry's "Location on map": the line and "Show"; "Show" draws the feeder selected with its sheet open and the line gone, and the stored filter is AC1's; closed, it stays drawn and unselected; a feature the filters don't hide (from an entry, or tapped) has no line; a shape this version can't read has no line; tap targets and contrast in both themes; 320 x 568 at 2.0x with Roboto. QA's tests: a feeder with 2026 work hidden only by its activity under 2026 (reading 1); the line above the name (reading 2); the camera doesn't move (reading 4); a failed save (reading 5); several activities and types hidden (only the feature's own come back, a game camera and a gate stay hidden); a "No activity" gate hidden by "No activity" ("Show" turns "No activity" back on and keeps Supplemental food hidden); a feeder hidden only by the year ("Show" sets any year and keeps "No activity" hidden, so the gate stays off); the line coming and going while the sheet is open, as the filters are saved elsewhere, and when the feeder's only 2026 entry is deleted (then "Show" brings it back). QA read the sheet: it watches `mapFilterProvider` and `entryYearsByFeatureProvider`, the same providers the map draws from, and `hides` is `visibleFeatures([feature], …)` being empty for a readable shape, so the line and the map can't disagree. | PASS |
| 4 | The developer's three `S04-31 AC4: …` tests in `map_filter_store_test.dart` (the saved filter is the changed one, read back by `load` and `watch`, the JSON written under `map.filters.property-a` with the same names, another property's untouched; no year; it starts from the filter saved now, not an older copy). QA's unit test: `keyFor('p-1')` is `map.filters.p-1`, `SettingKeys.mapFiltersPrefix` is `map.filters.`, and "Show" on a gate writes `{"hiddenActivities":["census"],"hideNoActivity":false,"hiddenTypes":["feeder"],"year":null}` (D6). `git show e6f010f` leaves `toJson`, `fromJson` and `keyFor` unchanged. | PASS |

#### The readings checked (S04-31)

1. **"Show" from the sheet always sets "Any year".** Meets the criterion.
   AC3 says "Show" works as in AC1, and AC1 says it "shows the feature's
   activity and type again and sets 'Any year'", so one action in both
   places is the literal reading. QA's test shows the effect: a feeder
   with 2026 work, hidden only by Supplemental food under 2026, comes
   back, and so does a gate with no 2026 work, because the year has gone.
   The user asked to see one feature and loses their year filter as well
   (observation 26, for the owner).
2. **The line sits at the top of the sheet, above the name.** Meets the
   criterion, which says only that the sheet opens "with" the line. QA's
   test: the line's bottom is above the name's top, and it is on screen.
   It is the first thing read and in the first view at 2.0x (the
   developer's 320 x 568 test).
3. **Shapes this version can't read never get the line (D16).** Meets
   the criterion. AC3's line is for "a feature the filters hide"; a shape
   that can't be read is never drawn whatever the filters say
   (`visibleFeatures` drops it first), its sheet already says "Shape
   can't be shown in this version", and "Show" couldn't bring it back.
   The developer's unit and widget tests pin it.
4. **The camera doesn't move after "Show".** Meets the criterion. The
   entry's route has already centered on the feature, hidden or not
   (`_focusOnce`, S03-10 AC9). QA's test: the camera is on the feeder
   before "Show", and after it no move is made and the center and zoom
   are unchanged. But the centered feature is under the open sheet (QA's
   test: the map's center at y 288, the sheet's top at 236.8), so it is
   drawn selected yet covered until the sheet is lowered. That is S03-10
   AC9's layout, older than this story (observation 27).
5. **A failed filter save shows no message, and the map stays as it
   was.** Meets the criterion, which asks nothing for a failure; the
   filter sheet's taps and "Clear" do the same, and there is no text for
   it. QA's two tests (the sheet's "Show" and the snack bar's) with a
   store whose `save` throws an `Exception`: nothing thrown, no snack bar,
   the line still there, the feature still hidden, the stored filter
   unchanged. `showHiddenFeature` rethrows anything but an `Exception`,
   `ArgumentError` or `StateError`, as S04-34's notes ask. Where S04-34
   adds messages for failed writes, this could join it (observation 28).

#### The changed tests (S04-31)

- **QA's Q121 test** (`map_filters_round13a_qa_test.dart`, `QA S03-13 AC5
  (Q121), S04-31 AC1: …`). **QA accepts the change: it follows AC1 and is
  stronger, not weaker.** The same steps (a feeder, the feeder type and
  2026 hidden, a second feeder added, the snack bar's "Show"); it now
  expects `MapFilter.none()` stored, both feeders drawn and no filter bar,
  where it pinned the year kept and "Showing 0 of 2 features". It has a
  dated note naming Q121 and observation 250.
- **`map_legend_test.dart`, group "S03-13 AC5: "Show""**. The first two
  tests only rename the method and keep every expectation; the third was
  "the year is kept (Q120)" and now asserts the opposite (`MapFilter.none()`,
  and the feeder visible), with a dated note. Not weakened: each asserts
  the whole filter by `==`. The rename to Q121 also does S04-35 AC1's
  first half (observation 31, for the analyst).

#### Also checked (S04-31)

- **D6:** the key `map.filters.<propertyId>` and the JSON names are
  unchanged (above).
- **D10:** `feature_sheet.dart` now imports `filters_sheet.dart`
  (`show MapFilterTexts`); both are in `features/map/`, so no feature
  imports another. `filters_sheet.dart` doesn't import the sheet. The new
  `MapFilter.hides` and `showing` are pure Dart in `core/domain/map/`;
  `showFeature` is in `core/data/`. `layers_test.dart` passes in the full
  run.
- **Dead code:** `showingActivityAndTypeOf` is gone, with no caller left
  (`grep`). `_saveFilter` is still used by "Clear".

### S04-29 Four small fixes users could see

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's two tests in `remove_deleted_plan_file_title_test.dart` (the edit wizard's step 1: "Remove B.pdf (deleted)?" and not "Remove B.pdf?" for the deleted file, "Remove A.pdf?" beside it, the list unchanged after Cancel; a B.pdf that isn't deleted keeps "Remove B.pdf?"). QA read the change: the title uses `document.title`, the mapper's `planFileTitle(fileName, deleted: …)`, which is what `PlanFileTile` shows. QA's tests: Remove confirmed on "B.pdf (deleted)" removes it and leaves A.pdf; a 152-character deleted name gives "Remove <name> (deleted)?" whole, with nothing thrown; "Remove all 2 files?" still counts the deleted file. | PASS |
| 2 | Unit: the developer's three `S04-29 AC2: …` tests in `logged_site_test.dart` (the new `unreadableBoundary` status at 8 m, 198.12 m and no accuracy; the line "Logged at 30.75102, -98.67541" alone at each; with no boundary or a readable one the status is as before, no position gives `notRecorded`). Widget: the developer's `logged_position_test.dart` test (no boundary: the "Draw …" line; an unreadable boundary written as round 13b did: exactly the position, no chip, nothing thrown; a readable boundary around it: on site with the chip) and the changed round 13b test (below). QA's tests: a poor fix (198.12 m) gives the position alone with no "accurate to"; no position gives "Where it was logged wasn't recorded"; the unreadable boundary deleted while the Entry screen shows gives the no-boundary line again; a boundary that fails to load gives the no-boundary line (reading 2). | PASS |
| 3 | The developer's `S04-29 AC3: …` test in `about_screen_test.dart` (the sentence, and no "Map imagery you view is"), and the updated exact-text tests: `about_screen_test.dart`'s seven paragraphs, `about_screen_qa_round10a_test.dart` (on screen, and `importantParagraphs(…)[5]`) and `about_texts_test.dart`. S03-20 AC2's quoted text in `docs/backlog/sprint-03.md` reads the same, with the dated note "'view' became 'view or save' on 2026-12-04 (S04-29 AC3, observation 253)". | PASS |
| 4 | Unit: the developer's `S03-32 AC9: presetApplies` and `S04-29 AC4: …` tests in `core/domain/reminders/chore_followups_test.dart`. Widget: the developer's two `S04-29 AC4: …` tests in `features/schedule/chore_followups_test.dart` (the AC's saved "Every Saturday" chore switched to Monthly, then Feeders: "Repeats" stays Monthly, Weekly still has Saturday, Save stores Weekly on Saturday at 7:00 AM; and the reverse with day 15). QA's tests: the AC's chore left on Monthly and saved (reading 4); a new chore with Saturday, switched to Monthly, then Feeders: Weekly shows Saturday only, not the preset's Monday; day 10 chosen under Monthly and Saturday cleared under Weekly: a Weekly practice changes only "For", and Monthly still has day 10; a saved weekly chore with its weekday cleared and no day of the month chosen: a Monthly practice applies its preset (Monthly, day 1), the AC's last sentence. QA read `_pickFor`: it calls `presetApplies(weekdays: _weekdays, dayOfMonthChosen: _dayChosen)`, both kept whichever kind shows. | PASS |

#### The readings checked (S04-29)

1. **AC2's "alone" also leaves out the accuracy.** Meets the criterion.
   The AC's example, "Logged at 30.75102, -98.67541" alone, has no
   accuracy, and "with no status and no chip" adds to it. QA's test pins
   it with a poor fix.
2. **A boundary that fails to load counts as no boundary; only a stored
   boundary this version can't read gets the new line.** Meets the
   criterion: AC2 names "a stored boundary this version can't read", and
   says the line is "as today" otherwise; today a failed load gave the
   no-boundary line. QA's `… (reading 2), today: …` test pins it, with a
   stream error from `propertyBoundaryProvider`. That line then asks the
   user to draw a boundary that may exist; only a broken database gets
   there (observation 29).
3. **AC2 changes the Entry screen only.** Meets the criterion, which
   names "the Entry screen's line". `photo_location.dart` isn't changed:
   the photos' fallback (S03-16 AC11, S03-19 AC8) passes `boundary?.area`,
   null for an unreadable boundary, gets `noBoundary` and needs `onSite`,
   as before. `entry_screen.dart` shows the chip only for `onSite`.
   `LoggedSiteStatus` is used in no exhaustive `switch` outside
   `loggedSiteLine`, which has the new case.
4. **"Saturday is kept under Weekly" means the editor still shows it when
   switched back to Weekly, and Save writes only the kind shown.** Meets
   the criterion. A chore has one kind, and Save has always written only
   the shown kind's days (`weekdays: weekly ? … : const []`,
   `dayOfMonth: weekly ? null : _day`). QA's test: left on Monthly and
   saved, the row is Monthly on day 1 with no weekdays, the day the
   editor shows. Day 1 was never chosen, but the editor shows it before
   Save, as in v0.3.0 (observation 30).
5. **`presetApplies` dropped its `kind` parameter.** Agree. Its only
   caller is `chore_editor.dart` (`grep`); it is pure Dart in
   `core/domain/reminders/`, and no stored name changed.
6. **AC1 covers only step 1's Remove dialog.** Meets the criterion, which
   is about plan files. The only other "Remove …?" with a file name is
   `removeDocumentTitle` for receipts and documents (S03-18 AC3), and
   only plan files have a "(deleted)" form (`planFileTitle`, used only by
   the plan document mapper); a deleted receipt isn't listed.

#### The changed tests (S04-29)

QA accepts every change: each follows its criterion, has a dated note,
and none is weakened.

- **Round 13b's Q131 test** (`logged_position_round13b_qa_test.dart`):
  it asserted `contains('Draw the property boundary on the map')`; it now
  asserts the whole line equals `'Logged at 30.00500, -97.99500'`, which
  is stricter. The chip check, the no-exception check and the readable
  boundary drawn later are unchanged.
- **"S03-32 AC9: presetApplies"**: its two cases that let the preset
  apply with a day chosen under the other kind (Weekly with a day of the
  month chosen; Monthly with a weekday chosen) now expect false, which is
  AC4. The true case (nothing chosen) and the false cases stay, and the
  new group adds the AC's two cases.
- **"S03-4 AC7"** (`chores_screen_test.dart`): its middle step (day 20
  under Monthly, then Weekly, then Water source checks) expected Monthly
  on day 1; it now expects "Repeats" to stay Weekly with no weekday, and
  Monthly to keep day 20, which AC4 asks. The test no longer shows a
  preset applying, though its name still says so; that case is covered by
  `S03-32 AC9: a new chore with no day chosen: …` and QA's last AC4 test
  (observation 31).
- **The About sentence** in `about_screen_test.dart`,
  `about_screen_qa_round10a_test.dart` (two places) and
  `about_texts_test.dart`: the exact new text, nothing else changed; the
  round 10a test still checks the size formatted from other byte counts.

### Review of the code against CLAUDE.md and the decisions (round 6)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `MapFilter.showing` and `hides`, `LoggedSiteStatus.unreadableBoundary` and `presetApplies` are pure Dart in `core/domain/`. `layers_test.dart` and the domain checks pass. |
| No feature imports another (D10) | `feature_sheet.dart` imports `filters_sheet.dart`, both in `features/map/`; `showHiddenFeature` is in `features/map/map_data.dart`. |
| Stored names (D6) | The filter's key and JSON names are unchanged (QA's test). `unreadableBoundary` is worked out each time and never stored (Q75, D7). No schema change; codegen is up to date. |
| Rules advise, validations block (NFR-15) | Nothing new blocks a save. |
| Offline, secrets, packages | No network use, secret or new package. |
| American spelling (O34) | The new texts, comments and QA's tests pass the spelling guard in the full run. |
| Dead code | None found (`showingActivityAndTypeOf` removed with its callers). |
| Obvious bugs | None found. |

### Defects (round 6)

None.

### Observations (round 6; not defects)

Numbered on from round 5.

26. **"Show" on a feature's sheet also clears a year that wasn't hiding
    it** (S04-31 reading 1; for the owner). A feeder with 2026 work,
    hidden only by its activity under 2026: "Show" shows the activity and
    sets "Any year", so every feature without 2026 work comes back too.
    That is AC1's wording, used for AC3. If the owner prefers to keep the
    year when it isn't what hides the feature, the developer notes it is
    one line in `MapFilter.showing`, given the entry years.
27. **After "Show", the feature is centered under the open sheet**
    (S04-31 reading 4; S03-10 AC9, older than this story). The entry's
    route centers the map on the feature and opens its sheet at 60% of
    the height, so the feature, now drawn selected, sits under the sheet
    until it is lowered (QA's test: the map's center at y 288, the
    sheet's top at 236.8, on the 800 x 600 test screen). A later story
    could center it in the part of the map above the sheet.
28. **A failed filter save says nothing** (S04-31 reading 5; for the
    analyst). As for the filter sheet's taps and "Clear". S04-34, which
    gives other failed writes a message, could add one for "Show" too.
29. **A boundary that fails to load still asks the user to draw one**
    (S04-29 reading 2; low). With a database error, the Entry screen
    reads "… Draw the property boundary on the map to show whether
    entries were logged on site." though a boundary may be stored. Only a
    broken database gets there.
30. **A weekly chore switched to Monthly and saved gets day 1** (S04-29
    reading 4; older than this story). The editor shows day 1 under
    Monthly, so the user sees it before Save, but it was never chosen.
31. **Test names to tidy** (for the analyst, S04-35). `chores_screen_test.dart`'s
    "S03-4 AC7: a Weekly practice preselects Weekly and Monday; a Monthly
    practice preselects Monthly and day 1, …" no longer shows a preset
    applying since S04-29 changed its middle step; the positive cases are
    in `chore_followups_test.dart` and QA's round 6 test. And S04-31 has
    done S04-35 AC1's first half (`map_legend_test.dart`'s "(Q120)"
    label is now Q121), so that half can be dropped from S04-35.

### Sprint 4 (v0.4.0) status after round 6

- S04-31: **Done.** AC1 to AC4 pass.
- S04-29: **Done.** AC1 to AC4 pass.
- S04-32: Failed QA (D04-10, minor), being fixed; unchanged here.
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-28, S04-30: Done (rounds 2
  to 5), unchanged.

## Round 7: S04-27, S04-32 retest (D04-10)

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 7d3a700` ("Merge QA round 6
(S04-31, S04-29) into sprint-04", which follows `dd5f202`, "Merge S04-27
into sprint-04", and `f3765b8`, "Merge the D04-10 fix (S04-32) into
sprint-04"; the developer's commits are `7c39af9` (S04-27) and `70ff56f`
(D04-10)). The owner was away; an analyst was working on the sprint file's
triage section alongside.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-27 The address form: an owner card's State, asking again, the query's limits and the focused field | 5 | 5 | 0 | 0 | Done |
| S04-32 The map's messages and the tool bars (retest) | 4 | 3 | 0 | 1 (AC4, Needs device) | Done (D04-10 fixed) |

### Results of analyze and test (round 7)

Run from `app/` after `git reset --hard 7d3a700`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty before QA's tests (codegen is up to date); then only QA's four new test files and the changed round 5 imagery test |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6522 passed, 12 skipped, 0 failed (34:23, on a machine shared with the other agents' runs), the round 5 imagery test among them. Without QA's round 7 tests that is 6489 passed. The skips are 1 fewer than round 6's 13: round 5's D04-10 test now runs. The changed imagery test also passed three more times on its own while the full run loaded the machine (9 to 10 s each). The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 33 tests in four new files, all running (no defect, so no skip),
and changed one of its own tests (below). No production code or fixture
was changed.

- `app/test/core/domain/address_form_round7_qa_test.dart`: 8 unit tests
  (S04-27 AC1 and AC3).
- `app/test/features/properties/address_suggester_round7_qa_test.dart`: 8
  widget tests on `AddressSuggester` itself with `FakeAddressLookup`
  (S04-27 AC2: no request without a user action, and nothing loops).
- `app/test/features/properties/address_form_round7_qa_test.dart`: 10
  widget tests through the app (S04-27 AC1, AC2 and AC4).
- `app/test/features/map/add_photos_messages_round7_qa_test.dart`: 7 widget
  tests (S04-32 AC1, the D04-10 retest).

The stories' own files, run together before the full run, all pass with
no skip (252 tests): S04-27's two files (9 unit, 20 widget); S04-3's and
D04-5's to D04-8's (`address_suggestions_test.dart`,
`address_suggestions_qa_test.dart`,
`address_suggestions_keyboard_test.dart`,
`address_suggestions_keyboard_qa_test.dart`, `address_lookup_test.dart`);
the changed round 9b file; and S04-32's (`map_messages_test.dart`,
`map_messages_round5_qa_test.dart`, `add_photos_messages_test.dart`).

### S04-27 The address form: an owner card's State, asking again, the query's limits and the focused field

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unit: the developer's `S04-27 AC1: …` tests in `core/domain/address_form_fixes_test.dart` (`ownerStateIsValue` for "CO", "co", " OK ", "Tex", "T X", "NM" and not for "", spaces, "TX", "tx", "Tx", " tX ", "TX" between a tab and a newline; `ownerCardHasValue`; `ownerNameError` with only "CO", "TX" or empty; `cleanAddress` unchanged). Widget: the developer's `S04-27 AC1: …` tests in `features/properties/address_form_fixes_test.dart` (only "CO": "Enter the owner's name", Save blocked, a name lets it save; "co" and " CO "; only the prefilled "TX", "tx", " TX " or an empty State: no error, dropped; "Remove owner" lets Save go on). QA read the change: `ownerNameError` and `OwnerDraft.toFields()` both use `ownerCardHasValue`, so the error and the drop can't disagree. QA, unit: a no-break space, a tab, a newline or an em space around "TX" doesn't make it a value; "Tex", "T X", "TX.", "Texas" and "XT" are values and also fail `stateError`; a value State counts with every other field blank or only spaces. QA, widget: "Tex" alone asks for a name and shows the State's own error, and a name alone doesn't let it save (the State's error blocks); an owner saved earlier, with its name cleared and only "CO" left, asks for a name instead of being deleted silently on Save. The changed round 9b test follows AC1 (below). | PASS |
| 2 | The developer's ten `S04-27 AC2: …` widget tests with `FakeAddressLookup` (no request with no user action once the fake turns available, both ways, over a minute; typing ending on the same text asks once, exactly at `lookupPause`, and the answer shows; returning to Street address asks once at `lookupPause`, Name asks nothing; returning to ZIP asks and the list shows under the State and ZIP row; a re-ask "unavailable" again asks nothing by itself, and the next return asks once; after suggestions or no match nothing is asked again; a pause on the same text while the request runs; an owner card, with no box). QA read `AddressSuggester`: a request starts only in `_askIfDue`, which is called when a pause ends (`_paused`; only `userEdited` and `userReturned` start a pause) and when an answer arrives. On an answer, the same query is asked again only when `_userDue` is set, which only `_paused` sets and every ask clears, so an answer can't start another ask of the same query by itself. QA's probes on the suggester itself: after "unavailable", none of these asks anything: the network back, ten minutes, the lookup set to null and back, the lookup replaced by another, "Hide suggestions"; a `find` that throws counts as "unavailable", and one return asks once and shows the answer; with every answer "unavailable", 5 returns make exactly 5 more requests and an hour after them makes none (no loop); four returns within one pause ask once, `lookupPause` after the last; a return while the first request runs asks nothing when it comes back "unavailable" (observation 32); a return on a query not yet asked leaves the typing's own pause alone; no return asks anything with nothing asked yet, with no lookup, or after `close()`; a pause during a re-ask that then gets suggestions asks nothing more. Through the app: Street to State asks, State to ZIP and back doesn't, ZIP to City does; focus into an owner card's fields doesn't ask the physical address again; the app going to the background and back (inactive, hidden, paused, resumed) with the signal back asks nothing, and focus stays in Street address; Save during a return's pause asks nothing after it. | PASS |
| 3 | The developer's `S04-27 AC3: …` unit tests (a State at 2 gives a query and at 3, "Texas" or "T X" none; a ZIP at 10 gives one, at 11 or 12 none; a partly typed ZIP still gives one; spaces around don't count; a combining accent counts as one character; the street, city and blank limits unchanged). QA read `lookupQuery`: the check is `maxLengthError(state, 2)` and `maxLengthError(zip, 10)`, the form's own counting. QA's tests: for every State and ZIP length from 0 to 14, no query exactly when that check fails; a no-break space and a tab around don't count, inner spaces do; a State or ZIP over its limit gives no query whatever the other parts are. A State or ZIP within the lengths that the form can't save ("ZZ", "78643 1234", "ABCDE") is still sent (observation 33; AC3 names only the lengths). | PASS |
| 4 | The developer's three `S04-27 AC4: …` tests (360 x 640 dp, Roboto, a 280 dp keyboard, QA's R8d.1 probe: at the pause's end and on a pick of the first row, Street address's top is unchanged on that frame and after settling, with its focus; with no field focused, City stays where it was, as before). QA read `_focusedFieldAbove`: the correction is skipped only when the primary focus is in an `EditableText` in the same scroll view whose top is above the list's top. QA's new test reaches the case no test did: an owner card's "Street or PO box" focused, below the physical address's list, after "Llan" was typed in City. The list is over 100 dp tall and the form is scrolled further than its height, so without the correction the field would move up by that height. Frame by frame until the list goes at the pause's end, and after settling, the field's top is unchanged and it keeps its focus. | PASS |
| 5 | `git diff --stat a57338e 7d3a700 -- app/test`: no file of S04-3's, D04-5's, D04-7's or D04-8's tests changed (`address_suggestions_test.dart`, `address_suggestions_qa_test.dart`, `address_suggestions_keyboard_test.dart`, `address_suggestions_keyboard_qa_test.dart`, `address_lookup_test.dart`); they pass in the stories' run and the full run. The one test changed is QA's round 9b test, for AC1, named in the handoff (below). No test pinned "no re-ask after unavailable" (QA's `grep` of the address tests agrees), so none changed for AC2. | PASS |

#### The readings checked (S04-27)

1. **A name and only State "CO" saves the owner with no mailing State
   (Q182).** Meets AC1 as written: AC1 asks only that the card count as
   having a value and ask for a name, and S03-29 AC2, unchanged, drops a
   State with no street, city or ZIP. QA's test records what happens:
   the owner is saved with its name and no mailing street, city, State or
   ZIP, so the "CO" typed vanishes on Save, which the story's "so that"
   would rather avoid. That is Q182, open for the owner; not a defect
   here.
2. **"TX" is compared after trimming; "Tex" or "T X" is a value.** Meets
   AC1 ("trimmed, it is neither empty nor 'TX' (in any case)"). Such a
   State also shows its own error ("Use a 2-letter state code, such as
   TX"), so Save stays blocked until it is fixed, a data validation
   (NFR-15). QA's tests pin both.
3. **A return is focus coming into Street, City or the State and ZIP row
   from outside that part.** Meets AC2. "Returns to an address field" is
   read per part: coming from another address field (Street to City) is
   a return, and moving within the State and ZIP row isn't. Each such
   move is a user action and asks at most once (overview design 5.5),
   and only while the current text's last answer was "unavailable".
   Another address's fields are never a return to this one (QA's test
   with an owner card).
4. **A re-asked list shows under the part returned to.** Meets AC2 and
   follows D04-5 (the list under the field with the caret). QA's test:
   returning to City shows the list between City and State.
5. **A pause that ends during an "unavailable" request counts as the
   action for one more ask.** Meets AC2's second bullet ("when the user's
   typing ends on the same text, the query is asked once more"): the
   pause is that action, and only one request follows it (the
   developer's and QA's tests). A return (focus) during a running request
   doesn't count, since at that moment the last lookup hadn't come back
   "unavailable" (QA's test); the next return asks (observation 32).
6. **"Below the list" is read on screen.** Meets AC4, whose example
   (Street address tapped above a list that goes) is about the screen.
   QA's new test shows the other side: a focused field below the list,
   in another address, keeps D04-7's and D04-8's correction and stays
   still.
7. **AC3's characters are counted trimmed.** Meets AC3: they are counted
   as the form counts (`maxLengthError`), which "nothing is sent that the
   form can't save" needs for the lengths. QA's loop test pins it for
   every length from 0 to 14.

#### The changed round 9b test (QA's)

`property_screens_qa_round9b_test.dart`, `QA S03-29 AC1, AC10 (observation
161; S04-27 AC1): …`. **QA accepts the change: it follows AC1.** It pinned
observation 161 (a card with only "CO" showing no error and dropped); it
now expects "Enter the owner's name", Save blocked, and the card dropped
once "Remove owner" is tapped, with a dated note. The same commit also
reformatted that file's `_unclipTop` loop (`dart format`'s line breaks
only; nothing else changed).

### S04-32 The map's messages and the tool bars (retest)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | **D04-10 fixed.** `git show 70ff56f`: `addPhotos` takes an optional `onMessage`, and every message of the flow (a refused or failed camera or gallery, `onPrepared`'s, the intake's and the once-only ones) goes through one `show`, read before the awaits; without it, `ScaffoldMessenger.of(context)` is used as before. The feature sheet passes its `onMessage` (the map's `_showMessage`), read before any await. `grep` finds `addPhotos` called only there and in the entry form, which passes none. Round 5's `QA S04-32 AC1 (D04-10): "2 photos added", from the feature sheet's "Add photos", shows in the Map tab's own messenger, and "Add" sits above it once the sheet closes` now runs and passes; its `(D04-10, today)` test is deleted, and the file's header says so with the date (the diff removes only the `skip` and that test). The developer's five tests in `add_photos_messages_test.dart` pass (a refused camera; "1 photo added" with a once-only message; "2 photos added" for photos prepared after the sheet closed; the entry form's refused camera and its gallery-copy message still in the app's messenger, over the form, with the Map tab in the tree). QA's round 7 tests, from the feature sheet: a refused gallery, no camera, a failing camera and a failing gallery each show in the Map tab's messenger only, and once the sheet closes "Add" sits above them; the intake's own message with "1 photo added" and the location notice is one message there; photos refused after their sheet closed (the feature filled meanwhile) say so there with "Add" above it, the count back to 0 and both files discarded; "2 photos added" replaces a message already showing in the Map tab, and "Add" can be tapped while it shows. The other AC1 tests (`S04-32 AC1: …`, QA's round 5 observation test, the Q142 test) pass again. | PASS |
| 2 | Unchanged by the fix (`70ff56f` touches neither `map_screen.dart` nor `drawing_bar.dart`). The developer's 12 `S04-32 AC2: …` tests and QA's round 5 AC2 tests pass again. | PASS |
| 3 | Unchanged by the fix. S03-32 AC6's, D03-111's and D03-140's overlay tests and QA's round 5 D03-140 tests pass in the full run. | PASS |
| 4 | Checklist item 112's Q142 check, with the developer's five phone steps. No device here. | Needs device |

#### The fix and S04-26

`git show 70ff56f -- app/lib/features/map/feature_sheet.dart` adds 4
lines: the `onMessage` read and its pass to `addPhotos`. S04-26's
preparing count (`reserved: features.photosPreparing(featureId)`, and
`onPicked` starting the preparation), `onPrepared` with its own `finally`
(`preparation?.end()`), and the outer `finally` are unchanged. QA's round
7 refusal test checks that the count is 0 after a refusal for a closed
sheet, and S04-26's tests (`feature_photos_preparing_test.dart`, QA's
round 4 tests) pass in the full run. A message of the flow shown while
the sheet is open now waits under it in the Map tab's messenger, as
"Entry saved" does (S04-32 reading 3, observation 20).

### QA's flaky round 5 test, made robust

`save_imagery_round5_qa_test.dart`, `QA S04-24 AC2 AC6: the connection
drops after 5 tiles …`, timed out once in a full run on a loaded machine.
Its `runUntil` waited on the real store's file I/O (a 10 ms `runAsync`
window, then a frame) for at most 400 rounds, about 4 s of wall-clock
time. QA changed only that helper and the test's timeout:

- `runUntil` now loops until its condition holds or 3 minutes of
  wall-clock time (a `Stopwatch`) have passed, and its failure says how
  long it waited. It still checks the condition after every frame and
  returns on the first frame it holds, so each assertion after it (25 or
  26 requests, the stop line, no snackbar, no "Stop", the save button in
  the first frames after the stop, exactly the missing tiles asked
  again) sees the same state as before. Nothing is loosened.
- The test has `timeout: Timeout(Duration(minutes: 12))`, room for its
  three waits at the limit, so the runner's own timeout can't cut a slow
  but passing run short.

It passes alone (8 s) and in the full run below. The same helper in round
14b's test (`save_imagery_round14b_qa_test.dart`) has the same 400-round
limit and hasn't failed; QA left it as it is (observation 34).

### Review of the code against CLAUDE.md and the decisions (round 7)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `ownerStateIsValue`, `ownerCardHasValue`, `maxLookupStateLength` and `maxLookupZipLength` are pure Dart in `core/domain/`. `layers_test.dart` and the domain checks pass. |
| No feature imports another (D10) | `address_suggestions.dart` and `owner_cards.dart` stay in `features/properties/`; `addPhotos` stays in `core/widgets/`, with a plain `ValueChanged<String>`. |
| Offline first, no surprise network use (D23, NFR-7) | A lookup starts only after a user's pause or return; never by a timer, the network or an answer (QA's probes). |
| Rules advise, validations block (NFR-15) | The new block is a data validation (a required Name when the card has a value). Save never waits on a lookup (QA's test). |
| Secrets, packages, schema | None added or changed; codegen is up to date. |
| American spelling (O34) | QA's tests, the report and the sprint notes pass the spelling guard. |
| Dead code | None found. `_show` in `add_photos_sheet.dart` now takes a callback and serves both paths. In `AddressSuggester`, `_userDue` can stay set when a pause ends with no lookup (`_askIfDue` returns before clearing it); harmless, since only the next pause, which sets it anyway, or an answer to a request started by one, can ask. |
| Obvious bugs | None found. `_AddressSuggestionsSlotState.didUpdateWidget` doesn't reset `_hadFocus` when the suggester changes; no caller swaps it. |

### Defects (round 7)

None. D04-10 is fixed.

### Observations (round 7; not defects)

Numbered on from round 6.

32. **A return while the request is still running doesn't ask again**
    (S04-27 reading 5; low, for the analyst). If the user leaves the
    address and comes back while its first request runs, and that request
    then comes back "unavailable", nothing is asked until the next return
    or typing. A pause that ends meanwhile does count. Both meet AC2 (at
    the return, the last lookup hadn't come back "unavailable"). QA's
    tests pin it.
33. **The query is still sent for a State or ZIP the form can't save**
    (S04-27 AC3; for the analyst). AC3's limits are lengths only, so "ZZ"
    (not a state code) or "78643 1234" (a ZIP with a space) gives a query,
    though the form's own errors block Save. The lookup then finds
    nothing or ignores the part; nothing breaks. A format check could
    join AC3 for the State; a ZIP being typed must still be sent, so not
    for the ZIP. QA's `… (observation 33, today)` test pins it.
34. **Round 14b's imagery test has the same wall-clock limit** (QA's own
    test; low). `save_imagery_round14b_qa_test.dart`'s `runUntil` still
    waits at most 400 rounds of 10 ms. It hasn't failed, but it could on
    a loaded machine, as round 5's did; the same change would fit it.

### Sprint 4 (v0.4.0) status after round 7

- S04-27: **Done.** AC1 to AC5 pass. Q182 (an owner saved with no mailing
  State) stays open for the owner.
- S04-32: **Done.** D04-10 is fixed; AC1 to AC3 pass; AC4 needs a phone.
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-28, S04-29, S04-30, S04-31:
  Done (rounds 2 to 6), unchanged.

## Round 8: S04-37

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 4089f43` ("Merge S04-37 into
sprint-04", which follows `1bfafb6`, "Merge QA round 7 (S04-27, S04-32
retest) into sprint-04"; the developer's commit is `6616342`, "S04-37:
Show an accuracy too large to show as none"). The owner was away; a
developer was building S04-36 alongside, in another worktree. S04-37 was
added by the triage of 2026-12-04 from observation 14 (round 3).

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-37 An accuracy too large to show is shown as none | 5 | 5 | 0 | 0 | Done |

### Results of analyze and test (round 8)

Run from `app/` after `git reset --hard 4089f43`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty before QA's tests (codegen is up to date); then only QA's five new test files and the two changed tests below |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6606 passed, 12 skipped, 0 failed (33:15, on a machine shared with another agent's runs), the round 14b imagery test and both scans among them. Without QA's round 8 tests that is 6573 passed (round 7's 6522 and the developer's 51). The skips are round 7's 12. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 33 tests in five new files, all running (no defect, so no skip),
and changed two tests (below). No production code or fixture was
changed.

- `app/test/core/domain/map/shown_accuracy_round8_qa_test.dart`: 10 unit
  tests (the edges at every text, the status from the stored value, and
  a second scan of `lib/` with its probes).
- `app/test/core/data/shown_accuracy_restore_round8_qa_test.dart`: 4 unit
  tests on a database (a real backup and restore; what SQLite can hold).
- `app/test/features/log/shown_accuracy_round8_qa_test.dart`: 6 widget
  tests (the Entry screen and the photo viewer).
- `app/test/features/map/shown_accuracy_round8_qa_test.dart`: 9 widget
  tests (the drawing bar, Move and the feature form).
- `app/test/features/properties/shown_accuracy_round8_qa_test.dart`: 4
  widget tests (the map point row).

The story's own files, run together before the full run, all pass with
no skip (75 tests): `test/core/domain/map/shown_accuracy_test.dart` 22,
`test/core/domain/map/map_position_round3_qa_test.dart` 24,
`test/features/log/shown_accuracy_test.dart` 8,
`test/features/map/shown_accuracy_test.dart` 16 and
`test/features/properties/shown_accuracy_test.dart` 5. QA's five files
pass on their own (33).

### What the story changed

`git diff 1bfafb6 4089f43 -- app/lib app/test app/pubspec.yaml
app/pubspec.lock`: eight `lib/` files, four new test files and QA's
round 3 file; no package, no schema, no fixture. `shownAccuracyMeters`
sits beside `maxReadAccuracyMeters` in `core/domain/map/feature_form.dart`
(pure Dart): null for null, a non-finite value, one under 0 or one over
100,000, else the value. `readAccuracyMeters` is now
`shownAccuracyMeters(double.tryParse(text ?? ''))`, the same checks in
the same order as before. `accuracyLabel`, `roughPositionWarning`,
`drawingRoughPositionWarning` and `moveRoughPositionWarning` take a
`double?` and apply it first; `loggedSiteLine` and `photoLocation` leave
the accuracy out when it gives null. The drawing bar, Move and the
feature form pass their accuracy straight in; the map point row asks for
the label only for a rough fix (over 100 ft). `location_service.dart`,
`LoggedFix`, `loggedSiteStatus`, the tables and their checks are
unchanged.

### S04-37 An accuracy too large to show is shown as none

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | QA read the function: `meters == null \|\| !meters.isFinite \|\| meters < 0 \|\| meters > maxReadAccuracyMeters ? null : meters`. The developer's `S04-37 AC1: …` tests (0, -0.0, 1e-300, 8, 30.48, 99,999.999 and 100,000 kept; 100,000.001 and 16 values over the limit, NaN, the infinities and negatives null; `readAccuracyMeters` equal to it for 14 texts and null). QA, unit: exactly 100,000 and the double just below it are kept, the next double above 100,000 (100,000.0000000000146) is not; -0.0, the smallest subnormal (5e-324), the largest subnormal and the smallest normal double are kept, and -0.0 is given back as -0.0. S04-30 AC3's tests are unchanged (the diff touches only round 3's observation 14 group) and pass: QA's round 3 file in the story run, and the developer's and QA's rounds 1 and 3 files (`map_position_test.dart`, `map_position_qa_test.dart`, `map_position_round3_qa_test.dart`, unit and widget) in the full run. | PASS |
| 2 | The developer's widget tests: an entry inside the boundary with `logged_accuracy_m` written as 1e308, 1e300 or 3.4e38 opens the Entry screen with no exception, "Logged at 30.75102, -98.67541. That's too rough to show it was on site.", no chip, and the row keeps its value; 100,000 shows as today. Unit: the same line for the three values, with `loggedSiteStatus` giving too rough from the stored value. QA, widget: a stored infinity and the next double above 100,000 give the same line, no " ft" and no "Infinity" anywhere, and the row keeps its value; a stored 5e-324 is on site with the chip and "accurate to about 0 ft". QA, unit: over the limit and infinity are too rough, -0.0 and 5e-324 on site (the status reads the stored value). QA, through a real backup and restore (below): the restored rows hold 1e308, 3.4e38 and infinity exactly, and the line built from them as `watchLoggedSite` builds it has no accuracy. | PASS |
| 3 | The developer's widget tests: a photo with `location_accuracy_m` written as 1e308, 1e300 or 3.4e38 reads "30.75102, -98.67541 · From the phone's GPS" in the viewer, with no exception and the row unchanged; 100,000 shows as today. Unit: the same for 1e308, 1e300, 3.4e38, NaN and -1. QA, widget: a stored infinity and the next double above 100,000 read the same; 5e-324 reads "…, accurate to about 0 ft". QA, restore: the restored photo rows keep their values and `photoLocation(photoItemOf(row, null).position)`, the photo section's own mapping, reads "From the phone's GPS". | PASS |
| 4 | The developer's widget tests with 100,000.001, 3.4e38, 1e300 and 1e308: "Add my position" adds the point with no `drawing-accuracy`, no warning and no " ft"; Move's "Use my location" asks "Move Feeder 4 here?" with no `move-accuracy` or `move-warning` and moves the point; the feature form given the value (and through "Point at my location" with 1e308) shows the point, no `feature-accuracy` and no `FieldWarning`; the map point row stores the point, shows no `map-point-accuracy` and no `FieldWarning`. At 100,000 each shows "Accurate to about 328,084 ft" and its warning. Unit: the label and the three warnings are null for 16 values and for null, and show 160 ft and 328,084 ft as today. QA, widget: the next double above 100,000 at the drawing bar, Move and the form shows no line and no warning; -0.0 and 5e-324 show "Accurate to about 0 ft" and no warning in all three; the map point row with the next double above 100,000, an infinity or -0.0 stores the point with no warning, and 30.49 m still warns "Accurate to about 100 ft". | PASS |
| 5 | QA's two round 3 tests are changed as AC5 asks, with a dated note naming v0.4.0 observation 14 and both old names (below). `git diff 1bfafb6 4089f43 -- app/test` changes no other existing test. Nothing stored changes: no repository, table, check or migration changed; the developer's widget tests read each row back unchanged after showing it; QA's restore test compares every row of every table before and after the lines are built (equal), and its widget tests read the row back. | PASS |

#### The readings checked (S04-37)

1. **`accuracyFeet` keeps its signature and checks nothing; every caller
   applies `shownAccuracyMeters` first.** Accepted. AC1 asks that S04-30
   AC3's tests pass unchanged, and QA's round 3 AC3 test calls
   `accuracyFeet(meters).replaceAll(…)`, which a `String?` would break.
   QA read the six callers: each passes `shown`, the function's result,
   never the raw value. The guard is the developer's scan (next section).
2. **The map point row over the limit shows no warning, and the point is
   still stored.** Accepted. The row has no accuracy line of its own: its
   one accuracy text is the rough-fix warning, and S03-9's choice 3 (no
   accuracy) shows none. Rules advise, nothing blocks (NFR-15): the
   developer's and QA's tests read the stored point back. The fix's
   accuracy is kept only in the row's state (`_fixAccuracy`), never
   stored.
3. **The feature form is guarded though only the route reaches it.**
   Accepted; both of the developer's form tests and QA's three pass.
4. **NaN, infinities and negatives only in unit tests.** QA checked what
   SQLite can hold (below): infinity can be stored, so QA added widget
   tests with a stored infinity (Entry screen, viewer) and an infinite fix
   (map point row). All show as none.
5. **-0.0 is kept and shows as "0 ft".** Accepted: -0.0 is 0 (not under
   0), as `readAccuracyMeters` already read it. `(-0.0 * 3.28084).round()`
   is the integer 0, so no text shows "-0" (QA's unit and widget tests).
   A stored -0.0 comes back from SQLite as 0.0.

#### The scan of `lib/` (the developer's guard)

`S04-37: the functions that call accuracyFeet are the ones listed here,
and only accuracyFeet turns an accuracy into feet` parses every `.dart`
file in `lib/` but `*.g.dart` (`parseString`, no resolving), finds each
call or tear-off of `accuracyFeet`, and names it by the innermost function
or method it is in; the set must equal the six listed texts. It also
pins the readers of `feetPerMeter` to `accuracyFeet` and `lengthLabel`.
Each listed text then gets 16 values it mustn't show.

- **Would a new caller be caught? Yes, for every way QA tried.** In a
  scratch copy of `app/` (outside the worktree; nothing was written to
  `lib/`), QA added callers and ran the developer's test. A new function,
  a call through an import prefix (`ff.accuracyFeet`), a tear-off in a
  top-level variable and in a function, a constructor's initializer
  (named "(top level)"), and a local function inside a widget's `build`
  each changed the set and failed the test.
- **What it can't see** (observation 35). A member with the same name as
  a listed one in the same file (an extension getter `accuracyLabel` in
  `feature_form.dart`) gives the same key, so the set doesn't change. A
  second, unguarded call inside a listed function doesn't change the set
  either, though the 16-value test caught QA's probe (a raw call in
  `loggedSiteLine`'s on-site line). Feet made without `accuracyFeet` (a
  literal 3.28084, or `lengthLabel(accuracy)`) pass both assertions. All
  three passed the scan in the scratch copy.
- **QA's second scan closes those for today's code**
  (`shown_accuracy_round8_qa_test.dart`, one parse of `lib/` in
  `setUpAll`). It names a node by its class, mixin, enum or extension and
  its outermost member, so the getter above is a new caller; it pins every
  " ft" or "feet" text in `lib/` to the six texts and `lengthLabel`, every
  feet-per-meter factor (3.28084 or 0.3048, however rounded) to
  `feetPerMeter`, and the four uses of `lengthLabel` (a line's measure,
  the drawing bar, the shape edit bar and the form's Size, each given a
  length). A probe test runs the scan on snippets (a new function, a
  tear-off, a constructor, a prefixed call in a local function, the
  same-named getter, a literal factor and `lengthLabel` of an accuracy)
  and checks each is found.
- **Does it run reliably?** It took 5 s on its own (two parses of `lib/`,
  most of it `symbol_library_data.dart`, 138 KB) and passed in the full
  run. It had the default 30 s timeout, which a loaded machine could
  reach; QA gave it 5 minutes, as the write-path scans have (observation
  36). QA's scan has the same. Both read `lib/` relative to the working
  directory, as `flutter test` sets it to `app/`.
- **Within D03-50's approval? Yes.** `analyzer` is a dev dependency
  (`dev_dependencies` in `pubspec.yaml`), published by `tools.dart.dev`,
  which CLAUDE.md's package policy lets the team add without asking, and
  `lib/` doesn't import it (`grep` finds none). Two earlier QA scans use
  it the same way (`derived_owners_scan_qa_round9b_test.dart`,
  `symbol_choices_parameters_qa_test.dart`). CLAUDE.md's row names only
  the write-path scan (observation 37).

#### The changed round 3 tests (QA's)

`map_position_round3_qa_test.dart`, group "QA S04-30 observation 14
(round 3)". **QA accepts the change: it follows AC5 and doesn't weaken
the tests.**

- AC5 asks for exactly this: the two tests named, changed to AC2 to AC4's
  behavior, with a dated note naming v0.4.0 observation 14. The note
  (2026-12-04) gives both old names. Their names said "today … still
  throws" and "today … show", which would be false of the new behavior,
  so the rename is needed.
- The float test keeps its three `returnsNormally` checks and adds that
  the label and both warnings are null at 3.4e38: stronger than before,
  which let a 19-digit number through.
- The 1e308 test pinned the defect (three `throwsUnsupportedError`). It
  now asserts the drawing's and Move's warnings are null, the restored
  entry's whole line, and adds a restored photo's line. Each assertion is
  an exact value, so a regression to throwing or to showing feet fails
  it. `accuracyLabel(1e308)` isn't in it, but the developer's and QA's
  unit tests check it.

#### Stored values (D6) and what SQLite can hold

QA's restore test uses S03-26's real service on databases in files: a
source app with five entries and five photos whose accuracies are written
as 1e308, 3.4e38, infinity, -0.0 and 5e-324, exported to a zip and
restored into a second app. Every row of every table in the target equals
the source's; the entry and photo values come back exactly (-0.0 as 0.0,
the same number); the Entry screen's line and the viewer's line built from
the restored rows show no accuracy for the three over the limit and
"0 ft" for the other two; and every row is unchanged after.

What the two columns can hold (QA's tests on an in-memory database):

- **Infinity: yes.** Bound as a double or written as the SQL literal
  `9e999`, it is stored and read back as infinity in both columns (the
  checks are only `>= 0`). A hand-edited backup can carry it, and it
  shows as none (above).
- **-Infinity and any negative: no.** The columns' checks refuse them.
- **NaN: no.** SQLite binds NaN as NULL. For an entry, that breaks the
  "position and accuracy both or neither" check, so the update is
  refused; for a photo it is stored as no accuracy, and the viewer reads
  "From the phone's GPS".

### The round 14b imagery test, made robust

`save_imagery_round14b_qa_test.dart`, `QA S03-28 AC4 (D03-180): a save
that can't write zoom 16: …` (round 7's observation 34). QA changed only
its wait, as round 7 changed round 5's:

- `runUntil` now loops until its condition holds or 3 minutes of
  wall-clock time (a `Stopwatch`) have passed, instead of at most 400
  rounds of 10 ms, and its failure says how long it waited. It still
  checks the condition after every frame and returns on the first frame
  it holds, so the five waits and every assertion after them (12 of 21,
  14 requests, 1.2 MB, the storage message, no "Imagery saved", 1,200,000
  bytes, no message left) see the same state as before.
- The test has `timeout: Timeout(Duration(minutes: 18))`, room for its
  five waits at the limit.

It passes alone and in the full run.

### Review of the code against CLAUDE.md and the decisions (round 8)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `shownAccuracyMeters` and the changed texts are pure Dart in `core/domain/`; `logged_site.dart` and `photo_location.dart` import only `feature_form.dart` from it. `layers_test.dart` and the domain checks pass. |
| Stored names and values never change (D6) | No table, check, migration or repository changed; QA's restore test and the widget tests read the rows back unchanged. |
| Rules advise, validations block (NFR-15) | An accuracy over the limit is shown as none, never refused: the point is added, moved or stored (the developer's and QA's tests). |
| Offline, secrets, packages | Nothing needs the network; no secret; no new package; `analyzer` stays a dev dependency; codegen is up to date. |
| American spelling (O34) | QA's tests, the report and the sprint note pass the spelling guard. |
| Dead code | None. The callers' own `accuracy == null ? null : …` checks moved into the texts; `accuracyFeet` keeps its six callers. |
| Obvious bugs | None found. The map point row compares `fixAccuracy > roughPositionMeters` before the label; a NaN or an infinity there gives no label either way. |

### Defects (round 8)

None.

### Observations (round 8; not defects)

Numbered on from round 7.

35. **The developer's scan has three blind spots** (low; QA's own scan
    covers them today). A member named like a listed text in the same
    file, a second unguarded call inside a listed text (the value tests
    catch it on the paths they reach), and feet made without
    `accuracyFeet` (a literal factor, or `lengthLabel` given an
    accuracy). QA's round 8 scan pins each, with probes.
36. **The developer's scan had the default 30 s timeout** (low; fixed in
    QA's tests). Two parses of `lib/` took 5 s on an idle machine; QA
    gave the test 5 minutes, as the write-path scans have, and changed
    nothing it checks. One shared parse would halve its time.
37. **CLAUDE.md's `analyzer` row names only the write-path scan** (for
    the main session; low). It is now used by four test scans, all
    dev-only and within the package policy (`tools.dart.dev`). The row
    could read "Source scans in tests (dev only; D03-50, S04-37)".

### Sprint 4 (v0.4.0) status after round 8

- S04-37: **Done.** AC1 to AC5 pass. Observation 14 is closed: every
  accuracy shown in feet goes through `shownAccuracyMeters`, and stored
  values are unchanged.
- S04-27, S04-32: Done (round 7), unchanged.
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-28, S04-29, S04-30, S04-31:
  Done (rounds 2 to 6), unchanged.

## Round 9: S04-36

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard fa14b1f` ("Merge S04-36 into
sprint-04", which follows `4089f43`, "Merge S04-37 into sprint-04"; the
developer's commit is `720d610`, built on `52722a4`). The owner was away
(on a flight); QA round 8 (S04-37) ran alongside in another worktree, and a
developer was building S04-38 (map filters). QA touched none of their
files and no file under `app/lib/`.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-36 Photos saved after their feature is deleted go with it | 5 | 4 | 1 (AC4: D04-11) | 0 | Failed QA |

### Results of analyze and test (round 9)

Run from `app/` after `git reset --hard fa14b1f`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6619 passed, 14 skipped, 0 failed (34:57, on a machine shared with the other agents' runs). Without QA's round 9 tests that is 6595 passed and 12 skipped; the 2 new skips are D04-11's. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) and the story's files passed again after the report and the sprint file were written (76 passed, 2 skipped; the guard alone 11 passed) |

QA added 26 tests in two new files: 24 run and pass, and 2 are skipped
for D04-11 (each fails when unskipped: a snackbar shows). No production
code, fixture or existing test was changed.

- `app/test/core/data/feature_photos_deleted_with_round9_qa_test.dart`:
  16 tests on `FeatureService`, `PhotoRepository`, the change sink, the
  `changes` table and a real backup and restore (AC1, AC2, AC4, readings
  1, 2 and 4).
- `app/test/features/map/feature_photos_deleted_with_round9_qa_test.dart`:
  10 widget tests through the Map tab and the feature sheet (AC3, AC4,
  reading 3), 2 of them skipped for D04-11.

The story's own files pass in the full run and again in a run of their
own afterwards: the developer's two `feature_photos_deleted_with_test.dart`
files (12 unit, 10 widget), the two changed round 4 files and QA's two
round 9 files.

### What the story changed

`git diff 4089f43 fa14b1f -- app/lib`: three files; no schema, stored
name or value, text, route or package change.

- `photo_repository.dart`: `addAll` takes an optional `deletedAt:`. With
  it, `_onTarget(deletedWith:)` reads the target's photos that aren't
  deleted and those deleted at that time; the limit counts them and the
  new photos are numbered after the last of them; each new row is
  inserted through `writer.insert`, then `writer.update` sets
  `deleted_at` to that time, in the same transaction. Without it nothing
  changes (the row block is only re-indented).
- `feature_service.dart`: `addPhotos` reads the feature with
  `getFeature` (deleted or not) inside a `db.transaction` around
  `addAll` and passes its `deletedAt`; the preparation still ends in the
  `finally`.
- `feature_sheet.dart`: `onPrepared` returns no message when any stored
  row has `deletedAt`; `_delete` gives `deletedWithText` the saved photos
  plus `_preparing` (the service's count), with `anyInGallery` from the
  saved photos only.

`grep` of `lib/`: `deletedAt:` reaches `addAll` only from
`FeatureService.addPhotos`. The other callers, `EntryService.add` (a new
entry) and `applyChanges` (the entry form's Save), pass none, so S03-15
AC8 is unchanged for entries (QA's tests). The tests changed: the
developer's two new files and QA's two round 4 tests (below);
S03-17's and S04-26's own tests are unchanged
(`git diff --stat 52722a4 720d610 -- app/test`: four files).

### S04-36 Photos saved after their feature is deleted go with it

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | The developer's `S04-36 AC1: …` unit tests (stored with the feature's `deleted_at`, numbered 4 and 5 after 3; after every photo deleted with it but not one deleted earlier; 1 and 2 with none; `restoreDeletedWith` brings them back after the others in pick order; one transaction; recorded as inserts; a delete and a save at once, both orders). QA read the change: the feature is read in the same transaction as the write, and drift runs one transaction at a time, so a delete commits wholly before or after the save. QA, unit: live rows the old behavior wrote on the deleted feature are counted (3 deleted with it and 2 old live rows at 1 and 2: the new ones are 4 and 5, and once restored no other photo holds 4 or 5); a photo deleted earlier on its own stays deleted after the restore, and the others show 1 to 5 with no gap; a feature deleted, restored and deleted again: the photos go with the second delete, after its photos; `deleted_at` is the feature's to the millisecond (deleted on Dec 31 at 23:59:59.987, saved on Jan 1), the rows' `created_at` and `updated_at` are the save's, and the feature row isn't written; a feature that doesn't exist is refused as before ("No such target") and the count goes to 0; **three saves of 2 and a delete started together**, the delete first or after the first save: all 7 photos end with the feature's `deleted_at`, positions 1 to 7, none twice, the count at 0; a save refused by the limit while a delete runs writes nothing, and the delete takes every photo. The limit (reading 2): 15 deleted with the feature and 3 old live rows take 2 more (16 and 17) and refuse 3; 20 photos less one deleted on its own take 1 more, not 2, and 20 show after the restore. | PASS |
| 2 | The developer's two `S04-36 AC2: …` tests (a live feature as before; `addAll` alone writes a live row to a deleted feature, numbered from the photos that show). QA: an entry deleted with its photos, then the form's Save (`applyChanges`): the new photo is live, at 1, "Include in report" on; `addAll` on a deleted entry writes a live row at 1. QA's "Delete canceled" widget test: the photos are live and "2 photos added" shows, as before. | PASS |
| 3 | The developer's six `S04-36 AC3: …` widget tests (5 with 2 being prepared from this sheet and from a sheet closed meanwhile; 3 with none; 2 with none saved; the gallery line with saved camera photos, and none for a camera photo being prepared). QA, widget: 3 saved and 3 being prepared, of which 1 then fails: the dialog says 6 (the photos being prepared at the tap), and after Delete 5 rows share the feature's `deleted_at`, 1 to 5 (observation 38); none saved and 1 being prepared: "Its 1 photo is deleted with it."; 3 saved, 2 from a closed sheet and 1 from the sheet opened again: "Its 6 photos are deleted with it.", and all 6 share its `deleted_at`, 1 to 6; photos that finish while the dialog is open are saved live with "2 photos added", and Delete then takes all 5 with one `deleted_at`. | PASS |
| 4 | **D04-11 (minor).** The developer's two `S04-36 AC4: …` widget tests pass (no message, rows stored deleted, none live, the count at 0, no file discarded), as do QA's for gallery photos (the intake's own "c.jpg couldn't be added." still shows, about a photo that wasn't stored) and the location-off notice (about the phone). QA's unit test: the property's photo storage counts none of them (count, bytes, queued). But for a **camera photo**, the once-only gallery messages are about the stored photo itself and say it was added: with its gallery copy refused, "The photo was added, but it wasn't saved to the phone's gallery because storage access is off for Wildlife Plan Tracker. Allow it in Android Settings to keep a copy there." shows after the feature is gone; with it failed, "The photo was added, but it couldn't be saved to the phone's gallery. It's kept in the app." AC4 says "nor any other message about them shows". QA's `(D04-11, today)` tests pin this; the two `(D04-11)` tests are skipped. | FAIL |
| 5 | QA's two round 4 tests changed as AC5 asks (below). The developer's `S04-36 AC5: …` tests: unit, a deleted feature whose restore would pass 20 is refused as the limit, writing nothing, and a failing save throws as before, both with the count at 0; widget, the refusal shows "A map feature can have up to 20 photos, so 2 weren't added." and discards both files, and a save that fails shows "The photo couldn't be added. Try again." and discards both. S04-26's own tests and QA's other round 4 tests pass in the full run. | PASS |

#### QA's two round 4 tests, as the developer changed them

`QA S04-26 AC5: a feature deleted while its photos are being prepared: …`
in `app/test/core/data/feature_photos_preparing_round4_qa_test.dart`
(unit) and `app/test/features/map/feature_photos_preparing_round4_qa_test.dart`
(widget). **QA accepts both: they follow AC1 and AC4 and are stronger,
not weaker.**

- Each has a dated comment ("Changed on 2026-12-04 by S04-36 (AC5,
  v0.4.0 observation 15)") and its name says "since S04-36" instead of
  "today", as AC5 asks.
- Every check of the old version is kept (the count unchanged by the
  delete, 0 after the save, no exception, nothing left counted). Only the
  observation-15 lines changed: the unit test expected 2 live rows and now
  expects none live and every row at the feature's `deleted_at`; the
  widget test expected 2 live rows and "2 photos added" and now expects 0
  live, 5 rows all at the feature's `deleted_at`, no "2 photos added" and
  no snackbar at all.
- The unit file's `_FailingPhotos.addAll` override only gains the new
  `deletedAt:` parameter, which the override needs to compile.

#### The readings checked (S04-36)

1. **"Numbered after every photo deleted with it" counts the photos
   deleted at the feature's time and any live rows on it; not a photo
   deleted earlier on its own.** Meets AC1. Its purpose is "so no two of
   its photos share a position", and the photos that show together after
   a restore are exactly those two groups; a photo deleted on its own
   doesn't come back with the feature (`restoreDeletedWith` matches the
   feature's time only). QA's tests pin all three groups. Old live rows
   keep the positions they were given (1, 2, … beside the deleted ones),
   as the notes say ("no repair"); only the new photos are numbered clear
   of them (observation 39).
2. **The 20-photo limit still applies and counts the photos that would
   show after a restore.** Meets AC1 and AC5. "Nothing is refused" is
   about the feature being deleted, and AC5 itself names "a refusal" that
   behaves as today; the limit is a data validation (NFR-15), and
   counting what a restore brings back keeps a restored feature at 20 or
   fewer. QA agrees that only another writer can reach it: the sheet's
   pick reserves room for photos being prepared, and a delete adds no
   photos.
3. **AC4: only "2 photos added" is dropped; the intake's messages and the
   once-only phone messages still show.** Partly meets AC4. The intake's
   messages ("A.jpg couldn't be added.", repeats, over the limit) are
   about photos that weren't stored, and the location-off notice is about
   the phone; they still show, and AC4 doesn't forbid them. But the two
   gallery messages (refused, failed) come only from a camera photo, are
   about that photo, and open with "The photo was added": they are "other
   messages about them". That is **D04-11**. As the developer notes, a
   fix needs `onPrepared` to be able to drop them, so it touches
   `core/widgets/add_photos_sheet.dart` (or the sheet passes the result's
   flags through); the location-off notice can stay.
4. **Insert, then `writer.update` sets `deleted_at`, in one transaction.**
   Acceptable for D3 and the change log. Read in `row_writer.dart` and
   tested with a recording sink: each row reaches the `ChangeSink` as an
   `insert` (with `deleted_at` null), then, because `deleted_at` goes
   from null to a time, as a **`delete`** (not an `update`, as the
   handoff says), with `before` `{deleted_at: null}` and `after` the
   feature's time, both stamped with the save's time, row by row, in the
   save's transaction; nothing outside it sees the live row (the
   feature's photo list never shows it). That is the same shape as a
   photo added and then deleted, and the end state is what D3 asks: the
   row shares the feature's `deleted_at`, so a restore matches it.
   `photos` keeps no history (`TableSpec` has no `history` or
   `historyColumns`), so `ChangeRecorder` writes no `changes` row and
   `changes.seq` doesn't move (QA's test). A sync sink (not built) will
   get two changes per row, in order, inside one transaction; whether it
   folds them is the sync design's choice (the foundations review leaves
   the wire format to it). The row's `updated_at` (the save) is later than
   its `deleted_at` (the feature's), which nothing in `lib/` compares.
   `RowWriter.insert` refusing `deleted_at` is kept, which QA prefers to
   loosening the write path for one caller.

#### The other probes

- **A delete and a save racing, both orders.** The developer's tests and
  QA's (three saves and a delete, the delete first or second; a refused
  save during a delete): every photo ends with the feature's
  `deleted_at`, positions unique. A delete that commits while a save
  waits takes the saved photos through `softDeleteForFeature`; a save
  after the delete stores them deleted.
- **A restore of the feature afterwards.** There is no feature restore in
  the app yet (no Undo after "Delete", no Recently deleted; `grep` finds
  `restoreDeletedWith` called only by `EntryService.restore`). QA's
  tests restore the feature row and call `restoreDeletedWith(featureId:)`
  as a restore will: the photos come back after the others, numbered 1
  to n with no gap, a photo deleted on its own earlier stays deleted, and
  after a second delete only the second delete's photos match.
- **A backup and restore.** QA's test with the real `BackupService`, a
  database in a file and the zip: the `photos` rows of a feature holding
  3 photos deleted with it and 2 stored deleted come through value for
  value; none shows there; `restoreDeletedWith` there brings back all 5,
  1 to 5.
- **The delete dialog's count with photos being prepared, some then
  failing.** The count is taken when Delete is tapped, so a photo that
  then fails was counted but isn't stored (observation 38); one that
  finishes while the dialog is open is saved live and then deleted with
  the feature.
- **The entry form and `applyChanges`.** Unchanged (`git diff` and QA's
  tests above).

### Review of the code against CLAUDE.md and the decisions (round 9)

| Rule | Finding |
| --- | --- |
| The domain stays pure | No domain file changed. |
| No feature imports another (D10) | `feature_sheet.dart` adds no import. |
| One write path (D5) | Every photo row is written through `writer.insert` and `writer.update`; `file_states` (local) directly, as before. The write-path scan passes in the full run. |
| Shared rows are never hard-deleted (D3) | The photos are stored with the feature's own `deleted_at`, so a restore takes them back with it. |
| Rules advise, validations block (NFR-15) | Unchanged: the 20-photo limit is still a data validation; a deleted feature is never refused for being deleted (O18, Q110). |
| Stored names never change (D6) | No schema, column, stored value, setting key or backup content changed. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| American spelling (O34) | QA's tests and this report pass the spelling guard. |
| Dead code | None. `_liveOn` is still used (`softDelete`, the default path). |
| Obvious bugs | None beyond D04-11. `stored.any((row) => row.deletedAt != null)` is right, since every row of one save shares the feature's `deleted_at`. |

### Defects (round 9)

Numbered on from round 7 (renumbered by the main session from D04-21).

- **D04-11** (S04-36 AC4; minor). **Fixed** (developer, 2026-12-04,
  `5cd6553`; verified in round 11 on `3a685c2`). A camera photo stored
  deleted with its feature still gets a message saying it was added.
  - Steps: on a feature's sheet, "Add photos", "Take photo", with the
    gallery copy refused (storage access off, Android 7 to 10) or
    failing; while the photo is being prepared, tap Delete and confirm.
  - Expected (AC4): when it finishes, no message about it shows.
  - Actual: "The photo was added, but it wasn't saved to the phone's
    gallery because storage access is off for Wildlife Plan Tracker.
    Allow it in Android Settings to keep a copy there." (refused) or "The
    photo was added, but it couldn't be saved to the phone's gallery.
    It's kept in the app." (failed) shows over the map, after the
    feature is gone. The row is stored deleted, as AC1 asks.
  - Tests: `QA S04-36 AC4 (D04-11): a camera photo stored deleted with
    its feature, its gallery copy refused: no message about it shows`
    and `… failed: …` (skipped; each fails when unskipped), and the two
    `QA S04-36 AC4 (D04-11, today): …` tests, in
    `app/test/features/map/feature_photos_deleted_with_round9_qa_test.dart`.
  - Note: `onPrepared` can only add messages before the intake's and the
    once-only ones (`addPhotos` in `core/widgets/add_photos_sheet.dart`
    joins them), so the fix touches that flow. The location-off notice
    is about the phone and can stay (QA's reading-3 test pins it).

### Observations (round 9; not defects)

Numbered on from round 8 (renumbered by the main session from 45 to 47).

38. **The delete dialog counts photos that then fail** (S04-36 AC3;
    trivial). The count is the photos being prepared when Delete is
    tapped; one that then can't be prepared is discarded, so "Its 6
    photos are deleted with it." can be followed by 5 rows. AC3 asks for
    exactly that count, and the handoff says so. QA's test pins it.
39. **Old live rows on a deleted feature keep their duplicate positions**
    (S04-36 notes; trivial, for the analyst when feature restore is
    built). Rows the old behavior wrote (live, at 1, 2, … beside the
    deleted ones) are left as they are, as the notes say; once the
    feature can be restored, those photos would show beside others at
    the same positions. New photos are numbered clear of both (QA's
    test). Only phones that ran v0.3.x and deleted a feature mid-save can
    have such rows.
40. **The handoff calls the second change an update** (reading 4;
    trivial). `RowWriter` reports it as a `delete` (`deleted_at` from
    null to a time), as for any soft delete. Nothing depends on it
    today; worth saying right in the sync design.

### The owner's phone steps (round 9)

All optional; every criterion is checked by tests.

- **AC3 and AC4:** on a feature with 3 photos, "Add photos" and pick 2
  large photos, then at once tap Delete: the dialog says "Its 5 photos
  are deleted with it."; confirm. When they finish, no message shows, and
  the feature is gone from the map.
- **D04-11** (once fixed): the same with "Take photo" on a phone where
  the gallery copy is refused (Android 7 to 10, storage access off).

### Sprint 4 (v0.4.0) status after round 9

- S04-36: **Failed QA** (D04-11, minor). AC1, AC2, AC3 and AC5 pass;
  readings 1, 2 and 4 accepted; reading 3 accepted except for the two
  gallery messages.
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.

## Round 10: S04-38

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard db2fde3` ("Merge S04-38 into
sprint-04", which follows `0ad1e98`, "Merge QA round 8 (S04-37) into
sprint-04"; the developer's commit is `7e1f490`, "S04-38: Keep a year
that doesn't hide the feature when "Show" is tapped"). The owner was
away; QA round 9 (S04-36) ran alongside, in another worktree. S04-38 was
added by the triage of 2026-12-04 from observation 26 (round 6), and it
narrows S04-31's "Any year" for the owner to confirm.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-38 "Show" keeps a year that doesn't hide the feature | 4 | 4 | 0 | 0 | Done |

### Results of analyze and test (round 10)

Run from `app/` after `git reset --hard db2fde3`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty before QA's tests (codegen is up to date); then only QA's two new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6659 passed, 12 skipped, 0 failed (32:34, on a machine shared with round 9's runs). Without QA's round 10 tests that is 6644 passed; the 12 skips were there before. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written (11 passed) |

QA added 15 tests in two new files, all running (no defect, so no skip).
No production code, fixture or existing test was changed.

- `app/test/core/domain/map/map_filter_show_year_round10_qa_test.dart`:
  8 unit tests (a table of 300 filters over 9 features against the rule
  as it was before S04-38: drawing, counts, legend and scene; "Show"
  over the same table; the readings; O9; the year boundary; D6).
- `app/test/features/map/show_keeps_year_round10_qa_test.dart`: 7 widget
  tests (the years loaded, loading and failed at the tap; "Show" tapped
  twice in one frame, keeping and clearing the year; Jan 1 against
  Dec 31; the filter bar once nothing is hidden).

The story's files and the tests it names, run together before the full
run, all pass with no skip (78 tests):
`test/core/domain/map/map_filter_show_year_test.dart`,
`test/core/data/map_filter_store_show_year_test.dart`,
`test/features/map/show_keeps_year_test.dart`,
`test/features/map/show_hidden_feature_round6_qa_test.dart`,
`test/features/map/show_hidden_feature_test.dart`,
`test/core/domain/map/map_filter_show_test.dart`,
`test/core/data/map_filter_store_test.dart`,
`test/core/domain/map/map_legend_test.dart` and
`test/features/map/map_filters_round13a_qa_test.dart`. QA's two files
pass on their own (15).

### What the story changed

`git diff 0ad1e98 db2fde3 -- app/lib app/test app/pubspec.yaml
app/pubspec.lock`: three `lib/` files, three new test files and QA's
round 6 file; no package, no schema, no fixture, no text a user sees.

- `MapFilter.hidesByYear(feature, years)` (pure Dart): a year is set and
  the feature's years don't contain it. `visibleFeatures` now calls it in
  place of its own year test. The two are the same boolean
  (`year == null || (years[id]?.contains(year) ?? false)` is
  `!(year != null && !(…))`), and QA's table checks it by value.
- `MapFilter.showing(feature, {entryYearsByFeature = const {}})`: the
  activity (or "No activity") and type shown as before, then
  `hidesByYear ? shown.withYear(null) : shown`, under the comment
  "S04-38, for the owner to confirm. Going back to S04-31's "Any year"
  every time is `return shown.withYear(null);` here."
- `MapFilterStore.showFeature` passes the years on, still starting from
  the filter saved at the tap. `showHiddenFeature` reads
  `entryYearsByFeatureProvider(propertyId)` as `ref.read(…).value ??
  const {}` and passes it on. Both "Show"s go through it.
- `map_screen.dart`, `feature_sheet.dart`, `toJson`, `fromJson` and
  `keyFor` are unchanged.

### S04-38 "Show" keeps a year that doesn't hide the feature

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unit: the developer's three `S04-38 AC1: …` tests in `map_filter_show_year_test.dart` (a feeder with 2026 work hidden by activity and type under 2026: census and gate still hidden, 2026 kept, the feeder no longer hidden; only it comes back beside a feeder with 2025 work and a gate with none; a "No activity" gate with 2026 work). Widget: the developer's two `S04-38 AC1: …` tests in `show_keeps_year_test.dart` (from an entry's "Location on map": `MapFilter(hiddenActivities: [census], year: 2026)` stored, only the feeder drawn, selected, sheet open, line gone, "Showing 1 of 3 features"; closed, still drawn; the "No activity" gate). QA, unit: for each of 300 filters and each feature it hides, "Show" keeps the year exactly when the feature has work in it (over 100 kept cases), the feature comes back, nothing drawn before is hidden after, and the other hidden activities and types stay; an entry linked to two features gives its year to each (O9). QA, widget: work on Jan 1, 2026 keeps 2026, and a feeder whose work was on Dec 31, 2025 stays hidden. | PASS |
| 2 | Unit: the developer's three `S04-38 AC2: …` tests (work in other years only; a new feature with the years given, with none and with an empty set; no year set). Widget: the developer's two (a feeder with only 2025 work: `MapFilter.none()` and the gate back; the snack bar's "Show" for a new Feeder 3 under 2026 sets any year though Feeder 1 has 2026 work). S04-31's AC1 and AC2 tests (`show_hidden_feature_test.dart`), QA's Q121 test (`map_filters_round13a_qa_test.dart`), `map_legend_test.dart`'s "Show" group and `map_filter_show_test.dart` are unchanged in the diff and pass. QA, unit: over the table, every feature with no work in the year gets any year (over 100 cases), a feature hidden only by the year gets exactly `withYear(null)` (reading 3), and work in 2025 or 2027 but not 2026 never keeps 2026. | PASS |
| 3 | The developer's three `S04-38 AC3: …` store tests (2026 kept and written as `{"hiddenActivities":["census"],"hideNoActivity":false,"hiddenTypes":["gate"],"year":2026}` under `map.filters.property-a`, read back by `load` and `watch`, property-b untouched; `"year":null` with no 2026 work; the year checked is the one saved at the tap) and two widget tests (the only 2026 entry deleted, or 2026 work logged, while the sheet is open: "Show" follows the years at the tap). QA read `showHiddenFeature`: the years are read inside the tap's call, before `showFeature` loads the saved filter. QA, widget: the years loaded, loading or failed at the tap (reading 1, below). QA, unit: a filter as saved before S04-38 is read, shown and written back with the same four JSON names (D6). | PASS |
| 4 | `git diff 0ad1e98 db2fde3` on `show_hidden_feature_round6_qa_test.dart`: the reading 1 test keeps its steps (a feeder with 2026 work, a gate with none, Supplemental food hidden under 2026, opened from the entry) and now expects `MapFilter(year: 2026)` stored, `drawn == {feeder}`, the gate not drawn and the feeder selected, where it expected `MapFilter.none()` and both drawn. A dated comment above the group names S04-38 AC4 and observation 26, and the file's header says "narrowed by S04-38 on 2026-12-04". **QA accepts the change: it follows the story and isn't weakened**; it still asserts the whole filter by `==` and the exact drawn set. The file's other eleven tests are unchanged, among them "a feature hidden only by the year", which still expects any year. | PASS |

#### The developer's readings checked

1. **The years are `entryYearsByFeatureProvider`'s at the tap; not
   loaded or failed counts as no work, so "Any year".** Meets AC1 and
   AC3 ("the entry years the map draws with", "read at the tap"): the map
   (`mapViewProvider`), the sheet's line and "Show" read the same
   provider. QA's widget tests call `showHiddenFeature` with a
   `WidgetRef` whose provider has 2026 work (2026 kept), is still loading
   (any year; years arriving afterwards change nothing saved), or failed
   with a `StateError` (any year, nothing thrown). In the app the sheet's
   "Show" can't be tapped before the years load: the line shows only
   when both the filter and the years have a value (`feature_sheet.dart`,
   `years != null && filter.hides(…)`). So the loading case is reachable
   only from the snack bar, whose feature is new and gets any year
   either way. While the years reload after a change, Riverpod keeps the
   previous value, which is also what the map still draws.
2. **The years are an optional parameter; undoing the story is one
   marked line.** Meets the criteria. QA's unit test: with no years and
   with `const {}`, `showing` gives S04-31's result (activity, type, any
   year) for all 300 filters and 9 features. The only caller that passes
   years is `showHiddenFeature`. The marked change is one statement
   (three lines as formatted); after it, `entryYearsByFeature` would be
   an unused parameter and `showHiddenFeature` would still read the
   years (harmless; observation 42).
3. **A feature hidden only by the year always gets "Any year".** Meets
   AC2: having no work that year is what "hidden only by the year" means.
   QA's unit test over the table (`showing` equals `withYear(null)` in
   each such case) and round 6's unchanged widget test.
4. **When the year is kept, the filter bar stays.** Meets the criteria,
   which say features without work that year stay hidden; the bar
   ("Showing 1 of 3 features", the developer's test) is how the map says
   so, with "Clear" on it. QA's test: when every feature has work in the
   kept year, nothing is hidden and the bar goes (`counts.hidesAny`),
   with 2026 still saved.

#### Also checked

- **`visibleFeatures` through `hidesByYear`: drawing, counts and legend
  unchanged.** QA's table-driven test: 5 sets of hidden activities, "No
  activity" on and off, 5 sets of hidden types and 6 years (none, 2023
  to 2027), 300 filters, over 9 features: a feeder with work in 2024 to
  2026, a food plot (2024), a game camera (2026), a spotlight route
  (2025 and 2026), a gate (none), a photo point (2025), an "Other point"
  (2026), and two shapes this version can't read (one with 2026 work),
  plus years for an id not on the list. For every filter,
  `visibleFeatures`, `FeatureCounts.of`, `MapLegend.of` and
  `buildMapScene`'s feature ids equal those of the rule as written
  before S04-38, and `hidesByYear` and `hides` equal it feature by
  feature (over 1,000 hidden cases). An unreadable shape is never drawn
  and never "hidden by the filters".
- **The snack bar's "Show" for a new feature** still sets any year: the
  developer's AC2 widget test and S04-31's two AC1 tests.
- **D6:** `toJson`, `fromJson` and `keyFor` are unchanged in the diff;
  the developer's store test and QA's unit test pin the four JSON names.
- **"Show" tapped twice quickly.** QA's widget tests tap it twice in one
  frame: both saves start from the same filter with the same years and
  store the same result (2026 kept, only the feeder drawn and selected;
  or any year, both features drawn), with nothing thrown. `showing` is
  idempotent over the whole table (a second "Show" changes nothing).
- **"Show" while the years are loading:** reading 1.

### Review of the code against CLAUDE.md and the decisions (round 10)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `hidesByYear` and `showing` are pure Dart in `core/domain/map/`; no clock, Flutter or Drift. `layers_test.dart` passes in the full run. |
| No feature imports another (D10) | No new import. |
| Stored names (D6) | Key and JSON names unchanged; no schema change; codegen is up to date. |
| Rules advise, validations block (NFR-15) | Nothing new blocks; a missing or failed read of the years falls back to any year, which shows the feature. |
| Offline, secrets, packages | No network use, secret or new package. |
| American spelling (O34) | QA's tests, the report and the sprint note pass the spelling guard. |
| Dead code | None. `visibleFeatures` lost its local `year`; `hidesByYear` has two callers. |
| Obvious bugs | None found. |

### Defects (round 10)

None.

### Observations (round 10; not defects)

Numbered on from round 9 (renumbered by the main session from 55 to 57).

41. **For the owner: S04-38 narrows S04-31 and Q121** (the story's own
    note). "Show" now keeps a year the feature has work in; the snack
    bar's "Show" for a new feature is unchanged. Going back is the one
    marked statement in `MapFilter.showing`; the developer's and QA's
    keep-the-year tests would then fail, as the handoff says.
42. **After an undo, two leftovers** (low; only if the owner declines).
    `showing`'s `entryYearsByFeature` would be unused, and
    `showHiddenFeature` would still read the years. Neither is wrong; the
    parameter and the read could go with the undo.
43. **A comment line over 80 characters** (cosmetic).
    `show_hidden_feature_round6_qa_test.dart` line 4 is 86 characters;
    `dart format` doesn't rewrap comments and analyze doesn't flag it. It
    could be rewrapped the next time the file changes.

### Sprint 4 (v0.4.0) status after round 10

- S04-38: **Done.** AC1 to AC4 pass; the narrowing is for the owner to
  confirm (observation 41).
- S04-36: QA round 9, alongside (see "Round 9").
- The other stories: as after round 8, unchanged.

## Round 11: S04-36 retest (D04-11)

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 3a685c2` ("Merge the D04-11 fix
(S04-36) into sprint-04"; the developer's commit is `5cd6553`, built on
`bfb2f30`, the merge of QA round 9). QA round 10 (S04-38) ran alongside in
another worktree. QA touched none of its files and no file under
`app/lib/`.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-36 Photos saved after their feature is deleted go with it | 5 | 5 | 0 | 0 | Done |

### Results of analyze and test (round 11)

Run from `app/` after `git reset --hard 3a685c2`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6689 passed, 12 skipped, 0 failed (24:32, on a machine shared with round 10's run). Without QA's round 11 tests that is 6671 passed and 12 skipped, the developer's count; round 9's 2 D04-11 skips now run. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) and QA's two round 11 files passed again after the report and the sprint file were written (29 passed, none skipped) |

QA added 18 tests in two new files; all run and pass. No production
code, fixture or existing test was changed.

- `app/test/core/widgets/photo_notices_round11_qa_test.dart`: 4 unit
  tests on `PhotoNotices.take` and `PreparedOutcome`, and 6 widget tests
  of `addPhotos` with a scripted `onPrepared`, shared notices and
  `onMessage` (points 1 to 3 below).
- `app/test/features/map/feature_photos_deleted_with_round11_qa_test.dart`:
  8 widget tests through the Map tab and the feature sheet (points 1, 2
  and 4, and observation 45).

Before the full run, S04-36's files, round 9's, round 4's S04-26 files,
D04-10's (`add_photos_messages_test.dart` and its round 7 QA file), the
shared flow's (`add_photos_sheet_test.dart`,
`photo_repeats_over_limit_test.dart`, `photo_repeats_round4_qa_test.dart`)
and the two sheets' photo files (`feature_photos_test.dart`,
`entry_photos_test.dart`) passed in one run: 162 passed, none skipped.

### What the fix changed

`git diff bfb2f30 5cd6553 -- app/lib`: two files; no schema, stored name
or value, text, route or package change.

- `core/widgets/add_photos_sheet.dart`: `onPrepared` returns a
  `PreparedOutcome` (its `messages`, and `storedDeleted`) instead of a
  list of messages. `addPhotos` shows `first.messages`, then the
  intake's messages, then `notices.take(result, kind,
  aboutStoredPhotos: !first.storedDeleted)`, in the same order and
  through the same `show` as before. `PhotoNotices.take` adds the
  location-off notice first, as before, and with `aboutStoredPhotos` off
  returns before the gallery flags are read or set. Without
  `onPrepared`, the outcome is `const PreparedOutcome()` (no messages,
  not stored deleted), so the call is the old one.
- `features/map/feature_sheet.dart`: `onPrepared` returns
  `PreparedOutcome.storedDeleted()` where it returned `const []` for
  stored-deleted rows, and wraps its other messages ("1 photo added", the
  limit, a failed save) in a `PreparedOutcome`. The `try`, `catch`,
  discard and both `finally` blocks (`preparation?.end()`) are as they
  were; `onMessage` is still read before any await.

`grep` of `lib/`: `addPhotos` (the flow) is called only by the feature
sheet and the entry form (`entry_form_screen.dart`, which passes
`notices: _notices` and no `onPrepared` or `onMessage`, unchanged by the
diff). The other caller of `PhotoNotices.take`, `addReceiptPhoto` in
`documents_section.dart`, passes no `aboutStoredPhotos`, so it gets the
default. The tests changed: QA's round 9 widget file (the two
`(D04-11, today)` tests deleted with a dated note, the two `(D04-11)`
tests unskipped, nothing else) and three new tests in the developer's
`feature_photos_deleted_with_test.dart`.

### S04-36 Photos saved after their feature is deleted go with it

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Unchanged by the fix (`photo_repository.dart` and `feature_service.dart` aren't in the diff). The developer's `S04-36 AC1: …` unit tests and QA's round 9 unit tests (numbering, `restoreDeletedWith`, one transaction, the change sink, a delete racing saves, backup and restore) pass again in the story run and the full run. | PASS |
| 2 | Unchanged by the fix. The developer's two `S04-36 AC2: …` tests and QA's round 9 entry and `applyChanges` tests pass again. | PASS |
| 3 | Unchanged by the fix (`_delete` isn't in the diff). The developer's six `S04-36 AC3: …` tests and QA's round 9 dialog tests pass again. | PASS |
| 4 | **D04-11 fixed.** Round 9's `QA S04-36 AC4 (D04-11): a camera photo stored deleted with its feature, its gallery copy refused: no message about it shows` and `… failed: …` run (no `skip`) and pass; the two `(D04-11, today)` tests are gone (`grep` finds the name only in the dated note). The developer's three new tests pass (a live feature's camera photo, refused and failed, still says "1 photo added" with the gallery message; stored deleted with a refused copy and location off, only the location notice). QA, widget: with all three flags (refused, failed, location off) on a photo stored deleted from the open sheet, the one snack bar is the location notice, in the Map tab's messenger and not the app's; nothing starting "The photo was added" and no "1 photo added"; the count goes from 1 to 0; both rows share the feature's `deleted_at`; no file discarded. The same with the sheet closed and the feature deleted by the service: no snack bar at all. The developer's and QA's round 9 tests for the intake's own message ("c.jpg couldn't be added.") and the location notice pass again. | PASS |
| 5 | Unchanged by the fix: a failed save and a refusal still return their messages, discard the files and end the count. The developer's two `S04-36 AC5: …` tests and QA's changed round 4 tests pass again. QA, widget: a camera photo whose save fails, on a live and on a deleted feature, still shows "The photo couldn't be added. Try again." with the gallery message, discards the file and leaves the count at 0; one refused by the limit on a deleted feature still shows the limit message with the gallery message (point 4, observation 44). | PASS |

#### The retest points checked

1. **D04-11 is fixed.** See AC4. Both gallery messages, refused and
   failed, are dropped for a photo stored deleted, from the open sheet
   (round 9's tests, deleted through the dialog) and with the sheet
   closed (QA's round 11 tests, deleted by the service). In the flow,
   with only a gallery flag set, `onMessage` isn't called at all, so no
   empty snack bar shows (QA's `addPhotos` tests, with and without
   `onMessage`). An `onPrepared` that returns messages with
   `storedDeleted` still has them shown; only the gallery messages go.
2. **Nothing else changed.**
   - A live feature's camera photo: "1 photo added" with the refused or
     failed gallery message (the developer's two tests; QA's
     canceled-delete test; QA's test on a second, live feature after the
     first was deleted; D04-10's "1 photo added" and a once-only message
     test).
   - The intake's messages and the location notice for photos stored
     deleted: still shown, in that order (round 9's reading-3 tests; QA's
     `addPhotos` test: "c.jpg couldn't be added." then the location
     notice, through `onMessage`).
   - The entry form: `entry_form_screen.dart` isn't in the diff and
     passes no `onPrepared`; QA's `addPhotos` test with no `onPrepared`
     shows location, refused and failed in one snack bar, then nothing on
     a second pick with the same notices, as S03-15 AC16 asks. D04-10's
     two entry form tests and `entry_photos_test.dart` pass again.
   - D04-10's `onMessage` routing: every QA round 11 sheet test checks
     the one snack bar is the Map tab's and not the app's; the `addPhotos`
     tests check that, with `onMessage`, nothing shows in the messenger.
     D04-10's tests and QA's round 7 tests pass again.
   - S04-26's preparing count: 1 while the camera photo is prepared
     (after the delete too), 0 after it is stored deleted, after a failed
     save and after a refusal (QA's tests). S04-26's own tests and QA's
     round 4 tests pass in the full run.
3. **`take(aboutStoredPhotos: false)` doesn't mark the gallery messages
   shown.** QA, unit: with all three flags, it gives only the location
   notice; the next default `take` gives refused and failed, and the one
   after gives nothing (the location notice isn't repeated). Taken off
   three times, then `take` on gives each gallery message. The default
   is unchanged (location, refused, failed, each once). QA, widget, with
   one shared `PhotoNotices`: a camera photo stored deleted (refused,
   location off), then a live one says "1 photo added" with the refused
   message, and a third only "1 photo added". On the feature sheet the
   same holds trivially: it passes no `notices`, so each "Add photos"
   gets new ones (QA's test on a second feature; observation 45).
4. **A failed save still shows the gallery message next to "The photo
   couldn't be added. Try again."** Meets AC4 and AC5. AC4 is about
   photos that "go with" the feature (stored deleted); a failed save
   stores nothing, and AC5 says a save that fails, or a refusal,
   "behaves as today: the files are discarded and S04-26's messages
   show", which is what it does: the same text as before the fix, on a
   live and on a deleted feature (QA's tests). The developer's choice to
   drop the gallery messages only for photos stored deleted follows the
   criteria. But the pair contradicts itself, and with a failed gallery
   copy says "It's kept in the app." about a camera photo that was just
   discarded and has no copy in the gallery: observation 44, for the
   analyst, since it predates S04-36 and AC5 keeps it.
5. **S04-36's other criteria still hold.** AC1, AC2, AC3 and AC5 are
   untouched by the diff, and their tests (the developer's, round 4's
   and round 9's) pass again (see the table).

### Review of the code against CLAUDE.md and the decisions (round 11)

| Rule | Finding |
| --- | --- |
| The domain stays pure | No domain file changed. |
| No feature imports another (D10) | No import added; `PreparedOutcome` is in `core/widgets/`. |
| One write path (D5), D3 | No write changed. |
| Rules advise, validations block (NFR-15) | Unchanged. |
| Stored names never change (D6) | No schema, column, stored value, setting key or backup content changed. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| American spelling (O34) | QA's tests and this report pass the spelling guard. |
| Dead code | None. Every `PreparedOutcome` constructor is used; the default `aboutStoredPhotos: true` keeps the two other callers as they were. |
| Obvious bugs | None. `aboutStoredPhotos` returns after the location notice, so that notice is still marked shown, as before. |

### Defects (round 11)

None. D04-11 is fixed (round 9's entry is marked).

### Observations (round 11; not defects)

Numbered on from round 10 (renumbered by the main session from 65 and 66).

44. **A camera photo that isn't saved still says "The photo was added,
    but …"** (S03-17, S04-26, kept by S04-36 AC5; minor, for the analyst
    and the owner). When the feature sheet's save fails or is refused by
    the limit, the snack bar reads "The photo couldn't be added. Try
    again." (or "A map feature can have up to 20 photos, so 1 wasn't
    added.") and then "The photo was added, but it wasn't saved to the
    phone's gallery …" or "The photo was added, but it couldn't be saved
    to the phone's gallery. It's kept in the app." The files are
    discarded, so the second message is untrue, and with a failed
    gallery copy the photo is now in neither place. It happens on live
    features too, and was so before S04-36 (QA's round 11 tests pin it
    for both). With `PreparedOutcome` in place, a fix is small: have
    `onPrepared` drop the gallery messages whenever it stored nothing,
    or say instead that the photo is lost. Rare: it needs the gallery
    copy to fail and the save to fail or reach the limit.
45. **The feature sheet keeps no `PhotoNotices`** (S03-15 AC16; trivial).
    It passes no `notices` to `addPhotos`, so the once-only messages are
    once per "Add photos", not once while the sheet is open; a second
    camera photo with storage access off says the gallery message again.
    That predates S04-36 and is outside it; it also means
    `aboutStoredPhotos`'s "stay unshown" has no effect on the sheet today,
    and matters only to a caller that passes shared notices and an
    `onPrepared` (none yet). QA's `addPhotos` tests cover that case, and
    `QA observation 45 (today): …` pins the sheet's repeat.

### The owner's phone steps (round 11)

All optional; every criterion is checked by tests.

- **D04-11:** on a phone with Android 7 to 10 and storage access off for
  the app, open a feature's sheet, "Add photos", "Take photo", and while
  the photo is being prepared tap Delete and confirm. When it finishes,
  no message shows. Then "Take photo" on another feature: "1 photo
  added" and the storage access message show.

### Sprint 4 (v0.4.0) status after round 11

- S04-36: **Done**. D04-11 fixed; all five criteria pass.
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 12: S04-39

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 60f5503` ("Merge S04-39 into
sprint-04"; the developer's commit is `47eee38`, built on `10ab6a2`, the
triage of observations 44 and 45). QA touched no file under `app/lib/`.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-39 A photo that wasn't saved never says it was added | 7 | 7 | 0 | 0 | Done |

### Results of analyze and test (round 12)

Run from `app/` after `git reset --hard 60f5503`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6737 passed, 12 skipped, 0 failed (26:48). Without QA's round 12 tests that is 6722 passed and 12 skipped, the developer's count. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) and QA's three round 12 files passed again after the report and the sprint file were written |

QA added 15 tests in three new files; all run and pass. No production
code, fixture or existing test was changed.

- `app/test/core/widgets/photo_notices_round12_qa_test.dart`: 1 unit test
  of `PreparedOutcome`'s forms and 3 widget tests of `addPhotos` with a
  scripted `onPrepared` and one `PhotoNotices` (AC1, reading 1).
- `app/test/features/map/photo_not_stored_round12_qa_test.dart`: 9 widget
  tests through the Map tab and the feature sheet (AC2, AC3, AC5,
  readings 2 and 3, and the pick of several photos).
- `app/test/features/log/entry_photos_round12_qa_test.dart`: 2 widget
  tests of the entry form (AC6).

Before the full run, the story's two files, QA's three, round 11's two,
D04-10's `add_photos_messages_test.dart`, `entry_photos_test.dart` and
`add_photos_sheet_test.dart` passed.

### What the change did

`git diff 10ab6a2 47eee38 -- app/lib`: two files; no schema, stored name
or value, text, route or package change.

- `core/widgets/add_photos_sheet.dart`: `PreparedOutcome` gains
  `PreparedOutcome.notStored(messages)`, a `notStored` field (false from
  the other two constructors) and `aboutStoredPhotos`
  (`!storedDeleted && !notStored`). `addPhotos` passes
  `first.aboutStoredPhotos` to `PhotoNotices.take`, where it passed
  `!first.storedDeleted`. `PhotoNotices.take` is unchanged (only its doc
  comment). The doc comments of `PreparedOutcome`, `take` and `addPhotos`
  say "stored deleted, or not stored".
- `features/map/feature_sheet.dart`: `onPrepared`'s `catch` returns
  `PreparedOutcome.notStored([...])` with the same message as before (the
  limit for an `ArgumentError`, else the failed save); the discard and
  both `finally` blocks are as they were. `_FeatureSheetState` has
  `final _notices = PhotoNotices()`, passed as `notices:`.

`grep` of `lib/`: `addPhotos` (the flow) is still called only by the
feature sheet and the entry form; `PreparedOutcome` is used only in those
two files; `documents_section.dart`'s `take` passes no
`aboutStoredPhotos`. `entry_form_screen.dart`, `photo_intake.dart`,
`photo_messages.dart`, `documents_section.dart` and `feature_service.dart`
aren't in the diff.

### S04-39 A photo that wasn't saved never says it was added

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer: `S04-39 AC1: …` (4 in `add_photos_not_stored_test.dart`): the outcome's forms; a `notStored` outcome through `addPhotos` with `onMessage` shows its message, "c.jpg couldn't be added." and the location notice, and no gallery message; the gallery messages stay unshown and a later live photo gets them once; `PreparedOutcome([…])` and `storedDeleted()` as before. QA, unit: the two-argument form (`PreparedOutcome(['x'], true)`) and `storedDeleted()` are never `notStored`, and `notStored` keeps its messages. QA, widget: without `onMessage`, the same three lines are one `SnackBar` in the messenger, and nothing starts "The photo was added"; `notStored([])` with only gallery flags shows nothing at all (no empty snack bar), then `PreparedOutcome()` (no messages) gets both gallery messages once, then nothing; with one `PhotoNotices`, `notStored`, `storedDeleted()`, then two live outcomes (all flags each time) give the location notice once with the first, nothing for the second, and the gallery messages with the third only. Round 11's unit tests (`photo_notices_round11_qa_test.dart`, two-argument form) pass unchanged. | PASS |
| 2 | Developer: `S04-39 AC2: …` (4: refused and failed, live and deleted feature, the sheet closed while preparing) check the one snack bar is the Map tab's, not the app's, and reads "The photo couldn't be added. Try again."; nothing contains "The photo was added"; 1 file discarded; no new row; the count 0; and one with location off on a live feature (the notice on the next line). QA, widget: the same on a deleted feature with the sheet closed, location off and both gallery flags: the failed message, then the location notice, one snack bar in the Map tab, 1 discarded, no new row, the count 0. | PASS |
| 3 | Developer: `S04-39 AC3: …` (4: refused and failed, live and deleted feature filled to 20 meanwhile): the limit message alone, in the Map tab; nothing says it was added; 1 discarded; 20 rows; the count 0. QA, widget: with location off as well, the limit message, then the location notice. | PASS |
| 4 | Developer: `S04-39 AC4: …` (2): on a live feature "1 photo added" with the refused, or the failed, gallery message; on a second feature (a new sheet, so fresh notices) deleted while its photo is prepared, no snack bar and the row stored deleted. Round 11's D04-11 tests (stored deleted, all flags: only the location notice) pass again. | PASS |
| 5 | Developer: `S04-39 AC5: …` (3): two photos (refused, location off): all three lines, then "1 photo added" alone; a failed save, then the gallery message once on the next stored photo, then nothing; a sheet opened again gets all three again. QA, widget (readings 2 and 3): a photo that finishes after its sheet closed uses that sheet's notices ("1 photo added" alone, the gallery message having shown from it); a sheet opened again while the closed sheet's photo is prepared: that photo says the gallery message (the closed sheet's notices), the new sheet's first photo says it again (its own), and its second doesn't; another feature's sheet starts afresh; the location notice shown with a failed save isn't repeated on that sheet, and the gallery message left unshown comes with the next stored photo. | PASS |
| 6 | `entry_form_screen.dart` isn't in the diff; it passes `notices: _notices` and no `onPrepared`, so the outcome is `const PreparedOutcome()` and `aboutStoredPhotos` is true, as before. `add_photos_messages_test.dart` and `entry_photos_test.dart` aren't in the diff and pass. QA, widget: on the entry form, a camera photo with its gallery copy refused, and again failed, reaches the form (one `PhotoThumbnail`), the gallery message is the one snack bar over the form, and a second camera photo adds a thumbnail with no snack bar. | PASS |
| 7 | `git diff 10ab6a2 47eee38` of `feature_photos_deleted_with_round11_qa_test.dart`: the two failed-save tests (live, deleted) expect `photoFailedMessage` alone and the limit test the limit message alone, under a dated note naming v0.4.0 observation 44; `QA observation 45 (today): …` expects `photosAddedMessage(1)` on the second photo, with a dated note naming observation 45; the header has a dated line. Every other expectation (`takeException`, `_onlyInMapTab`, discarded, rows, the count) is as it was. Not weakened: each new expectation is the whole snack bar text, and the observation 45 test's `.last` was the same check before (its expected text now differs from the first snack bar's, so it is stronger). The names now say "alone … (since S04-39)" in place of "as before the fix"; AC7 names them with "…", so that follows it. All four pass. | PASS |

#### The developer's readings

1. **`PreparedOutcome.notStored` and `aboutStoredPhotos`, the two-argument
   form unchanged: meets AC1.** AC1 asks for an outcome "saying none of
   the prepared photos was stored, with its messages" and that
   `PreparedOutcome()` and `storedDeleted()` behave as today; the notes
   offer this shape. The positional constructor's signature is the same
   (it sets `notStored` false), so round 11's unit tests compile and pass
   unchanged (QA's test of `PreparedOutcome(['x'], true)` too). No
   constructor makes both flags true, and `aboutStoredPhotos` is the only
   thing `addPhotos` reads, so a later merge of the two flags is local.
2. **One `PhotoNotices` per open sheet: meets AC5 and S03-15 AC7 and
   AC16.** "At most once while the form or sheet is open" is per sheet:
   the field is made with the sheet's state and passed when "Add photos"
   is tapped, so a flow that outlives its sheet (S04-26 AC4) keeps that
   sheet's notices and uses no `ref` or `context` (QA's closed-sheet
   tests). A sheet opened again, or another feature's sheet, starts
   afresh, as AC5 says for the first and as the entry form does for a
   form opened again. With a photo from a closed sheet still preparing,
   the user can see the gallery message twice in a row (once for each
   sheet's first photo); each is right for its sheet, and both are true.
3. **The location-off notice with a failed save or a refusal, once per
   open sheet: meets S03-15 AC7.** AC7's notice says, "at most once while
   the form or sheet is open", that "photos you take use the map
   feature's location": it is about the phone and the next photos, true
   whether or not this one was stored, and S04-39 AC2 asks for it on the
   next line. Before S04-39 the sheet passed no notices, so it showed on
   every "Add photos" with location off, against AC7; it is now once per
   sheet, which is what AC7 asks. It is marked shown with a failed save,
   so the next stored photo on that sheet doesn't repeat it (QA's test),
   while the gallery messages, left unshown, do come.

#### The other checks

- **D04-10's `onMessage` routing holds.** Every sheet test of the
  developer's and QA's (round 11's and round 12's) checks the one snack
  bar is in the Map tab's messenger and not the app's. QA's AC6 tests
  check the entry form's snack bar is over the form.
- **S04-26's preparing count holds.** It goes to 0 after a failed save, a
  refusal (a camera photo, and a gallery pick of three: 3 while
  preparing) and a photo stored from a closed sheet. S04-26's own tests
  and round 4's pass in the full run.
- **S04-36 and D04-11 hold.** Photos stored deleted still say nothing of
  the gallery (the developer's AC4 tests; round 9's and round 11's
  D04-11 tests pass again). With the sheet's notices now kept, round
  11's point that "stay unshown" had no effect on the sheet no longer
  holds: QA's flow test takes `notStored`, `storedDeleted()` and live
  outcomes in turn with one `PhotoNotices`, and the gallery messages come
  only with the live one.
- **A pick of several photos, some stored and some not.** The sheet's
  save is one transaction (`FeatureService.addPhotos`), so the prepared
  photos are stored all or none, and only a camera photo, one per pick,
  sets the gallery flags; so "some stored, some not" means some the
  intake couldn't read. QA, widget, a gallery pick of a.jpg, b.jpg and
  c.jpg where c.jpg can't be read:
  - stored: "2 photos added", then "c.jpg couldn't be added."; two rows
    (a.jpg, b.jpg). Both true.
  - the save fails: "The photo couldn't be added. Try again.", then
    "c.jpg couldn't be added."; no row of a.jpg or b.jpg (the
    transaction rolled back), both discarded, the count 0. Nothing says a
    photo was added, which is true, but the first line says "The photo"
    of two photos (observation 46).
  - refused by the limit (17 saved, 3 added meanwhile): "A map feature
    can have up to 20 photos, so 2 weren't added.", then "c.jpg couldn't
    be added."; 20 rows, both discarded. Both true.

### Review of the code against CLAUDE.md and the decisions (round 12)

| Rule | Finding |
| --- | --- |
| The domain stays pure | No domain file changed. |
| No feature imports another (D10) | No import added. |
| One write path (D5), D3 | No write changed. |
| Rules advise, validations block (NFR-15) | Unchanged. |
| Stored names never change (D6) | No schema, column, stored value, setting key or backup content changed. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| American spelling (O34) | QA's tests and this report pass the spelling guard. |
| Dead code | None. `notStored` is read by `aboutStoredPhotos`, which `addPhotos` reads; each constructor is used. |
| Obvious bugs | None. `take` still adds the location notice before it returns for photos not stored live, so that notice is marked shown, as for photos stored deleted. One line of `addPhotos`'s doc comment wasn't wrapped (observation 47). |

### Defects (round 12)

None.

### Observations (round 12; not defects)

Numbered on from round 11.

46. **A gallery pick of several photos whose save fails says "The photo
    couldn't be added. Try again."** (S03-15 AC4's text, used by S03-17
    and S04-26; trivial, for the analyst). With two or more prepared
    photos the line is singular, so it can read as one photo lost. It
    isn't untrue (nothing says any was added, and none was), it predates
    S04-39, and S04-39 adds no text. A plural form ("The photos couldn't
    be added. Try again.") would need new text and a story. Rare: the
    save fails only when the database refuses the write.
47. **Two leftovers in comments** (trivial). In
    `app/lib/core/widgets/add_photos_sheet.dart`, `addPhotos`'s doc
    comment has one line of 127 characters ("[notices]; the intake's
    messages … has gone"): `dart format` doesn't wrap comments, so
    analyze passes. And round 11's QA file keeps its first lines ("show
    what they showed before the fix", "the sheet keeps no notices") above
    the dated line that corrects them, and its test is still named
    `QA observation 45 (today): …`, as AC7 asked. Both can be tidied with
    the next change to those files.

### The owner's phone steps (round 12)

All optional; every criterion is checked by tests.

- **S04-39:** on a phone with Android 7 to 10, storage access off for the
  app and location off, open a feature's sheet, "Add photos", "Take
  photo": "1 photo added", the location message and the storage access
  message. Take another photo from the same sheet: "1 photo added" only.
  Close the sheet, open it again and take one: all three again. A failed
  save or a refusal by the limit can't easily be made on a phone (it
  needs a broken database, or another writer).

### Sprint 4 (v0.4.0) status after round 12

- S04-39: **Done**. All seven criteria pass; no defect.
- S04-36: Done (round 11), unchanged; its round 11 tests changed by AC7
  pass.
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 13: S04-12

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 7b26579` ("Merge S04-12 into
sprint-04"; the developer's commit is `d38418c`, built on `1e1ff3a`, D28
to D31 accepted, O36). QA touched no file under `app/lib/`.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-12 The overview's rules and scene | 7 | 7 | 0 | 0 | Done |

### Results of analyze and test (round 13)

Run from `app/` after `git reset --hard 7b26579`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`, once, at the
end, with QA's tests in place:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new test files |
| `flutter analyze` | No issues found! |
| `flutter test` (UTC) | All tests passed: 6801 passed, 12 skipped, 0 failed (46:22, slower than round 12's 26:48 on this machine, with `--reporter expanded`). Without QA's round 13 tests that is 6777 passed and 12 skipped, the developer's count. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) and QA's two round 13 files passed again after the report and the sprint file were written |

QA added 24 tests in two new files; all run and pass. No production
code, fixture or existing test was changed. Both files are formatted
with `dart format`.

- `app/test/core/domain/map/overview_round13_qa_test.dart` (18 unit
  tests): the tile math against v0.3.1's formulas, `propertyZoom`'s one
  declaration, AC1 to AC4 probes and reading 4 against the design's
  outline data.
- `app/test/core/map/overview_scene_round13_qa_test.dart` (6 unit tests):
  AC5 and AC6 probes.

Before the full run, the story's two files and QA's two passed.

### What the change did

`git diff 1e1ff3a d38418c -- app/lib app/test`: four files under `lib/`
and two new test files; no existing test changed. No schema, stored name
or value, `local_settings` key, backup content, route, text shown on a
screen or package changed.

- New `core/domain/map/overview.dart`: `placeOverviewProperties`
  (`OverviewPropertyInput` in, `placed` and `notOnMap` out),
  `overviewWorldPosition`, `groupOverviewMarkers` (`OverviewMarker`),
  `overviewStart` (`OverviewFit` or `OverviewCenter`), `texasBounds`,
  `overviewMarkerWidth` (96), `overviewMarkerHeight` (56),
  `overviewFitPadding` (72), `overviewTileSize` (256), `propertyZoom`
  (15, moved here) and `propertyCountLabel`.
- `core/domain/map/tile_math.dart`: `mercatorX` and `mercatorY` (no
  floor, fractional zoom); `tileColumn` and `tileRow` floor them.
- `core/map/map_scene.dart`: `SceneProperty` gains `memberIds` (a
  private named parameter; the getter gives `[propertyId]` when none was
  passed), `label` and `selected`, all in `==` and `hashCode`;
  `SceneReferenceLine` (id, rings, copied unmodifiable); `MapScene`
  gains `reference`, carried by both constructors and the four copy
  methods; `buildOverviewScene`.
- `core/map/map_surface.dart`: `propertyZoom`'s declaration removed;
  `overview.dart`'s is imported and re-exported (`show propertyZoom`).

**`propertyZoom` has one declaration, and its callers are unchanged.**
`grep` of `lib/` and `test/`: the only declaration is
`overview.dart:15`; `map_surface.dart` re-exports it and uses it in
`startMove`; no other file under `lib/` names it. Every test that uses
it (`map_start_test.dart`, `map_finds_property_test.dart`,
`map_finds_property_qa_test.dart`, `property_picker_test.dart`,
`property_picker_qa_test.dart`) imports it through `map_surface.dart`,
isn't in the diff, and passes. QA, unit: a scan of every `lib/` file
finds one `propertyZoom =`, in `overview.dart`, and
`surface.propertyZoom` is the identical constant.

**`tileColumn` and `tileRow` give the same results as before.** By
reading: `mercatorX(λ, z)` is `(λ + 180) / 360 * pow(2, z)`, where the
old code had `* (1 << z)`; `pow(2, z)` of a whole `z` is the same power
of two as a double, so every operation is the same in the same order,
and `tileRow` likewise (the clamp to `_maxLatitude` moved into
`mercatorY` unchanged). QA, unit: v0.3.1's two functions, copied from
the base, against today's at zooms 0 to 22: 414 latitudes (400 random,
±90, ±85.0511…, just past it, Texas's extremes and `texasBounds`' edges)
and 409 longitudes (400 random, ±180, Texas's extremes), plus 64 column
west edges per zoom, where a floor is most fragile. Over 20,000 cases,
no difference. And at whole zooms `mercatorX` and `mercatorY` equal the
old unfloored expressions exactly (`==`, 4,600 points).
`tile_math_test.dart` and the tile store's tests aren't in the diff and
pass.

### S04-12 The overview's rules and scene

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer: `S04-12 AC1: …` (7 in `overview_test.dart`): each source placed (the boundary's inner point, a placed point, the address's); a boundary wins over stored points; no point is `noPoint`; an unreadable placed point, one over a readable address, and an unreadable address's point are `unreadable` with `detail`; an unreadable boundary falls through to a placed point, or to `noPoint`; 75 mixes of stored texts (including empty strings), shuffled, each matching `propertyMapPoint`'s point, source and reason, in input order; the source calls `propertyMapPoint(` once and none of `readBoundary(`, `readPointText(`, `readGeometry(` or `areaInnerPoint(`. QA, unit: a lazily given input is walked once; very long, empty and repeated names are kept, each property apart, in order; no properties give empty lists that can't be changed; an unreadable boundary with an unreadable placed point is `unreadable` with the point's reason (`propertyMapPoint`'s); a boundary with no area (no inner point) falls through to the placed point. Reading 1 (an unreadable boundary alone is `noPoint`): see below and observation 48. | PASS |
| 2 | Developer: `S04-12 AC2: …` (11): world positions agree with `tileColumn`/`tileRow` at zooms 5 to 15, the world's middle, and a half level is √2 times a whole; the 96 by 56 box; 90 and 50 dp join, 100 and 60 dp don't, in each direction; each pinned case (one point: one marker of 2 anchored on the first; far apart: two; the chain A, B, C: [A, B], [C] with boxes not overlapping; the first marker, not the nearest; the same list twice at four zooms gives the same ids and points; 40 dp at zoom 8 is one marker and two at zoom 10; 50 random points in Travis County's box at zoom 5: one marker of 50, in list order, anchored on the first); no properties, no markers. QA, unit: exactly 96.0 dp in x (zoom 1, 0° and 67.5° on the equator, computed exactly) gives two markers and 67.49° gives one; 55.9 dp in y joins and 56.1 dp doesn't, up and down; nearness is to the anchor, not to a member (C, 40 dp from member B and 80 from anchor A, starts its own marker) and members are the anchor then list order; at zoom 0 all of Texas is one marker; the list reversed gives other markers, anchored on its own first, that still hold AC3. | PASS |
| 3 | Developer: `S04-12 AC3: …`: 200 points (seed 20261204) across `texasBounds` at zooms 5, 7, 9 and 11: no two centered 96 by 56 boxes overlap (an independent overlap test, edges touching allowed), every id once, each marker at its first member's point, and the counts grow with the zoom (under 50 at zoom 5). QA, unit: seeds 1, 2 and 3, 200 points spread across `texasBounds` and 200 clustered round five cities (one in ten exactly at the city), at every half level from 4.5 to 12 (the screen groups at half levels, design 4.2): no two boxes overlap, centered or as drawn (disc center on the point, label below, reading 5), and each property is in exactly one marker. | PASS |
| 4 | Developer: `S04-12 AC4: …` (7): 72 dp and 15, and `map_surface.dart`'s `propertyZoom` equal; no point: `OverviewFit(texasBounds)` with 72 and 15; one point in Texas: the same; Ponca City, OK: `texasBounds` stretched north to 36.7065 only, holding the point and both corners, and Lafayette, LA, east to −92.0198; three cities: the fit of their bounds; two adjoining tracts: their bounds, 72, capped at 15; two and three at one point: `OverviewCenter(point, 15)`, and two at one point plus one elsewhere a fit; `texasBounds` holds Texas's four extremes, rounded within a fifth of a degree. QA, unit: one point on `texasBounds`' corner, or in the box but outside Texas (Santa Fe, NM), is the fit of `texasBounds`; Monterrey stretches it south only, with 72 and 15; two points both outside Texas fit their own bounds, not Texas; points one microdegree apart are a fit capped at 15, and points that round to one microdegree are one point (`OverviewCenter`); a lazily given iterable is read once; `texasBounds` holds every point of the design's 1:50m outline and 1:10m county lines (reading 4). | PASS |
| 5 | Developer: `S04-12 AC5: …` (8 in `overview_scene_test.dart`): [a, b, c] at Austin and [d] at El Paso give two `SceneProperty`s, `propertyId` 'a' and 'd', `memberIds` [a, b, c] and [d], labels "3 properties" and "Mesa Ranch", points the anchors', `approximate` the anchor's source; "2 properties" and "50 properties"; selection by a member that isn't the anchor ('b') selects [a, b, c] and draws it last; by an anchor already last, it stays last; no selection, or an id in no marker, selects none and keeps the order; the reference lines in `reference`, empty without; no boundary, area, line, point, handle, sketch, position or feature id; no markers give only the reference lines; the scene's lists, a marker's `memberIds` and a line's rings can't be changed. QA, unit: a selected single marker in the middle of four moves to the end and the other three keep their order; a very long name is the label as given; two at one point say "2 properties" with the anchor's name; a group's `approximate` and point are its anchor's, whichever the other member's source; end to end from stored texts, the property not placed is in no marker and selecting it selects none. | PASS |
| 6 | Developer: `S04-12 AC6: …` (4): `SceneProperty`'s defaults (`[propertyId]`, null, false) equal the same values given, with one hash; each new field counts in `==`; `MapScene().reference` and `MapScene.empty.reference` are empty, and a property's own map from `buildMapScene` has none, its boundary, point and marker as before; `withMyLocation` (a point and null), `hiding` (by feature, without boundary, neither), `withSketch` (a sketch and null) and `withMovingPoint` all keep `reference`, the four that share lists by identity; an overview scene's copy keeps it too. `grep` of `lib/`: no other code builds a `MapScene` from another (only the two constructors, the four methods and the two builders). The existing scene tests (`map_scene_test.dart`, `map_scene_symbols_test.dart`, the map screens' `SceneProperty` expectations, `property_marker_surface_test.dart`) aren't in the diff and pass in the full run. QA, unit: a `SceneProperty` built as v0.3.1 built it equals one given `memberIds: [id]`, `label: null`, `selected: false`, both ways, with one hash, and prints as before; `SceneReferenceLine` and `MapScene` copy the caller's lists, so changing them afterwards changes neither. | PASS |
| 7 | Developer: `S04-12 AC7: …` (2): `overview.dart` has no `domainViolations`; `texasBounds`, the three constants and `propertyZoom` are declared in it, and `map_surface.dart` has no `const propertyZoom`. `overview.dart` imports only `geo_point.dart`, `geometry.dart`, `inner_point.dart` and `tile_math.dart` (read). The imports test (`no_flutter_imports_test.dart`) and the layers test (`layers_test.dart`) aren't in the diff and pass in the full run. | PASS |

#### The developer's readings

1. **An unreadable boundary alone is `noPoint` ("Not placed"): meets the
   design and D22, not AC1's words "or boundary" (observation 48).**
   Design 4.4 defines "not on the map" as "none stored, or a stored point
   this version can't read", and `propertyMapPoint` (D22, S04-2 AC4)
   lets an unreadable boundary fall through to `PropertyMapPoint.none()`,
   which Property details shows as "Not placed". AC1 asks both for that
   one reading ("nothing reads the columns a second way") and for "a
   stored point or boundary this version can't read" as a reason; with
   today's `propertyMapPoint` the two can't both hold, so the developer
   kept the one reading. An unreadable boundary with a readable point is
   placed at the point, and with an unreadable point it is `unreadable`
   (QA's test). Nothing is rewritten. The overview's "Place on map" is
   still offered for such a property (S04-16 AC3), which writes a point
   and never the boundary, so the user loses nothing. Whether S04-16's
   sheet should say "Shape can't be shown in this version" for it is for
   the analyst (and the owner, if it changes S04-2 AC4); if so, the
   change belongs in `propertyMapPoint`'s result, not a second reading
   here.
2. **The placement takes the stored texts and calls `propertyMapPoint`
   itself: meets AC1 and design 4.2.** The diagram puts the call in the
   feature's data; moving it into the pure rule is what lets a unit test
   pin "once, and nothing else" (the developer's source scan; QA's lazy
   iterable walked once). `overview_data.dart` (S04-14/15) only maps rows.
3. **Every fit carries `overviewFitPadding` and `maxZoom: propertyZoom`:
   meets AC4 and 4.5.** AC4 names them for the "two or more" row and
   doesn't exclude the others; for a box the size of Texas they change
   nothing, and for one point near the state's edge the padding keeps its
   box on screen. `propertyZoom` moved to `overview.dart` so the pure rule
   can read it (AC7), with one declaration and callers unchanged (above).
4. **`texasBounds` is 25.8 to 36.6°N and 106.7 to 93.5°W: meets the
   notes ("round it outward") and design 2.** Each edge moved outward
   (25.84 → 25.8, 36.50 → 36.6, 106.65 → 106.7, 93.51 → 93.5°W). Two
   decimals would cut the Panhandle's line (36.5007°N) and the Sabine
   (about 93.508°W), so a tenth is the smallest outward step that holds
   both. QA ran it against the design's data files: the 1:50m outline
   (459 points) reaches 25.8705 to 36.5012°N and 106.6683 to 93.5306°W,
   and the 1:10m county lines (4,437 points and 254 label points) 25.8439
   to 36.5002°N and 106.6622 to 93.5148°W; every point is inside. S04-17
   AC5 still checks the shipped outline.
5. **Boxes centered on their anchors: meets AC3 and design 4.2.** AC3
   itself says "centered on their anchors". The drawn marker (disc 32 dp,
   its center on the point, label below) puts the box 12 dp lower than
   the centered one, the same for every marker, and overlap is unchanged
   by moving both boxes alike; QA's AC3 test checks both placements. This
   holds while S04-13 keeps the whole marker within 96 by 56 dp and the
   disc's center on the point (observation 49).
6. **A group's `name` and `approximate` are its anchor's: meets AC5 and
   Q172.** The `label` is what says "3 properties", and Q172 draws both
   point sources alike, so S04-13 can ignore `approximate` on the
   overview.

### Review of the code against CLAUDE.md and the decisions (round 13)

| Rule | Finding |
| --- | --- |
| The domain stays pure | `overview.dart` imports four `core/domain/map/` files, reads no clock or time zone, and passes `domainViolations`; the imports and layers tests pass. |
| D21, D29 | The overview is a pure `MapScene`: grouping is one pure function of points, zoom and the box; the scene carries members, label and selection; nothing in `surface/` changed, so no renderer groups or makes a label. |
| D22 | One `propertyMapPoint` call per property; nothing else reads the columns. |
| D26 | No picture or symbol changed; the marker keeps its fixed picture. |
| No feature imports another (D10) | No feature file changed. |
| One write path (D5), D16 | Nothing is written; no stored text is rewritten. |
| Stored names never change (D6) | No schema, column, stored value, setting key or backup content changed. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| American spelling (O34) | The diff, QA's tests and this report pass the spelling guard. |
| Dead code | `propertyCountLabel(1)` ("1 property") isn't used by the scene, which shows the name for one; harmless and tested by nothing. Everything else is used. |
| Obvious bugs | None. `SceneProperty` accepts `memberIds` that don't start with `propertyId`; only `buildOverviewScene` passes them, and it always puts the anchor first. |

### The proposed county lines (D32 to D34, not accepted)

Not tested against. Nothing in S04-12 blocks them:

- `SceneReferenceLine` is `id` and `rings`; the proposal has one run of
  points with a color and a width, and `MapScene.referenceLabels`. The
  type is used only by `buildOverviewScene` and the tests, nothing is
  stored, and a ring is already drawn as one open run, so reshaping it,
  or adding a color and width with defaults and a second list, is local
  to `map_scene.dart` and the two S04-12 test files.
- `texasBounds` already holds every point of the 1:10m file (above);
  the proposed values (25.84 to 36.51°N, 106.67 to 93.51°W) are inside
  it, so S04-17's proposed AC6 holds as is, or is a one-line change if
  the exact values are wanted.
- D33's names give way to markers' boxes. Those need the box as drawn,
  not centered (observation 49).

### Defects (round 13)

None.

### Observations (round 13; not defects)

Numbered on from round 12.

48. **A property whose only shape is a boundary this version can't read
    is "Not placed" on the overview, not "Shape can't be shown in this
    version"** (S04-12 AC1's wording; minor, for the analyst before
    S04-16). AC1 lists "a stored point or boundary this version can't
    read" as a reason, but also asks for one `propertyMapPoint` call and
    no second reading, and `propertyMapPoint` (D22, S04-2 AC4) gives none
    for that property. The developer followed design 4.4 and D22; so
    does Property details. To decide: amend AC1's words to "a stored
    point" (as design 4.4), or have S04-16 extend `propertyMapPoint`'s
    result to name an unreadable boundary (which changes what S04-2 AC4
    shows, so it needs the owner). Rare: only a boundary written by a
    newer version, and "Place on map" still works for it.
49. **The marker's real box, for S04-13 and the proposed county names**
    (trivial, for the analyst). S04-12's grouping uses boxes centered on
    the anchors (AC3), which is right as long as every marker's drawn box
    is the centered one moved by the same amount. S04-13 should pin that
    the label never widens the marker past 96 dp (ellipsized) nor the
    whole past 56 dp, and that the disc's center is on the point. A rule
    that places other things around markers (the proposed D33's county
    names) needs the box as drawn, 12 dp lower than the centered one,
    not the centered one; a named offset beside the two constants would
    keep both rules on one box.

### The owner's phone steps (round 13)

None. S04-12 has no screen; S04-13 to S04-16 draw what it decides.

### Sprint 4 (v0.4.0) status after round 13

- S04-12: **Done**. All seven criteria pass; no defect.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 14: S04-43

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 98236af` ("Merge S04-43 into
sprint-04"; the developer's commits are `fdc7f01`, the pages, and
`450ae8b`, the sheets, the guard and the scan, on `5a0aca8`). QA touched
no file under `app/lib/`. S04-13 was being built alongside in another
worktree; QA touched none of its files.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-43 Every form's last controls stay above Android's navigation bar | 6 | 5 | 0 | 1 (AC6, Needs device) | Done |

### Results of analyze and test (round 14)

Run from `app/` after `git reset --hard 98236af`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's new test file and its fix of one row in `test/support/system_bar_surfaces.dart` |
| `flutter analyze` | No issues found! (at the base, and again with QA's changes in place) |
| `flutter test` (UTC) | All tests passed: 7131 passed, 12 skipped, 0 failed (48:29), once, at the end, with QA's tests and its row fix in place. Without QA's 75 tests that is 7056 passed. (The developer's 6,992 was counted on `d881d52`; the merge base `5a0aca8` has later rounds' tests too.) A first run, started before QA's file existed, was stopped at 29:27 by the session's 30-minute limit for background commands (2245 passed by then, no failure; the one "loading … [E]" line is the stop itself), so it doesn't count. The spelling guard (`american_spelling_test.dart`, `american_spelling_qa_test.dart`) passed again after the report and the sprint file were written |

QA added 75 tests in one new file and fixed one row of the guard's list;
all run and pass. No production code changed. Both files are formatted
with `dart format` (the list's file was formatted at the base too).

- `app/test/qa_s04_43_system_bar_test.dart` (75 widget tests): a tap at
  the center of every control that shows reaches it, and no text shows
  under the bar, on each of the 55 opened rows of the guard's list (the
  48 dp bar, 360 x 640, light); five forms' last dropdown opened just
  above the bar; the router's not-found page; a snack bar's action on
  About; the Map tab's five sheets inside the shell (10, at two views);
  Switch property from the Map tab; and the keyboard over gesture
  navigation's 24 dp bar (2).
- `app/test/support/system_bar_surfaces.dart`: the row "Edit plan: a new
  practice" now opens the form as the user does (Edit plan, step 4, "Add
  custom practice"), and its `shows` finds the form's fields
  (observation 50). Its four guard tests and the scan's nine pass.

### What the change did

`git diff 5a0aca8 98236af -- app/lib`: 20 files; no schema, stored name
or value, text, route or package change. Nothing in `core/map/`,
`core/domain/map/` or `features/map/map_screen.dart` changed.

- New `core/widgets/system_bar.dart`: `padAboveSystemBar(context,
  padding)` returns `padding` with `MediaQuery.paddingOf(context).bottom`
  added to its bottom.
- 18 pages' scroll views take it in place of their own padding (one line
  and the import each): Add and Edit property, Property details, the
  entry form (Log work and Edit entry), the Entry screen, Pick a practice,
  Location on map, the feature form, Map icons and its picker, the chore
  editor, Repeating chores, the Agenda, the practice editor, the Plan
  screen, Backup (both lists), About, Reminders, the address lookup check
  and the restore's recovery screen.
- One sheet: the "Plan files" list (`core/widgets/plan_files.dart`).

No existing test changed: the developer's seven test files are all new
(`git diff --stat 5a0aca8 98236af -- app/test`).

### S04-43 Every form's last controls stay above Android's navigation bar

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer: `S04-43 AC1: …` (165 in `system_bar_guard_test.dart`): the 55 opened rows of `barSurfaces` (34 routes with Edit plan as its five steps, the county picker, Location on map, Licenses, the restore's recovery screen, 11 sheets with the feature sheet pulled up, and the dialogs "Remove B.pdf?" and Caption) over `GuardWorld` (two owner cards, two accounts, a plan of four practices with A.pdf and B.pdf, an entry with three photos, two receipts and two places, two features with photos, a chore), at 360 x 640 1.0x light, 320 x 640 2.0x and dark, with a 48 dp inset set as the view's padding and view padding (3.0 physical pixels per dp) and Roboto loaded. `expectClearOfBar` scrolls each vertical scroll view to its end, checks that every button, icon button, FAB, text field, checkbox, switch, slider and ink well with a tap on the top surface ends at or above 592 dp, and hit-tests the center of the last. The other 20 dialogs rely on `showDialog`'s `SafeArea` (the scan refuses `useSafeArea:` other than `true`). QA, read: every control in `lib/` is one of those kinds (no `GestureDetector`, `Radio` or `Listener` widget in `lib/`). QA, widget: on all 55 rows a tap at the center of every control that shows reaches it (not only the last), and no text shows under the bar. QA found that the row "Edit plan: a new practice" opened a screen saying "These plan changes are no longer open." with only the back button, and fixed it (observation 50); the new practice form now passes at the four views. QA, widget, things neither the guard nor the scan opens: the last dropdown of Edit property, unplanned Log work (the activity and unit dropdowns), a chore, a map feature's form and a new practice, each scrolled to just above the bar or as low as the form goes, opens a menu whose items all end above 592 dp, and a tap reaches the last item (observation 52); the router's not-found page (`errorBuilder`, not in the scan) keeps "Go to Home" above the bar; on About, a link tapped while offline shows "Copy link" above the bar, and a tap on it copies the link. Wizard button bars (`WizardStepBody`, `SafeArea(top: false)`) and Place on map's bar (`SafeArea(top: false)`) were read and are checked by the guard's rows. | PASS |
| 2 | Developer: the guard's fourth view, a 24 dp inset (55 tests); `S04-43 AC2: …` (4 in `system_bar_shell_keyboard_test.dart`): Add property, Backup, About and Reminders keep their own padding with no inset and add exactly 48 dp with the bar; `system_bar_test.dart` (4): the helper adds nothing with no inset, 48 or 24 dp with the bar, nothing with the keyboard over the bar, and nothing inside a `Scaffold` with a navigation bar. No existing test changed, and every layout test passes in the full run. QA, read: the 8 pages padded without a failing case (the Entry screen, Location on map, the Plan screen, Reminders, Repeating chores, the Agenda, the feature form, the lookup check) are all routes outside the shell, none inside a `SafeArea`, so the helper adds the bar's height there and nothing anywhere else; each list's end reaches the screen's bottom edge, so without it a longer list (or one ending with a control) would end under the bar. QA, widget: on each of them, scrolled to the end, no text shows under the bar. Harmless, and right. | PASS |
| 3 | Developer: `S04-43 AC3: …` (12): each of the four tabs at 360 and at 320 with 2.0x text: the shell's bar ends at the screen's bottom, is 80 dp plus the inset once, its items end at 592 dp with their tops at the bar's top, and every other control ends above the bar; Home's "Log work" FAB ends above the bar, is at least 48 dp high, and a tap opens Pick a practice; the Map tab's drawing bar (Add, Line) ends above the shell's bar. QA, read: the Map tab's sheets (`showFeatureSheet`, `showMapFiltersSheet`, `showAddToMapSheet`, `showBoundarySheet`, `showBoundaryFinishSheet`) don't pass `useRootNavigator`, so they open in the Map branch's navigator inside the shell's body, whose `MediaQuery` has no bottom padding (the `Scaffold` with a `bottomNavigationBar` removes it); `MapScreen` is built only in the shell's Map branch, and no route outside the shell opens a sheet over a map (Place on map opens none). QA, widget: each of the five sheets, including Filters (`isScrollControlled: true`) and the feature sheet pulled up (`DraggableScrollableSheet`), at 360 x 640 and at 320 x 640 with 2.0x text, ends exactly at the shell's bar's top, and every control in it ends above that. Switch property (`useRootNavigator: true`, `isScrollControlled: true`) opened from the Map tab covers the shell's bar down to the screen's edge, and its own `SafeArea` keeps its controls above 592 dp; a tap reaches the last. | PASS |
| 4 | Developer: `S04-43 AC4: …` (6): Add property, Edit property, Log work and Edit entry scrolled to the end with a 300 dp keyboard over the 48 dp bar end exactly where they end with no bar, less than 48 dp above the keyboard's top; D04-5 criterion 1 with the bar under a 280 dp keyboard, both starts (Street address, the heading and the first suggestion between the app bar and the keyboard). QA, read: the engine reports `padding.bottom` as `max(0, viewPadding.bottom - viewInsets.bottom)` (`sky_engine/lib/ui/hooks.dart`, lines 236 to 239), which `GuardView.apply` copies, and the helper reads `paddingOf`, not `viewPaddingOf`. QA, widget: with the 24 dp gesture bar under a 300 dp keyboard (padding 0, view padding 24), Add property and Log work end where they end with no bar, at or above the keyboard's top. The D04-5, D04-7, D04-8 and S04-27 AC4 tests (`address_suggestions_keyboard_test.dart`, `address_suggestions_keyboard_qa_test.dart`, `address_form_fixes_test.dart`, `address_form_round7_qa_test.dart`, `address_suggestions_test.dart`) aren't in the diff and pass in the full run. | PASS |
| 5 | Developer: `S04-43 AC5: …` (9 in `system_bar_scan_test.dart`, with `surface_scan.dart` on the analyzer's `parseString`): every route, page, sheet and dialog in `lib/` is on the list, none passes `useSafeArea:` other than a literal `true`, and every row's key is still found; each kind is found (at least 34 routes, and five named keys); taking any key off the list fails with "is not on the guard's list"; a row whose surface has gone fails; a sample source gives GoRoutes by nested path (one with only a redirect is no page), pages (`MaterialPageRoute`, `Navigator.push` of a route built elsewhere, `showLicensePage`, an app's `home:`), and sheets and dialogs numbered within a declaration, refusing `false` and a variable; only dialogs go unopened; every page and sheet found is opened. QA, probe (on a copy of `lib/` in the scratchpad, so `lib/` never changed): a new `GoRoute(path: '/qa-probe', builder: …)` in `app.dart` and a new `showModalBottomSheet` without `useSafeArea` each fail with "is not on the guard's list", and one with `useSafeArea: false` fails with that and "passes useSafeArea: false". `showGeneralDialog`, `showAdaptiveDialog`, `showCupertinoModalPopup`, `Scaffold.of(context).showBottomSheet` and a built route pushed through a variable not named for the navigator (`nav.push(route)`) aren't found; none is used in `lib/` today, and AC5 names none of them (observation 51). | PASS |
| 6 | The owner's phone with 3-button navigation, and one form with gesture navigation; no device here. The steps are below. | Needs device |

#### The developer's readings

1. **The Map tab's sheets needed no change: confirmed** (AC3 above, read
   and tested at two views).
2. **Nothing on the Map tab ends under the bar; nothing left for
   Developer 1: confirmed.** The guard's Map row and AC3's tests pass;
   `map_screen.dart` isn't in the diff.
3. **Eight pages padded without a failing case: harmless** (AC2 above).
4. **Dialogs:** `showDialog`, `showDatePicker` and `showTimePicker` keep
   their dialogs in a `SafeArea`; popup menus keep within the padding;
   `showGeneralDialog` and `showMenu` aren't called in `lib/`. Agreed.
5. **An omitted `useSafeArea` is Flutter's default (`false`, which drops
   only the top inset), and AC5 refuses only `false` passed: as
   written.** Whether such a sheet keeps its bottom clear is the guard's
   check, and the scan forces it onto the list (QA's probe).
6. **The test font's overflows at 2.0x:** not seen with Roboto; not
   defects.

### Review of the code against CLAUDE.md and the decisions (round 14)

| Rule | Finding |
| --- | --- |
| The domain stays pure | No domain file changed. |
| No feature imports another (D10) | Each page imports only `core/widgets/system_bar.dart`; the layers test passes. |
| One write path (D5) | Nothing is written. |
| Stored names never change (D6) | No schema, column, stored value, setting key, route or backup content changed. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package (`analyzer` was already a dev dependency, D03-50). |
| Large touch targets (NFR-5) | Every control keeps its size and now lies above the bar; Home's quick add is above the shell's bar. |
| American spelling (O34) | The diff, QA's test and this report pass the spelling guard. |
| Dead code | None. 19 files call the helper. |
| Obvious bugs | None. `paddingOf` (not `viewPaddingOf`) is right with the keyboard up; inside the shell and inside a `SafeArea` it adds nothing, so nothing doubles. |

### Defects (round 14)

None.

### Observations (round 14; not defects)

Numbered on from round 13.

50. **The guard's row "Edit plan: a new practice" didn't reach the form;
    QA fixed it** (minor, test only). It pushed
    `AppRoutes.newPractice(…, mode: editPlan)` with no plan changes open,
    so the screen said "These plan changes are no longer open." with only
    the back button, and `shows: find.byType(PracticeEditorScreen)` still
    matched. The new practice form is the same `_PracticeForm` as the
    practice editor, which the guard did check, so nothing in the app was
    missed. The row now opens Edit plan, step 4, "Add custom practice",
    and `shows` finds the form's text fields. For later rows (S04-15,
    S04-16, S04-19, S04-33, S04-44): a `shows` that names only the
    screen's type also matches its empty or error state; name something
    only the full surface has.
51. **What the scan doesn't find** (minor, for the developer, before a
    story first uses one). It finds `GoRoute`s, page routes,
    `Navigator…push`, `showLicensePage`, an app's `home:`,
    `showModalBottomSheet` and `showDialog`, as AC5 asks. It misses
    `showGeneralDialog`, `showAdaptiveDialog`, `showCupertinoModalPopup`,
    a persistent `showBottomSheet`, a route pushed through a variable not
    named for the navigator, calls through an import prefix, and the
    router's `errorBuilder` (the not-found page, which is in a `SafeArea`
    and which QA's test checks). None of the others is used in `lib/`
    today. Adding them to `surface_scan.dart` would close the gap before
    anyone uses them.
52. **Dropdown menus keep 48 dp from the screen's bottom edge, not from
    the bar** (trivial, Flutter's behavior). A `DropdownButton`'s menu
    removes the padding and stops one menu item (48 dp) above the
    screen's bottom, so with 3-button navigation's 48 dp bar it ends
    exactly at the bar's top (QA's five tests pass), and with gesture
    navigation it is clear by 24 dp. On a phone whose bar is taller than
    48 dp, the bar would cover part of a long menu's last row; the menu
    scrolls, so that row can still be reached.
53. **How strong the guard's checks are** (trivial, for the developer).
    The guard hit-tests only the lowest control on the top route. For a
    sheet inside the shell that is the shell's navigation item at
    592 dp, not the sheet's last control; and since nothing in a test
    draws over the bottom 48 dp, the hit test only confirms that nothing
    else covers the control. The position check is what catches the bar,
    and it is sound (clipped by every viewport, all controls on the top
    route). QA's file adds a hit test of every control on every row, the
    sheets' bottoms against the shell's bar, and a check that no text
    shows under the bar; all pass. The AC2 and AC4 tests (and QA's AC4
    test) seed two worlds in one test, so drift prints its "created the
    database class AppDatabase multiple times" warning; noise only.

### The owner's phone steps (round 14)

S04-43 AC6, on the owner's phone with a build that has S04-43 (v0.4.0):

1. Note the phone's model and Android version (Settings, About phone).
2. Turn on 3-button navigation: Settings, System, Navigation mode (on
   some phones Settings, Display, Navigation bar), "3-button navigation".
3. Use a property with an owner, a saved plan, a logged entry, a map
   feature and a repeating chore (the owner's own data is enough).
4. On each screen below, scroll to the very end, check that the last
   button or field is wholly above the three buttons, and tap it (after
   a Save that shouldn't save, tap Back instead, or undo the change):
   1. Add property: Properties tab, "Add property".
   2. Edit property: Home, the menu (three dots), "Edit property".
   3. The entry form: Home, "Log work", pick a practice.
   4. A chore: Home, the menu, "Reminders", "Repeating chores", tap a
      chore; then "Add chore".
   5. A map feature's form: Map tab, tap a feature, "Edit".
   6. A map feature's sheet pulled up: Map tab, tap a feature, drag the
      sheet up as far as it goes.
   7. Filters: Map tab, the filter button.
   8. Add photos: Entries tab, open an entry, Edit (the pencil), "Add
      photos"; the sheet's last choice.
   9. Switch property: tap the property's name at the top of Home, and
      once at the top of the Map tab.
   10. Reminders: Home, the menu, "Reminders".
   11. Backup: Home, the menu, "Backup and restore".
   12. About: Home, the menu, "About"; the last link, and "Licenses".
   13. The practice editor: Home, the menu, "View plan", "Edit plan",
       "Next" to step 4, tap a practice; then, back on step 4, "Add
       custom practice".
5. On the entry form and on Add property, tap the last text field so the
   keyboard opens: no empty band the height of the three buttons shows
   between the form and the keyboard.
6. Switch to gesture navigation (step 2, "Gesture navigation") and repeat
   Edit property: its last control is above the gesture line and
   responds to a tap.
7. Record the phone, its Android version, the navigation modes tried and
   any screen whose last control was covered.

### Sprint 4 (v0.4.0) status after round 14

- S04-43: **Done**. Criteria 1 to 5 pass; AC6 is Needs device (the
  owner's phone with 3-button navigation, steps above); no defect.
- S04-12: Done (round 13). S04-36: Done (round 11). S04-39: Done
  (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 15: S04-13

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard f75b6d3` ("Merge S04-13 into
sprint-04"; the developer's commit is `667494e`, built on `7b26579`;
`f75b6d3` also has S04-43, merged at `98236af`). `git diff 98236af
f75b6d3 -- app/lib app/test` is exactly the developer's seven code and
test files, and `git diff 667494e f75b6d3` of those files is empty, so
the merge changed nothing of S04-13's. QA touched no file under
`app/lib/`.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-13 The surface draws and reports property markers | 8 | 8 | 0 | 0 | Done |

### Results of analyze and test (round 15)

Run from `app/` after `git reset --hard f75b6d3`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's one new test file |
| `flutter analyze` | No issues found! (with QA's file in place) |
| `flutter test` (UTC) | All tests passed: 7103 passed, 12 skipped, 0 failed (41:44, 17:22 to 18:04, with `--reporter expanded`, while another QA run shared the machine). This run started before QA's file was written, so it is `f75b6d3` as merged: the developer's 6,824 at `7b26579` plus S04-43's tests. QA's file then ran alone: 15 passed. With it, 7118 passed and 12 skipped. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed; no flake this time |
| Run alone after the report and the sprint file were written | `overview_marker_round15_qa_test.dart` 15 passed; `overview_marker_surface_test.dart` 47; `property_marker_surface_test.dart` (S04-4 AC4) 6; `map_imports_test.dart` 4; `american_spelling_test.dart` 8 and `american_spelling_qa_test.dart` 3; `system_bar_guard_test.dart` 220; `system_bar_scan_test.dart` 9. All passed |

QA added 15 tests in one new file; all run and pass. No production
code, fixture or existing test was changed. The file is formatted with
`dart format`.

- `app/test/core/map/overview_marker_round15_qa_test.dart` (15 widget
  tests on the real surface with blank tiles): the label's text-size
  cap at six scales (AC8), the screen reader's full name at three
  (AC3, NFR-10), taps with `onPropertyTap` alone, a marker over an
  area, a marker whose point is just above the map's edge (AC1, AC2),
  the unlabeled marker with and without the callback (AC1 to AC3,
  S04-4 AC4), and a point's capped fit before the map is on screen
  (AC6).

### What the change did

`git diff 7b26579 667494e -- app/lib app/test`: five files under `lib/`,
the fake surface and one new test file; no existing test changed. No
schema, stored name or value, `local_settings` key, backup content,
route, screen, page, sheet, dialog or package changed, and nothing calls
`onPropertyTap` or passes a label yet (S04-15 will).

- `core/domain/map/overview.dart`: `overviewMarkerBoxOffset = 12.0`.
- `core/map/map_scene.dart`: `referenceLineColor = 0x99FFFFFF` and
  `referenceLineWidth = 1.5`.
- `core/map/map_surface.dart`: `MapSurface.onPropertyTap`;
  `FitToBounds.maxZoom` (in `==`, `hashCode`, `toString`).
- `core/map/property_marker.dart`: `PropertyMarker` gains `count` and
  `selected` (defaults draw it as before); new `LabeledPropertyMarker`
  (`discCenter`, the label's pill) and five label constants.
- `core/map/surface/flutter_map_surface.dart`: `_propertyMarker` (the
  labeled box placed with `Marker.computePixelAlignment`, or the 32 dp
  disc; an opaque `MetaData` with `_PropertyTag` when `onPropertyTap` is
  set, else `IgnorePointer`), `_PropertyHit` in `_hitAt` and
  `_onMapTap`, the map's `onTap` also set for `onPropertyTap` alone, the
  `reference-layer` `PolylineLayer` under `IgnorePointer` first in
  `_sceneLayers` (whose cache key gains `scene.reference` and whether
  `onPropertyTap` is set), and `_capZoom` in `initialCameraFit` and
  `_CameraView.apply`.
- `test/support/fake_map_surface.dart`: `FakeMapSurface.tapProperty`;
  `FakeCameraView` keeps a fit's `maxZoom`.

### S04-13 The surface draws and reports property markers

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer: `S04-13 AC1: …` (7 in `overview_marker_surface_test.dart`, real surface, blank tiles): the house (`propertyMarkerPicture`) on the white 32 dp disc with the label under it, one line, white on the `0xCC000000` pill, inside the box; a long name ellipsized in the box; at 2.0 the label stays one line in the box; "3" and "50" in the disc with no house, "3 properties" and "50 properties" under it; the disc's center on an off-center point within 0.5 dp at zoom 8 and at zoom 12, against flutter_map's own projection; with no label the 32 dp marker with no alignment, no text but the credit, the house and the normal outline. QA, widget: without `onPropertyTap`, the unlabeled marker's `Marker` is 32 by 32 with no alignment and an `IgnorePointer` child, no `MetaData` is in the tree, its label "Property location, Home Ranch" is read with the map's node (as v0.3.1's, whose widget structure was the same), it is no button, and a tap on it reaches the map; a labeled marker whose point is 30 dp above the map's top edge (so the box centered on the point would be off screen) still draws its label, which takes the tap, because flutter_map 8.3.2's `MarkerLayer` culls by the aligned box (read: `marker_layer.dart`, lines 107 to 130). | PASS |
| 2 | Developer: `S04-13 AC2: …` (8): taps on the disc, the label and the box's four corners report the anchor's id and nothing else; just outside reaches the map; the report waits for the double-tap wait; a double tap zooms one level and reports nothing; a long-press reaches the map at its point; without `onPropertyTap` a tap on a labeled marker reaches the map; with it an unlabeled marker reports from its 48 dp target; a feature point above a marker keeps its tap and the label below stays the marker's. S04-4 AC4's tests (`property_marker_surface_test.dart`) aren't in the diff and pass in the full run. QA, widget: with `onPropertyTap` the surface's only callback (no `onTap`, `onFeatureTap` or `onLongPress`), a tap on the label reports the id, and a tap elsewhere does nothing and throws nothing (the map's `onTap` is now set for `onPropertyTap` alone); a marker over a tappable area takes taps on its label and in its box's empty top-left corner, and the area takes a tap 30 dp below the box, with nothing reaching the map. | PASS |
| 3 | Developer: `S04-13 AC3: …` (4): the box and its semantics node are at least 48 dp each way and `androidTapTargetGuideline` passes; a button named "Hilltop Ranch" and one named "3 properties", whose tap action reports the anchor's id; without `onPropertyTap`, a label and not a button. QA, widget (NFR-10): at text scales 1.0, 1.3 and 2.0, "Rancho Las Golondrinas on the Upper Frio River", ellipsized on screen (`didExceedMaxLines`), is read in full as one button node with a tap action, the pill's text isn't read a second time (one node has the label), and the semantics tap reports the id. With `onPropertyTap`, the unlabeled marker is a 48 by 48 button "Property location, Home Ranch" with a tap action that reports its id, its disc still 32 dp on the point, and `androidTapTargetGuideline` passes. | PASS |
| 4 | Developer: `S04-13 AC4: …` (2): from `groupOverviewMarkers` and `buildOverviewScene` with a selection, the selected marker has `selectedPointOutlineWidth` (4 dp), the other `pointOutlineWidth`, and is last in the marker layer; of two overlapping markers built by hand, the selected (last) takes the tap in the overlap and is painted after the other. Reading: the selected outline keeps the black `pointOutlineColor` at the selected width (below, reading 3). | PASS |
| 5 | Developer: `S04-13 AC5: …` (4): the `reference-layer` is the map's second child, straight after the tiles and before the boundary, areas, lines, markers, points, handles, sketch and "my location" layers; 1.5 dp and `0x99FFFFFF` (alpha 0.6, white), from the named constants; one line per ring; a tap and a long-press on a line reach the map with feature taps on; no layer without reference lines. Read: the layer is under `IgnorePointer`, and its `PolylineLayer` has no hit notifier. | PASS |
| 6 | Developer: `S04-13 AC6: …` (5): a small area's fit with `maxZoom: 12` stops at 12, and at `propertyZoom`, and without one goes deeper; a `maxZoom` deeper than the fit changes nothing; a fit asked for before the map is on screen keeps it; a point's fit goes to `pointZoom`, or to `maxZoom` when less; `FitToBounds`' `==`, `hashCode` and `toString`. QA, widget: a point's fit asked for before the map is on screen (no `initialCameraFit`; applied when the controller attaches) goes to 12 with `maxZoom: 12`, centered on the point, and to `pointZoom` without one. | PASS |
| 7 | Developer: `S04-13 AC7: …` (4): `textContrastGuideline` passes in `lightTheme` and in `darkTheme` with a single and a group marker, after checking both labels are hit-testable text; `FakeMapSurface.tapProperty` reports the anchor and throws `StateError` for a non-anchor member, an unknown id and a surface without the callback; the fake camera keeps a fit's deepest zoom. `map_imports_test.dart` isn't in the diff and passes; read: `property_marker.dart` imports `material_ui`, `core/domain/map/` files, `map_scene.dart` and `map_symbol_icon.dart`, not flutter_map, and only `surface/` names flutter_map. The fake and the real surface agree on what can be tapped (a drawn marker's anchor, with the callback) and on the cap; see observation 55 for the fake camera's zoom. | PASS |
| 8 | Developer: `S04-13 AC8: …` (13): `overviewMarkerBoxOffset` (12) and `discCenter` (48, 16) agree with the 32 dp disc; and at text scales 1.0, 1.3 and 2.0, bold text off and on, unselected and selected (12 tests), "Hilltop", "Rancho Las Golondrinas on the Upper Frio River", "3 properties" and "50 properties": the drawn box is the 96 by 56 box centered on the point moved 12 dp down (within 0.5 dp), horizontally centered; the disc's center on the point; the disc, the house or count, the label and the pill inside the box; the outline drawn inside the disc (`strokeAlignInside`), 4 dp when selected; the long name ellipsized; the pill no wider than 96 dp; bold applied when on; the label's own height fits its laid-out rectangle; no exception; and the four boxes don't overlap. QA, widget: at text scales 0.85, 1.0, 1.3, 1.5, 2.0 and 3.0, with "Hilltop", a 34-letter single word (ellipsized with no space to break at), the long name and "50 properties", the label's text is 12 sp times min(scale, 1.3) (`RenderParagraph.textScaler`), its style has `height: 1.2` and `maxLines` 1, it is one line no taller than 12 × min(scale, 1.3) × 1.2 rounded up (19 dp at 1.3 and above; the engine rounds a line to whole dp, so the pill takes 23 of the 24 dp under the disc), the disc stays 32 by 32, and the disc, the "50", the label and the pill are inside the box, with no exception. | PASS |

#### The developer's readings

1. **The label follows text size only up to `propertyLabelMaxTextScale`
   (1.3), on its own line height (1.2): meets AC8, and NFR-10 as the
   map's credit does (D03-111).** Everything drawn stays in the 96 by
   56 dp box at every scale QA tried, to 3.0, and with bold text; the
   disc and the count don't grow (the count is scaled down to fit the
   disc). The full name stays available: the screen reader hears it in
   full as the marker's one button at 1.0, 1.3 and 2.0 (QA's tests),
   and S04-15 AC4's sheet shows it on two lines. A user at 200% text sees
   the label at 130%; whether that reads well outdoors is S04-15 AC12's
   phone check (observation 54). The line-height fix is real: with the
   theme's 1.43 the line at 1.3 is 22.3 dp, past the 20 dp the pill's
   padding leaves for it.
2. **`overviewMarkerBoxOffset = 12.0` in `overview.dart`, `discCenter`
   derived from it: meets the story's note.** `pointDiscDiameter` lives
   in `core/map/map_scene.dart`, which the domain may not import
   (CLAUDE.md), so the offset is a literal in the domain and the
   developer's unit test pins that it equals half the box's height less
   half the disc. A later rule that places things around markers (the
   proposed county names) can read it there.
3. **AC4's "wider outline" is the selected width in the marker's black,
   not the selected points' white: meets AC4.** A white outline on the
   white disc would only make it look larger. S04-15's phone check
   confirms it reads as selected.
4. **`onPropertyTap` also makes an unlabeled marker tappable, in a 48 dp
   target centered on the disc; with nothing passed, it is exactly
   v0.3.1's: meets AC2 and S04-4 AC4.** Read: without the callback the
   own map's `Marker` is 32 by 32, no alignment, `IgnorePointer` over
   the same `Semantics` label and the disc (a `Center` around a 32 dp
   child in a 32 dp box changes nothing), and `PropertyMarker()`'s
   defaults are v0.3.1's; QA's test pins the size, the `IgnorePointer`,
   no `MetaData`, the label and the tap reaching the map. With it, QA's
   test pins the 48 dp button and its action.
5. **The drawn order is the scene's (D29): meets AC4.** The surface
   never reorders; `buildOverviewScene` puts the selected one last.
6. **AC6's cap also applies to a single point: meets AC6** ("never goes
   deeper than it"). The developer's test checks it live and QA's before
   the map is on screen.

### Review of the code against CLAUDE.md and the decisions (round 15)

| Rule | Finding |
| --- | --- |
| D21 | flutter_map and latlong2 stay in `core/map/surface/`; `property_marker.dart`, `map_surface.dart` and `map_scene.dart` name neither; `map_imports_test.dart` passes. |
| D26 | The marker draws `propertyMarkerPicture` only; a group shows its count from `memberIds.length`, never a chosen picture. |
| D29 | The renderer draws the scene's markers in its order with its labels and selection; it never groups, makes a label or chooses a picture (the label falls back to `name` only inside `LabeledPropertyMarker`, which the surface builds only for a labeled property). |
| The domain stays pure | `overview.dart` gained one constant; no import changed. |
| No feature imports another (D10) | No feature file changed. |
| Stored names never change (D6), D16 | Nothing is stored or read from storage. |
| Offline, secrets, packages | Nothing needs the network (tiles come from the existing tile source); no secret; no package. |
| NFR-5 | Labeled box 96 by 56 dp; unlabeled tappable target 48 dp; `textContrastGuideline` passes in both themes. |
| American spelling (O34) | The diff, QA's test and this report pass the spelling guard. |
| Dead code | None found. |
| Obvious bugs | None. A tap anywhere in the 96 by 56 box, its empty corners included, is the marker's, as AC2 and design 4.2 say ("one box … and one touch target"). Two doc-comment lines run past 80 columns (observation 56). |

### S04-43's guard and scan at `f75b6d3`

S04-13 adds no page, sheet, dialog or route (read: no `showDialog`,
`showModalBottomSheet`, `Navigator`, `GoRoute` or `Scaffold` in the
diff under `lib/`). S04-43's `system_bar_guard_test.dart`,
`system_bar_scan_test.dart`, `system_bar_test.dart` and
`system_bar_shell_keyboard_test.dart` pass in the full run at `f75b6d3`,
and the guard (220) and the scan (9) pass again run alone with QA's
file in place. S04-13's new widgets are drawn inside the map surface,
not as a page, sheet or dialog, so there is nothing new for the guard
to list.

### The proposed county lines (D32, not accepted)

Not tested against. Nothing in S04-13 blocks D32:

- Opaque lines are the one constant `referenceLineColor` in
  `core/map/map_scene.dart` (`0x99FFFFFF` to `0xFFFFFFFF`); the layer
  reads it in one place, the `reference-layer` block of `_sceneLayers`.
  D32's per-line color and width (design 10.6) would become fields on
  `SceneReferenceLine`, with the two constants as the outline's values.
- D32's "nothing draws them deeper" than the file's `maxZoom` isn't the
  surface's job today: the layer draws every line at every zoom. The
  screen can drop the lines from the scene when it regroups (at each
  half level), or the layer can read the camera; either is local. If the
  screen builds a new `reference` list on each regroup, `_sceneLayers`
  rebuilds the line layer each time (its cache key holds the list by
  identity); design 10.6 already asks for the same list.
- D33's names give way to markers' boxes; they need the drawn box,
  `overviewMarkerBoxOffset` below the centered one, now named in
  `overview.dart`.

### Defects (round 15)

None.

### Observations (round 15; not defects)

Numbered from 54 (renumbered from 60 at the merge, after round 14's 50 to 53).

54. **At 200% text the overview's label shows at 130%** (minor, for the
    owner at S04-15 AC12's phone check). The marker's box is fixed by
    S04-12's grouping, so the label follows text size up to 1.3x, as the
    map's credit does (D03-111); the screen reader reads the full name
    and the sheet shows it. If names are hard to read on the phone at
    the user's size, S04-15 AC12 tunes the two box constants (a larger
    box groups more) or the cap.
55. **The fake camera's zoom after a fit isn't the real one** (trivial,
    for S04-15's tests). `FakeCameraView` puts every fit at zoom 15, or
    at `maxZoom` when that is less, whatever the bounds; the real
    surface fits the bounds (about zoom 5 for Texas) and puts a single
    point at `pointZoom` (17). Both honor the cap, so they agree on
    "never deeper than `maxZoom`", but a screen test that regroups by
    the zoom after an overview fit (S04-15 AC3) sees 15 or the cap on
    the fake, not the fit's zoom; it should set the fake camera's zoom
    itself. The fake also doesn't raise a cap below its `minZoom` to it,
    as flutter_map does. The fixed 15 is older than S04-13.
56. **Two doc comments run past 80 columns** (trivial, for the
    developer's next touch): `map_surface.dart`'s `MapSurface` class
    comment ("a point or a vertex handle's position while it is dragged
    and when the drag ends, and when") and `flutter_map_surface.dart`'s
    `FlutterMapSurface` comment ("lines, property markers, points,
    vertex handles and the "my location" dot, and the"). `dart format`
    doesn't reflow comments and the analyzer doesn't flag them.
57. **The own map's marker is read together with the map's credit**
    (trivial, unchanged from v0.3.1, for S04-18 if it is taken).
    Without `onPropertyTap`, "Property location, Home Ranch" has no
    semantics node of its own: it is merged into the map's node with the
    attribution, as in v0.3.1 (same widget structure). With the callback
    it is its own button. Nothing to change for S04-13.

### The owner's phone steps (round 15)

None for S04-13 alone: nothing passes a label or `onPropertyTap` yet.
S04-15's phone check covers the drawn markers (the selected outline's
look, the label's size at the phone's text size, the reference line's
opacity on imagery).

### Sprint 4 (v0.4.0) status after round 15

- S04-13: **Done**. All eight criteria pass; no defect.
- S04-12: Done (round 13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 16: S04-19

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 434380c` ("Merge QA round 15
(S04-13) into sprint-04"). The developer's commit is `dd6a0dd`, the
second parent of `c878ec1` ("Merge S04-19 into sprint-04"), built on
`98236af`. `git diff c878ec1^1 c878ec1 -- app` is exactly the developer's
14 code and test files; `git diff dd6a0dd c878ec1` of those files shows
only S04-13's own new test, and nothing under `app/lib/` changed from
`c878ec1` to `434380c`, so S04-13 and QA rounds 14 and 15 changed nothing
of S04-19's. QA touched no file under `app/lib/`. Developers were building
S04-14 and S04-41/S04-42 alongside, in their own worktrees.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-19 "Discard changes?": the guard, the entry form and a tapped reminder | 7 | 6 | 1 (AC5: D04-12) | 0 | Failed QA (D04-12 minor) |

### Results of analyze and test (round 16)

Run from `app/` after `git reset --hard 434380c`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place; QA first removed an unused import from its own file) |
| `flutter test` (UTC) | All tests passed: 7258 passed, 13 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the 572 files ran in five groups by folder (`test/features/map` and `log`; the other `test/features` folders; `test/core/data` and `test/drift`; `test/core/domain`, `catalog` and `platform`; `test/core/app`, `widgets`, `map` and the top-level files), two groups at a time, from 18:31 to 19:06 UTC (35 minutes; 63:34 of group time), on a machine shared with the two developers' runs: 1562 + 1156 + 1384 + 2186 + 970 passed, 3 + 0 + 1 + 5 + 4 skipped. The 13 skipped are the 12 from before this round and QA's D04-12 test. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed; no flake this time. A first attempt with `--total-shards` was stopped: each shard loads every file, which was too slow to fit in 30 minutes |
| Run alone after the report and the sprint file were written | `entry_form_discard_round16_qa_test.dart` 13 passed, 1 skipped (D04-12); `notification_popups_round16_qa_test.dart` 1; `system_bar_guard_test.dart` 220; `system_bar_scan_test.dart` 9; `american_spelling_test.dart` 8 and `american_spelling_qa_test.dart` 3; `tile_store_round5_qa_test.dart` 12. All passed |

QA added 15 tests in two new files (14 run, 1 skipped for D04-12). No
production code, fixture or existing test was changed. Both files are
formatted with `dart format`.

- `app/test/features/log/entry_form_discard_round16_qa_test.dart` (14
  widget tests): an unplanned edit filled with every input opens
  unchanged; a receipt's kind, a linked place, a photo's caption and its
  report setting are each a change and putting each back is none (AC1,
  AC3); the hidden end date (observation 59); Save waiting for a photo on
  a changed form, and for the position on an unchanged one (observation
  58), when a Home route is tapped; two changed forms asked by one tap; a
  Home tap over the changed form's open date picker; D04-12 (one skipped
  test of the expected behavior and two "today" tests, with and without a
  new photo); a launch payload's form and a form opened with `go`
  (observation 60); the Map branch's feature sheet after a Home tap for
  the same and for another property (observation 61).
- `app/test/core/app/notification_popups_round16_qa_test.dart` (1 widget
  test): Home's menu stays open over B's Home after a Home tap
  (observation 61).

### What the change did

`git diff c878ec1^1 c878ec1 -- app`: three new files and two changed
under `lib/`, one new row in S04-43's surface list, a new test helper,
four new test files, and two existing tests changed (below). No schema,
stored name or value, `local_settings` key, backup content, route,
package or catalog entry changed, and nothing is kept as a draft (D31).

- `core/domain/form_changes.dart` (new, pure; imports only
  `photos/photo_messages.dart`): `inputsChanged(opened, now)` (lists in
  order, sets and maps by content, anything else with `==`) and
  `DiscardTexts`.
- `core/app/form_guards.dart` (new): `FormGuard(ask:, discard:)`,
  `FormGuards` (`register`, `unregister`, and `mayReplaceStack`, which
  asks the last registered first, stops at the first "Keep editing", and
  only then runs every `discard`) and `formGuardsProvider`.
- `core/widgets/discard_guard.dart` (new): `askDiscardChanges` (the
  dialog, `scrollable: true`) and `DiscardGuard`: a `PopScope` whose
  `canPop` is true while unchanged; the snapshot of `inputs()` in
  `initState`, that is, in the guard's first build; a recheck on every
  build and on `listenable`; `this` registered while changed and not
  leaving; `_asking` shares one dialog between Back and the registry.
- `core/app/notifications.dart`: `openNotificationRoute(guards:)`; for
  Home's route, `mayReplaceStack()`, then `closeRootPopups` (pops the root
  navigator while its top route is a `PopupRoute`), then `go`.
- `features/log/entry_form_screen.dart`: `DiscardGuard` replaces the
  form's `PopScope` and `_canLeave`; `_inputs()`; `_askLeave` (the photo
  and file prompt when there are new files, else "Discard changes?");
  `_confirmLeave` now only asks (same title, text, gallery sentence,
  buttons and function name, so S04-43's row for it is unchanged);
  `_discardNew`.
- Tests changed: `notification_taps_qa_round8_test.dart` (observation
  121's test now expects "Discard changes?" over "Log work" first, taps
  "Discard", then checks everything it checked before: Creek Place's
  Home, no "Log work", nothing saved, Creek Place current) and
  `log_work_qa_test.dart` (two tests that pressed Back on a changed form
  to move on now go through `pageBackDiscarding`, which also checks that
  the dialog shows; what they test, the amount's layout and the
  guidelines, is untouched). Neither is weaker.

### S04-19 "Discard changes?": the guard, the entry form and a tapped reminder

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (`form_changes_test.dart`): the same inputs; typing a letter is a change and deleting it is none; choosing another value and then the first again; text untrimmed; chosen ids as sets in any order, a list never equal to a set or a map; maps by content; rows of records. Developer, widget: on the entry form, typing a letter and deleting it, and "Date range" on and off, leave nothing registered. QA, widget: on a filled edit, a receipt's kind (Letter, Other, Letter), the linked place (unchecked, checked again), the photo's caption (changed and changed back through the viewer's "Edit caption") and its "Include in report" (on, off again) each register the form, and putting each back unregisters it; Back then closes with no dialog, and the entry's `updatedAt`, caption and report setting are unchanged. Read: `_inputs()` lists every input the form has (the activity, "What was done", both date texts, "Date range", amount, unit, hours, cost, "Performed by", notes, the chosen places as a set, each photo as `(id, caption, includeInReport)` and each document as `(id, kind)`); `FormPhotoList` and `FormDocumentList` have no other edit (`setCaption`, `setIncludeInReport`, `delete`, `preparing`, `add`, `setKind`, `remove`); `_featureIds` is replaced on "Done", never changed in place, so the snapshot keeps its own set; a photo being prepared is a placeholder item, so it is a change at once. See observation 59 for the hidden end date. | PASS |
| 2 | Developer, widget (`discard_guard_test.dart`, on a small form of its own in the app's themes): for the app bar's back and system back, an untouched form and one typed and deleted close at once; a changed text or a changed selection shows "Discard changes?" with "What you changed here won't be saved." and "Keep editing" and "Discard"; "Keep editing", system back on the dialog and a tap outside keep every value; "Discard" closes and writes nothing; Save never asks; while Save waits, Back shows no dialog. On the entry form: the developer's `entry_form_discard_test.dart` and QA's tests. | PASS |
| 3 | Developer, widget (`entry_form_discard_test.dart`): new and edit, with both backs, no dialog when unchanged (an edit with two saved photos and a receipt); typed notes ask, "Keep editing" keeps them, "Discard" saves nothing; an edit's changed hours and "Date range" leave the row as it was; a removed saved photo asks; a new photo with typed notes shows only "Discard 1 new photo?", whose "Discard" deletes the files; a new file alone on an edit shows only "Discard 1 new file?". QA, widget: an unplanned edit with a range, unit, amount, hours, cost, "Performed by", notes, a linked place, a captioned photo left out of the report and a letter opens with nothing registered and closes with no dialog. Read: the snapshot is taken once everything has loaded: `EditEntryScreen` builds the form only when the entry, the plans, the linked places, the photos and the documents all have values, the form's `initState` fills every field before the guard is first built, and later values from those providers don't reach the open form (its key and `initState` keep them), so nothing arriving after the first frame counts as a change or hides one. QA, widget: a launch payload's form (pushed over Home): unchanged, Back goes to Home; changed, Back asks, "Keep editing" keeps the amount, "Discard" goes to Home and saves nothing. Read: the photo and file prompt is S03-16 AC5's and S03-18 AC8's, word for word (diffed against `98236af`). | PASS |
| 4 | Developer, unit (`form_guards_test.dart`): the provider in `core/app/`, empty at first; registered while changed, not after save, close or change back; the order. Developer, widget: through the guard, not at open, then changed, changed back, saved, and closed by `go`. QA, widget: two real entry forms registered (count 2), both still registered after one "Keep editing", none after "Discard" from both; none after a save that waited for a photo; none after each "Discard" in QA's tests. Read: `dispose` unregisters; `_check` unregisters when `leaving` or `_left`. | PASS |
| 5 | Developer, widget (`notification_discard_test.dart`): "Discard changes?" over the form before anything moves; "Discard" to Home with B current and nothing saved; "Keep editing" and system back on the dialog keep the form, its notes, the current property and the database; unchanged, the tap goes on at once; an Agenda is pushed without asking; a new photo shows the photo prompt, and its "Discard" deletes the files. QA, widget: two changed forms (a chore's form pushed over another by its reminder): a Home tap asks the top one first ("Discard 1 new photo?"), then the one under it ("Discard changes?"); "Keep editing" there keeps both forms with their notes and photo, deletes no file, saves nothing and leaves the current property; asked again, "Discard" from both deletes the photo's files only after the second answer and goes to B. A Home tap while the changed form's date picker is open asks over it; "Keep editing" leaves the picker open; "Discard" closes it and goes to B. **Fails** when the dialog is already open from Back: Back's dialog and the tap share it, but after "Discard" the form pops to the screen under it and the tap is lost (D04-12). | FAIL (D04-12) |
| 6 | Developer, widget (3): "Move Feeder 4 here?", "Discard this drawing?" and a root modal sheet close before Home shows B, with nothing saved; the developer notes that the three fail with `closeRootPopups` commented out. QA, widget: the changed form's date picker (a root dialog) closes after "Discard". Read: `popUntil` pops each `PopupRoute` with no answer; QA read the root dialogs and sheets a reminder can interrupt (the entry form's date picker, "Add photos", "Edit caption", "Delete photo?", "Remove file?", "Move Feeder 4 here?", "Discard this drawing?", "Discard this edit?", the property switcher) and each treats no answer as a cancel ("Discard this edit?" maps it to staying). Sheets and menus on a tab's own navigator aren't closed; see observation 61. | PASS |
| 7 | Developer, widget (2): at 320 by 640 dp with 2.0x text (checked through `MediaQuery.textScalerOf`), in `lightTheme` and `darkTheme`: no exception, the title, the text and both buttons inside 0 to 320 dp, and `androidTapTargetGuideline` and `textContrastGuideline` pass. Read: the dialog is `scrollable: true`. | PASS |

#### The developer's readings

1. **A Home tap while Save waits is dropped silently: holds for a changed
   form, not for an unchanged one.** QA's test: with notes typed and a
   photo held in preparation, Save shows "Saving photos…"; a Home tap for
   B shows no dialog and moves nothing; when the photo is ready, the save
   finishes, the form closes to the screen under it (Home Ranch's Home),
   the entry has the notes and the photo, no file is deleted and the
   current property stays. That is where the user expects to land after
   Save; the reminder's tap is lost without a word, which S04-25 AC3
   addresses. But an unchanged new form isn't registered (AC4), so while
   its Save waits for the position, a Home tap replaces the form at once
   and the entry is never saved (observation 58).
2. **"Discard" from a notification deletes the new photos' files: meets
   AC5.** The developer's test, and QA's two-form test (deleted once, only
   after the last "Discard").
3. **Only the root navigator's popups are closed: meets AC6 as written.**
   The Map tab's sheets (feature, add, filters, boundary) and the tabs'
   popup menus (Home's menu, the year) open on their branch's navigator
   (`showModalBottomSheet` and `PopupMenuButton` use the nearest
   navigator by default) and stay, as when the user taps another tab
   (observation 61). None is a stuck state: the tabs stay tappable over
   them.
4. **Several changed forms are asked, the top one first: meets AC5.** QA's
   test with two real entry forms. See observation 62 for the second
   question.
5. **A property deleted under an open form goes Home with no question:
   reads right.** `OpensForProperty` replaces the form; the guard's
   `dispose` unregisters it. `property_route_test.dart`'s "S03-24 AC4: a
   property deleted while its log form is open opens Home" passes in the
   full run.

#### Existing behavior

- The two changed tests still check what they did (above).
- "Discard N new photos?" is unchanged when there are new files: the same
  words, buttons and gallery sentence, shown instead of "Discard changes?"
  whatever else changed, from Back and from a notification (the
  developer's tests and QA's).
- A cold start: the launch payload's form is pushed over Home (S03-5
  AC8), so Back goes to Home, unchanged or after "Discard" (QA's test). A
  form opened with `go` alone on the stack is reached only by a hand-made
  link now; see observation 60.

### Review of the code against CLAUDE.md and the decisions (round 16)

| Rule | Finding |
| --- | --- |
| D31 | One comparison per form (`_inputs()` against the snapshot), of raw inputs (texts as typed, selections); one guard widget for the app bar's back and system back; navigation that replaces the stack asks the open guards first and closes the old screen's root dialogs; nothing kept as a draft. |
| NFR-15 | The question never blocks a save: Save never asks, and while Save waits Back and a Home tap are refused rather than asked. |
| The domain stays pure | `form_changes.dart` imports only `photos/photo_messages.dart`; no clock, Flutter or Drift. |
| No feature imports another (D10) | The entry form imports `core/` only; the registry is in `core/app/`, the guard in `core/widgets/`. |
| Stored names never change (D6), D16 | Nothing is stored. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| NFR-5 | The dialog's buttons pass `androidTapTargetGuideline`; text contrast passes in both themes. |
| American spelling (O34) | The diff and QA's tests pass the spelling guard (`lib`, `test`); this report, which the guard doesn't scan, was checked by hand. |
| Dead code | None. `FormGuards.isRegistered`, `count` and `hasChanges` are read only by tests, and `DiscardGuard.onBusy` by no one yet (S04-25's seam). |
| Obvious bugs | D04-12: `DiscardGuard._back` and the registry both act on one shared answer, and Back's `close` (the form's `_close`, `router.pop`) runs after the registry's `go` but before go_router has applied it, so the `go` is lost. |

### S04-43's guard and scan at `434380c`

`system_bar_surfaces.dart` lists the new dialog (`dialog
core/widgets/discard_guard.dart askDiscardChanges`, cleared by
`showDialogSafeArea`); the entry form's photo prompt keeps its row
(`_EntryFormState._confirmLeave`). The scan
(`system_bar_scan_test.dart`, 9) finds every dialog and sheet in `lib/`
listed, so the new dialog has its row; the guard
(`system_bar_guard_test.dart`, 220), `system_bar_test.dart`,
`qa_s04_43_system_bar_test.dart` and `system_bar_shell_keyboard_test.dart`
pass in the full run, and the guard and the scan pass again run alone.
The dialog itself, at 320 dp with 2.0x text, is AC7's test.

### Defects (round 16)

#### D04-12 Back's "Discard" dialog shared with a tapped reminder loses the reminder

- Story: S04-19 AC5. Severity: **minor** (the user must press Back, then
  tap a reminder from the shade while the dialog shows; nothing is lost
  but the reminder's tap).
- Failing test: `QA S04-19 AC5 D04-12: Back's "Discard 1 new photo?" then
  a Home tap share one dialog; "Discard" deletes the files once and goes
  to Home with B` in
  `app/test/features/log/entry_form_discard_round16_qa_test.dart`,
  skipped with the ID. The two `QA S04-19 AC5 D04-12 (today): …` tests pin
  what happens now.
- Steps: on Home Ranch, open "Log work" over Home and type notes (or add
  a photo); press Back ("Discard changes?" or "Discard 1 new photo?"
  shows); tap Creek Place's custom chore reminder
  (`/home?propertyId=<Creek Place>`): the same dialog stays, one dialog;
  tap "Discard".
- Expected (AC5: "'Discard' goes on as today, to Home with B current";
  the developer's "its answer is both answers"): Creek Place's Home with
  Creek Place current, nothing saved, the new photo's files deleted once.
- Actual: the form closes to the screen under it, Home Ranch's Home
  (`/home`), and Home Ranch stays current: the reminder's tap is lost.
  Nothing is saved and the files are deleted once. Cause: the shared
  answer resumes `_back` first, which runs `discard` and then `close`
  (the form's `_close`: `router.pop(false)`, since the form can pop);
  meanwhile the registry's `mayReplaceStack` returns true and
  `openNotificationRoute` calls `go('/home?propertyId=B')`, whose
  redirect is asynchronous; the pop replaces the route information before
  the `go` is applied, so the redirect never runs.
- Suggested fix: when the registry asks while Back's question is showing,
  let the registry's navigation win. For example, `_askToBeReplaced` sets
  a flag before it awaits `_ask()`, and `_back` returns after the answer,
  without discarding or closing, while the flag is set (the registry's
  `_discardToBeReplaced` then discards, and `go` replaces the form). When
  fixed, un-skip the D04-12 test and delete the two "today" tests.

### Observations (round 16; not defects)

Numbered from 58.

58. **An unchanged form's Save is lost to a Home tap while it waits for
    the position** (major, for S04-25; an entry the user saved isn't
    saved, as before S04-19). A new entry with nothing typed is valid
    (the amount is optional), and its Save waits up to 5 s for the
    position ("Finding your position…"). The form isn't registered (AC4:
    only while changed), so a Home tap then replaces it at once, the save
    stops at `if (!mounted) return`, and nothing is saved, with no
    message (QA's test). S04-25 AC3 wants the message and the tap dropped
    "given Save waiting", changed or not; the handoff's "it only needs to
    pass `onBusy`" isn't enough: the guard must also register the form
    while `busy`, whatever its inputs, and S04-25's note ("The registry
    (S04-19) answers 'saving' for this form while Save waits") should say
    so. For the analyst and S04-25's developer.
59. **"Date range" off keeps a hidden end date as a change** (trivial).
    With "Date range" on, another end date picked, then "Date range" off,
    the form shows what it opened with, but `_inputs()` still has the end
    date's text, so Back asks "Discard changes?" (QA's test, as built).
    AC1 compares raw inputs, so this is as specified. If the owner finds
    it odd, `_inputs()` can list the end date only while "Date range" is
    on (it isn't saved when it is off).
60. **A form opened with `go` alone on the stack: unchanged system back
    leaves the app; "Discard" after a change goes Home** (trivial, as
    before S04-19). No app path opens the form that way now (a launch
    payload pushes it over Home); only a hand-made link would. Then there
    is no app bar back, unchanged system back reaches
    `SystemNavigator.pop` (the app closes), and after a change "Discard"
    runs `_close`, which goes to Home (QA's test). Before S04-19 it was
    the same, with the photo prompt in place of "Discard changes?".
61. **Sheets and menus on a tab's own navigator stay after a Home tap**
    (trivial, for the analyst). AC6 closes the root navigator's popups.
    The Map tab's feature, add, filters and boundary sheets and the tabs'
    popup menus open on their branch's navigator, so a Home tap leaves
    them as a tab tap would: for the same property, the Map tab shows the
    feature sheet again when reopened; for another property, the map
    closes it when it switches (QA's tests). Home's own menu stays open
    over B's Home, and "View plan" then opens B's plan (QA's test): it
    acts on what the user sees. If the owner wants nothing left over from
    before a reminder, `closeRootPopups` could also pop the current
    branch navigator's popups.
62. **A second form's question doesn't say which form it is about**
    (trivial, for the analyst). With two changed forms, a Home tap asks
    the top one, then the one under it, which the user can't see; after
    "Discard" for the top one and "Keep editing" for the other, the top
    one stays open with its changes, since nothing is dropped unless
    every form answers "Discard" (the registry's rule, which QA's test
    pins). Two forms open at once take two reminders in a row; the words
    could name the form if it matters.

### The owner's phone steps (round 16)

None for the criteria (none is `[manual]`). Optional, once D04-12 is
fixed: open "Log work", type a note, press Back, pull down the shade and
tap a custom chore's reminder for another property while "Discard
changes?" shows; "Discard" should open that property's Home.

### Sprint 4 (v0.4.0) status after round 16

- S04-19: **Failed QA** (D04-12, minor). AC1 to AC4, AC6 and AC7 pass;
  AC5 fails only when the dialog was already open from Back. Observation
  58 is for S04-25.
- S04-13: Done (round 15). S04-12: Done (round 13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 17: S04-14

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 1716021` ("Merge S04-41 and S04-42
into sprint-04"). The developer's commit is `15d27af`, the second parent
of `447cce4` ("Merge S04-14 into sprint-04"), built on `c878ec1`. `git
diff 447cce4^1 447cce4 -- app` is exactly the developer's nine code and
test files, and `git diff 447cce4 1716021 -- app/lib` touches only
`dashboard.dart`, `tile_math.dart`, `schedule_ends.dart` and
`imagery_downloader.dart` (S04-41, S04-42), so nothing after the merge
changed S04-14's files. QA touched no file under `app/lib/`. Developers
were building S04-15 and the D04-12 fix alongside, in their own
worktrees.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-14 "All properties": entering and leaving the overview | 9 | 9 | 0 | 0 | Done |

### Results of analyze and test (round 17)

Run from `app/` after `git reset --hard 1716021`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's one new test file and the two docs |
| `flutter analyze` | No issues found! (with QA's file in place) |
| `flutter test` (UTC) | All tests passed: 7359 passed, 13 skipped, 0 failed, with QA's file in place. Background commands stop after 30 minutes here, so the run was in three groups by folder, two at a time on a machine shared with the two developers' runs: `test/core` and `test/drift` (19:25 to 19:44 UTC, 18:03; 4196 passed, 8 skipped), `test/features/map` and `log` (19:39 to 20:03, 24:17; 1612 passed, 3 skipped) and the other `test/features` folders with the top-level files (19:44 to 20:11, 26:09; 1551 passed, 2 skipped); about 45 minutes from start to end (68:29 of group time). A fourth group of the top-level files alone, started in case the third hit the limit, passed too (394 passed, 2 skipped, 4:15). The 13 skipped are round 16's. QA's file was still gaining its last two tests when the map group reached it, so it also ran alone (below). `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed; no flake this time |
| Run alone after the report and the sprint file were written | `map_overview_round17_qa_test.dart` 18 passed; `map_overview_test.dart` 32; `current_property_selector_test.dart` 6; `map_position_qa_test.dart` 16 (QA's S04-30 stand-in); `property_picker_test.dart` 24 and `property_picker_qa_test.dart` 6; `american_spelling_test.dart` 8 and `american_spelling_qa_test.dart` 3; `system_bar_scan_test.dart` 9; `layers_test.dart` 5; `qa_s04_43_system_bar_test.dart` 75; `tile_store_round5_qa_test.dart` 12. All passed; `flutter analyze` again: no issues |

QA added 18 tests in one new file; all run and pass. No production code,
fixture or existing test was changed. The file is formatted with `dart
format`.

- `app/test/features/map/map_overview_round17_qa_test.dart` (6 unit and
  12 widget tests): a scan of every identifier `lastPropertyId` in `lib/`
  in any form, and its self-test (AC1, observation 65); a restore's
  clearing of the phone's settings, and the flag across a reopened
  database (AC1, AC6, observation 66); a failed write (AC1); the
  selector's provider rebuilt during its write (observation 64, as
  built); the order of the write and the end when the stored id comes
  back 40 ms late, as on a phone, and at once (AC4, observation 63, as
  built); a tapped reminder over a changed "Log work" form, with "Keep
  editing" and with "Discard" (AC4, S04-19); system back on Home,
  Entries and Properties with and without the overview, and twice on
  the Map tab (AC4, reading 3); Bar B deleted while the overview shows
  (AC2, reading 2); another property's feature linked from the overview
  (AC5); a 120-character property name (AC3); and S04-43's bar check of
  the sheet opened from the overview's title (AC3).

### What the change did

`git diff 447cce4^1 447cce4 -- app`: two new files and five changed under
`lib/`, two new test files; no existing test changed. No schema, stored
name or value, `local_settings` key, backup content, route, page, sheet,
dialog or package changed.

- `core/app/map_overview.dart` (new): `MapOverview`, a `Notifier<bool>`
  (`build` false, `show()`, `end()`), and `mapOverviewProvider`. Nothing
  stores it.
- `core/app/current_property.dart`: `CurrentPropertySelector.select(id)`
  awaits `setValue(SettingKeys.lastPropertyId, id)` and then calls
  `endOverview`; `currentPropertySelectorProvider` is a plain `Provider`
  whose `endOverview` reads `mapOverviewProvider.notifier` through its
  `ref` when called; `selectCurrentProperty(WidgetRef, id)` keeps its
  signature and calls the selector.
- `app.dart`: the router's `selectProperty` calls the selector after its
  existence check, inside the same `on Exception` catch; the import of
  `local_settings_repository.dart` is gone.
- `core/widgets/property_switcher_sheet.dart`: `allPropertiesLabel`,
  `showPropertySwitcher(context, {offerAllProperties})` and the sheet's
  `offerAllProperties`; with it and two or more properties the first row
  is "All properties" (`switcher-all-properties`), which calls `show()`
  and closes the sheet; while the flag is on, that row has the one check
  ("Shown on the map") and the property rows have none.
- `core/widgets/property_title.dart`: `offerAllProperties`, passed on.
- `features/map/map_screen.dart`: `MapScreen` watches the flag; with a
  property and the flag on it builds `OverviewMap`, or, when the route
  names a feature, the property's map at once with `end()` after the
  frame. The property map's title passes `offerAllProperties: true`.
- `features/map/overview_map.dart` (new): `overviewCameraMove`;
  `OverviewMap`: `PopScope(canPop: false)` whose back calls `end()`, an
  app bar with `PropertyTitle("All properties", offerAllProperties:
  true)` and no actions, and a `MapSurface` with `buildOverviewScene(const
  [])`, no callbacks, and the camera at `overviewStart([])` (Texas).

### S04-14 "All properties": entering and leaving the overview

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (`current_property_selector_test.dart`): the analyzer scan of `lib/` finds one use of `SettingKeys.lastPropertyId` that isn't `getValue`/`watchValue`, the `setValue` in `CurrentPropertySelector.select` (`core/app/current_property.dart`); the reads are in `watch_providers.dart`; the text `'lastPropertyId'` is only in `SettingKeys`; its self-test sees a map entry, a variable, `remove` and a string. A source test: the six callers call `selectCurrentProperty(ref, …)` and `app.dart` calls the selector. The id is stored when `endOverview` runs. With a container: `select` of the current property, of another and of the same again each end the flag. QA, unit: a wider scan of every identifier `lastPropertyId` in `lib/` (`.g.dart` included; import-prefixed, and plain inside `SettingKeys`, which the developer's `PrefixedIdentifier` scan can't see, observation 65) finds exactly the declaration, the write in `select` and the read in `lastPropertyIdProvider`, and its self-test sees the forms the first scan misses; a restore (S04-21) doesn't touch the key (`clearedByRestore` lacks it; `DeviceIdentity.renew` leaves it); a failed write throws from `select` and leaves the flag on and the stored id as it was, so nothing is half chosen. Read: every way a property becomes current calls `selectCurrentProperty`: the switcher sheet, the Properties tab, a saved new property (`property_form_screen.dart`), the entry form's `_close` (a form opened with `go`), the Agenda, and `OpensForProperty` (the Map, new feature and log routes with `propertyId`); the router's `/home?propertyId=` calls the selector. Deleting the current property and creating the first one store nothing else (`pickCurrentProperty` falls back to the first by name; the property form selects the new one). A restore swaps in the backup's own `lastPropertyId`; no code writes it (observation 66). | PASS |
| 2 | Developer, widget (4): two and three properties, the row first and at least 48 dp; none with one; Home's sheet never has it, also with the Map tab opened and while the overview shows. QA, widget: Bar B deleted while the overview shows, the Map tab's sheet has no row (reading 2). `QA S04-43 AC1: Switch property opened from the Map tab` (its world has two properties, so the row is in it) passes in the full run. | PASS |
| 3 | Developer, widget (2): the title "All properties" with the arrow, enabled, 48 dp, `offerAllProperties`; no "Filters" or legend; the sheet's one check on "All properties" ("Shown on the map", no "Current property"); a new camera at Texas and an empty scene with no long-press or marker callback; Home shows A and `lastPropertyId` is unchanged; Home and back keeps the overview; choosing it again keeps it. QA, widget: a 120-character property name (the title stays "All properties", the sheet opens with no overflow, choosing Bar B ends it); the sheet opened from the overview's title, with the row checked, is clear of the 48 dp bar and a tap reaches its last control (S04-43). | PASS |
| 4 | Developer, widget (14): for Bar B and for Home Ranch (already current): the Map tab's sheet, Home's sheet, the Properties tab, `/home?propertyId=` and a tapped reminder; a new property saved; system back on the Map tab (stays on the tab, can be entered again); each with a new camera whose moves are exactly mapStart's. QA, widget: a reminder tapped with a changed "Log work" form open while the overview shows: "Keep editing" keeps the form, the current property and the overview; "Discard" opens Bar B's Home and the Map tab then shows Bar B where mapStart says. On the Map tab the first system back ends the overview and the second does what it does without it. The order: with the stored id back at once, every frame after choosing Bar B shows Bar B; with it 40 ms late, as on a phone, Home Ranch's map shows for some frames first (observation 63, as built), and the tab still ends on Bar B with moves `[Bar B's start]` and no error. | PASS |
| 5 | Developer, widget (2): from the overview, "Location on map: Feeder 4" opens its sheet on Home Ranch's map centered on it; the overview can be entered again and stays; the same after the Map branch has opened a link before, twice (R6.4). QA, widget: from the overview with Home Ranch current, an entry of Bar B's "Location on map: Well 2" opens Bar B's map with the feature's sheet, the overview ends and Bar B is current. Read: `MapScreen` ends the flag after the frame whenever the route carries `featureId`, and builds the property's map in the same frame. | PASS |
| 6 | Developer, unit: every row of every table is the same before, while and after the flag is on; a new container starts off. Developer, widget: entered, Home and back, then a new `ProviderScope`: the Map tab shows Home Ranch's map where mapStart says, and every table matches the snapshot. QA, unit: reopening the database (`invalidate` of `databaseProvider` and the settings providers) leaves the flag as it was; it lives in no table. Read: `MapOverview` has no repository, file or setting. | PASS |
| 7 | Developer, widget (2): no property with the flag on shows "Add a property to get started"; both properties deleted while it shows, the same. Read: `MapScreen` checks for a property before the flag. | PASS |
| 8 | Developer, widget (4): drawing, shape edit, Move and the crosshair: the title is disabled and opens no sheet, and the flag stays off. Read: `_canSwitchProperty` is unchanged; `OverviewMap` is a separate widget, so no tool's state can run in it. | PASS |
| 9 | Developer, widget (3): "Finding your position…" with the title enabled, "All properties" chosen, then the fix on the overview (and after going back), the fix after leaving it, and `LocationOff`: no form, no snack bar, no "Finding", nothing stored. QA's stand-in `QA S04-30 AC1 (stand-in for the overview): …` in `map_position_qa_test.dart` is unchanged and passes in the full run. Read: `_PropertyMapState._showing` is false once the state is unmounted, as it is under the overview. | PASS |

#### The developer's readings

1. **The Map sheet's check is on "All properties" while Home's stays on
   the current property: meets AC3 and D28.** AC3 speaks of the Map
   tab's sheet; Home shows the current property (D25), so its check
   saying so is right, and Home's sheet never offers the row (AC2).
2. **Properties down to one while the overview shows leave it on: meets
   the story; for S04-15.** No criterion ends it then. QA's test: the
   title still reads "All properties", the sheet has no row and its
   check goes back to Home Ranch (the one case where the sheet's check
   doesn't name what the Map tab shows), and choosing Home Ranch ends
   it, as system back would. The user isn't stuck. An overview with one
   marker is a fair view; if the owner prefers, the overview could end
   when fewer than two properties are left. Not a defect.
3. **System back on another tab doesn't end it: meets D28 and AC4.** AC4
   says "system back on the Map tab", and design 4.1 says back "returns
   to the current property's map". QA's tests: on Home, Entries and
   Properties, back with the overview on does exactly what it does
   without (the same `SystemNavigator.pop` calls, the same tab), and the
   overview stays; its `PopScope` in the Map branch doesn't hold back on
   the other tabs.
4. **`property_title.dart` calls the sheet in two forms for S04-5 AC1's
   source test: harmless.** Same behavior; `PropertyTitle` defaults to
   `false`, and only the Map tab's two titles pass `true`.
5. **A frame of the old property's map on a phone: yes, as built
   (observation 63).** `select` ends the flag when the write returns,
   but the current property follows only when drift's watch of
   `lastPropertyId` emits again, which on a phone comes from drift's
   background isolate. QA's test, with the stored id coming back 40 ms
   late, shows Home Ranch's map (its title and its scene) for about four
   frames before Bar B's. The camera then starts where Bar B's mapStart
   says and nothing is left over (`didUpdateWidget` ends the old
   property's tools, and the fresh map had none). A failed write can't
   leave a new property half chosen (QA's test: the flag stays on and
   the stored id is the old one); observation 64 is the one narrow case
   that can.
6. **No new page, sheet or dialog: right.** The overview is a state of
   the Map tab's route, which S04-43's list has, and the row is in the
   existing `showPropertySwitcher` sheet. S04-43's scan and guard pass,
   and so does QA's bar check of the sheet over the overview.

#### S04-19's notification route

A tapped reminder whose route is Home's asks the open forms first, then
selects through the router's `/home?propertyId=`, which now calls the
selector. While the overview shows: with no changed form, the tap ends
the overview (the developer's tests, for B and for A); with a changed
"Log work" form, "Keep editing" drops the tap and the overview stays
with the current property unchanged, and "Discard" goes to B's Home and
ends the overview (QA's tests). Only the selection changed on this
path, after the guards have answered, so S04-14 adds nothing to D04-12
(Back's dialog shared with a tap), which QA didn't test again.

### Review of the code against CLAUDE.md and the decisions (round 17)

| Rule | Finding |
| --- | --- |
| D28 | One flag in `core/app`, for the app's run, never stored and never a property; the current property doesn't change on entering; `lastPropertyId` has one writer, which ends the overview explicitly (not by watching the id), also for the property already current; system back on the Map tab and a route with `featureId` end it. |
| D25 | Home, Entries and "Log work" read the current property, which the overview never changes (AC3's tests). |
| D10 | `overview_map.dart` and `map_screen.dart` import `core/` only; the flag is in `core/app/`, the row in `core/widgets/`. `layers_test.dart` passes. |
| D21 | The overview draws through `MapSurface` with a pure `MapScene`; no `flutter_map` type outside `core/map/surface/`. |
| Stored names never change (D6), O15 | Nothing stored, no migration, no backup change. |
| Offline, secrets, packages | Nothing new needs the network (the surface asks for tiles as before); no secret; no package. |
| NFR-5, NFR-10 | The row is at least 48 dp; the check has a screen reader label. |
| American spelling (O34) | The diff and QA's file pass the spelling guard; this report, which the guard doesn't scan, was checked by hand. |
| Dead code | None. `overviewCameraMove`'s `OverviewCenter` branch waits for S04-15's one-point view. |
| Obvious bugs | None blocking; observations 63 and 64. |

### S04-43's guard and scan at `1716021`

The scan (`system_bar_scan_test.dart`) finds every dialog and sheet in
`lib/` listed; the overview adds none. The guard
(`system_bar_guard_test.dart`) opens "Switch property" from Home's
title, where the row never shows; `qa_s04_43_system_bar_test.dart`'s
"Switch property opened from the Map tab" opens it in a world with two
properties, so with "All properties" first, and passes; QA's new test
checks the sheet opened from the overview, with the row checked. All
pass.

### Defects (round 17)

None.

### Observations (round 17; not defects)

Numbered from 63.

63. **Choosing another property from the overview can show the old
    property's map for a few frames on a phone** (minor, for S04-15
    AC12's phone check). As built, and in the design's order (write,
    then end), the flag ends when the write returns, and the current
    property follows when drift's watch emits, which on a phone crosses
    from drift's isolate. QA's test with the id 40 ms late shows Home
    Ranch's title and map for about four frames before Bar B's; the end
    state is right. If it shows on the phone, `select` could end the
    overview once `lastPropertyIdProvider` has emitted the new id (still
    explicitly, and still for the property already current, D28), or
    `MapScreen` could keep the overview until then. QA's "(as built)"
    test pins today's frames and would change with such a fix.
64. **A selector rebuilt during its write throws after the write and
    leaves the overview on** (trivial). `currentPropertySelectorProvider`
    reads `mapOverviewProvider` through its `ref` when `select` ends, so
    if the provider was rebuilt while the write waited (its settings
    provider changes when a restore reopens the database), the call
    throws Riverpod's `UnmountedRefException` after `lastPropertyId` is
    stored, and the overview stays on with the new property current.
    Only a selection racing a restore can do that (QA's "as built"
    test). Reading the notifier once, before the write, would avoid it.
65. **The developer's AC1 scan sees `SettingKeys.lastPropertyId` only
    when written that way** (trivial; closed by QA's test). It matches a
    `PrefixedIdentifier`, so an import-prefixed `keys.SettingKeys.…` or
    the plain name inside `SettingKeys` (say, added to
    `clearedByRestore`, which `DeviceIdentity.renew` removes) would pass
    it. QA's scan of every identifier `lastPropertyId` catches both and
    passes today.
66. **A restore leaves the overview on** (trivial, for the analyst). A
    restore isn't a selection (D28 lists none), and the flag doesn't
    depend on the database, so after "Restore" (which goes to the
    Properties tab) the Map tab still shows the overview, now of the
    restored properties, while Home shows the backup's last property.
    It is the user's own state of the Map tab, left as usual; if the
    owner wants a restore to start afresh, the restore could end it.
67. **"Shown on the map" is the developer's own text** (trivial, for the
    analyst). The screen reader label of the check on "All properties"
    isn't in the story or the design's texts; it reads well and AC3's
    test pins it. The analyst may add it to the texts.

### The owner's phone steps (round 17)

None for the criteria (none is `[manual]`). For S04-15's phone check
(observation 63): with two ranches, on the Map tab choose "All
properties", then the other ranch, and note whether the first ranch's
map flashes before the chosen one.

### Sprint 4 (v0.4.0) status after round 17

- S04-14: **Done**. All nine criteria pass; observations 63 to 67 are
  minor or trivial.
- S04-19: Failed QA (D04-12, minor; round 16).
- S04-41 and S04-42: Ready for QA (merged at `1716021`).
- S04-13: Done (round 15). S04-12: Done (round 13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 18: S04-19 retest (D04-12), S04-41 and S04-42

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard dd65339` ("Merge the D04-12 fix
into sprint-04"). The D04-12 fix is `3a60ce2`, the second parent of
`dd65339`, built on `7fe92b8`; `git diff 263e5bc dd65339` is exactly its
nine files (three under `lib/`). S04-41 is `172e9dd` and S04-42 is
`1cd9c94`, both built on `b3d731c` and merged by `1716021`; `git diff
172e9dd^ 1716021 -- app/lib` adds only S04-14's files (round 17) to
theirs, and nothing after `1716021` touches `dashboard.dart`,
`schedule_ends.dart`, `tile_math.dart` or `imagery_downloader.dart`. QA
touched no file under `app/lib/`. A developer was building S04-15
alongside, in its own worktree.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-19 "Discard changes?": the guard, the entry form and a tapped reminder (retest) | 7 | 7 | 0 | 0 | Done |
| S04-41 The last notification counts only what can still bring a reminder | 6 | 6 | 0 | 0 | Done |
| S04-42 Saving imagery stops after a minute with no answer | 8 | 7 | 0 | 1 (AC8: Needs device) | Done |

### Results of analyze and test (round 18)

Run from `app/` after `git reset --hard dd65339`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place; QA first removed an unused import from its own file) |
| `flutter test` (UTC) | All tests passed: 7388 passed, 12 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run was in five groups by folder, at most two at a time, on a machine shared with a developer's run: `test/core/data`, `drift`, `catalog`, `platform`, `app` and `widgets` (20:30 to 20:43 UTC, 12:29; 1874 passed, 8 skipped); `test/features/map`, `import` and `plan` (20:30 to 20:48, 18:09; 1681 passed, 1 skipped); the other `test/features` folders with the top-level files (20:49 to 21:05, 16:05; 1490 passed, 3 skipped); `test/core/domain` and `map` (20:49 to 20:53, 3:54; 2310 passed); and the seven files directly in `test/core` and `test/features` (the spelling guards, `layers_test.dart`, `system_bar_scan_test.dart`, `app_version_test.dart` and the two QA files; 21:05 to 21:06, 0:25; 33 passed). About 36 minutes from start to end (51:02 of group time). The 12 skipped are the 12 from before round 16; round 16's D04-12 test now runs. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed; no flake this time. The expanded reporter didn't print every test's line for the `core/domain` and `map` group, so QA ran both folders again with a JSON file reporter: `test/core/domain` 136 files, 1901 passed; `test/core/map` 33 files, 409 passed, the race test among them; 1901 + 409 is the group's 2310 |
| Run alone while writing | `entry_form_discard_round18_qa_test.dart` 5, `schedule_ends_round18_qa_test.dart` 6 and `imagery_save_silence_round18_qa_test.dart` 7: all passed |

QA added 18 tests in three new files; all run and pass. No production
code, fixture or existing test was changed. The three files are formatted
with `dart format`.

- `app/test/features/log/entry_form_discard_round18_qa_test.dart` (5
  widget tests): Back and a Home tap sharing "Discard changes?", "Keep
  editing", then a second tap asking on its own and "Discard" to B; the
  same with "Discard 1 new photo?" and system back on the dialog, then
  Back asking again and "Discard" to Home Ranch with the files deleted
  once; the shared dialog with a tap for a property deleted since; two
  changed forms, "Discard" for the top one and system back on the lower
  one's question, then the lower one's Back; and an edit saved as a range
  with the saved end date picked again (observation 59).
- `app/test/core/domain/reminders/schedule_ends_round18_qa_test.dart` (6
  unit tests): `hasPracticesFrom` against `planOn` day by day on 600
  seeded plans of QA's own, each read on up to 5 days, also as local times at
  23:59; two hand-made plans across a year end and from Feb 29; Dec 31
  at 23:59; the last notification alone on a plan's last day (observation
  69); a practice chore whose practice no longer applies (observation 68);
  the monthly notification with a chore beside a plan with no practice
  from today.
- `app/test/core/map/imagery_save_silence_round18_qa_test.dart` (7 unit
  tests on the developer's `FakeTime` and `MemoryStore`): a store that
  throws, "Stop" during the "already stored?" check, a second save with
  the same downloader, an answer at the limit's instant, the limit with
  the plan's last request open, an answer at 59 s, and the store's 20 s
  default.

### What the changes did

- **D04-12 fix** (`git diff 7fe92b8 3a60ce2 -- app/lib`):
  `core/app/form_guards.dart` gives `FormGuard` an optional `kept`, which
  `mayReplaceStack()` calls on every form it asked when one answers
  "Keep editing" (or can't be left). `core/widgets/discard_guard.dart`:
  `_askToBeReplaced` sets a `_replacing` completer before it awaits the
  shared question and settles it with false when its own answer is no;
  `_discardToBeReplaced` settles it with true; `kept` settles it with
  false; `dispose` settles it with true. `_back`, after "Discard", returns
  without discarding or closing when `_replacing` completes with true,
  and goes on (discards and closes) when it completes with false.
  `features/log/entry_form_screen.dart`: `_inputs()` lists the end date's
  text only while "Date range" is on (observation 59).
- **S04-41**: `core/domain/dashboard.dart` adds
  `PropertyPlans.hasPracticesFrom(today)`; `remindersCouldCome` in
  `core/domain/reminders/schedule_ends.dart` takes `now`, counts a plan by
  it, and no longer counts an enabled chore for the monthly notification.
  `ReminderSync` and `core/app/` are unchanged.
- **S04-42**: `maxSaveSilence` (60 s) beside `maxFailedInARow` in
  `core/domain/map/tile_math.dart`; `TileStoreDownloader` takes
  `startTimer` (default `Timer.new`; `imagery_saver.dart` passes nothing,
  so the app uses the default) and runs the timer described below.
  `tile_store.dart`, `imagery_saver.dart`, `core/map/surface/`,
  `map_surface.dart`, `features/properties/` and `reminder_sync.dart`
  have no diff from `b3d731c` to `dd65339`.

### S04-19 "Discard changes?" (retest of D04-12)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Round 16's evidence stands; `_inputs()` changed only for the end date. Developer, widget (2): a new entry's range on, another end date, off, on again (the end date starts over: a change), off; an edit saved as a range: off is a change, on again is a change. QA, widget: round 16's observation 59 test, changed by the developer with a dated note, now expects no change and no dialog; on an edit saved as Mar 10 to 14, "Date range" off and on again shows Mar 10 (a change), and picking Mar 14 again is none, so system back closes with no dialog and the row's `updatedAt` and end date are unchanged. Read: `_setRange(true)` sets the end to the start, `_setStart` keeps the end with the start while the range is off, and Save writes no end date when it is off, so the hidden end date is no longer compared. | PASS |
| 2 | Round 16's evidence; the developer's guard tests pass in the full run, including the changed round 15 test (Back sharing the registry's question no longer pops; the caller's `go` replaces the form) and the new one (a form under it keeping its changes lets Back close the form). | PASS |
| 3 | Round 16's evidence; `entry_form_discard_test.dart` and round 16's tests pass in the full run. | PASS |
| 4 | Round 16's evidence; QA's new tests also check that nothing is registered after each "Discard" and that one form stays registered after "Keep editing". | PASS |
| 5 | **D04-12 fixed.** Round 16's `QA S04-19 AC5 D04-12: Back's "Discard 1 new photo?" then a Home tap share one dialog; "Discard" deletes the files once and goes to Home with B` is unskipped and passes; the two "(today)" tests, changed by the developer with a dated note (now "(fixed)"), expect Creek Place's Home with Creek Place current, the files deleted once and nothing saved. Developer, widget (5): Back then a tap, "Keep editing", with and without a photo (form, notes, photo and current property kept; Back asks again; "Discard" closes to Home Ranch); a tap first, then system back on its dialog (dropped; a second tap with "Discard" goes to B); a tap first, then a Back that reaches the form (one dialog; "Discard" goes to B); two forms, "Discard" for the top one and "Keep editing" for the lower one (the tap is dropped, the top form closes with its photo's files deleted, the lower one stays). QA, widget: see "No stuck states" below. The rest of AC5 is round 16's evidence. | PASS |
| 6 | Round 16's evidence; `closeRootPopups` is unchanged. | PASS |
| 7 | Round 16's evidence; the dialog is unchanged. | PASS |

#### No stuck states (the `kept` addition)

QA read every path that sets or settles `_replacing` and tested the ones
a user can reach:

- **"Keep editing"** (the button, system back on the dialog, a tap
  outside): `_askToBeReplaced` settles it with false, and `kept` again;
  `_back` returns at its own false answer. QA's tests: after "Keep
  editing" with Back and a tap sharing the dialog, a second tap asks on
  its own and "Discard" goes to B with B current; after system back on
  the shared "Discard 1 new photo?", Back asks again and "Discard" closes
  the form to Home Ranch, deleting the files once. The developer's test
  covers Back again after the button.
- **"Discard"**: `_discardToBeReplaced` settles it with true before it
  discards, so the waiting Back returns, the files are deleted once (by
  the registry), and `go` replaces the form. QA's test with a tap for a
  property deleted since (the router's selection does nothing and Home
  opens on the current property): the form is replaced by Home Ranch's
  Home, Home Ranch stays current, the files are deleted once, nothing is
  registered, and a new form afterwards asks and closes as usual.
- **Disposal**: `dispose` settles it with true; the waiting Back finds the
  state unmounted and returns.
- **A form under it keeps its changes**: `kept` settles it with false and
  the waiting Back discards and closes the top form. QA's test: with two
  changed forms, "Discard" for the top one and system back on the lower
  one's question close the top form; the lower one, also asked by the
  registry, has its own mark cleared by its false answer, so its Back
  asks and "Discard" closes it to Home Ranch, with nothing registered.
- **The reminder's route failing**: `openNotificationRoute` has no failing
  step after `mayReplaceStack()` returns true (`closeRootPopups` and
  `go`; an unknown or deleted property opens Home on the current one,
  QA's test above), and `discard` (`_discardNew`) never throws (both
  stores' `discard` catch their errors). The one path that leaves a mark
  set is a lower form's `ask` throwing, which no form's question can do
  today (observation 70).

#### The reverse order (a reminder first, then Back)

As the developer says: while the registry's dialog shows, system back
closes the dialog (it is the top route), which answers "Keep editing",
so the tap is dropped and the form stays (the developer's test, and a
second tap then works); the app bar's back is under the dialog's
barrier; a Back that reaches the form by code shares the dialog and
waits, and "Discard" goes to B (the developer's test, with no
exception).

#### Observations 58, 60, 61 and 62

Unchanged, as intended: the fix touched only the lines above. The guard
still registers a form only while it is changed (58, for S04-25; round
16's "as built" test passes), `_close` is unchanged (60),
`closeRootPopups` still closes only the root navigator's popups (61), and
the dialog's words are unchanged (62). Round 16's tests for them pass in
the full run.

### S04-41 The last notification counts only what can still bring a reminder

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (12 for AC1): each pinned case with today 2026-12-04 (2018 to 2020: false; "2024 onward": true; 2027 to 2031 from Jan 1, 2027: true; 2026 only with a Dec-Feb window: true on Dec 31, 2026, false on Jan 1, 2027, and `planReminders` over 1,096 days from Jan 1 is empty; superseded on Dec 31, 2025 then a version with no practices: false; only a draft, also with dates: false; never in effect: false); practices limited to years; a later version with no practices taking over; a gap before a later version; the time of day; 300 seeded plans agreeing with `planOn` day by day to 2037. QA, unit: 600 seeded plans of QA's own (up to 4 versions in any order, equal version numbers, drafts, versions ending on Dec 31 or the day before they start, effective dates on Dec 31, Jan 1, Feb 28 and 29, Mar 1, Jun 30 and Jul 1, practices with one or two years of their own, some outside the plan's years, half with windows wrapping the year end), each read on up to 5 days (an edge day, another day, and the first version's first day, last day and the day after): `hasPracticesFrom` equals `planOn` read day by day to 2041 on all 2,409, and again with each day as a local time at 23:59 (499 true, 1,910 false; 628 on a version's first day). Two hand-made plans: a 2026-only Dec-Feb plan superseded on Dec 31, 2026 by a 2027 version with no practices (true on Dec 31, also at 23:59 local; false on Jan 1 as UTC and local); a version from Feb 29, 2028 with a practice limited to 2028 (true now and on Dec 31, 2028; false on Jan 1, 2029). Read: the method takes as segment starts today, each version's first day and the day after its last (only for versions ever in effect), uses `versionInEffectOn` at each start (as `planOn` does), and asks `appliesInYear` for some year of the segment; with no years of its own, the earliest year in the segment is enough, since the plan's years are a range. | PASS |
| 2 | Developer, unit (4): the monthly notification with a plan that counts or a due date; "Only the monthly plan notification" and "monthly on, chores off" with a chore alone: false, nothing planned; chore reminders on with a custom or a practice chore: true. QA, unit: the monthly notification with an enabled custom chore beside a plan that ended, and beside a plan in effect whose only practice is limited to 2025: false, and `planReminders` over 1,096 days is empty (`monthlyPlanBody` has no chores line without a practice). Read: `remindersCouldCome` checks report reminders, chore reminders (`choresOn`, off under "Only the monthly plan notification"), the monthly notification with a due date, then window kinds or the monthly notification with `hasPracticesFrom(today)`; `reportDueOf` is unchanged. | PASS |
| 3 | Developer, unit: 30 seeded sets of 1 to 3 properties × all 128 settings × 5 dates across two year ends; whenever `remindersCouldCome` is false, `planReminders` over 1,096 days and `withScheduleEnds` are empty; both answers over 1,000 times, and the narrowing (windows on, a version with practices, still false) over 50 times. Read: every kind's planner reads the plan with `planOn` (window reminders, the monthly body, practice chores), so a plan that `hasPracticesFrom` says no to brings none of them. | PASS |
| 4 | Developer, unit (5): a window kind with a plan that counts, report reminders with a due date and chore reminders with an enabled chore each plan it; Q180 on 2026-12-04 (fires 2027-03-04 at 8:00); every kind off, an ended plan with the default or window-only settings, and a chore alone with only the monthly notification: not planned, and a pending one canceled. S04-20's other tests (`schedule_ends_test.dart`, the round 2 QA tests, the reminder sync tests) pass in the full run. | PASS |
| 5 | Developer, unit with the fake scheduler (2): a plan for 2018 to 2020 run on 2019-11-29 schedules the last notification; run on 2026-12-04 with window reminders only, and with the default settings, it is canceled and none is planned; an enabled chore with chore reminders on brings it back. | PASS |
| 6 | Read (`git diff 172e9dd^ 172e9dd`): the two round 2 QA tests and the two `schedule_ends_test.dart` tests change only the expectations the story names (true to false, a planned last notification to nothing), each with a dated note naming O40; their fixtures and every other check stay, the "Only the monthly plan notification" test gains a due-date case, and both files' `could` helpers pass their fixture's `now`. No other test changed, and the full suite passes, so no other fixture plan ended before its `now`. | PASS |

#### The developer's readings

1. **"In effect on today or a later day", read through `planOn`: agrees.**
   QA's 2,409 days. A plan for 2026 only counts until Dec 31, 2026 even
   when nothing for it falls on its last days (observation 69).
2. **Today is `now`'s calendar date, whatever the time: agrees.** QA's
   test: on Dec 31, 2026 at 23:59 (local, UTC, and 23:59:59.999 local) a
   2026-only plan counts; at 00:00 on Jan 1, 2027 (local and UTC) it
   doesn't.
3. **Chore reminders keep counting any enabled chore, a practice chore
   included, whether or not its practice still applies: as AC2 says ("as
   today").** QA's test: with chore reminders on, a practice chore whose
   practice is in no plan from today counts, yet `planReminders` over
   1,096 days gives nothing for it (a practice chore comes only on days
   when its practice applies), so the last notification is planned alone
   (observation 68). A disabled chore, or "Only the monthly plan
   notification", plans nothing.
4. **Report due dates are unchanged: agrees** (`reportDueOf`; round 2's
   test of "not required" passes).
5. **The helper sits beside `planOn` in `core/domain/dashboard.dart`:
   right.** It is pure, reads no clock and imports nothing new.

### S04-42 Saving imagery stops after a minute with no answer

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit on fake time (4): a network that never answers gets requests at 0, 0, 20, 20, 40 and 40 s, then none, and ends at 60 s with `connection` (with the memory store, and with the real store and its own 20 s timeout); a first answer at 1 s and a request started at 60 s: the save ends at exactly 80 s, no request after 61 s; `maxSaveSilence` is 60 s beside `maxFailedInARow`. QA, unit: an answer at 59 s moves the limit to 119 s, no request starts at 119 s or later, and the save ends 60 s after the answer. | PASS |
| 2 | Developer, unit (6): one answer every 50 s with the rest hanging goes through all 30 tiles with no stop; a first answer due at 70 s comes after the stop at 60 s; every request answered after 15 s finishes 40 tiles (tiles, or tiles and 404s) with no stop; failures every 10 s stop at 60 s after 12 failures; a 404 at 50 s moves the limit to 110 s. Read: `listenAgain()` runs on `TileStored` and `TileNoneThere` only; `TileRequestFailed` and `TileWriteFailed` don't touch the timer. | PASS |
| 3 | Developer, unit (6): a failed write stops with `storage`; 20 failures in a row stop on the count; 19, a 404 and 19 more don't; "Stop" at 50 s keeps `user` when the limit comes at 60 s; the limit first keeps `connection` when "Stop" or a failed write comes after it; a failed write first keeps `storage`. S04-24's tests (`imagery_stop_test.dart`) and QA's round 5 tests pass unchanged in the full run. Read: the timer calls the same `cannotGoOn`, whose `reason ??=` keeps the first reason, and "Stop" asked first wins. | PASS |
| 4 | Developer, unit (3): with each "already stored?" check taking 1 s, the first request starts at 60 s and the save stops at 120 s; nothing missing makes no request and starts no timer; after a whole save and after each stop (time, storage, user, count) no timer is active. QA, unit: a store that throws (it never should): the other worker goes on until the limit stops it at 60 s, the save ends with the error, and no timer is left; "Stop" during the check: no request, no timer started, `user`; a second save with the same downloader starts its own 60 s at its own first request (160 s, not 60 s), and both leave no timer. Read: the timer is started by `if (silence == null) listenAgain()` inside the worker loop, after the check; it is canceled in a `finally` around `Future.wait`, which waits for every worker, so it covers done, each stop and an error. | PASS |
| 5 | Developer, unit (3): `tileRequestTimeout` is 20 s and the store's default; the real store's `fetchAndStore` on a server that never answers fails each request after its whole 20 s, five in a row; `tile_store.dart` names neither `maxSaveSilence` nor the downloader. QA, unit: the default is 20 s. Read: `git diff b3d731c dd65339` is empty for `tile_store.dart`, `core/map/surface/`, `map_surface.dart` and `imagery_saver.dart`. | PASS |
| 6 | Developer, widget (1) with S03-28's fakes and the real downloader over the memory store: still "Saving imagery: …" at 58 s; by 80 s "Saving stopped: the connection was lost. Try again later." (`imageryStoppedConnectionMessage`), no snackbar, "Save imagery for offline use" enabled; with the internet back, saving again asks for the 17 missing tiles only and ends "Imagery saved for offline use". | PASS |
| 7 | Read: `QA S04-24 AC2 (timing, for the owner)` in `imagery_stop_round5_qa_test.dart` keeps its 200 s arithmetic (10 rounds of the 20 s timeout for the count) and adds AC1's bound, `maxSaveSilence + tileRequestTimeout` = 80 s, less than 200 s, and 3 rounds of 2 requests (6) failing before the limit, fewer than 20; a dated note names O41. The arithmetic is right and matches the fake-time tests (6 requests and an end at 60 s on a network that never answers; at most 80 s after the last answer). No other S04-24 or QA test changed. | PASS |
| 8 | Needs device: the owner's phone, a second phone's hotspot and a real loss of internet behind Wi-Fi. Steps below. | Needs device |

#### The developer's readings

1. **A timer, not a check at each request's end: agrees with AC3 ("the
   first one reached").** The developer's test: the limit at 60 s keeps
   `connection` when "Stop" is tapped at 70 s with a request still open.
2. **The plan's last tiles: agrees, and the message is right.** QA's
   test: with the first tile answered at 1 s and the last tile started at
   45 s, the limit comes at 61 s with the last request open; it is
   answered at 63 s, the tile is kept (2 fetched), and the save ends then
   with `connection`. With the store's 20 s timeout a request can be open
   when the limit comes only if requests failed in the 60 s before it (6
   here), so tiles are missing and "Try again later" is true.
3. **Ties: agrees.** QA's test: an answer due at 60 s (a request started
   at 40 s, answered after 20 s) comes at the limit's instant; the limit's
   timer, started at the first request, fires first, so the save ends at
   60 s with `connection`, no request starts at 60 s, and the late tile is
   still kept. The developer's AC1 test covers the tie with timeouts at
   60 s. On a phone the store's timers start after the limit's, so a
   timeout never falls before it at the same instant.
4. **"Since the first request started": agrees.** The timer starts just
   before the first worker's first request, in the same turn as the
   second worker's.
5. **A timer factory as the seam: fine.** It needs no package, and the
   provider passes nothing, so the app uses `Timer.new`.

### Review of the code against CLAUDE.md and the decisions (round 18)

| Rule | Finding |
| --- | --- |
| D31 | The guard still compares raw inputs and keeps nothing as a draft; Back and a reminder sharing one dialog now end as one answer: the reminder's navigation wins on "Discard". |
| O40 | A plan counts only when a saved version with a practice is in effect today or later in a year it covers; the monthly notification doesn't count a chore alone. Chore reminders keep counting any enabled chore (AC2); see observation 68. |
| O41 | 60 s with no answer (a tile or a 404) stops a save; the map's view keeps its 20 s timeout; the store is unchanged. |
| The domain stays pure | `hasPracticesFrom` and `remindersCouldCome` read no clock (`now` is passed in); `schedule_ends.dart` imports `dashboard.dart` and `monthly_plan.dart`, both in `core/domain/`; `maxSaveSilence` is a constant. |
| D10 | No feature imports another; the guard and registry stay in `core/`. `layers_test.dart` passes. |
| Stored names never change (D6), O15 | Nothing stored; no schema, key, id, kind or channel changed. |
| Offline, secrets, packages | Nothing new needs the network; no secret; no package. |
| American spelling (O34) | The diffs and QA's files pass the spelling guards; this report, which the guards don't scan, was checked by hand. |
| Dead code | None. `kept` is used by `DiscardGuard`. |
| Obvious bugs | None blocking; observation 70 by reading. |

### Defects (round 18)

None. D04-12 is fixed.

### Observations (round 18; not defects)

Numbered from 68.

68. **With chore reminders on, a practice chore whose practice no longer
    applies still plans the last notification** (trivial, for the
    analyst). AC2 keeps "an enabled chore counts, as today", and the
    developer reads it for practice chores too. But a practice chore comes
    only on days when its practice applies (`planChoreReminders`), so on a
    phone whose plan has ended and whose only chore is for one of its
    practices, "Your reminders stop after today" is still planned though
    no reminder can come (QA's "as built" test), which O40 ("count only
    what can still bring a reminder") meant to avoid. If the owner agrees,
    a practice chore could count only while its property's
    `hasPracticesFrom(today)` holds (or its practice is in a plan from
    today).
69. **On the last days of a plan's final year, the last notification is
    planned alone** (trivial; as AC1 pins). On Dec 31, 2026, a 2026-only
    plan counts (AC1), though no reminder of its Dec-Feb window falls on a
    later day, so a run then plans only the last notification, at the
    horizon's end. Any run on or after Jan 1, 2027 cancels it (QA's test).
    Only a phone not opened from Dec 31 until the horizon's end would show
    it, saying reminders stop after a day on which none were left. The
    rule may say yes when nothing comes (the developer's reading 1, AC3);
    no change suggested.
70. **A lower form whose question throws would leave the top form's Back
    waiting** (trivial, by reading; no test). If `mayReplaceStack()`
    throws while asking a form under one that answered "Discard" (its
    `ask` throwing), `kept` isn't called, so the top form's `_replacing`
    stays pending: a Back waiting on it never goes on, and a later Back's
    "Discard" waits on the same mark until another reminder settles it.
    No form's question can throw today (`askDiscardChanges` and the photo
    prompt only show a dialog), so it can't happen now. Calling `kept` on
    the forms asked when the pass ends with an error (a `try`/`catch`
    around the loop) would close it before S04-22 and S04-33 add guards.

### The owner's phone steps (round 18)

S04-42 AC8 (Needs device): a save stops within about 80 s when the
internet behind the Wi-Fi goes.

1. On a second phone, turn on its hotspot with its mobile data on. On the
   test phone (with v0.4.0), turn mobile data off and connect to that
   hotspot's Wi-Fi.
2. Open a property whose boundary gives a few hundred tiles. If its
   imagery is saved already, delete it first in Property details, "Saved
   imagery".
3. In Property details, "Saved imagery", tap "Save imagery for offline
   use", then "Save". Wait until the line reads "Saving imagery: 30 of
   …" or more.
4. On the second phone, turn its mobile data off (the hotspot stays on,
   so the test phone keeps Wi-Fi with no internet behind it). Start a
   stopwatch at that moment and note the number in "Saving imagery: N of
   …".
5. Watch the test phone without touching it. When the section reads
   "Saving stopped: the connection was lost. Try again later.", stop the
   stopwatch and write down the time. Expected: about 60 to 80 seconds (a
   little more if a tile arrived just after step 4); no snackbar; "Save
   imagery for offline use" can be tapped.
6. On the second phone, turn its mobile data back on, and check that the
   test phone can open a web page.
7. On the test phone, tap "Save imagery for offline use", then "Save".
   Expected: the count starts near the number noted in step 4 (tiles
   already saved aren't fetched again), and the save ends with "Imagery
   saved for offline use".
8. Report the time from step 5 and whether steps 5 and 7 showed what was
   expected.

Optional (S04-19, D04-12): open "Log work", type a note, press Back, pull
down the shade and tap a custom chore's reminder for another property
while "Discard changes?" shows; "Discard" should open that property's
Home with it current.

### Sprint 4 (v0.4.0) status after round 18

- S04-19: **Done** (D04-12 fixed). Observation 58 is for S04-25;
  observation 70 is trivial.
- S04-41: **Done**. Observations 68 and 69 are trivial.
- S04-42: **Done**, with AC8 Needs device (the steps above).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 19: S04-15

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 331e132` ("Merge S04-15 into
sprint-04"). The developer's two commits are `55a7ca3` (the overlay move,
on `447cce4`) and `edd5dd5` (the overview, on `55a7ca3`), the second parent
of `331e132`. `git diff 8449b5f 331e132 -- app` is exactly the developer's
code and test files plus the one changed test in QA's round 17 file, and
`git diff 447cce4 8449b5f -- app/lib` (D04-12, S04-41, S04-42) touches
none of S04-15's files. QA touched no file under `app/lib/`. A developer
was building S04-22 alongside, in its own worktree.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-15 The overview map | 12 | 11 | 0 | 1 (AC12: Needs device) | Done |

### Results of analyze and test (round 19)

Run from `app/` after `git reset --hard 331e132`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's one new test file and the two docs |
| `flutter analyze` | No issues found! (with QA's file in place) |
| `flutter test` (UTC) | All tests passed: 7448 passed, 12 skipped, 0 failed, with QA's file in place. Background commands stop after 30 minutes here, so the run was in three groups by folder, at most two at a time, on a machine shared with a developer's run: `test/core` (21:23 to 21:39 UTC, 15:24; 4152 passed, 8 skipped); the other `test/features` folders with `accessibility_qa_test.dart` and `end_to_end_qa_test.dart` (21:23 to 21:45, 21:56; 1496 passed, 1 skipped); and `test/features/map`, `test/drift` and the top-level files (21:45 to 22:06, 20:49; 1800 passed, 3 skipped). About 43 minutes from start to end (58:09 of group time). The 12 skipped are round 18's 12. The expanded reporter didn't print every test's line for `test/core`, so QA ran seven files again with a JSON file reporter (below); `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed there; no flake this time |
| At `55a7ca3` (the overlay move alone, extracted with `git archive`) | `test/features/map` and `test/core/map`: 1654 passed, 1 skipped, 0 failed (21:39 to 21:57, 17:39) |
| Run alone while writing | `overview_map_round19_qa_test.dart` 22 passed; `layers_test.dart`, `tile_store_round5_qa_test.dart`, `system_bar_scan_test.dart`, `current_property_selector_test.dart`, the two spelling guards and `overview_marker_round15_qa_test.dart`: 58 passed |

QA added 22 tests in one new file; all run and pass. No production code,
fixture or existing test was changed. The file is formatted with `dart
format`.

- `app/test/features/map/overview_map_round19_qa_test.dart` (9 unit and
  13 widget tests): the selector's wait for the read-back with
  `lastPropertyId` as a stream the test feeds: the chosen id, another id
  first, an error, the property already current, nothing read yet when
  asked, two choices before either is read back (observation 72, as
  built) and the selector's provider rebuilt during the wait (observation
  71, as built); the grouping zoom at and around each half level, and a
  group's "Zoom in" splitting it (AC3, AC6); no property placed, then one
  placed, and a new county (AC2, AC7); "Open map" on a group's member
  placed from its address, and "Zoom in" on the live rows (AC5, AC6,
  AC10); a marker's sheet left open under a tapped reminder over a
  changed "Log work" form ("Keep editing" and "Discard", S04-19) and under
  an entry's link to another property's feature (AC10, S04-14 AC5); the
  sheet at 200% text on 360 x 640 dp, the longest name shown in full at
  1.0x, 1.3x and 2.0x (observation 73, as built), and what a screen
  reader hears for "Open map" (observation 74, as built).

### What the change did

- **`55a7ca3`, the overlay move** (five files under `lib/`, no test):
  `map_overlays.dart` (`MapOverlays`, `_CardsColumn`, `_Scrolling`, the
  three layout constants, `MapSnackBarProbe`), `map_buttons.dart`
  (`MapButtons` with "+", "−" and a `last` button, `mapButtonStyle()`),
  `offline_banner.dart` (`OfflineBanner(text:)`) and `network_watch.dart`
  (`mixin MapNetworkWatch`: the three fields and three methods), and
  `map_screen.dart` using them.
- **`edd5dd5`, the overview**: `overview_map.dart` draws the markers,
  regroups by `overviewGroupingZoom`, caches the scene, fits on open, on
  a change of placed points and on "Show all properties", and opens a
  marker's sheet; `overview_data.dart` (`OverviewData`,
  `overviewDataProvider`, auto-dispose); `overview_sheet.dart`
  (`showOverviewMarkerSheet`, `OverviewMarkerSheet`, `OverviewTexts`);
  `core/app/property_labels.dart` gains the three source texts and
  `mapPointSourceLabel` (moved from `property_texts.dart`, which
  re-exports them); `core/app/current_property.dart`:
  `CurrentPropertySelector.select` writes, waits for `readBack`, then
  ends the overview; the app's `readBack` is `_lastPropertyIdReads`, a
  `ref.listen` on `lastPropertyIdProvider` (with `fireImmediately`) that
  completes on the chosen id, on any id other than the first it read, or
  on an error. Tests: the new `overview_map_test.dart` (33), S04-14's
  `map_overview_test.dart` (its pins of the empty overview now expect the
  markers), a row in `system_bar_surfaces.dart`, and one test in QA's
  round 17 file.

### The overlay move (`55a7ca3`): no change in behavior

- **Compared by hand and by `diff`.** QA took every line `55a7ca3` removed
  from `map_screen.dart`, renamed `_MapOverlays` and `_SnackBarProbe` to
  their public names, and compared it with the new `map_overlays.dart`
  with comments and blank lines left aside: the overlay layout,
  `_CardsColumn`, `_Scrolling`, the three constants and the probe are
  identical apart from `super.key` and the imports. `MapNetworkWatch` is
  the three fields and the three methods verbatim (`_checkNetwork`,
  `_onTilesFailed`, `_onTilesRecovered` renamed), with `mapOffline`
  standing for `_offline || _tilesFailing`. `OfflineBanner` is the old
  card with its text passed in (`offlineBannerText` on the property's
  map). `MapButtons` is the old column with the third button passed in;
  `_MapBody` builds "Go to my location" exactly as before (the same
  tooltip, style, spinner while locating, and `busy ? null :
  onGoToMyLocation` for the old `enabled: !busy`). The `ListenableBuilder`
  on the controller still wraps all three, so "+" and "−" enable as
  before.
- **The tests at `55a7ca3`.** `55a7ca3` changes only the five files under
  `lib/`; no test. QA extracted `55a7ca3` with `git archive` into the
  scratchpad and ran `test/features/map` and `test/core/map` there:
  1654 passed, 1 skipped, none failed.
- **Since then.** `map_screen.dart` and the four new files are unchanged
  from `55a7ca3` to `331e132`. Of the property map's tests only
  `map_overview_test.dart` changed, and only in S04-14 AC3's test, whose
  lines pinned the empty overview that S04-15 AC2 fills (the camera's
  move, the two markers, `onPropertyTap`); `git diff 8449b5f 331e132` of
  that file is exactly those lines and one import. All pass in the full
  run.

### S04-15 The overview map

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (a source test: the private classes and the network check left `map_screen.dart`, the four files declare them, both maps use each) and widget (both maps lay out with `MapOverlays` and `MapButtons` and show their own banner text when tiles fail; it goes when they load). QA, read and run: the move compared line by line (above); the map and `core/map` tests pass at `55a7ca3` and, unchanged but for S04-14 AC3's test, at `331e132`. | PASS |
| 2 | Developer, widget (3): three sources placed and one not, the camera's one move is `overviewStart`'s, the scene equals `buildOverviewScene(groupOverviewMarkers(…, 9))`, the three group at zoom 5; one placed property gets Texas stretched to hold a point in Oklahoma; no marker before the camera has a zoom. QA, widget: with no property placed, the camera fits Texas (`overviewStart([])`) and no marker shows; placing one fits again and its marker shows. | PASS |
| 3 | Developer, widget (2): two properties 3.5° apart are one marker from 5.0 to 5.4999 with the same scene object, though grouping at 5.45 would split them, and two from 5.5; "+" and "−" regroup. QA, unit: `overviewGroupingZoom` at and around each edge (0.49, 4.4999999, 4.5, 4.9999999, 5.25, 17.75 and others). QA, widget: a group's "Zoom in" moves the camera past the half level and the group splits into two named markers. Read: `_onCamera` calls `setState` only when the level changes, and `_sceneFor` rebuilds only for new data (by identity), a new level or a new selection. Observation 55: every test whose markers depend on the zoom after a fit sets the fake camera's zoom itself (`setZoom`); the others group alike at the real fit's zoom (points meters apart are capped at `propertyZoom`, as the fake is, and two distinct points fitted with 72 dp padding stay more than a box apart on a 360 dp phone, even at the half level below the fit's zoom). | PASS |
| 4 | Developer, widget (2): the sheet's name, "Llano County · 1,250 acres", "From the property boundary", "Open map", and no title or "Zoom in" for one; the marker selected and drawn last; every table the same after the tap and after closing; each source's text in a group of three, a long name with `maxLines: 2` and an ellipsis, rows in the marker's order. QA, widget: "From the address (approximate)" on a member's row; with Roboto at 360 dp, names are shown in full up to 50 characters at 1.0x, 29 at 1.3x and 16 at 2.0x, and longer ones are cut after two lines (observation 73); a screen reader hears "Open map" alone (observation 74). | PASS |
| 5 | Developer, widget (5): "Open map" on Bar B and on Home Ranch (already current), each through S04-14's `expectPropertyMap` with Home showing it; with `lastPropertyId` fed late, "Open map" and "Switch property" over the overview keep the overview until the id is read back and build no property map on the way; entering again and back afterward. QA's round 17 test "(developer's reading 5)" now pins the fix (below). QA, widget: "Open map" on a group's member that isn't the anchor and is placed from its address: it becomes current, the Map tab starts where `mapStart` says (`CenterOn` its address point at `propertyZoom`) and Home shows it. QA, unit: the read-back's exits (below). | PASS |
| 6 | Developer, widget (3): "3 properties here", "Zoom in" at least 48 dp, its fit (`FitToBounds` of the three, `overviewFitPadding`, `maxZoom: propertyZoom`) and the sheet closed; two at one point: no "Zoom in" (the camera `CenterOn` at `propertyZoom`); 50 rows scroll and rows 1, 18, 34 and 50 each scroll into view and take a hit test, and the last one's "Open map" lands. QA, widget: "Zoom in" fits the live rows' points (a member's address moved while the sheet is open is fitted where it is now); with the one apart removed and the two left at one point, the title reads "2 properties here" and "Zoom in" goes. At 200% text the title, "Zoom in" and every row's "Open map" can be reached and tapped. | PASS |
| 7 | Developer, widget (2): placed, moved, removed, added (one added with no point doesn't fit), and a boundary moved: one more move each, equal to `overviewStart`'s; a rename and new acres don't move the camera; "Show all properties" fits, twice. QA, widget: with nothing placed, "Show all properties" fits Texas again; a new county doesn't move the camera. Read: `_fitWhenPlacedChange` compares a map of property id to point (`mapEquals`). | PASS |
| 8 | Developer, widget (2): with no network and with tiles failing, the banner reads the overview's text exactly (not the property map's), and the markers, the sheet and "Open map" work. Read: `OverviewMap` mixes in `MapNetworkWatch` and passes the tile callbacks to its surface, as the property map does. | PASS |
| 9 | Developer, widget (1): "+", "−" and "Show all properties", 48 dp each; no "Go to my location", my-location icon, floating action button, "Add", crosshair or filter bar; the surface has no `onLongPress`, `onTap`, `onFeatureTap`, `onBoundaryTap`, `onMarkerDrag` or `onVertexDrag`; after every button and a marker's sheet, the location service was asked nothing and "Finding your position…" never shows. Read: no overview file imports the location service or its provider. | PASS |
| 10 | Developer, widget (8): the sheet closes when Home's sheet chooses B and A, on the Properties tab, on a `/home?propertyId=` route and when a new property is saved; system back closes only the sheet; a rename changes the row, removals leave rows and the title goes at one row, the last removal closes the sheet; a removed point leaves its row. QA, widget: with a marker's sheet open and a changed "Log work" form over it, a reminder for Bar B tapped: "Keep editing" keeps the form, the overview, the sheet and the current property; "Discard" opens Bar B's Home, ends the overview, and the sheet is gone when the Map tab shows (Bar B's map where `mapStart` says). An entry's "Location on map" link to Bar B's feature with Home Ranch's marker sheet open: the sheet closes, the overview ends, and only the feature's sheet shows. | PASS |
| 11 | Developer, widget (2): on the real surface, with Roboto, 360 x 640 dp, 1.3x text and offline, in light and dark: the banner and the three buttons lie above the credit and apart, the credit above the shell's bar; the marker tapped on screen, its sheet passes `androidTapTargetGuideline` and `textContrastGuideline`. QA, widget (beyond the criterion): at 2.0x text the sheet lays out with no overflow and passes `androidTapTargetGuideline`. | PASS |
| 12 | Needs device: the owner's phone (or QA's) with two or three properties, imagery and airplane mode. Steps below. | Needs device |

#### The selector's wait for the read-back (QA observation 63)

QA's unit tests feed `lastPropertyId` through a stream, so the stored
choice is read back only when the test says:

- **The chosen id read:** `select` writes, then waits with the overview
  on while the old id is still read; it returns and ends the overview
  when the chosen id is read.
- **Another id read first** (a later choice, or a restore that swapped
  the database): it returns and ends the overview.
- **An error from the read:** it returns (no throw) and ends the
  overview.
- **The property already current:** it returns at once, with no new read.
- **Nothing read yet when asked:** the first id read is taken as the old
  one, and the chosen id then ends it.
- **A failed write** (round 17's test): `select` throws before it waits,
  and the overview stays on with the stored id unchanged.
- **The provider rebuilt during the write** (round 17's observation 64
  test, unchanged): `select` throws Riverpod's `UnmountedRefException`
  after the write, now from `ref.listen` in the wait rather than from
  `endOverview`, and the overview stays on. No worse than before.
- **The provider rebuilt during the wait** (new): Riverpod closes the
  wait's listener, so `select` never returns, even after the chosen id is
  read, and the overview stays on (observation 71, as built).
- **The stream never reads the chosen id:** `select` waits. In the app
  `lastPropertyIdProvider` is drift's watch of the key, which reads again
  after every write, so this can't happen with the real database; a
  container disposed while it waits leaves a future that never completes
  and nothing else.
- **Two choices before either is read back:** both waits end on the
  first id read (observation 72, as built).

Callers that await `select`: the switcher sheet pops after it, the
Properties tab and a saved new property go Home after it, the router's
`/home?propertyId=` and the entry form's `_close` go on after it; the
Agenda and `OpensForProperty` don't await. Each now goes on about one
read later (about 40 ms on a phone), which the full suite and QA's late-id
tests accept; none holds a state that the wait could leave behind, except
in observation 71's race.

#### QA's round 17 file

`git diff 8449b5f 331e132 -- app/test/features/map/map_overview_round17_qa_test.dart`
changes one test, "(developer's reading 5)", and nothing else: its name
now says "fixed in S04-15 for observation 63", and its checks now pin the
fix: the first frame after choosing Bar B (with the id read back 40 ms
late) is the overview, the last is Bar B, Home Ranch's map is never shown,
every frame after the overview is Bar B, no scene drawn on the way has
Home Ranch's boundary, and the camera's moves are `[startB]`, with the flag
off, Bar B stored and no exception. That is a fair change: the old checks
pinned the flash the fix removes, the frames are still sampled the same
way, and the new checks are stricter (the old ones allowed any frames
after Home Ranch's to be Bar B; the new ones forbid Home Ranch at all).
Every other test in the file is unchanged and passes, observation 64's
and "a write that fails leaves the overview on" among them.

#### The developer's readings

1. **One property left keeps the overview: meets the story and D28.** As
   S04-14's reading 2 (round 17): nothing in S04-15 ends it, the title
   opens "Switch property" and back leaves. The developer's test pins it.
2. **The overview ends once the choice is read back: meets observation
   63 and D28**, for every way of choosing (the write still comes first,
   the end is still explicit and still happens for the property already
   current). The exits are as the handoff says, except a rebuild during
   the wait (observation 71) and two quick choices (observation 72).
3. **AC10 "removed" includes a point removed: meets design 4.3**, whose
   sheet lists "the marker's properties", that is, properties on the
   map; S04-16's list is where unplaced ones go.
4. **AC7 "added" is a placed point added: meets design 4.5** ("when the
   set of placed points changes"). A property added with no point isn't
   on the map, so there is nothing new to fit.
5. **The property already current: right.** QA's unit test: the
   read-back returns at once, the flag ends, and the developer's AC5
   test shows a fresh property map with `mapStart`'s move only.
6. **Two "Zoom in" labels: fine.** The sheet is a modal route on the Map
   tab's navigator, whose barrier hides the overview page (and its "+")
   from the screen reader while it is open.
7. **"Open map" read without the name: not against a criterion.** NFR-10
   ("screen-reader labels throughout, and layouts that hold up at 200%
   text size") is a Next requirement, S04-15 traces to NFR-2, NFR-5 and
   NFR-8 only, and no criterion asks for it. Read in order, a screen
   reader meets the row's name, county and acres, and source before its
   button; only a user touching the buttons one by one hears "Open map"
   with no name. Observation 74.

#### Accessibility and text size

- **The sheet at 200% text** (QA's test, 360 x 640 dp, Roboto): no
  overflow; the title, "Zoom in" and each "Open map" can be reached by
  scrolling and take a tap; `androidTapTargetGuideline` passes; "Open
  map" on the 100-character name lands on its map.
- **Names at large text** (observation 73): the name column shares the
  row with "Open map", which grows with the text, so at 2.0x a name
  shows in full only up to about 16 characters.
- **The marker's label** stays at 130% (observation 54, round 15's test
  `overview_marker_round15_qa_test.dart`, unchanged and passing). The
  screen reader reads the marker's full name (S04-13).

### Review of the code against CLAUDE.md and the decisions (round 19)

| Rule | Finding |
| --- | --- |
| D21 | The overview draws a pure `MapScene` through `MapSurface`; no overview file imports `flutter_map` or anything in `core/map/surface/`. |
| D22 | Every point comes from `placeOverviewProperties` (S04-12), which reads `propertyMapPoint`; nothing is stored. |
| D25, D28 | "Open map" and every picker go through `selectCurrentProperty`; the selector is still the one writer of `lastPropertyId` (round 17's scan passes), writes first and ends the overview explicitly, also for the property already current. |
| D29 | The scene carries markers, labels and the selection; the selection is the widget's own state; the tap changes nothing (the developer's snapshot test); nothing is stored. |
| D10 | `features/map/` imports `core/` only; the source texts moved to `core/app/property_labels.dart` so it needn't import `features/properties/`. `layers_test.dart` passes. |
| NFR-8 | No position is asked for (AC9's test; no import of the location service). |
| Stored names never change (D6), O15 | Nothing stored; no schema, key, route, backup or package change. |
| Offline, secrets, packages | Nothing new needs the network (tiles as before); no secret; no package. |
| American spelling (O34) | The diffs and QA's file pass the spelling guards; this report, which the guards don't scan, was checked by hand. |
| Dead code | `OverviewData.fitKey` is used nowhere (the state keeps its own `_placedPoints`), and `texasFit` in `map_overview_test.dart` is now unused (observation 75). |
| Obvious bugs | None blocking; observations 71 and 72. |

### S04-43's guard and scan, and S04-19's guards (round 19)

The scan (`system_bar_scan_test.dart`) finds `showOverviewMarkerSheet`
and the guard list has its row, "A marker's sheet on the overview (two
properties at one marker)", which places both guard properties a few
meters apart, enters the overview and taps the marker;
`qa_s04_43_system_bar_test.dart` opens it at each of its views and checks
that its controls clear the 48 dp bar and a tap reaches the last. Both
pass in the full run. S04-19's guards: QA's two new tests (AC10 above)
and round 17's two (over the overview without a sheet) pass with the
read-back in place.

### Defects (round 19)

None.

### Observations (round 19; not defects)

Numbered from 71.

71. **A selector rebuilt while it waits for the read-back never returns**
    (minor, for the developer; it widens observation 64). If
    `currentPropertySelectorProvider` is rebuilt between the write and
    the read-back (its settings provider changes when a restore reopens
    the database), Riverpod closes the wait's `ref.listen`, so `select`
    never returns, even after the chosen id is read (QA's "as built"
    test). The chosen property is current; the overview stays on until
    the user leaves it or chooses again, and a caller that awaits stays
    where it is: the switcher sheet stays open, and a saved new property
    or a log form opened on its own doesn't go Home. Before S04-15 the
    same race (during the write only) threw instead; that case is
    unchanged. Only a selection racing a restore can do either. Ending
    the wait in `ref.onDispose` and reading `mapOverviewProvider.notifier`
    once before the write (observation 64's fix) would close both.
72. **Two choices before either is read back end the overview on the
    first** (trivial). `select(B)` then `select(C)` within one read: the
    first id read, B, ends both waits (for C's it is "another id than the
    first"), so the overview ends while C is still on its way and the Map
    tab can show B's map for a few frames before C's. It needs two
    choices within about 40 ms (a tapped reminder and a sheet tap); the
    end state is right.
73. **The sheet cuts names longer than two lines, which on a 360 dp phone
    is about 50 characters at 1.0x, 29 at 1.3x and 16 at 2.0x** (minor,
    for the analyst and the owner). AC4 asks for "the name in full, on
    two lines at most", and design 4.3 says the sheet shows "a name the
    marker had to shorten"; with names up to 100 characters both can't
    hold, and the developer kept the two lines (`maxLines: 2`, ellipsis).
    QA measured with Roboto, the row's "Open map" beside the name: the
    developer's own 62-character sample is cut at 1.0x, and at 2.0x
    "Rancho Las Golondrinas" is cut. Most ranch names are shorter; if
    the owner wants long names whole, the sheet could allow more lines
    (it scrolls anyway) or put "Open map" under the texts at large text
    sizes.
74. **A screen reader hears each row's button as "Open map" alone**
    (trivial, for the analyst; the developer's reading 7). Read in order
    it follows the row's name, so it is clear; touched on its own, it
    doesn't say which property. A semantics label such as "Open map,
    Hilltop Ranch" is one line when NFR-10 (Next) is taken up.
75. **Two unused names** (trivial, for the developer's next touch):
    `OverviewData.fitKey` (the state compares its own `_placedPoints`)
    and `texasFit` in `map_overview_test.dart`, whose last use S04-15's
    change to S04-14 AC3's test removed.

### The owner's phone steps (round 19)

S04-15 AC12 (Needs device): the overview on a phone. Use a build of
v0.4.0 (or of `sprint-04` from `331e132` on).

1. Have three properties: one placed on the map in Llano County, one with
   a boundary near Kerrville, and a third placed within a few miles of
   the first. (Property details, "Place on map", or draw a boundary on
   the Map tab.)
2. On the Map tab, tap the title and choose "All properties". Check that
   the names read clearly (white text on a dark pill) on the imagery.
3. Turn on airplane mode, leave the Map tab and come back (the overview
   stays on). Check that the banner ends "Your properties still show."
   and that the names still read on the gray background.
4. Turn airplane mode off. Find the two nearby properties: they show as
   one marker, "2 properties". Pinch in: it splits into two named
   markers. Pinch out: they join again.
5. Tap the "2 properties" marker. The sheet reads "2 properties here"
   with "Zoom in", and each row shows the name, the county and acres,
   where the point comes from, and "Open map"; the marker is outlined
   while the sheet is open. Tap "Zoom in": the sheet closes and the map
   zooms to the two, which split.
6. Tap one property's marker, then "Open map". The Map tab goes straight
   from the overview to that property's map, with no frame of the
   previous property's map (QA observation 63), and Home shows it.
   Repeat from the overview with the title's "Switch property" instead
   of a marker, choosing another property.
7. Turn airplane mode on again, open the overview, and check that the
   markers, names, sheets, "Zoom in" and "Open map" all work.
8. Set the phone's font size to the largest (Settings, Display, Font
   size; 200%). On the overview the marker labels stay at their 130%
   size (observation 54); tap a marker and check that the sheet's rows
   and buttons fit and can be tapped. Note any name cut in the sheet
   that you'd want whole (observation 73). Set the font size back.
9. Report the phone, its Android version, which steps showed what was
   expected, and the label width that reads best: the labels are 96 dp
   wide today (`overviewMarkerWidth`); say if names are cut too short
   or markers group too often.

### Sprint 4 (v0.4.0) status after round 19

- S04-15: **Done**, with AC12 Needs device (the steps above).
  Observations 71 and 73 are minor; 72, 74 and 75 are trivial.
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 20: S04-22

On 2026-12-04, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard b500b49` ("Merge S04-22 into
sprint-04"). The developer's commit is `a698c56`, the second parent of
`b500b49`, built on `8449b5f`. `git diff 8449b5f b500b49 -- app/lib` is
S04-15's files (round 19) and S04-22's six; none is in both, and
`git diff a698c56 b500b49 -- app/lib` adds only S04-15's. QA touched no
file under `app/lib/`. A developer was building S04-16 alongside, in its
own worktree.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-22 "Discard changes?" on the other forms | 7 | 7 | 0 | 0 | Done |

### Results of analyze and test (round 20)

Run from `app/` after `git reset --hard b500b49`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's four new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place; QA first removed an unneeded import from its own file) |
| `flutter test` (UTC) | All tests passed: 7580 passed, 12 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, and this machine was slower than in earlier rounds (a developer's run alongside), so the run took six groups, at most two at a time: `test/core` and `test/drift` (22:35 to 23:05, stopped by the limit at 29:29 in `test/drift`'s last file with 4199 passed, 8 skipped, 0 failed; every `test/core` file had finished: the log's last `test/core` line is at +4154, 28:15, and every later line is `test/drift`'s); `test/drift` again with QA's two new `test/core` files (23:07 to 23:13, 5:12; 64 passed: drift's 60 and QA's 4); `test/features/map` in two halves of 34 files (23:08 to 23:20, 12:05, 602 passed; 23:20 to 23:32, 11:38, 759 passed, 1 skipped); `test/features/log` and `properties` (23:13 to 23:38, 24:38; 868 passed, 1 skipped); and the other `test/features` folders with the files directly in `test/features` and `test/` (23:32 to 23:50, 17:56; 1133 passed, 2 skipped). The groups after the first used a JSON file reporter, checked for unfinished tests (none). The total counts `test/core` as 4199 less the 45 drift tests the stopped run had finished, which agrees with round 19's 4152 plus S04-22's 2: 4154 + 60 + 4 + 1361 + 868 + 1133 = 7580. About 75 minutes from start to end (about 101 minutes of group time); two earlier attempts at larger groups were stopped by QA before the limit and aren't counted. The 12 skipped are round 18's 12. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed in the `test/core` group; no flake this time |
| Run alone while writing | QA's four files, 25 passed (again after the import fix); the spelling guards, `layers_test.dart` and `system_bar_scan_test.dart` with QA's files in place, 25 passed |

QA added 25 tests in four new files; all run and pass. No production
code, fixture or existing test was changed. The four files are formatted
with `dart format`.

- `app/test/features/properties/property_form_discard_round20_qa_test.dart`
  (14 widget tests): a stored ecoregion text that matches nothing, with
  the list loaded and loading after the form opened; a change made while
  the list loads staying a change after the match, and only the match
  left once it is put back; the county list loading late; a Sprint 1
  account with no county (preset to the County) and an owner with no
  State; the address moved and typed back (its point comes back); a
  suggestion with the same text and the same point; a blank owner card
  added on Edit with its State cleared (no change), "OK" (a change) and
  "TX" again; an account row of spaces; an owner removed and retyped in a
  new card (a change); owner cards moved up and back; "Discard" from a
  notification and from Back (an owner card's address) during the
  lookup pause, with no lookup afterwards; "Keep editing" leaving the
  lookups on.
- `app/test/features/forms/s04_22_forms_round20_qa_test.dart` (7 widget
  tests): a Home notification over the changed feature form, chore
  editor and practice editor ("Keep editing" drops the tap and keeps the
  value; "Discard" goes Home and every table is unchanged); an unchanged
  chore editor isn't asked; and, as built, Back while Save waits on the
  chore editor and the feature form (observation 76).
- `app/test/core/app/form_guards_round20_qa_test.dart` (3 unit tests):
  observation 70's `catch` with the top question throwing (the same
  error rethrown, only that form told `kept`), the paths without a
  throw, and, as built, a `discard` that throws (observation 77).
- `app/test/core/widgets/discard_guard_round20_qa_test.dart` (1 widget
  test): as built, a form whose `discard` throws after "Discard" from a
  notification stays open and Back no longer closes it (observation 77).

### What the change did

- Each of the four forms wraps its `Scaffold` in S04-19's
  `DiscardGuard(inputs: _inputs, listenable: …, leaving: _closing)`, with
  one `_inputs()` per form listing what Save writes, texts as typed;
  `_closing` is set with `setState` once Save has written (and, in the
  chore and practice editors, once "Delete" is confirmed).
- `property_form_screen.dart`: `_inputs()` (19 entries; accounts as `(id,
  number, county)` records, only rows Save keeps; owner cards through
  `OwnerDraft.inputs()`, null for a card Save drops); `_typing`, a
  `Listenable.merge` of every text controller, each account's number,
  each card's six fields and the physical address's suggester, built in
  each build; `_addressPoint` shared with `_save`; `_openedLocation` and
  `_matchedOpened` for the ecoregion match; `discard: _stopLookups`,
  which closes every suggester.
- `owner_cards.dart`: `OwnerDraft.texts` and `OwnerDraft.inputs()`.
- `feature_form_screen.dart`, `chore_editor.dart`,
  `practice_editor_screen.dart`: `_inputs()` with the hidden inputs left
  out (see the readings below), and `_closing`.
- `form_guards.dart` (observation 70): `mayReplaceStack()` wraps the
  asking loop in `try`; on a throw it tells every form asked so far
  `kept` and rethrows. The discard loop after it is unchanged.
- Tests: four new files (105 tests), two observation 70 tests, the
  helpers file, and six existing tests changed (below).

### S04-22 "Discard changes?" on the other forms

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (`property_form_discard_test.dart`, 43): Add with only "TX" and an Edit opened with every input filled in (two owners, two accounts in two counties, an additional county, the address and its point, the report, the fence) register nothing and close with no dialog by both backs; a stored ecoregion text matched before and after the form opened is no change; 18 inputs on Add and 9 on Edit are each a change and "Discard" leaves every table as it was (owner card added, removed, edited, moved, its State; account added, removed, its number, its county; additional county added and removed; the address moved); a blank owner card or account row is no change, typing in it is one, clearing it again isn't; a picked suggestion that changed the fields is a change, and typing them back is none; a suggestion with the same texts and another point is a change. QA, widget (14, above): a stored ecoregion that matches nothing (loaded and late), a change made before the late match, the county list late, Sprint 1 rows the form fills in, values put back (address and point, owner order, a blank card's State), a same-point suggestion, an account of spaces, an owner removed and retyped. Read: `_inputs()` lists exactly what `_save` writes (every `copyWith` field, the owners `toFields()` keeps, the accounts `accountFieldsOf` keeps, with the same `effectiveCounty` and `_addressPoint`); `_PropertyForm` is built only once the property, its owners and its accounts have values, so the guard's snapshot (its `initState`, in the form's first build) is taken with them filled in; the ecoregion match is the only value the form changes by itself after that, and it maps to the opened location while the location is unchanged. | PASS |
| 2 | Developer, widget (`feature_form_discard_test.dart`, 15): a new point and an edited feature (every input filled in) open unchanged, both backs; editing, the type, name, activity, practice and notes each a change, "Discard" leaving the database as it was; on a new point, choosing a type (which fills in the name and activity) is a change. Read: `_inputs()` is Save's `MapFeatureFields` before trimming (`_type`, name, activity, practice only with an activity, notes); the form is built only after the stored feature, the plans and the feature names load. | PASS |
| 3 | Developer, widget (`chore_editor_discard_test.dart`, 22): "Add chore" and both stored chores open unchanged, both backs; the name, "For", "Repeats", a day chip, the day of the month and the time each a change; choosing a practice (with its preset) on a new chore is a change; a name hidden by choosing the practice back and days hidden by "Monthly" are no change; an "off" chore opens unchanged and stays off after "Discard". Read: `_inputs()` follows `ReminderFields` (`_for`, the name only under "Something else", `_kind`, the days only while weekly, the day only while monthly, the time); the day chips copy the set before changing it, so the snapshot's set is never changed in place. The developer's reading of "whether it is on" (no input on the editor; Save keeps the stored value) is right: the switch is on "Repeating chores". | PASS |
| 4 | Developer, widget (`practice_editor_discard_test.dart`, 25): a catalog practice, a custom one and a stored one open unchanged, both backs; ten inputs each a change; "Times a year" hidden by another frequency and years hidden by "Every plan year" are no change; after the editor's "Discard" the import wizard shows no dialog and "Discard import" still asks "Discard this plan import?"; in the edit wizard, closing after the editor's "Discard" still asks "Discard this edit?", and after a saved change "Discard changes" asks "Discard your plan changes?". QA, widget: a Home notification over the changed editor in the import wizard. Read: `_inputs()` follows `PracticeFields`; `_savedYears` makes a new sorted list each time, so the snapshot isn't changed when the chips change `_years`; the wizard's screens are untouched. | PASS |
| 5 | Developer, widget: for each form, typing and deleting the same text and choosing a value and the first one again shows no dialog; with a change, the app bar's back and system back each ask, "Keep editing" keeps every value (checked field by field), "Discard" closes the form and `databaseRows` (every row of every table) is as before. QA, widget: the property form's "Discard" from a notification and from Back (an owner card's address) during the lookup pause asks no lookup in the next 3 s; "Keep editing" leaves the lookups on (the paused query is asked). | PASS |
| 6 | Developer, widget: a Home notification over the changed property form asks; "Keep editing" drops the tap, keeping the name and the current property; "Discard" goes to Creek Place's Home with Creek Place current and nothing saved. QA, widget: the same over the feature form, the chore editor and the practice editor (every table unchanged after "Discard"), and an unchanged chore editor isn't asked. | PASS |
| 7 | Developer, widget: the feature form with its writes refused shows "The feature couldn't be saved.", stays open with its values and asks on Back; the property form, chore editor and practice editor with their writes refused (a SQLite trigger) stay open with their values, show no dialog, and ask on Back, and "Discard" leaves every table as it was; Save on each form (Edit and Add for the property) closes with no dialog and leaves nothing registered; "Delete" in the chore and practice editors closes with no "Discard changes?". The failed write goes uncaught on three forms (observation 78). | PASS |

#### The six existing tests changed

Each changed test left a changed form with Back; each now goes through
the dialog with `discardChanges` or `pageBackDiscarding`, which also
expect "Discard changes?" to show, and keeps every expectation it had:

- `s03_1_qa_round9b_test.dart` (QA S03-1 AC6): Back from Edit still
  lands on Property details with the old acres; the second hunk and the
  test name's are `dart format` only.
- `location_pickers_test.dart` (S02-6 AC11, both themes): the picker's
  and the form's guideline checks run before Back, as before; the
  dialog is answered before the wizard part.
- `address_suggestions_test.dart` (S04-3 AC6): leaving during the pause
  still asks nothing in the next 3 s; with "Discard" now between, this
  test is what pins `_stopLookups` (the developer: it fails without it).
- `address_suggestions_qa_test.dart` (round 8): the two held answers
  are still released after the form left, and change nothing.
- `chores_screen_test.dart` (S03-4 AC11, both themes): the guideline
  checks run before Back, as before.
- `add_point_test.dart` (S03-9 AC6): closing without saving still adds
  nothing and shows no snack bar.

None was weakened: each still checks what it did, plus the dialog.

#### Observation 70's `try` in `mayReplaceStack`

Right for what it covers: the question that throws is added to `asked`
before it is awaited, so it is told `kept` too (settling its own
`_replacing`), and every form asked before it is told `kept`, so a Back
sharing any of their questions goes on (the developer's widget test).
`rethrow` keeps the error and its stack. The error then reaches
`openNotificationRoute`, which `NotificationTaps._open` runs with
`unawaited`, so it is an unhandled error in the zone and the tap is
dropped with no message. That is sensible here: no form's question can
throw today (it is a dialog), so a throw is a bug and should surface;
swallowing it would hide one. The `discard` loop after the `try` isn't
covered (observation 77).

### S04-25 AC6 and S04-22's forms

S04-25 AC6 widens S04-19 AC4 to "while it has a change or Save waits",
for every guarded form that passes `busy`. S04-22's four forms pass no
`busy`, so the widened rule changes nothing for them and no S04-22 test
should change with it. Applying it to them later (observation 76) has
three snags:

- The property form and the chore editor set `_saving` without
  `setState` (and reset it in `finally` without one), so a `busy:
  _saving` would not rebuild the guard; both would need `setState`.
- None has an `onBusy` message, and S04-25's "Saving… The form closes
  when the entry is saved." names the entry; each form needs its words
  (texts, which S04-22 couldn't add).
- Their Saves close with `router.pop()` (the property form's Edit with
  no `mounted` check), which pops whatever route is on top; with `busy`
  passed, Back shows no dialog during the save, so this goes away.

Nothing else in S04-22 stands in the way: each form's `_closing` already
feeds `leaving`, and `_inputs()` is independent of `busy`.

### Review of the code against CLAUDE.md and the decisions (round 20)

| Rule | Finding |
| --- | --- |
| D31 | One comparison per form, of raw inputs against a snapshot taken when the guard is first built (after the values load); nothing kept as a draft; each list mirrors its Save. |
| D10 | Each form imports `core/widgets/discard_guard.dart`; no feature imports another. `layers_test.dart` passes. |
| D6, O15 | No schema, stored name, route, backup or package change. |
| NFR-15 | The guard blocks nothing that Save would write; "Discard changes?" is a question, not a validation. |
| Texts | None added; `property_texts.dart` untouched (S04-16 moves texts out of it). |
| Offline, secrets, packages | Nothing new needs the network; "Discard" stops the address lookups; no secret; no package. |
| American spelling (O34) | The diffs and QA's files pass the spelling guards; this report was checked by hand. |
| Dead code | None found. `Listenable.merge` is rebuilt in each build of the property form (the guard swaps its listener each time); cheap, as the developer says. |
| Obvious bugs | None in S04-22's criteria; observations 76 and 77 are edge cases outside them. |

### S04-43's guard and scan (round 20)

No sheet, dialog or route was added. `system_bar_scan_test.dart`,
`system_bar_guard_test.dart` and `qa_s04_43_system_bar_test.dart` pass
in the full run; the four forms still pad their bodies with
`padAboveSystemBar`.

### Defects (round 20)

None.

### Observations (round 20; not defects)

Numbered from 76.

76. **Back while Save waits, on S04-22's four forms** (minor, for the
    analyst: S04-25 AC6 or S04-34). They pass no `busy`, so Back during
    Save's write asks "Discard changes?". QA's "as built" tests, with
    the write held: on the chore editor, "Discard" closes the editor and
    the chore is saved anyway when the write ends; if the write ends
    while the dialog shows, Save's `router.pop()` closes the dialog
    instead of the editor, which stays open, saved, until Back closes it
    with no question. On the feature form, `router.pop(name)` hits the
    `DialogRoute<bool>`: in a debug build an assertion ("A request was
    made to pop a route with a result of type String, but the route
    expected a value of type bool") reaches the zone, and the dialog and
    the saved form stay; "Discard" then closes only the dialog, and Back
    the form. Read: the property form's Edit calls `router.pop()` after
    the write with no `mounted` check, so after "Discard" during the
    write it pops the screen under the form (as Back did before S04-22,
    which closed the form at once). The window is one local write (and
    the validation before it), so a person hardly meets it; a sync or a
    slow phone could widen it. Passing `busy: _saving` (with `setState`)
    and an `onBusy` message, as S04-25 does for the entry form, closes
    all of it (see "S04-25 AC6 and S04-22's forms").
77. **A `discard` that throws isn't covered by observation 70's `try`**
    (trivial, for the developer). In `mayReplaceStack()` the discard
    loop runs after the `try`: if one throws, the error reaches the
    caller (the navigation is dropped), the forms below it are neither
    dropped nor told `kept` (a Back waiting on their question waits until
    the form closes), and the form whose discard ran stays open with
    `_discarding` set and unregistered, so Back, the app bar's or the
    system's, does nothing from then on (QA's "as built" unit and widget
    tests). No discard can throw today: the property form's closes its
    suggesters and the entry form's stores catch their errors (round
    18). Moving the discard loop into the `try`, or clearing
    `_discarding` in a `finally` when the form stays, would close it.
78. **A failed write on the property form, the chore editor and the
    practice editor shows no message** (minor, for the analyst). As
    before S04-22, their Saves don't catch it: the form stays open with
    its values and Back asks (AC7), but the error goes unhandled and the
    user sees nothing happen. S04-34 "Failed writes show a message"
    (`Todo`) doesn't cover them as written: its criteria and files name
    the edit wizard's close, the map's Move, the entry form, the
    boundary, documents, the filter and feature sheets, not these three
    forms. If the owner wants a message on them, add a criterion to
    S04-34 with three texts ("The property couldn't be saved.", "The
    chore couldn't be saved.", "The practice couldn't be saved."),
    catching `Exception`, `ArgumentError` and `StateError` as its notes
    say. Before sync only a broken database reaches these paths.

### Sprint 4 (v0.4.0) status after round 20

- S04-22: **Done**. Observations 76 and 78 are minor; 77 is trivial.
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 21: S04-16

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard f61a0d9` ("Merge S04-16 into
sprint-04"). The developer's commit is `4855ca0`, the second parent of
`f61a0d9`, built on `4290188`. `git diff 4290188 f61a0d9 -- app/lib` is
S04-16's seven files and S04-22's six (round 20); none is in both, and
`git diff 4855ca0 f61a0d9 -- app/lib` adds only S04-22's. QA touched no
file under `app/lib/`. A developer was building S04-25 alongside, in its
own worktree (its test runs shared this machine).

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-16 Properties that aren't on the map | 9 | 9 | 0 | 0 | Done |

### Results of analyze and test (round 21)

Run from `app/` after `git reset --hard f61a0d9`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's new test file, the changed guard list and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place) |
| `flutter test` (UTC) | All tests passed: 7635 passed, 12 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here and the machine was shared with the S04-25 developer's runs, so the run took nine groups, at most two at a time: `accessibility_qa`, `end_to_end_qa`, `forms`, `home`, `import` and `links` (00:05 to 00:14, 9:36; 363 passed); `log` and `plan` (00:15 to 00:28, 13:38; 523 passed, 1 skipped); `test/core/data` (00:20 to 00:30, 10:50; 1326 passed, 1 skipped); `test/features/map`'s first 35 files and `drawing` (00:28 to 00:36, 7:38; 623 passed); `test/core/domain` (00:30 to 00:33, 2:23; 1901 passed); `test/core`'s other folders and its five top-level files (00:36 to 00:43, 6:52; 936 passed, 7 skipped); `test/features/map`'s other 34 files (00:36 to 00:47, 10:53; 783 passed, 1 skipped, QA's new file among them); `properties`, `schedule` and `settings` (00:44 to 00:57, 12:56; 721 passed); `test/drift` and the files directly in `test/` (00:47 to 00:53, 5:27; 459 passed, 2 skipped). About 52 minutes from start to end (about 80 minutes of group time); a first attempt at all of `test/core` in one group was stopped by QA after 15 minutes and isn't counted. The total agrees with round 20's 7580 plus the developer's 32 new tests, the guard's 5 for the new row (one per view) and QA's 18. The 12 skipped are round 18's 12. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed in its group; no flake this time |
| Run alone while writing | QA's new file, 18 passed |

QA added 18 tests in one new file and changed one test support file; all
run and pass. No production code was changed. The new file is formatted
with `dart format`; the two changed rows of the support file were
checked with `dart format --output=none --set-exit-if-changed` (no
change).

- `app/test/features/map/not_on_map_round21_qa_test.dart` (18):
  - the overview's `keepCenterClear` on the real surface (flutter_map),
    offline, at 1.0x, 1.3x and 2.0x on 360 x 640 dp with Roboto (3): the
    status cards end 8 dp above the 48 dp square at the map's center,
    the group of three at the center is clear of them and takes its tap,
    the card stays above the banner, the banner scrolls whole into view,
    "Show" can be reached and opens the sheet, no exception;
  - as built, a placed property at the fit's top left under the card,
    online, at each size (3; observation 79);
  - AC9 (6): the database provider rebuilt (a new database each time, as
    a restore opens the restored file) while the write waits and while
    the read-back waits; two selects of one property waiting, rebuilt,
    then rebuilt again with nothing waiting, then a select on the newest
    selector still waiting for its own read-back; the old database closed
    on the rebuild, as the app's provider closes it, while the write
    waits (the write fails, so select throws and the overview stays on,
    AC9's failed write); rebuilt while the write waits and the write then
    failing; and, as built, the whole scope disposed while the read-back
    waits (observation 80);
  - AC7 at 2.0x (2; observation 81): "Not on the map" and a marker's
    sheet with the 100-character name: the row taller than the list,
    and every line of every text and the button reaching the list's
    viewport by scrolling (its top and its bottom each scrolled to the
    viewport's edge), the title above the list, the other rows too, no
    exception, and "Place on map" still opening its route;
  - "Place on map" from the sheet (3): the sheet stays open under the
    screen and comes back with the same rows after Cancel; a property
    with both an unreadable boundary and an unreadable address point
    ("Shape can't be shown in this version") placed: only `map_point`,
    `updated_at` and `updated_by` change, both unreadable texts stay as
    stored; a property with an unreadable stored point placed: only that
    point (and the stamps) changes;
  - AC2 (1): a deleted property with no point isn't counted or listed,
    and deleting the last ones closes the sheet and removes the card,
    the overview and the current property unchanged.
- `app/test/support/system_bar_surfaces.dart`: the `shows` of the two
  overview sheets' rows now name a row's button inside the sheet
  ("Place on map" in `NotOnMapSheet`, "Open map" in
  `OverviewMarkerSheet`), with a dated note (observation 82).

### What the change did

- `core/app/property_labels.dart`: "Not placed" (`notPlacedLabel`) moved
  here beside the three source texts; `notOnMapReasonLabel(reason)`;
  `unreadableShapeLabel` re-exported from `core/domain/map/geometry.dart`.
- `features/properties/property_texts.dart` lost "Not placed" and still
  re-exports `property_labels.dart`; `map_point_row.dart` reads the
  source texts through `mapPointSourceLabel` (its own switch went).
- New `features/map/not_on_map_sheet.dart`: `NotOnMapCard`,
  `showNotOnMapSheet` and `NotOnMapSheet` (rows from the live
  `overviewDataProvider`; "Place on map" pushes
  `AppRoutes.placeOnMap(id)` and nothing else; closes when empty or when
  the overview ends).
- `features/map/overview_map.dart`: the card first among the status
  cards while `notOnMap` isn't empty, and `keepCenterClear: true`.
- `features/map/overview_sheet.dart`: `OverviewTexts` gains five texts;
  `_PropertyRow`'s name lost `maxLines: 2` and the ellipsis; "Open map"
  is `Semantics(label: 'Open map, <name>', excludeSemantics: true)` over
  the same text; the "close once, after the frame" code moved unchanged
  into the mixin `OverviewSheetClosing`.
- `core/app/current_property.dart`: `endOverview` is a
  `void Function() Function()` called before the write; the provider
  completes a `disposed` completer in `ref.onDispose`, skips the
  read-back if it is already complete, and ends a pending read-back when
  it completes.

### S04-16 Properties that aren't on the map

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (2): the label functions and texts; a source scan that the four texts are declared only in `core/app/property_labels.dart` and their words appear nowhere else in `lib/`, that `map_point_row.dart` reads `notPlacedLabel` and `mapPointSourceLabel(`, that `property_texts.dart` re-exports the file, that both overview sheets import it, and that no file in `features/map/` names `properties/`. `layers_test.dart` passes in the full run. Read: `features/map/` imports only `core/` and itself (no `../home/`, `../properties/` or other feature); `property_texts.dart` imports and re-exports `core/app/property_labels.dart`, which imports only `core/domain/`; `notPlacedLabel` and `unreadableShapeLabel` are declared once (`property_labels.dart`, `geometry.dart`), and the boundary sheet and `map_point_row.dart` read them from there. | PASS |
| 2 | Developer, widget (6): one and two not placed ("1 property isn't on the map", "2 properties aren't on the map", "Show" 48 dp at the top left), the card gone once every property is placed; the texts; offline by no network and by tiles failing at 1.0x and 1.3x on 360 x 640 dp: card above the banner with no overlap, neither under the buttons, the center and the 48 dp square's top corners hit the map, "Show" opens the sheet. QA, widget: the same at 2.0x on the real surface (card 160 dp, banner 392 dp; no overlap, the card first), and a deleted property with no point neither counted nor listed. | PASS |
| 3 | Developer, widget (4): rows in name order with "Not placed" for none stored and for an unreadable boundary, "Shape can't be shown in this version" for an unreadable placed point; each reason equal to Property details' `map-point-value` for two unreadable boundaries, an unreadable address point and none; "Place on map" opens `/properties/<id>/place-on-map` with `lastPropertyId` and the overview flag unchanged; the sheet closes when the overview ends. QA, widget: a boundary and an address point both unreadable read "Shape can't be shown in this version". Read: the row's text is `notOnMapReasonLabel(row.reason)` only, from S04-12's `NotOnMapReason`; nothing else is read from the columns. | PASS |
| 4 | Developer, widget (2): three placements through the real `PlaceOnMapScreen` and "Save", each back on the overview with a marker, the row gone, one camera move equal to `overviewStart`'s fit, the last one closing the sheet and the card, the current property unchanged; Cancel and system Back change no table, row or camera move. QA, widget: while "Place on map" shows, the sheet is still open under it (offstage), and after Cancel it shows the same three rows. Read: the route is on the root navigator and the sheet in the Map tab's, so the sheet's `closeSheet` pops its own route even while the screen is on top. | PASS |
| 5 | Developer, unit and widget (4): the overview's data over unreadable rows rewrites nothing; opening the overview, the card and the sheet (twice) leaves each unreadable row and the whole database byte for byte the same; for each of two unreadable boundaries, "Place on map" and "Save" change only `map_point` and the stamp, the boundary is the same text, and the placement puts it at the saved point, "Placed on the map". QA, widget: a property with both an unreadable boundary and an unreadable address point, placed: both texts stay as stored, only `map_point`, `updated_at` and `updated_by` change; a property with an unreadable stored point, placed: only that point and the stamps change. The developer's reading that `updated_at` and `updated_by` may change with `map_point` is right: `setMapPoint` is the one write path (D5) and stamps every write for sync. | PASS |
| 6 | Developer, widget (1): nothing placed, the one camera move is Texas's fit (`FitToBounds(texasBounds, padding: overviewFitPadding, maxZoom: propertyZoom)`), no marker, "2 properties aren't on the map", both listed. | PASS |
| 7 | Developer, widget (6): both sheets at 1.0x, 1.3x and 2.0x on 360 x 640 dp with Roboto: the 100-character name has no line limit or ellipsis, lays out in more than two lines with every line inside its paragraph, each row's button scrolls fully into view, is 48 dp and takes a hit, no exception, `androidTapTargetGuideline`, and the tap works. QA, widget at 2.0x (observation 81): in "Not on the map" the long row is 816 dp in a 448 dp list (the name 720 dp, 15 lines, 116 dp wide; "Place on map" 196 by 48 dp); in a marker's sheet 832 dp in a 344 dp list (the name 576 dp, about 12 lines, 159 dp wide). Each text's first and last lines and the button each scroll to the list's edge; the title stays above the list; no exception. The three changed QA tests in `overview_map_round19_qa_test.dart` and the changed S04-15 AC4 test pass. | PASS |
| 8 | Developer, widget (2): each row's button node reads "Open map, <name>" / "Place on map, <name>", is a button with a tap action and the only node with that label, still shows the plain text, both sheets pass `labeledTapTargetGuideline`, and the semantics tap does what the button does. QA's changed reading 7 test (expects "Open map, Home Ranch") passes. Read: `Semantics(label:, excludeSemantics: true)` sits inside the button, so the button stays one node and merges the label. | PASS |
| 9 | Developer, unit (5): rebuilt while the write waits (settings provider invalidated), rebuilt while the read-back waits, no rebuild (still waits), a failed write (throws, no read-back, overview on) and the order "ender taken, write, read-back, end". QA's changed observation 64 and 71 tests pass. QA, unit (6, above): the database provider rebuilt with a new database as a restore does, during the write and during the read-back; two waiting selects and two rebuilds; the old database closed during the write (AC9's failed write: throws, overview on); a rebuild then a failed write. Read: `select` takes the ender before the write; the app's ender is `ref.read(mapOverviewProvider.notifier).end`, and `mapOverviewProvider` depends on nothing, so its notifier outlives a rebuild of the selector; Riverpod 3.5's `invalidateSelf` runs `onDispose` at once, so `disposed` is complete by the time the write returns after a rebuild, and `_lastPropertyIdReads` is never called on a disposed `ref`; `stopped` completes a pending wait, and `whenComplete(subscription.close)` on a subscription Riverpod already closed doesn't throw (the tests see no error). The only constructor calls of `CurrentPropertySelector` are the provider's and two tests' (`current_property_selector_test.dart`, `current_property_rebuild_test.dart`); `flutter analyze` finds no other user of the old shape. | PASS |

#### The changed tests

Each has a dated note naming its observation and still checks what it
did, with the new expectation:

- `overview_map_test.dart` (S04-15 AC4): the sources' texts and the full
  name on the row, as before; the line limit check now expects
  `maxLines` null and no ellipsis.
- `overview_map_round19_qa_test.dart`, the three `QA S04-15 AC4
  (observation 73, changed for S04-16 AC7)` tests: the same samples at
  the same sizes, now each expected uncut (`didExceedMaxLines` false).
- The same file, `QA S04-15 (reading 7, observation 74, changed for
  S04-16 AC8)`: the button's label is "Open map, Home Ranch", still a
  button, the row's texts still read before it in order.
- The same file, `QA S04-15 (observation 71, changed for S04-16 AC9)`:
  now ends once the old selector is disposed, with no error, the overview
  off and the chosen id not yet read; reading it later changes nothing;
  a new select works.
- `map_overview_round17_qa_test.dart`, `QA S04-14 AC1 (observation 64,
  changed for S04-16 AC9)`: the overview still on while the write waits
  (added), then completes, the id written and the overview off.
- `current_property_selector_test.dart`, "writes the id first, then ends
  the overview": only the `endOverview` argument's shape; it still checks
  that the overview ends after the id is stored.

None was weakened.

### The overview's `keepCenterClear` (reading 8)

- **Right for what it protects.** With two or more properties at one
  point, or close enough for the zoom 15 cap, the fit centers their
  marker, and with the card plus the banner at 1.3x the status cards
  reached the center (S04-15 AC11's failure). `MapOverlays` limits the
  status cards to the space above a 48 dp square at the center, as for
  the crosshair (D03-140), and they scroll within it. QA's test on the
  real surface: the map is 504 dp tall (56 to 560), the cards stop at
  276, 8 dp above the square's top at 284, at every size; the group's
  label at the center is clear of them and takes its tap.
- **What it hides at large text.** Nothing becomes unreachable, but more
  is a scroll away, with no sign that it scrolls. At 360 x 640 dp the
  cards get 212 dp. The card is 104 dp at 1.0x ("Show" already wraps
  under the text on 360 dp), 106 dp at 1.3x and 160 dp at 2.0x; the
  banner 132, 188 and 392 dp. So offline the banner's end is a scroll
  away at every size, 1.0x included (236 against 212 dp; the handoff
  says the two fit at 1.0x, which holds only on a taller screen), and
  at 2.0x only 52 dp of the banner shows. QA scrolled the banner whole
  into view and back to "Show" at each size, with no overflow.
- **Markers away from the center can be covered** (observation 79). The
  rule clears only the center square. With the fit's 72 dp padding, the
  marker nearest the top left sits under the card: QA's test with
  Dalhart and Amarillo (two Panhandle ranches) and one property not
  placed, online, shows Dalhart's disc inside the card at 1.0x, 1.3x and
  2.0x, so a tap there reaches the card; "Show all properties" fits it
  back under the card. One placed property gets the Texas fit, not the
  center (design 4.5), so the code comment's "a single marker ... sits
  at the map's center" holds for a group, not for a lone property.
- **Consistent with the single map's use?** In kind, yes: the same
  `MapOverlays` rule and numbers. In purpose, it differs: the property
  map clears the center only while a tool's bar shows (the crosshair or
  the point being moved), and the overview always, for a marker the fit
  centers. That is a reasonable reuse; it needs a sentence in
  `MapOverlays`' doc comment, which still describes only the tools.

### "Place on map" from the sheet

- **Only `map_point` changes** (AC5): read and tested as "only
  `map_point` among the property's data, plus `updated_at` and
  `updated_by`". Right: the write is `setMapPoint`, the one write path
  Property details uses (D5), and the stamps are what sync reads.
- **An unreadable boundary is left as stored**: the developer's two
  boundaries and QA's boundary plus address point keep their texts byte
  for byte.
- **The sheet stays open under the form and closes when empty**: QA saw
  it offstage under `PlaceOnMapScreen` and back after Cancel; the
  developer's test closes it after the last placement.
- **Not a guarded form (S04-19)** (observation 83): `PlaceOnMapScreen`
  isn't registered with `FormGuards`, as from Property details and the
  empty map card. Its one input is the camera under the cross, so Back
  drops a pan without asking. QA's view: right as it is (S04-22's scope
  is forms with fields, and the property map's crosshair tools aren't
  guarded either), but D31 says "a form asks before it drops what the
  user changed", so it is for the analyst to confirm.

### Review of the code against CLAUDE.md and the decisions (round 21)

| Rule | Finding |
| --- | --- |
| D10 | `features/map/` imports `core/` and itself only; the texts it needs are in `core/app/property_labels.dart`; `features/properties/` reads them through its re-export. `layers_test.dart` passes. |
| D16, D22 | Nothing is rewritten by looking (AC5); the reasons come from `NotOnMapReason`, which follows `propertyMapPoint`; `propertyMapPoint` and S04-2 AC4 are unchanged. |
| D25, D28 | "Place on map" changes no current property; the selector still writes first and ends the overview explicitly; it stays the one writer of `lastPropertyId` (round 17's scan passes). |
| D21, D29 | The card and the sheet are overlays and a sheet; the scene is unchanged; nothing about the overview is stored. |
| D5 | The placement is Property details' `setMapPoint`. |
| Stored names (D6), O15 | No schema, stored name, key, route, backup or package change. |
| Offline, secrets, packages | Nothing new needs the network; no secret; no package. |
| American spelling (O34) | The diffs and QA's file pass the spelling guards; this report was checked by hand. |
| Dead code | None found. `OverviewSheetClosing` is shared by both sheets; `notPlacedLabel` left `property_texts.dart`. |
| Obvious bugs | None in S04-16's criteria. Observations 79 to 83. |

### S04-43's guard and scan (round 21)

The scan (`system_bar_scan_test.dart`) finds `showNotOnMapSheet`, and the
guard list has its row, '"Not on the map" on the overview (two
properties with no point)', which clears both guard properties' shapes,
enters the overview and taps "Show"; `system_bar_guard_test.dart` opens
it at each of its views and checks its `shows`. The row's `shows` was the sheet's type
only, which also matches the sheet's loading and empty state (a 120 dp
box), against "Build order"'s note from observation 50; S04-15's marker
sheet row had the same. QA changed both to a row's button inside the
sheet (observation 82). The scan, the guard and QA's S04-43 file pass
with them in the full run.

### Defects (round 21)

None.

### Observations (round 21; not defects)

Numbered from 79.

79. **The card can cover a marker the fit puts near the top left**
    (minor, for the analyst; the owner's phone check, S04-15 AC12, can
    confirm). The fit's 72 dp padding doesn't count the status cards. On
    360 x 640 dp the card is 104 dp tall at 1.0x (8 to 112 dp into the
    map, since "Show" wraps under the text on 360 dp), 106 at 1.3x and
    160 at 2.0x, so with any property not placed, the placed property
    nearest the top left has its disc under the card: QA's "as built"
    tests (Dalhart and Amarillo, online) show a tap on Dalhart's disc
    reaching the card at every size, and "Show all properties" fitting
    it there again. The user can pan it out. Offline the banner adds to
    it (it was so with the banner alone in S04-15). Ways out, for
    triage: count the status cards' height in the fit's top padding
    (the camera move would take the overlay's measured height), or make
    the card shorter (on 360 dp "Show" already wraps under "1 property
    isn't on the map" at 1.0x). Two smaller
    notes with it: the code comment in `overview_map.dart` says a single
    marker sits at the center, but one placed property gets the Texas
    fit (design 4.5); only a group is centered. And `MapOverlays`' doc
    comment still says `keepCenterClear` is for a tool's bar.
80. **A select waiting when the whole scope is disposed now throws**
    (trivial, for the developer). Before S04-16 it waited for good; now
    `disposed` completes as the container disposes, and the ender, taken
    before the write, calls `end` on the overview's notifier, disposed
    too, which throws Riverpod's `UnmountedRefException` (QA's "as
    built" test). In the app this happens only as it closes (the router
    catches `Exception`); in tests, a widget test that ends during a
    select's read-back would see it. Calling the ender only while the
    overview's notifier is mounted (`ref.mounted`) or catching the
    unmounted error would close it. Relatedly, the ender taken before
    the write is safe because `mapOverviewProvider` depends on nothing;
    if it ever watches a provider, Riverpod 3 makes a new notifier on
    each rebuild and the old `end` would throw. A comment says so.
81. **At 2.0x a 100-character name's row is taller than the sheet**
    (for Q190; the owner chooses). AC7 holds: the name is whole, every
    line reaches the screen by scrolling, the button can be scrolled to
    and tapped, nothing overflows. Measured on 360 x 640 dp with Roboto:
    "Not on the map": the row 816 dp in a 448 dp list (the name 720 dp,
    15 lines, 116 dp wide beside a 196 dp "Place on map"); a marker's
    sheet: 832 dp in a 344 dp list (the name 576 dp, about 12 lines,
    159 dp wide beside "Open map"). At 1.0x the developer measured 156 dp and at
    1.3x 290 dp. The row is read by scrolling through it, and its button
    sits at the row's middle, so at 2.0x neither the name's start nor the
    button is in view with the other. Putting the button under the texts
    at large sizes (Q190's other way) gives the name the row's width,
    about twice the characters per line.
82. **The guard rows for the two overview sheets named only the sheet's
    type; QA fixed them** (minor, test only). `shows:
    find.byType(NotOnMapSheet)` and `find.byType(OverviewMarkerSheet)`
    also match each sheet's loading and empty state, so a row that
    stopped reaching the full sheet would still pass (observation 50's
    case). Both now find a row's button inside the sheet. Nothing in the
    app was missed: both rows reached the full sheet.
83. **"Place on map" isn't a guarded form** (for the analyst to
    confirm; QA recommends no change). See "Place on map" from the sheet
    above.

### Sprint 4 (v0.4.0) status after round 21

- S04-16: **Done**. Observations 79 and 82 are minor (82 fixed by QA),
  80 trivial, 81 and 83 for the owner and the analyst.
- S04-22: Done (round 20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 22: S04-25

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 583b6e4` ("Merge S04-25 into
sprint-04"). The developer's commit is `cfade1f`, the second parent of
`583b6e4`, built on `5899715`. `git diff 5899715 583b6e4 -- app/lib` is
S04-25's four files and S04-16's seven (round 21); none is in both, and
`git diff cfade1f 583b6e4 -- app/lib` adds only S04-16's.
`entry_form_screen.dart` was read with `git diff -w` (it was re-indented
under the new wrappers). QA touched no file under `app/lib/`. The analyst
was triaging round 21's observations alongside.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-25 The entry form while Save waits | 6 | 6 | 0 | 0 | Done |

### Results of analyze and test (round 22)

Run from `app/` after `git reset --hard 583b6e4`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's new test file and the two docs |
| `flutter analyze` | No issues found! (with QA's file in place) |
| `flutter test` (UTC) | All tests passed: 7659 passed, 12 skipped, 0 failed, with QA's file in place. Background commands stop after 30 minutes here, so the run took seven groups, at most two at a time: `test/core/data` (01:11 to 01:17, 6:10; 1326 passed, 1 skipped); `test/core`'s other folders and its five top-level files (01:11 to 01:17, 6:24; 2839 passed, 7 skipped); `test/features/map`'s first 35 files and `drawing` (01:18 to 01:23, 5:02; 623 passed); `test/features/map`'s other 34 files (01:18 to 01:23, 5:24; 783 passed, 1 skipped); `log` and `plan` (01:23 to 01:33, 9:48; 545 passed, 1 skipped, QA's new file among them); `properties`, `schedule` and `settings` (01:23 to 01:34, 10:38; 721 passed); `accessibility_qa`, `end_to_end_qa`, `forms`, `home`, `import`, `links`, `test/drift` and the files directly in `test/` (01:33 to 01:41, 7:09; 822 passed, 2 skipped). About 30 minutes from start to end (about 51 minutes of group time). The total agrees with round 21's 7635 plus the developer's 12 new tests (10 in `entry_form_save_waits_test.dart`, 2 in `discard_guard_test.dart`) and QA's 12. The 12 skipped are round 18's 12. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed in the `test/core` group; no flake this time |
| Run alone while writing | QA's new file, 12 passed |

QA added 12 widget tests in one new file; all run and pass. No production
code, fixture or existing test was changed. The file is formatted with
`dart format`.

- `app/test/features/log/entry_form_save_waits_round22_qa_test.dart` (12):
  - AC5: a photo held in preparation and the position held; Save reads
    "Saving photos…", then "Finding your position…" once the photo is
    prepared; between the two waits the prepared photo's thumbnail opens
    no viewer, typing into Notes changes nothing and "Add receipt photo"
    opens no sheet; the fix then comes: one entry with the tapped notes,
    the photo and the fix, nothing discarded;
  - AC1: once locked, a hardware keyboard reaches no field (a, Backspace
    and Enter change nothing; twelve Tabs focus none of Amount, Hours
    worked, Cost and Notes; the keyboard has no client);
  - AC1, screen readers: before Save, "Date range" and Notes have a tap
    action; while Save waits, neither has one (nor Notes a set-text
    action), both are still read with their label and value, and Save's
    node reads "Finding your position…" and is disabled;
  - AC1, AC2, AC5 with the camera ("Take photo", held in preparation):
    "Saving photos…" and disabled, typing and "Date range" change
    nothing, Back shows the message with no dialog; the entry holds the
    tapped notes and the camera photo;
  - AC2: Back after the message has gone (4 s) shows it again; a second
    Back while it shows still makes one snack bar; one entry;
  - AC2, AC4 from Home's overdue row (`logPracticeToday`): system back
    shows the message; when the entry is saved the form closes, the
    message is never shown twice, and Home then shows "Entry saved" (the
    message's hiding doesn't hide it);
  - AC6, AC4: with a refused write and the message showing, in the very
    frame Save is enabled again the unchanged form is unregistered; a
    second later "The entry couldn't be saved." shows and the message is
    gone; typing then registers the form again;
  - as built, outside the criteria: "Discard" while a photo is prepared
    (observation 86); a practice chore's reminder pushing `/log/new` over
    the waiting form, unchanged and with notes typed (observation 84,
    two tests); text from the keyboard's connection, and a Home tap,
    arriving after the Save tap but before the next frame (observation
    85, two tests).

### What the change did

- `core/widgets/discard_guard.dart`: `_check` registers while
  `(_changed || widget.busy) && !widget.leaving && !_left`; doc comments.
  `_askToBeReplaced` already answered `busy` (calling `onBusy`, returning
  false) before looking at the inputs, so nothing else changed there.
- `core/app/form_guards.dart`: doc comments only.
- `core/widgets/entry_texts.dart`: `EntryTexts.savingWait`, "Saving… The
  form closes when the entry is saved."
- `features/log/entry_form_screen.dart`: `_locked`, set with `setState`
  in `_validateAndSave` once `validateAndReveal` and `_validate()` pass,
  and cleared with `_saving` in `_save`'s `finally` when the form isn't
  closing; the form's `Column` wrapped in `IgnorePointer(ignoring:
  _locked)` and `ExcludeFocus(excluding: _locked)` inside the
  `SingleChildScrollView`; `onBusy: _savingNotice`, which shows the
  message on the root `ScaffoldMessenger` once while it shows (hiding the
  current snack bar first); `_save`'s `finally` hides the message if it
  still shows.

### S04-25 The entry form while Save waits

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (2): with a photo held (the unplanned form, Notes focused) Save reads "Saving photos…" and is disabled, Notes loses its focus and the keyboard has no client, and typing (Notes, Hours), "Date range", the date field, the Activity and Unit dropdowns, "Location on map", "Add photos", "Attach files" and the receipt's menu change or open nothing; with the position held, "Finding your position…" and disabled, the form scrolls, typing and "Date range" change nothing. QA, widget: the camera path ("Take photo") the same; between the photo wait and the position wait, a prepared photo's thumbnail and "Add receipt photo" do nothing; a hardware keyboard and Tab reach no field; for a screen reader the fields and the switch have no tap or set-text action while still read, and Save's node reads the wait and is disabled. Read: the two wrappers hold the whole `Column`: every field, switch and dropdown, the date fields' `onTap`, "Location on map", the photo section (add and open, so no viewer and no photo removal) and the receipts' buttons and menus; the app bar has one action, Save, disabled while `_saving`. The lock takes effect at the frame after the tap (observation 85). | PASS |
| 2 | Developer, widget (2): the app bar's back and system back each show the message, no dialog, the form stays; a second press makes one snack bar; the save then closes the form once and the message goes. The three changed tests (below) expect it on the edit form, and once for two presses while "Finding your position…". QA, widget: Back after the message has gone shows it again; from Home's overdue row the message goes and "Entry saved" shows after the save; the camera path. | PASS |
| 3 | Developer, widget (1): a Home tap for Creek Place on a changed form waiting for the position: the message, no dialog, the form stays at `/log/new`, `lastPropertyId` unchanged; after the save, Home Ranch's Home with its overdue row and one entry; the reminder tapped again opens Creek Place. The changed round 16 test ("the developer's reading; S04-25 AC3", a photo wait) expects the message. Read: `openNotificationRoute` returns before `closeRootPopups` and `go` when `mayReplaceStack` is false, and the guard answers false, calling `onBusy`, while `busy`. A reminder whose route is pushed (not Home) isn't covered by AC3 and isn't dropped (observation 84). | PASS |
| 4 | Developer, widget (3): a refused write after the wait, with Back pressed during it: "The entry couldn't be saved." within a second and the message gone, Save enabled, the notes kept and typed again, "Date range" toggles, Back asks "Discard changes?"; an unchanged form after a refused write: not registered, Back closes it at once, a Home tap goes on; the saved paths close the form (AC2's and AC6's tests). QA, widget: unregistered and unlocked in the very frame the save fails, then "couldn't be saved" on screen without the message; "Entry saved" on Home after a save with the message shown. Read: the `catch` queues "couldn't be saved" behind the message and the `finally` hides the message, so the queued one shows at once. | PASS |
| 5 | Developer, widget (2): the entry holds the tapped description, notes, activity, no hours, no unit, the single date, the photo and the receipt; and, with the position, the tapped notes, the single date and the fix. QA, widget: a photo prepared during the position wait is saved with the fix and the tapped notes; the camera photo. Read: the typed values are taken by `_validate().values` before the waits, and the photos, receipts, places and activity read after them can't change while locked; photos still being prepared at the tap are part of what was shown (S03-16 AC2). | PASS |
| 6 | Developer, widget (3) and guard (2): the unchanged form not registered at open and registered from the tap; a Home tap for Creek Place shows the message with no dialog and is dropped (Creek Place not current); system back shows it too; the fix comes: one entry with it, the form closes, nothing registered; after a refused write the unchanged form isn't registered, is again while typed into, a Home tap goes on and Back closes it. The guard's sample form: unchanged and registered while Save waits, refused and told, unregistered when saved; after a failed save registered only while changed. The rewritten observation 58 test (below). QA, widget: unregistered in the frame the save fails. Read: `_check` runs in every build of the guard, and the guard is rebuilt by the form's `setState` of `_saving`, so the registration follows `busy` both ways. "From the tap" holds from the next frame (observation 85). | PASS |

#### The changed tests

- `entry_form_discard_round16_qa_test.dart`, `QA S04-19 AC5 (round 16
  observation 58; S04-25 AC6)`: the dated note names observation 58 and
  says what it pinned. It now expects the opposite of the lost save, as
  AC6 says: registered (count 1), the message with no dialog, the form
  stays, Creek Place not shown; after 6 s of frames and a late fix, one
  entry without the fix, the form closed to Home Ranch, `lastPropertyId`
  unchanged, nothing registered. It checks more than before.
- The same file, `QA S04-19 AC5 (the developer's reading; S04-25 AC3)`:
  every earlier expectation kept, plus the message, with a dated note.
- `entry_form_round13b_qa_test.dart`, `QA S03-16 AC2, AC4 (D03-170;
  S04-25 AC2) on the edit form`; `logged_position_round13b_qa_test.dart`,
  `QA S03-19 AC2 with D03-170 (S04-25 AC2)`; and
  `entry_form_photo_fixes_test.dart`, `S03-16 AC2, AC5 (D03-170; S04-25
  AC2)`: each keeps "no dialog", "still open" and its save checks, and
  adds the message, with a dated note. None was weakened.
- The two round 12b tests (`entry_photos_round12b_qa_test.dart`, "QA
  S03-16 AC2, AC5: back while "Saving photos…", then Discard …", and
  `entry_documents_round12b_qa_test.dart`, "QA S03-18 AC8 (D03-170) …")
  don't require silence: each reads whether a dialog showed, answers it
  if so, and checks only that no saved photo or receipt lost its file
  (and no entry after "Discard"). The developer is right; both pass
  unchanged.

#### The wider registration rule

- **Every guarded form.** Only the entry form passes `busy` (QA read the
  five `DiscardGuard(` calls). For it, `busy` is `_saving || _discarding`.
  While Save waits or writes, being registered is what AC6 asks. While
  its "Discard" waits for photos, the form was already registered (it
  had a change) and the guard's own `_discarding` makes
  `_askToBeReplaced` answer true, so a Home tap goes on as before.
- **S04-22's four forms are unaffected.** They pass no `busy`, which
  defaults to false, so the condition is exactly the old `_changed &&
  !leaving && !_left`. Their tests, QA's round 20 file and the guard's
  S04-19 AC4 group pass unchanged in the full run. The map's edit
  registers itself and doesn't use the guard.
- **`busy` from true to false.** The form's `setState` in `_save`'s
  `finally` rebuilds the guard, and `_check` unregisters an unchanged
  form in that build (QA's same-frame test).
- **After a failed save,** registered only while changed (the
  developer's two tests and QA's).
- **Order in the registry.** A form registered at the tap goes last, so
  `mayReplaceStack` asks it first; it refuses and nothing under it is
  asked.

#### The developer's readings

- **AC3's "the chore still shows on Home afterwards"** as "the dropped
  tap changes nothing": agree. Home lists no custom chores (nothing in
  `features/home/` names one); the test checks Home Ranch's overdue
  practice row, the one entry, and that the same reminder then opens
  Creek Place.
- **AC1's "camera photo" tested with a gallery photo**: agree, and QA ran
  the camera path too ("Take photo" through the same scripted intake,
  held): the same lock, label, message and save.
- **The lock starts once the checks pass, not at the tap**: agree. For a
  valid form `validateAndReveal` completes without awaiting anything
  else, so only microtasks run between the tap and `_locked = true`, and
  no platform input is handled in between; a lock from the tap would stop
  S02-7 AC7's focus on the first wrong field. What it doesn't cover is
  the frame between the tap and the rebuild that applies the wrappers
  and the registration (observation 85).
- **A lock, not a disabled look**: a fair reading of "can't be changed";
  whether the fields should also look disabled is the owner's call.
- **"Discard" while photos are prepared** stays silent on Back: not
  AC2's case (Save isn't waiting), and D03-170 still holds (Save is
  refused after "Discard", the files are deleted once, nothing is
  saved). Acceptable for this story; observation 86 has the rest.
- **One message at a time**: confirmed, and shown again after it has
  gone.

### Review of the code against CLAUDE.md and the decisions (round 22)

| Rule | Finding |
| --- | --- |
| D31 | One guard, one comparison; the registration widened only by `busy`, which only the entry form passes. Observation 84 is a D31 gap outside this story's criteria. |
| D03-170 | Back and a Home tap are still refused while Save runs, and Save once "Discard" is chosen; the earlier D03-170 tests pass. |
| D10 | Nothing new crosses features; `layers_test.dart` passes. |
| D6, O15 | No schema, stored name, route, backup or package change. |
| NFR-15 | Nothing new blocks a save; the lock only stops changes after the tap. |
| Texts | One text, in `EntryTexts`; the American spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| Dead code | None found. `_savingMessenger` is kept so that the `finally` can hide the message after the form has gone. |
| Obvious bugs | None in the criteria. Observations 84 to 87. |

### S04-43's guard and scan (round 22)

No sheet, dialog or route was added (the message is a snack bar).
`system_bar_scan_test.dart` passed in the `test/core` group, and
`system_bar_guard_test.dart` and `qa_s04_43_system_bar_test.dart` in the
last group.

### Defects (round 22)

None.

### Observations (round 22; not defects)

Numbered from 84.

84. **A reminder that pushes a route while Save waits isn't dropped, and
    the save then closes the wrong screen** (major, for the analyst; as
    before S04-25, and outside AC3, which names the Home route).
    `openNotificationRoute` asks the guards only for Home routes; a
    practice chore's reminder (`/log/new?…`), the monthly and window
    reminders' Agenda (`/schedule?…`) and a report reminder's
    (`/properties/<id>`) are pushed over the waiting form. When the save
    ends, `_close` calls `router.pop(result)`, which pops the top route.
    QA's "as built" tests: the reminder's new form is closed, and the
    saved form shows again with Save disabled until Back closes it. With
    notes typed in the reminder's form meanwhile, the pop ignores its
    `PopScope`, so that form and its notes go with no question, against
    D31 (both forms were registered). The reminder's push also receives
    the first form's `true`. Ways out, for triage: drop any notification
    tap while a registered form is busy (the guards know), with the same
    message; or have the form close only its own route. The same
    `router.pop()` closes S04-22's four forms, so S04-34 AC10's note
    ("with `busy` passed, no dialog can open during the write, so the
    form is on top") doesn't hold for a pushed reminder either.
85. **The frame between the Save tap and the next build** (trivial, for
    the developer). The lock and the registration take effect when the
    form rebuilds. QA's "as built" tests: text that reaches the focused
    field through the keyboard's connection in that frame is shown but
    not saved (the values were read at the tap); and a Home tap in that
    frame finds the unchanged form unregistered, replaces it, and
    nothing is saved (observation 58's case, within one frame). A person
    can't pull down the shade within a frame; a hardware keyboard could,
    just. If wanted: unfocus and register synchronously in `_save`.
86. **After "Discard" while a photo is prepared, the form waits with no
    sign** (minor, for the analyst). For up to 30 s (S03-15 AC7) the form
    stays open, Back shows nothing, and the fields still take typing,
    which is then dropped (QA's "as built" test; nothing is saved and
    the photo is discarded once). A "Discarding…" state, locked like
    Save's wait, would say what is happening.
87. **Screen readers while Save waits** (for the owner's phone check).
    The fields stay readable but take no action, and Save's node reads
    the wait and is disabled (QA's test). Nothing is announced when the
    wait starts, so a TalkBack user who double-taps a field hears only
    the field. What TalkBack says for Save's changed label and for the
    message's snack bar needs a phone.

### The owner's phone steps (round 22)

None for the criteria (none is `[manual]`). Optional: the developer's
check (a slow fix indoors, a note, Save, tap the note: no keyboard; Back:
the message; the form closes with the note), and the same with TalkBack
on (observation 87).

### Sprint 4 (v0.4.0) status after round 22

- S04-25: **Done**. Observation 84 is major (outside the criteria, for
  the analyst), 86 minor, 85 trivial, 87 for the owner's phone.
- S04-16: Done (round 21). S04-22: Done (round 20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 23: S04-40 and S04-44

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard c287e52` ("Merge S04-40 and S04-44
into sprint-04"). The developer's commit is `cd1f29a`, the second parent
of `c287e52`, built on `593bc7d`. `git diff 593bc7d c287e52 -- app/lib` is
the developer's five files and nothing else, and `git diff cd1f29a c287e52
-- app/lib` is empty (round 22 and the triage of observations 84 to 87
changed no code). QA touched no file under `app/lib/`. A developer was
building S04-18 and S04-33 alongside, in its own worktree.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-40 An owner card keeps a State typed on its own | 7 | 7 | 0 | 0 | Done |
| S04-44 An owner's mailing address can be the property's address | 9 | 9 | 0 | 0 | Done |

### Results of analyze and test (round 23)

Run from `app/` after `git reset --hard c287e52`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place) |
| `flutter test` (UTC) | All tests passed: 7735 passed, 12 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took eight groups, at most two at a time: `test/core/data` (02:08 to 02:14, 5:25; 1334 passed, 1 skipped, QA's new file among them); `test/core`'s other folders and its five top-level files (02:08 to 02:14, 5:32; 2848 passed, 7 skipped); `test/features/map`'s first 35 files and `drawing` (02:14 to 02:21, 7:26; 623 passed); `test/features/map`'s other 34 files (02:14 to 02:22, 8:23; 783 passed, 1 skipped); `log` and `plan` (02:23 to 02:35, 12:20; 545 passed, 1 skipped); `properties`, `schedule` and `settings` (02:23 to 02:36, 13:49; 775 passed, QA's other new file among them); `forms`, `home`, `import`, `links`, `accessibility_qa` and `end_to_end_qa` (02:37 to 02:44, 7:16; 363 passed); `test/drift` and the files directly in `test/` (02:37 to 02:42, 5:16; 464 passed, 2 skipped). About 36 minutes from start to end (about 65 minutes of group time). The total agrees with round 22's 7659, plus the developer's 54 (9 in `owner_address_test.dart`, 13 in `owner_lone_state_test.dart`, 27 in `owner_at_property_test.dart`, and S04-43's new guard row: 4 guard tests and 1 QA test), plus QA's 22. (The handoff's 7701 was counted on `593bc7d`, before round 22's 12.) The 12 skipped are round 18's 12. `tile_store_round5_qa_test.dart`'s "(race, as built)" test passed in the `test/core` group; no flake this time |
| Run alone while writing | QA's two files, 22 passed |

QA added 22 tests in two new files; all run and pass. No production code,
fixture or existing test was changed. Both files are formatted with
`dart format`.

- `app/test/core/data/owner_address_round23_qa_test.dart` (8: 7 unit
  tests and 1 on the owner repository with an in-memory database):
  - S04-40 AC1, AC2: `cleanOwnerAddress` equals `cleanAddress` for nine
    inputs that aren't a lone State of its own (empty, "TX", " tx ", a
    tab, a State with a street, a city or a 9-digit ZIP, an invalid State
    with a street), and differs only for a lone State of its own, which
    the property's rule drops and the owner's keeps ("CO", " ok ", "Nm",
    no-break spaces, "zz", "Tex", " c  o ");
  - reading 2: every invalid lone State the owner's rule keeps ("zz",
    "Tex", " c  o ", "T X", "12", "TXX") fails `stateError` as typed and
    as cleaned, while the Name has no error, so only the State blocks;
  - reading 2, the repository: `OwnerFields` with only mailing State "ZZ"
    has the problem `mailingState`; `setOwners` refuses it with an
    `ArgumentError` naming `mailingState` and writes nothing; with only
    "CO" it stores "CO" and no street, city or ZIP;
  - S04-44 AC4, `sameAddress`: addresses with every part blank (null,
    empty, spaces, a tab, a no-break space) are never the same as each
    other or as a full address; a part blank on one side only differs,
    for each part, each way round, with blank as null, empty or spaces;
    a part blank on both sides however written is the same; a lone State
    on the owner is never the property (the physical address as cleaned
    has none, and a lone State differs from a full address); a tab inside
    the street collapses; as built, "County Rd" against "County Road" and
    "78643-1234" against "786431234" differ (text, not places).
- `app/test/features/properties/owner_at_property_round23_qa_test.dart`
  (14 widget tests, through the whole app with `FakeAddressLookup`):
  - AC2, `held`: the card typed as the physical address, so following
    leaves the card's query as it was; its request held; the box checked;
    the answer released: no list, nothing else asked. Unchecking asks
    nothing for a minute; the card's next edit asks, with no Texas box.
    A control test: unchecked, the same held answer shows its list;
  - AC2: a list showing under the card goes when the box is checked; the
    physical address then edited is followed and only its query is asked
    (with the Texas box); as built, the lookup's notice still shows under
    the checked card (observation 88);
  - AC8: a tapped reminder (Home route, another property) over a form
    whose only change is a checked box asks first; "Keep editing" keeps
    the box checked and the copied address; "Discard" goes on, and the
    owner is unchanged;
  - AC8 with S04-3 AC6: an owner opened checked, unchecked, then a street
    typed in the card; Back and "Discard" within the pause; nothing is
    asked afterwards;
  - reading 4 (as built): on Add property, a street typed, a blank card
    added and checked ("Enter the owner's name" shows), the street
    cleared: the card follows to empty, the Name's error goes, the form
    has no change, Back closes with no dialog, nothing saved;
  - reading 5 (as built): an owner saved as "1234 county road 102",
    "LLANO", "tx" opens checked with the property's text, has no change,
    and Back closes with no dialog, leaving the saved case;
  - AC7: two cards checked (one opened checked); "Move up" keeps both
    checked; the other checked card removed; the physical street edited:
    the remaining card follows, no exception; Save writes the address;
  - AC7 with S04-27 AC1: a checked card's Name cleared shows "Enter the
    owner's name" and Save stays on the form; unchecked, the copied values
    still count; a second checked card named "Jane Doe" again shows the
    repeat error and Save stays; nothing written;
  - AC2 (as built): State "zz" typed in the physical address is copied as
    "ZZ"; both State fields show "Use a 2-letter state code, such as TX"
    on Save, which stays on the form; "tx" typed back fixes both, and Save
    writes the address;
  - AC1 (as built, observation 89, light and dark): the reason under the
    disabled box is drawn in the disabled color (38 % black or white),
    about 2.7:1 (light) and 3.6:1 (dark) against the card;
    `textContrastGuideline` passes because it skips disabled nodes;
  - S04-43 with AC9 and AC1: at 360 x 640 dp, 1.3x text (Roboto), light,
    with 3-button navigation's 48 dp bar: the guard's new row (Jane Doe's
    box checked) and Add property with a new card (the box disabled, the
    hint showing): every control that shows lies above the bar, a tap
    reaches the last one, and the last one is "Add owner".

### What the change did

- `core/domain/property_details_input.dart`: `cleanOwnerAddress` (S04-40)
  and `sameAddress` (S04-44 AC4); `cleanAddress` unchanged but for its
  doc comment.
- `features/properties/owner_cards.dart`: `OwnerDraft.toFields` uses
  `cleanOwnerAddress`; `OwnerDraft.atProperty` (a `ValueNotifier<bool>`),
  `setAtProperty`, `follow`, `OwnerDraft.of(owner, property:)`; the box in
  `inputs()` after the name; `_AtPropertyBox` (a `CheckboxListTile`, the
  box leading, `minTileHeight: 48`, the hint as subtitle while the
  physical address is empty, enabled when checked or not empty); the
  four address fields `readOnly` while checked.
- `features/properties/property_form_screen.dart`: `_physical`, the
  physical address as cleaned, set from its four controllers' listeners;
  `_followPhysical` on each change; the cards open against `_physical`'s
  first value; `_typing` also listens to each card's box.
- `features/properties/address_suggestions.dart`: `AddressSuggester.held`.
- `features/properties/property_texts.dart`: the two texts.

### S04-40 An owner card keeps a State typed on its own

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (4): "CO", "co", " co " and a tab give "CO", also with blank parts; "TX", "tx", " TX ", empty, spaces and null give an empty address; with a street, city or ZIP it equals `cleanAddress`; "zz" gives "ZZ". QA, unit: the two rules compared on 16 inputs, differing only for a lone State of its own. Read: `cleanOwnerAddress` returns `cleanAddress`'s result unless it is empty and `ownerStateIsValue(state)` holds; then the State through `_singleLine` (trimmed, inner spaces collapsed) and upper-cased. | PASS |
| 2 | Developer, unit (1): `cleanAddress(state: 'CO')` and "OK" stay empty. QA, unit: the property's rule drops every lone State QA tried. Read: `cleanAddress`'s body is unchanged (only its comment); the physical address's Save and `_inputs` still call it, and `_physical` uses it. | PASS |
| 3 | Developer, widget (4): Jane Roe with only "CO" saved with mailing State "CO" and no street, city or ZIP; Property details shows "CO" in her row and not "No mailing address"; Edit opens her card with "CO"; " co " saves "CO". QA, repository: `setOwners` stores the lone "CO". | PASS |
| 4 | Developer, widget (8): a named card with the prefilled "TX", "tx", " TX " or an empty State saves no mailing address; the same with no name shows no error and is dropped. | PASS |
| 5 | Developer, widget (2): "Tex" and "ZZ" alone show the State's error, Save stays, nothing stored. QA: every invalid lone State the rule keeps fails `stateError`, and the owner repository refuses "ZZ" alone and writes nothing (reading 2). | PASS |
| 6 | Developer, widget (1): Add property with only State "OK" stores no physical address. QA: `_save` and `_inputs` still clean the physical address with `cleanAddress`. | PASS |
| 7 | Read the three diffs; each keeps its earlier checks, changes only what O39 changes, and has a dated note (2026-12-05) naming O39 and saying what it pinned before. `address_form_fixes_test.dart`: the steps and "Enter the owner's name" checks are unchanged; its last check now expects "CO" and null street, city and ZIP (stronger than the single null before). `address_form_round7_qa_test.dart` (widget): renamed as the criterion asks, the same steps, State "CO" with the other three null. `address_form_round7_qa_test.dart` (domain): `ownerNameError` and both `cleanAddress` checks kept, `cleanOwnerAddress` checked beside them, renamed. All three pass. The other tests the handoff names (round 9b's "only State CO" card removed before Save, `property_form_details_test.dart`'s cards with a street, round 20's blank "OK" card) pass unchanged, and since the full run passes, no other test still pins the old behavior. | PASS |

**The developer's readings (S04-40).**

1. "Trimmed" also collapses inner spaces: agree. It changes nothing that
   can be saved: a State with an inner space fails `stateError` (QA's
   "T X", " c  o ").
2. A kept invalid lone State is blocked by the State's own error and by
   the repository: agree, and both checked (QA's unit and repository
   tests). The repository also skips its checks for an owner whose fields
   equal its stored row (S03-31 AC8), which can't hold an invalid State
   the form wrote.

### S04-44 An owner's mailing address can be the property's address

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (2): the box under Name and above the street, its row at least 48 dp; disabled over the prefilled "TX" alone, with the hint; semantics: the label contains the box's text and the hint, enabled state false, unchecked; a tap changes nothing; enabled by a street, city or ZIP and disabled again when cleared; "tx", "OK" or empty State alone keep it disabled. QA, widget: the disabled box and hint at 1.3x text above the bar. Read: `enabled: checked \|\| !empty`, with `empty` from `_physical` (cleaned), and the hint as the tile's subtitle, which `ListTile` merges into one node with the box. What TalkBack says, and in which order, needs a phone (below). The hint's contrast: observation 89. | PASS |
| 2 | Developer, widget (4): copied as cleaned, read only, following each edit (spaces collapsed, "tx" to "TX", 9-digit ZIP hyphenated, a part cleared); a picked suggestion followed, with only the physical query asked; checking during the card's own pause asks nothing; after an "unavailable" answer, returning to the checked card's fields asks nothing. QA, widget: an answer already on its way when the box is checked is ignored though the card's query is unchanged (with a control test that shows it otherwise); a list showing goes; unchecking asks nothing; an invalid physical State is copied and blocks Save in both places. Read: `held` cancels the pause, clears `_userDue`, bumps the round and hides the list; `userEdited`, `userReturned` and `_askIfDue` return while held; an answer arriving while held is dropped by the round and its `_askIfDue` returns; releasing sets the flag only. `follow` sets the controllers as a pick does (no `userEdited`). | PASS |
| 3 | Developer, widget (1): the owner's saved address equals the property's saved address (a city typed with spaces, so cleaning matters); the property's point is unchanged; Property details shows it. Read (D22): `property_owners` has no point column, the card's suggester has `keepPoints: false`, and the physical address's point is worked out only from `_addressSuggester.picked` and the stored point (`_addressPoint`), which the box doesn't touch. | PASS |
| 4 | Developer, unit (4) and widget (5): the same address with case and spaces opens checked and Save writes the property's text; a different address, a ZIP blank on the owner only, and an empty physical address (with or without the owner's address) open unchecked. QA, unit: all-blank addresses (null, empty, spaces, no-break space) are never the same; a part blank on one side only differs for each part, each way round; a lone State on the owner is never the property; tabs collapse. Read: `sameAddress` keys each part with `_singleLine(part)?.toLowerCase()` and returns false when either key is all null. | PASS |
| 5 | Developer, widget (1): unchecked, the copied values stay, editable, no longer follow (the physical city edited), the card's own edit asks its lookup (no Texas box), and Save writes the edited value. QA, widget: unchecking asks nothing by itself (reading 6). | PASS |
| 6 | Developer, widget (2): the physical address cleared: the card empties, the box stays checked and enabled, Save stores Jane Doe with no mailing address (her name and phone kept); then unchecked, disabled while empty, the card's fields editable. | PASS |
| 7 | Developer, widget (4): Name blank and checked shows "Enter the owner's name" and blocks Save; cleared physical address, the blank card asks nothing and is dropped; "OK" alone is never copied; two cards checked, each saved with the address. QA, widget: a checked card's Name cleared, unchecked, a repeated name; checked cards moved up and removed. | PASS |
| 8 | Developer, widget (4): opened checked and closed unchanged by both backs, no dialog; unchecking a box opened checked is a change though the texts don't change, and checking again is none; checking is a change, unchecking with the copied texts left is still one, the old street typed back is none; "Discard" leaves every table unchanged. QA, widget: a tapped reminder over a form whose only change is the box asks first; "Discard" stops the card's lookups; readings 4 and 5. Read: `inputs()` lists `atProperty.value` after the name; `_typing` merges each card's `atProperty`, and the box's `onChanged` also rebuilds the form. | PASS |
| 9 | Developer, widget (4): at 320 x 640 dp with 2.0x text (Roboto), light and dark, checked and disabled: no exception, the row within the width and at least 48 dp, `androidTapTargetGuideline` and `textContrastGuideline` pass, the form scrolls to "Add owner" with nothing overflowing. S04-43's guard row passes its four views and QA's every-control test (full run). QA, widget: 360 x 640 with 1.3x text and the 48 dp bar, with the box checked and disabled. | PASS |

**The box, as asked.**

- **When it is disabled:** unchecked over a physical address that is empty
  once cleaned (the prefilled "TX" or any State alone included). A checked
  box stays enabled so it can be unchecked.
- **What a screen reader hears:** one node with the label and the hint,
  a checked state and an enabled state (false while disabled), from the
  developer's semantics test. The spoken order and wording need TalkBack.
- **Following as cleaned:** typing (spaces, case of the State, 9-digit
  ZIP) and a picked suggestion, which sets the four controllers, each
  followed through `_physical` (developer's tests). `_physical` notifies
  only when the cleaned value changes, so a trailing space rewrites
  nothing.
- **`held`:** see AC2.
- **No point with the owner:** see AC3.
- **Unchecking keeps the values:** AC5.
- **Clearing the physical address while checked:** AC6; Save stores no
  mailing address, and the Name's error goes for a blank card (reading 3).
- **More than one card checked:** AC7, with moves and removals (QA).
- **The Name check (S04-27 AC1):** AC7.

**The developer's readings (S04-44).**

1. **The hint shows whenever the physical address is empty, including
   under a checked box:** agree; it explains why the address emptied. Its
   contrast is observation 89.
2. **Read only is `readOnly`, not `enabled: false`:** agree; the copied
   text keeps full contrast and the fields' checks still run (QA's "ZZ"
   test shows the State's error on the read-only field). Nothing but the
   checked box shows that the fields can't be typed in (observation 90).
3. **A checked card's Name is checked again on each physical change:**
   agree (developer's and QA's tests).
4. **A checked card over an empty physical address with no name and no
   phone is blank:** agree. Save drops it and the snapshot ignores it, as
   any blank card; nothing Save would keep is lost by closing. On Edit
   property this state needs the physical address emptied, which is a
   change of its own; on Add property it can be reached with no change at
   all, and Back closes with no dialog (QA's test).
5. **A case-only difference opens checked, closes with no dialog, and
   Save rewrites the case:** agree, as the notes say ("a case change at
   most"). Closing leaves the saved case (QA's test). One consequence: any
   Save of that form, for another change, rewrites the owner's row to the
   property's text and stamps it, so a sync would carry it; it changes
   only case and spaces.
6. **Unchecking asks nothing by itself:** agree (QA's test: nothing for a
   minute; the next edit asks).

**"Discard changes?" (S04-22 AC8).** The box is in `inputs()`: checking
then unchecking with the fields as they were is no change (developer's
test); a tapped reminder over a form whose only change is the box asks
first, and "Keep editing" keeps it (QA's test); "Discard" closes every
suggester, held or not, so nothing is asked after it (QA's test, and
`held`'s setter does nothing once closed).

### Review of the code against CLAUDE.md and the decisions (round 23)

| Rule | Finding |
| --- | --- |
| O39 | Only owner cards keep a lone State: `cleanOwnerAddress` is called only by `OwnerDraft.toFields`; the physical address, `ownerCardHasValue` and `ownerNameError` use `cleanAddress`. |
| D22 | No point goes with the owner (no column; `keepPoints: false`); the physical address's point rules are untouched. |
| D31 | The box is one more entry in the card's inputs; blank cards stay out (reading 4). |
| NFR-15 | The box blocks nothing; Save is blocked only by the fields' own checks and the Name (S04-27 AC1). An invalid physical State blocks Save in both places, as a validation should. |
| NFR-5 | The row is at least 48 dp; the guard and QA's 1.3x checks pass. |
| D10 | Nothing new crosses features; `layers_test.dart` passes. |
| D6, O15 | No schema, stored name, route, backup or package change; stored rows aren't rewritten except by a Save (reading 5). |
| Texts | Two texts in `property_texts.dart`, American spelling; the spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; the lookup stays behind `AddressLookup`; no secret; no package. |
| Privacy | Every address in the new tests (the developer's and QA's) is made up: county roads, PO boxes, Elm Street and Main Street in Llano, Kingsland, Austin and Denver, with 555 phone numbers. |
| Dead code | None found. |
| Obvious bugs | None in the criteria. Observations 88 to 91. |

### S04-43's guard and scan (round 23)

The new row "Edit property with an owner card's box checked" opens the
right screen in the right state: Edit property, then a tap on the first
box (Jane Doe's, whose address differs from the ranch's, so the tap
checks it; the guard's world has a physical address, so the box is
enabled). On that screen its `shows` (a `CheckboxListTile` whose value is
true) is only the checked owner box, the form's only `CheckboxListTile`,
so the row fails if the tap doesn't check it. But the handoff's "which
only the full form has" doesn't hold for the app: four other screens
have `CheckboxListTile`s (the plan wizard's property and activities
steps, the map location picker and the address lookup check), and the
activities step shows checked ones for the guard's own plan. A row that
stopped opening the property form and reached one of those would still
pass `shows` (observation 91). The form's last control is still "Add
owner", so the other rows are unchanged. The guard's four views and QA's
every-control test for the row passed in the full run; QA's 1.3x tests
(above) add 360 x 640 with 1.3x text and 3-button navigation, checked and
disabled: every control above the bar, the last one "Add owner", reached
by a tap. `system_bar_scan_test.dart` passed in the `test/core` group (no
sheet, dialog or route was added).

### Defects (round 23)

None.

### Observations (round 23; not defects)

Numbered from 88.

88. **The lookup's notice stays under a checked card** (trivial, for the
    analyst). "With signal, the address you type is sent to Google to
    suggest matches." still shows under an owner card whose box is
    checked, though nothing is typed or sent from it while checked
    (`AddressLookupNotice` reads only `suggester.lookup`, not `held`).
    QA's test pins it as built. If wanted: hide it while held.
89. **The reason under the disabled box is hard to read** (minor, for the
    analyst and the owner). "Type the property's address above first."
    is the tile's subtitle, so `ListTile` draws it in the disabled color
    with the label: about 2.7:1 in the light theme and 3.6:1 in the dark
    against the card, under 4.5:1. WCAG 1.4.3 exempts text of an inactive
    control and `textContrastGuideline` skips it, so AC9 passes, but this
    text is the only thing telling the user what to do. If wanted: draw
    it as a separate line in `onSurfaceVariant` under the disabled tile,
    keeping it in the box's semantics (AC1).
90. **The read-only copied fields look like editable ones** (trivial, for
    the owner's phone check). With the box checked, Street, City, State
    and ZIP keep their look; a tap focuses one with no keyboard. Whether
    that reads as broken, and whether TalkBack says "read only", needs a
    phone (reading 2 chose full contrast on purpose).
91. **The guard row's `shows` isn't unique to the property form**
    (trivial, for the developer). `find.byWidgetPredicate((w) => w is
    CheckboxListTile && w.value == true)` also matches the plan wizard's
    activities step, which shows checked tiles for the guard's plan. It
    does its job for this row today (the route is the property form, and
    the form has no other `CheckboxListTile`), but keying it to the box
    (`w.key == const ValueKey('owner-at-property')`) would make it fail
    for any other screen, as S04-43's `shows` is meant to.

### The owner's phone steps (round 23)

None for the criteria (none is `[manual]`). Worth a look:

1. **TalkBack on the disabled box.** Add property, scroll to Owners,
   "Add owner", then swipe to the box under Name. Expect one stop that
   reads "Mailing address is the property's address", "Type the
   property's address above first.", "not checked", "checkbox" and
   "disabled" (the order may differ); a double tap does nothing.
2. **TalkBack on the checked box.** Type a street above, double-tap the
   box: "checked"; swipe on to Street or PO box: does it say the
   property's street and "read only" (observation 90)?
3. **The hint in daylight** (observation 89), light and dark themes.
4. **Typing in a checked card.** Tap Street or PO box under a checked box:
   no keyboard; long-press still copies the text.

### Sprint 4 (v0.4.0) status after round 23

- S04-40: **Done**. S04-44: **Done** (wording still waits on Q187).
  Observation 89 is minor (for the analyst and the owner), 88 and 91
  trivial, 90 for the owner's phone.
- S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 24: S04-18 and S04-33

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard c688b2b` ("Merge S04-18 and S04-33
into sprint-04"). The developer's commit is `a4524ac`, the second parent
of `c688b2b`, built on `820dfa5`. `git diff d2d4f35 c688b2b -- app/lib` is
byte for byte `git diff 820dfa5 a4524ac -- app/lib` (five files:
`drawing.dart`, `drawing_bar.dart`, `feature_form_screen.dart`,
`map_screen.dart` and the new `property_marker_sheet.dart`); the merge's
first parent brought S04-40, S04-44, QA round 23 and the owner's O43 to
O50, none of which touches those files. QA touched no file under
`app/lib/`. The architect was working in `docs/design/` alongside; no
developer was running.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-18 The property marker's sheet on its own map (optional) | 3 | 3 | 0 | 0 | Done |
| S04-33 Editing a shape: checks when a drag ends, the form's Size and "Discard?" | 5 | 4 | 0 | 1 (AC5 Needs device) | Done |

One defect was found outside both stories' criteria: D04-13 (minor), the
one the developer suspected, in S03-12's acreage offer after a boundary's
edit is saved. It doesn't hold either story back (below).

### Results of analyze and test (round 24)

Run from `app/` after `git reset --hard c688b2b`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files and the two docs |
| `flutter analyze` | No issues found! (before and with QA's files in place) |
| `flutter test` (UTC) | All tests passed: 7815 passed, 13 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took seven groups, at most two at a time: `test/core/data` and `test/drift` (4:36; 1394 passed, 1 skipped); `test/core`'s other folders and its five top-level files (4:16; 2861 passed, 7 skipped, QA's unit file among them); `test/features/map`'s first 38 files (5:42; 636 passed); its other 37 files, QA's two widget files among them (6:17; 832 passed, 2 skipped); `log` and `plan` (7:15; 545 passed, 1 skipped); `properties`, `schedule` and `settings` (8:23; 775 passed); `forms`, `home`, `import`, `links`, the two files directly in `test/features` and the 16 files directly in `test/` (5:23; 772 passed, 2 skipped). From about 03:05 to 03:29 UTC, about 24 minutes on the clock (41:52 of group time). The total agrees with round 23's 7735, plus the developer's 45 (12 in `property_marker_sheet_test.dart`, 7 in `shape_edit_checks_test.dart`, 22 in `shape_edit_discard_test.dart`, 4 in `feature_form_size_test.dart`), plus S04-43's new guard row (4 guard tests and 1 QA test), plus QA's 30 that run. (The handoff's 7,709 was counted on `820dfa5`, before round 23's 22 and S04-40's and S04-44's tests.) The 13 skipped are round 18's 12 and QA's D04-13 test. The expanded reporter didn't print `tile_store_round5_qa_test.dart`'s lines in the `test/core` group, which passed as a whole; run alone with a JSON reporter afterwards, its 12 tests passed, "(race, as built)" among them. No flake |
| Run alone while writing | QA's three files: 13, 6, and 11 passed with 1 skipped. The D04-13 test, unskipped once, fails on "Creek Place's total acres is 100. The boundary measures 396.4 acres." |

QA added 31 tests in three new files (30 run, 1 skipped for D04-13). No
production code, fixture or existing test was changed. The three files
are formatted with `dart format`.

- `app/test/features/map/property_marker_sheet_round24_qa_test.dart` (13
  widget tests; S04-18):
  - AC1, live: an address's point placed while the sheet is open reads
    "Placed on the map" at once; a readable boundary saved while it is
    open takes the marker's place and the sheet closes, with no
    exception and nothing opened; another property becoming current
    (S04-5) closes it and opens nothing;
  - AC1, "Place on map": with two properties stored, it opens
    `PlaceOnMapScreen` for the sheet's property, at
    `AppRoutes.placeOnMap(id)`;
  - AC1, a 100-character name (the most a name may have) at 320 x 568 dp
    and 2.0x text: shown in full (no `maxLines`, no `overflow`), no
    overflow, and "Place on map" reached and tapped;
  - AC1, light and dark: the button is 48 dp tall, and
    `androidTapTargetGuideline` and `textContrastGuideline` pass over the
    sheet;
  - while "Point at my location" waits, the marker opens its sheet and
    the fix that comes then opens no form (S04-30 AC1); while "Go to my
    location" waits, the marker opens its sheet and the fix that comes
    then moves the camera and draws the dot behind it (as built,
    observation 93);
  - the real surface (flutter_map): a tap on the marker opens the sheet
    once the map has waited for a second tap; while drawing, a tap on
    the marker adds a point (Undo enabled) and opens no sheet, and once
    drawing is discarded a tap opens it again; a long-press on the marker
    opens the new point form, not the sheet (S04-4 AC4);
  - the overview tests' discriminator: the property map passes
    `onLongPress` with no tool and while drawing (when `onPropertyTap` is
    null).
- `app/test/core/domain/map/shape_edit_round24_qa_test.dart` (6 unit
  tests; S04-33 AC1):
  - a stored area of 2,001 points keeps "A shape can have up to 2,000
    points. This one has 2,001." and no acreage while a handle is held,
    once it is let go and after Undo; Save refuses it. One of exactly
    2,000 points is measured while edited, and Save takes it;
  - a thin triangle squeezed to about 0.8 square meters while its handle
    is held shows "<0.1 acres" though Save's check says "in a line"; once
    let go, the message and no acreage (as built, observation 92); Save
    pressed while the handle is still held refuses it;
  - Sprint 3's observation 211 (a handle dropped on its neighbor): while
    held, the bar says the edges cross; once let go, the full check drops
    the repeated point as Save does, so the bar measures and Save stores
    one point fewer. The bar and Save now agree;
  - 3,000 random moves of held handles over 60 star-shaped areas (seeded):
    whenever the bar measures while a handle is held, Save's check finds
    nothing or only "in a line" (a crossing is never measured); after
    each drag is let go, the bar measures exactly when Save would take
    the shape.
- `app/test/features/map/shape_edit_round24_qa_test.dart` (12 widget
  tests, 1 skipped; S04-33):
  - AC1 on the map: the squeezed triangle shows "<0.1 acres" while held,
    then "in a line" and "Can't be measured" when let go (observation
    92); a stored boundary of 2,001 points keeps the point limit's
    message and "Can't be measured" while a handle moves and once let go,
    and Save writes nothing;
  - AC3: the dialog also shows "What you changed here won't be saved."
    (as built, observation 94); a drag that ends where it began is no
    change, so Cancel ends the edit without asking; Cancel, Back on the
    dialog, Cancel again asks again with the moves kept, and "Discard"
    then puts the shape back;
  - AC4 with observation 77: the edit asked first, then a form under it
    whose `discard` throws: the edit has already ended with its shape back
    and nothing written, it has left the registry, and the error reaches
    the caller (as built; S04-35 AC13 isn't built yet). A form registered
    after the edit (asked and discarded first) whose `discard` throws: the
    edit is never discarded, keeps its moves and stays registered, and
    Cancel still asks;
  - while Save writes (a feature's write held): the edit isn't
    registered, Cancel doesn't ask and ends the edit, and the write lands;
    a Home reminder goes on at once with no question, Creek Place's Home
    shows, and the write lands (as built, S04-47's note);
  - D04-13 (as built, 2 tests): a Home reminder for Creek Place, or Creek
    Place becoming current by S04-5's route, while Hilltop Ranch's
    boundary write is held: when it lands, "Use the boundary's acreage?"
    says "Creek Place's total acres is 100. The boundary measures 396.4
    acres.", and "Use 396.4" writes it to Creek Place. The failing test
    for the expected behavior (nothing offered to Creek Place, its total
    acres unchanged) is skipped with the ID; it fails when unskipped
    (checked once).

### What the change did

- `core/domain/map/drawing.dart`: `ShapeEdit` keeps an area's last full
  check (`_checked`), set when the edit begins, by `dragEnded()` and by a
  refused Save, and kept in Undo's steps. `drag` checks only the moved
  vertex's two edges and otherwise shows `_checked`; `dragEnded()` runs
  `validateArea` for an area and returns a line as it is. `acres` is
  null whenever `error` shows.
- `features/map/map_screen.dart`: `_onVertexDragEnd` calls `dragEnded()`
  once per held drag. `_cancelEdit` asks "Discard changes to this shape?"
  through `askDiscardChanges(title:)` while the shape is changed and Save
  isn't writing, sharing one question (`_askingShape`) among Cancel, Back
  and the registry. Each build registers the state with
  `formGuardsProvider` while changed (`ask`, `discard`, no `kept`), and
  `dispose` unregisters it. `onPropertyTap: idle ? _openPropertySheet :
  null`, passed through `_MapBody`; `_openPropertySheet` pushes
  `AppRoutes.placeOnMap(id)` after the sheet closes with "Place on map",
  if the same property is still current.
- `features/map/property_marker_sheet.dart` (new): the sheet, in the Map
  tab's navigator, reading `mapPropertyPointProvider` live and closing
  through `OverviewSheetClosing.closeSheet` when the marker is gone.
- `features/map/feature_form_screen.dart`: `shapeSizeLabel`,
  `shapeSizeLabelProvider` (the seam) and the form's `_size` cache, worked
  out again only for a different shape (`identical` or a deep `==`).
- `features/map/drawing/drawing_bar.dart`: `DrawingTexts.discardShapeTitle`.

### S04-18 The property marker's sheet on its own map

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (6, fake surface): a placed point (the name, "Placed on the map", "Place on map"); an address's point ("From the address (approximate)"); "Place on map" closes the sheet and opens `PlaceOnMapScreen`, whose Back returns to the map; closing the sheet opens nothing; a rename shows and `clearMapPoint` closes it; a long-press at the marker's point opens the new point form there with `onPropertyTap` passed. QA, widget: the source changing live, a boundary closing the sheet, another property closing it, the route of the sheet's property with two stored, a 100-character name at 320 dp and 2.0x text, the guidelines in light and dark, and, on the real surface, a tap on the marker opening the sheet and a long-press opening the new point form. Read: `showModalBottomSheet` uses the nearest navigator, the Map tab's, so S04-5's `popUntil` closes it (QA's test); the sheet pops `true` only from "Place on map", and the map pushes the route after the pop, only while `mounted` and the same property is current. | PASS |
| 2 | Developer, widget (4, fake surface): drawing (`onPropertyTap` null, `tapProperty` refused, a tap at the marker adds a point, the callback back once drawing ends), a shape edit, "Move", the crosshair. QA, widget: on the real surface, a tap on the marker while drawing adds a point and opens no sheet; after Cancel and "Discard" a tap opens it. Read: `idle` is `!_toolRunning && moving == null && !_placingAtCenter`, the boundary's test; without `onPropertyTap` the real surface wraps the marker in `IgnorePointer` and `_onMapTap` reports the tap as a map tap; `_openPropertySheet` also returns while `_formOpen`. | PASS |
| 3 | Developer, widget (2, real surface): with no tool, the node labeled "Property location, Home Ranch" has exactly that label, is a button with a tap action, isn't the credit's node, and its semantic tap opens the sheet; while drawing, the label is read with the credit and isn't a button. Read: S04-13's `_propertyMarker` gives the unlabeled marker `Semantics(button: true, label:, onTap:)` inside a `MetaData` only when `onPropertyTap` is passed, else `IgnorePointer`. What TalkBack says on a phone is an optional check (below). | PASS |

**The points asked about (S04-18).**

- **No taps while a tool runs, and the long-press:** AC2 and AC1 above.
  The long-press is untouched (`onLongPress: _onLongPress` is always
  passed) and reaches the map on the fake and the real surface.
- **"Go to my location" waiting:** the marker takes taps then, as a
  feature point (`onFeatureTap` is null only while a tool runs) and the
  boundary's outline (`idle`) do; AC2 lists only the tools. QA agrees
  this is right: the sheet selects and saves nothing (D29), and the
  request goes on. The handoff's "a fix that comes while the sheet is up
  is dropped, as S04-30 AC1 has it" holds for "Point at my location"
  (QA's test) but not for "Go to my location", which S04-30 doesn't
  cover: its fix moves the camera and draws the dot behind the sheet
  (QA's test). Harmless; observation 93 corrects the reading.
- **The screen reader:** AC3 above, on the real surface.
- **Live, and closing when the marker goes:** a rename and a cleared point
  (developer), an address's point placed, a boundary saved and another
  property made current (QA). While loading (`value == null` without an
  error) the sheet shows a 120 dp box; on an error it closes.
- **"Place on map" opens the right route:** QA's test checks
  `PlaceOnMapScreen.propertyId` and the location with two properties.
- **The two overview tests the developer changed:** they still tell the
  two maps apart. `_MapBody` requires `onLongPress`, and the property map
  always passes it (QA's test, with no tool and while drawing);
  `OverviewMap` never does (S04-14's checks in `overview_map_test.dart`
  and `map_overview_test.dart` that the overview's `onLongPress` is
  null). The first test's old filter (`onPropertyTap != null`) would now
  also pick the property map built before the overview, whose scene has
  markers, so its `.first` check had to change; the second's old filter
  (`onPropertyTap == null`) would now match nothing and pass whatever was
  built, as the handoff says. With `onLongPress` both select what they
  did before. No other surface is built in those tests.

**The developer's readings (S04-18).**

1. "Place on map" read as its visible text: agree. The sheet is about one
   property, named in its title; S04-16 AC8's ", Bar B" tells rows of
   several properties apart.
2. The marker isn't drawn selected while its sheet is open: agree; the
   property map has one marker.
3. AC2's tools only: agree, with observation 93.

### S04-33 Editing a shape: checks when a drag ends, the form's Size and "Discard?"

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (7): round 12a's notched plot (a crossing stays while and after another handle moves; fixing it clears it at the drag's end; a crossing at the moved edges comes and goes while held; a stored crossing area; Undo; a line; 400 random drags with `acres` null exactly when Save refuses). Developer, widget (2): the same on the map; a drag end with no drag changes nothing. QA, unit (6) and widget (2): the point limit at 2,001 and 2,000 points, and a stored 2,001-point boundary on the map; the squeezed shape (observation 92); a handle dropped on its neighbor; 3,000 held moves where a measured shape is never one Save refuses for anything but "in a line". Read: `_onVertexDragEnd` runs `dragEnded()` only when `_handleHeld` was set, and the real surface reports a pointer cancel as an end too (`_DraggableTarget._onCancel`), so every held drag ends with one full check. The developer's "drag end with no drag" test can't tell the `held` check apart (without a held handle, what shows is already a full check's answer, so a second one changes nothing); the check only saves the time. | PASS |
| 2 | Developer, widget (4): through `shapeSizeLabelProvider`, an area's form works out its size once while Name and Notes are typed letter by letter and a type is chosen (a `setState`); a line's once; a point's never; `shapeSizeLabel`'s answers. Read: nothing else in the form's build runs a shape check (`_inputs` has no shape; `_validateAndSave` only writes `toGeoJson`); the cache compares `identical` first, then `Geometry`'s deep `==` (linear, no check). | PASS |
| 3 | Developer, widget (11): Cancel and Back alike, with no move and with moves put back, end without asking; changed, the dialog with "Keep editing" (both moves kept and undoable) and "Discard" (shape back, nothing written); Back or a tap outside the dialog keeps editing; Save never asks; a line edit asks. QA, widget: a drag that ends where it began is no change; Cancel, Back on the dialog, Cancel again, then "Discard"; the dialog's sentence (observation 94). Read: `changed` compares the points with `original.allPoints`. | PASS |
| 4 | Developer, widget (8): the registration follows the change, Undo and the end; a Home reminder asks first, "Keep editing" keeps the edit, the Map tab, the property and the row; "Discard" goes Home with B current and the shape unsaved; unchanged, it goes on at once; a reminder during Cancel's question shares it, for both answers; a lower form that throws (observation 70) or answers "Keep editing" leaves the edit with its moves. QA, widget: a lower or upper form whose `discard` throws (observation 77), below. | PASS |
| 5 | `[manual, Needs device]`. The developer's phone steps (handoff) are checked below and added to the phone steps. No device here. | Needs device |

**The points asked about (S04-33).**

- **Only the two edges while held; one full check when let go, only after
  a held handle:** AC1 above.
- **A crossing keeps its message and "Can't be measured" until fixed:**
  the developer's unit and map tests and QA's random test; Undo restores
  the check's answer with the points.
- **The bar never shows an acreage Save would refuse:** once a handle is
  let go, never (the developer's 400 and QA's 600 drags), including the
  point limit: a stored area of more than 2,000 points keeps the message
  through its drags (QA, unit and map), where before a drag cleared it.
  While a handle is held, one gap remains: a shape squeezed under 1
  square meter (about 0.0002 acres) shows "<0.1 acres" until let go
  (observation 92). QA reads AC1 as allowing it: its first sentence keeps
  the held check "as today" (the two edges), the value shown is the
  shape's real size, Save can't be tapped while the only finger holds a
  handle, and a Save tapped with a second finger runs the full check and
  refuses it (QA's test). A crossing is never measured while held (QA's
  random test). So AC1 passes; observation 92 is for the analyst if the
  owner wants even that gap closed.
- **"Size" once per shape; Name runs no check:** AC2 above.
- **"Changed" and moves put back:** AC3 above.
- **One dialog for Cancel, Back and a reminder; "Discard" and "Keep
  editing":** AC3 and AC4 above.
- **The registry without `kept`:** safe. `mayReplaceStack()` calls `kept`
  only to release a Back waiting on a shared question; the edit's Back
  (`_cancelEdit`) has already acted on its own answer, and nothing else
  waits. With a changed form under the edit: its "Keep editing" leaves
  the edit with its moves (developer), and its question throwing does too
  (developer, observation 70). A `discard` that throws (observation 77,
  S04-35 AC13 not built): the edit is asked and discarded first, so it
  has already ended, its shape back and nothing written, when a lower
  form's `discard` throws and the navigation is dropped (QA's test); the
  user chose "Discard" for it, so nothing they kept is lost. A form
  above the edit whose `discard` throws leaves the edit undiscarded,
  registered, with its moves (QA's test). When S04-35 AC13 is built, the
  edit isn't a form left open after its `discard`, so "usable again"
  asks nothing of it (observation 95).
- **The dialog's sentence:** "What you changed here won't be saved."
  shows because the edit uses `askDiscardChanges`; the texts table lists
  only the title and the buttons for S04-33, and "Discard this drawing?"
  has no sentence (observation 94). The sentence is true and the same as
  the forms', so QA doesn't count it a defect.
- **While Save writes:** the edit isn't registered and Cancel doesn't ask
  (QA's tests), which agrees with S04-47's note (a map edit isn't `busy`,
  and the moves are being saved, not dropped). A Home reminder then goes
  on at once and the write lands. That window is where D04-13 shows.
- **The suspected bug:** confirmed (D04-13).
- **AC5:** the phone steps are below.

**The changed existing tests.** Each has a dated note (2026-12-05) and
still checks what it did, except what AC1 and AC3 change on purpose:

- `drawing_test.dart` (S03-11 AC6, "Save runs the full S03-6 AC4…"): the
  error after the drag is now the crossing (was null); Save still
  refuses, and the refused edit's error is still checked.
- `draw_shapes_test.dart`: "Cancel puts the shape back" and "system back
  while editing does what Cancel does" answer "Discard" and still check
  the shape back, the handles and sketch gone and the row unchanged; the
  Save test expects the message and "Can't be measured" after the drag,
  then still checks that Save stays and writes nothing.
- `boundary_test.dart`: "Cancel" answers "Discard", and the boundary is
  still checked back as stored.
- `draw_shapes_round12a_qa_test.dart`: QA's observation 213 test pinned
  the old gap (the message gone, a net acreage shown); renamed, it now
  pins the fix observation 213 asked for (the message and "Can't be
  measured" after another point moves). Save writing nothing and Undo
  twice putting the shape back are unchanged. QA agrees with the rename.
- `shown_accuracy_round8_qa_test.dart`: the scan's entry for the form
  moves from `_FeatureFormState.build` to `shapeSizeLabel`, which still
  passes only a line's `lengthMeters` to `lengthLabel`.
- `overview_map_test.dart`: above, under S04-18.

**The developer's readings (S04-33).**

1. "Once" per drag end after a held handle: agree. The squeezed shape
   while held is observation 92.
2. The full check is Save's, point limit included: agree (QA's tests).
   No owner question is needed: Save already refused a later version's
   area of more than 2,000 points, and now the bar says so before Save.
3. While Save writes, no question: agree, with D04-13 found in that
   window.
4. The shared question with "Keep editing" from a form under it: agree;
   the same outcome as `DiscardGuard`'s Back after D04-12.
5. "Once per shape" by `==`: agree. The edit form shows no Size.

### S04-43's guard and scan (round 24)

The new row "The property marker's sheet on its own map (S04-18)" opens
the right surface: a placed point, no boundary, the Map tab, then a tap on
the marker. Its `shows` is a `FilledButton` with "Place on map" inside
`PropertyMarkerSheet`, which only the full sheet has (its loading and
closing states are a bare 120 dp box); scoped to the sheet, it can't be
met by the empty card's or S04-16's "Place on map". The shape's dialog is
`askDiscardChanges`, already on the dialog list; the edit adds no
`showDialog` call. The guard's views for the row, QA's every-control test
and `system_bar_scan_test.dart` passed in the full run.

### Defects (round 24)

#### D04-13 The boundary's acreage is offered to the property that became current while the boundary's write was in flight

- **Story:** S03-12 AC3 and AC6 (the offer after "Edit shape" on the
  boundary is saved), found while verifying S04-33. Not in S04-18's or
  S04-33's criteria, and not caused by them: `_saveEdit` read
  `widget.property.id` after its write before this change too.
- **Severity:** minor. The window is one local write (milliseconds on a
  phone), and the dialog names the wrong property ("Creek Place's total
  acres is 100…"), so a user would have to accept an offer about a
  property they didn't edit. But "Use" writes another property's total
  acres.
- **Steps (failing test):** `QA S04-33 D04-13: when another property
  became current during the boundary's write, nothing is offered to it,
  and its total acres stay as they were`
  (`app/test/features/map/shape_edit_round24_qa_test.dart`, skipped with
  the ID). Hilltop Ranch (264.3 total acres) and Creek Place (100);
  "Edit shape" on Hilltop's boundary, a point moved (396.4 acres), Save
  with the write held; a Home reminder for Creek Place (or Creek Place
  made current by S04-5's route); the write lands.
- **Expected:** Hilltop's boundary is saved; nothing is offered to Creek
  Place (or the offer names Hilltop Ranch and writes to it), and Creek
  Place's total acres stay 100.
- **Actual:** "Use the boundary's acreage?" with "Creek Place's total acres
  is 100. The boundary measures 396.4 acres."; "Use 396.4" sets Creek
  Place's total acres to 396.4 (the two "(as built)" tests).
- **Where:** `_PropertyMapState._saveEdit` calls `_offerBoundaryAcres`,
  which reads `widget.property.id`. After another property becomes
  current, `didUpdateWidget` ends the edit but the same state lives on,
  so the write's continuation offers to the new property. Keeping the
  property's id from before the write, and offering only while it is
  still current, would do. When fixed, unskip the test and delete the
  two "(as built)" tests.

### Observations (round 24; not defects)

Numbered from 92.

92. **A shape squeezed under a square meter is measured while its handle
    is held** (S04-33 AC1; low, for the analyst and the owner). While a
    handle is held only its two edges are checked, so a shape pulled to
    "in a line" (under 1 square meter, but more than 1 cm off the line)
    shows "<0.1 acres" until the handle is let go; then the full check
    says "in a line" and "Can't be measured". Save can't be tapped while
    the only finger holds a handle, and a second finger's Save refuses
    it. QA's tests pin it. If the owner wants the bar never to measure
    such a shape even then: the ring's own area under 1 square meter
    could count as "Can't be measured" while held (a linear check, unlike
    the full one).
93. **"Go to my location"'s fix isn't dropped under the marker's sheet**
    (S04-18; trivial, a reading). The handoff says a fix that comes while
    the sheet is up is dropped, as S04-30 AC1 has it. That holds for
    "Point at my location", "Add my position" and "Use my location", the
    three S04-30 covers; "Go to my location" moves the camera and draws
    the dot behind any sheet (the feature and boundary sheets alike).
    Nothing opens or is saved, and the user sees the result when the
    sheet closes. QA's test pins it. No change suggested.
94. **The shape's dialog has a sentence the texts table doesn't list**
    (S04-33 AC3; trivial, for the analyst). "Discard changes to this
    shape?" shows "What you changed here won't be saved." under it,
    because it is `askDiscardChanges`; the table lists only the title and
    the buttons for S04-33, and Sprint 3's "Discard this drawing?" has no
    sentence. Either add the sentence to the table's S04-33 row or drop
    it from the dialog; QA's test pins it as built.
95. **S04-35 AC13 and the shape edit** (trivial, for the analyst). When
    AC13 makes a throwing `discard` leave "each form still open …
    usable again", the shape edit is the one guard whose `discard`
    closes it: once discarded it has ended, its shape back. That fits the
    user's "Discard", but AC13's wording could say so, and QA's `QA S04-33
    AC4 (as built): the edit asked first, then a form under it whose
    discard throws…` test (which expects no `kept` call on the lower form
    today) changes with AC13.

### The owner's phone steps (round 24)

S04-33 AC5 (`[manual, Needs device]`, QA's device checklist item 65,
observation 217), from the developer's handoff; QA checked them against
the code:

1. On a release or profile build, open the Map tab on a property and draw
   an area with the Points tool, tapping as many points as is practical.
   Record the number of points. (Only a shape just drawn opens the form
   with "Size"; the edit form has none, and no tool or seed draws 2,000
   points into a new area. With AC2's cache the check runs once, when the
   form opens, so a smaller count still shows whether typing lags.)
2. Tap Finish. In the form, type a 20-letter name quickly, then delete
   it, then type in Notes.
3. Expect no lag between key presses and the letters showing. Record any
   felt lag, the phone and the point count.
4. Optional, for AC1: with the seeded 2,000-point boundary (S03-8 AC16),
   "Edit shape", drag a handle and let go. Record whether letting go
   stalls (the full check runs once then, about 32 ms on the host).

Optional, S04-18 AC3: with TalkBack on, open a property's map whose
marker shows (no boundary). Swipe to the marker: expect "Property
location, Home Ranch" and "button", read on its own and not with the
map's credit; a double tap opens the sheet, and the next swipes read the
name, "Placed on the map" (or "From the address (approximate)") and
"Place on map". Then start drawing a line: the marker is read with the
credit, as in v0.3.1, and a double tap on it does nothing.

### Review of the code against CLAUDE.md and the decisions (round 24)

| Rule | Finding |
| --- | --- |
| D21 | The sheet and the edit use no map-package type; `property_marker_sheet.dart` imports `material_ui`, Riverpod, `core/` and `features/map` files only. The marker's button is S04-13's, inside `core/map/surface/`. |
| D29 | A tap on the marker opens a sheet and changes nothing; only "Place on map" leaves, for its route. |
| D31 | The edit's "changed" is one comparison, its points against those when it began; it registers with the same registry and asks with the same dialog function; nothing is kept as a draft. |
| NFR-15 | The dialog only asks; Save never asks and is never blocked by it. AC1's messages are Save's existing validations. |
| NFR-5 | "Place on map" is 48 dp tall; the tap target and contrast guidelines pass over the sheet, light and dark. |
| D10 | Nothing crosses features (`layers_test.dart` passes). |
| D6, O15 | No schema, stored name, route, backup or package change. |
| Texts | One new text (`discardShapeTitle`), as the table has it; American spelling; the spelling guards pass. Observation 94. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| Privacy | The new tests' properties are made up (Home Ranch, Hilltop Ranch, Creek Place, Rocking R). |
| Dead code | None found. |
| Obvious bugs | D04-13 (outside the criteria). |

### Sprint 4 (v0.4.0) status after round 24

- S04-18: **Done**. S04-33: **Done** (AC5 Needs device: the owner's phone
  steps above). D04-13 (minor) is outside both, in S03-12's offer; it
  goes to the analyst for a fix story. Observation 92 is low (for the
  analyst and the owner), 93 to 95 trivial.
- S04-40, S04-44: Done (round 23). S04-25: Done (round 22). S04-16: Done
  (round 21). S04-22: Done (round 20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 25: S04-34 and D04-13

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard ef48c8a` ("Merge S04-34 into
sprint-04"). The developer's commit is `aaa0598`, the second parent of
`ef48c8a`, built on `51f6613`. `git diff c119e4c ef48c8a -- app/lib` is
byte for byte `git diff 51f6613 aaa0598 -- app/lib` (19 files); the
merge's first parent brought only documents since `51f6613` (QA round
24's merge base, the owner's O43 to O52, the architect's revised county
design and the new stories S04-45, S04-48 and S04-49), nothing under
`app/`. QA touched no file under `app/lib/`. A developer was building
S04-46 and S04-17 in its own worktree on the same machine meanwhile.

| Story | Criteria | PASS | FAIL | Pending | Status |
| --- | --- | --- | --- | --- | --- |
| S04-34 Failed writes show a message | 10 | 10 | 0 | 0 | Done |

D04-13 (round 24) is retested and **fixed**. One new defect was found
outside S04-34's criteria: D04-14 (minor), a sibling of D04-13 in
`_openBoundary` ("Edit shape" from the boundary's sheet), not caused by
S04-34. It doesn't hold the story back (below). Observations 96 to 103.

### Results of analyze and test (round 25)

Run from `app/` after `git reset --hard ef48c8a`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files and the two docs |
| `flutter analyze` | No issues found! (with QA's files in place) |
| `flutter test` (UTC) | All tests passed: 7908 passed, 13 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took nine groups, at most two at a time: `test/core/domain` (2:00; 1923 passed); `test/core/data` (4:22; 1334 passed, 1 skipped); `test/core`'s other folders and its top-level files (3:09; 938 passed, 7 skipped); `test/features/map`'s first 38 files (5:40; 636 passed); its other 39 (5:05; 854 passed, 1 skipped); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (11:11; 771 passed, 1 skipped); `plan`, `properties`, `schedule` and `settings` (12:17; 964 passed); the 16 files directly in `test/`, `test/drift` and `test/support` (2:30; 469 passed, 2 skipped); QA's three files (0:19; 19 passed, 1 skipped). From about 05:41 to 06:06 UTC, about 25 minutes on the clock (46:33 of group time). Without QA's files that is 7889 passed and 12 skipped, the handoff's count; the 12 skipped are round 18's, and the 13th is QA's D04-14 test. `tile_store_round5_qa_test.dart` ran in the `test/core` group, which passed as a whole, its "(race, as built)" test included: no flake |
| Run alone while writing | QA's three files: 6 (unit), 3 and 10 passed, 1 skipped (D04-14). D04-14's skipped test fails as built (its "(as built)" twin passes on the opposite). |

QA added 20 tests in three new files (19 run, 1 skipped for D04-14). No
production code, fixture or existing test was changed. The three files
are formatted with `dart format`.

- `app/test/core/domain/write_refusal_round25_qa_test.dart` (6 unit
  tests; the shared rule had no test of its own): an `Exception` (and a
  `FormatException`, and a class that implements `Exception`), an
  `ArgumentError` and a `StateError` are refusals; `UnsupportedError`,
  `UnimplementedError`, `AssertionError`, `ConcurrentModificationError`,
  `TypeError`, `NoSuchMethodError` and a thrown string aren't; as built,
  `RangeError`, `IndexError` and a collection's "No element" `StateError`
  are refusals too (observation 100). `writeSucceeded`: true once run,
  false for a refusal thrown at once or after an await, and any other
  error rethrown as the same object.
- `app/test/features/forms/s04_34_forms_round25_qa_test.dart` (3 widget
  tests; AC9, AC10):
  - a Home reminder for Creek Place while the property form's Save checks
    the fields (the 200 ms scroll to "Enter a name"): "Saving…", no
    dialog, the tap dropped, the current property unchanged; the check
    fails, nothing is written, the form stays registered (changed) and
    Back asks;
  - an unchanged chore whose write fails (`StateError`): "The chore
    couldn't be saved.", not registered afterward, and Back closes it at
    once with no dialog;
  - a chore's write that fails with an `UnsupportedError` (a bug): it
    reaches the zone, no message shows, and the editor isn't left busy:
    Save writes again (and surfaces again), Back asks, and nothing is
    stored.
- `app/test/features/map/s04_34_map_round25_qa_test.dart` (11 widget
  tests, 1 skipped; D04-13, AC6, AC7, AC8):
  - D04-13's second check: Creek Place made current (S04-5's route) while
    the offer reads Hilltop Ranch after the boundary's write (the read
    held): no offer, no dialog, Creek Place's total acres stay 100,
    Hilltop's boundary is saved;
  - D04-14 (as built, and the skipped expected test): "Edit shape" from
    Hilltop's boundary sheet with the boundary's read held, Creek Place
    made current meanwhile: when the read lands, "Edit shape" opens on
    Creek Place's map with Hilltop's boundary, and Save writes it as
    Creek Place's boundary;
  - AC6: two chip taps whose saves both fail, the second ending first:
    the chips go back to the stored filter; the first ending first: the
    chips keep the first tap, never stored (as built, observation 96); a
    chip's save that fails after the sheet has closed says nothing
    anywhere (as built, observation 97); a chip's save that fails with an
    `UnsupportedError` reaches the zone and says nothing;
  - AC7: with "The feature couldn't be deleted." over the feature sheet,
    a drag that starts on the message scrolls the sheet's list, and no
    render object of the message is in the hit test at its center; with
    semantics on, the message over the boundary sheet is a live region
    labeled "The boundary couldn't be deleted.", and "Edit shape" and
    "Delete boundary" are buttons with a tap action; at 360 x 640 dp the
    message covers "Delete boundary" (not "Edit shape"), and a tap there
    reaches the button, which asks again (as built, observation 98);
  - AC8: a pick of two refused by the limit (an `ArgumentError`) shows
    "A map feature can have up to 20 photos, so 2 weren't added.", neither
    "The photos couldn't be added." nor the singular; both are discarded
    and none is being prepared.

### What the change did

- `core/domain/write_refusal.dart` (new, pure Dart): `isWriteRefusal`
  (an `Exception`, an `ArgumentError` or a `StateError`) and
  `writeSucceeded(write)`, false for a refusal, rethrowing anything else.
- `core/widgets/failed_write.dart` (new): `saveOrSay(messenger, write)`,
  used by the Entry screen's and Property details' document kind and
  "Remove" (AC5), now awaited.
- `core/widgets/sheet_messenger.dart` (new): `SheetMessenger`, a `Stack`
  of the sheet's content and, over it, `Positioned.fill(IgnorePointer(
  ScaffoldMessenger(Scaffold(transparent, body: SizedBox.shrink()))))`;
  `show` replaces the current message and returns false once the sheet
  has gone. The feature, boundary and filter sheets wrap their content
  in it.
- `core/widgets/saving_notice.dart` (new): `SavingNotice`, the four
  forms' `onBusy`: hides the current message, shows "Saving… The form
  closes when it's saved." once while it shows, and `hide()` at the end
  of the save. `DiscardTexts.saving` in `core/domain/form_changes.dart`.
- `core/domain/photos/photo_messages.dart`: `photosFailedMessage` and
  `photosNotAddedMessage(count)`.
- `import_wizard_screen.dart`: a refused `isEditUnchanged` closes the
  wizard as for a changed draft; `discardEdit` through `writeSucceeded`.
- `map_screen.dart`: `_confirmMove` through `_written` (three types);
  `_showHidden` and `_saveFilter` say "The change couldn't be saved." in
  the Map tab; D04-13: `_saveEdit` and `_saveBoundary` keep the
  property's id and go on only while `_isCurrent(id)`;
  `_offerBoundaryAcres(id, acres)` checks before and after its read.
- `map_data.dart`: `showHiddenFeature` returns whether it saved; new
  `saveMapFilter`.
- `boundary_sheet.dart`, `feature_sheet.dart`: the deletes (and "Use as
  total acres") through `writeSucceeded`, failures over the sheet
  (`_failures()`, falling back to `onMessage`); the sheet's "Show";
  AC8's plural in `onPrepared`.
- `filters_sheet.dart`: `_set` saves through `saveMapFilter`; on failure
  the chips go back to the filter before the tap if no tap came since,
  and the message shows over the sheet.
- The four forms (`property_form_screen.dart`, `feature_form_screen.dart`,
  `chore_editor.dart`, `practice_editor_screen.dart`): `_save` sets
  `_saving` with `setState` first and clears it in `finally` (while
  mounted and not closing), after `_savingNotice.hide()`;
  `_validateAndSave` checks, then catches only the write with
  `isWriteRefusal`, shows the form's message and returns; after a saved
  write it checks `mounted` before closing. `busy: _saving`, `onBusy:`
  the notice. New texts `propertySaveFailedMessage`,
  `choreSaveFailedMessage`, `practiceSaveFailedMessage`.
- `entry_screen.dart`, `property_documents_section.dart`: AC5.

### S04-34 Failed writes show a message

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (7, `edit_close_fails_test.dart`): `isEditUnchanged` throwing each of the three types closes the wizard to the Plan screen with no dialog; `discardEdit` throwing each after "Discard" closes it too; each time the draft stays, the card offers it and "Continue editing" reopens the same draft; `runZonedGuarded` collects no error and `takeException` is null; a working check still asks "Discard this edit?". Read: `_askAndDiscardUnchanged` returns true ("close") from the `catch` for a refusal and rethrows anything else; "Discard" runs through `writeSucceeded` and returns true either way, as a changed draft does. | PASS |
| 2 | Developer, widget (3, `failed_writes_map_test.dart`): `setGeometry` throwing an `Exception`, an `ArgumentError` and a `StateError`: one write, nothing thrown, "The point couldn't be moved." in the Map tab, the point as stored. Read: `_confirmMove` passes the write to `_written`, which returns false for the three types (it spells them out rather than calling `isWriteRefusal`, observation 101). | PASS |
| 3 | Developer, widget (2, `failed_writes_log_test.dart`): `setFeatures` refusing with an `ArgumentError` and a `StateError`: "The entry couldn't be saved.", nothing thrown, nothing stored, the form open with its notes and feature. Read: no code change was needed; `entry_form_screen.dart` already caught the three types (S03-16), around `setFeatures` too. | PASS |
| 4 | Developer, widget (2): `clearBoundary` refusing with an `ArgumentError` and a `StateError`: nothing thrown, the sheet open, "The boundary couldn't be deleted." over it (`expectOverSheet`: drawn by the sheet, within the sheet and the screen), the boundary still drawn; the `Exception` case is S04-32's changed test. Read: `_delete` runs the write through `writeSucceeded`; `useBoundaryAcres`' write too (it lacked `StateError` before). | PASS |
| 5 | Developer, widget (12): on the Entry screen and on Property details, the kind and "Remove", each failing with the three types: "The change couldn't be saved.", the row as stored (kind unchanged, the row still listed). Read: both sections pass `unawaited(saveOrSay(messenger, () => …))`, which awaits the write inside; the lists are the streams of what is stored. | PASS |
| 6 | Developer, widget (9): a chip failing with each type (over the sheet, not in the Map tab; the chip back; the map and the stored filter as they were); "Show everything" (over the sheet, the chip and the map unchanged, the stored filter kept); the filter bar's "Clear" with each type (in the Map tab, the bar, the map and the stored filter kept); the sheet's "Show" with an `ArgumentError` and a `StateError` (over the sheet, the line, the map and the stored filter kept), and round 6's changed tests (the sheet's "Show" with an `Exception`, the snack bar's "Show" in the Map tab). QA, widget: two failing taps, the second ending first, put the chips back to the stored filter; the other order leaves the first tap showing (observation 96, outside AC6's words: the map, the line and the stored filter stay); a failure after the sheet closed says nothing (observation 97); an `UnsupportedError` surfaces. Read: "Clear" is the filter bar's (`map_screen.dart`, Map tab); "Show everything" calls the same `_set` as a chip. | PASS |
| 7 | Developer, widget: the feature sheet's failed delete over the sheet, not in the Map tab, one snack bar, "Delete" hit-testable and asking again through the message, gone with the sheet; S04-32's three changed tests (the failed boundary delete on both phones, "Use as total acres"). The success messages: S04-32 AC1's "Entry saved" test (both phones), unchanged, still finds the message in the Map tab's messenger and one snack bar while the sheet is open, and it passes; round 5's "2 photos added" test likewise. QA, widget: a drag from the message reaches the sheet's list; nothing of the message takes a hit; the message is a live region with its text for a screen reader and the sheet's buttons keep their tap actions; at 360 x 640 dp it covers "Delete boundary", and a tap there reaches it (observation 98). Read: `IgnorePointer` keeps the message's own Scaffold out of hit testing (taps, drags, the sheet's drag handle); it blocks only the message's semantic actions (a `SnackBar` with no action has only "dismiss"); `ScaffoldMessenger.of` under the content still finds the Map tab's, so success messages are unchanged. Where it sits on a phone, light and dark: phone check (below). | PASS |
| 8 | Developer, widget (5): a pick of two failing with an `Exception` and a `StateError`: "The photos couldn't be added. Try again." in the Map tab, no singular, nothing says "added", both discarded, none being prepared; a pick of one: the singular; a pick of three where only one was read: the singular, then "b.jpg couldn't be added." and "c.jpg couldn't be added."; round 12's and S04-36 AC5's changed tests (two prepared photos: the plural). QA, widget: a pick of two refused by the limit keeps "A map feature can have up to 20 photos, so 2 weren't added.". Read: `onPrepared`'s catch chooses `overLimitMessage` for an `ArgumentError`, else `photosNotAddedMessage(photos.length)`, the photos given to the save; the flow's messages still go to `widget.onMessage` (the Map tab's, D04-10), not `SheetMessenger`. | PASS |
| 9 | Developer, widget (12, `save_busy_test.dart`): per form (property Edit, feature Edit, chore editing, practice in the import wizard) with an `ArgumentError` and a `StateError`: the form's message, nothing in the zone, the values kept, a second Save writes again, Back asks; Add property, a new chore and the "Edit plan" practice editor with `refuseWrites` (an `Exception`), a new point with a `StateError`; the changed S04-22 AC7 tests and round 9b's (each a dated note naming observation 78). QA, widget: an unchanged chore whose write fails isn't registered afterward; an `UnsupportedError` surfaces with no message and the form isn't left busy. Read: in each form the `try` holds only the write (and, in the feature form, `.info` and the result); `rethrow` for anything else. | PASS |
| 10 | Developer, widget (`save_busy_test.dart`: 12 for Back and the end of the write, 4 for the reminder, 3 more): per form, each back twice: "Saving…" with one snack bar and no dialog, the form stays; when the write ends the form closes once, "Saving…" goes, the screen under it shows, not registered, saved (the feature form's route returns "Feeder 5"); Back then a failed write: AC9's message at once, the fields change again, registered while changed, Back asks; a Home reminder for Creek Place while the write is held: the message, no dialog, `lastPropertyId` unchanged, then saved and unchanged still; Back during the property form's check; an unchanged chore registered only while it writes; Add property goes Home with Creek Place current. QA's round 20 tests changed as AC10 asks. QA, widget: a Home reminder during the property form's check. Read: in all four, `setState(() => _saving = true)` precedes `validateAndReveal`; `finally` runs `_savingNotice.hide()` and clears `_saving` with `setState` while mounted and not closing; `if (!mounted) return;` precedes each close; each `DiscardGuard` gets `busy: _saving` and `onBusy: () => _savingNotice.show(context)`. | PASS |

**The points asked about (S04-34).**

- **The shared rule.** Every write path the story changed uses
  `isWriteRefusal` or `writeSucceeded`, except three that spell out the
  same three types: `map_screen.dart`'s `_written` (Move, "Edit shape",
  the drawn boundary), `feature_sheet.dart`'s `onPrepared` catch and
  `entry_form_screen.dart`'s Save (unchanged since S03-16). They behave
  the same (observation 101). Nothing swallows an error outside the
  three: the old `.catchError((Object _) {})` on the filter saves is
  gone, so a bug there now surfaces (QA's test); the forms rethrow (QA's
  test). What the rule itself takes in: `RangeError` and `IndexError`
  are `ArgumentError`s, and `.single` or `.first` on an empty list throws
  a `StateError`, so such a bug inside a write path now shows "couldn't
  be saved" instead of surfacing (observation 100).
- **AC7 against S04-32 AC1: the developer's reading is right.** S04-32
  AC1 says a failed delete from the boundary sheet shows on the Map
  tab's messenger. S04-34 AC7, added later (2026-12-04, from observation
  20, which was QA's S04-32 observation), names "The boundary couldn't
  be deleted." and says it shows over the open sheet "rather than
  waiting under it until the sheet closes", and keeps S04-32 AC1 only
  for "messages after a success, such as 'Entry saved'". The two can't
  both hold for the failed delete, and AC7 is the specific, later one.
  The notes' "S04-32 AC1's tests pass unchanged" can then only hold for
  the success messages, which they do. The changed tests keep S04-32's
  other checks ("Add" works once the sheet closes) and drop only the
  overlays lifting over a Map tab message that no longer shows there.
  S04-32 AC1's text should get a dated note (observation 102).
- **`SheetMessenger`** blocks no tap or drag: the message's Scaffold is
  under `IgnorePointer` and the `Stack` hit-tests the content next (QA's
  drag and hit tests; the developer's "Delete" through the message). A
  screen reader gets the message as a live region (announced when it
  appears) after the sheet's content in reading order; its only action,
  dismiss, is blocked by `IgnorePointer`, which doesn't matter for a
  message with no button and a 4-second time. The sheet's buttons keep
  their actions.
- **Success messages** still wait in the Map tab's messenger (S04-32
  AC1's "Entry saved" and round 5's "2 photos added", unchanged, pass).
- **"Saving…" during a failing field check** is what AC10 asks ("from
  the tap on Save until its save ends (the check of the fields, then the
  write)"), not only a reading: QA agrees, and its test covers a reminder
  then too.
- **The property form's address suggestions** stay closed after a failed
  save: `_validateAndSave` calls `close()` on every suggester before the
  write, and `close()` is for good (`_closed`). As before S04-34 (the
  write's error then reached the zone with the form open), so not a
  regression (observation 99).
- **Add property** goes Home with the new property current (the
  developer's test); `selectCurrentProperty` is outside the catch, as the
  notes ask.
- **The changed existing tests** (11 files) each have a dated note naming
  their observation, and each still checks what it did apart from what
  the criterion changes. S04-36 AC5's two-photo test isn't named in AC8's
  notes but is AC8's case: two prepared photos are given to the save
  (`discarded` has two), and S04-36 AC5 says only that "S04-26's
  messages show", whose wording AC8 changes for two or more. QA agrees.

### D04-13 retest

**Fixed.** QA's `QA S04-33 D04-13: when another property became current
during the boundary's write, nothing is offered to it, and its total
acres stay as they were` (`shape_edit_round24_qa_test.dart`) is unskipped
with no other change than the skip and a dated note, and passes; the two
"(as built)" tests are deleted. The developer's three tests (S04-5's
route during "Edit shape"'s write; a boundary drawn anew: no offer and no
camera move on Creek Place's map, Hilltop's boundary saved; the same
property still current: the offer as before) pass, and QA's new test
covers the second check (the switch during `_offerBoundaryAcres`' read).
Read: `_saveBoundary` and `_saveEdit` keep `propertyId` before the write
and return unless `_isCurrent(propertyId)` (mounted and still this
property); the fit (`_controller.move(FitToBounds(...))`) comes after
that check; `_offerBoundaryAcres` checks before and after `getById`, and
`useBoundaryAcres` is given the property read for that id. A failed write
after a switch leaves the new property's `_savingShape` alone
(`didUpdateWidget`'s `_endEdit` already reset it).

**Anything else read from `widget.property` after an await in
`map_screen.dart`:** one, D04-14. `_openBoundary`'s "Edit shape" awaits
`getBoundary` and then calls `_startEdit` checking only `mounted`. The
others are safe: `_confirmMove`, `_addPointAtMyLocation` and
`_openPropertySheet` compare the id kept before their await;
`_saveBoundary`'s first await is guarded by `identical(_drawing,
drawing)` (a switch ends the drawing); `_openFeature` and
`_openBoundary` read the id right after their sheet returns, and a switch
pops those sheets with no result; `_openForm`'s `_announceAdded` runs
after the feature form returns a result, and while that form is open a
switch needs a Home route, which the form's guard asks first (and drops
while it saves).

### S04-43's guard and scan (round 25)

No new surface: `SheetMessenger` lives inside the three sheets'
existing routes, adds no `showModalBottomSheet`, `showDialog` or route,
and its Scaffold has no app bar (so no system bar region of its own).
`system_bar_scan_test.dart`, the guard's views and QA's every-control
test passed in the full run (`test/core` and the files directly in
`test/`), and so did `layers_test.dart` and the two American spelling
tests.

### Defects (round 25)

#### D04-14 "Edit shape" from the boundary's sheet opens on the property that became current while the boundary was read

- **Story:** S03-12 AC6 and S04-33 ("Edit shape" on the boundary), found
  while checking D04-13's fix as asked ("anything else read from
  `widget.property` after an await"). Not in S04-34's criteria and not
  caused by it: `_openBoundary` has read the boundary this way since
  S03-12.
- **Severity:** minor. The window is one local read (milliseconds), and
  the user sees "Edit shape" open on the other property's map and has to
  move a point and tap Save for anything to be written. But Save then
  writes the first property's boundary shape as the other property's
  boundary, replacing it or giving it one.
- **Steps (failing test):** `QA S04-34 D04-14: when Creek Place becomes
  current while "Edit shape" reads Hilltop Ranch's boundary, no edit
  opens on Creek Place's map`
  (`app/test/features/map/s04_34_map_round25_qa_test.dart`, skipped with
  the ID). Hilltop Ranch (with S03-6 AC5's rectangle as its boundary) and
  Creek Place (none); the boundary's sheet, "Edit shape" with
  `getBoundary` held; Creek Place made current (S04-5's route, as
  `setLastProperty` does it); the read lands.
- **Expected:** no edit opens on Creek Place's map, and Creek Place's
  boundary stays as it was.
- **Actual:** the shape-edit bar shows on Creek Place's map with
  Hilltop's boundary; a moved point and Save write it as Creek Place's
  boundary, and Hilltop's stays as it was (the "(as built)" test).
- **Where:** `_PropertyMapState._openBoundary`,
  `BoundarySheetResult.editShape`: after `await
  ref.read(propertyRepositoryProvider).getBoundary(widget.property.id)`
  only `mounted` is checked before `_startEdit(boundaryId,
  reading.area)`. Keeping the id before the read and going on only while
  `_isCurrent(id)` (as D04-13's fix does) would do. When fixed, unskip
  the test and delete its "(as built)" twin.

### Observations (round 25; not defects)

Numbered from 96.

96. **Two overlapping chip saves that both fail can leave a chip showing
    what isn't stored** (S04-34 AC6; low, for the developer). `_set`
    goes back to the filter before its own tap, and only when no tap came
    since. Tap A, then B, both saves held and failing: A's failure leaves
    the chips (B came since); B's then puts them back to "after A", which
    was never stored. The map and the stored filter are right, so AC6's
    words hold; the sheet shows one chip off until it is reopened. It
    needs a save that takes longer than the time between two taps (a
    locked or failing database). Going back to the last filter known to
    be stored (the initial one, updated on each success) would fix it.
    QA's "(as built)" test pins it; the other order is right.
97. **A filter chip's failed save says nothing once the filter sheet has
    closed** (S04-34 AC6; low, for the analyst). The feature and
    boundary sheets fall back to the Map tab's messenger when their sheet
    has gone (`_failures()`); the filter sheet's `_set` returns when it
    isn't mounted, so a save that fails after the sheet closes is silent,
    though the map stays as it was. QA's "(as built)" test pins it. The
    window is one settings write.
98. **On a short sheet the message covers the sheet's last button**
    (S04-34 AC7; low, for the owner's phone check). At 360 x 640 dp the
    boundary sheet's "The boundary couldn't be deleted." sits over
    "Delete boundary" for its 4 seconds: the button can't be seen, but a
    tap there reaches it (QA's test). Whether that reads well on a phone,
    and in dark mode, is the phone check below.
99. **The property form's address suggestions don't come back after a
    failed save** (S04-34 AC9; trivial, as the developer noted). Save
    closes every suggester for good before the write (S04-3 AC6); after a
    failed write the form is editable but suggests no address until it is
    opened again. Not a regression. A story could reopen them after a
    failed write if wanted.
100. **The shared rule also takes in some bugs** (S04-34; low, for the
    analyst and the architect). `isWriteRefusal` is true for any
    `ArgumentError` and `StateError`, so `RangeError` and `IndexError`
    (subtypes of `ArgumentError`) and a collection's "No element" or "Too
    many elements" `StateError` count as refusals: such a bug inside a
    write path now shows "couldn't be saved" instead of surfacing in
    tests. This follows the story's notes (`StateError` for "a row that
    is gone"). Before sync (Sprint 6+), the repositories could throw a
    refusal type of their own (for example one that implements
    `Exception`) so that the screens catch only that and `Exception`.
    QA's unit test pins it as built.
101. **Three places spell the rule out** (S04-34; trivial, for S04-35).
    `map_screen.dart`'s `_written`, `feature_sheet.dart`'s `onPrepared`
    catch and `entry_form_screen.dart`'s Save list the three types
    instead of calling `isWriteRefusal`. Same behavior; one place to
    change if observation 100 is acted on.
102. **S04-32 AC1's text still sends the failed boundary delete to the
    Map tab** (S04-32 and S04-34 AC7; trivial, for the analyst). QA
    confirms the developer's reading (above); S04-32 AC1 should get a
    dated note "changed by S04-34 AC7: a failure while the sheet stays
    open shows over the sheet", and S04-34's note "S04-32 AC1's tests
    pass unchanged" should say "its success messages' tests".
103. **For S04-47** (for the analyst and the developer). Nothing in AC10's
    code stands in S04-47's way, with three things to know:
    - the registry (`FormGuards`, `FormGuard`) can't be asked whether a
      form is busy without asking it to be replaced: `ask` returns false
      and calls `onBusy` while busy, but for a changed, idle form it
      opens "Discard changes?", which a pushed route must not. S04-47 AC3
      ("no registered form whose `busy` is true") needs a `busy` query on
      the registration (for example `FormGuard(busy: () => widget.busy)`
      read by `openNotificationRoute` before a push);
    - Add property sets `_closing` (so `leaving`, unregistered) after its
      write and then awaits `selectCurrentProperty` before
      `router.go(home)`. A pushed reminder in that window isn't dropped by
      a registry check, and the `go` then replaces it. The other three
      forms and Edit property close in the same frame as `_closing`;
    - the four forms' fields aren't locked while busy (the developer's
      reading; AC10 doesn't ask it), and "Delete" in the chore and
      practice editors isn't blocked while Save runs; neither affects
      S04-47.

### The owner's phone steps (round 25)

S04-34 has no `[manual]` criterion. From the handoff's "For QA",
optional. Only a broken database makes these writes fail on a phone, so
the steps need a debug build in which the developer has made three writes
throw for the check (a local change that isn't committed):
`PropertyRepository.clearBoundary`, `FeatureService.softDelete` and
`MapFilterStore.save`.

1. Light theme, a 360 dp wide phone if possible. On a property's map,
   tap the boundary: its sheet (short). Tap "Delete boundary", then
   "Delete". Expect "The boundary couldn't be deleted." at the bottom of
   the sheet, over it (not hidden under it), above the navigation bar,
   for about 4 seconds, then gone. Note whether covering "Delete
   boundary" meanwhile reads badly (observation 98).
2. Tap a feature: its sheet. Drag the sheet up to full height, then
   down to about half. Tap "Delete", then "Delete". Expect "The feature
   couldn't be deleted." at the bottom of the sheet at either height, and
   that dragging the sheet by the message still moves it.
3. Open "Filters" and tap a chip. Expect "The change couldn't be saved."
   over the filter sheet, and the chip back as it was.
4. Repeat 1 to 3 in the dark theme: the message's colors (the theme's
   inverse surface) stand out from the sheet.
5. Optional, with TalkBack on: step 1. Expect the message read out when
   it appears, and "Delete boundary" still reachable and double-tappable.

### Review of the code against CLAUDE.md and the decisions (round 25)

| Rule | Finding |
| --- | --- |
| NFR-15 | Every message is about a failed or refused write, never a block on a save; the data validations (the field check) are as before. |
| D31 | `busy` is the S04-25 guard's flag: "changed" is still one comparison of the inputs, and the four forms register while changed or busy; nothing is kept as a draft. |
| D10 | `write_refusal.dart` is pure Dart in `core/domain/`; the new widgets are in `core/widgets/`; no feature imports another (`layers_test.dart` passes). `filters_sheet.dart` now imports `map_data.dart` (same feature). |
| D6, O15 | No schema, stored name, route, backup or package change. |
| Texts | Five new texts, as "Texts and labels" has them; American spelling; the spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; no secret; no package. |
| Privacy | QA's tests use made-up properties (Home Ranch, Hilltop Ranch, Creek Place). |
| Dead code | None found. `map_screen.dart`'s `_written` duplicates `isWriteRefusal` (observation 101). |
| Obvious bugs | D04-14 (outside the criteria); observations 96 and 97. |

### Sprint 4 (v0.4.0) status after round 25

- S04-34: **Done**. D04-13 (round 24): **fixed** (retested). D04-14
  (minor) is outside S04-34, in `_openBoundary`; it goes to the analyst
  (it could join S04-47 or S04-35). Observations 96, 97, 98 and 100 are
  low, 99, 101, 102 and 103 trivial or notes.
- S04-18, S04-33: Done (round 24). S04-40, S04-44: Done (round 23).
  S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 26: S04-46 and S04-17

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard beafcd5` ("Merge S04-46 and S04-17
into sprint-04"). The developer's commit is `7731c53`, the second parent
of `beafcd5`, built on `c119e4c`. `git diff 1251feb beafcd5 -- app/lib` is
byte for byte `git diff c119e4c 7731c53 -- app/lib` (the merge's first
parent, `1251feb`, is S04-34 and QA round 25), and both change the same
30 files under `app/`. QA touched no file under `app/lib/`. A developer
was building S04-47 and the D04-14 fix in its own worktree on the same
machine meanwhile.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-46 The overview's fit keeps markers below its status cards | 7 | 7 | 0 | 0 | Done |
| S04-17 The outline of Texas and the county lines' data | 10 | 9 | 0 | 1 (AC10) | Done |

One new defect, outside both stories' criteria and not caused by them:
D04-15 (minor), the real surface asks for tiles at Texas's start (zoom 6)
in its first frame, before flutter_map applies its start fit, on both
maps. It doesn't hold either story back (below). Observations 104 to 109.

### Results of analyze and test (round 26)

Run from `app/` after `git reset --hard beafcd5`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); also empty after `dart run tool/generate_reference_lines.dart` (the asset is what the generator writes); then only QA's three new test files and the two docs |
| `flutter analyze` | No issues found! (before QA's files and with them in place) |
| `flutter test` (UTC) | All tests passed: 8007 passed, 14 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took eight groups, at most two at a time (a developer was running tests on the machine too; load average about 14 on 4 cores): `test/core` without `map` (its other folders and top-level files; 13:47; 3798 passed, 8 skipped); `test/core/map` (2:29; 443 passed); `test/features/map`'s first 40 files and `drawing/` (9:55; 681 passed); its other 39 (9:56; 838 passed, 2 skipped); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (13:21; 774 passed, 1 skipped); `plan`, `properties`, `schedule` and `settings` (7:56; 968 passed); the 16 files directly in `test/`, `test/drift` and `test/support` (2:08; 469 passed, 2 skipped); QA's three files (0:10; 36 passed, 1 skipped). From about 06:36 to 07:08 UTC, about 32 minutes on the clock (59:42 of group time). Without QA's files that is 7971 passed and 13 skipped: round 25's 7908 and 13 plus the developer's 63 new tests (21 for S04-46, 42 for S04-17). `tile_store_round5_qa_test.dart` ran in the `test/core/map` group, which passed as a whole, its "(race, as built)" test included: no flake. The `ensureVisualUpdate` change made while the developer's `test/core` group ran is covered: every group ran on the final code |
| Run alone while writing | QA's three files: 9 passed and 1 skipped (D04-15), 23 passed, 4 passed. D04-15's skipped test fails as built (run with `--run-skipped`: zooms {6, 9}, expected {9}); its two "(as built)" tests pass. |

QA added 37 tests in three new files (36 run, 1 skipped for D04-15). No
production code, fixture or existing test was changed. The three files
are formatted with `dart format`.

- `app/test/features/map/overview_fit_round26_qa_test.dart` (10 widget
  tests, 1 skipped; S04-46 AC3, AC4, D04-15, observation 104):
  - the measuring frame, frame by frame on the fake surface: with the
    card the overview shows `overview-measuring` (a `ColoredBox` of
    `mapBackgroundColor`) with the card for exactly one frame and builds
    no surface in it; the next frame builds the surface with the first
    fit pending (top padding over 72), and that is the camera's only
    move; with no card there is no measuring frame and the surface is
    built at once with the move as before;
  - D04-15, on the real surface with the image cache emptied: the
    measuring frame asks for no tile; the surface then asks for 45 tiles,
    20 of them at zoom 6 around Texas's center, with and without the card
    (two "(as built)" tests), and the skipped expected test;
  - a map 0 dp tall (360 x 136 dp: the app bar and the navigation bar
    take it all) with the card: no layout error, the measuring frame
    ends, and the surface starts at a fit whose top padding is 72;
  - the last property placed: the card goes in the same change and the
    fit is exactly the no-card move; a placed property's point cleared:
    the card comes in the same change and the fit counts it; a property
    added that isn't placed brings the card alone: no move, and the next
    "Show all properties" counts it;
  - observation 104 (as built), real surface at 1.0x: the network check
    answers "offline" after the first fit; the banner comes, the camera
    stays (AC4), the status cards end 220 dp into the map and Dalhart's
    box top is at 168 dp, its disc under the banner (a tap reaches the
    cards); "Show all properties" fits it below them.
- `app/test/core/map/reference_lines_round26_qa_test.dart` (23 unit
  tests; S04-17 AC1, AC2, AC5, and the data for S04-45):
  - malformed files, each refused with a message naming what is wrong:
    not JSON or not an object (`''`, `"lines"`, `42`, `null`); `format`
    `"1"`, `1.0`, `null`, `true`; `version` `1.5`, `"1"`, `true`, `-1`,
    `null`; a `fips` of six digits, with a letter, with a space before or
    after, empty, in Arabic-Indic digits, a number or `null`; a county
    name with doubled, leading or trailing spaces, empty, or a number;
    `1e400` (infinity) as `maxZoom`, `labelRadiusM`, a longitude or a
    latitude; `maxZoom` `true`, `null`, `[]` or `0.499`; a point with
    three values, two strings, one value, `null`, a string or an object;
    `points` a string; a line's counties as numbers, `null`, a string or
    an object; an unknown key in `source`, a county and a line; `source`,
    a county or a line that isn't an object; `counties` empty or an
    object, `lines` empty; a `url` of `https://`, `ftp://`, no scheme or
    empty; `retrieved` `2026-12-5`, `05/12/2026`, `2026-13-01` or empty;
    an empty `license`;
  - oversized files: 30,000 points with 1,000 counties pass (label points
    aren't counted); one line of 30,001 points fails naming line 0;
    29,999 points then a line of 2 fails naming line 1 and 30,001;
    200,000 points in one line fails, in under 10 seconds; 2,000 lines of
    15 points (30,000) pass, with the 1,000th county named by a line;
  - the generator: a cut-out without `maxZoom`, `retrieved`, `license` or
    `counties` throws rather than writing an asset; a key the cut-out
    adds to a county is dropped and the asset still parses; a cut-out
    `maxZoom` of 10.25 writes an asset the parser refuses;
  - the shipped data, for S04-45: each of the 254 counties is closed by
    its own lines (every end point meets an even number of them) and its
    label point lies inside them (even-odd); the state's edge is closed;
    27 closed lines, all one-county, each of at least 4 points; no line
    repeats a point in a row; the top-level keys are AC1's six in order;
    the source's link is the Bureau's 2023 directory and its license
    names the Bureau and 1:500,000; `maxZoom` 10;
  - `at`: `maxZoom` 0 shows at 0 and not 0.5, 22 at 22, 10.5 at 10.5 and
    not 11, none before a zoom; the `texas` line is the one-county lines
    in file order, opaque white, 1.5 dp, and equal (with the same hash)
    to one made again from the same file; one point moved makes it
    unequal.
- `app/test/features/map/overview_reference_lines_round26_qa_test.dart`
  (4 widget tests; S04-17 AC5, AC6, AC7, AC9), on the real surface:
  - pinching from 6 to 10 by half levels (the markers regroup at each)
    keeps the reference layer's widget, its `PolylineLayer` widget and
    that layer's `State`, and so on back out to 5.2;
  - the outline at a camera zoom of 10.4 (123 polylines), none at 10.5,
    back at 10.4 as one new layer, then kept at 9.5;
  - a file that can't be read: the overview with its markers and no
    reference layer;
  - About's taller test screen (5,600 px): with version 3's and the
    bundled catalog, the list is built to "Licenses" and holds the Census
    row, so "no other row changes from version 3" compares every row.

### What the change did

- `core/domain/map/overview.dart`: `overviewFitTopPadding(cardsBottom:,
  mapHeight:)`, min(`cardsBottom` + 72, max(72, `mapHeight` − 72 − 56)).
- `core/map/map_surface.dart`: `FitToBounds.topPadding` (`topPadding ??
  padding`), in `==` and `hashCode`, and in `toString` when it differs;
  `mapBackgroundColor` (0xFF3A3A3A).
- `core/map/surface/flutter_map_surface.dart`: both `CameraFit.bounds`
  (the start and `_CameraView.apply`) use `_fitInsets(padding,
  topPadding)`, `EdgeInsets.fromLTRB(padding, topPadding, padding,
  padding)`; the reference layer is built by `_referenceLayer`, apart from
  the scene's other layers, kept while the lines are the same objects in
  the same order, each line in its own color and width.
- `features/map/map_overlays.dart`: `MapStatusCardsMeasure` and two
  pass-through render boxes (`_MeasureSlot`), the overlays' own and the
  status column's; the doc comments.
- `features/map/overview_map.dart`: every fit through `_move(start)` and
  `_moveNow(start)`, after layout, with the measured top padding; the
  measuring frame (`overview-measuring`) when the overview opens with a
  status card; the reference lines (`.value`, not waited for) in each
  scene; the comment at `keepCenterClear`.
- New `core/domain/map/reference_data.dart`, `core/map/reference_lines.dart`
  (the strict parser, `stateEdgeColor`, `stateEdgeWidth`,
  `OverviewReferenceLines`), `core/map/reference_lines_provider.dart`,
  `tool/generate_reference_lines.dart` and
  `assets/map/reference_lines.json` (459,512 bytes; 138,687 with `gzip
  -9`).
- `core/map/map_scene.dart`: `SceneReferenceLine.color` and `width`, `==`
  and `hashCode`; `referenceLineColor` 0xFFFFFFFF.
- `features/settings/about_screen.dart`, `core/domain/about_texts.dart`:
  the Census row and `referenceLinesFailedMessage`.
- Removed `docs/design/data/texas-counties-natural-earth-10m.json` and
  `texas-outline-natural-earth-50m.json`.

### S04-46 The overview's fit keeps markers below its status cards

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (3, `overview_fit_top_padding_test.dart`): the five examples (0/504 → 72, 112/504 → 184, 220/504 → 292, 220/224 → 96, 80/150 → 72); a sweep of map heights 0 to 900 and card edges 0 to 600 (never under 72; the edge plus 72 while there is room, else the cap or 72); 0 gives 72 at any height. Read: pure Dart in `core/domain/` (`dart:math` only), built from `overviewFitPadding` and `overviewMarkerHeight`. The cap at 640 x 360 dp: the map is 224 dp tall, so 224 − 72 − 56 = 96 (AC6's tests). | PASS |
| 2 | Developer, unit (2): `FitToBounds` without a top padding equals (`==`, `hashCode`) one given its padding, and so do `startMove`'s and the overview's no-card move; the top padding is in `==`, `hashCode` and `toString`. Widget, real surface at 360 x 640 dp (3, `fit_top_padding_surface_test.dart`): two points at 34°N and 30°N with a top padding of 200, at the start and for a later move: the northern point 200 dp below the top and the southern 72 dp above the bottom (within 1 dp); without one, 72 all round; the property map's own fit, 48. Read: `topPadding` reaches flutter_map only through `_fitInsets` in `core/map/surface/flutter_map_surface.dart` (both places); no flutter_map type outside `core/map/surface/` (D21; `layers_test.dart` passes); the fake surface doesn't read it. Only `overview_map.dart` passes a `topPadding`, so the property map's fits are `EdgeInsets.fromLTRB(48, 48, 48, 48)`, as `EdgeInsets.all(48)` was; its camera tests pass unchanged. | PASS |
| 3 | Developer, widget (6, `overview_fit_cards_test.dart`): at 1.0x, 1.3x and 2.0x on 360 x 640 dp with Roboto, online, one property not placed: one move, its top padding the card's bottom edge from the map's top plus 72 (measured here: 112, 114 and 168 dp, so 184, 186 and 240), and the overview's first surface built with that move pending; "Show all properties", a placement while the card stays and a group's "Zoom in" each fit below the cards as laid out then; no card: each move as before and the surface starts at it; all at one point: `CenterOn` at `propertyZoom`, the column above the center. The changed S04-15 and S04-16 tests, each with a dated note naming observation 79. QA, widget: the measuring frame lasts one frame and builds no surface; with no card there is none; the card going or coming in the same change as the placed points is counted as laid out after that frame; a map 0 dp tall doesn't hold the frame. Read: `_awaitStatusCards` sets `_surfaceReady` in its post-frame callback whether or not anything was measured (a null measure gives the start's padding), so the frame can't stick. | PASS |
| 4 | Developer, widget (1): the banner showing and going and the text size going 1.0x → 2.0x → 1.0x move nothing; each next "Show all properties" counts the cards then. QA, widget: a property added that isn't placed brings the card alone and moves nothing; the next fit counts it. Read: only `_fitWhenPlacedChange` (the placed points), "Show all properties" and "Zoom in" call `_move`; the cards are measured only in `_moveNow`. | PASS |
| 5 | QA's three round 21 tests, now `QA S04-16 (observation 79, changed for S04-46 AC5)`, each with a dated note naming observation 79: online at 1.0x, 1.3x and 2.0x on the real surface with Roboto, Dalhart and Amarillo placed and Home Ranch not; when the overview opens and again after "Show all properties", each marker's drawn box is wholly below the card, its disc doesn't hit the status cards, a tap on it opens a marker's sheet and not "Not on the map", and no exception. QA read them: they check what AC5 says (that a marker's sheet opens, not which one; the disc tapped is the marker's own). Developer, widget (3): offline (the card and the banner) at the three sizes, after "Show all properties", each box wholly below the status column's bottom and each disc's tap opening its sheet, no exception; measured here: the column ends at 220 dp and Dalhart's box top is at 276 dp at each size. | PASS |
| 6 | Developer, widget (2): 640 x 360 dp at 2.0x, offline, one property not placed: on the real surface the overview opens and "Show all properties" fits with no exception and the markers show; on the fake surface both moves' top padding is the cap, 96 dp (the map 224 dp tall). | PASS |
| 7 | Read in review: `overview_map.dart`'s comment at `keepCenterClear` names the marker the fit centers (a group at one point, or close enough that the fit stops at `propertyZoom`) and any marker panned to the center, says one placed property gets Texas's fit (overview design 4.5; `overviewStart` does so) and that the other markers are kept below the cards by the fit's top padding (S04-46), and no longer says a single marker sits at the center. `MapOverlays`' class comment and its `keepCenterClear` field name both uses: on the property map while a tool's bar shows (D03-140), and always on the overview, for the marker its fit centers (S04-16). | PASS |

**The points asked about (S04-46).**

- **`overviewFitTopPadding`'s values and the cap:** as AC1; at 640 x 360
  dp the cap is 96 dp. A 0 dp map gives 72 (QA's test).
- **`FitToBounds.topPadding`:** in `==` and `hashCode`; only the surface
  turns it into `EdgeInsets`; the property map's fits are unchanged.
- **Every overview fit uses the cards as laid out then:** the four moves
  go through `_move`, which (unless no surface is built yet and no card
  shows) makes the move in a post-frame callback that reads the live
  layout (`_moveNow`). With no card the move is the start's padding all
  round, `overviewCameraMove(start)` exactly (a measured 0 gives 72 too).
  The one-line `ensureVisualUpdate` makes sure a frame follows a tap; the
  full run covers it.
- **Cards changing alone:** no move (the developer's and QA's tests).
- **The measuring frame:** one frame, the card over `mapBackgroundColor`,
  no surface and no tile asked for (QA's tests). It can't stick: the
  post-frame callback sets `_surfaceReady` whether or not anything was
  measured; a card that never lays out reads as 0 (its slot has no size),
  overlays that never lay out give a null measure and the fit takes the
  start's padding, and a map 0 dp tall ends the frame with no error. The
  camera still makes one move. The surface built after it still asks for
  tiles of a view the user never sees: flutter_map applies
  `initialCameraFit` in a post-frame callback, so its first frame asks
  for zoom-6 tiles around Texas's center (D04-15; on both maps, with or
  without the card, so not caused by S04-46). Whether the gray frame is
  seen as a flash is a phone check (observation 105).
- **Opened with no signal:** the first fit counts the cards laid out in
  the measuring frame. The network check usually answers later, so the
  banner then comes without a move (AC4) and can cover the top marker
  until "Show all properties" (observation 104).
- **QA's observation 79 tests:** changed as AC5 asks, online at the three
  sizes, when the overview opens and after "Show all"; offline is the
  developer's (after "Show all", as AC5 asks).

### S04-17 The outline of Texas and the county lines' data

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (4, `reference_lines_test.dart`): the asset is exactly what `generateReferenceLines` writes from the cut-out; its counties, lines, `maxZoom`, `retrieved` and `license` equal the cut-out's, and a cut-out changed in any of them writes another asset; the keys, the source's name and link, 254 counties, 796 lines (123 and 673), 19,231 points, at most 5 decimals; under 500 KB. QA: `dart run tool/generate_reference_lines.dart` rewrote the asset with no change ("254 counties, 796 lines, 459512 bytes"; `git status` empty); `gzip -9` gives 138,687 bytes, about what the APK grows; `pubspec.yaml` declares `- assets/map/`, and neither it nor `pubspec.lock` changed; a Python read of the asset agrees (254, 796, 19,231, 6,130 points on the 123 edge lines, 5 decimals at most). QA, unit: the generator throws on a cut-out without `maxZoom`, `retrieved`, `license` or `counties`. | PASS |
| 2 | Developer, unit (14): the shipped asset and a small file parse; a closed line (27 in the asset); each error the criterion lists, named in the message; the edges (30,000 points pass and 30,001 fail; 2,000 and 2,001 lines; 1,000 and 1,001 counties; `maxZoom` 0, 0.5, 10, 10.5, 12.5 and 22 pass, 10.25, 10.1, −0.5, 22.5, 23 and "10" fail; ±180 and ±90 in range). QA, unit (16): the malformed and oversized files above, each refused with a message naming the file, the county or line and its index, and the key. Read: every level checks unknown and missing keys; the point cap is checked as each line is added (one oversized line is read whole before it fails, which costs only time on a bundled file). | PASS |
| 3 | Developer, unit (1): the 254 FIPS codes and names equal `counties.json`'s, spelling included. | PASS |
| 4 | Developer, unit (2): defaults opaque white (0xFFFFFFFF) and 1.5 dp; color and width in `==` and `hashCode`. Widget, real surface (1, `reference_layer_surface_test.dart`): each line's runs in its own color and width. The S04-13 AC5 test in `overview_marker_surface_test.dart` now expects `color.a` 1.0, renamed, with a dated note naming D32; every other scene and surface test passes unchanged (full run). Read: `stateEdgeColor` 0xFFFFFFFF and `stateEdgeWidth` 1.5 are named constants. | PASS |
| 5 | Developer, widget (3, `overview_reference_lines_test.dart`): with and without signal (fake surface), one line `texas`, 123 runs, 6,130 points, white, 1.5 dp, at a camera zoom of 10.4 and 5.2, none at 10.5, the markers still there; on the real surface offline, straight above the tiles, under an `IgnorePointer`, before the markers' layer, 123 polylines. QA, widget, real surface: drawn at 10.4, gone at 10.5, back at 10.4. QA, unit: `at` for `maxZoom` 0, 10.5 and 22. The two-county lines aren't drawn (`at` gives `[texas]` only). No request: the provider reads `rootBundle`, and the developer's scan shows the parser, the provider and the domain file import nothing that reaches the network. | PASS |
| 6 | Developer, widget (3): reads counted through an override: none at start-up or on the property's map, one when the overview opens, still one after leaving and coming back, the same object; a file that can't be read: no lines, the same fit, the markers; a file that never finishes: the fit and markers without it, then the lines with no camera move. QA, widget: a file that can't be read, on the real surface. Read: `referenceLinesProvider` and `overviewReferenceLinesProvider` are plain (kept) `FutureProvider`s with `retry` null; only `OverviewMap` and `AboutScreen` watch them; the overview reads `.value`. | PASS |
| 7 | Developer, widget (3 on the surface, 1 on the overview): a new scene with the same line objects in a new list keeps the layer widget after a regroup and after a selection; past `maxZoom` it goes and comes back once; other objects (even equal ones) or another order replace it; the overview's scenes hold the same object. QA, widget, real surface: pinching from 6 to 10 by half levels keeps the layer, its `PolylineLayer` widget and that layer's `State`. Read: flutter_map 8.3.2 clears its projected and simplified lines only in `didUpdateWidget` (`ProjectionSimplificationManagement`), which isn't called for an identical widget, and caches the simplification per whole zoom, so a pinch through half levels doesn't project the 6,130 drawn points again; crossing `maxZoom` projects them once. | PASS |
| 8 | Developer, unit (2): `texasBounds` (unchanged) holds all 19,231 points and 254 label points; the Natural Earth files are gone. QA round 13's reading 4 test reads `texas-counties-census-500k.json` with `expect(file.existsSync(), isTrue)` and no skip, counting 19,231 + 254, with a dated note. QA: `docs/design/data/` holds only the Census cut-out; nothing in `app/` reads the removed files (only `reference_lines_test.dart` names them, to check they are gone; the design document mentions them as removed). | PASS |
| 9 | Developer, widget (4, `about_reference_lines_test.dart`): with the real provider and the bundled asset, the row's three texts after the imagery's row and before the map icons' credits, the link opening through `openLink`, and the test fails if `assets/map/` is declared, the file is there and the row is missing (D39); the loading bar while it loads; the failure line; no "public domain" and no Census entry among the licenses. The changed `about_screen_test.dart` and round 10a's tests (19 links, "Retrieved Dec 5, 2026" once). QA, widget: About's taller test screen still builds the whole list. Read: the row is built from the asset's `source` (name, `retrieved`, one link, `https://www2.census.gov/geo/tiger/GENZ2023/shp/`). | PASS |
| 10 | The owner's phone with a release build: not done. Steps below. | Needs device |

**The points asked about (S04-17).**

- **The generator and its test:** as AC1. It hard-codes `version` 1, so
  a refreshed cut-out (CAD-4) needs the version raised in the generator
  by hand (observation 108).
- **The strict parser:** as AC2, with QA's 16 more cases. A `fips` is
  five ASCII digits (`\d` in a Dart `RegExp` without `unicode` is ASCII
  only; QA's Arabic-Indic case is refused).
- **Codes and names:** equal to `counties.json`'s.
- **`SceneReferenceLine`:** opaque white `0xFFFFFFFF`, 1.5 dp (D32).
- **10.4 and 10.5:** as AC5. Just under a camera zoom of 10.5 the scale
  is about 1:550,000 (36.5°N) to 1:620,000 (26°N) at 160 dp to the inch,
  so the lines don't show past the Bureau's 1:500,000 (D39, O51).
- **Lazy loading and failure:** as AC6.
- **The layer kept by identity, and pinching:** as AC7.
- **`texasBounds`, round 13's test and the Natural Earth files:** as AC8.
- **About's row:** as AC9: the Bureau's credit and its directory link
  only.
- **`rootBundle.load` plus `utf8.decode`:** right: `loadString` hands a
  file over 50 KB to `compute`. The decode itself is under 1 ms; what
  costs is `jsonDecode` and the parse (observation 106).
- **The provider in its own file:** right; it keeps `http`
  (`map_providers.dart`) out of what reads the lines, and the scan covers
  it. The parser's header comment still names `map_providers.dart`
  (observation 107).
- **The parse on the main isolate:** QA measured the decode, the parse
  and `OverviewReferenceLines` in the test VM (JIT) under a load average
  of about 14 on 4 cores: 81 ms the first time, then 18 to 45 ms, not the
  handoff's "about 2 ms". A release build runs faster than the test VM
  and a mid-range phone slower than this host, so a hitch of a few
  frames when the overview or About first opens is possible
  (observation 106, phone check).
- **`about_catalog_source_test.dart`'s taller screen:** it still checks
  what it did, now over the whole list (QA's test shows both scopes are
  built to "Licenses").
- **The `ensureVisualUpdate` change:** covered by the full run.
- **For S04-45:** nothing in S04-17's data, parser or scene stands in its
  way (observation 109).
- **S04-43's guard and scan:** no new surface; `system_bar_scan_test.dart`,
  `system_bar_guard_test.dart` and `qa_s04_43_system_bar_test.dart` pass
  in the full run.
- **Size:** 459,512 bytes; 138,687 with `gzip -9`; `pubspec.yaml`
  declares `assets/map/`.

### Defects (round 26)

#### D04-15 The map's surface asks for tiles at Texas's start before its first fit

- **Story:** S03-8 (the surface's start), and S04-13 and S04-15 (the
  overview's), found while checking S04-46's measuring frame ("can tiles
  load for a view the user never sees?"). Not in S04-46's or S04-17's
  criteria and not caused by them: the same requests come with no card,
  where S04-46 changed nothing, and on the property map. It goes against
  D30 ("No imagery is fetched for it beyond what the camera shows") and
  S04-46's notes ("it would ask for tiles of a place the user never
  sees"), which the handoff says the measuring frame prevents.
- **Severity:** minor. About 20 tile requests at zoom 6 each time a map
  opens at a fit (from the network the first time, then from the tile
  store); offline they fail, as every request does then. Nothing is
  drawn wrong for more than one frame.
- **Steps (failing test):** `QA D04-15: with the card, the overview asks
  for tiles only at the zoom of the view it shows (D30: no imagery beyond
  what the camera shows)`
  (`app/test/features/map/overview_fit_round26_qa_test.dart`, skipped
  with the ID). Home Ranch (a boundary) and Bar B placed, Creek Place
  not; the real surface with a fake tile source; the image cache emptied;
  "All properties".
- **Expected:** every tile asked for is at the zoom of the view shown (9).
- **Actual:** 45 requests: 25 at zoom 9 and 20 at zoom 6 (tiles
  6/12-15/24-28, around Texas's center), with or without the card (the
  two "(as built)" tests); the measuring frame itself asks for none. The
  property map asks at zoom 6 too before its boundary fit (15).
- **Where:** `FlutterMapSurface.build` passes the pending fit as
  `initialCameraFit`, with `initialZoom: texasZoom` and Texas's center;
  flutter_map 8.3.2 applies `initialCameraFit` in a post-frame callback
  (`_updateAndEmitSizeIfConstraintsChanged`, then
  `_applyInitialCameraFit`), so the first frame's `TileLayer` asks for
  the Texas view. Working out the fit's center and zoom before the first
  build (the size from a `LayoutBuilder`, then `CameraFit.bounds(...)
  .fit(camera)`) and passing them as `initialCenter` and `initialZoom`,
  or leaving the tile layer out until `onMapReady`, would do. When fixed,
  unskip the test and delete its two "(as built)" twins.

### Observations (round 26; not defects)

Numbered from 104.

104. **Opened with no signal, the top marker can sit under the offline
    banner until "Show all properties"** (S04-46 AC3 and AC4; low, for
    the analyst). The first fit counts the cards laid out in the
    measuring frame; the network check (S02-4) usually answers after it,
    so the banner comes later and, as AC4 says, the camera doesn't move.
    At 1.0x on 360 x 640 dp the status cards then end 220 dp into the
    map and Dalhart's box top is at 168 dp: its disc is under the banner,
    and a tap there reaches the cards. AC5 asks the offline case only
    after "Show all properties", which fits it below them. The same
    happens when tiles start failing after the overview opens. A rule
    such as "the first time the banner shows, fit again if the camera
    hasn't moved since the last fit" would close it. QA's "(as built)"
    test pins it; step 4 of the phone steps looks for it.
105. **The measuring frame is one gray frame before the map** (S04-46
    AC3; for the phone check, as the handoff asks). The card shows over
    `mapBackgroundColor` for one frame before the surface is built.
106. **The file's first parse may be a visible hitch** (S04-17 AC6,
    overview design 10.8; low, for the phone check and the architect).
    Measured in the test VM under load: 81 ms the first time, 18 to 45 ms
    after (the decode under 1 ms; `jsonDecode` and the parse the rest).
    If the phone shows a hitch when the overview or About first opens,
    `Isolate.run` (or `compute`) for the decode and the parse would move
    it off the main isolate; the tests would then need `runAsync` or an
    override, as the developer noted.
107. **A stale comment** (S04-17; trivial, for S04-35).
    `core/map/reference_lines.dart`'s header says "The provider that reads
    the asset is in `map_providers.dart`"; it is in
    `reference_lines_provider.dart`.
108. **The generator hard-codes `version` 1** (S04-17 AC1; trivial, for
    the analyst). D13's revision only goes up, but a refreshed cut-out
    (CAD-4) writes `version` 1 again unless someone edits the generator,
    and AC1's test pins 1. The cut-out could carry the version, or the
    generator take it as an argument.
109. **For S04-45** (for the analyst and the developer). Nothing in
    S04-17's data, parser or scene stands in its way:
    - the data is clean for lines and names: each of the 254 counties is
      closed by its own lines and its label point lies inside them; the
      state's edge is closed; the label radii run from 5,400 m to
      54,700 m; the longest name is "Collingsworth" (13 characters); all
      names are ASCII; 9 pairs of counties share more than one line;
    - `OverviewReferenceLines.at` gives only `[texas]`; S04-45 needs a
      second kept list (`[counties, texas]`) chosen by the switch, so
      both stay the same objects (AC7's layer is kept by identity);
    - `SceneReferenceLine` has a color and a width but no dash; S04-45's
      `counties` line is solid (its AC3), so none is needed;
    - `MapScene` has no names yet (S04-45 AC8 adds `referenceLabels`),
      and the surface's `_referenceLayer` is where their layer would go,
      above the lines;
    - the counties' plain values are in `core/domain/`
      (`reference_data.dart`), so the names' rule can read them without
      importing `core/map/`.

### The owner's phone steps (round 26)

S04-17 AC10 (release build), with the checks this round adds for S04-46:

1. Install the release build. Have at least two properties placed far
   apart (for example one near Amarillo and one near San Antonio) and one
   not placed. Open the Map tab, then the title, "All properties".
   Expect the "Not on the map" card at the top left and every marker
   below it (S04-46). Watch the moment the overview opens: note whether a
   dark gray frame shows as a flash before the map (observation 105),
   and whether the opening hitches (observation 106).
2. With signal: tap "Show all properties". The white outline of Texas
   shows under the markers, along the Red River, the Sabine, the Gulf
   coast and the Rio Grande. Tap the marker nearest the top left: its
   sheet opens, not "Not on the map".
3. In Android's settings, set the largest text size. Back to the
   overview, "Show all properties": every marker stays below the card.
4. Airplane mode. Leave the overview and open it again. Note whether the
   offline banner appears after the map and then covers a marker
   (observation 104); tap "Show all properties": every marker below the
   card and the banner. The outline still shows on the gray background.
5. Pinch in on a part of the state's edge until the screen is less than
   about 20 miles across (about 33 km; the camera's zoom 10.5): the
   outline is gone. Pinch out a little: it is back. Pinch slowly through
   several zoom levels and note any stutter.
6. Settings, About: "State outline and county lines: U.S. Census
   Bureau, 2023 cartographic boundary files", "Retrieved Dec 5, 2026"
   and the link, which opens the Bureau's directory in the browser.
7. Record the phone, the build and what was seen at each step.

### Review of the code against CLAUDE.md and the decisions (round 26)

| Rule | Finding |
| --- | --- |
| D21 | flutter_map's types stay in `core/map/surface/`: `topPadding` becomes `EdgeInsets` only in `_fitInsets`, and the reference layer is built there; `layers_test.dart` passes. |
| D29, D30 | The overview's lines are a bundled data file drawn as a scene layer under everything else, with and without signal. D30's "no imagery beyond what the camera shows": D04-15 (pre-existing). |
| D32 | One file, each border once, the outline as the lines with one county, `maxZoom` from the file, opaque lines. |
| D33, D34 | S04-45's; the property map's scene has no reference lines. |
| D39 | The terms are in the file (`license`); `maxZoom` 10 (O51) keeps the lines under 1:500,000; About's row is built from the file and tested with it; nothing measures on the lines or works out a county from them. |
| D10 | `reference_data.dart` is pure Dart in `core/domain/`; the parser and the provider in `core/map/`; the measure in `features/map/`; no feature imports another. |
| D13, O15 | Format 1 (never shipped); no schema, stored name, `local_settings` key, route, backup or package change. |
| NFR-3 | Nothing reads the file at start-up (the developer's count). |
| Texts | Two new texts, American spelling; the spelling guards pass. |
| Offline, secrets, packages | The lines come from the app's assets; no secret; no package; `pubspec.yaml` unchanged. |
| Privacy | QA's tests use made-up properties (Home Ranch, Bar B, Creek Place, Dalhart, Amarillo). |
| Dead code | None found; a stale comment (observation 107). |
| Obvious bugs | D04-15 (outside the criteria, pre-existing); observation 104. |

### Sprint 4 (v0.4.0) status after round 26

- S04-46: **Done**. S04-17: **Done** (AC10 Needs device). D04-15 (minor)
  is outside both stories, in the surface's start; it goes to the
  analyst. Observations 104 and 106 are low (106 a phone check), 105,
  107, 108 and 109 trivial or notes.
- S04-34: Done (round 25); D04-14 (minor) is being fixed.
- S04-18, S04-33: Done (round 24). S04-40, S04-44: Done (round 23).
  S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 27: S04-47 and D04-14

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 3eab04d` ("Merge QA round 26
(S04-46, S04-17) into sprint-04"). The developer's commit is `f4265fc`,
built on `1251feb` and merged as `1fd7ba8`. `git diff beafcd5 1fd7ba8 --
app/lib` is byte for byte `git diff 1251feb f4265fc -- app/lib` (seven
files), and `1fd7ba8..3eab04d` changes nothing under `app/lib/` (QA round
26's tests and documents). QA touched no file under `app/lib/`; QA's
probes ran on a copy of `app/` in the scratchpad. A developer was building
S04-45 in its own worktree on the same machine meanwhile.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-47 A reminder tapped while a form saves, and "Discard" with photos being prepared | 4 | 4 | 0 | 0 | Done |

D04-14 (round 25) is retested and **fixed**. Two new defects, outside
S04-47's criteria and not caused by it: D04-16 (minor), a camera photo
ready after "Discard" says "The photo was added, … It's kept in the app."
on the screen under the closed form; D04-17 (minor), found in D04-14's
`deleted` branch, a sheet's delete that ends while the sheet is closing
pops the Map tab's page. Neither holds the story back (below).
Observations 110 to 114.

### Results of analyze and test (round 27)

Run from `app/` after `git reset --hard 3eab04d`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's four new test files and the two docs |
| `flutter analyze` | No issues found! (before QA's files and with them in place) |
| `flutter test` (UTC) | All tests passed: 8041 passed, 15 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took seven groups, at most two at a time (a developer was running tests on the machine too; load average 12 to 15 on 4 cores): `test/core`'s `data`, `app`, `catalog`, `platform` and `widgets` (10:32; 1843 passed, 8 skipped); `test/core/domain` and `test/core/map` (5:06; 2401 passed); `test/features/map`'s first 40 files (9:06; 674 passed); its other 41 files, `drawing/` and QA's new map file (8:00; 860 passed, 3 skipped); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (12:47; 798 passed, 2 skipped); `plan`, `properties`, `schedule` and `settings` (12:54; 968 passed); the 16 files directly in `test/`, `test/drift` and the 5 directly in `test/core` (3:20; 497 passed, 2 skipped). From 07:33 to 08:05 UTC, about 32 minutes on the clock (61:45 of group time). Without QA's files that is 8028 passed and 13 skipped: round 26's 8007 and 14, plus the developer's 21 new tests (5 unit, 11 and 5 widget), plus D04-14's test unskipped, less its deleted "(as built)" twin. `tile_store_round5_qa_test.dart` ran in the `test/core/domain` and `test/core/map` group, which passed as a whole, its "(race, as built)" test included: no flake |
| Run alone while writing | QA's four files: 5 passed and 1 skipped (D04-16), 3 passed, 3 passed, 2 passed and 1 skipped (D04-17). D04-16's and D04-17's skipped tests fail as built (run with `--run-skipped`). |

QA added 15 tests in four new files (13 run, 2 skipped for D04-16 and
D04-17). No production code, fixture or existing test was changed. The
four files are formatted with `dart format`.

- `app/test/features/log/s04_47_round27_qa_test.dart` (6 widget tests, 1
  skipped; AC1, AC4, readings 1 and 5, D04-16):
  - AC1 with the entry form pushed over the Agenda (Home, Agenda, form),
    the form changed and Save waiting for the position: the report
    reminder for Creek Place shows "Saving…", no dialog, nothing pushed,
    `lastPropertyId` and the notes unchanged; once the position comes,
    the entry is saved once with the notes, only the form closes (the
    Agenda shows), the push that opened the form completes with `true`,
    nothing is registered, and the same reminder tapped then opens
    Creek Place at once with no "Saving…" (no stale busy registration),
    Back returning to the Agenda;
  - AC1 with Save waiting for a photo being prepared (the developer's
    three wait for the position): a chore's `/log/new` tapped twice shows
    "Saving…" once, no dialog, nothing pushed; once the photo is ready the
    entry is saved once with its photo row, nothing discarded, the form
    closed to Home;
  - reading 5: a second "Attach files" held in the attachment service,
    "Discard" with the first file's deletion held: the second file comes
    back while the form is still closing and isn't put on the form; both
    files are discarded, no document or entry row (a probe without
    `_attachFiles`' `_discarding` check fails it);
  - reading 1 (as built): a pushed Agenda reminder tapped while
    "Discard" deletes the new file (held) is dropped with no message;
    the form then closes to Home and the Agenda never opens;
  - D04-16 (as built, and the skipped expected test): a camera photo
    held in preparation whose gallery copy failed; Back, "Discard"
    (the form is gone), then the photo is ready: it is discarded and no
    row is written, yet Home shows "The photo was added, but it couldn't
    be saved to the phone's gallery. It's kept in the app.".
- `app/test/features/forms/s04_47_add_property_round27_qa_test.dart` (3
  widget tests; AC2, observation 103), with `selectCurrentProperty` held
  by the selector's read-back:
  - a Home reminder for Home Ranch tapped twice while the new property is
    made current: "Saving…" once, no dialog, the form stays; then Home
    shows Creek Place, `lastPropertyId` is Creek Place's, nothing is
    registered;
  - the selection failing (a `StateError`): the error reaches the zone as
    before and there is no `go`; the form is unregistered (`_closing` is
    set in the `finally`), so `refusesPush()` is false and a pushed
    reminder then opens Property details; Back returns to the form and
    Back again closes it with no dialog; Creek Place is stored once;
  - the form disposed during the selection (the stack replaced with
    `go`): no exception; Home then shows Creek Place.
- `app/test/core/widgets/s04_47_discard_files_round27_qa_test.dart` (3
  unit tests; AC4 on real files): the real `PhotoIntake` on a
  `LocalFileStore` in a temporary folder feeds `FormPhotoList`, with the
  delivery of prepared photos held:
  - one photo on the form and two being delivered (a camera photo and a
    gallery one; 6 files on disk): `discardNew()` deletes the form's two
    files at once without waiting; each held photo's two files go when
    it is delivered; then no file is left in the app's folder, no new
    photo is on the list and no held photo got a tile, nothing is being
    prepared, and the camera photo's gallery copy (the fake saver's one
    save) stays; the photo that was on the form keeps its tile (as built,
    observation 113; this check was added after the full run, and the
    file passes alone with it);
  - a preparation failing and one delivering nothing after
    `discardNew()`: nothing thrown, no file, nothing being prepared;
  - a photo delivered after the list is disposed: its files are deleted,
    as before.
- `app/test/features/map/d04_14_retest_round27_qa_test.dart` (3 widget
  tests, 1 skipped; D04-14, D04-17), Hilltop Ranch's boundary sheet open
  when Creek Place becomes current (S04-5's route):
  - before "Edit shape": the sheet closes with no result, no edit opens
    on Creek Place's map, its boundary stays empty;
  - during "Delete boundary"'s write (held), which ends after the sheet
    has gone: Hilltop's boundary is deleted, Creek Place's map shows no
    edit and its camera doesn't move (no refit from the `deleted`
    branch);
  - D04-17 (skipped): the same write ending while the sheet is still
    closing.

### What the change did

- `core/app/form_guards.dart`: `FormGuard.busy` (optional) and
  `FormGuards.refusesPush()`, which asks the registrations newest first
  and is true at the first whose `busy` answers true; the class's doc
  comment.
- `core/widgets/discard_guard.dart`: the registration passes
  `busy: _busyToBePushedOver` (false unless mounted and `widget.busy`;
  then it calls `onBusy` and is true).
- `core/app/notifications.dart`: `openNotificationRoute` returns before
  `router.push` when `guards.refusesPush()`; Home's route unchanged.
- `features/properties/property_form_screen.dart`: Add property sets
  `_closing` after `selectCurrentProperty`, in a `finally`, then `go`;
  Edit property as before (`_closing`, then `pop` in the same frame).
- `features/log/entry_form_screen.dart`: `_discardNew` no longer awaits
  `_photos.idle`; `_addReceiptPhoto` reads the attachment service before
  its first await and, like `_attachFiles`, discards what comes back when
  `!mounted || _discarding`.
- `core/widgets/photo_list.dart`: `discardNew()` sets `_discarded` first;
  a preparation that ends afterwards is discarded, files and all, as
  after `dispose`.
- `features/map/map_screen.dart` (D04-14): `_openBoundary` keeps the
  property's id before the sheet, reads that id's boundary and starts the
  edit only while `_isCurrent(id)`.

### S04-47 A reminder tapped while a form saves, and "Discard" with photos being prepared

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (3, `entry_form_busy_reminder_test.dart`, one per route, each tapped twice): `/log/new?…` over a changed form waiting for the position ("Saving…" once, no dialog, nothing pushed, the current property unchanged; then saved once with the tapped notes, closed to Home); `/schedule?…` from Home's overdue row with the form unchanged (dropped; then Home shows "Entry saved"); `/properties/<id>` with the insert refused ("The entry couldn't be saved.", the form keeps its notes; the same reminder then pushed with no question, Back returns to the form with its notes). QA's two `QA S04-25 (observation 84, as built)` tests changed to expect this, each with a dated note. QA, widget: the form over the Agenda (only the form closes, its push gets `true`, the reminder then opens at once); Save waiting for a photo being prepared. Read: `openNotificationRoute` returns before the push when `refusesPush()`; the entry form's `onBusy` is S04-25's `_savingNotice` (once while it shows, and only while `_saving`). QA's probe (the check taken out on a copy): the developer's ten tests and QA's three that depend on it fail; `notification_discard_test.dart` passes. | PASS |
| 2 | Developer, widget (`save_busy_test.dart`, one per form in the loop, the forms taking turns with `/schedule?…` and `/properties/<id>`): each tap twice, "Saving… The form closes when it's saved." once, no dialog, nothing pushed, the current property unchanged; when the write ends the form closes once to the screen under it, unregistered, saved, and the feature form's route returns "Feeder 5". Add property (observation 103): with the selection held after the write, still registered, `/properties/<Home Ranch>` dropped with "Saving…", then Home shows Creek Place. QA, widget: a Home reminder during the selection is refused with "Saving…"; the selection failing; the form disposed during it (above). Read: the four forms pass `busy: _saving` and `onBusy` to `DiscardGuard` (S04-34 AC10), unchanged here; Edit property, the feature form, the chore editor and the practice editor set `_closing` and close in the same synchronous block. QA's probe (`_closing` set before the selection again): the developer's Add property test and QA's first two fail. | PASS |
| 3 | Developer, unit (5, `form_guards_busy_test.dart`): no form, false; a changed idle form, false and asked only `busy`; a registration with no `busy`, false and asked nothing; busy forms, true, asked newest first and stopping at the first busy one, nothing asked, discarded, unregistered or told `kept`; false once the busy form is unregistered. Widget: a chore's `/log/new` over a changed, idle form opens at once with no question, Back returns to the first form with its notes; after a failed save the push goes on (AC1's third test). `notification_discard_test.dart` is unchanged since `dd6a0dd` (S04-19) and passes, its Agenda test included; Home's route is the unchanged branch before the new check. The probe: AC1's and AC2's tests fail without the check (above). Read: `refusesPush()` never calls `ask`, `discard` or `kept`; `_busyToBePushedOver` answers false unless mounted and busy; a disposed form is unregistered in `dispose`, and QA's Agenda test shows no stale answer after the form closes. | PASS |
| 4 | Developer, widget (7, `entry_form_busy_reminder_test.dart`): new entry with a prepared photo and one held (gone before the release; the prepared copy discarded at once, the held one after; no entry, no photo row, no exception); editing (gone at once, the row's `updatedAt` and text unchanged, discarded once); a preparation failing after the close (nothing to discard); "Discard" in a Home route's "Discard 1 new photo?" (Creek Place's Home before the release, discarded once, nothing saved); a photo ready between "Discard" and the close (discarded, no tile); a receipt still being added when the form closes, and one ready between "Discard" and the close (discarded). The three named tests changed with dated notes (below). QA, unit on real files: nothing is left in the app's folder, the gallery copy stays; widget: a file from "Attach files" ready between "Discard" and the close (reading 5). "Keep editing" and "Discard" with nothing being prepared: the S03-16 AC5 and S04-19 tests, unchanged, pass. Read: `_discardNew` sets `_discarding`, then `discardNew()` on the photos and the files, no `idle`; `discardNew()` sets `_discarded` before anything else; `preparing`' `then` discards when `_disposed || _discarded`, and a failed preparation (`onError`) discards nothing and only removes the placeholders. QA's probe (`_discarded` taken out): the developer's "ready between Discard and the close" test and QA's real-file test fail. | PASS |

**The points asked about (S04-47).**

- **The busy query.** `refusesPush()` copies the registrations, walks
  them newest first and returns at the first `busy` that is true; it
  calls nothing else on a registration (the developer's unit test logs
  every call). A registration with no `busy` (a map edit, S04-33) is
  never busy.
- **A side effect in a query.** `_busyToBePushedOver` calls `onBusy` (the
  "Saving…" message) while it answers. Acceptable today: the only caller
  is `openNotificationRoute`, which drops the tap whenever it is true, so
  the message always goes with a dropped tap, and the name says it
  refuses rather than asks. It would be wrong for a caller that only
  wants to know (observation 111).
- **A stale registration** can't answer busy after its form is gone:
  `dispose` unregisters, and `_busyToBePushedOver` is false when not
  mounted. Between `_markClosing`'s `setState` and the next build the
  entry form is still registered and busy, but `_close` pops right after
  the frame that unregisters it (`endOfFrame`), with no event between.
  QA's Agenda test taps the same reminder after the save: it opens.
- **A changed, idle form** answers false and is asked nothing else; the
  reminder opens at once (the developer's AC3 test), and
  `notification_discard_test.dart`'s Agenda test is unchanged and passes.
- **Add property's window.** Read: `_closing` is set in the `finally`
  around `selectCurrentProperty` (only while mounted), then `router.go`.
  Until then `_saving` stays true, so the guard is busy and registered:
  a pushed reminder is dropped (the developer's test), a Home reminder is
  refused with "Saving…" (QA's test). If the selection throws, `_closing`
  is still set and the error goes on with no `go`, as before (QA's test):
  the form, saved, stays unregistered and Save does nothing (`_saving`
  stays set) until Back, as before S04-47. Disposed during the selection: no `setState`, the `go` runs,
  no exception (QA's test).
- **The changed existing tests** each have a dated note naming their
  observation and keep every check the criterion doesn't change:
  - `entry_form_save_waits_round22_qa_test.dart`: the two observation 84
    tests now expect the chore's reminder dropped with "Saving…", one
    form, the entry saved once and the form closed (the second checks one
    registration, then none); the observation 86 test expects the form
    gone right after "Discard", the copy discarded once after the
    release and nothing saved (the Back and typing checks went with the
    form; 10 frames for the dialog's and the route's closing). The
    file's header has a dated line. QA's two observation 85 tests are
    unchanged and pass.
  - `entry_form_photo_fixes_test.dart` (`S03-16 AC5 (D03-170): …`): the
    form closed with no Save to tap and nothing discarded before the
    release; then one discard and no rows, as before.
  - `entry_form_round13b_qa_test.dart` (`QA S03-16 AC5, S03-18 AC8
    (D03-170): …`): the form closed right after "Discard", the receipt's
    copy discarded at once and the photos' not yet; then nothing saved, 2
    photo copies and 1 file discarded, closed once, Home under it, as
    before. The Save tap and second Back went with the form.
  - `s04_34_map_round25_qa_test.dart`: D04-14's test unskipped with a
    dated note; its "(as built)" twin deleted.
  No other existing test changed (`git show --stat f4265fc`).

**The developer's readings.**

1. **A pushed reminder dropped with no message while the entry form
   discards** (`busy` is `_saving || _discarding`; `_savingNotice` speaks
   only while `_saving`). QA agrees it is acceptable: since AC4 the
   window is only the deletion of the new files (milliseconds), the form
   is closing, and "Saving…" would be wrong. Pushing would have its
   screen popped by the form's close. QA's "(as built)" test pins it;
   the analyst may want a word for it (observation 110).
2. **The registry stops at the first busy form.** Agreed: nothing can be
   pushed over a busy form now, so two busy forms can't both be open.
3. **`_close` when the form can't pop** (opened with `go`): same window
   as Add property before this story. Agreed: nothing in `lib/` opens the
   entry form with `go` (notifications push it, the launch route
   included), so it can't happen today; a story that opens it with `go`
   should follow Add property.
4. **A preparation's message after "Discard"** shows on the screen under
   the closed form (the messenger read before the wait). QA agrees for
   the failure messages ("IMG_0001.jpg couldn't be added." is true;
   observation 112), but not for the gallery copy messages, which say
   "The photo was added" and "It's kept in the app" about a photo that
   was deleted: D04-16. Both happened before S04-47 too (the message
   showed while the form waited, and stayed under it); S04-47 makes it
   the usual case.
5. **`_attachFiles`' `_discarding` check had no test.** QA's test holds
   the attachment service (not the picker) and reaches it; a probe
   without the check fails it.

**Left as asked.** Observation 103's other two points (the four forms'
fields aren't locked while busy; "Delete" in the chore and practice
editors isn't blocked while Save runs) and observation 85's frame after
the Save tap are unchanged, as the story's notes say; they stay with the
analyst.

### D04-14 retest

**Fixed.** QA's `QA S04-34 D04-14: when Creek Place becomes current while
"Edit shape" reads Hilltop Ranch's boundary, no edit opens on Creek
Place's map` (`s04_34_map_round25_qa_test.dart`) is unskipped with no
other change than the skip and a dated note, and passes; its "(as built)"
twin is deleted. QA's probe (`_isCurrent(propertyId)` put back to
`mounted` on the copy) fails it. Read: `_openBoundary` keeps
`propertyId` before `showBoundarySheet`, passes it to the sheet and to
`getBoundary`, and goes on to `_startEdit` only while `_isCurrent(id)`
(mounted and still that property), D04-13's pattern. QA's new test: a
switch while the sheet is open closes it with no result and no edit.

**The `deleted` branch** (`setState(() => _refitWithoutBoundary = true)`,
no property check): it can't refit another property's map. A switch pops
the sheet in a post-frame callback, so `showBoundarySheet` completes with
null and the branch isn't reached; QA's test with "Delete boundary"'s
write held across the switch shows no refit and no edit on Creek Place,
and Hilltop's boundary deleted. But when the write ends while the
popped sheet is still closing (it is still mounted for its exit
animation), the sheet's own `Navigator.of(context).pop(…deleted)` pops
the Map tab's page instead: D04-17, a sheet defect rather than
`_openBoundary`'s, so it doesn't reopen D04-14.

### S04-43's guard and scan (round 27)

No new surface: no page, sheet, dialog or route is added (the handoff
says so, and the diff adds none). `system_bar_scan_test.dart`, the
guard's views and QA's every-control test passed in the full run, and
so did `layers_test.dart` and the two American spelling tests.

### Defects (round 27)

#### D04-16 A camera photo ready after "Discard" says it was added and kept in the app

- **Story:** S03-15 AC16 (the gallery copy messages) with S03-16 AC5
  ("Discard"), found while checking S04-47 AC4 and the developer's
  reading 4. Not in S04-47's criteria and not caused by it: before
  S04-47 the same message showed while the form waited after "Discard"
  and stayed on the screen under it; S04-47 makes it the usual case,
  shown after the form has gone. It is D04-11's kind of message (S04-36
  AC4, S04-39 AC1: no message says photos were added when none was
  stored).
- **Severity:** minor. Only for a camera photo still being prepared at
  "Discard" whose gallery copy is refused (storage access off) or fails;
  the photo is gone from both the app and the gallery, while the message
  says it was added and kept in the app.
- **Steps (failing test):** `QA S04-47 D04-16: a camera photo ready
  after "Discard" closed the form is deleted, and no message says it was
  added or kept in the app`
  (`app/test/features/log/s04_47_round27_qa_test.dart`, skipped with the
  ID). A new entry; "Add photos", "Take photo", the photo held in
  preparation with its gallery copy failed; Back, "Discard 1 new
  photo?", "Discard" (the form closes); the photo is then ready.
- **Expected:** the photo is deleted, nothing is written, and no message
  says it was added or kept in the app.
- **Actual:** the photo is deleted and nothing is written, but Home shows
  "The photo was added, but it couldn't be saved to the phone's gallery.
  It's kept in the app." (the "(as built)" test); with storage access
  off it would be `galleryRefusedMessage`, "The photo was added, but it
  wasn't saved …".
- **Where:** `addPhotos` (`core/widgets/add_photos_sheet.dart`) shows
  `notices.take(result, …, aboutStoredPhotos: first.aboutStoredPhotos)`;
  the entry form's `_addPhotos` passes no `onPrepared`, so
  `aboutStoredPhotos` is true even after "Discard". An `onPrepared` that
  answers `PreparedOutcome.notStored(const [])` once the form's new
  photos were discarded (or it has gone), as S04-36 and S04-39 do for the
  feature sheet, would do. When fixed, unskip the test and delete its
  "(as built)" twin.

#### D04-17 A sheet's delete that ends while the sheet is closing pops the Map tab's page

- **Story:** S03-12 AC7 ("Delete boundary") and S04-34 AC4 (the delete
  through `writeSucceeded`); the same code is in the feature sheet's
  "Delete" (S03-11, S04-34 AC7). Found in D04-14's retest, checking the
  `deleted` branch. Not in S04-47's criteria and not caused by it or by
  D04-14's fix.
- **Severity:** minor. It needs another property to become current (a
  tapped Home reminder for it, as S04-5's route does) while the delete's
  local write runs, with the write ending within the sheet's closing
  animation (about a quarter of a second). Then a debug build stops on
  go_router's assertion "You have popped the last page off of the
  stack"; what a release build shows was not checked (the Map tab's
  navigator is left with no page).
- **Steps (failing test):** `QA D04-14 (the deleted branch): the same,
  with the write ending while the sheet is still closing: no exception,
  the Map tab stays on Creek Place's map, and no edit opens`
  (`app/test/features/map/d04_14_retest_round27_qa_test.dart`, skipped
  with the ID). Hilltop Ranch (a boundary) current on the Map tab, Creek
  Place too; the boundary's sheet, "Delete boundary", "Delete" with
  `clearBoundary` held; Creek Place made current; 50 ms into the sheet's
  closing, the write ends.
- **Expected:** no exception; the Map tab stays on Creek Place's map, no
  edit opens, Hilltop's boundary is deleted.
- **Actual:** `'package:go_router/src/delegate.dart': Failed assertion:
  … 'currentConfiguration.isNotEmpty'` ("You have popped the last page
  off of the stack"), then `'!_debugLocked'`.
- **Where:** `boundary_sheet.dart`, `_delete`: `if (mounted)
  Navigator.of(context).pop(BoundarySheetResult.deleted);`. The map's
  `didUpdateWidget` has already popped the sheet's route
  (`popUntil(route.settings is Page)`), but the sheet stays mounted for
  its exit animation, and `pop` pops the navigator's top route, now the
  Map tab's page. `feature_sheet.dart`'s `_delete` ends the same way
  (`if (mounted) Navigator.of(context).pop();`, read, not run). Popping
  only while the sheet's route is current (`ModalRoute.of(context)
  ?.isCurrent == true`) would do. When fixed, unskip the test.

### Observations (round 27; not defects)

Numbered from 110.

110. **A pushed reminder tapped while the entry form discards is dropped
    with no message** (S04-47, the developer's reading 1; low, for the
    analyst). The window is the deletion of the new files after
    "Discard" (milliseconds since AC4); the form then closes, and the
    user taps the reminder again. QA agrees with dropping it; whether it
    needs a word is the analyst's. QA's "(as built)" test pins it.
111. **The busy query shows "Saving…" while it answers** (S04-47; trivial,
    for the architect or S04-35). `refusesPush()` calls each busy form's
    `onBusy` through `_busyToBePushedOver`. Right for its one caller,
    which always drops the tap then; a later caller that only wants to
    know (sync, a link from outside the app) would show "Saving…" with
    nothing dropped. A pure `isBusy` and a separate "say why" would keep
    the two apart.
112. **A preparation's failure message shows after "Discard"** (S04-47,
    the developer's reading 4; low, for the analyst). "IMG_0001.jpg
    couldn't be added." (and S03-14 AC9's skip message) for a photo of a
    form already discarded shows on the screen under it. True, but about
    a form the user left; before S04-47 it showed while the form waited.
    D04-16 is the false message of the same kind.
113. **A photo already on the form keeps its tile after "Discard" until
    the form closes** (S03-16 AC5; trivial). `discardNew()` empties the
    new photos and deletes their files but leaves `items`, so while the
    new files are deleted the tile points at a deleted file. Since AC4
    that is milliseconds and the form closes; nothing is written. QA's
    unit test pins it.
114. **Add property's error path is as before** (S04-47 AC2; trivial).
    If making the new property current throws after the write, the
    error reaches the zone, the form stays (saved, unregistered; Save
    does nothing) and Back closes it with no question, as before S04-47. Only a
    failed settings write could do it.

### The owner's phone steps (round 27)

S04-47 has no `[manual]` criterion; these are optional, on the release
build.

1. On a new entry, "Add photos", "Choose from gallery" and pick about 10
   large photos. While they show as being prepared, Back, then "Discard"
   in "Discard 10 new photos?". Expect the form to close at once (not
   after the photos are ready) and the screen under it to show. A message
   afterwards should only say that a photo couldn't be added, if one
   couldn't.
2. With storage access for the app off in Android's settings, on a new
   entry, "Add photos", "Take photo"; right after taking it, Back,
   "Discard". Note any message saying the photo was added (D04-16).
3. Record the phone, the build and what was seen.

### Review of the code against CLAUDE.md and the decisions (round 27)

| Rule | Finding |
| --- | --- |
| D31 | The registry still holds only forms with a change or a Save waiting; the new query asks nothing of the user and drops nothing a form holds; a changed, idle form is pushed over as S04-19 AC5 says. |
| D03-170 | Once "Discard" is chosen, Save stays refused (`_discarding`), nothing is written, and every new copy is deleted (now without waiting). |
| NFR-15 | No new validation; the dropped tap is advice ("Saving…"), not a block on any save. |
| D10 | `form_guards.dart` in `core/app/`, the guard in `core/widgets/`; no feature imports another (`layers_test.dart` passes). |
| D6, O15 | No schema, stored name, route, text, backup or package change. |
| Offline, secrets, packages | Nothing needs the network; no secret; `pubspec.yaml` unchanged. |
| Privacy | QA's tests use made-up properties (Home Ranch, Hilltop Ranch, Creek Place). |
| Dead code | None found. |
| Obvious bugs | D04-16 and D04-17 (outside the criteria, pre-existing). |

### Sprint 4 (v0.4.0) status after round 27

- S04-47: **Done**. D04-14 (round 25): **fixed** (retested). D04-16 and
  D04-17 (minor) are outside S04-47 and go to the analyst. Observations
  110 and 112 are low, 111, 113 and 114 trivial or notes.
- S04-46: Done; S04-17: Done (AC10 Needs device) (round 26). D04-15
  (minor) is with the analyst.
- S04-34: Done (round 25).
- S04-18, S04-33: Done (round 24). S04-40, S04-44: Done (round 23).
  S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 28: S04-45

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 1fe0a98` ("Merge S04-45 into
sprint-04"). The developer's commit is `bd06de3`, built on `1fd7ba8` and
merged as `1fe0a98`. `git diff 1fd7ba8 1fe0a98 -- app/lib` is byte for
byte `git diff 1fd7ba8 bd06de3 -- app/lib` (13 files, 853 lines added and
42 removed); the merge's first parent adds QA rounds 26 and 27 (tests and
documents only). QA touched no file under `app/lib/`; QA's mutation
probes ran on a copy of `app/` in the scratchpad. No developer was
running; the analyst was triaging earlier observations in the sprint file.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-45 County lines and names | 12 | 11 | 0 | 1 (AC12) | Done |

No defect. Observations 115 to 119. QA fixed one of its own round 27
tests, which failed once under load (observation 119).

### Results of analyze and test (round 28)

Run from `app/` after `git reset --hard 1fe0a98`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's two new test files, QA's fix to one round 27 test file and the two docs |
| `flutter analyze` | No issues found! (before QA's files and with them in place) |
| `flutter test` (UTC) | All tests passed: 8108 passed, 15 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took seven groups, at most two at a time (load average 7 to 10 on 4 cores; no developer running): `test/core/domain` and `test/core/map` (2:55; 2427 passed); `test/core`'s `data`, `app`, `catalog`, `platform` and `widgets` (5:01; 1850 passed, 8 skipped; a first run at 5:26 had one failure, QA's own round 27 test `QA S04-47 AC4: a photo delivered after the list is disposed is deleted as before`, which passed alone three times; QA fixed its wait (observation 119) and the group's rerun passed whole); `test/features/map`'s first 42 files (5:45; 692 passed, 1 skipped); its other 42 and `drawing/` (7:02; 880 passed, 2 skipped; `map_icons_screen_test.dart`'s 22 tests ran in both map groups, because QA's new map file was added between the two listings, and are counted once); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (9:24; 798 passed, 2 skipped); `plan`, `properties`, `schedule` and `settings` (8:40; 968 passed); the 16 files directly in `test/`, `test/drift` and the 5 directly in `test/core` (2:09; 502 passed, 2 skipped); QA's two new files (0:08; 13 passed). From 08:11 to 08:41 UTC, about 30 minutes on the clock (41:23 of group time). Without QA's files that is 8095 passed and 15 skipped: round 27's 8041 and 15 plus the developer's 54 new tests (50 in four files, and 4 views of the new S04-43 guard row). `tile_store_round5_qa_test.dart` ran in the `test/core/domain` and `test/core/map` group, which passed as a whole, its "(race, as built)" test included: no flake |
| Run alone while writing | QA's two files: 7 passed (unit, under 1 second) and 6 passed (widget, 7 seconds). |

QA added 13 tests in two new files and changed one QA round 27 test. No
production code, fixture or other existing test was changed. The new
files are formatted with `dart format` (the changed one was already).

- `app/test/core/domain/map/county_names_round28_qa_test.dart` (7 unit
  tests; AC4 to AC6):
  - the step order is by rings: with a marker's box covering the label
    point and one step up and down (but not one step left, nor two steps
    up), the name goes one step left (12 dp), not two up; mirrored, one
    step right; boxes built in world dp, so the edges are exact;
  - a box that only touches the name's place doesn't cover it (the
    strict overlap);
  - every move is a whole number of 12 dp steps along one axis (3 seeds,
    120 properties on random label points, zooms 7.5 to 10);
  - 24 seeded sets of 1 to 200 properties, spread over Texas or stacked
    on random counties' label points, grouped as the overview groups
    them, at every half level from 5 to `maxZoom` and at text scales
    0.85, 1, 1.3, 1.7 and 2: no name over a marker's drawn box or another
    name, each inside its circle, the same output twice and for the
    markers in reverse order, never more names than with no markers
    (148,428 names checked, 12,153 of them moved off their label point);
  - the design's "the real zoom is never below the one the rule used"
    (10.7): with the camera 0.25 and 0.49 levels deeper than the grouping
    zoom, each name drawn at its point in a box of the same dp still
    clears every marker as drawn and every other name, and stays inside
    its (larger) circle (12 seeds, 1x and 2x; 54,476 names checked);
  - a smaller text size never gives fewer names: 0.85x gives at least
    1x's names, and every name that fits at a larger scale fits at each
    smaller one.
- `app/test/features/map/county_lines_round28_qa_test.dart` (6 widget
  tests; AC1, AC2, AC9, AC10, design 10.8):
  - AC2, a save that fails (an `Exception` and a `StateError`, through a
    refusing `MapLayersStore`): "The change couldn't be saved." shows over
    the sheet (S04-34 AC7's check), the switch shows off again, nothing
    is stored and the map keeps only `texas`; the switch can be tried
    again; with "true" stored, turning it off and failing shows it on and
    keeps the lines and the same names;
  - AC1 and AC10, the file still being read (a `Completer` that hasn't
    completed): no "Map layers" button, no lines or names and no call to
    the rule, whatever the setting; once read, the button, `counties` then
    `texas`, the names, and one call at the grouping zoom;
  - AC9 and design 10.8 on the real surface (flutter_map, offline), the
    switch on, a counting rule: a pinch of 9 frames from 8.05 to 8.45,
    panning each frame, calls the rule no more and keeps the reference
    layer's and the names' layer's widgets (the same objects, so
    flutter_map neither builds nor projects them again; 673 + 123
    polylines); crossing to 8.5 calls it once, builds a new names' layer
    and keeps the lines' layer; frames within 8.5 to 8.9 call nothing;
    past `maxZoom` (10.6) both layers go with no call; back at 10.2 one
    call and the lines' layer made once, then kept at 10.4;
  - the button column four high on a short map: 640 x 360 dp at 2.0x in
    Roboto, offline, one property not placed, the switch on, on the real
    surface: the map is 224 dp tall; the four buttons are 48 dp, inside
    the map, clear of each other and of the status cards (which end at
    x 520; the buttons are at x 528 and 584); "Map layers" opens its
    sheet with no exception, the switch shows on and turns off ("false"
    stored), and the sheet closes.
- `app/test/core/widgets/s04_47_discard_files_round27_qa_test.dart`
  (changed): `QA S04-47 AC4: a photo delivered after the list is disposed
  is deleted as before` waited 20 event-loop turns for two real file
  deletions; under load in the full run it once found both files still
  there. It now waits up to 2 seconds for them, with a dated note
  (observation 119). Its three tests pass alone, before and after.

**Mutation probes** (each on the scratch copy of `app/`, the file restored
after):

| Mutation | Caught by |
| --- | --- |
| Steps tried direction by direction (every step up first, then down, left, right) | QA's two ring tests; the developer's order test |
| A moved name not checked against the markers | QA's ring tests, random probe and deeper-camera probe |
| A move allowed to leave the circle past three steps | QA's random probe and deeper-camera probe |
| The surface's names' layer built on every build | the developer's surface test (not QA's pinch test: within a half level nothing rebuilds the surface, which is the point) |
| The overview calling the rule on every build | the developer's AC9 test (selecting a marker rebuilds the overview); not QA's pinch test, for the same reason |
| A failed save leaving the switch where it was turned | QA's three failed-save tests |
| "Map layers" shown before the file is read | QA's waiting test |

### What the change did

- `core/domain/map/county_names.dart` (new, pure): the names' constants,
  `WorldBox`, `overviewMarkerDrawnBox` and `overviewMarkerBoxes`,
  `countyNameBoxSize`, `metersPerDp`, `overviewWorldPoint`, `CountyName`,
  the `CountyNamesRule` typedef and `placeCountyNames`.
- `core/map/county_name_label.dart` (new): the names' drawn style and
  `CountyNameLabel` (an outline `Text` under a white `Text`, no pill).
- `core/map/map_scene.dart`: `SceneReferenceLabel` (`==` and `hashCode`)
  and `MapScene.referenceLabels`, carried by every copying method and by
  `buildOverviewScene`.
- `core/map/reference_lines.dart`: `countiesLineId`, `countyLineColor`,
  `countyLineWidth`, the lazily made `counties` line, `at(...,
  countyLines:)` with two fixed lists, and `shownAt`.
- `core/map/reference_lines_provider.dart`: `countyNamesRuleProvider` (the
  AC9 seam).
- `core/map/surface/flutter_map_surface.dart`: the names' layer
  (`reference-labels-layer`: `IgnorePointer`, `ExcludeSemantics`, a
  `MarkerLayer` of centered markers the size of the rule's box, each name
  in an unbounded `OverflowBox`), straight after the reference layer,
  kept while the names are the same objects and the text scale is the
  same.
- `core/data/map_layers_store.dart` (new), `SettingKeys.mapCountyLines`,
  `mapLayersStoreProvider` and `countyLinesProvider`.
- `features/map/map_layers_sheet.dart` (new): the texts, the sheet and its
  switch; `map_buttons.dart`: `more`; `overview_map.dart`: the grouping
  split from the scene, `_countyNames` (cached by file, zoom, text scale
  and the markers' boxes by value), the button only with the file read.

### S04-45 County lines and names

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (`county_lines_test.dart`): the fourth button (48 dp, tooltip "Map layers", `Icons.layers`, under "Show all properties" in the same column); the sheet's title, switch and line; off on a fresh install, opening it stores nothing; no button on a property's map with "true" stored (O44); `androidTapTargetGuideline` and `textContrastGuideline` in the light and the dark theme, off and on; 320 dp at 2.0x in Roboto with no exception and the switch turned. S04-43's guard row (`system_bar_surfaces.dart`, scan key `sheet features/map/map_layers_sheet.dart showMapLayersSheet`, `shows` the sheet's `SwitchListTile` "County lines and names"): its 4 views in `system_bar_guard_test.dart` and `system_bar_scan_test.dart` pass in the full run. QA, widget: the button hidden while the file is still being read (not only when it can't be); on 640 x 360 dp at 2.0x, offline, with the card and the switch on, the four buttons clear of each other and the cards and the sheet opening with no overflow (the fourth button wraps beside "Show all properties" there, observation 117). | PASS |
| 2 | Developer, unit (7, `map_layers_store_test.dart`): the key; no row off; "true" and "false" stored and read; only "true" on (anything else, or a removed row, off); watching, once per change; read again after the database is closed and opened; `local_settings` is `TableScope.local` and not shared, and the key is named only in `SettingKeys`; not in `clearedByRestore`, and `DeviceIdentity.renew` (what a restore and Android's backup run) keeps it. Widget: on, off, on stored as text, and after a restart on the same database the lines, names and switch are on; "false" and "on" read as off. QA, widget: a failed save shows "The change couldn't be saved." over the sheet and the stored value again, both ways. Read: `clearedByRestore` holds the four phone facts only; nothing deletes `map.` keys by prefix (only `map.filters.<id>` is built from a prefix). | PASS |
| 3 | Developer, widget (fake surface, with and without signal): `counties` (673 runs, `0xFFBDBDBD`, opaque, 1 dp) before the same `texas`, at once behind the sheet with no camera move; the same objects after a regroup; none at 10.5, back at 10.4; off, `texas` alone. Real surface, offline: 673 + 123 polylines in the `IgnorePointer` reference layer, county lines first, white 1.5 dp last; turning the switch moves no camera, asks for no tile and makes no network check. QA, widget, real surface: the lines' layer kept through a pinch and a regroup, gone past `maxZoom`. Read: the `counties` line is a `late final` made the first time the option shows it; the lists `[texas]` and `[counties, texas]` are fixed. | PASS |
| 4 | Developer, unit (`county_names_test.dart`): the constants; none past `maxZoom` (and a given `maxZoom` obeyed); the fit at half the diagonal ± 0.001 dp at zooms 6, 8 and 10 and at 1.3x; the radius by latitude; `metersPerDp`; the counts pinned to design 10.7's three rows (1x: 0, 0, 1, 4, 61, 171, 238, 246, 253, 254, 254 from 5 to 10, so 1, 61, 238 and 254 at 6, 7, 8 and 10, the handoff recording no difference); 1.3x and 2x never more at any half level, fewer at 7 and 8; file order; each box inside its circle; the imports (`dart:math`, `characters`, `core/domain/map/` only). QA read the file: no Flutter, no `core/map/`, no clock; `layers_test.dart` passes. QA, unit: 0.85x and 1.7x (Android 14's nonlinear 200% for 11 sp) between their neighbors, and every name that fits at a scale fits at each smaller one. | PASS |
| 5 | Developer, unit: no two names' boxes overlap at 11 half levels × 3 scales (over 2,000 names). QA, unit: the same with 1 to 200 markers at 5 scales and with the camera up to 0.49 levels deeper. | PASS |
| 6 | Developer, unit: the drawn marker box (96 × 56 dp, 16 dp above and 40 below the point); the name on its point when clear; a marker on the point moves it up 24 dp; up, down, left, right blocked in turn; the circle's reach ± 0.01 dp; no clear place, no name; 4 seeds × 6 zooms × 3 scales with 60 properties: no overlap, inside the circle, the same output twice, some names moved. QA, unit: the ring order (one step left or right before two up), touching isn't covering, every move a whole number of steps on one axis, 24 more seeds at every half level and 5 scales, the output independent of the markers' order, and the deeper camera. | PASS |
| 7 | Developer, widget (`county_names_surface_test.dart`, 2): all 254 names in `CountyNameLabel` under `MaterialApp` with the SDK's Roboto loaded and checked as the font, at 1.0x and 1.3x: each measured width at most the rule's. QA's probe (not kept; the fonts are this host's): with Roboto the worst is "Comanche", 0.893 of the rule's width (52.9 of 59.2 dp), the same at 1, 1.3 and 2x, and every name stays inside its box even with the 3 dp outline's 1.5 dp each side; Android's "Bold text" (Roboto Bold through `MediaQuery.boldText`) gives 0.892. Wider fonts: observation 115. | PASS |
| 8 | Developer, unit: `SceneReferenceLabel` equal by text and point; default empty and unmodifiable; `buildOverviewScene`; `withMyLocation`, `withMovingPoint`, `hiding` and `withSketch` carry the names. Widget, real surface: layer order (tiles, reference lines, names, then markers and points); `IgnorePointer`; no semantics node for a name while a marker's label has one; a tap on a name is the map's tap; each name's center within 1 dp of its point at zoom 8; the style (11 sp, a white fill over a stroke of `countyNameOutlineColor`, `0xFF212121`, 3 dp wide, and no pill; the weight, `FontWeight.w500`, read in review); at 1.0x and 2.0x no paragraph exceeds its line or is narrower than its text; the layer kept for the same name objects and rebuilt for others; none with no names; the fake surface records the names. QA agrees with the reading of "part of `==`" (`MapScene` has no `==`; each name is equal by value, and the surface keeps its layer by identity, as S04-17 does). | PASS |
| 9 | Developer, widget (counting seam): none while the fit is past `maxZoom`; 1 at zoom 8; panning, 8.2, 8.49, a selection and a rename add none; 8.5, 10 and a moved property one each; 10.5 none; off none, on one; a text size change one more. The drawn names equal the rule's for the scene's markers. QA, widget, real surface: a 9-frame pinch within a half level calls nothing and rebuilds neither layer; a regroup calls once; nothing before the file is read. Read: `_onCamera` calls `setState` only when the half level changes; `_countyNames` compares the file, zoom, text scale and the markers' boxes (`listEquals` on `WorldBox ==`) and is skipped with the option off. | PASS |
| 10 | Developer, widget: a file that can't be read, with "true" stored: no lines, no names, no button, the markers and "Show all properties", no exception. QA, widget: the same while the file is still being read, then the button and lines once it is. | PASS |
| 11 | Developer, unit: `buildMapScene` has neither. Widget: the property's map with "true" stored has no lines or names at 6, 8 and 12, before and after a visit to the overview with them on. Read: `buildMapScene` and `map_screen.dart` are unchanged; the existing scene and surface tests pass unchanged (full run; `git show --stat bd06de3` changes no existing test). | PASS |
| 12 | The owner's phone with a release or profile build: not done. The developer's seven steps, with QA's additions, below. | Needs device |

**The points asked about (S04-45).**

- **The rule is pure.** It imports `dart:math`, `characters` and three
  files of `core/domain/map/`; no Flutter, no `core/map/`, no clock. The
  developer's import test and `layers_test.dart` hold it.
- **Each box inside its circle, no overlaps, the step order.** The
  developer's tests and QA's probes above. QA read the loop: for each
  distance (one step, then two, …) it tries up, down, left and right,
  skips a place whose box leaves the circle and ends when none of the
  four fits; the first clear place wins. So a nearer place in any
  direction beats a farther one up, as the handoff's reading says; QA's
  two ring tests pin that (a direction-major loop fails them).
- **The counts.** Design 10.7's three rows exactly; pinned.
- **The width estimate.** With Roboto the margin is 10.7% at the worst
  name and enough for the outline; a wider font is observation 115 and a
  phone step.
- **The text scale** is `MediaQuery.textScalerOf(context).scale(11) / 11`
  in both the overview and the surface, so the rule's box, the marker's
  size and the drawn text use the same nonlinear scale on Android 14.
- **When the rule runs.** Only from `_countyNames`, during the overview's
  build, which happens on a regroup (`_onCamera`'s `setState`), a data,
  selection, card or text-size change; it returns the cached names unless
  the file, the zoom, the text scale or the markers' boxes differ. Never
  with the option off, before the file is read, or past `maxZoom` (each
  tested). A pinch within a half level doesn't rebuild the overview at
  all (QA's real-surface test).
- **The scene and the surface.** Names under the markers and out of the
  screen reader's tree: QA agrees for NFR-10's direction (observation
  118). The `counties` line: 1 dp, opaque, listed first, under the
  `IgnorePointer` layer.
- **The switch.** Under "Map layers", off on a fresh install,
  `map.countyLines`, no row off, kept by a restore, in no synced table, a
  failed save put back with the message over the sheet (QA's tests), the
  button hidden until the file is read and when it can't be, none on a
  property's map; the guidelines and 320 dp at 2.0x pass.
- **Performance.** The rule: QA measured a median of 0.04, 0.11 and
  0.06 ms a call at zooms 6, 8 and 10 with no markers (60 calls each, in
  the test VM, under load; the first calls, before the VM warms up, up to
  3.4 ms), as the developer's 0.05 to 0.17 ms. The county lines are projected when the switch first shows
  them, and again only when it turns or `maxZoom` is crossed; a pinch
  neither re-projects nor re-runs the rule (QA's test). The first
  switch-on frame: observation 116.
- **Four buttons high.** On 640 x 360 dp at 2.0x the column wraps, clear
  of the cards; S04-46's fit and card tests (`overview_fit_cards_test.dart`,
  `not_on_map_round21_qa_test.dart`, `overview_fit_round26_qa_test.dart`)
  pass in the full run with the fourth button (observation 117).
- **S04-43's guard row** names the switch; the scan and the guard's views
  pass.

### Defects (round 28)

None.

### Observations (round 28; not defects)

Numbered from 115.

115. **A wider phone font could draw a name past its box** (S04-45 AC7;
    low, phone check, for the architect if seen). AC7 holds with the
    SDK's Roboto, the app's font: at most 0.893 of the rule's width
    ("Comanche"; "Camp" has the least room, 4.7 dp at 1x), and with the
    outline's 1.5 dp each side every name stays inside its box. QA's
    probe with this host's fonts in the same label, at 1, 1.3 and 2x:
    Liberation Sans (Arial's widths) 0.899; Inter Medium 0.959, with
    the outlines of "Camp" and "Comanche" up to 1 dp past their boxes at
    1x; DejaVu Sans 0.990; DejaVu Sans Bold, a wide bold face, 1.091,
    with 35 of the 254 names wider than their boxes. Android's "Bold
    text" doesn't matter (Roboto Bold measures 0.892). A name is never
    cut (the `OverflowBox`), but one drawn past its box can touch a
    neighbor's name or a marker. Whether Flutter follows a maker's own
    system font (Samsung's "Font style") is for the phone; if it does
    and names touch, measuring each name once with a `TextPainter` in the
    overview and giving the rule the widths (it stays pure) would remove
    the estimate.
116. **The first switch-on frame, and each new whole zoom level, may
    hitch** (S04-45, overview design 10.8; low, phone check). QA timed
    frames on the real surface in the test VM (JIT, with another test
    group running), the state view at zoom 5.5, offline: the frame after
    the switch first turns on took 85 to 89 ms (the `counties` line made,
    then 13,101 more points converted and projected), later switch-ons 29
    to 44 ms; a frame that reaches a new whole zoom level (flutter_map
    thins every line once per level) 36 to 83 ms with the switch on and
    30 to 53 ms with it off. The frames between are cheap (QA's pinch
    test: nothing is built again within a half level). A release build
    runs faster than the test VM and a mid-range phone slower than this
    host, so one or two dropped frames at those moments are possible;
    the design names the fix if the phone shows it (a coarser cut or the
    layer's `simplificationTolerance`). Phone steps 1 and 2.
117. **On a short map the fourth button sits beside "Show all
    properties", not under it** (S04-45 AC1; trivial, for the analyst).
    On 640 x 360 dp at 2.0x the map is 224 dp tall, so `MapButtons`'
    `Wrap` (D03-111) makes two runs: "Zoom in", "Zoom out" and "Show all
    properties" at x 528, and "Map layers" at x 584, level with "Show
    all properties" at the bottom right. All four are clear of each
    other and of the status cards, and the sheet opens (QA's test). AC1's
    "under" holds where the column fits (the developer's test). The
    comment in `MapButtons` says the buttons "wrap into a second column
    to its left"; the extra button goes to the right of the moved
    column.
118. **The names stay out of the screen reader's tree** (S04-45 AC8;
    note). QA agrees: NFR-10 asks for labels on what a user reads and
    acts on, the overview is for its markers, and each marker's sheet
    says the county from the property's record ("Llano County · 1,250
    acres", S04-15). A TalkBack user who turns the switch on hears no
    change on the map; the switch's line says what it adds.
119. **QA's round 27 test waited too few turns for real file deletions**
    (QA round 27; trivial, fixed by QA). `QA S04-47 AC4: a photo
    delivered after the list is disposed is deleted as before` failed
    once in the full run's `test/core` group, under load, with both
    files still on disk; alone it passed three times. It deletes real
    files and waited `pumpEventQueue()` (20 turns); it now waits up to 2
    seconds for them, with a dated note. Not S04-45's.

### The owner's phone steps (round 28)

S04-45 AC12, on a release or profile build. The developer's seven steps
(the handoff), with QA's additions:

1. The developer's step 1. Then, before turning the switch on, open the
   performance overlay (step 2's) and watch the frame that follows
   turning it on, with the state view behind the sheet: note any hitch
   (observation 116).
2. to 7. The developer's steps 2 to 7, with these checks:
   - step 3: in both themes, the names read over imagery (green and
     brown land, a lake, a city) and on the gray background in
     airplane mode;
   - step 4: also at the largest text size (Android's settings), where
     fewer names show and they are larger; a name beside a marker still
     doesn't touch it or its label.
8. If the phone lets you choose a system font (for example Samsung's
   "Font style"), choose a wide one, restart the app, and at about zoom 8
   (names in most counties) look for two names, or a name and a marker,
   touching (observation 115). Note whether the names change font at
   all.
9. Turn the phone sideways with the largest text size: the overview's
   four buttons, the "Not on the map" card (with a property not placed)
   and "Map layers" fit with nothing cut off (observation 117).
10. Record the phone, the build, the text size, the font and what was
    seen at each step.

### Review of the code against CLAUDE.md and the decisions (round 28)

| Rule | Finding |
| --- | --- |
| D21 | flutter_map's types stay in `core/map/surface/`: `CountyNameLabel` is plain Flutter in `core/map/`; the names' `MarkerLayer` and `OverflowBox` are built in the surface; `layers_test.dart` passes. |
| D29, D33 | The scene carries each name and its point; the surface draws it centered there and never places, moves or drops one (flutter_map's off-screen culling only skips drawing). The rule is one pure function of the zoom, the text scale and the markers' boxes. |
| D32 | `counties` is solid, opaque, 1 dp, one line of 673 runs, drawn under the outline. |
| D34, O43, O44 | `local_settings`, `map.countyLines`, off by default, local and never synced, kept by a restore; the overview only. |
| D39, O51, O52 | Nothing reads a county from the lines; lines and names hide past `maxZoom` 10. |
| D10 | The setting in `core/data/`, the seam in `core/map/`, the sheet in `features/map/`; no feature imports another. |
| D13, O15 | No schema, stored name, route, backup or package change; one `local_settings` key. |
| NFR-2 | The file is in the app; turning the switch makes no request (developer's test). |
| NFR-5, NFR-10 | Contrast and tap targets pass in both themes; 320 dp at 2.0x fits; names out of the semantics tree (observation 118); the names' readability on imagery is a phone step. |
| NFR-15 | No new validation; a failed save is reported, not blocked. |
| Texts | Three texts, American spelling; the spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; no secret; `pubspec.yaml` and `pubspec.lock` unchanged. |
| Privacy | QA's tests use made-up properties (Home Ranch, Bar B, Dalhart, Amarillo). |
| Dead code | None found. |
| Obvious bugs | None found. |

### Sprint 4 (v0.4.0) status after round 28

- S04-45: **Done** (AC12 Needs device). Observations 115 and 116 are low
  (phone checks), 117 to 119 trivial or notes (119 fixed by QA).
- S04-47: Done (round 27). D04-14: fixed. D04-16 and D04-17 (minor) are
  with the analyst.
- S04-46: Done; S04-17: Done (AC10 Needs device) (round 26). D04-15
  (minor) is with the analyst.
- S04-34: Done (round 25).
- S04-18, S04-33: Done (round 24). S04-40, S04-44: Done (round 23).
  S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 29: S04-48, S04-49, D04-16 and D04-17

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard ea0714b` ("Merge S04-48 and S04-49
into sprint-04"). The developer's commit is `6e8c2da`, built on `573e27c`
and merged as `ea0714b`. `git diff 573e27c ea0714b -- app/lib` is byte for
byte `git diff 573e27c 6e8c2da -- app/lib` (six files); the merge's first
parent, `8ab8e53`, adds QA round 28 (tests and documents only). QA
touched no file under `app/lib/`; QA's mutation probes ran on a copy of
`app/` in the scratchpad. A developer was building S04-50
(`overview_map.dart`) in its own worktree on the same machine meanwhile.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-48 A practice chore counts toward the last notification only while its practice applies | 5 | 5 | 0 | 0 | Done |
| S04-49 The owner box's hint is easy to read, and its guard row is its own | 4 | 4 | 0 | 0 | Done |

D04-16 and D04-17 (round 27) are retested and **fixed**. No new defect.
Observations 120 to 122.

### Results of analyze and test (round 29)

Run from `app/` after `git reset --hard ea0714b`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files and the two docs |
| `flutter analyze` | No issues found! (before QA's files and with them in place) |
| `flutter test` (UTC) | All tests passed: 8150 passed, 13 skipped, 0 failed, with QA's files in place. Background commands stop after 30 minutes here, so the run took seven groups, at most two at a time, with `-j 2` (load average 3 to 15 on 4 cores; a developer was also building on the machine): `test/core/data` and `test/core/domain` (11:35; 3313 passed, 1 skipped); the rest of `test/core` (`app`, `catalog`, `map`, `platform`, `widgets` and the 5 files directly in it; 6:59 with `flutter analyze` first; 1015 passed, 7 skipped); `test/features/map`'s first 43 files (10:41; 684 passed); its other 42 and `drawing/` (5:55; 880 passed, 2 skipped); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (11:19; 799 passed, 1 skipped); `plan`, `properties`, `schedule` and `settings` (7:58; 977 passed); `test/drift` and the 16 files directly in `test/` (2:23; 474 passed, 2 skipped). From 09:09 to 09:43 UTC, about 34 minutes on the clock (56:50 of group time). The groups ran 8142 tests: QA's properties file (2) and 5 of QA's 6 map tests were in them, while QA's domain file and its sixth map test were written during the run; QA's three files then ran alone (0:12; 15 passed), so 8150 in all. Without QA's files that is 8135 passed and 13 skipped: round 28's 8108 and 15, plus the developer's 23 new tests (14 and 2 unit, 7 widget), D04-16's test unskipped and a twin added less its deleted "(as built)" twin, and D04-17's test unskipped and two twins added. `tile_store_round5_qa_test.dart` ran in the rest of `test/core`, which passed as a whole, its "(race, as built)" test included: no flake |
| Run alone while writing | QA's three files: 7 passed (unit, 1 second), 2 passed and 6 passed (widget, 7 seconds). |

QA added 15 tests in three new files. No production code, fixture or
existing test was changed. The three files are formatted with `dart
format`.

- `app/test/core/domain/reminders/schedule_ends_s04_48_round29_qa_test.dart`
  (7 unit tests; S04-48 AC1, AC3 and the "in the plan" reading), chore
  reminders on and every other kind off, a daily chore:
  - today on the first day of the only version with the practice
    (2026-12-04, at 23:59) and on its last day (2027-03-31) counts; the
    day after (2027-04-01, a version without it in effect) doesn't, and
    nothing is planned, though the plan still counts for the window kinds;
  - a practice limited to 2025 and 2027 in an ongoing plan counts on
    2026-12-04 and on Dec 31, 2027 at 23:59, not on Jan 1, 2028;
  - a practice limited to a year its plan doesn't cover (plan 2024 to
    2026, practice 2027): `planOn` never gives it, and it doesn't count;
  - a key in no version beside a current "2024 onward" plan with S03-3's
    six practices: doesn't count, nothing planned;
  - two ranches: a chore on the one whose plan ended doesn't count because
    the other ranch's current plan has the same key; the same chore on the
    ranch whose plan has it does;
  - (reading, as built) a practice limited to 2031 in an ongoing plan
    counts on 2026-12-04 though none of its reminders falls within 1,096
    days, so the last notification is planned alone; from 2031 the chore
    comes (observation 122);
  - an independent seeded check (200 plans of 1 to 4 versions: drafts,
    active and superseded, some never in effect or ending before they
    start, practices from 3 shared keys with years inside and outside
    their plan's, windows that may wrap): at each version's first day and
    the day before, its last day and the day after, the Dec 31 and Jan 1
    around its end year, and a random day, for each key and one in no
    version, `hasPracticeFrom` and `remindersCouldCome` for one practice
    chore equal "`planOn` gives the key on some day from today" (read day
    by day from 2016 to 2050); when false, a sample of runs over 1,096
    days plans nothing.
- `app/test/features/properties/owner_at_property_round29_qa_test.dart`
  (2 widget tests; S04-49 AC4): the guard row's `shows` finds nothing for
  a new owner card's box on Add property (keyed, unchecked, disabled), nor
  for a saved owner's box unchecked on Edit property (keyed, enabled, the
  mailing address elsewhere); ticked, it finds exactly that box.
- `app/test/features/map/d04_17_retest_round29_qa_test.dart` (6 widget
  tests; D04-17 and the developer's reading 5):
  - the feature deleted elsewhere while the feature sheet's "Add photos"
    sheet is over it (the same navigator, so the feature sheet's route
    isn't current): the "Add photos" sheet stays and the feature sheet
    with it; Back on the "Add photos" sheet, and the feature sheet closes
    on its own, the Map tab on Home Ranch, no edit, no exception;
  - the feature deleted elsewhere while "Log work here"'s form is over the
    sheet: the form stays, the sheet closes under it (the form is on the
    root navigator, so the sheet's route is still current in the Map
    tab's), and Back shows the map;
  - the same with the sheet's "Delete Feeder 4?" dialog open: the dialog
    stays, the sheet closes under it; "Cancel" then leaves the map; with
    "Delete" instead, the delete of a feature already deleted ends with
    no exception and no sheet;
  - the boundary cleared elsewhere while the boundary sheet's delete
    dialog is open: the dialog stays, the sheet closes under it, "Cancel"
    leaves Hilltop Ranch's map;
  - (as built, observation 120) the sheet's own "Delete" with its write
    held and "Add photos" opened during it: when the write ends the "Add
    photos" sheet isn't popped, the feature is deleted; once that sheet is
    closed, the feature's sheet stays open and empty until Back, which
    closes it onto the map.

**Mutation probes** (each on the scratch copy of `app/`, the files
restored after):

| Mutation | Caught by |
| --- | --- |
| A practice chore counted by the plan (`hasPracticesFrom(today)`) instead of its key | QA's first-day test, key-in-no-version test and seeded check (the developer found 3 of theirs fail too) |
| `_close`'s current-route check taken out | QA's "Add photos" test (the deleted feature's sheet pops the "Add photos" sheet in its place); the developer's "deleted elsewhere while closing" test |
| The entry form's `onPrepared` always "stored" | QA's two D04-16 tests (the failed and the refused gallery copy) |

### What the change did

- `core/domain/dashboard.dart`: `PropertyPlans.hasPracticeFrom(today,
  practiceKey)`; it and `hasPracticesFrom` call one private
  `_hasPracticeFrom(today, test)`, which builds the segments and skips a
  practice failing `test` before asking `_appliesInSomeYear`.
- `core/domain/reminders/schedule_ends.dart`: with chore reminders on, an
  enabled chore counts when custom, or when its property's
  `hasPracticeFrom(today, key)` holds; the doc comment says so.
- `features/properties/owner_cards.dart`: the hint `Text` has its own
  style, `color: colorScheme.onSurfaceVariant`.
- `features/log/entry_form_screen.dart` (D04-16): `_addPhotos` passes an
  `onPrepared` returning `PreparedOutcome.notStored([])` when `!mounted ||
  _discarding`, else `PreparedOutcome()`.
- `features/map/boundary_sheet.dart` and `feature_sheet.dart` (D04-17):
  `_delete` pops only while mounted and the route is current; the feature
  sheet's `_close` returns, leaving `_closing` false, when the route isn't
  current.

### S04-48 A practice chore counts toward the last notification only while its practice applies

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, unit (`schedule_ends_s04_48_test.dart`): each pinned case with today 2026-12-04 (2018 to 2020; "2024 onward"; limited to 2025 and 2027; the version in effect lacks it and one from Jan 1, 2027 has it; one from Jan 1, 2027 drops it, on Dec 31 and Jan 1; 2026 only with Dec–Feb, at 00:00 and 23:59 on Dec 31 and on Jan 1; only in a draft, only in a version never in effect; the plan in effect has other practices), each "doesn't count" also planning nothing over 1,096 days; 300 seeded plans where `hasPracticeFrom` equals `planOn` read day by day and `hasPracticesFrom` equals "some key". QA, unit: today on a version's first day and the day after its last; a practice in two years; one limited to a year its plan doesn't cover; a key in no version beside a current plan; a chore counted by its own property's plans only; the independent seeded check at version boundaries and year ends. Read: `_hasPracticeFrom` is S04-41's segments with the test applied per practice, so for "any" it is the old `hasPracticesFrom` unchanged; no clock read. | PASS |
| 2 | Developer, unit: a custom chore counts with no plan, no versions, an ended plan, a current plan and beside a practice chore that doesn't; a disabled chore, custom or for a practice that applies, never; "Only the monthly plan notification" (chores on, and the defaults) and monthly with chores off don't count a chore alone; window kinds, monthly and report reminders as before. Read: the `switch` on `practiceKey` is reached only for an enabled chore with `choresOn`, and the lines for the other kinds are unchanged. | PASS |
| 3 | Developer, unit: 30 seeded sets × 128 switch combinations × 5 dates; whenever `remindersCouldCome` is false, `planReminders` over 1,096 days and `withScheduleEnds` are empty; the narrowing is reached at least 50 times. S04-41's AC3 check passes unchanged. QA, unit: the exact equivalence above, so a "no" never hides a chore reminder on any later day. | PASS |
| 4 | Developer, unit with the fake scheduler (`reminder_sync_schedule_ends_s04_48_test.dart`, 2): run on 2019-11-29 (the chore's reminders and the last notification held), then on 2026-12-04: the last notification canceled, nothing held, `plan()` empty; an enabled custom chore plans it again (2027-03-04 at 8:00); once with chore reminders only, once with the defaults. Read: `ReminderSync` is unchanged and asks `withScheduleEnds`. | PASS |
| 5 | The round 18 test changed as asked: `remindersCouldCome` false and `withScheduleEnds` empty, a dated note naming O48 and observation 68, the name keeping its text and adding the change; its other checks stay (the practice chore that applies brings reminders and now also counts; "Only the monthly plan notification" and a disabled chore plan nothing). The one other test changed is named in the handoff (below). `git show --stat 6e8c2da` changes no other test for this story. | PASS |

**The points asked about (S04-48).**

- **One private `_hasPracticeFrom`.** Both public methods are one line
  over it, so they can't disagree. The cases asked about: a plan that has
  ended (the developer's 2018 to 2020; QA's seeded plans); "2024 onward"
  (counts); one year only (2025 doesn't, 2027 does; QA: a year the plan
  doesn't cover never does); added or dropped by a later version on Jan 1
  (the developer's two, and QA's first day and day after the last);
  Dec–Feb in a plan for 2026 only (counts through Dec 31 at 23:59, not on
  Jan 1, as `planOn` reads the year); drafts and versions never in effect
  (never); a key in no version (never, beside a current plan too). QA's
  seeded check found no case where the rule and `planOn` disagree.
- **Custom and disabled chores, the other kinds.** As before (AC2's tests
  and the code read). "Only the monthly plan notification" still turns
  chores off through `choresOn`.
- **`ReminderSync`** cancels the pending last notification when only a
  practice chore of an ended plan remains, and plans it again for a
  custom chore (AC4's tests).
- **The developer's reading 1** (`S04-41 AC2: … an enabled chore counts,
  as before`, changed). QA agrees it still checks what S04-41 asked,
  adjusted only by O48: the custom chore's three checks are untouched; the
  practice chore now counts only on a plan with its practice and not
  without one. Its last check, "Only the monthly plan notification" with
  the practice chore, now uses the property without the practice, so it
  is false with or without the switch and no longer shows the switch's
  effect. It can't be otherwise (with the practice in the plan, the
  switch turns the monthly notification on, which counts the plan), and
  the switch's effect on a chore alone is still checked by S04-41 AC2's
  "Only the monthly plan notification … with only an enabled chore" test
  and S04-48 AC2's test (observation 121).
- **The developer's reading 2** ("in the plan", not "in season"). It never
  says no when a reminder will come: a practice chore's reminder comes
  only on a day `planOn` gives its key in season, and the rule is false
  only when `planOn` gives the key on no day from today (QA's exact
  check). It may say yes when none comes within the horizon (QA's 2031
  test; observation 122), as S04-41's reading 1 already allows; O48 asks
  only for no last notification when no reminder could come.

### S04-49 The owner box's hint is easy to read, and its guard row is its own

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget (`owner_at_property_s04_49_test.dart`, light and dark): on Add property with a new owner card, the hint's `RichText` color is `onSurfaceVariant`, opaque, at 4.5:1 or more against the card's color; the label keeps the disabled color (alpha under 0.5); the checkbox's `onChanged` is null. QA measured (the same test with a print, on the scratch copy): light 8.87:1 (`onSurfaceVariant` 0xFF424940 on the card 0xFFF7FBF1), dark 10.97:1 (0xFFC2C9BD on 0xFF10140F); the label stays at 2.66:1 and 3.63:1, disabled as before. | PASS |
| 2 | Developer, widget: one semantics node with the label and the hint, unchecked, disabled, no tap action, the label's and the hint's texts giving that same node; two taps change nothing (the street stays empty); light and dark, a checked box over a cleared physical address shows the hint in `onSurfaceVariant` at 4.5:1 or more. Read: only the subtitle's `Text` changed; the tile, its key, `enabled` and `minTileHeight` are unchanged, and `CheckboxListTile` merges its label, hint and state into one node as before. | PASS |
| 3 | `owner_at_property_test.dart` is unchanged (`git show --stat 6e8c2da`) and passes in the full run, AC9's four tests at 320 dp with 2.0x text in both themes, checked and disabled, included. QA's two round 23 tests now expect `onSurfaceVariant`, opaque, at 4.5:1 or more with the box still disabled, `textContrastGuideline` still passing, with a dated note naming observation 89 and the names keeping their text plus "changed by S04-49". | PASS |
| 4 | `system_bar_surfaces.dart`'s row finds a `CheckboxListTile` keyed `ValueKey('owner-at-property')` with `value == true`, with a dated comment. Developer, widget: the row opens Edit property and `shows` finds exactly that box; the probe on the Edit plan wizard's step 3, where the old finder finds checked tiles, finds nothing. QA, widget: nothing for the keyed box unchecked (disabled on Add property, enabled on Edit property), the box once ticked. The guard's four views of the row (`system_bar_guard_test.dart`) and the scan pass in the full run. | PASS |

**The points asked about (S04-49).**

- **The hint's color and its node.** `onSurfaceVariant` in both themes,
  8.87:1 and 10.97:1, well over 4.5:1; one node as before (AC2's test).
- **The two changed round 23 tests** keep their setup, guideline and
  semantics checks and change only the color and ratio expectations,
  with the note asked for.
- **The guard row** keys on the box and its value; QA's tests show it
  finds the box only when checked; the developer's probe on the plan
  wizard finds nothing.
- **The daylight check** stays a phone step: no widget test measures
  glare. It is in the phone steps below (round 23's step 3, on this
  build).

### D04-16 retest

**Fixed.** QA's `QA S04-47 D04-16: a camera photo ready after "Discard"
closed the form is deleted, and no message says it was added or kept in
the app` (`s04_47_round27_qa_test.dart`) is unskipped and passes; its
"(as built)" twin is deleted; the twin with the gallery copy refused is
added and passes (`galleryRefusedMessage` and any "The photo was added"
absent). The file's header has a dated line. QA's probe (`onPrepared`
always `PreparedOutcome()`): both fail. Read: the callback reads only
`mounted` and `_discarding`, never `ref` or `context` (S04-26 AC4);
`_discarding` is set before `_photos.discardNew()` sets `_discarded`, so
a photo the list discards is never called stored; a photo that reaches
the form still gets its gallery message once. S04-39 AC6's tests are
unchanged (`git show --stat 6e8c2da`) and pass in the full run, and so do
the intake's failure lines and the location notice (observation 112, no
change).

### D04-17 retest

**Fixed.** QA's `QA D04-14 (the deleted branch): the same, with the write
ending while the sheet is still closing: …` is unskipped with a dated
note and passes, still reaching the case (`closing` true). The
developer's twins pass: the feature sheet's "Delete" write ending while
the sheet closes, and the feature deleted elsewhere while its sheet
closes. QA's probe without `_close`'s check fails the second and QA's
"Add photos" test. S04-34 AC4's and AC7's tests are unchanged and pass.

**The developer's reading 5** (a feature deleted elsewhere while another
route sits above its sheet: `_close` does nothing and leaves `_closing`
false). In the app, forms, the photo viewer and dialogs open on the root
navigator, so the sheet's route stays current in the Map tab's navigator
and the sheet closes under them at once (QA's "Log work here" and dialog
tests). The one route that can sit above it in its own navigator is the
"Add photos" sheet. Then the close does nothing, and when that sheet
closes the feature sheet becomes current, rebuilds (its post-frame close
read `ModalRoute.of`, so it depends on the route's state) and closes on
its own (QA's test). Before the fix the close popped the "Add photos"
sheet instead and set `_closing`, so the feature's sheet stayed open
empty. So no sheet is left open for a feature deleted elsewhere. One
narrow case does stay open, empty, until Back: the sheet's own "Delete"
with "Add photos" opened during its write (`_closing` is already set, so
no close is scheduled); not a regression and only for a tap within a
local write (observation 120).

**Every other pop after an await in the map's sheets.** Read:
- `boundary_sheet.dart`: `_delete`'s pop (now guarded); the close for a
  boundary deleted elsewhere (already guarded, post-frame); "Edit shape"
  pops from its tap (`_busy` blocks it during a write); the finish sheet's
  and the dialogs' buttons pop their own routes; `_use` awaits
  `useBoundaryAcres`, which pops only its own dialogs.
- `feature_sheet.dart`: `_delete`'s pop (guarded) and `_close` (guarded);
  "Log work here", "Edit", the photo viewer and "Add photos" await but
  don't pop; the delete dialog's buttons pop the dialog.
- The overview sheets' `closeSheet` already removes a route that isn't
  current (`removeRoute`); the marker and add sheets pop from taps.
  `map_icons_screen.dart` and `feature_form_screen.dart` pop their own
  screens after a save, not a sheet.

### S04-43's guard and scan (round 29)

No new surface: no page, sheet, dialog or route is added. S04-49 changes
one row's `shows` (above); the guard's four views of it,
`system_bar_scan_test.dart` (9 passed), QA's every-control test,
`layers_test.dart` and the two American spelling tests pass in the full
run.

### Defects (round 29)

None.

### Observations (round 29; not defects)

Numbered from 120.

120. **The feature sheet's own "Delete" with "Add photos" opened during
    the write leaves the sheet open, empty, until Back** (D04-17, the
    developer's reading 5; trivial). `_delete` sets `_closing` before the
    write; if "Add photos" is tapped while it runs (the button isn't
    blocked by `_closing`), the write ends with the sheet's route not
    current, so it doesn't pop (right: it would pop the "Add photos"
    sheet), and the build, seeing `_closing`, schedules no close. When the
    "Add photos" sheet closes, an empty 120 dp sheet with its drag handle
    stays until Back, a swipe or a tap outside. Before the fix the pop
    closed the "Add photos" sheet and left the same empty sheet, so not a
    regression; the window is a local write. If wanted: `_delete` could
    remove its route when it isn't current, as the overview sheets'
    `closeSheet` does (`removeRoute`), or "Add photos" could do nothing
    while `_closing`. QA's "(as built)" test pins it.
121. **S04-41 AC2's changed test no longer shows "Only the monthly plan
    notification" turning a practice chore off** (S04-48, the
    developer's reading 1; trivial). Its last check uses a practice chore
    whose practice isn't in the plan, which is false with or without the
    switch. No fixture can do better (with the practice in the plan the
    switch's monthly notification counts the plan), and the switch's
    effect on a chore alone is checked elsewhere (S04-41 AC2's custom
    chore test, S04-48 AC2). A comment saying the check is kept for the
    custom chore's sake would make that clear.
122. **"In the plan" can plan the last notification alone years ahead**
    (S04-48's reading; note). A practice limited to a later year (2031 in
    QA's test) counts from today, though none of its reminders falls
    within the 1,096-day horizon; the last notification then fires at the
    horizon's end, and the next run plans again. As S04-41's reading 1
    and observation 69; O48 asks only that it not come when no reminder
    could, which holds.

### The owner's phone steps (round 29)

Neither story has a `[manual]` criterion. On this build:

1. **The hint in daylight** (S04-49, observation 89; round 23's step 3).
   Add property, scroll to Owners, "Add owner", and read "Type the
   property's address above first." under the grayed-out box outdoors,
   in the light and the dark theme. The box and its label should still
   look grayed out; the hint should read like the other helper lines.
2. **TalkBack on the disabled box** (round 23's step 1): one stop with the
   label, the hint, "not checked" and "disabled"; a double tap does
   nothing.
3. **S04-48** (optional): on a phone whose only plan's years are over,
   with a chore for one of its practices and only chore reminders on,
   open the app: no "Your reminders stop after today" is pending (Android
   Settings, the app's notifications, or wait for it). Add a custom
   chore, open the app again: it is.
4. **D04-16** (round 27's step 2, optional): with storage access off, a
   new entry, "Add photos", "Take photo", then right after, Back and
   "Discard": no message says the photo was added.
5. Record the phone, the build and what was seen.

### Review of the code against CLAUDE.md and the decisions (round 29)

| Rule | Finding |
| --- | --- |
| `core/domain/` purity | `dashboard.dart` and `schedule_ends.dart` stay pure Dart; no clock or time zone read (`today` is passed in). |
| D6, O15 | No schema, stored name, key, id, kind, channel, route, text, backup or package change. |
| D10 | Each change stays in its file's layer; no feature imports another (`layers_test.dart` passes). |
| NFR-5, NFR-10 | The hint now reads at 8.87:1 and 10.97:1; one semantics node, the guidelines and 320 dp at 2.0x pass. |
| NFR-15 | No new validation; the reminders' rule only decides whether the last notification is planned. |
| S04-26 AC4 | The entry form's `onPrepared` reads only the state's own fields. |
| Texts | No text changed; the spelling guards pass. |
| Offline, secrets, packages | Nothing needs the network; no secret; `pubspec.yaml` and `pubspec.lock` unchanged. |
| Privacy | QA's tests use made-up properties and people (Home Ranch, Hilltop Ranch, Creek Place, Jane Doe). |
| Dead code | None found. |
| Obvious bugs | None in the criteria; observation 120 (trivial, pre-existing). |

### Sprint 4 (v0.4.0) status after round 29

- S04-48: **Done**. S04-49: **Done**. D04-16 and D04-17 (round 27):
  **fixed** (retested). Observations 120 and 121 are trivial, 122 a note.
- S04-45: Done (round 28, AC12 Needs device).
- S04-47: Done (round 27). D04-14: fixed.
- S04-46: Done; S04-17: Done (AC10 Needs device) (round 26). D04-15
  (minor) is with S04-35's batch.
- S04-34: Done (round 25).
- S04-18, S04-33: Done (round 24). S04-40, S04-44: Done (round 23).
  S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 30: S04-50

On 2026-12-05, in its own git worktree, with Flutter at `/opt/flutter` and
no Android SDK, after `git reset --hard 8af46de` ("Merge QA round 29 …
into sprint-04"). The developer's commit is `0cb9a0b`, built on `8ab8e53`
and merged as `ce14a1e`. `git diff 8ab8e53 0cb9a0b -- app/lib app/test`
is byte for byte `git diff ea0714b ce14a1e -- app/lib app/test` (the
merge's first parent, `ea0714b`, is S04-48 and S04-49), and
`git diff ce14a1e 8af46de -- app/lib/features/map` is empty (QA round 29
adds tests and documents only). The only production change is
`app/lib/features/map/overview_map.dart`. QA touched no file under
`app/lib/`; QA's mutation probes ran on a copy of `app/` in the
scratchpad. A developer was building S04-35 (housekeeping, D04-15 in
`flutter_map_surface.dart`, formatting) in its own worktree on the same
machine meanwhile.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-50 The overview fits again when the offline banner comes after its fit (optional) | 4 | 3 | 1 (AC3) | 0 | Failed QA |

One new defect: D04-18 (major for this story; not a regression), opened
offline on the real surface with the network check answering before the
surface's first frame, the fit made again for the banner is applied and
then undone by flutter_map's start fit, so the top marker stays under the
banner as in observation 104. Observations 123 to 126.

### Results of analyze and test (round 30)

Run from `app/` after `git reset --hard 8af46de`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's new test file and the two docs |
| `flutter analyze` | No issues found! (with QA's file in place; its first draft had one unused import, removed) |
| `flutter test` (UTC) | All tests passed: 8202 passed, 16 skipped, 0 failed, with QA's file in place. Background commands stop after 30 minutes here, so the run took seven groups, at most two at a time (load average 7 to 11 on 4 cores; a developer was building S04-35 on the machine, and QA's mutation probes overlapped the first two groups for about three minutes): `test/core` without `map` (9:37; 3857 passed, 8 skipped); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (11:10; 799 passed, 1 skipped); `test/core/map` (1:10; 478 passed); `plan`, `properties`, `schedule` and `settings` (8:40; 977 passed); `test/features/map`'s first 44 entries, `drawing/` included (5:06; 692 passed); its other 44, QA's file included (4:56; 925 passed, 5 skipped); `test/drift`, `test/support` and the files directly in `test/` (2:35; 474 passed, 2 skipped). From 09:48 to 10:14 UTC, about 26 minutes on the clock (43:14 of group time). Without QA's file that is 8179 passed and 13 skipped: round 29's 8150 and 13 plus the developer's 29 new tests. `tile_store_round5_qa_test.dart` ran in `test/core/map`, which passed as a whole, its "(race, as built)" test included: no flake |
| Run alone while writing | QA's file with `--run-skipped`: 24 passed, 2 failed (D04-18's skipped tests at 1.0x and 1.3x; the one at 2.0x passes); without it 23 passed, 3 skipped. |

QA added 26 tests (23 run, 3 skipped for D04-18) in one new file,
formatted with `dart format`. No production code, fixture or existing
test was changed.

- `app/test/features/map/overview_fit_banner_round30_qa_test.dart` (26
  widget tests; S04-50 AC1 to AC3, D04-18). A spy wraps the real surface
  (`FlutterMapSurface`) through `mapSurfaceBuilderProvider` and records
  the move waiting when the overview's surface is built (where flutter_map
  starts) and every camera the overview's controller reports.
  - D04-18, the real surface, Dalhart and Amarillo placed and Home Ranch
    not (S04-46 AC5's case), the check answering "offline" at once (after
    the measuring frame's fit, before the frame that builds the surface):
    the expected test at 1.0x, 1.3x and 2.0x (skipped with the ID); two
    "(as built)" twins: the camera sequence (the banner's fit applied on
    attach, then the card's fit again; "Show all properties" goes to the
    first) and the numbers as opened (the cards end 220 dp into the map,
    Dalhart's box top at 168 dp);
  - every property placed (no card, so no measuring frame), opened with
    the check answering at once: each marker below the banner (passes);
  - flutter_map reports no camera of its own after a fit: on 360 x 640
    and 640 x 360 dp at 1.0x, 1.3x and 2.0x, two seconds with no input
    report nothing; the check then answers "offline" and the camera is
    exactly where "Show all properties" puts it (6 tests); on 360 x 640
    the banner moved it (zoom 8.36 to 7.54 at 1.0x) and every marker is
    below the cards (Dalhart at 276 dp at each text size);
  - a rotation (360 x 640 to 640 x 360, and back) between the fit and the
    banner reports no new camera, and the banner then makes the fit again
    for the new size, where "Show all properties" puts it;
  - the fake surface: a pan reported in the banner's frame, before it, and
    the banner asked for, then a pan, before the next frame: no move; the
    same camera reported again (as on a resize), the zoom 5e-7 off and a
    center that rounds to the same millionth of a degree: still the one
    move; the zoom 2e-6 off, or the center one millionth of a degree off:
    the user's, no move; the banner on and off in one frame, then three
    times over: one move in all; the text size changing in the banner's
    frame: one move, measured at the new size; the text size changing
    before it: not a camera move, one move; the "Not on the map" card
    coming in the banner's frame: one move counting both; a placed
    property removed in the banner's frame (S04-15 AC7's fit waiting):
    one move, not two; a marker's sheet open when the banner comes: the
    fit is made again under the sheet, and "Open map" then ends the
    overview with no exception and no further overview move
    (observation 124);
  - (fake vs real, as built) opened offline with the check answering at
    once, the fake surface ends at the fit counting the banner, while the
    move waiting when its surface was built is the card's fit: what
    flutter_map starts at (D04-18, observation 123).

**Mutation probes** (each on the scratch copy of `app/`, QA's file and the
developer's `overview_fit_banner_test.dart` run, the file restored after):

| Mutation | Caught by |
| --- | --- |
| The camera listener no longer notes the camera (a user's move never seen) | 13 fail: QA's 4 (a pan in the banner's frame, both orders; the zoom 2e-6 and the center a millionth off) and the developer's 9 (the 7 user moves, "Show all properties" with the banner, the real-surface drag) |
| `_fitsWaiting > 0` taken out of the rule | none: all pass. The other fit's post-frame callback is always registered first (from the same build, before `_fitAgainBelowBanner`, or from a tap before the frame), so it replaces `_lastFit` and `_moveNow`'s identity check drops the refit; the result is the same one move (observation 126) |
| The zoom compared exactly (`> 0` for `> 1e-6`) | QA's "the same camera reported again … a zoom differing by under 1e-6" test (1 fails); none of the developer's |

### What the change did

`overview_map.dart` keeps the overview's last fit (`_LastFit`: the start,
the move, whether the banner was laid out when the move measured the
cards, the camera the move put the map at, and whether it has moved
since). `_moveNow` and `_move`'s direct move record it; `_noteCamera`
(from the camera listener and after each move) notes the first camera
reported once no move is waiting and marks the fit moved on any later
camera whose center (microdegrees) differs or whose zoom differs by more
than 1e-6. In build, `_fitAgainBelowBanner` sends the same start through
`_move` when the banner shows, the fit didn't count it, it hasn't moved,
no fit is waiting (`_fitsWaiting`) and the start is an `OverviewFit`;
`_moveNow` drops it if another fit was made or the camera moved
meanwhile, and sends nothing when the move is the same (the cap), only
marking the fit as counting the banner.

### S04-50 The overview fits again when the offline banner comes after its fit (optional)

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | Developer, widget, fake surface (`overview_fit_banner_test.dart`): tiles failing after the first fit (one move: the same bounds, deepest zoom and side padding, the top padding for the card and the banner as laid out); the check answering late at 1.0x, 1.3x and 2.0x; no card (the second move's top padding is the banner's bottom + 72); after a pan and "Show all properties"; after a group's "Zoom in" (that group's bounds); every property at one point (a center: no move, the center clear of the cards); the cap (below); the banner and "Show all properties" in one frame (one move). QA, fake surface: the same camera reported again and differences under the tolerance keep the one move; the text size, the card or a placed property's removal in the banner's frame give one move, counting what is laid out; three flickers give one move; a marker's sheet open. QA, real surface (beyond the tag): on 360 x 640 dp at three text sizes the banner moves the camera once, to where "Show all properties" puts it; after a rotation, for the new size. The real surface opened offline in one timing is AC3's failure (D04-18). | PASS |
| 2 | Developer, fake surface: after a pan, a pinch, a double tap, "+", "−", "+" then "−" and a pan and back, nothing moves and the next "Show all properties" counts the banner; after "Show all properties" made with the banner, the banner going and coming back moves nothing; after the banner's one move, the banner going and coming back, the card and 2.0x text move nothing; with no banner, the card and the text size move nothing; real surface: a drag, then the banner, leaves the markers where the drag put them. QA, fake surface: a pan in the banner's frame (either order); the zoom 2e-6 or the center a millionth of a degree off counts as the user's; the banner on and off within one frame and three times over. Mutation: without the camera noted, 13 of these fail. | PASS |
| 3 | Developer, real surface, 360 x 640 dp, Roboto, Dalhart and Amarillo placed and Home Ranch not, the check answering after the surface is up: at 1.0x, 1.3x and 2.0x every marker box below the status column (QA measured: the cards end 220 dp into the map, Dalhart at 276 dp), a tap on each disc opens its sheet, no exception; the same with every property placed, below the banner. QA's round 26 test changed as asked. **But** with the check answering after the first fit and before the surface's first frame (the check answering at once in a test; a race on a phone), the camera ends at the card's fit: at 1.0x Dalhart's box top is at 168 dp and at 1.3x at 170 dp, under the cards ending at 220 dp, and a tap on its disc reaches them (D04-18). At 2.0x it passes (224 dp). | FAIL (D04-18) |
| 4 | `overview_fit_cards_test.dart`: S04-46 AC4's test now pans first (a camera change of 0.01° of longitude, no move), with a dated note naming observation 104 and S04-50 AC4; its banner, text size and "Show all properties" steps are unchanged; the new `S04-50 AC4: …` case makes one move, the same bounds below the card and the banner, and nothing for 2.0x text or the banner going. `overview_fit_round26_qa_test.dart`: the "(observation 104, changed for S04-50 AC3)" test, with a dated note, expects Dalhart's box below the cards, a tap on its disc not reaching them and opening its sheet; its "Show all properties" step is unchanged. `git show --stat 0cb9a0b`: no other test changed; S04-15's, S04-16's and S04-46's other camera tests pass in the full run. | PASS |

**The points asked about.**

- **The rule.** Each of its five conditions has a test that fails if it
  is dropped or wrong: the banner (no banner: the card and the text size
  move nothing); the last fit not counting it ("Show all properties" made
  with the banner; the banner's own move; the cap); the camera not moved
  (the developer's 7, QA's 4, and the mutation); no other fit waiting
  ("Show all properties" in the banner's frame; QA's placed property
  removed in the banner's frame; without the `_fitsWaiting` check these
  still pass, because `_moveNow`'s identity check drops the refit:
  observation 126); not a center (every
  property at one point).
- **Trying to break it.** A pan in the banner's frame, before the
  banner's build or after it was asked for: no move (a pan can't come
  between the banner's build and its post-frame move: both are in one
  frame). A resize or rotation: flutter_map keeps the center and zoom and
  reports nothing (QA's two rotation tests on the real surface); on the
  fake, the same camera reported again isn't a move. Rounding: the center
  is compared in microdegrees (`GeoPoint` rounds when made) and the zoom
  within 1e-6 (QA's tests either side). The banner going and coming: one
  move in all, also within one frame. Text size: never a trigger; in the
  banner's frame the move measures the cards at the new size. A selection
  that ends the overview ("Open map" with a refit just made): no
  exception, the post-frame move checks `mounted`. The card in the
  banner's frame: one move counting both.
- **"The user moved it" on the real surface.** QA found no camera that
  flutter_map reports by itself after a fit: two seconds idle at 360 x
  640 and 640 x 360 dp at 1.0x, 1.3x and 2.0x report nothing, and a
  rotation reports nothing (flutter_map 8.3.2's size change emits a map
  event, not `onPositionChanged`, and keeps the center and zoom; its
  `moveRaw` doesn't report a move to the same center and zoom; its camera
  constraint is unconstrained by default). The one exception is
  flutter_map's start fit (`initialCameraFit`), applied in a post-frame
  callback after `onMapReady`: when it differs from the move applied on
  attach, it moves the camera with no user input and `_noteCamera` takes
  it as the user's (D04-18).
- **Reading 1 (the cap).** Consistent with AC1. At the cap the fit
  counting the banner is the same `FitToBounds`; on the real surface
  sending it would change nothing (`moveRaw` returns early on the same
  center and zoom), so "one move" is met by the camera already being
  there. QA's 640 x 360 tests show it at 1.0x, 1.3x and 2.0x: the card
  alone reaches the cap, the banner moves nothing, and the camera is
  where "Show all properties" puts it (observation 125).
- **Reading 2 (the banner before the surface attaches).** Not as the
  handoff says on the real surface. The first frame is D04-15's as
  before (Texas at zoom 6, then flutter_map's start); nothing is added to
  it. But in that frame's post-frame callbacks the overview's refit
  replaces the waiting move, `onMapReady` attaches and applies it, and
  then flutter_map's start fit applies the card's fit again from the
  options: the camera ends where it was before S04-50, and the fit counts
  as moved by the user, so nothing corrects it (D04-18). The fake surface
  doesn't model the start fit, so the developer's fake test passes
  (observation 123).
- **D21.** No flutter_map or latlong2 import outside
  `core/map/surface/`; `overview_map.dart` imports only `core/` and its
  own feature; `layers_test.dart` passes. QA's test imports
  `FlutterMapSurface` (tests may).
- **The changed tests** still check what they did (AC4 above), with dated
  notes naming observation 104.

### Defects (round 30)

#### D04-18 Opened offline, the overview's fit for the banner is undone by flutter_map's start fit

- **Story:** S04-50 (AC1's one move, AC3), through S03-8's surface
  start (`FlutterMapSurface`, the same start as D04-15). Found checking
  the developer's reading 2.
- **Severity:** major for this story: its own case, "All properties"
  opened at the ranch with no signal, can still leave the top marker
  under the banner, depending on when the network check answers. Not a
  regression: before S04-50 the camera stayed at the card's fit anyway,
  and "Show all properties" puts it right.
- **Steps (failing test):** `QA D04-18: at ${scale}x on 360 x 640 dp,
  opened with the check answering "offline" at once (after the first
  fit), each placed property's marker lies wholly below the status cards
  and a tap on its disc opens its sheet`
  (`app/test/features/map/overview_fit_banner_round30_qa_test.dart`,
  skipped with the ID). Dalhart and Amarillo placed, Home Ranch current
  and not placed; the network check answering "offline" at once; the
  real surface; "All properties".
- **Expected:** the camera ends at the fit counting the banner (Dalhart's
  box top at 276 dp, below the cards ending at 220 dp), as when the check
  answers later.
- **Actual:** at 1.0x Dalhart's box top is at 168 dp and at 1.3x at
  170 dp, its disc under the cards (at 2.0x, 224 dp, it passes). Frame by
  frame (the "(as built)" twin, with a spy on the controller): the
  measuring frame's fit (the card alone, top padding 184) is waiting when
  the surface is built, and `FlutterMapSurface.build` passes it as
  `initialCameraFit`; the check's answer comes before that frame, so its
  build shows the banner and asks for the fit again. In that frame's
  post-frame callbacks, in order: the overview's `_moveNow` replaces the
  waiting move with the fit counting the banner; flutter_map's
  `onMapReady` (registered in its `initState`) attaches the surface,
  which applies it (36.30401, −102.175 at zoom 7.54); flutter_map's
  `_applyInitialCameraFit` (registered by its first layout) then applies
  the card's fit from the options (35.825115, −102.175 at zoom 8.36).
  `_noteCamera` takes that as a camera change by the user, so the
  overview never corrects it; "Show all properties" goes back to the
  first.
- **Where and how it could be fixed** (for the analyst; the story's notes
  keep the surfaces' fits out of S04-50): it breaks
  `MapSurfaceController`'s "a move asked for before the surface is on
  screen is applied when it attaches" for a move asked between the
  surface's build and its attach. S04-35's notes give D04-15 two ways:
  the preferred one (the start worked out before the first build and
  passed as `initialCenter` and `initialZoom`, with no
  `initialCameraFit`) leaves nothing to apply the old start after attach,
  so D04-18 should go with it, except in its fallback ("with no size
  yet … start as today"); the other (the `TileLayer` left out until the
  start fit is applied) keeps `initialCameraFit` and D04-18. Rerun QA's
  skipped tests on S04-35's merge. Otherwise the surface could attach (or
  apply the waiting move again) after flutter_map's start fit, or the
  overview could hold a fit asked for before the surface attaches until
  it does. When fixed, unskip the three tests and delete the two "(as
  built)" twins.
- **On a phone** it is a race: the check is one `HEAD` request
  (`HttpNetworkCheck`); in airplane mode its host lookup usually fails
  within milliseconds, while the frame after the measuring frame comes
  about 16 ms later. Which wins on the owner's phone isn't known; the
  phone steps below look for it.

### Observations (round 30; not defects)

Numbered from 123.

123. **The fake surface doesn't model flutter_map's start fit** (test
    support; low, for the developer). `FakeMapSurface` applies only the
    waiting move on attach, so a claim about moves asked for before the
    surface attaches holds on the fake and not on the real surface (the
    developer's "opened offline" test passes while D04-18 fails). Such
    cases need a real-surface test, as QA's spy does; or the fake could
    record the move waiting at build as its start and apply it after
    attach, as flutter_map does.
124. **With a marker's sheet open, the banner moves the camera under the
    sheet** (S04-50 AC1; low, for the owner's view on the camera moving
    by itself). The marker drawn selected shifts; the sheet stays, and
    "Open map" then works (QA's test). AC1 doesn't exclude it.
125. **On 640 x 360 dp the banner never moves the camera** (reading 1;
    note). With the card, the status cards end 80 dp into a 224 dp map
    (`keepCenterClear`) and the top padding is at its cap at 1.0x, 1.3x
    and 2.0x, so the fit counting the banner is the same move; the two
    Panhandle markers draw as one group there.
126. **`_fitsWaiting` is never the deciding check** (S04-50; trivial,
    for S04-35 or later). With it taken out, every test passes: a fit
    waiting in the banner's frame always has its post-frame callback
    registered before the refit's (it comes from the same build, earlier,
    or from a tap before the frame), so it replaces `_lastFit` first and
    `_moveNow` drops the refit (`identical(again, _lastFit)`). It saves
    one scheduled callback and states the rule plainly; keep it, or say
    in its comment that the identity check is what guarantees one move.

### The owner's phone steps (round 30)

S04-50 has no `[manual]` criterion; its notes put it in S04-17 AC10's
airplane-mode step, with S04-46's checks. On this build (or the one that
fixes D04-18):

1. Have two properties placed far apart, one near the top of the state
   (for example near Dalhart) and one lower (near Amarillo or San
   Antonio), and one not placed. With signal, open the Map tab, the
   title, "All properties": every marker is below the "Not on the map"
   card.
2. Turn on airplane mode. Go back to the property's map, then open "All
   properties" again, and keep your hands off the screen. Watch: the map
   settles; when the gray "offline" banner appears under the card, the
   map should move once more by itself, a small step out, so the top
   marker ends below the banner. Tap that marker's disc: its sheet opens,
   not "Not on the map".
3. Do step 2 three more times, and note each time whether the map moved
   after the banner showed or the top marker stayed under the banner
   (D04-18's timing). If it stayed, tap "Show all properties": every
   marker moves below the banner.
4. Once more offline: open "All properties", and as soon as the map
   shows, drag it a little before the banner appears (or right after the
   map settles). The map must not move by itself after your drag.
5. Say whether the map moving once by itself (step 2) is acceptable
   (the story's notes ask for the owner's view), also with a marker's
   sheet open when it happens (observation 124).
6. Record the phone, the build and what was seen at each step.

### Review of the code against CLAUDE.md and the decisions (round 30)

| Rule | Finding |
| --- | --- |
| D21 | No flutter_map or latlong2 type outside `core/map/surface/`; `overview_map.dart` works in `CameraMove`, `GeoPoint` and zooms. |
| D10 | `overview_map.dart` imports `core/` and its own feature only; `layers_test.dart` passes. |
| D6, O15 | No schema, stored name, route, text or package change; nothing is stored (`_LastFit` lives in the state). |
| Offline | Nothing needs the network; the banner comes from the existing check and tile failures. |
| Texts, spelling | No text changed; comments in American English; the spelling guards pass. |
| Secrets, packages | None; `pubspec.yaml` and `pubspec.lock` unchanged. |
| Dead code | None: each `_LastFit` field is read; `_fitsWaiting` is decremented in the callback whether or not the state is still mounted, so it can't stick above 0. |
| Obvious bugs | D04-18 (the surface's start fit after attach, exposed by this story). |
| S04-43's guard | No new surface, sheet, dialog or route; the guard and scan pass in the full run. |

### Sprint 4 (v0.4.0) status after round 30

- S04-50: **Failed QA** (D04-18, major; not a regression). AC1, AC2 and
  AC4 pass; AC3 fails when the check answers before the surface's first
  frame. Optional: if it isn't `Done` with the rest of v0.4.0, it moves
  to the next release (its notes). Observations 123 and 124 are low,
  125 a note and 126 trivial.
- S04-48, S04-49: Done (round 29). D04-16, D04-17: fixed.
- S04-45: Done (round 28, AC12 Needs device).
- S04-47: Done (round 27). D04-14: fixed.
- S04-46: Done; S04-17: Done (AC10 Needs device) (round 26). D04-15
  (minor) is with S04-35's batch, which may also fix D04-18 (above).
- S04-34: Done (round 25).
- S04-18, S04-33: Done (round 24). S04-40, S04-44: Done (round 23).
  S04-25: Done (round 22). S04-16: Done (round 21). S04-22: Done (round
  20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42: Done (round 18; S04-42 AC8 Needs device).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: round 14.
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24, S04-26, S04-27, S04-28, S04-29, S04-30,
  S04-31, S04-32: Done (rounds 2 to 7), unchanged. S04-37: round 8.
  S04-38: round 10.

## Round 31: S04-35, D04-15, D04-18 and S04-50

On 2026-12-05, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard f4e6bd4`
("Merge S04-35 into sprint-04"). The developer's work is two commits on
`ce14a1e`: `0f04534` (every change but the formatting, 69 files with the
sprint file) and `022c2d8` (formatting only, 41 files); `f4e6bd4` also
brings QA rounds 29 and 30 and the day's design documents. QA touched no
file under `app/lib/`; QA's mutation probes ran on a copy of `app/` in the
scratchpad. No developer was running; the analyst was drafting
`docs/backlog/sprint-05.md`.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-35 Housekeeping | 16 | 15 | 1 (AC13) | 0 | Failed QA |
| S04-50 The overview fits again when the offline banner comes after its fit (optional), retest | 4 | 4 | 0 | 0 | Done |

D04-15 (round 26) and D04-18 (round 30) are retested and **fixed**. One
new defect: D04-19 (minor; not a regression, and no user can reach it
today). Observations 127 to 133. AC7's new channel creation at start is a
phone check (below), beside a criterion that passes as a `[unit]` one.

### Results of analyze and test (round 31)

Run from `app/` after `git reset --hard f4e6bd4`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty (codegen is up to date); then only QA's three new test files and the two docs |
| `flutter analyze` | No issues found! (before QA's files and with them in place) |
| `flutter test` (UTC) | All tests passed: 8269 passed, 13 skipped, 0 failed, in seven groups, at most two at a time, with `-j 2` (load average 4 to 8 on 4 cores; QA's probes and single-file runs overlapped some groups): `test/core` without `map` (6:41; 3898 passed, 8 skipped); `test/core/map` (1:30; 485 passed); `test/features/map`'s first 46 entries, `drawing/` included (4:33; 720 passed); its other 45 (4:46; 906 passed, 1 skipped); `plan`, `properties`, `schedule` and `settings` (8:52; 977 passed); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features`, QA's AC13 file included (8:01; 801 passed, 2 skipped); `test/drift` and the 16 files directly in `test/`, `formatting_test.dart` included (2:26; 482 passed, 2 skipped). From 10:44 to 11:04 UTC, about 20 minutes on the clock (36:49 of group time). QA's two map files were written during the run and ran alone (below). Without QA's three files that is 8267 passed and 12 skipped: round 30's 8202 and 16, plus the developer's new tests, less the four deleted "(as built)" twins, with D04-15's test and D04-18's three moving from skipped to passed. The handoff's 8,252 is 15 lower; QA's groups name every file once and all passed, so the difference is in the handoff's tally, not a failure. `tile_store_round5_qa_test.dart` ran in `test/core/map`, which passed as a whole, its "(race, as built)" test included: no flake |
| Run alone while writing | QA's three files with `formatting_test.dart`: 22 passed, 1 skipped (D04-19), 10 seconds; with `--run-skipped`, D04-19's test fails as reported. The D04-15 and S04-50 files together (`overview_fit_round26_qa_test.dart`, `flutter_map_surface_start_test.dart`, `overview_fit_banner_round30_qa_test.dart`, `overview_fit_banner_test.dart`, `map_start_tiles_test.dart`, `overview_fit_cards_test.dart`): 82 passed, 0 skipped. The spelling, layers and scan guards with QA's files in place: 47 passed |

QA added 20 tests (19 run, 1 skipped for D04-19) in three new files, each
formatted with `dart format` (the new format check passes with them). No
production code, fixture or existing test was changed.

- `app/test/core/map/flutter_map_surface_start_round31_qa_test.dart` (6
  widget tests; D04-15 and D04-18's fix on the surface alone):
  - opened at a fit, the map passes no `initialCameraFit`, and every tile
    asked for is at the shown zoom and within the view's tile range plus
    flutter_map's one-tile buffer;
  - rotated (360 x 600 to 600 x 360) and resized (360 x 600 to 360 x 300)
    after its start: the same center and zoom, no camera reported, still
    no start fit, no tile at another zoom; and back;
  - `_remount` (double-tap zoom switched off after a pan): a new
    `MapController`, no start fit, the camera it had (to a millionth of a
    degree, as `_restore` keeps it as a `GeoPoint`) from the new map's
    first frame, and tiles only at that zoom;
  - a remount with a move asked in the same frame: it starts at the
    camera it had, then makes the move;
  - (the fallback, as built) a map 360 dp wide and 0 dp tall: the start
    as before (Texas, with the fit as flutter_map's start fit); it asks
    for 9 tiles at zoom 6 around Texas's center and the world tile at
    zoom 0; given a height, it asks only at the fit's zoom and ends where
    the fit puts it (observation 128).
- `app/test/features/map/map_start_round31_qa_test.dart` (11 widget tests;
  the real surface in the app):
  - a property with nothing to show: the Map tab opens at Texas and asks
    for tiles only at zoom 6 (the default view is the view shown);
  - a property placed by its map point only: it opens at the point and
    asks only at that zoom, within its view;
  - the developer's reading 1, measured (observation 127): opened offline
    with the check answering at once, the overview's surface is built at
    the card's fit (zoom 8.36), its first frame shows it, and the banner's
    fit (zoom 7.54) is applied on attach; both at tile zoom 8; 30 tiles
    asked for, 20 in the first view, none outside the view it ends at
    with flutter_map's one-tile buffer;
  - the overview rotated after its start: the same camera, no tile at
    another zoom;
  - S04-50 AC3 at 1.0x, 1.3x and 2.0x, opened offline with the check
    answering at once: with every property placed (no card), each marker
    below the banner and a tap on each disc opens its sheet; with the
    card, each marker below the cards and the camera where "Show all
    properties" then puts it (cards ending 220 dp into the map, Dalhart's
    box top at 276 dp, at each size); on 640 x 360 dp with the card, the
    camera where "Show all properties" puts it.
- `app/test/features/log/s04_35_discard_throws_round31_qa_test.dart` (3
  widget tests; S04-35 AC13 on the app's own forms, a test guard whose
  discard throws registered under the form, then the registry asked as a
  tapped Home reminder asks, "Discard"):
  - D04-19's expected test (skipped): the Log work form usable again (Save
    enabled, Back asks "Discard changes?", "Discard" closes it, nothing
    written);
  - D04-19 (as built): the Log work form stays discarding (Save disabled;
    the app bar's back and system back do nothing, with no question and no
    message; a later `mayReplaceStack` is refused);
  - Add property in the same place is usable again: Back asks and
    "Discard" closes it.

**Mutation probes** (each on the scratch copy of `app/`, the file restored
after):

| Mutation | Caught by |
| --- | --- |
| The fitted start keeps flutter_map's start fit (`fit: fit` instead of `null` in `_startFor`'s last return) | 10: QA's round 30 D04-18 tests at 1.0x and 1.3x; QA's round 31 reading-1 test, three S04-50 AC3 tests, and the surface's no-start-fit, rotation and resize tests; the developer's D04-18 surface test |
| `core/platform/location_service.dart` imports `package:…/core/data/database.dart` | `layers_test.dart`'s `S04-35 AC5: no file under lib/core/platform/ imports lib/core/data/` |
| A new, untracked `test/qa_probe/new_probe_test.dart` written badly, a bad `lib/qa_probe.g.dart` and a bad file in `test/drift/app_database/generated/` | `formatting_test.dart` fails and names only the new test file, with the command to run; the generated paths are left out (4 s) |

### What the change did

- **D04-15 and D04-18** (`core/map/surface/flutter_map_surface.dart`):
  `build` wraps `FlutterMap` in a `LayoutBuilder`; on the first layout
  of each mounted map, `_startFor` works out the start from the move
  waiting then (`_restore`, else the controller's `pending`): a fit
  through flutter_map's `CameraFit.bounds(...).fit` on a `MapCamera` of
  the map's size at Texas's start (`_fitInsets`, `_capZoom`, as
  `_CameraView.apply`), a point's bounds at `pointZoom` (capped), a
  center at its center; zooms clamped to the layer. The start goes in as
  `initialCenter` and `initialZoom` with no `initialCameraFit`, except
  with no size (0 dp or unbounded) or a fit that gives no finite camera,
  where the start is as before. `_start` is kept per mounted map and
  cleared by `_remount`.
- **AC1, AC9:** two test names, comments rewrapped in five files, one
  header corrected.
- **AC2:** the `flutter_map` line in `pubspec.yaml` has its comment.
- **AC3:** `FormPhotoList.addPrepared`, `PhotoRepository.existingOn`,
  `LookupCheckTexts.entry`, `FeatureActivityChoices.isOutsidePlan`,
  `OverviewData.fitKey` and the test's `texasFit` removed.
- **AC4:** `debug_checks.dart`'s comment.
- **AC5:** `locationServiceProvider` moves to
  `core/data/location_service_provider.dart`, and `document_files.dart`
  to `core/data/`; the new rule in `layers_test.dart`
  (`platformImportViolations`).
- **AC6:** `MapView.isEmpty` is a field from `mapHasNothingToShow`.
- **AC7:** the description; the channels are created again at start.
- **AC8, AC11, AC12:** test-only (a new year-10000 test, the format
  check, the wider scan and the "Page not found" row).
- **AC13:** `mayReplaceStack`'s discard loop inside the `try`; the
  guard's `kept` clears the registry's discarding and lets a waiting Back
  go on; `_discardToBeReplaced` no longer settles Back early.
- **AC14:** `MapOverview.ender()` ends only while `ref.mounted`.
- **AC15:** the filter sheet keeps the last stored filter and a tap
  count, and shows a refusal after it closes through `onMessage`.
- **AC16:** three places use `isWriteRefusal` or `writeSucceeded`.
- **AC10:** `dart format` on 41 files.

### S04-35 Housekeeping

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | `git diff ce14a1e 0f04534`: `stored_files_qa_test.dart`'s name adds "and documents deleted more than 30 days ago"; `chores_screen_test.dart`'s test is "S03-4 AC7, S04-29 AC4: a day chosen under one kind keeps a practice's preset from applying: …", each with a dated note; nothing else in them changed (the first also follows AC5's import move). Both pass in the full run. | PASS |
| 2 | Read: `flutter_map: ^8.3.2 # re-check \`FlutterMapSurface._remount\` on upgrade`; `pubspec.lock` unchanged. QA's `_remount` tests (above) check the remount with the new start. | PASS |
| 3 | `grep` over `lib/`, `test/`, `docs/design/` and `CLAUDE.md`: no `addPrepared`, `existingOn`, `isOutsidePlan`, `LookupCheckTexts.entry`, `fitKey` or `texasFit` is left (only the private `_addPrepared`, `isOutsidePlanYears` and `ExistingPhoto`, which the app uses). `feature_activity_choices_test.dart` uses `outsidePlan` (dated notes; with `listed` still checked, the planned and unplanned activities are still told apart). The two QA tests that used `addPrepared` (`discard_gallery_chain_round14d_qa_test.dart`, twice, and `s04_47_discard_files_round27_qa_test.dart`) now use `preparing(1, Future.value(…))` and `await photos.idle`: read, `preparing` inserts at the placeholder, which on an idle list is the end, as `addPrepared` did, so the order, the list's state (not discarded) and what each test checks afterwards are the same; both pass. `flutter analyze`: no issues. | PASS |
| 4 | Read: the comment names "the address lookup check's icon in About's app bar", which is the `IconButton` in `about_screen.dart`'s app bar (`debugChecksProvider`). | PASS |
| 5 | Read: `locationServiceProvider` is only in `core/data/location_service_provider.dart` (checked by a new test); `core/platform/location_service.dart` imports only `dart:async` and `geolocator`. `document_files.dart` (reads a `Document` row) moved too, with `plan_files.dart` and two tests following: agreed, so the rule needs no exception. `platformImportViolations` resolves relative, `./../` and `package:` imports and exports (the developer's probes), and `libSources` reads `core/platform/` recursively. QA's probe (a `package:` import of `core/data/database.dart` in `location_service.dart`) fails the rule. | PASS |
| 6 | `mapHasNothingToShow` (pure, `core/domain/map/map_filter.dart`) is the written condition; the developer's 3 unit tests, one of them checking it agrees with "the start is Texas" on 32 combinations. `map_data.dart` passes it the same boundary, features and point as `mapStart`. The card tests of S04-4, S04-11 and S04-3 AC10 aren't in the diff and pass in the full run. | PASS |
| 7 | The developer's unit test: the "Reminders" description reads as AC7 says, id `reminders` and name "Reminders" unchanged, the monthly channel unchanged. The new creation at start: once per scheduler, after `initialize`, each channel with its id, name and description, at the default importance; a `PlatformException` doesn't stop scheduling. Read (the points asked about): the channel is built with the plugin's defaults (importance default, sound, vibration, badge on, lights off), which are exactly what the notifications' `AndroidNotificationDetails` use, so it is the channel the first notification made; Android's `createNotificationChannel` on an existing id updates only its name, description and group (and lowers importance only when asked to and the user hasn't changed it), so there is no second channel and the user's settings stay; the plugin's notifications use `createIfNotExists`, which is why the old description stayed until now. The phone check is in the steps below. | PASS (phone step for the start's creation) |
| 8 | The developer's unit test: "9999:12:31 23:59:59" with "-12:00" reads as the instant 10000-01-01 11:59:59Z, `returnsNormally`; S03-14's test file isn't in the diff. | PASS |
| 9 | `git diff ce14a1e 0f04534` of the six files: only comments change in `add_photos_sheet.dart`, `map_surface.dart`, `reference_lines.dart` and `show_hidden_feature_round6_qa_test.dart`; in `feature_photos_deleted_with_round11_qa_test.dart` the opening comment and one test name, with dated notes; no comment line over 80 columns remains in the files AC9 names. `FlutterMapSurface`'s class comment was already wrapped at `ce14a1e` (agreed; its other changes are D04-15's). | PASS |
| 10 | QA ran AC10's command: `git archive` of `0f04534`'s `app/lib` and `app/test` into the scratchpad, `dart format` (3.50.1, the package's language version) on its 1,017 files (generated files excluded): "Formatted 1017 files (41 changed)", and `diff -r` against `022c2d8`'s `app/lib` and `app/test` is empty. `git diff --name-only 0f04534 022c2d8`: 41 `.dart` files, all under `app/lib` and `app/test`, none generated; `symbol_library_data.dart` keeps `// dart format off` (and its generator writes it). `content_hash_test.dart`'s braces are in `0f04534`; `022c2d8` only reflows its other lines. `flutter analyze`: no issues; the full run passes (counts above). | PASS |
| 11 | `test/formatting_test.dart` lists the files from disk (`listSync(recursive: true)`), so a new or untracked file is covered (QA's probe); it leaves out `*.g.dart`, `*.steps.dart` and `test/drift/app_database/generated/`, matching what build_runner writes here (`build.yaml`: drift only); it fails, never skips, when `dart` can't run. The temporary-folder probe is in the test; QA's probe on the tree names the file and the command. About 4 s (dart format's own 3.98 s on 1,017 files). It passes on the tree as committed, with QA's files. Observation 133 (its edges). | PASS |
| 12 | The developer's 18 tests in `system_bar_scan_test.dart`: lib's not-found page is found as `route errorBuilder app.dart buildRouter` and is on the list; one probe per new kind and per prefixed form (`showGeneralDialog`, `showAdaptiveDialog`, `showCupertinoModalPopup`, `showBottomSheet`, `Scaffold.of(c).showBottomSheet`, `m.showDialog`, `m.showModalBottomSheet`, `g.GoRoute`, `const g.GoRoute`, `m.Navigator…push` of `m.MaterialPageRoute`, `m.Navigator.push`, `m.showLicensePage`, `m.MaterialApp(home:)`, `GoRouter(errorBuilder:)`, `g.GoRouter(errorPageBuilder:)`) fails and names it; `useSafeArea` checked on the new kinds; a route pushed through a variable stays out, as the comment says. The guard opens "Page not found" by pushing `/no-such-page` at its four views (full run). Observation 131 (kinds still outside). | PASS |
| 13 | The developer's unit and widget tests (generic forms whose discard only logs), QA's three changed tests and D04-12's tests pass. **But** on the app's Log work form, discarded by the registry before a form under it whose discard throws, the form isn't usable again: its own `_discarding` stays set, so Save is disabled and Back does nothing (QA's test; D04-19). Add property is usable again. | FAIL (D04-19) |
| 14 | The developer's 5 unit tests (disposed during the read-back; during a held write that then completes, and that then fails with its own error; the overview still ends when alive; the ender itself) and QA's changed round 21 test (no exception, dated note). Read: `ender()` captures the notifier's `Ref` before the write and checks `ref.mounted`; `mapOverviewProvider` isn't auto-dispose and watches nothing, and its doc comment says what AC14 asks. S04-16 AC9's rebuild tests pass. | PASS |
| 15 | The developer's 6 widget tests and QA's two changed round 25 tests (dated notes naming observations 96 and 97). Read, every order of two taps: both refused (either first) end at the stored filter; the first stored and the second refused (either first) end at the first; the first refused and the second stored end at the second; a tap resets `_lastRefused`. After the sheet closes, the refusal shows through `onMessage` (the Map tab's `_showMessage`, read before the await). The `UnsupportedError` case and S04-34 AC6's tests pass. | PASS |
| 16 | Read: `_written` is `writeSucceeded(() => write)` (the future is handed over at once, so its error is caught there); the feature sheet's `catch` and the entry form's Save use `isWriteRefusal`, keeping the `ArgumentError` message and the rethrow. S03-16's, S04-34's and S04-39's tests and `write_refusal_round25_qa_test.dart` aren't in the diff and pass. Reading 5: observation 130. | PASS |

**The points asked about (S04-35).**

- **AC10, formatting only.** Exactly so (AC10 above): the formatter on
  `0f04534` gives `022c2d8`'s files, byte for byte, and nothing else
  changed in that commit.
- **AC11.** It covers new files (they are read from disk, not from git)
  and excludes exactly build_runner's outputs here. Its edges are trivial
  (observation 133).
- **AC3.** No remaining users. The two QA tests still check what they
  did: the photo is added in the same place and state, and their later
  steps and expectations are unchanged.
- **AC5's moves.** Agreed, including `document_files.dart`: it reads a
  database row, so `core/data/` is its layer, and the rule then needs no
  exception. The rule is checked both ways by the developer's probes and
  QA's.
- **AC7.** Harmless by reading (above); the phone check is step 1 below.
- **AC12.** As asked; the "Page not found" row is guarded at four views.
- **AC13 and the developer's reading 2.** D04-12's tests pass. A Back
  that shared the question now waits for the form's disposal or `kept`.
  QA looked for a case where it hangs: the only caller,
  `openNotificationRoute`, calls `router.go(home)` at once after a `true`
  answer, and every `DiscardGuard` form (Log work, Add and Edit property,
  the feature form, the chore form, the practice editor) is a route
  outside the shell, which `go` disposes; the shape edit has no Back
  waiting on the registry. So no Back hangs. But the "usable again"
  point fails on the Log work form (D04-19): a form-level flag the guard
  doesn't know about.
- **AC14 to AC16.** Pass. `property_documents_section.dart`'s own rule:
  observation 130.
- **The changed existing tests** (`git diff ce14a1e 0f04534 -- app/test`):
  each behavior change has a dated note, and each still checks what it
  did: round 20's two (now "kept" and usable again), round 24's
  `lowerKept` (now 1, naming observation 95, the edit still ended),
  round 21's (no exception), round 25's two (stored filter, message in
  the Map tab), round 26's D04-15 test (unskipped, twins deleted),
  round 30's D04-18 tests (unskipped, twins deleted), AC1's and AC9's
  names, AC3's three. The rest are import lines (AC5) and `texasFit`'s
  removal.

### D04-15 retest

**Fixed.** QA's `QA D04-15: with the card, the overview asks for tiles
only at the zoom of the view it shows (D30: no imagery beyond what the
camera shows)` (`overview_fit_round26_qa_test.dart`) is unskipped and
passes; its two "(as built)" twins are deleted with a dated note. The
developer's tests: the property map at its boundary's fit and the
overview without the card ask only at the zoom shown; the surface alone
(a fit with its top padding, a capped fit, a point's bounds, a center
deeper than the layer, nothing waiting) starts where the controller then
leaves it. QA's: the default view (Texas, nothing to fit) and a property
placed by its point ask only at the zoom shown; the tiles asked for at a
fit lie within the view and flutter_map's one-tile buffer; a rotation or
resize after the start keeps the camera and adds no other zoom, on the
surface and on the overview; `_remount` starts at the camera it had, with
no start fit. S04-46's measuring frame is unchanged (it builds no surface;
round 26's tests pass), and S04-46 AC2's surface tests and QA's map 0 dp
tall pass. QA's probe putting flutter_map's start fit back is caught by
10 tests.

- **The fallback (0 dp or unbounded).** As the story's notes allow, the
  start is as before there. QA measured it: a map 0 dp tall asks for 9
  Texas tiles at zoom 6 and the world tile at zoom 0 that no one sees,
  and keeps flutter_map's start fit, applied when it gets a height
  (observation 128). Unbounded: read only (the map can't lay out
  unbounded in the app).
- **Observation 123 (the fake surface).** Agreed: no change is needed.
  On the real surface the start is now the move waiting at the first
  layout, and on attach only the move waiting then is applied, which is
  what the fake does; the guard against a start fit coming back is on the
  real surface (QA's D04-18 tests, the developer's surface test, and the
  probe above). The one place where the real surface still differs is
  the 0 dp fallback (observation 128), which the fake can't show either
  way.
- **The developer's reading 1.** Confirmed and measured (observation
  127): one frame at the card's fit before the banner's, both at tile
  zoom 8 on 360 x 640 dp; all 30 tiles asked for lie within the final
  view's tile range and its one-tile buffer, 20 of them within the first
  view's. So no tile is asked for a view the user never sees beyond what
  the view it ends at asks for. The frame itself is seen for about 16 ms.

### D04-18 retest

**Fixed.** QA's three `QA D04-18: at ${scale}x on 360 x 640 dp, opened
with the check answering "offline" at once (after the first fit), …`
tests (`overview_fit_banner_round30_qa_test.dart`) are unskipped and pass
at 1.0x, 1.3x and 2.0x; the two "(as built)" twins are deleted with a
dated note. QA's round 31 tests measure it: Dalhart's box top at 276 dp
below cards ending at 220 dp at each size, and the camera exactly where
"Show all properties" puts it. With `initialCameraFit` gone, flutter_map
applies nothing after `onMapReady`, so the move applied on attach stays
and `_noteCamera` sees no camera the user didn't make. The developer's
surface test (a move replacing the waiting one before attach is where the
camera ends) and QA's probe show it.

### S04-50 The overview fits again when the offline banner comes after its fit (optional), retest

| AC | Evidence | Result |
| --- | --- | --- |
| 1 | As in round 30 (fake surface: the developer's AC1 tests, QA's round 30 tests). Real surface: the round 30 tests at three text sizes (the banner moves the camera once, to where "Show all properties" puts it), and now also opened offline with the check answering at once (QA's D04-18 tests, now passing, and round 31's at 1.0x, 1.3x and 2.0x). | PASS |
| 2 | As in round 30 (fake surface: the developer's 7 user moves and QA's pans, rounding and flickers; real surface: a drag before the banner moves nothing). With no start fit after attach, the real surface reports no camera of its own at the start any more, so a fit is marked moved only by the user. | PASS |
| 3 | Real surface, 360 x 640 dp, Roboto, Dalhart and Amarillo placed and Home Ranch not: with the check answering after the surface is up (the developer's tests) and now at once (QA's three D04-18 tests and round 31's), at 1.0x, 1.3x and 2.0x, each marker's box lies wholly below the status cards (220 dp; Dalhart at 276 dp), a tap on each disc opens its sheet, no exception; with every property placed (no card), each marker below the banner at the three sizes; QA's round 26 test as changed for AC3 passes. | PASS |
| 4 | `overview_fit_cards_test.dart` and `overview_fit_round26_qa_test.dart` as in round 30 (dated notes naming observation 104); S04-15's, S04-16's and S04-46's other camera tests pass in the full run. | PASS |

The round 30 file's "(fake vs real, as built)" test still holds: the
overview leaves the card's fit waiting when its surface is built, which
is where the real surface now starts for one frame (observation 127).
S04-50 is **Done**. Its phone step is round 30's (with S04-17 AC10's
airplane-mode check); D04-18's race there (step 3) should no longer leave
the top marker under the banner.

### S04-43's guard and scan (round 31)

The scan now finds more kinds (AC12) and one new surface in `lib/`, the
router's not-found page, which has its row and is guarded at its four
views. No other page, sheet, dialog or route is added. The guard, the
scan, QA's every-control test, `layers_test.dart` and the two American
spelling tests pass in the full run and again with QA's files in place.

### Defects (round 31)

#### D04-19 The Log work form discarded before a discard that throws can't be saved or left

- **Story:** S04-35 AC13 (fourth point: "each form still open, … any
  discarded before it, is usable again: it isn't left discarding, … and
  Back … asks 'Discard changes?' while it has a change").
- **Severity:** minor. No `discard` can throw today (the property form's
  closes its suggesters; the entry form's stores catch their errors), so
  no user can reach it. Not a regression: before S04-35 the same case
  left every form stuck, the guard included.
- **Steps (failing test):** `QA S04-35 AC13 (D04-19): the Log work form,
  discarded by the registry before a form under it whose discard throws,
  is usable again: …`
  (`app/test/features/log/s04_35_discard_throws_round31_qa_test.dart`,
  skipped with the ID). A guard whose `discard` throws is registered;
  Log work is opened over Home Ranch and Notes is typed (the form
  registers above it); `mayReplaceStack()` is called as a tapped Home
  reminder does, and "Discard" chosen.
- **Expected:** the error reaches the caller (it does), every form is
  told `kept` (it is), and the Log work form is usable again: Save
  enabled, Back asks "Discard changes?", "Discard" closes it with nothing
  written.
- **Actual:** the registry runs the form's `_discardNew` first, which sets
  the form's own `_discarding` (by S04-47's design, "once Discard is
  chosen, Save is refused"), deletes its new photos' files and marks its
  photo and document lists discarded. The guard's `kept` clears only the
  guard's state. So Save stays disabled, and the guard, seeing `busy`
  (`_saving || _discarding`), turns Back into `onBusy`, which shows
  nothing because no save runs: the app bar's back and system back do
  nothing, and a later reminder is refused. The form can't be left but by
  closing the app. Pinned by the "(as built)" twin.
- **Where it could be fixed** (for the analyst): the guard could pass its
  `kept` on to the form (for example a `DiscardGuard.onKept`), and the
  Log work form clear its `_discarding` then; its photo and document
  lists would need their "discarded" state undone too, or new photos
  added afterwards are deleted as they arrive. Not in the two files AC13's
  notes name. As no user can reach it, it may be deferred.

### Observations (round 31; not defects)

Numbered from 127.

127. **Reading 1, measured: one frame at the card's fit** (D04-15's fix;
    note). Opened offline with the check answering at once, the overview's
    surface starts at the card's fit (zoom 8.36) and the banner's fit
    (zoom 7.54) is applied on attach. Both are at tile zoom 8 on 360 x 640
    dp; the 30 tiles asked for all lie within the final view and
    flutter_map's one-tile buffer. Starting at the banner's fit would need
    the overview to build its surface after the check answers (S04-50's
    "not chosen"), so this is as good as the surface can do.
128. **The 0 dp fallback still asks for tiles no one sees, and keeps
    flutter_map's start fit** (D04-15's fallback; low, for later). A map
    360 dp wide and 0 dp tall asks for 9 tiles at zoom 6 around Texas's
    center and the world tile at zoom 0 (the waiting fit applied to no
    height), then, given a height, applies its start fit after the move
    applied on attach, as D04-18 did. The story's notes allow this start;
    no screen in the app lays a map out 0 dp tall except QA's round 26
    test. If it matters: hold the `TileLayer` until the map has a size,
    and recompute the start then (a remount).
129. **Add property's address suggestions stay off after a dropped
    reminder** (S04-35 AC13; trivial, with D04-19). The registry's discard
    (`_stopLookups`) closes the suggesters for good; told `kept`, the form
    is usable again but suggests nothing more until it is opened again.
    Unreachable today, like D04-19.
130. **`property_documents_section.dart` keeps its own refusal rule**
    (the developer's reading 5; trivial, for the analyst). It treats an
    `Exception` or an `ArgumentError` as a refusal, not a `StateError`.
    `addAttached` throws only `ArgumentError`s itself, and the row
    writer's `StateError`s are for updates, so none reaches it today; if
    one did, it would surface uncaught and leave the picked file to the
    sweep. Using `isWriteRefusal` there would make the four places alike.
131. **What the scan still doesn't find** (AC12; trivial). `showDatePicker`
    and `showTimePicker` (used in `lib/`: two and one), `showMenu`,
    `showSearch` and a `GoRouter.routingConfig(errorBuilder:)`. Round 14
    found Flutter's date and time pickers keep their dialogs in a
    `SafeArea`; AC12 names only its four kinds.
132. **The round 30 "(fake vs real, as built)" test still names D04-18**
    (trivial). It pins what the overview leaves waiting, which is still
    true (observation 127), but its name says "(D04-18)" and "which is
    where flutter_map starts"; it could say "reading 1" now.
133. **The format check's edges** (AC11; trivial). It checks `lib/` and
    `test/` only, as AC10 and AC11 say: `tool/`'s two generators are
    formatted today but not checked. A hand-written file named `*.g.dart`
    would be left out. A file the formatter can't parse fails the check
    only when no other file is named (the analyzer reports it anyway).

### The owner's phone steps (round 31)

1. **S04-35 AC7, the "Reminders" channel** (new: the app now creates its
   channels at each start). On a phone with v0.3.x or an earlier v0.4.0
   build that has shown a reminder: in Android's Settings, Apps, Wildlife
   Plan Tracker, Notifications, change the "Monthly plan" category (for
   example to silent) and note the "Reminders" category's settings. Install
   this build over it and open the app once. Check: there is still one
   "Reminders" and one "Monthly plan" category (no duplicate); "Reminders"
   reads "Practice windows, the annual report, repeating chores and when
   reminders stop"; "Monthly plan" is still silent and "Reminders" keeps
   its settings; a reminder still arrives as before (sound and pop-up as
   they were). On a fresh install, both categories show after the first
   start, before any reminder.
2. **S04-50 and D04-18** (round 30's steps 1 to 6, on this build): step 3
   should now show the map moving once after the banner every time, with
   the top marker below the banner.
3. Record the phone, its Android version, the build and what was seen.

### Review of the code against CLAUDE.md and the decisions (round 31)

| Rule | Finding |
| --- | --- |
| D21 | flutter_map types stay in `core/map/surface/`; `_startFor` uses `CameraFit`, `MapCamera` and `Epsg3857` there only. |
| D10 | AC5's new rule holds: `core/platform/` imports nothing from `core/data/`; no feature imports another (`layers_test.dart`). |
| `core/domain/` purity | `mapHasNothingToShow` is pure; no Flutter, Drift or clock. |
| D6, O15 | No schema, stored name, key, route or text change; the channel's id and name are unchanged, only its description (D6 allows it). |
| D30, NFR-7 | The surface asks only for tiles of the view it starts at, except in the 0 dp fallback (observation 128). |
| NFR-15 | No validation added; the filter sheet and the write paths only report refusals. |
| Offline, secrets, packages | Nothing needs the network; no secret; `pubspec.yaml` gains a comment only; `pubspec.lock` unchanged. |
| American spelling (O34) | The new comments, names and tests are in American English; the spelling guards pass. |
| Dead code | AC3 removed it; `_Start.fit` is read (the fallback); none found. |
| Generated code | `build_runner` leaves the tree clean; generated files untouched by the formatting. |
| Obvious bugs | D04-19 (minor, unreachable today). |
| Skipped tests | 13 skipped in the full run: 12 for the test host (11 run only with `TZ=America/Chicago`, CI's second run, and one only with `SEED_MAP_BACKUP` set), none hiding a defect, and QA's D04-19 test. No test hides D04-15 or D04-18 any more. |

### Sprint 4 (v0.4.0) status after round 31

- S04-35: **Failed QA** (D04-19, minor; not a regression, and no user can
  reach it today). Every other criterion passes; AC7's start-up channel
  creation has a phone step. If the analyst defers D04-19 to the next
  release, S04-35's other fifteen criteria are verified as built.
- S04-50: **Done** (D04-18 fixed).
- D04-15 and D04-18: **fixed** (retested).
- S04-48, S04-49: Done (round 29). D04-16, D04-17: fixed.
- S04-45: Done (round 28, AC12 Needs device).
- S04-47: Done (round 27). D04-14: fixed.
- S04-46: Done; S04-17: Done (AC10 Needs device) (round 26).
- S04-34: Done (round 25).
- S04-18, S04-33 (AC5 Needs device): Done (round 24). S04-40, S04-44:
  Done (round 23). S04-25: Done (round 22). S04-16: Done (round 21).
  S04-22: Done (round 20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42 (AC8 Needs device): Done (round 18).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: Done (round 14, AC6 Needs device).
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24 (AC6 needs a phone), S04-26, S04-27,
  S04-28, S04-29, S04-30, S04-31, S04-32 (AC4 needs a phone): Done
  (rounds 2 to 7). S04-37: round 8. S04-38: round 10.
- Before the rounds: S04-1 (AC9's remaining lookups), S04-3 (AC9, and
  D04-5's criterion 7) and S04-11 (AC4) need the owner's phone; S04-2,
  S04-4 to S04-10 Done.

**Open defects:** D04-19 (minor, S04-35). No other defect is open.

**Release readiness.** Every story but S04-35 is `Done`; S04-35 fails on
one minor defect that no user can reach. `flutter analyze` reports no
issues, codegen is clean, and the full suite passes (8269 passed, 13
skipped, none hiding a known defect but D04-19's). The open
observations are low, trivial or notes. Whether v0.4.0 ships with
D04-19 deferred is the main session's and analyst's call.

**Phone checks still pending for the owner** (none done yet):

- S04-1 AC9: the remaining address lookups on the debug-only check
  screen (Q171).
- S04-3 AC9 and D04-5's criterion 7: address suggestions on a phone.
- S04-11 AC4: the empty map card with no signal.
- S04-24 AC6: airplane mode during a save of imagery (round 5's steps).
- S04-32 AC4: checklist item 112's Q142 check (round 5's steps).
- S04-43 AC6: forms' last controls above 3-button and gesture navigation
  (round 14's steps).
- S04-42 AC8: imagery save stopping after a minute with no answer,
  through a second phone's hotspot (round 18's steps).
- S04-15 AC12: the overview map with three properties, airplane mode and
  the largest text (round 19's steps).
- S04-33 AC5: no lag typing in the shape's form on a release or profile
  build (round 24's steps).
- S04-17 AC10: Texas's outline and the credits on a release build, with
  S04-46's and S04-50's airplane-mode checks (rounds 26 and 30's steps;
  round 31's step 2).
- S04-45 AC12: county lines and names on a release or profile build
  (round 28's steps).
- S04-35 AC7: the channels created at start (round 31's step 1).
- Optional: S04-20 and S04-21 (round 2); S04-26 (round 4); S04-36 and
  D04-11 (rounds 9 and 11); S04-39 (round 12); D04-12 (round 16);
  S04-25 (round 22); S04-40 and S04-44, TalkBack and the hint in daylight
  (round 23, again in round 29 for S04-49); S04-34's message colors
  (round 25); S04-47 and D04-16 (rounds 27 and 29); S04-48 (round 29).

## Round 32: D04-19 and S04-35

On 2026-12-05, in its own git worktree, with Flutter 3.50.1 at
`/opt/flutter` and no Android SDK, after `git reset --hard bd3845c`
("Merge D04-19's fix into sprint-04"). The developer's fix is one commit,
`a716789` on `d83d44e` (6 files under `app/lib/`, 7 test files and the
sprint file); `bd3845c` also brings the day's Sprint 5 draft and map
history design documents. QA touched no file under `app/lib/`; QA's
mutation probes ran on a copy of `app/` in the scratchpad. No developer
was running; the architect was writing a review in `docs/design/`.

| Story | Criteria | PASS | FAIL | Needs device | Status |
| --- | --- | --- | --- | --- | --- |
| S04-35 Housekeeping | 16 | 16 | 0 | 0 | Done |

D04-19 (round 31) is retested and **fixed**; observation 129 is fixed
with it. No new defect. Observations 134 to 139: 134 is a narrow new
effect of the fix's one-frame wait (low), 135 and 139 are edges of the
fix (trivial), and 136 to 138 are the developer's readings 2 and 3,
confirmed (low or trivial). AC7's channel creation at start keeps its
phone step (round 31's step 1).

### Results of analyze and test (round 32)

Run from `app/` after `git reset --hard bd3845c`, `flutter pub get` and
`dart run build_runner build --delete-conflicting-outputs`:

| Check | Result |
| --- | --- |
| `git status --porcelain` after codegen | empty but for QA's five new test files (codegen is up to date) |
| `flutter analyze` | No issues found! (with QA's files in place) |
| `flutter test` (UTC) | All tests passed: **8330 passed, 12 skipped, 0 failed**, in six groups, at most two at a time, with `-j 2` (4 cores; QA's single-file runs overlapped some groups): `test/core` without `map` (12:11 to 12:17, 6:02; 3920 passed, 8 skipped); `plan`, `properties`, `schedule` and `settings` (12:11 to 12:19, 8:35; 988 passed); `test/core/map`, `test/drift` and the 17 files directly in `test/`, `formatting_test.dart` and the S04-43 guard and scan included (12:17 to 12:20, 3:19; 973 passed, 2 skipped); `forms`, `home`, `import`, `links`, `log` and the two files directly in `test/features` (12:19 to 12:27, 7:46; 812 passed, 1 skipped); `test/features/map`'s first 46 entries, `drawing/` included (12:21 to 12:26, 4:50; 720 passed); its other 46 (12:26 to 12:30, 4:05; 917 passed, 1 skipped). From 12:11 to 12:30 UTC, about 19 minutes on the clock (34:37 of group time). Without QA's 18 new tests that is 8312 passed and 12 skipped, which is the handoff's 8,312 and 12. The 12 skips are the test host's (11 run only with `TZ=America/Chicago`, one only with `SEED_MAP_BACKUP`); none is D04-19's now. `tile_store_round5_qa_test.dart` ran in the `test/core/map` group, which passed as a whole, its "(race, as built)" test included, and again alone (12 passed): no flake |
| Run before the full run | Every test file naming S04-19, S04-22, S04-25, S04-27, S04-3, S04-44, S04-47, D04-12, D04-19 or S04-35 AC13 (72 files), with the developer's six new files and `discard_throws_test.dart`: 959 passed, 5:16 |

QA added 18 tests in five new files, each formatted with `dart format`
(the format check passes with them). No production code, fixture or
existing test was changed.

- `app/test/core/widgets/discard_guard_on_kept_round32_qa_test.dart` (5
  widget tests on test forms whose discard sets their own "busy", as the
  Log work form's does):
  - a form gone while the discard under it waits is never told `onKept`,
    and nothing throws; the guard under it is still told `kept`;
  - a Back that shared the question, when the form goes during the frame
    it waits for after `onKept`: nothing more (no second discard, nothing
    popped, no exception);
  - a Back that shared the question, with "Keep editing" under it: no
    `onKept` (no discard ran); before the next frame nothing is
    discarded; then Back discards once and closes the form;
  - observation 134 (as built): a second Back in that frame;
  - observation 135 (as built): an `onKept` that throws.
- `app/test/core/widgets/form_lists_kept_round32_qa_test.dart` (3 unit
  tests): a saved photo removed on the form stays removed, and another's
  report setting stays, through `discardNew` and `keptAfterDiscard`; a
  second discard and keep take off only what the second deleted, and a
  photo being prepared through both is added when ready; a saved
  document removed on the form stays removed, and `count` (the limit) is
  what is on the form again.
- `app/test/features/log/entry_form_kept_round32_qa_test.dart` (4 widget
  tests on the Log work form):
  - a receipt ("Attach files", held by the test's attachment service)
    that comes back while the discard runs is deleted and never shown;
    once the form is kept, one that comes back is added, and Save writes
    only it, with the notes;
  - once kept, a later tapped reminder asks "Discard 1 new photo?" (only
    the photo ready after the keep, not the two deleted), and its
    "Discard" deletes it and lets the navigation go on; nothing written;
  - a form whose only change was a new photo is unchanged once kept: it
    isn't registered, and Back closes it at once with no question
    (AC13's "closes it at once when it doesn't");
  - observation 138 (as built; the developer's reading 2).
- `app/test/features/properties/address_suggester_reopen_round32_qa_test.dart`
  (5 widget tests on the suggester): S04-3's "the last query isn't asked
  again" across a close and a reopen (a new text is asked once); a
  request running at the close and reopen is asked once more when its
  answer comes, that answer shows, and nothing more is asked after a
  return to the field or a pause (observation 139); an "unavailable"
  answer that came while closed is no one's (a return asks nothing, the
  next edit asks); after a reopen, S04-27 AC2 holds (an "unavailable"
  answer is asked once more on a return, never by itself); the lookup and
  `held` given while closed are ignored, and given again after the
  reopen, as `_resumeLookups` does, they hold (S04-44: a held card asks
  nothing; released, the next edit asks).
- `app/test/features/properties/property_form_suggestions_round32_qa_test.dart`
  (1 widget test): observation 137 (as built; the developer's reading 3,
  second part).

**Mutation probes** (each on the scratch copy of `app/`, the file restored
and the copy's `lib/` checked equal to the worktree's after):

| Mutation | Caught by |
| --- | --- |
| `_keptByRegistry` calls `onKept` when the form isn't mounted | QA's "form gone while the discard under it waits" (the developer's 8 guard tests pass) |
| Back's one-frame wait removed | QA's "Keep editing" shared-Back test (and the developer's held-discard test, by the handoff) |
| `_ask` clears `_asking` only when open | QA's "unavailable while closed" test and one of the developer's |
| `close()` keeps a running request's query as asked | QA's two running-request tests and two of the developer's |
| `FormPhotoList.keptAfterDiscard` clears every report setting and pending delete; `FormDocumentList.keptAfterDiscard` clears pending removals | QA's two list tests |
| The entry form's `_keptAfterDiscard` doesn't clear `_discarding` | QA's three Log work tests that go on after the keep |

### D04-19 retest

**Fixed.** QA's `QA S04-35 AC13 (D04-19): the Log work form, discarded by
the registry before a form under it whose discard throws, is usable
again: …` (`s04_35_discard_throws_round31_qa_test.dart`) is unskipped and
passes; its "(as built)" twin is deleted with a dated note (read: the
file has no `skip:` left and no "as built" test). The Add property test
in the same file passes.

How the fix works, read against the code:

- **The guard** (`discard_guard.dart`): `onKept` is called from
  `_keptByRegistry` only inside `if (_discardingToBeReplaced)` and only
  while mounted. `_discardingToBeReplaced` is set only in
  `_discardToBeReplaced`, after its early return (`!mounted ||
  _discarding || _left || leaving`), so only when the registry's discard
  actually ran on this form (or threw inside it). So `onKept` never runs
  after Back's own "Discard" (Back sets `_discarding`, which the
  registry's discard returns on), after "Keep editing" (the registry
  discards nothing then), on a form the registry didn't reach (the
  developer's "form under the one whose discard throws"), or after the
  form is gone (QA's test; the mutation removing the `mounted` check is
  caught). `_settleReplacing` is in a `finally`, so a waiting Back is
  released even if `onKept` throws (observation 135 for the rest).
- **The lists**: `discardNew` records the ids it deleted before its
  `await`, and clears `_prepared`, so from that moment no deleted photo
  or document is in `newPhotos`, `newDocuments` or `changes` (Save can't
  write one); `keptAfterDiscard` takes them off `items` with their
  caption, report setting or kind, and clears the photo list's
  `_discarded`. Saved items, their pending edits, removals and deletes
  are untouched (developer's and QA's unit tests).
- **The entry form**: `_keptAfterDiscard` calls both lists, then clears
  `_discarding` with `setState`; the guard's `setState` follows. Save is
  enabled, Back asks (the guard's `busy` is false again), the form is
  registered while it has a change, and a later reminder asks again
  about what it holds now (QA's test).
- **The property form**: `_resumeLookups` reopens each suggester before
  giving it the lookup and `held` (both setters return while closed), so
  the order is right (QA's suggester test of that order).

**The rule is safe** (the points asked about):

- *Nothing the discard deleted can be shown or saved as present.* Read
  above, and tested: the deleted photos, files and receipts aren't on the
  form after the keep (developer's tests), Save writes only what was
  added after it (developer's photo test, QA's receipt test), the next
  question counts only what the form holds (QA), and a form whose only
  change was a deleted photo is unchanged and closes at once (QA).
- *Nothing is lost silently beyond what the user asked to discard.* The
  typed values stay (developer's tests read the notes back and save
  them), saved photos and documents and their pending edits stay (QA's
  and the developer's unit tests; developer's Edit entry test). The only
  things gone are the new photos' and files' copies, which the user's
  "Discard" asked for, and they leave the form. A receipt or photo
  whose preparation was running when "Discard" was chosen and that comes
  back during the discard is deleted too; that also is what "Discard"
  asked for (S04-47 AC4) and it is never shown.
- *A photo or receipt still being prepared ends right on either side of
  `kept`.* Photos: ready during the discard, deleted and never shown
  (developer's widget test, unit tests); ready after, added and saved
  (developer's widget test, QA's unit test across two rounds). Receipts:
  QA's test, both sides (they check the form's `_discarding` when they
  come back).
- *The developer's reading 2* is real and measured: observation 138.
  Nothing is lost; only a gallery-copy message is held back to the next
  such photo.

### The one-frame wait for a shared Back

- **What changed.** Only a Back that shared a tapped reminder's question
  (`_replacing != null`) and is released with "kept" waits for
  `endOfFrame` before its checks. A Back that didn't share a question,
  and a Back released because the form was replaced, are as before.
  `endOfFrame` schedules a frame when none is, so it can't hang.
- **After the form is disposed?** No: `if (!mounted) return` follows the
  wait. QA's test removes the whole app in that frame: no second
  discard, nothing popped, no exception.
- **Double handling?** One narrow case, new with the wait: a second Back
  within that frame (about 16 ms) finds the form neither discarding nor
  busy and asks again; the first Back then discards and its close pops
  that second question instead of the form, which stays, discarded,
  until the next Back closes it at once. Before the fix the first Back
  set `_discarding` in the same microtask run, so a second Back did
  nothing. QA's probe on the scratch copy (wait removed) shows the old
  behavior. Nothing is written or lost; observation 134 (low).
- **S04-19, S04-22, S04-25, S04-47, D04-12.** Read: in each, a Back that
  doesn't share a question, Save's busy refusals (`busy` is read after
  the wait, and Save can't start while the dialog covers it), the pushed
  route's refusal and the replaced form's settling (`true` returns before
  the wait) are unchanged. Run: the 72 files naming them, with the
  developer's new files, pass (959 tests), and again in the full run.
  D04-12's "Back goes on after the drop" now goes on one frame later;
  the tests pump frames, so none needed a change (`git diff --name-status
  d83d44e bd3845c -- app/test` modifies only QA's round 31 file; the rest
  are the developer's six new files).

### `AddressSuggester.reopen()` and its two fixes

- **Suggestions resume after a dropped reminder.** The developer's
  property form test (physical address and an owner's mailing address
  ask again after the next edit; the list shows; a card following the
  property's address asks nothing) and QA's suggester tests pass.
- **The `_asking` fix.** `_ask` now clears `_asking` before its closed
  check, so an answer that came while closed leaves the suggester free
  to ask after a reopen (developer's and QA's tests; the mutation is
  caught by both). Without a reopen nothing changes: closed, nothing is
  asked and the answer is ignored (S04-3 AC6 unchanged; its tests pass).
- **A query closed mid-request.** `close()` forgets it as "asked" only
  while a request runs. Answered while closed: the next edit asks it once
  (developer's and QA's tests). Still running at the reopen: its answer
  (from before the close) is dropped and the same query goes out once
  more as that answer comes, with no edit; its answer shows; then nothing
  more is asked after a return to the field or a long pause (no loop).
  So it is asked once more and never again; the two asks are back to
  back (observation 139). Closed with no request running, the last query
  isn't asked again on the same text (QA).
- **S04-3 and S04-44.** S04-3's and S04-27's tests (`address_suggestions_test.dart`,
  `address_suggestions_qa_test.dart` and the round files) and S04-44's
  `owner_at_property_round23_qa_test.dart` pass. `held` is put back from
  each card's box at the reopen, so a box changed while closed (when the
  setter ignores it) is followed (QA's test).

### The developer's reading 3

Both are real; neither is changed by D04-19, and both are recorded:

- **Back's own discard throwing** leaves the Log work form's `_discarding`
  set (read): `_discardNew` sets it before its `await`s; the guard's
  `finally` resets only the guard's own, and the error leaves `_back`
  (run with `unawaited`) for the zone. The form then stays busy: Save
  disabled, Back does nothing. Unreachable: the entry form's
  `discardFiles` are `PhotoIntake.discard` and `AttachmentService.discard`,
  which catch their errors. Observation 136.
- **A refused property Save** leaves the suggesters closed (QA's test):
  Save closes them before the write (S04-3 AC6); on a refused write
  (S04-34 AC9) the form stays open with its values, but an address edit
  asks nothing until the form is opened again. Observation 137.

### S04-35 Housekeeping

| AC | Evidence | Result |
| --- | --- | --- |
| 1 to 12, 14 to 16 | Passed in round 31. `git diff d83d44e bd3845c -- app/` touches only `discard_guard.dart`, `photo_list.dart`, `document_list.dart`, `entry_form_screen.dart`, `property_form_screen.dart`, `address_suggestions.dart` (none named by those criteria except AC13's guard) and test files; their tests pass in the full run, as do the format check (AC10, AC11), the layers rule (AC5), the scan (AC12) and the year-10000 test (AC8). | PASS |
| 13 | The developer's unit and widget tests, QA's round 31 file (D04-19's test now passing, Add property usable again), D04-12's tests, round 20's and round 24's changed tests, and the developer's D04-19 files pass. Each form still open after a discard that throws is usable again: the Log work form (Save enabled, Back asks "Discard changes?", "Discard" closes it, nothing written; QA's round 31 test) and Edit entry (developer's test); Add property, with its suggestions (developer's test, QA's round 31 test), and Edit property, the same form and code path (read); the feature form, the chore editor and the practice editor (developer's tests); the shape edit stays ended and isn't asked again (developer's test, round 24's changed test). A form with no change left after the keep isn't registered and closes at once (QA). The error reaches the caller, the forms after the thrower aren't discarded, every form asked is told `kept` (the developer's guard tests). | PASS |

**Points asked about.** AC13 is the only criterion the fix touches, and
it now passes on the app's own forms. The format test and S04-43's guard
and scan pass in the full run (the fix adds no page, sheet, dialog or
route); `layers_test.dart` and the two American spelling tests pass.

### S04-43's guard and scan (round 32)

No surface is added or changed in `lib/`. The guard, the scan, QA's
every-control test, `layers_test.dart` and the two American spelling
tests pass in the full run, with QA's files in place.

### Observations (round 32; not defects)

Numbered from 134.

134. **A second Back in the frame a shared Back waits for asks again**
    (the fix's one-frame wait; low). After a tapped reminder shared Back's
    "Discard changes?" and was dropped (a lower form's "Keep editing", or
    D04-19's throw), Back waits one frame before discarding. A second
    Back in that frame asks "Discard changes?" again; the first Back
    then discards and its close pops that question instead of the form,
    which stays (discarded, so Save is refused on Log work) until the
    next Back closes it at once. Nothing is written or lost. It needs two
    Backs within one frame (about 16 ms) right after the question, so it
    is very unlikely on a phone. Pinned by QA's "(as built)" test. If it
    matters: mark Back as going on before the wait (a flag `_back`
    returns on), or wait only when `onKept` ran.
135. **An `onKept` that throws ends the registry's "kept" round**
    (trivial). `FormGuards.mayReplaceStack`'s `tellKept` calls each
    form's `kept` in turn with no catch: if a form's `onKept` throws,
    its error replaces the discard's and the forms asked after it aren't
    told `kept`, so they would stay discarding (D04-19's state). No
    `onKept` in the app throws (they call `setState` and
    `ChangeNotifier` listeners, which catch their listeners' errors).
    Pinned by QA's "(as built)" test. A `try` per form in `tellKept`
    would close it.
136. **Back's own discard that throws leaves the Log work form
    discarding** (the developer's reading 3; trivial, unreachable). By
    reading, as above: Save disabled and Back doing nothing, with the
    error in the zone. No `discardFiles` the entry form uses can throw.
137. **A refused property Save leaves the address suggestions off**
    (the developer's reading 3; low). On a refused write (S04-34 AC9,
    for example a full disk) Add or Edit property stays open with its
    values, but suggests nothing more until it is opened again. Pinned
    by QA's "(as built)" test. Now that `AddressSuggester.reopen()`
    exists, the refusal branch of `_validateAndSave` could reopen them,
    as `_resumeLookups` does.
138. **A photo ready in the same turn as the keep is added, but its
    gallery-copy message waits** (the developer's reading 2; trivial,
    unreachable today). Measured on Log work with a camera photo whose
    gallery copy failed, completing in the same turn as the throw that
    keeps the form: `onPrepared` reads "discarding" and returns "not
    stored", then the form is kept before the photo reaches the list, so
    the photo is added and kept, and "The photo was added, but it
    couldn't be saved to the phone's gallery. …" isn't shown; it stays
    unshown in the form's notices and shows with the next such photo.
139. **A request running at a close and reopen is asked again back to
    back** (trivial, unreachable today). Its answer, from before the
    close, is dropped even when its query is still the one typed, and
    the same query goes out again as that answer comes, with no new edit
    (the reopen itself asks nothing). It can't loop: the second answer
    shows and nothing more is asked.

### Review of the code against CLAUDE.md and the decisions (round 32)

| Rule | Finding |
| --- | --- |
| D10 | The fix stays in `core/widgets/` and the two features; no feature imports another (`layers_test.dart`). |
| `core/domain/` purity | Not touched. |
| D6, O15 | No schema, stored name, route or text change. |
| NFR-15 | No validation added; the property form's lookups still never hold Save. |
| Offline, secrets, packages | Nothing needs the network; no secret; `pubspec.yaml` and `pubspec.lock` unchanged. |
| American spelling (O34) | The new comments, names and tests are in American English; the spelling guards pass. |
| Dead code | None found: `onKept` is passed by the entry and property forms; both `keptAfterDiscard` and `reopen` are called. |
| Generated code | `build_runner` leaves the tree clean. |
| Obvious bugs | None blocking; observations 134 and 135 (above). |
| Skipped tests | 12 in the full run, all the test host's (as listed above); none hides a defect. |

### Sprint 4 (v0.4.0) status after round 32

- S04-35: **Done** (D04-19 fixed; observation 129 fixed with it). AC7's
  start-up channel creation has a phone step.
- D04-19: **fixed** (retested).
- S04-50: Done (round 31). D04-15 and D04-18: fixed.
- S04-48, S04-49: Done (round 29). D04-16, D04-17: fixed.
- S04-45: Done (round 28, AC12 Needs device).
- S04-47: Done (round 27). D04-14: fixed.
- S04-46: Done; S04-17: Done (AC10 Needs device) (round 26).
- S04-34: Done (round 25).
- S04-18, S04-33 (AC5 Needs device): Done (round 24). S04-40, S04-44:
  Done (round 23). S04-25: Done (round 22). S04-16: Done (round 21).
  S04-22: Done (round 20).
- S04-15: Done (round 19, AC12 Needs device).
- S04-19, S04-41, S04-42 (AC8 Needs device): Done (round 18).
- S04-14: Done (round 17). S04-13: Done (round 15). S04-12: Done (round
  13). S04-43: Done (round 14, AC6 Needs device).
- S04-36: Done (round 11). S04-39: Done (round 12).
- S04-20, S04-21, S04-23, S04-24 (AC6 needs a phone), S04-26, S04-27,
  S04-28, S04-29, S04-30, S04-31, S04-32 (AC4 needs a phone): Done
  (rounds 2 to 7). S04-37: round 8. S04-38: round 10.
- Before the rounds: S04-1 (AC9's remaining lookups), S04-3 (AC9, and
  D04-5's criterion 7) and S04-11 (AC4) need the owner's phone; S04-2,
  S04-4 to S04-10 Done.

**Open defects:** none.

**Release readiness.** Every Sprint 4 story is `Done`. `flutter analyze`
reports no issues, codegen is clean, and the full suite passes
(8330 passed, 12 skipped, none hiding a defect). The open
observations are low, trivial or notes; 134 and 137 are the two a user
could meet, and neither loses or writes anything. From QA's side v0.4.0
is ready for the main session's release steps; the phone checks below
are still pending.

**Phone checks still pending for the owner** (none done yet; carried
from round 31):

- S04-1 AC9: the remaining address lookups on the debug-only check
  screen (Q171).
- S04-3 AC9 and D04-5's criterion 7: address suggestions on a phone.
- S04-11 AC4: the empty map card with no signal.
- S04-24 AC6: airplane mode during a save of imagery (round 5's steps).
- S04-32 AC4: checklist item 112's Q142 check (round 5's steps).
- S04-43 AC6: forms' last controls above 3-button and gesture navigation
  (round 14's steps).
- S04-42 AC8: imagery save stopping after a minute with no answer,
  through a second phone's hotspot (round 18's steps).
- S04-15 AC12: the overview map with three properties, airplane mode and
  the largest text (round 19's steps).
- S04-33 AC5: no lag typing in the shape's form on a release or profile
  build (round 24's steps).
- S04-17 AC10: Texas's outline and the credits on a release build, with
  S04-46's and S04-50's airplane-mode checks (rounds 26 and 30's steps;
  round 31's step 2).
- S04-45 AC12: county lines and names on a release or profile build
  (round 28's steps).
- S04-35 AC7: the channels created at start (round 31's step 1).
- Optional: S04-20 and S04-21 (round 2); S04-26 (round 4); S04-36 and
  D04-11 (rounds 9 and 11); S04-39 (round 12); D04-12 (round 16);
  S04-25 (round 22); S04-40 and S04-44, TalkBack and the hint in daylight
  (round 23, again in round 29 for S04-49); S04-34's message colors
  (round 25); S04-47 and D04-16 (rounds 27 and 29); S04-48 (round 29).
