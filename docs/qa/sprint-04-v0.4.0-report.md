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
